; bagian cetakan yang cuma ikut di program yang pake random, teks.len, atau int(teks) / float(teks).
; tempatnya sesudah float.asm. kalo floatnya ga ikut dia maju (tx_move), jadi di sini ga boleh ada yang
; manggil ke luar, kecuali p_str_flt

; rcx = alamat teks -> eax = banyak hurufnya. byte lanjutan utf-8 (10xxxxxx) ga ikut diitung
p_str_len:
    push rbx
    push rsi
    push rdi
    movzx eax, word [rcx + TX_LEN]
    mov rdx, [rcx]
    test rdx, rdx
    jz .null
%ifdef CPU_X86
%define SL_STEP 4
    mov esi, 0x01010101
%else
%define SL_STEP 8
    mov rsi, 0x0101010101010101
%endif
    mov ecx, eax
    sub ecx, SL_STEP
    jb .tail
.w:
    mov rbx, [rdx]
    mov rdi, rbx
    shr rdi, 7
    not rbx
    shr rbx, 6
    and rbx, rdi
    and rbx, rsi
    imul rbx, rsi
    shr rbx, SL_STEP * 8 - 8
    sub eax, ebx
    add rdx, SL_STEP
    sub ecx, SL_STEP
    jae .w
.tail:
    add ecx, SL_STEP
    jz .r
.t:
    movzx ebx, byte [rdx]
    and ebx, 0xC0
    cmp ebx, 0x80
    jne .t_next
    dec eax
.t_next:
    inc rdx
    dec ecx
    jnz .t
.r:
    pop rdi
    pop rsi
    pop rbx
    ret
.null:
    xor eax, eax
    jmp .r

; rcx = alamat teks -> eax = angka di depannya, bacanya sama kayak input
p_str_int:
    push rbx
    push rsi
    mov rsi, [rcx]
    movzx ebx, word [rcx + TX_LEN]
    xor edx, edx
    xor ecx, ecx
    test rsi, rsi
    jz .end
.sp:
    sub ebx, 1
    js .end
    movzx eax, byte [rsi]
    inc rsi
    cmp eax, ' '
    je .sp
    cmp eax, 9
    je .sp
    cmp eax, '+'
    je .next
    cmp eax, '-'
    jne .dig
    dec ecx
.next:
    sub ebx, 1
    js .end
    movzx eax, byte [rsi]
    inc rsi
.dig:
    sub eax, '0'
    cmp eax, 9
    ja .end
    lea edx, [rdx + rdx * 4]
    lea edx, [rax + rdx * 2]
    jmp .next
.end:
    mov eax, edx
    xor eax, ecx
    sub eax, ecx
    pop rsi
    pop rbx
    ret

; ecx, edx = batasnya, dua-duanya ikut dan urutannya bebas -> eax = angka acak.
; pengacaknya wyrand: isinya cuma ditambah angka tetap, terus dikali silang. 64 bit hasilnya dikali
; banyak pilihan, yang dipake separo atasnya: rata, tanpa pembagian. yang rusak cuma rax rcx rdx
%ifdef CPU_X86
%define WY1L 0xAA6C78A5
%define WY1H 0x2D358DCC
%define WY2L 0x962EACC9
%define WY2H 0x8BB84B93
p_random:
    push ebx
    push esi
    push edi
    cmp ecx, edx
    jle .order
    mov eax, ecx                    ; (xchg di x86 ngerusak ebp)
    mov ecx, edx
    mov edx, eax
.order:
    sub edx, ecx
    inc edx                         ; 0 = semua int
    push ecx
    push edx
    mov eax, [p_seed]
    mov edx, [p_seed + 4]
    mov ecx, eax
    or ecx, edx
    jz .seed
.next:
    add eax, WY1L
    adc edx, WY1H
    mov [p_seed], eax
    mov [p_seed + 4], edx
    mov esi, eax
    xor esi, WY2L
    mov edi, edx
    xor edi, WY2H
    ; 64 x 64 bit dari empat kali 32 bit
    mul esi
    mov ebx, eax
    mov ecx, edx
    mov eax, edi
    mul dword [p_seed]
    add ecx, eax
    adc edx, 0
    mov eax, esi
    mov esi, edx
    mul dword [p_seed + 4]
    add ecx, eax
    adc edx, 0
    mov eax, edi
    mov edi, edx
    mul dword [p_seed + 4]
    add eax, esi
    adc edx, 0
    add eax, edi
    adc edx, 0
    xor ebx, eax
    xor ecx, edx
    mov edx, ecx
    pop esi
    test esi, esi
    jz .all
    mov eax, ebx
    mul esi
    mov ebx, edx
    mov eax, ecx
    mul esi
    add eax, ebx
    adc edx, 0
.all:
    pop eax
    add eax, edx
    pop edi
    pop esi
    pop ebx
    ret
    ; pertama kali: dari penghitung waktu cpu
.seed:
%ifdef RANDOM_SEED                  ; buat ngetes doang
    mov eax, RANDOM_SEED
    xor edx, edx
%else
    rdtsc
%endif
    mov ecx, eax
    mov esi, edx
    imul esi, esi, WY2L
    imul edi, eax, WY2H
    mov edx, WY2L
    mul edx
    add edx, esi
    add edx, edi
    jmp .next
%else
%define WY1 0x2D358DCCAA6C78A5
%define WY2 0x8BB84B93962EACC9
p_random:
    push rsi
    cmp ecx, edx
    jle .order
    xchg ecx, edx
.order:
    mov esi, ecx
    sub edx, ecx
    lea rcx, [rdx + 1]              ; banyak pilihannya, muat 2^32
    lea rdx, [p_seed]               ; satu-satunya alamat di sini, dibetulin kalo kodenya pindah
p_rnd_ref:
    cmp qword [rdx], 0
    je .seed
.next:
    mov rax, WY1
    add rax, [rdx]
    mov [rdx], rax
    mov rdx, WY2
    xor rdx, rax
%ifdef CPU_ARM64
    dd 0x9BC07C00 | (11 << 16) | (9 << 5) | 16  ; umulh x16, x9, x11
    dd 0x9B007C00 | (11 << 16) | (9 << 5) | 9   ; mul x9, x9, x11
    dd 0xCA000000 | (16 << 16) | (9 << 5) | 9   ; eor x9, x9, x16
    dd 0x9BC07C00 | (10 << 16) | (9 << 5) | 11  ; umulh x11, x9, x10
%else
    mul rdx
    xor rax, rdx
    mul rcx
%endif
    lea eax, [rdx + rsi]
    pop rsi
    ret
    ; pertama kali: dari penghitung waktu cpu
.seed:
%ifdef RANDOM_SEED                  ; buat ngetes doang
    mov eax, RANDOM_SEED
%elifdef CPU_ARM64
    dd 0xD53BE040 | 9               ; mrs x9, cntvct_el0
%else
    push rdx
    rdtsc
    shl rdx, 32
    or rax, rdx
    pop rdx
%endif
%ifdef CPU_ARM64
    push rsi
    mov rsi, WY2
    dd 0x9B007C00 | (20 << 16) | (9 << 5) | 9   ; mul x9, x9, x20
    pop rsi
%else
    push rcx
    mov rcx, WY2
    imul rax, rcx
    pop rcx
%endif
    mov [rdx], rax
    jmp .next
%endif

%define FS_BUF 0x1000               ; di p_wide, di belakang tempat kerjanya p_atof
%define FS_MAX 4000

; rcx = alamat teks -> xmm0 = angka di depannya. yang di belakang FS_MAX huruf ga ngaruh lagi
p_str_flt:
    push rbx
    push rsi
    push rdi
    mov rsi, [rcx]
    movzx edx, word [rcx + TX_LEN]
    lea rdi, [p_wide + FS_BUF]
    mov ecx, FS_MAX
    test rsi, rsi
    jz .copied
.sp:
    sub edx, 1
    js .copied
    movzx eax, byte [rsi]
    inc rsi
    cmp eax, ' '
    je .sp
    cmp eax, 9
    je .sp
.c:
    mov [rdi], al
    inc rdi
    dec ecx
    jz .copied
    sub edx, 1
    js .copied
    movzx eax, byte [rsi]
    inc rsi
    jmp .c
.copied:
    mov byte [rdi], 0
    lea rsi, [p_wide + FS_BUF]
    lea rbx, [p_wide]
    call p_atof
    F_PUT
    pop rdi
    pop rsi
    pop rbx
    ret
