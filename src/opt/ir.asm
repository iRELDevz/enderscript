; inti optimizer: tiap nilai dibikin lewat mk, yang sekalian ngitung konstanta,
; nyederhanain, nyatuin ekspresi kembar, dan mindahin yang tetap ke luar loop.

%define HASH_SIZE 16384

BSS
ir      resq 1          ; arena node yang lagi diisi
irx     resq 1          ; arena lama (sumber pas nyalin)
ir_cap  resq 1
ir_top  resd 1
ins_at  resd 1          ; node baru disisipin sebelum node ini
rg_cur  resd 1
rg_root resd 1
rg_last resd 1          ; yang barusan ditutup
mk_lo   resd 1
mk_hi   resd 1
mk_pi   resd 1
mk_ctx  resd 1
rl      resd 1
rh      resd 1
ver_no  resd 1
dead    resd 1          ; 1 = kode sesudah break / continue
av_ver  resq 1          ; per variabel: versi isi array
av_rg   resq 1          ; region tempat versi itu mulai
fw_ver  resq 1          ; simpanan terakhir ke array itu: versi sesudahnya, index, angka, nilai
fw_idx  resq 1
fw_d    resq 1
fw_val  resq 1
fw_old  resq 1          ; simpanan sebelum yang terakhir itu, 16 byte tiap array: versi, index, angka, nilai
av_sz   resq 1          ; byte per elemen
hash    resd HASH_SIZE
ff_val  resd 2          ; hasil hitungan pecahan pas compile
CODE

%define H_FIRST 64
%define H_LAST  128
%define H_ROOT  192

RODATA
s_too_large db "program too large", 0
CODE_AFTER_RODATA

too_large:
    lea rcx, [s_too_large]
    call fatal

; mulai arena kosong: kepala, ekor, region paling luar
ir_reset:
    mov dword [ir_top], H_FIRST
    mov dword [ins_at], 0
    mov ecx, 0
    call nd_raw
    mov dword [rax + N_NEXT], H_LAST
    mov ecx, O_END
    call nd_raw
    mov dword [rax + N_PREV], H_FIRST
    mov dword [rax + N_RG], H_ROOT
    mov ecx, 0
    call nd_raw
    mov byte [rax + RG_OPEN], 1
    mov dword [rax + RG_ELSE], 0
    mov dword [rg_cur], H_ROOT
    mov dword [rg_root], H_ROOT
    mov dword [rg_last], H_ROOT
    mov dword [ins_at], H_LAST
    mov dword [ver_no], 1
    mov dword [dead], 0
    lea rax, [hash]
    mov ecx, HASH_SIZE
.h:
    mov dword [rax], 0
    add rax, 4
    dec ecx
    jnz .h
    mov rcx, [av_ver]
    mov rdx, [g_nvars]
    shl rdx, 2
    call mem_zero
    mov rcx, [av_rg]
    mov rdx, [g_nvars]
    shl rdx, 2
    call mem_zero
    mov rcx, [fw_ver]
    mov rdx, [g_nvars]
    shl rdx, 2
    call mem_zero
    ret

; ecx = op. node kosong yang belum masuk daftar. balik rax = alamat, edx = nomor
nd_raw:
    mov edx, [ir_top]
    mov eax, edx
    add eax, N_SIZE
    cmp rax, [ir_cap]
    ja too_large
    mov [ir_top], eax
    mov eax, edx
    add rax, [ir]
    ZERO8 rax
    ZERO8 rax + 8
    ZERO8 rax + 16
    ZERO8 rax + 24
    ZERO8 rax + 32
    ZERO8 rax + 40
    ZERO8 rax + 48
    ZERO8 rax + 56
    mov [rax + N_OP], cl
    mov dword [rax + N_LO], INT_MIN
    mov dword [rax + N_HI], INT_MAX
    ret

; ecx = jumlah byte -> rax = tempat kosong di arena (isinya nol)
ir_bytes:
    push rbx
    push rsi
    mov ebx, [ir_top]
    lea esi, [ebx + ecx + 63]
    and esi, -64
    cmp rsi, [ir_cap]
    ja too_large
    mov [ir_top], esi
    mov edx, esi
    sub edx, ebx
    mov ecx, ebx
    add rcx, [ir]
    push rcx
    call mem_zero
    pop rax
    pop rsi
    pop rbx
    ret

; ecx = op. node baru di posisi sekarang. balik rax = alamat, edx = nomor
nd_new:
    call nd_raw
    mov ecx, [rg_cur]
    mov [rax + N_RG], ecx
; masukin node rax/edx ke daftar sebelum [ins_at]
nd_link:
    mov r8d, [ins_at]
    mov [rax + N_NEXT], r8d
    add r8, [ir]
    mov ecx, [r8 + N_PREV]
    mov [rax + N_PREV], ecx
    mov [r8 + N_PREV], edx
    add rcx, [ir]
    mov [rcx + N_NEXT], edx
    ret

; ecx = angka -> eax = node konstanta
mk_const:
    push rbx
    push rsi
    mov ebx, ecx
    imul ecx, ecx, 0x9E3779B1
    shr ecx, 18
    lea rsi, [hash]
    lea rsi, [rsi + rcx * 4]
    mov eax, [rsi]
.find:
    test eax, eax
    jz .new
    mov ecx, eax
    add rcx, [ir]
    cmp byte [rcx + N_OP], O_CONST
    jne .step
    cmp [rcx + N_LO], ebx
    je .r
.step:
    mov eax, [rcx + N_MAP]
    jmp .find
.new:
    mov ecx, O_CONST
    call nd_raw
    mov [rax + N_LO], ebx
    mov [rax + N_HI], ebx
    mov ecx, [rsi]
    mov [rax + N_MAP], ecx
    mov [rsi], edx
    call nd_first
    mov eax, edx
.r:
    pop rsi
    pop rbx
    ret

; edx:ecx = isi double -> eax = node konstanta pecahan
mk_fconst:
    push rbx
    push rsi
    push rdi
    push rdi
    mov ebx, ecx
    mov edi, edx
    imul ecx, ecx, 0x9E3779B1
    add ecx, edx
    imul ecx, ecx, 0x85EBCA6B
    shr ecx, 18
    lea rsi, [hash]
    lea rsi, [rsi + rcx * 4]
    mov eax, [rsi]
.find:
    test eax, eax
    jz .new
    mov ecx, eax
    add rcx, [ir]
    cmp byte [rcx + N_OP], O_FCONST
    jne .step
    cmp [rcx + N_C], ebx
    jne .step
    cmp [rcx + N_D], edi
    je .r
.step:
    mov eax, [rcx + N_MAP]
    jmp .find
.new:
    mov ecx, O_FCONST
    call nd_raw
    mov [rax + N_C], ebx
    mov [rax + N_D], edi
    mov byte [rax + N_FL], FL_FLT
    mov ecx, [rsi]
    mov [rax + N_MAP], ecx
    mov [rsi], edx
    call nd_first
    mov eax, edx
.r:
    pop rdi
    pop rdi
    pop rsi
    pop rbx
    ret

; node eax dijadiin pecahan kalo belum
to_flt:
    ND rcx, eax
    mov edx, eax
    IS_FLT rcx
    mov eax, edx
    je .r
    MK O_I2F, eax, 0, 0
.r:
    ret

; nilai eax mau ditaruh di variabel ecx: int buat variabel float dijadiin pecahan
fit_var:
    VARP rdx, ecx
    cmp word [rdx + VR_TYPE], TY_FLOAT
    je to_flt
    ret

; node eax isinya nol, dan variabelnya emang mulai dari itu? z kalo iya. eax tetep
is_blank:
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    je .int
    cmp byte [rcx + N_OP], O_FCONST
    jne .r
    mov edx, [rcx + N_C]
    or edx, [rcx + N_D]
    test edx, edx
    ret
.int:
    cmp dword [rcx + N_LO], 0
.r:
    ret

; taruh node rax/edx paling depan (konstanta sama isi awal variabel)
nd_first:
    mov dword [rax + N_RG], H_ROOT
    push qword [ins_at]
    mov ecx, H_FIRST
    add rcx, [ir]
    mov ecx, [rcx + N_NEXT]
    mov [ins_at], ecx
    call nd_link
    pop rcx
    mov [ins_at], ecx
    ret

; jangkauan [rl, rh] = seluruh int
%macro FULL 0
    mov dword [rl], INT_MIN
    mov dword [rh], INT_MAX
%endmacro

; hitung [rl, rh] buat op r12d dengan operand rsi = a, rdi = b (alamat node), r15d = c, ebx = aux
range_of:
    cmp r12d, O_FCMP
    je .bool
    cmp r12d, O_ADD
    je .add
    cmp r12d, O_SUB
    je .sub
    cmp r12d, O_MUL
    je .mul
    cmp r12d, O_CMP
    je .bool
    cmp r12d, O_SEL
    je .sel
    cmp r12d, O_AND
    je .and
    cmp r12d, O_OR
    je .or
    cmp r12d, O_XOR
    je .or
    cmp r12d, O_MOD
    je .mod
    cmp r12d, O_DIV
    je .div
    cmp r12d, O_SHR
    je .shr
    cmp r12d, O_SAR
    je .sar
    cmp r12d, O_SHL
    je .shl
    cmp r12d, O_NEG
    je .neg
    cmp r12d, O_LOAD
    je .load
    cmp r12d, O_SQRT
    je .sqrt
    cmp r12d, O_GCD
    je .gcd
.full:
    FULL
    ret
.gcd:
    cmp ebx, SH_L
    je .full
    jb .gcd_go
    cmp ebx, SH_DIV
    jae .udiv
    ; digeser ke kanan: makin deket ke nol, atau ke -1
    mov eax, [rsi + N_LO]
    mov edx, [rsi + N_HI]
    cmp ebx, SH_U
    jne .sh_lo
    cmp eax, 0
    jl .full
.sh_lo:
    cmp eax, 0
    jle .sh_hi
    xor eax, eax
.sh_hi:
    cmp edx, -1
    jge .set
    mov edx, -1
    jmp .set
.udiv:
    ; pembaginya di bawah 2147483648: sisanya kurang dari itu, hasil baginya paling banyak separo
    mov eax, [rdi + N_LO]
    cmp eax, 0
    jl .full
    mov edx, [rdi + N_HI]
    dec edx
    cmp ebx, SH_MOD
    je .udiv_hi
    cmp eax, 2
    jl .full
    mov edx, INT_MAX
.udiv_hi:
    xor eax, eax
    test edx, edx
    jns .set
    xor edx, edx
    jmp .set
.gcd_go:
    ; nol cuma kalo dua-duanya nol
    mov eax, [rsi + N_LO]
    or eax, [rdi + N_LO]
    test eax, eax
    js .full
    jz .gcd_hi
    mov eax, 1
.gcd_hi:
    mov edx, [rsi + N_HI]
    cmp edx, [rdi + N_HI]
    jge .set
    mov edx, [rdi + N_HI]
    jmp .set
.sqrt:
    mov ecx, [rsi + N_LO]
    test ecx, ecx
    js .full
    call isqrt
    push rdx
    mov ecx, [rsi + N_HI]
    call isqrt
    pop rax
    inc edx
    jmp .set
.add:
    mov eax, [rsi + N_LO]
    add eax, [rdi + N_LO]
    jo .full
    mov edx, [rsi + N_HI]
    add edx, [rdi + N_HI]
    jo .full
.set:
    mov [rl], eax
    mov [rh], edx
    ret
.sub:
    mov eax, [rsi + N_LO]
    sub eax, [rdi + N_HI]
    jo .full
    mov edx, [rsi + N_HI]
    sub edx, [rdi + N_LO]
    jo .full
    jmp .set
.neg:
    mov eax, [rsi + N_HI]
    neg eax
    mov edx, [rsi + N_LO]
    cmp edx, INT_MIN
    je .full
    neg edx
    jmp .set
.bool:
    xor eax, eax
    mov edx, 1
    jmp .set
.sel:
    mov ecx, r15d
    add rcx, [ir]
    mov eax, [rdi + N_LO]
    cmp eax, [rcx + N_LO]
    jle .sel_lo
    mov eax, [rcx + N_LO]
.sel_lo:
    mov edx, [rdi + N_HI]
    cmp edx, [rcx + N_HI]
    jge .set
    mov edx, [rcx + N_HI]
    jmp .set
.mul:
    mov eax, [rsi + N_LO]
    mov ecx, [rdi + N_LO]
    IMULO eax, ecx, .full
    mov r8d, eax
    mov r9d, eax
    mov eax, [rsi + N_LO]
    mov ecx, [rdi + N_HI]
    IMULO eax, ecx, .full
    call .hull
    mov eax, [rsi + N_HI]
    mov ecx, [rdi + N_LO]
    IMULO eax, ecx, .full
    call .hull
    mov eax, [rsi + N_HI]
    mov ecx, [rdi + N_HI]
    IMULO eax, ecx, .full
    call .hull
    mov eax, r8d
    mov edx, r9d
    ; kuadrat ga pernah minus
    cmp rsi, rdi
    jne .set
    test eax, eax
    jns .set
    xor eax, eax
    jmp .set
.hull:
    cmp eax, r8d
    jge .h1
    mov r8d, eax
.h1:
    cmp eax, r9d
    jle .h2
    mov r9d, eax
.h2:
    ret
.and:
    ; salah satu >= 0: hasilnya di antara 0 dan yang itu
    mov edx, INT_MAX
    cmp dword [rsi + N_LO], 0
    jl .and_b
    mov edx, [rsi + N_HI]
    cmp dword [rdi + N_LO], 0
    jl .and_set
    cmp edx, [rdi + N_HI]
    jle .and_set
.and_bh:
    mov edx, [rdi + N_HI]
.and_set:
    xor eax, eax
    jmp .set
.and_b:
    cmp dword [rdi + N_LO], 0
    jl .full
    jmp .and_bh
.or:
    ; dua-duanya >= 0: paling besar 2^k - 1
    cmp dword [rsi + N_LO], 0
    jl .full
    cmp dword [rdi + N_LO], 0
    jl .full
    mov edx, [rsi + N_HI]
    or edx, [rdi + N_HI]
    call mask_up
    xor eax, eax
    jmp .set
.mod:
    ; |hasil| < |b|, tandanya ikut a
    call .abs_b
    test ecx, ecx
    jz .full
    dec ecx
    mov eax, ecx
    neg eax
    mov edx, ecx
    cmp [rsi + N_LO], eax
    jle .mod_lo
    mov eax, [rsi + N_LO]
    cmp eax, 0
    jle .mod_lo
    xor eax, eax
.mod_lo:
    cmp [rsi + N_HI], edx
    jge .set
    mov edx, [rsi + N_HI]
    cmp edx, 0
    jge .set
    xor edx, edx
    jmp .set
; ecx = nilai mutlak b yang paling besar (0 = ga tau)
.abs_b:
    mov eax, [rdi + N_LO]
    cmp eax, INT_MIN
    je .abs_no
    test eax, eax
    jns .abs_1
    neg eax
.abs_1:
    mov ecx, [rdi + N_HI]
    test ecx, ecx
    jns .abs_2
    neg ecx
.abs_2:
    cmp ecx, eax
    jge .abs_r
    mov ecx, eax
.abs_r:
    ret
.abs_no:
    xor ecx, ecx
    ret
.div:
    ; pembagi pasti positif: ujung dibagi ujung
    cmp dword [rdi + N_LO], 1
    jl .div_any
    mov eax, [rsi + N_LO]
    mov r8d, [rdi + N_LO]
    test eax, eax
    js .div_lo
    mov r8d, [rdi + N_HI]
.div_lo:
    cdq
    idiv r8d
    mov r9d, eax
    mov eax, [rsi + N_HI]
    mov r8d, [rdi + N_LO]
    test eax, eax
    jns .div_hi
    mov r8d, [rdi + N_HI]
.div_hi:
    cdq
    idiv r8d
    mov edx, eax
    mov eax, r9d
    jmp .set
.div_any:
    mov eax, [rsi + N_LO]
    cmp eax, INT_MIN
    je .full
    neg eax
    mov edx, [rsi + N_HI]
    cmp eax, edx
    jle .div_m
    mov edx, eax
.div_m:
    test edx, edx
    js .full
    mov eax, edx
    neg eax
    jmp .set
.shr:
    mov ecx, r15d
    mov eax, [rsi + N_LO]
    test eax, eax
    js .shr_neg
    shr eax, cl
    mov edx, [rsi + N_HI]
    shr edx, cl
    jmp .set
.shr_neg:
    test ecx, ecx
    jz .full
    mov edx, -1
    shr edx, cl
    xor eax, eax
    jmp .set
.sar:
    mov ecx, r15d
    mov eax, [rsi + N_LO]
    sar eax, cl
    mov edx, [rsi + N_HI]
    sar edx, cl
    jmp .set
.shl:
    mov ecx, r15d
    mov eax, [rsi + N_LO]
    mov edx, eax
    shl eax, cl
    mov r8d, eax
    sar r8d, cl
    cmp r8d, edx
    jne .full
    mov r9d, [rsi + N_HI]
    mov edx, r9d
    shl edx, cl
    mov r8d, edx
    sar r8d, cl
    cmp r8d, r9d
    jne .full
    jmp .set
.load:
    mov eax, r15d
    shl rax, 5
    add rax, [g_vars]
    cmp dword [rax + VR_TYPE], TY_BOOL
    je .bool
    mov eax, r15d
    shl rax, 3
    add rax, [av_range]
    mov edx, [rax + 4]
    mov eax, [rax]
    jmp .set

; edx:eax = isi double -> eax = int-nya, dibuletin ke arah nol. kelewatan: mentok, nan: 0
flt_int:
    push rbx
    mov ebx, edx
    mov ecx, edx
    shr ecx, 20
    and ecx, 0x7FF
    sub ecx, 1023
    js .zero
    cmp ecx, 31
    jae .big
    and edx, 0xFFFFF
    or edx, 0x100000
    sub ecx, 20
    ja .wide
    neg ecx
    shr edx, cl
    jmp .got
.wide:
    shl edx, cl
    neg ecx
    add ecx, 32
    shr eax, cl
    or edx, eax
.got:
    mov eax, edx
    test ebx, ebx
    jns .r
    neg eax
    jmp .r
.big:
    and edx, 0xFFFFF
    or edx, eax
    test edx, edx
    jz .sat
    cmp ecx, 1024
    je .zero
.sat:
    mov eax, ebx
    shr eax, 31
    add eax, INT_MAX
    jmp .r
.zero:
    xor eax, eax
.r:
    pop rbx
    ret

; op pecahan r12d dengan operand konstan rsi, rdi, kondisi ebx -> [ff_val], atau eax kalo perbandingan
fold_float:
%ifdef CPU_ARM64
    dd 0xFC400000 | (N_C << 12) | (20 << 5)         ; ldur d0, [rsi + N_C]
    dd 0xFC400000 | (N_C << 12) | (21 << 5) | 1
%else
    movsd xmm0, [rsi + N_C]
    movsd xmm1, [rdi + N_C]
%endif
    cmp r12d, O_FADD
    je .add
    cmp r12d, O_FSUB
    je .sub
    cmp r12d, O_FMUL
    je .mul
    cmp r12d, O_FDIV
    je .div
    cmp r12d, O_FNEG
    je .neg
    cmp r12d, O_I2F
    je .i2f
    cmp ebx, FC_EQ
    jae .eq
    cmp ebx, FC_LE
    jae .le
%ifdef CPU_ARM64
    dd 0x1E612000                                   ; fcmp d0, d1
    dd 0x1A9F57E9                                   ; cset w9, mi
    jmp .bool
.le:
    dd 0x1E612000
    dd 0x1A9F87E9                                   ; ls
    jmp .bool
.eq:
    dd 0x1E612000
    dd 0x1A9F17E9                                   ; eq
.bool:
    mov ecx, ebx
    and ecx, 1
    xor eax, ecx
    ret
.add:
    dd 0x1E612800
    jmp .put
.sub:
    dd 0x1E613800
    jmp .put
.mul:
    dd 0x1E610800
    jmp .put
.div:
    dd 0x1E611800
    jmp .put
.neg:
    dd 0x1E614000
    jmp .put
.i2f:
    mov eax, [rsi + N_LO]
    dd 0x1E620120                                   ; scvtf d0, w9
.put:
    dd 0x9E660009                                   ; fmov x9, d0
    mov [ff_val], eax
    shr rax, 32
    mov [ff_val + 4], eax
    ret
%else
    xor eax, eax
    ucomisd xmm1, xmm0
    seta al
    jmp .bool
.le:
    xor eax, eax
    ucomisd xmm1, xmm0
    setae al
    jmp .bool
.eq:
    mov eax, 0
    ucomisd xmm0, xmm1
    jp .bool
    jne .bool
    inc eax
.bool:
    mov ecx, ebx
    and ecx, 1
    xor eax, ecx
    ret
.add:
    addsd xmm0, xmm1
    jmp .put
.sub:
    subsd xmm0, xmm1
    jmp .put
.mul:
    mulsd xmm0, xmm1
    jmp .put
.div:
    divsd xmm0, xmm1
    jmp .put
.neg:
    movsd xmm1, xmm0
    movd eax, xmm1
    mov [ff_val], eax
    mov eax, [rsi + N_D]
    xor eax, 0x80000000
    mov [ff_val + 4], eax
    ret
.i2f:
    cvtsi2sd xmm0, dword [rsi + N_LO]
.put:
    movsd [ff_val], xmm0
    ret
%endif

; op r12d dengan operand konstan rsi, rdi, geseran r15d, kondisi ebx -> eax = hasilnya
fold_const:
    mov eax, [rsi + N_LO]
    mov edx, [rdi + N_LO]
    mov ecx, r15d
    cmp r12d, O_ADD
    je .add
    cmp r12d, O_SUB
    je .sub
    cmp r12d, O_MUL
    je .mul
    cmp r12d, O_AND
    je .and
    cmp r12d, O_OR
    je .or
    cmp r12d, O_XOR
    je .xor
    cmp r12d, O_NEG
    je .neg
    cmp r12d, O_SHL
    je .shl
    cmp r12d, O_SHR
    je .shr
    cmp r12d, O_SAR
    je .sar
    cmp r12d, O_CMP
    je .cmp
    ; bagi. pembagi 0 udah dicegat pengecekan sebelumnya
    mov ecx, edx
    test ecx, ecx
    jz .zero
    cmp ecx, -1
    je .minus
    cdq
    idiv ecx
    cmp r12d, O_DIV
    je .r
    mov eax, edx
.r:
    ret
.minus:
    cmp r12d, O_DIV
    jne .zero
.neg:
    neg eax
    ret
.zero:
    xor eax, eax
    ret
.add:
    add eax, edx
    ret
.sub:
    sub eax, edx
    ret
.mul:
    imul eax, edx
    ret
.and:
    and eax, edx
    ret
.or:
    or eax, edx
    ret
.xor:
    xor eax, edx
    ret
.shl:
    shl eax, cl
    ret
.shr:
    shr eax, cl
    ret
.sar:
    sar eax, cl
    ret
.cmp:
    mov ecx, ebx
    cmp ecx, C_ULT
    jb .signed
    ; tanpa tanda: geser dua-duanya, terus sama kayak yang bertanda
    xor eax, 0x80000000
    xor edx, 0x80000000
    sub ecx, 4
.signed:
    mov r8d, ecx
    and r8d, 1
    xor ecx, r8d
    cmp ecx, C_LT
    je .lt
    ja .le
    cmp eax, edx
    je .yes
    jmp .no
.lt:
    cmp eax, edx
    jl .yes
    jmp .no
.le:
    cmp eax, edx
    jle .yes
.no:
    mov eax, r8d
    ret
.yes:
    mov eax, 1
    xor eax, r8d
    ret

; edx >= 0 -> edx = 2^k - 1 terkecil yang >= edx
mask_up:
    mov ecx, edx
    shr ecx, 1
    or edx, ecx
    mov ecx, edx
    shr ecx, 2
    or edx, ecx
    mov ecx, edx
    shr ecx, 4
    or edx, ecx
    mov ecx, edx
    shr ecx, 8
    or edx, ecx
    mov ecx, edx
    shr ecx, 16
    or edx, ecx
    ret

; irisan [mk_lo, mk_hi] sama [rl, rh]
range_meet:
    mov eax, [rl]
    cmp eax, [mk_lo]
    jle .1
    mov [mk_lo], eax
.1:
    mov eax, [rh]
    cmp eax, [mk_hi]
    jge .2
    mov [mk_hi], eax
.2:
    ret

; node rsi (O_AND) = (x >> k) & m? nz kalo iya: edx = x, eax = m << k. m-nya harus bit yang jejer
bit_at:
    mov edx, [rsi + N_B]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_CONST
    jne .no
    mov r8d, [rdx + N_LO]
    test r8d, r8d
    jz .no
    mov eax, [rsi + N_A]
    call strip
    cmp byte [rcx + N_OP], O_SHR
    je .go
    cmp byte [rcx + N_OP], O_SAR
    jne .no
.go:
    mov edx, [rcx + N_A]
    mov ecx, [rcx + N_C]
    mov eax, r8d
    shl eax, cl
    mov r9d, eax
    shr r9d, cl
    cmp r9d, r8d
    jne .no
    mov ecx, eax
    neg ecx
    and ecx, eax
    add ecx, eax
    test ecx, eax
    jnz .no
    test eax, eax
    ret
.no:
    xor eax, eax
    test eax, eax
    ret

; node rsi = x / d atau x >> k, hasilnya d (atau 2^k) kali lebih kecil? nz kalo iya: edx = x, eax = d.
; x >> k yang bukan sar cuma dihitung kalo x-nya ga pernah minus
quot_at:
    mov edx, [rsi + N_A]
    cmp byte [rsi + N_OP], O_SAR
    je .shift
    cmp byte [rsi + N_OP], O_SHR
    je .plain
    cmp byte [rsi + N_OP], O_DIV
    jne .no
    mov eax, [rsi + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .no
    mov eax, [rax + N_LO]
    cmp eax, 0
    jle .no
    test eax, eax
    ret
.plain:
    mov eax, edx
    add rax, [ir]
    cmp dword [rax + N_LO], 0
    jl .no
.shift:
    mov ecx, [rsi + N_C]
    cmp ecx, 30
    ja .no
    mov eax, 1
    shl eax, cl
    test eax, eax
    ret
.no:
    xor eax, eax
    test eax, eax
    ret

; eax = node -> eax = node aslinya (lewatin PI)
strip:
.l:
    mov ecx, eax
    add rcx, [ir]
    cmp byte [rcx + N_OP], O_PI
    jne .r
    mov eax, [rcx + N_A]
    jmp .l
.r:
    ret

; x is 97 or x is 101: bedanya satu bit doang, jadi cukup (x | 4) is 101. isnot .. and isnot .. juga.
; node ecx sama edx dua-duanya perbandingan jenis r8d kayak gitu? eax = x-nya (0 = bukan), edx = bit bedanya,
; r8d = angkanya kalo bit itu nyala
FUNC eq_pair
    mov r12d, r8d
    mov esi, ecx
    mov eax, edx
    call .side
    jnz .no
    mov edi, eax
    mov ebx, edx
    mov eax, esi
    call .side
    jnz .no
    cmp eax, edi
    jne .no
    mov r8d, edx
    or r8d, ebx
    xor edx, ebx
    lea ecx, [rdx - 1]
    test edx, edx
    jz .no
    test edx, ecx
    jnz .no
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; node eax = x dibanding angka? z kalo iya: eax = x, edx = angkanya
.side:
    call strip
    cmp byte [rcx + N_OP], O_CMP
    jne .s_r
    cmp [rcx + N_AUX], r12w
    jne .s_r
    ND rdx, [rcx + N_B]
    mov eax, [rcx + N_A]
    cmp byte [rdx + N_OP], O_CONST
    jne .s_r
    mov edx, [rdx + N_LO]
    call strip
    cmp eax, eax
.s_r:
    ret

; nilai node ecx kalo kondisi edx benar: eax = 0 benar (itu kondisinya sendiri), 1 salah (kebalikannya), 2 ga ketauan
arm_known:
    mov eax, ecx
    call strip
    mov r8d, eax
    mov r9, rcx
    mov eax, edx
    call strip
    cmp byte [rcx + N_OP], O_CMP
    jne .no
    cmp byte [r9 + N_OP], O_CMP
    jne .no
    mov al, [r9 + N_FL]
    or al, [rcx + N_FL]
    test al, FL_VEC
    jnz .no
    mov eax, [rcx + N_A]
    cmp eax, [r9 + N_A]
    jne .no
    mov eax, [rcx + N_B]
    cmp eax, [r9 + N_B]
    jne .no
    movzx eax, word [rcx + N_AUX]
    movzx ecx, word [r9 + N_AUX]
    xor eax, ecx
    cmp eax, 1
    ja .no
    ret
.no:
    mov eax, 2
    ret

; bikin nilai. ecx = op | aux << 8, edx = a, r8d = b, r9d = c, [mk_d] = d (balik nol sendiri).
; yang manggil boleh nitip jangkauan yang udah ketauan di mk_lo/mk_hi lewat mk_r.
BSS
mk_d resd 1
CODE
mk:
    mov dword [mk_lo], INT_MIN
    mov dword [mk_hi], INT_MAX
FUNC mk_r, 32
    movzx r12d, cl
    mov ebx, ecx
    shr ebx, 8
    mov r13d, edx
    mov r14d, r8d
    mov r15d, r9d
    mov eax, [mk_d]
    mov [L(0)], eax
    mov dword [mk_d], 0
    cmp r12d, O_LOAD
    jne .again
    cmp dword [hd_n], 0
    je .again
    mov ecx, r13d
    mov edx, [L(0)]
    mov r8d, r15d
    call hd_load
    test eax, eax
    jnz .held
.again:
    ; tukar kalo konstantanya di kiri
    mov esi, r13d
    add rsi, [ir]
    mov edi, r14d
    add rdi, [ir]
    lea eax, [r12d - O_FADD]
    cmp eax, O_F2I - O_FADD
    jbe .float
    cmp r12d, O_SEL
    jne .not_fsel
    IS_FLT rdi
    je .f_sel
.not_fsel:
    cmp r12d, O_XOR
    ja .no_swap
    cmp r12d, O_SUB
    je .no_swap
    cmp byte [rsi + N_OP], O_CONST
    jne .no_swap
    cmp byte [rdi + N_OP], O_CONST
    je .no_swap
    xchg r13d, r14d
    xchg rsi, rdi
.no_swap:
    cmp byte [rsi + N_OP], O_CONST
    jne .no_fold
    cmp r12d, O_SEL
    jae .no_fold
    cmp r12d, O_NEG
    jb .fold_two
    cmp r12d, O_SAR
    jbe .fold
.fold_two:
    cmp byte [rdi + N_OP], O_CONST
    jne .no_fold
.fold:
    call fold_const
    mov ecx, eax
    call mk_const
    jmp .ret
.no_fold:
    call range_of
    call range_meet
    mov eax, [mk_lo]
    cmp eax, [mk_hi]
    jne .not_single
    mov ecx, eax
    call mk_const
    jmp .ret
.not_single:
    cmp r12d, O_ADD
    je .add
    cmp r12d, O_SUB
    je .sub
    cmp r12d, O_CMP
    je .cmp
    cmp r12d, O_MUL
    je .mul
    cmp r12d, O_SEL
    je .sel
    cmp r12d, O_MOD
    je .mod
    cmp r12d, O_DIV
    je .div
    cmp r12d, O_LOAD
    je .load
    cmp r12d, O_AND
    je .and
    cmp r12d, O_OR
    je .or
    cmp r12d, O_XOR
    je .xor
    cmp r12d, O_NEG
    je .neg
    cmp r12d, O_SHL
    je .shl
    cmp r12d, O_SHR
    je .shr
    cmp r12d, O_SAR
    je .sar
    cmp r12d, O_GCD
    jne .gvn
    ; geserannya udah ketauan
    test ebx, ebx
    jz .gvn
    cmp ebx, SH_DIV
    jae .udiv
    cmp byte [rdi + N_OP], O_CONST
    jne .gvn
    mov r15d, [rdi + N_LO]
    and r15d, 31
    xor r14d, r14d
    mov eax, ebx
    xor ebx, ebx
    mov r12d, O_SHL
    cmp eax, SH_L
    je .again
    mov r12d, O_SHR
    cmp eax, SH_U
    je .again
    mov r12d, O_SAR
    jmp .again
    ; bagi tanpa tanda yang ternyata bisa lebih gampang
.udiv:
    cmp byte [rdi + N_OP], O_CONST
    je .udiv_go
    cmp dword [rsi + N_LO], 0
    jl .gvn
    cmp dword [rdi + N_LO], 0
    jl .gvn
.udiv_go:
    mov eax, [mk_lo]
    mov [L(20)], eax
    mov eax, [mk_hi]
    mov [L(24)], eax
    mov ecx, r13d
    mov edx, r14d
    lea r8d, [rbx - SH_DIV]
    call b_udiv
    mov ecx, [L(20)]
    mov [mk_lo], ecx
    mov ecx, [L(24)]
    mov [mk_hi], ecx
    jmp .wrap

%macro TO_A 0
    mov eax, r13d
    jmp .wrap
%endmacro
%macro TO_B 0
    mov eax, r14d
    jmp .wrap
%endmacro
%macro TO_CONST 1
    mov ecx, %1
    call mk_const
    jmp .ret
%endmacro
; rsi = node a tanpa PI
%macro BASE_A 0
    mov eax, r13d
    call strip
    mov rsi, rcx
%endmacro
%macro BASE_B 0
    mov eax, r14d
    call strip
    mov rdi, rcx
%endmacro

; panggil mk di tengah mk_r tanpa ngilangin jangkauan titipan
%macro IMK 4-5 0
    %ifidn %3, eax
        %error "eax udah ketimpa duluan"
    %elifidn %2, eax
        %error "eax udah ketimpa duluan"
    %endif
    mov eax, [mk_lo]
    mov [L(20)], eax
    mov eax, [mk_hi]
    mov [L(24)], eax
    MK %1, %2, %3, %4, %5
    mov ecx, [L(20)]
    mov [mk_lo], ecx
    mov ecx, [L(24)]
    mov [mk_hi], ecx
%endmacro

; ---- tambah
.add:
    cmp byte [rdi + N_OP], O_CONST
    jne .add_var
    cmp dword [rdi + N_LO], 0
    jne .add_c
    TO_A
.add_c:
    BASE_A
    cmp byte [rsi + N_OP], O_ADD
    jne .add_c_sub
    ; (x + k1) + k2
    mov edx, [rsi + N_B]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_CONST
    jne .gvn
    mov ecx, [rdx + N_LO]
    add ecx, [rdi + N_LO]
    mov r13d, [rsi + N_A]
    call mk_const
    mov r14d, eax
    jmp .again
.add_c_sub:
    cmp byte [rsi + N_OP], O_NEG
    jne .add_c_sub2
    ; -x + k = k - x, biar index yang jalan mundur bentuknya satu macem
    mov r13d, r14d
    mov r14d, [rsi + N_A]
    mov r12d, O_SUB
    jmp .again
.add_c_sub2:
    cmp byte [rsi + N_OP], O_SUB
    jne .gvn
    ; (k1 - x) + k2
    mov edx, [rsi + N_A]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_CONST
    jne .gvn
    mov ecx, [rdx + N_LO]
    add ecx, [rdi + N_LO]
    mov r14d, [rsi + N_B]
    call mk_const
    mov r13d, eax
    mov r12d, O_SUB
    jmp .again
.add_var:
    BASE_A
    BASE_B
    cmp byte [rdi + N_OP], O_NEG
    jne .add_v1
    mov r14d, [rdi + N_A]
    mov r12d, O_SUB
    jmp .again
.add_v1:
    cmp byte [rsi + N_OP], O_NEG
    jne .add_v2
    mov eax, r14d
    mov r14d, [rsi + N_A]
    mov r13d, eax
    mov r12d, O_SUB
    jmp .again
.add_v2:
    ; konstanta ditarik keluar: (x + k) + y = (x + y) + k, kecuali x + k-nya udah tetap di loop ini
    cmp byte [rsi + N_OP], O_ADD
    jne .add_v3
    mov eax, [rsi + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .add_v3
    mov ecx, r13d
    mov edx, r14d
    call hoist_split
    jnz .add_v3
    mov eax, [rsi + N_B]
    mov [L(4)], eax
    IMK O_ADD, [rsi + N_A], r14d, 0
    jmp .add_pull
.add_v3:
    cmp byte [rdi + N_OP], O_ADD
    jne .add_v4
    mov eax, [rdi + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .add_v4
    mov ecx, r14d
    mov edx, r13d
    call hoist_split
    jnz .add_v4
    mov eax, [rdi + N_B]
    mov [L(4)], eax
    IMK O_ADD, r13d, [rdi + N_A], 0
.add_pull:
    mov r13d, eax
    mov r14d, [L(4)]
    jmp .again
.add_v4:
    ; (y - x) + x, x + (y - x)
    cmp byte [rsi + N_OP], O_SUB
    jne .add_v5
    mov eax, r14d
    call strip
    mov edx, eax
    mov eax, [rsi + N_B]
    call strip
    cmp eax, edx
    jne .add_v5
    mov r13d, [rsi + N_A]
    TO_A
.add_v5:
    cmp byte [rdi + N_OP], O_SUB
    jne .gvn
    mov eax, r13d
    call strip
    mov edx, eax
    mov eax, [rdi + N_B]
    call strip
    cmp eax, edx
    jne .gvn
    mov r13d, [rdi + N_A]
    TO_A

; ---- kurang
.sub:
    cmp byte [rdi + N_OP], O_CONST
    jne .sub_var
    mov ecx, [rdi + N_LO]
    neg ecx
    call mk_const
    mov r14d, eax
    mov r12d, O_ADD
    jmp .again
.sub_var:
    BASE_A
    mov ebx, eax
    BASE_B
    cmp eax, ebx
    mov ebx, 0
    jne .sub_v1
    TO_CONST 0
.sub_v1:
    cmp byte [rsi + N_OP], O_CONST
    jne .sub_v2
    cmp dword [rsi + N_LO], 0
    jne .sub_v2
    mov r12d, O_NEG
    mov r13d, r14d
    xor r14d, r14d
    jmp .again
.sub_v2:
    cmp byte [rdi + N_OP], O_NEG
    jne .sub_v3
    mov r14d, [rdi + N_A]
    mov r12d, O_ADD
    jmp .again
.sub_v3:
    cmp byte [rsi + N_OP], O_ADD
    jne .sub_v4
    ; (x + y) - y, (x + y) - x
    mov eax, r14d
    call strip
    mov edx, eax
    mov eax, [rsi + N_B]
    call strip
    cmp eax, edx
    jne .sub_v3b
    mov r13d, [rsi + N_A]
    TO_A
.sub_v3b:
    mov eax, [rsi + N_A]
    call strip
    cmp eax, edx
    jne .sub_v4
    mov r13d, [rsi + N_B]
    TO_A
.sub_v4:
    ; (x + k) - y = (x - y) + k
    cmp byte [rsi + N_OP], O_ADD
    jne .sub_v5
    mov eax, [rsi + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .sub_v5
    mov ecx, r13d
    mov edx, r14d
    call hoist_split
    jnz .sub_v5
    mov eax, [rsi + N_B]
    mov [L(4)], eax
    IMK O_SUB, [rsi + N_A], r14d, 0
    mov r12d, O_ADD
    jmp .add_pull
.sub_v5:
    ; x - (x - y)
    cmp byte [rdi + N_OP], O_SUB
    jne .sub_v6
    mov eax, r13d
    call strip
    mov edx, eax
    mov eax, [rdi + N_A]
    call strip
    cmp eax, edx
    jne .sub_v6
    mov r13d, [rdi + N_B]
    TO_A
.sub_v6:
    ; x - (y + k) = (x - y) - k
    cmp byte [rdi + N_OP], O_ADD
    jne .gvn
    mov eax, [rdi + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .gvn
    mov ecx, [rax + N_LO]
    neg ecx
    call mk_const
    mov [L(4)], eax
    mov ecx, r14d
    mov edx, r13d
    call hoist_split
    jnz .gvn
    IMK O_SUB, r13d, [rdi + N_A], 0
    mov r12d, O_ADD
    jmp .add_pull

.neg:
    BASE_A
    cmp byte [rsi + N_OP], O_NEG
    jne .neg_1
    mov r13d, [rsi + N_A]
    TO_A
.neg_1:
    cmp byte [rsi + N_OP], O_SUB
    jne .gvn
    mov r13d, [rsi + N_B]
    mov r14d, [rsi + N_A]
    mov r12d, O_SUB
    jmp .again

; ---- kali
.mul:
    cmp byte [rdi + N_OP], O_CONST
    jne .gvn
    mov ecx, [rdi + N_LO]
    cmp ecx, 1
    jne .mul_1
    TO_A
.mul_1:
    cmp ecx, -1
    jne .mul_2
    mov r12d, O_NEG
    xor r14d, r14d
    jmp .again
.mul_2:
    lea eax, [ecx - 1]
    test eax, ecx
    jnz .mul_3
    call bit_no
    mov r15d, eax
    xor r14d, r14d
    mov r12d, O_SHL
    jmp .again
.mul_3:
    BASE_A
    mov ecx, [rdi + N_LO]
    cmp byte [rsi + N_OP], O_MUL
    jne .mul_4
    mov edx, [rsi + N_B]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_CONST
    jne .gvn
    mov eax, [rdx + N_LO]
    imul eax, ecx
    mov r13d, [rsi + N_A]
    mov ecx, eax
    call mk_const
    mov r14d, eax
    jmp .again
.mul_4:
    cmp byte [rsi + N_OP], O_SHL
    jne .mul_5
    mov eax, ecx
    mov ecx, [rsi + N_C]
    shl eax, cl
    mov r13d, [rsi + N_A]
    mov ecx, eax
    call mk_const
    mov r14d, eax
    jmp .again
.mul_5:
    ; (x + k) * m = x * m + k * m
    cmp byte [rsi + N_OP], O_ADD
    jne .gvn
    mov edx, [rsi + N_B]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_CONST
    jne .gvn
    mov eax, [rdx + N_LO]
    imul ecx, eax
    call mk_const
    mov [L(4)], eax
    IMK O_MUL, [rsi + N_A], r14d, 0
    mov r12d, O_ADD
    jmp .add_pull

; ---- bagi
.div:
    cmp byte [rdi + N_OP], O_CONST
    jne .div_range
    mov ecx, [rdi + N_LO]
    test ecx, ecx
    jnz .div_nz
    TO_CONST 0
.div_nz:
    cmp ecx, 1
    jne .div_1
    TO_A
.div_1:
    cmp ecx, -1
    jne .div_2
    mov r12d, O_NEG
    xor r14d, r14d
    jmp .again
.div_2:
    cmp ecx, INT_MIN
    jne .div_2n
    mov r12d, O_CMP
    mov ebx, C_EQ
    jmp .again
.div_2n:
    test ecx, ecx
    jns .div_pos
    ; x / -d = -(x / d)
    neg ecx
    call mk_const
    mov r14d, eax
    IMK O_DIV, r13d, r14d, 0
    mov r13d, eax
    xor r14d, r14d
    mov r12d, O_NEG
    jmp .again
.div_pos:
    ; pasti kelipatan 2^k: geser doang
    cmp byte [rsi + N_OP], O_PI
    jne .div_2p
    movzx edx, word [rsi + N_AUX]
    test edx, edx
    jz .div_2p
    cmp ecx, 0
    jle .div_2p
    lea eax, [ecx - 1]
    test eax, ecx
    jnz .div_2p
    push rdx
    push rdx
    call bit_no
    pop rdx
    pop rdx
    cmp eax, edx
    ja .div_2p
    mov r15d, eax
    xor r14d, r14d
    mov r12d, O_SAR
    jmp .again
.div_2p:
    mov ecx, [rdi + N_LO]
    ; positif dibagi 2^k = geser
    cmp dword [rsi + N_LO], 0
    jl .div_3
    cmp ecx, 0
    jle .div_3
    lea eax, [ecx - 1]
    test eax, ecx
    jnz .div_3
    call bit_no
    mov r15d, eax
    xor r14d, r14d
    mov r12d, O_SHR
    jmp .again
.div_3:
    mov edx, [rdi + N_LO]
    cmp edx, 0
    jle .div_4
    mov ecx, r13d
    call div_split
    test eax, eax
    jz .div_4
    jmp .split
.div_4:
    BASE_A
    mov ecx, [rdi + N_LO]
    cmp byte [rsi + N_OP], O_DIV
    jne .gvn
    ; (x / k1) / k2 = x / (k1 * k2)
    mov edx, [rsi + N_B]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_CONST
    jne .gvn
    mov eax, [rdx + N_LO]
    IMULO eax, ecx, .gvn
    mov r13d, [rsi + N_A]
    mov ecx, eax
    call mk_const
    mov r14d, eax
    jmp .again
.div_range:
    jmp .gvn
; a = node eax, hasilnya op yang sama ditambah angka edx
.split:
    mov r13d, eax
    mov ecx, edx
    call mk_const
    mov [L(4)], eax
    mov ecx, r12d
    mov edx, r13d
    mov r8d, r14d
    mov r9d, r15d
    mov eax, [mk_lo]
    mov [L(20)], eax
    mov eax, [mk_hi]
    mov [L(24)], eax
    call mk
    mov ecx, [L(20)]
    mov [mk_lo], ecx
    mov ecx, [L(24)]
    mov [mk_hi], ecx
    mov r12d, O_ADD
    jmp .add_pull

; ---- sisa bagi
.mod:
    cmp byte [rdi + N_OP], O_CONST
    jne .mod_range
    mov ecx, [rdi + N_LO]
    test ecx, ecx
    jns .mod_p
    ; tanda pembagi ga ngaruh
    cmp ecx, INT_MIN
    je .mod_min
    neg ecx
    call mk_const
    mov r14d, eax
    jmp .again
.mod_min:
    ; cuma -2147483648 sendiri yang habis
    IMK O_CMP, r13d, r14d, 0, C_EQ
    mov r15d, r13d
    mov r13d, eax
    xor ecx, ecx
    call mk_const
    mov r14d, eax
    mov r12d, O_SEL
    xor ebx, ebx
    jmp .again
.mod_p:
    cmp ecx, 1
    ja .mod_1
    TO_CONST 0
.mod_1:
    cmp dword [rsi + N_LO], 0
    jl .mod_range
    lea eax, [ecx - 1]
    test eax, ecx
    jnz .mod_range
    mov ecx, eax
    call mk_const
    mov r14d, eax
    mov r12d, O_AND
    jmp .again
.mod_range:
    ; 0 <= a < b: a sendiri
    cmp dword [rsi + N_LO], 0
    jl .mod_2
    mov eax, [rsi + N_HI]
    cmp eax, [rdi + N_LO]
    jge .mod_2
    TO_A
.mod_2:
    cmp byte [rdi + N_OP], O_CONST
    jne .gvn
    cmp dword [rsi + N_LO], 0
    jl .mod_3
    mov ecx, r13d
    mov edx, [rdi + N_LO]
    call mod_known
    cmp eax, -1
    je .mod_2b
    mov ecx, eax
    call mk_const
    jmp .ret
.mod_2b:
    mov eax, [mk_lo]
    mov [L(20)], eax
    mov eax, [mk_hi]
    mov [L(24)], eax
    mov ecx, r13d
    mov edx, [rdi + N_LO]
    call absorb
    mov ecx, [L(20)]
    mov [mk_lo], ecx
    mov ecx, [L(24)]
    mov [mk_hi], ecx
    test eax, eax
    jz .mod_3
    mov r13d, eax
    jmp .again
.mod_3:
    BASE_A
    cmp byte [rsi + N_OP], O_MOD
    jne .gvn
    ; (x % k1) % k2 = x % k2 kalo k2 ngebagi k1
    mov edx, [rsi + N_B]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_CONST
    jne .gvn
    mov eax, [rdx + N_LO]
    mov ecx, [rdi + N_LO]
    cdq
    idiv ecx
    test edx, edx
    jnz .gvn
    mov r13d, [rsi + N_A]
    jmp .again

; ---- bit
.and:
    cmp byte [rdi + N_OP], O_CONST
    jne .and_v
    mov ecx, [rdi + N_LO]
    cmp ecx, -1
    jne .and_1
    TO_A
.and_1:
    ; x & (2^k - 1) = x % 2^k
    lea edx, [ecx + 1]
    test edx, ecx
    jnz .and_0
    cmp edx, 0
    jle .and_0
    mov ecx, r13d
    call mod_known
    cmp eax, -1
    je .and_0
    mov ecx, eax
    call mk_const
    jmp .ret
.and_0:
    mov ecx, [rdi + N_LO]
    ; topengnya udah nutup semua nilai yang mungkin
    cmp dword [rsi + N_LO], 0
    jl .and_2
    lea eax, [ecx + 1]
    test eax, ecx
    jnz .and_2
    cmp [rsi + N_HI], ecx
    ja .and_2
    TO_A
.and_2:
    BASE_A
    mov ecx, [rdi + N_LO]
    cmp byte [rsi + N_OP], O_AND
    jne .and_low
    mov edx, [rsi + N_B]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_CONST
    jne .gvn
    and ecx, [rdx + N_LO]
    mov r13d, [rsi + N_A]
    call mk_const
    mov r14d, eax
    jmp .again
.and_low:
    ; (y + m) & (2^k - 1), (y % m) & (2^k - 1), m kelipatan 2^k: k bit paling bawahnya sama kayak y.
    ; jadinya (y % 2^k + 2^k) % 2^k juga
    lea eax, [ecx + 1]
    cmp eax, 0
    jle .gvn
    test eax, ecx
    jnz .gvn
    cmp byte [rsi + N_OP], O_ADD
    je .and_free
    cmp byte [rsi + N_OP], O_MOD
    jne .gvn
.and_free:
    mov edx, [rsi + N_B]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_CONST
    jne .gvn
    mov eax, [rdx + N_LO]
    test eax, eax
    jz .gvn
    test eax, ecx
    jnz .gvn
    mov r13d, [rsi + N_A]
    jmp .again
.and_v:
.or_v:
    mov eax, r13d
    call strip
    mov edx, eax
    mov eax, r14d
    call strip
    cmp eax, edx
    jne .bits_flat
    TO_A
.bits_flat:
    mov ecx, r13d
    mov edx, r14d
    mov r8d, C_EQ
    cmp r12d, O_OR
    je .bits_pair
    mov r8d, C_NE
.bits_pair:
    mov ebx, r8d
    call eq_pair
    test eax, eax
    jz .bits_no
    mov r13d, eax
    mov edi, r8d
    mov ecx, edx
    call mk_const
    mov r14d, eax
    IMK O_OR, r13d, r14d, 0
    mov r13d, eax
    mov ecx, edi
    call mk_const
    mov r14d, eax
    mov r12d, O_CMP
    jmp .again
.bits_no:
    xor ebx, ebx
    cmp dword [pj_flat], 0
    je .gvn
    mov eax, [mk_lo]
    mov [L(20)], eax
    mov eax, [mk_hi]
    mov [L(24)], eax
    mov ecx, r12d
    mov edx, r13d
    mov r8d, r14d
    call pj_mix
    mov ecx, [L(20)]
    mov [mk_lo], ecx
    mov ecx, [L(24)]
    mov [mk_hi], ecx
    test eax, eax
    jz .gvn
    jmp .wrap
.or:
    cmp byte [rdi + N_OP], O_CONST
    jne .or_v
    cmp dword [rdi + N_LO], 0
    jne .or_1
    TO_A
.or_1:
    cmp dword [rdi + N_LO], 1
    jne .gvn
    cmp dword [rsi + N_LO], 0
    jl .gvn
    cmp dword [rsi + N_HI], 1
    ja .gvn
    TO_CONST 1
.xor:
    cmp byte [rdi + N_OP], O_CONST
    jne .gvn
    cmp dword [rdi + N_LO], 0
    jne .xor_1
    TO_A
.xor_1:
    ; kebalikan bool: langsung balik kondisinya
    cmp dword [rdi + N_LO], 1
    jne .gvn
    cmp dword [rsi + N_LO], 0
    jne .gvn
    cmp dword [rsi + N_HI], 1
    jne .gvn
    xor ecx, ecx
    call mk_const
    mov r14d, eax
    mov ebx, C_EQ
    mov r12d, O_CMP
    jmp .again
.shl:
    test r15d, r15d
    jnz .shl_1
    TO_A
.shl_1:
    BASE_A
    cmp byte [rsi + N_OP], O_SHL
    jne .shl_2
    add r15d, [rsi + N_C]
    mov r13d, [rsi + N_A]
    cmp r15d, 32
    jb .again
    TO_CONST 0
.shl_2:
    cmp byte [rsi + N_OP], O_ADD
    jne .shl_3
    mov edx, [rsi + N_B]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_CONST
    jne .gvn
    mov eax, [rdx + N_LO]
    mov ecx, r15d
    shl eax, cl
    mov ecx, eax
    call mk_const
    mov [L(4)], eax
    IMK O_SHL, [rsi + N_A], 0, r15d
    mov r12d, O_ADD
    jmp .add_pull
.shl_3:
    cmp byte [rsi + N_OP], O_MUL
    jne .gvn
    mov edx, [rsi + N_B]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_CONST
    jne .gvn
    mov eax, [rdx + N_LO]
    mov ecx, r15d
    shl eax, cl
    mov r13d, [rsi + N_A]
    mov ecx, eax
    call mk_const
    mov r14d, eax
    mov r12d, O_MUL
    jmp .again
.sar:
    cmp dword [rsi + N_LO], 0
    jl .shr
    mov r12d, O_SHR
.shr:
    test r15d, r15d
    jnz .shr_1
    TO_A
.shr_1:
    cmp dword [rsi + N_LO], 0
    jl .shr_2
    mov ecx, r15d
    mov edx, 1
    shl edx, cl
    test edx, edx
    js .shr_2
    mov ecx, r13d
    call div_split
    test eax, eax
    jnz .split
.shr_2:
    BASE_A
    movzx eax, byte [rsi + N_OP]
    cmp eax, r12d
    jne .gvn
    mov eax, [rsi + N_C]
    add eax, r15d
    cmp eax, 31
    ja .gvn
    mov r15d, eax
    mov r13d, [rsi + N_A]
    jmp .again

; ---- pilih
.sel:
    ; a = kondisi, b = benar, c = salah
    cmp byte [rsi + N_OP], O_CONST
    jne .sel_1
    cmp dword [rsi + N_LO], 0
    jne .sel_b
    mov r14d, r15d
.sel_b:
    TO_B
.sel_1:
    ; isi cabangnya kondisi itu sendiri, atau kebalikannya: di cabang itu udah pasti
    mov ecx, r14d
    mov edx, r13d
    call arm_known
    cmp eax, 1
    ja .sel_known
    xor eax, 1
    mov ecx, eax
    call mk_const
    mov r14d, eax
    jmp .again
.sel_known:
    mov ecx, r15d
    mov edx, r13d
    call arm_known
    cmp eax, 1
    ja .sel_arms
    mov ecx, eax
    call mk_const
    mov r15d, eax
    jmp .again
.sel_arms:
    mov eax, r14d
    call strip
    mov edx, eax
    mov eax, r15d
    call strip
    cmp eax, edx
    je .sel_b
    cmp dword [pj_flat], 0
    je .sel_norm
    ; pilihan bertingkat jadi satu
    mov eax, [mk_lo]
    mov [L(20)], eax
    mov eax, [mk_hi]
    mov [L(24)], eax
    mov edx, r13d
    mov r8d, r14d
    mov r9d, r15d
    call pj_join
    mov ecx, [L(20)]
    mov [mk_lo], ecx
    mov ecx, [L(24)]
    mov [mk_hi], ecx
    test eax, eax
    jz .sel_norm
    mov r13d, eax
    mov r14d, edx
    mov r15d, r8d
    xor ebx, ebx
    cmp eax, -1
    jne .again
    mov eax, edx
    jmp .wrap
.sel_norm:
    mov eax, r15d
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .sel_3
    cmp byte [rdi + N_OP], O_CONST
    jne .sel_3
    ; dua-duanya konstanta
    mov ecx, [rdi + N_LO]
    mov edx, [rax + N_LO]
    cmp dword [rsi + N_LO], 0
    jne .gvn
    cmp dword [rsi + N_HI], 1
    jne .gvn
    cmp ecx, 1
    jne .sel_2
    test edx, edx
    jnz .sel_k
    TO_A
.sel_k:
    ; c * (k1 - k2) + k2, atau (-c & (k1 - k2)) + k2 kalo pengalinya susah
    xor ebx, ebx
    mov [L(4)], edx
    sub ecx, edx
    mov edi, ecx
    lea eax, [ecx - 1]
    test eax, ecx
    jz .sel_mul
    cmp ecx, 3
    je .sel_mul
    cmp ecx, 5
    je .sel_mul
    cmp ecx, 9
    je .sel_mul
    IMK O_NEG, r13d, 0, 0
    mov r13d, eax
    mov ecx, edi
    call mk_const
    mov r14d, eax
    IMK O_AND, r13d, r14d, 0
    jmp .sel_base
.sel_mul:
    call mk_const
    mov r14d, eax
    IMK O_MUL, r13d, r14d, 0
.sel_base:
    mov r13d, eax
    mov ecx, [L(4)]
    call mk_const
    mov r14d, eax
    xor r15d, r15d
    mov r12d, O_ADD
    jmp .again
.sel_2:
    test ecx, ecx
    jnz .sel_k
    cmp edx, 1
    jne .sel_k
    mov ecx, 1
    call mk_const
    mov r14d, eax
    xor r15d, r15d
    mov r12d, O_XOR
    jmp .again
.sel_3:
    cmp byte [rsi + N_OP], O_CMP
    jne .sel_abs_no
    ND rcx, [rsi + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .sel_abs_no
    cmp dword [rcx + N_LO], 0
    jne .sel_abs_no
    ; |v % m| = |v| % m, sisa negatifnya jadi ga usah diurus
    mov edi, r14d
    mov ebx, r15d
    movzx eax, word [rsi + N_AUX]
    cmp eax, C_LT
    je .abs_1
    cmp eax, C_LE
    je .abs_1
    cmp eax, C_GT
    ja .sel_abs_no
    cmp eax, C_GE
    jb .sel_abs_no
    xchg edi, ebx
.abs_1:
    mov eax, [rsi + N_A]
    call strip
    mov edx, eax
    mov eax, ebx
    call strip
    cmp eax, edx
    jne .sel_abs_no
    cmp byte [rcx + N_OP], O_MOD
    jne .sel_abs_no
    mov ebx, [rcx + N_A]
    ND rcx, [rcx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .sel_abs_no
    mov r8d, [rcx + N_LO]
    mov eax, edi
    call strip
    cmp byte [rcx + N_OP], O_NEG
    jne .sel_abs_no
    mov eax, [rcx + N_A]
    call strip
    cmp eax, edx
    jne .sel_abs_no
    cmp r8d, 0
    jle .sel_abs_no
    lea eax, [r8 - 1]
    mov r12d, O_AND
    test eax, r8d
    jz .abs_2
    ; -2147483648 ga punya kebalikan, cuma aman kalo m pangkat dua
    ND rcx, ebx
    cmp dword [rcx + N_LO], INT_MIN
    je .sel_abs_no
    mov eax, r8d
    mov r12d, O_MOD
.abs_2:
    mov edi, eax
    xor ecx, ecx
    call mk_const
    mov r14d, eax
    IMK O_CMP, ebx, r14d, 0, C_LT
    mov r14d, eax
    IMK O_NEG, ebx, 0, 0
    mov r15d, eax
    IMK O_SEL, r14d, r15d, ebx
    mov r13d, eax
    mov ecx, edi
    call mk_const
    mov r14d, eax
    xor r15d, r15d
    xor ebx, ebx
    jmp .again
.sel_abs_no:
    mov r12d, O_SEL
    ; x kalo benar, x + y kalo salah: kondisinya dibalik, jadi bentuk yang di bawah
    cmp byte [rsi + N_OP], O_CMP
    jne .sel_side
    mov eax, r14d
    call strip
    mov edx, eax
    mov eax, r15d
    call strip
    cmp byte [rcx + N_OP], O_ADD
    jne .sel_side
    mov r8, rcx
    mov eax, [r8 + N_A]
    call strip
    cmp eax, edx
    je .sel_turn
    mov eax, [r8 + N_B]
    call strip
    cmp eax, edx
    jne .sel_side
.sel_turn:
    ND rcx, edx
    cmp byte [rcx + N_OP], O_CONST
    je .sel_side
    mov ecx, 1
    call mk_const
    mov edi, eax
    IMK O_XOR, r13d, edi, 0
    mov r13d, eax
    xchg r14d, r15d
    xor ebx, ebx
    jmp .again
.sel_side:
    BASE_B
    ; x + y kalo benar, x kalo salah = x + (y atau 0)
    cmp byte [rdi + N_OP], O_ADD
    jne .sel_4
    mov eax, r15d
    call strip
    mov edx, eax
    mov eax, [rdi + N_A]
    call strip
    mov ebx, [rdi + N_B]
    cmp eax, edx
    je .sel_add
    mov eax, [rdi + N_B]
    call strip
    mov ebx, [rdi + N_A]
    cmp eax, edx
    jne .sel_4
.sel_add:
    xor ecx, ecx
    call mk_const
    mov r14d, eax
    IMK O_SEL, r13d, ebx, r14d
    mov r14d, eax
    mov r13d, r15d
    xor r15d, r15d
    xor ebx, ebx
    mov r12d, O_ADD
    jmp .again
.sel_4:
    ; x * y kalo benar, x kalo salah = x * (y atau 1): milihnya jadi ga ikut ngantri di rantai x.
    ; (x * y) % m juga, asal x-nya udah di bawah m
    mov eax, r15d
    call strip
    mov edx, eax
    mov rcx, rdi
    mov dword [L(8)], 0
    cmp byte [rcx + N_OP], O_MUL
    je .sel_prod
    cmp byte [rcx + N_OP], O_MOD
    jne .sel_5
    ND rax, [rcx + N_B]
    cmp byte [rax + N_OP], O_CONST
    jne .sel_5
    mov eax, [rax + N_LO]
    ND r8, r15d
    cmp dword [r8 + N_LO], 0
    jl .sel_5
    cmp [r8 + N_HI], eax
    jge .sel_5
    mov eax, [rcx + N_B]
    mov [L(8)], eax
    mov eax, [rcx + N_A]
    call strip
    cmp byte [rcx + N_OP], O_MUL
    jne .sel_5
.sel_prod:
    mov r8, rcx
    mov eax, [r8 + N_A]
    call strip
    mov ebx, [r8 + N_B]
    cmp eax, edx
    je .sel_times
    mov eax, [r8 + N_B]
    call strip
    mov ebx, [r8 + N_A]
    cmp eax, edx
    jne .sel_5
.sel_times:
    ND rcx, ebx
    cmp byte [rcx + N_OP], O_CONST
    je .sel_5
    mov ecx, 1
    call mk_const
    mov r14d, eax
    IMK O_SEL, r13d, ebx, r14d
    mov r14d, eax
    mov r13d, r15d
    xor r15d, r15d
    xor ebx, ebx
    mov r12d, O_MUL
    cmp dword [L(8)], 0
    je .again
    IMK O_MUL, r13d, r14d, 0
    mov r13d, eax
    mov r14d, [L(8)]
    mov r12d, O_MOD
    jmp .again
.sel_5:
    ; m ? max(b, x) : b = max(b, m ? x : b paling kecil). b-nya jadi cuma lewat satu langkah, bisa simd
    xor ebx, ebx
    cmp dword [pj_flat], 0
    jne .gvn
    mov eax, r15d
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .gvn
    mov edi, eax
    mov [L(4)], r13d                ; m
    mov ecx, r14d
    cmp byte [rsi + N_OP], O_AND
    jne .sel_max
    ; m & (x > b) ? x : b itu sama aja
    cmp dword [rsi + N_LO], 0
    jne .gvn
    cmp dword [rsi + N_HI], 1
    jne .gvn
    mov eax, [rsi + N_A]
    mov edx, [rsi + N_B]
    call .sel_part
    je .sel_and
    mov eax, [rsi + N_B]
    mov edx, [rsi + N_A]
    call .sel_part
    jne .gvn
.sel_and:
    mov ebx, eax
    IMK O_SEL, ebx, r14d, r15d
    xor ebx, ebx
    mov ecx, eax
.sel_max:
    mov eax, ecx
    call strip
    cmp byte [rcx + N_OP], O_SEL
    jne .gvn
    mov ecx, eax
    call mm_kind
    test eax, eax
    jz .gvn
    cmp r8d, edi
    je .sel_x
    cmp edx, edi
    jne .gvn
    mov edx, r8d
.sel_x:
    mov ebx, eax
    mov [L(8)], edx
    ND rcx, r15d
    mov eax, [rcx + N_HI]
    cmp ebx, 1
    jne .sel_edge
    mov eax, [rcx + N_LO]
.sel_edge:
    mov ecx, eax
    call mk_const
    mov edi, eax
    mov edx, [L(8)]
    IMK O_SEL, [L(4)], edx, edi
    mov r14d, eax
    cmp ebx, 1
    jne .sel_min
    IMK O_CMP, r14d, r15d, 0, C_GT
    jmp .sel_cond
.sel_min:
    IMK O_CMP, r14d, r15d, 0, C_LT
.sel_cond:
    mov r13d, eax
    xor ebx, ebx
    jmp .again
; bagian eax = perbandingan yang make b (edi)? z kalo iya, m-nya jadi edx
.sel_part:
    push rdx
    call strip
    mov edx, eax
    cmp byte [rcx + N_OP], O_CMP
    jne .sel_p
    push rcx
    mov eax, [rcx + N_A]
    call strip
    pop rcx
    cmp eax, edi
    je .sel_p
    mov eax, [rcx + N_B]
    call strip
    cmp eax, edi
.sel_p:
    pop rax
    jne .sel_pr
    mov [L(4) + 8], eax
    mov eax, edx
    cmp eax, eax
.sel_pr:
    ret

; ---- banding
.cmp:
    mov eax, r13d
    call strip
    mov edx, eax
    mov eax, r14d
    call strip
    cmp eax, edx
    jne .cmp_1
    ; x dibanding x: benar buat EQ GE LE
    mov eax, 0x199
    mov ecx, ebx
    shr eax, cl
    and eax, 1
    mov ecx, eax
    call mk_const
    jmp .ret
.cmp_1:
    ; konstanta di kanan
    cmp byte [rsi + N_OP], O_CONST
    jne .cmp_2
    cmp byte [rdi + N_OP], O_CONST
    je .cmp_2
    xchg r13d, r14d
    xchg rsi, rdi
    mov ecx, ebx
    call cond_swap
    mov ebx, eax
.cmp_2:
    ; (x ^ 0x80000000) < (y ^ 0x80000000): x < y tanpa minus
    lea eax, [rbx - C_LT]
    cmp eax, C_GT - C_LT
    ja .cmp_2b
    call .cmp_flip
    jne .cmp_2b
    cmp byte [rdi + N_OP], O_CONST
    jne .cmp_2x
    mov r13d, [rsi + N_A]
    mov ecx, [rdi + N_LO]
    xor ecx, INT_MIN
    call mk_const
    mov r14d, eax
    jmp .cmp_2u
.cmp_2x:
    xchg rsi, rdi
    call .cmp_flip
    xchg rsi, rdi
    jne .cmp_2b
    mov r13d, [rsi + N_A]
    mov r14d, [rdi + N_A]
.cmp_2u:
    ; dua-duanya di bawah 2147483648: sama aja kayak yang biasa
    ND rax, r13d
    cmp dword [rax + N_LO], 0
    jl .cmp_2t
    ND rax, r14d
    cmp dword [rax + N_LO], 0
    jge .again
.cmp_2t:
    add ebx, C_ULT - C_LT
    jmp .again
; node rsi = x ^ 0x80000000? z kalo iya
.cmp_flip:
    cmp byte [rsi + N_OP], O_XOR
    jne .cmp_fr
    mov eax, [rsi + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .cmp_fr
    cmp dword [rax + N_LO], INT_MIN
.cmp_fr:
    ret
.cmp_2b:
    call cmp_range
    cmp eax, 2
    je .cmp_3
    mov ecx, eax
    call mk_const
    jmp .ret
.cmp_3:
    cmp byte [rdi + N_OP], O_CONST
    jne .gvn
    mov ecx, [rdi + N_LO]
    ; <= k jadi < k+1, > k jadi >= k+1
    cmp ebx, C_LE
    je .cmp_le
    cmp ebx, C_GT
    jne .cmp_4
    mov ebx, C_GE
    jmp .cmp_inc
.cmp_le:
    mov ebx, C_LT
.cmp_inc:
    inc ecx
    call mk_const
    mov r14d, eax
    jmp .again
.cmp_4:
    cmp ebx, C_NE
    ja .cmp_ineq
    ; bool dibanding 0/1
    cmp dword [rsi + N_LO], 0
    jne .cmp_5
    cmp dword [rsi + N_HI], 1
    jne .cmp_5
    mov eax, ecx
    xor eax, ebx
    cmp eax, 1
    jne .cmp_not
    TO_A
.cmp_not:
    ; kebalikan bool selalu ditulis x == 0
    mov eax, r13d
    call strip
    cmp byte [rcx + N_OP], O_CMP
    jne .cmp_not_eq
    movzx ebx, word [rcx + N_AUX]
    xor ebx, 1
    mov r13d, [rcx + N_A]
    mov r14d, [rcx + N_B]
    jmp .again
.cmp_not_eq:
    cmp ebx, C_EQ
    je .cmp_5
    mov ebx, C_EQ
    xor ecx, ecx
    call mk_const
    mov r14d, eax
    jmp .again
.cmp_5:
    BASE_A
    cmp byte [rsi + N_OP], O_ADD
    jne .cmp_6
    ; x + k1 == k2
    mov edx, [rsi + N_B]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_CONST
    jne .gvn
    mov ecx, [rdi + N_LO]
    sub ecx, [rdx + N_LO]
    mov r13d, [rsi + N_A]
    call mk_const
    mov r14d, eax
    jmp .again
.cmp_6:
    cmp byte [rsi + N_OP], O_SUB
    jne .cmp_7
    ; x - y == 0
    cmp dword [rdi + N_LO], 0
    jne .cmp_7
    mov r13d, [rsi + N_A]
    mov r14d, [rsi + N_B]
    jmp .again
.cmp_7:
    cmp byte [rsi + N_OP], O_AND
    je .cmp_bit
    ; x / d == 0, x >> k == 0, x-nya ga pernah minus: x < d
    call quot_at
    jz .cmp_mod
    cmp dword [rdi + N_LO], 0
    jne .gvn
    mov ecx, edx
    add rcx, [ir]
    cmp dword [rcx + N_LO], 0
    jl .gvn
    add ebx, C_LT
    mov r13d, edx
    mov ecx, eax
    call mk_const
    mov r14d, eax
    jmp .again
.cmp_bit:
    ; (x >> k) & m == 0: bitnya diliat langsung di x, geserannya ga usah disimpen
    cmp dword [rdi + N_LO], 0
    jne .gvn
    call bit_at
    jz .gvn
    mov [L(4)], ebx
    mov edi, edx
    mov ecx, eax
    call mk_const
    mov r14d, eax
    IMK O_AND, edi, r14d, 0
    mov r13d, eax
    xor ecx, ecx
    call mk_const
    mov r14d, eax
    mov ebx, [L(4)]
    jmp .again
.cmp_mod:
    cmp byte [rsi + N_OP], O_MOD
    jne .gvn
    ; x % 2^k == 0: cukup liat bit bawahnya
    cmp dword [rdi + N_LO], 0
    jne .gvn
    mov edx, [rsi + N_B]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_CONST
    jne .gvn
    mov ecx, [rdx + N_LO]
    cmp ecx, 0
    jle .gvn
    lea eax, [ecx - 1]
    test eax, ecx
    jnz .cmp_div
    mov ecx, eax
    call mk_const
    mov [L(4)], ebx
    mov r14d, eax
    IMK O_AND, [rsi + N_A], r14d, 0
    mov r13d, eax
    xor ecx, ecx
    call mk_const
    mov r14d, eax
    mov ebx, [L(4)]
    jmp .again
.cmp_div:
    ; x % d == 0, d ganjil: kali kebalikan d (mod 2^32), hasilnya kecil cuma kalo habis dibagi
    test ecx, 1
    jz .gvn
    mov edi, ecx
    call inverse
    mov [L(4)], eax
    mov eax, [rsi + N_A]
    mov r13d, eax
    ND rcx, eax
    xor r8d, r8d
    mov eax, -1
    cmp dword [rcx + N_LO], 0
    jge .inv_pos
    mov eax, INT_MAX
.inv_pos:
    xor edx, edx
    div edi
    mov edi, eax                    ; batas
    ND rcx, r13d
    cmp dword [rcx + N_LO], 0
    jge .inv_go
    mov r8d, edi
.inv_go:
    mov [L(28)], r8d
    mov ecx, [L(4)]
    call mk_const
    MK O_MUL, r13d, eax, 0
    mov r13d, eax
    mov ecx, [L(28)]
    add edi, ecx
    call mk_const
    MK O_ADD, r13d, eax, 0
    mov r13d, eax
    mov ecx, edi
    call mk_const
    mov r14d, eax
    lea ebx, [rbx + C_ULE]          ; EQ jadi ULE, NE jadi UGT
    mov dword [mk_lo], 0
    mov dword [mk_hi], 1
    jmp .again
.cmp_ineq:
    ; x + k1 < k2, asal ga ada yang muter
    BASE_A
    cmp byte [rsi + N_OP], O_ADD
    je .cmp_i_add
    ; x / d < k, k-nya positif: x < k * d
    cmp ebx, C_GE
    ja .gvn
    mov ecx, [rdi + N_LO]
    cmp ecx, 0
    jle .gvn
    push rcx
    push rcx
    call quot_at
    pop rcx
    pop rcx
    jz .gvn
    IMULO eax, ecx, .gvn
    mov r13d, edx
    mov ecx, eax
    call mk_const
    mov r14d, eax
    jmp .again
.cmp_i_add:
    mov edx, [rsi + N_B]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_CONST
    jne .gvn
    mov ecx, [rdx + N_LO]
    mov edx, [rsi + N_A]
    add rdx, [ir]
    mov eax, [rdx + N_LO]
    add eax, ecx
    jo .gvn
    mov eax, [rdx + N_HI]
    add eax, ecx
    jo .gvn
    mov eax, [rdi + N_LO]
    sub eax, ecx
    jo .gvn
    cmp ebx, C_ULT
    jae .gvn
    mov r13d, [rsi + N_A]
    mov ecx, eax
    call mk_const
    mov r14d, eax
    jmp .again

; ---- baca elemen array
.load:
    call index_fold
    mov ecx, r15d
    mov rax, [av_ver]
    mov r14d, [rax + rcx * 4]
    ; barusan diisi? ga usah baca memori lagi
    mov rax, [fw_ver]
    cmp [rax + rcx * 4], r14d
    jne .fw_old
    test r14d, r14d
    jz .gvn
    mov rax, [fw_d]
    mov edx, [rax + rcx * 4]
    cmp edx, [L(0)]
    jne .gvn
    mov eax, r13d
    test eax, eax
    jz .fw_idx
    call strip
.fw_idx:
    mov ecx, r15d
    mov rdx, [fw_idx]
    cmp [rdx + rcx * 4], eax
    jne .gvn
    mov rax, [fw_val]
    mov eax, [rax + rcx * 4]
    jmp .wrap
.fw_old:
    ; yang terakhir kecatat ada di cabang benar, padahal kita di else nya: yang masih berlaku yang sebelumnya.
    ; unit ini belum pernah nyimpen ke situ: isinya punya unit lain
    cmp dword [rax + rcx * 4], 0
    je .gvn
    test r14d, r14d
    jz .gvn
    mov rdx, rcx
    shl rdx, 4
    add rdx, [fw_old]
    cmp [rdx], r14d
    jne .gvn
    mov eax, [L(0)]
    cmp [rdx + 8], eax
    jne .gvn
    mov eax, r13d
    test eax, eax
    jz .fw_old_idx
    call strip
.fw_old_idx:
    cmp [rdx + 4], eax
    jne .gvn
    mov eax, [rdx + 12]
    jmp .wrap

; ---- pecahan. yang dipake cuma aturan yang hasilnya persis sama sampai bit terakhir
.f_sel:
    cmp r14d, r15d
    je .f_b
    cmp byte [rsi + N_OP], O_CONST
    jne .f_sel_go
    cmp dword [rsi + N_LO], 0
    jne .f_b
    mov r14d, r15d
.f_b:
    mov eax, r14d
    jmp .wrap
.f_sel_go:
    call range_of
    jmp .gvn
.float:
    call range_of
    call range_meet
    cmp r12d, O_I2F
    je .f_i2f
    cmp r12d, O_F2I
    je .f_f2i
%ifndef CPU_ARM64
    cmp r12d, O_FNEG
    jne .f_go
    test r14d, r14d
    jnz .f_go
    xor ecx, ecx
    mov edx, 0x80000000
    call mk_fconst
    mov r14d, eax
    ND rdi, eax
.f_go:
%endif
    cmp byte [rsi + N_OP], O_FCONST
    jne .f_right
    cmp r12d, O_FNEG
    je .f_fold
    cmp byte [rdi + N_OP], O_FCONST
    jne .f_left
.f_fold:
    call fold_float
    cmp r12d, O_FCMP
    jne .f_num
    mov ecx, eax
    call mk_const
    jmp .ret
.f_num:
    mov ecx, [ff_val]
    mov edx, [ff_val + 4]
    call mk_fconst
    jmp .ret
.f_i2f:
    cmp byte [rsi + N_OP], O_CONST
    je .f_fold
    jmp .gvn
.f_f2i:
    ; int yang tadinya dijadiin pecahan: ya balik lagi
    mov eax, [rsi + N_A]
    cmp byte [rsi + N_OP], O_I2F
    je .wrap
    cmp byte [rsi + N_OP], O_FCONST
    jne .gvn
    mov eax, [rsi + N_C]
    mov edx, [rsi + N_D]
    call flt_int
    mov ecx, eax
    call mk_const
    jmp .ret
.f_left:
    ; konstanta di kanan
    cmp r12d, O_FADD
    je .f_swap
    cmp r12d, O_FMUL
    jne .gvn
.f_swap:
    xchg r13d, r14d
    xchg rsi, rdi
.f_right:
    cmp r12d, O_FNEG
    je .f_neg
    cmp byte [rdi + N_OP], O_FCONST
    jne .f_vars
    cmp dword [rdi + N_C], 0
    jne .gvn
    mov edx, [rdi + N_D]
    cmp r12d, O_FADD
    je .f_add
    cmp r12d, O_FSUB
    je .f_sub
    cmp r12d, O_FMUL
    je .f_mul
    cmp r12d, O_FDIV
    jne .gvn
    ; bagi pangkat dua = kali kebalikannya
    cmp edx, 0x3FF00000
    je .f_a
    test edx, 0xFFFFF
    jnz .gvn
    mov eax, edx
    and eax, 0x7FF00000
    cmp eax, 0x00100000
    jb .gvn
    cmp eax, 0x7FD00000
    ja .gvn
    and edx, 0x80000000
    or edx, 0x7FE00000
    sub edx, eax
    xor ecx, ecx
    call mk_fconst
    mov r14d, eax
    mov r12d, O_FMUL
    jmp .again
.f_mul:
    cmp edx, 0x3FF00000
    je .f_a
    mov eax, O_FNEG
    cmp edx, 0xBFF00000
    je .f_neg_1
    cmp edx, 0x40000000
    jne .gvn
    mov r14d, r13d
    mov r12d, O_FADD
    jmp .again
.f_neg_1:
    mov r12d, eax
    xor r14d, r14d
    jmp .again
.f_add:
    cmp edx, 0x80000000             ; x + -0
    je .f_a
    ; uint jadi pecahan: (x ^ 0x80000000) + 2147483648.0. kalo x-nya pasti muat di int, langsung aja
    cmp edx, 0x41E00000
    jne .gvn
    cmp byte [rsi + N_OP], O_I2F
    jne .gvn
    mov eax, [rsi + N_A]
    call strip
    cmp byte [rcx + N_OP], O_XOR
    jne .gvn
    mov eax, [rcx + N_A]
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .gvn
    cmp dword [rdx + N_LO], INT_MIN
    jne .gvn
    ND rcx, eax
    cmp dword [rcx + N_LO], 0
    jl .gvn
    mov r13d, eax
    xor r14d, r14d
    mov r12d, O_I2F
    jmp .again
.f_a:
    TO_A
.f_sub:
    test edx, edx                   ; x - 0
    jz .f_a
    jmp .gvn
.f_neg:
    cmp byte [rsi + N_OP], O_FNEG
    jne .gvn
    mov eax, [rsi + N_A]
    jmp .wrap
.f_vars:
    cmp r12d, O_FADD
    je .f_minus
    cmp r12d, O_FMUL
    jne .gvn
.f_order:
    cmp r13d, r14d
    jbe .gvn
    xchg r13d, r14d
    jmp .gvn
.f_minus:
    ; a + -b = a - b
    cmp byte [rdi + N_OP], O_FNEG
    je .f_minus_b
    cmp byte [rsi + N_OP], O_FNEG
    jne .f_order
    xchg r13d, r14d
    xchg rsi, rdi
.f_minus_b:
    mov r14d, [rdi + N_A]
    mov r12d, O_FSUB
    jmp .again

; ---- cari yang kembar, kalo ga ada baru dibikin
.gvn:
    mov eax, r13d
    call strip
    mov [L(8)], eax
    xor eax, eax
    cmp r12d, O_LOAD
    je .key_b
    mov eax, r14d
    call strip
.key_b:
    mov [L(12)], eax
    mov eax, r15d
    cmp r12d, O_SEL
    jne .key_c
    call strip
.key_c:
    mov [L(16)], eax
    ; operand yang boleh dibolak-balik diurutin biar kembarnya ketemu
    cmp r12d, O_XOR
    ja .sorted
    cmp r12d, O_SUB
    je .sorted
    mov ecx, [L(12)]
    mov eax, ecx
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    je .sorted
    mov eax, [L(8)]
    cmp eax, ecx
    jbe .sorted
    mov [L(8)], ecx
    mov [L(12)], eax
    xchg r13d, r14d
.sorted:
    mov eax, [L(16)]
    mov ecx, r12d
    imul ecx, ecx, 0x2F0B4C47
    lea ecx, [ecx + ebx * 8]
    add ecx, [L(8)]
    imul ecx, ecx, 0x9E3779B1
    add ecx, [L(12)]
    imul ecx, ecx, 0x85EBCA6B
    add ecx, eax
    add ecx, [L(0)]
    imul ecx, ecx, 0xC2B2AE35
    shr ecx, 18
    lea rdi, [hash]
    lea rdi, [rdi + rcx * 4]
.find:
    mov eax, [rdi]
    test eax, eax
    jz .create
    mov esi, eax
    add rsi, [ir]
    ; region yang udah ditutup ga kepake lagi, sekalian dibuang
    mov ecx, [rsi + N_RG]
    add rcx, [ir]
    cmp byte [rcx + RG_OPEN], 0
    jne .alive
    ; kecuali cabang satunya: hitungan pecahan yang kembar di dua cabang cukup sekali aja, sebelum if-nya
    call .twin
    jne .closed
    cmp byte [rsi + N_FL], FL_FLT
    jne .closed
    cmp r12d, O_FADD
    jb .next
    cmp r12d, O_I2F
    jbe .alive
    jmp .next
.closed:
    mov ecx, [rsi + N_MAP]
    mov [rdi], ecx
    jmp .find
.alive:
    movzx ecx, byte [rsi + N_OP]
    cmp ecx, r12d
    jne .next
    movzx ecx, word [rsi + N_AUX]
    cmp ecx, ebx
    jne .next
    mov ecx, [rsi + N_D]
    cmp ecx, [L(0)]
    jne .next
    mov eax, [rsi + N_A]
    call strip
    cmp eax, [L(8)]
    jne .next
    cmp r12d, O_LOAD
    jne .cmp_b
    cmp [rsi + N_B], r14d
    jne .next
    jmp .cmp_c
.cmp_b:
    mov eax, [rsi + N_B]
    call strip
    cmp eax, [L(12)]
    jne .next
.cmp_c:
    mov eax, [rsi + N_C]
    cmp r12d, O_SEL
    jne .cmp_c1
    call strip
.cmp_c1:
    cmp eax, [L(16)]
    jne .next
    mov eax, [rsi + N_RG]
    add rax, [ir]
    cmp byte [rax + RG_OPEN], 0
    je .lift
    mov eax, [rdi]
    jmp .wrap
.lift:
    mov eax, [L(8)]
    mov [rsi + N_A], eax
    mov eax, [L(12)]
    mov [rsi + N_B], eax
    mov ecx, [rsi + N_NEXT]
    mov edx, [rsi + N_PREV]
    mov eax, ecx
    add rax, [ir]
    mov [rax + N_PREV], edx
    mov eax, edx
    add rax, [ir]
    mov [rax + N_NEXT], ecx
    call .twin
    mov ecx, [rdx + RG_PAR]
    mov [rsi + N_RG], ecx
    push qword [ins_at]
    push qword [ins_at]
    mov ecx, [rdx + RG_IF]
    mov [ins_at], ecx
    mov rax, rsi
    mov edx, [rdi]
    call nd_link
    pop rcx
    pop rcx
    mov [ins_at], ecx
    mov eax, [rdi]
    jmp .wrap
; node rsi ada di cabang benar yang barusan ditutup, terus sekarang lagi di cabang salahnya (atau sesudah
; if-nya)? z kalo iya, rdx = region cabang salahnya
.twin:
    mov ecx, [rsi + N_RG]
    mov eax, [rg_cur]
    mov edx, eax
    add rdx, [ir]
    cmp ecx, [rdx + RG_SIB]
    je .tw_r
    mov edx, [rg_last]
    add rdx, [ir]
    cmp eax, [rdx + RG_PAR]
    jne .tw_r
    cmp ecx, [rdx + RG_SIB]
.tw_r:
    ret
.next:
    lea rdi, [rsi + N_MAP]
    jmp .find

.create:
    cmp r12d, O_LOAD
    jne .fresh
    test r14d, r14d
    jz .fresh
    cmp dword [sweep], 0
    jne .fresh
    mov ecx, r13d
    mov edx, [L(0)]
    mov r8d, r15d
    call fw_walk
    test eax, eax
    jnz .wrap
    mov ecx, r13d
    mov edx, [L(0)]
    mov r8d, r15d
    mov r9d, r14d
    call ld_join
    test eax, eax
    jnz .wrap
.fresh:
    call find_home
    mov esi, eax
    mov ecx, r12d
    call nd_raw
    mov [rax + N_AUX], bx
    mov ecx, [L(0)]
    mov [rax + N_D], ecx
    lea ecx, [r12d - O_FADD]
    cmp ecx, O_I2F - O_FADD
    jbe .mark
    cmp r12d, O_SEL
    jne .not_sel
    ND rcx, r14d
    movzx ecx, byte [rcx + N_FL]
    and ecx, FL_FLT
    cmp ecx, FL_FLT
    je .mark
    jmp .marked
.not_sel:
    cmp r12d, O_LOAD
    jne .marked
    VARP rcx, r15d
    cmp word [rcx + VR_TYPE], TY_FLOAT
    jne .marked
.mark:
    mov byte [rax + N_FL], FL_FLT
.marked:
    mov rdi, rax
    mov [L(4)], edx
    test esi, esi
    jnz .hoisted
    mov [rdi + N_A], r13d
    mov [rdi + N_B], r14d
    mov [rdi + N_C], r15d
    mov ecx, [mk_lo]
    mov [rdi + N_LO], ecx
    mov ecx, [mk_hi]
    mov [rdi + N_HI], ecx
    mov ecx, [rg_cur]
    mov [rdi + N_RG], ecx
    call nd_link
    jmp .hash_in
.hoisted:
    ; ditaruh sebelum loop esi. jangkauannya dihitung ulang tanpa info dari dalam loop
    mov ecx, [L(8)]
    mov [rdi + N_A], ecx
    mov ecx, [L(12)]
    cmp r12d, O_LOAD
    jne .h_b
    mov ecx, r14d
.h_b:
    mov [rdi + N_B], ecx
    mov ecx, [L(16)]
    mov [rdi + N_C], ecx
    push qword [ins_at]
    push rdx
    mov ecx, esi
    call before_loop
    mov [ins_at], eax
    pop rdx
    mov rax, rdi
    mov ecx, esi
    add rcx, [ir]
    mov ecx, [rcx + N_RG]
    mov [rdi + N_RG], ecx
    call nd_link
    pop rcx
    mov [ins_at], ecx
    push r15
    mov r15d, [rdi + N_C]
    push rdi
    mov esi, [rdi + N_A]
    add rsi, [ir]
    mov edi, [rdi + N_B]
    cmp r12d, O_LOAD
    jne .h_rng
    xor edi, edi
.h_rng:
    add rdi, [ir]
    call range_of
    pop rdi
    pop r15
    mov ecx, [rl]
    mov [rdi + N_LO], ecx
    mov ecx, [rh]
    mov [rdi + N_HI], ecx
.hash_in:
    ; kunci hashnya dihitung lagi (alamat ember udah kegeser)
    mov ecx, r12d
    imul ecx, ecx, 0x2F0B4C47
    lea ecx, [ecx + ebx * 8]
    add ecx, [L(8)]
    imul ecx, ecx, 0x9E3779B1
    add ecx, [L(12)]
    imul ecx, ecx, 0x85EBCA6B
    add ecx, [L(16)]
    add ecx, [L(0)]
    imul ecx, ecx, 0xC2B2AE35
    shr ecx, 18
    lea rax, [hash]
    lea rax, [rax + rcx * 4]
    mov ecx, [rax]
    mov [rdi + N_MAP], ecx
    mov ecx, [L(4)]
    mov [rax], ecx
    mov eax, ecx

; eax = hasil. kalo di sini ketauan lebih sempit dari catatan nodenya, bungkus PI
.wrap:
    call mk_narrow
.ret:
.held:
    ENDF

; ecx = marker loop -> eax = tempat nyisipin sebelum loop itu (sebelum salinan awal phi-nya)
before_loop:
    add rcx, [ir]
    mov eax, [rcx + N_HI]
    test eax, eax
    jnz .r
    mov rdx, rcx
.l:
    mov eax, [rdx + N_PREV]
    mov edx, eax
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_ARG
    je .l
    mov eax, [rdx + N_NEXT]
    mov [rcx + N_HI], eax
.r:
    ret

; eax = node, dibungkus PI kalo [mk_lo, mk_hi] lebih sempit dari jangkauannya
mk_narrow:
    mov ecx, eax
    add rcx, [ir]
    mov edx, [mk_lo]
    cmp edx, [rcx + N_LO]
    jg .yes
    mov edx, [mk_hi]
    cmp edx, [rcx + N_HI]
    jl .yes
    ret
.yes:
    push rbx
    push rsi
    mov ebx, eax
    mov edx, [rcx + N_LO]
    cmp edx, [mk_lo]
    jle .lo
    mov [mk_lo], edx
.lo:
    mov edx, [rcx + N_HI]
    cmp edx, [mk_hi]
    jge .hi
    mov [mk_hi], edx
.hi:
    ; jangkauan kosong: kodenya ga mungkin kejalan, biarin aja
    mov ecx, [mk_lo]
    cmp ecx, [mk_hi]
    jg .as_is
    je .const
    mov ecx, O_PI
    call nd_new
    mov esi, edx
    mov ecx, [mk_lo]
    mov [rax + N_LO], ecx
    mov [rax + N_C], ecx
    mov ecx, [mk_hi]
    mov [rax + N_HI], ecx
    mov [rax + N_D], ecx
    mov ecx, ebx
    add rcx, [ir]
    cmp byte [rcx + N_OP], O_PI
    jne .no_tz
    mov cx, [rcx + N_AUX]
    mov [rax + N_AUX], cx
.no_tz:
    push rax
    mov eax, ebx
    call strip
    pop rcx
    mov [rcx + N_A], eax
    mov eax, esi
    pop rsi
    pop rbx
    ret
.const:
    call mk_const
    pop rsi
    pop rbx
    ret
.as_is:
    mov eax, ebx
    pop rsi
    pop rbx
    ret

; ecx = node, edx = batas bawah, r8d = batas atas -> eax = node yang jangkauannya udah dipersempit
mk_pi_range:
    mov [mk_lo], edx
    mov [mk_hi], r8d
    mov eax, ecx
    jmp mk_narrow

; ecx = 2^k -> eax = k
bit_no:
    xor eax, eax
.l:
    shr ecx, 1
    test ecx, ecx
    jz .r
    inc eax
    jmp .l
.r:
    ret

; ecx = kondisi -> eax = kondisi kalo kiri kanannya dituker
cond_swap:
    mov eax, ecx
    cmp ecx, C_NE
    jbe .r
    mov eax, 7
    cmp ecx, C_GT
    jbe .s
    mov eax, 15
.s:
    sub eax, ecx
.r:
    ret

; ebx = kondisi, rsi/rdi = node kiri/kanan. eax = 0/1 kalo udah pasti, 2 kalo belum
cmp_range:
    cmp ebx, C_ULT
    jae .maybe
    mov ecx, ebx
    and ecx, 1
    mov eax, [rsi + N_LO]
    mov edx, [rsi + N_HI]
    cmp ebx, C_NE
    jbe .eq
    cmp ebx, C_GE
    jbe .lt
    ; a <= b
    cmp edx, [rdi + N_LO]
    jle .yes
    cmp eax, [rdi + N_HI]
    jg .no
    jmp .maybe
.lt:
    cmp edx, [rdi + N_LO]
    jl .yes
    cmp eax, [rdi + N_HI]
    jge .no
.maybe:
    mov eax, 2
    ret
.eq:
    cmp eax, [rdi + N_HI]
    jg .no
    cmp edx, [rdi + N_LO]
    jl .no
    cmp eax, edx
    jne .maybe
    cmp eax, [rdi + N_LO]
    jne .maybe
    cmp eax, [rdi + N_HI]
    jne .maybe
.yes:
    mov eax, 1
    xor eax, ecx
    ret
.no:
    mov eax, ecx
    ret

; ecx = node (x + k), edx = node y. nz kalo x + k tetap di loop sekarang tapi y berubah
; (berarti jangan dibongkar, biar x + k bisa keluar loop)
hoist_split:
    push rbx
    mov ebx, edx
    mov eax, ecx
    call node_dep
    mov edx, eax
    mov eax, ebx
    mov ebx, edx
    call node_dep
    mov ecx, [rg_cur]
    add rcx, [ir]
    mov ecx, [rcx + RG_DEP]
    cmp eax, ecx
    jne .no
    cmp ebx, ecx
    jae .no
    mov eax, 1
    test eax, eax
    pop rbx
    ret
.no:
    xor eax, eax
    test eax, eax
    pop rbx
    ret

; eax = node -> eax = kedalaman loop tempat dia dibikin
node_dep:
    call strip
    mov ecx, [rcx + N_RG]
    add rcx, [ir]
    mov eax, [rcx + RG_DEP]
    ret

%define FOLD_MAX 0x1000000       ; paling jauh segini angka yang nempel di alamat
; index r13d dipecah jadi node + konstanta (r13d, [L(0)] punya mk_r)
index_fold:
.l:
    test r13d, r13d
    jz .r
    mov eax, r13d
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .var
    mov eax, [rax + N_LO]
    add [L(0) + 8], eax
    xor r13d, r13d
    ret
.var:
    mov eax, r13d
    call strip
    cmp byte [rcx + N_OP], O_ADD
    jne .r
    mov edx, [rcx + N_B]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_CONST
    jne .r
    mov eax, [rcx + N_A]
%ifndef CPU_X86
    ; alamat 64-bit: bagian variabelnya ga boleh minus, jumlahnya ga boleh muter, terus angkanya
    ; harus tetep muat 32 bit sesudah dikali ukuran elemennya
    mov r8d, [rdx + N_LO]
    add r8d, [L(0) + 8]
    add r8d, FOLD_MAX
    cmp r8d, FOLD_MAX * 2
    ja .r
    push rax
    add rax, [ir]
    mov r8d, [rax + N_LO]
    mov r9d, [rax + N_HI]
    pop rax
    test r8d, r8d
    js .r
    add r9d, [rdx + N_LO]
    jo .r
%endif
    mov r13d, eax
    mov eax, [rdx + N_LO]
    add [L(0) + 8], eax
    jmp .l
.r:
    ret

; tempat terbaik buat node op r12d dengan operand [L(8)..] punya mk_r.
; eax = 0: di posisi sekarang, selain itu: nomor marker loop paling luar yang bisa dilewatin
find_home:
    cmp r12d, O_PUREEND
    ja .here
    cmp r12d, O_DIV
    je .div
    cmp r12d, O_MOD
    je .div
    cmp r12d, O_LOAD
    je .load
    cmp r12d, O_GCD
    jne .ok
    cmp ebx, SH_DIV
    jae .div
    jmp .ok
    ; jendela teks: yang ngejamin indexnya cek di depan versi loop ini, jadi jangan keluar dari versinya
.window:
    cmp dword [fc_phi], 0
    je .here
    mov r8d, [fc_rg]
    ND rax, r8d
    mov r9d, [rax + RG_LVL]
    jmp .ok_deep
.ok:
    ; region operand paling dalam
    mov r8d, H_ROOT
    mov r9d, 0
.ok_deep:
    mov eax, [L(8) + 8]
    call .deep
    cmp r12d, O_LOAD
    je .ver
    mov eax, [L(12) + 8]
    call .deep
    cmp r12d, O_SEL
    jne .climb
    mov eax, [L(16) + 8]
    call .deep
.climb:
    mov ecx, [rg_cur]
    xor eax, eax
.up:
    cmp ecx, r8d
    je .done
    add rcx, [ir]
    mov edx, [rcx + RG_LOOP]
    test edx, edx
    jz .par
    mov eax, edx
.par:
    mov ecx, [rcx + RG_PAR]
    test ecx, ecx
    jnz .up
.here:
    xor eax, eax
.done:
    ret
.ver:
    mov rax, [av_rg]
    mov ecx, r15d
    mov eax, [rax + rcx * 4]
    test eax, eax
    jz .climb
    mov edx, eax
    add rdx, [ir]
    mov edx, [rdx + RG_LVL]
    cmp edx, r9d
    jbe .climb
    mov r8d, eax
    jmp .climb
; region node eax ikut dihitung
.deep:
    test eax, eax
    jz .deep_r
    add rax, [ir]
    mov eax, [rax + N_RG]
    mov edx, eax
    add rdx, [ir]
    mov edx, [rdx + RG_LVL]
    cmp edx, r9d
    jbe .deep_r
    mov r9d, edx
    mov r8d, eax
.deep_r:
    ret
.div:
    ; cuma boleh pindah kalo pembaginya pasti bukan nol
    mov eax, [L(12) + 8]
    add rax, [ir]
    cmp dword [rax + N_LO], 0
    jg .ok
    cmp dword [rax + N_HI], 0
    jl .ok
    jmp .here
.load:
    ; cuma boleh pindah kalo indexnya pasti di dalam array
    mov ecx, r15d
    call is_win
    jnz .window
    shl rcx, 5
    add rcx, [g_vars]
    mov ecx, [rcx + VR_ALEN]
    mov eax, [L(8) + 8]
    test eax, eax
    jnz .load_var
    mov edx, [L(0) + 8]
    dec edx
    cmp edx, ecx
    jae .here
    jmp .ok
.load_var:
    add rax, [ir]
    mov edx, [rax + N_LO]
    add edx, [L(0) + 8]
    jo .here
    cmp edx, 1
    jl .here
    mov edx, [rax + N_HI]
    add edx, [L(0) + 8]
    jo .here
    cmp edx, ecx
    jg .here
    jmp .ok

; sisa bagi yang udah ketauan dari bentuknya: ecx = a, edx = pembagi (positif).
; eax = sisanya (0..pembagi - 1), -1 kalo ga ketauan
mod_known:
    push rbx
    push rbx
    mov ebx, edx
    call cong
    cmp edx, -1
    je .no
    ; langkahnya harus kelipatan pembagi
    mov ecx, eax
    mov eax, edx
    xor edx, edx
    div ebx
    test edx, edx
    jnz .no
    mov eax, ecx
    cdq
    idiv ebx
    mov eax, edx
    test eax, eax
    jns .r
    add eax, ebx
    jmp .r
.no:
    mov eax, -1
.r:
    pop rbx
    pop rbx
    ret

; (p + k) / d, p kelipatan d + sisa yang pasti: p / d + angka. ecx = p + k, edx = d.
; balik eax = p (0 = ga bisa), edx = angkanya
FUNC div_split
    mov r12d, edx
    mov eax, ecx
    call strip
    cmp byte [rcx + N_OP], O_ADD
    jne .no
    mov esi, [rcx + N_A]
    mov eax, [rcx + N_B]
    ND rdi, eax
    cmp byte [rdi + N_OP], O_CONST
    jne .no
    cmp dword [rdi + N_LO], 0
    jl .no
    ND rbx, esi
    cmp dword [rbx + N_LO], 0
    jl .no
    mov eax, [rbx + N_HI]
    add eax, [rdi + N_LO]
    jo .no
    mov ecx, esi
    mov edx, r12d
    call mod_known
    cmp eax, -1
    je .no
    add eax, [rdi + N_LO]
    jo .no
    xor edx, edx
    div r12d
    mov edx, eax
    mov eax, esi
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; node ecx kongruen sama apa kalo % edx-nya di dalam dibuang? balik eax = node baru, 0 = ga ada
; yang bisa dibuang (atau hasilnya bisa muter). (x % m + y) % m = (x + y) % m, jadi rantai
; sisa bagi cukup ngitung sisanya sekali di ujung
FUNC absorb, 16
    mov r12d, edx
    mov eax, ecx
    call strip
    mov rbx, rcx
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_MOD
    je .mod
    cmp eax, O_ADD
    je .add
    cmp eax, O_MUL
    je .mul
    cmp eax, O_SHL
    je .shl
    jmp .no
.mod:
    mov eax, [rbx + N_B]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .no
    cmp [rcx + N_LO], r12d
    jne .no
    mov eax, [rbx + N_A]
    ND rcx, eax
    cmp dword [rcx + N_LO], 0
    jl .no
    jmp .r
.add:
    mov edi, [rbx + N_B]
    mov ecx, [rbx + N_A]
    mov edx, r12d
    call absorb
    test eax, eax
    jnz .add_go
    mov edi, [rbx + N_A]
    mov ecx, [rbx + N_B]
    mov edx, r12d
    call absorb
    test eax, eax
    jz .no
.add_go:
    mov esi, eax
    ND rcx, esi
    ND rdx, edi
    mov eax, [rcx + N_LO]
    add eax, [rdx + N_LO]
    jo .no
    mov eax, [rcx + N_HI]
    add eax, [rdx + N_HI]
    jo .no
    MK O_ADD, esi, edi, 0
    jmp .r
.shl:
    mov ecx, [rbx + N_C]
    cmp ecx, 30
    ja .no
    mov edi, 1
    shl edi, cl
    jmp .scale
.mul:
    mov eax, [rbx + N_B]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .no
    mov edi, [rcx + N_LO]
    cmp edi, 0
    jle .no
.scale:
    mov ecx, [rbx + N_A]
    mov edx, r12d
    call absorb
    test eax, eax
    jz .no
    mov esi, eax
    ND rcx, esi
    mov eax, [rcx + N_LO]
    IMULO eax, edi, .no
    mov eax, [rcx + N_HI]
    IMULO eax, edi, .no
    mov ecx, edi
    call mk_const
    MK O_MUL, esi, eax, 0
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; region cabang else. ecx = marker if, edx = marker else
rg_open_else:
    push rcx
    push rdx
    xor ecx, ecx
    call rg_open
    pop rdx
    mov ecx, eax
    add rcx, [ir]
    mov [rcx + RG_ELSE], edx
    pop rdx
    mov [rcx + RG_IF], edx
    mov edx, [rg_last]
    mov [rcx + RG_SIB], edx
    ret

; region baru di dalam region sekarang. ecx = marker loop (0 = bukan loop)
rg_open:
    push rbx
    push rsi
    mov ebx, ecx
    xor ecx, ecx
    call nd_raw
    mov byte [rax + RG_OPEN], 1
    mov dword [rax + RG_ELSE], 0
    mov [rax + RG_LOOP], ebx
    mov ecx, [rg_cur]
    mov [rax + RG_PAR], ecx
    add rcx, [ir]
    mov r8d, [rcx + RG_LVL]
    inc r8d
    mov [rax + RG_LVL], r8d
    mov r8d, [rcx + RG_DEP]
    test ebx, ebx
    jz .dep
    inc r8d
.dep:
    mov [rax + RG_DEP], r8d
    mov [rg_cur], edx
    mov eax, edx
    pop rsi
    pop rbx
    ret

; tutup region sekarang, balik ke induknya
rg_close:
    mov eax, [rg_cur]
    mov [rg_last], eax
    add rax, [ir]
    mov byte [rax + RG_OPEN], 0
    mov eax, [rax + RG_PAR]
    mov [rg_cur], eax
    ret

; isi array ecx berubah (atau ga ketauan lagi)
mem_bump:
    inc dword [ver_no]
    mov eax, [ver_no]
    mov rdx, [av_ver]
    mov [rdx + rcx * 4], eax
    mov eax, [rg_cur]
    mov rdx, [av_rg]
    mov [rdx + rcx * 4], eax
    ret

; ecx = index, edx = variabel array, r8d = baris. balik eax = index yang udah pasti aman
mk_check:
    push rbx
    push rsi
    push rdi
    mov ebx, ecx
    mov edi, r8d
    mov esi, edx
    shl rsi, 5
    add rsi, [g_vars]
    mov esi, [rsi + VR_ALEN]
    mov eax, ecx
    add rax, [ir]
    cmp dword [rax + N_LO], 1
    jl .need
    cmp [rax + N_HI], esi
    jg .need
.same:
    mov eax, ebx
    pop rdi
    pop rsi
    pop rbx
    ret
.need:
    cmp dword [fc_phi], 0
    je .guard
    mov ecx, ebx
    mov edx, esi
    call fc_try
    test eax, eax
    jnz .safe
.guard:
    mov ecx, O_CHECK
    mov edx, ebx
    mov r9d, esi
    call mk_guard
.safe:
    mov ecx, ebx
    mov edx, 1
    mov r8d, esi
    pop rdi
    pop rsi
    pop rbx
    jmp mk_pi_range

; pengecekan yang idempoten: ecx = op, edx = a, r9d = c, edi = baris. yang udah pernah dicek dilewat
mk_guard:
    push rbx
    push rsi
    push r12
    push r13
    push r14
    mov r12d, ecx
    mov r14d, r9d
    mov eax, edx
    mov r13d, edx
    call strip
    mov ebx, eax
    imul eax, eax, 0x9E3779B1
    add eax, r12d
    add eax, r14d
    imul eax, eax, 0xC2B2AE35
    shr eax, 18
    lea rsi, [hash]
    lea rsi, [rsi + rax * 4]
    mov eax, [rsi]
.find:
    test eax, eax
    jz .new
    mov ecx, eax
    add rcx, [ir]
    movzx edx, byte [rcx + N_OP]
    cmp edx, r12d
    jne .next
    cmp [rcx + N_C], r14d
    jne .next
    mov edx, [rcx + N_RG]
    add rdx, [ir]
    cmp byte [rdx + RG_OPEN], 0
    je .next
    push rcx
    mov eax, [rcx + N_A]
    call strip
    pop rcx
    cmp eax, ebx
    je .r
.next:
    mov eax, [rcx + N_MAP]
    jmp .find
.new:
    mov ecx, r12d
    call nd_new
    mov [rax + N_A], r13d
    mov [rax + N_C], r14d
    mov [rax + N_D], edi
    mov ecx, [rsi]
    mov [rax + N_MAP], ecx
    mov [rsi], edx
.r:
    pop r14
    pop r13
    pop r12
    pop rsi
    pop rbx
    ret

; ecx = pembagi, edx = baris -> eax = pembagi yang pasti bukan nol
mk_divchk:
    xor r9d, r9d
; sama, r9d = pesannya
mk_nonzero:
    mov eax, ecx
    add rax, [ir]
    cmp dword [rax + N_LO], 0
    jg .safe
    cmp dword [rax + N_HI], 0
    jl .safe
    push rbx
    push rdi
    mov ebx, ecx
    mov edi, edx
    mov edx, ecx
    mov ecx, O_DIVCHK
    call mk_guard
    mov ecx, ebx
    mov eax, ebx
    add rax, [ir]
    mov edx, [rax + N_LO]
    mov r8d, [rax + N_HI]
    pop rdi
    pop rbx
    test edx, edx
    jnz .hi
    inc edx
    jmp mk_pi_range
.hi:
    test r8d, r8d
    jnz .safe
    dec r8d
    jmp mk_pi_range
.safe:
    mov eax, ecx
    ret
