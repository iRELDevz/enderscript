; angka pecahan (double) di emitter x64 / x86. nilainya di register simd, xmm0 register bantu.
; di versi avx2 instruksinya pakai bentuk avx juga, biar ga nyampur

%define FX (X0F | XF2)          ; bentuk sd
%define FX_LOAD  (0x10 | FX)
%define FX_STORE (0x11 | FX)
%define FX_XOR   (0x57 | X0F)
%define FX_COMI  (0x2E | X0F | X66)

; tabel konstanta di belakang kode. tiap pemakaian nyimpen alamat pemakaian sebelumnya, diisi di ujung
%define FC_LO   0
%define FC_HI   4
%define FC_LINK 8
%define FC_NEXT 12
%define FC_REC  16
%define FC_HASH 1024
BSS
fk_tab  resq 1
fk_cnt  resd 1
fk_cap  resd 1
fk_ref  resd 1                  ; operand memori instruksi berikutnya itu konstanta nomor segini
fk_hash resd FC_HASH
CODE

; ecx, edx = isi -> eax = nomor konstantanya (mulai 1)
FUNC fk_find
    mov esi, ecx
    mov edi, edx
    imul eax, ecx, 0x9E3779B1
    add eax, edx
    imul eax, eax, 0x85EBCA6B
    shr eax, 22
    lea rbx, [fk_hash]
    lea rbx, [rbx + rax * 4]
    mov eax, [rbx]
.l:
    test eax, eax
    jz .new
    mov ecx, eax
    shl rcx, 4
    add rcx, [fk_tab]
    cmp [rcx + FC_LO], esi
    jne .n
    cmp [rcx + FC_HI], edi
    je .r
.n:
    mov eax, [rcx + FC_NEXT]
    jmp .l
.new:
    mov eax, [fk_cnt]
    inc eax
    cmp eax, [fk_cap]
    jb .room
    ; tabelnya digedein dua kali
    mov r12d, [fk_cap]
    lea r13d, [r12 + r12 + 256]
    mov [fk_cap], r13d
    mov ecx, r13d
    shl ecx, 4
    call mem_alloc
    mov r14, rax
    mov rcx, rax
    mov rdx, [fk_tab]
    mov r8d, r12d
    shl r8d, 4
    call mem_copy
    mov [fk_tab], r14
    mov eax, [fk_cnt]
    inc eax
.room:
    mov [fk_cnt], eax
    mov ecx, eax
    shl rcx, 4
    add rcx, [fk_tab]
    mov [rcx + FC_LO], esi
    mov [rcx + FC_HI], edi
    mov dword [rcx + FC_LINK], 0
    mov edx, [rbx]
    mov [rcx + FC_NEXT], edx
    mov [rbx], eax
.r:
    ENDF

; r/m = konstanta ecx, edx
rm_fc:
    call fk_find
    mov [fk_ref], eax
    xor ecx, ecx
    jmp rm_abs

; ins mau nulis alamat konstanta fk_ref di rdi -> eax = isinya buat sekarang
fk_note:
    mov ecx, [fk_ref]
    mov dword [fk_ref], 0
    xor eax, eax
    cmp dword [o_pass], 0
    je .r
    shl rcx, 4
    add rcx, [fk_tab]
    mov eax, [rcx + FC_LINK]
    mov rdx, rdi
    sub rdx, [g_image]
    ; bit 31: ada satu byte angka di belakang alamatnya
    mov r8d, [e_ilen]
    shl r8d, 31
    or edx, r8d
    mov [rcx + FC_LINK], edx
.r:
    ret

; semua kode udah ditulis: tabelnya ditaruh di belakangnya, alamatnya diisi
FUNC fk_write
    cmp dword [fk_cnt], 0
    je .r
    mov rdi, [o_ptr]
    cmp rdi, [o_lim]
    jae too_large
    mov rbx, [g_image]
.pad:
    mov eax, edi
    sub eax, ebx
    test eax, 7
    jz .go
    mov byte [rdi], 0xCC
    inc rdi
    jmp .pad
.go:
    xor esi, esi
.c:
    cmp esi, [fk_cnt]
    jae .done
    inc esi
    mov ecx, esi
    shl rcx, 4
    add rcx, [fk_tab]
    mov edx, [rcx + FC_LINK]
    test edx, edx
    jz .c                           ; ga jadi dipake
    mov eax, [rcx + FC_LO]
    mov [rdi], eax
    mov eax, [rcx + FC_HI]
    mov [rdi + 4], eax
.l:
    mov r8d, edx
    shr r8d, 31
    and edx, 0x7FFFFFFF
    mov ecx, [rbx + rdx]
    mov rax, rdi
    sub rax, rbx
%ifdef CPU_X64
    sub eax, edx
    sub eax, r8d
    sub eax, 4
%else
    add eax, IMG_VA
%endif
    mov [rbx + rdx], eax
    mov edx, ecx
    test edx, edx
    jnz .l
    add rdi, 8
    jmp .c
.done:
    mov [o_ptr], rdi
.r:
    ENDF

; ---- operand

; r/m = tempat node ecx (pecahan)
f_rm:
    ND rax, ecx
    mov edx, [rax + N_LOC]
    cmp edx, LOC_STACK
    jb .reg
    je .stack
    cmp byte [rax + N_OP], O_FCONST
    je .const
    mov ecx, [rax + N_C]
    call var_va
    mov ecx, eax
    jmp rm_abs
.reg:
    mov ecx, edx
    jmp rm_reg
.stack:
    mov edx, [rax + N_W]
    mov ecx, 4
    jmp rm_base
.const:
    mov ecx, [rax + N_C]
    mov edx, [rax + N_D]
    jmp rm_fc

; instruksi ecx, kolom reg edx, r/m udah diisi. f_ins: reg itu juga asal pertama, f_ins1: ga ada asal pertama
f_ins:
    mov dword [v_len], 0
    jmp vins
f_ins1:
    mov dword [v_len], 0
    jmp vins1

; register ecx = 0.0
f_zero:
    push rcx
    call rm_reg
    pop rdx
    mov ecx, FX_XOR
    jmp f_ins

; register ecx = node edx
f_get:
    ND rax, edx
    mov r8d, [rax + N_LOC]
    cmp r8d, LOC_STACK
    jae .mem
    mov edx, r8d
    jmp f_mov
.mem:
    cmp byte [rax + N_OP], O_FCONST
    jne .load
    mov r8d, [rax + N_C]
    or r8d, [rax + N_D]
    test r8d, r8d
    jz f_zero
.load:
    push rcx
    mov ecx, edx
    call f_rm
    pop rdx
    mov ecx, FX_LOAD
    jmp f_ins1

; register ecx = register edx
f_mov:
    cmp ecx, edx
    je .r
    push rcx
    mov ecx, edx
    call rm_reg
    pop rdx
    mov ecx, 0x28 | X0F
    jmp f_ins1
.r:
    ret

; register edx ke tempat node rbx
f_set:
    mov ecx, [rbx + N_LOC]
    cmp ecx, LOC_STACK
    jb f_mov
    push rdx
    mov rcx, rbx
    sub rcx, [ir]
    call f_rm
    pop rdx
    mov ecx, FX_STORE
    jmp f_ins1

; node edx ada di register? eax = registernya. kalo ga, dimuat dulu ke ecx
f_reg:
    ND rax, edx
    mov eax, [rax + N_LOC]
    cmp eax, LOC_STACK
    jb .r
    push rcx
    call f_get
    pop rax
.r:
    ret

; ---- salinan phi

; phi ecx = node edx
f_move:
    push rbx
    push rbx
    ND rbx, ecx
    mov ecx, [rbx + N_LOC]
    cmp ecx, LOC_STACK
    jb .get
    mov ecx, VEC0
    call f_reg
    mov edx, eax
    pop rcx
    push rcx
    call f_set
    jmp .r
.get:
    call f_get
.r:
    pop rbx
    pop rbx
    ret

; tuker isi node ecx sama edx
FUNC f_swap
    mov esi, ecx
    mov edi, edx
    ND rax, esi
    mov r12d, [rax + N_LOC]
    ND rax, edi
    mov r13d, [rax + N_LOC]
    cmp r12d, LOC_STACK
    jae .a_mem
    cmp r13d, LOC_STACK
    jae .mem
.regs:
    mov ecx, VEC0
    mov edx, r12d
    call f_mov
    mov ecx, r12d
    mov edx, r13d
    call f_mov
    mov ecx, r13d
    mov edx, VEC0
    call f_mov
    jmp .r
.a_mem:
    cmp r13d, LOC_STACK
    jae .both
    xchg esi, edi
    xchg r12d, r13d
.mem:
    ; esi di register r12, edi di memori
    mov ecx, VEC0
    mov edx, r12d
    call f_mov
    mov ecx, r12d
    mov edx, edi
    call f_get
    mov ecx, edi
    call f_rm
    mov edx, VEC0
    mov ecx, FX_STORE
    call f_ins1
    jmp .r
.both:
    ; dua-duanya masuk xmm0, satu di separo atas
    mov ecx, VEC0
    mov edx, esi
    call f_get
    mov ecx, edi
    call f_rm
    mov edx, VEC0
    mov ecx, 0x16 | X0F | X66
    call f_ins
    mov ecx, edi
    call f_rm
    mov edx, VEC0
    mov ecx, FX_STORE
    call f_ins1
    mov ecx, esi
    call f_rm
    mov edx, VEC0
    mov ecx, 0x17 | X0F | X66
    call f_ins1
.r:
    ENDF

; ---- perbandingan

; node O_FCMP rbx -> eax = kondisi yang bener kalo perbandingannya bener
FUNC f_cond
    mov esi, [rbx + N_A]
    mov edi, [rbx + N_B]
    movzx r12d, word [rbx + N_AUX]
    cmp r12d, FC_EQ
    jae .eq
    ; a < b: b dibanding a, nan jadi kayak lebih kecil
    mov ecx, VEC0
    mov edx, edi
    call f_reg
    push rax
    push rax
    mov ecx, esi
    call f_rm
    pop rdx
    pop rdx
    mov ecx, FX_COMI
    call f_ins1
    mov eax, C_UGT
    cmp r12d, FC_LE
    jb .inv
    mov eax, C_UGE
.inv:
    and r12d, 1
    xor eax, r12d
    jmp .r
.eq:
    ; konstanta yang di memori masuk register, biar yang satunya bebas
    ND rax, edi
    cmp dword [rax + N_LOC], LOC_HOME
    jne .eq_go
    xchg esi, edi
.eq_go:
    mov ecx, VEC0
    mov edx, esi
    call f_get
    mov ecx, edi
    call f_rm
    mov dword [e_ilen], 1
    mov edx, VEC0
    mov ecx, 0xC2 | FX
    call f_ins
    mov eax, 4                      ; beda, atau ada nan-nya: semua bitnya 1
    call o1
    mov ecx, VEC0
    call rm_reg
    mov edx, VEC0
    mov ecx, FX_COMI
    call f_ins1
    mov eax, C_NP
    and r12d, 1
    xor eax, r12d
.r:
    ENDF

; ---- nilai

; register r12d = node pecahan esi dibuang komanya. cpu ngasih INT_MIN kalo ga muat: yang kegedean
; jadi INT_MAX, nan jadi 0
f_to_int:
    push rsi
    mov ecx, VEC0
    mov edx, esi
    call f_reg
    mov esi, eax
    mov ecx, eax
    call rm_reg
    mov edx, r12d
    mov ecx, 0x2C | FX              ; cvttsd2si r, x
    call f_ins1
    mov ecx, r12d
    call rm_reg
    mov dword [e_ilen], 1
    mov edx, 7
    mov ecx, 0x83
    call ins
    mov eax, 1                      ; cmp r, 1
    call o1
    mov eax, 0x71                   ; jno
    call .jump
    push rax
    mov ecx, esi
    call rm_reg
    mov edx, esi
    mov ecx, FX_COMI                ; nan?
    call f_ins1
    mov ecx, esi
    call rm_reg
    mov edx, r12d
    mov ecx, 0x50 | X0F | X66       ; movmskpd r, x
    call f_ins1
    mov eax, 0x7A                   ; jp
    call .jump
    push rax
    mov ecx, r12d
    call rm_reg
    mov dword [e_ilen], 1
    mov edx, 4
    mov ecx, 0x83
    call ins
    mov eax, 1                      ; and r, 1
    call o1
    mov ecx, r12d
    call rm_reg
    mov edx, INT_MAX
    xor ecx, ecx
    call alu_mi                     ; add r, INT_MAX
    mov eax, 0xEB
    call .jump
    pop rcx
    push rax
    call .land
    mov ecx, r12d
    call rm_reg
    mov edx, r12d
    mov ecx, 0x31                   ; xor r, r
    call ins
    pop rcx
    call .land
    pop rcx
    call .land
    mov dword [fl_node], 0
    mov dword [fl_val], 0
    pop rsi
    ret
; lompatan pendek eax -> rax = alamat jaraknya
.jump:
    call o1
    xor eax, eax
    call o1
    mov rax, [o_ptr]
    dec rax
    ret
; jarak di rcx diisi: nyampenya di sini
.land:
    mov rax, [o_ptr]
    sub rax, rcx
    dec eax
    mov [rcx], al
    ret

; node pecahan rbx dihitung ke tempatnya
FUNC f_value
    mov r12d, [rbx + N_LOC]
    movzx r13d, byte [rbx + N_OP]
    cmp r12d, LOC_HOME
    je .r
    cmp r12d, LOC_STACK
    jb .dst
    mov r12d, VEC0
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
    mov r14d, 0x58 | FX
    mov r15d, 1                     ; operandnya boleh dituker
    cmp r13d, O_FADD
    je .bin
    mov r14d, 0x59 | FX
    cmp r13d, O_FMUL
    je .bin
    xor r15d, r15d
    mov r14d, 0x5C | FX
    cmp r13d, O_FSUB
    je .bin
    mov r14d, 0x5E | FX
.bin:
    ND rax, esi
    mov r8d, [rax + N_LOC]
    ND rcx, edi
    mov r9d, [rcx + N_LOC]
    test r15d, r15d
    jz .fixed
    ; yang di memori di kanan, yang udah di register hasil di kiri
    cmp r9d, r12d
    je .swap
    cmp r8d, LOC_STACK
    jb .fixed
    cmp r9d, LOC_STACK
    jae .fixed
.swap:
    xchg esi, edi
    xchg r8d, r9d
.fixed:
    cmp dword [v_avx], 0
    je .sse
    ; tiga operand
    mov ecx, r12d
    cmp r9d, r12d
    jne .v_a
    mov ecx, VEC0
.v_a:
    mov edx, esi
    call f_reg
    push rax
    push rax
    mov ecx, edi
    call f_rm
    pop rax
    pop rax
    mov [v_src], eax
    mov dword [v_len], 0
    mov edx, r12d
    mov ecx, r14d
    or ecx, XV
    call ins
    jmp .put
.sse:
    cmp r9d, r12d
    jne .s_go
    cmp r8d, r12d
    je .s_go
    ; b udah nempatin register hasil
    mov ecx, VEC0
    mov edx, esi
    call f_get
    mov ecx, edi
    call f_rm
    mov edx, VEC0
    mov ecx, r14d
    call f_ins
    mov edx, VEC0
    mov ecx, r12d
    call f_mov
    jmp .put
.s_go:
    mov ecx, r12d
    mov edx, esi
    call f_get
    mov ecx, edi
    call f_rm
    mov edx, r12d
    mov ecx, r14d
    call f_ins
.put:
    mov edx, r12d
    call f_set
    jmp .r

.const:
    mov eax, [rbx + N_C]
    or eax, [rbx + N_D]
    mov ecx, r12d
    test eax, eax
    jnz .const_mem
    call f_zero
    jmp .put
.const_mem:
    mov ecx, [rbx + N_C]
    mov edx, [rbx + N_D]
    call rm_fc
    jmp .get
.loadv:
    mov ecx, [rbx + N_C]
    call var_va
    mov ecx, eax
    call rm_abs
    jmp .get
.load:
    mov rcx, rbx
    call rm_elem
.get:
    mov edx, r12d
    mov ecx, FX_LOAD
    call f_ins1
    jmp .put

.sel:
    ; pindahan ga ngerusak flag, jadi yang salah dimuat dulu, terus ditimpa kalo kondisinya bener
    mov ecx, esi
    call c_cond
    mov r14d, eax
    mov esi, [rbx + N_C]
    ND rax, edi
    cmp [rax + N_LOC], r12d
    je .sel_b
    mov ecx, r12d
    mov edx, esi
    call f_get
    mov esi, edi
    xor r14d, 1
.sel_b:
    call new_label
    mov r13d, eax
    mov ecx, eax
    mov eax, r14d
    call c_jcc
    mov ecx, r12d
    mov edx, esi
    call f_get
    mov ecx, r13d
    call put_label
    jmp .put

    ; satu lajur dari node simd a
.lane:
    movzx r14d, word [rbx + N_AUX]
    ND rax, esi
    mov esi, [rax + N_LOC]
    cmp esi, LOC_STACK
    jb .lane_reg
    mov ecx, esi
    call rm_reg
    lea eax, [r14 * 8]
    add [m_disp], eax
    jmp .get
.lane_reg:
    test r14d, 2
    jz .lane_low
    ; dua lajur atas turun ke bawah
    mov dword [e_ilen], 1
    mov dword [v_len], 1
    mov ecx, r12d
    call rm_reg
    mov edx, esi
    mov ecx, 0x19 | X3A | X66
    call vins1
    mov eax, 1
    call o1
    mov dword [v_len], 0
    mov esi, r12d
.lane_low:
    test r14d, 1
    jnz .lane_odd
    mov ecx, r12d
    mov edx, esi
    call f_mov
    jmp .put
.lane_odd:
    cmp dword [v_avx], 0
    jne .lane_avx
    mov ecx, r12d
    mov edx, esi
    call f_mov
    mov esi, r12d
.lane_avx:
    mov ecx, esi
    call rm_reg
    mov [v_src], esi
    mov dword [v_len], 0
    mov edx, r12d
    mov ecx, 0x15 | X0F | X66
    call vins_go
    jmp .put

.i2f:
    ; dikosongin dulu, biar ga nunggu isi lamanya
    mov ecx, r12d
    call f_zero
    mov ecx, esi
    call loc_of
    cmp eax, LOC_NONE
    je .i2f_const
    mov ecx, esi
    call rm_node
    jmp .i2f_go
.i2f_const:
    mov ecx, SCRATCH
    mov edx, esi
    call mov_rn
    mov ecx, SCRATCH
    call rm_reg
.i2f_go:
    mov edx, r12d
    mov ecx, 0x2A | FX
    call f_ins
    jmp .put

.neg:
    ; topengnya di register: xor. selain itu lewat xmm0
    mov ecx, VEC0
    mov edx, edi
    call f_reg
    mov r14d, eax
    ND rcx, esi
    mov r8d, [rcx + N_LOC]
    cmp r12d, r14d
    jne .neg_get
    ; topengnya nempatin hasilnya
    cmp r8d, LOC_STACK
    jb .neg_xor
    mov ecx, VEC0
    mov edx, esi
    call f_get
    mov r8d, VEC0
    cmp r12d, VEC0
    jne .neg_xor
    ; semuanya di memori: kali -1
    xor ecx, ecx
    mov edx, 0xBFF00000
    call rm_fc
    mov edx, VEC0
    mov ecx, 0x59 | FX
    call f_ins
    mov edx, VEC0
    mov ecx, r12d
    call f_mov
    jmp .put
.neg_get:
    mov ecx, r12d
    mov edx, esi
    call f_get
    mov r8d, r14d
.neg_xor:
    mov ecx, r8d
    call rm_reg
    mov edx, r12d
    mov ecx, FX_XOR
    call f_ins
    jmp .put
.r:
    ENDF

; ---- efek

; variabel node rbx (O_STOREV) = node esi
f_storev:
    mov ecx, VEC0
    mov edx, esi
    call f_reg
    push rax
    push rax
    mov ecx, [rbx + N_C]
    call var_va
    mov ecx, eax
    call rm_abs
    pop rdx
    pop rdx
    mov ecx, FX_STORE
    jmp f_ins1

; elemen node rbx (O_STORE) = node edi
f_store:
    mov ecx, VEC0
    mov edx, edi
    call f_reg
    push rax
    push rax
    mov rcx, rbx
    call rm_elem
    pop rdx
    pop rdx
    mov ecx, FX_STORE
    jmp f_ins1

; semua elemen (r14d = byte-nya) = node esi. polanya disusun di tempat pola runtime
f_fill:
    mov ecx, VEC0
    mov edx, esi
    call f_reg
    push rax
    push rax
    mov ecx, STATE_VA + S_PAT
    call rm_abs
    pop rdx
    push rdx
    mov ecx, FX_STORE
    call f_ins1
    mov ecx, STATE_VA + S_PAT + 8
    call rm_abs
    pop rdx
    pop rdx
    mov ecx, FX_STORE
    call f_ins1
    xor ecx, ecx
    mov edx, STATE_VA + S_PAT
    jmp mov_ri

; isi node esi nol? lompat ke label ecx. yang minus nol kena juga, nan ga
f_zchk:
%ifdef CPU_X64
    push rcx
    ND rax, esi
    mov edx, [rax + N_LOC]
    cmp edx, LOC_STACK
    jae .mem
    mov ecx, SCRATCH
    push rdx
    call rm_reg
    pop rdx
    mov ecx, 0x7E | X0F | X66 | XW
    cmp dword [v_avx], 0
    je .sse
    mov dword [v_src], 0
    mov dword [v_len], 0
    or ecx, XV
.sse:
    call ins
    jmp .go
.mem:
    mov ecx, esi
    call f_rm
    mov edx, SCRATCH
    mov ecx, 0x8B | XW
    call ins
.go:
    mov ecx, SCRATCH
    call rm_reg
    mov edx, SCRATCH
    mov ecx, 0x01 | XW
    call ins
    pop rcx
    mov eax, C_EQ
    jmp c_jcc
%endif

; info buat pembagi register, node pecahan rbx
f_info:
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_STREQ
    je .call
    cmp eax, O_INPUT
    jne .r
    mov dword [ci_late], R_FCALL
    cmp byte [rbx + N_AUX], 2
    je .r
.call:
    mov dword [ci_late], R_CALL
    cmp dword [v_avx], 0
    je .r
    mov dword [ci_late], R_CALLY
.r:
    ret
