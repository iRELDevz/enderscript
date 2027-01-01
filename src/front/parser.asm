RODATA
s_syntax      db "syntax", 0
s_exp_stmt    db "expected statement", 0
s_exp_eol     db "expected end of line", 0
s_exp_type    db "expected type after '.'", 0
s_unk_type1   db "unknown type '", 0
s_unk_type2   db "', expected int, uint, float, str, or bool", 0
s_exp_eq_type db "expected '=' after variable type", 0
s_exp_declare db "expected '=' and a type, like 'declare.name = str'", 0
s_exp_dname   db "expected a variable name after 'declare.'", 0
s_kw_name     db "' is a keyword and cannot be used as a variable name", 0
s_exp_after_n db "expected '.' or '=' after variable name", 0
s_asm_file   db "expected a file name, like 'asm>>", 34, "add.asm", 34, "'", 0
s_asm_only   db "'asm>>' must be the only line of a function", 0
s_exp_mode    db "expected print mode after '.'", 0
s_exp_shr_p   db "expected '>>' after 'print'", 0
s_exp_shr_s   db "expected '>>' after 'show'", 0
s_exp_out     db "expected value after '>>'", 0
s_exp_rbrace  db "expected '}'", 0
s_exp_rparen  db "expected ')'", 0
s_too_deep    db "expression is nested more than 1000 levels deep", 0
s_too_long    db "expression has more than 2000 values and operators", 0
s_exp_colon   db "expected ':' after the if condition", 0
s_exp_block   db "expected an indented block after 'if'", 0
s_exp_colon_w db "expected ':' after the while condition", 0
s_exp_blk_whl db "expected an indented block after 'while'", 0
s_unexp_ind   db "unexpected indentation", 0
s_exp_cmp     db "expected 'is', '==', 'isnot', '!=', '<', '>', '<=' or '>=' in the if condition", 0
s_is_not      db "write 'isnot' instead of 'is not'", 0
s_exp_cmp_w   db "expected 'is', '==', 'isnot', '!=', '<', '>', '<=' or '>=' in the while condition", 0
s_elif_no_if  db "'elif' must follow an 'if' block", 0
s_many_elif   db "more than 2000 'elif' in one chain", 0
s_exp_start   db "expected 'start.", 0
s_after_open  db "' on the line after 'loops(", 0
s_exp_count   db "expected a repeat block like '100(' or 'stop.", 0
s_q_close     db "'", 0
s_exp_cnt_lp  db "expected '(' after the repeat count", 0
s_exp_grp_rp  db "expected ')' after 'stop.", 0
s_unexp_rp    db "unexpected ')'", 0
s_open_block  db "expected ')' to close the repeat block", 0
s_missing_stop db "expected 'stop.", 0
s_stop_match  db "' does not match 'loops(", 0
s_stop_q      db "'stop.", 0
s_comma_q     db ",'", 0
w_start       db "start", 0
w_stop        db "stop", 0
s_exp_colon_e db "expected ':' after 'else'", 0
s_exp_blk_els db "expected an indented block after 'else'", 0
s_else_no_if  db "'else' must follow an 'if' block", 0
s_too_many_or db "more than 64 values joined with 'or' or 'and'", 0
s_cmp_group   db "compare inside the parentheses, like '(a is 1 or b is 1)'", 0
s_long_cond   db "condition has more than 8000 comparisons", 0
s_nest_blocks db "blocks are nested more than 100 levels deep", 0
s_exp_loopvar db "expected a variable name after 'for'", 0
s_exp_in      db "expected 'in' after the loop variable", 0
s_exp_range   db "expected 'range' after 'in'", 0
s_exp_lp_r    db "expected '(' after 'range'", 0
s_exp_lp_l    db "expected '(' after 'loops'", 0
s_exp_colon_l db "expected ':' after the loop header", 0
s_exp_blk_for db "expected an indented block after 'for'", 0
s_exp_blk_lps db "expected an indented block after 'loops'", 0
s_wrap        db "values next to text must be wrapped in '{ }'", 0
s_exp_value   db "expected value", 0
s_exp_number  db "expected number after '-'", 0
s_brk_out     db "'break' outside a loop", 0
s_cont_out    db "'continue' outside a loop", 0
s_exp_bname   db "expected a loop name after 'break.'", 0
s_no_group    db "no staged loop named '", 0
s_no_group2   db "' around this 'break'", 0
w_takedata    db "takedata", 0
w_len         db "len", 0
w_size        db "size", 0
w_all         db "all", 0
s_exp_rbrack  db "expected ']'", 0
s_need_size   db "expected the array size, like '[5]'", 0
s_size_num    db "array size must be a whole number", 0
s_exp_eq_elem db "expected '=' after ']'", 0
s_all_one     db "'.all' needs exactly one value", 0
s_all_scalar  db "'.all' can only be used when declaring an array", 0
s_exp_fname   db "expected a function name after 'def'", 0
s_kw_fname    db "' is a keyword and cannot be used as a function name", 0
s_exp_lp_f    db "expected '(' after the function name", 0
s_exp_param   db "expected a parameter name", 0
s_exp_cm_p    db "expected ',' or ')' after the parameter", 0
s_exp_arr_p   db "expected ']', an array parameter takes its size from the caller, like nilai.int[]", 0
s_exp_cm_a    db "expected ',' or ')' after the value", 0
s_exp_colon_f db "expected ':' after the function header", 0
s_exp_blk_fn  db "expected an indented block after 'def'", 0
s_def_in      db "a function can only be made at the top level, not inside a block", 0
s_ret_out     db "'return' outside a function", 0
s_arr_input   db "a whole array cannot be read with input, read one element like 'a[1] = input'", 0

BSS
pr_depth resd 1
ps_depth resq 1
ps_lastif resq 1
ps_gn     resq 1
ps_gstack resq 2 * (MAX_BLOCKS + 1)
ps_gstmt  resq MAX_BLOCKS + 1
ps_pflag  resb (MAX_BLOCKS + 8) & ~7
ps_vn     resq 1
ps_vstack resq 2 * (MAX_ELIF + 1)
pr_bmsg  resq 1
ps_stack resq MAX_BLOCKS + 1
pg_nops  resq 1
pg_ncmp  resq 1
pg_ops   resd MAX_OR
pg_conn  resd MAX_OR
pg_oracc resd 1
pg_and   resd 1
pg_op    resd 1
pg_tok   resd 1
pg_rhs   resd 1
pg_rtok  resd 1         ; token awal sisi kanan, sama banyak panggilan sebelumnya
pg_rcall resd 1
pg_not   resd 1         ; 1 = ada not, 2 = hasilnya kebalik
pg_lone  resq 1         ; sampai token ini udah pasti ga ada perbandingan
pf_tok   resd 1         ; range(a, b, c): token variabelnya, node masing-masing
pf_a     resd 1
pf_b     resd 1
pf_s     resd 1
pg_par   resd 1         ; lagi di dalam berapa kurung kondisi
ps_while resd 1         ; 1 = lagi baca kondisi while
ps_ncall resd 1         ; banyak panggilan sebelum index elemennya
ps_ret   resq 1         ; lompatan dari return yang langsung di badan fungsi

CODE

%macro CUR 0
    mov rax, r13
    shl rax, 4
    movzx eax, word [r12 + rax]
%endmacro

%macro SYNERR 1
    lea rcx, [%1]
    mov edx, r13d
    jmp syn_error
%endmacro

; ZF nyala kalo token ecx itu kata kunci
tok_kw:
    mov eax, ecx
    shl rax, 4
    add rax, [g_tokens]
    movzx edx, word [rax + T_KIND]
    cmp edx, TK_IDENT
    je .bukan
    cmp edx, TK_STR
    je .bukan
    mov edx, [rax + T_LEN]
    test edx, edx
    jz .bukan
    mov edx, [rax + T_OFF]
    add rdx, [g_src]
    movzx eax, byte [rdx]
    or eax, 0x20
    sub eax, 'a'
    cmp eax, 25
    ja .bukan
    cmp eax, eax
    ret
.bukan:
    or eax, 1
    ret

; kata kunci dipake jadi nama fungsi, tokennya di ecx
kw_fn_error:
    lea rsi, [s_kw_fname]
    jmp kw_error
; kata kunci dipake jadi nama variabel, tokennya di ecx
kw_name_error:
    lea rsi, [s_kw_name]
kw_error:
    mov ebx, ecx
    call msg_reset
    lea rcx, [s_q_close]
    call msg_addz
    mov ecx, ebx
    call msg_tok
    mov rcx, rsi
    call msg_addz
    lea rcx, [s_syntax]
    mov edx, ebx
    call diag_error_tok

syn_error:
    mov ebx, edx
    mov rsi, rcx
    call msg_reset
    mov rcx, rsi
    call msg_addz
    lea rcx, [s_syntax]
    mov edx, ebx
    call diag_error_tok

FUNC parse
    mov rcx, [g_ntok]
    inc rcx
    shl rcx, 5
    call mem_alloc
    mov [g_stmts], rax
    mov r14, rax
    mov rcx, [g_ntok]
    add rcx, 2
    shl rcx, 5
    cmp dword [g_uint], 0
    je .parts
    lea rcx, [rcx + rcx * 2]        ; node penggantinya, front/uint.asm
.parts:
    call mem_alloc
    mov [g_parts], rax
    mov rcx, [g_ntok]
    inc rcx
    shl rcx, 2
    call mem_alloc
    mov [g_roots], rax
    mov qword [g_nroots], 0
    mov qword [ps_depth], 0
    mov qword [ps_lastif], -1
    mov qword [ps_vn], 0
    mov qword [ps_gn], 0
    mov qword [ps_ret], 0
    mov dword [ps_while], 0
    mov qword [pg_lone], 0
    mov r12, [g_tokens]
    xor r13d, r13d
    ; node 0: true, sisi kanan semua kondisi yang ga ditulis perbandingannya
    xor r15d, r15d
    mov ecx, VK_BOOL
    xor edx, edx
    call new_node
    mov dword [r10 + V_DATA], 1

.stmt:
    CUR
    cmp eax, TK_NL
    jne .not_nl
    inc r13
    jmp .stmt
.not_nl:
    cmp eax, TK_EOF
    je .done
    cmp eax, TK_DEDENT
    je .dedent
    cmp eax, TK_INDENT
    je .unexpected_indent
    cmp eax, TK_IDENT
    jne .cek_kw
.lanjut:
    cmp eax, TK_ELSE
    je .else_stmt
    cmp eax, TK_ELIF
    je .elif_stmt
    push rax
    mov rcx, [ps_depth]
    call close_virtual
    pop rax
    cmp eax, TK_RPAREN
    je .rparen_stmt
    mov rcx, [ps_gn]
    test rcx, rcx
    jz .no_group
    shl rcx, 4
    lea rdx, [ps_gstack]
    mov rcx, [rdx + rcx - 8]
    cmp rcx, [ps_depth]
    je .group_level
.no_group:
    mov qword [ps_lastif], -1
    cmp eax, TK_IF
    je .if_stmt
    cmp eax, TK_FOR
    je .for_stmt
    cmp eax, TK_LOOPS
    je .loops_stmt
    cmp eax, TK_WHILE
    je .while_stmt
    cmp eax, TK_IDENT
    je .var_stmt
    cmp eax, TK_PRINT
    je .print_stmt
    cmp eax, TK_SHOW
    je .show_stmt
    cmp eax, TK_BREAK
    je .break_stmt
    cmp eax, TK_CONTINUE
    je .continue_stmt
    cmp eax, TK_DECLARE
    je .declare_stmt
    cmp eax, TK_RETURN
    je .return_stmt
    cmp eax, TK_DEF
    je .def_stmt
    SYNERR s_exp_stmt

    ; "int = 3", "int[1] = 3" atau "int.int = 3": pasti maksudnya nama variabel
.cek_kw:
    mov ecx, r13d
    call tok_kw
    jne .bukan_kw
    mov rcx, r13
    shl rcx, 4
    add rcx, r12
    movzx eax, word [rcx + T_SIZE]
    cmp eax, TK_EQ
    je .kw_name
    cmp eax, TK_LBRACK
    je .kw_name
    cmp eax, TK_ADDEQ
    jae .kw_name
    cmp eax, TK_DOT
    jne .bukan_kw
    movzx eax, word [rcx + 2 * T_SIZE]
    cmp eax, TK_KINT
    jb .bukan_kw
    cmp eax, TK_KFLOAT
    ja .bukan_kw
    cmp word [rcx + T_KIND], TK_DECLARE
    je .bukan_kw
    movzx eax, word [rcx + 3 * T_SIZE]
    cmp eax, TK_EQ
    je .kw_name
    cmp eax, TK_LBRACK
    je .kw_name
.bukan_kw:
    CUR
    jmp .lanjut
.kw_name:
    mov ecx, r13d
    jmp kw_name_error

    ; "declare.nama = str" sama aja kayak "nama.str =", abis itu tinggal "nama = ..."
.declare_stmt:
    inc r13
    CUR
    cmp eax, TK_DOT
    je .declare_dot
.declare_bad:
    SYNERR s_exp_declare
.declare_dot:
    inc r13
    CUR
    cmp eax, TK_IDENT
    je .declare_name
    mov ecx, r13d
    call tok_kw
    je .kw_name
    SYNERR s_exp_dname
.declare_name:
    mov [r14 + S_TOK], r13d
    inc r13
    CUR
    cmp eax, TK_EQ
    jne .declare_bad
    inc r13
    CUR
    cmp eax, TK_IDENT
    je .unknown_type
    lea ecx, [rax - TK_KINT + TY_INT]
    cmp eax, TK_KINT
    jb .declare_bad
    cmp eax, TK_KFLOAT
    ja .declare_bad
    mov word [r14 + S_KIND], SK_DECL
    mov [r14 + S_MODE], cx
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 0
    inc r13
    jmp .end_line

    ; def nama(modal, modal.int, modal.int = 0):
.def_stmt:
    mov rax, [ps_depth]
    or rax, [ps_gn]
    test rax, rax
    jz .def_top
    SYNERR s_def_in
.def_top:
    lea rax, [s_exp_blk_fn]
    mov [pr_bmsg], rax
    call fn_new
    mov rsi, rax                    ; fungsinya
    mov word [r14 + S_KIND], SK_DEF
    mov word [r14 + S_MODE], 0
    mov dword [r14 + S_NPARTS], 0
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_PIECES], 0
    mov rax, [g_nfn]
    dec eax
    mov [r14 + S_VAR], eax
    mov rax, r14
    sub rax, [g_stmts]
    shr rax, 5
    mov [rsi + FN_STMT], eax
    inc r13
    CUR
    cmp eax, TK_IDENT
    je .def_name
    mov ecx, r13d
    call tok_kw
    je .def_kw
    SYNERR s_exp_fname
.def_kw:
    mov ecx, r13d
    jmp kw_fn_error
.def_name:
    mov [r14 + S_TOK], r13d
    mov [rsi + FN_TOK], r13d
    inc r13
    CUR
    cmp eax, TK_DOT
    jne .def_paren
    inc r13
    call .type_word
    mov [rsi + FN_TYPE], ecx
    CUR
.def_paren:
    cmp eax, TK_LPAREN
    je .def_params
    SYNERR s_exp_lp_f
.def_params:
    inc r13
    CUR
    cmp eax, TK_RPAREN
    je .def_close
.par:
    CUR
    cmp eax, TK_IDENT
    je .par_name
    mov ecx, r13d
    call tok_kw
    je .kw_name
    SYNERR s_exp_param
.par_name:
    mov rdi, [g_npar]
    inc qword [g_npar]
    inc dword [rsi + FN_NPAR]
    shl rdi, 4
    add rdi, [g_pars]
    mov [rdi + PR_TOK], r13d
    mov dword [rdi + PR_TYPE], 0
    mov dword [rdi + PR_DEF], NO_EXPR
    inc r13
    CUR
    cmp eax, TK_DOT
    jne .par_untyped
    inc r13
    call .type_word
    mov [rdi + PR_TYPE], ecx
    CUR
    cmp eax, TK_LBRACK
    jne .par_untyped
    inc r13
    or dword [rdi + PR_TYPE], PT_ARR
    CUR
    cmp eax, TK_RBRACK
    je .par_arr
    SYNERR s_exp_arr_p
.par_arr:
    inc r13
    CUR
    jmp .par_end
.par_untyped:
    cmp eax, TK_EQ
    jne .par_end
    inc r13
    push rdi
    push rdi
    call parse_value
    pop rdi
    pop rdi
    mov [rdi + PR_DEF], eax
    CUR
.par_end:
    cmp eax, TK_RPAREN
    je .def_close
    cmp eax, TK_COMMA
    je .par_comma
    SYNERR s_exp_cm_p
.par_comma:
    inc r13
    jmp .par
.def_close:
    inc r13
    CUR
    cmp eax, TK_COLON
    je .if_colon
    SYNERR s_exp_colon_f

; kata jenis di r13 -> ecx = TY_*
.type_word:
    CUR
    lea ecx, [rax - TK_KINT + TY_INT]
    cmp eax, TK_KINT
    jb .type_bad
    cmp eax, TK_KFLOAT
    ja .type_bad
    inc r13
    ret
.type_bad:
    cmp eax, TK_IDENT
    je .unknown_type
    SYNERR s_exp_type

    ; "return nilai" jadi dua: isi variabel hasilnya, terus lompat ke ujung fungsinya
.return_stmt:
    mov ebx, r13d
    cmp qword [ps_depth], 0
    je .return_out
    mov rsi, [ps_stack]
    STMT rdi, esi
    cmp word [rdi + S_KIND], SK_DEF
    je .return_ok
.return_out:
    SYNERR s_ret_out
.return_ok:
    FNP rdi, [rdi + S_VAR]
    inc dword [rdi + FN_RETS]
    inc r13
    CUR
    cmp eax, TK_NL
    je .return_bare
    cmp eax, TK_EOF
    je .return_bare
    or dword [rdi + FN_FLAG], FF_VAL
    mov word [r14 + S_KIND], SK_RET
    mov word [r14 + S_MODE], 0
    mov [r14 + S_TOK], ebx
    mov [r14 + S_VAR], esi
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 1
    call parse_value
    call push_root
    add r14, S_SIZE
    jmp .return_jump
.return_bare:
    or dword [rdi + FN_FLAG], FF_BARE
.return_jump:
    mov word [r14 + S_KIND], SK_BREAK
    mov word [r14 + S_MODE], 1
    mov [r14 + S_TOK], ebx
    mov [r14 + S_VAR], esi
    mov dword [r14 + S_NPARTS], 0
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_PIECES], 0
    mov ecx, 1
    cmp [ps_depth], rcx
    jne .bg_flag
    mov [ps_ret], r14
    jmp .end_line

.continue_stmt:
    mov word [r14 + S_KIND], SK_CONTINUE
    lea rsi, [s_cont_out]
    jmp .jump_stmt
.break_stmt:
    mov word [r14 + S_KIND], SK_BREAK
    lea rsi, [s_brk_out]
.jump_stmt:
    mov [r14 + S_TOK], r13d
    mov word [r14 + S_MODE], 0
    mov dword [r14 + S_NPARTS], 0
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_PIECES], 0
    inc r13
    cmp word [r14 + S_KIND], SK_BREAK
    jne .jump_inner
    CUR
    cmp eax, TK_DOT
    je .break_group
.jump_inner:
    mov rcx, [ps_depth]
.jump_find:
    test rcx, rcx
    jz .jump_none
    dec rcx
    lea rdx, [ps_stack]
    mov rax, [rdx + rcx * 8]
    mov rdx, rax
    shl rdx, 5
    add rdx, [g_stmts]
    cmp word [rdx + S_KIND], SK_FOR
    je .jump_found
    cmp word [rdx + S_KIND], SK_LOOPS
    jne .jump_find
.jump_found:
    mov [r14 + S_VAR], eax
    or word [rdx + S_MODE], 1
    jmp .end_line
.jump_none:
    mov rcx, rsi
    mov edx, [r14 + S_TOK]
    jmp syn_error
.break_group:
    inc r13
    CUR
    cmp eax, TK_IDENT
    je .bg_name
    SYNERR s_exp_bname
.bg_name:
    mov rsi, [ps_gn]
.bg_find:
    test rsi, rsi
    jz .bg_none
    dec rsi
    mov rax, rsi
    shl rax, 4
    lea rcx, [ps_gstack]
    mov rcx, [rcx + rax]
    mov edx, r13d
    call tok_same
    jne .bg_find
    mov word [r14 + S_MODE], 1
    lea rcx, [ps_gstmt]
    mov rax, [rcx + rsi * 8]
    mov [r14 + S_VAR], eax
    shl rax, 5
    add rax, [g_stmts]
    or word [rax + S_MODE], 2
    shl rsi, 4
    lea rcx, [ps_gstack]
    mov rcx, [rcx + rsi + 8]
.bg_flag:
    cmp rcx, [ps_depth]
    jae .bg_done
    lea rdx, [ps_stack]
    mov rax, [rdx + rcx * 8]
    shl rax, 5
    add rax, [g_stmts]
    cmp word [rax + S_KIND], SK_FOR
    je .bg_mark
    cmp word [rax + S_KIND], SK_LOOPS
    jne .bg_next
.bg_mark:
    or word [rax + S_MODE], 1
.bg_next:
    inc rcx
    jmp .bg_flag
.bg_done:
    ; return: tokennya udah kebaca semua
    mov eax, [r14 + S_VAR]
    STMT rax, eax
    cmp word [rax + S_KIND], SK_DEF
    je .end_line
    inc r13
    jmp .end_line
.bg_none:
    mov ebx, r13d
    call msg_reset
    lea rcx, [s_no_group]
    call msg_addz
    mov ecx, ebx
    call msg_tok
    lea rcx, [s_no_group2]
    call msg_addz
    lea rcx, [s_syntax]
    mov edx, ebx
    call diag_error_tok

.var_stmt:
    mov [r14 + S_TOK], r13d
    inc r13
    CUR
    cmp eax, TK_DOT
    je .decl
    cmp eax, TK_EQ
    je .assign
    cmp eax, TK_LBRACK
    je .elem_stmt
    cmp eax, TK_LPAREN
    je .call_stmt
    cmp eax, TK_ADDEQ
    jae .op_assign
    cmp eax, TK_SHR
    je .asm_stmt
.var_bad:
    SYNERR s_exp_after_n
    ; asm>>"berkas": yang bener udah diterusin asm.asm jadi asm>>"berkas", nama, modal, ..
.asm_stmt:
    lea ecx, [r13 - 1]
    call xa_is
    jne .var_bad
    inc r13
    CUR
    cmp eax, TK_STR
    je .asm_file
    cmp eax, TK_IDENT
    jne .asm_bad
    mov rax, r13
    shl rax, 4
    mov eax, [r12 + rax + T_OFF]
    cmp eax, [g_usr]
    jae .asm_file
.asm_bad:
    SYNERR s_asm_file
.asm_file:
    mov [r14 + S_MODETOK], r13d
    inc r13
    CUR
    cmp eax, TK_COMMA
    jne .asm_only
    mov rax, r13
    shl rax, 4
    cmp dword [r12 + rax + T_LEN], 0
    je .asm_name
.asm_only:
    mov r13d, [r14 + S_TOK]
    SYNERR s_asm_only
.asm_name:
    inc r13
    mov [r14 + S_VAR], r13d
    mov word [r14 + S_KIND], SK_EXT
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 0
.asm_par:
    inc r13
    CUR
    cmp eax, TK_COMMA
    jne .end_line
    inc r13
    mov ecx, VK_VAR
    mov edx, r13d
    call new_node
    call push_root
    inc dword [r14 + S_NPARTS]
    jmp .asm_par
    ; "nama += nilai" itu "nama = nama + (nilai)"
.op_assign:
    mov word [r14 + S_KIND], SK_ASSIGN
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 1
    mov ecx, VK_VAR
    mov edx, [r14 + S_TOK]
    call new_node
    call .op_right
    call push_root
    jmp .end_line
; r13 = token += -= *= /= %= &= |= ^= <<= >>=, eax = node kirinya -> eax = hasilnya
.op_right:
    push rax
    push r13
    inc r13
    call parse_value
    mov r8d, eax
    pop r11
    mov rax, r11
    shl rax, 4
    movzx r9d, word [r12 + rax]
    add r9d, OP_ADD - TK_ADDEQ
    cmp r9d, OP_MOD
    jbe .op_new
    add r9d, OP_BAND - OP_NEG
.op_new:
    pop rax
    jmp new_op
.call_stmt:
    dec r13
    mov word [r14 + S_KIND], SK_CALL
    mov word [r14 + S_MODE], 0
    mov dword [r14 + S_PIECES], 0
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 1
    call parse_call_top
    call push_root
    jmp .end_line
.decl:
    inc r13
    CUR
    mov ecx, TY_INT
    cmp eax, TK_KINT
    je .have_type
    mov ecx, TY_STR
    cmp eax, TK_KSTR
    je .have_type
    mov ecx, TY_BOOL
    cmp eax, TK_KBOOL
    je .have_type
    mov ecx, TY_FLOAT
    cmp eax, TK_KFLOAT
    je .have_type
    cmp eax, TK_IDENT
    je .unknown_type
    SYNERR s_exp_type
.have_type:
    mov word [r14 + S_KIND], SK_DECL
    mov [r14 + S_MODE], cx
    inc r13
    CUR
    cmp eax, TK_LBRACK
    je .array_decl
    cmp eax, TK_EQ
    je .decl_eq
    SYNERR s_exp_eq_type
.decl_eq:
    inc r13
    jmp .value_opt
.assign:
    mov word [r14 + S_KIND], SK_ASSIGN
    inc r13
.value_opt:
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 0
    CUR
    cmp eax, TK_NL
    je .end_line
    cmp eax, TK_EOF
    je .end_line
    cmp eax, TK_INPUT
    je .input_value
    call parse_value
    call push_root
    mov dword [r14 + S_NPARTS], 1
    CUR
    cmp eax, TK_DOT
    jne .end_line
    lea ecx, [r13d + 1]
    lea rdx, [w_all]
    mov r8d, 3
    call tok_word
    jne .end_line
    SYNERR s_all_scalar

.input_value:
    mov ebx, [r14 + S_TOK]
    cmp word [r14 + S_KIND], SK_DECL
    jne .input_fill
    add r14, S_SIZE
.input_fill:
    mov dword [r14 + S_MODETOK], NO_TOKEN
.input_elem:
    mov word [r14 + S_KIND], SK_INPUT
    mov word [r14 + S_MODE], 1
    mov [r14 + S_TOK], ebx
    mov dword [r14 + S_VAR], 0
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 0
    inc r13
    CUR
    cmp eax, TK_SHR
    je .out_body
    jmp .end_line

.array_decl:
    mov word [r14 + S_KIND], SK_ADECL
    mov dword [r14 + S_PIECES], 0
    mov dword [r14 + S_NPIECES], 0
    inc r13
    CUR
    cmp eax, TK_INT
    je .ad_size
    cmp eax, TK_RBRACK
    jne .ad_bad_size
    SYNERR s_need_size
.ad_bad_size:
    SYNERR s_size_num
.ad_size:
    mov [r14 + S_MODETOK], r13d
    inc r13
    CUR
    cmp eax, TK_RBRACK
    je .ad_rbrack
    SYNERR s_exp_rbrack
.ad_rbrack:
    inc r13
    CUR
    cmp eax, TK_EQ
    je .ad_eq
    SYNERR s_exp_eq_type
.ad_eq:
    inc r13
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 0
    CUR
    cmp eax, TK_NL
    je .end_line
    cmp eax, TK_EOF
    je .end_line
    cmp eax, TK_INPUT
    jne .ad_value
    SYNERR s_arr_input
.ad_value:
    call parse_value
    call push_root
    inc dword [r14 + S_NPARTS]
    CUR
    cmp eax, TK_DOT
    jne .ad_comma
    lea ecx, [r13d + 1]
    lea rdx, [w_all]
    mov r8d, 3
    call tok_word
    jne .end_line
    cmp dword [r14 + S_NPARTS], 1
    je .ad_all
    SYNERR s_all_one
.ad_all:
    mov dword [r14 + S_PIECES], 1
    add r13, 2
    CUR
    cmp eax, TK_COMMA
    jne .end_line
    SYNERR s_all_one
.ad_comma:
    cmp eax, TK_COMMA
    jne .end_line
    inc r13
    jmp .ad_value

.elem_stmt:
    mov word [r14 + S_KIND], SK_ASET
    mov word [r14 + S_MODE], 0
    mov dword [r14 + S_PIECES], 0
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 1
    inc r13
    mov eax, [g_ncall]
    mov [ps_ncall], eax
    call parse_value
    call push_root
    CUR
    cmp eax, TK_RBRACK
    je .es_rbrack
    SYNERR s_exp_rbrack
.es_rbrack:
    inc r13
    CUR
    cmp eax, TK_EQ
    je .es_eq
    cmp eax, TK_ADDEQ
    jae .es_op
    SYNERR s_exp_eq_elem
    ; "a[i] += nilai": node indexnya dipake berdua
.es_op:
    mov rax, [g_nroots]
    mov rdx, [g_roots]
    mov ebx, [rdx + rax * 4 - 4]
    mov eax, [g_ncall]
    cmp eax, [ps_ncall]
    je .es_op_go
    ; indexnya manggil fungsi: dititipin dulu, biar manggilnya tetep sekali
    mov word [r14 + S_KIND], SK_KEEP
    mov rsi, r14
    sub rsi, [g_stmts]
    shr rsi, 5
    mov edx, [r14 + S_TOK]
    add r14, S_SIZE
    mov word [r14 + S_KIND], SK_ASET
    mov word [r14 + S_MODE], 0
    mov [r14 + S_TOK], edx
    mov dword [r14 + S_PIECES], 0
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov ecx, VK_TAKE
    call new_node
    mov [r10 + V_DATA], esi
    mov ebx, eax
    call push_root
.es_op_go:
    mov ecx, VK_ELEM
    mov edx, [r14 + S_TOK]
    call new_node
    mov [r10 + V_DATA + 4], ebx
    call .op_right
    call push_root
    mov dword [r14 + S_NPARTS], 2
    jmp .end_line
.es_eq:
    inc r13
    CUR
    cmp eax, TK_NL
    je .end_line
    cmp eax, TK_EOF
    je .end_line
    cmp eax, TK_INPUT
    je .es_input
    call parse_value
    call push_root
    mov dword [r14 + S_NPARTS], 2
    jmp .end_line
.es_input:
    dec qword [g_nroots]
    mov rax, [g_nroots]
    mov rdx, [g_roots]
    mov eax, [rdx + rax * 4]
    mov [r14 + S_MODETOK], eax
    mov ebx, [r14 + S_TOK]
    jmp .input_elem

.print_stmt:
    mov word [r14 + S_KIND], SK_OUT
    mov word [r14 + S_MODE], 0
    mov [r14 + S_TOK], r13d
    mov dword [r14 + S_MODETOK], NO_TOKEN
    inc r13
    CUR
    cmp eax, TK_DOT
    jne .print_shr
    inc r13
    CUR
    cmp eax, TK_IDENT
    je .print_mode
    SYNERR s_exp_mode
.print_mode:
    mov [r14 + S_MODETOK], r13d
    inc r13
    CUR
.print_shr:
    cmp eax, TK_SHR
    je .out_body
    SYNERR s_exp_shr_p

.show_stmt:
    mov word [r14 + S_KIND], SK_OUT
    mov word [r14 + S_MODE], 1
    mov [r14 + S_TOK], r13d
    mov dword [r14 + S_MODETOK], NO_TOKEN
    inc r13
    CUR
    cmp eax, TK_SHR
    je .out_body
    SYNERR s_exp_shr_s

.out_body:
    inc r13
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov rbx, [g_nroots]
    CUR
    cmp eax, TK_NL
    je .out_empty
    cmp eax, TK_EOF
    jne .out_part
.out_empty:
    SYNERR s_exp_out
.out_part:
    CUR
    cmp eax, TK_NL
    je .out_done
    cmp eax, TK_EOF
    je .out_done
    cmp eax, TK_STR
    jne .out_not_str
    call parse_string
    call push_root
    jmp .out_part
.out_not_str:
    cmp eax, TK_LBRACE
    jne .out_bare
    inc r13
    call parse_value
    mov edi, eax
    CUR
    cmp eax, TK_RBRACE
    je .out_rbrace_ok
    SYNERR s_exp_rbrace
.out_rbrace_ok:
    inc r13
    mov eax, edi
    call push_root
    jmp .out_part
.out_bare:
    cmp eax, TK_INT
    je .bare
    cmp eax, TK_MINUS
    je .bare
    cmp eax, TK_TRUE
    je .bare
    cmp eax, TK_FALSE
    je .bare
    cmp eax, TK_NULL
    je .bare
    cmp eax, TK_IDENT
    je .bare
    cmp eax, TK_LPAREN
    je .bare
    cmp eax, TK_FNUM
    je .bare
    cmp eax, TK_KINT
    je .bare
    cmp eax, TK_KFLOAT
    je .bare
    cmp eax, TK_KSTR
    je .bare
    cmp eax, TK_TILDE
    je .bare
    SYNERR s_exp_eol
.bare:
    mov rax, [g_nroots]
    cmp rax, rbx
    je .bare_first
    SYNERR s_wrap
.bare_first:
    mov rsi, r13
    call parse_value
    call push_root
    CUR
    cmp eax, TK_NL
    je .out_done
    cmp eax, TK_EOF
    je .out_done
    mov r13, rsi
    SYNERR s_wrap
.out_done:
    mov rax, [g_nroots]
    sub rax, rbx
    mov [r14 + S_NPARTS], eax

.end_line:
    CUR
    cmp eax, TK_NL
    je .line_ok
    cmp eax, TK_EOF
    je .line_ok
    SYNERR s_exp_eol
.line_ok:
    add r14, S_SIZE
    jmp .stmt

.dedent:
    mov rcx, [ps_depth]
    call close_virtual
    mov rcx, [ps_gn]
    test rcx, rcx
    jz .dedent_nogroup
    shl rcx, 4
    lea rdx, [ps_gstack]
    mov rcx, [rdx + rcx - 8]
    cmp rcx, [ps_depth]
    je .done
.dedent_nogroup:
    mov rax, [ps_depth]
    lea rcx, [ps_pflag]
    cmp byte [rcx + rax - 1], 0
    je .dedent_plain
    SYNERR s_open_block
.dedent_plain:
    dec qword [ps_depth]
    mov rax, [ps_depth]
    lea rcx, [ps_stack]
    mov rax, [rcx + rax * 8]
    mov qword [ps_lastif], -1
    mov rdx, rax
    shl rdx, 5
    add rdx, [g_stmts]
    cmp word [rdx + S_KIND], SK_IF
    jne .dedent_kind
    mov [ps_lastif], rax
.dedent_kind:
    cmp word [rdx + S_KIND], SK_DEF
    jne .dedent_end
    ; return di baris terakhir ga perlu lompat ke mana-mana
    FNP rcx, [rdx + S_VAR]
    mov r8d, r13d
    sub r8d, [rcx + FN_TOK]
    mov [rcx + FN_COST], r8d
    lea r8, [r14 - S_SIZE]
    cmp r8, [ps_ret]
    jne .def_jumps
    mov r14, r8
    ZERO8 r14                       ; tempatnya dipake statement berikutnya
    ZERO8 r14 + 8
    ZERO8 r14 + 16
    ZERO8 r14 + 24
    dec dword [rcx + FN_RETS]
    lea r8, [r14 - S_SIZE]
    cmp word [r8 + S_KIND], SK_RET
    jne .def_jumps
    or dword [rcx + FN_FLAG], FF_TAIL
.def_jumps:
    cmp dword [rcx + FN_RETS], 0
    je .dedent_end
    or word [rdx + S_MODE], 2
.dedent_end:
    shl rax, 5
    add rax, [g_stmts]
    mov rcx, r14
    sub rcx, [g_stmts]
    shr rcx, 5
    mov [rax + S_PIECES], ecx
    cmp dword [rax + S_KIND], SK_WHILE
    jne .dedent_r
    mov [rax + S_SIZE + S_PIECES], ecx
.dedent_r:
    inc r13
    jmp .stmt

.unexpected_indent:
    SYNERR s_unexp_ind

.group_start:
    lea ebx, [r13d + 1]
    add r13, 3
.gs_nl:
    CUR
    cmp eax, TK_NL
    jne .gs_start
    inc r13
    jmp .gs_nl
.gs_start:
    mov ecx, r13d
    lea rdx, [w_start]
    mov r8d, 5
    call tok_word
    jne .gs_bad
    lea rax, [r13 + 1]
    shl rax, 4
    cmp word [r12 + rax], TK_DOT
    jne .gs_bad
    lea ecx, [r13d + 2]
    mov edx, ebx
    call tok_same
    jne .gs_bad
    add r13, 3
    CUR
    cmp eax, TK_NL
    je .gs_ok
    SYNERR s_exp_eol
.gs_bad:
    lea rsi, [s_exp_start]
    lea rdi, [s_after_open]
    jmp .name_error
.gs_ok:
    inc r13
    mov rax, [ps_gn]
    cmp rax, MAX_BLOCKS
    jb .gs_room
    SYNERR s_nest_blocks
.gs_room:
    mov word [r14 + S_KIND], SK_GROUP
    mov word [r14 + S_MODE], 0
    mov [r14 + S_TOK], ebx
    mov dword [r14 + S_VAR], 0
    mov dword [r14 + S_NPARTS], 0
    mov rdx, [g_nroots]
    mov [r14 + S_PARTS], edx
    mov dword [r14 + S_PIECES], 0
    mov dword [r14 + S_MODETOK], 0
    mov dword [r14 + S_NPIECES], 0
    lea rcx, [ps_gstmt]
    mov rdx, r14
    sub rdx, [g_stmts]
    shr rdx, 5
    mov [rcx + rax * 8], rdx
    add r14, S_SIZE
    shl rax, 4
    lea rcx, [ps_gstack]
    mov [rcx + rax], rbx
    mov rdx, [ps_depth]
    mov [rcx + rax + 8], rdx
    inc qword [ps_gn]
    jmp .stmt

.group_name:
    mov rax, [ps_gn]
    shl rax, 4
    lea rcx, [ps_gstack]
    mov ebx, [rcx + rax - 16]
    ret

.name_error:
    push rdi
    call msg_reset
    mov rcx, rsi
    call msg_addz
    mov ecx, ebx
    call msg_tok
    pop rcx
    call msg_addz
    mov ecx, ebx
    call msg_tok
    lea rcx, [s_comma_q]
    call msg_addz
    lea rcx, [s_syntax]
    mov edx, r13d
    call diag_error_tok

.group_level:
    call .group_name
    mov ecx, r13d
    lea rdx, [w_stop]
    mov r8d, 4
    call tok_word
    jne .count_block
    lea rax, [r13 + 1]
    shl rax, 4
    cmp word [r12 + rax], TK_DOT
    jne .count_block
    lea ecx, [r13d + 2]
    mov edx, ebx
    call tok_same
    je .stop_ok
    add r13, 2
    jmp .stop_mismatch
.stop_ok:
    add r13, 3
.stop_nl:
    CUR
    cmp eax, TK_NL
    jne .stop_paren
    inc r13
    jmp .stop_nl
.stop_paren:
    cmp eax, TK_RPAREN
    je .stop_close
    call msg_reset
    lea rcx, [s_exp_grp_rp]
    call msg_addz
    mov ecx, ebx
    call msg_tok
    lea rcx, [s_q_close]
    call msg_addz
    lea rcx, [s_syntax]
    mov edx, r13d
    call diag_error_tok
.stop_close:
    inc r13
    dec qword [ps_gn]
    mov rax, [ps_gn]
    lea rcx, [ps_gstmt]
    mov rax, [rcx + rax * 8]
    shl rax, 5
    add rax, [g_stmts]
    mov rcx, r14
    sub rcx, [g_stmts]
    shr rcx, 5
    mov [rax + S_PIECES], ecx
    CUR
    cmp eax, TK_NL
    je .stmt
    cmp eax, TK_EOF
    je .stmt
    SYNERR s_exp_eol
.stop_mismatch:
    call msg_reset
    lea rcx, [s_stop_q]
    call msg_addz
    mov ecx, r13d
    call msg_tok
    lea rcx, [s_stop_match]
    call msg_addz
    mov ecx, ebx
    call msg_tok
    lea rcx, [s_comma_q]
    call msg_addz
    lea rcx, [s_syntax]
    mov edx, r13d
    call diag_error_tok

.count_block:
    CUR
    cmp eax, TK_INT
    je .count_ok
    cmp eax, TK_IDENT
    je .count_ok
    cmp eax, TK_LPAREN
    je .count_ok
    cmp eax, TK_MINUS
    je .count_ok
    call msg_reset
    lea rcx, [s_exp_count]
    call msg_addz
    mov ecx, ebx
    call msg_tok
    lea rcx, [s_q_close]
    call msg_addz
    lea rcx, [s_syntax]
    mov edx, r13d
    call diag_error_tok
.count_ok:
    mov qword [ps_lastif], -1
    mov word [r14 + S_KIND], SK_LOOPS
    mov word [r14 + S_MODE], 0
    mov dword [r14 + S_PIECES], 0
    mov [r14 + S_TOK], r13d
    mov rax, [ps_gn]
    lea rcx, [ps_gstmt]
    mov rax, [rcx + rax * 8 - 8]
    inc eax
    mov [r14 + S_MODETOK], eax
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 1
    call parse_value
    call push_root
    CUR
    cmp eax, TK_LPAREN
    je .count_paren
    SYNERR s_exp_cnt_lp
.count_paren:
    inc r13
    CUR
    cmp eax, TK_NL
    je .count_nl
    SYNERR s_exp_eol
.count_nl:
    inc r13
    mov rax, [ps_depth]
    cmp rax, MAX_BLOCKS
    jb .count_room
    SYNERR s_nest_blocks
.count_room:
    lea rcx, [ps_pflag]
    mov byte [rcx + rax], 1
    lea rcx, [ps_stack]
    mov rdx, r14
    sub rdx, [g_stmts]
    shr rdx, 5
    mov [rcx + rax * 8], rdx
    inc qword [ps_depth]
    add r14, S_SIZE
    jmp .stmt

.rparen_stmt:
    mov rax, [ps_depth]
    test rax, rax
    jz .rparen_bad
    lea rcx, [ps_pflag]
    cmp byte [rcx + rax - 1], 0
    jne .rparen_close
.rparen_bad:
    SYNERR s_unexp_rp
.rparen_close:
    dec rax
    mov [ps_depth], rax
    lea rcx, [ps_stack]
    mov rax, [rcx + rax * 8]
    mov qword [ps_lastif], -1
    shl rax, 5
    add rax, [g_stmts]
    mov rcx, r14
    sub rcx, [g_stmts]
    shr rcx, 5
    mov [rax + S_PIECES], ecx
    inc r13
    CUR
    cmp eax, TK_NL
    je .stmt
    cmp eax, TK_EOF
    je .stmt
    SYNERR s_exp_eol

.elif_stmt:
    mov rax, [ps_lastif]
    cmp rax, -1
    jne .elif_ok
    SYNERR s_elif_no_if
.elif_ok:
    cmp qword [ps_vn], MAX_ELIF
    jb .elif_room
    SYNERR s_many_elif
.elif_room:
    mov qword [ps_lastif], -1
    mov word [r14 + S_KIND], SK_ELSE
    mov [r14 + S_TOK], r13d
    mov [r14 + S_VAR], eax
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 0
    mov dword [r14 + S_PIECES], 0
    mov rax, [ps_vn]
    lea rcx, [ps_vstack]
    shl rax, 4
    mov rdx, r14
    sub rdx, [g_stmts]
    shr rdx, 5
    mov [rcx + rax], rdx
    mov rdx, [ps_depth]
    mov [rcx + rax + 8], rdx
    inc qword [ps_vn]
    add r14, S_SIZE
    jmp .if_stmt

.else_stmt:
    mov rax, [ps_lastif]
    cmp rax, -1
    jne .else_ok
    SYNERR s_else_no_if
.else_ok:
    mov qword [ps_lastif], -1
    lea rcx, [s_exp_blk_els]
    mov [pr_bmsg], rcx
    mov word [r14 + S_KIND], SK_ELSE
    mov [r14 + S_TOK], r13d
    mov [r14 + S_VAR], eax
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 0
    mov dword [r14 + S_PIECES], 0
    inc r13
    CUR
    cmp eax, TK_COLON
    je .if_colon
    SYNERR s_exp_colon_e

.if_stmt:
    lea rax, [s_exp_block]
    mov [pr_bmsg], rax
    mov word [r14 + S_KIND], SK_IF
    mov [r14 + S_TOK], r13d
    inc r13
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 1
    mov dword [r14 + S_PIECES], 0
    call parse_cond
    call push_root
    CUR
    cmp eax, TK_COLON
    je .if_colon
    SYNERR s_exp_colon
.if_colon:
    inc r13
    CUR
    cmp eax, TK_NL
    je .if_nl
    cmp eax, TK_EOF
    je .if_no_block
    SYNERR s_exp_eol
.if_nl:
    inc r13
    CUR
    cmp eax, TK_NL
    je .if_nl
    cmp eax, TK_INDENT
    je .if_block
.if_no_block:
    mov rcx, [pr_bmsg]
    mov edx, r13d
    jmp syn_error
.if_block:
    inc r13
    mov rax, [ps_depth]
    lea rcx, [ps_pflag]
    mov byte [rcx + rax], 0
    lea rcx, [ps_stack]
    mov rdx, r14
    sub rdx, [g_stmts]
    shr rdx, 5
    mov [rcx + rax * 8], rdx
    inc qword [ps_depth]
    mov eax, [r14 + S_KIND]
    add r14, S_SIZE
    cmp eax, SK_WHILE
    je .if_two
    cmp eax, SK_FROM
    jne .stmt
.if_two:
    add r14, S_SIZE                 ; statement kedua buatan sendiri
    jmp .stmt

    ; loop tanpa batas yang isinya satu if. kondisinya salah = keluar, sama kayak yang ditandain wh_mark
.while_stmt:
    lea rax, [s_exp_blk_whl]
    mov [pr_bmsg], rax
    mov dword [r14 + S_KIND], SK_WHILE
    mov dword [r14 + S_MODETOK], 0
    mov dword [r14 + S_PIECES], 0
    mov [r14 + S_TOK], r13d
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 1
    mov ecx, VK_INT
    mov edx, r13d
    call new_node
    call push_root
    mov word [r14 + S_SIZE + S_KIND], SK_IF
    mov word [r14 + S_SIZE + S_MODE], 1
    mov dword [r14 + S_SIZE + S_PIECES], 0
    mov [r14 + S_SIZE + S_TOK], r13d
    mov rax, [g_nroots]
    mov [r14 + S_SIZE + S_PARTS], eax
    mov dword [r14 + S_SIZE + S_NPARTS], 1
    inc r13
    ; "while true:" boleh tanpa perbandingan
    CUR
    cmp eax, TK_TRUE
    jne .while_cond
    lea rax, [r13 + 1]
    shl rax, 4
    cmp word [r12 + rax], TK_COLON
    jne .while_cond
    mov ecx, VK_BOOL
    mov edx, r13d
    call new_node
    mov dword [r10 + V_DATA], 1
    inc r13
    jmp .while_go
.while_cond:
    mov dword [ps_while], 1
    call parse_cond
    mov dword [ps_while], 0
.while_go:
    call push_root
    CUR
    cmp eax, TK_COLON
    je .if_colon
    SYNERR s_exp_colon_w

.for_stmt:
    lea rax, [s_exp_blk_for]
    mov [pr_bmsg], rax
    mov word [r14 + S_KIND], SK_FOR
    mov word [r14 + S_MODE], 0
    mov dword [r14 + S_MODETOK], 0
    mov dword [r14 + S_PIECES], 0
    inc r13
    CUR
    cmp eax, TK_IDENT
    je .for_var
    mov rcx, r13
    shl rcx, 4
    cmp word [r12 + rcx + T_SIZE], TK_IN
    jne .for_no_name
    mov ecx, r13d
    call tok_kw
    je .kw_name
.for_no_name:
    SYNERR s_exp_loopvar
.for_var:
    mov [r14 + S_TOK], r13d
    inc r13
    CUR
    cmp eax, TK_IN
    je .for_in
    SYNERR s_exp_in
.for_in:
    inc r13
    CUR
    cmp eax, TK_RANGE
    je .for_range
    SYNERR s_exp_range
.for_range:
    inc r13
    CUR
    cmp eax, TK_LPAREN
    je .for_first
    SYNERR s_exp_lp_r
.for_first:
    inc r13
    call parse_value
    mov r8d, eax
    CUR
    cmp eax, TK_COMMA
    je .range_from
.for_count:
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 1
    mov eax, r8d
    call push_root
    jmp .loop_counted

    ; range(a, b, c): yang bukan angka dititipin dulu di statement sebelum loopnya, terus
    ; for titipan in range(banyaknya): i = a + (titipan - 1) * c
.range_from:
    inc r13
    mov eax, [r14 + S_TOK]
    mov [pf_tok], eax
    mov eax, r8d
    call .range_keep
    mov [pf_a], eax
    call parse_value
    mov r8d, eax
    CUR
    cmp eax, TK_COMMA
    je .range_b
    ; mulai dari 1: sama aja kayak range(b)
    PART rcx, [pf_a]
    cmp word [rcx + V_KIND], VK_INT
    jne .range_b
    mov eax, [rcx + V_TOK]
    shl rax, 4
    add rax, r12
    cmp dword [rax + T_LEN], 1
    jne .range_b
    mov eax, [rax + T_OFF]
    add rax, [g_src]
    cmp byte [rax], '1'
    je .for_count
.range_b:
    mov eax, r8d
    call .range_keep
    mov [pf_b], eax
    CUR
    cmp eax, TK_COMMA
    jne .range_one
    inc r13
    call parse_value
    call .range_keep
    mov [pf_s], eax
    jmp .range_loop
.range_one:
    call .new_one
    mov [pf_s], eax
.range_loop:
    mov dword [r14 + S_KIND], SK_FROM
    mov dword [r14 + S_MODETOK], 0
    mov dword [r14 + S_PIECES], 0
    call .range_stmt
    mov ecx, [pf_b]
    mov edx, [pf_s]
    mov r8d, OP_PAIR
    call .new_two
    mov ecx, [pf_a]
    mov edx, eax
    mov r8d, OP_RANGE
    call .new_two
    call push_root
    add r14, S_SIZE
    mov dword [r14 + S_KIND], SK_ASSIGN
    call .range_stmt
    lea rcx, [r14 - S_SIZE]
    call .new_take
    mov ebx, eax
    call .new_one
    mov ecx, ebx
    mov edx, eax
    mov r8d, OP_SUB
    call .new_two
    mov ebx, eax
    PART rcx, [pf_s]
    cmp byte [rcx + V_TYPE], 0
    jne .range_add
    mov eax, [pf_s]
    call .new_same
    mov ecx, ebx
    mov edx, eax
    mov r8d, OP_MUL
    call .new_two
    mov ebx, eax
.range_add:
    mov eax, [pf_a]
    call .new_same
    mov ecx, eax
    mov edx, ebx
    mov r8d, OP_ADD
    call .new_two
    call push_root
    sub r14, S_SIZE
    jmp .loop_counted

; nilai eax: angka dipake langsung, selain itu dititipin di statement r14 -> eax
.range_keep:
    PART rcx, eax
    cmp byte [rcx + V_KIND], VK_INT
    je .range_r
    mov dword [r14 + S_KIND], SK_SPAN
    call .range_stmt
    call push_root
    mov rcx, r14
    add r14, S_SIZE
; node: titipan statement rcx
.new_take:
    sub rcx, [g_stmts]
    shr rcx, 5
    push rcx
    mov ecx, VK_TAKE
    mov edx, [pf_tok]
    call new_node
    pop rcx
    mov [r10 + V_DATA], ecx
.range_r:
    ret
.range_stmt:
    mov ecx, [pf_tok]
    mov [r14 + S_TOK], ecx
    mov rcx, [g_nroots]
    mov [r14 + S_PARTS], ecx
    mov dword [r14 + S_NPARTS], 1
    ret
.new_one:
    mov ecx, VK_INT
    mov edx, [pf_tok]
    call new_node
    mov byte [r10 + V_TYPE], TY_INT
    mov dword [r10 + V_DATA], 1
    ret
; node hitungan: ecx (operasi r8d) edx
.new_two:
    push rcx
    push rdx
    mov ecx, VK_EXPR
    mov edx, [pf_tok]
    call new_node
    mov [r10 + V_NEG], r8b
    pop rdx
    mov [r10 + V_DATA + 4], edx
    pop rcx
    mov [r10 + V_DATA], ecx
    ret
; salinan node eax
.new_same:
    PART r8, eax
    mov ecx, [r8 + V_KIND]
    mov edx, [r8 + V_TOK]
    call new_node
    mov ecx, [r8]
    mov [r10], ecx
    mov ecx, [r8 + V_DATA]
    mov [r10 + V_DATA], ecx
    ret

.loops_stmt:
    lea rax, [s_exp_blk_lps]
    mov [pr_bmsg], rax
    mov word [r14 + S_KIND], SK_LOOPS
    mov word [r14 + S_MODE], 0
    mov dword [r14 + S_MODETOK], 0
    mov dword [r14 + S_PIECES], 0
    mov [r14 + S_TOK], r13d
    inc r13
    CUR
    cmp eax, TK_LPAREN
    je .loops_paren
    SYNERR s_exp_lp_l
.loops_paren:
    lea rax, [r13 + 2]
    shl rax, 4
    cmp word [r12 + rax - 16], TK_IDENT
    jne .loop_count
    cmp word [r12 + rax], TK_COMMA
    jne .loop_count
    jmp .group_start

.loop_count:
    inc r13
    mov rax, [g_nroots]
    mov [r14 + S_PARTS], eax
    mov dword [r14 + S_NPARTS], 1
    call parse_value
    call push_root
.loop_counted:
    CUR
    cmp eax, TK_RPAREN
    je .loop_rparen
    SYNERR s_exp_rparen
.loop_rparen:
    inc r13
    CUR
    cmp eax, TK_COLON
    je .if_colon
    SYNERR s_exp_colon_l

.unknown_type:
    mov ebx, r13d
    call msg_reset
    lea rcx, [s_unk_type1]
    call msg_addz
    mov ecx, ebx
    call msg_tok
    lea rcx, [s_unk_type2]
    call msg_addz
    lea rcx, [s_syntax]
    mov edx, ebx
    call diag_error_tok

.done:
    cmp qword [ps_gn], 0
    je .done_groups
    call .group_name
    call msg_reset
    lea rcx, [s_missing_stop]
    call msg_addz
    mov ecx, ebx
    call msg_tok
    lea rcx, [s_q_close]
    call msg_addz
    lea rcx, [s_syntax]
    mov edx, r13d
    call diag_error_tok
.done_groups:
    xor ecx, ecx
    call close_virtual
    mov rax, r14
    sub rax, [g_stmts]
    shr rax, 5
    mov [g_nstmt], rax
    mov [g_nparts], r15
    ENDF

tok_word:
    mov rax, rcx
    shl rax, 4
    add rax, [g_tokens]
    cmp word [rax + T_KIND], TK_IDENT
    jne .r
    cmp [rax + T_LEN], r8d
    jne .r
    mov r9d, [rax + T_OFF]
    add r9, [g_src]
    xor r10d, r10d
.l:
    cmp r10d, r8d
    jae .eq
    mov al, [r9 + r10]
    cmp al, [rdx + r10]
    jne .r
    inc r10d
    jmp .l
.eq:
    cmp eax, eax
.r:
    ret

tok_same:
    mov rax, rcx
    shl rax, 4
    add rax, [g_tokens]
    mov r8, rdx
    shl r8, 4
    add r8, [g_tokens]
    cmp word [rax + T_KIND], TK_IDENT
    jne .r
    mov r9d, [rax + T_LEN]
    cmp r9d, [r8 + T_LEN]
    jne .r
    mov r10d, [rax + T_OFF]
    add r10, [g_src]
    mov r11d, [r8 + T_OFF]
    add r11, [g_src]
    xor ecx, ecx
.l:
    cmp ecx, r9d
    jae .eq
    mov al, [r10 + rcx]
    cmp al, [r11 + rcx]
    jne .r
    inc ecx
    jmp .l
.eq:
    cmp eax, eax
.r:
    ret

close_virtual:
    mov rax, [ps_vn]
    test rax, rax
    jz .r
    dec rax
    shl rax, 4
    lea rdx, [ps_vstack]
    cmp [rdx + rax + 8], rcx
    jb .r
    mov rax, [rdx + rax]
    shl rax, 5
    add rax, [g_stmts]
    mov rdx, r14
    sub rdx, [g_stmts]
    shr rdx, 5
    mov [rax + S_PIECES], edx
    dec qword [ps_vn]
    jmp close_virtual
.r:
    ret

parse_value:
    mov dword [pr_depth], 0
    push r15
    push r13
    call parse_expr
.check:
    pop rdx
    pop rcx
    mov r8, r15
    sub r8, rcx
    cmp r8, MAX_NODES
    ja .too_long
    ret
.too_long:
    mov r13, rdx
    SYNERR s_too_long

parse_call_top:
    mov dword [pr_depth], 0
    push r15
    push r13
    call parse_call
    jmp parse_value.check

push_root:
    mov rcx, [g_nroots]
    mov rdx, [g_roots]
    mov [rdx + rcx * 4], eax
    inc qword [g_nroots]
    ret

new_node:
    mov r10, r15
    shl r10, 4
    add r10, [g_parts]
    mov qword [r10], 0
    mov qword [r10 + 8], 0
    mov [r10 + V_KIND], cl
    mov [r10 + V_TOK], edx
    mov eax, r15d
    inc r15
    ret

new_op:
    push rax
    mov ecx, VK_EXPR
    mov edx, r11d
    call new_node
    pop rdx
    mov [r10 + V_NEG], r9b
    mov [r10 + V_DATA], edx
    mov [r10 + V_DATA + 4], r8d
    ret

; dari yang paling lemah: | ^ & terus << >>, baru + sama -
parse_expr:
    mov ecx, 1
parse_bits:
    push rcx
    push rcx
    call parse_sum
.loop:
    mov r8d, eax
    CUR
    mov r9d, OP_BOR
    mov edx, 1
    cmp eax, TK_PIPE
    je .op
    mov r9d, OP_BXOR
    mov edx, 2
    cmp eax, TK_CARET
    je .op
    mov r9d, OP_BAND
    mov edx, 3
    cmp eax, TK_AMP
    je .op
    mov r9d, OP_BSHL
    mov edx, 4
    cmp eax, TK_SHL
    je .op
    mov r9d, OP_BSHR
    cmp eax, TK_SHR
    je .op
.done:
    mov eax, r8d
    pop rcx
    pop rcx
    ret
.op:
    mov ecx, [rsp]
    cmp edx, ecx
    jb .done
    push r8
    push r9
    push r13
    push r13
    inc r13
    lea ecx, [edx + 1]
    call parse_bits
    mov r8d, eax
    pop r11
    pop r11
    pop r9
    pop rax
    call new_op
    jmp .loop

parse_sum:
    call parse_term
.loop:
    mov r8d, eax
    CUR
    mov r9d, OP_ADD
    cmp eax, TK_PLUS
    je .op
    mov r9d, OP_SUB
    cmp eax, TK_MINUS
    je .op
    mov eax, r8d
    ret
.op:
    push r8
    push r9
    push r13
    inc r13
    call parse_term
    mov r8d, eax
    pop r11
    pop r9
    pop rax
    call new_op
    jmp .loop

parse_term:
    call parse_factor
.loop:
    mov r8d, eax
    CUR
    mov r9d, OP_MUL
    cmp eax, TK_STAR
    je .op
    mov r9d, OP_DIV
    cmp eax, TK_SLASH
    je .op
    mov r9d, OP_MOD
    cmp eax, TK_PERCENT
    je .op
    mov eax, r8d
    ret
.op:
    push r8
    push r9
    push r13
    inc r13
    call parse_factor
    mov r8d, eax
    pop r11
    pop r9
    pop rax
    call new_op
    jmp .loop

parse_factor:
    inc dword [pr_depth]
    cmp dword [pr_depth], MAX_DEPTH
    ja .too_deep
    CUR
    cmp eax, TK_MINUS
    je .minus
    cmp eax, TK_LPAREN
    je .paren
    cmp eax, TK_TILDE
    je .flip
    call parse_primary
    dec dword [pr_depth]
    ret
    ; ~x = x ^ -1
.flip:
    push r13
    push r13
    inc r13
    call parse_factor
    pop r11
    pop r11
    mov r9d, OP_BXOR
    call parse_primary.wrap
    PART r8, [r10 + V_DATA + 4]
    mov dword [r8 + V_DATA], -1
    dec dword [pr_depth]
    ret
.minus:
    mov rax, r13
    inc rax
    shl rax, 4
    add rax, r12
    movzx eax, word [rax]
    mov ecx, VK_INT
    cmp eax, TK_INT
    je .min_lit
    mov ecx, VK_FLT
    cmp eax, TK_FNUM
    jne .negate
.min_lit:
    inc r13
    mov edx, r13d
    call new_node
    mov byte [r10 + V_NEG], 1
    inc r13
    dec dword [pr_depth]
    ret
.negate:
    push r13
    inc r13
    call parse_factor
    pop r11
    mov r9d, OP_NEG
    mov r8d, NO_EXPR
    call new_op
    dec dword [pr_depth]
    ret
.paren:
    inc r13
    call parse_expr
    mov r8d, eax
    CUR
    cmp eax, TK_RPAREN
    je .paren_ok
    SYNERR s_exp_rparen
.paren_ok:
    inc r13
    mov eax, r8d
    dec dword [pr_depth]
    ret
.too_deep:
    SYNERR s_too_deep

parse_primary:
    CUR
    mov ecx, VK_INT
    cmp eax, TK_INT
    je .leaf
    mov ecx, VK_STR
    cmp eax, TK_STR
    je .leaf
    mov ecx, VK_NULL
    cmp eax, TK_NULL
    je .leaf
    mov ecx, VK_VAR
    cmp eax, TK_IDENT
    je .ident
    cmp eax, TK_TRUE
    je .true
    cmp eax, TK_FALSE
    je .false
    mov ecx, VK_FLT
    cmp eax, TK_FNUM
    je .leaf
    mov r9d, OP_TOINT
    cmp eax, TK_KINT
    je .conv
    mov r9d, OP_TOFLT
    cmp eax, TK_KFLOAT
    je .conv
    mov r9d, OP_TOSTR
    cmp eax, TK_KSTR
    je .conv
.no_value:
    SYNERR s_exp_value
    ; int(nilai), float(nilai), str(nilai)
.conv:
    lea rax, [r13 + 1]
    shl rax, 4
    cmp word [r12 + rax], TK_LPAREN
    jne .no_value
    push r9
    push r13
    add r13, 2
    call parse_expr
    pop r11
    pop r9
    mov r8d, eax
    CUR
    cmp eax, TK_RPAREN
    je .conv_ok
    SYNERR s_exp_rparen
.conv_ok:
    inc r13
    mov eax, r8d
    call .wrap
    jmp .maybe_len
; node eax dibungkus operasi r9d, token r11d
.wrap:
    push rax
    push r9
    mov ecx, VK_INT
    mov edx, r11d
    call new_node
    mov byte [r10 + V_TYPE], TY_INT
    mov r8d, eax
    pop r9
    pop rax
    jmp new_op
.true:
    mov ecx, VK_BOOL
    mov edx, r13d
    call new_node
    mov dword [r10 + V_DATA], 1
    inc r13
    ret
.false:
    mov ecx, VK_BOOL
.leaf:
    mov edx, r13d
    call new_node
    inc r13
    ret
.ident:
    lea rax, [r13 + 1]
    shl rax, 4
    cmp word [r12 + rax], TK_LPAREN
    je .maybe_call
    cmp word [r12 + rax], TK_LBRACK
    je .elem
    cmp word [r12 + rax], TK_DOT
    jne .leaf
    cmp word [r12 + rax + 16], TK_IDENT
    jne .leaf
    lea ecx, [r13d + 2]
    lea rdx, [w_takedata]
    mov r8d, 8
    call tok_word
    mov ecx, VK_VAR
    jne .try_len
    push rsi
    mov rsi, [ps_gn]
.take_find:
    mov eax, -1
    test rsi, rsi
    jz .take_set
    dec rsi
    mov rax, rsi
    shl rax, 4
    lea rcx, [ps_gstack]
    mov rcx, [rcx + rax]
    mov edx, r13d
    call tok_same
    jne .take_find
    lea rcx, [ps_gstmt]
    mov rax, [rcx + rsi * 8]
.take_set:
    pop rsi
    mov r9d, eax
    mov ecx, VK_TAKE
    mov edx, r13d
    call new_node
    mov [r10 + V_DATA], r9d
    cmp r9d, -1
    je .take_done
    mov r8d, r9d
    shl r8, 5
    add r8, [g_stmts]
    or word [r8 + S_MODE], 1
.take_done:
    add r13, 3
    ret
.try_len:
    lea ecx, [r13d + 2]
    call .is_len
    mov ecx, VK_VAR
    jne .leaf
    mov edx, r13d
    call new_node
    inc r13
; node eax diikutin .len, .size, atau [huruf ke berapa]?
.maybe_len:
    mov r11d, eax
    CUR
    cmp eax, TK_LBRACK
    je .char
    cmp eax, TK_DOT
    jne .no_len
    push r11
    push r11
    lea ecx, [r13d + 1]
    call .is_len
    pop r11
    pop r11
    jne .no_len
    add r13, 2
    mov eax, r11d
    PART r10, eax
    mov r11d, [r10 + V_TOK]
    push r9
    push r9
    xor r9d, r9d
    call .wrap
    pop r9
    pop r9
    mov byte [r10 + V_KIND], VK_LEN
    mov [r10 + V_BAD], r9b          ; 1 = .size, sampai dibaca sema
    ret
; token ecx itu len (r9d = 0) atau size (r9d = 1)? z kalo iya
.is_len:
    push rcx
    push rcx
    lea rdx, [w_len]
    mov r8d, 3
    call tok_word
    pop rcx
    pop rcx
    mov r9d, 0
    je .il_r
    lea rdx, [w_size]
    mov r8d, 4
    call tok_word
    mov r9d, 1
.il_r:
    ret
.no_len:
    mov eax, r11d
    ret
.char:
    push r11
    push r11
    inc r13
    call parse_expr
    mov r8d, eax
    CUR
    cmp eax, TK_RBRACK
    je .char_close
    SYNERR s_exp_rbrack
.char_close:
    inc r13
    pop rax
    pop rax
    PART r10, eax
    mov r11d, [r10 + V_TOK]
    mov r9d, OP_CHAR
    call new_op
    jmp .maybe_len
.maybe_call:
    ; "n(" di ujung baris itu blok ulang, bukan panggilan
    cmp word [r12 + rax + T_SIZE], TK_NL
    je .leaf
    call parse_call
    jmp .maybe_len
.elem:
    mov ecx, VK_ELEM
    mov edx, r13d
    call new_node
    push rax
    add r13, 2
    call parse_expr
    pop rcx
    mov r10, rcx
    shl r10, 4
    add r10, [g_parts]
    mov [r10 + V_DATA + 4], eax
    CUR
    cmp eax, TK_RBRACK
    je .elem_close
    SYNERR s_exp_rbrack
.elem_close:
    inc r13
    mov eax, ecx
    jmp .maybe_len

; nama(nilai, nilai, ..) mulai dari r13 -> eax = node panggilannya
parse_call:
    mov ecx, VK_CALL
    mov edx, r13d
    call new_node
    mov dword [r10 + V_DATA + 4], NO_EXPR
    inc dword [g_ncall]
    push rax
    push rax                        ; yang terakhir disambung
    add r13, 2
    CUR
    cmp eax, TK_RPAREN
    je .close
.arg:
    push r13
    call parse_expr
    mov r8d, eax
    pop rdx
    mov ecx, VK_ARG
    call new_node
    mov [r10 + V_DATA], r8d
    mov dword [r10 + V_DATA + 4], NO_EXPR
    pop rcx
    push rax
    shl rcx, 4
    add rcx, [g_parts]
    mov [rcx + V_DATA + 4], eax
    CUR
    cmp eax, TK_RPAREN
    je .close
    cmp eax, TK_COMMA
    je .comma
    SYNERR s_exp_cm_a
.comma:
    inc r13
    jmp .arg
.close:
    inc r13
    pop rax
    pop rax
    ret

parse_string:
    mov ecx, VK_STR
    mov edx, r13d
    call new_node
    inc r13
    ret

new_pair:
    push rax
    call new_node
    pop rdx
    mov [r10 + V_NEG], r9b
    mov [r10 + V_DATA], edx
    mov [r10 + V_DATA + 4], r8d
    ret

parse_cond:
    mov qword [pg_ncmp], 0
    mov dword [pg_par], 0
parse_or:
    call parse_and
.loop:
    push rax
    CUR
    cmp eax, TK_OR
    jne .done
    push r13
    inc r13
    call parse_and
    mov r8d, eax
    pop rdx
    pop rax
    mov ecx, VK_OR
    xor r9d, r9d
    call new_pair
    jmp .loop
.done:
    pop rax
    ret

parse_and:
    call parse_group
.loop:
    push rax
    CUR
    cmp eax, TK_AND
    jne .done
    push r13
    inc r13
    call parse_group
    mov r8d, eax
    pop rdx
    pop rax
    mov ecx, VK_AND
    xor r9d, r9d
    call new_pair
    jmp .loop
.done:
    pop rax
    ret

; token eax itu perbandingan? z kalo iya
is_cmp:
    cmp eax, TK_IS
    je .r
    cmp eax, TK_ISNOT
    je .r
    cmp eax, TK_LT
    je .r
    cmp eax, TK_GT
    je .r
    cmp eax, TK_LE
    je .r
    cmp eax, TK_GE
.r:
    ret

; token rcx itu kurung yang isinya kondisi, bukan hitungan? nz kalo iya
opens_cond:
    mov rdx, rcx
    xor r8d, r8d
.token:
    mov rax, rdx
    shl rax, 4
    movzx eax, word [r12 + rax]
    inc rdx
    cmp eax, TK_LPAREN
    je .in
    test r8d, r8d
    jz .no
    cmp eax, TK_RPAREN
    je .out
    cmp eax, TK_AND
    je .yes
    cmp eax, TK_OR
    je .yes
    cmp eax, TK_NOT
    je .yes
    call is_cmp
    je .yes
    cmp eax, TK_EOF
    je .no
    cmp eax, TK_NL
    jne .token
.no:
    xor eax, eax
.yes:
    test eax, eax
    ret
.in:
    inc r8d
    jmp .token
.out:
    dec r8d
    jnz .token
    jmp .no

parse_group:
    mov qword [pg_nops], 0
    ; sema sama codegen jalan rekursif per 'or'/'and', jadi harus ada batesnya
    inc qword [pg_ncmp]
    cmp qword [pg_ncmp], MAX_COND
    ja .too_long
    mov dword [pg_not], 0
.nots:
    CUR
    cmp eax, TK_NOT
    jne .first
    xor dword [pg_not], 2
    or dword [pg_not], 1
    inc r13
    jmp .nots
.first:
    mov rcx, r13
    call opens_cond
    jnz .group
    test dword [pg_not], 1
    jnz .single
    call .scan
    jnz .operand
.single:
    ; satu nilai, boleh tanpa perbandingan
    push r13
    call parse_value
    mov [pg_ops], eax
    mov qword [pg_nops], 1
    pop rdx
    CUR
    cmp eax, TK_COLON
    je .lone
    cmp eax, TK_AND
    je .lone
    cmp eax, TK_OR
    je .lone
    cmp eax, TK_NL
    je .lone
    cmp eax, TK_RPAREN
    jne .compare
    cmp dword [pg_par], 0
    je .compare
.lone:
    mov ecx, VK_CMP
    xor r8d, r8d
    mov r9d, CMP_IS | CMP_LONE
    cmp dword [pg_not], 2
    jb .lone_go
    mov r9d, CMP_ISNOT | CMP_LONE
.lone_go:
    mov eax, [pg_ops]
    jmp new_pair
; "(a is 1 or b is 3)": isinya kondisi sendiri, baru digabung sama yang di luar
.group:
    dec qword [pg_ncmp]
    inc dword [pg_par]
    cmp dword [pg_par], MAX_DEPTH
    ja .too_deep
    mov eax, [pg_not]
    push rax
    inc r13
    call parse_or
    mov r8d, eax
    pop rdx
    CUR
    cmp eax, TK_RPAREN
    je .group_end
    SYNERR s_exp_rparen
.group_end:
    dec dword [pg_par]
    inc r13
    CUR
    call is_cmp
    je .cmp_group
    mov eax, r8d
    PART rcx, eax
    movzx r8d, byte [rcx + V_NEG]
    or r8d, CG_PAREN
    test edx, 2
    jz .group_set
    xor r8d, CG_NOT
.group_set:
    mov [rcx + V_NEG], r8b
    ret
.cmp_group:
    SYNERR s_cmp_group
.too_deep:
    SYNERR s_too_deep
; dari sini sampai ujung kondisinya (atau not atau kurung kondisi berikutnya) ada perbandingan?
; ZF = ga ada
.scan:
    mov rcx, r13
    cmp rcx, [pg_lone]
    jb .scan_none
    xor r9d, r9d                    ; lagi di dalam berapa kurung
.scan_l:
    mov rax, rcx
    shl rax, 4
    movzx eax, word [r12 + rax]
    inc rcx
    cmp eax, TK_LPAREN
    je .scan_in
    cmp eax, TK_RPAREN
    je .scan_out
    call is_cmp
    je .scan_yes
    cmp eax, TK_NOT
    je .scan_end
    cmp eax, TK_COLON
    je .scan_end
    cmp eax, TK_NL
    je .scan_end
    cmp eax, TK_EOF
    jne .scan_l
.scan_end:
    mov [pg_lone], rcx
.scan_none:
    xor eax, eax
.scan_yes:
    test eax, eax
    ret
.scan_in:
    test r9d, r9d
    jnz .scan_deep
    mov rax, rcx
    shl rax, 4
    movzx eax, word [r12 + rax - 2 * T_SIZE]
    cmp eax, TK_AND
    je .scan_group
    cmp eax, TK_OR
    jne .scan_deep
.scan_group:
    dec rcx
    call opens_cond
    jnz .scan_end
    inc rcx
.scan_deep:
    inc r9d
    jmp .scan_l
.scan_out:
    dec r9d
    jns .scan_l
    jmp .scan_end
.operand:
    mov rax, [pg_nops]
    cmp rax, MAX_OR
    jae .too_many
    push rax
    call parse_value
    pop rcx
    lea rdx, [pg_ops]
    mov [rdx + rcx * 4], eax
    inc qword [pg_nops]
    CUR
    mov ecx, VK_OR
    cmp eax, TK_OR
    je .connector
    mov ecx, VK_AND
    cmp eax, TK_AND
    jne .compare
.connector:
    mov rax, [pg_nops]
    cmp rax, MAX_OR
    jae .too_many
    lea rdx, [pg_conn]
    mov [rdx + rax * 4], ecx
    inc r13
    jmp .operand
.compare:
    mov r9d, CMP_IS
    cmp eax, TK_IS
    je .have_op
    mov r9d, CMP_ISNOT
    cmp eax, TK_ISNOT
    je .have_op
    mov r9d, CMP_LT
    cmp eax, TK_LT
    je .have_op
    mov r9d, CMP_GT
    cmp eax, TK_GT
    je .have_op
    mov r9d, CMP_LE
    cmp eax, TK_LE
    je .have_op
    mov r9d, CMP_GE
    cmp eax, TK_GE
    je .have_op
    cmp dword [ps_while], 0
    jne .while_cmp
    SYNERR s_exp_cmp
.while_cmp:
    SYNERR s_exp_cmp_w
.have_op:
    cmp dword [pg_not], 2
    jb .op_ok
    ; is <-> isnot, < <-> >=, > <-> <=
    lea ecx, [r9d - 1]
    mov r9d, 0x345612
    shl ecx, 2
    shr r9d, cl
    and r9d, 7
    or r9d, CMP_FLIP
.op_ok:
    mov [pg_op], r9d
    mov [pg_tok], r13d
    inc r13
    CUR
    cmp eax, TK_NOT
    jne .rhs
    SYNERR s_is_not
.rhs:
    mov [pg_rtok], r13d
    mov eax, [g_ncall]
    mov [pg_rcall], eax
    call parse_value
    mov [pg_rhs], eax
    xor esi, esi
.cmps:
    cmp rsi, [pg_nops]
    jae .cmps_done
    ; "a or b is f()": tiap perbandingan manggil sendiri-sendiri
    test esi, esi
    jz .cmp_new
    mov eax, [pg_rcall]
    cmp eax, [g_ncall]
    je .cmp_new
    push r13
    mov r13d, [pg_rtok]
    call parse_value
    mov [pg_rhs], eax
    pop r13
.cmp_new:
    lea rdx, [pg_ops]
    mov eax, [rdx + rsi * 4]
    mov r8d, [pg_rhs]
    mov r9d, [pg_op]
    lea eax, [esi + 1]
    cmp rax, [pg_nops]
    je .cmp_own
    or r9d, CMP_SHARE
.cmp_own:
    mov eax, [rdx + rsi * 4]
    mov edx, [pg_tok]
    mov ecx, VK_CMP
    call new_pair
    lea rdx, [pg_ops]
    mov [rdx + rsi * 4], eax
    inc rsi
    jmp .cmps
.cmps_done:
    mov dword [pg_oracc], -1
    mov eax, [pg_ops]
    mov [pg_and], eax
    mov esi, 1
.chain:
    cmp rsi, [pg_nops]
    jae .chain_done
    lea rdx, [pg_conn]
    cmp dword [rdx + rsi * 4], VK_AND
    jne .chain_or
    mov eax, [pg_and]
    lea rdx, [pg_ops]
    mov r8d, [rdx + rsi * 4]
    mov edx, [pg_tok]
    mov ecx, VK_AND
    xor r9d, r9d
    call new_pair
    mov [pg_and], eax
    jmp .chain_next
.chain_or:
    call .flush_and
    lea rdx, [pg_ops]
    mov eax, [rdx + rsi * 4]
    mov [pg_and], eax
.chain_next:
    inc rsi
    jmp .chain
.chain_done:
    call .flush_and
    mov eax, [pg_oracc]
    cmp qword [pg_nops], 1
    je .chain_r
    PART rcx, eax
    mov byte [rcx + V_NEG], 1       ; satu kelompok, dipake sema
.chain_r:
    ret
.flush_and:
    mov eax, [pg_and]
    cmp dword [pg_oracc], -1
    je .flush_set
    mov r8d, eax
    mov eax, [pg_oracc]
    mov edx, [pg_tok]
    mov ecx, VK_OR
    xor r9d, r9d
    call new_pair
.flush_set:
    mov [pg_oracc], eax
    ret
.too_many:
    SYNERR s_too_many_or
.too_long:
    SYNERR s_long_cond
