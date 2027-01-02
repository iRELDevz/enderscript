; bagian simd emitter arm64 (neon). v30 sama v31 register bantu

%define P_IOTA (p_iota - tp_start + IMG_VA)

; ecx = tujuan, edx = asal (nomor v)
v_mov:
    cmp ecx, edx
    je .r
    mov r8d, edx
    mov eax, 0x4EA01C00
    jmp o_rrr
.r:
    ret

; ecx = node -> eax = nomor v-nya
v_loc:
    add rcx, [ir]
    mov eax, [rcx + N_LOC]
    sub eax, VEC0
    ret

; nilai simd (atau angka dari nilai simd), node rsi
FUNC v_value, 16
    mov rbx, rsi
    mov r12d, [rbx + N_LOC]
    sub r12d, VEC0
    movzx r13d, byte [rbx + N_FL]
    shr r13d, 2
    and r13d, 3                     ; 0 = lajur 32 bit, 1 = 16, 2 = 8, 3 = double
    cmp r13d, 3
    je .double
    mov r15d, 2
    sub r15d, r13d
    shl r15d, 22                    ; kolom ukuran
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_VSPLAT
    je .splat
    cmp eax, O_LOAD
    je .load
    cmp eax, O_SQRT
    jne .operands
    test byte [rbx + N_FL], FL_VEC
    jz .root
.operands:
    cmp eax, O_ADD
    je .mla
    cmp eax, O_SUB
    je .mla
.apart:
    mov ecx, [rbx + N_A]
    call v_loc
    mov esi, eax
    xor edi, edi
    movzx eax, byte [rbx + N_OP]
    call op_uses
    test eax, 2
    jz .one
    mov ecx, [rbx + N_B]
    call v_loc
    mov edi, eax
.one:
    movzx eax, byte [rbx + N_OP]
    mov r14d, 0x4E208400
    cmp eax, O_ADD
    je .sized
    mov r14d, 0x6E208400
    cmp eax, O_SUB
    je .sized
    mov r14d, 0x4E209C00
    cmp eax, O_MUL
    je .sized
    mov r14d, 0x4E201C00
    cmp eax, O_AND
    je .bin
    mov r14d, 0x4EA01C00
    cmp eax, O_OR
    je .bin
    mov r14d, 0x6E201C00
    cmp eax, O_XOR
    je .bin
    mov r14d, 0x6E20B800
    cmp eax, O_NEG
    je .sized
    cmp eax, O_CMP
    je .cmp
    cmp eax, O_SEL
    je .sel
    cmp eax, O_MULH
    je .mulh
    cmp eax, O_VQUO
    je .quo
    cmp eax, O_SAR
    jbe .shift
    cmp eax, O_VACC
    je .acc
    cmp eax, O_VSUM
    je .sum
    cmp eax, O_VMM
    je .mm
    cmp eax, O_VROT
    je .rot
    cmp eax, O_VDOT
    je .dot
    cmp eax, O_VREV
    je .rev
    cmp eax, O_VMIX
    je .mix
    cmp eax, O_SQRT
    jne .last
    RRR 0x4E21D800, r12d, esi, 0    ; scvtf
    RRR 0x6EA1F800, r12d, r12d, 0   ; fsqrt
    RRR 0x4EA1B800, r12d, r12d, 0   ; fcvtzs
    jmp .r

    ; salah satunya perkalian yang digabung ke sini?
.mla:
    mov r14d, 0x4E209400
    cmp eax, O_ADD
    je .mla_go
    mov r14d, 0x6E209400
.mla_go:
    or r14d, r15d
    mov ecx, [rbx + N_A]
    ND rsi, [rbx + N_B]
    test byte [rsi + N_FL], FL_FUSE
    jnz .mla_have
    mov ecx, [rbx + N_B]
    ND rsi, [rbx + N_A]
    test byte [rsi + N_FL], FL_FUSE
    jz .apart
.mla_have:
    call v_loc
    mov edi, eax
    mov ecx, [rsi + N_A]
    call v_loc
    mov r13d, eax
    mov ecx, [rsi + N_B]
    call v_loc
    mov esi, eax
    ; penampungnya nambah di tempat
    cmp r12d, edi
    je .mla_op
    cmp r12d, r13d
    je .mla_tmp
    cmp r12d, esi
    je .mla_tmp
    jmp .mla_op
    ; bahannya ketimpa duluan kalo nyalin penampungnya: kali dulu, baru ditambah
.mla_tmp:
    xor r14d, 0x4E209400 ^ 0x4E208400
    mov r15d, r14d
    and r14d, 3 << 22
    or r14d, 0x4E209C00
    RRR r14d, V31, r13d, esi
    RRR r15d, r12d, edi, V31
    jmp .r
.mla_op:
    mov ecx, r12d
    mov edx, edi
    call v_mov
    RRR r14d, r12d, r13d, esi
    jmp .r

.double:
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_VSPLAT
    je .d_splat
    cmp eax, O_LOAD
    je .d_load
    mov ecx, [rbx + N_A]
    call v_loc
    mov esi, eax
    xor edi, edi
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_I2F
    je .d_i2f
    mov r14d, 0x6EE0F800
    cmp eax, O_FNEG
    je .bin
    mov ecx, [rbx + N_B]
    call v_loc
    mov edi, eax
    movzx eax, byte [rbx + N_OP]
    mov r14d, 0x4E60D400
    cmp eax, O_FADD
    je .bin
    mov r14d, 0x4EE0D400
    cmp eax, O_FSUB
    je .bin
    mov r14d, 0x6E60DC00
    cmp eax, O_FMUL
    je .bin
    mov r14d, 0x6E60FC00
    jmp .bin
.d_i2f:
    RRR 0x0F20A400, r12d, esi, 0    ; sxtl
    RRR 0x4E61D800, r12d, r12d, 0   ; scvtf
    jmp .r
.d_load:
    mov ecx, r13d
    call v_addr
    or edx, 0x3DC00000
    mov edi, edx
    mov edx, [ea_reg]
    RRR edi, r12d, edx, 0
    jmp .r
.d_splat:
    ND rcx, [rbx + N_A]
    cmp byte [rcx + N_OP], O_FCONST
    jne .d_dup
    mov eax, [rcx + N_C]
    or eax, [rcx + N_D]
    test eax, eax
    jnz .d_dup
    RRR 0x6F00E400, r12d, 0, 0      ; movi 0
    jmp .r
.d_dup:
    mov ecx, F30
    mov edx, [rbx + N_A]
    call f_reg
    mov edi, eax
    RRR 0x4E080400, r12d, edi, 0
    jmp .r

.mm:
    mov r14d, 0x4E206400
    movzx ecx, word [rbx + N_AUX]
    test ecx, 1
    jz .mm_max
    or r14d, 0x800
.mm_max:
    cmp r13d, 2
    jne .sized
    test ecx, 2
    jnz .sized
    or r14d, 0x20000000
    jmp .sized

.quo:
    cmp word [rbx + N_AUX], 0
    je .quo_d
    RRR 0x4E21D800, V31, edi, 0     ; scvtf
    RRR 0x4E21D800, r12d, esi, 0
    RRR 0x6E20FC00, r12d, r12d, V31
    RRR 0x4EA1B800, r12d, r12d, 0   ; fcvtzs
    jmp .r
.quo_d:
    ; double: dua lajur bawah, terus dua lajur atas
    RRR 0x0F20A400, V31, edi, 0     ; sxtl
    RRR 0x4E61D800, V31, V31, 0
    RRR 0x0F20A400, r12d, esi, 0
    RRR 0x4E61D800, r12d, r12d, 0
    RRR 0x6E60FC00, r12d, r12d, V31
    RRR 0x4EE1B800, r12d, r12d, 0
    RRR 0x0EA12800, r12d, r12d, 0   ; xtn
    RRR 0x4F20A400, V31, edi, 0
    RRR 0x4E61D800, V31, V31, 0
    RRR 0x4F20A400, V31 - 1, esi, 0
    RRR 0x4E61D800, V31 - 1, V31 - 1, 0
    RRR 0x6E60FC00, V31 - 1, V31 - 1, V31
    RRR 0x4EE1B800, V31 - 1, V31 - 1, 0
    RRR 0x4EA12800, r12d, V31 - 1, 0
    jmp .r

.mulh:
    cmp word [rbx + N_AUX], 0
    je .h_full
    ; hasil kalinya muat 32 bit
    RRR 0x4EA09C00, r12d, esi, edi
    RRR 0x6F000400, r12d, r12d, 48
    jmp .r
.h_full:
    mov r14d, 0x2E20C000
    or r14d, r15d
    RRR r14d, V31, esi, edi
    or r14d, 0x40000000
    RRR r14d, r12d, esi, edi
    or r15d, 0x4E005800
    RRR r15d, r12d, V31, r12d
    jmp .r

.mix:
    ; ext: n lajur terakhir a, terus b
    movzx ecx, word [rbx + N_AUX]
    mov r14d, 4
    sub r14d, ecx
    shl r14d, 13
    or r14d, 0x6E000000
    RRR r14d, r12d, esi, edi
    jmp .r

.rot:
    movzx r14d, word [rbx + N_AUX]
    shl r14d, 11
    or r14d, 0x6E000000
    RRR r14d, r12d, esi, esi
    jmp .r

.dot:
    ; penampungnya nambah di tempat
    mov ecx, [rbx + N_C]
    call v_loc
    mov r14d, eax
    mov r15d, r12d
    cmp r15d, edi
    je .dot_tmp
    cmp r15d, r14d
    jne .dot_go
.dot_tmp:
    mov r15d, V31
.dot_go:
    mov ecx, r15d
    mov edx, esi
    call v_mov
    mov esi, 0x0E608000
    cmp word [rbx + N_AUX], 0
    je .dot_op
    mov esi, 0x0E60A000
.dot_op:
    RRR esi, r15d, edi, r14d
    or esi, 0x40000000
    RRR esi, r15d, edi, r14d
    mov ecx, r12d
    mov edx, r15d
    call v_mov
    jmp .r

.rev:
    or r15d, 0x4E200800
    RRR r15d, r12d, esi, 0
    RRR 0x6E004000, r12d, r12d, r12d
    jmp .r

.cmp:
    mov r14d, 0x6E208C00
    cmp word [rbx + N_AUX], C_EQ
    je .sized
    mov r14d, 0x4E203400
.sized:
    or r14d, r15d
.bin:
    RRR r14d, r12d, esi, edi
    jmp .r

.shift:
    ; angkanya nyampur sama ukuran lajur di bit 16-22
    mov ecx, r13d
    mov edx, 32
    shr edx, cl
    mov ecx, [rbx + N_C]
    lea r8d, [edx + ecx]
    mov r14d, 0x4F005400
    cmp eax, O_SHL
    je .bin_i
    lea r8d, [edx + edx]
    sub r8d, ecx
    mov r14d, 0x6F000400
    cmp eax, O_SHR
    je .bin_i
    mov r14d, 0x4F000400
.bin_i:
    mov edi, r8d
    jmp .bin

.sel:
    ; a = topeng, b = kalo nyala, c = kalo mati. bsl, bit, sama bif bedanya cuma siapa yang ketimpa
    mov ecx, [rbx + N_C]
    call v_loc
    mov r14d, eax
    mov r15d, 0x6E601C00
    mov r8d, r14d
    cmp r12d, esi
    je .sel_put
    mov r15d, 0x6EE01C00
    mov r8d, esi
    cmp r12d, edi
    je .sel_bif
    mov r15d, 0x6EA01C00
    mov ecx, r12d
    mov edx, r14d
    call v_mov
    mov r8d, esi
    jmp .sel_put
.sel_bif:
    mov edi, r14d
.sel_put:
    RRR r15d, r12d, edi, r8d
    jmp .r

.acc:
    ; tetangganya dijumlahin dulu jadi lajur 32 bit di v31
    mov ecx, [rbx + N_B]
    add rcx, [ir]
    test byte [rcx + N_FL], FL_L8
    jz .acc_16
    RRR 0x6E202800, V31, edi, 0
    RRR 0x6E602800, V31, V31, 0
    jmp .acc_go
.acc_16:
    RRR 0x4E602800, V31, edi, 0
.acc_go:
    mov r14d, 0x4EA08400
    cmp word [rbx + N_AUX], 0
    je .acc_op
    mov r14d, 0x6EA08400
.acc_op:
    RRR r14d, r12d, esi, V31
    jmp .r

.sum:
    RRR 0x4EB1B800, V31, esi, 0
    mov esi, V31
    mov r14d, 0x0E043C00
    jmp .to_reg
.last:
    ; lajur terakhir node simd a
    mov ecx, [rbx + N_A]
    add rcx, [ir]
    movzx eax, byte [rcx + N_FL]
    cmp word [rbx + N_AUX], 0
    je .last_go
    cmp word [rbx + N_AUX], 2
    jne .last_1
    ; ada lajur yang -1? umaxv
    RRR 0x6EB0A800, V31, esi, 0
    mov esi, V31
    mov r14d, 0x0E043C00
    jmp .to_reg
.last_1:
    ; lajur pertama
    mov r14d, 0x0E043C00
    test eax, FL_L16 | FL_L8
    jz .to_reg
    mov r14d, 0x0E023C00
    test eax, FL_L16
    jnz .last_s
    mov r14d, 0x0E013C00
    jmp .last_s
.last_go:
    mov r14d, 0x0E1C3C00
    test eax, FL_L16 | FL_L8
    jz .to_reg
    mov r14d, 0x0E1E3C00
    test eax, FL_L16
    jnz .last_s
    mov r14d, 0x0E1F3C00
.last_s:
    cmp dword [rbx + N_LO], 0
    jge .to_reg
    sub r14d, 0x1000
    jmp .to_reg
.root:
    ; akar satu angka: lewat float, pasti pas kalo a = kuadrat
    mov ecx, [rbx + N_A]
    mov edx, SCRATCH
    call reg_of
    RRR 0x1E220000, V31, eax, 0     ; scvtf
    RRR 0x1E21C000, V31, V31, 0     ; fsqrt
    mov esi, V31
    mov r14d, 0x1E380000            ; fcvtzs
.to_reg:
    mov r13d, [rbx + N_LOC]
    cmp r13d, LOC_STACK
    jb .to_go
    mov r13d, SCRATCH
.to_go:
    RRR r14d, r13d, esi, 0
    cmp dword [rbx + N_LOC], LOC_STACK
    jb .r
    mov ecx, r13d
    mov edx, [rbx + N_W]
    mov r8d, 2
    mov eax, STR_W
    call mem_stk
    jmp .r

.splat:
    mov ecx, [rbx + N_A]
    call is_const
    jne .sp_var
    ; pola 32 bit
    test r13d, r13d
    jz .sp_pat
    cmp r13d, 1
    je .sp_h
    and eax, 0xFF
    imul eax, eax, 0x01010101
    jmp .sp_pat
.sp_h:
    and eax, 0xFFFF
    imul eax, eax, 0x00010001
.sp_pat:
    mov r14d, 0x4F000400
    test eax, eax
    jz .sp_imm
    mov r14d, 0x6F000400
    cmp eax, -1
    je .sp_imm
    mov ecx, SCRATCH
    mov edx, eax
    call mov_ri
    RRR 0x4E040C00, r12d, SCRATCH, 0
    jmp .sp_iota
.sp_imm:
    RRR r14d, r12d, 0, 0
    jmp .sp_iota
.sp_var:
    mov ecx, [rbx + N_A]
    mov edx, SCRATCH
    call reg_of
    mov edi, eax
    mov ecx, r13d
    mov eax, 4
    shr eax, cl
    shl eax, 16
    or eax, 0x4E000C00
    mov r14d, eax
    RRR r14d, r12d, edi, 0
.sp_iota:
    cmp word [rbx + N_AUX], 0
    je .r
    ; + 0 1 2 3 ..
    mov ecx, X8
    mov edx, P_IOTA
    call adr_to
    lea rcx, [v_ldr]
    ; q buat lajur 8 bit, d buat 16, s buat 32
    mov eax, 2
    sub eax, r13d
    mov r14d, [rcx + rax * 4]
    RRR r14d, V31, X8, 0
    mov ecx, V31
    mov edx, 2
    mov r8d, r13d
    xor r9d, r9d
    call v_widen
    or r15d, 0x4E208400
    cmp word [rbx + N_AUX], 1
    je .io_op
    or r15d, 0x20000000
.io_op:
    RRR r15d, r12d, r12d, V31
    jmp .r

.load:
    mov ecx, r13d
    call v_addr
    mov r14d, eax                   ; lajur di memori
    sub eax, r13d
    lea rcx, [v_ldr]
    mov edi, [rcx + rax * 4]
    or edi, edx
    mov edx, [ea_reg]
    RRR edi, r12d, edx, 0
    mov eax, [rbx + N_C]
    mov rcx, [av_range]
    mov eax, [rcx + rax * 8]
    shr eax, 31
    mov r9d, eax
    mov ecx, r12d
    mov edx, r14d
    mov r8d, r13d
    call v_widen
.r:
    ENDF
RODATA
    align 4, db 0
v_ldr dd 0x3DC00000, 0xFD400000, 0xBD400000
v_str dd 0x3D800000, 0xFD000000, 0xBD000000
CODE_AFTER_RODATA

; register ea_reg + jarak = alamat elemen array node rbx, ecx = lajur nodenya (3 = double).
; balik eax = lajur di memori (0 = 32 bit, 1 = 16, 2 = 8), edx = jaraknya, tinggal ditempel ke ldr / str
FUNC v_addr
    mov r13d, ecx
    mov ecx, [rbx + N_C]
    call win_text
    jnz .window
    mov ecx, [rbx + N_C]
    call el_size
    shr eax, 1
    mov edi, eax
    ; yang diakses: 16 byte dikurangin yang dilebarin
    lea r14d, [rax + r13 + 2]
    cmp eax, 4
    jne .size
    dec edi                         ; double
    mov r14d, 4
.size:
    mov ecx, [rbx + N_C]
    call var_va
    mov r12d, eax
    mov ecx, [rbx + N_A]
    mov edx, X17
    call reg_of
    mov esi, eax
    mov eax, [rbx + N_D]
    dec eax
    mov ecx, edi
    shl eax, cl
    lea ecx, [eax + r12d]
    mov edx, esi
    mov r8d, edi
    mov r9d, r14d
    mov r10d, r12d
    call ea_get
    mov ecx, r14d
    shr eax, cl
    shl eax, 10
    mov edx, eax
    mov eax, 2
    sub eax, edi
    ENDF
.window:
    mov r12d, eax
    mov ecx, [rbx + N_A]
    mov edx, X17
    call reg_of
    mov esi, eax
    mov ecx, r12d
    mov edx, [rbx + N_D]
    dec edx
    call win_base
    RRR 0x8B204000 | (2 << 13), X8, X8, esi
    mov dword [ea_reg], X8
    mov eax, 2
    xor edx, edx
    ENDF

; lebarin isi v ecx dari lajur edx jadi lajur r8d (0 = 32, 1 = 16, 2 = 8). r9d = 1 kalo bertanda
FUNC v_widen
    mov ebx, ecx
    mov esi, edx
    mov edi, r8d
    mov r12d, 0x2F08A400
    test r9d, r9d
    jz .l
    mov r12d, 0x0F08A400
.l:
    cmp esi, edi
    je .r
    mov r13d, r12d
    cmp esi, 2
    je .go
    add r13d, 0x80000
.go:
    RRR r13d, ebx, ebx, 0
    dec esi
    jmp .l
.r:
    ENDF

; simpan node simd ke array: node rbx = store
FUNC v_store
    mov ecx, [rbx + N_B]
    call v_loc
    mov esi, eax
    movzx r13d, byte [rbx + N_FL]
    shr r13d, 2
    and r13d, 3
    mov ecx, r13d
    call v_addr
    mov r15d, 0x3D800000
    or r15d, edx
    cmp r13d, 3
    je .go
    mov r14d, eax
    sub eax, r13d
    lea rcx, [v_str]
    mov r15d, [rcx + rax * 4]
    or r15d, edx
.l:
    cmp r13d, r14d
    je .go
    ; disempitin dulu di v31
    mov edi, 0x0E612800
    test r13d, r13d
    jz .n
    mov edi, 0x0E212800
.n:
    RRR edi, V31, esi, 0
    mov esi, V31
    inc r13d
    jmp .l
.go:
    mov edx, [ea_reg]
    RRR r15d, esi, edx, 0
    ENDF
