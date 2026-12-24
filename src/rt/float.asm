; bagian cetakan buat float, cuma ikut di program yang nyetak atau baca float.
; angkanya dicetak sependek mungkin asal kalo dibaca lagi balik ke nilai yang persis sama (kayak python).
; p_atof dipake compiler juga, jadi dia sama temen-temennya (f_*) ga boleh nyentuh data runtime.


%ifdef CPU_ARM64
%macro F_ADC 2                  ; %1 = %1 + %2 + carry (32-bit)
    %ifidn %2, 0
    dd 0x1A1F0000 | (A_%1 << 5) | A_%1
    %else
    dd 0x1A000000 | (A_%2 << 16) | (A_%1 << 5) | A_%1
    %endif
%endmacro
%macro F_ADC64 1
    dd 0x9A1F0000 | (A_%1 << 5) | A_%1
%endmacro
%macro F_SBB64 1
    dd 0xDA1F0000 | (A_%1 << 5) | A_%1
%endmacro
%macro F_MUL64 1                ; rdx:rax = rax * %1
    dd 0x9BC07C00 | (A_%1 << 16) | (9 << 5) | 11
    dd 0x9B007C00 | (A_%1 << 16) | (9 << 5) | 9
%endmacro
; hasil sama modalnya lewat d30. yang boleh rusak cuma d30 sama d31, sisanya lagi dipake program
%macro F_GET 0                  ; rax = isi d30
    dd 0x9E660000 | (30 << 5) | 9
%endmacro
%macro F_PUT 0                  ; edx:eax -> d30
    shl rdx, 32
    or rax, rdx
    dd 0x9E670000 | (9 << 5) | 30
%endmacro
%else
%macro F_ADC 2
    adc %1, %2
%endmacro
%macro F_ADC64 1
    adc %1, 0
%endmacro
%macro F_SBB64 1
    sbb %1, 0
%endmacro
%macro F_MUL64 1
    mul %1
%endmacro
%ifdef CPU_X86
%macro F_PUT 0
    movd xmm0, eax
    movd xmm1, edx
    punpckldq xmm0, xmm1
%endmacro
%else
%macro F_GET 0
    movq rax, xmm0
%endmacro
%macro F_PUT 0
    shl rdx, 32
    or rax, rdx
    movq xmm0, rax
%endmacro
%endif
%endif

RODATA
    align 8, db 0
%ifdef CPU_X86
pt_flt  dq 4503599627370496.0, 1.0e15, 10.0, 1.0e9
pc_flt  equ PL(pt_flt)
%else
pt_pow5:
%assign f5 1
%rep 28
    dq f5
%assign f5 f5 * 5
%endrep
%endif
CODE_AFTER_RODATA

; [rdi] (ecx dword) = [rdi] * eax + edx -> ecx = banyak dwordnya. rax rdx rusak
f_mul:
    push rsi
    push rbx
    push rdi
    push rcx
    mov ebx, eax
    mov esi, edx
.l:
    mov eax, [rdi]
    mul ebx
    add eax, esi
    F_ADC edx, 0
    mov [rdi], eax
    mov esi, edx
    add rdi, 4
    dec ecx
    jnz .l
    pop rcx
    test esi, esi
    jz .r
    mov [rdi], esi
    inc ecx
.r:
    pop rdi
    pop rbx
    pop rsi
    ret

; [rdi] (ecx dword) *= 5^edx -> ecx
f_pow5:
    push rsi
    mov esi, edx
.big:
    cmp esi, 13
    jb .last
    mov eax, 1220703125
    xor edx, edx
    call f_mul
    sub esi, 13
    jmp .big
.last:
    mov eax, 1
.p:
    dec esi
    js .m
    lea eax, [rax + rax * 4]
    jmp .p
.m:
    xor edx, edx
    call f_mul
    pop rsi
    ret

; [rdi] (ecx dword) <<= edx -> ecx
f_shl:
    push rsi
    mov esi, edx
    push rcx
    mov ecx, edx
    mov eax, 1
    shl eax, cl
    pop rcx
    xor edx, edx
    call f_mul
    shr esi, 5
    test esi, esi
    jz .r
    push rbx
    lea rbx, [rdi + rsi * 4]
    mov edx, ecx
.m:
    mov eax, [rdi + rdx * 4 - 4]
    mov [rbx + rdx * 4 - 4], eax
    dec edx
    jnz .m
    mov edx, esi
.z:
    mov dword [rdi + rdx * 4 - 4], 0
    dec edx
    jnz .z
    pop rbx
    add ecx, esi
.r:
    pop rsi
    ret

; panjang [rdi] (ecx dword, yang teratas bukan nol) dalam bit -> eax
f_bits:
    lea eax, [rcx - 1]
    shl eax, 5
    mov edx, [rdi + rcx * 4 - 4]
.l:
    inc eax
    shr edx, 1
    test edx, edx
    jnz .l
    ret

; bandingin [rdi] sama [rsi], dua-duanya ecx dword. cuma rax yang rusak
f_cmp:
    push rcx
.l:
    mov eax, [rdi + rcx * 4 - 4]
    cmp eax, [rsi + rcx * 4 - 4]
    jne .r
    dec ecx
    jnz .l
    cmp eax, eax
.r:
    pop rcx
    ret

; [rdi] -= [rsi]
f_sub:
    push rcx
    push rsi
    push rdi
%ifdef CPU_X86
    xor eax, eax
.l:
    mov eax, [rdi]
    sbb eax, [rsi]
    mov [rdi], eax
    lea rdi, [rdi + 4]
    lea rsi, [rsi + 4]
    dec ecx
    jnz .l
%else
    push rbx
    xor ebx, ebx
.l:
    mov eax, [rdi]
    mov edx, [rsi]
    sub rax, rdx
    sub rax, rbx
    mov [rdi], eax
    shr rax, 63
    mov ebx, eax
    add rdi, 4
    add rsi, 4
    dec ecx
    jnz .l
    pop rbx
%endif
    pop rdi
    pop rsi
    pop rcx
    ret

; [rdx] = [rdi] + [rsi]
f_add:
    push rcx
    push rsi
    push rdi
    push rbx
%ifdef CPU_X86
    xor eax, eax
.l:
    mov eax, [rdi]
    adc eax, [rsi]
    mov [rdx], eax
    lea rdi, [rdi + 4]
    lea rsi, [rsi + 4]
    lea rdx, [rdx + 4]
    dec ecx
    jnz .l
%else
    xor ebx, ebx
.l:
    mov eax, [rdi]
    add rbx, rax
    mov eax, [rsi]
    add rax, rbx
    mov [rdx], eax
    shr rax, 32
    mov rbx, rax
    add rdi, 4
    add rsi, 4
    add rdx, 4
    dec ecx
    jnz .l
%endif
    pop rbx
    pop rdi
    pop rsi
    pop rcx
    ret

; [rdi] *= 2
f_dbl:
    push rcx
    push rsi
    push rdi
    xor esi, esi
.l:
    mov eax, [rdi]
    mov edx, eax
    shr edx, 31
    lea eax, [rsi + rax * 2]
    mov [rdi], eax
    mov esi, edx
    add rdi, 4
    dec ecx
    jnz .l
    pop rdi
    pop rsi
    pop rcx
    ret

; teks angka di [rsi] -> edx:eax = isi double-nya, rsi = huruf pertama sesudahnya. rbx = tempat kerja.
; hasilnya selalu double yang paling deket
p_atof:
    push rdi
.sp:
    movzx eax, byte [rsi]
    cmp eax, ' '
    je .skip
    cmp eax, 9
    jne .sign
.skip:
    inc rsi
    jmp .sp
.sign:
    xor edi, edi
    cmp eax, '+'
    je .signed
    cmp eax, '-'
    jne .start
    mov edi, 0x80000000
.signed:
    inc rsi
.start:
    push rdi
    push rsi
    xor edx, edx
.int:
    movzx eax, byte [rsi]
    sub eax, '0'
    cmp eax, 9
    ja .int_end
    lea rdx, [rdx + rdx * 4]
    lea rdx, [rax + rdx * 2]
    inc rsi
    jmp .int
.int_end:
    mov rcx, rsi
    sub rcx, [rsp]
    xor edi, edi
    cmp eax, '.' - '0'
    jne .count
    inc rsi
    mov rdi, rsi
.frac:
    movzx eax, byte [rsi]
    sub eax, '0'
    cmp eax, 9
    ja .frac_end
    lea rdx, [rdx + rdx * 4]
    lea rdx, [rax + rdx * 2]
    inc rsi
    jmp .frac
.frac_end:
    sub rdi, rsi
    neg edi
    add ecx, edi
.count:
    test ecx, ecx
    jz .nothing
    add eax, '0'
    or eax, 0x20
    cmp eax, 'e'
    je .slow
    ; angkanya sama 10^pecahan pas di double: sekali bagi udah pasti bener
%ifdef CPU_X86
    cmp ecx, 9
    ja .slow
%else
    cmp ecx, 18
    ja .slow
    mov rax, rdx
    shr rax, 53
    test eax, eax
    jnz .slow
%endif
%ifdef CPU_ARM64
    dd 0x9E620000 | (11 << 5) | 30          ; scvtf d30, x11
%else
    cvtsi2sd xmm0, rdx
%endif
    test edi, edi
    jz .exact
    mov eax, 10
%ifdef CPU_ARM64
.ten:
    dec edi
    jz .by
    lea rax, [rax + rax * 4]
    add rax, rax
    jmp .ten
.by:
    dd 0x9E620000 | (9 << 5) | 31           ; scvtf d31, x9
    dd 0x1E601800 | (31 << 16) | (30 << 5) | 30
%else
    cvtsi2sd xmm1, eax
    movapd xmm2, xmm1
.ten:
    dec edi
    jz .by
    mulsd xmm1, xmm2
    jmp .ten
.by:
    divsd xmm0, xmm1
%endif
.exact:
%ifdef CPU_X86
    movd eax, xmm0
    psrlq xmm0, 32
    movd edx, xmm0
%else
    F_GET
    mov rdx, rax
    shr rdx, 32
    mov eax, eax
%endif
    pop rdi
    pop rdi
    or edx, edi
    pop rdi
    ret
.nothing:
    pop rsi
    pop rdi
    pop rdi
    xor eax, eax
    xor edx, edx
    ret

    ; jalan yang selalu bisa: angka sepanjang apa pun, pake bilangan gede
.slow:
    pop rsi
    mov ecx, F_BIG * 2 / 4
.zero:
    mov dword [rbx + rcx * 4 - 4], 0
    dec ecx
    jnz .zero
    mov [rbx + F_E], ecx
    mov [rbx + F_SIG], ecx
    mov [rbx + F_DOT], ecx
    mov [rbx + F_MORE], ecx
    mov dword [rbx + F_N], 1
.d:
    movzx eax, byte [rsi]
    sub eax, '0'
    cmp eax, 9
    ja .d_not
    inc rsi
    mov edx, eax
    cmp dword [rbx + F_SIG], 800
    jae .d_more
    ; nol di depan ga dihitung
    or eax, [rbx + F_SIG]
    test eax, eax
    jz .d_dot
    inc dword [rbx + F_SIG]
    mov eax, 10
    mov ecx, [rbx + F_N]
    mov rdi, rbx
    call f_mul
    mov [rbx + F_N], ecx
.d_dot:
    mov eax, [rbx + F_DOT]
    sub [rbx + F_E], eax
    jmp .d
    ; sesudah 800 angka cukup tau ada yang bukan nol apa ga
.d_more:
    or [rbx + F_MORE], edx
    mov eax, 1
    sub eax, [rbx + F_DOT]
    add [rbx + F_E], eax
    jmp .d
.d_not:
    cmp eax, '.' - '0'
    jne .d_exp
    cmp dword [rbx + F_DOT], 0
    jne .d_end
    mov dword [rbx + F_DOT], 1
    inc rsi
    jmp .d
.d_exp:
    add eax, '0'
    or eax, 0x20
    cmp eax, 'e'
    jne .d_end
    lea rdx, [rsi + 1]
    xor edi, edi
    movzx eax, byte [rdx]
    cmp eax, '+'
    je .e_sign
    cmp eax, '-'
    jne .e_first
    inc edi
.e_sign:
    inc rdx
    movzx eax, byte [rdx]
.e_first:
    sub eax, '0'
    cmp eax, 9
    ja .d_end                       ; e doang, bukan pangkat
    xor ecx, ecx
.e_dig:
    cmp ecx, 100000
    jae .e_next
    lea ecx, [rcx + rcx * 4]
    lea ecx, [rax + rcx * 2]
.e_next:
    inc rdx
    movzx eax, byte [rdx]
    sub eax, '0'
    cmp eax, 9
    jbe .e_dig
    mov rsi, rdx
    test edi, edi
    jz .e_add
    neg ecx
.e_add:
    add [rbx + F_E], ecx
.d_end:
    push rsi
    cmp dword [rbx + F_MORE], 0
    je .all
    mov eax, 10
    mov edx, 1
    mov ecx, [rbx + F_N]
    mov rdi, rbx
    call f_mul
    mov [rbx + F_N], ecx
    dec dword [rbx + F_E]
.all:
    mov eax, [rbx + F_SIG]
    test eax, eax
    jz .none
    add eax, [rbx + F_E]
    cmp eax, 310
    jg .inf
    cmp eax, -324
    jl .none
    ; a / b * 2^x
    mov edx, [rbx + F_E]
    mov [rbx + F_X], edx
    mov dword [rbx + F_B], 1
    mov dword [rbx + F_NB], 1
    test edx, edx
    js .under
    mov rdi, rbx
    mov ecx, [rbx + F_N]
    call f_pow5
    mov [rbx + F_N], ecx
    jmp .ratio
.under:
    neg edx
    lea rdi, [rbx + F_B]
    mov ecx, 1
    call f_pow5
    mov [rbx + F_NB], ecx
.ratio:
    ; disamain panjangnya
    mov rdi, rbx
    mov ecx, [rbx + F_N]
    call f_bits
    mov esi, eax
    lea rdi, [rbx + F_B]
    mov ecx, [rbx + F_NB]
    call f_bits
    sub esi, eax
    add [rbx + F_X], esi
    mov edx, esi
    test esi, esi
    jns .same
    neg edx
    mov rdi, rbx
    mov ecx, [rbx + F_N]
.same:
    call f_shl
    inc ecx
    mov [rbx + F_N], ecx
    mov rdi, rbx
    lea rsi, [rbx + F_B]
    call f_cmp
    jae .norm
    call f_dbl
    dec dword [rbx + F_X]
.norm:
    ; sekarang 1 <= a / b < 2. ambil 53 bit + 1 buat pembulatan, yang kecil banget dapet lebih dikit
    mov edx, 54
    mov eax, [rbx + F_X]
    cmp eax, 1023
    jg .inf
    cmp eax, -1022
    jge .nbits
    lea edx, [rax + 1022 + 54]
    mov dword [rbx + F_X], -1022
    test edx, edx
    jns .nbits
    xor edx, edx
.nbits:
    mov [rbx + F_SIG], edx
    mov dword [rbx + F_Q], 0
    mov dword [rbx + F_Q + 4], 0
.bit:
    dec dword [rbx + F_SIG]
    js .bits_done
    mov eax, [rbx + F_Q]
    mov edx, [rbx + F_Q + 4]
    add eax, eax
    F_ADC edx, edx
    mov [rbx + F_Q], eax
    mov [rbx + F_Q + 4], edx
    call f_cmp
    jb .bit_0
    call f_sub
    or dword [rbx + F_Q], 1
.bit_0:
    call f_dbl
    jmp .bit
.bits_done:
    xor esi, esi
.left:
    or esi, [rdi + rcx * 4 - 4]
    dec ecx
    jnz .left
    mov eax, [rbx + F_Q]
    mov edx, [rbx + F_Q + 4]
    mov ecx, edx
    shl ecx, 31
    shr edx, 1
    mov edi, eax
    shr eax, 1
    or eax, ecx
    and edi, 1
    jz .rounded
    test esi, esi
    jnz .up
    test eax, 1
    jz .rounded
.up:
    add eax, 1
    F_ADC edx, 0
.rounded:
    mov ecx, [rbx + F_X]
    add ecx, 1022
    shl ecx, 20
    add edx, ecx
    jmp .got
.inf:
    mov edx, 0x7FF00000
    xor eax, eax
    jmp .got
.none:
    xor eax, eax
    xor edx, edx
.got:
    pop rsi
    pop rdi
    or edx, edi
    pop rdi
    ret

; ---- dari sini cuma dipake program hasil

; edx = baris program -> xmm0 = angka di awal baris
p_input_flt:
    push rbx
    push rsi
    push rdi
    mov [p_line], edx
    lea rdi, [p_rd]
    mov esi, [p_rdpos]
    add rsi, rdi
    mov ecx, [p_rdlen]
    add rcx, rdi
    push rcx
    lea rbx, [p_wide]
    cmp rsi, rcx
    jae .slow
    call p_atof
    pop rcx
    push rcx
.rest:
    cmp byte [rsi], 10
    je .nl
    inc rsi
    jmp .rest
.nl:
    cmp rsi, rcx
    jae .slow
    inc rsi
    sub rsi, rdi
    mov [p_rdpos], esi
.r:
    F_PUT
    pop rcx
    pop rdi
    pop rsi
    pop rbx
    ret
.slow:
    mov edx, [p_line]
    call p_read_line
    xor edx, edx
    test rax, rax
    jz .r
    mov rsi, rax
    call p_atof
    jmp .r

; tulis eax jadi ecx angka di [rdi], depannya nol kalo kurang. rax rdx rusak
f_put:
    push rbx
    push rsi
    push rcx
    lea rbx, [rdi + rcx]
.l:
    sub ecx, 2
    js .last
    mov esi, eax
    mov edx, 0x51EB851F
    mul edx
    shr edx, 5
    mov eax, edx
    imul edx, edx, 100
    sub esi, edx
    lea rdx, [pc_dig]
    movzx edx, word [rdx + rsi * 2]
    sub rbx, 2
    mov [rbx], dx
    jmp .l
.last:
    test ecx, 1
    jz .r
    add eax, '0'
    mov [rbx - 1], al
.r:
    pop rcx
    pop rsi
    pop rbx
    ret

; edx * 10^9 + eax ditulis di [rdi] -> ecx = panjangnya
f_dec:
    test edx, edx
    jz .one
    push rax
    mov eax, edx
    call .one
    pop rax
    push rdi
    push rcx
    add rdi, rcx
    mov ecx, 9
    call f_put
    pop rcx
    pop rdi
    add ecx, 9
    ret
.one:
    xor ecx, ecx
    mov edx, 1
.c:
    inc ecx
    cmp ecx, 10
    je f_put
    lea edx, [rdx + rdx * 4]
    add edx, edx
    cmp eax, edx
    jae .c
    jmp f_put

; xmm0 = angka, rcx = teks sambungan (16 byte harus boleh dibaca), edx = panjangnya (0..16)
p_float:
    push rbx
    push rsi
    push rdi
    push rcx
    push rdx
%ifdef CPU_X86
    movd eax, xmm0
    psrlq xmm0, 32
    movd edx, xmm0
%else
    F_GET
%endif
    mov edi, [p_outlen]
    cmp edi, OUT_SIZE - 64
    jbe .room
    call p_flush
    xor edi, edi
.room:
    lea rcx, [p_out]
    add rdi, rcx
%ifdef CPU_X86
    test edx, edx
    jns .pos
    and edx, 0x7FFFFFFF
%else
    test rax, rax
    jns .pos
    shl rax, 1
    shr rax, 1
%endif
    mov byte [rdi], '-'
    inc rdi
.pos:
%ifdef CPU_X86
    ; angka pendek: cari pangkat 10 terkecil yang pas, paling banyak 15 angka
    ; (dari 2^50 ke atas, inf, sama nan: jalan umum)
    lea ecx, [rdx - 0x3E100000]
    cmp ecx, 0x05000000
    jae .gen
    movd xmm0, eax
    movd xmm1, edx
    punpckldq xmm0, xmm1
    mov ecx, 1
    cvtsi2sd xmm1, ecx                      ; 10^k
    xor ecx, ecx
.k:
    movapd xmm2, xmm0
    mulsd xmm2, xmm1
    ucomisd xmm2, [pc_flt + 8]
    jae .gen
    addsd xmm2, [pc_flt]
    subsd xmm2, [pc_flt]
    movapd xmm3, xmm2
    divsd xmm3, xmm1
    ucomisd xmm3, xmm0
    je .k_ok
    mulsd xmm1, [pc_flt + 16]
    inc ecx
    cmp ecx, 22
    jbe .k
    jmp .gen
.k_ok:
    push rcx
    movapd xmm0, xmm2
    divsd xmm0, [pc_flt + 24]
    cvttsd2si edx, xmm0
    cvtsi2sd xmm0, edx
    mulsd xmm0, [pc_flt + 24]
    subsd xmm2, xmm0
    cvttsd2si eax, xmm2
    call f_dec
    pop rdx
    mov eax, ecx
    sub eax, edx
    jmp .format
%else
    mov rsi, rax
    shr rsi, 52
    cmp esi, 1075
    ja .gen
    cmp esi, 1023 - 36
    jb .gen
    push r8
    push r9
    push r10
    push r11
    push r12
    push r13
    push r14
    push r15
    shl rax, 12
    shr rax, 12
    mov rdx, 1 << 52
    or rax, rdx
    mov ecx, 1075
    sub ecx, esi
    cmp ecx, 52
    ja .frac
    ; bilangan bulat?
    mov rdx, rax
    shr rdx, cl
    mov rbx, rdx
    shl rbx, cl
    cmp rbx, rax
    jne .frac
    mov rax, rdx
    xor r15d, r15d
    xor r12d, r12d
    jmp .digits

    ; x * 10^k punya 17 atau 18 angka, dihitung persis: 4f * 5^k (128-bit) digeser s.
    ; semua angka antara lo sama hi kalo dibaca balik ke x, tinggal cari yang nolnya paling banyak
.frac:
    lea r8, [rax * 4]
    mov r10d, eax
    and r10d, 1
    lea eax, [rsi - 1023]
    imul eax, eax, 78913
    sar eax, 18
    mov r12d, 16
    sub r12d, eax
    lea r11d, [rcx + 2]
    sub r11d, r12d
    lea r9, [pt_pow5]
    mov r9, [r9 + r12 * 8]
    mov rax, r8
    F_MUL64 r9
    mov rbx, rdx
    mov rsi, rax
    lea rcx, [r9 + r9]
    add rax, rcx
    F_ADC64 rdx
    sub rax, r10
    F_SBB64 rdx
    call .shift
    mov r14, rax
    ; di bawah 2^n jaraknya cuma setengah
    mov rax, 1 << 54
    lea rcx, [r9 + r9]
    cmp r8, rax
    jne .even
    mov rcx, r9
.even:
    mov rax, rsi
    mov rdx, rbx
    sub rax, rcx
    F_SBB64 rdx
    xor r10d, 1
    sub rax, r10
    F_SBB64 rdx
    call .shift
    lea r13, [rax + 1]
    xor r15d, r15d
%macro F_STRIP 4                ; buang %4 angka terakhir kalo masih ada yang muat
    mov rcx, %2
    mov rax, r14
    F_MUL64 rcx
%if %3
    shr rdx, %3
%endif
    mov r9, rdx
    lea rax, [r13 + %1 - 1]
    F_MUL64 rcx
%if %3
    shr rdx, %3
%endif
    cmp rdx, r9
%endmacro
    F_STRIP 100000000, 0xABCC77118461CF, 18, 8
    ja .s4
    mov r13, rdx
    mov r14, r9
    add r15d, 8
.s4:
    F_STRIP 10000, 0xD1B71758E219653, 9, 4
    ja .s2
    mov r13, rdx
    mov r14, r9
    add r15d, 4
.s2:
    F_STRIP 100, 0xA3D70A3D70A3D71, 2, 2
    ja .s1
    mov r13, rdx
    mov r14, r9
    add r15d, 2
.s1:
    F_STRIP 10, 0x199999999999999A, 0, 1
    ja .near
    mov r13, rdx
    mov r14, r9
    inc r15d
    jmp .s1
    ; masih ada beberapa: ambil yang paling deket, kalo pas di tengah yang genap
.near:
    mov rax, r13
    cmp rax, r14
    je .digits
    lea r9, [pt_pow5]
    mov r9, [r9 + r15 * 8]
    lea ecx, [r15 + 1]
    shl r9, cl
    dec r11d
    mov r10d, 1
    mov ecx, r11d
    cmp ecx, 64
    jae .rest
    neg ecx
    mov r10, r8
    shl r10, cl
.rest:
    mov rax, rsi
    mov rdx, rbx
    call .shift
    xor edx, edx
    div r9
    shr r9, 1
    cmp rdx, r9
    jb .down
    ja .up
    test r10, r10
    jnz .up
    test eax, 1
    jz .down
.up:
    inc rax
.down:
    cmp rax, r13
    cmovb rax, r13
    cmp rax, r14
    cmova rax, r14
.digits:
    mov ecx, r15d
    sub ecx, r12d
    mov esi, ecx
    mov ecx, 1000000000
    xor edx, edx
    div rcx
    xchg rax, rdx
    call f_dec
    lea eax, [rsi + rcx]
    pop r15
    pop r14
    pop r13
    pop r12
    pop r11
    pop r10
    pop r9
    pop r8
    jmp .format
; rdx:rax >> r11 -> rax
.shift:
    mov ecx, r11d
    cmp ecx, 64
    jae .far
    shr rax, cl
    neg ecx
    shl rdx, cl
    or rax, rdx
    ret
.far:
    mov rax, rdx
    shr rax, cl
    ret
%endif

    ; jalan yang selalu bisa, pake bilangan gede
.gen:
%ifndef CPU_X86
    mov rdx, rax
    shr rdx, 32
    mov eax, eax
%endif
    mov ecx, edx
    shr ecx, 20
    cmp ecx, 2047
    je .special
    mov esi, eax
    or esi, edx
    test esi, esi
    jz .null
    call f_digits
.format:
    ; ecx angka di [rdi], komanya sesudah angka ke-eax
    cmp eax, 16
    jg .sci
    cmp eax, -3
    jl .sci
    test eax, eax
    jle .small
    cmp eax, ecx
    jge .whole
    lea rsi, [rdi + rax]
    lea rbx, [rsi + 1]
    COPY16 rbx, rsi
    mov byte [rsi], '.'
    lea rdi, [rdi + rcx + 1]
    jmp .tail
.whole:
    add rcx, rdi
    add rdi, rax
.zeros:
    cmp rcx, rdi
    jae .dot0
    mov byte [rcx], '0'
    inc rcx
    jmp .zeros
.dot0:
    mov word [rdi], 0x302E
    add rdi, 2
    jmp .tail
.null:
    mov byte [rdi], '0'
    inc rdi
    jmp .dot0
.small:
    ; 0.000 di depannya
    neg eax
    lea rbx, [rdi + rax + 2]
    push rax
    mov al, [rdi + 16]
    mov [rbx + 16], al
    COPY16 rbx, rdi
    pop rax
    mov word [rdi], 0x2E30
    add rdi, 2
.lead:
    cmp rdi, rbx
    jae .lead_done
    mov byte [rdi], '0'
    inc rdi
    jmp .lead
.lead_done:
    add rdi, rcx
    jmp .tail
.sci:
    dec eax
    inc rdi
    cmp ecx, 1
    je .e
    lea rbx, [rdi + 1]
    COPY16 rbx, rdi
    mov byte [rdi], '.'
    add rdi, rcx
.e:
    mov word [rdi], 0x2B65
    test eax, eax
    jns .e_pos
    mov byte [rdi + 1], '-'
    neg eax
.e_pos:
    add rdi, 2
    mov ecx, 2
    cmp eax, 100
    jb .e_put
    inc ecx
.e_put:
    call f_put
    add rdi, rcx
.tail:
    pop rdx
    pop rcx
    COPY16 rdi, rcx
    lea rax, [rdi + rdx]
    lea rcx, [p_out]
    sub rax, rcx
    mov [p_outlen], eax
    pop rdi
    pop rsi
    pop rbx
    ret
.special:
    shl edx, 12
    or eax, edx
    test eax, eax
    jnz .nan
    mov dword [rdi], 'inf'
    add rdi, 3
    jmp .tail
.nan:
    ; nan ga punya tanda
    lea rcx, [p_out]
    mov edx, [p_outlen]
    lea rdi, [rcx + rdx]
    mov dword [rdi], 'nan'
    add rdi, 3
    jmp .tail

; edx:eax = isi double positif, bukan nol -> angkanya di [rdi], ecx = banyaknya, eax = letak komanya
f_digits:
    push rbx
    push rsi
    push rdi
    lea rbx, [p_wide]
    mov [rbx + F_OUT], rdi
    mov ecx, edx
    shr ecx, 20
    and edx, 0xFFFFF
    mov esi, edx
    or esi, eax
    mov dword [rbx + F_ASY], 0
    test ecx, ecx
    jz .denormal
    or edx, 0x100000
    cmp ecx, 1
    je .have
    test esi, esi
    jnz .have
    mov dword [rbx + F_ASY], 1
    jmp .have
.denormal:
    inc ecx
.have:
    mov esi, eax
    and esi, 1
    mov [rbx + F_ODD], esi
    sub ecx, 1075 + 2
    mov [rbx + F_X], ecx
    ; r = 4f, m = 2, s = 1
    mov esi, eax
    shr esi, 30
    shl edx, 2
    or edx, esi
    shl eax, 2
    mov [rbx + F_A], eax
    mov [rbx + F_A + 4], edx
    mov ecx, 2
    test edx, edx
    jnz .two
    dec ecx
.two:
    mov [rbx + F_N], ecx
    mov dword [rbx + F_M], 2
    mov dword [rbx + F_B], 1
    mov rdi, rbx
    call f_bits
    add eax, [rbx + F_X]
    dec eax
    imul eax, eax, 78913
    sar eax, 18
    inc eax
    mov [rbx + F_E], eax
    sub [rbx + F_X], eax
    mov edx, eax
    test eax, eax
    js .tiny
    lea rdi, [rbx + F_B]
    mov ecx, 1
    call f_pow5
    mov [rbx + F_NB], ecx
    mov dword [rbx + F_SIG], 1
    jmp .twos
.tiny:
    neg edx
    push rdx
    mov ecx, [rbx + F_N]
    call f_pow5
    mov [rbx + F_N], ecx
    pop rdx
    lea rdi, [rbx + F_M]
    mov ecx, 1
    call f_pow5
    mov [rbx + F_SIG], ecx          ; panjang m
    mov dword [rbx + F_NB], 1
.twos:
    mov edx, [rbx + F_X]
    test edx, edx
    js .down
    mov rdi, rbx
    mov ecx, [rbx + F_N]
    call f_shl
    mov [rbx + F_N], ecx
    mov edx, [rbx + F_X]
    lea rdi, [rbx + F_M]
    mov ecx, [rbx + F_SIG]
    call f_shl
    mov [rbx + F_SIG], ecx
    jmp .fit
.down:
    neg edx
    lea rdi, [rbx + F_B]
    mov ecx, [rbx + F_NB]
    call f_shl
    mov [rbx + F_NB], ecx
.fit:
    ; semuanya disamain panjangnya
    mov esi, [rbx + F_NB]
    inc esi
    mov rdi, rbx
    mov ecx, [rbx + F_N]
    call .extend
    lea rdi, [rbx + F_B]
    mov ecx, [rbx + F_NB]
    call .extend
    lea rdi, [rbx + F_M]
    mov ecx, [rbx + F_SIG]
    call .extend
    mov [rbx + F_N], esi
    mov dword [rbx + F_SIG], 0
    call .high
    jz .ten
    inc dword [rbx + F_E]
    jmp .digit
.ten:
    mov rdi, rbx
    call .times10
    lea rdi, [rbx + F_M]
    call .times10
.digit:
    mov rdi, rbx
    lea rsi, [rbx + F_B]
    mov ecx, [rbx + F_N]
    mov dword [rbx + F_Q], '0'
.d:
    call f_cmp
    jb .d_done
    call f_sub
    inc dword [rbx + F_Q]
    jmp .d
.d_done:
    ; sisanya udah lebih kecil dari jarak ke bawah?
    lea rsi, [rbx + F_M]
    cmp dword [rbx + F_ASY], 0
    je .low
    mov rsi, rdi
    lea rdx, [rbx + F_T]
    call f_add
    lea rdi, [rbx + F_T]
    lea rsi, [rbx + F_M]
.low:
    call f_cmp
    jb .is_low
    jne .not_low
    cmp dword [rbx + F_ODD], 0
    jne .not_low
.is_low:
    call .high
    jz .put                         ; cuma ke bawah
    ; dua-duanya bisa: yang paling deket
    mov rdi, rbx
    mov rsi, rbx
    lea rdx, [rbx + F_T]
    call f_add
    lea rdi, [rbx + F_T]
    lea rsi, [rbx + F_B]
    call f_cmp
    jb .put
    ja .bump
    test dword [rbx + F_Q], 1
    jz .put
.bump:
    inc dword [rbx + F_Q]
.put:
    call .emit
    mov ecx, [rbx + F_SIG]
    mov eax, [rbx + F_E]
    pop rdi
    pop rsi
    pop rbx
    ret
.not_low:
    call .high
    jnz .bump
    call .emit
    jmp .ten
.emit:
    mov eax, [rbx + F_Q]
    mov rdx, [rbx + F_OUT]
    mov [rdx], al
    inc rdx
    mov [rbx + F_OUT], rdx
    inc dword [rbx + F_SIG]
    ret
; r + m udah nyampe s? nz kalo iya
.high:
    mov rdi, rbx
    lea rsi, [rbx + F_M]
    lea rdx, [rbx + F_T]
    mov ecx, [rbx + F_N]
    call f_add
    lea rdi, [rbx + F_T]
    lea rsi, [rbx + F_B]
    call f_cmp
    ja .yes
    jb .no
    cmp dword [rbx + F_ODD], 0
    jne .no
.yes:
    mov eax, 1
    test eax, eax
    ret
.no:
    xor eax, eax
    test eax, eax
    ret
.times10:
    mov ecx, [rbx + F_N]
    mov eax, 10
    xor edx, edx
    jmp f_mul
; [rdi] (ecx dword) dipanjangin jadi esi dword
.extend:
    cmp ecx, esi
    jae .x_r
    mov dword [rdi + rcx * 4], 0
    inc ecx
    jmp .extend
.x_r:
    ret
