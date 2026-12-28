; hitungan uint di ir. yang beda sama int cuma bagi, sisa, sama dari pecahan. geser kanan pakai SH_U

; bagi dan sisa tanpa minus. ecx = yang dibagi, edx = pembaginya (udah pasti bukan nol), r8d = 1: sisanya
FUNC b_udiv, 16
    mov esi, ecx
    mov edi, edx
    mov r12d, r8d
    ND rax, esi
    ND rdx, edi
    cmp dword [rax + N_LO], 0
    jl .big
    cmp dword [rdx + N_LO], 0
    jl .big
    ; dua-duanya di bawah 2147483648: bagi biasa
    test r12d, r12d
    jnz .mod
    MK O_DIV, esi, edi, 0
    jmp .r
.mod:
    MK O_MOD, esi, edi, 0
    jmp .r
.big:
    cmp byte [rdx + N_OP], O_CONST
    jne .any
    mov ecx, [rdx + N_LO]
    cmp ecx, 0
    jl .once
    je .never
    lea eax, [rcx - 1]
    test eax, ecx
    jnz .half
    ; pangkat dua
    test r12d, r12d
    jnz .mask
    xor r13d, r13d
.shift:
    cmp ecx, 1
    je .shifted
    shr ecx, 1
    inc r13d
    jmp .shift
.shifted:
    MK O_SHR, esi, 0, r13d
    jmp .r
.mask:
    mov ecx, eax
    call mk_const
    MK O_AND, esi, eax, 0
    jmp .r
    ; pembaginya nol: ga bakal nyampe sini, udah dicegat pengecekannya
.never:
    call mk_const
    jmp .r
    ; pembaginya paling kecil 2147483648: hasilnya cuma 0 atau 1
.once:
    mov r14d, esi
    xor ecx, ecx
    call mk_const
    mov r13d, eax
    jmp .fix
    ; pembaginya baru ketauan pas jalan: cpu-nya punya bagi tanpa tanda
.any:
    test r12d, r12d
    jnz .any_mod
    MK O_GCD, esi, edi, 0, SH_DIV
    jmp .r
.any_mod:
    MK O_GCD, esi, edi, 0, SH_MOD
    jmp .r
.half:
    mov r15d, ecx
    MK O_SHR, esi, 0, 1
    mov r13d, eax
    test r15d, 1
    jnz .odd
    ; genap: x / 1000 = (x >> 1) / 500
    mov ecx, r15d
    shr ecx, 1
    call mk_const
    mov r14d, eax
    MK O_DIV, r13d, r14d, 0
    test r12d, r12d
    jz .r
    MK O_MUL, eax, edi, 0
    mov r14d, eax
    MK O_SUB, esi, r14d, 0
    mov ecx, eax
    xor edx, edx
    lea r8d, [r15d - 1]
    call mk_pi_range
    jmp .r
.odd:
    ; (x >> 1) / d * 2 paling jauh kurang satu dari x / d
    MK O_DIV, r13d, edi, 0
    mov r13d, eax
    MK O_SHL, r13d, 0, 1
    mov r13d, eax
    MK O_MUL, r13d, edi, 0
    mov r14d, eax
    MK O_SUB, esi, r14d, 0
    mov r14d, eax
    ; r13d = hasil sementara, r14d = sisa sementara
.fix:
    MK O_CMP, r14d, edi, 0, C_UGE
    mov r15d, eax
    test r12d, r12d
    jnz .fix_mod
    MK O_ADD, r13d, r15d, 0
    jmp .r
.fix_mod:
    xor ecx, ecx
    call mk_const
    MK O_SEL, r15d, edi, eax
    mov r15d, eax
    MK O_SUB, r14d, r15d, 0
    ; sisanya di bawah pembaginya
    ND rdx, edi
    mov ecx, [rdx + N_LO]
    cmp ecx, 0
    jl .r
    lea r8d, [rcx - 1]
    mov ecx, eax
    xor edx, edx
    call mk_pi_range
.r:
    ENDF

; pecahan ecx jadi uint: dibuletin ke arah nol, kelewatan: mentok, nan: 0
FUNC b_f2u
    mov esi, ecx
    MK O_F2I, esi, 0, 0
    mov edi, eax
    xor ecx, ecx
    mov edx, 0x41E00000
    call mk_fconst
    mov ebx, eax
    MK O_FSUB, esi, ebx, 0
    mov r12d, eax
    MK O_F2I, r12d, 0, 0
    mov r12d, eax
    mov ecx, INT_MIN
    call mk_const
    mov r13d, eax
    MK O_XOR, r12d, r13d, 0
    mov r12d, eax
    MK O_FCMP, ebx, esi, 0, FC_LE
    mov r13d, eax
    MK O_SEL, r13d, r12d, edi
    ENDF
