; sambungan ke kode luar: fungsi yang badannya cuma asm>>"berkas".
; sebelum diparse, badannya diterusin pake tiruan: semua modalnya dibaca, arraynya dibaca terus diisi angka yang
; ga ketauan, hasilnya juga ga ketauan. jadi semua optimizer ngeliat fungsi biasa yang bisa ngapa-ngapain.
; pas kodenya ditulis tiruannya ga dipake, gantinya panggilan ke kode yang asli (c_ext di emit/).

; satu sambungan
%define XT_FILE 0               ; token nama berkasnya
%define XT_NAME 4               ; token nama fungsinya
%define XT_N    8               ; banyak modalnya
%define XT_SEC  12              ; bagian berkas tempat fungsinya + 1
%define XT_VAL  16              ; di byte ke berapa
%define XT_OBJ  20              ; berkas nomor berapa
%define XT_ARG  24              ; variabel tiap modalnya
%define XT_SIZE 64
%macro XTP 2            ; %1 = alamat sambungan nomor %2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 6
    add %1, [g_xt]
%endmacro
%define XT_MAX  8               ; paling banyak segini nilai yang dikirim. teks sama array dihitung dua

; isi tiruannya. di bawah 0x80 = jenis token
%define XK_P    0x80            ; angka yang ga ketauan, dipake buat nomor elemen
%define XK_Q    0x81            ; angka yang ga ketauan juga, dipake buat isinya
%define XK_S    0x82            ; teks yang ga ketauan
%define XK_PAR  0x83            ; modal yang lagi dikerjain
%define XK_END  0xFF
%define XM_MORE 64              ; token tiruan di luar modalnya

RODATA
w_asm    db "asm"
xm_names db 2, "p", 2, "q", 2, "s"
xm_open  db XK_P, TK_DOT, TK_KINT, TK_EQ, TK_INPUT, TK_NL
         db XK_Q, TK_DOT, TK_KINT, TK_EQ, TK_INPUT, TK_NL
         db TK_PRINT, TK_SHR, XK_P, TK_NL, XK_END
xm_int   db TK_PRINT, TK_SHR, XK_PAR, TK_NL, XK_END
xm_flt   db TK_PRINT, TK_SHR, TK_KINT, TK_LPAREN, XK_PAR, TK_RPAREN, TK_NL, XK_END
xm_iarr  db TK_PRINT, TK_SHR, XK_PAR, TK_LBRACK, XK_P, TK_RBRACK, TK_NL
xm_put   db XK_PAR, TK_LBRACK, XK_P, TK_RBRACK, TK_EQ, XK_Q, TK_NL, XK_END
xm_farr  db TK_PRINT, TK_SHR, TK_KINT, TK_LPAREN, XK_PAR, TK_LBRACK, XK_P, TK_RBRACK, TK_RPAREN, TK_NL, XK_END
xm_rint  db TK_RETURN, XK_Q, TK_NL, XK_END
xm_rflt  db TK_RETURN, TK_KFLOAT, TK_LPAREN, XK_Q, TK_RPAREN, TK_NL, XK_END
xm_rbool db TK_IF, XK_Q, TK_GT, XK_P, TK_COLON, TK_NL, TK_INDENT, TK_RETURN, TK_TRUE, TK_NL, TK_DEDENT
         db TK_RETURN, TK_FALSE, TK_NL, XK_END
xm_rstr  db XK_S, TK_DOT, TK_KSTR, TK_EQ, TK_INPUT, TK_NL, TK_RETURN, XK_S, TK_NL, XK_END
s_xa_type  db "write the type of every parameter of an asm function, like 'a.int'", 0
s_xa_arr   db "an asm function can only take int and float arrays", 0
s_xa_many  db "an asm function can take at most 8 values, text and arrays count as two and a text result as one", 0
CODE_AFTER_RODATA

BSS
g_xt     resq 1
g_nxt    resd 1
g_usr    resd 1                 ; panjang programnya sendiri. sesudah itu tulisan buatan compiler
xa_new   resq 1                 ; token baru: awalnya, tempat nulis berikutnya
xa_at    resq 1
xa_names resd 1                 ; letak nama buatan di g_src
xa_asm   resd 1                 ; token 'asm' yang lagi diterusin
xa_def   resd 1                 ; def terakhir
xa_type  resd 1                 ; jenis hasilnya, 0 = ga ada
xa_n     resd 1                 ; nilai yang dikirim
g_net    resd 1                 ; ada fungsi bawaan yang kepake: 1 = rt/net.asm ikut, + 2 = socketnya juga,
                                ; 4 = rt/file.asm ikut
CODE

; ---- fungsi bawaan. cuma tulisan def yang ditempel di belakang programnya kalo dipanggil, badannya
; asm>>nama: kodenya ada di rt/net.asm sama rt/file.asm

%macro BI_ALL 1                 ; nama, pintu masuknya, isi g_net, kepalanya
    %1 udp, nw_udp, 3, "def udp.int(port.int):"
    %1 tcp, nw_tcp, 3, "def tcp.int(port.int):"
    %1 accept, nw_accept, 3, "def accept.int(socket.int, ms.int = -1):"
    %1 connect, nw_connect, 3, "def connect.int(address.str, ms.int = 10000):"
    %1 recv, nw_recv, 3, "def recv.str(socket.int, ms.int = -1):"
    %1 send, nw_send, 3, "def send.bool(socket.int, data.str, address.str = null):"
    %1 sender, nw_sender, 3, "def sender.str():"
    %1 close, nw_close, 3, "def close(socket.int):"
    %1 time, nw_time, 1, "def time.int():"
    %1 sleep, nw_sleep, 1, "def sleep(ms.int):"
    %1 readfile, fl_read, 4, "def readfile.str(name.str, start.int = 1, size.int = -1):"
    %1 writefile, fl_write, 4, "def writefile.bool(name.str, data.str, start.int = -1):"
    %1 addfile, fl_add, 4, "def addfile.bool(name.str, data.str):"
    %1 filesize, fl_size, 4, "def filesize.int(name.str):"
    %1 deletefile, fl_del, 4, "def deletefile.bool(name.str):"
    %1 renamefile, fl_ren, 4, "def renamefile.bool(name.str, new.str):"
    %1 makefolder, fl_dir, 4, "def makefolder.bool(name.str):"
%endmacro
%macro BI_TEXT 4
bn_%1 db %str(%1), 0
bd_%1 db 10, %4, 10, "  asm>>", %str(%1), 10, 0
%endmacro
%macro BI_ROW 4
    dd bn_%1 - bi_text, bd_%1 - bi_text, %2 - tp_start, %3
%endmacro
RODATA
bi_text:
    BI_ALL BI_TEXT
    align 4, db 0
bi_tab:
    BI_ALL BI_ROW
BI_N equ ($ - bi_tab) / 16
CODE_AFTER_RODATA

; token ecx itu nama fungsi bawaan? eax = nomornya, -1 = bukan
FUNC bi_find
    call tok_text
    mov rsi, rax
    mov edi, edx
    xor ebx, ebx
.l:
    mov ecx, ebx
    shl ecx, 4
    lea rax, [bi_tab]
    mov ecx, [rax + rcx]
    lea rax, [bi_text]
    add rcx, rax
    xor edx, edx
.c:
    mov al, [rcx + rdx]
    cmp edx, edi
    jae .end
    cmp al, [rsi + rdx]
    jne .n
    inc edx
    jmp .c
.end:
    test al, al
    jz .got
.n:
    inc ebx
    cmp ebx, BI_N
    jb .l
    mov ebx, -1
.got:
    mov eax, ebx
    ENDF

; dipanggil abis lexer: def fungsi bawaan yang dipanggil programnya (dan ga dibikin sendiri) ditempel, terus
; dilexer ulang
FUNC bi_expand
    mov eax, dword [g_src_len]
    mov [g_usr], eax
    xor esi, esi
    xor r12d, r12d                  ; yang dipanggil
    xor r13d, r13d                  ; yang dibikin sendiri
.l:
    mov ecx, esi
    call xa_kind
    cmp eax, TK_EOF
    je .scanned
    inc esi
    cmp eax, TK_IDENT
    jne .l
    xor edi, edi                    ; token sebelumnya
    test ecx, ecx
    jz .first
    dec ecx
    call xa_kind
    mov edi, eax
.first:
    cmp edi, TK_DEF
    je .name
    cmp edi, TK_DOT
    je .l
    mov ecx, esi
    call xa_kind
    cmp eax, TK_LPAREN
    jne .l
    inc ecx
    call xa_kind
    cmp eax, TK_NL                  ; blok yang diulang
    je .l
.name:
    lea ecx, [rsi - 1]
    call bi_find
    cmp eax, -1
    je .l
    mov ecx, eax
    mov eax, 1
    shl eax, cl
    cmp edi, TK_DEF
    je .own
    or r12d, eax
    jmp .l
.own:
    or r13d, eax
    jmp .l
.scanned:
    not r13d
    and r12d, r13d
    test r12d, r12d
    jz .r
    mov ecx, dword [g_src_len]
    add ecx, BI_N * 128
    call mem_alloc
    mov rdi, rax
    mov rcx, rax
    mov rdx, [g_src]
    mov r8, [g_src_len]
    call mem_copy
    mov [g_src], rdi
    lea rdx, [bi_tab]
.add:
    test r12d, r12d
    jz .added
    test r12d, 1
    jz .add_n
    mov ecx, [rdx + 12]
    or [g_net], ecx
    mov ecx, [rdx + 4]
    lea r8, [bi_text]
    add rcx, r8
.copy:
    mov r8b, [rcx]
    test r8b, r8b
    jz .add_n
    mov [rax], r8b
    inc rcx
    inc rax
    jmp .copy
.add_n:
    shr r12d, 1
    add rdx, 16
    jmp .add
.added:
    sub rax, rdi
    mov [g_src_len], rax
    mov dword [g_join], 1
    call lex
.r:
    ENDF

; jenis token ecx -> eax. ecx tetep
xa_kind:
    mov eax, ecx
    shl rax, 4
    add rax, [g_tokens]
    movzx eax, word [rax + T_KIND]
    ret

; token ecx itu "asm" yang diterusin ">>"? z kalo iya. ecx tetep
xa_is:
    mov eax, ecx
    shl rax, 4
    add rax, [g_tokens]
    cmp dword [rax + T_LEN], 3
    jne .r
    cmp word [rax + T_KIND], TK_IDENT
    jne .r
    cmp word [rax + T_SIZE + T_KIND], TK_SHR
    jne .r
    mov eax, [rax + T_OFF]
    add rax, [g_src]
    cmp byte [rax], 'a'
    jne .r
    cmp byte [rax + 1], 's'
    jne .r
    cmp byte [rax + 2], 'm'
.r:
    ret

; token lama ecx disalin ke belakang yang baru
xa_copy:
    mov eax, ecx
    shl rax, 4
    add rax, [g_tokens]
    mov rdx, [xa_at]
    mov r8, [rax]
    mov [rdx], r8
%ifdef CPU_X86
    mov r8d, [rax + 4]
    mov [rdx + 4], r8d
    mov r8d, [rax + 12]
    mov [rdx + 12], r8d
%endif
    mov r8d, [rax + 8]
    mov [rdx + 8], r8d
%ifndef CPU_X86
    mov r8d, [rax + 12]
    mov [rdx + 12], r8d
%endif
    add rdx, T_SIZE
    mov [xa_at], rdx
    ret

; token buatan jenis ecx: letaknya r8d, panjangnya r9d. barisnya ikut 'asm'-nya
xa_put:
    mov eax, [xa_asm]
    shl rax, 4
    add rax, [g_tokens]
    mov rdx, [xa_at]
    mov [rdx + T_KIND], cx
    movzx ecx, word [rax + T_COL]
    mov [rdx + T_COL], cx
    mov ecx, [rax + T_LINE]
    mov [rdx + T_LINE], ecx
    mov [rdx + T_OFF], r8d
    mov [rdx + T_LEN], r9d
    add rdx, T_SIZE
    mov [xa_at], rdx
    ret

; baris-baris tiruan di rcx ditulis. edx = token modalnya
FUNC xa_lines
    mov rsi, rcx
    mov edi, edx
.l:
    movzx ecx, byte [rsi]
    inc rsi
    cmp ecx, XK_END
    je .r
    cmp ecx, XK_PAR
    je .par
    xor r9d, r9d
    mov eax, [xa_asm]
    shl rax, 4
    add rax, [g_tokens]
    mov r8d, [rax + T_OFF]
    sub ecx, XK_P
    jae .name
    add ecx, XK_P
    jmp .put
.name:
    mov r8d, [xa_names]
    lea r8d, [r8 + rcx * 2]
    mov r9d, 2
    mov ecx, TK_IDENT
.put:
    call xa_put
    jmp .l
.par:
    mov ecx, edi
    call xa_copy
    jmp .l
.r:
    ENDF

; dipanggil abis lexer: semua fungsi asm>> diterusin badannya
FUNC asm_expand, 16
    ; ada berapa?
    xor ebx, ebx
    xor esi, esi
.count:
    cmp esi, dword [g_ntok]
    jae .counted
    mov ecx, esi
    inc esi
    call xa_is
    jne .count
    inc ebx
    jmp .count
.counted:
    test ebx, ebx
    jz .r
    ; nama buatannya ditaruh di belakang programnya
    mov ecx, dword [g_src_len]
    mov [xa_names], ecx
    add ecx, 32
    call mem_alloc
    mov rdi, rax
    mov rcx, rax
    mov rdx, [g_src]
    mov r8, [g_src_len]
    call mem_copy
    mov rcx, rax
    lea rdx, [xm_names]
    mov r8d, 6
    call mem_copy
    mov [g_src], rdi
    add qword [g_src_len], 6
    ; satu modal 'a.float[],' (6 token) jadi 19
    imul ecx, ebx, XM_MORE
    mov eax, dword [g_ntok]
    lea rcx, [rcx + rax * 4 + 1]
    shl rcx, 4
    call mem_alloc
    mov [xa_new], rax
    mov [xa_at], rax
    mov dword [xa_def], -1
    xor esi, esi
.l:
    cmp esi, dword [g_ntok]
    jae .done
    mov ecx, esi
    call xa_kind
    cmp eax, TK_DEF
    jne .not_def
    mov [xa_def], esi
.not_def:
    mov ecx, esi
    call xa_is
    jne .plain
    mov ecx, esi
    call xa_body
    test eax, eax
    jz .plain
    add esi, 3
    jmp .l
.plain:
    mov ecx, esi
    inc esi
    call xa_copy
    jmp .l
.done:
    mov rax, [xa_new]
    mov [g_tokens], rax
    mov rcx, [xa_at]
    sub rcx, rax
    shr rcx, 4
    mov [g_ntok], rcx
.r:
    ENDF

; 'asm' di token ecx, satu-satunya isi def terakhir? badannya ditulis. eax = 0 kalo bukan (parser yang ngomel)
FUNC xa_body, 16
    mov [xa_asm], ecx
    mov esi, ecx
    cmp dword [xa_def], -1
    je .no
    ; asm >> berkas, ganti baris, terus bloknya abis
    add ecx, 2
    call xa_kind
    cmp eax, TK_STR
    je .file
    cmp eax, TK_IDENT
    jne .no
    mov eax, ecx                    ; fungsi bawaan: cuma boleh dari tulisan kita sendiri
    shl rax, 4
    add rax, [g_tokens]
    mov eax, [rax + T_OFF]
    cmp eax, [g_usr]
    jb .no
.file:
    inc ecx
    call xa_kind
    cmp eax, TK_NL
    jne .no
.tail:
    inc ecx
    call xa_kind
    cmp eax, TK_NL
    je .tail
    cmp eax, TK_DEDENT
    jne .no
    ; kepalanya: def nama[.jenis](modal, ..): ganti baris, masuk blok
    mov edi, [xa_def]
    inc edi                         ; namanya
    mov ecx, edi
    call xa_kind
    cmp eax, TK_IDENT
    jne .no
    mov dword [xa_type], 0
    mov dword [xa_n], 0
    lea ecx, [rdi + 1]
    call xa_kind
    cmp eax, TK_DOT
    jne .paren
    inc ecx
    call xa_kind
    sub eax, TK_KINT - TY_INT
    mov [xa_type], eax
    cmp eax, TY_STR
    jne .typed
    inc dword [xa_n]
.typed:
    inc ecx
    call xa_kind
.paren:
    cmp eax, TK_LPAREN
    jne .no
    mov [L(0)], ecx                 ; mulai modalnya
    ; diperiksa dulu sampai ujung: kalo ada yang janggal ga ada yang ditulis
.scan:
    inc ecx
    call xa_kind
    cmp eax, TK_NL
    je .no
    cmp eax, TK_EOF
    je .no
    cmp eax, TK_COLON
    jne .scan
.head:
    inc ecx
    call xa_kind
    cmp eax, TK_NL
    je .head
    cmp eax, TK_INDENT
    jne .no
    inc ecx
    cmp ecx, esi
    jne .no
    ; asm >> berkas, namanya, modal, ..
    mov ecx, esi
    call xa_copy
    lea ecx, [rsi + 1]
    call xa_copy
    lea ecx, [rsi + 2]
    call xa_copy
    call .comma
    mov ecx, edi
    call xa_copy
    mov rax, [xa_at]
    mov word [rax - T_SIZE + T_KIND], TK_STR    ; bukan nama variabel
    ; tiap modal dua kali jalan: buat daftarnya dulu, terus buat tiruannya
    mov dword [L(4)], 0
.pass:
    mov ebx, [L(0)]
    inc ebx
.par:
    mov ecx, ebx
    call xa_kind
    cmp eax, TK_IDENT
    jne .pars
    cmp dword [L(4)], 0
    jne .model
    call .comma
    mov ecx, ebx
    call xa_copy
    jmp .skip
.model:
    call .one
    ; sampai koma berikutnya
.skip:
    mov ecx, ebx
    xor edi, edi
.s:
    inc ecx
    call xa_kind
    cmp eax, TK_LPAREN
    jne .s_1
    inc edi
.s_1:
    cmp eax, TK_RPAREN
    jne .s_2
    dec edi
    js .pars
.s_2:
    cmp eax, TK_COLON
    je .pars
    cmp eax, TK_COMMA
    jne .s
    test edi, edi
    jnz .s
    lea ebx, [rcx + 1]
    jmp .par
.pars:
    cmp dword [L(4)], 0
    jne .result
    inc dword [L(4)]
    mov ecx, TK_NL
    call .kind
    lea rcx, [xm_open]
    call xa_lines
    jmp .pass
.result:
    cmp dword [xa_n], XT_MAX
    ja .many
    mov eax, [xa_type]
    lea rcx, [xm_rint]
    cmp eax, TY_INT
    je .ret
    lea rcx, [xm_rflt]
    cmp eax, TY_FLOAT
    je .ret
    lea rcx, [xm_rbool]
    cmp eax, TY_BOOL
    je .ret
    lea rcx, [xm_rstr]
    cmp eax, TY_STR
    jne .yes
.ret:
    call xa_lines
.yes:
    ; ganti baris yang terakhir udah ditulis di tiruannya
    sub qword [xa_at], T_SIZE
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
.many:
    lea rcx, [s_xa_many]
    mov edx, [xa_def]
    inc edx
    jmp .bad
.untyped:
    lea rcx, [s_xa_type]
    mov edx, ebx
    jmp .bad
.arr_bad:
    lea rcx, [s_xa_arr]
    mov edx, ebx
.bad:
    mov ebx, edx
    mov rsi, rcx
    call msg_reset
    mov rcx, rsi
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, ebx
    call diag_error_tok

.comma:
    mov ecx, TK_COMMA
.kind:
    mov eax, [xa_asm]
    shl rax, 4
    add rax, [g_tokens]
    mov r8d, [rax + T_OFF]
    xor r9d, r9d
    jmp xa_put

; tiruan buat modal di token ebx
.one:
    lea ecx, [rbx + 1]
    call xa_kind
    cmp eax, TK_DOT
    jne .untyped
    inc ecx
    call xa_kind
    mov edi, eax
    inc ecx
    call xa_kind
    inc dword [xa_n]
    cmp eax, TK_LBRACK
    je .arr
    lea rcx, [xm_flt]
    cmp edi, TK_KFLOAT
    je .one_put
    lea rcx, [xm_int]
    cmp edi, TK_KSTR
    jne .one_put
    inc dword [xa_n]
.one_put:
    mov edx, ebx
    jmp xa_lines
.arr:
    inc dword [xa_n]
    lea rcx, [xm_iarr]
    cmp edi, TK_KINT
    je .one_put
    cmp edi, TK_KFLOAT
    jne .arr_bad
    lea rcx, [xm_farr]
    mov edx, ebx
    call xa_lines
    lea rcx, [xm_put]
    jmp .one_put
