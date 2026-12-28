; type nama[100]: terus kolom-kolomnya di bawahnya. ga ada jenis baru: sebelum diparse tiap kolom dijadiin array
; sendiri, jadi pemain[1].gems = 5 sama aja kayak "pemain.gems"[1] = 5. tanpa [100] kolomnya jadi variabel biasa.
; optimizernya cuma ngeliat array sama variabel yang udah dia kenal

%define TP_TOK  0               ; token namanya
%define TP_NUM  4               ; token angkanya, 0 = cuma satu
%define TP_COL  8               ; kolom pertamanya
%define TP_NCOL 12
%define TP_VAR  16              ; letak nama variabel loopnya di g_src, terus panjangnya
%define TP_LEN  20
%define TP_SIZE 32
%macro TPP 2            ; %1 = alamat type nomor %2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 5
    add %1, [ty_tab]
%endmacro
%define CL_TOK  0               ; token namanya
%define CL_OFF  4               ; letak "type.kolom" di g_src, terus panjangnya
%define CL_LEN  8
%define CL_SIZE 16
%macro CLP 2            ; %1 = alamat kolom nomor %2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 4
    add %1, [cl_tab]
%endmacro
%define TY_MORE 32              ; token tambahan tiap kolom

RODATA
s_ty_block  db "'type' must stand outside of any block", 0
s_ty_head   db "write it as 'type player[100]:' or 'type server:'", 0
s_ty_cols   db "expected the columns on the next lines, indented", 0
s_ty_col    db "write a column as 'name.str = ", 34, "guest", 34, "' or 'gems.int = 0'", 0
s_ty_twice  db "' is already the name of a type", 0
s_ty_ctwice db "' is already a column of this type", 0
s_ty_use1   db "' is a type, name one of its columns, like '", 0
s_ty_use2   db "[1].", 0
s_ty_nocol  db "' has no column '", 0
s_ty_open   db "expected ']'", 0
CODE_AFTER_RODATA

BSS
ty_tab   resq 1
cl_tab   resq 1
ty_skip  resq 1                 ; per token: 1 = dilewatin
ty_n     resd 1
cl_n     resd 1
CODE

; token ecx: jenisnya -> eax, alamatnya -> rdx. ecx tetep
ty_kind:
    mov edx, ecx
    shl rdx, 4
    add rdx, [g_tokens]
    movzx eax, word [rdx + T_KIND]
    ret

; tulisan token ecx sama edx sama persis? z kalo iya
FUNC ty_eq
    mov ebx, edx
    call tok_text
    mov rsi, rax
    mov edi, edx
    mov ecx, ebx
    call tok_text
    cmp edx, edi
    jne .r
.l:
    dec edi
    js .same
    mov cl, [rsi + rdi]
    cmp cl, [rax + rdi]
    je .l
.r:
    ENDF
.same:
    cmp edi, edi
    jmp .r

; token ecx nama type nomor berapa? eax = -1 kalo bukan
FUNC ty_find
    mov esi, ecx
    mov ebx, [ty_n]
.l:
    dec ebx
    js .r
    TPP rax, ebx
    mov edx, [rax + TP_TOK]
    mov ecx, esi
    call ty_eq
    jne .l
.r:
    mov eax, ebx
    ENDF

; token ecx kolom nomor berapa di type edx? eax = -1 kalo ga ada
FUNC ty_col
    mov esi, ecx
    TPP rdi, edx
    mov ebx, [rdi + TP_NCOL]
.l:
    dec ebx
    js .r
    mov eax, [rdi + TP_COL]
    add eax, ebx
    CLP rax, eax
    mov edx, [rax + CL_TOK]
    mov ecx, esi
    call ty_eq
    jne .l
    add ebx, [rdi + TP_COL]
.r:
    mov eax, ebx
    ENDF

; "'token edx" rcx" -> pesan error di token edx. rcx = jenis errornya di r8
ty_fail_named:
    push rcx
    push r8
    push rdx
    push rdx
    call msg_reset
    mov cl, "'"
    call msg_addc
    pop rcx
    call msg_tok
    pop rdx
    pop r8
    pop rcx
    push r8
    push rdx
    call msg_addz
    pop rdx
    pop rcx
    jmp diag_error_tok

; token ecx itu "type" di awal baris yang diterusin nama? z kalo iya. ecx tetep
ty_is:
    mov eax, ecx
    shl rax, 4
    add rax, [g_tokens]
    cmp dword [rax + T_LEN], 4
    jne .r
    cmp word [rax + T_KIND], TK_IDENT
    jne .r
    cmp word [rax + T_SIZE + T_KIND], TK_IDENT
    jne .r
    mov edx, [rax + T_OFF]
    add rdx, [g_src]
    cmp dword [rdx], 'type'
    jne .r
    test ecx, ecx
    jz .r
    movzx edx, word [rax - T_SIZE + T_KIND]
    cmp edx, TK_NL
    je .r
    cmp edx, TK_INDENT
    je .r
    cmp edx, TK_DEDENT
.r:
    ret

; kepala type di token ecx dibaca: r8d = token angkanya (0 = cuma satu), eax = token kolom pertamanya
FUNC ty_head
    lea esi, [rcx + 2]
    xor r12d, r12d
    mov ecx, esi
    call ty_kind
    cmp eax, TK_LBRACK
    jne .colon
    inc ecx
    mov r12d, ecx
    call ty_kind
    cmp eax, TK_INT
    jne .bad
    inc ecx
    call ty_kind
    cmp eax, TK_RBRACK
    jne .bad
    inc ecx
    call ty_kind
.colon:
    cmp eax, TK_COLON
    jne .bad
    inc ecx
    call ty_kind
    cmp eax, TK_NL
    jne .bad
.nl:
    inc ecx
    call ty_kind
    cmp eax, TK_NL
    je .nl
    cmp eax, TK_INDENT
    jne .no_cols
    lea eax, [rcx + 1]
    mov r8d, r12d
    ENDF
.bad:
    mov edx, ecx
    lea rcx, [s_ty_head]
    jmp syn_error
.no_cols:
    mov edx, ecx
    lea rcx, [s_ty_cols]
    jmp syn_error

; type di token ecx dicatet, kolomnya diperiksa. balik eax = token DEDENT-nya
FUNC ty_note, 16
    mov esi, ecx
    lea ecx, [rsi + 1]
    call ty_find
    cmp eax, -1
    jne .twice
    mov ecx, esi
    call ty_head
    mov r12d, eax
    mov ebx, [ty_n]
    TPP rbx, ebx
    lea eax, [rsi + 1]
    mov [rbx + TP_TOK], eax
    mov [rbx + TP_NUM], r8d
    mov eax, [cl_n]
    mov [rbx + TP_COL], eax
    mov dword [rbx + TP_NCOL], 0
    inc dword [ty_n]
.col:
    ; nama.jenis, terus = isinya atau langsung ganti baris
    mov ecx, r12d
    call ty_kind
    cmp eax, TK_IDENT
    jne .word
    mov edx, [ty_n]
    dec edx
    call ty_col
    cmp eax, -1
    jne .col_twice
    mov eax, [cl_n]
    CLP rax, eax
    mov [rax + CL_TOK], r12d
    inc dword [cl_n]
    inc dword [rbx + TP_NCOL]
    lea ecx, [r12 + 1]
    call ty_kind
    cmp eax, TK_DOT
    jne .bad
    inc ecx
    call ty_kind
    cmp eax, TK_KINT
    jb .bad
    cmp eax, TK_KFLOAT
    ja .bad
    inc ecx
    call ty_kind
    cmp eax, TK_NL
    je .line
    cmp eax, TK_EQ
    jne .bad
    inc ecx
    call ty_kind
    cmp eax, TK_NL
    je .bad
.value:
    inc ecx
    call ty_kind
    cmp eax, TK_EOF
    je .bad
    cmp eax, TK_NL
    jne .value
.line:
    inc ecx
    call ty_kind
    cmp eax, TK_NL
    je .line
    mov r12d, ecx
    cmp eax, TK_DEDENT
    jne .col
    mov eax, ecx
    ENDF
.word:
    call tok_kw
    je kw_name_error
    mov ecx, r12d
.bad:
    mov edx, ecx
    lea rcx, [s_ty_col]
    jmp syn_error
.twice:
    lea edx, [rsi + 1]
    lea rcx, [s_ty_twice]
    lea r8, [s_semantic]
    jmp ty_fail_named
.col_twice:
    mov edx, r12d
    lea rcx, [s_ty_ctwice]
    lea r8, [s_semantic]
    jmp ty_fail_named

; token jenis ecx ditulis, tulisannya di r8d sepanjang r9d. barisnya ikut token esi
ty_put:
    mov eax, esi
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
; tanda baca atau kata kunci jenis ecx
ty_mark:
    mov eax, esi
    shl rax, 4
    add rax, [g_tokens]
    mov r8d, [rax + T_OFF]
    xor r9d, r9d
    jmp ty_put
; nama kolom di rbx
ty_name:
    mov ecx, TK_IDENT
    mov r8d, [rbx + CL_OFF]
    mov r9d, [rbx + CL_LEN]
    jmp ty_put
; variabel loop type di rdi
ty_var:
    mov ecx, TK_IDENT
    mov r8d, [rdi + TP_VAR]
    mov r9d, [rdi + TP_LEN]
    jmp ty_put

; token ecx sampai sebelum edx disalin, nama kolomnya dituker
FUNC ty_copy, 16
    mov esi, ecx
    mov r15d, edx
.l:
    cmp esi, r15d
    jae .r
    mov eax, esi
    mov rdx, [ty_skip]
    cmp byte [rdx + rax], 0
    jne .n
    mov ecx, esi
    call ty_kind
    cmp eax, TK_IDENT
    jne .plain
    ; tulisan buatan compiler dibiarin
    mov eax, [rdx + T_OFF]
    cmp eax, [g_usr]
    jae .plain
    call ty_is
    je .decl
    ; sesudah titik bukan nama variabel, kecuali declare.nama
    test esi, esi
    jz .look
    lea ecx, [rsi - 1]
    call ty_kind
    cmp eax, TK_DOT
    jne .look
    test ecx, ecx
    jz .look
    dec ecx
    call ty_kind
    cmp eax, TK_DECLARE
    jne .plain
.look:
    mov ecx, esi
    call ty_find
    cmp eax, -1
    jne .type
.plain:
    mov ecx, esi
    call xa_copy
.n:
    inc esi
    jmp .l
.r:
    ENDF

    ; nama type: cari kolomnya
.type:
    mov r13d, eax
    TPP rdi, r13d
    lea r14d, [rsi + 1]
    cmp dword [rdi + TP_NUM], 0
    je .dot
    mov ecx, r14d
    call ty_kind
    cmp eax, TK_LBRACK
    jne .whole
    ; ] pasangannya
    xor r12d, r12d
.match:
    call ty_kind
    cmp eax, TK_NL
    je .open
    cmp eax, TK_LBRACK
    jne .m_1
    inc r12d
.m_1:
    cmp eax, TK_RBRACK
    jne .m_2
    dec r12d
    jz .matched
.m_2:
    inc ecx
    jmp .match
.matched:
    lea r14d, [rcx + 1]
.dot:
    mov ecx, r14d
    call ty_kind
    cmp eax, TK_DOT
    jne .bare
    inc ecx
    call ty_kind
    cmp eax, TK_IDENT
    jne .bare
    mov edx, r13d
    call ty_col
    cmp eax, -1
    je .no_col
    mov ecx, r14d
    mov rdx, [ty_skip]
    mov byte [rdx + rcx], 1
    mov byte [rdx + rcx + 1], 1
.named:
    CLP rbx, eax
    call ty_name
    jmp .n
    ; tanpa nomor: satu kolom penuh, atau banyaknya
.whole:
    cmp eax, TK_DOT
    jne .bare
    inc ecx
    call ty_kind
    cmp eax, TK_IDENT
    jne .bare
    mov edx, r13d
    call ty_col
    cmp eax, -1
    je .len
    lea ecx, [rsi + 1]
    mov rdx, [ty_skip]
    mov byte [rdx + rcx], 1
    mov byte [rdx + rcx + 1], 1
    jmp .named
.len:
    lea ecx, [rsi + 2]
    call tok_text
    cmp edx, 3
    jne .no_len
    cmp word [rax], 'le'
    jne .no_len
    cmp byte [rax + 2], 'n'
    jne .no_len
    mov eax, [rdi + TP_COL]
    jmp .named

    ; type: tiap kolom dideklarasi, terus diisi awalnya
.decl:
    mov ecx, esi
    inc ecx
    call ty_find
    mov r13d, eax
    TPP rdi, r13d
    mov ecx, esi
    call ty_head
    mov r12d, eax
    mov dword [L(0)], 0
.col:
    mov eax, [L(0)]
    cmp eax, [rdi + TP_NCOL]
    jae .cols
    add eax, [rdi + TP_COL]
    CLP rbx, eax
    mov esi, [rbx + CL_TOK]
    lea r12d, [rsi + 3]             ; '=' atau ganti baris
    ; isi awalnya sampai mana
    mov ecx, r12d
.end:
    call ty_kind
    cmp eax, TK_NL
    je .ended
    inc ecx
    jmp .end
.ended:
    mov r14d, ecx
    cmp dword [rdi + TP_NUM], 0
    jne .array
    cmp r12d, r14d
    je .bare_var
    ; nama.jenis = isi
    call ty_name
    lea ecx, [rsi + 1]
    call xa_copy
    lea ecx, [rsi + 2]
    call xa_copy
    mov ecx, r12d
    lea edx, [r14 + 1]
    call ty_copy
    jmp .col_n
.bare_var:
    ; declare.nama = jenis
    mov ecx, TK_DECLARE
    call ty_mark
    mov ecx, TK_DOT
    call ty_mark
    call ty_name
    mov ecx, TK_EQ
    call ty_mark
    lea ecx, [rsi + 2]
    call xa_copy
    mov ecx, r14d
    call xa_copy
    jmp .col_n
.array:
    ; nama.jenis[n] =
    call ty_name
    lea ecx, [rsi + 1]
    call xa_copy
    lea ecx, [rsi + 2]
    call xa_copy
    mov ecx, TK_LBRACK
    call ty_mark
    mov ecx, [rdi + TP_NUM]
    call xa_copy
    mov ecx, TK_RBRACK
    call ty_mark
    mov ecx, TK_EQ
    call ty_mark
    mov ecx, TK_NL
    call ty_mark
    ; isinya emang udah segitu dari awal? ga usah diisi
    cmp r12d, r14d
    je .col_n
    lea eax, [r12 + 2]
    cmp eax, r14d
    jne .fill
    lea ecx, [r12 + 1]
    call ty_kind
    cmp eax, TK_NULL
    je .col_n
    cmp eax, TK_FALSE
    je .col_n
    cmp eax, TK_INT
    jne .fill
    cmp dword [rdx + T_LEN], 1
    jne .fill
    mov eax, [rdx + T_OFF]
    add rax, [g_src]
    cmp byte [rax], '0'
    je .col_n
.fill:
    ; for i in range(n): nama[i] = isi
    mov ecx, TK_FOR
    call ty_mark
    call ty_var
    mov ecx, TK_IN
    call ty_mark
    mov ecx, TK_RANGE
    call ty_mark
    mov ecx, TK_LPAREN
    call ty_mark
    mov ecx, [rdi + TP_NUM]
    call xa_copy
    mov ecx, TK_RPAREN
    call ty_mark
    mov ecx, TK_COLON
    call ty_mark
    mov ecx, TK_NL
    call ty_mark
    mov ecx, TK_INDENT
    call ty_mark
    call ty_name
    mov ecx, TK_LBRACK
    call ty_mark
    call ty_var
    mov ecx, TK_RBRACK
    call ty_mark
    mov ecx, r12d
    lea edx, [r14 + 1]
    call ty_copy
    mov ecx, TK_DEDENT
    call ty_mark
.col_n:
    inc dword [L(0)]
    mov r12d, r14d
    jmp .col
    ; sampai DEDENT-nya
.cols:
    mov esi, r12d
.close:
    inc esi
    mov ecx, esi
    call ty_kind
    cmp eax, TK_DEDENT
    jne .close
    jmp .n

.open:
    mov edx, ecx
    lea rcx, [s_ty_open]
    jmp syn_error
.no_len:
    lea r14d, [rsi + 1]
.no_col:
    call msg_reset
    mov cl, "'"
    call msg_addc
    mov ecx, esi
    call msg_tok
    lea rcx, [s_ty_nocol]
    call msg_addz
    lea ecx, [r14 + 1]
    call msg_tok
    lea rcx, [s_quote]
    call msg_addz
    lea edx, [r14 + 1]
    jmp .named_bad
.bare:
    ; contohnya pake kolom pertamanya
    call msg_reset
    mov cl, "'"
    call msg_addc
    mov ecx, esi
    call msg_tok
    lea rcx, [s_ty_use1]
    call msg_addz
    mov ecx, esi
    call msg_tok
    lea rcx, [s_ty_use2]
    cmp dword [rdi + TP_NUM], 0
    jne .bare_n
    add rcx, 3
.bare_n:
    call msg_addz
    mov eax, [rdi + TP_COL]
    CLP rcx, eax
    mov ecx, [rcx + CL_TOK]
    call msg_tok
    lea rcx, [s_quote]
    call msg_addz
    mov edx, esi
.named_bad:
    lea rcx, [s_semantic]
    call diag_error_tok

; dipanggil abis bi_expand
FUNC ty_expand
    ; ada berapa? kolomnya paling banyak sebanyak titik di dalemnya
    xor esi, esi
    xor ebx, ebx
    xor edi, edi
.count:
    cmp esi, dword [g_ntok]
    jae .counted
    mov ecx, esi
    inc esi
    call ty_kind
    cmp eax, TK_INDENT
    je .in
    cmp eax, TK_DEDENT
    je .out
    call ty_is
    jne .count
    test edi, edi
    jnz .block
    inc ebx
    jmp .count
.in:
    inc edi
    jmp .count
.out:
    dec edi
    jmp .count
.block:
    lea edx, [rsi - 1]
    lea rcx, [s_ty_block]
    jmp syn_error
.counted:
    test ebx, ebx
    jz .r
    lea ecx, [rbx + 1]
    shl ecx, 5
    mov eax, dword [g_ntok]
    lea ecx, [rcx + rax * 4 + 64]   ; satu kolom paling sedikit 4 token
    lea ecx, [rcx + rax + 16]
    call mem_alloc
    mov [ty_tab], rax
    lea ecx, [rbx + 1]
    shl ecx, 5
    add rax, rcx
    mov [cl_tab], rax
    mov ecx, dword [g_ntok]
    lea rax, [rax + rcx * 4 + 64]
    mov [ty_skip], rax
    xor esi, esi
.note:
    cmp esi, dword [g_ntok]
    jae .noted
    mov ecx, esi
    inc esi
    call ty_is
    jne .note
    call ty_note
    mov esi, eax
    jmp .note
.noted:
    ; nama-nama barunya ditaruh di belakang programnya. per kolom: panjang nama typenya + nama kolomnya + 1
    mov r12d, dword [g_src_len]
    add r12d, 16
    xor ebx, ebx
.size:
    cmp ebx, [ty_n]
    jae .sized
    TPP rdi, ebx
    inc ebx
    mov ecx, [rdi + TP_TOK]
    call tok_text
    lea r13d, [rdx + 1]
    lea r12d, [r12 + rdx + 2]
    xor esi, esi
.size_c:
    cmp esi, [rdi + TP_NCOL]
    jae .size
    mov eax, [rdi + TP_COL]
    add eax, esi
    inc esi
    CLP rax, eax
    mov ecx, [rax + CL_TOK]
    call tok_text
    add r12d, r13d
    add r12d, edx
    jmp .size_c
.sized:
    mov ecx, r12d
    call mem_alloc
    mov r14, rax
    mov rcx, rax
    mov rdx, [g_src]
    mov r8, [g_src_len]
    call mem_copy
    mov r12, rax                    ; tempat nulis
    xor ebx, ebx
.names:
    cmp ebx, [ty_n]
    jae .named
    TPP rdi, ebx
    inc ebx
    ; variabel loopnya: "nama.#"
    mov rax, r12
    sub rax, r14
    mov [rdi + TP_VAR], eax
    call .type_dot
    mov byte [r12], '#'
    inc r12
    mov rax, r12
    sub rax, r14
    sub eax, [rdi + TP_VAR]
    mov [rdi + TP_LEN], eax
    xor esi, esi
.name_c:
    cmp esi, [rdi + TP_NCOL]
    jae .names
    mov eax, [rdi + TP_COL]
    add eax, esi
    inc esi
    CLP r13, eax
    mov rax, r12
    sub rax, r14
    mov [r13 + CL_OFF], eax
    call .type_dot
    mov ecx, [r13 + CL_TOK]
    call tok_text
    mov rcx, r12
    mov r8d, edx
    mov rdx, rax
    call mem_copy
    mov r12, rax
    sub rax, r14
    sub eax, [r13 + CL_OFF]
    mov [r13 + CL_LEN], eax
    jmp .name_c
.named:
    mov [g_src], r14
    sub r12, r14
    mov [g_src_len], r12
    ; token barunya
    imul ecx, [cl_n], TY_MORE
    add ecx, dword [g_ntok]
    add ecx, 16
    shl rcx, 4
    call mem_alloc
    mov [xa_new], rax
    mov [xa_at], rax
    xor ecx, ecx
    mov edx, dword [g_ntok]
    call ty_copy
    mov rax, [xa_new]
    mov [g_tokens], rax
    mov rcx, [xa_at]
    sub rcx, rax
    shr rcx, 4
    mov [g_ntok], rcx
.r:
    ENDF

.type_dot:
    mov ecx, [rdi + TP_TOK]
    call tok_text
    mov rcx, r12
    mov r8d, edx
    mov rdx, rax
    call mem_copy
    mov byte [rax], '.'
    lea r12, [rax + 1]
    ret
