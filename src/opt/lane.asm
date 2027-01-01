; loop luar yang loop dalamnya berenti di waktu beda-beda (gcd, collatz, mandelbrot) tetep bisa jadi simd:
; tiap lajur punya topeng, 1 = masih jalan. if dibuka jadi pilih-pilih, break cuma matiin topengnya,
; terus loop dalamnya baru selesai kalo topeng semua lajur udah mati. nilai lajur yang udah selesai
; ditahan sampai yang lain nyusul.
;
; loop pencarian (if ..: break, selain itu ga ngubah apa-apa) beda lagi: selebar simd dicek sekaligus, kalo ada
; yang kena langsung keluar, terus versi biasanya ngulang dari situ. jadi yang diitung di sini cuma
; ada yang kena apa ga. nyimpen ke array boleh asal sesudah semua break-nya (insertion sort): baru disimpen
; kalo pasti ga ada yang kena.
;
; yang diubah di sini masih bentuk biasa (satu nilai per putaran), jadi lajurnya tetep urusan vec.asm

%define LN_MAX   24
%define LN_EX    48

; bingkai yang lagi kebuka
%define FR_KIND  0      ; 1 = if, 2 = loop, 3 = block
%define FR_MARK  4
%define FR_COND  8      ; if: kondisinya. loop: phi topengnya
%define FR_MIN   12     ; topeng pas masuk
%define FR_M1    16     ; if: topeng cabang benar pas masuk. loop: if keluar yang dibiarin
%define FR_M2    20     ; if: topeng cabang salah pas masuk
%define FR_END   24     ; if: topeng di ujung cabang benar. block: gabungan yang keluar
%define FR_FL    28     ; 1 = isinya cuma buat sebagian lajur
%define FR_RG    32     ; loop: region di luarnya

; topeng: 0 = semua lajur, -1 = ga ada yang nyampe sini, sisanya node 0 / 1
%define LV_VARY  0x100000       ; isinya beda tiap lajur
%define LV_DIV   0x200000       ; loop / block: lajurnya keluar sendiri-sendiri
%define LV_KEEP  0x400000       ; endif dari if yang dibiarin
%define LV_MASK  0x800000       ; dihitung pas sebagian lajur mati

BSS
ln_mode  resd 1                 ; 1 = loop dalamnya bertopeng, 2 = pencarian
ln_out   resd 1                 ; pencarian: topeng yang keluar
ln_br    resd 1                 ; pencarian: br-nya
ln_tail  resd 1                 ; if di ujung loopnya
ln_on    resd 1                 ; > 0: lagi ngebangun isi loop yang mau dibikin bertopeng
ln_dirty resd 1                 ; 1 = ir-nya udah dibongkar buat nyoba, unitnya harus diulang
ln_fp    resd 1
ln_msk   resd 1                 ; berapa bingkai yang isinya cuma buat sebagian lajur
ln_inf   resd 1                 ; 1 = ada while yang bisa ga kelar, 2 = ada yang bisa error. dua-duanya: urutannya ketauan
ln_m     resd 1                 ; topeng sekarang
ln_rg    resd 1                 ; region sekarang
ln_arg   resd 1                 ; arg pertama dari deretan arg yang lagi dilewatin
ln_lo    resd 1
ln_hi    resd 1
ln_nex   resd 1
ln_ex    resd LN_EX * 2         ; phi keluar, nilainya
jn_vary  resd 1
jn_cond  resd 1
ln_fr    resb LN_MAX * 64
CODE

; ecx = jenis, edx = marker -> rax = bingkai baru (nol semua), 0 kalo kedaleman
ln_push:
    mov eax, [ln_fp]
    cmp eax, LN_MAX
    jae .full
    inc dword [ln_fp]
    shl eax, 6
    lea r8, [ln_fr]
    add rax, r8
    ZERO8 rax + 8
    ZERO8 rax + 16
    ZERO8 rax + 24
    ZERO8 rax + 32
    mov [rax + FR_KIND], ecx
    mov [rax + FR_MARK], edx
    ret
.full:
    xor eax, eax
    ret

; -> rax = bingkai paling atas
ln_top:
    mov eax, [ln_fp]
    dec eax
    shl eax, 6
    lea r8, [ln_fr]
    add rax, r8
    ret

; eax = node -> eax = 1 kalo isinya beda tiap lajur
ln_vary:
    test eax, eax
    jz .no
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .no
    call vent
    test dword [rax], LV_VARY
    jz .no
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; if ecx isinya cuma keluar loop? eax = br-nya (0 = bukan), edx = endif-nya
ln_grp:
    ND rdx, ecx
.a:
    mov eax, [rdx + N_NEXT]
    ND rdx, eax
    movzx ecx, byte [rdx + N_OP]
    cmp ecx, O_PI
    je .a
    cmp ecx, O_ARG
    je .a
    cmp ecx, O_BR
    jne .no
    mov r8d, eax
.else:
    ND rdx, [rdx + N_NEXT]
    movzx ecx, byte [rdx + N_OP]
    cmp ecx, O_PI
    je .else
    cmp ecx, O_ELSE
    jne .no
.b:
    mov eax, [rdx + N_NEXT]
    ND rdx, eax
    movzx ecx, byte [rdx + N_OP]
    cmp ecx, O_PI
    je .b
    cmp ecx, O_ARG
    je .b
    cmp ecx, O_ENDIF
    jne .no
    mov edx, eax
    mov eax, r8d
    ret
.no:
    xor eax, eax
    ret

; phi sesudah loop ecx buat slot edx, yang beneran kepake -> eax (0 = ga ada)
ln_exit:
    cmp edx, -1
    je .no
    ND rax, ecx
    ND rax, [rax + N_B]
.l:
    mov ecx, [rax + N_NEXT]
    ND rax, ecx
    cmp byte [rax + N_OP], O_PHI
    jne .no
    cmp [rax + N_D], edx
    jne .l
    mov eax, ecx
    push rcx
    call vent
    pop rcx
    test dword [rax], VF_LIVE
    jz .no
    mov eax, ecx
    ret
.no:
    xor eax, eax
    ret

; phi di kepala loop ecx buat slot edx -> eax (0 = ga ada)
ln_head:
    cmp edx, -1
    je .no
    ND rax, ecx
.l:
    mov ecx, [rax + N_NEXT]
    ND rax, ecx
    cmp byte [rax + N_OP], O_PHI
    jne .no
    cmp [rax + N_D], edx
    jne .l
    mov eax, ecx
    ret
.no:
    xor eax, eax
    ret

; arg ecx punya lompatan edx? z kalo iya
ln_owns:
    cmp ecx, edx
    je .r
    ND rax, ecx
    movzx r8d, byte [rax + N_OP]
    mov ecx, [rax + N_NEXT]
    cmp r8d, O_ARG
    je ln_owns
    cmp r8d, O_PI
    je ln_owns
.r:
    ret

; semua nilai yang keluar loop ecx lewat br edx sama persis kayak nilai buat putaran berikutnya? eax = 1 kalo iya
FUNC ln_same
    mov r12d, ecx
    mov r13d, edx
    ND rsi, ecx
.l:
    mov ebx, [rsi + N_NEXT]
    ND rsi, ebx
    cmp byte [rsi + N_OP], O_PHI
    jne .yes
    mov ecx, r12d
    mov edx, [rsi + N_D]
    call ln_exit
    test eax, eax
    jz .l
    ND rcx, [rsi + N_A]
    ND rcx, [rcx + N_C]
    mov edx, [rcx + N_A]
    push rdx
    push rdx
    ND rdi, eax
    mov edi, [rdi + N_A]
.arg:
    test edi, edi
    jz .none
    mov ecx, edi
    mov edx, r13d
    call ln_owns
    je .found
    ND rdi, edi
    mov edi, [rdi + N_C]
    jmp .arg
.none:
    pop rax
    pop rax
    jmp .l
.found:
    ND rdi, edi
    mov eax, [rdi + N_A]
    call strip
    mov edi, eax
    pop rax
    pop rax
    call strip
    cmp eax, edi
    je .l
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF

; loop vx_* bisa dibikin bertopeng? eax = 1 kalo bisa. di sini belum ngubah apa-apa
FUNC ln_check, 32
    call vx_scan
    test eax, eax
    jz .no
    mov dword [L(0)], 20
    mov dword [L(4)], 0             ; 1 = tinggal ngecek
.pass:
    xor eax, eax
%ifdef CPU_ARM64
    mov [L(24)], eax                ; yang dibagi angka tetap
    mov [L(28)], eax                ; 1 = ada dua atau lebih
%endif
    mov [L(16)], eax
    mov [L(20)], eax                ; pencarian: udah ada yang disimpen
    mov [ln_fp], eax
    mov [ln_msk], eax
    mov [ln_inf], eax
    mov r14d, eax                   ; loop di dalamnya
    mov r15d, eax                   ; ada yang berubah?
    mov esi, [vx_mark]
.l:
    call vstep
    je .no
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_ARG
    jb .value
    je .l
    cmp r12d, O_IF
    je .if
    cmp r12d, O_ELSE
    je .l
    cmp r12d, O_ENDIF
    je .endif
    cmp r12d, O_LOOP
    je .loop
    cmp r12d, O_ENDLOOP
    je .endloop
    cmp r12d, O_EXIT
    je .exit
    cmp r12d, O_BLOCK
    je .block
    cmp r12d, O_ENDBLK
    je .endif
    cmp r12d, O_BR
    je .br
    ; simpanan sama pengecekan ga boleh jalan buat lajur yang mati
    cmp dword [ln_mode], 2
    jne .alone
    cmp r12d, O_STORE
    jne .no
    cmp dword [ln_fp], 0
    jne .no
    mov dword [L(20)], 1
    jmp .l
.alone:
    cmp dword [ln_msk], 0
    jne .no
    cmp r12d, O_STORE
    je .l
    mov eax, 2
    or eax, [ln_inf]
    mov [ln_inf], eax
    cmp eax, 3
    je .no
    jmp .l

.if:
    cmp dword [ln_fp], 0
    jne .if_in
    mov eax, [rbx + N_A]
    cmp eax, [vx_cmp]
    je .walked
.if_in:
    mov ecx, 1
    mov edx, esi
    call ln_push
    test rax, rax
    jz .no
    mov rdi, rax
    mov eax, [rbx + N_A]
    call ln_vary
    mov [rdi + FR_FL], eax
    inc dword [ln_msk]
    jmp .l
.block:
    mov ecx, 3
    mov edx, esi
    call ln_push
    test rax, rax
    jz .no
    inc dword [ln_msk]
    jmp .l
.endif:
    call ln_top
    mov ecx, [rax + FR_FL]
    mov [jn_vary], ecx
    dec dword [ln_fp]
    dec dword [ln_msk]
    jmp .l
.loop:
    cmp dword [ln_mode], 2
    je .no
    test word [rbx + N_AUX], 4
    jnz .no
    test word [rbx + N_AUX], 2
    jz .loop_go
    mov eax, 1
    or eax, [ln_inf]
    mov [ln_inf], eax
    cmp eax, 3
    je .no
.loop_go:
    inc r14d
    mov ecx, 2
    mov edx, esi
    call ln_push
    test rax, rax
    jz .no
    mov rdi, rax
    mov eax, esi
    call vent
    mov r13, rax
    test dword [r13], LV_DIV
    jnz .loop_div
    ; jalannya bareng, tapi lajur yang mati bisa bikin loopnya ga kelar-kelar
    cmp dword [ln_msk], 0
    je .l
    cmp word [rbx + N_AUX], 0
    jne .loop_set
    ND rcx, [rbx + N_A]
    cmp byte [rcx + N_OP], O_CONST
    je .l
.loop_set:
    or dword [r13], LV_DIV
    mov r15d, 1
.loop_div:
    mov dword [rdi + FR_FL], 1
    inc dword [ln_msk]
    cmp dword [L(4)], 0
    je .l
    ; ada yang beneran dihitung dari putaran sebelumnya? kalo cuma nyari sesuatu, sekali jalan
    ; biasanya sebentar banget atau lama banget, jadi lajurnya banyakan nganggur
    mov rdi, rbx
.st_l:
    mov eax, [rdi + N_NEXT]
    mov [L(12)], eax
    ND rdi, eax
    cmp byte [rdi + N_OP], O_PHI
    jne .no
    call vent
    test dword [rax], VF_LIVE
    jz .st_l
    ND rcx, [rdi + N_A]
    ND rcx, [rcx + N_C]
    mov eax, [rcx + N_A]
    call strip
    mov r13, rcx
    cmp eax, [L(12)]
    je .st_l
    call ln_vary
    test eax, eax
    jz .st_l
    cmp byte [r13 + N_OP], O_ADD
    jne .l
    ND rcx, [r13 + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .l
    mov eax, [r13 + N_A]
    call strip
    cmp eax, [L(12)]
    je .st_l
    jmp .l
.endloop:
    cmp word [rbx + N_AUX], 0
    jne .no
    call ln_top
    mov ecx, [rax + FR_FL]
    sub [ln_msk], ecx
    dec dword [ln_fp]
    jmp .l
.exit:
    ; tiap nilai yang keluar harus punya phi di kepala loopnya
    mov edi, [rbx + N_NEXT]
    xor r13d, r13d
.exit_l:
    ND rax, edi
    cmp byte [rax + N_OP], O_PHI
    jne .l
    mov eax, edi
    call vent
    test dword [rax], VF_LIVE
    jz .exit_n
    inc r13d
    cmp r13d, LN_EX
    jae .no
    ND rax, edi
    mov edx, [rax + N_D]
    mov ecx, [rbx + N_B]
    call ln_head
    test eax, eax
    jnz .exit_n
    ; ga ada phi-nya: ngikutin counter. tiap lajur keluarnya beda-beda, jadi harus balik jadi phi biasa
    ND rcx, edi
    mov ecx, [rcx + N_D]
    ND rdx, [rbx + N_B]
    mov edx, [rdx + N_LO]
    cmp ecx, -1
    je .no
    cmp edx, INT_MIN
    je .no
    lea eax, [rdx + rcx * 4]
    ND rcx, eax
    mov ecx, [rcx]
    test ecx, ecx
    jz .no
    mov dword [L(16)], 1
    cmp dword [L(4)], 2
    jne .exit_n
    add rcx, [pt_tab]
    mov dword [rcx + PT_SAFE], 2
.exit_n:
    ND rax, edi
    mov edi, [rax + N_NEXT]
    jmp .exit_l
.br:
    ; dicari bingkainya, sekalian if apa aja yang dilewatin
    mov edx, [rbx + N_B]
    call ln_top
    xor r8d, r8d                    ; berapa if
    xor r9d, r9d                    ; ada yang kondisinya beda tiap lajur?
    mov ecx, [ln_fp]
.br_l:
    test ecx, ecx
    jz .br_out
    cmp [rax + FR_MARK], edx
    je .br_to
    cmp dword [rax + FR_KIND], 2
    je .no
    or r9d, [rax + FR_FL]
    inc r8d
    cmp dword [rax + FR_KIND], 1
    je .br_up
    add r8d, 99
.br_up:
    sub rax, 64
    dec ecx
    jmp .br_l
.br_out:
    ; keluar dari loop ini sendiri: sesudahnya belum tentu jalan
    cmp dword [ln_mode], 2
    jne .no
    cmp dword [L(20)], 0
    jne .no
    inc r14d
    inc dword [ln_msk]
    jmp .l
.br_to:
    mov [L(8)], r9d
    cmp dword [rax + FR_KIND], 2
    jne .br_div
    ; keluar bareng: if-nya cuma isi break, langsung di badan loopnya
    mov dword [L(8)], 1
    test r9d, r9d
    jnz .br_div
    cmp r8d, 1
    jne .br_div
    call ln_top
    mov ecx, [rax + FR_MARK]
    call ln_grp
    test eax, eax
    jnz .l
.br_div:
    cmp dword [L(8)], 0
    je .l
    mov eax, [rbx + N_B]
    call vent
    test dword [rax], LV_DIV
    jnz .l
    or dword [rax], LV_DIV
    mov r15d, 1
    jmp .l

.value:
    cmp r12d, O_CONST
    je .l
    cmp r12d, O_PI
    je .l
    mov eax, esi
    call vent
    mov rdi, rax
    mov ecx, [rdi]
    test ecx, VF_LIVE
    jz .l
    cmp dword [L(4)], 0
    jne .final
    test ecx, LV_VARY
    jnz .l
    cmp r12d, O_PHI
    je .phi
    mov eax, r12d
    call op_uses
    mov r13d, eax
    test r13d, 1
    jz .v_b
    mov eax, [rbx + N_A]
    call ln_vary
    test eax, eax
    jnz .vary
.v_b:
    test r13d, 2
    jz .v_c
    mov eax, [rbx + N_B]
    call ln_vary
    test eax, eax
    jnz .vary
.v_c:
    test r13d, 4
    jz .l
    mov eax, [rbx + N_C]
    call ln_vary
    test eax, eax
    jz .l
.vary:
    or dword [rdi], LV_VARY
    mov r15d, 1
    jmp .l
.phi:
    mov r13d, [rbx + N_A]
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    jne .phi_arg
    ; punya loop luarnya: beda tiap lajur, kecuali yang ga pernah berubah
    ND rcx, r13d
    ND rcx, [rcx + N_C]
    mov eax, [rcx + N_A]
    call strip
    cmp eax, esi
    je .l
    jmp .vary
.phi_arg:
    test r13d, r13d
    jz .phi_own
    ND rcx, r13d
    mov r13d, [rcx + N_C]
    mov eax, [rcx + N_A]
    call ln_vary
    test eax, eax
    jnz .vary
    jmp .phi_arg
.phi_own:
    mov eax, [rbx + N_B]
    ND rcx, eax
    movzx edx, byte [rcx + N_OP]
    cmp edx, O_ENDIF
    je .phi_if
    cmp edx, O_LOOP
    je .phi_head
    ; exit atau endblk
    mov eax, [rcx + N_B]
    call vent
    test dword [rax], LV_DIV
    jz .l
    jmp .vary
.phi_if:
    cmp dword [jn_vary], 0
    je .l
    jmp .vary
.phi_head:
    ; nilainya ditahan buat lajur yang udah selesai
    call vent
    test dword [rax], LV_DIV
    jz .l
    mov ecx, [rbx + N_B]
    mov edx, [rbx + N_D]
    call ln_exit
    test eax, eax
    jz .l
    jmp .vary

.final:
    cmp dword [ln_mode], 2
    jne .f_go
    ; pencarian: yang berubah tiap putaran cuma counter
    cmp r12d, O_PHI
    jne .f_go
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    jne .f_go
    ND rax, eax
    cmp [rax + N_C], esi
    je .f_go
    test ecx, LV_VARY
    jnz .no
.f_go:
    ; jendela teks: lajur yang udah berenti bisa baca di luar teksnya
    cmp r12d, O_LOAD
    jne .f_mask
    push rcx
    push rcx
    mov ecx, [rbx + N_C]
    call is_win
    pop rcx
    pop rcx
    jnz .no
.f_mask:
    cmp dword [ln_msk], 0
    je .l
    or dword [rdi], LV_MASK
    cmp r12d, O_LOAD
    je .f_load
    cmp r12d, O_DIV
    je .f_div
    cmp r12d, O_MOD
    je .f_div
    cmp r12d, O_GCD
    jne .l
    cmp word [rbx + N_AUX], SH_DIV
    jae .no
    jmp .l
.f_div:
    ; yang tetep di register biasa bisa ketemu pembagi nol
    test ecx, LV_VARY
%ifdef CPU_ARM64
    jnz .f_neon
%else
    jnz .l
%endif
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    je .l
    jmp .no
%ifdef CPU_ARM64
.f_neon:
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .l
    mov ecx, [rcx + N_LO]
    lea eax, [ecx - 1]
    test eax, ecx
    jz .l
    mov eax, [rbx + N_A]
    call strip
    mov ecx, [L(24)]
    mov [L(24)], eax
    test ecx, ecx
    jz .l
    cmp eax, ecx
    je .l
    mov dword [L(28)], 1
    jmp .l
%endif
.f_load:
    ; indexnya harus aman juga buat lajur yang mati
    mov eax, [rbx + N_A]
    test eax, eax
    jz .l
    call strip
    mov rdi, rcx
    call vent
    test dword [rax], LV_MASK
    jnz .no
    VARP rax, [rbx + N_C]
    mov edx, [rax + VR_ALEN]
    mov eax, [rdi + N_LO]
    add eax, [rbx + N_D]
    jo .no
    cmp eax, 1
    jl .no
    mov eax, [rdi + N_HI]
    add eax, [rbx + N_D]
    jo .no
    cmp eax, edx
    jg .no
    jmp .l

.walked:
    test r14d, r14d
    jz .no
    cmp dword [L(4)], 0
    jne .yes
    test r15d, r15d
    jnz .more
    mov dword [L(4)], 1
.more:
    dec dword [L(0)]
    jnz .pass
.no:
    xor eax, eax
    jmp .r
.yes:
%ifdef CPU_ARM64
    ; bagi angka tetap di neon itu enam instruksi yang saling nunggu, lajurnya cuma empat. kalo cuma satu yang
    ; dibagi (jumlah digit), satu-satu lebih kenceng: cpu-nya ngerjain beberapa putaran luar barengan
    cmp dword [ln_mode], 1
    jne .neon_ok
    cmp dword [L(24)], 0
    je .neon_ok
    cmp dword [L(28)], 0
    je .no
.neon_ok:
%endif
    cmp dword [L(16)], 0
    je .ok
    ; semuanya udah cocok kecuali yang ngikutin counter: dibatalin, unitnya diulang
    mov eax, [L(4)]
    mov dword [L(4)], 2
    cmp eax, 2
    jne .pass
    mov dword [pl_again], 1
    jmp .no
.ok:
    mov eax, 1
.r:
    ENDF

; node baru di tempat sekarang: op ecx, edx r8d r9d -> eax = nomor, rdx = alamat
ln_new:
    push rbx
    push rsi
    push rdi
    push rdi
    mov ebx, edx
    mov esi, r8d
    mov edi, r9d
    call nd_new
    mov [rax + N_A], ebx
    mov [rax + N_B], esi
    mov [rax + N_C], edi
    mov dword [rax + N_LO], 0
    mov dword [rax + N_HI], 1
    xchg rax, rdx
    pop rdi
    pop rdi
    pop rsi
    pop rbx
    ret

; topeng ecx dan kondisi edx -> eax
ln_and:
    test ecx, ecx
    jz .b
    cmp ecx, -1
    je .a
    cmp ecx, edx
    je .a
    mov r8d, edx
    mov edx, ecx
    mov ecx, O_AND
    xor r9d, r9d
    jmp ln_new
.a:
    mov eax, ecx
    ret
.b:
    mov eax, edx
    ret

; kebalikan kondisi ecx -> eax
ln_not:
    mov eax, ecx
    call strip
    cmp byte [rcx + N_OP], O_XOR
    jne .new
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .new
    mov eax, [rcx + N_A]
    ret
.new:
    push rax
    mov ecx, 1
    call mk_const
    mov r8d, eax
    pop rdx
    mov ecx, O_XOR
    xor r9d, r9d
    jmp ln_new

; node ecx kebalikannya node edx? z kalo iya
ln_isnot:
    push rcx
    push rdx
    call .one
    pop rcx
    pop rdx
    je .r
.one:
    ; ecx = edx ^ 1?
    ND rax, ecx
    cmp byte [rax + N_OP], O_XOR
    jne .r
    cmp [rax + N_A], edx
    jne .r
    ND rax, [rax + N_B]
    cmp byte [rax + N_OP], O_CONST
.r:
    ret

; topeng ecx atau edx -> eax
FUNC ln_or
    mov ebx, ecx
    mov esi, edx
    xor eax, eax
    test ebx, ebx
    jz .r
    test esi, esi
    jz .r
    mov eax, esi
    cmp ebx, -1
    je .r
    mov eax, ebx
    cmp esi, -1
    je .r
    cmp ebx, esi
    je .r
    ; x atau bukan x
    mov ecx, ebx
    mov edx, esi
    call ln_isnot
    mov eax, 0
    je .r
    ; (p dan x) atau (p dan bukan x) = p
    ND rax, ebx
    ND rdi, esi
    cmp byte [rax + N_OP], O_AND
    jne .new
    cmp byte [rdi + N_OP], O_AND
    jne .new
    mov r12d, [rax + N_A]
    cmp r12d, [rdi + N_A]
    jne .new
    mov ecx, [rax + N_B]
    mov edx, [rdi + N_B]
    call ln_isnot
    jne .new
    mov eax, r12d
    jmp .r
.new:
    mov ecx, O_OR
    mov edx, ebx
    mov r8d, esi
    xor r9d, r9d
    call ln_new
.r:
    ENDF

; kondisi ecx: edx kalo benar, r8d kalo salah -> eax. jangkauan hasilnya ln_lo..ln_hi
FUNC ln_sel, 8
    mov r12d, ecx
    mov r13d, edx
    mov r14d, r8d
    test ecx, ecx
    jz .a
    mov eax, r13d
    call strip
    mov esi, eax
    mov eax, r14d
    call strip
    mov edi, eax
    cmp esi, edi
    je .a
    ; b + x atau b: b ditambah (x atau 0)
    mov ecx, esi
    mov edx, edi
    call .step
    test eax, eax
    jz .other
    mov ebx, eax
    call .is_one
    je .one
    call .zero
    mov r8d, ebx
    mov r9d, eax
    call .pick
    jmp .sum
.one:
    mov eax, r12d
.sum:
    mov r8d, eax
    mov edx, r14d
    mov ecx, r15d
    jmp .set
.other:
    mov ecx, edi
    mov edx, esi
    call .step
    test eax, eax
    jz .plain
    mov ebx, eax
    call .is_one
    je .not
    call .zero
    mov r8d, eax
    mov r9d, ebx
    call .pick
    jmp .sum2
.not:
    mov ecx, r12d
    call ln_not
.sum2:
    mov r8d, eax
    mov edx, r13d
    mov ecx, r15d
.set:
    xor r9d, r9d
    call ln_new
.rng:
    mov ecx, [ln_lo]
    mov [rdx + N_LO], ecx
    mov ecx, [ln_hi]
    mov [rdx + N_HI], ecx
    jmp .r
.plain:
    mov ecx, O_SEL
    mov edx, r12d
    mov r8d, r13d
    mov r9d, r14d
    call ln_new
    jmp .rng
.a:
    mov eax, r13d
.r:
    ENDF
; node ecx = edx + x atau edx - x? eax = x (0 = bukan), r15d = op-nya
.step:
    push rbx
    push rsi
    mov esi, edx
    ND rbx, ecx
    movzx r15d, byte [rbx + N_OP]
    cmp r15d, O_ADD
    je .st_go
    cmp r15d, O_SUB
    jne .st_no
.st_go:
    mov eax, [rbx + N_A]
    call strip
    cmp eax, esi
    mov eax, [rbx + N_B]
    je .st_r
    cmp r15d, O_ADD
    jne .st_no
    call strip
    cmp eax, esi
    mov eax, [rbx + N_A]
    je .st_r
.st_no:
    xor eax, eax
.st_r:
    pop rsi
    pop rbx
    ret
; node ebx angka 1? z kalo iya
.is_one:
    ND rcx, ebx
    cmp byte [rcx + N_OP], O_CONST
    jne .io_r
    cmp dword [rcx + N_LO], 1
.io_r:
    ret
.zero:
    xor ecx, ecx
    jmp mk_const
; topengnya milih r8d atau r9d, salah satunya nol. jangkauannya punya ebx ditambah nol
.pick:
    mov ecx, O_SEL
    mov edx, r12d
    call ln_new
    ND rcx, ebx
    mov r8d, [rcx + N_LO]
    cmp r8d, 0
    jle .pk_lo
    xor r8d, r8d
.pk_lo:
    mov [rdx + N_LO], r8d
    mov r8d, [rcx + N_HI]
    cmp r8d, 0
    jge .pk_hi
    xor r8d, r8d
.pk_hi:
    mov [rdx + N_HI], r8d
    ret

; keluar dari loop edx kalo topeng ecx mati semua (r8d = C_EQ) atau ada yang nyala (C_NE) -> eax = br-nya
FUNC ln_any
    mov r12d, edx
    mov ebx, r8d
    mov edx, ecx
    mov ecx, O_VLAST
    xor r8d, r8d
    xor r9d, r9d
    call ln_new
    mov word [rdx + N_AUX], 2
    mov dword [rdx + N_HI], INT_MAX
    mov r13d, eax
    xor ecx, ecx
    call mk_const
    mov r8d, eax
    mov edx, r13d
    xor r9d, r9d
    mov ecx, O_CMP
    call ln_new
    mov [rdx + N_AUX], bx
    mov edx, eax
    mov ecx, O_IF
    xor r8d, r8d
    xor r9d, r9d
    call ln_new
    mov r13d, eax
    xor ecx, ecx
    call rg_open
    mov ecx, O_BR
    xor edx, edx
    mov r8d, r12d
    xor r9d, r9d
    call ln_new
    mov r14d, eax
    mov ecx, O_ELSE
    xor edx, edx
    xor r8d, r8d
    xor r9d, r9d
    call ln_new
    mov r12d, eax
    ND rcx, r13d
    mov [rcx + N_B], eax
    call rg_close
    mov ecx, r13d
    mov edx, r12d
    call rg_open_else
    mov ecx, O_ENDIF
    xor edx, edx
    xor r8d, r8d
    xor r9d, r9d
    call ln_new
    ND rcx, r12d
    mov [rcx + N_B], eax
    call rg_close
    mov eax, r14d
    ENDF

; loop vx_* yang udah lolos ln_check dibikin bertopeng
FUNC ln_apply, 72
    mov eax, [ins_at]
    mov [L(0)], eax
    mov eax, [rg_cur]
    mov [L(4)], eax
    mov [ln_rg], eax
    xor eax, eax
    mov [ln_fp], eax
    mov [ln_m], eax
    mov [ln_arg], eax
    mov [ln_br], eax
    dec eax
    mov [ln_out], eax
    ND rbx, [vx_mark]
    mov r15d, [rbx + N_NEXT]
.l:
    mov esi, r15d
    ND rbx, esi
    mov r15d, [rbx + N_NEXT]
    mov [ins_at], esi
    mov eax, [ln_rg]
    mov [rg_cur], eax
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_ARG
    je .arg
    cmp r12d, O_ENDLOOP
    je .endloop
    cmp r12d, O_PI
    je .stay
    mov dword [ln_arg], 0
    cmp r12d, O_PHI
    je .phi
    cmp r12d, O_IF
    jb .stay
    je .if
    cmp r12d, O_ELSE
    je .else
    cmp r12d, O_ENDIF
    je .endif
    cmp r12d, O_LOOP
    je .loop
    cmp r12d, O_BLOCK
    je .block
    cmp r12d, O_ENDBLK
    je .endblk
    cmp r12d, O_BR
    je .br
    cmp r12d, O_STORE
    jne .stay
    cmp dword [ln_mode], 2
    jne .stay
    cmp dword [ln_br], 0
    jne .stay
    call .leave
.stay:
    mov eax, [ln_rg]
    mov [rbx + N_RG], eax
    jmp .l

.arg:
    mov eax, esi
    call vent
    mov ecx, [ln_m]
    mov [rax + VE_REF], ecx
    cmp dword [ln_arg], 0
    jne .stay
    mov [ln_arg], esi
    jmp .stay

.phi:
    mov eax, [rbx + N_B]
    ND rcx, eax
    movzx ecx, byte [rcx + N_OP]
    cmp ecx, O_ENDIF
    je .join
    cmp ecx, O_ENDBLK
    jne .stay
.join:
    push rcx
    push rcx
    call vent
    pop rcx
    pop rcx
    test dword [rax], LV_KEEP
    jnz .stay
    mov r12d, ecx
    mov eax, [rbx + N_LO]
    mov [ln_lo], eax
    mov eax, [rbx + N_HI]
    mov [ln_hi], eax
    ; arg pertama, sisanya ditumpuk di atasnya
    mov r13d, [rbx + N_A]
    call .take
    mov r14d, eax
.join_l:
    test r13d, r13d
    jz .join_ok
    mov edi, r13d
    call .take
    cmp r12d, O_ENDIF
    jne .join_m
    mov ecx, [jn_cond]
    mov edx, r14d
    mov r8d, eax
    jmp .join_s
.join_m:
    push rax
    push rax
    mov eax, edi
    call vent
    mov ecx, [rax + VE_REF]
    pop rdx
    pop rdx
    mov r8d, r14d
.join_s:
    call ln_sel
    mov r14d, eax
    jmp .join_l
.join_ok:
    ; phi-nya jadi nama lain dari hasilnya
    mov eax, r14d
    call strip
    mov byte [rbx + N_OP], O_PI
    mov [rbx + N_A], eax
    mov dword [rbx + N_B], 0
    mov eax, [rbx + N_LO]
    mov [rbx + N_C], eax
    mov eax, [rbx + N_HI]
    mov [rbx + N_D], eax
    jmp .stay

.if:
    cmp dword [ln_fp], 0
    jne .if_in
    mov eax, [rbx + N_A]
    cmp eax, [vx_cmp]
    je .done
    jmp .if_open
.if_in:
    call ln_top
    mov rdi, rax
    cmp dword [rdi + FR_KIND], 2
    jne .if_open
    ; keluar loop bareng-bareng: biarin
    mov ecx, esi
    call ln_grp
    test eax, eax
    jz .if_open
    mov r13d, eax
    mov r14d, edx
    ND rcx, eax
    mov eax, [rcx + N_B]
    cmp eax, [rdi + FR_MARK]
    jne .if_open
    mov eax, [rbx + N_A]
    call ln_vary
    test eax, eax
    jnz .if_open
    cmp dword [rdi + FR_FL], 0
    je .if_keep
    ; loopnya bertopeng: cuma yang di ujung, dan nilainya sama kayak buat putaran berikutnya
    ND rcx, r14d
.if_bot:
    ND rcx, [rcx + N_NEXT]
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_PI
    je .if_bot
    cmp eax, O_ARG
    je .if_bot
    cmp eax, O_ENDLOOP
    jne .if_open
    mov ecx, [rdi + FR_MARK]
    mov edx, r13d
    call ln_same
    test eax, eax
    jz .if_open
    mov [rdi + FR_M1], esi
.if_keep:
    mov ecx, [ln_rg]
    mov [rbx + N_RG], ecx
    ND rax, r13d
    ND rax, [rax + N_RG]
    mov [rax + RG_PAR], ecx
    ND rax, r14d
    mov r15d, [rax + N_NEXT]
    ND rax, [rax + N_RG]
    mov [rax + RG_PAR], ecx
    mov eax, r14d
    call vent
    or dword [rax], LV_KEEP
    jmp .l
.if_open:
    mov ecx, 1
    mov edx, esi
    call ln_push
    mov rdi, rax
    mov edx, [rbx + N_A]
    mov [rdi + FR_COND], edx
    mov ecx, [ln_m]
    mov [rdi + FR_MIN], ecx
    call ln_and
    mov [ln_m], eax
    mov [rdi + FR_M1], eax
.drop:
    mov rcx, rbx
    call nd_unlink
    jmp .l
.else:
    call ln_top
    mov rdi, rax
    mov eax, [ln_m]
    mov [rdi + FR_END], eax
    mov ecx, [rdi + FR_COND]
    call ln_not
    mov edx, eax
    mov ecx, [rdi + FR_MIN]
    call ln_and
    mov [ln_m], eax
    mov [rdi + FR_M2], eax
    jmp .drop
.endif:
    call ln_top
    mov rdi, rax
    dec dword [ln_fp]
    mov eax, [rdi + FR_COND]
    mov [jn_cond], eax
    mov ecx, [rdi + FR_END]
    mov edx, [ln_m]
    cmp ecx, [rdi + FR_M1]
    jne .merge
    cmp edx, [rdi + FR_M2]
    jne .merge
    mov eax, [rdi + FR_MIN]
    mov [ln_m], eax
    jmp .drop
.merge:
    cmp ecx, -1
    je .drop
    call ln_or
    mov [ln_m], eax
    jmp .drop
.block:
    mov ecx, 3
    mov edx, esi
    call ln_push
    mov dword [rax + FR_END], -1
    jmp .drop
.endblk:
    call ln_top
    mov ecx, [rax + FR_END]
    dec dword [ln_fp]
    mov edx, [ln_m]
    jmp .merge
.br:
    ; yang keluar loop udah dicatat di arg-nya
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    je .br_out
    call vent
    test dword [rax], VF_IN
    jnz .br_in
.br_out:
    mov ecx, [ln_out]
    mov edx, [ln_m]
    call ln_or
    mov [ln_out], eax
    jmp .br_r
.br_in:
    call ln_top
    mov ecx, [rbx + N_B]
.br_l:
    cmp [rax + FR_MARK], ecx
    je .br_to
    sub rax, 64
    jmp .br_l
.br_to:
    cmp dword [rax + FR_KIND], 3
    jne .br_r
    mov rdi, rax
    mov ecx, [rdi + FR_END]
    mov edx, [ln_m]
    call ln_or
    mov [rdi + FR_END], eax
.br_r:
    mov dword [ln_m], -1
    jmp .drop

.loop:
    mov ecx, 2
    mov edx, esi
    call ln_push
    mov rdi, rax
    mov eax, [ln_m]
    mov [rdi + FR_MIN], eax
    mov eax, [ln_rg]
    mov [rdi + FR_RG], eax
    mov [rbx + N_RG], eax
    mov dword [rbx + N_HI], 0
    ND rcx, [rbx + N_C]
    mov ecx, [rcx + N_RG]
    mov [ln_rg], ecx
    mov [rg_cur], ecx
    add rcx, [ir]
    mov [rcx + RG_PAR], eax
    mov eax, esi
    call vent
    test dword [rax], LV_DIV
    jz .l
    mov dword [rdi + FR_FL], 1
    mov [ins_at], r15d
    mov ecx, O_PHI
    mov edx, 0
    mov r8d, esi
    xor r9d, r9d
    call ln_new
    mov word [rdx + N_AUX], 1
    mov dword [rdx + N_D], -1
    mov [rdi + FR_COND], eax
    mov r13d, eax
    mov ecx, [rdi + FR_MIN]
    test ecx, ecx
    jnz .act
    mov ecx, 1
    call mk_const
    mov ecx, eax
.act:
    mov edx, r13d
    mov r8d, esi
    call arg_new
    mov [ln_m], r13d
    jmp .l

.endloop:
    call ln_top
    mov rdi, rax
    mov eax, [ln_rg]
    mov [rbx + N_RG], eax
    cmp dword [rdi + FR_FL], 0
    je .closed
    mov dword [ln_nex], 0
    mov eax, [ln_arg]
    test eax, eax
    jnz .place
    mov eax, esi
.place:
    mov [L(12)], eax                ; ujung badannya
    mov dword [L(40)], 0            ; br dari if yang dibiarin
    mov ecx, [rdi + FR_M1]
    test ecx, ecx
    jz .no_grp
    mov eax, ecx
    push rax
    push rax
    call ln_grp
    mov [L(40) + 16], eax
    pop rax
    pop rax
.no_grp:
    mov [ins_at], eax
    ND r12, [rdi + FR_MARK]
.p_l:
    mov eax, [r12 + N_NEXT]
    mov [L(8)], eax
    ND r12, eax
    cmp byte [r12 + N_OP], O_PHI
    jne .p_done
    cmp word [r12 + N_AUX], 1
    je .p_l
    mov ecx, [rdi + FR_MARK]
    mov edx, [r12 + N_D]
    call ln_exit
    test eax, eax
    jz .p_l
    mov r14d, eax
    ND r13, eax
    ; jangkauannya digabung
    mov eax, [r12 + N_LO]
    cmp eax, [r13 + N_LO]
    jle .p_lo
    mov eax, [r13 + N_LO]
.p_lo:
    mov [ln_lo], eax
    mov [r12 + N_LO], eax
    mov eax, [r12 + N_HI]
    cmp eax, [r13 + N_HI]
    jge .p_hi
    mov eax, [r13 + N_HI]
.p_hi:
    mov [ln_hi], eax
    mov [r12 + N_HI], eax
    ND rcx, [r12 + N_A]
    mov eax, [rcx + N_C]
    mov [L(16)], eax
    ND rcx, eax
    mov eax, [rcx + N_A]
    call strip
    mov [L(20)], eax                ; nilai buat putaran berikutnya
    mov eax, [ln_m]
    mov [L(24)], eax                ; lajur yang dapet nilai itu
    mov eax, [L(8)]
    mov [L(28)], eax                ; sisanya
    mov dword [L(32)], 1            ; dipakenya phi / nilai baru yang ketauan
    mov dword [L(36)], 1
    mov eax, [r13 + N_A]
.e_l:
    test eax, eax
    jz .e_done
    mov [L(44)], eax
    mov ecx, [L(40)]
    test ecx, ecx
    jz .e_go
    mov edx, ecx
    mov ecx, eax
    call ln_owns
    jne .e_go
    inc dword [L(36)]
    jmp .e_n
.e_go:
    ND rcx, [L(44)]
    mov eax, [rcx + N_A]
    call strip
    cmp eax, [L(20)]
    je .e_new
    cmp eax, [L(8)]
    je .e_old
    push rax
    push rax
    mov eax, [L(44) + 16]
    call vent
    mov ecx, [rax + VE_REF]
    pop rdx
    pop rdx
    mov r8d, [L(28)]
    call ln_sel
    mov [L(28)], eax
    jmp .e_n
.e_old:
    inc dword [L(32)]
    jmp .e_n
.e_new:
    inc dword [L(36)]
    mov eax, [L(44)]
    call vent
    mov edx, [rax + VE_REF]
    mov ecx, [L(24)]
    call ln_or
    mov [L(24)], eax
.e_n:
    ND rcx, [L(44)]
    mov eax, [rcx + N_C]
    push rax
    push rax
    call nd_unlink
    pop rax
    pop rax
    jmp .e_l
.e_done:
    mov dword [r13 + N_A], 0
    mov ecx, [L(24)]
    mov edx, [L(20)]
    mov r8d, [L(28)]
    call ln_sel
    mov [L(48)], eax
    ND rcx, [L(16)]
    mov [rcx + N_A], eax
    call .rebase
    mov ecx, [ln_nex]
    inc dword [ln_nex]
    lea rax, [ln_ex]
    lea rax, [rax + rcx * 8]
    mov [rax], r14d
    mov ecx, [L(48)]
    mov [rax + 4], ecx
    jmp .p_l
.p_done:
    ; udah selesai semua?
    mov eax, [L(12)]
    mov [ins_at], eax
    mov ecx, [ln_m]
    mov edx, [rdi + FR_MARK]
    mov r8d, C_EQ
    call ln_any
    mov r14d, eax
    ; nilai yang keluar sekarang sama di semua jalan keluarnya
.x_l:
    mov eax, [ln_nex]
    test eax, eax
    jz .x_done
    dec eax
    mov [ln_nex], eax
    lea r12, [ln_ex]
    lea r12, [r12 + rax * 8]
    mov r8d, [L(40)]
    test r8d, r8d
    jz .x_any
    mov ecx, [r12 + 4]
    mov edx, [r12]
    call arg_new
.x_any:
    mov ecx, [r12 + 4]
    mov edx, [r12]
    mov r8d, r14d
    call arg_new
    jmp .x_l
.x_done:
    mov ecx, [ln_m]
    mov edx, [rdi + FR_COND]
    mov r8d, esi
    call arg_new
.closed:
    mov eax, [rdi + FR_MIN]
    mov [ln_m], eax
    mov eax, [rdi + FR_RG]
    mov [ln_rg], eax
    dec dword [ln_fp]
    mov dword [ln_arg], 0
    jmp .l
.done:
    cmp dword [ln_mode], 2
    jne .fin
    mov [ln_tail], esi
    cmp dword [ln_br], 0
    jne .left
    call .leave
.left:
    call .unlink
    ; variabelnya keluar persis kayak pas masuk
    mov rdi, [vx_frame]
    mov ecx, [rdi + CF_EDGE]
    mov [rdi + CF_ETAIL], ecx
    ND rsi, ecx
    mov dword [rsi + EG_NEXT], 0
    xor ebx, ebx
.v_l:
    cmp ebx, [rdi + CF_N]
    jae .fin
    mov eax, [rdi + CF_PHI]
    add rax, [ir]
    mov ecx, [rax + rbx * 4]
    test ecx, ecx
    jz .v_n
    ND rcx, ecx
    ND rcx, [rcx + N_A]
    mov eax, [rcx + N_A]
    mov [rsi + rbx * 4 + EG_VALS], eax
.v_n:
    inc ebx
    jmp .v_l
.fin:
    mov eax, [L(0)]
    mov [ins_at], eax
    mov eax, [L(4)]
    mov [rg_cur], eax
    ENDF

; pencarian: lompatan ke luar loopnya (return) udah ga ada, jadi dicoret juga dari blok yang ditujunya
.unlink:
    mov rdi, [vx_frame]
.u_f:
    sub rdi, CF_SIZE
    cmp rdi, [cf_stack]
    jb .u_r
    mov ecx, [rdi + CF_EDGE]
    xor edx, edx                    ; yang terakhir masih kepake
    mov [rdi + CF_EDGE], edx
    mov [rdi + CF_ETAIL], edx
.u_l:
    test ecx, ecx
    jz .u_f
    ND r12, ecx
    mov eax, [r12 + EG_JUMP]
    push rcx
    push rdx
    call vent
    pop rdx
    pop rcx
    test dword [rax], VF_IN
    jnz .u_n
    test edx, edx
    jnz .u_next
    mov [rdi + CF_EDGE], ecx
    jmp .u_put
.u_next:
    ND rax, edx
    mov [rax + EG_NEXT], ecx
.u_put:
    mov [rdi + CF_ETAIL], ecx
    mov edx, ecx
    mov ecx, [r12 + EG_NEXT]
    mov dword [r12 + EG_NEXT], 0
    jmp .u_l
.u_n:
    mov ecx, [r12 + EG_NEXT]
    jmp .u_l
.u_r:
    ret

; pencarian: ada yang kena? langsung keluar
.leave:
    mov ecx, [ln_out]
    mov edx, [vx_mark]
    mov r8d, C_NE
    call ln_any
    mov [ln_br], eax
    ret

; arg r13d dicabut -> eax = nilainya, r13d = arg berikutnya
.take:
    ND rcx, r13d
    mov r13d, [rcx + N_C]
    mov eax, [rcx + N_A]
    push rax
    call nd_unlink
    pop rax
    ret

; phi L(8) cuma ngumpulin jumlah: mulainya dari nol aja, nilai awalnya ditambahin sesudah loop.
; jadi jumlah punya loop luar tetep rantai penjumlahan biasa
.rebase:
    ND rcx, [L(48) + 8]
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_ADD
    je .rb_op
    cmp eax, O_SUB
    jne .rb_r
.rb_op:
    mov eax, [rcx + N_A]
    call strip
    cmp eax, [L(8) + 8]
    jne .rb_r
    call vent
    mov ecx, [rax + VE_USE]
    cmp ecx, [L(32) + 8]
    jne .rb_r
    mov eax, [L(20) + 8]
    call vent
    mov ecx, [rax + VE_USE]
    cmp ecx, [L(36) + 8]
    jne .rb_r
    ND rcx, [r12 + N_A]
    mov eax, [rcx + N_A]
    mov [L(52) + 8], eax
    ND rdx, eax
    cmp byte [rdx + N_OP], O_CONST
    jne .rb_go
    cmp dword [rdx + N_LO], 0
    je .rb_r
.rb_go:
    push rcx
    xor ecx, ecx
    call mk_const
    pop rcx
    mov [rcx + N_A], eax
    mov dword [r12 + N_LO], INT_MIN
    mov dword [r12 + N_HI], INT_MAX
    ND rcx, [L(48) + 8]
    mov dword [rcx + N_LO], INT_MIN
    mov dword [rcx + N_HI], INT_MAX
    ; phi keluar yang baru, yang lama jadi penjumlahannya
    push qword [ins_at]
    push qword [rg_cur]
    mov eax, [rdi + FR_RG]
    mov [rg_cur], eax
    mov [ins_at], r14d
    mov ecx, O_PHI
    xor edx, edx
    mov r8d, [r13 + N_B]
    xor r9d, r9d
    call ln_new
    mov dword [rdx + N_D], -1
    mov dword [rdx + N_LO], INT_MIN
    mov dword [rdx + N_HI], INT_MAX
    push rax
    push rax
    mov rcx, r13
    call nd_unlink
    ND rcx, [r13 + N_B]
.rb_find:
    mov eax, [rcx + N_NEXT]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_PHI
    je .rb_find
    mov [ins_at], eax
    mov rax, r13
    mov edx, r14d
    call nd_link
    pop rax
    pop rax
    mov byte [r13 + N_OP], O_ADD
    mov [r13 + N_B], eax
    mov r14d, eax
    mov eax, [L(52) + 24]
    mov [r13 + N_A], eax
    mov dword [r13 + N_D], 0
    pop rcx
    mov [rg_cur], ecx
    pop rcx
    mov [ins_at], ecx
.rb_r:
    ret

; loop vx_* dibikin bertopeng (ecx = 1) atau jadi pencarian (2). eax = 0 kalo ga bisa (belum ada yang diubah)
ln_make:
    mov [ln_mode], ecx
    call ln_check
    test eax, eax
    jz .r
    mov dword [ln_dirty], 1
    call ln_apply
    mov eax, 1
.r:
    mov dword [ln_mode], 0
    ret
