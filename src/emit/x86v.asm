; bagian simd emitter x64 / x86: sse2 doang, jadi jalan di semua cpu.
; xmm0 selalu register bantu. ga ada nilai simd yang ditaruh di stack (unitnya diulang tanpa simd).

%define VX (X0F | X66)
%define P_IOTA (p_iota - tp_start + IMG_VA)

; instruksi simd register ke register: opcode, tujuan, asal
%macro VRR 3
    mov ecx, %3
    call rm_reg
    mov edx, %2
    mov ecx, %1
    call ins
%endmacro
; sama, tambah satu byte angka
%macro VRI 4
    VRR %1, %2, %3
    mov eax, %4
    call o1
%endmacro

; ecx = tujuan, edx = asal
v_mov:
    cmp ecx, edx
    je .r
    push rcx
    mov ecx, edx
    call rm_reg
    pop rdx
    mov ecx, 0x28 | X0F
    jmp ins
.r:
    ret

; ecx = node -> eax = registernya
v_loc:
    add rcx, [ir]
    mov eax, [rcx + N_LOC]
    ret

; nilai simd (atau angka dari nilai simd), node rsi
FUNC v_value, 16
    mov rbx, rsi
    mov r12d, [rbx + N_LOC]
    movzx r13d, byte [rbx + N_FL]
    shr r13d, 2
    and r13d, 3                     ; 0 = lajur 32 bit, 1 = 16, 2 = 8
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_VSPLAT
    je .splat
    cmp eax, O_LOAD
    je .load
    mov ecx, [rbx + N_A]
    call v_loc
    mov esi, eax
    mov edi, -1
    movzx eax, byte [rbx + N_OP]
    call op_uses
    test eax, 2
    jz .one
    mov ecx, [rbx + N_B]
    call v_loc
    mov edi, eax
.one:
    movzx eax, byte [rbx + N_OP]
    mov r15d, 1                     ; operand boleh dituker
    cmp eax, O_ADD
    je .add
    cmp eax, O_AND
    je .and
    cmp eax, O_OR
    je .or
    cmp eax, O_XOR
    je .xor
    cmp eax, O_MUL
    je .mul
    cmp eax, O_CMP
    je .cmp
    cmp eax, O_SEL
    je .sel
    xor r15d, r15d
    cmp eax, O_SUB
    je .sub
    cmp eax, O_NEG
    je .neg
    cmp eax, O_SHL
    je .shl
    cmp eax, O_SHR
    je .shr
    cmp eax, O_SAR
    je .sar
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
    jmp .last

.add:
    mov r14d, 0xFE
    jmp .by_lane
.sub:
    mov r14d, 0xFA
    jmp .by_lane
.cmp:
    mov r14d, 0x76
    cmp word [rbx + N_AUX], C_EQ
    je .by_lane
    mov r14d, 0x66
    xor r15d, r15d
.by_lane:
    sub r14d, r13d
    jmp .bin
.and:
    mov r14d, 0xDB
    jmp .bin
.or:
    mov r14d, 0xEB
    jmp .bin
.xor:
    mov r14d, 0xEF
    jmp .bin
.mul:
    mov r14d, 0xD5
    cmp r13d, 1
    je .bin
    mov eax, [rbx + N_A]
    mov ecx, [rbx + N_B]
    call v_small
    jnz .mul_32
    mov r14d, 0xF5                  ; pmaddwd: dua-duanya muat 16 bit
.bin:
    ; tujuan = a op b
    cmp edi, r12d
    jne .bin_a
    cmp esi, r12d
    je .bin_a
    test r15d, r15d
    jz .bin_t
    mov edi, esi
    mov esi, r12d
.bin_a:
    mov ecx, r12d
    mov edx, esi
    call v_mov
    or r14d, VX
    VRR r14d, r12d, edi
    jmp .r
.bin_t:
    mov ecx, VEC0
    mov edx, esi
    call v_mov
    or r14d, VX
    VRR r14d, VEC0, edi
    jmp .from_0
.mul_32:
    ; genap sama ganjil dikali sendiri-sendiri, terus dijahit
    VRI 0x70 | VX, VEC0, esi, 0xF5
    VRI 0x70 | VX, VEC0 + 1, edi, 0xF5
    VRR 0xF4 | VX, VEC0, VEC0 + 1
    cmp edi, r12d
    jne .m_a
    mov edi, esi
    mov esi, r12d
.m_a:
    mov ecx, r12d
    mov edx, esi
    call v_mov
    VRR 0xF4 | VX, r12d, edi
    VRI 0x70 | VX, r12d, r12d, 0x08
    VRI 0x70 | VX, VEC0, VEC0, 0x08
    VRR 0x62 | VX, r12d, VEC0
    jmp .r

.neg:
    VRR 0xEF | VX, VEC0, VEC0
    mov r14d, 0xFA | VX
    sub r14d, r13d
    VRR r14d, VEC0, esi
.from_0:
    mov ecx, r12d
    mov edx, VEC0
    call v_mov
    jmp .r

.shl:
    mov r14d, 6
    jmp .shift
.shr:
    mov r14d, 2
    jmp .shift
.sar:
    mov r14d, 4
.shift:
    mov ecx, r12d
    mov edx, esi
    call v_mov
    mov ecx, r12d
    mov edx, r14d
    mov r8d, [rbx + N_C]
    call v_shift
    jmp .r

.sel:
    ; a = topeng, b = kalo nyala, c = kalo mati
    mov ecx, [rbx + N_C]
    call v_loc
    mov r14d, eax
    mov ecx, [rbx + N_C]
    call v_zero
    jz .sel_c0
    mov ecx, [rbx + N_B]
    call v_zero
    jz .sel_b0
    mov ecx, VEC0
    mov edx, edi
    call v_mov
    VRR 0xEF | VX, VEC0, r14d
    VRR 0xDB | VX, VEC0, esi
    VRR 0xEF | VX, VEC0, r14d
    jmp .from_0
.sel_c0:
    mov r14d, 0xDB
    jmp .bin
.sel_b0:
    mov edi, r14d
    mov r14d, 0xDF
    xor r15d, r15d
    jmp .bin

.acc:
    ; tetangganya dijumlahin dulu jadi lajur 32 bit di xmm0
    mov ecx, [rbx + N_B]
    add rcx, [ir]
    movzx eax, byte [rcx + N_FL]
    test eax, FL_L8
    jz .acc_16
    VRR 0xEF | VX, VEC0, VEC0
    VRR 0xF6 | VX, VEC0, edi
    mov r14d, 0xFE | VX
    cmp word [rbx + N_AUX], 0
    je .acc_go
    mov r14d, 0xFA | VX
    jmp .acc_go
.acc_16:
    ; dikali -1, jadi hasilnya dibalik
    VRR 0x75 | VX, VEC0, VEC0
    VRR 0xF5 | VX, VEC0, edi
    mov r14d, 0xFA | VX
    cmp word [rbx + N_AUX], 0
    je .acc_go
    mov r14d, 0xFE | VX
.acc_go:
    mov ecx, r12d
    mov edx, esi
    call v_mov
    VRR r14d, r12d, VEC0
    jmp .r

.dot:
    mov ecx, [rbx + N_C]
    call v_loc
    mov r14d, eax
    mov ecx, VEC0
    mov edx, edi
    call v_mov
    VRR 0xF5 | VX, VEC0, r14d
    mov r14d, 0xFE | VX
    cmp word [rbx + N_AUX], 0
    je .acc_go
    mov r14d, 0xFA | VX
    jmp .acc_go

.mm:
    movzx ecx, word [rbx + N_AUX]
    mov r15d, 1
    cmp r13d, 2
    je .mm_8
    ; lajur 16 bit, atau 32 bit yang isinya kecil: ada instruksinya
    mov r14d, 0xEE
    test ecx, 4
    jz .mm_wide
.mm_op:
    test ecx, 1
    jz .bin
    sub r14d, 4
    jmp .bin
.mm_8:
    mov r14d, 0xDE
    test ecx, 2
    jz .mm_op
.mm_wide:
    ; ga ada yang negatif: maxps / minps, soalnya bit float positif urutannya sama
    test r13d, r13d
    jnz .mm_any
    test ecx, 8
    jz .mm_any
    mov r14d, 0x5F | X0F
    test ecx, 1
    jz .mm_ps
    mov r14d, 0x5D | X0F
.mm_ps:
    cmp edi, r12d
    jne .mm_ps_a
    mov edi, esi
    mov esi, r12d
.mm_ps_a:
    mov ecx, r12d
    mov edx, esi
    call v_mov
    VRR r14d, r12d, edi
    jmp .r
.mm_any:
    ; a = a ^ ((a ^ b) & topeng), topengnya nyala kalo yang bener b
    cmp edi, r12d
    jne .mm_a
    mov edi, esi
    mov esi, r12d
.mm_a:
    mov ecx, r12d
    mov edx, esi
    call v_mov
    mov r14d, 0x66 | VX
    sub r14d, r13d
    test word [rbx + N_AUX], 1
    jz .mm_max
    mov ecx, VEC0
    mov edx, edi
    call v_mov
    VRR r14d, VEC0, r12d
    jmp .mm_mix
.mm_max:
    mov ecx, VEC0
    mov edx, r12d
    call v_mov
    VRR r14d, VEC0, edi
.mm_mix:
    ; topeng nyala = a yang dipake
    VRR 0xEF | VX, r12d, edi
    VRR 0xDB | VX, r12d, VEC0
    VRR 0xEF | VX, r12d, edi
    jmp .r

.rot:
    movzx r14d, word [rbx + N_AUX]
    cmp r14d, 2
    jb .rot_1
    je .rot_2
    cmp r14d, 4
    je .rot_4
    VRI 0x70 | VX, r12d, esi, 0x4E
    jmp .r
.rot_4:
    VRI 0x70 | VX, r12d, esi, 0xB1
    jmp .r
.rot_2:
    VRI 0x70 | X0F | XF2, r12d, esi, 0xB1
    jmp .r
.rot_1:
    mov ecx, r12d
    mov edx, esi
    call v_mov
    mov r13d, 1
    mov ecx, r12d
    mov edx, 2
    mov r8d, 8
    call v_shift
    jmp .r

.rev:
    cmp r13d, 1
    jae .rev_n
    VRI 0x70 | VX, r12d, esi, 0x1B
    jmp .r
.rev_n:
    mov ecx, r12d
    mov edx, esi
    call v_mov
    cmp r13d, 1
    je .rev_16
    ; tetangga byte dituker dulu
    mov ecx, VEC0
    mov edx, r12d
    call v_mov
    mov r13d, 1
    mov ecx, VEC0
    mov edx, 2
    mov r8d, 8
    call v_shift
    mov ecx, r12d
    mov edx, 6
    mov r8d, 8
    call v_shift
    VRR 0xEB | VX, r12d, VEC0
.rev_16:
    VRI 0x70 | X0F | XF2, r12d, r12d, 0x1B
    VRI 0x70 | X0F | XF3, r12d, r12d, 0x1B
    VRI 0x70 | VX, r12d, r12d, 0x4E
    jmp .r

.sum:
    VRI 0x70 | VX, VEC0, esi, 0x4E
    VRR 0xFE | VX, VEC0, esi
    VRI 0x70 | VX, VEC0 + 1, VEC0, 0xB1
    VRR 0xFE | VX, VEC0, VEC0 + 1
    jmp .to_reg
.last:
    ; lajur terakhir node simd a
    mov ecx, [rbx + N_A]
    add rcx, [ir]
    movzx r13d, byte [rcx + N_FL]
    shr r13d, 2
    and r13d, 3
    cmp word [rbx + N_AUX], 0
    jne .first
    test r13d, r13d
    jnz .last_n
    VRI 0x70 | VX, VEC0, esi, 0xFF
    jmp .to_reg
.first:
    test r13d, r13d
    jnz .first_n
    mov ecx, VEC0
    mov edx, esi
    call v_mov
.to_reg:
    call .gpr
    mov ecx, VEC0
    call rm_reg
    ; movd: register xmm di kolom reg, tujuannya di r/m
    mov ecx, r14d
    call rm_reg
    mov edx, VEC0
    mov ecx, 0x7E | VX
    call ins
    jmp .store
.first_n:
    call .gpr
    VRI 0xC5 | VX, r14d, esi, 0
    cmp r13d, 1
    je .last_16
    ; byte paling bawah
    mov ecx, r14d
    mov edx, 4
    mov r8d, 24
    call sh_ri
    mov edx, 5
    cmp dword [rbx + N_LO], 0
    jge .first_s
    mov edx, 7
.first_s:
    mov ecx, r14d
    mov r8d, 24
    call sh_ri
    jmp .store
.last_n:
    call .gpr
    VRI 0xC5 | VX, r14d, esi, 7
    cmp r13d, 1
    jne .last_8
.last_16:
    cmp dword [rbx + N_LO], 0
    jge .store
    VRR 0xBF | X0F, r14d, r14d
    jmp .store
.last_8:
    ; byte paling atas: digeser turun
    cmp dword [rbx + N_LO], 0
    jl .last_s
    mov ecx, r14d
    mov edx, 5
    mov r8d, 8
    call sh_ri
    jmp .store
.last_s:
    VRR 0xBF | X0F, r14d, r14d
    mov ecx, r14d
    mov edx, 7
    mov r8d, 8
    call sh_ri
.store:
    cmp r12d, LOC_STACK
    jb .r
    mov rcx, rbx
    sub rcx, [ir]
    call rm_node
    mov edx, r14d
    mov ecx, 0x89
    call ins
    jmp .r
; register biasa buat hasil -> r14d
.gpr:
    mov r14d, r12d
    cmp r12d, LOC_STACK
    jb .gpr_r
    mov r14d, SCRATCH
.gpr_r:
    ret

.splat:
    mov ecx, [rbx + N_A]
    add rcx, [ir]
    cmp byte [rcx + N_OP], O_CONST
    jne .sp_var
    mov ecx, [rbx + N_A]
    call v_pattern
    test eax, eax
    jz .sp_zero
    cmp eax, -1
    je .sp_ones
    mov ecx, SCRATCH
    mov edx, eax
    call mov_ri
    VRR 0x6E | VX, r12d, SCRATCH
    jmp .sp_all
.sp_zero:
    VRR 0xEF | VX, r12d, r12d
    jmp .sp_iota
.sp_ones:
    VRR 0x76 | VX, r12d, r12d
    jmp .sp_iota
.sp_var:
    mov ecx, [rbx + N_A]
    call rm_node
    mov edx, r12d
    mov ecx, 0x6E | VX
    call ins
    test r13d, r13d
    jz .sp_all
    cmp r13d, 1
    je .sp_16
    VRR 0x60 | VX, r12d, r12d
.sp_16:
    VRI 0x70 | X0F | XF2, r12d, r12d, 0
.sp_all:
    VRI 0x70 | VX, r12d, r12d, 0
.sp_iota:
    cmp word [rbx + N_AUX], 0
    je .r
    ; + 0 1 2 3 ..
    mov ecx, P_IOTA
    call rm_abs
    mov ecx, 0x10 | X0F
    cmp r13d, 2
    je .io_load
    mov ecx, 0x7E | X0F | XF3
    cmp r13d, 1
    je .io_load
    mov ecx, 0x6E | VX
.io_load:
    mov edx, VEC0
    call ins
    mov ecx, VEC0
    mov edx, 2
    mov r8d, r13d
    mov r9d, 0
    call v_widen
    mov r14d, 0xFE | VX
    cmp word [rbx + N_AUX], 1
    je .io_op
    mov r14d, 0xFA | VX
.io_op:
    sub r14d, r13d
    VRR r14d, r12d, VEC0
    jmp .r

.load:
    mov rcx, rbx
    call rm_elem
    mov ecx, [rbx + N_C]
    call el_size
    shr eax, 1
    mov ecx, 2
    sub ecx, eax
    mov r14d, ecx                   ; lajur di memori: 0 = 32, 1 = 16, 2 = 8
    mov eax, r14d
    sub eax, r13d                   ; berapa kali harus dilebarin
    mov ecx, 0x10 | X0F
    test eax, eax
    jz .ld_go
    mov ecx, 0x7E | X0F | XF3
    cmp eax, 1
    je .ld_go
    mov ecx, 0x6E | VX
.ld_go:
    mov edx, r12d
    call ins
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

; pola 32 bit konstanta node ecx di lajur r13d -> eax
v_pattern:
    add rcx, [ir]
    mov eax, [rcx + N_LO]
    test r13d, r13d
    jz .r
    cmp r13d, 1
    je .w
    and eax, 0xFF
    imul eax, eax, 0x01010101
.r:
    ret
.w:
    and eax, 0xFFFF
    imul eax, eax, 0x00010001
    ret

; node ecx nol semua? z kalo iya
v_zero:
    add rcx, [ir]
    cmp byte [rcx + N_OP], O_VSPLAT
    jne .r
    cmp word [rcx + N_AUX], 0
    jne .r
    mov ecx, [rcx + N_A]
    add rcx, [ir]
    cmp byte [rcx + N_OP], O_CONST
    jne .r
    cmp dword [rcx + N_LO], 0
.r:
    ret

; node simd eax, ecx (lajur 32 bit) bisa dikali pakai pmaddwd? z kalo bisa:
; dua-duanya muat 16 bit bertanda, dan salah satunya ga pernah negatif
v_small:
    add rax, [ir]
    add rcx, [ir]
    call .src
    push r8
    push r9
    mov rax, rcx
    call .src
    pop rcx
    pop rdx
    ; r8d..r9d sama edx..ecx
    cmp r8d, -32768
    jl .r
    cmp edx, -32768
    jl .r
    cmp r9d, 32767
    jg .r
    cmp ecx, 32767
    jg .r
    cmp r8d, 0
    jge .yes
    cmp edx, 0
    jl .r
.yes:
    cmp eax, eax
.r:
    ret
; jangkauan node simd rax -> r8d..r9d (hasil sebar: jangkauan asalnya)
.src:
    cmp byte [rax + N_OP], O_VSPLAT
    jne .src_go
    mov eax, [rax + N_A]
    add rax, [ir]
.src_go:
    mov r8d, [rax + N_LO]
    mov r9d, [rax + N_HI]
    ret

; geser semua lajur (r13d) register ecx: edx = jenis (2 shr 4 sar 6 shl), r8d = banyaknya
v_shift:
    push rdx
    push r8
    call rm_reg
    pop r8
    pop rdx
    push r8
    mov ecx, 0x72 | VX
    sub ecx, r13d
    call ins
    pop rax
    jmp o1

; lebarin isi register ecx dari lajur edx jadi lajur r8d (0 = 32, 1 = 16, 2 = 8). r9d = 1 kalo bertanda
FUNC v_widen
    mov ebx, ecx
    mov esi, edx
    mov edi, r8d
    mov r12d, r9d
    cmp esi, edi
    je .r
    mov r14d, esi
.l:
    ; ditumpuk sama dirinya sendiri, terus digeser turun
    mov r15d, 0x62 | VX
    sub r15d, r14d
    VRR r15d, ebx, ebx
    dec r14d
    cmp r14d, edi
    jne .l
    mov r13d, edi
    mov ecx, 24
    cmp esi, 2
    jne .w16
    cmp edi, 0
    je .go
    mov ecx, 8
    jmp .go
.w16:
    mov ecx, 16
.go:
    mov r8d, ecx
    mov edx, r12d
    lea edx, [rdx * 2 + 2]
    mov ecx, ebx
    call v_shift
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
    mov ecx, [rbx + N_C]
    call el_size
    shr eax, 1
    mov ecx, 2
    sub ecx, eax
    mov r14d, ecx                   ; lajur di memori
    mov r15d, 0x11 | X0F
    cmp r14d, r13d
    je .go
    ; disempitin dulu di xmm0
    mov ecx, VEC0
    mov edx, esi
    call v_mov
    mov esi, VEC0
    test r13d, r13d
    jnz .to_8
    VRR 0x6B | VX, VEC0, VEC0
    mov r15d, 0xD6 | VX
    cmp r14d, 1
    je .go
    call .pack
    mov r15d, 0x7E | VX
    jmp .go
.to_8:
    call .pack
    mov r15d, 0xD6 | VX
.go:
    mov rcx, rbx
    call rm_elem
    mov edx, esi
    mov ecx, r15d
    call ins
    ENDF
.pack:
    mov eax, [rbx + N_C]
    mov rcx, [av_range]
    cmp dword [rcx + rax * 8], 0
    mov ecx, 0x67 | VX
    jge .pk
    mov ecx, 0x63 | VX
.pk:
    push rcx
    push rcx
    mov ecx, VEC0
    call rm_reg
    pop rcx
    pop rcx
    mov edx, VEC0
    jmp ins

; register yang rusak pas node simd rbx dihitung
v_info:
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_VSUM
    je .x1
    cmp eax, O_VSPLAT
    je .splat
    cmp eax, O_MUL
    jne .r
    test byte [rbx + N_FL], FL_L16
    jnz .r
    mov eax, [rbx + N_A]
    mov ecx, [rbx + N_B]
    call v_small
    jz .r
.x1:
    mov dword [ci_first], 1 << (VEC0 + 1)
    ret
.splat:
    mov ecx, [rbx + N_A]
    add rcx, [ir]
    cmp byte [rcx + N_OP], O_CONST
    jne .r
    mov eax, [rcx + N_LO]
    inc eax
    cmp eax, 1
    jbe .r
    mov dword [ci_first], R_A
.r:
    ret
