; cut, cutbyte, find, findbyte. cuma ikut di program yang manggil, tempatnya di belakang bagian lain yang
; ikut (tc_move), jadi yang nunjuk ke luar harus dicatet kayak di extra.asm.
; hasil cut belum disalin: cuma alamat, panjang, sama tanda miliknya teks asalnya

%assign XRN_X XRN                   ; yang sebelum sini punya extra.asm
%define XR_BASE tn_end

; dititipin di S_COUNT: panjang kata yang dicari + tanda ini
%define CF_LIT  0x1000000             ; katanya konstan: rdx langsung isinya, bukan alamat teksnya
%define CF_BYTE 0x2000000             ; yang diitung byte, bukan huruf
%define CF_NEAR 0x4000000             ; teksnya variabel biasa: catatan p_tc boleh dipake

; yang diinget dari satu teks. dikosongin (TC_PTR) sama kode yang dihasilin tiap kali teksnya diisi
%define TC_PTR  0
%define TC_K    8                   ; huruf ke berapa (dari nol) yang terakhir dituju
%define TC_P    12                  ; itu di byte ke berapa
%define TC_N    16                  ; sekian byte pertamanya satu huruf satu byte
%define TC_END  20                  ; 1 = TC_N udah mentok: byte berikutnya bukan

; per 16 byte: topeng satu bit tiap byte (arm64: tiap byte dapet 4 bit, yang kepake cuma yang paling bawah)
%ifdef CPU_ARM64
%define MK_BITS 2
%macro MK_SAVE 0
    dd 0xAD800000 | (0x7D << 15) | (1 << 10) | (28 << 5) | 0    ; stp q0, q1, [x28, -48]!
    dd 0x3D800000 | (2 << 10) | (28 << 5) | 2                   ; str q2, [x28, 32]
%endmacro
%macro MK_LOAD 0
    dd 0x3DC00000 | (2 << 10) | (28 << 5) | 2                   ; ldr q2, [x28, 32]
    dd 0xACC00000 | (3 << 15) | (1 << 10) | (28 << 5) | 0       ; ldp q0, q1, [x28], 48
%endmacro
%macro MK_OUT 1                     ; v30 -> topeng di %1
    dd 0x0F0C8400 | (30 << 5) | 30  ; shrn v30.8b, v30.8h, 4
    dd 0x9E660000 | (30 << 5) | A_%[%1] ; fmov x, d30
%endmacro
%macro MK_LETTER 2                  ; byte di [%2] yang bukan lanjutan huruf -> %1
    dd 0x3DC00000 | (A_%2 << 5) | 30 ; ldr q30, [x]
    dd 0x4E3F3400 | (30 << 5) | 30  ; cmgt v30.16b, v30.16b, v31.16b
    MK_OUT %1
%endmacro
%macro MK_HIGH 0                    ; byte di [rsi] yang bukan ascii -> topeng di rax
    dd 0x3DC00000 | (20 << 5) | 30  ; ldr q30, [x20]
    dd 0x4E20A800 | (30 << 5) | 30  ; cmlt v30.16b, v30.16b, 0
    MK_OUT rax
%endmacro
%macro MK_FULL 0                    ; rax nyala semua?
    dd 0xB100053F                   ; cmn x9, 1
%endmacro
%macro MK_ONE 0                     ; rax: satu bit aja tiap byte
    dd 0x9200E000 | (9 << 5) | 9    ; and x9, x9, 0x1111111111111111
%endmacro
%macro MK_LETTERS 0                 ; siapin batasnya: -65. rax rusak
    dd 0x4F05E7E0 | 31              ; movi v31.16b, 0xBF
%endmacro
%macro MK_LOW 1                     ; bit nyala paling bawah di %1 -> byte keberapa
    dd 0xDAC00000 | (A_%[%1] << 5) | A_%[%1] ; rbit
    dd 0xDAC01000 | (A_%[%1] << 5) | A_%[%1] ; clz
    shr %1, 2
%endmacro
%macro MK_POP 3                     ; banyak bit nyala di %1 -> %2 (kurang dari 16). %3 rusak
    mov %3, 0x1111111111111111
    mov %2, %1
    imul %2, %3
    shr %2, 60
%endmacro
%else
%define MK_BITS 0
%define MK_SAVE
%define MK_LOAD
%macro MK_HIGH 0
    movdqu xmm0, [rsi]
    pmovmskb eax, xmm0
%endmacro
%macro MK_LETTER 2
    movdqu xmm0, [%2]
    pcmpgtb xmm0, xmm1
    pmovmskb %1, xmm0
%endmacro
%macro MK_LETTERS 0
    mov eax, 0xBFBFBFBF
    movd xmm1, eax
    pshufd xmm1, xmm1, 0
%endmacro
%macro MK_FULL 0
    cmp eax, 0xFFFF
%endmacro
%define MK_ONE
%macro MK_LOW 1
    bsf %1, %1
%endmacro
%macro MK_POP 3
    mov %3, %1
    shr %3, 1
    and %3, 0x5555
    mov %2, %1
    sub %2, %3
    mov %3, %2
    shr %3, 2
    and %2, 0x3333
    and %3, 0x3333
    add %2, %3
    mov %3, %2
    shr %3, 4
    add %2, %3
    and %2, 0x0F0F
    mov %3, %2
    shr %3, 8
    add %2, %3
    and %2, 31
%endmacro
%endif
; 64 byte dari rsi hurufnya satu byte semua? z kalo iya. rax rusak
%macro MK_PLAIN 0
%ifdef CPU_ARM64
    dd 0xAD400000 | (31 << 10) | (20 << 5) | 30 ; ldp q30, q31, [x20]
    dd 0x4EA01C00 | (31 << 16) | (30 << 5) | 30 ; orr
    dd 0x3DC00000 | (2 << 10) | (20 << 5) | 31  ; ldr q31, [x20, 32]
    dd 0x4EA01C00 | (31 << 16) | (30 << 5) | 30
    dd 0x3DC00000 | (3 << 10) | (20 << 5) | 31
    dd 0x4EA01C00 | (31 << 16) | (30 << 5) | 30
    dd 0x6E30A800 | (30 << 5) | 30  ; umaxv b30, v30.16b
    dd 0x1E260000 | (30 << 5) | 9   ; fmov w9, s30
    test eax, 0x80
%else
    movdqu xmm0, [rsi]
    movdqu xmm2, [rsi + 16]
    por xmm0, xmm2
    movdqu xmm2, [rsi + 32]
    por xmm0, xmm2
    movdqu xmm2, [rsi + 48]
    por xmm0, xmm2
    pmovmskb eax, xmm0
    test eax, eax
%endif
%endmacro
; banyak huruf di 64 byte dari rsi -> eax
%macro MK_MANY 0
    movdqu xmm0, [rsi]
    pcmpgtb xmm0, xmm1
    %assign %%i 16
    %rep 3
    movdqu xmm2, [rsi + %%i]
    pcmpgtb xmm2, xmm1
    paddb xmm0, xmm2
    %assign %%i %%i + 16
    %endrep
    pxor xmm2, xmm2
    psubb xmm2, xmm0
    pxor xmm0, xmm0
    psadbw xmm2, xmm0
    pshufd xmm0, xmm2, 0x4E
    paddd xmm0, xmm2
    movd eax, xmm0
%endmacro

; register topeng: di arm64 64 bit
%ifdef CPU_ARM64
%define M_AX rax
%define M_BX rbx
%define M_DI rdi
%else
%define M_AX eax
%define M_BX ebx
%define M_DI edi
%endif

; lewatin edx huruf dari rsi (sisa ecx byte) -> rsi = huruf berikutnya, atau ujung teksnya. ecx = sisanya,
; edx = yang belum kelewat. rax rusak
tc_seek:
    push rbx
    push rdi
.p:
    cmp ecx, 64
    jb .few
    cmp edx, 64
    jb .few
    MK_PLAIN
    jnz .many
    add rsi, 64
    sub ecx, 64
    sub edx, 64
    jmp .p
.many:
%ifndef CPU_ARM64
    MK_LETTERS
.m:
    MK_MANY
    cmp edx, eax
    jb .w
    add rsi, 64
    sub edx, eax
    sub ecx, 64
    cmp ecx, 64
    jae .m
    jmp .w
%endif
.few:
    MK_LETTERS
.w:
    sub ecx, 16
    jb .tail
    MK_LETTER M_AX, rsi
    MK_FULL
    jne .mixed
    cmp edx, 16
    jb .direct
    add rsi, 16
    sub edx, 16
    jmp .w
.direct:
    ; satu huruf satu byte
    add rsi, rdx
    add ecx, 16
    sub ecx, edx
    xor edx, edx
    jmp .r
.mixed:
    MK_ONE
    MK_POP M_AX, M_BX, M_DI
    cmp edx, ebx
    jb .inside
    sub edx, ebx
    add rsi, 16
    jmp .w
.inside:
    add ecx, 16
.bit:
    sub edx, 1
    jb .found
    lea M_BX, [rax - 1]
    and M_AX, M_BX
    jmp .bit
.found:
    MK_LOW M_AX
    add rsi, rax
    sub ecx, eax
    xor edx, edx
    jmp .r
.tail:
    add ecx, 16
    jz .r
    call tc_tail
    cmp edx, ebx
    jb .bit
    sub edx, ebx
    add rsi, rcx
    xor ecx, ecx
.r:
    pop rdi
    pop rbx
    ret
; ecx byte terakhir (kurang dari 16) di rsi -> rax = topeng hurufnya, ebx = banyaknya. rdi rusak
tc_tail:
    MK_LETTER M_AX, rsi
    MK_ONE
    mov ebx, 1
%if MK_BITS
    shl ecx, MK_BITS
%endif
    shl M_BX, cl
%if MK_BITS
    shr ecx, MK_BITS
%endif
    dec M_BX
    and M_AX, M_BX
%ifndef CPU_ARM64
    cmp eax, ebx
    mov ebx, ecx
    je .r                           ; satu huruf satu byte
%endif
    MK_POP M_AX, M_BX, M_DI
.r:
    ret

; banyak huruf di ecx byte dari rsi, ditambahin ke edx. rax rbx rcx rsi rdi rusak
tc_count:
.p:
    cmp ecx, 64
    jb .few
    MK_PLAIN
    jnz .many
    add rsi, 64
    add edx, 64
    sub ecx, 64
    jmp .p
.many:
%ifndef CPU_ARM64
    MK_LETTERS
.m:
    MK_MANY
    add rsi, 64
    add edx, eax
    sub ecx, 64
    cmp ecx, 64
    jae .m
    jmp .w
%endif
.few:
    MK_LETTERS
.w:
    sub ecx, 16
    jb .tail
    MK_LETTER M_AX, rsi
    add rsi, 16
    MK_FULL
    jne .mixed
    add edx, 16
    jmp .w
.mixed:
    MK_ONE
    MK_POP M_AX, M_BX, M_DI
    add edx, ebx
    jmp .w
.tail:
    add ecx, 16
    jz .r
    call tc_tail
    add edx, ebx
.r:
    ret

; rdi = catatan punya teks rsi
%macro TC_OPEN 0
    XDATA rdi, p_tc
    cmp [rdi + TC_PTR], rsi
    je %%ok
    call tc_new
%%ok:
%endmacro
tc_new:
    mov [rdi + TC_PTR], rsi
    mov dword [rdi + TC_K], 0
    mov dword [rdi + TC_P], 0
    mov dword [rdi + TC_N], 0
    mov dword [rdi + TC_END], 0
    ret

; edx byte pertama teks rsi (panjangnya ecx) satu huruf satu byte semua? z kalo iya. rdi = catatannya.
; rax rbx rusak
tc_plain:
    mov eax, [rdi + TC_N]
    cmp edx, eax
    jbe .yes
    cmp dword [rdi + TC_END], 0
    jne .r
    push rsi
    push rcx
    mov ebx, eax
    add rsi, rax
    sub ecx, eax
.l:
    cmp ecx, 64
    jb .few
    MK_PLAIN
    jnz .few
    add rsi, 64
    add ebx, 64
    sub ecx, 64
    cmp ebx, edx
    jb .l
    jmp .put
.few:
    MK_HIGH
    test M_AX, M_AX
    jnz .hit
    cmp ecx, 16
    jbe .last
    add rsi, 16
    add ebx, 16
    sub ecx, 16
    cmp ebx, edx
    jb .few
    jmp .put
.hit:
    MK_LOW M_AX
    cmp eax, ecx
    jae .last                       ; udah di luar teksnya
    add ebx, eax
    mov dword [rdi + TC_END], 1
    jmp .put
.last:
    add ebx, ecx
.put:
    mov [rdi + TC_N], ebx
    pop rcx
    pop rsi
    cmp edx, ebx
    jbe .yes
.r:
    ret
.yes:
    cmp eax, eax
    ret

; tc_seek dari awal teks, nerusin dari yang udah dicatet di rbx
tc_near:
    push rsi
    push rdx
    cmp edx, [rbx + TC_K]
    jb .plain
    mov eax, [rbx + TC_P]
    sub edx, [rbx + TC_K]
    jmp .go
.plain:
    mov eax, [rbx + TC_N]
    cmp eax, edx
    jbe .skip
    mov eax, edx
.skip:
    sub edx, eax
.go:
    add rsi, rax
    sub ecx, eax
    call tc_seek
    pop rax
    test edx, edx
    jnz .miss
    mov [rbx + TC_K], eax
    pop rax
    neg rax
    add rax, rsi
    mov [rbx + TC_P], eax
    ret
.miss:
    pop rax
    ret

; rcx = alamat teks, eax = mulai dari mana (dari satu), edx = banyaknya (minus: sampai ujung)
; -> rax = letaknya, edx = panjangnya, ecx = TX_OWN teks itu. yang di luar teksnya jadi kosong
p_cut_byte:
    push rbx
    mov ebx, [rcx + TX_LEN]
    dec eax
    cmp eax, ebx
    jbe .in
    mov eax, ebx
.in:
    sub ebx, eax
    cmp edx, ebx
    jbe .n
    mov edx, ebx
.n:
    add rax, [rcx]
    mov ecx, [rcx + TX_OWN]
    pop rbx
    ret

; sama, yang diitung huruf. teksnya variabel biasa
p_cut_near:
    push rbx
    push rsi
    push rdi
    push rcx
    mov rsi, [rcx]
    mov ecx, [rcx + TX_LEN]
    dec eax
    cmp eax, ecx
    jae .past
    TC_OPEN
    push rdx
    push rax
    mov ebx, ecx
    sub ebx, eax
    cmp edx, ebx
    jb .part
    xor edx, edx                    ; sampai ujung: sisanya ga usah diliat
.part:
    add edx, eax
    call tc_plain
    pop rax
    pop rdx
    mov rbx, rdi
    jnz tc_cut.go
    sub ecx, eax
    lea rdi, [rsi + rax]
    cmp edx, ecx
    jbe tc_cut.out
    mov edx, ecx
    jmp tc_cut.out
.past:
    lea rdi, [rsi + rcx]
    xor edx, edx
    jmp tc_cut.out
; sama, teksnya apa aja
p_cut:
    push rbx
    push rsi
    push rdi
    push rcx
    mov rsi, [rcx]
    mov ecx, [rcx + TX_LEN]
    dec eax
    xor ebx, ebx
tc_cut:
.go:
    push rdx
    mov edx, eax
    test rbx, rbx
    jz .far
    call tc_near
    jmp .start
.far:
    call tc_seek
.start:
    mov rdi, rsi
    pop rdx
    cmp edx, ecx
    jae .rest
    push rdx
    call tc_seek
    pop rax
    sub rsi, rdi
    test rbx, rbx
    jz .end
    test edx, edx
    jnz .end
    ; yang berikutnya biasanya mulai dari ujung yang ini
    add [rbx + TC_K], eax
    add [rbx + TC_P], esi
.end:
    mov edx, esi
    jmp .out
.rest:
    mov edx, ecx
.out:
    mov rax, rdi
    pop rcx
    mov ecx, [rcx + TX_OWN]
    pop rdi
    pop rsi
    pop rbx
    ret

; di teks rcx mulai dari huruf eax ada kata rdx, S_COUNT byte (ascii semua)? eax = 1 kalo iya
p_at:
    push rbx
    push rsi
    push rdi
    mov rsi, rdx
    XDATA rdi, p_outlen
    mov ebx, [rdi + S_COUNT]
    mov edx, ebx
    call p_cut_near
    cmp edx, ebx
    jne .no
.l:
    dec ebx
    js .yes
    movzx ecx, byte [rax + rbx]
    movzx edx, byte [rsi + rbx]
    cmp ecx, edx
    je .l
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    pop rdi
    pop rsi
    pop rbx
    ret

; rcx = alamat teks, eax = nyarinya mulai dari mana, rdx sama S_COUNT = katanya -> eax = letaknya, 0 = ga ada
p_find:
    push rbx
    push rsi
    push rdi
    mov rsi, [rcx]
    mov ecx, [rcx + TX_LEN]
    XDATA rdi, p_outlen
    mov ebx, [rdi + S_COUNT]
    test ebx, CF_LIT
    jnz .word
    mov edi, [rdx + TX_LEN]
    or ebx, edi
    mov rdx, [rdx]
    test rdx, rdx
    jz .none
.word:
    test rsi, rsi
    jz .none
    dec eax
    cmp eax, ecx
    ja .none
    test ebx, CF_BYTE
    jz .letters
    push rsi
    add rsi, rax
    sub ecx, eax
    call tc_search
    pop rdx
    test eax, eax
    jz .none
    sub rsi, rdx
    lea eax, [rsi + 1]
.r:
    pop rdi
    pop rsi
    pop rbx
    ret
.letters:
    test ebx, CF_NEAR
    jz .far
    TC_OPEN
    push rbx
    push rdx
    push rax
    mov edx, eax
    call tc_plain
    pop rax
    pop rdx
    pop rbx
    jnz .near
    ; mulainya masih di bagian yang satu huruf satu byte
    push rcx
    push rsi
    add rsi, rax
    sub ecx, eax
    call tc_search
    pop rdx
    pop rcx
    test eax, eax
    jz .none
    mov rax, rsi
    sub rax, rdx
    mov rsi, rdx
    push rax
    mov edx, eax
    call tc_plain
    pop rcx
    lea eax, [rcx + 1]
    jz .r
    ; yang ketemu di belakang huruf lain. letaknya dicatet, yang berikutnya biasanya mulai dari situ
    mov eax, [rdi + TC_N]
    movzx ebx, byte [rsi + rcx]
    push rbx
    push rdi
    push rcx
    add rsi, rax
    sub ecx, eax
    mov edx, eax
    call tc_count
    pop rcx
    pop rdi
    pop rbx
    mov eax, edx
    and ebx, 0xC0
    cmp ebx, 0x80
    je .r
    mov [rdi + TC_K], edx
    mov [rdi + TC_P], ecx
    inc eax
    jmp .r
.near:
    push rax
    push rdx
    push rbx
    mov rbx, rdi
    mov edx, eax
    call tc_near
    jmp .start
.far:
    push rax
    push rdx
    push rbx
    mov edx, eax
    call tc_seek
.start:
    mov eax, edx
    pop rbx
    pop rdx
    test eax, eax
    jnz .none_pop
    mov rdi, rsi
    call tc_search
    test eax, eax
    jz .none_pop
    ; letaknya balik jadi nomor huruf
    mov rcx, rsi
    sub rcx, rdi
    lea rsi, [rdi + 1]
    xor edx, edx
    call tc_count
    pop rax
    lea eax, [rax + rdx + 1]
    jmp .r
.none_pop:
    pop rax
.none:
    xor eax, eax
    jmp .r

; kata [rdx] sepanjang ebx byte (24 bit bawahnya doang) dicari di rsi (sisa ecx byte) -> eax = 0 kalo ga ada, selain itu rsi = letaknya.
; rcx rusak
tc_search:
    push rbx
    push rdi
    and ebx, 0xFFFFFF
    jz .yes
    sub ecx, ebx
    jb .no
    MK_SAVE
    ; byte pertama sama dua byte terakhirnya dibandingin 16 tempat sekaligus. yang satu byte dibandingin sekali
    ; aja
    lea rdi, [rbx - 1]
%ifdef CPU_ARM64
    movzx eax, byte [rdx]
    dd 0x4E010C00 | (9 << 5) | 0    ; dup v0.16b, w9
    movzx eax, byte [rdx + rdi]
    dd 0x4E010C00 | (9 << 5) | 1
    test edi, edi
    jz .l
    movzx eax, byte [rdx + rdi - 1]
    dd 0x4E010C00 | (9 << 5) | 2
%else
    movzx eax, byte [rdx]
    imul eax, eax, 0x01010101
    movd xmm1, eax
    pshufd xmm1, xmm1, 0
    test edi, edi
    jz .l
    movzx eax, byte [rdx + rdi]
    imul eax, eax, 0x01010101
    movd xmm2, eax
    pshufd xmm2, xmm2, 0
    movzx eax, byte [rdx + rdi - 1]
    imul eax, eax, 0x01010101
    movd xmm5, eax
    pshufd xmm5, xmm5, 0
%endif
.l:
%ifdef CPU_ARM64
    dd 0x3DC00000 | (20 << 5) | 30  ; ldr q30, [x20]
    dd 0x6E208C00 | (0 << 16) | (30 << 5) | 30  ; cmeq
    test edi, edi
    jz .l_out
    dd 0x3CE06800 | (21 << 16) | (20 << 5) | 31 ; ldr q31, [x20, x21]
    dd 0x6E208C00 | (1 << 16) | (31 << 5) | 31
    dd 0x4E201C00 | (31 << 16) | (30 << 5) | 30 ; and
    lea rax, [rsi + rdi - 1]
    dd 0x3DC00000 | (9 << 5) | 31   ; ldr q31, [x9]
    dd 0x6E208C00 | (2 << 16) | (31 << 5) | 31
    dd 0x4E201C00 | (31 << 16) | (30 << 5) | 30
.l_out:
    MK_OUT rax
    test rax, rax
%else
    movdqu xmm0, [rsi]
    pcmpeqb xmm0, xmm1
    test edi, edi
    jz .l_out
    movdqu xmm3, [rsi + rdi]
    pcmpeqb xmm3, xmm2
    pand xmm0, xmm3
    movdqu xmm3, [rsi + rdi - 1]
    pcmpeqb xmm3, xmm5
    pand xmm0, xmm3
.l_out:
    pmovmskb eax, xmm0
    test eax, eax
%endif
    jnz .maybe
.next:
    add rsi, 16
    sub ecx, 16
    jb .gone
%ifndef CPU_ARM64
    add ebx, 0x1000000              ; (yang di atas 24 bit itu banyak langkahnya)
    cmp ebx, 0x4000000
    jb .l
    ; belum ketemu juga: 64 tempat sekaligus
.far:
    cmp ecx, 63
    jb .l
    movdqu xmm0, [rsi]
    pcmpeqb xmm0, xmm1
    test edi, edi
    jz .far_one
    movdqu xmm3, [rsi + rdi]
    pcmpeqb xmm3, xmm2
    pand xmm0, xmm3
    movdqu xmm3, [rsi + rdi - 1]
    pcmpeqb xmm3, xmm5
    pand xmm0, xmm3
    %assign XI 16
    %rep 3
    movdqu xmm3, [rsi + XI]
    movdqu xmm4, [rsi + rdi + XI]
    pcmpeqb xmm3, xmm1
    pcmpeqb xmm4, xmm2
    pand xmm3, xmm4
    movdqu xmm4, [rsi + rdi + XI - 1]
    pcmpeqb xmm4, xmm5
    pand xmm3, xmm4
    por xmm0, xmm3
    %assign XI XI + 16
    %endrep
    jmp .far_go
.far_one:
    %assign XI 16
    %rep 3
    movdqu xmm3, [rsi + XI]
    pcmpeqb xmm3, xmm1
    por xmm0, xmm3
    %assign XI XI + 16
    %endrep
.far_go:
    pmovmskb eax, xmm0
    test eax, eax
    jnz .l
    add rsi, 64
    sub ecx, 64
    jae .far
%else
    jmp .l
%endif
.gone:
    MK_LOAD
.no:
    xor eax, eax
    pop rdi
    pop rbx
    ret
.yes:
    mov eax, 1
    pop rdi
    pop rbx
    ret
.maybe:
    MK_ONE
    and ebx, 0xFFFFFF
.bit:
    push rax
    MK_LOW M_AX
    cmp eax, ecx
    ja .past
    add rsi, rax
    cmp ebx, 3
    jbe .hit
    push rcx
    push rax
    xor eax, eax
.v:
%ifdef CPU_ARM64
    dd 0x3CE06800 | (9 << 16) | (20 << 5) | 30  ; ldr q30, [x20, x9]
    dd 0x3CE06800 | (9 << 16) | (11 << 5) | 31  ; ldr q31, [x11, x9]
    dd 0x6E208C00 | (31 << 16) | (30 << 5) | 30
    dd 0x6E205800 | (30 << 5) | 30  ; mvn
    MK_OUT rcx
    test rcx, rcx
%else
    movdqu xmm0, [rsi + rax]
    movdqu xmm3, [rdx + rax]
    pcmpeqb xmm0, xmm3
    pmovmskb ecx, xmm0
    xor ecx, 0xFFFF
%endif
    jnz .diff
    add eax, 16
    cmp eax, ebx
    jb .v
.same:
    pop rax
    pop rcx
.hit:
    pop rax
    MK_LOAD
    jmp .yes
.diff:
    MK_LOW rcx
    add eax, ecx
    cmp eax, ebx
    jae .same
    pop rax
    pop rcx
    sub rsi, rax
    pop rax
    push rbx
    lea M_BX, [rax - 1]
    and M_AX, M_BX
    pop rbx
    jnz .bit
    jmp .next
.past:
    pop rax
    jmp .gone

; punyanya p_str_one, buat program yang ga butuh extra.asm
p_cut_one:
    STR_ONE 0
