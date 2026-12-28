; use>>"berkas.es" (import>> sama include>> juga): isi berkasnya disambung di tempat barisnya ditulis.
; nomor baris di token = nomor berkas << US_BITS | baris, jadi pesan errornya tau itu di berkas mana

%define US_PATH 0               ; alamat berkasnya dari sini, buat dibuka sama buat pesan error
%define US_NORM 8               ; sama, udah dirapihin, buat dibandingin
%define US_NAME 16              ; yang ditulis di programnya
%define US_SIZE 32
%macro USP 2            ; %1 = alamat berkas nomor %2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 5
    add %1, [us_tab]
%endmacro
; potongan yang disambung, sama catatan siapa manggil siapa
%define UP_PTR  0
%define UP_LEN  8
%define UP_LINE 12
%define UP_SIZE 16

RODATA
s_us_words  db 3, "use", 6, "import", 7, "include", 0
s_us_err    db "file", 0
s_us_block  db "' must stand outside of any block", 0
s_us_quote  db "write the file name in quotes, like 'use>>", 34, "other.es", 34, "'", 0
s_us_end    db "expected the end of the line after the file name", 0
s_us_ext    db "' must have the .es extension", 0
s_us_read   db "cannot read '", 0
s_us_twice  db "' is already used at line ", 0
s_us_self   db "' cannot use itself", 0
s_us_many   db "too many files are used", 0
s_us_open   db "a bracket is still open at the end of the file", 0
s_us_of     db " of ", 0
CODE_AFTER_RODATA

BSS
us_tab   resq 1
us_piece resq 1
us_log   resq 1                 ; yang manggil, yang dipanggil, baris: 3 x 4 byte
us_nfile resd 1
us_npc   resd 1
us_nlog  resd 1
CODE

; token rsi itu use / import / include di awal baris yang diterusin ">>"? z kalo iya. r12 = token pertama
us_is:
    cmp word [rsi + T_KIND], TK_IDENT
    jne .r
    cmp word [rsi + T_SIZE + T_KIND], TK_SHR
    jne .r
    cmp rsi, r12
    je .first
    movzx eax, word [rsi - T_SIZE + T_KIND]
    cmp eax, TK_NL
    je .first
    cmp eax, TK_INDENT
    je .first
    cmp eax, TK_DEDENT
    jne .r
.first:
    lea rdx, [s_us_words]
.w:
    movzx ecx, byte [rdx]
    test ecx, ecx
    jz .no
    inc rdx
    cmp ecx, [rsi + T_LEN]
    jne .skip
    mov r8d, [rsi + T_OFF]
    add r8, [g_src]
.c:
    mov al, [rdx]
    cmp al, [r8]
    jne .skip
    inc rdx
    inc r8
    dec ecx
    jnz .c
    ret                             ; z dari dec
.skip:
    add rdx, rcx
    jmp .w
.no:
    cmp rsi, 0
.r:
    ret

; tulisan ecx huruf di rdx, dari berkas rcx: alamatnya dari sini. rcx = berkas yang nyebut, rdx = namanya,
; r8 = panjangnya -> rax, berakhiran nol
FUNC rel_path
    mov r12, rcx
    mov rsi, rdx
    mov edi, r8d
    call zlen
    mov rbx, rax
    test edi, edi
    jz .own
    mov al, [rsi]
    cmp al, '/'
    je .abs
%ifdef OS_WINDOWS
    cmp al, 92
    je .abs
    cmp edi, 2
    jb .dir
    cmp byte [rsi + 1], ':'
    je .abs
%endif
.dir:
    test rbx, rbx
    jz .own
    mov al, [r12 + rbx - 1]
    cmp al, '/'
    je .own
%ifdef OS_WINDOWS
    cmp al, 92
    je .own
    cmp al, ':'
    je .own
%endif
    dec rbx
    jmp .dir
.abs:
    xor ebx, ebx
.own:
    lea rcx, [rbx + rdi + 16]
    call mem_alloc
    mov r13, rax
    mov rcx, rax
    mov rdx, r12
    mov r8, rbx
    call mem_copy
    mov rcx, rax
    mov rdx, rsi
    mov r8d, edi
    call mem_copy
    mov byte [rax], 0
    mov rax, r13
    ENDF

; alamat rcx disalin terus dirapihin: "./" sama "folder/../" dibuang -> rax
FUNC us_norm
    mov rsi, rcx
    call zlen
    lea rcx, [rax + 16]
    call mem_alloc
    mov r12, rax
    mov rdi, rax
.part:
    ; satu bagian: rbx = panjangnya
    xor ebx, ebx
.len:
    mov al, [rsi + rbx]
    test al, al
    jz .got
%ifdef OS_WINDOWS
    cmp al, 92
    je .got
%endif
    cmp al, '/'
    je .got
    inc ebx
    jmp .len
.got:
    test al, al
    jz .last
    ; "a//b" sama aja kayak "a/b"
    test ebx, ebx
    jnz .dot
    cmp rdi, r12
    jne .drop
.dot:
    cmp ebx, 1
    jne .dots
    cmp byte [rsi], '.'
    je .drop
.dots:
    cmp ebx, 2
    jne .keep
    cmp word [rsi], '..'
    jne .keep
    ; bagian sebelumnya dibuang juga, kecuali ga ada, "..", atau pangkalnya
    cmp rdi, r12
    je .keep
    lea rdx, [rdi - 1]
.back:
    cmp rdx, r12
    je .back_got
    cmp byte [rdx - 1], '/'
    je .back_got
    dec rdx
    jmp .back
.back_got:
    mov rax, rdi
    sub rax, rdx
    cmp rax, 1
    je .keep
    cmp byte [rdi - 2], ':'
    je .keep
    cmp rax, 3
    jne .pop
    cmp word [rdx], '..'
    je .keep
.pop:
    mov rdi, rdx
.drop:
    lea rsi, [rsi + rbx + 1]
    jmp .part
.last:
    inc ebx
.keep:
    ; sama garis miringnya
    mov ecx, ebx
.k:
    test ecx, ecx
    jz .sep
    mov al, [rsi]
    mov [rdi], al
    inc rsi
    inc rdi
    dec ecx
    jmp .k
.sep:
    cmp rdi, r12
    je .slash
    cmp byte [rdi - 1], 0
    je .done
.slash:
    mov byte [rdi], '/'
    inc rdi
    inc rsi
    jmp .part
.done:
    mov rax, r12
    ENDF

; alamat rapih rcx sama rdx berkas yang sama? z kalo iya. di windows huruf gede kecil sama aja
us_same:
    mov al, [rcx]
    mov r8b, [rdx]
%ifdef OS_WINDOWS
    cmp al, 'A'
    jb .a
    cmp al, 'Z'
    ja .a
    or al, 0x20
.a:
    cmp r8b, 'A'
    jb .b
    cmp r8b, 'Z'
    ja .b
    or r8b, 0x20
.b:
%endif
    cmp al, r8b
    jne .r
    inc rcx
    inc rdx
    test al, al
    jnz us_same
.r:
    ret

; pesan error di token rsi, isinya udah di msg. rcx = jenisnya
us_fail:
    mov edx, [rsi + T_LINE]
    movzx r8d, word [rsi + T_COL]
    jmp diag_error_at

; potongan rcx..rdx yang mulai di baris r8d dicatet. yang kosong ga usah
us_put:
    sub rdx, rcx
    test edx, edx
    jz .r
    mov eax, [us_npc]
    inc dword [us_npc]
    shl eax, 4
    add rax, [us_piece]
    mov [rax + UP_PTR], rcx
    mov [rax + UP_LEN], edx
    mov [rax + UP_LINE], r8d
.r:
    ret

; penanda utf-8 di depan isi berkas rax (rdx byte) dilewatin
skip_bom:
    cmp rdx, 3
    jb .r
    mov ecx, [rax]
    and ecx, 0xFFFFFF
    cmp ecx, 0xBFBBEF
    jne .r
    add rax, 3
    sub rdx, 3
.r:
    ret

; berkas nomor ecx, yang barusan dilexer
FUNC us_file, 32
    mov [L(0)], ecx
    mov r12, [g_tokens]
    mov r13, [g_src]
    mov rax, [g_src_len]
    add rax, r13
    mov [L(8)], rax
    mov rdi, r13                    ; awal potongan yang belum dicatet
    mov dword [L(4)], 1             ; barisnya
    xor r15d, r15d                  ; dalemnya blok
    mov rsi, r12
.l:
    movzx eax, word [rsi + T_KIND]
    cmp eax, TK_EOF
    je .end
    cmp eax, TK_INDENT
    je .in
    cmp eax, TK_LPAREN
    je .in
    cmp eax, TK_DEDENT
    je .out
    cmp eax, TK_RPAREN
    je .out
    cmp eax, TK_IDENT
    jne .n
    call us_is
    je .use
.n:
    add rsi, T_SIZE
    jmp .l
.in:
    inc r15d
    jmp .n
.out:
    dec r15d
    jmp .n
.use:
    test r15d, r15d
    jnz .block
    cmp word [rsi + 2 * T_SIZE + T_KIND], TK_STR
    jne .quote
    cmp word [rsi + 3 * T_SIZE + T_KIND], TK_NL
    jne .tail
    ; yang di depannya
    mov rcx, rdi
    mov edx, [rsi + T_OFF]
    add rdx, r13
    mov r8d, [L(0)]
    shl r8d, US_BITS
    or r8d, [L(4)]
    call us_put
    ; baris berikutnya
    mov eax, [rsi + T_LINE]
    inc eax
    cmp eax, US_MASK
    ja .many
    mov [L(4)], eax
    mov eax, [rsi + 3 * T_SIZE + T_OFF]
    lea rdi, [r13 + rax]
    cmp rdi, [L(8)]
    jae .open
    cmp byte [rdi], 13
    jne .lf
    inc rdi
.lf:
    inc rdi
.open:
    add rsi, 2 * T_SIZE             ; mulai sini pesannya nunjuk ke namanya
    mov ecx, [L(0)]
    USP rcx, ecx
    mov rcx, [rcx + US_PATH]
    call .name
    test r8d, r8d
    jz .ext
    call rel_path
    mov rbx, rax
    mov rcx, rax
    call zlen
    cmp rax, 3
    jb .ext
    cmp byte [rbx + rax - 3], '.'
    jne .ext
    cmp byte [rbx + rax - 2], 'e'
    jne .ext
    cmp byte [rbx + rax - 1], 's'
    jne .ext
    mov rcx, rbx
    call us_norm
    mov r14, rax
    ; udah kenal?
    xor r8d, r8d
    mov [L(16)], r8d
.find:
    mov eax, [L(16)]
    cmp eax, [us_nfile]
    jae .new
    USP rdx, eax
    mov rdx, [rdx + US_NORM]
    mov rcx, r14
    call us_same
    je .old
    inc dword [L(16)]
    jmp .find
.old:
    mov eax, [L(16)]
    cmp eax, [L(0)]
    je .self
    ; udah ikut. yang manggil masih berkas yang ini juga? itu dobel
    mov ecx, [us_nlog]
    mov rdx, [us_log]
.log:
    dec ecx
    js .again
    mov eax, [rdx]
    cmp eax, [L(0)]
    jne .log_n
    mov eax, [rdx + 4]
    cmp eax, [L(16)]
    je .twice
.log_n:
    add rdx, 12
    jmp .log
.again:
    mov dword [L(20)], 0
    jmp .note
.new:
    cmp dword [us_nfile], US_MAX
    jae .many
    inc dword [us_nfile]
    mov dword [L(20)], 1
.note:
    mov ecx, [us_nlog]
    cmp ecx, US_LOG
    jae .many
    inc dword [us_nlog]
    lea ecx, [rcx + rcx * 2]
    shl ecx, 2
    add rcx, [us_log]
    mov eax, [L(0)]
    mov [rcx], eax
    mov eax, [L(16)]
    mov [rcx + 4], eax
    mov eax, [rsi + T_LINE]
    mov [rcx + 8], eax
    cmp dword [L(20)], 0
    je .next
    mov ecx, [L(16)]
    USP rcx, ecx
    mov [rcx + US_PATH], rbx
    mov [rcx + US_NORM], r14
    call .name
    lea rcx, [r8 + 16]
    mov r14, rdx
    mov ebx, r8d
    call mem_alloc
    mov ecx, [L(16)]
    USP rcx, ecx
    mov [rcx + US_NAME], rax
    mov rcx, rax
    mov rdx, r14
    mov r8d, ebx
    call mem_copy
    mov ecx, [L(16)]
    USP rcx, ecx
    mov rbx, [rcx + US_PATH]
    mov rcx, rbx
    call read_file
    test rax, rax
    jz .read
    call skip_bom
    mov [g_src], rax
    mov [g_src_len], rdx
    mov [g_file], rbx
    call lex
    mov rax, [lx_paren]
    or rax, [lx_gn]
    test eax, eax
    jnz .bracket
    mov ecx, [L(16)]
    call us_file
    ; balik ke berkas ini
    mov ecx, [L(0)]
    USP rcx, ecx
    mov rcx, [rcx + US_PATH]
    mov [g_file], rcx
    mov [g_src], r13
.next:
    add rsi, 2 * T_SIZE
    jmp .l
.end:
    mov rcx, rdi
    mov rdx, [L(8)]
    mov r8d, [L(0)]
    shl r8d, US_BITS
    or r8d, [L(4)]
    call us_put
    ENDF

.block:
    call msg_reset
    mov cl, "'"
    call msg_addc
    mov ecx, [rsi + T_OFF]
    add rcx, r13
    mov edx, [rsi + T_LEN]
    call msg_add
    lea rbx, [s_us_block]
    jmp .syntax
.quote:
    add rsi, 2 * T_SIZE
    call msg_reset
    lea rbx, [s_us_quote]
    jmp .syntax
.tail:
    add rsi, 3 * T_SIZE
    call msg_reset
    lea rbx, [s_us_end]
.syntax:
    mov rcx, rbx
    call msg_addz
    lea rcx, [s_syntax]
    jmp us_fail
.bracket:
    mov rsi, [g_tokens]
    mov rax, [g_ntok]
    shl rax, 4
    add rsi, rax
    sub rsi, T_SIZE
    call msg_reset
    lea rbx, [s_us_open]
    jmp .syntax
.read:
    test edx, edx
    jnz .big
    call msg_reset
    lea rcx, [s_us_read]
    call msg_addz
    mov rcx, rbx
    call msg_addz
    lea rbx, [s_quote]
    jmp .file
.big:
    lea rcx, [s_big]
    call fatal
.many:
    call msg_reset
    lea rbx, [s_us_many]
    jmp .file
.ext:
    lea rbx, [s_us_ext]
    jmp .named
.self:
    lea rbx, [s_us_self]
    jmp .named
.twice:
    mov r14d, [rdx + 8]
    call .title
    lea rcx, [s_us_twice]
    call msg_addz
    mov ecx, r14d
    call msg_addu
    jmp .file_go
.named:
    call .title
.file:
    mov rcx, rbx
    call msg_addz
.file_go:
    lea rcx, [s_us_err]
    jmp us_fail
.title:
    call msg_reset
    mov cl, "'"
    call msg_addc
    call .name
    mov rcx, rdx
    mov edx, r8d
    jmp msg_add
; nama berkas di token rsi: rdx, panjangnya r8. rcx tetep
.name:
    mov edx, [rsi + T_OFF]
    lea rdx, [r13 + rdx + 1]
    mov r8d, [rsi + T_LEN]
    sub r8d, 2
    ret

; dipanggil abis lexer: kalo ada use>>, programnya disambung terus dilexer ulang
FUNC us_expand
    mov r12, [g_tokens]
    mov rsi, r12
.scan:
    cmp word [rsi + T_KIND], TK_EOF
    je .r
    call us_is
    je .yes
    add rsi, T_SIZE
    jmp .scan
.yes:
    mov ecx, US_MAX * US_SIZE + US_LOG * 12 + (US_LOG * 2 + 2) * UP_SIZE
    call mem_alloc
    mov [us_tab], rax
    lea rcx, [rax + US_MAX * US_SIZE]
    mov [us_piece], rcx
    add rcx, (US_LOG * 2 + 2) * UP_SIZE
    mov [us_log], rcx
    mov rcx, [g_file]
    mov [rax + US_PATH], rcx
    call us_norm
    mov rcx, [us_tab]
    mov [rcx + US_NORM], rax
    mov dword [us_nfile], 1
    xor ecx, ecx
    call us_file
    ; disambung. tiap potongan diakhiri ganti baris
    mov ebx, [us_npc]
    mov rsi, [us_piece]
    xor edi, edi
.size:
    dec ebx
    js .sized
    add edi, [rsi + UP_LEN]
    inc edi
    cmp edi, MAX_SOURCE
    ja .big
    add rsi, UP_SIZE
    jmp .size
.sized:
    lea ecx, [rdi + 16]
    call mem_alloc
    mov r12, rax
    mov ecx, [us_npc]
    lea ecx, [rcx * 8 + 16]
    call mem_alloc
    mov [us_seg], rax
    mov r13, rax
    mov rdi, r12
    mov ebx, [us_npc]
    mov rsi, [us_piece]
.join:
    dec ebx
    js .joined
    mov rax, rdi
    sub rax, r12
    mov [r13], eax
    mov eax, [rsi + UP_LINE]
    mov [r13 + 4], eax
    add r13, 8
    mov rcx, rdi
    mov rdx, [rsi + UP_PTR]
    mov r8d, [rsi + UP_LEN]
    call mem_copy
    mov rdi, rax
    cmp byte [rdi - 1], 10
    je .join_n
    mov byte [rdi], 10
    inc rdi
.join_n:
    add rsi, UP_SIZE
    jmp .join
.joined:
    mov [g_src], r12
    sub rdi, r12
    mov [g_src_len], rdi
    mov eax, [us_npc]
    mov [us_nseg], eax
    call lex
.r:
    ENDF
.big:
    lea rcx, [s_big]
    call fatal
