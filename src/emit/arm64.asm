; emitter arm64. x16 x17 x8 selalu jadi register bantu, x28 = stack kita, x18 punya windows,
; x29 = batas stack kalo ada fungsi rekursif.
; alamat selalu relatif ke pc, jadi programnya bisa dimuat di mana aja.

RODATA
reg_order:
    db 9, 10, 11, 12, 13, 14, 15, 0, 1, 2, 3, 4, 5, 6, 7, 19, 20, 21, 22, 23, 24, 25, 26, 27, 0xFF
vec_order:
    db 32, 33, 34, 35, 36, 37, 38, 39, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 0xFF
; kondisi kita -> kondisi arm
cc_tab db 0, 1, 11, 10, 13, 12, 3, 2, 9, 8
       db 4, 5                          ; C_NEG, C_NEG ^ 1: tandanya doang
; nzcv yang bikin kondisi itu bener
nz_tab db 4, 0, 2, 0, 8, 0, 1, 0, 2, 0, 0, 8, 0, 4
CODE_AFTER_RODATA

%define V31 31               ; register simd bantu
%define F30 30               ; dua register bantu pecahan
%define F31 31
%define R_CALL (7 << 9)
%define IMG_VA (T_RVA + T_OFF - P_HEAD)
%define X8  8
%define X17 17
%define WZR 31

BSS
end_lab resd 1
data_va resd 1
pool_va resd 1
CODE

; ---- instruksi dasar. bentuk umum: eax = opcode, ecx = rd, edx = rn, r8d = rm

; op | rm << 16 | rn << 5 | rd
o_rrr:
    shl r8d, 16
    or eax, r8d
    shl edx, 5
    or eax, edx
    or eax, ecx
    jmp o4

%macro RRR 4            ; opcode, rd, rn, rm
    %ifnidn %4, r8d
    mov r8d, %4
    %endif
    %ifnidn %3, edx
    mov edx, %3
    %endif
    %ifnidn %2, ecx
    mov ecx, %2
    %endif
    mov eax, %1
    call o_rrr
%endmacro

; ecx = register, edx = register asal (32-bit)
mov_rr:
    cmp ecx, edx
    je .r
    mov eax, edx
    shl eax, 16
    or eax, ecx
    or eax, 0x2A0003E0
    jmp o4
.r:
    ret

; ecx = register, edx = angka
mov_ri:
    push rbx
    push rsi
    mov ebx, edx
    mov esi, ecx
    mov eax, edx
    shr eax, 16
    jz_ eax, .low
    cmp eax, 0xFFFF
    je .neg
    mov eax, ebx
    and eax, 0xFFFF
    jz_ eax, .high
    shl eax, 5
    or eax, esi
    or eax, 0x52800000
    call o4
    mov eax, ebx
    shr eax, 16
    shl eax, 5
    or eax, esi
    or eax, 0x72A00000
    jmp .put
.high:
    mov eax, ebx
    shr eax, 16
    shl eax, 5
    or eax, esi
    or eax, 0x52A00000
    jmp .put
.low:
    mov eax, ebx
    shl eax, 5
    or eax, esi
    or eax, 0x52800000
    jmp .put
.neg:
    mov eax, ebx
    not eax
    and eax, 0xFFFF
    shl eax, 5
    or eax, esi
    or eax, 0x12800000
.put:
    pop rsi
    pop rbx
    jmp o4

; ecx = rd, edx = rn, r8d = angka: rd = rn + angka
add_ri:
    cmp edx, WZR                    ; register 31 di bentuk angka itu sp, bukan nol
    jne .reg
    mov edx, r8d
    jmp mov_ri
.reg:
    push rbx
    push rsi
    push rdi
    mov ebx, ecx
    mov esi, edx
    mov edi, r8d
    mov r9d, 0x11000000
    test edi, edi
    jns .go
    neg edi
    mov r9d, 0x51000000
.go:
    test edi, edi
    js .big
    cmp edi, 4096
    jb .small
    mov eax, edi
    and eax, 4095
    jnz_ eax, .big
    cmp edi, 0x1000000
    jae .big
    shr edi, 12
    or r9d, 0x400000
.small:
    shl edi, 10
    mov eax, r9d
    or eax, edi
    shl esi, 5
    or eax, esi
    or eax, ebx
    pop rdi
    pop rsi
    pop rbx
    jmp o4
.big:
    mov edi, r8d
    mov edx, edi
    call kr_find
    mov r8d, eax
    cmp eax, -1
    jne .have
    mov edx, edi
    mov ecx, X17
    call mov_ri
    mov r8d, X17
.have:
    mov ecx, ebx
    mov edx, esi
    mov eax, 0x0B000000
    call o_rrr
    pop rdi
    pop rsi
    pop rbx
    ret

; bandingin register ecx sama angka edx
cmp_ri:
    mov dword [fl_node], 0
    cmp ecx, WZR
    je .big
    mov eax, edx
    mov r8d, 0x71000000
    test eax, eax
    jns .go
    neg eax
    mov r8d, 0x31000000
.go:
    test eax, eax
    js .big
    cmp eax, 4096
    jae .big
    shl eax, 10
    shl ecx, 5
    or eax, ecx
    or eax, r8d
    or eax, WZR
    jmp o4
.big:
    push rcx
    push rcx
    call kr_find
    mov r8d, eax
    cmp eax, -1
    jne .have
    mov ecx, X17
    call mov_ri
    mov r8d, X17
.have:
    pop rdx
    pop rdx
    mov ecx, WZR
    mov eax, 0x6B000000
    jmp o_rrr

; eax = topeng -> eax = immr << 16 | imms << 10, 0 kalo ga bisa jadi angka langsung
mask_imm:
    ; satu deret bit 1 (boleh muter)
    test eax, eax
    jz_ eax, .no
    cmp eax, -1
    je .no
    xor edx, edx                    ; putaran
.rot:
    ; geser sampai bit 0 = 1 dan bit 31 = 0
    mov ecx, eax
    and ecx, 1
    jz_ ecx, .turn
    test eax, eax
    jns .aligned
.turn:
    mov ecx, eax
    shr eax, 1
    shl ecx, 31
    or eax, ecx
    inc edx
    cmp edx, 32
    jb .rot
.no:
    xor eax, eax
    ret
.aligned:
    lea ecx, [eax + 1]
    test ecx, eax
    jnz .no
    ; banyak bit 1
    xor ecx, ecx
.count:
    shr eax, 1
    test eax, eax
    jz .counted
    inc ecx
    jmp .count
.counted:
    ; dikembaliin: nilai = deret diputer ke kanan sebanyak 32 - edx
    mov eax, 32
    sub eax, edx
    and eax, 31
    shl eax, 16
    shl ecx, 10
    or eax, ecx
    or eax, 1                       ; tanda ketemu, dibuang sama yang manggil
    ret

; geser: ecx = rd, edx = rn, r8d = banyaknya, eax = O_SHL / O_SHR / O_SAR
shift_ri:
    cmp eax, O_SHL
    jne .right
    mov eax, 31
    sub eax, r8d
    shl eax, 10
    mov r9d, 32
    sub r9d, r8d
    and r9d, 31
    mov r8d, r9d
    or eax, 0x53000000
    jmp o_rrr
.right:
    cmp eax, O_SHR
    mov eax, 0x53007C00
    je o_rrr
    mov eax, 0x13007C00
    jmp o_rrr

; ---- alamat

; ecx = register, edx = alamat (relatif ke awal image): register = alamat
adr_to:
    push rbx
    push rsi
    mov ebx, ecx
    mov esi, edx
    call here_va
    cmp dword [o_pass], 0
    je .page
    mov ecx, esi
    sub ecx, eax
    lea edx, [ecx + 0xFFFFC]
    cmp edx, 0x1FFFF8
    ja .page
    mov eax, ecx
    and eax, 3
    shl eax, 29
    sar ecx, 2
    and ecx, 0x7FFFF
    shl ecx, 5
    or eax, ecx
    or eax, ebx
    or eax, 0x10000000
    jmp .put
.page:
    mov ecx, ebx
    mov edx, esi
    call adrp_to
    and esi, 4095
    shl esi, 10
    mov eax, ebx
    shl eax, 5
    or eax, ebx
    or eax, esi
    or eax, 0x91000000
.put:
    pop rsi
    pop rbx
    jmp o4

; ecx = register, edx = alamat: register = awal halamannya
adrp_to:
    push rcx
    push rdx
    call here_va
    pop rdx
    pop rcx
    shr eax, 12
    shr edx, 12
    sub edx, eax
    mov eax, edx
    and eax, 3
    shl eax, 29
    sar edx, 2
    and edx, 0x7FFFF
    shl edx, 5
    or eax, edx
    or eax, ecx
    or eax, 0x90000000
    jmp o4

here_va:
    mov rax, [o_ptr]
    sub rax, [g_image]
    add eax, IMG_VA
    ret

; akses memori di alamat tetap: ecx = register data, edx = alamat, eax = opcode bentuk angka, r8d = log2 ukuran
mem_abs:
    push rbx
    push rsi
    push rdi
    push r12
    mov ebx, ecx
    mov esi, edx
    mov edi, eax
    mov r12d, r8d
    mov ecx, X8
    call adrp_to
    and esi, 4095
    mov ecx, r12d
    shr esi, cl
    shl esi, 10
    mov eax, edi
    or eax, esi
    or eax, (X8 << 5)
    or eax, ebx
    pop r12
    pop rdi
    pop rsi
    pop rbx
    jmp o4

; akses stack: ecx = register, edx = jarak, eax = opcode bentuk angka, r8d = log2 ukuran
mem_stk:
    push rbx
    push rsi
    push rdi
    push r12
    mov ebx, ecx
    mov esi, edx
    mov edi, eax
    mov r12d, r8d
    mov ecx, r12d
    shr edx, cl
    mov eax, 28
    cmp edx, 4096
    jb .go
    ; kejauhan: bagian atasnya ditambah dulu
    mov eax, esi
    shr eax, 12
    shl eax, 10
    or eax, 0x91400000 | (28 << 5) | X8
    call o4
    and esi, 4095
    mov edx, esi
    mov ecx, r12d
    shr edx, cl
    mov eax, X8
.go:
    shl eax, 5
    or eax, edi
    shl edx, 10
    or eax, edx
    or eax, ebx
    pop r12
    pop rdi
    pop rsi
    pop rbx
    jmp o4

%define LDR_W 0xB9400000
%define STR_W 0xB9000000
%define LDR_D 0xFD400000
%define STR_D 0xFD000000

; ecx = variabel -> eax = alamatnya
var_va:
    mov eax, ecx
    shl rax, 5
    add rax, [g_vars]
    mov eax, [rax + VR_OFF]
    add eax, [data_va]
    ret

; ---- isi node ke register

; ecx = register, edx = node
mov_rn:
    mov eax, edx
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .node
    mov edx, [rax + N_LO]
    jmp mov_ri
.node:
    mov edx, [rax + N_LOC]
    cmp edx, LOC_STACK
    jb mov_rr
    ja .home
    mov edx, [rax + N_W]
    mov r8d, 2
    mov eax, LDR_W
    jmp mem_stk
.home:
    push rcx
    mov ecx, [rax + N_C]
    call var_va
    mov edx, eax
    pop rcx
    mov r8d, 2
    mov eax, LDR_W
    jmp mem_abs

; ecx = register bantu, edx = angka -> eax = register yang isinya angka itu
num_reg:
    push rcx
    push rdx
    call kr_find
    pop rdx
    pop rcx
    cmp eax, -1
    jne .r
    push rcx
    push rcx
    call mov_ri
    pop rax
    pop rax
.r:
    ret

; ecx = node, edx = register bantu -> eax = register yang isinya node itu
reg_of:
    mov eax, ecx
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    je .const
    cmp dword [rax + N_LOC], LOC_STACK
    jae .load
    mov eax, [rax + N_LOC]
    ret
.const:
    mov ecx, edx
    mov edx, [rax + N_LO]
    test edx, edx
    jnz num_reg
    mov eax, WZR
    ret
.load:
    push rdx
    mov eax, ecx
    mov ecx, edx
    mov edx, eax
    call mov_rn
    pop rax
    ret

; node ecx konstanta? z kalo iya, eax = nilainya
is_const:
    add rcx, [ir]
    mov eax, [rcx + N_LO]
    cmp byte [rcx + N_OP], O_CONST
    ret

; ---- panggilan sama lompatan

; rcx = label di cetakan, eax = 0x94000000 (bl) atau 0x14000000 (b)
c_rel:
    mov dword [fl_node], 0
    push rax
    lea rax, [tp_start]
    sub rcx, rax
    mov rax, [o_ptr]
    sub rax, [g_image]
    sub ecx, eax
    sar ecx, 2
    and ecx, 0x3FFFFFF
    pop rax
    or eax, ecx
    jmp o4

%macro RT 1
    lea rcx, [%1]
    mov eax, 0x94000000
    call c_rel
%endmacro

; yang di rt/extra.asm
%macro RTX 1
    lea rcx, [%1]
    mov eax, [tx_move]
    sub rcx, rax
    mov eax, 0x94000000
    call c_rel
%endmacro

; yang di rt/cut.asm
%macro RTC 1
    lea rcx, [%1]
    mov eax, [tc_move]
    sub rcx, rax
    mov eax, 0x94000000
    call c_rel
%endmacro

; huruf teks node rbx dicari. hasilnya ke register node itu
c_chr_slow:
    push r12
    push r12
    mov r12d, [rbx + N_LOC]
    cmp r12d, LOC_STACK
    jb .dst
    mov r12d, SCRATCH
.dst:
    ; nomornya dari nol
    mov ecx, [rbx + N_B]
    mov edx, 11
    call reg_of
    shl eax, 5
    or eax, 0x51000400 | 11
    call o4
    mov ecx, 9
    mov edx, [rbx + N_D]
    call mov_ri
    mov ecx, [rbx + N_C]
    call str_va
    mov edx, eax
    mov ecx, 10
    call adr_to
    ND rax, [rbx + N_A]
    cmp word [rax + N_AUX], SQ_BLEN
    je .byte
    RTX p_chr_c
    jmp .got
.byte:
    RTX p_byte_bad
.got:
    mov ecx, r12d
    mov edx, 9
    call mov_rr
    pop r12
    pop r12
    ret

; register ecx isinya angka beberapa byte (edx = NB_*): dibalik urutannya, kecuali yang NB_REV
c_turn:
    test edx, NB_REV
    jnz .r
    push rcx
    push rdx
    mov eax, ecx
    shl eax, 5
    or eax, ecx
    or eax, 0x5AC00800              ; rev
    call o4
    pop rdx
    pop rcx
    and edx, NB_N
    mov eax, 4
    sub eax, edx
    test eax, eax
    jz .r
    shl eax, 19
    or eax, 0x53007C00              ; lsr
    or eax, ecx
    shl ecx, 5
    or eax, ecx
    jmp o4
.r:
    ret

; kosongin buffer output
c_flush:
    RT p_flush
    ret

c_jmp:                  ; ecx = label
    push rcx
    call jump_dist
    pop rcx
    mov edx, 1
    call add_fix
    mov eax, 0x14000000
    jmp o4

; ecx = label, eax = kondisi
c_jcc:
    push rbx
    push rcx
    lea rdx, [cc_tab]
    movzx ebx, byte [rdx + rax]
    call jump_dist
    pop rcx
    lea edx, [eax + 0xFFFF0]
    cmp edx, 0x1FFFE0
    ja .long
    xor edx, edx
    call add_fix
    mov eax, ebx
    or eax, 0x54000000
    pop rbx
    jmp o4
.long:
    ; kejauhan: lompatin satu instruksi b
    push rcx
    mov eax, ebx
    xor eax, 1
    or eax, 0x54000000 | (2 << 5)
    call o4
    pop rcx
    pop rbx
    mov edx, 1
    call add_fix
    mov eax, 0x14000000
    jmp o4

; ecx = posisi, edx = jenis (0 = 19 bit, 1 = 26 bit), eax = tujuan
c_patch:
    mov r8, [o_base]
    add r8, rcx
    sub eax, ecx
    sar eax, 2
    test edx, edx
    jnz .b
    and eax, 0x7FFFF
    shl eax, 5
    jmp .put
.b:
    and eax, 0x3FFFFFF
.put:
    or eax, [r8]
    mov [r8], eax
    ret

c_end_unit:
    test ecx, ecx
    jz .after
    cmp dword [stub_any], 0
    je .r
    call new_label
    mov [end_lab], eax
    mov ecx, eax
    jmp c_jmp
.after:
    mov ecx, [end_lab]
    jmp put_label
.r:
    ret

; ecx = jenis error, edx = baris
c_fail:
    push rcx
    mov ecx, 11
    call mov_ri
    pop rcx
    call fail_of
    mov eax, 0x14000000
    jmp c_rel

; kepala loop paling dalam diratain 16 byte
c_align:
    mov eax, ecx
    add rax, [ir]
    mov edx, [rax + N_B]
.scan:
    mov eax, [rax + N_NEXT]
    cmp eax, edx
    je .inner
    add rax, [ir]
    cmp byte [rax + N_OP], O_LOOP
    jne .scan
    ret
.inner:
    add dword [o_slack], 12
    cmp dword [o_pass], 0
    je .r
.pad:
    mov rax, [o_ptr]
    sub rax, [g_image]
    and eax, 15
    jz_ eax, .r
    mov eax, 0xD503201F
    call o4
    jmp .pad
.r:
    ret

; ---- salinan phi

; phi ecx = node edx
c_move:
    ND rax, ecx
    IS_FLT rax
    je f_move
    push rbx
    mov ebx, ecx
    add rbx, [ir]
    mov ecx, [rbx + N_LOC]
    cmp ecx, LOC_STACK
    jae .mem
    pop rbx
    cmp ecx, VEC0
    jb mov_rn
    mov eax, edx
    add rax, [ir]
    mov edx, [rax + N_LOC]
    sub edx, VEC0
    sub ecx, VEC0
    jmp v_mov
.mem:
    mov ecx, edx
    mov edx, SCRATCH
    call reg_of
    mov ecx, eax
    mov edx, [rbx + N_W]
    pop rbx
    mov r8d, 2
    mov eax, STR_W
    jmp mem_stk

; tuker isi tempat node ecx sama node edx
FUNC c_swap
    mov ebx, ecx
    mov esi, edx
    ND rax, ecx
    IS_FLT rax
    jne .int
    call f_swap
    jmp .r
.int:
    ND rax, ebx
    test byte [rax + N_FL], FL_VEC
    jz .plain
    mov ecx, ebx
    call v_loc
    mov edi, eax
    mov ecx, esi
    call v_loc
    mov esi, eax
    mov ecx, V31
    mov edx, edi
    call v_mov
    mov ecx, edi
    mov edx, esi
    call v_mov
    mov ecx, esi
    mov edx, V31
    call v_mov
    jmp .r
.plain:
    mov ecx, SCRATCH
    mov edx, ebx
    call mov_rn
    mov ecx, X17
    mov edx, esi
    call mov_rn
    mov edx, X17
    mov ecx, ebx
    call .put
    mov edx, SCRATCH
    mov ecx, esi
    call .put
.r:
    ENDF
; node ecx = register edx
.put:
    add rcx, [ir]
    mov eax, [rcx + N_LOC]
    cmp eax, LOC_STACK
    jae .stk
    mov ecx, eax
    jmp mov_rr
.stk:
    mov eax, edx
    mov edx, [rcx + N_W]
    mov ecx, eax
    mov r8d, 2
    mov eax, STR_W
    jmp mem_stk

; ---- kondisi

; ecx = node kondisi -> eax = kondisi yang bener kalo nilainya bukan nol
FUNC c_cond
    mov esi, ecx
    mov eax, [fl_cc]
    cmp ecx, [fl_node]
    je .r
    mov ebx, ecx
    add rbx, [ir]
    movzx eax, byte [rbx + N_OP]
    mov r12d, C_NE
    test byte [rbx + N_FL], FL_FUSE
    jz .value
    mov rcx, rbx
    call chain_top
    jz .one
    mov ecx, esi
    call c_chain
    mov r12d, eax
    jmp .done
.one:
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_AND
    je .and
    cmp eax, O_FCMP
    je .float
    movzx r12d, word [rbx + N_AUX]
    mov edi, [rbx + N_A]
    mov r13d, [rbx + N_B]
    mov eax, edi
    add rax, [ir]
    cmp byte [rax + N_OP], O_AND
    jne .cmp
    test byte [rax + N_FL], FL_FUSE
    jz .cmp
    mov rbx, rax
.and:
    call .test
    jmp .done
.float:
    call f_cond
    mov r12d, eax
    jmp .done
.value:
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    mov ecx, eax
    xor edx, edx
    call cmp_ri
    jmp .done
.cmp:
    mov ecx, edi
    mov edx, SCRATCH
    call reg_of
    mov edi, eax
    mov ecx, r13d
    call is_const
    jne .cmp_var
    ; dibanding nol, dan yang barusan ditulis itu tambah / kurangnya: dia aja yang ngeset flag
    test eax, eax
    jnz .cmp_num
    cmp r12d, C_GE
    ja .cmp_num
    mov rcx, [o_ptr]
    mov rdx, rcx
    sub rdx, [o_base]
    cmp edx, [fl_lab]
    je .cmp_num
    mov edx, [rcx - 4]
    mov r8d, edx
    and r8d, 31
    cmp r8d, edi
    jne .cmp_num
    mov r8d, edx
    and r8d, 0xBF200000
    cmp r8d, 0x0B000000             ; add / sub register
    je .cmp_set
    mov r8d, edx
    and r8d, 0xBF800000
    cmp r8d, 0x11000000             ; add / sub angka
    jne .cmp_num
.cmp_set:
    or edx, 0x20000000
    mov [rcx - 4], edx
    cmp r12d, C_NE
    jbe .done
    xor r12d, C_LT ^ C_NEG
    jmp .done
.cmp_num:
    mov edx, eax
    mov ecx, edi
    call cmp_ri
    jmp .done
.cmp_var:
    mov ecx, r13d
    mov edx, X17
    call reg_of
    RRR 0x6B000000, WZR, edi, eax
.done:
    mov eax, r12d
    mov [fl_node], esi
    mov [fl_cc], eax
.r:
    ENDF
; test a, b dari node and rbx
.test:
    mov ecx, [rbx + N_A]
    mov edx, SCRATCH
    call reg_of
    mov edi, eax
    mov ecx, [rbx + N_B]
    call is_const
    jne .t_var
    call mask_imm
    test eax, eax
    jz .t_var
    dec eax
    or eax, 0x72000000 | WZR
    shl edi, 5
    or eax, edi
    jmp o4
.t_var:
    mov ecx, [rbx + N_B]
    mov edx, X17
    call reg_of
    RRR 0x6A000000, WZR, edi, eax
    ret

; node rcx (FL_FUSE) rantai ccmp dari ra_flags, atau (rantai) == 0? nz kalo iya
chain_top:
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_AND
    je .gate
    cmp eax, O_OR
    je .gate
    cmp eax, O_CMP
    jne .no
    cmp word [rcx + N_AUX], C_NE
    ja .no
    ND r8, [rcx + N_B]
    cmp byte [r8 + N_OP], O_CONST
    jne .no
    cmp dword [r8 + N_LO], 0
    jne .no
    ND r8, [rcx + N_A]
    test byte [r8 + N_FL], FL_FUSE
    jz .no
    push rcx
    push rcx
    mov rcx, r8
    call chain_top
    pop rcx
    pop rcx
    ret
.gate:
    cmp word [rcx + N_AUX], CH_FLAG
    jne .no
    mov eax, 1
    test eax, eax
    ret
.no:
    xor eax, eax
    test eax, eax
    ret

; rantai ecx ke flag cpu: cmp, terus ccmp yang cuma jalan kalo yang sebelumnya belum nentuin -> eax = kondisi
FUNC c_chain
    xor edx, edx
    mov r13d, -1
    call .walk
    mov eax, r13d
    ENDF
; node ecx, edx = 1: dibalik. r12d = 1: or, r13d = kondisi sejauh ini
.walk:
    add rcx, [ir]
    test byte [rcx + N_FL], FL_FUSE
    jz .leaf
    push rdx
    push rdx
    call chain_top
    pop rdx
    pop rdx
    jz .leaf
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_CMP
    jne .gate
    movzx eax, word [rcx + N_AUX]
    xor eax, 1
    xor edx, eax
    mov ecx, [rcx + N_A]
    jmp .walk
.gate:
    lea r12d, [eax - O_AND]
    xor r12d, edx
    push rcx
    push rdx
    mov ecx, [rcx + N_A]
    call .walk
    pop rdx
    pop rcx
    mov ecx, [rcx + N_B]
    jmp .walk
.leaf:
    mov rbx, rcx
    mov esi, edx
    sub rcx, [ir]
    cmp r13d, -1
    jne .more
    call c_cond
    xor eax, esi
    mov r13d, eax
    ret
.more:
    mov r14d, C_NE
    mov edi, 0x800
    test byte [rbx + N_FL], FL_FUSE
    jz .left
    movzx r14d, word [rbx + N_AUX]
    mov ecx, [rbx + N_B]
    call is_const
    jne .reg
    cmp eax, 31
    ja .reg
    shl eax, 16
    or edi, eax
    jmp .imm
.reg:
    mov ecx, [rbx + N_B]
    mov edx, X17
    call reg_of
    mov edi, eax
    shl edi, 16
.imm:
    mov ecx, [rbx + N_A]
.left:
    mov edx, SCRATCH
    call reg_of
    shl eax, 5
    or edi, eax
    xor r14d, esi
    lea rdx, [cc_tab]
    mov eax, r13d
    xor eax, r12d
    movzx eax, byte [rdx + rax]
    shl eax, 12
    or edi, eax
    mov eax, r14d
    xor eax, r12d
    xor eax, 1
    movzx eax, byte [rdx + rax]
    lea rdx, [nz_tab]
    movzx eax, byte [rdx + rax]
    or eax, edi
    or eax, 0x7A400000
    mov r13d, r14d
    jmp o4

; ---- info buat pembagi register
cpu_info:
    mov dword [ci_first], 0
    mov dword [ci_late], 0
    mov dword [ci_flag], 0
    mov dword [ci_out], -1
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_LOADV
    je .param
    cmp eax, O_VQUO
    je .quo
    cmp eax, O_GCD
    je .gcd
    cmp eax, O_INPUT
    je .out
    cmp eax, O_STREQ
    je .streq
    cmp eax, O_PTEXT
    jb .r
    cmp eax, O_DEEP
    je .r
    cmp eax, O_FLUSH
    je .r
    cmp eax, O_STRCPY
    ja .call
    cmp eax, O_STRSET
    jb .call
    cmp dword [g_join], 0
    je .r
    push rax
    push rax
    call is_view
    pop rax
    pop rax
    jae .r
.call:
    cmp eax, O_CUT
    jne .not_cut
    mov dword [ci_first], 7 << 9    ; nilainya langsung disusun di situ
    jmp .call_all
.not_cut:
    cmp eax, O_STRADD
    jne .call_all
    mov dword [ci_first], 1 << 9    ; nilainya diambil duluan
    cmp word [rbx + N_AUX], SA_CHAR
    jne .call_all
    mov dword [ci_first], 7 << 9
.call_all:
    mov dword [ci_late], R_CALL
.r:
    ret
.quo:
    cmp word [rbx + N_AUX], 0
    jne .r
    mov dword [ci_flag], CI_EARLY
    ret
.gcd:
    cmp word [rbx + N_AUX], 0
    jne .r
    mov dword [ci_late], 3 << 9
    ret
    ; modal yang lewat register: registernya jangan dipake dulu sebelum diambil
.param:
    movzx ecx, word [rbx + N_AUX]
    test ecx, ecx
    jz .r
    dec ecx
    mov [ci_out], ecx
    mov eax, 1
    shl eax, cl
    mov [ci_first], eax
    ret
.streq:
    cmp byte [rbx + N_AUX], SQ_CHAR
    jb .out
    mov dword [ci_out], 9
    mov dword [ci_late], 7 << 9
    mov dword [ci_first], 7 << 9
    cmp byte [rbx + N_AUX], SQ_FIND
    jae .r
    mov dword [ci_first], 1 << 10
    cmp byte [rbx + N_AUX], SQ_CHARF
    jne .r
    mov dword [ci_first], 1 << 11
    ret
.out:
    mov dword [ci_late], R_CALL
    IS_FLT rbx
    je .r
    mov dword [ci_out], 9
    ret

reg_ok:
    mov eax, 1
    ret

; ---- nilai

FUNC c_value, 16
    mov rbx, rsi
    IS_FLT rbx
    je .flt
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_VSUM
    je .vec
    cmp eax, O_VLAST
    je .vec
    cmp eax, O_SQRT
    je .vec
    test byte [rbx + N_FL], FL_VEC
    jz .plain
.vec:
    call v_value
    jmp .r
.flt:
    cmp byte [rbx + N_OP], O_INPUT
    je .input
    mov esi, [rbx + N_A]
    cmp byte [rbx + N_OP], O_STREQ
    je .streq_one
    call f_value
    jmp .r
.plain:
    mov r12d, [rbx + N_LOC]
    cmp r12d, LOC_HOME
    je .r
    cmp r12d, LOC_STACK
    jb .dst
    mov r12d, SCRATCH
.dst:
    mov esi, [rbx + N_A]
    mov edi, [rbx + N_B]
    movzx r13d, byte [rbx + N_OP]
    cmp r13d, O_LOADV
    je .loadv
    cmp r13d, O_ADD
    je .add
    cmp r13d, O_SUB
    je .sub
    cmp r13d, O_MUL
    je .mul
    cmp r13d, O_XOR
    jbe .bits
    cmp r13d, O_NEG
    je .neg
    cmp r13d, O_SAR
    jbe .shift
    cmp r13d, O_MOD
    jbe .div
    cmp r13d, O_CMP
    je .cmp
    cmp r13d, O_FCMP
    je .cmp_set
    cmp r13d, O_F2I
    je .f2i
    cmp r13d, O_SEL
    je .sel
    cmp r13d, O_LOAD
    je .load
    cmp r13d, O_INPUT
    je .input
    cmp r13d, O_STREQ
    je .streq
    cmp r13d, O_GCD
    je .gcd
    jmp .r

.loadv:
    movzx edx, word [rbx + N_AUX]
    test edx, edx
    jnz .param
    mov ecx, [rbx + N_C]
    call var_va
    mov edx, eax
    mov ecx, r12d
    mov r8d, 2
    mov eax, LDR_W
    call mem_abs
    jmp .store

    ; modal yang lewat register
.param:
    dec edx
    mov ecx, r12d
    call mov_rr
    jmp .store

.add:
    mov ecx, edi
    call is_const
    jne .rrr_add
    mov r14d, eax
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    mov edx, eax
    mov ecx, r12d
    mov r8d, r14d
    call add_ri
    jmp .store
.rrr_add:
    mov r14d, 0x0B000000
    mov eax, esi
    add rax, [ir]
    test byte [rax + N_FL], FL_FUSE
    jz .shifted
    xchg esi, edi
.shifted:
    mov eax, edi
    add rax, [ir]
    test byte [rax + N_FL], FL_FUSE
    jz .rrr
    cmp byte [rax + N_OP], O_MUL
    je .madd
    ; geseran nempel di operand kedua
    mov ecx, [rax + N_C]
    shl ecx, 10
    or r14d, ecx
    mov edi, [rax + N_A]
.rrr:
    ; r14d = opcode, a di esi, b di edi
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    mov r15d, eax
    mov ecx, edi
    mov edx, X17
    call reg_of
    RRR r14d, r12d, r15d, eax
    jmp .store
.sub:
    mov r14d, 0x4B000000
    jmp .shifted
    ; a + b * c, a - b * c sekali jalan
.madd:
    shr r14d, 15
    and r14d, 0x8000
    or r14d, 0x1B000000
    mov r13, rax
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    shl eax, 10
    or r14d, eax
    mov ecx, [r13 + N_A]
    mov edx, X17
    call reg_of
    mov r15d, eax
    mov ecx, [r13 + N_B]
    mov edx, X8
    call reg_of
    RRR r14d, r12d, r15d, eax
    jmp .store
.neg:
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    RRR 0x4B000000, r12d, WZR, eax
    jmp .store

.bits:
    lea ecx, [r13d - O_AND]
    lea rax, [bit_ops]
    mov r14d, [rax + rcx * 4]
    mov ecx, edi
    call is_const
    jne .rrr
    call mask_imm
    test eax, eax
    jz .rrr
    dec eax
    ; bentuk angka: opcode register + 0x08000000
    lea r15d, [eax + 0x08000000]
    add r15d, r14d
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    shl eax, 5
    or eax, r15d
    or eax, r12d
    call o4
    jmp .store

.mul:
    mov r14d, 0x1B007C00
    mov ecx, edi
    call is_const
    jne .rrr
    ; 2^k + 1: geser + tambah sekali jalan. 2^k - 1: geser - kurang
    mov r15d, eax
    dec eax
    mov ecx, eax
    lea edx, [ecx - 1]
    test ecx, edx
    jnz .mul_m1
    call bit_no
    mov r15d, 0x0B000000
    jmp .mul_shift
.mul_m1:
    lea ecx, [r15d + 1]
    lea edx, [ecx - 1]
    test ecx, edx
    jnz .rrr
    test ecx, ecx
    jz .rrr
    call bit_no
    mov r15d, 0x4B000000
    mov r14d, eax
    ; (a << k) - a = -(a - (a << k)): dua instruksi
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    mov esi, eax
    mov ecx, X17
    mov edx, esi
    mov r8d, r14d
    mov eax, O_SHL
    call shift_ri
    RRR 0x4B000000, r12d, X17, esi
    jmp .store
.mul_shift:
    shl eax, 10
    or r15d, eax
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    mov edx, eax
    RRR r15d, r12d, edx, eax
    jmp .store

.shift:
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    cmp word [rbx + N_AUX], 0
    jne .turn
    mov edx, eax
    mov ecx, r12d
    mov r8d, [rbx + N_C]
    mov eax, r13d
    call shift_ri
    jmp .store
.turn:
    mov edx, eax
    mov r15d, 32
    sub r15d, [rbx + N_C]
    shl r15d, 10
    or r15d, 0x13800000             ; extr w, x, x, 32 - geseran
    RRR r15d, r12d, edx, eax
    jmp .store

.cmp:
    ; kebalikan bool: x ^ 1
    call cmp_flip
    jz .cmp_neg
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    shl eax, 5
    or eax, r12d
    or eax, 0x52000000
    call o4
    jmp .store
.cmp_neg:
    ; x < 0: tinggal ambil bit tandanya
    cmp word [rbx + N_AUX], C_LT
    jne .cmp_set
    mov ecx, edi
    call is_const
    jne .cmp_set
    cmp eax, 0
    jne .cmp_set
    mov eax, esi
    add rax, [ir]
    test byte [rax + N_FL], FL_FUSE
    jnz .cmp_set
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    mov edx, eax
    mov ecx, r12d
    mov r8d, 31
    mov eax, O_SHR
    call shift_ri
    jmp .store
.cmp_set:
    or byte [rbx + N_FL], FL_FUSE
    mov rcx, rbx
    sub rcx, [ir]
    call c_cond
    and byte [rbx + N_FL], ~FL_FUSE & 0xFF
.cset:
    ; csinc rd, wzr, wzr, kebalikannya
    lea rdx, [cc_tab]
    movzx eax, byte [rdx + rax]
    xor eax, 1
    shl eax, 12
    or eax, 0x1A9F07E0
    or eax, r12d
    call o4
    jmp .store

.sel:
    mov ecx, esi
    call c_cond
    lea rdx, [cc_tab]
    movzx r14d, byte [rdx + rax]
    mov ecx, edi
    mov edx, SCRATCH
    call reg_of
    mov r15d, eax
    mov ecx, [rbx + N_C]
    mov edx, X17
    call reg_of
    mov r8d, eax
    mov eax, r14d
    shl eax, 12
    or eax, 0x1A800000
    mov ecx, r12d
    mov edx, r15d
    call o_rrr
    jmp .store

.load:
    mov ecx, r12d
    mov edx, 1
    call elem
    jmp .store

.f2i:
    mov ecx, F30
    mov edx, esi
    call f_reg
    RRR 0x1E780000, r12d, eax, 0    ; fcvtzs
    jmp .store

.input:
%ifdef PAR
    cmp byte [rbx + N_AUX], IN_PAR
    jne .no_par
    call par_emit
    jmp .from_out
.no_par:
%endif
    cmp byte [rbx + N_AUX], 2
    je .fn
    cmp byte [rbx + N_AUX], 3
    je .rand
    mov ecx, 11
    mov edx, [rbx + N_D]
    call mov_ri
    cmp byte [rbx + N_AUX], 4
    je .in_flt
    RT p_input_int
.from_out:
    IS_FLT rbx
    je .from_flt
    mov ecx, r12d
    mov edx, 9
    call mov_rr
    jmp .store
.in_flt:
    RT p_input_flt
.from_flt:
    mov edx, F30
    call f_set
    jmp .r

.rand:
    ; batasnya boleh ketuker, jadi yang udah pas di w10 / w11 dibiarin
    ND rax, edi
    cmp dword [rax + N_LOC], 10
    je .rand_swap
    ND rax, esi
    cmp dword [rax + N_LOC], 11
    jne .rand_go
.rand_swap:
    xchg esi, edi
.rand_go:
    mov ecx, 10
    mov edx, esi
    call mov_rn
    mov ecx, 11
    mov edx, edi
    call mov_rn
    RTX p_random
    jmp .from_out

.fn:
    call fn_args
    mov eax, [fu_own]
    test eax, eax
    jz .fn_call
    ND rcx, eax
    cmp rcx, rbx
    je .fn_own
.fn_call:
    mov ecx, [rbx + N_D]
    call c_fcall
    jmp .from_out
.fn_own:
    mov ecx, [fu_live]
    xor edx, edx
    call sv_fill
    call sv_out
    mov ecx, [fu_top]
    call c_jmp
    call new_label
    mov [fu_back], eax
    mov ecx, eax
    call put_label
    mov ecx, [fu_live]
    xor edx, edx
    call sv_fill
    call sv_in
    jmp .from_out

.streq:
    movzx eax, word [rbx + N_AUX]
    test eax, eax
    jnz .streq_one
    call two_addr
    RT p_str_eq
    jmp .from_out
.chr:
    mov ecx, esi
    mov edx, [rbx + N_C]
    mov r8d, 10
    call str_addr
    mov ecx, 11
    mov edx, edi
    call mov_rn
    mov ecx, 9
    mov edx, [rbx + N_D]
    call mov_ri
    RTX p_chr
    jmp .from_out
.chr_fast:
    ; di bawah a: hurufnya satu byte semua, tinggal diambil. nomornya di register r14d, dikurangin r15d
    mov ecx, edi
    mov edx, 11
    call reg_of
    mov r14d, eax
    xor r15d, r15d
    ; w10 dipake buat alamatnya
    cmp eax, 10
    je .chr_w11
    ND rcx, edi
    cmp dword [rcx + N_LO], 1
    jge .chr_cmp
.chr_w11:
    mov eax, r14d
    shl eax, 5
    or eax, 0x51000400 | 11         ; sub w11, w?, 1
    call o4
    mov r14d, 11
    inc r15d
.chr_cmp:
    mov ecx, esi
    mov edx, X17
    call reg_of
    RRR 0x6B000000, WZR, r14d, eax
    mov dword [fl_node], 0
    call chr_label
    mov ecx, eax
    mov eax, C_UGE
    test r15d, r15d
    jnz .chr_jump
    mov eax, C_UGT
.chr_jump:
    call c_jcc
    ND rax, esi
    cmp word [rax + N_AUX], SQ_FLAT
    jne .chr_text
    mov ecx, [rax + N_D]
    call var_va
    lea edx, [rax + r15 - 1]
    mov ecx, 10
    call adr_to
    jmp .chr_load
.chr_text:
    mov ecx, [rbx + N_C]
    call str_va
    mov edx, eax
    mov ecx, 10
    mov r8d, 3
    mov eax, 0xF9400000
    call mem_abs
    ; beberapa byte: b itu yang terakhir. di belakang teks selalu ada yang boleh dibaca
    movzx eax, byte [rbx + N_AUX + 1]
    and eax, NB_N
    jz_ eax, .chr_base
    dec eax
.chr_base:
    cmp r15d, 1
    je .chr_sub
    inc eax
.chr_sub:
    test eax, eax
    jz .chr_load
    shl eax, 10
    or eax, 0xD100014A              ; sub x10, x10, ?
    call o4
.chr_load:
    movzx r15d, byte [rbx + N_AUX + 1]
    mov ecx, 0x38604940             ; ldrb w?, [x10, w?, uxtw]
    test r15d, r15d
    jz .chr_ld
    mov ecx, 0x78604940             ; ldrh
    cmp r15d, NB_REV | 2
    je .chr_ld
    mov ecx, 0xB8604940             ; ldr
.chr_ld:
    mov eax, r14d
    shl eax, 16
    or eax, ecx
    or eax, r12d
    call o4
    test r15d, r15d
    jz .chr_done
    mov ecx, r12d
    mov edx, r15d
    call c_turn
    cmp r15d, NB_REV | 3
    jne .chr_done
    mov eax, r12d
    shl eax, 5
    or eax, r12d
    or eax, 0x12005C00              ; and w?, w?, 0xFFFFFF
    call o4
.chr_done:
    mov ecx, r13d
    call put_label
    jmp .store
.streq_one:
    movzx eax, word [rbx + N_AUX]
    cmp al, SQ_FIND
    je .find
    cmp al, SQ_AT
    je .at
    cmp eax, SQ_CHAR
    je .chr
    cmp al, SQ_CHARF
    je .chr_fast
    mov ecx, esi
    mov edx, [rbx + N_C]
    mov r8d, 10
    call str_addr
    movzx eax, word [rbx + N_AUX]
    cmp eax, SQ_ONE
    je .streq_ones
    cmp eax, SQ_FLAT
    je .flat
    cmp eax, SQ_BLEN
    je .blen
    cmp eax, SQ_LEN
    je .streq_len
    cmp eax, SQ_INT
    je .streq_int
    cmp eax, SQ_FLT
    je .streq_flt
    cmp eax, 1
    jne .streq_null
    mov ecx, 11
    mov edx, [rbx + N_D]
    add edx, [pool_va]
    call adr_to
    mov ecx, 9
    mov edx, [rbx + N_HI]
    call mov_ri
    RT p_str_lit
    jmp .from_out
.at:
    mov dword [fl_node], 0
    movzx r14d, byte [rbx + N_AUX + 1]
    mov r15d, [rbx + N_D]
    add r15, [ir]
    cmp r14d, AT_NEAR
    je .at_call
    call new_label
    mov [at_no], eax
    cmp r14d, AT_HOME
    jne .at_here
    ; satu huruf satu byte?
    call new_label
    mov [at_go], eax
    mov ecx, edi
    mov edx, X17
    call reg_of
    shl eax, 5
    or eax, 0x7100001F              ; cmp w?, 0
    call o4
    mov ecx, [at_go]
    mov eax, C_NE
    call c_jcc
    call .at_rt
    mov eax, 0x7100053F             ; cmp w9, 1
    call o4
    mov ecx, [at_no]
    call c_jmp
    mov ecx, [at_go]
    call put_label
.at_here:
    mov ecx, esi
    mov edx, 11
    call reg_of
    shl eax, 5
    or eax, 0x51000400 | 11         ; sub w11, w?, 1
    call o4
    mov ecx, [rbx + N_C]
    call str_va
    lea edx, [rax + TX_LEN]
    mov ecx, 10
    mov r8d, 2
    mov eax, 0xB9400000
    call mem_abs
    mov eax, [r15 + 4]
    shl eax, 10
    or eax, 0x71000000 | (10 << 5) | 10 ; subs w10, w10, panjangnya
    call o4
    mov ecx, [at_no]
    mov eax, C_ULT
    call c_jcc
    mov eax, 0x6B00001F | (10 << 16) | (11 << 5) ; cmp w11, w10
    call o4
    mov ecx, [at_no]
    mov eax, C_UGT
    call c_jcc
    mov ecx, [rbx + N_C]
    call str_va
    mov edx, eax
    mov ecx, 10
    mov r8d, 3
    mov eax, 0xF9400000
    call mem_abs
    mov eax, 0x8B204000 | (11 << 16) | (10 << 5) | 10 ; add x10, x10, w11, uxtw
    call o4
    ; isinya di [x10]
    mov r14d, [r15 + 4]
    mov r15d, [r15]
    cmp r14d, 8
    jae .at_long
    add r15, [g_pool]
    mov edx, [r15]
    cmp r14d, 4
    ja .at_7
    je .at_4
    cmp r14d, 2
    jb .at_1
    je .at_2
    shl edx, 8
    mov ecx, 11
    call mov_ri
    mov eax, 0xB9400000 | (10 << 5) | 9 ; ldr w9, [x10]
    call o4
    mov eax, 0x53185C00 | (9 << 5) | 9 ; lsl w9, w9, 8
    call o4
    jmp .at_cmp
.at_1:
    and edx, 0xFF
    mov ecx, 11
    call mov_ri
    mov eax, 0x39400000 | (10 << 5) | 9 ; ldrb w9, [x10]
    call o4
    jmp .at_cmp
.at_2:
    and edx, 0xFFFF
    mov ecx, 11
    call mov_ri
    mov eax, 0x79400000 | (10 << 5) | 9 ; ldrh w9, [x10]
    call o4
    jmp .at_cmp
.at_4:
    mov ecx, 11
    call mov_ri
    mov eax, 0xB9400000 | (10 << 5) | 9
    call o4
.at_cmp:
    mov eax, 0x6B00001F | (11 << 16) | (9 << 5) ; cmp w9, w11
    call o4
    jmp .at_done
    ; empat byte pertama, terus empat byte terakhir
.at_7:
    mov ecx, 11
    call mov_ri
    lea eax, [r14d - 4]
    mov edx, [r15 + rax]
    mov ecx, X17
    call mov_ri
    mov eax, 0xB9400000 | (10 << 5) | 9
    call o4
    lea eax, [r14d - 4]
    shl eax, 12
    or eax, 0xB8400000 | (10 << 5) | 10 ; ldur w10, [x10, panjangnya - 4]
    call o4
    mov eax, 0x6B00001F | (11 << 16) | (9 << 5) ; cmp w9, w11
    call o4
    mov eax, 0x7A400000 | (X17 << 16) | (10 << 5) ; ccmp w10, w17, 0, eq
    call o4
    jmp .at_done
.at_long:
    mov edx, r15d
    add edx, [pool_va]
    mov ecx, 11
    call adr_to
    mov eax, 0xF9400000 | (10 << 5) | 9 ; ldr x9, [x10]
    call o4
    mov eax, 0xF9400000 | (11 << 5) | X17 ; ldr x17, [x11]
    call o4
    mov eax, 0xEB00001F | (X17 << 16) | (9 << 5) ; cmp x9, x17
    call o4
    lea eax, [r14d - 8]
    shl eax, 12
    or eax, 0xF8400000 | (10 << 5) | 10 ; ldur x10, [x10, panjangnya - 8]
    call o4
    lea eax, [r14d - 8]
    shl eax, 12
    or eax, 0xF8400000 | (11 << 5) | X17
    call o4
    mov eax, 0xFA400000 | (X17 << 16) | (10 << 5) ; ccmp x10, x17, 0, eq
    call o4
.at_done:
    ; yang lompat ke sini dari cek panjang: ga mungkin sama
    mov ecx, [at_no]
    call put_label
    mov eax, 0x1A9F17E9             ; cset w9, eq
    call o4
    jmp .from_out
.at_call:
    call .at_rt
    jmp .from_out
.at_rt:
    mov ecx, [r15 + 4]
    mov edx, S_COUNT
    call put_state
    mov edx, [r15]
    add edx, [pool_va]
    mov ecx, 11
    call adr_to
    mov ecx, 9
    mov edx, esi
    call mov_rn
    mov ecx, [rbx + N_C]
    call str_va
    mov ecx, 10
    mov edx, eax
    call adr_to
    RTC p_at
    ret
.streq_ones:
    cmp dword [g_extra], 0
    je .cut_ones
    RTX p_str_one
    jmp .from_out
.cut_ones:
    RTC p_cut_one
    jmp .from_out
.find:
    movzx r14d, byte [rbx + N_AUX + 1]
    mov ecx, r14d
    shl ecx, 24
    mov r15d, [rbx + N_D]
    test r14d, SF_LIT
    jz .find_word
    add r15, [ir]
    or ecx, [r15 + 4]
    mov r15d, [r15]
    add r15d, [pool_va]
    mov edx, S_COUNT
    call put_state
    jmp .find_args
.find_word:
    mov edx, S_COUNT
    call put_state
    mov ecx, r15d
    call str_va
    mov r15d, eax
.find_args:
    mov ecx, 11
    mov edx, r15d
    call adr_to
    mov ecx, 9
    mov edx, esi
    call mov_rn
    mov ecx, [rbx + N_C]
    call str_va
    mov ecx, 10
    mov edx, eax
    call adr_to
    RTC p_find
    jmp .from_out
.blen:
    mov eax, 0xB9400949             ; ldr w9, [x10, 8]
    call o4
    jmp .from_out
.flat:
    mov ecx, [rbx + N_D]
    call var_va
    mov ecx, 11
    mov edx, eax
    call adr_to
    RTX p_str_flat
    jmp .from_out
.streq_len:
    RTX p_str_len
    jmp .from_out
.streq_int:
    RTX p_str_int
    jmp .from_out
.streq_flt:
    RTX p_str_flt
    jmp .from_out
.streq_null:
    mov eax, 0xF9400000 | (10 << 5) | SCRATCH
    call o4
    mov eax, 0xF100001F | (SCRATCH << 5)
    call o4
    mov eax, C_EQ
    jmp .cset

    ; geser: lslv / asrv
.sh_var:
    cmp word [rbx + N_AUX], SH_DIV
    jae .udiv
    mov r14d, 0x1AC02000
    cmp word [rbx + N_AUX], SH_L
    je .rrr
    mov r14d, 0x1AC02400            ; lsrv
    cmp word [rbx + N_AUX], SH_U
    je .rrr
    mov r14d, 0x1AC02800
    jmp .rrr
    ; fpb: w16, w17 -> w17. caranya sama kayak GCD_CODE di x86.asm
.gcd:
    cmp word [rbx + N_AUX], 0
    jne .sh_var
    mov ecx, SCRATCH
    mov edx, esi
    call mov_rn
    mov ecx, X17
    mov edx, edi
    call mov_rn
    movzx r13d, byte [rbx + N_FL]
    and r13d, FL_UNS
    test r13d, r13d
    jnz .g_go
    mov eax, 0x2A110208             ; orr w8, w16, w17
    call o4
    mov eax, 0x37F80328             ; tbnz w8, 31, bagi
    call o4
.g_go:
    lea rdi, [gcd_ops]
    mov esi, 31
.g_l:
    mov eax, [rdi]
    test r13d, r13d
    jnz .g_put
    ; bisa minus: baginya bertanda, muternya dari dua instruksi tadi
    cmp eax, 0x1AD10A08
    jne .g_back
    or eax, 0x400
.g_back:
    cmp eax, 0x17FFFFE3
    jne .g_put
    sub eax, 2
.g_put:
    call o4
    add rdi, 4
    dec esi
    jnz .g_l
    mov ecx, r12d
    mov edx, X17
    call mov_rr
    jmp .store

    ; bagi tanpa tanda
.udiv:
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    mov r14d, eax
    mov ecx, edi
    mov edx, X17
    call reg_of
    mov r15d, eax
    mov edi, 0x1AC00800
    cmp word [rbx + N_AUX], SH_DIV
    jne .mod
    RRR edi, r12d, r14d, r15d
    jmp .store

.div:
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    mov r14d, eax
    mov ecx, edi
    call is_const
    je .div_const
    mov ecx, edi
    mov edx, X17
    call reg_of
    mov r15d, eax
    mov edi, 0x1AC00C00
    test byte [rbx + N_FL], FL_UNS
    jz .div_go
    mov edi, 0x1AC00800
.div_go:
    cmp r13d, O_DIV
    jne .mod
    RRR edi, r12d, r14d, r15d
    jmp .store
.mod:
    RRR edi, X8, r14d, r15d
.msub:
    ; rd = a - x8 * b
    mov eax, r14d
    shl eax, 10
    or eax, 0x1B008000
    RRR eax, r12d, X8, r15d
    jmp .store
.div_const:
    mov [L(0)], eax
    mov edi, eax
    ; pangkat dua positif
    test edi, edi
    jle .magic
    lea eax, [edi - 1]
    test eax, edi
    jnz .magic
    mov ecx, edi
    call bit_no
    mov [L(4)], eax
    ; x17 = a + ((a >> 31) >>> (32 - k))
    mov r8d, 31
    mov edx, r14d
    mov ecx, X17
    mov eax, O_SAR
    call shift_ri
    mov eax, 32
    sub eax, [L(4)]
    shl eax, 10
    or eax, 0x0B400000
    RRR eax, X17, r14d, X17
    cmp r13d, O_DIV
    jne .mod2
    mov r8d, [L(4)]
    mov edx, X17
    mov ecx, r12d
    mov eax, O_SAR
    call shift_ri
    jmp .store
.mod2:
    ; a - (x17 & -2^k)
    mov eax, edi
    neg eax
    call mask_imm
    dec eax
    or eax, 0x12000000 | (X17 << 5) | X17
    call o4
    RRR 0x4B000000, r12d, r14d, X17
    jmp .store
.magic:
    call magic
    mov [L(4)], eax
    mov [L(8)], edx
    mov ecx, X17
    mov edx, eax
    call num_reg
    mov r15d, eax
    ; hasil baginya langsung ke tujuannya
    mov eax, X17
    cmp r13d, O_DIV
    jne .m_dst
    mov eax, r12d
.m_dst:
    mov [L(12)], eax
    test byte [rbx + N_FL], FL_UNS
    jz .m_signed
    ; a >= 0: kali tanpa tanda, geser sekalian
    RRR 0x9BA07C00, X17, r14d, r15d
    mov r8d, [L(8)]
    add r8d, 32
    mov edx, X17
    mov ecx, [L(12)]
    mov eax, 0xD340FC00
    call o_rrr
    jmp .m_have
.m_signed:
    RRR 0x9B207C00, X17, r14d, r15d
    mov eax, [L(4)]
    xor eax, edi
    test eax, eax
    js .m_fix
    mov r8d, [L(8)]
    add r8d, 32
    mov edx, X17
    mov ecx, X17
    mov eax, 0x9340FC00
    call o_rrr
    jmp .m_sign
.m_fix:
    mov eax, 0x9340FC00 | (32 << 16) | (X17 << 5) | X17
    call o4
    mov eax, 0x0B000000
    test edi, edi
    jns .m_fix_go
    mov eax, 0x4B000000
.m_fix_go:
    RRR eax, X17, X17, r14d
    mov r8d, [L(8)]
    test r8d, r8d
    jz .m_sign
    mov edx, X17
    mov ecx, X17
    mov eax, O_SAR
    call shift_ri
.m_sign:
    ; + bit tandanya
    mov eax, 0x0B400000 | (31 << 10)
    mov ecx, [L(12)]
    RRR eax, ecx, X17, X17
.m_have:
    cmp r13d, O_DIV
    je .store
    ; sisanya: a - q * d, d dimuat ke x8 terus tuker peran
    mov ecx, X8
    mov edx, edi
    call num_reg
    mov edi, r14d
    shl edi, 10
    or edi, 0x1B008000
    RRR edi, r12d, eax, X17
    jmp .store

.store:
    cmp dword [rbx + N_LOC], LOC_STACK
    jne .r
    mov ecx, r12d
    mov edx, [rbx + N_W]
    mov r8d, 2
    mov eax, STR_W
    call mem_stk
.r:
    ENDF
RODATA
    align 4, db 0
bit_ops dd 0x0A000000, 0x2A000000, 0x4A000000
gcd_ops:
    dd 0x6B50163F, 0x540002E9       ; cmp w17, w16, lsr 5 / b.ls bagi
    dd 0x6B51161F, 0x54000249       ; cmp w16, w17, lsr 5 / b.ls tuker
    dd 0x2A110208, 0x5AC00108       ; orr w8, w16, w17 / rbit w8, w8
    dd 0x5AC01109, 0x5AC00228       ; clz w9, w8 / rbit w8, w17
    dd 0x5AC01108, 0x1AC82631       ; clz w8, w8 / lsr w17, w17, w8
    dd 0x5AC00208, 0x5AC01108       ; rbit w8, w16 / clz w8, w8
    dd 0x1AC82610, 0x6B11020A       ; ulang: lsr w16, w16, w8 / subs w10, w16, w17
    dd 0x1A913211, 0x5AC00148       ; csel w17, w16, w17, lo / rbit w8, w10
    dd 0x5A8A2550, 0x5AC01108       ; csneg w16, w10, w10, hs / clz w8, w8
    dd 0x54FFFF41, 0x1AC92231       ; b.ne ulang / lsl w17, w17, w9
    dd 0x1400000B                   ; b beres
    dd 0x2A1003E8, 0x2A1103F0       ; tuker: w16 <-> w17
    dd 0x2A0803F1
    dd 0x340000D1, 0x1AD10A08       ; bagi: cbz w17, nol / udiv w8, w16, w17
    dd 0x1B11C108, 0x2A1103F0       ; msub w8, w8, w17, w16 / mov w16, w17
    dd 0x2A0803F1, 0x17FFFFE3       ; mov w17, w8 / b awal
    dd 0x2A1003F1                   ; nol: mov w17, w16
CODE_AFTER_RODATA

; elemen array node rbx (a = index, c = variabel, d = tambahan). ecx = register data, edx = 1 baca / 0 tulis
FUNC elem
    mov r12d, ecx
    mov r13d, edx
    mov ecx, [rbx + N_C]
    call win_text
    jnz .window
    mov ecx, [rbx + N_C]
    call el_size
    shr eax, 1
    cmp eax, 4
    jne .log
    dec eax
.log:
    mov edi, eax                    ; log2 ukuran
    mov ecx, [rbx + N_C]
    call var_va
    mov r14d, eax
    mov r15d, [rbx + N_D]
    ; opcode bentuk angka: ukuran di bit 30-31, baca di bit 22
    mov esi, edi
    shl esi, 30
    or esi, 0x39000000
    cmp edi, 3
    jne .no_flt
    or esi, 0x04000000              ; pecahan: register simd
.no_flt:
    test r13d, r13d
    jz .op
    or esi, 0x00400000
    cmp edi, 2
    jae .op
    ; elemen sempit yang bisa negatif: tandanya ikut dilebarin
    mov eax, [rbx + N_C]
    mov rcx, [av_range]
    cmp dword [rcx + rax * 8], 0
    jge .op
    or esi, 0x00800000
.op:
    mov ecx, [rbx + N_A]
    test ecx, ecx
    jz .fixed
    call is_const
    jne .var
    add r15d, eax
.fixed:
    dec r15d
    mov ecx, edi
    shl r15d, cl
    lea edx, [r14d + r15d]
    mov ecx, r12d
    mov r8d, edi
    mov eax, esi
    call mem_abs
    jmp .r
.var:
    dec r15d
    mov ecx, edi
    shl r15d, cl
    ; index di stack dimuat ke x17 (nilai yang disimpen ada di x16)
    mov ecx, [rbx + N_A]
    mov edx, X17
    call reg_of
    mov r13d, eax
    add r14d, r15d
    ; tetangganya barusan dibuka? tinggal beda jaraknya
    mov ecx, r14d
    mov edx, r13d
    mov r8d, edi
    mov r9d, edi
    call ea_hit
    cmp eax, -1
    jne .near
    ; masih banyak temennya? sekalian disiapin
    call ea_more
    cmp eax, 2
    jb .far
    mov ecx, [rbx + N_C]
    call var_va
    mov r10d, eax
    mov ecx, r14d
    mov edx, r13d
    mov r8d, edi
    mov r9d, edi
    call ea_get
.near:
    mov ecx, edi
    shr eax, cl
    shl eax, 10
    or esi, eax
    mov edx, [ea_reg]
    RRR esi, r12d, edx, 0
    jmp .r
.far:
    mov edx, r14d
    call kr_addr
    mov r15d, eax
    cmp eax, -1
    jne .base
    mov edx, r14d
    mov ecx, X8
    call adr_to
    mov r15d, X8
.base:
    ; bentuk register: [x, w, uxtw #k]
    sub esi, 0x39000000 - 0x38204800
    test edi, edi
    jz .go
    or esi, 0x1000
.go:
    RRR esi, r12d, r15d, r13d
.r:
    ENDF
    ; jendela teks: selalu dibaca, satu byte
.window:
    mov edi, eax
    mov r15d, [rbx + N_D]
    dec r15d
    mov r13d, -1
    mov ecx, [rbx + N_A]
    test ecx, ecx
    jz .w_base
    call is_const
    jne .w_var
    add r15d, eax
    jmp .w_base
.w_var:
    mov ecx, [rbx + N_A]
    mov edx, X17
    call reg_of
    mov r13d, eax
.w_base:
    mov ecx, edi
    mov edx, r15d
    call win_base
    cmp r13d, -1
    je .w_fixed
    RRR 0x38604800, r12d, X8, r13d  ; ldrb w, [x8, w, uxtw]
    jmp .r
.w_fixed:
    RRR 0x39400000, r12d, X8, 0
    jmp .r

; x8 = isi teks ecx + edx. x16 rusak
win_base:
    push rdx
    push rdx
    call var_va
    mov edx, eax
    mov ecx, X8
    mov r8d, 3
    mov eax, 0xF9400000
    call mem_abs
    pop rdx
    pop rdx
    test edx, edx
    jz .r
    mov eax, 0x91000000 | (X8 << 5) | X8    ; add x8, x8, ?
    test edx, edx
    jns .size
    neg edx
    mov eax, 0xD1000000 | (X8 << 5) | X8
.size:
    cmp edx, 4096
    jae .far
    shl edx, 10
    or eax, edx
    jmp o4
.far:
    push rax
    push rax
    mov ecx, 16
    call mov_ri
    pop rax
    pop rax
    and eax, 0x40000000
    or eax, 0x8B304000 | (X8 << 5) | X8     ; add / sub x8, x8, w16, uxtw
    jmp o4
.r:
    ret

; alamat elemen yang masih ada di register. dipake lagi buat elemen tetangganya yang indexnya dari register
; yang sama. biasanya di x8, tapi kalo loopnya gantian buka beberapa array tiap array dapet register sendiri
%define EA_REG  0
%define EA_POS  4               ; posisi instruksi yang ngitungnya, -1 = udah ga berlaku
%define EA_END  8               ; yang udah diperiksa sampai sini
%define EA_IDX  12              ; register indexnya
%define EA_LOG  16              ; log2 ukuran elemennya
%define EA_KEY  20              ; alamatnya kalo indexnya nol
%define EA_SIZE 32
%define EA_MAX  8
BSS
ea_tab  resb EA_SIZE * EA_MAX
ea_n    resd 1
ea_reg  resd 1                  ; hasil ea_hit / ea_get: registernya
CODE

; ecx = alamat elemen kalo indexnya nol, edx = register index, r8d = log2 ukuran elemen, r9d = log2 yang diakses
; -> eax = jaraknya dari register ea_reg, -1 kalo ga ada yang pas
FUNC ea_hit, 16
    mov [L(0)], ecx
    mov [L(4)], edx
    mov r12d, r8d
    mov r13d, r9d
    lea rsi, [ea_tab]
    mov edi, [ea_n]
.l:
    dec edi
    js .no
    cmp dword [rsi + EA_POS], -1
    je .n
    mov eax, [L(4)]
    cmp [rsi + EA_IDX], eax
    jne .n
    cmp [rsi + EA_LOG], r12d
    jne .n
    mov r14d, [L(0)]
    sub r14d, [rsi + EA_KEY]
    js .n
    mov ecx, r13d
    mov eax, r14d
    shr eax, cl
    cmp eax, 4096
    jae .n
    shl eax, cl
    cmp eax, r14d
    jne .n
    call .live
    jz .n
    mov eax, [rsi + EA_REG]
    mov [ea_reg], eax
    mov eax, r14d
    jmp .r
.n:
    add rsi, EA_SIZE
    jmp .l
.no:
    mov eax, -1
.r:
    ENDF
; register catatan rsi belum berubah? nz kalo iya
.live:
    ; ada label di tengahnya? yang loncat ke situ isinya lain
    mov eax, [rsi + EA_POS]
    cmp eax, [fl_lab]
    jb .dead
    call o_pos
    mov r15d, eax
    mov ebx, [rsi + EA_END]
.lv:
    cmp ebx, r15d
    jae .ok
    mov rax, [o_base]
    mov eax, [rax + rbx]
    add ebx, 4
    call .kills
    jz .lv
.dead:
    mov dword [rsi + EA_POS], -1
    xor eax, eax
    test eax, eax
    ret
.ok:
    mov [rsi + EA_END], r15d
    mov eax, 1
    test eax, eax
    ret
; instruksi eax mungkin ngubah register catatan rsi atau register indexnya? nz kalo iya
.kills:
    mov ecx, eax
    shr ecx, 25
    and ecx, 15
    mov edx, ecx
    and edx, 7
    cmp edx, 7
    je .simd
    and edx, 5
    cmp edx, 4
    je .mem
    and ecx, 14
    cmp ecx, 10
    jne .rd
    ; lompatan aman, panggilan ngga
    mov ecx, eax
    shr ecx, 26
    cmp ecx, 0x25
    je .yes
    cmp ecx, 0x34
    jae .yes
    jmp .safe
.simd:
    ; yang hasilnya ke register biasa: umov, smov, sama fmov / fcvt
    mov ecx, eax
    and ecx, 0xBFE02400
    cmp ecx, 0x0E002400
    je .rd
    mov ecx, eax
    and ecx, 0x7F20FC00
    cmp ecx, 0x1E200000
    je .rd
    mov ecx, eax
    and ecx, 0x7F200000
    cmp ecx, 0x1E000000
    je .rd
    jmp .safe
.mem:
    mov ecx, eax
    shr ecx, 27
    and ecx, 7
    cmp ecx, 7
    jne .yes
    test eax, 1 << 24
    jnz .mem_rt
    ; yang ngubah alamatnya sekalian dianggap ngerusak
    mov ecx, eax
    and ecx, 0x00200C00
    cmp ecx, 0x00200800
    jne .yes
.mem_rt:
    test eax, 1 << 26
    jnz .safe
    test eax, 3 << 22
    jz .safe
.rd:
    and eax, 31
    cmp eax, [rsi + EA_REG]
    je .yes
    cmp eax, [rsi + EA_IDX]
    jne .safe
.yes:
    mov eax, 1
    test eax, eax
    ret
.safe:
    xor eax, eax
    test eax, eax
    ret

; sama kayak ea_hit, tapi dihitung kalo belum ada. r10d = alamat arraynya
FUNC ea_get
    mov esi, ecx
    mov edi, edx
    mov r12d, r8d
    mov r13d, r10d
    call ea_hit
    cmp eax, -1
    jne .r
    ; pangkalnya dibuletin ke bawah, biar elemen lain yang deket bisa nebeng
    mov r14d, esi
    sub r14d, r13d
    add r14d, 16
    and r14d, 0xFF0
    sub esi, r14d
    mov edx, esi
    call kr_addr
    mov ebx, eax
    ; dihitung lagi di loop yang sama = ketimpa array lain: enaknya punya register sendiri
    cmp dword [kr_use], 0
    jne .ptr
    cmp dword [kr_seen], 2
    jb .own
.ptr:
    mov edx, esi
    call kr_ptr
    cmp eax, -1
    jne .have
.own:
    mov eax, X8
.have:
    mov [ea_reg], eax
    ; catatannya: yang registernya sama ditimpa
    lea rdx, [ea_tab]
    mov ecx, [ea_n]
.f:
    test ecx, ecx
    jz .new
    cmp [rdx + EA_REG], eax
    je .slot
    add rdx, EA_SIZE
    dec ecx
    jmp .f
.new:
    cmp dword [ea_n], EA_MAX
    jb .add
    ; penuh: yang terakhir ngalah
    sub rdx, EA_SIZE
    jmp .slot
.add:
    inc dword [ea_n]
.slot:
    mov r15, rdx
    mov [r15 + EA_REG], eax
    mov [r15 + EA_IDX], edi
    mov [r15 + EA_LOG], r12d
    mov [r15 + EA_KEY], esi
    call o_pos
    mov [r15 + EA_POS], eax
    cmp ebx, -1
    jne .base
    mov ebx, [ea_reg]
    mov ecx, ebx
    mov edx, esi
    call adr_to
.base:
    mov eax, r12d
    shl eax, 10
    or eax, 0x8B204000 | (2 << 13)
    mov ecx, [ea_reg]
    RRR eax, ecx, ebx, edi
    call o_pos
    mov [r15 + EA_END], eax
    mov eax, r14d
.r:
    ENDF

; sesudah node rbx, di blok yang sama: berapa lagi yang buka array itu pake index yang sama? -> eax
ea_more:
    mov r8, rbx
    xor eax, eax
    mov r9d, 48
.l:
    ND r8, [r8 + N_NEXT]
    movzx ecx, byte [r8 + N_OP]
    cmp ecx, O_LOAD
    je .same
    cmp ecx, O_STORE
    je .same
    cmp ecx, O_ARG
    jb .n
    cmp ecx, O_CHECK
    je .n
    ret
.same:
    mov ecx, [r8 + N_A]
    cmp ecx, [rbx + N_A]
    jne .n
    mov ecx, [r8 + N_C]
    cmp ecx, [rbx + N_C]
    jne .n
    inc eax
.n:
    dec r9d
    jnz .l
    ret

; ecx = variabel teks (di atas jumlah variabel = tempat sementara, terus potongan teks) -> eax = alamatnya
str_va:
    mov eax, dword [g_nvars]
    cmp ecx, eax
    jb var_va
    sub ecx, eax
    cmp ecx, VW_BASE
    jae .cut
    mov eax, ecx
    shl eax, 4
    add eax, [tmp_va]
    ret
.cut:
    lea eax, [rcx - VW_BASE]
    shl eax, 4
    add eax, [vw_va]
    ret
; variabel tujuan node rbx itu tempat potongan teks atau modal yang minjem? nc kalo iya: ga pernah punya isi
; sendiri. rax rcx rusak
is_view:
    mov ecx, [rbx + N_C]
    cmp ecx, dword [g_nvars]
    jae .far
    mov rax, [tb_par]
    cmp byte [rax + rcx], 1
    ret
.far:
    sub ecx, dword [g_nvars]
    cmp ecx, VW_BASE
    ret

; alamat teks ke register r8d: ecx = node index (0 = variabel biasa), edx = variabel
FUNC str_addr
    mov esi, r8d
    mov ebx, ecx
    mov ecx, edx
    call str_va
    mov edi, eax
    test ebx, ebx
    jz .fixed
    mov ecx, ebx
    call is_const
    jne .var
    dec eax
    shl eax, 4
    add edi, eax
.fixed:
    mov ecx, esi
    mov edx, edi
    call adr_to
    jmp .r
.var:
    mov ecx, ebx
    mov edx, X17
    call reg_of
    mov ebx, eax
    lea edx, [edi - 16]
    mov ecx, X8
    call adr_to
    RRR 0x8B205000, esi, X8, ebx
.r:
    ENDF

; node rbx: alamat teks (a, c) ke x10, (b, d) ke x11
two_addr:
    mov ecx, [rbx + N_A]
    mov edx, [rbx + N_C]
    mov r8d, SCRATCH
    call str_addr
    mov ecx, [rbx + N_B]
    mov edx, [rbx + N_D]
    mov r8d, 11
    call str_addr
    mov eax, 0xAA0003E0 | (SCRATCH << 16) | 10
    jmp o4

; angka ecx ditulis di tempat runtime ke-edx
put_state:
    push rcx
    push rcx
    add edx, S_RVA
    mov ecx, SCRATCH
    call adr_to
    pop rdx
    pop rdx
    mov ecx, X17
    call mov_ri
    mov eax, STR_W | (SCRATCH << 5) | X17
    jmp o4

; ---- efek

FUNC c_effect, 16
    call tc_forget
    jz .known
    mov ecx, SCRATCH
    mov edx, S_RVA + S_TC
    call adr_to
    mov eax, 0xF9000000 | (SCRATCH << 5) | 31 ; str xzr, [x16]
    call o4
.known:
    movzx eax, byte [rbx + N_OP]
    mov esi, [rbx + N_A]
    mov edi, [rbx + N_B]
    cmp eax, O_STOREV
    je .storev
    cmp eax, O_STORE
    je .store
    cmp eax, O_CHECK
    je .check
    cmp eax, O_DIVCHK
    je .divchk
    cmp eax, O_PTEXT
    je .ptext
    cmp eax, O_PINT
    je .pint
    cmp eax, O_PBOOL
    je .pbool
    cmp eax, O_PSTR
    je .pstr
    cmp eax, O_STRSET
    je .strset
    cmp eax, O_STRCPY
    je .strcpy
    cmp eax, O_INSTR
    je .instr
    cmp eax, O_FILL
    je .fill
    cmp eax, O_STRADD
    je .stradd
    cmp eax, O_STRREP
    je .strrep
    cmp eax, O_CUT
    je .cut
    cmp eax, O_RET
    je .ret
    cmp eax, O_FLUSH
    je .flush
    cmp eax, O_DEEP
    jne .r
    call c_deep
    jmp .r
.flush:
    call c_flush
    jmp .r

.ret:
    test esi, esi
    jz .ret_go
    call .is_flt
    jne .ret_int
    mov ecx, F30
    mov edx, esi
    call f_get
    jmp .ret_go
.ret_int:
    mov ecx, 9
    mov edx, esi
    call mov_rn
.ret_go:
    call c_leave
    jmp .r

; node esi pecahan? z kalo iya
.is_flt:
    ND rcx, esi
    IS_FLT rcx
    ret

.storev:
    call .is_flt
    jne .sv_int
    call f_storev
    jmp .r
.sv_int:
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    mov r12d, eax
    mov ecx, [rbx + N_C]
    call var_va
    mov edx, eax
    mov ecx, r12d
    mov r8d, 2
    mov eax, STR_W
    call mem_abs
    jmp .r

.store:
    test byte [rbx + N_FL], FL_VEC
    jz .st_one
    call v_store
    jmp .r
.st_one:
    ND rcx, edi
    IS_FLT rcx
    jne .st_int
    mov ecx, F30
    mov edx, edi
    call f_reg
    mov ecx, eax
    xor edx, edx
    call elem
    jmp .r
.st_int:
    mov ecx, edi
    mov edx, SCRATCH
    call reg_of
    mov ecx, eax
    xor edx, edx
    call elem
    jmp .r

.check:
    call chk_label
    mov r13d, eax
    mov r14d, [rbx + N_C]
    mov ecx, esi
    call is_const
    jne .ck_var
    dec eax
    cmp eax, r14d
    jb .r
    mov ecx, r13d
    call c_jmp
    jmp .r
.ck_var:
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    mov r12d, eax
    mov r15d, C_UGT
    test byte [rbx + N_FL], FL_UNS
    jnz .ck_cmp
    mov r15d, C_EQ
    xor r14d, r14d
    test byte [rbx + N_FL], FL_M1
    jnz .ck_cmp
    mov r14d, [rbx + N_C]
    mov edx, r12d
    mov ecx, SCRATCH
    mov r8d, -1
    call add_ri
    mov r12d, SCRATCH
    mov r15d, C_UGE
.ck_cmp:
    mov ecx, r12d
    mov edx, r14d
    call cmp_ri
    mov ecx, r13d
    mov eax, r15d
    call c_jcc
    jmp .r

.divchk:
    call chk_kind
    mov edx, [rbx + N_D]
    call stub_label
    mov r13d, eax
    ND rcx, esi
    test byte [rcx + N_FL], FL_VEC
    jnz .dc_simd
    cmp byte [rcx + N_OP], O_FCMP
    jne .dc_int
    test byte [rcx + N_FL], FL_FUSE
    jz .dc_int
    mov ecx, esi
    call c_cond
    xor eax, 1
    mov ecx, r13d
    call c_jcc
    jmp .r
    ; pembaginya simd: ada lajur yang nol?
.dc_simd:
    mov esi, [rcx + N_LOC]
    sub esi, VEC0
    RRR 0x4EE0D800, V31, esi, 0     ; fcmeq 0
    RRR 0x6EB0A800, V31, V31, 0     ; umaxv
    RRR 0x1E260000, SCRATCH, V31, 0
    mov ecx, SCRATCH
    xor edx, edx
    call cmp_ri
    mov ecx, r13d
    mov eax, C_NE
    call c_jcc
    jmp .r
.dc_int:
    mov ecx, esi
    mov edx, SCRATCH
    call reg_of
    mov ecx, eax
    xor edx, edx
    call cmp_ri
    mov ecx, r13d
    mov eax, C_EQ
    call c_jcc
    jmp .r

.ptext:
    mov ecx, 10
    mov edx, [rbx + N_C]
    add edx, [pool_va]
    call adr_to
    mov ecx, 11
    mov edx, [rbx + N_D]
    call mov_ri
    RT p_text
    jmp .r
.pint:
    call .is_flt
    jne .pi_int
    mov ecx, F30
    mov edx, esi
    call f_get
    call .pi_tail
    RT p_float
    jmp .r
.pi_int:
    mov ecx, 9
    mov edx, esi
    call mov_rn
    call .pi_tail
    cmp word [rbx + N_AUX], 1
    je .pi_uns
    RT p_int
    jmp .r
.pi_uns:
    RTX p_uint
    jmp .r
.pi_tail:
    mov ecx, 10
    mov edx, [rbx + N_C]
    add edx, [pool_va]
    call adr_to
    mov ecx, 11
    mov edx, [rbx + N_D]
    jmp mov_ri
.pbool:
    mov ecx, 9
    mov edx, esi
    call mov_rn
    cmp word [rbx + N_AUX], 1
    je .pchr
    RT p_bool
    jmp .r
.pchr:
    RTX p_chr_out
    jmp .r
.pstr:
    mov ecx, esi
    mov edx, [rbx + N_C]
    mov r8d, 10
    call str_addr
    cmp word [rbx + N_AUX], 1
    je .say
    RT p_str
    jmp .r
.say:
    RT p_say
    jmp .r
.instr:
    mov ecx, esi
    mov edx, [rbx + N_C]
    mov r8d, 10
    call str_addr
    mov ecx, 11
    mov edx, [rbx + N_D]
    call mov_ri
    cmp dword [g_join], 0
    jne .own_input
    RT p_input_str
    jmp .r
.own_input:
    RT p_own_input
    jmp .r

; satu huruf ditempel di teks yang tempatnya tetap: kalo muat langsung ditulis di sini
.sa_chr:
    ND rcx, edi
    cmp byte [rcx + N_OP], O_CONST
    je .sa_run
    call chr_label
    mov r14d, eax
    mov dword [fl_node], 0
    ; yang lebih dari satu byte lewat jalur lambat
    ND rcx, edi
    cmp dword [rcx + N_LO], 0
    jl .sc_big
    cmp dword [rcx + N_HI], 255
    jle .sc_len
.sc_big:
    mov ecx, edi
    mov edx, SCRATCH
    call reg_of
    shl eax, 5
    or eax, 0x7104001F              ; cmp w?, 256
    call o4
    mov ecx, r14d
    mov eax, C_UGE
    call c_jcc
.sc_len:
    mov ecx, [rbx + N_C]
    call str_va
    mov ecx, 10
    mov edx, eax
    call adr_to
    mov eax, 0x29412D49             ; ldp w9, w11, [x10, 8]
    call o4
    mov eax, 0x11000531             ; add w17, w9, 1
    call o4
    mov eax, 0x6B0B023F             ; cmp w17, w11
    call o4
    mov ecx, r14d
    mov eax, C_UGT
    call c_jcc
    mov eax, 0xF940014B             ; ldr x11, [x10]
    call o4
    mov ecx, edi
    mov edx, SCRATCH
    call reg_of
    or eax, 0x38296960              ; strb w?, [x11, x9]
    call o4
    mov eax, 0xB9000951             ; str w17, [x10, 8]
    call o4
    mov ecx, r13d
    call put_label
    jmp .r
; jalur lambatnya
.add_slow:
    push rsi
    push rdi
    mov ecx, 9
    mov edx, [rbx + N_B]
    call mov_rn
    call .line
    xor ecx, ecx
    mov edx, [rbx + N_C]
    mov r8d, 10
    call str_addr
    RTX p_add_chr
    pop rdi
    pop rsi
    ret
; tumpukan huruf
.sa_pile:
    mov ecx, 9
    mov edx, edi
    call mov_rn
    mov ecx, [rbx + N_D]
    call var_va
    mov ecx, 11
    mov edx, eax
    call adr_to
    xor ecx, ecx
    mov edx, [rbx + N_C]
    mov r8d, 10
    call str_addr
    RTX p_add_pile
    jmp .r
.sa_num:
    cmp eax, SA_PILE
    je .sa_pile
    cmp eax, SA_CHAR
    jne .sa_run
    test esi, esi
    jz .sa_chr
.sa_run:
    ; nilainya ke w9 / d30, alamat teksnya ke x10, jenisnya ke w11
    movzx r13d, word [rbx + N_AUX]
    ND rax, edi
    IS_FLT rax
    jne .sn_int
    mov ecx, F30
    mov edx, edi
    call f_get
    jmp .sn_addr
.sn_int:
    mov ecx, 9
    mov edx, edi
    call mov_rn
.sn_addr:
    mov ecx, esi
    mov edx, [rbx + N_C]
    mov r8d, 10
    call str_addr
    call .line
    cmp r13d, 0x100
    jae .sn_pack
    mov edx, r13d
    and edx, 7
    cmp edx, SA_CHAR
    je .sn_chr
    sub edx, SA_INT
    mov ecx, 11
    call mov_ri
    cmp r13d, SA_SET
    jae .sn_set
    RTX p_add_num
    jmp .r
.sn_set:
    RTX p_set_num
    jmp .r
.sn_chr:
    cmp r13d, SA_SET
    jae .sn_cset
    RTX p_add_chr
    jmp .r
.sn_cset:
    RTX p_set_chr
    jmp .r
.sn_pack:
    mov eax, r13d
    and eax, 7
    cmp eax, SA_INT
    jne .sn_bytes
    mov ecx, 11
    mov edx, 3
    call mov_ri
    test r13d, SA_SET
    jnz .sn_set
    RTX p_add_num
    jmp .r
.sn_bytes:
    mov ecx, 9
    mov edx, r13d
    shr edx, 8
    call c_turn
    mov edx, r13d
    shr edx, 8
    and edx, NB_N
    mov ecx, 11
    call mov_ri
    test r13d, SA_SET
    jnz .sn_pset
    RTX p_add_pack
    jmp .r
.sn_pset:
    RTX p_set_pack
    jmp .r
.stradd:
    movzx eax, word [rbx + N_AUX]
    cmp eax, 1
    je .sa_lit
    ja .sa_num
    call .line
    call two_addr
    RT p_join_var
    jmp .r
.sa_lit:
    ; pendek, tempatnya tetap: kalo muat langsung ditulis di sini
    test esi, esi
    jnz .sa_call
    mov eax, [rbx + N_W]
    dec eax
    cmp eax, 16
    jae .sa_call
    mov ecx, [rbx + N_C]
    call str_va
    mov ecx, 10
    mov edx, eax
    call adr_to
    mov eax, 0x29412D49             ; ldp w9, w11, [x10, 8]
    call o4
    mov eax, [rbx + N_W]
    shl eax, 10
    or eax, 0x11000131              ; add w17, w9, panjangnya
    call o4
    mov eax, 0x6B0B023F             ; cmp w17, w11
    call o4
    mov r12, [o_ptr]
    call o4                         ; b.ls: diisi belakangan
    call .line
    call .own_lit
    RT p_join
    mov r13, [o_ptr]
    call o4                         ; b
    mov rax, [o_ptr]
    sub rax, r12
    shl eax, 3
    or eax, 0x54000009
    mov [r12], eax
    mov ecx, SCRATCH
    mov edx, [rbx + N_D]
    add edx, [pool_va]
    call adr_to
    mov eax, 0x3DC0021F             ; ldr q31, [x16]
    call o4
    mov eax, 0xF940014B             ; ldr x11, [x10]
    call o4
    mov eax, 0x3CA9697F             ; str q31, [x11, x9]
    call o4
    mov eax, 0xB9000951             ; str w17, [x10, 8]
    call o4
    mov rax, [o_ptr]
    sub rax, r13
    shr eax, 2
    or eax, 0x14000000
    mov [r13], eax
    jmp .r
.sa_call:
    call .line
    call .own_lit
    RT p_join
    jmp .r
; baris buat pesan error
.line:
    mov ecx, [rbx + N_HI]
    mov edx, S_LINE
.put_state:
    jmp put_state
.strrep:
    mov ecx, 9
    mov edx, esi
    call mov_rn
    mov ecx, SCRATCH
    mov edx, S_RVA + S_COUNT
    call adr_to
    mov eax, STR_W | (SCRATCH << 5) | 9
    call o4
    call .line
    xor esi, esi
    cmp word [rbx + N_AUX], 1
    je .sr_lit
    xor ecx, ecx
    mov edx, [rbx + N_C]
    mov r8d, 10
    call str_addr
    xor ecx, ecx
    mov edx, [rbx + N_D]
    mov r8d, 11
    call str_addr
    RT p_repeat_var
    jmp .r
.sr_lit:
    call .own_lit
    RT p_repeat
    jmp .r
; alamat tujuannya ke x10, isinya (d, w) ke x11, panjangnya ke x9
.own_lit:
    mov ecx, esi
    mov edx, [rbx + N_C]
    mov r8d, 10
    call str_addr
    mov ecx, 11
    mov edx, [rbx + N_D]
    add edx, [pool_va]
    call adr_to
    mov ecx, 9
    mov edx, [rbx + N_W]
    jmp mov_ri
.own_set:
    cmp word [rbx + N_AUX], 1
    je .os_null
    call .own_lit
    RT p_take
    jmp .r
.os_null:
    mov ecx, esi
    mov edx, [rbx + N_C]
    mov r8d, 10
    call str_addr
    mov ecx, 11
    xor edx, edx
    call mov_ri
    mov ecx, 9
    xor edx, edx
    call mov_ri
    RT p_take
    jmp .r
.own_copy:
    call two_addr
    cmp word [rbx + N_AUX], 1
    je .swap
    RT p_own
    jmp .r
.swap:
    RT p_swap
    jmp .r

    ; potongan teks: yang dicatet cuma letaknya
.cut:
    mov dword [fl_node], 0
    mov ecx, 9
    mov edx, esi
    call mov_rn
    mov ecx, 11
    mov edx, edi
    call mov_rn
    mov ecx, [rbx + N_D]
    call str_va
    mov ecx, 10
    mov edx, eax
    call adr_to
    movzx eax, word [rbx + N_AUX]
    test eax, eax
    jz .cut_here
    cmp eax, 1
    je .cut_call
    cmp eax, 3
    je .cut_near
    ; satu huruf satu byte?
    call new_label
    mov r13d, eax
    call new_label
    mov r14d, eax
    mov ecx, [rbx + N_C]
    mov edx, X17
    call reg_of
    shl eax, 5
    or eax, 0x7100001F              ; cmp w?, 0
    call o4
    mov ecx, r13d
    mov eax, C_EQ
    call c_jcc
.cut_here:
    ; sama kayak p_cut_byte
    mov eax, 0x51000529             ; sub w9, w9, 1
    call o4
    mov eax, 0x29410000 | (17 << 10) | (10 << 5) | 16 ; ldp w16, w17, [x10, 8]
    call o4
    mov eax, 0x6B00001F | (16 << 16) | (9 << 5) ; cmp w9, w16
    call o4
    mov eax, 0x1A809000 | (16 << 16) | (9 << 5) | 9 ; csel w9, w9, w16, ls
    call o4
    mov eax, 0x4B000000 | (9 << 16) | (16 << 5) | 16 ; sub w16, w16, w9
    call o4
    mov eax, 0x6B00001F | (16 << 16) | (11 << 5) ; cmp w11, w16
    call o4
    mov eax, 0x1A809000 | (16 << 16) | (11 << 5) | 11 ; csel w11, w11, w16, ls
    call o4
    mov eax, 0xF9400000 | (10 << 5) | 16 ; ldr x16, [x10]
    call o4
    mov eax, 0x8B000000 | (9 << 16) | (16 << 5) | 9 ; add x9, x16, x9
    call o4
    mov eax, 0x2A0003E0 | (17 << 16) | 10 ; mov w10, w17
    call o4
    cmp word [rbx + N_AUX], 0
    je .cut_put
    mov ecx, r14d
    call c_jmp
    mov ecx, r13d
    call put_label
    RTC p_cut_near
    mov ecx, r14d
    call put_label
    jmp .cut_put
.cut_near:
    RTC p_cut_near
    jmp .cut_put
.cut_call:
    RTC p_cut
.cut_put:
    mov ecx, [rbx + N_W]
    call str_va
    mov ecx, SCRATCH
    mov edx, eax
    call adr_to
    ; ditulis sekali: nanti dibaca sekalian juga
    mov eax, 0xAA000000 | (10 << 16) | (32 << 10) | (11 << 5) | 11 ; orr x11, x11, x10, lsl 32
    call o4
    mov eax, 0xA9000000 | (11 << 10) | (SCRATCH << 5) | 9 ; stp x9, x11, [x16]
    call o4
    jmp .r

.strset:
    call is_view
    jae .ss_plain
    cmp dword [g_join], 0
    jne .own_set
.ss_plain:
    mov ecx, esi
    mov edx, [rbx + N_C]
    mov r8d, SCRATCH
    call str_addr
    mov r12d, WZR
    mov r13d, WZR
    cmp word [rbx + N_AUX], 1
    je .ss_go
    mov ecx, X17
    mov edx, [rbx + N_D]
    add edx, [pool_va]
    call adr_to
    mov ecx, X8
    mov edx, [rbx + N_W]
    call mov_ri
    mov r12d, X17
    mov r13d, X8
.ss_go:
    ; stp x_teks, x_panjang, [x16]
    mov eax, r13d
    shl eax, 10
    or eax, 0xA9000000 | (SCRATCH << 5)
    or eax, r12d
    call o4
    jmp .r

.strcpy:
    call is_view
    jae .sc_plain
    cmp dword [g_join], 0
    jne .own_copy
.sc_plain:
    mov ecx, edi
    mov edx, [rbx + N_D]
    mov r8d, SCRATCH
    call str_addr
    mov eax, 0x3DC00000 | (SCRATCH << 5) | 31
    call o4
    mov ecx, esi
    mov edx, [rbx + N_C]
    mov r8d, SCRATCH
    call str_addr
    mov eax, 0x3D800000 | (SCRATCH << 5) | 31
    call o4
    jmp .r

.fill:
    mov ecx, [rbx + N_C]
    shl rcx, 5
    add rcx, [g_vars]
    mov r14d, [rcx + VR_ALEN]
    movzx r15d, word [rbx + N_AUX]
    test r15d, r15d
    jz .f_int
    shl r14d, 4
    cmp r15d, 2
    jb .f_str
    je .f_lit
    cmp dword [g_join], 0
    jne .f_lit
    mov ecx, 9
    xor edx, edx
    call mov_ri
    jmp .f_call
.f_str:
    mov ecx, edi
    mov edx, [rbx + N_D]
    mov r8d, 9
    call str_addr
    jmp .f_call16
.f_lit:
    mov ecx, 9
    mov edx, S_RVA + S_PAT
    call adr_to
    mov ecx, X17
    cmp r15d, 2
    jne .f_null
    mov edx, [rbx + N_D]
    add edx, [pool_va]
    call adr_to
    jmp .f_len
.f_null:
    xor edx, edx
    call mov_ri
.f_len:
    mov ecx, X8
    mov edx, [rbx + N_W]
    call mov_ri
    mov eax, 0xA9000000 | (X8 << 10) | (9 << 5) | X17
    call o4
.f_call16:
    call .f_args
    cmp dword [g_join], 0
    jne .f_own
    RT p_fill16
    jmp .r
.f_own:
    RT p_own_all
    jmp .r
.f_int:
    mov ecx, [rbx + N_C]
    call el_size
    mov r12d, eax
    cmp r12d, 8
    je .f_flt
    mov r13d, 1
    cmp r12d, 4
    je .f_val
    mov r13d, 0x01010101
    cmp r12d, 1
    je .f_val
    mov r13d, 0x00010001
.f_val:
    imul r14d, r12d
    mov ecx, esi
    call is_const
    jne .f_var
    mov edx, eax
    imul edx, r13d
    mov ecx, 9
    call mov_ri
    jmp .f_call
.f_var:
    mov ecx, 9
    mov edx, esi
    call mov_rn
    cmp r13d, 1
    je .f_call
    mov ecx, X17
    mov edx, r13d
    call mov_ri
    RRR 0x1B007C00, 9, 9, X17
.f_call:
    call .f_args
    RT p_fill
    jmp .r
.f_flt:
    shl r14d, 3
    ND rax, esi
    cmp byte [rax + N_OP], O_FCONST
    jne .f_flt_go
    mov edx, [rax + N_C]
    or edx, [rax + N_D]
    test edx, edx
    jnz .f_flt_go
    mov ecx, 9
    call mov_ri
    jmp .f_call
.f_flt_go:
    ; polanya disusun di tempat pola runtime: stp d, d, [x9]
    mov ecx, F30
    mov edx, esi
    call f_reg
    mov r12d, eax
    mov ecx, 9
    mov edx, S_RVA + S_PAT
    call adr_to
    mov eax, r12d
    shl eax, 10
    or eax, r12d
    or eax, 0x6D000000 | (9 << 5)
    call o4
    call .f_args
    RT p_fill16
    jmp .r
.f_args:
    mov ecx, [rbx + N_C]
    call var_va
    mov edx, eax
    mov ecx, 10
    call adr_to
    mov ecx, 11
    mov edx, r14d
    jmp mov_ri
.r:
    ENDF

; pembuka program. ecx = byte stack (selalu dua instruksi, soalnya ditulis ulang di akhir)
c_start:
    push rcx
    push rcx
    mov eax, ecx
    and eax, 0xFFFF
    shl eax, 5
    or eax, 0x52800000 | 9
    call o4
    pop rcx
    shr ecx, 16
    shl ecx, 5
    mov eax, ecx
    or eax, 0x72A00000 | 9
    call o4
    lea rcx, [p_init]
    mov eax, 0x94000000
    call c_rel
    pop rdx
    cmp dword [g_rec], 0
    jne c_ready
    ret
c_stop:
    lea rcx, [p_exit]
    mov eax, 0x14000000
    jmp c_rel

; ---- fungsi

RODATA
fpar_regs db 9, 10, 11
fret_reg db 9
fd_text  db "runtime error: function calls nested too deep on line "
fd_text_len equ $ - fd_text
fd_pad   db 0, 0, 0
CODE_AFTER_RODATA

BSS
sv_tab resb 32                  ; register yang disimpen fungsi ini, x30 duluan
sv_n   resd 1
CODE

; awal program yang ada rekursinya (edx = stack unit-unitnya): pindah ke stack yang gede, x29 = batasnya
FUNC c_ready
    mov ebx, edx
    call data_end
    mov edi, eax
    mov ecx, 28
    mov edx, edi
    sub edx, ebx
    call .addr
    mov ecx, 29
    mov edx, [fu_max]
    lea edx, [rdx + rdi + 0x10000 - REC_STACK]
    call .addr
    ENDF
; selalu dua instruksi
.addr:
    push rcx
    push rdx
    call adrp_to
    pop rax
    pop rcx
    and eax, 4095
    shl eax, 10
    or eax, ecx
    shl ecx, 5
    or eax, ecx
    or eax, 0x91000000
    jmp o4

; panggil fungsi ecx. alamatnya diisi belakangan, sekarang diisi panggilan sebelumnya
c_fcall:
    push rbx
    FNP rbx, ecx
    xor eax, eax
    mov [fl_node], eax
    cmp dword [o_pass], 0
    je .put
    mov eax, [rbx + FN_LINK]
    mov rcx, [o_ptr]
    sub rcx, [g_image]
    mov [rbx + FN_LINK], ecx
.put:
    pop rbx
    jmp o4

; panggilan di ecx tujuannya edx -> eax = panggilan sebelumnya
c_aim:
    mov r8, [g_image]
    add r8, rcx
    mov rax, [o_base]
    add rax, rdx
    sub rax, r8
    sar eax, 2
    and eax, 0x3FFFFFF
    or eax, 0x94000000
    mov edx, [r8]
    mov [r8], eax
    mov eax, edx
    ret

; ujung pesan kebanyakan rekursi (w11 = baris), ditulis di sini kalo belum ada
FUNC c_tail
    cmp dword [fu_tail], 0
    jne .r
    mov rsi, [o_ptr]
    mov rcx, rsi
    lea rdx, [fd_text]
    mov r8d, (fd_text_len + 3) & -4
    call mem_copy
    mov rax, rsi
    add rax, (fd_text_len + 3) & -4
    mov [o_ptr], rax
    sub rax, [g_image]
    mov [fu_tail], eax
    lea edx, [rax + IMG_VA - ((fd_text_len + 3) & -4)]
    mov ecx, 10
    call adr_to
    mov ecx, 9
    mov edx, fd_text_len
    call mov_ri
    lea rcx, [p_fail]
    mov eax, 0x14000000
    call c_rel
.r:
    ENDF

%define W_CALL 4                 ; macro call mulai di byte keberapa
; programnya dari beberapa berkas (use>>): baris di pesan errornya dipisah lagi jadi baris sama berkas.
; daftarnya: teks " of nama" di mana, sama panjangnya
FUNC c_where
    cmp dword [us_nseg], 0
    je .r
    mov rdi, [o_ptr]
.pad:
    test edi, 15
    jz .even
    mov byte [rdi], 0
    inc rdi
    jmp .pad
.even:
    mov r12, rdi                    ; daftarnya
    mov r13d, [us_nfile]
    lea rdi, [rdi + r13 * 8]
    xor esi, esi
.l:
    mov rax, rdi
    sub rax, r12
    mov [r12 + rsi * 8], eax
    mov r14, rdi
    test esi, esi                   ; berkas utamanya ga usah disebut
    jz .nl
    lea rcx, [rdi + 1024]
    cmp rcx, [o_lim]
    ja too_large
    mov rcx, rdi
    lea rdx, [s_us_of]
    mov r8d, 4
    call mem_copy
    mov rdi, rax
    mov ecx, esi
    USP rcx, ecx
    mov rbx, [rcx + US_NAME]
    mov rcx, rbx
    call zlen
    mov ecx, 900                    ; namanya kepanjangan: dipotong aja
    cmp eax, ecx
    jbe .fits
    mov eax, ecx
.fits:
    mov r8d, eax
    mov rcx, rdi
    mov rdx, rbx
    call mem_copy
    mov rdi, rax
.nl:
    mov rcx, rdi
    lea rdx, [s_crlf]
    mov r8d, NL_LEN
    call mem_copy
    mov rdi, rax
    sub rax, r14
    mov [r12 + rsi * 8 + 4], eax
    inc esi
    cmp esi, r13d
    jb .l
    add rdi, 31                     ; p_text baca kelebihan 15 byte
    and rdi, -16
    mov [o_ptr], rdi
    sub r12, [g_image]
    add r12d, IMG_VA
    mov eax, 0x53007D33 | US_BITS << 16   ; lsr w19, w9, US_BITS
    call o4
    mov eax, 0x12000129 | (US_BITS - 1) << 10   ; and w9, w9, US_MASK
    call o4
    ; angkanya dulu: sambungan p_int paling panjang 16 huruf, nama berkas bisa lebih
    mov eax, 0x5280000B             ; mov w11, 0
    call o4
    mov eax, 0xF81F8F9E             ; str x30, [x28, -8]!
    call o4
    RT p_int
    mov eax, 0xF840879E             ; ldr x30, [x28], 8
    call o4
    mov ecx, 20
    mov edx, r12d
    call adr_to
    mov eax, 0x8B130E95             ; add x21, x20, x19, lsl 3
    call o4
    mov eax, 0x29402EAA             ; ldp w10, w11, [x21]
    call o4
    mov eax, 0x8B14014A             ; add x10, x10, x20
    call o4
    lea rcx, [p_text]
    mov eax, 0x14000000
    call c_rel
    mov rbx, [g_image]
    sub edi, ebx
    mov eax, edi
    sub eax, p_fail_line + W_CALL - tp_start
    sar eax, 2
    and eax, 0x3FFFFFF
    or eax, 0x94000000
    HPUT p_fail_line + W_CALL, eax
.r:
    ENDF

; berenti di sini, rekursinya kedaleman (node rbx). alamat pesannya diisi belakangan
c_deep:
    mov edx, [rbx + N_D]
    mov ecx, 11
    call mov_ri
    xor eax, eax
    cmp dword [o_pass], 0
    je .put
    mov eax, [fd_link]
    mov rcx, [o_ptr]
    sub rcx, [g_image]
    mov [fd_link], ecx
.put:
    jmp o4

; sebelum fungsi rcx: pesan kalo kebanyakan rekursi
FUNC c_door
    mov rbx, rcx
    test dword [rbx + FN_FLAG], FF_REC
    jz .r
    call c_tail
    mov rax, [o_ptr]
    sub rax, [o_base]
    mov [fu_door], eax
    mov ecx, [rbx + FN_TOK]
    call tok_line
    mov edx, eax
    mov ecx, 11
    call mov_ri
    mov eax, [fu_tail]
    mov rcx, [o_ptr]
    sub rcx, [g_image]
    sub eax, ecx
    sar eax, 2
    and eax, 0x3FFFFFF
    or eax, 0x14000000
    call o4
.r:
    ENDF

; x28 = register edx + ecx (x17 kepake kalo jauh)
sp_add:
    push rbx
    push rsi
    mov ebx, ecx
    mov esi, edx
    mov ecx, 28
    mov r8d, ebx
    test ebx, ebx
    jz .r
    js .minus
    call x_add
    jmp .r
.minus:
    neg ebx
    mov ecx, X17
    mov edx, ebx
    cmp ebx, 4096
    jb .m_small
    call mov_ri
    mov eax, 0xCB000000 | (X17 << 16) | 28
    jmp .m_put
.m_small:
    mov eax, ebx
    shl eax, 10
    or eax, 0xD1000000 | 28
.m_put:
    shl esi, 5
    or eax, esi
    call o4
.r:
    pop rsi
    pop rbx
    ret

; register 64-bit ecx = edx + r8d (r8d ga boleh minus)
x_add:
    cmp r8d, 4096
    jae .big
    mov eax, r8d
    shl eax, 10
    or eax, 0x91000000
    jmp .put
.big:
    push rcx
    push rdx
    mov ecx, X17
    mov edx, r8d
    call mov_ri
    pop rdx
    pop rcx
    mov eax, 0x8B000000 | (X17 << 16)
.put:
    or eax, ecx
    shl edx, 5
    or eax, edx
    jmp o4

; pembuka fungsi fu_id. cuma register bantu doang yang boleh rusak
FUNC c_enter
    mov eax, [fu_id]
    dec eax
    FNP r12, eax
    test dword [r12 + FN_FLAG], FF_REC
    jz .save
    cmp dword [fu_own], 0
    jne .save
    call .limit
.save:
    mov ecx, [fu_save]
    mov edx, 1
    call sv_fill
    call sv_out
    cmp dword [fu_own], 0
    je .frame
    ; dasar stack yang lama disimpen, terus dari sini yang diulang tiap panggilan
    mov ecx, SCRATCH
    mov edx, [fu_base]
    call adr_to
    mov eax, 0xF9400000 | (SCRATCH << 5) | X17
    call o4                         ; ldr x17, [dasar]
    mov eax, 0xF8000C00 | ((-16 & 0x1FF) << 12) | (28 << 5) | X17
    call o4                         ; str x17, [x28, -16]!
    mov eax, 0xF9000000 | (SCRATCH << 5) | 28
    call o4                         ; str x28, [dasar]
    call new_label
    mov [fu_top], eax
    mov ecx, eax
    call put_label
    call .limit
.frame:
    mov ecx, [fu_frm]
    add ecx, [fu_regn]
    neg ecx
    mov edx, 28
    call sp_add
    xor ecx, ecx
    call c_region
    call c_blank
    mov dword [fl_node], 0
    ENDF
; stacknya masih cukup?
.limit:
    mov eax, 0xEB1D039F             ; cmp x28, x29
    call o4
    mov eax, [fu_door]
    mov rcx, [o_ptr]
    sub rcx, [o_base]
    sub eax, ecx
    sar eax, 2
    and eax, 0x7FFFF
    shl eax, 5
    or eax, 0x54000003
    jmp o4

; register yang mau disimpen didaftar: ecx = topengnya, edx = 1 kalo sama x30
FUNC sv_fill
    lea rdi, [sv_tab]
    mov byte [rdi], 30
    mov ebx, edx
    mov r12d, ecx
    xor esi, esi
.l:
    mov ecx, esi
    mov eax, r12d
    shr eax, cl
    and eax, 1
    jz .n
    mov eax, esi
    mov [rdi + rbx], al
    inc ebx
.n:
    inc esi
    cmp esi, 28
    jb .l
    mov [sv_n], ebx
    ENDF

; yang didaftar disimpen ke stack
sv_out:
    mov eax, [sv_n]
    inc eax
    and eax, -2
    neg eax
    and eax, 0x7F
    shl eax, 15
    or eax, 0xA9800000
    mov ecx, 0xF8000C00 | ((-16 & 0x1FF) << 12)
    call c_pair
    xor ecx, ecx
    jmp c_pairs

; terus diambil lagi
sv_in:
    mov ecx, 1
    call c_pairs
    mov eax, [sv_n]
    inc eax
    and eax, -2
    shl eax, 15
    or eax, 0xA8C00000
    mov ecx, 0xF8400400 | (16 << 12)
    jmp c_pair

; pasangan pertama: eax = opcode kalo dua register, ecx = kalo cuma satu
c_pair:
    lea r8, [sv_tab]
    cmp dword [sv_n], 1
    jne .two
    mov eax, ecx
    jmp .put
.two:
    movzx ecx, byte [r8 + 1]
    shl ecx, 10
    or eax, ecx
.put:
    movzx ecx, byte [r8]
    or eax, ecx
    or eax, 28 << 5
    jmp o4

; sisanya: ecx = 0 disimpen, 1 diambil
FUNC c_pairs
    mov edi, ecx
    shl edi, 22
    lea rbx, [sv_tab]
    mov esi, 2
.l:
    mov eax, [sv_n]
    sub eax, esi
    cmp eax, 0
    jle .r
    cmp eax, 1
    je .one
    mov eax, esi
    shl eax, 15
    or eax, 0xA9000000 | (28 << 5)
    movzx ecx, byte [rbx + rsi + 1]
    shl ecx, 10
    or eax, ecx
    jmp .put
.one:
    mov eax, esi
    shl eax, 10
    or eax, 0xF9000000 | (28 << 5)
.put:
    movzx ecx, byte [rbx + rsi]
    or eax, ecx
    or eax, edi
    call o4
    add esi, 2
    jmp .l
.r:
    ENDF

; penutup fungsi: hasilnya udah di x9
FUNC c_leave
    cmp dword [fu_strn], 0
    je .back
    mov ecx, 10
    mov edx, [fu_str]
    call adr_to
    mov ecx, 11
    mov edx, [fu_strn]
    call mov_ri
    RT p_shed
.back:
    mov ecx, 1
    call c_region
    mov ecx, [fu_frm]
    add ecx, [fu_regn]
    mov edx, 28
    call sp_add
    cmp dword [fu_own], 0
    je .regs
    mov ecx, SCRATCH
    mov edx, [fu_base]
    call adr_to
    mov eax, 0xF9400000 | (SCRATCH << 5) | X17
    call o4
    mov eax, 0xEB00039F | (X17 << 16)
    call o4                         ; cmp x28, dasarnya
    mov eax, C_NE
    mov ecx, [fu_back]
    call c_jcc
    mov eax, 0xF8400400 | (16 << 12) | (28 << 5) | X17
    call o4                         ; ldr x17, [x28], 16
    mov eax, 0xF9000000 | (SCRATCH << 5) | X17
    call o4                         ; str x17, [dasar]
.regs:
    mov ecx, [fu_save]
    mov edx, 1
    call sv_fill
    call sv_in
    mov eax, 0xD65F03C0
    call o4
    mov dword [fl_node], 0
    ENDF

; isi teks yang barusan disalin ke stack itu punya pemanggilnya: di sini semua mulai ga punya tempat
FUNC c_blank
    mov edi, [fu_strn]
    test edi, edi
    jz .r
    mov ecx, SCRATCH
    mov edx, [fu_str]
    add edx, TX_OWN
    call adr_to
    cmp edi, 128
    ja .loop
.u:
    call .one
    sub edi, 16
    jnz .u
    jmp .r
.loop:
    mov ecx, X8
    mov edx, edi
    call mov_ri
    call .one
    mov eax, 0xF1004108             ; subs x8, x8, 16
    call o4
    mov eax, 0x54FFFFC1             ; b.ne ke str-nya
    call o4
.r:
    ENDF
.one:
    mov eax, 0xB8010400 | (SCRATCH << 5) | 31 ; str wzr, [x16], 16
    jmp o4

; teks sama array punya fungsi rekursif: ecx = 0 disalin ke stack, 1 dibalikin. x16 = asal, x17 = tujuan
FUNC c_region
    mov edi, [fu_regn]
    test edi, edi
    jz .r
    mov esi, SCRATCH
    mov ebx, X17
    test ecx, ecx
    jz .addr
    mov esi, X17
    mov ebx, SCRATCH
.addr:
    ; (yang di stack duluan: ngitungnya bisa pake x17)
    mov ecx, ebx
    mov edx, 28
    mov r8d, [fu_frm]
    call x_add
    mov ecx, esi
    mov edx, [fu_reg]
    call adr_to
    test edi, 16
    jz .even
    mov eax, 0x3CC10400 | (SCRATCH << 5) | V31
    call o4
    mov eax, 0x3C810400 | (X17 << 5) | V31
    call o4
    sub edi, 16
    jz .r
.even:
    cmp edi, 128
    ja .loop
.u:
    call .two
    sub edi, 32
    jnz .u
    jmp .r
.loop:
    mov ecx, X8
    mov edx, edi
    call mov_ri
    call .two
    mov eax, 0xF1008108             ; subs x8, x8, 32
    call o4
    mov eax, 0x54FFFFA1             ; b.ne ke ldp-nya
    call o4
.r:
    ENDF
.two:
    mov eax, 0xACC10400 | (SCRATCH << 5)
    call o4
    mov eax, 0xAC810400 | (X17 << 5)
    jmp o4
