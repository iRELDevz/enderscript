; loop di dalam loop yang hasilnya selalu sama di tiap putaran loop luarnya: dipindah ke luar sekalian,
; jadi cukup jalan sekali. yang dipindah satu blok utuh: loopnya, atau if yang isinya loop.

BSS
ho_ver  resd 1                  ; versi array pas mau masuk loop luar. lebih baru = diubah di dalam
ho_from resd 1                  ; posisi blok yang lagi dilihat
ho_to   resd 1
ho_par  resd 1                  ; region di luar loop
ho_at   resd 1                  ; tempat barunya
ho_fuel resd 1
CODE

; badan loop vx_mark..vx_end (region sekarang). ecx = nomor versi array sebelum loopnya
FUNC hoist
    mov [ho_ver], ecx
    xor r12d, r12d
    xor r13d, r13d
    mov esi, [vx_mark]
.n:
    call vstep
    je .n_done
    inc r12d
    mov [rbx + N_POS], r12d
    call ho_loop
    jne .n
    inc r13d
    jmp .n
.n_done:
    test r13d, r13d
    jz .r
    ND rax, [rg_cur]
    mov eax, [rax + RG_PAR]
    mov [ho_par], eax
    mov ecx, [vx_mark]
    call before_loop
    mov [ho_at], eax
    mov esi, [vx_mark]
.l:
    call vstep
    je .r
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_BR
    jne .not_br
    ; keluar dari loop luarnya (break atau return): sesudah ini belum tentu kejalan
    mov eax, [rbx + N_B]
    call ho_body
    test edx, edx
    jz .r
    jmp .l
.not_br:
    mov ecx, [rbx + N_RG]
    cmp ecx, [rg_cur]
    jne .l
    mov r14d, esi
    mov r15d, [rbx + N_B]
    call ho_loop
    je .loop
    cmp eax, O_IF
    jne .l
    ND rcx, r15d
    mov r15d, [rcx + N_B]
    jmp .tail
.loop:
    ; nilai awal phi-nya ikut
    ND rcx, r14d
    mov eax, [rcx + N_PREV]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_ARG
    jne .tail
    mov r14d, eax
    jmp .loop
.tail:
    ; hasil yang dipake sesudahnya juga
    ND rcx, r15d
    mov eax, [rcx + N_NEXT]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_PHI
    jne .range
    mov r15d, eax
    jmp .tail
.range:
    ND rcx, r14d
    mov eax, [rcx + N_POS]
    mov [ho_from], eax
    ND rcx, r15d
    mov eax, [rcx + N_POS]
    mov [ho_to], eax
    mov dword [ho_fuel], 200
    xor r13d, r13d                  ; ada loopnya?
    mov edi, r14d
.check:
    ND rbx, edi
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_BR
    ja .skip
    je .c_br
    call ho_loop
    jne .c_op
    inc r13d
    ; bisa ga kelar-kelar: yang sebelumnya harus kejalan dulu
    cmp eax, O_LOOP
    jne .c_op
    test word [rbx + N_AUX], 2
    jnz .skip
.c_op:
    call ho_pure
    test eax, eax
    jz .skip
    xor r12d, r12d
.c_use:
    call ho_operand
    jz .c_next
    call ho_ok
    test eax, eax
    jnz .c_use
    jmp .skip
.c_br:
    ; keluarnya harus tetep di dalam blok ini. return bisa nembus loop luarnya juga
    mov eax, [rbx + N_B]
    call ho_body
    jnz .skip
    test edx, edx
    jz .skip
.c_next:
    cmp edi, r15d
    mov edi, [rbx + N_NEXT]
    jne .check
    test r13d, r13d
    jz .skip
    ; yang dipake dari badan loop luar duluan, baru bloknya
    mov edi, r14d
.deps:
    ND rbx, edi
    xor r12d, r12d
.d_use:
    call ho_operand
    jz .d_next
    call ho_pull
    jmp .d_use
.d_next:
    cmp edi, r15d
    mov edi, [rbx + N_NEXT]
    jne .deps
    mov edi, r14d
.move:
    ND rbx, edi
    mov r12d, [rbx + N_NEXT]
    call ho_move
    cmp edi, r15d
    mov edi, r12d
    jne .move
    ; lanjut dari node sesudahnya
    ND rbx, r12d
    mov esi, [rbx + N_PREV]
    jmp .l
.skip:
    ; loopnya dilewatin, isinya udah pernah dicoba pas dia sendiri selesai
    jmp .l
.r:
    ENDF

; node rbx loop, atau blok bekas loop (sk_exit)? z kalo iya. eax tetep
ho_loop:
    cmp byte [rbx + N_OP], O_LOOP
    je .r
    cmp byte [rbx + N_OP], O_BLOCK
    jne .r
    cmp word [rbx + N_AUX], 1
.r:
    ret

; operand berikutnya node rbx, r12d = yang udah dilihat -> eax. z kalo abis
ho_operand:
    cmp r12d, 3
    jae .none
    movzx eax, byte [rbx + N_OP]
    call op_uses
    mov ecx, r12d
    inc r12d
    shr eax, cl
    test eax, 1
    jz ho_operand
    mov eax, [rbx + rcx * 4 + N_A]
    test r12d, r12d
    ret
.none:
    cmp eax, eax
    ret

; node rbx boleh dihitung lebih awal (selain operandnya)? eax = 1 kalo iya
ho_pure:
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_INPUT
    je .no
    cmp eax, O_STREQ
    je .no
    cmp eax, O_LOAD
    je .load
    cmp eax, O_DIV
    je .div
    cmp eax, O_MOD
    je .div
    cmp eax, O_GCD
    jne .yes
    cmp word [rbx + N_AUX], SH_DIV
    jb .yes
.div:
    ; pembaginya bisa nol: ngeceknya ada di luar blok ini
    ND rcx, [rbx + N_B]
    cmp dword [rcx + N_LO], 0
    jg .yes
    cmp dword [rcx + N_HI], 0
    jl .yes
.no:
    xor eax, eax
    ret
.load:
    mov eax, [rbx + N_B]
    cmp eax, [ho_ver]
    ja .no
.yes:
    mov eax, 1
    ret

; node eax ada di badan loop luar, tapi bukan di bloknya? nz kalo iya. rcx = alamatnya,
; edx = 0 kalo adanya di luar loop luar
ho_body:
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    je .r
    mov edx, [rcx + N_RG]
.up:
    cmp edx, [rg_cur]
    je .in
    add rdx, [ir]
    mov edx, [rdx + RG_PAR]
    test edx, edx
    jnz .up
    ret
.in:
    mov edx, [rcx + N_POS]
    cmp edx, [ho_from]
    jb .yes
    cmp edx, [ho_to]
    ja .yes
    cmp edx, edx
.r:
    ret
.yes:
    mov edx, 1
    test edx, edx
    ret

; nilai eax udah ada (atau bisa dihitung) sebelum loop luar? eax = 1 kalo iya
FUNC ho_ok
    mov esi, eax
    call ho_body
    jz .yes
    ; nilai di badan loop luar: dihitungnya ikut dipindah kalo tetap juga
    mov rbx, rcx
    mov eax, [rbx + N_RG]
    cmp eax, [rg_cur]
    jne .no
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ARG
    jae .no
    cmp eax, O_PI
    je .no
    cmp eax, O_PHI
    je .no
    dec dword [ho_fuel]
    js .no
    call ho_pure
    test eax, eax
    jz .no
    xor r12d, r12d
.use:
    call ho_operand
    jz .yes
    call ho_ok
    test eax, eax
    jnz .use
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF

; pindahin node eax sama semua yang dia butuhin
FUNC ho_pull
    mov edi, eax
    call ho_body
    jz .r
    mov rbx, rcx
    xor r12d, r12d
.use:
    call ho_operand
    jz .self
    call ho_pull
    jmp .use
.self:
    call ho_move
.r:
    ENDF

; node edi (rbx) ke tempat barunya, regionnya ikut naik satu loop
ho_move:
    mov rcx, rbx
    call nd_unlink
    mov eax, [rbx + N_RG]
    mov edx, [ho_par]
    cmp eax, [rg_cur]
    je .own
    ND rcx, eax
    mov eax, [rcx + RG_PAR]
    cmp eax, [rg_cur]
    jne .par
    mov [rcx + RG_PAR], edx
    inc dword [rcx + N_W]           ; (buat par_go)
    mov eax, edx
.par:
    ND rdx, eax
    mov eax, [rdx + RG_LVL]
    inc eax
    mov [rcx + RG_LVL], eax
    mov eax, [rdx + RG_DEP]
    cmp dword [rcx + RG_LOOP], 0
    je .dep
    inc eax
.dep:
    mov [rcx + RG_DEP], eax
    jmp .link
.own:
    mov [rbx + N_RG], edx
.link:
    push qword [ins_at]
    mov eax, [ho_at]
    mov [ins_at], eax
    mov rax, rbx
    mov edx, edi
    call nd_link
    pop rcx
    mov [ins_at], ecx
    ret
