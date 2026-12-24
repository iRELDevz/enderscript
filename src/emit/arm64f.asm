; angka pecahan (double) di emitter arm64. nilainya di register simd, d30 sama d31 register bantu
; (sengaja, soalnya runtime juga cuma boleh ngerusak dua itu)

; register ecx = konstanta edx (bawah), r8d (atas)
FUNC f_const
    mov ebx, ecx
    mov esi, edx
    mov edi, r8d
    mov eax, esi
    or eax, edi
    test eax, eax
    jnz .imm
    mov eax, 0x2F00E400             ; movi d, 0
    or eax, ebx
    call o4
    jmp .r
.imm:
    ; angka yang muat di fmov: 48 bit bawahnya nol, pangkatnya deket nol
    test esi, esi
    jnz .wide
    mov eax, edi
    and eax, 0xFFFF
    jnz_ eax, .wide
    mov eax, edi
    shr eax, 22
    and eax, 0x1FF
    cmp eax, 0x100
    je .short
    cmp eax, 0x0FF
    jne .wide
.short:
    mov eax, edi
    shr eax, 16
    and eax, 0x7F                   ; b c d e f g h
    mov ecx, edi
    shr ecx, 24
    and ecx, 0x80
    or eax, ecx
    shl eax, 13
    or eax, 0x1E601000
    or eax, ebx
    call o4
    jmp .r
    ; lewat x16, sepotong-sepotong 16 bit. yang nol dilewat
.wide:
    mov r13d, 0xD2800000 | SCRATCH  ; movz
    xor r12d, r12d
.part:
    mov eax, esi
    test r12d, 2
    jz .half
    mov eax, edi
.half:
    test r12d, 1
    jz .low
    shr eax, 16
.low:
    and eax, 0xFFFF
    jz_ eax, .next
    shl eax, 5
    mov ecx, r12d
    shl ecx, 21
    or eax, ecx
    or eax, r13d
    call o4
    mov r13d, 0xF2800000 | SCRATCH  ; movk
.next:
    inc r12d
    cmp r12d, 4
    jb .part
    mov eax, 0x9E670000 | (SCRATCH << 5)
    or eax, ebx
    call o4
.r:
    ENDF

; register ecx = node edx
f_get:
    ND rax, edx
    mov edx, [rax + N_LOC]
    cmp edx, LOC_STACK
    ja .home
    je .stack
    sub edx, VEC0
    jmp v_mov
.stack:
    mov edx, [rax + N_W]
    mov r8d, 3
    mov eax, LDR_D
    jmp mem_stk
.home:
    push rcx
    push rcx
    mov ecx, [rax + N_C]
    call var_va
    mov edx, eax
    pop rcx
    pop rcx
    mov r8d, 3
    mov eax, LDR_D
    jmp mem_abs

; node edx ada di register? eax = registernya. kalo ga, dimuat dulu ke ecx
f_reg:
    ND rax, edx
    mov eax, [rax + N_LOC]
    cmp eax, LOC_STACK
    jae .load
    sub eax, VEC0
    ret
.load:
    push rcx
    push rcx
    call f_get
    pop rax
    pop rax
    ret

; register edx ke tempat node rbx
f_set:
    mov ecx, [rbx + N_LOC]
    cmp ecx, LOC_STACK
    jae .mem
    sub ecx, VEC0
    jmp v_mov
.mem:
    mov ecx, edx
    mov edx, [rbx + N_W]
    mov r8d, 3
    mov eax, STR_D
    jmp mem_stk

; phi ecx = node edx
f_move:
    push rbx
    push rbx
    ND rbx, ecx
    mov ecx, [rbx + N_LOC]
    cmp ecx, LOC_STACK
    jae .mem
    sub ecx, VEC0
    call f_get
    jmp .r
.mem:
    mov ecx, F30
    call f_reg
    mov edx, eax
    call f_set
.r:
    pop rbx
    pop rbx
    ret

; tuker isi node ecx sama edx
FUNC f_swap
    mov esi, ecx
    mov edi, edx
    mov ecx, F30
    mov edx, esi
    call f_get
    mov ecx, F31
    mov edx, edi
    call f_reg
    mov edx, eax
    ND rbx, esi
    call f_set
    mov edx, F30
    ND rbx, edi
    call f_set
    ENDF

; node O_FCMP rbx -> eax = kondisi yang bener kalo perbandingannya bener. nan selalu salah
FUNC f_cond
    movzx r12d, word [rbx + N_AUX]
    mov ecx, F30
    mov edx, [rbx + N_A]
    call f_reg
    mov esi, eax
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_FCONST
    jne .two
    mov eax, [rcx + N_D]
    and eax, 0x7FFFFFFF
    or eax, [rcx + N_C]
    test eax, eax
    jnz .two
    mov eax, esi
    shl eax, 5
    or eax, 0x1E602008              ; fcmp d, 0
    call o4
    jmp .set
.two:
    mov ecx, F31
    mov edx, [rbx + N_B]
    call f_reg
    RRR 0x1E602000, 0, esi, eax
.set:
    mov eax, C_NEG
    cmp r12d, FC_LE
    jb .inv
    mov eax, C_ULE
    cmp r12d, FC_EQ
    jb .inv
    mov eax, C_EQ
.inv:
    and r12d, 1
    xor eax, r12d
    ENDF

; node pecahan rbx dihitung ke tempatnya
FUNC f_value
    mov r12d, [rbx + N_LOC]
    movzx r13d, byte [rbx + N_OP]
    cmp r12d, LOC_HOME
    je .r
    sub r12d, VEC0
    cmp r12d, LOC_STACK - VEC0
    jb .dst
    mov r12d, F30
.dst:
    mov esi, [rbx + N_A]
    mov edi, [rbx + N_B]
    cmp r13d, O_FCONST
    je .const
    cmp r13d, O_LOADV
    je .loadv
    cmp r13d, O_LOAD
    je .load
    cmp r13d, O_I2F
    je .i2f
    cmp r13d, O_FNEG
    je .neg
    cmp r13d, O_SEL
    je .sel
    cmp r13d, O_VLAST
    je .lane
    mov r14d, 0x1E602800
    cmp r13d, O_FADD
    je .bin
    mov r14d, 0x1E603800
    cmp r13d, O_FSUB
    je .bin
    mov r14d, 0x1E600800
    cmp r13d, O_FMUL
    je .bin
    mov r14d, 0x1E601800
.bin:
    mov ecx, F30
    mov edx, esi
    call f_reg
    mov esi, eax
    mov ecx, F31
    mov edx, edi
    call f_reg
    RRR r14d, r12d, esi, eax
    jmp .put
.neg:
    mov ecx, F30
    mov edx, esi
    call f_reg
    RRR 0x1E614000, r12d, eax, 0
    jmp .put
.lane:
    ; satu lajur dari node simd a
    ND rax, esi
    mov esi, [rax + N_LOC]
    sub esi, VEC0
    cmp word [rbx + N_AUX], 0
    jne .lane_1
    mov ecx, r12d
    mov edx, esi
    call v_mov
    jmp .put
.lane_1:
    RRR 0x5E180400, r12d, esi, 0
    jmp .put
.i2f:
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    RRR 0x1E620000, r12d, eax, 0
    jmp .put
.const:
    mov ecx, r12d
    mov edx, [rbx + N_C]
    mov r8d, [rbx + N_D]
    call f_const
    jmp .put
.loadv:
    mov ecx, [rbx + N_C]
    call var_va
    mov edx, eax
    mov ecx, r12d
    mov r8d, 3
    mov eax, LDR_D
    call mem_abs
    jmp .put
.load:
    mov ecx, r12d
    mov edx, 1
    call elem
    jmp .put
.sel:
    mov ecx, esi
    call c_cond
    lea rdx, [cc_tab]
    movzx r14d, byte [rdx + rax]
    shl r14d, 12
    or r14d, 0x1E600C00
    mov ecx, F30
    mov edx, edi
    call f_reg
    mov esi, eax
    mov ecx, F31
    mov edx, [rbx + N_C]
    call f_reg
    RRR r14d, r12d, esi, eax
.put:
    mov edx, r12d
    call f_set
.r:
    ENDF

; variabel node rbx (O_STOREV) = node esi
f_storev:
    mov ecx, F30
    mov edx, esi
    call f_reg
    push rax
    push rax
    mov ecx, [rbx + N_C]
    call var_va
    mov edx, eax
    pop rcx
    pop rcx
    mov r8d, 3
    mov eax, STR_D
    jmp mem_abs
