; emitter x64 sama x86: satu file, bedanya cuma prefix REX, banyaknya register, sama cara nulis alamat

RODATA
reg_order:
%ifdef CPU_X64
    db 1, 2, 6, 7, 0, 3, 5, 8, 9, 10, 11, 12, 13, 14, 15, 0xFF
%else
    db 1, 2, 6, 7, 0, 3, 5, 0xFF
%endif
vec_order:
    db 17, 18, 19, 20, 21, 22, 23
%ifdef CPU_X64
    db 24, 25, 26, 27, 28, 29, 30, 31
%endif
    db 0xFF
; kondisi kita -> nomor kondisi x86
cc_tab db 4, 5, 12, 13, 14, 15, 2, 3, 6, 7
       db 8, 9                         ; C_NEG, C_NEG ^ 1: tandanya doang
       db 11, 10                       ; C_NP, C_NP ^ 1: ga ada / ada nan-nya
CODE_AFTER_RODATA

; register yang punya bentuk 8-bit
%ifdef CPU_X64
%define BYTE_REGS 16
%else
%define BYTE_REGS 4
%endif

%define STATE_VA (P_BASE + S_RVA)

%define R_A 1
%define R_C 2
%define R_D 4
%define R_ACD 7
; manggil runtime: eax ecx edx sama xmm1-5. windows 32-bit boleh ngerusak xmm6 sama xmm7 juga
%ifdef CPU_X64
%define R_CALL (7 | 0x3E0000)
%else
%define R_CALL (7 | 0xFE0000)
%endif
%define R_CALLY (7 | 0xFFFE0000)    ; sama, tapi separo atas ymm ikut ilang semua
%ifdef CPU_X64                      ; manggil fungsi: register modalnya sama semua xmm
%define R_FCALL (0x107 | 0xFFFF0000)
%else
%define R_FCALL (7 | 0xFFFF0000)
%endif

; alamat kode / teks di program hasil dari posisi di file
%define IMG_VA (P_BASE + T_RVA + T_OFF - P_HEAD)

BSS
m_kind  resd 1          ; 0 register, 1 alamat tetap, 2 index*skala + angka, 3 basis + angka, 4 basis + index*skala + angka
m_reg   resd 1
m_idx   resd 1
m_sc    resd 1
m_disp  resd 1
e_ilen  resd 1          ; byte angka di belakang operand memori
v_src   resd 1          ; avx: register asal pertama, v_len: 1 = 32 byte
v_len   resd 1
e_keep  resd 1          ; 1 = flag lagi kepake, jangan pake xor buat ngosongin register
end_lab resd 1
data_va resd 1
vs_va   resd 1                  ; kotak simd pertama
pool_va resd 1
CODE

; bentuk opcode: byte bawah = opcode, sisanya tanda
%define X0F 0x100
%define XW  0x200           ; operand 64-bit (x86: diabaikan)
%define XBR 0x400           ; register di kolom reg itu 8-bit
%define XBM 0x800           ; register di kolom r/m itu 8-bit
%define X38 0x4000          ; peta 0F 38 (avx doang)
%define X3A 0x8000          ; peta 0F 3A (avx doang)
%define XV  0x1000          ; bentuk avx: register asal pertamanya di [v_src]
%define X66 0x660000
%define XF3 0xF30000
%define XF2 0xF20000

; tulis satu instruksi. ecx = opcode, edx = kolom reg, r/m dari m_*
FUNC ins
    mov ebx, ecx
    mov esi, edx
    ; yang ga ngerusak flag: mov, lea, movsxd, cmovcc, setcc, movzx / movsx
    movzx eax, cl
    test ebx, X0F
    jnz .fl_0f
    cmp eax, 0x63
    je .fl_ok
    cmp eax, 0xC7
    je .fl_ok
    cmp eax, 0xC6
    je .fl_ok
    sub eax, 0x88
    cmp eax, 0x8D - 0x88
    jbe .fl_ok
    jmp .fl_no
.fl_0f:
    sub eax, 0x40
    cmp eax, 15
    jbe .fl_ok
    sub eax, 0x90 - 0x40
    cmp eax, 15
    jbe .fl_ok
    sub eax, 0xB6 - 0x90
    cmp eax, 1
    jbe .fl_ok
    sub eax, 8
    cmp eax, 1
    jbe .fl_ok
.fl_no:
    xor eax, eax
    mov [fl_node], eax
    mov [fl_val], eax
.fl_ok:
    mov rdi, [o_ptr]
    test ebx, XV
    jnz .vex
    shr ecx, 16
    test ecx, ecx
    jz .no_pre
    mov [rdi], cl
    inc rdi
.no_pre:
%ifdef CPU_X64
    xor ecx, ecx
    test ebx, XW
    jz .rex_r
    mov ecx, 0x48
.rex_r:
    mov eax, esi
    and eax, 15
    cmp eax, 8
    jb .rex_rb
    or ecx, 0x44
    jmp .rex_m
.rex_rb:
    cmp eax, 4
    jb .rex_m
    test ebx, XBR
    jz .rex_m
    or ecx, 0x40
.rex_m:
    mov edx, [m_kind]
    mov eax, [m_reg]
    and eax, 15
    test edx, edx
    jz .rex_reg
    cmp edx, 3
    jb .rex_x
    cmp eax, 8
    jb .rex_x
    or ecx, 0x41
.rex_x:
    cmp edx, 3
    je .rex_put
    cmp edx, 1
    je .rex_put
    cmp dword [m_idx], 8
    jb .rex_put
    or ecx, 0x42
    jmp .rex_put
.rex_reg:
    cmp eax, 8
    jb .rex_regb
    or ecx, 0x41
    jmp .rex_put
.rex_regb:
    cmp eax, 4
    jb .rex_put
    test ebx, XBM
    jz .rex_put
    or ecx, 0x40
.rex_put:
    test ecx, ecx
    jz .no_rex
    mov [rdi], cl
    inc rdi
.no_rex:
%endif
    test ebx, X0F
    jz .op
    mov byte [rdi], 0x0F
    inc rdi
.op:
    mov [rdi], bl
    inc rdi
    ; modrm
    and esi, 7
    shl esi, 3
    mov eax, [m_reg]
    and eax, 7
    mov ecx, [m_kind]
    test ecx, ecx
    jnz .mem
    lea eax, [rax + rsi + 0xC0]
    mov [rdi], al
    inc rdi
    jmp .done
.mem:
    cmp ecx, 2
    jb .abs
    je .index
    ; basis + [index] + angka
    mov edx, [m_disp]
    mov r8d, 0
    test edx, edx
    jnz .size
    cmp eax, 5
    jne .sized
.size:
    mov r8d, 0x40
    movsx_b r9d, edx
    cmp r9d, edx
    je .sized
    mov r8d, 0x80
.sized:
    or esi, r8d
    cmp ecx, 4
    je .sib
    cmp eax, 4
    je .sib_sp
    or eax, esi
    mov [rdi], al
    inc rdi
    jmp .disp
.sib_sp:
    or esi, 4
    mov eax, esi
    mov [rdi], al
    mov byte [rdi + 1], 0x24
    add rdi, 2
    jmp .disp
.sib:
    mov r9d, eax
    or esi, 4
    mov eax, esi
    mov [rdi], al
    mov eax, [m_idx]
    and eax, 7
    shl eax, 3
    or eax, r9d
    mov ecx, [m_sc]
    shl ecx, 6
    or eax, ecx
    mov [rdi + 1], al
    add rdi, 2
.disp:
    test r8d, r8d
    jz .done
    cmp r8d, 0x40
    jne .disp32
    mov [rdi], dl
    inc rdi
    jmp .done
.disp32:
    mov [rdi], edx
    add rdi, 4
    jmp .done
.index:
    or esi, 4
    mov eax, esi
    mov [rdi], al
    mov eax, [m_idx]
    and eax, 7
    shl eax, 3
    or eax, 5
    mov ecx, [m_sc]
    shl ecx, 6
    or eax, ecx
    mov [rdi + 1], al
    mov eax, [m_disp]
    mov [rdi + 2], eax
    add rdi, 6
    jmp .done
.abs:
    or esi, 5
    mov eax, esi
    mov [rdi], al
    inc rdi
    mov eax, [m_disp]
    cmp dword [fk_ref], 0
    je .abs_go
    call fk_note
    jmp .abs_put
.abs_go:
%ifdef CPU_X64
    mov rcx, rdi
    sub rcx, [g_image]
    add ecx, IMG_VA + 4
    add ecx, [e_ilen]
    sub eax, ecx
%endif
.abs_put:
    mov [rdi], eax
    add rdi, 4
.done:
    mov dword [e_ilen], 0
    mov [o_ptr], rdi
    ENDF
; awalan avx: C5 R.vvvv.L.pp atau C4 RXB.peta W.vvvv.L.pp, bit register sama vvvv-nya dibalik
.vex:
    ; r8d = pp + L * 4 + vvvv * 8, r9d = RXB (1 = butuh)
    shr ecx, 16
    xor r8d, r8d
    cmp ecx, 0x66
    jb .vx_pp
    inc r8d
    cmp ecx, 0x66
    je .vx_pp
    add r8d, 2
    cmp ecx, 0xF2
    je .vx_pp
    dec r8d
.vx_pp:
    mov eax, [v_len]
    lea r8d, [r8 + rax * 4]
    mov eax, [v_src]
    xor eax, 15
    and eax, 15
    lea r8d, [r8 + rax * 8]
    mov edx, esi
    and edx, 8
    shr edx, 1
    mov r9d, edx
    mov eax, [m_kind]
    mov edx, [m_reg]
    cmp eax, 1
    je .vx_go
    cmp eax, 2
    je .vx_idx
    and edx, 8
    shr edx, 3
    or r9d, edx
    cmp eax, 4
    jne .vx_go
.vx_idx:
    mov edx, [m_idx]
    and edx, 8
    shr edx, 2
    or r9d, edx
.vx_go:
    mov eax, r9d
    and eax, 3
    mov ecx, ebx
    and ecx, X38 | X3A | XW
    or eax, ecx
    test eax, eax
    jnz .vx_3
    mov byte [rdi], 0xC5
    mov eax, r9d
    shl eax, 5
    xor eax, 0x80
    or eax, r8d
    mov [rdi + 1], al
    add rdi, 2
    jmp .op
.vx_3:
    mov byte [rdi], 0xC4
    mov eax, r9d
    shl eax, 5
    xor eax, 0xE0
    inc eax
    test ebx, X38
    jz .vx_m
    inc eax
.vx_m:
    test ebx, X3A
    jz .vx_put
    add eax, 2
.vx_put:
    mov [rdi + 1], al
    test ebx, XW
    jz .vx_w
    or r8d, 0x80
.vx_w:
    mov eax, r8d
    mov [rdi + 2], al
    add rdi, 3
    jmp .op

; ---- ngisi r/m

rm_reg:                 ; ecx = register, atau kotak simd di memori
    cmp ecx, LOC_VMEM
    jae .mem
    mov dword [m_kind], 0
    mov [m_reg], ecx
    ret
.mem:
    sub ecx, LOC_VMEM
    shl ecx, 5
%ifdef PAR
    cmp dword [u_par], 0
    je .static
    mov edx, [par_box]
    add edx, ecx
    mov ecx, 4
    jmp rm_base
.static:
%endif
    add ecx, [vs_va]
rm_abs:                 ; ecx = alamat
    mov dword [m_kind], 1
    mov [m_disp], ecx
    ret
; ecx = register index, edx = log2 skala, r8d = angka
rm_idx:
    mov dword [m_kind], 2
    mov [m_idx], ecx
    mov [m_sc], edx
    mov [m_disp], r8d
    ret
; ecx = basis, edx = angka
rm_base:
    mov dword [m_kind], 3
    mov [m_reg], ecx
    mov [m_disp], edx
    ret
; ecx = basis, edx = index, r8d = log2 skala
rm_bi:
    mov dword [m_kind], 4
    mov [m_reg], ecx
    mov [m_idx], edx
    mov [m_sc], r8d
    mov dword [m_disp], 0
    ret
; ecx = node (bukan konstanta)
rm_node:
    add rcx, [ir]
    mov eax, [rcx + N_LOC]
    cmp eax, LOC_STACK
    jae .mem
    mov dword [m_kind], 0
    mov [m_reg], eax
    ret
.mem:
    jne .home
    mov edx, [rcx + N_W]
    mov ecx, 4
    jmp rm_base
.home:
    mov ecx, [rcx + N_C]
    call var_va
    mov ecx, eax
    jmp rm_abs

; ecx = variabel -> eax = alamatnya di program hasil
var_va:
    mov eax, ecx
    shl rax, 5
    add rax, [g_vars]
    mov eax, [rax + VR_OFF]
    add eax, [data_va]
    ret

; ---- instruksi dasar

; ecx = register, edx = angka
mov_ri:
    test edx, edx
    jnz .imm
    cmp dword [e_keep], 0
    jne .imm
    push rcx
    call rm_reg
    pop rdx
    mov ecx, 0x31
    jmp ins
.imm:
    push rdx
%ifdef CPU_X64
    cmp ecx, 8
    jb .low
    push rcx
    mov eax, 0x41
    call o1
    pop rcx
.low:
%endif
    and ecx, 7
    lea eax, [rcx + 0xB8]
    call o1
    pop rax
    jmp o4

; ecx = register tujuan, edx = register asal
mov_rr:
    cmp ecx, edx
    je .r
    push rdx
    call rm_reg
    pop rdx
    mov ecx, 0x89
    jmp ins
.r:
    ret

; ecx = register, edx = node
mov_rn:
    mov eax, edx
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .node
    mov edx, [rax + N_LO]
    jmp mov_ri
.node:
    cmp [rax + N_LOC], ecx
    je .r
    push rcx
    mov ecx, edx
    call rm_node
    pop rdx
    mov ecx, 0x8B
    jmp ins
.r:
    ret

; r/m = angka edx (mov dword)
mov_mi:
    mov ecx, 0xC7
.op:
    push rdx
    mov dword [e_ilen], 4
    xor edx, edx
    call ins
    pop rax
    jmp o4

; operasi alu: ecx = nomor (0 add 1 or 4 and 5 sub 6 xor 7 cmp), r/m dari m_*, edx = angka
alu_mi:
    push rbx
    push rsi
    mov ebx, ecx
    mov esi, edx
    movsx_b eax, edx
    cmp eax, edx
    je .short
    cmp edx, 128
    jne .long
    ; tambah 128 = kurang -128, lebih pendek
    mov eax, 5
    cmp ebx, 0
    je .flip
    xor eax, eax
    cmp ebx, 5
    jne .long
.flip:
    mov ebx, eax
    mov esi, -128
.short:
    mov dword [e_ilen], 1
    mov edx, ebx
    mov ecx, 0x83
    call ins
    mov eax, esi
    pop rsi
    pop rbx
    jmp o1
.long:
    mov edx, esi
    call kr_find
    cmp eax, -1
    je .num
    mov edx, eax
    lea ecx, [rbx * 8 + 1]
    pop rsi
    pop rbx
    jmp ins
.num:
    mov eax, [m_kind]
    or eax, [m_reg]
    jnz .gen
    mov [fl_node], eax
    mov [fl_val], eax
    lea eax, [rbx * 8 + 5]
    call o1
    jmp .imm
.gen:
    mov dword [e_ilen], 4
    mov edx, ebx
    mov ecx, 0x81
    call ins
.imm:
    mov eax, esi
    pop rsi
    pop rbx
    jmp o4

; ecx = nomor alu, edx = register, r8d = node: register op= node
alu_rn:
    push rbx
    push rsi
    mov ebx, ecx
    mov esi, edx
    mov eax, r8d
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .node
    push rax
    mov ecx, esi
    call rm_reg
    pop rax
    mov edx, [rax + N_LO]
    ; tambah / kurang satu
    test ebx, ebx
    jnz .imm
    cmp edx, 1
    je .inc
    cmp edx, -1
    je .dec
.imm:
    mov ecx, ebx
    pop rsi
    pop rbx
    jmp alu_mi
.inc:
    xor edx, edx
    jmp .id
.dec:
    mov edx, 1
.id:
%ifdef CPU_X86
    xor eax, eax
    mov [fl_node], eax
    mov [fl_val], eax
    lea eax, [rdx * 8 + 0x40]
    add eax, esi
    pop rsi
    pop rbx
    jmp o1
%else
    mov ecx, 0xFF
    pop rsi
    pop rbx
    jmp ins
%endif
.node:
    mov ecx, r8d
    call rm_node
    mov edx, esi
    lea ecx, [rbx * 8 + 3]
    pop rsi
    pop rbx
    jmp ins

; ecx = register, edx = jenis geser (4 shl 5 shr 7 sar), r8d = banyaknya
sh_ri:
    push rdx
    push r8
    call rm_reg
    pop r8
    pop rdx
    cmp r8d, 1
    jne .n
    mov ecx, 0xD1
    jmp ins
.n:
    push r8
    mov ecx, 0xC1
    call ins
    pop rax
    jmp o1

; register ecx isinya angka beberapa byte (edx = NB_*): dibalik urutannya, kecuali yang NB_REV
c_turn:
    test edx, NB_REV
    jnz .r
    push rcx
    push rdx
    cmp ecx, 8
    jb .low
    mov eax, 0x41
    call o1
.low:
    mov eax, 0x0F
    call o1
    mov eax, [rsp + 8]
    and eax, 7
    or eax, 0xC8                    ; bswap
    call o1
    pop rdx
    pop rcx
    mov r8d, 4
    and edx, NB_N
    sub r8d, edx
    jz .r
    shl r8d, 3
    mov edx, 5
    jmp sh_ri
.r:
    ret

; not / neg / mul / imul / div / idiv ke r/m: edx = nomornya (2 not 3 neg 4 mul 5 imul 6 div 7 idiv)
un_m:
    mov ecx, 0xF7
    jmp ins

; ecx = register: neg
neg_r:
    call rm_reg
    mov edx, 3
    jmp un_m

; panggil fungsi runtime. rcx = labelnya di cetakan
c_call:
    mov dword [fl_node], 0
    mov dword [fl_val], 0
    cmp dword [v_avx], 0
    je .go
    push rcx
    call v_done
    pop rcx
.go:
    mov eax, 0xE8
c_rel:
    push rcx
    call o1
    pop rcx
    lea rax, [tp_start]
    sub rcx, rax
    mov rax, [o_ptr]
    sub rax, [g_image]
    add eax, 4
    sub ecx, eax
    mov eax, ecx
    jmp o4

; sama, yang di rt/extra.asm
c_extra:
    mov eax, [tx_move]
    sub rcx, rax
    jmp c_call
; sama, yang di rt/cut.asm
c_cutrt:
    mov eax, [tc_move]
    sub rcx, rax
    jmp c_call
; ini yang ga nyentuh register simd, jadi ga usah vzeroupper
c_light:
    mov dword [fl_node], 0
    mov dword [fl_val], 0
    mov eax, [tx_move]
    sub rcx, rax
    mov eax, 0xE8
    jmp c_rel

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
    call loc_of
    cmp eax, LOC_NONE
    jne .var
    mov edx, [rcx + N_LO]
    dec edx
    mov ecx, 2
    call mov_ri
    jmp .idx
.var:
    mov ecx, 2
    mov edx, [rbx + N_B]
    call mov_rn
    mov ecx, 2
    call rm_reg
    mov edx, -1
    xor ecx, ecx
    call alu_mi
.idx:
    xor ecx, ecx
    mov edx, [rbx + N_D]
    call mov_ri
    mov ecx, [rbx + N_C]
    call str_va
    mov ecx, 1
    mov edx, eax
    call mov_ri
    lea rcx, [p_chr_c]
    ND rax, [rbx + N_A]
    cmp word [rax + N_AUX], SQ_BLEN
    jne .go
    lea rcx, [p_byte_bad]
.go:
    call c_light
    mov ecx, r12d
    xor edx, edx
    call mov_rr
    pop r12
    pop r12
    ret

%macro RT 1
    lea rcx, [%1]
    call c_call
%endmacro

; ---- lompatan

; kosongin buffer output
c_flush:
    RT p_flush
    ret

c_jmp:                  ; ecx = label
    push rcx
    call jump_dist
    pop rcx
    sub eax, 2
    cmp eax, 127
    jg .long
    cmp eax, -128
    jl .long
    push rcx
    mov eax, 0xEB
    call o1
    pop rcx
    xor edx, edx
    call add_fix
    xor eax, eax
    jmp o1
.long:
    push rcx
    mov eax, 0xE9
    call o1
    pop rcx
    mov edx, 1
    call add_fix
    xor eax, eax
    jmp o4

; ecx = label, eax = kondisi
c_jcc:
    push rbx
    push rcx
    lea rdx, [cc_tab]
    movzx ebx, byte [rdx + rax]
    call jump_dist
    pop rcx
    sub eax, 2
    cmp eax, 127
    jg .long
    cmp eax, -128
    jl .long
    push rcx
    lea eax, [rbx + 0x70]
    call o1
    pop rcx
    pop rbx
    xor edx, edx
    call add_fix
    xor eax, eax
    jmp o1
.long:
    push rcx
    mov eax, 0x0F
    call o1
    lea eax, [rbx + 0x80]
    call o1
    pop rcx
    pop rbx
    mov edx, 1
    call add_fix
    xor eax, eax
    jmp o4

; ecx = posisi jaraknya, edx = jenis (0 = 1 byte, 1 = 4 byte), eax = tujuan
c_patch:
    mov r8, [o_base]
    add r8, rcx
    sub eax, ecx
    test edx, edx
    jnz .long
    dec eax
    mov [r8], al
    ret
.long:
    sub eax, 4
    mov [r8], eax
    ret

; ujung unit. ecx = 1: sebelum pesan error, 0: sesudahnya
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
    mov ecx, 2
    mov dword [e_keep], 1
    call mov_ri
    mov dword [e_keep], 0
    pop rcx
    call fail_of
    mov eax, 0xE9
    jmp c_rel

; kepala loop (node ecx) diratain 16 byte kalo ga ada loop lagi di dalamnya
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
    add dword [o_slack], 15
    cmp dword [o_pass], 0
    je .r
    mov rax, [o_ptr]
    sub rax, [g_image]
    neg eax
    and eax, 15
.pad:
    test eax, eax
    jz .r
    push rbx
    mov ebx, eax
    cmp ebx, 9
    jbe .one
    mov ebx, 9
.one:
    sub eax, ebx
    push rax
    lea rcx, [nops]
    lea eax, [rbx - 1]
    imul eax, eax, 9
    add rcx, rax
    mov rdx, [o_ptr]
.b:
    mov al, [rcx]
    mov [rdx], al
    inc rcx
    inc rdx
    dec ebx
    jnz .b
    mov [o_ptr], rdx
    pop rax
    pop rbx
    jmp .pad
.r:
    ret
RODATA
nops:
    db 0x90, 0, 0, 0, 0, 0, 0, 0, 0
    db 0x66, 0x90, 0, 0, 0, 0, 0, 0, 0
    db 0x0F, 0x1F, 0x00, 0, 0, 0, 0, 0, 0
    db 0x0F, 0x1F, 0x40, 0x00, 0, 0, 0, 0, 0
    db 0x0F, 0x1F, 0x44, 0x00, 0x00, 0, 0, 0, 0
    db 0x66, 0x0F, 0x1F, 0x44, 0x00, 0x00, 0, 0, 0
    db 0x0F, 0x1F, 0x80, 0x00, 0x00, 0x00, 0x00, 0, 0
    db 0x0F, 0x1F, 0x84, 0x00, 0x00, 0x00, 0x00, 0x00, 0
    db 0x66, 0x0F, 0x1F, 0x84, 0x00, 0x00, 0x00, 0x00, 0x00
CODE_AFTER_RODATA

; ---- salinan phi

; phi ecx = node edx
c_move:
    ND rax, ecx
    IS_FLT rax
    je f_move
    push rbx
    push rsi
    mov ebx, ecx
    add rbx, [ir]
    mov esi, edx
    mov ecx, [rbx + N_LOC]
    test byte [rbx + N_FL], FL_VEC
    jnz .vec
    cmp ecx, LOC_STACK
    jae .to_mem
    pop rsi
    pop rbx
    jmp mov_rn
.vec:
    mov eax, esi
    add rax, [ir]
    mov edx, [rax + N_LOC]
    pop rsi
    pop rbx
    jmp v_mov
.to_mem:
    mov eax, esi
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .via
    mov esi, [rax + N_LO]
    mov ecx, ebx
    sub rbx, [ir]
    mov ecx, ebx
    call rm_node
    mov edx, esi
    pop rsi
    pop rbx
    jmp mov_mi
.via:
    mov edx, [rax + N_LOC]
    cmp edx, LOC_STACK
    jb .store
    mov ecx, SCRATCH
    mov edx, esi
    call mov_rn
    mov edx, SCRATCH
.store:
    push rdx
    sub rbx, [ir]
    mov ecx, ebx
    call rm_node
    pop rdx
    pop rsi
    pop rbx
    mov ecx, 0x89
    jmp ins

; tuker isi tempat node ecx sama node edx
FUNC c_swap
    ND rax, ecx
    IS_FLT rax
    jne .int
    call f_swap
    jmp .r
.int:
    mov ebx, ecx
    mov esi, edx
    add rbx, [ir]
    add rsi, [ir]
    mov r12d, [rbx + N_LOC]
    mov r13d, [rsi + N_LOC]
    test byte [rbx + N_FL], FL_VEC
    jz .plain
    mov ecx, VEC0
    mov edx, r12d
    call v_mov
    mov edx, r13d
    cmp r12d, LOC_VMEM
    jb .v_one
    mov ecx, VEC0 + 1
    call v_mov
    mov edx, VEC0 + 1
.v_one:
    mov ecx, r12d
    call v_mov
    mov ecx, r13d
    mov edx, VEC0
    call v_mov
    jmp .r
.plain:
    cmp r12d, LOC_STACK
    jae .a_mem
    cmp r13d, LOC_STACK
    jae .b_mem
    mov ecx, r12d
    call rm_reg
    mov edx, r13d
    mov ecx, 0x87
    call ins
    jmp .r
.a_mem:
    cmp r13d, LOC_STACK
    jae .both
    xchg rbx, rsi
    xchg r12d, r13d
.b_mem:
    ; rbx di register, rsi di memori
    sub rsi, [ir]
    mov ecx, SCRATCH
    mov edx, esi
    call mov_rn
    mov ecx, esi
    call rm_node
    mov edx, r12d
    mov ecx, 0x89
    call ins
    mov ecx, r12d
    mov edx, SCRATCH
    call mov_rr
    jmp .r
.both:
    sub rsi, [ir]
    sub rbx, [ir]
    mov ecx, ebx
    call rm_node
    xor edx, edx
    mov ecx, 0x6E | X0F | X66
    call ins
    mov ecx, SCRATCH
    mov edx, esi
    call mov_rn
    mov ecx, ebx
    call rm_node
    mov edx, SCRATCH
    mov ecx, 0x89
    call ins
    mov ecx, esi
    call rm_node
    xor edx, edx
    mov ecx, 0x7E | X0F | X66
    call ins
.r:
    ENDF

; ---- kondisi

; kondisi ecx = tanda / nol dari nilai yang flag-nya masih ada? z kalo iya
c_signed:
    add rcx, [ir]
    cmp byte [rcx + N_OP], O_CMP
    jne .r
    mov eax, [fl_val]
    cmp eax, [rcx + N_A]
    jne .r
    mov eax, [rcx + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .r
    cmp dword [rax + N_LO], 0
    jne .r
    movzx eax, word [rcx + N_AUX]
    cmp eax, C_GE
    ja .r
    cmp eax, eax
.r:
    ret

; ecx = node kondisi -> eax = kondisi yang bener kalo nilainya bukan nol
FUNC c_cond
    mov esi, ecx
    mov eax, [fl_cc]
    cmp ecx, [fl_node]
    je .r
    mov ebx, ecx
    add rbx, [ir]
    movzx eax, byte [rbx + N_OP]
    test byte [rbx + N_FL], FL_FUSE
    jz .value
    cmp eax, O_FCMP
    je .float
    cmp eax, O_AND
    je .and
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
    call .test
    jmp .done
.and:
    mov r12d, C_NE
    call .test
    jmp .done
.float:
    call f_cond
    mov r12d, eax
    jmp .done
.value:
    mov r12d, C_NE
    ; nilainya baru aja dihitung: nol apa bukan masih ada di flag
    cmp esi, [fl_val]
    je .done
    mov edi, esi
.zero:
    ; dibanding nol
    mov eax, edi
    add rax, [ir]
    mov edx, [rax + N_LOC]
    cmp edx, LOC_STACK
    jae .zero_mem
    push rdx
    mov ecx, edx
    call rm_reg
    pop rdx
    mov ecx, 0x85
    call ins
    jmp .done
.zero_mem:
    mov ecx, edi
    call rm_node
    xor edx, edx
    mov ecx, 7
    call alu_mi
    jmp .done
.cmp:
    mov ecx, esi
    call c_signed
    jne .cmp_go
    cmp r12d, C_NE
    jbe .done
    xor r12d, C_LT ^ C_NEG
    jmp .done
.cmp_go:
    mov eax, r13d
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .cmp_var
    mov edx, [rax + N_LO]
    test edx, edx
    jnz .cmp_imm
    cmp r12d, C_GE
    jbe .zero
.cmp_imm:
    push rdx
    mov ecx, edi
    call rm_node
    pop rdx
    mov ecx, 7
    call alu_mi
    jmp .done
.cmp_var:
    ; kiri di register: cmp r, r/m. kanan di register: cmp r/m, r
    mov ecx, edi
    add rcx, [ir]
    cmp byte [rcx + N_OP], O_CONST
    je .cmp_load
    mov edx, [rcx + N_LOC]
    cmp edx, LOC_STACK
    jb .cmp_reg
    mov edx, [rax + N_LOC]
    cmp edx, LOC_STACK
    jae .cmp_load
    push rdx
    mov ecx, edi
    call rm_node
    pop rdx
    mov ecx, 0x39
    call ins
    jmp .done
.cmp_load:
    mov ecx, SCRATCH
    mov edx, edi
    call mov_rn
    mov edx, SCRATCH
.cmp_reg:
    mov r8d, r13d
    mov ecx, 7
    call alu_rn
.done:
    mov eax, r12d
    mov [fl_node], esi
    mov [fl_cc], eax
.r:
    ENDF
; test a, b dari node and rbx
.test:
    mov edi, [rbx + N_A]
    mov r13d, [rbx + N_B]
    mov eax, r13d
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .t_var
    mov esi, [rax + N_LO]
    mov ecx, edi
    call rm_node
    ; topeng kecil di register 8-bit: lebih pendek
    cmp esi, 0x7F
    ja .t_long
    cmp dword [m_kind], 0
    jne .t_byte
    cmp dword [m_reg], BYTE_REGS
    jae .t_long
.t_byte:
    mov dword [e_ilen], 1
    xor edx, edx
    mov ecx, 0xF6 | XBM
    call ins
    mov eax, esi
    jmp o1
.t_long:
    mov dword [e_ilen], 4
    xor edx, edx
    mov ecx, 0xF7
    call ins
    mov eax, esi
    jmp o4
.t_var:
    mov edx, [rax + N_LOC]
    cmp edx, LOC_STACK
    jb .t_go
    mov ecx, SCRATCH
    mov edx, r13d
    call mov_rn
    mov edx, SCRATCH
.t_go:
    push rdx
    mov ecx, edi
    call rm_node
    pop rdx
    mov ecx, 0x85
    jmp ins

; ---- info buat pembagi register

; baca array node rbx: yang lewat jendela teks butuh scratch sebelum indexnya kebaca
w_info:
    mov ecx, [rbx + N_C]
    call is_win
    jz .r
    mov dword [ci_first], R_A
.r:
    ret

; node rbx: register apa aja yang rusak, hasilnya di mana
cpu_info:
    mov dword [ci_first], 0
    mov dword [ci_late], 0
    mov dword [ci_flag], 0
    mov dword [ci_out], -1
    movzx eax, byte [rbx + N_OP]
    test byte [rbx + N_FL], FL_VEC
    jnz .vec
    cmp eax, O_VSUM
    je .vec
    cmp eax, O_LOADV
    je .param
    cmp eax, O_DIV
    jb .r
    cmp eax, O_MOD
    jbe .div
    cmp eax, O_SEL
    je .sel
    cmp eax, O_LOAD
    je w_info
    cmp eax, O_GCD
    je .gcd
%ifdef CPU_X64
    cmp eax, O_SQRT
    je .sqrt
%endif
    cmp eax, O_INPUT
    je .input
    cmp eax, O_STREQ
    je .streq
    cmp eax, O_CHECK
    je .check
    cmp eax, O_DIVCHK
    je .divchk
    cmp eax, O_STORE
    je .store
    cmp eax, O_STRSET
    je .strset
    cmp eax, O_STRCPY
    je .strcpy
    cmp eax, O_PTEXT
    jb .r
    cmp eax, O_DEEP
    je .r
    cmp eax, O_CUT
    jne .not_cut
    mov dword [ci_first], R_ACD     ; nilainya langsung disusun di situ
    jmp .call
.not_cut:
    cmp eax, O_STRADD
    jne .call
    mov dword [ci_first], R_A       ; nilainya diambil duluan
    cmp word [rbx + N_AUX], SA_CHAR
    jne .call
    cmp dword [rbx + N_A], 0
    jne .call
    mov dword [ci_first], R_ACD
.call:
    mov dword [ci_late], R_CALL
    cmp dword [v_avx], 0
    je .sse
    mov dword [ci_late], R_CALLY
.sse:
    cmp eax, O_FLUSH
    jne .r
    and dword [ci_late], 0xFFFF0000 ; register biasanya aman
.r:
    ret
.vec:
    IS_FLT rbx
    je f_info
    jmp v_info
.gcd:
    mov dword [ci_late], R_ACD
    mov dword [ci_out], 2
    cmp word [rbx + N_AUX], 0
    je .r
    cmp word [rbx + N_AUX], SH_MOD
    je .r
    mov dword [ci_out], 0
    cmp word [rbx + N_AUX], SH_DIV
    je .r
    mov dword [ci_late], R_A | R_C
    ret
.streq:
    cmp byte [rbx + N_AUX], 3
    je .find
    cmp byte [rbx + N_AUX], SQ_CHAR
    jb .input
    mov dword [ci_out], 0
    mov dword [ci_first], R_ACD
    cmp byte [rbx + N_AUX], SQ_FIND
    jae .call
    mov dword [ci_late], R_ACD
    mov dword [ci_first], R_C
    cmp byte [rbx + N_AUX], SQ_CHARF
    jne .r
    mov dword [ci_first], R_D
    ret
.find:
    mov dword [ci_first], R_A | 6 << VEC0
    mov dword [ci_flag], CI_EARLY
    ret
.input:
    mov dword [ci_out], 0
    cmp eax, O_INPUT
    jne .call
    cmp byte [rbx + N_AUX], 3
    je .rand
    cmp byte [rbx + N_AUX], IN_PART
    je .part
    cmp byte [rbx + N_AUX], IN_PACK
    je .part
    cmp byte [rbx + N_AUX], IN_PART_J
    je .part_j
    cmp byte [rbx + N_AUX], IN_PAR
    je .rand
    cmp byte [rbx + N_AUX], 2
    jne .call
    mov dword [ci_late], R_FCALL
    ret
.part:
    mov dword [ci_first], R_A | 1 << (VEC0 + 5)
    mov dword [ci_late], R_ACD | 0x3E0000
    cmp dword [v_avx], 0
    je .r
    mov dword [ci_late], R_ACD | 0xFFFE0000
    ret
.part_j:
    mov dword [ci_out], 2
    mov dword [ci_first], R_D
    ret
.rand:
    mov dword [ci_late], R_ACD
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
%ifdef CPU_X64
.sqrt:
    cmp word [rbx + N_AUX], 1
    jne .r
    mov dword [ci_first], R_A | R_D
    ret
%endif
.div:
%ifdef CPU_X64
    call mul_div
    jz .div_old
    ; perkalian 64-bit: register bantunya cuma kepake di bentuk yang susah
    test byte [rbx + N_FL], FL_UNS
    jz .div_sign
    bt rax, 31
    jnc .div_early
    mov dword [ci_flag], CI_EARLY
.div_tmp:
    mov dword [ci_late], R_A | R_D
.div_early:
    cmp byte [rbx + N_OP], O_MOD
    jne .r
    mov dword [ci_flag], CI_EARLY
    ret
.div_sign:
    cmp byte [rbx + N_OP], O_MOD
    jne .div_tmp
    ; x-nya masih dibaca lagi di ujung
    mov dword [ci_first], R_A | R_D
    mov dword [ci_flag], CI_EARLY
    ret
.div_old:
%endif
    mov dword [ci_first], R_A | R_D
    call div_out
    mov [ci_out], eax
    ret
.sel:
    ; satu lengannya konstanta: konstantanya masuk register hasil duluan
    mov eax, [rbx + N_B]
    add rax, [ir]
    mov ecx, [rbx + N_C]
    add rcx, [ir]
    movzx eax, byte [rax + N_OP]
    movzx ecx, byte [rcx + N_OP]
    cmp eax, ecx
    je .r
    cmp eax, O_CONST
    je .early
    cmp ecx, O_CONST
    jne .r
.early:
    mov dword [ci_flag], CI_EARLY
    ret
.divchk:
    ; pembagi pecahan dicek lewat eax
    ND rax, [rbx + N_A]
    test byte [rax + N_FL], FL_VEC
    jnz .dc_a
%ifdef CPU_X64
    cmp byte [rax + N_OP], O_FCMP
    je .dc_a
%endif
    ret
.dc_a:
    mov dword [ci_late], R_A
    ret
.check:
    mov eax, [rbx + N_A]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    je .r
    test byte [rbx + N_FL], FL_UNS | FL_M1
    jnz .r
    mov dword [ci_late], R_A
    ret
.store:
%ifdef CPU_X86
    mov ecx, [rbx + N_C]
    call el_size
    cmp eax, 1
    jne .r
    mov eax, [rbx + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    je .r
    mov dword [ci_first], R_A
%endif
    ret
.strset:
    cmp dword [g_join], 0
    je .set_here
    call is_view
    jb .call
.set_here:
    mov dword [ci_late], R_A
    ret
.strcpy:
    cmp dword [g_join], 0
    je .copy_here
    call is_view
    jb .call
.copy_here:
    mov dword [ci_late], R_C | R_D
    ret

; register ecx boleh buat node rbx? eax = 1 kalo boleh
reg_ok:
%ifdef CPU_X86
    test byte [rbx + N_FL], FL_VEC
    jnz .yes
    cmp ecx, 4
    jb .yes
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_CMP
    je .no
    cmp eax, O_FCMP
    je .no
    cmp eax, O_SEL
    jne .yes
    mov eax, [rbx + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .yes
    mov eax, [rbx + N_C]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .yes
.no:
    xor eax, eax
    ret
.yes:
%endif
    mov eax, 1
    ret

%ifdef CPU_X64
; bagi node rbx (pembagi konstan) bisa jadi perkalian? z kalo ga. rax = pengali (di bawah 2^32),
; edx = geseran total: x / d = x * rax >> edx buat semua x yang mungkin. dicari yang paling
; kecil biar muat jadi angka langsung
mul_div:
    push rdi
    push rsi
    mov eax, [rbx + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .no
    mov edi, [rax + N_LO]
    test edi, edi
    jle .no
    lea eax, [rdi - 1]
    test edi, eax
    jz .no
    mov eax, [rbx + N_A]
    add rax, [ir]
    mov esi, [rax + N_HI]
    mov eax, [rax + N_LO]
    test eax, eax
    jns .max
    neg eax
    test esi, esi
    js .lo                          ; minus semua
    cmp eax, esi
    jbe .max
.lo:
    mov esi, eax
.max:
    mov ecx, 31
.l:
    inc ecx
    mov r8d, 1
    shl r8, cl
    mov rax, r8
    xor edx, edx
    div rdi
    inc rax
    mov rdx, rax
    imul rdx, rdi
    sub rdx, r8
    imul rdx, rsi
    cmp rdx, r8
    jae .l
    mov edx, ecx
    or ecx, 1
.r:
    pop rsi
    pop rdi
    ret
.no:
    xor eax, eax
    jmp .r

; bagi / sisa bagi lewat perkalian 64-bit, node rbx ke register r12d. rax, edx dari mul_div
FUNC c_muldiv
    mov r13d, eax
    mov r15d, edx
    mov esi, [rbx + N_A]
    xor r14d, r14d                  ; register bantu: eax, atau edx kalo hasilnya di eax
    test r12d, r12d
    jnz .tmp
    mov r14d, 2
.tmp:
    mov eax, esi
    add rax, [ir]
    mov edi, [rax + N_LOC]
    test byte [rbx + N_FL], FL_UNS
    jz .signed
    test r13d, r13d
    js .big
    cmp edi, LOC_STACK
    jb .u_reg
    mov ecx, r12d
    mov edx, esi
    call mov_rn
    mov edi, r12d
.u_reg:
    call .imul
    jmp .u_shift
.big:
    ; pengalinya ga muat jadi angka langsung
    cmp edi, LOC_STACK
    jb .b_reg
    mov ecx, r14d
    mov edx, esi
    call mov_rn
    mov edi, r14d
.b_reg:
    mov ecx, r12d
    mov edx, r13d
    call mov_ri
    mov ecx, edi
    call rm_reg
    mov edx, r12d
    mov ecx, 0xAF | X0F | XW
    call ins
.u_shift:
    mov ecx, r12d
    mov edx, 5
    call .shift
    jmp .quot
.signed:
    mov edi, r12d
    test r13d, r13d
    jns .s_reg
    mov edi, r14d
.s_reg:
    mov ecx, esi
    call rm_node
    mov edx, edi
    mov ecx, 0x63 | XW
    call ins
    call .imul
    test r13d, r13d
    jns .s_sign
    ; angka langsungnya kebaca minus: tambahin x * 2^32
    mov ecx, r14d
    call rm_reg
    mov edx, 4
    mov ecx, 0xC1 | XW
    call ins
    mov eax, 32
    call o1
    mov ecx, r12d
    call rm_reg
    mov edx, r14d
    mov ecx, 0x01 | XW
    call ins
.s_sign:
    ; + 1 kalo minus
    mov ecx, r14d
    call rm_reg
    mov edx, r12d
    mov ecx, 0x89 | XW
    call ins
    mov ecx, r14d
    call rm_reg
    mov edx, 5
    mov ecx, 0xC1 | XW
    call ins
    mov eax, 63
    call o1
    mov ecx, r12d
    mov edx, 7
    call .shift
    mov ecx, r12d
    call rm_reg
    mov edx, r14d
    mov ecx, 0x01
    call ins
.quot:
    mov eax, [rbx + N_B]
    add rax, [ir]
    mov edi, [rax + N_LO]
    cmp byte [rbx + N_OP], O_DIV
    je .r
    ; x - q * d = q * -d + x
    neg edi
    mov ecx, r12d
    call rm_reg
    movsx_b eax, edi
    cmp eax, edi
    jne .rem_long
    mov edx, r12d
    mov ecx, 0x6B
    call ins
    mov eax, edi
    call o1
    jmp .rem_add
.rem_long:
    mov edx, r12d
    mov ecx, 0x69
    call ins
    mov eax, edi
    call o4
.rem_add:
    xor ecx, ecx
    mov edx, r12d
    mov r8d, esi
    call alu_rn
.r:
    ENDF
; r12 = register edi * r13d (bertanda, 64-bit)
.imul:
    mov ecx, edi
    call rm_reg
    mov edx, r12d
    mov ecx, 0x69 | XW
    call ins
    mov eax, r13d
    jmp o4
; geser register ecx (64-bit) sebanyak r15d, edx = jenis
.shift:
    push rdx
    call rm_reg
    pop rdx
    mov ecx, 0xC1 | XW
    call ins
    mov eax, r15d
    jmp o1
%endif

; hasil bagi node rbx keluar di mana -> eax
div_out:
    mov eax, [rbx + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    je .const
%ifdef CPU_X64
    cmp byte [rax + N_OP], O_SQRT
    je .edx
%endif
    mov eax, 0
    cmp byte [rbx + N_OP], O_DIV
    je .r
.edx:
    mov eax, 2
.r:
    ret
.const:
    xor eax, eax
    cmp byte [rbx + N_OP], O_DIV
    jne .r
    test byte [rbx + N_FL], FL_UNS
    jz .r
    mov eax, 2
    ret

; ---- nilai

; register hasil node rbx (r12d), SCRATCH kalo ditaruh di memori
%macro DST 0
    mov r12d, [rbx + N_LOC]
    cmp r12d, LOC_STACK
    jb %%ok
    mov r12d, SCRATCH
%%ok:
%endmacro

; node rsi (rbx) dihitung ke tempatnya
FUNC c_value, 16
    mov rbx, rsi
    test byte [rbx + N_FL], FL_VEC
    jnz .vec
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_VSUM
    je .vec
    cmp eax, O_VLAST
    je .vec
    cmp eax, O_SQRT
    je .sqrt
    cmp eax, O_LOADV
    je .loadv
    DST
    mov esi, [rbx + N_A]
    mov edi, [rbx + N_B]
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ADD
    je .add
    cmp eax, O_SUB
    je .sub
    cmp eax, O_MUL
    je .mul
    cmp eax, O_XOR
    jbe .bits
    cmp eax, O_NEG
    je .neg
    cmp eax, O_SAR
    jbe .shift
    cmp eax, O_MOD
    jbe .div
    cmp eax, O_CMP
    je .cmp
    cmp eax, O_FCMP
    je .cmp_set
    cmp eax, O_F2I
    je .f2i
    cmp eax, O_SEL
    je .sel
    cmp eax, O_LOAD
    je .load
    cmp eax, O_INPUT
    je .input
    cmp eax, O_STREQ
    je .streq
    cmp eax, O_GCD
    je .gcd
    jmp .r

.gcd:
    call c_gcd
    jmp .store

.sqrt:
%ifdef CPU_X64
    cmp word [rbx + N_AUX], 1
    je .recip
%endif
.vec:
    IS_FLT rbx
    je .flt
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
.f2i:
    call f_to_int
    jmp .store

%ifdef CPU_X64
.recip:
    ; M = 2^62 / d dibuletin ke nol, terus dijauhin satu dari nol
    DST
    mov ecx, [rbx + N_A]
    call rm_node
    xor edx, edx
    mov ecx, 0x63 | XW
    call ins                        ; movsxd rax, d
    mov eax, 0x74C08550             ; push rax / test eax, eax / jz ..
    call o4
    mov eax, 0x58016A0D             ; .. / push 1 / pop rax
    call o4
    mov eax, 0x3EE0C148             ; shl rax, 62
    call o4
    mov eax, 0xF748D231             ; xor edx, edx / idiv ..
    call o4
    mov eax, 0x485A243C             ; .. qword [rsp] / pop rdx / sar ..
    call o4
    mov eax, 0xC1                   ; .. rdx, 63
    call o1
    mov eax, 0xFA
    call o1
    mov eax, 0x3F
    call o1
    xor ecx, ecx
    mov edx, 2
    mov r8d, 1
    call rm_bi
    mov dword [m_disp], 1
    mov edx, r12d
    mov ecx, 0x8D | XW              ; lea r, [rax + rdx * 2 + 1]
    call ins
    xor eax, eax
    mov [fl_node], eax
    mov [fl_val], eax
    cmp dword [rbx + N_LOC], LOC_STACK
    jb .r
    mov rcx, rbx
    sub rcx, [ir]
    call rm_node
    mov edx, r12d
    mov ecx, 0x89 | XW
    call ins
    jmp .r
%endif

.loadv:
    ; tetep di rumahnya: ga ada yang perlu dikerjain
    mov r12d, [rbx + N_LOC]
    cmp r12d, LOC_HOME
    je .r
    movzx edx, word [rbx + N_AUX]
    test edx, edx
    jnz .param
    DST
    mov ecx, [rbx + N_C]
    call var_va
    mov ecx, eax
    call rm_abs
    mov edx, r12d
    mov ecx, 0x8B
    call ins
    jmp .store
    ; modal yang lewat register
.param:
    dec edx
    cmp r12d, LOC_STACK
    jae .param_mem
    mov ecx, r12d
    call mov_rr
    jmp .r
.param_mem:
    mov r12d, edx
    jmp .store

; loc node nomor %1 -> %2 (konstanta: LOC_NONE)
%macro LOC 2
    mov %2, %1
    call loc_of
    mov %2, eax
%endmacro

.add:
    mov eax, esi
    add rax, [ir]
    mov ecx, edi
    add rcx, [ir]
    movzx eax, byte [rax + N_FL]
    or al, [rcx + N_FL]
    test al, FL_FUSE
    jz .add_plain
    ; basis + index * skala + angka
    mov dword [m_kind], 2
    mov dword [m_idx], LOC_NONE
    mov dword [m_disp], 0
    mov ecx, esi
    call .part
    mov ecx, edi
    call .part
    cmp dword [m_idx], LOC_NONE
    jne .lea
    ; ga ada index: basis doang
    mov dword [m_kind], 3
    jmp .lea
.add_plain:
    mov ecx, esi
    call loc_of
    mov r13d, eax
    mov ecx, edi
    call loc_of
    mov r14d, eax
    ; a di register hasil: langsung
    cmp r13d, r12d
    je .add_go
    cmp r14d, r12d
    jne .add_3
    xchg esi, edi
    jmp .add_go
.add_3:
    ; tiga register: lea
    cmp r13d, 16
    jae .add_mov
    mov eax, edi
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .add_rr
    mov ecx, r13d
    mov edx, [rax + N_LO]
    call rm_base
    jmp .lea
.add_rr:
    cmp r14d, 16
    jae .add_mov
    mov ecx, r13d
    mov edx, r14d
    xor r8d, r8d
    ; ebp / r13 jangan jadi basis (nambah satu byte)
    mov eax, ecx
    and eax, 7
    cmp eax, 5
    jne .add_b
    xchg ecx, edx
.add_b:
    call rm_bi
.lea:
    mov edx, r12d
    mov ecx, 0x8D
    call ins
    jmp .store
.add_mov:
    mov ecx, r12d
    mov edx, esi
    call mov_rn
.add_go:
    xor ecx, ecx
    mov edx, r12d
    mov r8d, edi
    call alu_rn
.flagged:
    ; tanda sama nol-nya hasil udah ada di flag
    mov rcx, rbx
    sub rcx, [ir]
    mov [fl_val], ecx
    jmp .store

; satu bagian alamat dari node ecx
.part:
    add rcx, [ir]
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_CONST
    jne .p_var
    mov eax, [rcx + N_LO]
    add [m_disp], eax
    ret
.p_var:
    test byte [rcx + N_FL], FL_FUSE
    jz .p_reg
    cmp eax, O_ADD
    je .p_add
    cmp eax, O_MUL
    je .p_mul
    ; geseran
    mov eax, [rcx + N_C]
    mov [m_sc], eax
    mov ecx, [rcx + N_A]
    add rcx, [ir]
    mov eax, [rcx + N_LOC]
    mov [m_idx], eax
    ret
.p_add:
    push rcx
    mov ecx, [rcx + N_A]
    call .part
    pop rcx
    mov ecx, [rcx + N_B]
    jmp .part
.p_mul:
    mov eax, [rcx + N_B]
    add rax, [ir]
    mov eax, [rax + N_LO]
    shr eax, 1
    cmp eax, 4
    jne .p_sc
    dec eax
.p_sc:
    mov [m_sc], eax
    mov ecx, [rcx + N_A]
    add rcx, [ir]
    mov eax, [rcx + N_LOC]
    mov [m_idx], eax
    mov [m_reg], eax
    mov dword [m_kind], 4
    ret
.p_reg:
    mov eax, [rcx + N_LOC]
    cmp dword [m_kind], 4
    je .p_idx
    mov dword [m_kind], 4
    mov [m_reg], eax
    ret
.p_idx:
    mov [m_idx], eax
    mov dword [m_sc], 0
    ret

.sub:
    mov ecx, edi
    call loc_of
    cmp eax, r12d
    jne .sub_1
    ; b udah di register hasil: -(b) + a
    mov ecx, r12d
    call neg_r
    mov edi, esi
    jmp .add_go
.sub_1:
    mov ecx, r12d
    mov edx, esi
    call mov_rn
    mov ecx, 5
    mov edx, r12d
    mov r8d, edi
    call alu_rn
    jmp .flagged

.bits:
    lea ecx, [rax - O_AND]
    lea rdx, [bit_ops]
    movzx r15d, byte [rdx + rcx]
    mov ecx, edi
    call loc_of
    cmp eax, r12d
    jne .bits_1
    xchg esi, edi
.bits_1:
    ; & 255 / & 65535 dari register: movzx
    cmp r15d, 4
    jne .bits_2
    mov eax, edi
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .bits_2
    mov r14d, [rax + N_LO]
    mov ecx, esi
    call loc_of
    cmp r14d, 0xFFFF
    je .zx16
    cmp r14d, 0xFF
    jne .bits_2
    cmp eax, LOC_STACK
    jae .zx8
    cmp eax, BYTE_REGS
    jae .bits_2
.zx8:
    mov ecx, esi
    call rm_node
    mov edx, r12d
    mov ecx, 0xB6 | X0F | XBM
    call ins
    jmp .store
.zx16:
    mov ecx, esi
    call rm_node
    mov edx, r12d
    mov ecx, 0xB7 | X0F
    call ins
    jmp .store
.bits_2:
    mov ecx, r12d
    mov edx, esi
    call mov_rn
    mov ecx, r15d
    mov edx, r12d
    mov r8d, edi
    call alu_rn
    jmp .flagged

.mul:
    mov eax, edi
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .mul_var
    mov r14d, [rax + N_LO]
    ; 3 5 9: lea r, [a + a*n]
    mov ecx, esi
    call loc_of
    cmp eax, 16
    jae .mul_imm
    mov ecx, eax
    mov edx, eax
    mov r8d, 1
    cmp r14d, 3
    je .mul_lea
    mov r8d, 2
    cmp r14d, 5
    je .mul_lea
    mov r8d, 3
    cmp r14d, 9
    jne .mul_imm
.mul_lea:
    call rm_bi
    jmp .lea
.mul_imm:
    mov ecx, esi
    call rm_node
    movsx_b eax, r14d
    cmp eax, r14d
    jne .mul_long
    mov dword [e_ilen], 1
    mov edx, r12d
    mov ecx, 0x6B
    call ins
    mov eax, r14d
    call o1
    jmp .store
.mul_long:
    mov dword [e_ilen], 4
    mov edx, r12d
    mov ecx, 0x69
    call ins
    mov eax, r14d
    call o4
    jmp .store
.mul_var:
    mov ecx, edi
    call loc_of
    cmp eax, r12d
    jne .mul_1
    xchg esi, edi
.mul_1:
    mov ecx, r12d
    mov edx, esi
    call mov_rn
    mov ecx, edi
    call rm_node
    mov edx, r12d
    mov ecx, 0xAF | X0F
    call ins
    jmp .store

.neg:
    mov ecx, r12d
    mov edx, esi
    call mov_rn
    mov ecx, r12d
    call neg_r
    jmp .flagged

.shift:
    lea rdx, [sh_ops]
    movzx r15d, byte [rdx + rax - O_SHL]
    mov r14d, [rbx + N_C]
    cmp word [rbx + N_AUX], 0
    jne .turn
    cmp r15d, 4
    jne .shift_mov
    cmp r14d, 1
    jne .shift_mov
    ; x + x
    mov ecx, esi
    call loc_of
    cmp eax, 16
    jae .shift_mov
    cmp eax, r12d
    je .shift_dbl
    mov ecx, eax
    mov edx, eax
    xor r8d, r8d
    call rm_bi
    jmp .lea
.shift_dbl:
    mov ecx, r12d
    call rm_reg
    mov edx, r12d
    mov ecx, 0x01
    call ins
    jmp .store
.shift_mov:
    mov ecx, r12d
    mov edx, esi
    call mov_rn
    mov ecx, r12d
    mov edx, r15d
    mov r8d, r14d
    call sh_ri
    jmp .flagged
.turn:
    mov ecx, r12d
    mov edx, esi
    call mov_rn
    mov ecx, r12d
    xor edx, edx                    ; rol
    mov r8d, r14d
    call sh_ri
    jmp .store

.cmp:
    ; kebalikan bool: x ^ 1
    call cmp_flip
    jz .cmp_neg
    mov ecx, r12d
    mov edx, esi
    call mov_rn
    mov ecx, r12d
    call rm_reg
    mov ecx, 6
    mov edx, 1
    call alu_mi
    jmp .store
.cmp_neg:
    ; x < 0: tinggal ambil bit tandanya
    cmp word [rbx + N_AUX], C_LT
    jne .cmp_set
    mov eax, edi
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .cmp_set
    cmp dword [rax + N_LO], 0
    jne .cmp_set
    mov eax, esi
    add rax, [ir]
    test byte [rax + N_FL], FL_FUSE
    jnz .cmp_set
    mov ecx, r12d
    mov edx, esi
    call mov_rn
    mov ecx, r12d
    mov edx, 5
    mov r8d, 31
    call sh_ri
    jmp .store
.cmp_set:
    ; hasilnya jadi angka 0 / 1. kalo registernya bukan operandnya, dikosongin duluan
    mov r13d, 0
    cmp dword [rbx + N_LOC], LOC_STACK
    jae .cmp_go
    mov ecx, esi
    call loc_of
    cmp eax, r12d
    je .cmp_go
    mov ecx, edi
    call loc_of
    cmp eax, r12d
    je .cmp_go
    ; operand yang ikut digabung (and)
    mov eax, esi
    add rax, [ir]
    test byte [rax + N_FL], FL_FUSE
    jnz .cmp_go
    mov ecx, r12d
    xor edx, edx
    call mov_ri
    mov r13d, 1
.cmp_go:
    or byte [rbx + N_FL], FL_FUSE
    mov rcx, rbx
    sub rcx, [ir]
    call c_cond
    and byte [rbx + N_FL], ~FL_FUSE & 0xFF
.setcc:
    lea rdx, [cc_tab]
    movzx r14d, byte [rdx + rax]
    mov ecx, r12d
    call rm_reg
    xor edx, edx
    lea ecx, [r14 + (0x90 | X0F | XBM)]
    call ins
    test r13d, r13d
    jnz .setcc_done
    mov ecx, r12d
    call rm_reg
    mov edx, r12d
    mov ecx, 0xB6 | X0F | XBM
    call ins
.setcc_done:
    cmp byte [rbx + N_OP], O_SEL
    je .sel_scale
    jmp .store

.sel:
    ; esi = kondisi, edi = kalo benar, r15d = kalo salah
    mov r15d, [rbx + N_C]
    mov eax, edi
    add rax, [ir]
    movzx r13d, byte [rax + N_OP]
    mov eax, r15d
    add rax, [ir]
    movzx r14d, byte [rax + N_OP]
    mov dword [L(0)], 0
    cmp r13d, O_CONST
    jne .sel_c
    cmp r14d, O_CONST
    je .sel_const
    ; konstantanya dipindah ke lengan salah
    xchg edi, r15d
    mov dword [L(0)], 1
    jmp .sel_early
.sel_c:
    cmp r14d, O_CONST
    jne .sel_vars
.sel_early:
    ; r15d konstanta
    mov eax, r15d
    add rax, [ir]
    mov r14d, [rax + N_LO]
    test r14d, r14d
    jnz .sel_e_cmp
    cmp dword [rbx + N_LOC], LOC_STACK
    jae .sel_e_cmp
    cmp [fl_node], esi
    je .sel_e_cmp
    mov ecx, esi
    call c_signed
    je .sel_e_cmp
    mov ecx, r12d
    xor edx, edx
    call mov_ri
    mov ecx, esi
    call c_cond
    jmp .sel_mov
.sel_e_cmp:
    mov ecx, esi
    call c_cond
    push rax
    push rax
    mov dword [e_keep], 1
    mov ecx, r12d
    mov edx, r14d
    call mov_ri
    mov dword [e_keep], 0
    pop rax
    pop rax
.sel_mov:
    xor eax, [L(0)]
    lea rdx, [cc_tab]
    movzx r14d, byte [rdx + rax]
    mov ecx, edi
    call rm_node
    mov edx, r12d
    lea ecx, [r14 + (0x40 | X0F)]
    call ins
    jmp .store
.sel_vars:
    mov ecx, esi
    call c_cond
    mov r13d, eax
    mov ecx, edi
    call loc_of
    cmp eax, r12d
    jne .sel_v1
    ; lengan benar udah di register hasil
    xchg edi, r15d
    mov dword [L(0)], 1
.sel_v1:
    mov ecx, r12d
    mov edx, r15d
    call mov_rn
    mov eax, r13d
    jmp .sel_mov
.sel_const:
    ; dua-duanya konstanta: 0/1 dikali selisihnya
    mov ecx, esi
    call c_cond
    xor r13d, r13d
    jmp .setcc
.sel_scale:
    mov eax, edi
    add rax, [ir]
    mov r14d, [rax + N_LO]
    mov eax, r15d
    add rax, [ir]
    mov r15d, [rax + N_LO]
    sub r14d, r15d
    cmp r14d, 1
    je .sel_off
    ; -(0/1) & selisih
    mov ecx, r12d
    call neg_r
    cmp r14d, -1
    je .sel_off
    mov ecx, r12d
    call rm_reg
    mov edx, r14d
    mov ecx, 4
    call alu_mi
.sel_off:
    test r15d, r15d
    jz .store
    mov ecx, r12d
    call rm_reg
    mov edx, r15d
    xor ecx, ecx
    call alu_mi
    jmp .store

.load:
    mov ecx, [rbx + N_C]
    call el_size
    mov r14d, eax
    mov rcx, rbx
    call rm_elem
    mov edx, r12d
    mov ecx, 0x8B
    cmp r14d, 4
    je .load_go
    ; elemen sempit yang bisa negatif dibaca pakai movsx
    mov eax, [rbx + N_C]
    mov rcx, [av_range]
    mov eax, [rcx + rax * 8]
    mov ecx, 0xB6 | X0F
    shr eax, 31
    lea ecx, [ecx + eax * 8]
    cmp r14d, 1
    je .load_go
    inc ecx
.load_go:
    call ins
    jmp .store

.input:
%ifdef PAR
    cmp byte [rbx + N_AUX], IN_PAR
    jne .no_par
    call par_emit
    jmp .from_eax
.no_par:
%endif
    cmp byte [rbx + N_AUX], 2
    je .fn
    cmp byte [rbx + N_AUX], 3
    je .rand
    cmp byte [rbx + N_AUX], IN_PART
    je .in_part
    cmp byte [rbx + N_AUX], IN_PACK
    je .in_part
    cmp byte [rbx + N_AUX], IN_PART_J
    je .in_part_j
    mov ecx, 2
    mov edx, [rbx + N_D]
    call mov_ri
    cmp byte [rbx + N_AUX], 4
    je .in_flt
    RT p_input_int
.from_eax:
    IS_FLT rbx
    je .from_xmm
    mov ecx, r12d
    xor edx, edx
    call mov_rr
    jmp .store
.in_flt:
    RT p_input_flt
.from_xmm:
    mov edx, VEC0
    call f_set
    jmp .r

.rand:
    ; batasnya boleh ketuker, jadi yang udah pas di ecx / edx dibiarin
    mov ecx, edi
    call loc_of
    cmp eax, 1
    je .rand_swap
    mov ecx, esi
    call loc_of
    cmp eax, 2
    jne .rand_go
.rand_swap:
    xchg esi, edi
.rand_go:
    mov ecx, 1
    mov edx, esi
    call mov_rn
    mov ecx, 2
    mov edx, edi
    call mov_rn
    lea rcx, [p_random]
.light:
    call c_light
    jmp .from_eax

.in_part:
    call c_part
    jmp .from_eax
.in_part_j:
    mov ecx, r12d
    mov edx, 2
    call mov_rr
    jmp .store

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
    jmp .from_eax
.fn_own:
    mov eax, [fu_live]
    call c_pushes
    mov ecx, [fu_top]
    call c_jmp
    call new_label
    mov [fu_back], eax
    mov ecx, eax
    call put_label
    mov eax, [fu_live]
    call c_pops
    jmp .from_eax

.streq:
    cmp byte [rbx + N_AUX], 3
    jne .streq_go
    call c_find
    jmp .r
.streq_go:
    movzx eax, word [rbx + N_AUX]
    test eax, eax
    jnz .streq_one
    call two_addr
    RT p_str_eq
    jmp .from_eax
.chr:
    cmp al, SQ_CHARF
    je .chr_fast
    mov ecx, esi
    mov edx, [rbx + N_C]
    mov r8d, 1
    call str_addr
    mov ecx, 2
    mov edx, edi
    call mov_rn
    xor ecx, ecx
    mov edx, [rbx + N_D]
    call mov_ri
    lea rcx, [p_chr]
    jmp .light
.chr_fast:
    ; di bawah a: hurufnya satu byte semua, tinggal diambil. nomornya di register r14d, dikurangin r15d
    mov ecx, edi
    call loc_of
    mov r14d, eax
    xor r15d, r15d
    cmp eax, LOC_NONE
    je .chr_const
    cmp eax, LOC_STACK
    jb .chr_reg
    mov r14d, 2
    mov ecx, 2
    mov edx, edi
    call mov_rn
.chr_reg:
    ; ecx dipake buat alamatnya
    cmp r14d, 1
    je .chr_edx
    ND rcx, edi
    cmp dword [rcx + N_LO], 1
    jge .chr_cmp
.chr_edx:
    mov ecx, r14d
    mov edx, -1
    call rm_base
    mov edx, 2
    mov ecx, 0x8D
    call ins
    mov r14d, 2
    inc r15d
    jmp .chr_cmp
.chr_const:
    mov edx, [rcx + N_LO]
    dec edx
    mov ecx, 2
    call mov_ri
    mov r14d, 2
    inc r15d
.chr_cmp:
    mov ecx, esi
    call rm_node
    mov edx, r14d
    mov ecx, 0x3B
    call ins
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
    mov ecx, r14d
    call rm_base
    jmp .chr_load
.chr_text:
    mov ecx, [rbx + N_C]
    call str_va
    mov ecx, eax
    call rm_abs
    mov edx, 1
    mov ecx, 0x8B | XW
    call ins
    mov ecx, 1
    mov edx, r14d
    xor r8d, r8d
    call rm_bi
    test r15d, r15d
    jnz .chr_load
    mov dword [m_disp], -1
.chr_load:
    movzx eax, byte [rbx + N_AUX + 1]
    test eax, eax
    jnz .chr_num
    mov edx, r12d
    mov ecx, 0xB6 | X0F
    call ins
.chr_done:
    mov ecx, r13d
    call put_label
    jmp .store
    ; beberapa byte: b itu yang terakhir. di belakang teks selalu ada yang boleh dibaca
.chr_num:
    mov r14d, eax
    and eax, NB_N
    dec eax
    sub [m_disp], eax
    mov ecx, 0x8B
    cmp r14d, NB_REV | 2
    jne .num_ins
    mov ecx, 0xB7 | X0F
.num_ins:
    mov edx, r12d
    call ins
    mov ecx, r12d
    mov edx, r14d
    call c_turn
    cmp r14d, NB_REV | 3
    jne .chr_done
    mov ecx, r12d
    mov edx, 4
    mov r8d, 8
    call sh_ri
    mov ecx, r12d
    mov edx, 5
    mov r8d, 8
    call sh_ri
    jmp .chr_done
.streq_one:
    movzx eax, word [rbx + N_AUX]
    cmp al, SQ_FIND
    je .find
    cmp al, SQ_AT
    je .at
    cmp eax, SQ_CHAR
    je .chr
    cmp al, SQ_CHARF
    je .chr
    mov ecx, esi
    mov edx, [rbx + N_C]
    mov r8d, 1
    call str_addr
    movzx eax, word [rbx + N_AUX]
    lea rcx, [p_str_one]
    cmp eax, SQ_ONE
    je .one
    cmp eax, SQ_FLAT
    je .flat
    cmp eax, SQ_BLEN
    je .blen
    lea rcx, [p_str_len]
    cmp eax, SQ_LEN
    je .streq_rt
    lea rcx, [p_str_int]
    cmp eax, SQ_INT
    je .streq_rt
    lea rcx, [p_str_flt]
    cmp eax, SQ_FLT
    je .streq_rt
    cmp eax, 1
    jne .streq_null
    mov ecx, 2
    mov edx, [rbx + N_D]
    add edx, [pool_va]
    call mov_ri
    xor ecx, ecx
    mov edx, [rbx + N_HI]
    call mov_ri
    RT p_str_lit
    jmp .from_eax
.blen:
    mov ecx, 1
    mov edx, TX_LEN
    call rm_base
    xor edx, edx
    mov ecx, 0x8B
    call ins
    jmp .from_eax
.flat:
    mov ecx, [rbx + N_D]
    call var_va
    mov ecx, 2
    mov edx, eax
    call mov_ri
    lea rcx, [p_str_flat]
.streq_rt:
    call c_extra
    jmp .from_eax
.one:
    cmp dword [g_extra], 0
    jne .streq_rt
    lea rcx, [p_cut_one]
    call c_cutrt
    jmp .from_eax
.find:
    movzx r14d, byte [rbx + N_AUX + 1]
    mov ecx, STATE_VA + S_COUNT
    call rm_abs
    mov edx, r14d
    shl edx, 24
    mov r15d, [rbx + N_D]
    test r14d, SF_LIT
    jz .find_word
    add r15, [ir]
    or edx, [r15 + 4]
    mov r15d, [r15]
    add r15d, [pool_va]
    call mov_mi
    jmp .find_args
.find_word:
    call mov_mi
    mov ecx, r15d
    call str_va
    mov r15d, eax
.find_args:
    mov ecx, 2
    mov edx, r15d
    call mov_ri
    xor ecx, ecx
    mov edx, esi
    call mov_rn
    mov ecx, [rbx + N_C]
    call str_va
    mov ecx, 1
    mov edx, eax
    call mov_ri
    lea rcx, [p_find]
    call c_cutrt
    jmp .from_eax
.at:
    cmp dword [v_avx], 0
    je .at_x
    call v_done
.at_x:
    mov dword [fl_node], 0
    mov dword [fl_val], 0
    movzx r14d, byte [rbx + N_AUX + 1]
    mov r15d, [rbx + N_D]
    add r15, [ir]
    xor ecx, ecx
    mov edx, esi
    call mov_rn
    cmp r14d, AT_NEAR
    je .at_call
    call new_label
    mov [at_no], eax
    cmp r14d, AT_HOME
    jne .at_here
    ; satu huruf satu byte?
    mov ecx, 1
    mov edx, edi
    call mov_rn
    call new_label
    mov [at_go], eax
    mov eax, 0x85
    call o1
    mov eax, 0xC9                   ; test ecx, ecx
    call o1
    mov ecx, [at_go]
    mov eax, C_NE
    call c_jcc
    call .at_rt
    mov eax, 0x83
    call o1
    mov eax, 0xF8
    call o1
    mov eax, 1                      ; cmp eax, 1
    call o1
    mov ecx, [at_no]
    call c_jmp
    mov ecx, [at_go]
    call put_label
.at_here:
    mov eax, 0xFF
    call o1
    mov eax, 0xC8                   ; dec eax
    call o1
    mov ecx, [rbx + N_C]
    call str_va
    lea ecx, [rax + TX_LEN]
    call rm_abs
    mov edx, 2
    mov ecx, 0x8B
    call ins
    mov eax, 0x83
    call o1
    mov eax, 0xEA                   ; sub edx, panjangnya
    call o1
    mov eax, [r15 + 4]
    call o1
    mov ecx, [at_no]
    mov eax, C_ULT
    call c_jcc
    mov eax, 0x39
    call o1
    mov eax, 0xD0                   ; cmp eax, edx
    call o1
    mov ecx, [at_no]
    mov eax, C_UGT
    call c_jcc
    mov ecx, [rbx + N_C]
    call str_va
    mov ecx, eax
    call rm_abs
    mov edx, 1
    mov ecx, 0x8B | XW
    call ins
    ; isinya di [rcx + rax]
    mov r14d, [r15 + 4]
    mov r15d, [r15]
    cmp r14d, 4
    ja .at_long
    add r15, [g_pool]
    mov r15d, [r15]
    cmp r14d, 2
    jb .at_1
    je .at_2
    cmp r14d, 4
    je .at_4
    mov eax, 0xC1010C8B             ; mov ecx, [rcx + rax] / shl ecx, 8
    call o4
    mov eax, 0xE1
    call o1
    mov eax, 8
    call o1
    mov eax, 0x81
    call o1
    mov eax, 0xF9                   ; cmp ecx, isinya << 8
    call o1
    mov eax, r15d
    shl eax, 8
    call o4
    jmp .at_done
.at_1:
    mov eax, 0x80
    call o1
    mov eax, 0x3C
    call o1
    mov eax, 0x01                   ; cmp byte [rcx + rax], isinya
    call o1
    mov eax, r15d
    call o1
    jmp .at_done
.at_2:
    mov eax, 0x013C8166             ; cmp word [rcx + rax], isinya
    call o4
    mov eax, r15d
    call o1
    mov eax, r15d
    shr eax, 8
    call o1
    jmp .at_done
.at_4:
    mov eax, 0x81
    call o1
    mov eax, 0x3C
    call o1
    mov eax, 0x01                   ; cmp dword [rcx + rax], isinya
    call o1
    mov eax, r15d
    call o4
    jmp .at_done
.at_long:
    mov eax, 0x0104100F             ; movups xmm0, [rcx + rax]
    call o4
    add r15d, [pool_va]
    mov ecx, r15d
    call rm_abs
    mov edx, 1
    mov ecx, 0x10 | X0F             ; movups xmm1, katanya
    call ins
    mov eax, 0xC1740F66             ; pcmpeqb xmm0, xmm1
    call o4
    mov eax, 0xC8D70F66             ; pmovmskb ecx, xmm0
    call o4
    mov eax, 0xC1
    call o1
    mov eax, 0xE1                   ; shl ecx, 32 - panjangnya
    call o1
    mov eax, 32
    sub eax, r14d
    call o1
    mov eax, 0x81
    call o1
    mov eax, 0xF9                   ; cmp ecx, nyala semua
    call o1
    mov ecx, 32
    sub ecx, r14d
    mov eax, -1
    shl eax, cl
    call o4
.at_done:
    ; yang lompat ke sini dari cek panjang: ga mungkin sama
    mov ecx, [at_no]
    call put_label
    mov eax, 0x0FC0940F             ; sete al / movzx eax, al
    call o4
    mov eax, 0xB6
    call o1
    mov eax, 0xC0
    call o1
    jmp .from_eax
.at_call:
    call .at_rt
    jmp .from_eax
.at_rt:
    mov ecx, STATE_VA + S_COUNT
    call rm_abs
    mov edx, [r15 + 4]
    call mov_mi
    mov ecx, 2
    mov edx, [r15]
    add edx, [pool_va]
    call mov_ri
    mov ecx, [rbx + N_C]
    call str_va
    mov ecx, 1
    mov edx, eax
    call mov_ri
    lea rcx, [p_at]
    jmp c_cutrt
.streq_null:
    xor ecx, ecx
    xor edx, edx
    call mov_ri
    mov ecx, 1
    xor edx, edx
    call rm_base
    mov dword [e_ilen], 1
    mov edx, 7
    mov ecx, 0x83 | XW
    call ins
    xor eax, eax
    call o1
    xor ecx, ecx
    call rm_reg
    xor edx, edx
    mov ecx, 0x94 | X0F | XBM
    call ins
    jmp .from_eax

.div:
%ifdef CPU_X64
    call mul_div
    jz .div_old
    call c_muldiv
    jmp .store
.div_old:
%endif
    call c_div
    jmp .store

.store:
    ; hasil yang ga kebagian register ditaruh di stack
    cmp dword [rbx + N_LOC], LOC_STACK
    jb .r
    mov rcx, rbx
    sub rcx, [ir]
    call rm_node
    mov edx, r12d
    mov ecx, 0x89
    call ins
.r:
    ENDF
RODATA
bit_ops db 4, 1, 6
sh_ops  db 4, 5, 7
CODE_AFTER_RODATA

; ecx = node -> eax = tempatnya (konstanta: LOC_NONE)
loc_of:
    add rcx, [ir]
    mov eax, LOC_NONE
    cmp byte [rcx + N_OP], O_CONST
    je .r
    mov eax, [rcx + N_LOC]
.r:
    ret

; r/m = elemen array buat node rcx (a = index, c = variabel, d = tambahan). index di stack dimuat ke scratch
rm_elem:
    push rbx
    push rsi
    push rdi
    mov rbx, rcx
    mov ecx, [rbx + N_C]
    call win_text
    jnz .window
    mov ecx, [rbx + N_C]
    call el_size
    call bit_size
    mov esi, eax
    mov ecx, [rbx + N_C]
    call var_va
    mov edx, [rbx + N_D]
    mov ecx, [rbx + N_A]
    test ecx, ecx
    jz .fixed
    mov edi, ecx
    add rdi, [ir]
    cmp byte [rdi + N_OP], O_CONST
    jne .var
    add edx, [rdi + N_LO]
.fixed:
    dec edx
    mov ecx, esi
    shl edx, cl
    lea ecx, [rax + rdx]
    call rm_abs
    jmp .r
.var:
    dec edx
    mov ecx, esi
    shl edx, cl
    lea r8d, [rax + rdx]
    mov ecx, [rdi + N_LOC]
    cmp ecx, LOC_STACK
    jb .go
    push r8
    mov edx, [rbx + N_A]
    mov ecx, SCRATCH
    call mov_rn
    pop r8
    mov ecx, SCRATCH
.go:
    mov edx, esi
    ; index-nya masih harus dikali dua?
    cmp byte [rbx + N_OP], O_LOAD
    jne .scale
    test word [rbx + N_AUX], LD_TWICE
    jz .scale
    inc edx
.scale:
    test edx, edx
    jnz .scaled
    ; skala 1 sama aja kayak basis, sebyte lebih pendek
    mov edx, r8d
    call rm_base
    jmp .r
.scaled:
    call rm_idx
.r:
    pop rdi
    pop rsi
    pop rbx
    ret
    ; jendela teks: alamat isinya diambil dulu ke scratch (cpu_info udah tau)
.window:
    mov esi, eax
    mov edi, [rbx + N_D]
    dec edi
    mov ecx, [rbx + N_A]
    test ecx, ecx
    jz .w_fixed
    ND rax, ecx
    cmp byte [rax + N_OP], O_CONST
    jne .w_var
    add edi, [rax + N_LO]
.w_fixed:
    call .w_slot
    mov ecx, 0x8B | XW
.w_done:
    mov edx, SCRATCH
    call ins
    mov ecx, SCRATCH
    mov edx, edi
    call rm_base
    jmp .r
.w_var:
    mov eax, [rax + N_LOC]
    cmp eax, LOC_STACK
    jb .w_reg
    mov edx, ecx
    mov ecx, SCRATCH
    call mov_rn
    xor eax, eax
    mov [fl_node], eax
    mov [fl_val], eax
    call .w_slot
    mov ecx, 0x03 | XW              ; add rax, [teks]
    jmp .w_done
.w_reg:
    push rax
    call .w_slot
    mov edx, SCRATCH
    mov ecx, 0x8B | XW
    call ins
    pop rdx
    mov ecx, SCRATCH
    xor r8d, r8d
    call rm_bi
    mov [m_disp], edi
    jmp .r
.w_slot:
    mov ecx, esi
    call var_va
    mov ecx, eax
    jmp rm_abs

; eax = 1 2 4 8 -> eax = log2
bit_size:
    shr eax, 1
    cmp eax, 4
    jne .r
    dec eax
.r:
    ret

; alamat teks ke register: ecx = node index (0 = variabel biasa), edx = variabel, r8d = register
str_addr:
    push rbx
    push rsi
    push rdi
    mov ebx, ecx
    mov esi, r8d
    mov ecx, edx
    call str_va
    mov edi, eax
    test ebx, ebx
    jz .fixed
    mov eax, ebx
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .var
    mov eax, [rax + N_LO]
    dec eax
    shl eax, 4
    add edi, eax
.fixed:
    mov ecx, esi
    mov edx, edi
    jmp .imm
.var:
    mov ecx, esi
    mov edx, ebx
    call mov_rn
    mov ecx, esi
    mov edx, 4
    mov r8d, 4
    call sh_ri
    mov ecx, esi
    call rm_reg
    lea edx, [rdi - 16]
    xor ecx, ecx
    pop rdi
    pop rsi
    pop rbx
    jmp alu_mi
.imm:
    pop rdi
    pop rsi
    pop rbx
    jmp mov_ri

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

; node rbx: alamat teks (a, c) ke ecx, (b, d) ke edx
two_addr:
    push rsi
    push rdi
    mov esi, [rbx + N_A]
    mov edi, [rbx + N_B]
    mov ecx, edi
    test ecx, ecx
    jz .a_first
    call loc_of
    cmp eax, 1
    jne .a_first
    ; b ada di ecx
    mov ecx, esi
    test ecx, ecx
    jz .b_first
    call loc_of
    cmp eax, 2
    jne .b_first
    ; ketuker: xchg ecx, edx terus geser masing-masing
    mov ecx, 1
    call rm_reg
    mov edx, 2
    mov ecx, 0x87
    call ins
    mov ecx, [rbx + N_C]
    mov edx, 1
    call .scale
    mov ecx, [rbx + N_D]
    mov edx, 2
    call .scale
    jmp .r
.b_first:
    call .b
    call .a
    jmp .r
.a_first:
    call .a
    call .b
.r:
    pop rdi
    pop rsi
    ret
.a:
    mov ecx, esi
    mov edx, [rbx + N_C]
    mov r8d, 1
    jmp str_addr
.b:
    mov ecx, edi
    mov edx, [rbx + N_D]
    mov r8d, 2
    jmp str_addr
; register edx = index -> alamat elemen variabel ecx
.scale:
    push rsi
    push rdi
    mov edi, edx
    call str_va
    mov esi, eax
    mov ecx, edi
    mov edx, 4
    mov r8d, 4
    call sh_ri
    mov ecx, edi
    call rm_reg
    lea edx, [rsi - 16]
    pop rdi
    pop rsi
    xor ecx, ecx
    jmp alu_mi

; ---- bagi

; bagi / sisa bagi node rbx, hasil ke register r12d (yang manggil yang nyimpen)
FUNC c_div, 16
    mov esi, [rbx + N_A]
    mov r14d, [rbx + N_B]
    mov eax, r14d
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    je .const
%ifdef CPU_X64
    cmp byte [rax + N_OP], O_SQRT
    je .recip
%endif
    test byte [rbx + N_FL], FL_M1
    jz .plain
    ; -2147483648 / -1 bikin cpu ngambek
    call new_label
    mov [L(0)], eax
    call new_label
    mov [L(4)], eax
    mov ecx, r14d
    call rm_node
    mov edx, -1
    mov ecx, 7
    call alu_mi
    xor ecx, ecx
    mov dword [e_keep], 1
    mov edx, esi
    call mov_rn
    mov dword [e_keep], 0
    mov ecx, [L(0)]
    mov eax, C_EQ
    call c_jcc
    call .idiv
    mov ecx, [L(4)]
    call c_jmp
    mov ecx, [L(0)]
    call put_label
    xor ecx, ecx
    call neg_r
    mov ecx, 2
    xor edx, edx
    call mov_ri
    mov ecx, [L(4)]
    call put_label
    jmp .out
.plain:
    xor ecx, ecx
    mov edx, esi
    call mov_rn
    call .idiv
.out:
    ; hasil bagi di eax, sisanya di edx
    xor edx, edx
    cmp byte [rbx + N_OP], O_DIV
    je .put
    mov edx, 2
.put:
    mov ecx, r12d
    call mov_rr
    jmp .r
%ifdef CPU_X64
.recip:
    ; atas(4x * M), tambah satu kalo minus
    test byte [rbx + N_FL], FL_UNS
    jnz .rc_pos
    mov eax, esi
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    je .rc_pos                      ; yang konstan diurus mov_ri, nanti dilebarin
    mov ecx, esi
    call rm_node
    xor edx, edx
    mov ecx, 0x63 | XW
    call ins
    jmp .rc_mul
.rc_pos:
    xor ecx, ecx
    mov edx, esi
    call mov_rn
    test byte [rbx + N_FL], FL_UNS
    jnz .rc_mul
    mov eax, 0x48                   ; cdqe
    call o1
    mov eax, 0x98
    call o1
.rc_mul:
    mov eax, 0x02E0C148             ; shl rax, 2
    call o4
    mov ecx, r14d
    call rm_node
    mov edx, 5
    mov ecx, 0xF7 | XW
    call ins
    test byte [rbx + N_FL], FL_UNS
    jnz .rc_out
    mov eax, 0x48D08948             ; mov rax, rdx
    call o4
    mov eax, 0x013FE8C1             ; shr rax, 63
    call o4
    mov eax, 0xC2                   ; add edx, eax
    call o1
.rc_out:
    mov edx, 2
    jmp .put
%endif
.idiv:
    test byte [rbx + N_FL], FL_UNS
    jz .signed
    mov ecx, 2
    xor edx, edx
    call mov_ri
    mov ecx, r14d
    call rm_node
    mov edx, 6
    jmp un_m
.signed:
    mov eax, 0x99
    call o1
    mov ecx, r14d
    call rm_node
    mov edx, 7
    jmp un_m

.const:
    mov edi, [rax + N_LO]
    ; pangkat dua
    test edi, edi
    jle .magic
    lea eax, [rdi - 1]
    test eax, edi
    jnz .magic
    mov ecx, edi
    call bit_no
    mov r13d, eax
    xor ecx, ecx
    mov edx, esi
    call mov_rn
    mov eax, 0x99
    call o1
    cmp byte [rbx + N_OP], O_DIV
    jne .mod2
    mov ecx, 2
    call rm_reg
    lea edx, [rdi - 1]
    mov ecx, 4
    call alu_mi
    call .add_eax_edx
    xor ecx, ecx
    mov edx, 7
    mov r8d, r13d
    call sh_ri
    xor edx, edx
    jmp .put
.mod2:
    mov ecx, 2
    mov edx, 5
    mov r8d, 32
    sub r8d, r13d
    call sh_ri
    call .add_eax_edx
    xor ecx, ecx
    call rm_reg
    lea edx, [rdi - 1]
    mov ecx, 4
    call alu_mi
    xor ecx, ecx
    call rm_reg
    mov edx, 2
    mov ecx, 0x29
    call ins
    xor edx, edx
    jmp .put
.add_eax_edx:
    xor ecx, ecx
    call rm_reg
    mov edx, 2
    mov ecx, 0x01
    jmp ins

.magic:
    call magic
    mov r13d, eax
    mov r15d, edx
    xor ecx, ecx
    mov edx, r13d
    call mov_ri
    mov ecx, esi
    call rm_node
    test byte [rbx + N_FL], FL_UNS
    jz .m_signed
    mov edx, 4
    call un_m
    test r15d, r15d
    jz .q_edx
    mov ecx, 2
    mov edx, 5
    mov r8d, r15d
    call sh_ri
.q_edx:
    mov edx, 2
    cmp byte [rbx + N_OP], O_DIV
    je .put
    mov ecx, 2
    call rm_reg
    jmp .rem
.m_signed:
    mov edx, 5
    call un_m
    mov r8d, esi
    xor ecx, ecx
    mov eax, r13d
    xor eax, edi
    jns .m_shift
    test edi, edi
    jns .m_fix
    mov ecx, 5
.m_fix:
    mov edx, 2
    call alu_rn
.m_shift:
    ; eax = bit tanda hasilnya
    xor ecx, ecx
    mov edx, 2
    call mov_rr
    test r15d, r15d
    jz .m_sign
    mov ecx, 2
    mov edx, 7
    mov r8d, r15d
    call sh_ri
.m_sign:
    xor ecx, ecx
    mov edx, 5
    mov r8d, 31
    call sh_ri
    call .add_eax_edx
    xor edx, edx
    cmp byte [rbx + N_OP], O_DIV
    je .put
    xor ecx, ecx
    call rm_reg
.rem:
    ; hasil baginya di r/m. a - q * d
    movsx_b eax, edi
    cmp eax, edi
    jne .rem_long
    mov dword [e_ilen], 1
    xor edx, edx
    mov ecx, 0x6B
    call ins
    mov eax, edi
    call o1
    jmp .rem_sub
.rem_long:
    mov dword [e_ilen], 4
    xor edx, edx
    mov ecx, 0x69
    call ins
    mov eax, edi
    call o4
.rem_sub:
    test r12d, r12d
    jnz .rem_mov
    xor ecx, ecx
    call neg_r
    xor ecx, ecx
    xor edx, edx
    mov r8d, esi
    call alu_rn
    jmp .r
.rem_mov:
    mov ecx, r12d
    mov edx, esi
    call mov_rn
    mov ecx, r12d
    call rm_reg
    xor edx, edx
    mov ecx, 0x29
    call ins
.r:
    ENDF

; ---- fpb

; eax, edx -> edx, ecx rusak. dua-duanya >= 0: yang gede dikurangin yang kecil, faktor duanya dibuang, sampai
; sama. kalo beda gedenya jauh (atau ada yang nol) dibagi dulu. %1 = 1: bisa minus, yang minus dibagi terus
%macro GCD_CODE 1
%%go:
%if %1
    mov ecx, eax
    or ecx, edx
    js %%div
%endif
    mov ecx, eax
    shr ecx, 7
    cmp ecx, edx
    jae %%div
    mov ecx, edx
    shr ecx, 7
    cmp ecx, eax
    jae %%swap
    mov ecx, eax
    or ecx, edx
    tzcnt ecx, ecx                  ; cpu lama bacanya bsf: sama aja, ga pernah nol yang kepake
    db 0x51                         ; push rcx. lapisan x86 nambahin kode, jadi angka langsung
    tzcnt ecx, edx
    shr edx, cl
    mov ecx, eax
%%l:
%rep 2                              ; dobel: tebakan lompatannya lebih jitu
    tzcnt ecx, ecx
    shr eax, cl
    mov ecx, eax
    sub ecx, edx
    je %%same
    cmovb edx, eax
    mov eax, ecx
    neg eax
    cmovs eax, ecx
%endrep
    jmp %%l
%%same:
    db 0x59                         ; pop rcx
    shl edx, cl
    jmp %%r
%%swap:
    db 0x92                         ; xchg eax, edx
%%div:
    test edx, edx
    jz %%a
%if %1
    cmp edx, -1                     ; -2147483648 / -1 bikin cpu ngambek
    je %%r
%endif
    mov ecx, edx
%if %1
    cdq
    idiv ecx
%else
    xor edx, edx
    div ecx
%endif
    mov eax, ecx
    jmp %%go
%%a:
    mov edx, eax
%%r:
%endmacro
RODATA
gcd_pos:
    GCD_CODE 0
gcd_any:
    GCD_CODE 1
gcd_end:
CODE_AFTER_RODATA

; node O_GCD rbx, hasil ke register r12d
FUNC c_gcd
    ; b yang di eax diselametin duluan
    mov ecx, [rbx + N_B]
    call loc_of
    mov edi, [rbx + N_A]
    cmp word [rbx + N_AUX], 0
    jne .shift
    test eax, eax
    jnz .load
    mov ecx, edi
    call loc_of
    cmp eax, 2
    jne .b_first
    mov eax, 0x92                   ; xchg eax, edx
    call o1
    jmp .go
.b_first:
    mov ecx, 2
    xor edx, edx
    call mov_rr
    xor ecx, ecx
    mov edx, edi
    call mov_rn
    jmp .go
.load:
    xor ecx, ecx
    mov edx, edi
    call mov_rn
    mov ecx, 2
    mov edx, [rbx + N_B]
    call mov_rn
.go:
    lea rdx, [gcd_pos]
    mov edi, gcd_any - gcd_pos
    test byte [rbx + N_FL], FL_UNS
    jnz .copy
    lea rdx, [gcd_any]
    mov edi, gcd_end - gcd_any
.copy:
    mov rcx, [o_ptr]
    mov r8d, edi
    call mem_copy
    add [o_ptr], rdi
    xor eax, eax
    mov [fl_node], eax
    mov [fl_val], eax
    mov ecx, r12d
    mov edx, 2
    call mov_rr
    ENDF
    ; geser: a di eax, banyaknya di cl
.shift:
    test eax, eax
    jnz .s_load
    mov ecx, edi
    call loc_of
    cmp eax, 1
    jne .s_b
    mov eax, 0x91                   ; xchg eax, ecx
    call o1
    jmp .s_go
.s_b:
    mov ecx, 1
    xor edx, edx
    call mov_rr
    xor ecx, ecx
    mov edx, edi
    call mov_rn
    jmp .s_go
.s_load:
    xor ecx, ecx
    mov edx, edi
    call mov_rn
    mov ecx, 1
    mov edx, [rbx + N_B]
    call mov_rn
.s_go:
    cmp word [rbx + N_AUX], SH_DIV
    jae .s_div
    mov eax, 0xD3
    call o1
    mov eax, 0xE0                   ; shl eax, cl
    cmp word [rbx + N_AUX], SH_L
    je .s_op
    mov eax, 0xE8                   ; shr eax, cl
    cmp word [rbx + N_AUX], SH_U
    je .s_op
    mov eax, 0xF8                   ; sar eax, cl
.s_op:
    call o1
    xor edi, edi
.s_out:
    xor eax, eax
    mov [fl_node], eax
    mov [fl_val], eax
    mov ecx, r12d
    mov edx, edi
    call mov_rr
    ENDF
    ; bagi tanpa tanda: a di eax, pembaginya di ecx
.s_div:
    mov eax, 0xF1F7D231             ; xor edx, edx / div ecx
    call o4
    xor edi, edi
    cmp word [rbx + N_AUX], SH_DIV
    je .s_out
    mov edi, 2
    jmp .s_out

; ---- efek

FUNC c_effect, 16
    call tc_forget
    jz .known
    mov ecx, STATE_VA + S_TC
    call rm_abs
    xor edx, edx
    mov ecx, 0xC7 | XW
    call mov_mi.op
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
    mov ecx, VEC0
    mov edx, esi
    call f_get
    jmp .ret_go
.ret_int:
    xor ecx, ecx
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
    call loc_of
    mov r12d, eax
    cmp eax, LOC_NONE
    je .sv_const
    cmp eax, LOC_STACK
    jb .sv_go
    mov ecx, SCRATCH
    mov edx, esi
    call mov_rn
    mov r12d, SCRATCH
.sv_go:
    call .home
    mov edx, r12d
    mov ecx, 0x89
    call ins
    jmp .r
.sv_const:
    call .home
    jmp .imm
.home:
    mov ecx, [rbx + N_C]
    call var_va
    mov ecx, eax
    jmp rm_abs
; r/m = konstanta node esi
.imm:
    mov eax, esi
    add rax, [ir]
    mov edx, [rax + N_LO]
    call mov_mi
    jmp .r

.store:
    test byte [rbx + N_FL], FL_VEC
    jz .st_one
    call v_store
    jmp .r
.st_one:
    mov ecx, [rbx + N_C]
    call el_size
    mov r14d, eax
    cmp eax, 8
    jne .st_int
    call f_store
    jmp .r
.st_int:
    mov ecx, edi
    call loc_of
    mov r12d, eax
    cmp eax, LOC_NONE
    jne .st_var
    mov rcx, rbx
    call rm_elem
    mov esi, edi
    movzx ecx, word [rbx + N_AUX]
    test ecx, ecx
    jnz .st_add
    cmp r14d, 4
    je .imm
    mov eax, edi
    add rax, [ir]
    mov esi, [rax + N_LO]
    cmp r14d, 1
    jne .st_w
    mov dword [e_ilen], 1
    xor edx, edx
    mov ecx, 0xC6
    call ins
    mov eax, esi
    call o1
    jmp .r
.st_w:
    mov dword [e_ilen], 2
    xor edx, edx
    mov ecx, 0xC7 | X66
    call ins
    mov eax, esi
    call o1
    mov eax, esi
    shr eax, 8
    call o1
    jmp .r
.st_add:
    ; isinya ditambah / dikurangin angka
    mov eax, edi
    add rax, [ir]
    mov edx, [rax + N_LO]
    dec ecx
    lea ecx, [ecx + ecx * 4]
    call alu_mi
    jmp .r
.st_var:
    ; nilainya harus di register (yang punya bentuk 8-bit kalo elemennya 1 byte)
    cmp r12d, LOC_STACK
    jae .st_load
    cmp r14d, 1
    jne .st_ready
    cmp r12d, BYTE_REGS
    jb .st_ready
.st_load:
    ; index juga butuh scratch? pinjem ecx, isinya dititip di xmm0
    mov ecx, esi
    test esi, esi
    jz .st_scratch
    call loc_of
    cmp eax, LOC_STACK
    jb .st_scratch
    mov ecx, 1
    call rm_reg
    xor edx, edx
    mov ecx, 0x6E | X0F | X66
    call ins
    mov ecx, 1
    mov edx, edi
    call mov_rn
    mov rcx, rbx
    call rm_elem
    mov edx, 1
    call .st_ins
    mov ecx, 1
    call rm_reg
    xor edx, edx
    mov ecx, 0x7E | X0F | X66
    call ins
    jmp .r
.st_scratch:
    mov ecx, SCRATCH
    mov edx, edi
    call mov_rn
    mov r12d, SCRATCH
.st_ready:
    mov rcx, rbx
    call rm_elem
    mov edx, r12d
    call .st_ins
    jmp .r
.st_ins:
    movzx eax, word [rbx + N_AUX]
    test eax, eax
    jz .st_mov
    mov dword [fl_node], 0
    mov dword [fl_val], 0
    mov ecx, 0x01
    cmp eax, 1
    je ins
    mov ecx, 0x29
    jmp ins
.st_mov:
    mov ecx, 0x89
    cmp r14d, 4
    je ins
    mov ecx, 0x88 | XBR
    cmp r14d, 1
    je ins
    mov ecx, 0x89 | X66
    jmp ins

.check:
    call chk_label
    mov r13d, eax
    mov r14d, [rbx + N_C]
    mov ecx, esi
    call loc_of
    mov r12d, eax
    cmp eax, LOC_NONE
    jne .ck_var
    mov eax, esi
    add rax, [ir]
    mov eax, [rax + N_LO]
    dec eax
    cmp eax, r14d
    jb .r
    mov ecx, r13d
    call c_jmp
    jmp .r
.ck_var:
    test byte [rbx + N_FL], FL_M1
    jnz .dc_var
    test byte [rbx + N_FL], FL_UNS
    jz .ck_two
    mov ecx, esi
    call rm_node
    mov edx, r14d
    mov ecx, 7
    call alu_mi
    mov eax, C_UGT
    jmp .ck_jump
.ck_two:
    cmp r12d, LOC_STACK
    jb .ck_lea
    mov ecx, SCRATCH
    mov edx, esi
    call mov_rn
    mov r12d, SCRATCH
.ck_lea:
    test r12d, r12d
    jnz .ck_lea3
    xor ecx, ecx
    call rm_reg
    mov edx, -1
    xor ecx, ecx
    call alu_mi
    jmp .ck_cmp
.ck_lea3:
    mov ecx, r12d
    mov edx, -1
    call rm_base
    xor edx, edx
    mov ecx, 0x8D
    call ins
.ck_cmp:
    xor ecx, ecx
    call rm_reg
    mov edx, r14d
    mov ecx, 7
    call alu_mi
    mov eax, C_UGE
.ck_jump:
    mov ecx, r13d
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
%ifdef CPU_X64
    ; pembagi pecahan dibanding nol
    cmp word [rcx + N_AUX], FC_EQ + 1
    jne .dc_cond
    ND rax, [rcx + N_B]
    cmp byte [rax + N_OP], O_FCONST
    jne .dc_cond
    mov edx, [rax + N_C]
    or edx, [rax + N_D]
    test edx, edx
    jnz .dc_cond
    mov esi, [rcx + N_A]
    mov ecx, r13d
    call f_zchk
    jmp .r
.dc_cond:
%endif
    mov ecx, esi
    call c_cond
    xor eax, 1
    mov ecx, r13d
    call c_jcc
    jmp .r
    ; pembaginya simd: ada lajur yang nol?
.dc_simd:
    call v_zero_lane
    mov ecx, r13d
    mov eax, C_NE
    call c_jcc
    jmp .r
.dc_int:
    mov ecx, esi
    call loc_of
    cmp eax, LOC_NONE
    jne .dc_var
    mov ecx, r13d
    call c_jmp
    jmp .r
.dc_var:
    mov ecx, esi
    call rm_node
    cmp dword [m_kind], 0
    jne .dc_mem
    mov edx, [m_reg]
    mov ecx, 0x85
    call ins
    jmp .dc_jump
.dc_mem:
    xor edx, edx
    mov ecx, 7
    call alu_mi
.dc_jump:
    mov ecx, r13d
    mov eax, C_EQ
    call c_jcc
    jmp .r

.ptext:
    mov edx, [rbx + N_C]
    add edx, [pool_va]
    mov ecx, 1
    call mov_ri
    mov ecx, 2
    mov edx, [rbx + N_D]
    call mov_ri
    RT p_text
    jmp .r
.pint:
    call .is_flt
    jne .pi_int
    mov ecx, VEC0
    mov edx, esi
    call f_get
    call .pi_tail
    RT p_float
    jmp .r
.pi_int:
    xor ecx, ecx
    mov edx, esi
    call mov_rn
    call .pi_tail
    cmp word [rbx + N_AUX], 1
    je .pi_uns
    RT p_int
    jmp .r
.pi_uns:
    lea rcx, [p_uint]
    call c_extra
    jmp .r
.pi_tail:
    mov edx, [rbx + N_C]
    add edx, [pool_va]
    mov ecx, 1
    call mov_ri
    mov ecx, 2
    mov edx, [rbx + N_D]
    jmp mov_ri
.pbool:
    xor ecx, ecx
    mov edx, esi
    call mov_rn
    cmp word [rbx + N_AUX], 1
    je .pchr
    RT p_bool
    jmp .r
.pchr:
    lea rcx, [p_chr_out]
    call c_extra
    jmp .r
.pstr:
    mov ecx, esi
    mov edx, [rbx + N_C]
    mov r8d, 1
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
    mov r8d, 1
    call str_addr
    mov ecx, 2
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
    cmp dword [v_avx], 0
    je .sc_x
    call v_done
.sc_x:
    mov dword [fl_node], 0
    mov dword [fl_val], 0
    call chr_label
    mov r14d, eax
    mov ecx, [rbx + N_C]
    call str_va
    mov r12d, eax
    ; yang lebih dari satu byte lewat jalur lambat
    ND rcx, edi
    cmp dword [rcx + N_LO], 0
    jl .sc_big
    cmp dword [rcx + N_HI], 255
    jle .sc_len
.sc_big:
    mov ecx, edi
    call rm_node
    mov edx, 256
    mov ecx, 7
    call alu_mi
    mov ecx, r14d
    mov eax, C_UGE
    call c_jcc
.sc_len:
    lea ecx, [r12d + TX_LEN]
    call rm_abs
    xor edx, edx
    mov ecx, 0x8B
    call ins
    xor ecx, ecx
    mov edx, 1
    call rm_base
    mov edx, 2
    mov ecx, 0x8D
    call ins
    lea ecx, [r12d + TX_OWN]
    call rm_abs
    mov edx, 2
    mov ecx, 0x3B
    call ins
    mov ecx, r14d
    mov eax, C_UGT
    call c_jcc
    mov ecx, r12d
    call rm_abs
    mov edx, 1
    mov ecx, 0x8B | XW
    call ins
    mov ecx, edi
    call loc_of
    mov r14d, eax
    cmp eax, LOC_STACK
    jb .sc_put
    ; nilainya di stack: tujuannya dijumlahin dulu biar eax kosong
    mov ecx, 1
    call rm_reg
    xor edx, edx
    mov ecx, 0x01 | XW
    call ins
    xor ecx, ecx
    mov edx, edi
    call mov_rn
    mov ecx, 1
    xor edx, edx
    call rm_base
    xor edx, edx
    jmp .sc_store
.sc_put:
    mov ecx, 1
    xor edx, edx
    xor r8d, r8d
    call rm_bi
    mov edx, r14d
.sc_store:
    mov ecx, 0x89
    call ins
    lea ecx, [r12d + TX_LEN]
    call rm_abs
    mov edx, 2
    mov ecx, 0x89
    call ins
    mov ecx, r13d
    call put_label
    jmp .r
; jalur lambatnya
.add_slow:
    push rsi
    push rdi
    xor ecx, ecx
    mov edx, [rbx + N_B]
    call mov_rn
    call .line
    xor ecx, ecx
    mov edx, [rbx + N_C]
    mov r8d, 1
    call str_addr
    lea rcx, [p_add_chr]
    call c_extra
    pop rdi
    pop rsi
    ret
; tumpukan huruf
.sa_pile:
    xor ecx, ecx
    mov edx, edi
    call mov_rn
    mov ecx, [rbx + N_D]
    call var_va
    mov ecx, 2
    mov edx, eax
    call mov_ri
    xor ecx, ecx
    mov edx, [rbx + N_C]
    mov r8d, 1
    call str_addr
    lea rcx, [p_add_pile]
    call c_extra
    jmp .r
.sa_num:
    cmp eax, SA_PILE
    je .sa_pile
    cmp eax, SA_CHAR
    jne .sa_run
    test esi, esi
    jz .sa_chr
.sa_run:
    ; nilainya ke eax / xmm0, alamat teksnya ke ecx, jenisnya ke edx
    movzx r13d, word [rbx + N_AUX]
    call .line
    ND rax, edi
    IS_FLT rax
    jne .sn_int
    mov ecx, VEC0
    mov edx, edi
    call f_get
    jmp .sn_addr
.sn_int:
    xor ecx, ecx
    mov edx, edi
    call mov_rn
.sn_addr:
    mov ecx, esi
    mov edx, [rbx + N_C]
    mov r8d, 1
    call str_addr
    cmp r13d, 0x100
    jae .sn_pack
    mov edx, r13d
    and edx, 7
    cmp edx, SA_CHAR
    je .sn_chr
    sub edx, SA_INT
    mov ecx, 2
    call mov_ri
    lea rcx, [p_add_num]
    cmp r13d, SA_SET
    jb .sn_go
    lea rcx, [p_set_num]
    jmp .sn_go
.sn_chr:
    lea rcx, [p_add_chr]
    cmp r13d, SA_SET
    jb .sn_go
    lea rcx, [p_set_chr]
.sn_go:
    call c_extra
    jmp .r
.sn_pack:
    mov eax, r13d
    and eax, 7
    cmp eax, SA_INT
    jne .sn_bytes
    mov ecx, 2
    mov edx, 3
    call mov_ri
    lea rcx, [p_add_num]
    test r13d, SA_SET
    jz .sn_go
    lea rcx, [p_set_num]
    jmp .sn_go
.sn_bytes:
    xor ecx, ecx
    mov edx, r13d
    shr edx, 8
    call c_turn
    mov edx, r13d
    shr edx, 8
    and edx, NB_N
    mov ecx, 2
    call mov_ri
    lea rcx, [p_add_pack]
    test r13d, SA_SET
    jz .sn_go
    lea rcx, [p_set_pack]
    jmp .sn_go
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
    mov r12d, eax
    lea ecx, [rax + TX_LEN]
    call rm_abs
    xor edx, edx
    mov ecx, 0x8B
    call ins
    xor ecx, ecx
    mov edx, [rbx + N_W]
    call rm_base
    mov edx, 2
    mov ecx, 0x8D
    call ins
    lea ecx, [r12d + TX_OWN]
    call rm_abs
    mov edx, 2
    mov ecx, 0x3B
    call ins
    mov eax, 0x76                   ; jbe
    call .jump
    call .line
    call .own_lit
    RT p_join
    mov eax, 0xEB
    push r13
    call .jump
    pop rcx
    call .land
    push r13
    mov ecx, r12d
    call rm_abs
    mov edx, 1
    mov ecx, 0x8B | XW
    call ins
    mov ecx, [rbx + N_D]
    add ecx, [pool_va]
    call rm_abs
    xor edx, edx
    mov ecx, 0x10 | X0F
    call ins
    mov ecx, 1
    xor edx, edx
    xor r8d, r8d
    call rm_bi
    xor edx, edx
    mov ecx, 0x11 | X0F
    call ins
    lea ecx, [r12d + TX_LEN]
    call rm_abs
    mov edx, 2
    mov ecx, 0x89
    call ins
    pop rcx
    call .land
    jmp .r
.sa_call:
    call .line
    call .own_lit
    RT p_join
    jmp .r
; lompat pendek (al) yang tujuannya belum ketauan -> r13 = tempat jaraknya. .land: tujuannya di sini
.jump:
    call o1
    xor eax, eax
    call o1
    mov r13, [o_ptr]
    ret
.land:
    mov rax, [o_ptr]
    sub rax, rcx
    mov [rcx - 1], al
    ret
; baris buat pesan error
.line:
    mov ecx, STATE_VA + S_LINE
    call rm_abs
    mov edx, [rbx + N_HI]
    jmp mov_mi
.strrep:
    xor ecx, ecx
    mov edx, esi
    call mov_rn
    mov ecx, STATE_VA + S_COUNT
    call rm_abs
    xor edx, edx
    mov ecx, 0x89
    call ins
    call .line
    xor esi, esi
    cmp word [rbx + N_AUX], 1
    je .sr_lit
    xor ecx, ecx
    mov edx, [rbx + N_C]
    mov r8d, 1
    call str_addr
    xor ecx, ecx
    mov edx, [rbx + N_D]
    mov r8d, 2
    call str_addr
    RT p_repeat_var
    jmp .r
.sr_lit:
    call .own_lit
    RT p_repeat
    jmp .r
; alamat tujuannya ke ecx, isinya (d, w) ke edx, panjangnya ke eax
.own_lit:
    mov ecx, esi
    mov edx, [rbx + N_C]
    mov r8d, 1
    call str_addr
    mov ecx, 2
    mov edx, [rbx + N_D]
    add edx, [pool_va]
    call mov_ri
    xor ecx, ecx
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
    mov r8d, 1
    call str_addr
    mov ecx, 2
    xor edx, edx
    call mov_ri
    xor ecx, ecx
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
    cmp dword [v_avx], 0
    je .cut_x
    call v_done
.cut_x:
    mov dword [fl_node], 0
    mov dword [fl_val], 0
    xor ecx, ecx
    mov edx, esi
    call mov_rn
    mov ecx, 2
    mov edx, edi
    call mov_rn
    mov ecx, [rbx + N_D]
    call str_va
    mov r12d, eax
    movzx eax, word [rbx + N_AUX]
    test eax, eax
    jz .cut_here
    cmp eax, 2
    jne .cut_call
    ; satu huruf satu byte?
    mov ecx, 1
    mov edx, [rbx + N_C]
    call mov_rn
    call new_label
    mov r13d, eax
    call new_label
    mov r14d, eax
    mov eax, 0x85
    call o1
    mov eax, 0xC9                   ; test ecx, ecx
    call o1
    mov ecx, r13d
    mov eax, C_EQ
    call c_jcc
.cut_here:
    ; sama kayak p_cut_byte
    mov eax, 0xFF
    call o1
    mov eax, 0xC8                   ; dec eax
    call o1
    lea ecx, [r12d + TX_LEN]
    call rm_abs
    mov edx, 1
    mov ecx, 0x8B
    call ins
    mov eax, 0x470FC839             ; cmp eax, ecx
    call o4
    mov eax, 0x39C129C1             ; cmova eax, ecx / sub ecx, eax
    call o4
    mov eax, 0xD1470FCA             ; cmp edx, ecx / cmova edx, ecx
    call o4
    mov ecx, r12d
    call rm_abs
    xor edx, edx
    mov ecx, 0x03 | XW
    call ins
    lea ecx, [r12d + TX_OWN]
    call rm_abs
    mov edx, 1
    mov ecx, 0x8B
    call ins
    cmp word [rbx + N_AUX], 0
    je .cut_put
    mov ecx, r14d
    call c_jmp
    mov ecx, r13d
    call put_label
    mov ecx, 1
    mov edx, r12d
    call mov_ri
    lea rcx, [p_cut_near]
    call c_cutrt
    mov ecx, r14d
    call put_label
    jmp .cut_put
.cut_call:
    mov ecx, 1
    mov edx, r12d
    call mov_ri
    lea rcx, [p_cut]
    cmp word [rbx + N_AUX], 1
    je .cut_far
    lea rcx, [p_cut_near]
.cut_far:
    call c_cutrt
.cut_put:
    mov ecx, [rbx + N_W]
    call str_va
    mov r12d, eax
    mov ecx, eax
    call rm_abs
    xor edx, edx
    mov ecx, 0x89 | XW
    call ins
%ifdef CPU_X86
    lea ecx, [r12d + TX_LEN]
    call rm_abs
    mov edx, 2
    mov ecx, 0x89
    call ins
    lea ecx, [r12d + TX_OWN]
    call rm_abs
    mov edx, 1
    mov ecx, 0x89
    call ins
%else
    ; ditulis sekali: nanti dibaca sekalian juga
    mov eax, 0x20E1C148             ; shl rcx, 32
    call o4
    mov eax, 0x48
    call o1
    mov eax, 0x09
    call o1
    mov eax, 0xD1                   ; or rcx, rdx
    call o1
    lea ecx, [r12d + TX_LEN]
    call rm_abs
    mov edx, 1
    mov ecx, 0x89 | XW
    call ins
%endif
    jmp .r

.strset:
    call is_view
    jae .ss_plain
    cmp dword [g_join], 0
    jne .own_set
.ss_plain:
    ; alamat tujuan tetap: langsung, selain itu lewat eax
    xor r13d, r13d
    mov ecx, [rbx + N_C]
    call str_va
    mov r12d, eax
    test esi, esi
    jz .ss_go
    mov eax, esi
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .ss_var
    mov eax, [rax + N_LO]
    dec eax
    shl eax, 4
    add r12d, eax
    jmp .ss_go
.ss_var:
    xor ecx, ecx
    mov edx, esi
    call mov_rn
    xor ecx, ecx
    mov edx, 4
    mov r8d, 4
    call sh_ri
    sub r12d, 16
    mov r13d, 1
.ss_go:
    call .ss_rm
    mov dword [e_ilen], 4
    xor edx, edx
    mov ecx, 0xC7 | XW
    call ins
    xor eax, eax
    cmp word [rbx + N_AUX], 1
    je .ss_ptr
    mov eax, [rbx + N_D]
    add eax, [pool_va]
.ss_ptr:
    call o4
    add r12d, 8
    call .ss_rm
    mov edx, [rbx + N_W]
    cmp word [rbx + N_AUX], 1
    jne .ss_len
    xor edx, edx
.ss_len:
    call mov_mi
    call is_view
    jb .r
    lea ecx, [r12d + 4]
    call rm_abs
    xor edx, edx
    call mov_mi
    jmp .r
.ss_rm:
    mov ecx, r12d
    test r13d, r13d
    jz rm_abs
    xor ecx, ecx
    mov edx, r12d
    jmp rm_base

.strcpy:
    call is_view
    jae .sc_plain
    cmp dword [g_join], 0
    jne .own_copy
.sc_plain:
    ; letak potongan yang barusan ditulis: dibaca pake ukuran yang sama kayak nulisnya, kalo digabung nunggu lama
    mov eax, esi
    or eax, edi
    test eax, eax
    jnz .sc_two
    mov ecx, [rbx + N_D]
    mov eax, ecx
    sub eax, dword [g_nvars]
    jb .sc_two
    cmp eax, VW_BASE
    jb .sc_two
    call str_va
    mov r12d, eax
    mov ecx, [rbx + N_C]
    call str_va
    mov r13d, eax
%macro VW_MOVE 1
    lea ecx, [r12d + %1]
    call rm_abs
    mov edx, 1
    mov ecx, 0x8B | XW
    call ins
    lea ecx, [r13d + %1]
    call rm_abs
    mov edx, 1
    mov ecx, 0x89 | XW
    call ins
%endmacro
    VW_MOVE 0
    VW_MOVE TX_LEN
%ifdef CPU_X86
    VW_MOVE TX_OWN
%endif
    jmp .r
.sc_two:
    ; dua-duanya alamat tetap ga butuh register, tapi biar gampang lewat ecx edx
    call two_addr
    mov ecx, 2
    xor edx, edx
    call rm_base
    xor edx, edx
    mov ecx, 0x10 | X0F
    call ins
    mov ecx, 1
    xor edx, edx
    call rm_base
    xor edx, edx
    mov ecx, 0x11 | X0F
    call ins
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
    xor ecx, ecx
    xor edx, edx
    call mov_ri
    jmp .f_call
.f_str:
    mov ecx, edi
    mov edx, [rbx + N_D]
    xor r8d, r8d
    call str_addr
    jmp .f_call16
.f_lit:
    ; polanya disusun di tempat pola runtime
    mov ecx, STATE_VA + S_PAT
    call rm_abs
    xor edx, edx
    cmp r15d, 2
    jne .f_null
    mov edx, [rbx + N_D]
    add edx, [pool_va]
.f_null:
    call mov_mi
    mov ecx, STATE_VA + S_PAT + 4
    call rm_abs
    xor edx, edx
    call mov_mi
    mov ecx, STATE_VA + S_PAT + TX_LEN
    call rm_abs
    mov edx, [rbx + N_W]
    call mov_mi
    mov ecx, STATE_VA + S_PAT + TX_OWN
    call rm_abs
    xor edx, edx
    call mov_mi
    xor ecx, ecx
    mov edx, STATE_VA + S_PAT
    call mov_ri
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
    mov r13d, 1
    cmp r12d, 8
    je .f_flt
    cmp r12d, 4
    je .f_val
    mov r13d, 0x01010101
    cmp r12d, 1
    je .f_val
    mov r13d, 0x00010001
.f_val:
    imul r14d, r12d
    mov eax, esi
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .f_var
    mov edx, [rax + N_LO]
    imul edx, r13d
    xor ecx, ecx
    call mov_ri
    jmp .f_call
.f_var:
    xor ecx, ecx
    mov edx, esi
    call mov_rn
    cmp r13d, 1
    je .f_call
    xor ecx, ecx
    call rm_reg
    mov dword [e_ilen], 4
    xor edx, edx
    mov ecx, 0x69
    call ins
    mov eax, r13d
    call o4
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
    xor ecx, ecx
    call mov_ri
    jmp .f_call
.f_flt_go:
    call f_fill
    call .f_args
    RT p_fill16
    jmp .r
.f_args:
    mov ecx, [rbx + N_C]
    call var_va
    mov ecx, 1
    mov edx, eax
    call mov_ri
    mov ecx, 2
    mov edx, r14d
    jmp mov_ri
.r:
    ENDF

; pembuka program: siapin stack sama output. ecx = byte stack
c_start:
    ; panjangnya harus selalu sama, soalnya ditulis ulang di akhir
    push rcx
    push rcx
    mov edx, ecx
    xor ecx, ecx
    mov dword [e_keep], 1
    call mov_ri
    mov dword [e_keep], 0
    lea rcx, [p_init]
    call c_call
    pop rdx
    pop rdx
    mov eax, [g_rec]
    or eax, [g_fvec]
    jnz c_ready
    ret
; penutup
c_stop:
    lea rcx, [p_exit]
    mov eax, 0xE9
    jmp c_rel

; ---- fungsi

RODATA
fpar_regs:
%ifdef CPU_X64
    db 1, 2, 8
%else
    db 1, 2
%endif
fret_reg db 0
fd_text  db "runtime error: function calls nested too deep on line "
fd_text_len equ $ - fd_text
CODE_AFTER_RODATA

; awal program (edx = stack unit-unitnya): batas stack buat rekursi, sama cpu-nya bisa avx2 atau ga
FUNC c_ready
    mov ebx, edx
    cmp dword [g_rec], 0
    je .v
    mov esi, [fu_max]
    add esi, 0x10000                ; buat runtime sama os-nya
%ifdef OWN_STACK
    call data_end
    mov edi, eax
    sub eax, ebx
    push rax
    mov eax, 0xBC                   ; mov esp, ujungnya
    call o1
    pop rax
    call o4
    lea eax, [rdi + rsi - REC_STACK]
    push rax
    mov ecx, STATE_VA + S_SLIM
    call rm_abs
    mov dword [e_ilen], 4
    xor edx, edx
    mov ecx, 0xC7 | XW
    call ins
    pop rax
    call o4
%else
    mov ecx, 4
    lea edx, [rsi - REC_STACK]
    call rm_base
    xor edx, edx
    mov ecx, 0x8D | XW
    call ins
    mov ecx, STATE_VA + S_SLIM
    call rm_abs
    xor edx, edx
    mov ecx, 0x89 | XW
    call ins
%endif
.v:
    cmp dword [g_fvec], 0
    je .r
    call v_probe
    call v_ask
    mov ecx, STATE_VA + S_HASV
    call rm_abs
    xor edx, edx
    mov ecx, 0x89
    call ins
.r:
    ENDF

; panggil fungsi ecx. alamatnya diisi belakangan, sekarang diisi panggilan sebelumnya
c_fcall:
    push rbx
    push rbx
    FNP rbx, ecx
    cmp dword [v_avx], 0
    je .go
    call v_done
.go:
    xor eax, eax
    mov [fl_node], eax
    mov [fl_val], eax
    mov eax, 0xE8
    call o1
    xor eax, eax
    cmp dword [o_pass], 0
    je .put
    mov eax, [rbx + FN_LINK]
    mov rcx, [o_ptr]
    sub rcx, [g_image]
    mov [rbx + FN_LINK], ecx
.put:
    pop rbx
    pop rbx
    jmp o4

; panggilan di ecx tujuannya edx -> eax = panggilan sebelumnya
c_aim:
    mov r8, [g_image]
    add r8, rcx
    mov rax, [o_base]
    add rax, rdx
    sub rax, r8
    sub eax, 4
    mov edx, [r8]
    mov [r8], eax
    mov eax, edx
    ret

; ujung pesan kebanyakan rekursi (edx = baris), ditulis di sini kalo belum ada
FUNC c_tail
    cmp dword [fu_tail], 0
    jne .r
    mov rsi, [o_ptr]
    mov rcx, rsi
    lea rdx, [fd_text]
    mov r8d, fd_text_len
    call mem_copy
    mov rax, rsi
    add rax, fd_text_len
    mov [o_ptr], rax
    sub rax, [g_image]
    mov [fu_tail], eax
    lea edx, [rax + IMG_VA]
    sub edx, fd_text_len
    mov ecx, 1
    call mov_ri
    xor ecx, ecx
    mov edx, fd_text_len
    call mov_ri
    lea rcx, [p_fail]
    mov eax, 0xE9
    call c_rel
.r:
    ENDF

%ifdef CPU_X86
%define W_CALL 4                 ; macro call mulai di byte keberapa
%else
%define W_CALL 0
%endif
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
    mov eax, 0xEBC1C389             ; mov ebx, eax / shr ebx, US_BITS
    call o4
    mov eax, US_BITS
    call o1
    mov eax, 0x25                   ; and eax, US_MASK
    call o1
    mov eax, US_MASK
    call o4
    ; angkanya dulu: sambungan p_int paling panjang 16 huruf, nama berkas bisa lebih
    mov eax, 0x31                   ; xor edx, edx
    call o1
    mov eax, 0xD2
    call o1
    lea rcx, [p_int]
    mov eax, 0xE8
    call c_rel
    mov eax, 0x8B                   ; mov edx, [daftar + rbx * 8 + 4]
    call o1
    mov eax, 0x14
    call o1
    mov eax, 0xDD
    call o1
    lea eax, [r12 + 4]
    call o4
    mov eax, 0x8B                   ; mov ecx, [daftar + rbx * 8]
    call o1
    mov eax, 0x0C
    call o1
    mov eax, 0xDD
    call o1
    mov eax, r12d
    call o4
    mov eax, 0x81                   ; add ecx, daftar
    call o1
    mov eax, 0xC1
    call o1
    mov eax, r12d
    call o4
    lea rcx, [p_text]
    mov eax, 0xE9
    call c_rel
    mov rbx, [g_image]
    sub edi, ebx
    mov eax, edi
    sub eax, p_fail_line + W_CALL + 5 - tp_start
    HPUT p_fail_line + W_CALL + 1, eax
.r:
    ENDF

; berenti di sini, rekursinya kedaleman (node rbx). alamat pesannya diisi belakangan
c_deep:
    mov edx, [rbx + N_D]
    mov ecx, 2
    call mov_ri
    mov eax, 0xE9
    call o1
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
    mov ecx, 2
    call mov_ri
    mov eax, [fu_tail]
    call .jump
.r:
    ENDF
.jump:
    push rax
    mov eax, 0xE9
    call o1
    pop rax
    mov rcx, [o_ptr]
    sub rcx, [g_image]
    sub eax, ecx
    sub eax, 4
    jmp o4

; rsp += ecx
sp_add:
    test ecx, ecx
    jz .r
    push rcx
    mov ecx, 4
    call rm_reg
    mov ecx, 0x81 | XW
    xor edx, edx
    call ins
    pop rax
    jmp o4
.r:
    ret

; pembuka fungsi fu_id. eax sama xmm0 doang yang boleh rusak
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
    mov eax, [fu_save]
    call c_pushes
    cmp dword [fu_own], 0
    je .frame
    ; dasar stack yang lama disimpen, terus dari sini yang diulang tiap panggilan
    mov ecx, [fu_base]
    call rm_abs
    mov edx, 6
    mov ecx, 0xFF
    call ins                        ; push [dasar]
    mov ecx, [fu_base]
    call rm_abs
    mov edx, 4
    mov ecx, 0x89 | XW
    call ins                        ; mov [dasar], rsp
    call new_label
    mov [fu_top], eax
    mov ecx, eax
    call put_label
    call .limit
.frame:
    mov edi, [fu_frm]
    add edi, [fu_regn]
%ifndef OWN_STACK
    ; tiap halaman stack windows harus disentuh urut
    cmp edi, 4000
    jb .sub
    mov edx, edi
    shr edx, 12
    xor ecx, ecx
    call mov_ri
    mov rsi, [o_ptr]
    mov ecx, -4096
    call sp_add
    mov ecx, 4
    xor edx, edx
    call rm_base
    xor edx, edx
    mov ecx, 0x85
    call ins                        ; test [rsp], eax
    mov ecx, 0
    mov edx, -1
    call reg_add
    mov eax, 0x75
    call o1
    mov rax, rsi
    sub rax, [o_ptr]
    dec eax
    call o1
    and edi, 4095
.sub:
%endif
    mov ecx, edi
    neg ecx
    call sp_add
    xor ecx, ecx
    call c_region
    call c_blank
    xor eax, eax
    mov [fl_node], eax
    mov [fl_val], eax
    ENDF
; stacknya masih cukup?
.limit:
    mov ecx, STATE_VA + S_SLIM
    call rm_abs
    mov edx, 4
    mov ecx, 0x3B | XW
    call ins                        ; cmp rsp, batasnya
    mov eax, 0x0F
    call o1
    mov eax, 0x82
    call o1
    mov eax, [fu_door]
    mov rcx, [o_ptr]
    sub rcx, [o_base]
    sub eax, ecx
    sub eax, 4
    jmp o4

; push register di topeng eax
FUNC c_pushes
    mov edi, eax
    xor esi, esi
.l:
    mov ecx, esi
    mov eax, edi
    shr eax, cl
    test eax, 1
    jz .n
    mov ecx, 0x50
    call c_push
.n:
    inc esi
    cmp esi, 16
    jb .l
    ENDF
; pop register di topeng eax, kebalikannya
FUNC c_pops
    mov edi, eax
    mov esi, 16
.l:
    dec esi
    js .r
    mov ecx, esi
    mov eax, edi
    shr eax, cl
    test eax, 1
    jz .l
    mov ecx, 0x58
    call c_push
    jmp .l
.r:
    ENDF
; push / pop (ecx) register esi
c_push:
%ifdef CPU_X64
    cmp esi, 8
    jb .low
    push rcx
    mov eax, 0x41
    call o1
    pop rcx
.low:
%endif
    mov eax, esi
    and eax, 7
    add eax, ecx
    jmp o1

; penutup fungsi: hasilnya udah di eax. ecx edx sama register simd boleh rusak
FUNC c_leave
    cmp dword [v_avx], 0
    je .go
    call v_done
.go:
    cmp dword [fu_strn], 0
    je .back
    mov ecx, 1
    mov edx, [fu_str]
    call mov_ri
    mov ecx, 2
    mov edx, [fu_strn]
    call mov_ri
    RT p_shed
.back:
    mov ecx, 1
    call c_region
    mov ecx, [fu_frm]
    add ecx, [fu_regn]
    call sp_add
    cmp dword [fu_own], 0
    je .regs
    mov ecx, [fu_base]
    call rm_abs
    mov edx, 4
    mov ecx, 0x3B | XW
    call ins                        ; cmp rsp, [dasar]
    mov eax, C_NE
    mov ecx, [fu_back]
    call c_jcc
    mov ecx, [fu_base]
    call rm_abs
    xor edx, edx
    mov ecx, 0x8F
    call ins                        ; pop [dasar]
.regs:
    mov eax, [fu_save]
    call c_pops
    mov eax, 0xC3
    call o1
    ENDF

; register ecx += edx, lebar alamat
reg_add:
    push rdx
    call rm_reg
    mov dword [e_ilen], 1
    xor edx, edx
    mov ecx, 0x83 | XW
    call ins
    pop rax
    jmp o1

; isi teks yang barusan disalin ke stack itu punya pemanggilnya: di sini semua mulai ga punya tempat.
; cuma eax yang boleh rusak
FUNC c_blank
    mov edi, [fu_strn]
    xor ebx, ebx
    cmp edi, 64
    ja .loop
.u:
    cmp ebx, edi
    jae .r
    mov ecx, [fu_str]
    lea ecx, [rcx + rbx + TX_OWN]
    call rm_abs
    xor edx, edx
    call mov_mi
    add ebx, 16
    jmp .u
.loop:
    xor ecx, ecx
    call rm_reg
    mov dword [e_ilen], 4
    xor edx, edx
    mov ecx, 0xC7 | XW
    call ins
    mov eax, edi
    neg eax
    call o4
    mov rsi, [o_ptr]
    mov edx, [fu_str]
    lea edx, [rdx + rdi + TX_OWN]
    xor ecx, ecx
    call rm_base
    xor edx, edx
    call mov_mi
    xor ecx, ecx
    mov edx, 16
    call reg_add
    mov eax, 0x75
    call o1
    mov rax, rsi
    sub rax, [o_ptr]
    dec eax
    call o1
.r:
    ENDF

; teks sama array punya fungsi rekursif: ecx = 0 disalin ke stack (lewat eax), 1 dibalikin (lewat ecx)
FUNC c_region
    mov esi, ecx
    mov edi, [fu_regn]
    test edi, edi
    jz .r
    xor ebx, ebx
    cmp edi, 64
    ja .loop
.u:
    call .copy
    add ebx, 16
    cmp ebx, edi
    jb .u
    jmp .r
.loop:
    ; register itu jalan dari -panjang ke 0
    mov ecx, esi
    call rm_reg
    mov dword [e_ilen], 4
    xor edx, edx
    mov ecx, 0xC7 | XW
    call ins
    mov eax, edi
    neg eax
    call o4
    mov r12, [o_ptr]
    mov ebx, edi
    call .copy
    mov ecx, esi
    mov edx, 16
    call reg_add
    mov eax, 0x75
    call o1
    mov rax, r12
    sub rax, [o_ptr]
    dec eax
    call o1
.r:
    ENDF
.copy:
    ; lewat xmm1: xmm0 bisa lagi megang hasil fungsinya
    test esi, esi
    jnz .back
    call .home
    mov ecx, 0x10 | X0F
    call .xmm
    call .stack
    mov ecx, 0x11 | X0F
    jmp .xmm
.back:
    call .stack
    mov ecx, 0x10 | X0F
    call .xmm
    call .home
    mov ecx, 0x11 | X0F
.xmm:
    mov edx, VEC0 + 1
    jmp ins
; alamat aslinya / salinannya di stack, ditambah ebx (kalo panjang: ditambah register itu juga)
.home:
    mov edx, [fu_reg]
    add edx, ebx
    mov ecx, edx
    cmp edi, 64
    jbe rm_abs
    mov ecx, esi
    jmp rm_base
.stack:
    mov edx, [fu_frm]
    add edx, ebx
    mov ecx, 4
    cmp edi, 64
    jbe rm_base
    push rdx
    mov edx, esi
    xor r8d, r8d
    call rm_bi
    pop rdx
    mov [m_disp], edx
    ret
