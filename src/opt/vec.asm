; loop jadi vektor: badan loopnya dibangun biasa dulu (satu putaran satu nilai), terus diubah di tempat
; jadi 4, 8, atau 16 putaran sekaligus. loop luar juga bisa, asal loop dalamnya jalan bareng di semua lajur.
;
; tiap nilai di badan loop punya kelas:
;   sama   = isinya sama di semua lajur, tetep dihitung sekali di register biasa
;   urut   = lajur ke-n isinya lajur pertama + n (counter, index), yang dihitung cuma lajur pertama
;   beda   = tiap lajur sendiri-sendiri, pindah ke register simd

%define VC_CLASS 3
%define VC_SAME  1
%define VC_LIN   2
%define VC_VEC   3
%define VF_LIVE  4
%define VF_IN    8              ; ada di badan loop
%define VF_EXIT  16             ; dipake sesudah loop
%define VF_EXIT2 32             ; dipake lebih dari satu variabel sesudah loop
%define VF_RED   64             ; penjumlahan yang dikumpulin per lajur
%define VF_MASK  128            ; hasil perbandingan: 0 / -1, bukan 0 / 1
%define VF_INV   256            ; topengnya kebalik
%define VF_ALIAS 512            ; nilainya ada di node lain

%define VE_FL   0
%define VE_USE  4
%define VE_VAL  8               ; bentuk simd yang udah pernah dibikin
%define VE_REF  12              ; node topeng / node pengganti / nilai awal

%define VX_MAX  1500            ; badan loop lebih gede dari ini ga usah
%define VX_OUT  128

BSS
vx_mark  resd 1
vx_end   resd 1
vx_cmp   resd 1                 ; perbandingan di ujung loop
vx_frame resq 1
vx_base  resd 1
vx_lim   resd 1
vx_tab   resq 1
vx_out   resq 1                 ; nilai dari luar loop yang udah disebar: node, hasil
vx_nout  resd 1
vx_w     resd 1                 ; byte per lajur
vx_vf    resd 1
vx_fl    resd 1                 ; bendera node simd selebar vx_w
vx_edge  resd 1
vx_none  resd 4
vec_off  resd 1                 ; 1 = unit ini ga boleh pakai simd (registernya ga cukup)
CODE

; eax = node -> rax = catatannya (yang di luar loop: catatan kosong)
vent:
    sub eax, [vx_base]
    jb .no
    shr eax, 6
    cmp eax, [vx_lim]
    jae .no
    shl rax, 4
    add rax, [vx_tab]
    ret
.no:
    lea rax, [vx_none]
    mov dword [rax], 0
    mov dword [rax + 4], 0
    mov dword [rax + 8], 0
    mov dword [rax + 12], 0
    ret

; eax = node -> eax = kelasnya (0 = belum ketauan). rcx = alamat node yang udah dikupas
vclass:
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .same
    push rcx
    call vent
    pop rcx
    mov eax, [rax]
    test eax, VF_IN
    jz .same
    and eax, VC_CLASS
    ret
.same:
    mov eax, VC_SAME
    ret

; node eax dipake: tandain sampai ke akarnya
FUNC vlive
    call strip
    mov rsi, rcx
    cmp byte [rsi + N_OP], O_CONST
    je .r
    call vent
    mov ecx, [rax]
    test ecx, VF_IN
    jz .r
    inc dword [rax + VE_USE]
    test ecx, VF_LIVE
    jnz .r
    or ecx, VF_LIVE
    mov [rax], ecx
    movzx eax, byte [rsi + N_OP]
    cmp eax, O_PHI
    je .phi
    call vlive_ops
    jmp .r
.phi:
    mov edi, [rsi + N_A]
.arg:
    test edi, edi
    jz .r
    ND rbx, edi
    mov edi, [rbx + N_C]
    mov eax, [rbx + N_A]
    call vlive
    jmp .arg
.r:
    ENDF

; semua operand node rsi
FUNC vlive_ops
    movzx eax, byte [rsi + N_OP]
    call op_uses
    mov edi, eax
    test edi, 1
    jz .b
    mov eax, [rsi + N_A]
    test eax, eax
    jz .b
    call vlive
.b:
    test edi, 2
    jz .c
    mov eax, [rsi + N_B]
    test eax, eax
    jz .c
    call vlive
.c:
    test edi, 4
    jz .r
    mov eax, [rsi + N_C]
    call vlive
.r:
    ENDF

; maju di badan loop: esi = nomor, rbx = alamat. z kalo udah nyampe ujung
vstep:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
    mov ebx, esi
    add rbx, [ir]
    cmp esi, [vx_end]
    ret

; loop di vx_* bisa dijadiin simd? eax = byte per lajur yang dibutuhin (1, 2, 4), 0 = ga bisa
FUNC vec_analyze, 32
    mov dword [vx_nout], 0
    cmp dword [vec_off], 0
    jne .no
    mov eax, [vx_mark]
    mov [vx_base], eax
    mov ecx, [ir_top]
    sub ecx, eax
    shr ecx, 6
    cmp ecx, VX_MAX
    ja .no
    mov [vx_lim], ecx
    shl ecx, 4
    call ir_bytes
    mov [vx_tab], rax
    mov ecx, VX_OUT * 8
    call ir_bytes
    mov [vx_out], rax

    ; isi loopnya boleh apa aja
    mov esi, [vx_mark]
.p1:
    call vstep
    je .p1_done
    movzx eax, byte [rbx + N_OP]
    test byte [rbx + N_FL], FL_VEC
    jnz .no
    cmp eax, O_PHI
    jbe .p1_ok
    cmp eax, O_ARG
    jb .no
    cmp eax, O_BR
    jbe .p1_ok
    cmp eax, O_STORE
    je .p1_ok
    cmp eax, O_CHECK
    je .p1_ok
    cmp eax, O_DIVCHK
    jne .no
.p1_ok:
    mov eax, esi
    call vent
    mov dword [rax], VF_IN
    jmp .p1
.p1_done:
    ; counter dipake loopnya sendiri biarpun badannya ga butuh
    ND rcx, [vx_mark]
    mov eax, [rcx + N_C]
    call vent
    or dword [rax], VF_LIVE

    ; yang beneran kepake
    mov esi, [vx_mark]
.p2:
    call vstep
    je .p2_done
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_IF
    jb .p2
    jne .p2_go
    mov eax, [rbx + N_A]
    cmp eax, [vx_cmp]
    je .p2
.p2_go:
    push rsi
    push rsi
    mov rsi, rbx
    call vlive_ops
    pop rsi
    pop rsi
    jmp .p2
.p2_done:
    mov rbx, [vx_frame]
    mov edi, [rbx + CF_EDGE]
    test edi, edi
    jz .no
    mov [vx_edge], edi
    add rdi, [ir]
    cmp dword [rdi + EG_NEXT], 0
    jne .no
    xor esi, esi
.p2x:
    cmp esi, [rbx + CF_N]
    jae .p3
    mov eax, [rdi + rsi * 4 + EG_VALS]
    inc esi
    test eax, eax
    jz .p2x
    mov r12d, eax
    call vlive
    mov eax, r12d
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .p2x
    call vent
    mov ecx, [rax]
    test ecx, VF_IN
    jz .p2x
    dec dword [rax + VE_USE]
    test ecx, VF_EXIT
    jz .p2x1
    or ecx, VF_EXIT2
.p2x1:
    or ecx, VF_EXIT
    mov [rax], ecx
    jmp .p2x

    ; phi milik loop ini: counter, yang naik satu-satu, atau penjumlahan
.p3:
    mov esi, [vx_mark]
.p3_l:
    call vstep
    je .p4
    cmp byte [rbx + N_OP], O_PHI
    jne .p3_l
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    jne .p3_l
    mov eax, esi
    call vent
    mov rdi, rax
    test dword [rdi], VF_LIVE
    jz .p3_l
    ND rcx, [vx_mark]
    cmp [rcx + N_C], esi
    je .p3_lin
    ND rcx, [rbx + N_A]
    mov eax, [rcx + N_C]
    test eax, eax
    jz .no
    ND rcx, eax
    cmp dword [rcx + N_C], 0
    jne .no
    mov eax, [rcx + N_A]
    call strip
    cmp eax, esi
    je .p3_same
    mov r12d, eax                   ; nilai di ujung putaran
    mov r13, rcx
    cmp byte [r13 + N_OP], O_ADD
    jne .p3_red
    ND rcx, [r13 + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .p3_red
    cmp dword [rcx + N_LO], 1
    jne .p3_red
    mov eax, [r13 + N_A]
    call strip
    cmp eax, esi
    jne .p3_red
.p3_lin:
    or dword [rdi], VC_LIN
    jmp .p3_l
.p3_same:
    or dword [rdi], VC_SAME
    jmp .p3_l
.p3_red:
    ; phi cuma dipake di rantai penjumlahannya, rantainya cuma dipake buat putaran berikutnya
    cmp dword [rdi + VE_USE], 1
    jne .no
    test dword [rdi], VF_EXIT
    jnz .no
    or dword [rdi], VC_VEC | VF_RED
    mov eax, r12d
    call vent
    test dword [rax], VF_EXIT2
    jnz .no
.red:
    ; r12d = node rantai
    ND r13, r12d
    movzx ecx, byte [r13 + N_OP]
    cmp ecx, O_ADD
    je .red_ok
    cmp ecx, O_SUB
    jne .no
.red_ok:
    mov ecx, [r13 + N_RG]
    cmp ecx, [rbx + N_RG]
    jne .no
    mov eax, r12d
    call vent
    mov ecx, [rax]
    test ecx, VF_LIVE
    jz .no
    cmp dword [rax + VE_USE], 1
    jne .no
    or ecx, VC_VEC | VF_RED
    mov [rax], ecx
    mov eax, [r13 + N_A]
    call strip
    cmp eax, esi
    je .p3_l
    mov r14d, eax
    call .red_next
    test eax, eax
    jnz .red_go
    cmp byte [r13 + N_OP], O_ADD
    jne .no
    mov eax, [r13 + N_B]
    call strip
    cmp eax, esi
    je .p3_l
    mov r14d, eax
    call .red_next
    test eax, eax
    jz .no
.red_go:
    mov r12d, r14d
    mov eax, r12d
    call vent
    test dword [rax], VF_EXIT
    jnz .no
    jmp .red

    ; kelas sisanya, diulang sampai diem
.p4:
    mov dword [L(0)], 12
.p4_again:
    dec dword [L(0)]
    js .no
    xor r15d, r15d
    mov esi, [vx_mark]
.p4_l:
    call vstep
    je .p4_end
    movzx ecx, byte [rbx + N_OP]
    cmp ecx, O_PI
    je .p4_l
    cmp ecx, O_ARG
    jae .p4_l
    cmp ecx, O_CONST
    je .p4_l
    mov eax, esi
    call vent
    mov rdi, rax
    mov ecx, [rdi]
    test ecx, VF_LIVE
    jz .p4_l
    test ecx, VF_RED
    jnz .p4_l
    cmp byte [rbx + N_OP], O_PHI
    jne .p4_go
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    je .p4_l
.p4_go:
    call .classify
    test eax, eax
    jz .p4_l
    mov ecx, [rdi]
    mov edx, ecx
    and edx, VC_CLASS
    cmp eax, edx
    je .p4_l
    ; cuma boleh naik
    test edx, edx
    jz .p4_set
    mov eax, VC_VEC
    cmp edx, VC_VEC
    je .p4_l
.p4_set:
    and ecx, ~VC_CLASS
    or ecx, eax
    mov [rdi], ecx
    mov r15d, 1
    jmp .p4_l
.p4_end:
    test r15d, r15d
    jnz .p4_again

    ; dicek satu-satu, sekalian nyari lebar lajur
    mov dword [L(4)], 1             ; byte per lajur
    mov dword [L(8)], 0             ; ada gunanya?
    mov esi, [vx_mark]
.p5:
    call vstep
    je .p5_done
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_ARG
    jae .p5_eff
    cmp r12d, O_PI
    je .p5
    cmp r12d, O_CONST
    je .p5
    mov eax, esi
    call vent
    mov ecx, [rax]
    test ecx, VF_LIVE
    jz .p5
    mov edi, ecx
    and ecx, VC_CLASS
    jz .no
    cmp ecx, VC_VEC
    jne .p5
    mov dword [L(8)], 1
    test edi, VF_RED
    jnz .p5_red
    mov eax, esi
    call .fit
    cmp r12d, O_LOAD
    je .p5_load
    cmp r12d, O_PHI
    je .p5_phi
    cmp r12d, O_CMP
    je .p5_cmp
    cmp r12d, O_MUL
    je .p5_mul
    cmp r12d, O_NEG
    jb .p5_ab
    je .p5_a
    cmp r12d, O_SAR
    jbe .p5_shift
    cmp r12d, O_SEL
    jne .no
    mov eax, [rbx + N_C]
    call .fit
    mov eax, [rbx + N_B]
    call .fit
    jmp .p5
.p5_mul:
    mov ecx, 2
    call .need
.p5_ab:
    mov eax, [rbx + N_B]
    call .fit
.p5_a:
    mov eax, [rbx + N_A]
    call .fit
    jmp .p5
.p5_shift:
    mov ecx, 2
    call .need
    cmp dword [rbx + N_C], 15
    ja .p5_wide
    cmp r12d, O_SHR
    jne .p5_a
    ND rcx, [rbx + N_A]
    cmp dword [rcx + N_LO], 0
    jge .p5_a
.p5_wide:
    mov ecx, 4
    call .need
    jmp .p5_a
.p5_phi:
    mov edi, [rbx + N_A]
.p5_arg:
    test edi, edi
    jz .p5
    ND rcx, edi
    mov edi, [rcx + N_C]
    mov eax, [rcx + N_A]
    call .fit
    jmp .p5_arg
.p5_load:
    mov eax, [rbx + N_A]
    test eax, eax
    jz .no
    call vclass
    cmp eax, VC_LIN
    jne .no
    mov ecx, [rbx + N_C]
    call el_size
    mov ecx, eax
    call .need
    jmp .p5
.p5_cmp:
    movzx edi, word [rbx + N_AUX]
    cmp edi, C_ULT
    jae .p5_uns
    ; dua-duanya harus muat di rentang yang sama
    ND rcx, [rbx + N_A]
    ND rdx, [rbx + N_B]
    mov r8d, [rcx + N_LO]
    cmp r8d, [rdx + N_LO]
    jle .p5_c1
    mov r8d, [rdx + N_LO]
.p5_c1:
    mov r9d, [rcx + N_HI]
    cmp r9d, [rdx + N_HI]
    jge .p5_c2
    mov r9d, [rdx + N_HI]
.p5_c2:
    push r9
    push r9
    call .fit_r
    pop r9
    pop r9
    cmp edi, C_NE
    jbe .p5
    cmp r9d, 127
    jle .p5
    mov ecx, 2
    call .need
    jmp .p5
.p5_uns:
    cmp edi, C_ULE
    jb .no
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .no
    mov ecx, 4
    call .need
    jmp .p5
.p5_red:
    cmp r12d, O_PHI
    je .p5
    ; yang ditambahin: 0..255 buat lajur 8 bit, 16 bit bertanda buat lajur 16 bit
    mov eax, [rbx + N_B]
    call .is_red
    mov eax, [rbx + N_A]
    jnz .p5_r1
    mov eax, [rbx + N_B]
.p5_r1:
    mov edi, eax
    call .fit
    ND rcx, edi
    cmp dword [rcx + N_LO], 0
    jge .p5
    mov ecx, 2
    call .need
    jmp .p5
.p5_eff:
    je .p5
    cmp r12d, O_IF
    jne .p5_e1
    mov eax, [rbx + N_A]
    cmp eax, [vx_cmp]
    je .p5
.p5_same:
    call vclass
    cmp eax, VC_SAME
    jne .no
    jmp .p5
.p5_e1:
    mov eax, [rbx + N_A]
    cmp r12d, O_DIVCHK
    je .p5_same
    cmp r12d, O_CHECK
    je .p5_same
    cmp r12d, O_STORE
    jne .p5
    mov dword [L(8)], 1
    test eax, eax
    jz .no
    call vclass
    cmp eax, VC_LIN
    jne .no
    ; indexnya ga boleh dari loop yang lebih dalam
    mov ecx, [rcx + N_RG]
    add rcx, [ir]
    mov ecx, [rcx + RG_DEP]
    ND rdx, [vx_mark]
    mov edx, [rdx + N_C]
    add rdx, [ir]
    mov edx, [rdx + N_RG]
    add rdx, [ir]
    cmp ecx, [rdx + RG_DEP]
    ja .no
    mov ecx, [rbx + N_C]
    call el_size
    mov ecx, eax
    call .need
    mov eax, [rbx + N_B]
    call .fit
    ; yang lain di array yang sama harus kena elemen yang sama
    mov eax, [rbx + N_A]
    call strip
    mov r13d, eax
    push rsi
    push rbx
    mov r14, rbx
    mov esi, [vx_mark]
.p5_m:
    call vstep
    je .p5_m_ok
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_STORE
    je .p5_m1
    cmp eax, O_LOAD
    jne .p5_m
    mov eax, esi
    call vent
    test dword [rax], VF_LIVE
    jz .p5_m
.p5_m1:
    mov eax, [rbx + N_C]
    cmp eax, [r14 + N_C]
    jne .p5_m
    mov eax, [rbx + N_D]
    cmp eax, [r14 + N_D]
    jne .p5_m_no
    mov eax, [rbx + N_A]
    test eax, eax
    jz .p5_m_no
    call strip
    cmp eax, r13d
    je .p5_m
.p5_m_no:
    pop rbx
    pop rsi
    jmp .no
.p5_m_ok:
    pop rbx
    pop rsi
    jmp .p5
.p5_done:
    cmp dword [L(8)], 0
    je .no
    mov eax, [L(4)]
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; rantai penjumlahan lanjut ke node r14d? eax = 1 kalo iya
.red_next:
    ND rcx, r14d
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_ADD
    je .rn_ok
    cmp eax, O_SUB
    je .rn_ok
.rn_no:
    xor eax, eax
    ret
.rn_ok:
    mov eax, r14d
    call vent
    test dword [rax], VF_IN
    jz .rn_no
    mov dword [dl_fuel], 60
    mov eax, r14d
    mov edx, esi
    jmp reaches

; node eax bagian dari rantai penjumlahan? nz kalo iya
.is_red:
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .ir_no
    call vent
    test dword [rax], VF_RED
    ret
.ir_no:
    cmp eax, eax
    ret

; lajurnya paling kecil ecx byte
.need:
    cmp ecx, [L(4) + 8]
    jbe .need_r
    mov [L(4) + 8], ecx
.need_r:
    ret
; nilai node eax harus muat di lajur
.fit:
    ND rcx, eax
    mov r8d, [rcx + N_LO]
    mov r9d, [rcx + N_HI]
    mov ecx, 1
    cmp r8d, 0
    jl .fit_neg
    cmp r9d, 255
    jle .fit_go
    jmp .fit_2
.fit_neg:
    cmp r8d, -128
    jl .fit_2
    cmp r9d, 127
    jle .fit_go
.fit_2:
    mov ecx, 2
    cmp r8d, -32768
    jl .fit_4
    cmp r9d, 32767
    jle .fit_go
.fit_4:
    mov ecx, 4
.fit_go:
    cmp ecx, [L(4) + 8]
    jbe .fit_r2
    mov [L(4) + 8], ecx
.fit_r2:
    ret
; sama, jangkauannya di r8d..r9d (dipanggil dengan dua push di atasnya)
.fit_r:
    mov ecx, 1
    cmp r8d, 0
    jl .fr_neg
    cmp r9d, 255
    jle .fr_go
    jmp .fr_2
.fr_neg:
    cmp r8d, -128
    jl .fr_2
    cmp r9d, 127
    jle .fr_go
.fr_2:
    mov ecx, 2
    cmp r8d, -32768
    jl .fr_4
    cmp r9d, 32767
    jle .fr_go
.fr_4:
    mov ecx, 4
.fr_go:
    cmp ecx, [L(4) + 24]
    jbe .fr_r
    mov [L(4) + 24], ecx
.fr_r:
    ret

; kelas node rbx dari operandnya -> eax (0 = belum bisa)
.classify:
    movzx ecx, byte [rbx + N_OP]
    cmp ecx, O_PHI
    je .k_phi
    cmp ecx, O_SEL
    je .k_sel
    cmp ecx, O_LOAD
    je .k_load
    cmp ecx, O_LOADV
    je .k_same
    mov eax, [rbx + N_A]
    call vclass
    test eax, eax
    jz .k_r
    push rax
    movzx eax, byte [rbx + N_OP]
    call op_uses
    test eax, 2
    mov eax, VC_SAME
    jz .k_one
    mov eax, [rbx + N_B]
    call vclass
.k_one:
    pop rcx
    test eax, eax
    jz .k_r
    ; ecx = kelas a, eax = kelas b
    mov edx, ecx
    or edx, eax
    cmp edx, VC_SAME
    je .k_same
    movzx edx, byte [rbx + N_OP]
    cmp edx, O_ADD
    je .k_add
    cmp edx, O_SUB
    jne .k_vec
    cmp ecx, VC_LIN
    jne .k_vec
    cmp eax, VC_SAME
    jne .k_vec
    mov eax, VC_LIN
    ret
.k_add:
    add eax, ecx
    cmp eax, VC_LIN + VC_SAME
    jne .k_vec
    ; urut + sama, tapi bukan beda + ...: 1 + 2 cuma bisa dari dua itu
    mov eax, VC_LIN
    ret
.k_vec:
    mov eax, VC_VEC
.k_r:
    ret
.k_same:
    mov eax, VC_SAME
    ret
.k_load:
    mov eax, [rbx + N_A]
    test eax, eax
    jz .k_same
    call vclass
    cmp eax, VC_LIN
    jae .k_vec
    ret
.k_sel:
    mov eax, [rbx + N_A]
    call vclass
    test eax, eax
    jz .k_r
    cmp eax, VC_SAME
    jne .k_vec
    mov eax, [rbx + N_B]
    call vclass
    test eax, eax
    jz .k_r
    push rax
    mov eax, [rbx + N_C]
    call vclass
    pop rcx
    test eax, eax
    jz .k_r
    cmp eax, ecx
    jne .k_vec
    ret
.k_phi:
    push rsi
    push rdi
    mov esi, [rbx + N_A]
    xor edi, edi
.k_arg:
    test esi, esi
    jz .k_phi_r
    ND rcx, esi
    mov esi, [rcx + N_C]
    mov eax, [rcx + N_A]
    call vclass
    test eax, eax
    jz .k_arg
    test edi, edi
    jz .k_first
    cmp eax, edi
    je .k_arg
    mov edi, VC_VEC
    jmp .k_phi_r
.k_first:
    mov edi, eax
    jmp .k_arg
.k_phi_r:
    mov eax, edi
    pop rdi
    pop rsi
    ret

; ---- ngubahnya

; node simd baru sebelum node r8d. ecx = op, edx = a -> rax = alamat, edx = nomor
vnew:
    push rbx
    push rsi
    push rdi
    push qword [ins_at]
    mov ebx, edx
    mov [ins_at], r8d
    mov esi, r9d
    call nd_raw
    mov [rax + N_A], ebx
    mov [rax + N_RG], esi
    mov ecx, [vx_fl]
    mov [rax + N_FL], cl
    call nd_link
    pop rcx
    mov [ins_at], ecx
    pop rdi
    pop rsi
    pop rbx
    ret

; tempat persis sesudah node ecx: r8d = node berikutnya, r9d = regionnya
vafter:
    ND rdx, ecx
    mov r9d, [rdx + N_RG]
.l:
    movzx eax, byte [rdx + N_OP]
    mov r8d, [rdx + N_NEXT]
    ND rdx, r8d
    cmp eax, O_PHI
    jne .r
    cmp byte [rdx + N_OP], O_PHI
    je .l
.r:
    ret

; tempat persis sebelum loopnya
vbefore:
    push rcx
    mov ecx, [vx_mark]
    call before_loop
    mov r8d, eax
    ND rcx, [vx_mark]
    mov r9d, [rcx + N_RG]
    pop rcx
    ret

; eax = nilai -> eax = node simd yang isinya nilai itu di tiap lajur
FUNC as_vec
    call strip
    mov ebx, eax
    cmp byte [rcx + N_OP], O_CONST
    je .outside
    call vent
    mov rdi, rax
    mov esi, [rdi]
    test esi, VF_IN
    jz .outside
    mov eax, esi
    and eax, VC_CLASS
    cmp eax, VC_VEC
    jne .scalar
    mov eax, [rdi + VE_REF]
    test esi, VF_ALIAS
    jnz .r
    test esi, VF_MASK
    jnz .mask
    mov eax, ebx
    jmp .r
.mask:
    ; 0 / -1 jadi 0 / 1
    mov r12d, eax
    mov eax, [rdi + VE_VAL]
    test eax, eax
    jnz .r
    mov ecx, r12d
    test esi, VF_INV
    jnz .inv
    call vafter
    mov ecx, O_NEG
    mov edx, r12d
    call vnew
    jmp .keep
.inv:
    mov ecx, 1
    call mk_const
    call as_vec
    mov r13d, eax
    mov ecx, r12d
    call vafter
    mov ecx, O_ADD
    mov edx, r12d
    call vnew
    mov [rax + N_B], r13d
.keep:
    mov [rdi + VE_VAL], edx
    mov eax, edx
    jmp .r
.scalar:
    mov eax, [rdi + VE_VAL]
    test eax, eax
    jnz .r
    mov ecx, ebx
    call vafter
    mov ecx, O_VSPLAT
    mov edx, ebx
    call vnew
    and esi, VC_CLASS
    cmp esi, VC_LIN
    jne .keep
    mov word [rax + N_AUX], 1
    jmp .keep
.outside:
    ; dari luar loop: disebar sekali aja sebelum loopnya
    mov rdi, [vx_out]
    mov ecx, [vx_nout]
.find:
    test ecx, ecx
    jz .new
    cmp [rdi], ebx
    je .found
    add rdi, 8
    dec ecx
    jmp .find
.found:
    mov eax, [rdi + 4]
    jmp .r
.new:
    call vbefore
    mov ecx, O_VSPLAT
    mov edx, ebx
    call vnew
    mov ecx, [vx_nout]
    cmp ecx, VX_OUT
    jae .full
    mov [rdi], ebx
    mov [rdi + 4], edx
    inc dword [vx_nout]
.full:
    mov eax, edx
.r:
    ENDF

; eax = kondisi 0 / 1 -> eax = node topeng 0 / -1, edx = 1 kalo kebalik
FUNC as_mask
    mov ebx, eax
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .value
    call vent
    mov ecx, [rax]
    test ecx, VF_IN
    jz .value
    test ecx, VF_MASK
    jz .value
    mov eax, [rax + VE_REF]
    shr ecx, 8
    and ecx, 1
    mov edx, ecx
    jmp .r
.value:
    mov eax, ebx
    call as_vec
    mov esi, eax
    mov ecx, eax
    call vafter
    mov ecx, O_NEG
    mov edx, esi
    call vnew
    mov eax, edx
    xor edx, edx
.r:
    ENDF

; sama, tapi ga pernah kebalik
FUNC mask_plain
    call as_mask
    test edx, edx
    jz .r
    mov ebx, eax
    mov ecx, -1
    call mk_const
    call as_vec
    mov esi, eax
    mov ecx, ebx
    call vafter
    mov ecx, O_XOR
    mov edx, ebx
    call vnew
    mov [rax + N_B], esi
    mov eax, edx
.r:
    ENDF

; ubah loop di vx_* jadi lajur ecx byte. eax = 1 kalo jadi
FUNC vec_apply, 16
    mov [L(0)], ecx
    call vec_analyze
    test eax, eax
    jz .fail
    cmp eax, [L(0)]
    ja .fail
    mov eax, [L(0)]
    mov [vx_w], eax
    mov ecx, FL_VEC
    cmp eax, 4
    je .w_ok
    mov ecx, FL_VEC | FL_L16
    cmp eax, 2
    je .w_ok
    mov ecx, FL_VEC | FL_L8
.w_ok:
    mov [vx_fl], ecx
    mov ecx, eax
    mov eax, 16
    xor edx, edx
    div ecx
    mov [vx_vf], eax

    mov esi, [vx_mark]
.l:
    call vstep
    je .phis
.again:
    mov eax, esi
    sub eax, [vx_base]
    shr eax, 6
    cmp eax, [vx_lim]
    jae .l                          ; node simd yang baru disisipin
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_STORE
    je .store
    cmp r12d, O_ARG
    jae .l
    cmp r12d, O_PI
    je .l
    cmp r12d, O_CONST
    je .l
    mov eax, esi
    call vent
    mov rdi, rax
    mov r13d, [rdi]
    test r13d, VF_LIVE
    jz .l
    mov eax, r13d
    and eax, VC_CLASS
    cmp eax, VC_VEC
    jne .l
    test r13d, VF_RED
    jnz .red
    mov ecx, [vx_fl]
    or [rbx + N_FL], cl
    cmp r12d, O_CMP
    je .cmp
    cmp r12d, O_SEL
    je .sel
    cmp r12d, O_LOAD
    je .l
    cmp r12d, O_PHI
    je .l
    cmp r12d, O_NEG
    je .neg
    ja .one
    cmp r12d, O_AND
    jb .two
    ; logika dua topeng tetep topeng
    mov eax, [rbx + N_A]
    call .is_mask
    jz .two
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    je .logic_k
    mov eax, [rbx + N_B]
    call .is_mask
    jz .two
    mov eax, [rbx + N_A]
    call mask_plain
    mov [rbx + N_A], eax
    mov eax, [rbx + N_B]
    call mask_plain
    mov [rbx + N_B], eax
    or r13d, VF_MASK
    mov [rdi], r13d
    mov [rdi + VE_REF], esi
    jmp .l
.logic_k:
    ; x ^ 1: topeng yang sama, artinya dibalik
    cmp r12d, O_XOR
    jne .two
    cmp dword [rcx + N_LO], 1
    jne .two
    mov eax, [rbx + N_A]
    call as_mask
    mov [rdi + VE_REF], eax
    xor edx, 1
    shl edx, 8
    or r13d, edx
    or r13d, VF_MASK
    mov [rdi], r13d
    jmp .l
.two:
    mov eax, [rbx + N_B]
    call as_vec
    mov [rbx + N_B], eax
.one:
    mov eax, [rbx + N_A]
    call as_vec
    mov [rbx + N_A], eax
    jmp .l
.neg:
    ; -(0 / 1) itu ya topengnya sendiri
    mov eax, [rbx + N_A]
    call .is_mask
    jz .one
    mov eax, [rbx + N_A]
    call mask_plain
    mov [rdi + VE_REF], eax
    or r13d, VF_ALIAS
    mov [rdi], r13d
    jmp .l
.sel:
    mov eax, [rbx + N_A]
    call as_mask
    mov [rbx + N_A], eax
    test edx, edx
    jz .sel_go
    mov eax, [rbx + N_B]
    mov ecx, [rbx + N_C]
    mov [rbx + N_B], ecx
    mov [rbx + N_C], eax
.sel_go:
    mov eax, [rbx + N_C]
    call as_vec
    mov [rbx + N_C], eax
    mov eax, [rbx + N_B]
    call as_vec
    mov [rbx + N_B], eax
    jmp .l
.cmp:
    or r13d, VF_MASK
    mov [rdi + VE_REF], esi
    movzx r14d, word [rbx + N_AUX]
    mov word [rbx + N_AUX], C_GT
    cmp r14d, C_ULT
    jae .cmp_uns
    cmp r14d, C_NE
    jbe .cmp_eq
    cmp r14d, C_GT
    je .cmp_go
    cmp r14d, C_LE
    je .cmp_inv
    cmp r14d, C_LT
    je .cmp_swap
    ; x >= angka: x > angka - 1, asal masih muat di lajurnya
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .cmp_ge
    mov ecx, [rcx + N_LO]
    mov edx, -128
    cmp dword [vx_w], 1
    je .cmp_lim
    mov edx, -32768
    cmp dword [vx_w], 2
    je .cmp_lim
    mov edx, INT_MIN
.cmp_lim:
    cmp ecx, edx
    je .cmp_ge
    dec ecx
    call mk_const
    mov [rbx + N_B], eax
    jmp .cmp_go
.cmp_ge:
    or r13d, VF_INV
.cmp_swap:
    mov eax, [rbx + N_A]
    mov ecx, [rbx + N_B]
    mov [rbx + N_A], ecx
    mov [rbx + N_B], eax
    jmp .cmp_go
.cmp_eq:
    mov word [rbx + N_AUX], C_EQ
    test r14d, r14d
    jz .cmp_go
.cmp_inv:
    or r13d, VF_INV
.cmp_go:
    mov [rdi], r13d
    jmp .two
.cmp_uns:
    ; tanpa tanda: bit atas dua-duanya dibalik, sisanya kayak biasa
    cmp r14d, C_ULE
    jne .cmp_u1
    or r13d, VF_INV
.cmp_u1:
    mov [rdi], r13d
    ND rcx, [rbx + N_B]
    mov ecx, [rcx + N_LO]
    add ecx, INT_MIN
    call mk_const
    mov [rbx + N_B], eax
    mov eax, [rbx + N_A]
    call as_vec
    mov r14d, eax
    mov ecx, INT_MIN
    call mk_const
    call as_vec
    mov r15d, eax
    mov ecx, O_XOR
    mov edx, r14d
    mov r8d, esi
    mov r9d, [rbx + N_RG]
    call vnew
    mov [rax + N_B], r15d
    mov [rbx + N_A], edx
    mov eax, [rbx + N_B]
    call as_vec
    mov [rbx + N_B], eax
    jmp .l
.red:
    ; penampungnya selalu lajur 32 bit
    or byte [rbx + N_FL], FL_VEC
    cmp r12d, O_PHI
    je .red_phi
    mov eax, [rbx + N_B]
    call .in_red
    jz .red_b
    ; penampungnya di kanan
    mov eax, [rbx + N_A]
    mov ecx, [rbx + N_B]
    mov [rbx + N_A], ecx
    mov [rbx + N_B], eax
.red_b:
    mov eax, [rbx + N_A]
    call strip
    mov [rbx + N_A], eax
    mov eax, [rbx + N_B]
    call as_vec
    mov [rbx + N_B], eax
    cmp dword [vx_w], 4
    je .l
    xor ecx, ecx
    cmp r12d, O_SUB
    jne .red_acc
    inc ecx
.red_acc:
    mov byte [rbx + N_OP], O_VACC
    mov [rbx + N_AUX], cx
    jmp .l
.red_phi:
    ND r14, [rbx + N_A]
    mov eax, [r14 + N_A]
    mov [rdi + VE_REF], eax
    xor ecx, ecx
    call mk_const
    call as_vec
    mov [r14 + N_A], eax
    ND r14, [r14 + N_C]
    mov eax, [r14 + N_A]
    call strip
    mov [r14 + N_A], eax
    jmp .l
.store:
    mov ecx, [vx_fl]
    or [rbx + N_FL], cl
    mov eax, [rbx + N_B]
    call as_vec
    mov [rbx + N_B], eax
    jmp .l

    ; phi dibelakangin: isinya bisa dari node yang letaknya sesudah dia
.phis:
    mov esi, [vx_mark]
.ph:
    call vstep
    je .steps
    cmp byte [rbx + N_OP], O_PHI
    jne .ph
    mov eax, esi
    call vent
    mov ecx, [rax]
    test ecx, VF_LIVE
    jz .ph
    test ecx, VF_RED
    jnz .ph
    mov edx, ecx
    and edx, VC_CLASS
    cmp edx, VC_VEC
    je .ph_vec
    ; counter dan temannya: naiknya sekarang langsung sebanyak lajur
    cmp edx, VC_LIN
    jne .ph
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    jne .ph
    mov ecx, [vx_vf]
    call mk_const
    mov r12d, eax
    mov ecx, O_ADD
    mov edx, esi
    mov r8d, [vx_cmp]
    ND rax, r8d
    mov r9d, [rax + N_RG]
    call vnew
    mov byte [rax + N_FL], 0
    mov [rax + N_B], r12d
    ND r13, [rbx + N_A]
    ND r13, [r13 + N_C]
    mov [r13 + N_A], edx
    ND rcx, [vx_mark]
    cmp [rcx + N_C], esi
    jne .ph
    ND rcx, [vx_cmp]
    mov [rcx + N_A], edx
    jmp .ph
.ph_vec:
    mov edi, [rbx + N_A]
.ph_arg:
    test edi, edi
    jz .ph
    ND r12, edi
    mov edi, [r12 + N_C]
    mov eax, [r12 + N_A]
    call as_vec
    mov [r12 + N_A], eax
    jmp .ph_arg
.steps:
    ND rcx, [vx_mark]
    mov eax, [vx_vf]
    mov [rcx + N_D], eax
    mov eax, 1
    jmp .r
.fail:
    xor eax, eax
.r:
    ENDF
; node eax topeng? nz kalo iya
.is_mask:
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .im_no
    call vent
    test dword [rax], VF_MASK
    ret
.im_no:
    cmp eax, eax
    ret
.in_red:
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .im_no
    call vent
    test dword [rax], VF_RED
    ret

; sesudah loopnya ditutup (frame rbx): nilai yang dipake di luar diambil dari lajur terakhir,
; penampung penjumlahan dijumlahin semua lajurnya
FUNC vec_exit, 16
    xor r12d, r12d
.slot:
    cmp r12d, [rbx + CF_N]
    jae .r
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov r13d, [rax + r12 * 4]
    mov eax, [vx_edge]
    add rax, [ir]
    mov r14d, [rax + r12 * 4 + EG_VALS]
    inc r12d
    VARP rax, r13d
    cmp dword [rax + VR_ALEN], 0
    jne .slot
    test r14d, r14d
    jz .slot
    mov eax, r14d
    call strip
    mov r15d, eax
    cmp byte [rcx + N_OP], O_CONST
    je .slot
    call vent
    mov edi, [rax]
    test edi, VF_IN
    jz .slot
    mov eax, edi
    and eax, VC_CLASS
    cmp eax, VC_LIN
    jb .slot
    mov rcx, [cur]
    mov ecx, [rcx + r13 * 4]
    mov [L(0)], ecx
    ND rsi, ecx
    cmp eax, VC_LIN
    je .lin
    test edi, VF_RED
    jnz .red
    mov ecx, [vx_fl]
    or [rsi + N_FL], cl
    mov eax, r14d
    call as_vec
    ND rcx, [rsi + N_A]
    mov [rcx + N_A], eax
    mov ecx, O_VLAST
    call nd_new
    mov ecx, [L(0)]
    mov [rax + N_A], ecx
    mov ecx, [rsi + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, [rsi + N_HI]
    mov [rax + N_HI], ecx
    mov eax, edx
    jmp .set
.lin:
    mov ecx, [vx_vf]
    dec ecx
    call mk_const
    mov r8d, eax
    mov edx, [L(0)]
    jmp .sum
.red:
    or byte [rsi + N_FL], FL_VEC
    ND rcx, [rsi + N_A]
    mov [rcx + N_A], r15d
    mov ecx, O_VSUM
    call nd_new
    mov ecx, [L(0)]
    mov [rax + N_A], ecx
    mov [L(0)], edx
    ; nilai awalnya disimpen di catatan phi-nya
    mov eax, r15d
    call .red_init
    mov edx, eax
    mov r8d, [L(0)]
.sum:
    mov eax, [rsi + N_LO]
    mov [mk_lo], eax
    mov eax, [rsi + N_HI]
    mov [mk_hi], eax
    xor r9d, r9d
    mov ecx, O_ADD
    call mk_r
.set:
    mov rcx, [cur]
    mov [rcx + r13 * 4], eax
    jmp .slot
.r:
    ENDF
; telusuri rantai penjumlahan node eax sampai phi-nya -> eax = nilai awalnya
.red_init:
    ND rcx, eax
    cmp byte [rcx + N_OP], O_PHI
    je .ri_r
    mov eax, [rcx + N_A]
    jmp .red_init
.ri_r:
    call vent
    mov eax, [rax + VE_REF]
    ret
