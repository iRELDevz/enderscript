; nilai yang menjalar: tiap putaran butuh hasil putaran sebelumnya, tapi tetep bisa selebar simd.
;
;   x = max(x + k, t)   (min juga, sama yang di-reset: c ? r : max(x + k, t))
;   x = x + t           (- ^ & | juga), dan x-nya dipake tiap putaran, bukan cuma jumlah akhirnya
;   x = (x + t) & m     m-nya 1, 3, 7, .. 65535, ..: topengnya cukup sekali di ujung
;   g = nilai t punya putaran sebelumnya
;
; buat x: t selebar simd dijalarin dulu antar lajurnya (ke tetangga, loncat dua, terus loncat empat), baru x yang dari
; putaran sebelumnya masuk ke semua lajur. + k-nya dicabut dulu: lajur ke-n dikurangin n * k, jadi tinggal max biasa.
;
; yang di-reset ditebak: r pasti menang lawan yang dibawa. dicek tiap putaran, sekalian angkanya ga kelewat ujung int.
; meleset = langsung keluar sebelum ada yang disimpen, sisanya dikerjain loop biasa dari putaran itu. di tabel
; jarak edit, lcs, dan sebangsanya tebakannya ga pernah meleset
;
; yang dijalarin cuma di avx2. di arm64 cuma empat lajur: nunggu lajur terakhirnya lebih lama dari loop biasa (udah
; diukur), jadi di sana yang kepake cuma g

%define SC_MAX   4
%define SC_N     0              ; node hasilnya
%define SC_PHI   4
%define SC_OP    8              ; O_VMM, O_ADD, O_SUB, ..
%define SC_MIN   12             ; O_VMM: 1 = min
%define SC_K     16
%define SC_T     20
%define SC_C     24             ; kondisi reset, 0 = ga ada
%define SC_INV   28             ; 1 = di-reset pas kondisinya salah
%define SC_R     32             ; isinya pas di-reset
%define SC_M     36             ; topengnya, 0 = ga ada
%define SC_SIZE  64
%define SC_KMAX  0x100000       ; k paling gede
%define SC_TRIP  24             ; putarannya minimal segini

BSS
sc_on    resd 1                 ; 1 = vec_analyze sama vec_apply boleh pakai yang di sini
sc_any   resd 1                 ; ada loop di unit ini yang cuma bisa begini di avx2
sc_n     resd 1
sc_hits  resd 1                 ; berapa phi yang kena
sc_chk   resd 1                 ; berapa yang tebakannya harus dicek
sc_at    resd 1                 ; node hasil yang dicek itu
sc_br    resd 1                 ; lompatan keluarnya, 0 = ga ada yang dicek
sc_ins   resd 1                 ; node baru ditaruh sebelum ini
sc_rg    resd 1
sc_bad   resd 1
sc_k     resd 1
sc_m     resd 1
sc_tab   resb SC_MAX * SC_SIZE
CODE

; phi ecx, nilai buat putaran berikutnya edx. eax = 1 kalo bisa dijalarin, sekalian ditandain
FUNC sc_phi, 40
    mov esi, ecx
    mov r12d, edx
    ND rbx, esi
    ND r13, r12d
    mov eax, esi
    call vent
    mov rdi, rax
    test dword [rdi], VF_EXIT
    jnz .no
    mov eax, r12d
    call vent
    test dword [rax], VF_IN
    jz .no
    mov eax, [r13 + N_RG]
    cmp eax, [rbx + N_RG]
    jne .no
    xor eax, eax
    mov [L(4)], eax                 ; k
    mov [L(20)], eax                ; min?
    mov [L(24)], eax                ; kondisi reset
    mov [L(28)], eax
    mov [L(32)], eax
    mov [sc_k], eax
    mov [sc_m], eax
    ; udah punya phi lain? berarti dua-duanya saling nunggu
    mov eax, r12d
    call vent
    test dword [rax], VF_SCN
    jnz .prev
%ifndef CPU_ARM64
    movzx r14d, byte [r13 + N_OP]
    cmp r14d, O_SEL
    je .mm
    cmp r14d, O_ADD
    je .sum
    cmp r14d, O_SUB
    je .sum
    cmp r14d, O_AND
    jb .prev
    cmp r14d, O_XOR
    ja .prev

    ; x = x + t
.sum:
    mov r15, r13
    call .adds
    jnz .sum_ok
    ; (x + t) & m?
    cmp r14d, O_AND
    jne .prev
    ND rcx, [r13 + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .prev
    mov ecx, [rcx + N_LO]
    cmp ecx, 1
    jl .prev
    mov [sc_m], ecx
    lea eax, [rcx + 1]
    test eax, ecx
    jnz .prev
    mov eax, [r13 + N_A]
    call strip
    mov [L(36)], eax
    mov r15, rcx
    movzx r14d, byte [r15 + N_OP]
    cmp r14d, O_ADD
    je .masked
    cmp r14d, O_SUB
    jne .prev
.masked:
    call .adds
    jz .prev
    mov eax, [L(36)]
    call vent
    cmp dword [rax + VE_USE], 1
    jne .no
    test dword [rax], VF_EXIT
    jnz .no
    mov eax, [r15 + N_RG]
    cmp eax, [rbx + N_RG]
    jne .no
.sum_ok:
    cmp dword [rdi + VE_USE], 1
    jne .no
    cmp dword [sc_m], 0
    jne .mark
    cmp r14d, O_AND
    jae .mark
    ; cuma dijumlahin: yang biasa lebih enteng
    mov eax, r12d
    call vent
    cmp dword [rax + VE_USE], 1
    je .no
    jmp .mark

    ; x = v lawan t ? v : t, v itu x atau x + k. atau itu dibungkus lagi: c ? r : ..
.mm:
    mov [L(36)], r12d
    mov r15, r13
    call .pick
    jnz .picked
    mov eax, [r13 + N_A]
    call strip
    mov [L(24)], eax
    mov eax, [r13 + N_C]
    mov edx, [r13 + N_B]
    mov [L(32)], edx
    call .inner
    jnz .wrapped
    mov dword [L(28)], 1
    mov eax, [r13 + N_B]
    mov edx, [r13 + N_C]
    mov [L(32)], edx
    call .inner
    jz .prev
.wrapped:
    mov eax, [L(36)]
    call vent
    cmp dword [rax + VE_USE], 1
    jne .no
    test dword [rax], VF_EXIT
    jnz .no
    mov eax, [r15 + N_RG]
    cmp eax, [rbx + N_RG]
    jne .no
.picked:
    ; batasnya t itu sendiri
    mov eax, [L(12)]
    cmp eax, [L(16)]
    jne .no
    mov eax, [L(0)]
    call vent
    cmp dword [rax + VE_USE], 1
    jne .no
    ; lebih kecil = min
    and r14d, 1
    mov eax, 1
    sub eax, r14d
    mov [L(20)], eax
    mov eax, [sc_k]
    mov [L(4)], eax
    test eax, eax
    jz .no_k
    ; yang ngejauh dari t ga usah: lama-lama kelewat ujung int
    cmp dword [L(20)], 0
    jne .k_go
    neg eax
.k_go:
    cmp eax, 1
    jl .no
    cmp eax, SC_KMAX
    jg .no
    cmp dword [rdi + VE_USE], 1
    jne .no
    mov eax, [L(8)]
    call vent
    cmp dword [rax + VE_USE], 2
    jne .no
    test dword [rax], VF_EXIT
    jnz .no
    jmp .mm_ok
.no_k:
    cmp dword [rdi + VE_USE], 2
    jne .no
    ; max biasa yang cuma dipake sesudah loop: ada yang lebih enteng
    cmp dword [L(24)], 0
    jne .mm_ok
    mov eax, r12d
    call vent
    cmp dword [rax + VE_USE], 1
    je .no
.mm_ok:
    mov r14d, O_VMM

    ; cocok: dicatet
.mark:
    mov eax, [sc_n]
    cmp eax, SC_MAX
    jae .no
    shl eax, 6
    lea rcx, [sc_tab]
    add rcx, rax
    mov eax, [L(4)]
    or eax, [L(24)]
    test eax, eax
    jz .free
    ; yang dicek satu aja
    cmp dword [sc_chk], 0
    jne .no
    inc dword [sc_chk]
    mov [sc_at], r12d
.free:
    inc dword [sc_n]
    inc dword [sc_hits]
    mov [rcx + SC_N], r12d
    mov [rcx + SC_PHI], esi
    mov [rcx + SC_OP], r14d
    mov eax, [L(20)]
    mov [rcx + SC_MIN], eax
    mov eax, [L(32)]
    mov [rcx + SC_R], eax
    mov eax, [sc_m]
    mov [rcx + SC_M], eax
    mov eax, [L(4)]
    mov [rcx + SC_K], eax
    mov eax, [L(16)]
    mov [rcx + SC_T], eax
    mov eax, [L(24)]
    mov [rcx + SC_C], eax
    mov eax, [L(28)]
    mov [rcx + SC_INV], eax
    or dword [rdi], VC_VEC | VF_SCAN
    mov eax, r12d
    call vent
    or dword [rax], VC_VEC | VF_SCN
    cmp r14d, O_VMM
    je .gone
    cmp dword [sc_m], 0
    je .yes
    mov eax, [L(36)]
    call .dead
    jmp .yes
.gone:
    ; yang udah ketelen di sini ga usah dihitung
    mov eax, [L(0)]
    call .dead
    cmp dword [L(4)], 0
    je .no_v
    mov eax, [L(8)]
    call .dead
.no_v:
    cmp dword [L(24)], 0
    je .yes
    mov eax, [L(36)]
    call .dead
    jmp .yes
%endif

    ; g = nilai putaran sebelumnya: semua yang make g letaknya sesudah nilai barunya
.prev:
    cmp byte [r13 + N_OP], O_PHI
    je .no
    mov [L(0)], esi
    mov esi, [vx_mark]
.pv:
    call vstep
    je .no
    mov eax, esi
    mov ecx, [L(0)]
    call vaff_after.uses
    jnz .no
%ifndef CPU_ARM64
    call .eats
    jz .no
%endif
    cmp esi, r12d
    jne .pv
    or dword [rdi], VC_VEC | VF_PREV
    mov [rdi + VE_REF], r12d
    inc dword [sc_hits]
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
%ifndef CPU_ARM64
; node esi hasil yang dijalarin, dan yang ditelennya make phi L(0)? z kalo iya
.eats:
    lea r14, [sc_tab]
    mov r15d, [sc_n]
.e_l:
    dec r15d
    js .e_no
    cmp [r14 + SC_N], esi
    je .e_it
    add r14, SC_SIZE
    jmp .e_l
.e_it:
    mov eax, [r14 + SC_T]
    call strip
    cmp eax, [L(0) + 8]
    je .e_r
    mov eax, [r14 + SC_R]
    test eax, eax
    jz .e_no
    call strip
    cmp eax, [L(0) + 8]
.e_r:
    ret
.e_no:
    mov eax, 1
    test eax, eax
    ret
.dead:
    call vent
    and dword [rax], ~VF_LIVE
    ret
; node r15 (op-nya r14d) itu phi esi digabung sama yang lain? nz kalo iya, yang lainnya di L(16)
.adds:
    mov eax, [r15 + N_A]
    call strip
    mov edx, [r15 + N_B]
    cmp eax, esi
    je .a_yes
    cmp r14d, O_SUB
    je .a_no
    mov eax, [r15 + N_B]
    call strip
    mov edx, [r15 + N_A]
    cmp eax, esi
    jne .a_no
.a_yes:
    mov [L(16) + 8], edx
    mov eax, 1
    test eax, eax
    ret
.a_no:
    xor eax, eax
    test eax, eax
    ret
; node eax itu phi esi, atau phi esi + angka? eax = nodenya (0 = bukan), angkanya di sc_k
.is_v:
    call strip
    cmp eax, esi
    je .v_r
    cmp byte [rcx + N_OP], O_ADD
    jne .v_no
    push rax
    push rcx
    mov eax, [rcx + N_A]
    call strip
    pop rcx
    cmp eax, esi
    pop rax
    jne .v_no
    ND rcx, [rcx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .v_no
    mov ecx, [rcx + N_LO]
    mov [sc_k], ecx
.v_r:
    ret
.v_no:
    xor eax, eax
    ret
; node eax itu sel yang milih v? nz kalo iya, r15 = alamatnya
.inner:
    call strip
    cmp byte [rcx + N_OP], O_SEL
    jne .p_no
    mov [L(36) + 8], eax
    mov r15, rcx
; sel r15 milih v atau t? nz kalo iya: L(0) = perbandingannya, L(8) = v, L(12) = lawannya, L(16) = t,
; r14d = v dipilih kalo v <r14d> lawannya
.pick:
    mov eax, [r15 + N_A]
    call strip
    cmp byte [rcx + N_OP], O_CMP
    jne .p_no
    mov [L(0) + 8], eax
    movzx r14d, word [rcx + N_AUX]
    cmp r14d, C_LT
    jb .p_no
    cmp r14d, C_GT
    ja .p_no
    push rcx
    push rcx
    mov eax, [rcx + N_A]
    call .is_v
    pop rcx
    pop rcx
    test eax, eax
    jnz .left
    push rcx
    push rcx
    mov eax, [rcx + N_B]
    call .is_v
    pop rcx
    pop rcx
    test eax, eax
    jz .p_no
    mov [L(8) + 8], eax
    push rcx
    push rcx
    mov ecx, r14d
    call cond_swap
    mov r14d, eax
    pop rcx
    pop rcx
    mov eax, [rcx + N_A]
    jmp .limit
.left:
    mov [L(8) + 8], eax
    mov eax, [rcx + N_B]
.limit:
    call strip
    mov [L(12) + 8], eax
    mov eax, [r15 + N_B]
    call strip
    mov edx, [r15 + N_C]
    cmp eax, [L(8) + 8]
    je .arm
    mov eax, [r15 + N_C]
    call strip
    cmp eax, [L(8) + 8]
    jne .p_no
    xor r14d, 1
    mov edx, [r15 + N_B]
.arm:
    mov eax, edx
    call strip
    mov [L(16) + 8], eax
    mov eax, 1
    test eax, eax
    ret
.p_no:
    xor eax, eax
    test eax, eax
    ret
%endif

; loop vx_* yang udah lolos vec_analyze beneran boleh? eax = 1 kalo iya
FUNC sc_good
    cmp dword [sc_hits], 0
    je .no
    xor r12d, r12d                  ; yang dicek udah lewat?
    mov esi, [vx_mark]
.l:
    call vstep
    je .nodes_ok
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_LOOP
    je .no
    cmp eax, O_IF
    je .if
    cmp eax, O_STORE
    je .store
    cmp esi, [sc_at]
    jne .l
    inc r12d
    jmp .l
.if:
    mov eax, [rbx + N_A]
    cmp eax, [vx_cmp]
    je .l
    jmp .no
.store:
    ; tebakannya dicek sebelum ada yang disimpen
    cmp dword [sc_chk], 0
    je .l
    test r12d, r12d
    jnz .l
    jmp .no
.nodes_ok:
    cmp dword [sc_chk], 0
    je .yes
    ; keluar di tengah: yang dipake sesudahnya jangan yang cuma lajur pertamanya kehitung
    mov rbx, [vx_frame]
    mov eax, [vx_edge]
    add rax, [ir]
    mov rdi, rax
    xor r12d, r12d
.slot:
    cmp r12d, [rbx + CF_N]
    jae .yes
    mov eax, [rdi + r12 * 4 + EG_VALS]
    inc r12d
    test eax, eax
    jz .slot
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .slot
    call vent
    mov eax, [rax]
    test eax, VF_IN
    jz .slot
    and eax, VC_CLASS
    cmp eax, VC_LIN
    je .no
    cmp eax, VC_REV
    je .no
    jmp .slot
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; loop vx_* barusan diputusin biasa aja (entri rcx), carry udah jalan. bisa dijalarin? rencananya diganti
FUNC sc_plan
    mov r12, rcx
    ND rax, [vx_mark]
    ND rax, [rax + N_A]
    cmp dword [rax + N_HI], SC_TRIP
    jl .r
    mov dword [sc_on], 1
    call vec_analyze
    mov dword [sc_on], 0
    cmp eax, 4
    jne .r
    mov eax, 4
%ifdef AVX2
    ; sse2 ga punya max 32 bit: kemahalan. tapi unitnya jadi butuh versi avx2
    cmp dword [vec_max], 32
    je .wide
    mov dword [sc_any], 1
    jmp .r
.wide:
    mov eax, 8
%endif
    mov [r12 + PT_LO], eax
    mov dword [r12 + PT_HI], 4 | (3 << 8)
    mov dword [r12 + PT_CNT], 1
    mov dword [pl_new], 1
.r:
    ENDF

%ifndef CPU_ARM64
; node simd baru di sc_ins: op ecx, aux r9d, a edx, b r8d -> eax
sc_new:
    push r8
    push r9
    mov r8d, [sc_ins]
    mov r9d, [sc_rg]
    call vnew
    pop rcx
    mov [rax + N_AUX], cx
    pop rcx
    mov [rax + N_B], ecx
    mov eax, edx
    ret

; angka ecx di semua lajur -> eax
sc_num:
    call mk_const
    jmp as_vec

; 0 1 2 3 .. (edx = 1) atau 0 -1 -2 .. (2) -> eax
sc_iota:
    push rdx
    xor ecx, ecx
    call mk_const
    pop rcx
    mov edx, eax
    call vspread
    mov eax, edx
    ret

; hasil sementara r14d digabung sama eax pakai op-nya entri r13 -> r14d
sc_join:
    mov r8d, eax
    mov ecx, [r13 + SC_OP]
    xor r9d, r9d
    cmp ecx, O_VMM
    jne .op
    mov r9d, 2
    add r9d, [r13 + SC_MIN]
    jmp .go
.op:
    cmp ecx, O_SUB
    jne .go
    mov ecx, O_ADD
.go:
    mov edx, r14d
    call sc_new
    mov r14d, eax
    ret

; node ecx (VF_SCN) diganti bentuk simdnya
FUNC sc_apply, 32
    mov r12d, ecx
    mov [sc_ins], ecx
    ND rax, ecx
    mov eax, [rax + N_RG]
    mov [sc_rg], eax
    lea r13, [sc_tab]
.find:
    cmp [r13 + SC_N], r12d
    je .found
    add r13, SC_SIZE
    jmp .find
.found:
    mov eax, [r13 + SC_T]
    call as_vec
    mov r14d, eax
    mov eax, [r13 + SC_C]
    test eax, eax
    jz .based
    ; yang di-reset isinya r
    call as_mask
    xor edx, [r13 + SC_INV]
    mov [L(20)], eax
    mov [L(24)], edx
    mov eax, [r13 + SC_R]
    call as_vec
    mov edi, eax
    cmp dword [L(24)], 0
    je .pick
    xchg edi, r14d
.pick:
    mov ecx, O_SEL
    mov edx, [L(20)]
    mov r8d, edi
    xor r9d, r9d
    call sc_new
    ND rcx, eax
    mov [rcx + N_C], r14d
    mov r14d, eax
.based:
    mov edi, [r13 + SC_PHI]
    mov ecx, [r13 + SC_K]
    test ecx, ecx
    jz .flat
    ; lajur ke-n dikurangin n * k
    mov edx, 1
    cmp ecx, 0
    jg .up
    inc edx
    neg ecx
.up:
    mov [L(0)], ecx
    call sc_iota
    mov [L(4)], eax
    cmp dword [L(0)], 1
    je .ramp
    mov ecx, [L(0)]
    call sc_num
    mov r15d, eax
    call vbefore
    mov ecx, O_MUL
    mov edx, [L(4)]
    call vnew
    mov [rax + N_B], r15d
    mov [L(4)], edx
.ramp:
    mov ecx, O_SUB
    mov edx, r14d
    mov r8d, [L(4)]
    xor r9d, r9d
    call sc_new
    mov r14d, eax
    mov ecx, [r13 + SC_K]
    call sc_num
    mov r8d, eax
    mov ecx, O_ADD
    mov edx, edi
    xor r9d, r9d
    call sc_new
    mov edi, eax
.flat:
    mov [L(8)], r14d                ; t, buat ngecek tebakannya

    mov eax, [r13 + SC_OP]
    cmp eax, O_ADD
    je .sums
    cmp eax, O_SUB
    je .sums
    cmp eax, O_XOR
    je .sums
    ; max, min, &, |: dihitung dua kali juga sama aja. jadi yang ga kebagian tetangga cukup disalin dari dirinya sendiri
    mov ecx, O_VROT
    mov edx, r14d
    xor r8d, r8d
    mov r9d, RT_SHUF | 0x90         ; 0 0 1 2
    call sc_new
    call sc_join
    mov ecx, O_VROT
    mov edx, r14d
    xor r8d, r8d
    mov r9d, RT_SHUF | 0x54         ; 0 1 1 1
    call sc_new
    call sc_join
%ifdef CPU_X86
    ; registernya dikit: tanpa tabel
    mov ecx, O_VROT
    mov edx, r14d
    xor r8d, r8d
    mov r9d, RT_SHUF | 0xFF
    call sc_new
    mov r8d, eax
    mov ecx, O_VMIX
    mov edx, r14d
    mov r9d, MX_LOW
    call sc_new
    call sc_join
    jmp .carry
%else
    ; 0 1 2 3 3 3 3 3
    mov edx, 1
    call sc_iota
    mov [L(12)], eax
    mov ecx, 3
    call sc_num
    mov r15d, eax
    call vbefore
    mov ecx, O_VMM
    mov edx, [L(12)]
    call vnew
    mov [rax + N_B], r15d
    mov word [rax + N_AUX], 1 | 4 | 8
    mov r8d, edx
    mov ecx, O_VMIX
    mov edx, r14d
    mov r9d, MX_PERM
    call sc_new
    call sc_join
    jmp .carry
%endif
.sums:
    mov ecx, O_VROT
    mov edx, r14d
    xor r8d, r8d
    mov r9d, RT_UP | 4
    call sc_new
    call sc_join
    mov ecx, O_VROT
    mov edx, r14d
    xor r8d, r8d
    mov r9d, RT_UP | 8
    call sc_new
    call sc_join
    mov ecx, O_VROT
    mov edx, r14d
    xor r8d, r8d
    mov r9d, RT_SHUF | 0xFF
    call sc_new
    mov ecx, O_VROT
    mov edx, eax
    xor r8d, r8d
    mov r9d, RT_HALF
    call sc_new
    call sc_join
.carry:
    ; x yang dibawa: lajur terakhirnya disebar
%ifdef CPU_X86
    mov ecx, O_VROT
    xor r8d, r8d
    mov r9d, RT_LAST
%else
    mov ecx, 7
    call sc_num
    mov r8d, eax
    mov ecx, O_VMIX
    mov r9d, MX_PERM
%endif
    mov edx, edi
    call sc_new
    mov edi, eax

    cmp dword [r13 + SC_K], 0
    je .last
    mov eax, edi
    call sc_join
    ; n * k-nya dibalikin
    mov edi, [L(4)]
    mov ecx, O_ADD
    xor r9d, r9d
    jmp .put
.last:
    mov ecx, [r13 + SC_M]
    test ecx, ecx
    jz .whole
    call sc_num
    mov [L(12)], eax
    mov ecx, [r13 + SC_OP]
    mov edx, edi
    mov r8d, r14d
    xor r9d, r9d
    call sc_new
    mov edi, eax
    mov r14d, [L(12)]
    mov ecx, O_AND
    xor r9d, r9d
    jmp .put
.whole:
    mov ecx, [r13 + SC_OP]
    xor r9d, r9d
    cmp ecx, O_VMM
    jne .put
    mov r9d, 2
    add r9d, [r13 + SC_MIN]
.put:
    ND rbx, r12d
    mov [rbx + N_OP], cl
    mov ecx, r9d
    mov [rbx + N_AUX], cx
    mov [rbx + N_A], edi
    mov [rbx + N_B], r14d
    mov dword [rbx + N_C], 0
    mov ecx, [vx_fl]
    or [rbx + N_FL], cl

    mov eax, [r13 + SC_K]
    or eax, [r13 + SC_C]
    test eax, eax
    jz .r
    ; ---- tebakannya bener?
    mov eax, [rbx + N_NEXT]
    mov [sc_ins], eax
    cmp dword [r13 + SC_K], 0
    jne .have
    mov r14d, r12d
.have:
    mov dword [sc_bad], 0
    mov eax, [r13 + SC_C]
    test eax, eax
    jz .range
    ; yang di-reset harus pas r
    mov ecx, O_CMP
    mov edx, r14d
    mov r8d, [L(8)]
    mov r9d, C_EQ
    call sc_new
    mov r15d, eax
    mov eax, [L(20)]
    cmp dword [L(24)], 0
    jne .kept
    ; 0 > -1
    mov r8d, eax
    mov ecx, O_CMP
    mov edx, r15d
    mov r9d, C_GT
    jmp .bad
.kept:
    mov edx, eax
    mov ecx, O_OR
    mov r8d, r15d
    xor r9d, r9d
    call sc_new
    mov r15d, eax
    xor ecx, ecx
    call sc_num
    mov r8d, eax
    mov ecx, O_CMP
    mov edx, r15d
    mov r9d, C_EQ
.bad:
    call sc_new
    mov [sc_bad], eax
.range:
    mov ecx, [r13 + SC_K]
    test ecx, ecx
    jz .any
    ; min: t - n * k ga boleh deket INT_MAX. max kebalikannya
    shl ecx, 4
    mov eax, INT_MAX
    cmp dword [r13 + SC_MIN], 0
    jne .edge
    mov eax, INT_MIN
.edge:
    sub eax, ecx
    mov ecx, eax
    mov [L(16)], ecx
    call sc_num
    mov r15d, eax
    mov edx, [L(8)]
    call .beyond
    ; x sebelum putaran pertama udah ketauan jangkauannya?
    ND rcx, [r13 + SC_PHI]
    ND rcx, [rcx + N_A]
    ND rcx, [rcx + N_A]
    cmp byte [rcx + N_OP], O_VSPLAT
    jne .first
    ND rcx, [rcx + N_A]
.first:
    mov eax, [L(16)]
    cmp dword [r13 + SC_MIN], 0
    je .first_max
    cmp [rcx + N_HI], eax
    jle .any
    jmp .first_chk
.first_max:
    cmp [rcx + N_LO], eax
    jge .any
.first_chk:
    mov edx, [r13 + SC_PHI]
    call .beyond
.any:
    push qword [ins_at]
    push qword [rg_cur]
    mov eax, [sc_ins]
    mov [ins_at], eax
    mov eax, [sc_rg]
    mov [rg_cur], eax
    mov ecx, [sc_bad]
    mov edx, [vx_mark]
    mov r8d, C_NE
    call ln_any
    mov [sc_br], eax
    pop rcx
    mov [rg_cur], ecx
    pop rcx
    mov [ins_at], ecx
    ; nilai yang keluar dari situ: yang dibawa masuk ke putaran ini. yang ga dibawa pasti diisi ulang sama loop sisanya
    mov rcx, [vx_frame]
    mov edx, [sc_br]
    call edge_new
    mov rdi, rax
    mov rbx, [vx_frame]
    mov eax, [vx_edge]
    add rax, [ir]
    mov rsi, rax
    xor r12d, r12d
.slot:
    cmp r12d, [rbx + CF_N]
    jae .r
    mov r14d, [rsi + r12 * 4 + EG_VALS]
    test r14d, r14d
    jz .fill_slot
    mov eax, r14d
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .fill_slot
    call vent
    test dword [rax], VF_IN
    jz .fill_slot
    mov eax, [rbx + CF_PHI]
    add rax, [ir]
    mov r14d, [rax + r12 * 4]
    test r14d, r14d
    jz .zero
    mov eax, r14d
    call vent
    test dword [rax], VF_LIVE
    jnz .fill_slot
.zero:
    xor ecx, ecx
    call mk_const
    mov r14d, eax
.fill_slot:
    mov [rdi + r12 * 4], r14d
    inc r12d
    jmp .slot
.r:
    ENDF
; nilai edx ngelewatin batas r15d: ditambahin ke sc_bad
.beyond:
    mov r8d, r15d
    cmp dword [r13 + SC_MIN], 0
    jne .b_cmp
    mov r8d, edx
    mov edx, r15d
.b_cmp:
    mov ecx, O_CMP
    mov r9d, C_GT
    call sc_new
    mov r8d, eax
    mov edx, [sc_bad]
    test edx, edx
    jz .b_put
    mov ecx, O_OR
    xor r9d, r9d
    call sc_new
.b_put:
    mov [sc_bad], eax
    ret

%endif

; loopnya (frame rbx) udah ditutup marker esi: yang keluar di tengah juga bentuknya simd kalo slotnya simd
FUNC sc_exit
    cmp dword [sc_br], 0
    je .r
    xor r12d, r12d
.slot:
    cmp r12d, [rbx + CF_N]
    jae .r
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov ecx, [rax + r12 * 4]
    inc r12d
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    jne .slot
    mov rax, [cur]
    mov eax, [rax + rcx * 4]
    test eax, eax
    jz .slot
    ND r14, eax
    cmp byte [r14 + N_OP], O_PHI
    jne .slot
    cmp [r14 + N_B], esi
    jne .slot
    ND r15, [r14 + N_A]
    mov edi, [r15 + N_C]
    test edi, edi
    jz .slot
    mov eax, [r15 + N_A]
    call vclass
    cmp eax, VC_VEC
    jne .slot
    ND rdi, edi
    mov eax, [rdi + N_A]
    call strip
    cmp byte [rcx + N_OP], O_PHI
    je .raw
    call as_vec
.raw:
    mov [rdi + N_A], eax
    jmp .slot
.r:
    ENDF
