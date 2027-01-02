; bagian simd emitter x64 / x86. tiap unit yang ada simdnya dibikin dua: avx2 (32 byte) sama sse2 (16 byte),
; dipilih pas programnya jalan. di versi avx2 semua instruksi simd pakai bentuk avx, termasuk yang 16 byte.
; xmm0 selalu register bantu. ga ada nilai simd yang ditaruh di stack (unitnya diulang tanpa simd).

BSS
v_avx   resd 1                  ; 1 = lagi nulis versi avx2
CODE

%define VX (X0F | X66)

; instruksi simd register ke register: opcode, tujuan (sekalian asal pertama), asal
%macro VRR 3
    mov ecx, %3
    call rm_reg
    mov edx, %2
    mov ecx, %1
    call vins
%endmacro
; asalnya cuma satu
%macro VR1 3
    mov ecx, %3
    call rm_reg
    mov edx, %2
    mov ecx, %1
    call vins1
%endmacro
; sama, tambah satu byte angka
%macro VRI 4
    mov dword [e_ilen], 1           ; alamatnya diitung dari ujung instruksi
    VR1 %1, %2, %3
    mov eax, %4
    call o1
%endmacro
; bentuk avx: tujuan = asal 1 op asal 2
%macro VR3 4
    mov ecx, %4
    call rm_reg
    mov eax, %3
    mov [v_src], eax
    mov edx, %2
    mov ecx, %1
    or ecx, XV
    call ins
%endmacro
; register biasa
%macro GRR 3
    mov ecx, %3
    call rm_reg
    mov edx, %2
    mov ecx, %1
    call ins
%endmacro

; tulis instruksi simd. ecx = opcode, edx = kolom reg, sekalian asal pertama
vins:
    mov [v_src], edx
vins_go:
    cmp dword [v_avx], 0
    je .sse
    or ecx, XV
.sse:
    jmp ins
; ga ada asal pertama
vins1:
    mov dword [v_src], 0
    jmp vins_go

; ---- dua versi per unit: avx2 kalo cpu sama os-nya bisa, sse2 kalo ga

RODATA
; eax ecx edx rusak, z = ga bisa. bytenya sama di x64 sama x86
av_probe:
%ifdef NO_AVX2                  ; buat ngetes versi sse2-nya doang
    db 0x31, 0xC0, 0xC3
%endif
    db 0x53                                 ; push rbx
    db 0xB8, 1, 0, 0, 0, 0x0F, 0xA2         ; cpuid 1
    db 0x81, 0xE1, 0, 0, 0, 0x18            ; ecx & (osxsave | avx)
    db 0x81, 0xF9, 0, 0, 0, 0x18
    db 0x75, 21                             ; jne .no
    db 0x31, 0xC9, 0x0F, 0x01, 0xD0         ; xgetbv 0: os-nya nyimpen ymm?
    db 0x83, 0xE0, 6, 0x83, 0xF8, 6
    db 0x75, 8                              ; jne .no
    db 0x8D, 0x41, 7, 0x0F, 0xA2            ; cpuid 7
    db 0xF6, 0xC3, 0x20                     ; test bl, avx2
    db 0x5B, 0xC3                           ; pop rbx, ret
    db 0x31, 0xC0, 0x5B, 0xC3               ; .no: xor eax, eax / pop rbx / ret
; nomor lajur, ikut ditulis di sini biar program tanpa simd ga ngangkut ini
av_iota:
    db 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15
    db 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31
av_probe_end:
CODE_AFTER_RODATA

BSS
av_ptr  resq 1                  ; pengeceknya udah ditulis di sini
CODE

; sebelum versi sse2 -> rax = tempat jarak lompatan ke versi avx2
v_gate:
    cmp dword [fu_id], 0
    jne v_kept
    mov rax, [av_ptr]
    test rax, rax
    jnz .call
    call v_probe
.call:
    call v_ask
.jump:
    mov eax, 0x0F
    call o1
    mov eax, 0x85
; tulis opcode al + jarak kosong -> rax = tempat jaraknya
v_jump:
    call o1
    xor eax, eax
    call o4
    mov rax, [o_ptr]
    sub rax, 4
    ret
    ; fungsi bisa dipanggil jutaan kali: ngeceknya sekali aja di awal program
v_kept:
    mov ecx, STATE_VA + S_HASV
    call rm_abs
    mov dword [e_ilen], 1
    mov edx, 7
    mov ecx, 0x83
    call ins
    xor eax, eax
    call o1
    jmp v_gate.jump
; pengeceknya ditulis di sini, dilewatin
v_probe:
    mov eax, 0xEB
    call o1
    mov eax, av_probe_end - av_probe
    call o1
    mov rcx, [o_ptr]
    mov [av_ptr], rcx
    lea rdx, [av_probe]
    mov r8d, av_probe_end - av_probe
    call mem_copy
    mov rax, [av_ptr]
    add rax, av_probe_end - av_probe
    mov [o_ptr], rax
    ret
; panggil pengeceknya
v_ask:
    mov eax, 0xE8
    call o1
    mov rax, [av_ptr]
    mov rcx, [o_ptr]
    sub rax, rcx
    sub eax, 4
    jmp o4
; lompatan di rcx nyampe sini
v_land:
    mov rax, [o_ptr]
    sub rax, rcx
    sub eax, 4
    mov [rcx], eax
    ret

; separo atas ymm dikosongin sebelum pindah ke kode sse
v_done:
    mov eax, 0x77F8C5
    push rax
    call o1
    pop rax
    shr eax, 8
    push rax
    call o1
    pop rax
    shr eax, 8
    jmp o1

; panjang vektor ngikut node rax
v_size:
    movzx eax, byte [rax + N_FL]
    and eax, FL_Y
    shr eax, 5
    mov [v_len], eax
    ret

; ecx = tujuan, edx = asal. dari memori ke memori lewat xmm0
v_mov:
    cmp ecx, edx
    je .r
    cmp ecx, LOC_VMEM
    jb .load
    cmp edx, LOC_VMEM
    jb .store
    push rcx
    push rcx
    mov ecx, VEC0
    call .load
    pop rcx
    pop rcx
    mov edx, VEC0
.store:
    push rdx
    call rm_reg
    pop rdx
    mov ecx, 0x29 | X0F
    jmp .put
.load:
    push rcx
    mov ecx, edx
    call rm_reg
    pop rdx
    mov ecx, 0x28 | X0F
.put:
%ifdef PAR
    call v_loose
%endif
    cmp dword [v_avx], 0
    je ins
    ; pindahan antar node: 32 byte aja selalu
    mov eax, [v_len]
    push rax
    mov dword [v_len], 1
    call vins1
    pop rax
    mov [v_len], eax
.r:
    ret

; ecx = node -> eax = registernya
v_loc:
    add rcx, [ir]
    mov eax, [rcx + N_LOC]
    ret

; r/m = titipan yang dibaca O_VDOT rbx: c + d, dalam byte. basis polos, soalnya yang pakai index dipecah lagi sama cpu
pk_rm:
    mov ecx, [rbx + N_C]
    call v_loc
    mov ecx, eax
    cmp ecx, LOC_STACK
    jb .go
    mov edx, [rbx + N_C]
    mov ecx, SCRATCH
    call mov_rn
    mov ecx, SCRATCH
.go:
    mov edx, [rbx + N_D]
    add edx, [pk_va]
    jmp rm_base

; nilai simd (atau angka dari nilai simd), node rsi
FUNC v_value, 16
    mov rbx, rsi
    mov rax, rbx
    call v_size
    mov r12d, [rbx + N_LOC]
    movzx r13d, byte [rbx + N_FL]
    shr r13d, 2
    and r13d, 3                     ; 0 = lajur 32 bit, 1 = 16, 2 = 8, 3 = double
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_VSPLAT
    je .splat
    cmp eax, O_LOAD
    je .load
    cmp eax, O_VDOT
    je .pack
.not_pack:
    cmp eax, O_SQRT
    jne .operands
    test byte [rbx + N_FL], FL_VEC
    jz .root
.operands:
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
    ; avx: yang boleh di memori cuma operand terakhir
    cmp esi, LOC_VMEM
    jb .ops
    cmp byte [rbx + N_OP], O_VQUO
    je .ops
    cmp dword [v_avx], 0
    je .ops
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_VMM
    je .flip
    cmp eax, O_ADD
    je .flip
    cmp eax, O_FADD
    je .flip
    cmp eax, O_FMUL
    je .flip
    cmp eax, O_MUL
    jb .fetch
    cmp eax, O_XOR
    ja .fetch
.flip:
    cmp edi, LOC_VMEM
    jae .fetch
    xchg esi, edi
    jmp .ops
.fetch:
    mov edx, esi
    mov esi, r12d
    cmp esi, edi
    jne .fetch_go
    mov esi, VEC0
.fetch_go:
    mov ecx, esi
    call v_mov
.ops:
    movzx eax, byte [rbx + N_OP]
    mov r15d, 1                     ; operand boleh dituker
    cmp r13d, 3
    je .double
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
    cmp eax, O_MULH
    je .mulh
    cmp eax, O_VQUO
    je .quo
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
    cmp eax, O_VMIX
    je .mix
    cmp eax, O_SQRT
    jne .last
    VR1 0x5B | X0F, r12d, esi
    VR1 0x51 | X0F, r12d, r12d
    VR1 0x5B | X0F | XF3, r12d, r12d
    jmp .r

.double:
    mov r14d, 0x58
    cmp eax, O_FADD
    je .bin
    mov r14d, 0x59
    cmp eax, O_FMUL
    je .bin
    mov r14d, 0x57
    cmp eax, O_FNEG
    je .bin
    xor r15d, r15d
    mov r14d, 0x5C
    cmp eax, O_FSUB
    je .bin
    mov r14d, 0x5E
    cmp eax, O_FDIV
    je .bin
    VR1 0xE6 | X0F | XF3, r12d, esi
    jmp .r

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
    jz .mul_small
    cmp dword [v_avx], 0
    je .mul_32
    mov r14d, 0x40 | X38
    jmp .bin
.mul_small:
    mov r14d, 0xF5                  ; pmaddwd: dua-duanya muat 16 bit
.bin:
    ; tujuan = a op b
    or r14d, VX
    cmp dword [v_avx], 0
    je .bin_sse
    VR3 r14d, r12d, esi, edi
    jmp .r
.bin_sse:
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
    VRR r14d, r12d, edi
    jmp .r
.bin_t:
    mov ecx, VEC0
    mov edx, esi
    call v_mov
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

.quo:
    cmp word [rbx + N_AUX], 0
    je .quo_d
    VR1 0x5B | X0F, VEC0, edi
    VR1 0x5B | X0F, r12d, esi
    VRR 0x5E | X0F, r12d, VEC0
    VR1 0x5B | X0F | XF3, r12d, r12d
    jmp .r
.quo_d:
    ; double: separo lajur dulu, terus separo atasnya
    VR1 0xE6 | X0F | XF3, VEC0, edi
    VR1 0xE6 | X0F | XF3, r12d, esi
    VRR 0x5E | VX, r12d, VEC0
    VR1 0xE6 | VX, r12d, r12d
    ND rax, [rbx + N_B]
    cmp byte [rax + N_OP], O_VSPLAT
    jne .quo_b
    cmp word [rax + N_AUX], 0
    je .quo_a                       ; pembaginya sama semua: yang tadi masih ada
.quo_b:
    mov ecx, VEC0
    mov edx, edi
    call .top
    VR1 0xE6 | X0F | XF3, VEC0, VEC0
.quo_a:
    mov ecx, VEC0 + 1
    mov edx, esi
    call .top
    VR1 0xE6 | X0F | XF3, VEC0 + 1, VEC0 + 1
    VRR 0x5E | VX, VEC0 + 1, VEC0
    VR1 0xE6 | VX, VEC0 + 1, VEC0 + 1
    cmp dword [v_len], 0
    je .quo_16
    VR3 0x38 | X3A | X66, r12d, r12d, VEC0 + 1
    mov eax, 1
    call o1
    jmp .r
.quo_16:
    VRR 0x6C | VX, r12d, VEC0 + 1
    jmp .r
; separo atas register edx -> register ecx
.top:
    mov r8d, ecx
    cmp dword [v_len], 0
    je .top_16
    cmp edx, LOC_VMEM
    jae .top_mem
    push rdx
    call rm_reg
    pop rdx
    mov ecx, 0x39 | X3A | X66
    call vins1
    mov eax, 1
    jmp o1
.top_mem:
    push r8
    mov ecx, edx
    call rm_reg
    add dword [m_disp], 16
    pop rdx
    mov dword [v_len], 0
    mov ecx, 0x28 | X0F
%ifdef PAR
    call v_loose
%endif
    call vins1
    mov dword [v_len], 1
    ret
.top_16:
    mov ecx, edx
    push r8
    call rm_reg
    pop rdx
    mov dword [e_ilen], 1
    mov ecx, 0x70 | VX
    call vins1
    mov eax, 0xEE
    jmp o1

.mulh:
    mov r14d, 0xE4
    cmp r13d, 1
    je .bin
    cmp word [rbx + N_AUX], 0
    jne .bin
    ; lajur ganjil di xmm0, yang genap di tujuannya, terus separo atasnya dijahit
    VRI 0x70 | VX, VEC0, esi, 0xF5
    VRR 0xF4 | VX, VEC0, edi
    cmp dword [v_avx], 0
    jne .h_avx
    cmp edi, r12d
    jne .h_a
    mov edi, esi
    mov esi, r12d
.h_a:
    mov ecx, r12d
    mov edx, esi
    call v_mov
    VRR 0xF4 | VX, r12d, edi
    VRI 0x70 | VX, r12d, r12d, 0x0D
    VRI 0x70 | VX, VEC0, VEC0, 0x0D
    VRR 0x62 | VX, r12d, VEC0
    jmp .r
.h_avx:
    VR3 0xF4 | VX, r12d, esi, edi
    VRI 0x70 | VX, r12d, r12d, 0xF5
    VR3 0x02 | X3A | X66, r12d, r12d, VEC0
    mov eax, 0xAA
    call o1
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
    cmp dword [v_avx], 0
    jne .sh_go
    mov ecx, r12d
    mov edx, esi
    call v_mov
    mov esi, r12d
.sh_go:
    mov ecx, r12d
    mov edx, r14d
    mov r8d, [rbx + N_C]
    mov r9d, esi
    call v_shift_of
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
    cmp dword [v_avx], 0
    je .sel_sse
    cmp r14d, LOC_VMEM
    jb .sel_avx
    mov ecx, VEC0
    mov edx, r14d
    call v_mov
    mov r14d, VEC0
.sel_avx:
    mov dword [e_ilen], 1
    VR3 0x4C | X3A | X66, r12d, r14d, edi
    lea eax, [rsi - VEC0]
    shl eax, 4
    call o1
    jmp .r
.sel_sse:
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
    mov ecx, [rbx + N_B]
    call v_ismask
    jne .acc_ones
    ; isinya 0 / -1: dikali dirinya sendiri sama aja
    mov ecx, VEC0
    mov edx, edi
    call v_mov
    jmp .acc_mul
.acc_ones:
    VRR 0x75 | VX, VEC0, VEC0
.acc_mul:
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

    ; a + pasangan b * titipan (tile.asm), titipannya langsung dari memori
.pack:
    cmp word [rbx + N_AUX], PK_PMADD
    jne .not_pack
    mov ecx, [rbx + N_A]
    call v_loc
    mov esi, eax
    mov ecx, [rbx + N_B]
    call v_loc
    mov edi, eax
    cmp dword [v_avx], 0
    je .pack_copy
    cmp edi, LOC_VMEM
    jb .pack_mul
.pack_copy:
    mov ecx, VEC0
    mov edx, edi
    call v_mov
    mov edi, VEC0
.pack_mul:
    call pk_rm
    mov [v_src], edi
    mov edx, VEC0
    mov ecx, 0xF5 | VX
    call vins_go
    cmp dword [v_avx], 0
    je .pack_sse
    VR3 0xFE | VX, r12d, VEC0, esi
    jmp .r
.pack_sse:
    mov r14d, 0xFE | VX
    jmp .acc_go

.mm:
    movzx ecx, word [rbx + N_AUX]
    mov r15d, 1
    cmp dword [v_avx], 0
    je .mm_sse
    ; max -> min: bertanda 32 bit 3D -> 39, 16 bit EE -> EA, 8 bit 3C -> 38. ga bertanda 8 bit: DE -> DA
    mov r14d, 0x3D | X38
    test r13d, r13d
    jz .mm_op
    mov r14d, 0xEE | X0F
    cmp r13d, 1
    je .mm_op
    mov r14d, 0x3C | X38
    test ecx, 2
    jnz .mm_op
    mov r14d, 0xDE | X0F
    jmp .mm_op
.mm_sse:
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

.mix:
    movzx eax, word [rbx + N_AUX]
    cmp eax, MX_PERM
    je .mix_perm
    mov r14d, 0x20
    cmp eax, MX_LOW
    je .mix_low
    ; lajur terakhir a, terus b: separo atas a sama separo bawah b dulu, baru digeser satu lajur
    mov dword [e_ilen], 1
    VR3 0x46 | X3A | X66, VEC0, esi, edi
    mov eax, 0x21
    call o1
    cmp edi, LOC_VMEM
    jb .mix_go
    mov ecx, r12d
    mov edx, edi
    call v_mov
    mov edi, r12d
.mix_go:
    mov dword [e_ilen], 1
    VR3 0x0F | X3A | X66, r12d, edi, VEC0
    mov eax, 12
    call o1
    jmp .r
.mix_low:
    mov dword [e_ilen], 1
    VR3 0x46 | X3A | X66, r12d, esi, edi
    mov eax, r14d
    call o1
    jmp .r
.mix_perm:
    cmp edi, LOC_VMEM
    jb .mix_idx
    mov ecx, VEC0
    mov edx, edi
    call v_mov
    mov edi, VEC0
.mix_idx:
    VR3 0x36 | X38 | X66, r12d, edi, esi
    jmp .r

.rot:
    movzx r14d, word [rbx + N_AUX]
    cmp r14d, RT_LAST
    je .rot_last
    cmp r14d, RT_HALF
    je .rot_half
    cmp r14d, RT_UP
    jae .rot_up
    cmp r14d, RT_SHUF
    jae .rot_shuf
    cmp r14d, 16
    je .rot_16
    cmp r14d, 2
    jb .rot_1
    je .rot_2
    cmp r14d, 4
    je .rot_4
    VRI 0x70 | VX, r12d, esi, 0x4E
    jmp .r
.rot_shuf:
    and r14d, 0xFF
    VRI 0x70 | VX, r12d, esi, r14d
    jmp .r
.rot_up:
    and r14d, 0xFF
    mov ecx, esi
    call rm_reg
    mov [v_src], r12d
    mov edx, 7
    mov ecx, 0x73 | VX
    call vins_go
    mov eax, r14d
    call o1
    jmp .r
.rot_half:
    mov dword [e_ilen], 1
    VR3 0x46 | X3A | X66, r12d, esi, esi
    mov eax, 8
    call o1
    jmp .r
.rot_last:
    VRI 0x00 | X3A | XW | X66, r12d, esi, 0xFF
    VRI 0x70 | VX, r12d, r12d, 0xFF
    jmp .r
.rot_16:
    VRI 0x00 | X3A | XW | X66, r12d, esi, 0x4E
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
    jmp .rev_y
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
.rev_y:
    ; tadi baru dibalik per 16 byte
    cmp dword [v_len], 0
    je .r
    VRI 0x00 | X3A | XW | X66, r12d, r12d, 0x4E
    jmp .r

.sum:
    ND rax, [rbx + N_A]
    call v_size
    cmp dword [v_len], 0
    je .sum_16
    call .high
    VRR 0xFE | VX, VEC0, esi
    mov esi, VEC0
    VRI 0x70 | VX, VEC0 + 1, esi, 0x4E
    VRR 0xFE | VX, VEC0, VEC0 + 1
    jmp .sum_8
.sum_16:
    VRI 0x70 | VX, VEC0, esi, 0x4E
    VRR 0xFE | VX, VEC0, esi
.sum_8:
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
    mov rax, rcx
    call v_size
    cmp word [rbx + N_AUX], 2
    je .any
    mov eax, [v_len]
    mov dword [v_len], 0
    cmp word [rbx + N_AUX], 0
    jne .first
    test eax, eax
    jz .last_go
    call .high
    mov esi, VEC0
.last_go:
    test r13d, r13d
    jnz .last_n
    VRI 0x70 | VX, VEC0, esi, 0xFF
    jmp .to_reg
.any:
    ; ada lajur yang -1? pmovmskb
    call .gpr
    VR1 0xD7 | VX, r14d, esi
    mov dword [v_len], 0
    jmp .store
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
    call vins1
    jmp .store
; separo atas simd esi -> xmm0, sesudah ini tinggal 16 byte
.high:
    mov dword [v_len], 1
    mov ecx, VEC0
    call rm_reg
    mov edx, esi
    mov ecx, 0x39 | X3A | X66
    call vins1
    mov eax, 1
    call o1
    mov dword [v_len], 0
    ret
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
    GRR 0xBF | X0F, r14d, r14d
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
    GRR 0xBF | X0F, r14d, r14d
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
.root:
    ; akar satu angka: lewat float, pasti pas kalo a = kuadrat
    call .gpr
    mov dword [v_len], 0
    mov ecx, r14d
    mov edx, [rbx + N_A]
    call mov_rn
    VR1 0x2A | X0F | XF3, VEC0, r14d
    VR1 0x51 | X0F | XF3, VEC0, VEC0
    VR1 0x2C | X0F | XF3, r14d, VEC0
    jmp .store
; register biasa buat hasil -> r14d
.gpr:
    mov r14d, r12d
    cmp r12d, LOC_STACK
    jb .gpr_r
    mov r14d, SCRATCH
.gpr_r:
    ret

.splat:
    cmp word [rbx + N_AUX], VS_GET
    jb .sp_new
    mov ecx, [rbx + N_A]
    call v_loc
    mov edx, eax
    mov ecx, r12d
    call v_mov
    jmp .r
.sp_new:
    cmp r12d, LOC_VMEM
    jb .sp_go
    mov r12d, VEC0
.sp_go:
    cmp r13d, 3
    je .sp_double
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
    call .short
    VR1 0x6E | VX, r12d, SCRATCH
    call .full
    cmp dword [v_avx], 0
    je .sp_all
    VR1 0x58 | X38 | X66, r12d, r12d
    jmp .sp_iota
.sp_zero:
    VRR 0xEF | VX, r12d, r12d
    jmp .sp_iota
.sp_ones:
    VRR 0x76 | VX, r12d, r12d
    jmp .sp_iota
.sp_double:
    mov ecx, [rbx + N_A]
    ND rax, ecx
    cmp byte [rax + N_OP], O_FCONST
    jne .sp_dv
    mov edx, [rax + N_C]
    or edx, [rax + N_D]
    test edx, edx
    jz .sp_zero
.sp_dv:
    cmp dword [v_avx], 0
    je .sp_dsse
    call f_rm
    mov ecx, 0x19 | X38 | X66       ; vbroadcastsd. yang 16 byte: vmovddup
    cmp dword [v_len], 0
    jne .sp_dgo
    mov ecx, 0x12 | X0F | XF2
.sp_dgo:
    mov edx, r12d
    call vins1
    jmp .sp_iota
.sp_dsse:
    mov edx, ecx
    mov ecx, r12d
    call f_get
    VRR 0x14 | VX, r12d, r12d
    jmp .sp_iota
; instruksi movd ga punya bentuk 32 byte
.short:
    mov eax, [v_len]
    mov [L(0) + 8], eax
    mov dword [v_len], 0
    ret
.full:
    mov eax, [L(0) + 8]
    mov [v_len], eax
    ret
.sp_var:
    call .short
    mov ecx, [rbx + N_A]
    call rm_node
    mov edx, r12d
    mov ecx, 0x6E | VX
    call vins1
    call .full
    cmp dword [v_avx], 0
    je .sp_sse
    ; 32 bit: 58, 16 bit: 79, 8 bit: 78
    mov r14d, 0x58 | X38 | X66
    test r13d, r13d
    jz .sp_cast
    mov r14d, 0x7A | X38 | X66
    sub r14d, r13d
.sp_cast:
    VR1 r14d, r12d, r12d
    jmp .sp_iota
.sp_sse:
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
    jne .sp_add
    mov ecx, [rbx + N_LOC]
    cmp ecx, LOC_VMEM
    jb .r
    call rm_reg
    mov edx, VEC0
    mov ecx, 0x29 | X0F
%ifdef PAR
    call v_loose
%endif
    call vins1
    jmp .r
.sp_add:
    ; + 0 1 2 3 ..
    mov rcx, [av_ptr]
    sub rcx, [g_image]
    add ecx, av_iota - av_probe + IMG_VA
    call rm_abs
    cmp dword [v_avx], 0
    je .io_sse
    mov ecx, 0x10 | X0F
    cmp r13d, 2
    je .io_avx
    mov ecx, 0x30 | X38 | X66
    cmp r13d, 1
    je .io_avx
    inc ecx
.io_avx:
    mov edx, VEC0
    call vins1
    jmp .io_add
.io_sse:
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
.io_add:
    mov r14d, 0xFE | VX
    cmp word [rbx + N_AUX], 1
    je .io_op
    mov r14d, 0xFA | VX
.io_op:
    sub r14d, r13d
    VRR r14d, r12d, VEC0
    jmp .r

    ; index tiap lajur beda: vpgatherdd, topengnya xmm0. elemen yang sempit dibaca 4 byte juga,
    ; mulai dari sebelum elemennya, terus digeser turun
.far:
    mov esi, [rcx + N_LOC]
    cmp esi, LOC_VMEM
    jb .far_go
    mov edx, esi
    mov esi, VEC0 + 1
    mov ecx, esi
    call v_mov
.far_go:
    VR3 0x76 | VX, VEC0, VEC0, VEC0
    mov ecx, [rbx + N_C]
    call el_size
    mov edi, eax
    mov ecx, [rbx + N_C]
    call var_va
    mov r8d, [rbx + N_D]
    dec r8d
    imul r8d, edi
    add r8d, eax
    add r8d, edi
    sub r8d, 4
    mov eax, edi
    call bit_size
    mov edx, eax
    mov ecx, esi
    call rm_idx
    mov dword [v_src], VEC0
    mov edx, r12d
    mov ecx, 0x90 | X38 | X66 | XV
    call ins
    cmp edi, 4
    je .r
    mov eax, [rbx + N_C]
    mov rcx, [av_range]
    mov eax, [rcx + rax * 8]
    shr eax, 31
    lea edx, [rax * 2 + 2]
    mov r8d, 4
    sub r8d, edi
    shl r8d, 3
    mov ecx, r12d
    call v_shift
    jmp .r

.load:
    mov ecx, [rbx + N_A]
    add rcx, [ir]
    test byte [rcx + N_FL], FL_VEC
    jnz .far
    cmp word [rbx + N_AUX], LD_AHEAD
    jne .ld_near
    ; prefetcht0
    mov ecx, [rbx + N_C]
    call el_size
    mov ecx, eax
    mov eax, LD_BYTES
    xor edx, edx
    div ecx
    mov esi, eax
    add [rbx + N_D], esi
    mov rcx, rbx
    call rm_elem
    mov ecx, 0x18 | X0F
    mov edx, 1
    call ins
    sub [rbx + N_D], esi
.ld_near:
    mov rcx, rbx
    call rm_elem
    cmp word [rbx + N_AUX], 1
    je .ld_all
    mov r14d, r13d
    mov ecx, 0x10 | X0F
    cmp r13d, 3
    je .ld_go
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
    cmp dword [v_avx], 0
    jne .ld_avx
    mov ecx, 0x7E | X0F | XF3
    cmp eax, 1
    je .ld_go
    mov ecx, 0x6E | VX
.ld_go:
    mov edx, r12d
    call vins1
    cmp r14d, r13d
    je .r
    mov eax, [rbx + N_C]
    mov rcx, [av_range]
    mov eax, [rcx + rax * 8]
    shr eax, 31
    mov r9d, eax
    mov ecx, r12d
    mov edx, r14d
    mov r8d, r13d
    call v_widen
    jmp .r
.ld_avx:
    ; dibaca sekalian dilebarin: 8 -> 16 (30), 8 -> 32 (31), 16 -> 32 (33). yang bertanda 20, 21, 23
    mov ecx, 0x33 | X38 | X66
    cmp r14d, 1
    je .ld_sign
    mov ecx, 0x30 | X38 | X66
    cmp eax, 1
    je .ld_sign
    inc ecx
.ld_sign:
    mov eax, [rbx + N_C]
    mov rdx, [av_range]
    cmp dword [rdx + rax * 8], 0
    jge .ld_put
    sub ecx, 0x10
.ld_put:
    mov edx, r12d
    call vins1
.r:
    ENDF
    ; satu elemen buat semua lajur
.ld_all:
    mov edx, r12d
    cmp dword [v_avx], 0
    je .ld_sse
    mov ecx, 0x58 | X38 | X66
    cmp r13d, 3
    jne .ld_ins
    mov ecx, 0x19 | X38 | X66       ; yang 16 byte: movddup
    cmp dword [v_len], 0
    jne .ld_ins
    mov ecx, 0x12 | X0F | XF2
.ld_ins:
    call vins1
    jmp .r
.ld_sse:
    mov ecx, 0x6E | VX
    cmp r13d, 3
    jne .ld_sgo
    mov ecx, 0x10 | X0F | XF2
.ld_sgo:
    call vins1
    cmp r13d, 3
    je .ld_sdup
    VRI 0x70 | VX, r12d, r12d, 0
    jmp .r
.ld_sdup:
    VRR 0x14 | VX, r12d, r12d
    jmp .r

; node simd rcx (double) ada yang nol? hasilnya di flag: nz kalo ada. SCRATCH rusak
FUNC v_zero_lane
    mov r12d, [rcx + N_LOC]
    mov rax, rcx
    call v_size
    VRR 0x57 | X0F, VEC0, VEC0
    mov dword [e_ilen], 1
    VRR 0xC2 | VX, VEC0, r12d
    xor eax, eax
    call o1
    VR1 0x50 | VX, SCRATCH, VEC0
    mov dword [v_len], 0
    mov ecx, SCRATCH
    call rm_reg
    mov edx, SCRATCH
    mov ecx, 0x85
    call ins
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

; node simd ecx tiap lajurnya pasti 0 / -1? z kalo iya
v_ismask:
    add rcx, [ir]
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_CMP
    je .r
    cmp eax, O_AND
    je .two
    cmp eax, O_OR
    jne .r
.two:
    push rcx
    push rcx
    mov ecx, [rcx + N_A]
    call v_ismask
    pop rcx
    pop rcx
    jne .r
    mov ecx, [rcx + N_B]
    jmp v_ismask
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
    mov r9d, ecx
; sama, tapi asalnya register r9d (yang beda dari ecx cuma boleh di avx)
v_shift_of:
    push rcx
    push rdx
    push r8
    mov ecx, r9d
    call rm_reg
    pop r8
    pop rdx
    pop rax
    push r8
    mov [v_src], eax
    mov ecx, 0x72 | VX
    sub ecx, r13d
    call vins_go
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
    mov rax, rbx
    call v_size
    mov ecx, [rbx + N_B]
    call v_loc
    mov esi, eax
    cmp esi, LOC_VMEM
    jb .val
    mov edx, esi
    mov esi, VEC0
    mov ecx, esi
    call v_mov
.val:
    movzx r13d, byte [rbx + N_FL]
    shr r13d, 2
    and r13d, 3
    mov r15d, 0x11 | X0F
    cmp r13d, 3
    je .go
    mov ecx, [rbx + N_C]
    call el_size
    shr eax, 1
    mov ecx, 2
    sub ecx, eax
    mov r14d, ecx                   ; lajur di memori
    cmp r14d, r13d
    je .go
    cmp dword [v_avx], 0
    jne .avx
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
    call vins1
    ENDF
.avx:
    ; hasil pack berantakan per 16 byte: dirapihin pakai vpermq, sisanya cukup 16 byte
    mov r12d, [v_len]
    test r13d, r13d
    jnz .avx_8
    VR3 0x6B | VX, VEC0, esi, esi
    call .tidy
    mov esi, VEC0
    cmp r14d, 1
    je .avx_go
    call .pack
    mov r15d, 0x7E | VX
    test r12d, r12d
    jz .go
    mov r15d, 0xD6 | VX
    jmp .go
.avx_8:
    call .pack_op
    mov r15d, ecx
    VR3 r15d, VEC0, esi, esi
    mov r15d, 0x11 | X0F
    call .tidy
    mov esi, VEC0
.avx_go:
    ; lebarnya separo: 16 byte kalo tadinya 32, 8 byte kalo tadinya 16
    test r12d, r12d
    jnz .go
    mov r15d, 0xD6 | VX
    jmp .go
.tidy:
    test r12d, r12d
    jz .t_r
    VRI 0x00 | X3A | XW | X66, VEC0, VEC0, 0x08
    mov dword [v_len], 0
.t_r:
    ret
; ecx = opcode pack 16 -> 8
.pack_op:
    mov eax, [rbx + N_C]
    mov rcx, [av_range]
    cmp dword [rcx + rax * 8], 0
    mov ecx, 0x67 | VX
    jge .po_r
    mov ecx, 0x63 | VX
.po_r:
    ret
.pack:
    call .pack_op
    push rcx
    push rcx
    mov ecx, VEC0
    call rm_reg
    pop rcx
    pop rcx
    mov edx, VEC0
    jmp vins

; register yang rusak pas node simd rbx dihitung
v_info:
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_VSUM
    je .x1
    cmp eax, O_VSPLAT
    je .splat
    cmp eax, O_VQUO
    je .quo
    cmp eax, O_LOAD
    je .load
    cmp eax, O_MUL
    jne .r
    test byte [rbx + N_FL], FL_L16
    jnz .r
    cmp dword [v_avx], 0
    jne .r
    mov eax, [rbx + N_A]
    mov ecx, [rbx + N_B]
    call v_small
    jz .r
.x1:
    mov dword [ci_first], 1 << (VEC0 + 1)
    ret
.quo:
    cmp word [rbx + N_AUX], 0
    jne .r
    mov dword [ci_flag], CI_EARLY
    jmp .x1
.load:
    mov ecx, [rbx + N_A]
    add rcx, [ir]
    test byte [rcx + N_FL], FL_VEC
    jz w_info
    mov dword [ci_flag], CI_EARLY
    jmp .x1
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

; ---- nyari di array

; node pencarian rbx: elemen a + d dan seterusnya (atau mundur) dicek 16 byte sekaligus, sampai ada yang
; kena atau indexnya keluar array. yang kebaca kelebihan paling jauh 16 byte dari ujung array.
; xmm1 = b di semua lajur, eax = lajur mana aja yang kena
FUNC c_find, 24
    mov ecx, [rbx + N_C]
    call el_size
    call bit_size
    mov r14d, eax                   ; log2 byte per elemen
    mov ecx, eax
    mov eax, 16
    shr eax, cl
    mov r15d, eax                   ; elemen per 16 byte
    mov dword [v_len], 0
    ; b disebar
    mov eax, [rbx + N_B]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .b_node
    mov edx, [rcx + N_LO]
    xor ecx, ecx
    call mov_ri
    xor ecx, ecx
    call rm_reg
    jmp .b_go
.b_node:
    mov ecx, eax
    call rm_node
.b_go:
    mov edx, VEC0 + 1
    mov ecx, 0x6E | VX
    call vins1
    cmp r14d, 1
    ja .b_32
    je .b_16
    VRR 0x60 | VX, VEC0 + 1, VEC0 + 1
.b_16:
    VRI 0x70 | X0F | XF2, VEC0 + 1, VEC0 + 1, 0
.b_32:
    VRI 0x70 | VX, VEC0 + 1, VEC0 + 1, 0
    ; mulai dari mana. hasilnya di stack: dipegang di eax dulu
    mov r12d, [rbx + N_LOC]
    cmp r12d, LOC_STACK
    jb .k_reg
    mov r12d, SCRATCH
.k_reg:
    mov edi, [rbx + N_A]
    mov edx, [rbx + N_D]
    test edi, edi
    jz .k_num
    ND rcx, edi
    cmp byte [rcx + N_OP], O_CONST
    jne .k_var
    add edx, [rcx + N_LO]
.k_num:
    mov ecx, r12d
    call mov_ri
    jmp .k_ok
.k_var:
    mov ecx, [rcx + N_LOC]
    cmp ecx, LOC_STACK
    jae .k_mem
    test edx, edx
    jz .k_mem
    call rm_base
    mov edx, r12d
    mov ecx, 0x8D
    call ins
    jmp .k_ok
.k_mem:
    mov ecx, r12d
    mov edx, edi
    call mov_rn
    mov edx, [rbx + N_D]
    test edx, edx
    jz .k_ok
    push rdx
    mov ecx, r12d
    call rm_reg
    pop rdx
    xor ecx, ecx
    call alu_mi
.k_ok:
    call .keep
    call new_label
    mov [L(0)], eax                 ; ulang
    call new_label
    mov [L(4)], eax                 ; kena
    call new_label
    mov [L(8)], eax                 ; selesai
    mov ecx, [L(0)]
    call put_label
    ; xmm0 = 16 byte mulai (atau berakhir) di elemen r12
    mov ecx, [rbx + N_C]
    call var_va
    mov edx, -1
    test word [rbx + N_AUX], FIND_BACK
    jz .addr
    sub edx, r15d
    inc edx
.addr:
    mov ecx, r14d
    shl edx, cl
    lea r8d, [rax + rdx]
    mov ecx, r12d
    mov edx, r14d
    test edx, edx
    jnz .scaled
    mov edx, r8d
    call rm_base
    jmp .read
.scaled:
    call rm_idx
.read:
    mov edx, VEC0
    mov ecx, 0x6F | X0F | XF3
    call vins1
    ; bandingin. esi = 1 kalo yang didapet kebalikannya
    movzx eax, word [rbx + N_AUX]
    shr eax, 8
    and eax, 7
    mov edi, eax
    mov esi, eax
    and esi, 1                      ; NE GE GT: kebalikan EQ LT LE
    cmp eax, C_NE
    jbe .eq
    ; byte tanpa tanda ga punya "lebih besar": pakai min / max
    cmp r14d, 0
    jne .signed
    mov ecx, [rbx + N_C]
    mov rax, [av_range]
    cmp dword [rax + rcx * 8], 0
    jl .signed
    mov ecx, 0xDA | VX              ; min(a, b) = b: a >= b
    cmp edi, C_GE
    jbe .uns
    mov ecx, 0xDE | VX              ; max(a, b) = b: a <= b
.uns:
    push rcx
    mov ecx, VEC0 + 1
    call rm_reg
    pop rcx
    mov edx, VEC0
    call vins
    cmp edi, C_GE
    ja .eq
    xor esi, 1                      ; LT GE: yang didapet GE
.eq:
    mov ecx, 0x74 | VX
    add ecx, r14d
    jmp .by_b
.signed:
    cmp edi, C_GE
    jbe .less
    xor esi, 1                      ; LE GT: yang didapet GT
    mov ecx, 0x64 | VX
    add ecx, r14d
.by_b:
    push rcx
    mov ecx, VEC0 + 1
    call rm_reg
    pop rcx
    mov edx, VEC0
    call vins
    mov edi, VEC0
    jmp .mask
.less:
    ; a < b = b > a
    mov ecx, VEC0 + 2
    mov edx, VEC0 + 1
    call v_mov
    mov dword [v_len], 0
    mov ecx, VEC0
    call rm_reg
    mov edx, VEC0 + 2
    mov ecx, 0x64 | VX
    add ecx, r14d
    call vins
    mov edi, VEC0 + 2
.mask:
    ; satu bit per byte, atau per elemen kalo elemennya 4 byte
    mov ecx, edi
    call rm_reg
    xor edx, edx
    mov ecx, 0xD7 | VX
    cmp r14d, 2
    jne .mask_go
    mov ecx, 0x50 | X0F
.mask_go:
    call vins1
    xor ecx, ecx
    call rm_reg
    test esi, esi
    jz .test
    cmp r14d, 2
    je .flip_4
    mov eax, 0x35                   ; xor eax, 0xFFFF
    call o1
    mov eax, 0xFFFF
    call o4
    jmp .hit
.flip_4:
    mov edx, 15
    mov ecx, 6
    call alu_mi
    jmp .hit
.test:
    xor edx, edx
    mov ecx, 0x85
    call ins
.hit:
    mov ecx, [L(4)]
    mov eax, C_NE
    call c_jcc
    ; ga ada: geser. masih di dalam array?
    cmp dword [rbx + N_LOC], LOC_STACK
    jb .step
    mov rcx, rbx
    sub rcx, [ir]
    mov edx, ecx
    mov ecx, SCRATCH
    call mov_rn
.step:
    mov ecx, r12d
    call rm_reg
    xor ecx, ecx
    test word [rbx + N_AUX], FIND_BACK
    jz .step_go
    mov ecx, 5
.step_go:
    mov edx, r15d
    call alu_mi
    call .keep
    mov ecx, r12d
    call rm_reg
    mov eax, C_LE
    mov edx, [rbx + N_C]
    VARP rdx, edx
    mov edx, [rdx + VR_ALEN]
    test word [rbx + N_AUX], FIND_BACK
    jz .step_end
    mov edx, 1
    mov eax, C_GE
.step_end:
    push rax
    mov ecx, 7
    call alu_mi
    pop rax
    mov ecx, [L(0)]
    call c_jcc
    mov ecx, [L(8)]
    call c_jmp
    ; ada: bit paling bawah (mundur: paling atas) itu elemennya
    mov ecx, [L(4)]
    call put_label
    xor ecx, ecx
    call rm_reg
    xor edx, edx
    mov ecx, 0xBC | X0F
    test word [rbx + N_AUX], FIND_BACK
    jz .scan
    inc ecx
.scan:
    call ins
    cmp r14d, 1
    jne .add
    xor ecx, ecx
    mov edx, 5
    mov r8d, 1
    call sh_ri
.add:
    mov rcx, rbx
    sub rcx, [ir]
    call rm_node
    xor edx, edx
    mov ecx, 0x01
    call ins
    test word [rbx + N_AUX], FIND_BACK
    jz .done
    mov rcx, rbx
    sub rcx, [ir]
    call rm_node
    lea edx, [r15 - 1]
    mov ecx, 5
    call alu_mi
.done:
    mov ecx, [L(8)]
    call put_label
    ENDF
; index di eax yang tempatnya di stack: simpen
.keep:
    cmp dword [rbx + N_LOC], LOC_STACK
    jb .keep_r
    mov rcx, rbx
    sub rcx, [ir]
    call rm_node
    mov edx, SCRATCH
    mov ecx, 0x89
    jmp ins
.keep_r:
    ret
