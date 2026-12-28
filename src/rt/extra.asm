; bagian cetakan yang cuma ikut di program yang pake random, teks.len, atau int(teks) / float(teks).
; tempatnya sesudah float.asm. kalo floatnya ga ikut dia maju (tx_move), jadi tiap instruksi yang nunjuk ke
; luar harus dicatet: XCALL, XJMP, XDATA. yang butuh float ga usah, soalnya floatnya pasti ikut

%assign XRN 0
%define XR_BASE tf_end
%macro XREF 1                       ; alamatnya ada di 4 byte yang mulai %1 byte sebelum sini
..@xr_%[XRN] equ $ - %1 - XR_BASE
%assign XRN XRN + 1
%endmacro
%macro XCALL 1
    call %1
%ifdef CPU_X64
    XREF 4
%else
    XREF 8                          ; call-nya macro, masih ada satu instruksi di belakangnya
%endif
%endmacro
%macro XJMP 1
    jmp %1
    XREF 4
%endmacro
%macro XDATA 2                      ; %1 = alamat data runtime %2. di x86 alamatnya emang tetap
    lea %1, [%2]
%ifndef CPU_X86
    XREF 4
%endif
%endmacro

; rcx = alamat teks -> eax = banyak hurufnya. byte lanjutan utf-8 (10xxxxxx) ga ikut diitung
p_str_len:
    push rbx
    push rsi
    push rdi
    mov eax, [rcx + TX_LEN]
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
    mov ebx, [rcx + TX_LEN]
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
    XDATA rdx, p_seed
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

; teks rcx -> eax = panjangnya kalo hurufnya satu byte semua, selain itu 0. %1 = 1: sekalian disalin ke [rdx]
; (di belakang teks pasti masih ada 15 byte yang boleh dibaca)
%macro STR_ONE 1
    push rbx
    push rsi
    push rdi
    mov rsi, [rcx]
    mov eax, [rcx + TX_LEN]
    %if %1
    cmp eax, TX_FLAT
    ja %%far
    %endif
    mov ecx, eax
%ifdef CPU_ARM64
    xor edi, edi
%%w:
    sub ecx, 8
    jb %%tail
    mov rbx, [rsi]
    %if %1
    mov [rdx], rbx
    add rdx, 8
    %endif
    or rdi, rbx
    add rsi, 8
    jmp %%w
%%tail:
    add ecx, 8
    jz %%done
    mov rbx, [rsi]
    %if %1
    mov [rdx], rbx
    %endif
    neg ecx
    add ecx, 8
    shl ecx, 3
    shl rbx, cl
    or rdi, rbx
%%done:
    mov rbx, 0x8080808080808080
    and rdi, rbx
    test rdi, rdi
%else
    pxor xmm1, xmm1
%%w:
    sub ecx, 16
    jb %%tail
    movdqu xmm0, [rsi]
    %if %1
    movdqu [rdx], xmm0
    add rdx, 16
    %endif
    por xmm1, xmm0
    add rsi, 16
    jmp %%w
%%tail:
    pmovmskb edi, xmm1
    add ecx, 16
    jz %%done
    movdqu xmm0, [rsi]
    %if %1
    movdqu [rdx], xmm0
    %endif
    pmovmskb ebx, xmm0
    neg ecx
    add ecx, 32
    shl ebx, cl
    or edi, ebx
%%done:
    test edi, edi
%endif
    jz %%r
%%far:
    ; huruf yang terakhir diambil p_chr_c lupain
    XDATA rcx, p_outlen
    xor eax, eax
    mov [rcx + S_CUR], rax
%%r:
    pop rdi
    pop rsi
    pop rbx
    ret
%endmacro
p_str_one:
    STR_ONE 0
p_str_flat:
    STR_ONE 1

; huruf ke-edx (dari nol) dari teks [rsi] sepanjang ecx byte -> rsi = letaknya, ecx = sisa byte sesudahnya,
; eax = byte pertamanya, -1 kalo ga ada. rbx rdx rdi rusak
p_chr_seek:
    cmp edx, ecx
    jae .no
%ifdef CPU_X86
    mov edi, 0x01010101
%else
    mov rdi, 0x0101010101010101
%endif
.w:
    sub ecx, SL_STEP
    jb .tail
    mov rax, [rsi]
    mov rbx, rax
    shr rax, 7
    not rbx
    shr rbx, 6
    and rbx, rax
    and rbx, rdi
    test rbx, rbx
    jnz .mixed
    ; di sini satu huruf satu byte
    cmp edx, SL_STEP
    jb .direct
    sub edx, SL_STEP
    add rsi, SL_STEP
    jmp .w
.mixed:
    imul rbx, rdi
    shr rbx, SL_STEP * 8 - 8
    neg ebx
    add ebx, SL_STEP
    cmp edx, ebx
    jb .tail
    sub edx, ebx
    add rsi, SL_STEP
    jmp .w
.direct:
    add rsi, rdx
    add ecx, SL_STEP - 1
    sub ecx, edx
    movzx eax, byte [rsi]
    ret
.tail:
    add ecx, SL_STEP
.t:
    sub ecx, 1
    jb .no
    movzx eax, byte [rsi]
    mov ebx, eax
    and ebx, 0xC0
    cmp ebx, 0x80
    je .skip
    sub edx, 1
    jb .r
.skip:
    inc rsi
    jmp .t
.no:
    mov eax, -1
.r:
    ret

; byte lanjutan sesudah byte pertama eax di [rsi] (sisa ecx byte) digabung -> eax = kode hurufnya:
; byte-bytenya apa adanya, yang pertama paling bawah. rbx rdx rusak
p_chr_code:
%assign XI 1
%rep 3
    sub ecx, 1
    jb .r
    movzx ebx, byte [rsi + XI]
    mov edx, ebx
    and edx, 0xC0
    cmp edx, 0x80
    jne .r
    shl ebx, XI * 8
    or eax, ebx
%assign XI XI + 1
%endrep
.r:
    ret

; rcx = alamat teks, edx = huruf ke berapa (dari satu), eax = baris program -> eax = kodenya
p_chr:
    dec edx
    push rbx
    push rsi
    push rdi
    push rax
    mov rsi, [rcx]
    mov ecx, [rcx + TX_LEN]
    call p_chr_seek
    cmp eax, -1
    je p_chr_bad
    call p_chr_code
    pop rdx
    pop rdi
    pop rsi
    pop rbx
    ret

; sama, tapi edx dari nol, terus teksnya ga berubah dari terakhir kali p_str_one: nerusin dari huruf
; yang terakhir diambil
p_chr_c:
    push rbx
    push rsi
    push rdi
    push rax
    mov rsi, [rcx]
    mov ecx, [rcx + TX_LEN]
    push rdx
    push rsi
    XDATA rbx, p_outlen
    cmp [rbx + S_CUR], rsi
    jne .seek
    ; teks lain bisa beralamat sama (yang kosong nunjuk ke mana aja): hurufnya harus masih di dalem
    mov edi, [rbx + S_CURP]
    cmp edi, ecx
    jae .seek
    mov eax, [rbx + S_CURK]
    cmp edx, eax
    jb .back
    sub edx, eax
    add rsi, rdi
    sub ecx, edi
    jmp .seek
.back:
    ; mundur, kecuali lebih deket dari awal
    sub eax, edx
    cmp eax, edx
    ja .seek
    mov edx, eax
    add rsi, rdi
    sub ecx, edi
.b:
    dec rsi
    inc ecx
    movzx eax, byte [rsi]
    mov ebx, eax
    and ebx, 0xC0
    cmp ebx, 0x80
    je .b
    dec edx
    jnz .b
    dec ecx
    jmp .found
.seek:
    call p_chr_seek
    cmp eax, -1
    je .bad
.found:
    pop rdi
    pop rdx
    XDATA rbx, p_outlen
    mov [rbx + S_CUR], rdi
    mov [rbx + S_CURK], edx
    mov rdx, rsi
    sub rdx, rdi
    mov [rbx + S_CURP], edx
    call p_chr_code
    pop rdx
    pop rdi
    pop rsi
    pop rbx
    ret
.bad:
    pop rdx
    pop rdx
    jmp p_chr_bad
; byte(teks, n) di luar teksnya. eax = baris
p_byte_bad:
    push rax
p_chr_bad:
    pop rdx
%ifdef CPU_X86
    CALL .msg                       ; alamatnya diambil dari stack, soalnya kode ini bisa pindah
%else
    lea rcx, [.text]
    jmp .go
%endif
.text:
    db "runtime error: text index out of range on line "
.text_end:
%ifdef CPU_ARM64
    align 4, db 0
%endif
%ifdef CPU_X86
.msg:
    pop ecx
%else
.go:
%endif
    mov eax, .text_end - .text
    XJMP p_fail

; edx = banyak byte huruf berkode eax
%macro CHR_LEN 0
    mov edx, 1
    cmp eax, 0x100
    jb %%r
    inc edx
    cmp eax, 0x10000
    jb %%r
    inc edx
    cmp eax, 0x1000000
    jb %%r
    inc edx
%%r:
%endmacro

; huruf berkode eax dicetak
p_chr_out:
    push rbx
    XDATA rbx, p_outlen
    mov ecx, [rbx]
    cmp ecx, OUT_SIZE - 16
    ja .full
.go:
    mov [rbx + rcx + 0x100], eax
    CHR_LEN
    add ecx, edx
    mov [rbx], ecx
    pop rbx
    ret
.full:
    XCALL p_flush
    xor ecx, ecx
    jmp .go

; eax huruf pertama dari [rdx] (pile.asm) ditempel di belakang teks rcx
p_add_pile:
    test eax, eax
    jnz .go
    ret
.go:
    XJMP p_join

; teks rcx jadi edx byte dari eax, yang pertama paling bawah
p_set_pack:
    mov dword [rcx + TX_LEN], 0
; edx byte dari eax ditempel di belakang teks rcx
p_add_pack:
    push rbx
    push rsi
    jmp p_add_chr.len
; teks rcx jadi satu huruf berkode eax
p_set_chr:
    mov dword [rcx + TX_LEN], 0
; huruf berkode eax ditempel di belakang teks rcx
p_add_chr:
    push rbx
    push rsi
    CHR_LEN
.len:
    mov rbx, rcx
    mov ecx, [rbx + TX_LEN]
    add edx, ecx
    cmp edx, [rbx + TX_OWN]
    ja .grow
.put:
    mov rsi, [rbx]
    mov [rsi + rcx], eax            ; di belakangnya emang boleh kelewat
    mov [rbx + TX_LEN], edx
    pop rsi
    pop rbx
    ret
.grow:
    push rax
    push rcx
    push rdx
    mov eax, edx
    mov rsi, [rbx]
    XCALL p_need_room
    pop rdx
    pop rcx
    pop rax
    jmp .put

; kayak p_int, eax-nya tanpa minus: dari 2147483648 ke atas angka terakhirnya dicetak sendiri
p_uint:
    test eax, eax
    jns .small
    push rbx
    push rcx
    push rdx
    mov ebx, eax
    mov edx, 0xCCCCCCCD
    mul edx
    shr edx, 3
    mov eax, edx
    lea edx, [rax + rax * 4]
    add edx, edx
    sub ebx, edx
    xor edx, edx
    XCALL p_int
    mov eax, ebx
    pop rdx
    pop rcx
    pop rbx
.small:
    XJMP p_int

; teks rcx jadi tulisan angka eax (edx 0), bool eax (1), pecahan xmm0 (2), atau uint eax (3)
p_set_num:
    mov dword [rcx + TX_LEN], 0
; ditempel di belakangnya. ditulis di buffer output dulu pake yang buat nyetak, terus diambil lagi
p_add_num:
    push rbx
    push rsi
    push rdi
    mov rbx, rcx
    XDATA rsi, p_outlen
    mov edi, [rsi]
    cmp edi, OUT_SIZE - 64
    jbe .room
    xor edi, edi
    cmp edx, 2
    je .room                        ; p_float ngosongin sendiri
    XCALL p_flush
.room:
    lea rcx, [rsi + 0x100]
    cmp edx, 1
    jb .int
    je .bool
    cmp edx, 3
    mov edx, 0
    je .uint
    call p_float
    jmp .got
.uint:
    call p_uint
    jmp .got
.int:
    XCALL p_int
    jmp .got
.bool:
    XCALL p_bool
.got:
    mov eax, [rsi]
    mov [rsi], edi
    sub eax, edi
    lea rdx, [rsi + rdi + 0x100]
    mov rcx, rbx
    pop rdi
    pop rsi
    pop rbx
    XJMP p_join

; rcx = variabel teks hasil fungsi, eax = panjangnya (minus = null). isinya di p_buf (kode luar)
p_give:
    cmp eax, 0
    jl .null
    mov dword [rcx + TX_LEN], 0
    XDATA rdx, p_buf
    cmp eax, 65535
    jbe .go
    ; isi berkas yang panjang ditaruh fl_read di tempat lain
    XDATA rdx, p_big
    mov rdx, [rdx]
    test rdx, rdx
    jnz .go
    mov eax, TX_MAX + 1
.go:
    XJMP p_join
.null:
    XCALL p_drop
    xor eax, eax
    mov [rcx], rax
    mov [rcx + TX_LEN], eax
    ret

%define FS_BUF 0x1000               ; di p_wide, di belakang tempat kerjanya p_atof
%define FS_MAX 4000

; rcx = alamat teks -> xmm0 = angka di depannya. yang di belakang FS_MAX huruf ga ngaruh lagi
p_str_flt:
    push rbx
    push rsi
    push rdi
    mov rsi, [rcx]
    mov edx, [rcx + TX_LEN]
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
