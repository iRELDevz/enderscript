; fungsi: nama, jenis modal sama hasilnya (ditebak dari cara manggilnya), siapa manggil siapa

RODATA
s_fn_twice   db "function '", 0
s_par_twice  db "' already has a parameter named '", 0
s_undef_fn   db "undefined function '", 0
s_not_fn     db "' is a variable, not a function", 0
s_is_fn      db "' is a function, call it like '", 0
s_is_fn2     db "()'", 0
s_taken_fn   db "' is already the name of a function", 0
s_no_val     db "' does not return a value", 0
s_miss1      db "missing value for '", 0
s_miss2      db "' in the call to '", 0
s_many1      db "too many values for '", 0
s_many2      db "', it takes ", 0
s_give       db "cannot give ", 0
s_give2      db "' of '", 0
s_give3      db "', it is ", 0
s_give4      db " to '", 0
s_no_type1   db "cannot tell what '", 0
s_no_type2   db "' returns, write the type like 'def ", 0
s_no_type3   db ".int(...)'", 0
s_def_const  db "the default value of '", 0
s_def_const2 db "' must be a plain value", 0
s_cant_ret   db "cannot return ", 0
s_cant_ret2  db ", '", 0
s_cant_ret3  db "' returns ", 0
s_never      db "' is never called", 0
s_never2     db ", so it was not checked", 0

BSS
sm_fn    resd 1                 ; fungsi yang lagi diperiksa + 1, 0 = program utama
sm_stmt  resd 1
sm_main  resd 1                 ; banyak panggilan dari program utama
fn_htab  resq 1
fn_mask  resd 1
fn_queue resq 1                 ; urutan fungsi diperiksa
fn_qn    resd 1
fn_qat   resd 1
fn_idle  resd 1                 ; sampai mana nyari yang ga pernah dipanggil
g_calls  resq 1                 ; tiap panggilan: statement, fungsi, berikutnya di statement yang sama, node
g_ncalls resd 1
g_scall  resq 1                 ; per statement: 1 + nomor panggilan terakhirnya
g_fvl    resq 1                 ; daftar variabel program yang disentuh tiap fungsi
g_nfvl   resd 1
fn_seen  resq 1                 ; per variabel: fungsi terakhir yang nyentuh
fb_words resd 1                 ; dword per himpunan
fb_step  resd 1                 ; jarak antar himpunan, 0 kalo satu dipake rame-rame
fb_nbit  resd 1
fb_t     resq 1                 ; himpunan yang disentuh / diisi tiap fungsi
fb_w     resq 1
fb_vars  resq 1                 ; nomor bit -> variabel
fb_bit   resq 1                 ; variabel -> nomor bit
fb_stack resq 1                 ; fungsi yang belum ketauan kelompoknya
fb_top   resd 1
fb_num   resd 1
CODE

; satu fungsi baru -> rax = alamatnya
FUNC fn_new
    cmp qword [g_fns], 0
    jne .have
    ; paling pendek 6 token per fungsi, 2 token per modal
    mov rcx, [g_ntok]
    shr rcx, 2
    inc rcx
    shl rcx, 7
    call mem_alloc
    mov [g_fns], rax
    mov rcx, [g_ntok]
    inc rcx
    shl rcx, 3
    call mem_alloc
    mov [g_pars], rax
.have:
    mov rax, [g_nfn]
    inc qword [g_nfn]
    shl rax, 7
    add rax, [g_fns]
    mov rcx, [g_npar]
    mov [rax + FN_PAR], ecx
    mov dword [rax + FN_TYPE], -1
    mov dword [rax + FN_RVAR], -1
    ENDF

; hash nama token ecx -> eax
fn_hash:
    call tok_text
    mov ecx, 0x811C9DC5
.l:
    test rdx, rdx
    jz .r
    movzx r8d, byte [rax]
    xor ecx, r8d
    imul ecx, ecx, 0x01000193
    inc rax
    dec rdx
    jmp .l
.r:
    mov eax, ecx
    shr eax, 15
    xor eax, ecx
    ret

; fungsi yang namanya kayak token ecx -> eax = nomornya (-1 = ga ada), rdx = slot tabelnya
FUNC fn_find
    mov r12d, ecx
    mov eax, -1
    cmp qword [g_nfn], 0
    je .r
    call fn_hash
    mov ebx, eax
.probe:
    and ebx, [fn_mask]
    mov rdi, [fn_htab]
    lea rdi, [rdi + rbx * 4]
    mov esi, [rdi]
    mov eax, -1
    test esi, esi
    jz .slot
    dec esi
    FNP rdx, esi
    mov edx, [rdx + FN_TOK]
    mov ecx, r12d
    call tok_same
    mov eax, esi
    je .slot
    inc ebx
    jmp .probe
.slot:
    mov rdx, rdi
.r:
    ENDF

; pesan "<rcx><token edx>"
msg_ztok:
    push rdx
    push rdx
    call msg_addz
    pop rcx
    pop rcx
    jmp msg_tok

; nama di token ecx ga dikenal
err_undef:
    mov ebx, ecx
    call fn_find
    cmp eax, -1
    jne .fn
    call msg_reset
    lea rcx, [s_undef]
    mov edx, ebx
    call msg_ztok
    lea rcx, [s_quote]
    jmp err_tail
.fn:
    call msg_reset
    lea rcx, [s_quote]
    mov edx, ebx
    call msg_ztok
    lea rcx, [s_is_fn]
    mov edx, ebx
    call msg_ztok
    lea rcx, [s_is_fn2]
err_tail:
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, ebx
    call diag_error_tok

; "'x' ..." di token ebx: rsi = sambungannya
err_name:
    call msg_reset
    lea rcx, [s_quote]
    mov edx, ebx
    call msg_ztok
    mov rcx, rsi
    jmp err_tail

; nilai bawaan modal r14 harus angka/teks langsung, ini nodenya rsi
err_default:
    call msg_reset
    lea rcx, [s_def_const]
    mov edx, [r14 + PR_TOK]
    call msg_ztok
    lea rcx, [s_def_const2]
    call msg_addz
    mov rcx, rsi
    call value_pos
    mov ebx, edx
    lea rcx, [s_semantic]
    call diag_error_tok

; tabel nama fungsi, masih kosong
FUNC fn_table
    mov rcx, [g_nfn]
    shl rcx, 1
    mov eax, 16
.cap:
    cmp rax, rcx
    jae .cap_ok
    shl rax, 1
    jmp .cap
.cap_ok:
    lea edx, [rax - 1]
    mov [fn_mask], edx
    lea rcx, [rax * 4]
    call mem_alloc
    mov [fn_htab], rax
    ENDF

; fungsi r12 (nomor ebx) punya modal array? jenisnya dari spread.asm
fn_arrays:
    cmp qword [gv_arr], 0
    je .typed
    cmp ebx, [gv_nf]
    jb .typed
    or dword [r12 + FN_FLAG], FF_COPY
.r:
    ret
.typed:
    mov edi, [r12 + FN_NPAR]
    mov esi, [r12 + FN_PAR]
.l:
    dec edi
    js .r
    mov ecx, esi
    shl rcx, 4
    add rcx, [g_pars]
    cmp dword [rcx + PR_TYPE], PT_ARR
    jae .yes
    mov rax, [gv_arr]
    test rax, rax
    jz .n
    mov rax, [gv_pf]
    mov eax, [rax + rsi * 4]
    test eax, eax
    jz .n
    call arr_type
    or eax, PT_ARR
    mov [rcx + PR_TYPE], eax
.yes:
    or dword [r12 + FN_FLAG], FF_ARR
.n:
    inc esi
    jmp .l

; sebelum programnya diperiksa: daftar nama fungsi, sama jenis modal yang punya nilai bawaan
FUNC fn_prep
    call fn_table
    mov rcx, [g_nfn]
    inc rcx
    shl rcx, 2
    call mem_alloc
    mov [fn_queue], rax
    mov ecx, [g_ncall]
    inc ecx
    shl rcx, 4
    call mem_alloc
    mov [g_calls], rax
    mov rcx, [g_nstmt]
    inc rcx
    shl rcx, 2
    call mem_alloc
    mov [g_scall], rax
    xor ebx, ebx
.fn:
    cmp ebx, dword [g_nfn]
    jae .defs
    FNP r12, ebx
    test dword [r12 + FN_FLAG], FF_VAL
    jnz .has_val
    cmp dword [r12 + FN_TYPE], -1
    jne .has_val
    mov dword [r12 + FN_TYPE], 0
.has_val:
    mov ecx, [r12 + FN_TOK]
    call fn_find
    cmp eax, -1
    jne .twice
    lea eax, [ebx + 1]
    mov [rdx], eax
    call fn_arrays
    ; modal
    mov r13d, [r12 + FN_NPAR]
    mov r14d, [r12 + FN_PAR]
    shl r14, 4
    add r14, [g_pars]
.par:
    test r13d, r13d
    jz .fn_next
    mov ecx, [r14 + PR_TOK]
    ; namanya udah dipake modal sebelumnya?
    mov edi, [r12 + FN_PAR]
    shl rdi, 4
    add rdi, [g_pars]
.same:
    cmp rdi, r14
    jae .unique
    mov ecx, [r14 + PR_TOK]
    mov edx, [rdi + PR_TOK]
    call tok_same
    je .par_twice
    add rdi, PR_SIZE
    jmp .same
.unique:
    mov ecx, [r14 + PR_DEF]
    cmp ecx, NO_EXPR
    je .par_next
    call node_ptr
    mov rsi, rax
    movzx eax, byte [rsi + V_KIND]
    cmp eax, VK_FLT
    jbe .plain
    cmp eax, VK_EXPR
    jne err_default
.plain:
    cmp dword [r14 + PR_TYPE], 0
    jne .par_next
    mov ecx, [r14 + PR_DEF]
    mov edx, ebx
    call fn_guess
    cmp eax, TY_NULL
    jne .par_type
    mov eax, TY_STR
.par_type:
    mov [r14 + PR_TYPE], eax
.par_next:
    add r14, PR_SIZE
    dec r13d
    jmp .par
.fn_next:
    inc ebx
    jmp .fn
.defs:
    ; nilai bawaannya int tanpa ditulis jenisnya: bisa aja ada panggilan yang ngasih float
    xor ebx, ebx
.d_fn:
    cmp ebx, dword [g_nfn]
    jae .r
    FNP r12, ebx
    mov r13d, [r12 + FN_NPAR]
    mov r14d, [r12 + FN_PAR]
    shl r14, 4
    add r14, [g_pars]
.d_par:
    test r13d, r13d
    jz .d_next
    cmp dword [r14 + PR_DEF], NO_EXPR
    je .d_skip
    mov eax, [r14 + PR_TOK]
    inc eax
    shl rax, 4
    add rax, [g_tokens]
    cmp word [rax + T_KIND], TK_DOT
    je .d_skip
    mov ecx, ebx
    mov rdi, r14
    call fn_widen
.d_skip:
    add r14, PR_SIZE
    dec r13d
    jmp .d_par
.d_next:
    inc ebx
    jmp .d_fn
.twice:
    mov esi, eax
    call msg_reset
    lea rcx, [s_fn_twice]
    mov edx, [r12 + FN_TOK]
    call msg_ztok
    lea rcx, [s_already_at]
    call msg_addz
    FNP rcx, esi
    mov ecx, [rcx + FN_TOK]
    call tok_line
    mov ecx, eax
    mov edx, [r12 + FN_TOK]
    call msg_line
    lea rcx, [s_semantic]
    mov edx, [r12 + FN_TOK]
    call diag_error_tok
.par_twice:
    call msg_reset
    lea rcx, [s_fn_twice]
    mov edx, [r12 + FN_TOK]
    call msg_ztok
    lea rcx, [s_par_twice]
    mov edx, [r14 + PR_TOK]
    call msg_ztok
    lea rcx, [s_quote]
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, [r14 + PR_TOK]
    call diag_error_tok
.r:
    ENDF

; ---- tebak jenis

BSS
sm_anyf resd 1                  ; programnya nyebut float? 0 = belum dicek, 1 = ga, 2 = iya
CODE

; modal di rdi (fungsi ecx) barusan ditebak int dari satu panggilan. kalo ada panggilan lain yang ngasih float,
; jenisnya jadi float
FUNC fn_widen, 8
    FNP rbx, ecx
    mov rsi, rdi
    cmp dword [rsi + PR_TYPE], TY_INT
    jne .r
    mov eax, [sm_anyf]
    test eax, eax
    jnz .known
    mov eax, 1
    mov rcx, [g_tokens]
    mov rdx, [g_ntok]
.t:
    test edx, edx
    jz .t_done
    cmp word [rcx + T_KIND], TK_FNUM
    je .t_yes
    cmp word [rcx + T_KIND], TK_KFLOAT
    je .t_yes
    add rcx, 16
    dec edx
    jmp .t
.t_yes:
    mov eax, 2
.t_done:
    mov [sm_anyf], eax
.known:
    cmp eax, 2
    jne .r
    mov eax, [rbx + FN_PAR]
    shl rax, 4
    add rax, [g_pars]
    mov rcx, rsi
    sub rcx, rax
    shr ecx, 4
    mov [L(0)], ecx                 ; modal ke berapa
    xor r12d, r12d
.l:
    cmp r12d, dword [g_nparts]
    jae .r
    mov ecx, r12d
    inc r12d
    call node_ptr
    mov r13, rax
    cmp byte [r13 + V_KIND], VK_CALL
    jne .l
    mov ecx, [r13 + V_TOK]
    mov edx, [rbx + FN_TOK]
    call tok_same
    jne .l
    mov edi, [L(0)]
    mov r14d, [r13 + V_DATA + 4]
.a:
    cmp r14d, NO_EXPR
    je .l
    mov ecx, r14d
    call node_ptr
    mov r14d, [rax + V_DATA + 4]
    test edi, edi
    jz .arg
    dec edi
    jmp .a
.arg:
    mov r14d, [rax + V_DATA]
    ; panggilannya ada di badan fungsi mana?
    mov ecx, [r13 + V_TOK]
    xor edx, edx
.in:
    cmp edx, dword [g_nfn]
    jae .main
    FNP rax, edx
    mov eax, [rax + FN_STMT]
    STMT r8, eax
    cmp ecx, [r8 + S_TOK]
    jb .in_n
    mov eax, [r8 + S_PIECES]
    cmp eax, dword [g_nstmt]
    jae .in_r
    STMT r8, eax
    cmp ecx, [r8 + S_TOK]
    jb .in_r
.in_n:
    inc edx
    jmp .in
.main:
    mov edx, -1
.in_r:
    mov ecx, r14d
    call fn_guess
    cmp eax, TY_FLOAT
    jne .l
    mov [rsi + PR_TYPE], eax
.r:
    ENDF

; jenis node ecx kalo dipake di fungsi edx (-1 = di luar fungsi), sebelum diperiksa -> eax, 0 = belum ketauan
FUNC fn_guess
    mov r12d, edx
    call node_ptr
    mov rbx, rax
    movzx eax, byte [rbx + V_TYPE]
    test eax, eax
    jnz .r
    mov r15, rbx
    movzx ecx, byte [rbx + V_KIND]
    mov eax, TY_STR
    cmp ecx, VK_STR
    je .r
    mov eax, TY_BOOL
    cmp ecx, VK_BOOL
    je .r
    mov eax, TY_NULL
    cmp ecx, VK_NULL
    je .r
    mov eax, TY_FLOAT
    cmp ecx, VK_FLT
    je .r
    mov ebx, [rbx + V_TOK]
    cmp ecx, VK_VAR
    je .name
    cmp ecx, VK_ELEM
    je .name
    cmp ecx, VK_CALL
    je .call
    cmp ecx, VK_EXPR
    jne .int
    movzx ecx, byte [r15 + V_NEG]
    cmp ecx, OP_TOFLT
    je .r                           ; (eax masih TY_FLOAT)
    mov eax, TY_STR
    cmp ecx, OP_CUT
    je .r
    cmp ecx, OP_CUTB
    je .r
    cmp ecx, OP_BYTE
    jae .int
    cmp ecx, OP_TOSTR
    jae .r
    cmp ecx, OP_TOINT
    jae .int
    ; salah satunya teks: hasilnya teks. salah satunya float: float. selain itu int
    mov ecx, [r15 + V_DATA]
    mov edx, r12d
    call fn_guess
    cmp eax, TY_STR
    je .text
    mov r14d, eax
    cmp byte [r15 + V_NEG], OP_NEG
    je .one
    mov ecx, [r15 + V_DATA + 4]
    mov edx, r12d
    call fn_guess
    cmp eax, TY_STR
    je .text
    cmp eax, TY_FLOAT
    je .r
.one:
    mov eax, r14d
    cmp eax, TY_FLOAT
    je .r
.int:
    mov eax, TY_INT
    jmp .r
.text:
    cmp byte [r15 + V_NEG], OP_ADD
    jne .int
    jmp .r
.name:
    mov ecx, ebx
    call tok_arr
    test eax, eax
    jz .plain
    call arr_type
    jmp .r
.plain:
    cmp r12d, -1
    je .global
    FNP r13, r12d
    mov esi, [r13 + FN_NPAR]
    mov edi, [r13 + FN_PAR]
    shl rdi, 4
    add rdi, [g_pars]
.par:
    test esi, esi
    jz .local
    mov ecx, ebx
    mov edx, [rdi + PR_TOK]
    call tok_same
    mov eax, [rdi + PR_TYPE]
    je .par_r
    add rdi, PR_SIZE
    dec esi
    jmp .par
.par_r:
    cmp eax, PT_ARR
    jb .r
    xor eax, eax
    jmp .r
.local:
    mov ecx, [r13 + FN_STMT]
    STMT rax, ecx
    mov edx, [rax + S_PIECES]
    inc ecx
    call .scan
    test eax, eax
    jnz .r
    ; variabel program: yang udah lewat, baru yang di bawahnya
    mov ecx, ebx
    xor edx, edx
    call var_find
    cmp eax, -1
    je .global
    VARP rcx, eax
    movzx eax, word [rcx + VR_TYPE]
    jmp .r
.global:
    xor ecx, ecx
    mov edx, dword [g_nstmt]
    call .scan
    jmp .r
.call:
    mov ecx, ebx
    call fn_find
    mov esi, eax
    xor eax, eax
    cmp esi, -1
    je .r
    ; modal fungsi itu ikut ketebak dari sini
    FNP r13, esi
    mov r14d, [r13 + FN_NPAR]
    mov edi, [r13 + FN_PAR]
    shl rdi, 4
    add rdi, [g_pars]
    mov r15d, [r15 + V_DATA + 4]
.arg:
    test r14d, r14d
    jz .args_done
    cmp r15d, NO_EXPR
    je .args_done
    mov ecx, r15d
    call node_ptr
    mov r15d, [rax + V_DATA + 4]
    cmp dword [rdi + PR_TYPE], 0
    jne .arg_next
    mov ecx, [rax + V_DATA]
    mov edx, r12d
    call un_garg
    cmp eax, TY_NULL
    jne .arg_set
    mov eax, TY_STR
.arg_set:
    mov [rdi + PR_TYPE], eax
    mov ecx, esi
    call fn_widen
.arg_next:
    add rdi, PR_SIZE
    dec r14d
    jmp .arg
.args_done:
    mov ecx, esi
    call fn_result
.r:
    ENDF

; cari deklarasi nama token ebx di statement ecx..edx (badan fungsi lain dilewat) -> eax = jenisnya, 0 = ga ada
.scan:
    mov esi, ecx
    mov edi, edx
.s_l:
    xor eax, eax
    cmp esi, edi
    jae .s_r
    STMT r14, esi
    inc esi
    movzx eax, word [r14 + S_KIND]
    cmp eax, SK_DECL
    je .s_name
    cmp eax, SK_ADECL
    je .s_name
    cmp eax, SK_FOR
    je .s_name
    cmp eax, SK_DEF
    jne .s_l
    mov esi, [r14 + S_PIECES]
    jmp .s_l
.s_name:
    mov ecx, ebx
    mov edx, [r14 + S_TOK]
    call tok_same
    jne .s_l
    mov eax, TY_INT
    cmp word [r14 + S_KIND], SK_FOR
    je .s_r
    movzx eax, word [r14 + S_MODE]
.s_r:
    ret

; jenis hasil fungsi ecx dari return-nya -> eax, 0 = ga ada atau belum ketauan
FUNC fn_result
    mov r12d, ecx
    FNP rbx, ecx
    mov eax, [rbx + FN_TYPE]
    cmp eax, -1
    jne .r
    xor eax, eax
    test dword [rbx + FN_FLAG], FF_BUSY
    jnz .r
    or dword [rbx + FN_FLAG], FF_BUSY
    mov esi, [rbx + FN_STMT]
    STMT rcx, esi
    mov edi, [rcx + S_PIECES]
    xor r13d, r13d                  ; null doang: dianggap teks. ada int ada float: float
.l:
    inc esi
    cmp esi, edi
    jae .end
    STMT r14, esi
    cmp word [r14 + S_KIND], SK_RET
    jne .l
    mov eax, [r14 + S_PARTS]
    mov rcx, [g_roots]
    mov ecx, [rcx + rax * 4]
    mov edx, r12d
    call fn_guess
    test eax, eax
    jz .l
    cmp eax, TY_FLOAT
    je .got
    cmp r13d, TY_INT
    je .l                           ; udah int, tinggal nyari yang float
    cmp eax, TY_NULL
    je .null
    cmp eax, TY_INT
    jne .got
    mov r13d, eax
    jmp .l
.null:
    mov r13d, TY_STR
    jmp .l
.end:
    mov eax, r13d
    test eax, eax
    jz .free
.got:
    mov [rbx + FN_TYPE], eax
    cmp eax, TY_INT
    jne .free
    cmp dword [g_uint], 0
    je .free
    mov ecx, r12d
    call un_result
.free:
    and dword [rbx + FN_FLAG], ~FF_BUSY
.r:
    ENDF

; ---- periksa panggilan

; rcx = node panggilan, edx = 1 kalo hasilnya emang ga dipake -> eax = jenis hasilnya
FUNC check_call, 16
    mov rbx, rcx
    mov [L(0)], edx
    mov ecx, [rbx + V_TOK]
    call fn_find
    cmp eax, -1
    je .undefined
    mov r12d, eax
    FNP r13, eax
    mov byte [rbx + V_BAD], VB_FAIL ; bisa ngapa-ngapain, jangan dibuang
    mov [rbx + V_DATA], r12d
    lea ecx, [eax + 1]
    cmp ecx, [sm_fn]
    je .own
    or dword [r13 + FN_FLAG], FF_CALLED
.own:
    mov r14d, [rbx + V_DATA + 4]
    mov r15d, [r13 + FN_PAR]
    shl r15, 4
    add r15, [g_pars]
    mov eax, [r13 + FN_NPAR]
    mov [L(4)], eax
    mov dword [L(8)], 0
    test dword [r13 + FN_FLAG], FF_ARR
    jnz .arr
.arg:
    cmp r14d, NO_EXPR
    je .rest
    cmp dword [L(4)], 0
    je .too_many
    dec dword [L(4)]
    mov ecx, r14d
    call node_ptr
    mov r14d, [rax + V_DATA + 4]
    mov ecx, [rax + V_DATA]
    mov [L(12)], ecx
    call node_ptr
    mov rdi, rax
    mov rcx, rdi
    call check_value
    mov esi, eax
    mov rcx, rdi
    mov rdx, r15
    mov r8, r13
    call un_arg
    mov rcx, rdi
    call value_finish
    mov eax, [r15 + PR_TYPE]
    cmp eax, esi
    je .arg_ok
    test eax, eax
    jnz .arg_null
    ; pemanggil pertama yang nentuin jenis modalnya
    cmp esi, TY_NULL
    jne .arg_set
    mov esi, TY_STR
.arg_set:
    mov [r15 + PR_TYPE], esi
    mov ecx, r12d
    mov rdi, r15
    call fn_widen
    jmp .arg_ok
.arg_null:
    cmp esi, TY_NULL
    jne .arg_num
    cmp eax, TY_STR
    jne .arg_bad
    jmp .arg_ok
.arg_num:
    cmp esi, TY_INT
    jne .arg_bad
    cmp eax, TY_FLOAT
    jne .arg_bad
.arg_ok:
    cmp dword [r15 + PR_TYPE], TY_FLOAT
    jne .arg_n
    PART rcx, [L(12)]
    call un_here
.arg_n:
    add r15, PR_SIZE
    jmp .arg
.rest:
    cmp dword [L(4)], 0
    je .counted
    dec dword [L(4)]
    cmp dword [r15 + PR_DEF], NO_EXPR
    je .missing
    add r15, PR_SIZE
    jmp .rest
.counted:
    mov ecx, r12d
    call fn_result
    cmp dword [r13 + FN_TYPE], -1
    je .no_type
    cmp dword [r13 + FN_TYPE], 0
    jne .typed
    cmp dword [L(0)], 0
    je .no_value
.typed:
    test dword [r13 + FN_FLAG], FF_SEEN
    jnz .queued
    mov ecx, r12d
    call fn_push
.queued:
    ; catat siapa manggil siapa
    mov eax, [g_ncalls]
    inc dword [g_ncalls]
    mov ecx, eax
    shl rcx, 4
    add rcx, [g_calls]
    mov edx, [sm_stmt]
    mov [rcx], edx
    mov [rcx + 4], r12d
    mov r8, [g_scall]
    lea r8, [r8 + rdx * 4]
    mov edx, [r8]
    mov [rcx + 8], edx
    inc eax
    mov [r8], eax
    mov rax, rbx
    sub rax, [g_parts]
    shr rax, 4
    mov [rcx + 12], eax
    mov eax, [r13 + FN_TYPE]
    test dword [r13 + FN_FLAG], FF_UNS
    jz .out
    mov byte [rbx + V_BAD], VB_FAIL | VB_UNS
.out:
    ENDF

    ; modalnya ada yang array. panggilan yang bener udah ganti nama ke salinannya, jadi di sini pasti ada yang salah
.arr:
    mov dword [L(8)], 0
    dec dword [L(4)]
    js .arr_end
    cmp r14d, NO_EXPR
    je .arr_none
    mov ecx, r14d
    call node_ptr
    mov r14d, [rax + V_DATA + 4]
    mov ecx, [rax + V_DATA]
    call node_ptr
    mov rdi, rax
    cmp byte [rdi + V_KIND], VK_VAR
    jne .arr_value
    mov ecx, [rdi + V_TOK]
    call var_lookup
    mov ecx, [rdi + V_TOK]
    cmp eax, -1
    je err_undef
    VARP rax, eax
    movzx esi, word [rax + VR_TYPE]
    cmp dword [rax + VR_ALEN], 0
    je .arr_have
    mov dword [L(8)], 1
    cmp dword [r15 + PR_TYPE], PT_ARR
    jb err_need_index
    ; jenisnya ditulis?
    mov eax, [r15 + PR_TOK]
    inc eax
    shl rax, 4
    add rax, [g_tokens]
    cmp word [rax + T_KIND], TK_DOT
    jne .arr_next
    movzx eax, byte [r15 + PR_TYPE]
    cmp eax, esi
    jne .arg_bad
    jmp .arr_next
.arr_value:
    mov rcx, rdi
    call check_value
    mov esi, eax
    mov rcx, rdi
    call value_finish
.arr_have:
    cmp dword [r15 + PR_TYPE], PT_ARR
    jae .arg_bad
.arr_next:
    add r15, PR_SIZE
    jmp .arr
.arr_none:
    cmp dword [r15 + PR_TYPE], PT_ARR
    jae .missing
    cmp dword [r15 + PR_DEF], NO_EXPR
    je .missing
    jmp .arr_next
.arr_end:
    cmp r14d, NO_EXPR
    jne .too_many
    sub r15, PR_SIZE
    jmp .missing

.undefined:
    mov ecx, [rbx + V_TOK]
    call var_lookup
    lea rsi, [s_not_fn]
    cmp eax, -1
    mov ebx, [rbx + V_TOK]
    jne err_name
    call msg_reset
    lea rcx, [s_undef_fn]
    mov edx, ebx
    call msg_ztok
    lea rcx, [s_quote]
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, ebx
    call diag_error_tok
.too_many:
    call msg_reset
    lea rcx, [s_many1]
    mov edx, [rbx + V_TOK]
    call msg_ztok
    lea rcx, [s_many2]
    call msg_addz
    mov ecx, [r13 + FN_NPAR]
    call msg_addu
    mov ecx, r14d
    call node_ptr
    mov ecx, [rax + V_DATA]
    call node_ptr
    mov rcx, rax
    call value_pos
    lea rcx, [s_semantic]
    call diag_error_tok
.missing:
    call msg_reset
    lea rcx, [s_miss1]
    mov edx, [r15 + PR_TOK]
    call msg_ztok
    lea rcx, [s_miss2]
    mov edx, [rbx + V_TOK]
    call msg_ztok
    jmp .quoted
.arg_bad:
    call msg_reset
    lea rcx, [s_give]
    call msg_addz
    mov ecx, esi
    call type_name
    cmp dword [L(8)], 0
    je .arg_name
    mov ecx, esi
    mov edx, 1
    call type_desc
.arg_name:
    mov rcx, rax
    call msg_addz
    lea rcx, [s_give4]
    mov edx, [r15 + PR_TOK]
    call msg_ztok
    lea rcx, [s_give2]
    mov edx, [rbx + V_TOK]
    call msg_ztok
    lea rcx, [s_give3]
    call msg_addz
    movzx ecx, byte [r15 + PR_TYPE]
    call type_name
    cmp dword [r15 + PR_TYPE], PT_ARR
    jb .arg_wants
    movzx ecx, byte [r15 + PR_TYPE]
    mov edx, 1
    call type_desc
.arg_wants:
    mov rcx, rax
    call msg_addz
    mov rcx, rdi
    call value_pos
    lea rcx, [s_type]
    call diag_error_tok
.no_type:
    call msg_reset
    lea rcx, [s_no_type1]
    mov edx, [rbx + V_TOK]
    call msg_ztok
    lea rcx, [s_no_type2]
    mov edx, [rbx + V_TOK]
    call msg_ztok
    lea rcx, [s_no_type3]
    call msg_addz
    jmp .semantic
.no_value:
    call msg_reset
    lea rcx, [s_quote]
    mov edx, [rbx + V_TOK]
    call msg_ztok
    lea rcx, [s_no_val]
    call msg_addz
    jmp .semantic
.quoted:
    lea rcx, [s_quote]
    call msg_addz
.semantic:
    lea rcx, [s_semantic]
    mov edx, [rbx + V_TOK]
    call diag_error_tok

; fungsi ecx masuk antrian diperiksa
fn_push:
    FNP rax, ecx
    or dword [rax + FN_FLAG], FF_SEEN
    mov eax, [fn_qn]
    inc dword [fn_qn]
    mov rdx, [fn_queue]
    mov [rdx + rax * 4], ecx
    ret

; variabel program eax disentuh fungsi yang lagi diperiksa. eax tetep
fn_touch:
    mov rcx, [fn_seen]
    mov edx, [sm_fn]
    cmp [rcx + rax * 4], edx
    je .r
    mov [rcx + rax * 4], edx
    mov ecx, [g_nfvl]
    inc dword [g_nfvl]
    mov rdx, [g_fvl]
    mov [rdx + rcx * 4], eax
.r:
    ret

; yang barusan diperiksa ditutup, terus fungsi berikutnya dibuka -> rax = statement def-nya, 0 kalo abis
FUNC fn_next
    mov eax, [sm_fn]
    test eax, eax
    jnz .close
    ; program utama kelar: semua variabel program udah ketauan
    mov eax, [g_ncalls]
    mov [sm_main], eax
    ; array punya fungsi yang dikasih ke fungsi lain juga dicatet di sini, padahal belum dibuat
    mov rcx, [g_nvars]
    add rcx, [g_nstmt]
    add rcx, [g_nfn]
    add rcx, [g_npar]
    lea rcx, [rcx * 8 + 8]
    call mem_alloc
    mov [fn_seen], rax
    mov rcx, [g_ntok]
    inc rcx
    shl rcx, 2
    call mem_alloc
    mov [g_fvl], rax
    jmp .pick
.close:
    dec eax
    FNP rbx, eax
    mov ecx, [rbx + FN_STMT]
    call lf_want
    test eax, eax
    jz .closed
    mov eax, dword [g_nvars]
    mov [rbx + FN_SPARE], eax
%rep 5
    mov ecx, [rbx + FN_TOK]
    mov edx, TY_INT
    call var_anon
%endrep
.closed:
    mov rax, [g_nvars]
    mov [rbx + FN_VHI], eax
    mov eax, [g_ncalls]
    mov [rbx + FN_CHI], eax
    mov eax, [g_nfvl]
    sub eax, [rbx + FN_TL]
    mov [rbx + FN_NT], eax
.pick:
    mov dword [sm_fn], 0
    mov eax, [fn_qat]
    cmp eax, [fn_qn]
    jb .take
    ; yang ga pernah dipanggil tetep diperiksa, asal jenis modalnya ketauan
.idle:
    mov ebx, [fn_idle]
    cmp ebx, dword [g_nfn]
    jae .none
    inc dword [fn_idle]
    FNP r12, ebx
    test dword [r12 + FN_FLAG], FF_SEEN | FF_ARR | FF_COPY
    jnz .idle
    mov ecx, [r12 + FN_NPAR]
    mov edx, [r12 + FN_PAR]
    shl rdx, 4
    add rdx, [g_pars]
.idle_par:
    test ecx, ecx
    jz .idle_ok
    cmp dword [rdx + PR_TYPE], 0
    je .idle
    add rdx, PR_SIZE
    dec ecx
    jmp .idle_par
.idle_ok:
    mov ecx, ebx
    call fn_result
    mov ecx, ebx
    call fn_push
    mov eax, [fn_qat]
    jmp .take
.none:
    xor eax, eax
    jmp .r

.take:
    inc dword [fn_qat]
    mov rcx, [fn_queue]
    mov ebx, [rcx + rax * 4]
    FNP r12, ebx
    or dword [r12 + FN_FLAG], FF_TAKEN
    lea eax, [ebx + 1]
    mov [sm_fn], eax
    mov rax, [g_nvars]
    mov [r12 + FN_VLO], eax
    mov eax, [g_ncalls]
    mov [r12 + FN_CLO], eax
    mov eax, [g_nfvl]
    mov [r12 + FN_TL], eax
    cmp dword [r12 + FN_TYPE], -1
    je .no_type
    ; tempat hasilnya
    mov edx, [r12 + FN_TYPE]
    test edx, edx
    jz .params
    mov ecx, [r12 + FN_TOK]
    call var_anon
    mov [r12 + FN_RVAR], eax
.params:
    mov r13d, [r12 + FN_NPAR]
    mov r14d, [r12 + FN_PAR]
    shl r14, 4
    add r14, [g_pars]
.par:
    test r13d, r13d
    jz .opened
    mov ecx, [r14 + PR_TOK]
    mov edx, [r14 + PR_TYPE]
    call var_insert
    mov [r14 + PR_VAR], eax
    mov edx, eax
    mov rcx, r14
    call un_popen
    mov ecx, [r14 + PR_DEF]
    cmp ecx, NO_EXPR
    je .par_next
    call node_ptr
    mov rsi, rax
    mov rcx, rsi
    mov edx, [r14 + PR_TYPE]
    mov r8d, [r14 + PR_TOK]
    call check_assign
    movzx eax, byte [rsi + V_KIND]
    cmp eax, VK_FLT
    ja err_default
.par_next:
    add r14, PR_SIZE
    dec r13d
    jmp .par
.opened:
    mov eax, [r12 + FN_STMT]
    mov [sm_stmt], eax
    STMT rax, eax
.r:
    ENDF
.no_type:
    call msg_reset
    lea rcx, [s_no_type1]
    mov edx, [r12 + FN_TOK]
    call msg_ztok
    lea rcx, [s_no_type2]
    mov edx, [r12 + FN_TOK]
    call msg_ztok
    lea rcx, [s_no_type3]
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, [r12 + FN_TOK]
    call diag_error_tok

; node rcx manggil fungsi? nz kalo iya
FUNC has_call
    mov rbx, rcx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_CALL
    je .yes
    cmp eax, VK_ELEM
    je .right
    cmp eax, VK_EXPR
    jb .no
    je .op
    cmp eax, VK_AND
    ja .no
.two:
    mov ecx, [rbx + V_DATA]
    call node_ptr
    mov rcx, rax
    call has_call
    jnz .yes
.right:
    mov ecx, [rbx + V_DATA + 4]
    jmp .last
.op:
    cmp byte [rbx + V_NEG], OP_NEG
    jne .two
    mov ecx, [rbx + V_DATA]
.last:
    call node_ptr
    mov rcx, rax
    call has_call
    jnz .yes
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    test eax, eax
    ENDF

; ---- siapa manggil siapa

%define SMALL_FN 120            ; fungsi sekecil ini (token) selalu ditempel di pemanggilnya
%define BIG_FN   20000          ; segede ini ga pernah
%define DEEP_FN  30

; himpunan rcx |= rdx
fb_or:
    mov eax, [fb_words]
.l:
    dec eax
    js .r
    mov r8d, [rdx + rax * 4]
    or [rcx + rax * 4], r8d
    jmp .l
.r:
    ret

; statement ecx manggil fungsi? eax = 1 + nomor panggilan terakhirnya, 0 = ga ada
calls_in:
    mov rax, [g_scall]
    test rax, rax
    jz .r
    mov eax, [rax + rcx * 4]
.r:
    ret

; fungsi ecx (sama yang dipanggilnya) nyentuh variabel program edx? eax = 1 kalo iya
fn_uses:
    mov rax, [fb_bit]
    mov r8d, [rax + rdx * 4]
    xor eax, eax
    test r8d, r8d
    jz .r
    dec r8d
    call fb_of
    mov ecx, r8d
    shr ecx, 5
    mov eax, [rax + rcx * 4]
    mov ecx, r8d
    and ecx, 31
    shr eax, cl
    and eax, 1
.r:
    ret

; himpunan fungsi ecx -> rax = yang disentuh, rdx = yang diisi
fb_of:
    mov eax, ecx
    mov edx, [fb_step]
    imul rax, rdx
    mov rdx, rax
    add rax, [fb_t]
    add rdx, [fb_w]
    ret

; variabel berikutnya di himpunan rcx, mulai dari bit edx -> eax = variabelnya (-1 = abis), edx = bit lanjutannya
fb_next:
    cmp edx, [fb_nbit]
    jae .none
    mov eax, edx
    shr eax, 5
    mov r8d, [rcx + rax * 4]
    test r8d, r8d
    jz .word
    push rcx
    mov ecx, edx
    and ecx, 31
    shr r8d, cl
    pop rcx
    mov eax, edx
    inc edx
    test r8d, 1
    jz fb_next
    mov r8, [fb_vars]
    mov eax, [r8 + rax * 4]
    ret
.word:
    or edx, 31
    inc edx
    jmp fb_next
.none:
    mov eax, -1
    ret

; dipanggil abis semuanya diperiksa
FUNC fn_graph
    ; salinannya kepanggil = aslinya kepanggil
    xor ebx, ebx
.copy:
    cmp ebx, dword [g_nfn]
    jae .copied
    FNP r12, ebx
    inc ebx
    mov eax, [r12 + FN_FLAG]
    and eax, FF_COPY | FF_CALLED
    cmp eax, FF_COPY | FF_CALLED
    jne .copy
    CX rcx, ebx
    FNP rax, [rcx + CX_FN]
    or dword [rax + FN_FLAG], FF_CALLED
    jmp .copy
.copied:
    ; yang ga ada gunanya dikasih tau
    xor ebx, ebx
.idle:
    cmp ebx, dword [g_nfn]
    jae .counted
    FNP r12, ebx
    inc ebx
    test dword [r12 + FN_FLAG], FF_CALLED | FF_COPY
    jnz .idle
    ; fungsi bawaan dipanggilnya dari fungsi yang ga pernah dipanggil
    mov ecx, [r12 + FN_TOK]
    shl rcx, 4
    add rcx, [g_tokens]
    mov edx, [rcx + T_LINE]
    mov ecx, [rcx + T_OFF]
    cmp ecx, [g_usr]
    jae .idle
    ; yang dari berkas lain (use>>) emang ga harus kepake semua
    shr edx, US_BITS
    cmp dword [us_nseg], 0
    je .idle_say
    test edx, edx
    jnz .idle
.idle_say:
    call msg_reset
    lea rcx, [s_fn_twice]
    mov edx, [r12 + FN_TOK]
    call msg_ztok
    lea rcx, [s_never]
    call msg_addz
    test dword [r12 + FN_FLAG], FF_SEEN
    jnz .idle_seen
    lea rcx, [s_never2]
    call msg_addz
.idle_seen:
    mov ecx, [r12 + FN_TOK]
    call diag_warn_tok
    jmp .idle
.counted:
    call fn_still
    call rec_all
    ; return yang bisa jadi break biasa
    xor ebx, ebx
.tails:
    cmp ebx, dword [g_nfn]
    jae .tailed
    FNP rax, ebx
    mov ecx, [rax + FN_STMT]
    call fn_tail
    inc ebx
    jmp .tails
.tailed:
    call lp_fold
    ; variabel program yang disentuh fungsi dikasih nomor bit
    mov rcx, [g_nvars]
    inc rcx
    shl rcx, 2
    call mem_alloc
    mov [fb_bit], rax
    mov ecx, [g_nfvl]
    inc ecx
    shl rcx, 2
    call mem_alloc
    mov [fb_vars], rax
    xor esi, esi
    xor edi, edi
.bit:
    cmp esi, [g_nfvl]
    jae .bits
    mov rax, [g_fvl]
    mov ecx, [rax + rsi * 4]
    inc esi
    mov rax, [fb_bit]
    cmp dword [rax + rcx * 4], 0
    jne .bit
    mov rdx, [fb_vars]
    mov [rdx + rdi * 4], ecx
    inc edi
    mov [rax + rcx * 4], edi
    jmp .bit
.bits:
    mov [fb_nbit], edi
    add edi, 31
    shr edi, 5
    mov [fb_words], edi
    lea esi, [edi * 4]
    mov [fb_step], esi
    ; kebanyakan: semua fungsi pake himpunan yang sama, hasilnya cuma kurang teliti
    mov eax, 0x4000000
    xor edx, edx
    mov ecx, dword [g_nfn]
    div ecx
    cmp esi, eax
    jbe .many
    mov dword [fb_step], 0
.many:
    mov ecx, [fb_step]
    imul rcx, [g_nfn]
    lea rsi, [rcx + rsi + 4]
    mov rcx, rsi
    call mem_alloc
    mov [fb_t], rax
    mov rcx, rsi
    call mem_alloc
    mov [fb_w], rax
    mov rcx, [g_nfn]
    inc rcx
    shl rcx, 4
    call mem_alloc
    mov [fb_stack], rax
    ; yang bisa kepanggil dari program utama
    mov dword [fb_top], 0
    xor esi, esi
    mov edi, [sm_main]
    call .reach
.reach_l:
    mov eax, [fb_top]
    test eax, eax
    jz .reached
    dec eax
    mov [fb_top], eax
    mov rcx, [fb_stack]
    mov ecx, [rcx + rax * 4]
    FNP rbx, ecx
    mov esi, [rbx + FN_CLO]
    mov edi, [rbx + FN_CHI]
    call .reach
    jmp .reach_l
.reached:
    ; isi langsung tiap fungsi
    xor r12d, r12d
.own:
    cmp r12d, dword [g_nfn]
    jae .owned
    FNP rbx, r12d
    test dword [rbx + FN_FLAG], FF_USED
    jz .own_next
    mov ecx, r12d
    call fb_of
    mov r13, rax
    mov r14, rdx
    mov esi, [rbx + FN_TL]
    mov edi, [rbx + FN_NT]
.own_t:
    test edi, edi
    jz .own_w
    mov rax, [g_fvl]
    mov ecx, [rax + rsi * 4]
    mov rdx, r13
    call .set_bit
    inc esi
    dec edi
    jmp .own_t
.own_w:
    mov esi, [rbx + FN_STMT]
    STMT rax, esi
    mov edi, [rax + S_PIECES]
.own_s:
    inc esi
    cmp esi, edi
    jae .own_next
    STMT rax, esi
    movzx ecx, word [rax + S_KIND]
    cmp ecx, SK_FOR
    je .own_loop
    cmp ecx, SK_LOOPS
    je .own_loop
    cmp ecx, SK_ASSIGN
    je .own_set
    cmp ecx, SK_INPUT
    je .own_set
    cmp ecx, SK_ADECL
    je .own_set
    cmp ecx, SK_ASET
    jne .own_s
.own_set:
    mov ecx, [rax + S_VAR]
    VARP rdx, ecx
    cmp dword [rdx + VR_FN], 0
    jne .own_s
    mov rdx, r14
    call .set_bit
    jmp .own_s
.own_loop:
    or dword [rbx + FN_FLAG], FF_LOOP
    jmp .own_s
.own_next:
    inc r12d
    jmp .own
.owned:
    ; tarjan: yang dipanggil selalu kelar duluan
    mov dword [fb_top], 0
    mov dword [fb_num], 0
    xor ebx, ebx
.root:
    cmp ebx, dword [g_nfn]
    jae .r
    FNP rax, ebx
    test dword [rax + FN_FLAG], FF_USED
    jz .root_next
    cmp dword [rax + FN_NUM], 0
    jne .root_next
    mov ecx, ebx
    call fn_scc
.root_next:
    inc ebx
    jmp .root
.r:
    ; badan yang ga kepake dikosongin, biar teksnya ga ikut masuk ke hasil
    xor ebx, ebx
.blank:
    cmp ebx, dword [g_nfn]
    jae .blanked
    FNP rax, ebx
    inc ebx
    test dword [rax + FN_FLAG], FF_USED
    jnz .blank
    mov esi, [rax + FN_STMT]
    STMT rcx, esi
    mov edi, [rcx + S_PIECES]
.blank_s:
    inc esi
    cmp esi, edi
    jae .blank
    STMT rcx, esi
    movzx eax, word [rcx + S_KIND]
    mov word [rcx + S_KIND], 0
    mov dword [rcx + S_NPARTS], 0
    cmp eax, SK_OUT
    je .blank_out
    cmp eax, SK_INPUT
    jne .blank_s
.blank_out:
    mov edx, [rcx + S_NPIECES]
    mov eax, [rcx + S_PIECES]
    shl rax, 4
    add rax, [g_pieces]
.blank_p:
    test edx, edx
    jz .blank_s
    mov dword [rax + P_KIND], 0
    add rax, P_SIZE
    dec edx
    jmp .blank_p
.blanked:
    ENDF
; panggilan esi..edi: fungsinya kepake
.reach:
    cmp esi, edi
    jae .rc_r
    mov eax, esi
    shl rax, 4
    add rax, [g_calls]
    mov ecx, [rax + 4]
    inc esi
    FNP rdx, ecx
    inc dword [rdx + FN_USES]
    test dword [rdx + FN_FLAG], FF_USED
    jnz .reach
    or dword [rdx + FN_FLAG], FF_USED
    mov eax, [fb_top]
    inc dword [fb_top]
    mov rdx, [fb_stack]
    mov [rdx + rax * 4], ecx
    jmp .reach
.rc_r:
    ret
; variabel ecx masuk himpunan rdx
.set_bit:
    mov rax, [fb_bit]
    mov ecx, [rax + rcx * 4]
    test ecx, ecx
    jz .sb_r
    dec ecx
    mov eax, ecx
    shr eax, 5
    lea rdx, [rdx + rax * 4]
    and ecx, 31
    mov eax, 1
    shl eax, cl
    or [rdx], eax
.sb_r:
    ret

; loop yang jadi ujung fungsi (def-nya statement ecx): return di dalamnya sama aja kayak break
FUNC fn_tail
    mov r12d, ecx
    STMT r13, ecx
    test word [r13 + S_MODE], 2
    jz .r
    inc ecx
    mov edx, [r13 + S_PIECES]
    call .block
    ; masih ada return yang lompat?
    mov ecx, r12d
    mov edx, [r13 + S_PIECES]
.left:
    inc ecx
    cmp ecx, edx
    jae .none
    STMT rax, ecx
    cmp word [rax + S_KIND], SK_BREAK
    jne .left
    cmp word [rax + S_MODE], 0
    je .left
    cmp [rax + S_VAR], r12d
    jne .left
    jmp .r
.none:
    movzx eax, word [r13 + S_MODE]
    and eax, ~2
    mov [r13 + S_MODE], ax
.r:
    ENDF
; statement ecx..edx ada di ujung: cari yang paling belakang
.block:
    cmp ecx, edx
    jae .b_r
.b_l:
    mov esi, ecx
    STMT rax, ecx
    inc ecx
    movzx r8d, word [rax + S_KIND]
    cmp r8d, SK_IF
    je .b_skip
    cmp r8d, SK_FOR
    je .b_skip
    cmp r8d, SK_LOOPS
    je .b_skip
    cmp r8d, SK_ELSE
    je .b_skip
    cmp r8d, SK_GROUP
    jne .b_n
.b_skip:
    mov ecx, [rax + S_PIECES]
.b_n:
    cmp ecx, edx
    jb .b_l
    cmp r8d, SK_FOR
    je .loop
    cmp r8d, SK_LOOPS
    je .loop
    cmp r8d, SK_IF
    je .b_in
    cmp r8d, SK_GROUP
    je .b_in
    cmp r8d, SK_ELSE
    jne .b_r
    push qword [rax + S_VAR]
    lea ecx, [esi + 1]
    mov edx, [rax + S_PIECES]
    call .block
    pop rsi
    mov esi, esi
    STMT rax, esi
.b_in:
    lea ecx, [esi + 1]
    mov edx, [rax + S_PIECES]
    jmp .block
.b_r:
    ret
; loop esi (alamat rax). loop di dalamnya lagi ga ikut: break-nya cuma keluar satu lapis
.loop:
    mov edi, [rax + S_PIECES]
    lea ecx, [esi + 1]
.l_l:
    cmp ecx, edi
    jae .b_r
    STMT rdx, ecx
    inc ecx
    movzx r8d, word [rdx + S_KIND]
    cmp r8d, SK_FOR
    je .l_skip
    cmp r8d, SK_LOOPS
    je .l_skip
    cmp r8d, SK_BREAK
    jne .l_l
    cmp word [rdx + S_MODE], 0
    je .l_l
    cmp [rdx + S_VAR], r12d
    jne .l_l
    mov word [rdx + S_MODE], 0
    mov [rdx + S_VAR], esi
    or word [rax + S_MODE], 1
    jmp .l_l
.l_skip:
    mov ecx, [rdx + S_PIECES]
    jmp .l_l

; kelompok fungsi yang saling manggil, mulai dari ecx. tumpukannya di belakang fb_stack
FUNC fn_scc
    xor r15d, r15d                  ; dalamnya tumpukan jalan
    mov r14, [g_nfn]
    shl r14, 2
    add r14, [fb_stack]             ; per lapis: fungsi, panggilan berikutnya
.enter:
    mov [r14 + r15 * 8], ecx
    FNP rbx, ecx
    mov eax, [rbx + FN_CLO]
    mov [r14 + r15 * 8 + 4], eax
    inc r15d
    inc dword [fb_num]
    mov eax, [fb_num]
    mov [rbx + FN_NUM], eax
    mov [rbx + FN_LOW], eax
    or dword [rbx + FN_FLAG], FF_OPEN
    mov eax, [fb_top]
    inc dword [fb_top]
    mov rdx, [fb_stack]
    mov [rdx + rax * 4], ecx
.step:
    mov ecx, [r14 + r15 * 8 - 8]
    FNP rbx, ecx
    mov eax, [r14 + r15 * 8 - 4]
    cmp eax, [rbx + FN_CHI]
    jae .leave
    inc dword [r14 + r15 * 8 - 4]
    shl rax, 4
    add rax, [g_calls]
    mov ecx, [rax + 4]
    FNP rdx, ecx
    cmp dword [rdx + FN_NUM], 0
    je .enter
    test dword [rdx + FN_FLAG], FF_OPEN
    jz .step
    mov eax, [rdx + FN_NUM]
    cmp eax, [rbx + FN_LOW]
    jae .step
    mov [rbx + FN_LOW], eax
    jmp .step
.leave:
    mov eax, [rbx + FN_LOW]
    cmp eax, [rbx + FN_NUM]
    jne .up
    mov r12d, ecx
    call fn_group
.up:
    dec r15d
    jz .r
    mov eax, [rbx + FN_LOW]
    mov ecx, [r14 + r15 * 8 - 8]
    FNP rdx, ecx
    cmp eax, [rdx + FN_LOW]
    jae .step
    mov [rdx + FN_LOW], eax
    jmp .step
.r:
    ENDF

; satu kelompok: dari puncak tumpukan sampai fungsi r12d
FUNC fn_group
    mov ecx, r12d
    call fb_of
    mov r13, rax
    mov r14, rdx
    ; himpunan semua anggota + yang mereka panggil digabung ke r12d
    mov r15d, [fb_top]
    xor edi, edi                    ; ada yang manggil sesama anggota?
.m:
    dec r15d
    mov rax, [fb_stack]
    mov ecx, [rax + r15 * 4]
    FNP rbx, ecx
    push rcx
    push rcx
    call .join
    mov esi, [rbx + FN_CLO]
.e:
    cmp esi, [rbx + FN_CHI]
    jae .m_next
    mov eax, esi
    shl rax, 4
    add rax, [g_calls]
    mov ecx, [rax + 4]
    inc esi
    FNP rdx, ecx
    test dword [rdx + FN_FLAG], FF_OPEN
    jnz .self
    call .join
    jmp .e
.self:
    mov edi, FF_REC | FF_REAL
    jmp .e
.m_next:
    pop rcx
    pop rcx
    cmp ecx, r12d
    jne .m
    ; hasilnya dibagiin balik
    mov esi, [fb_top]
    mov [fb_top], r15d
    push rsi
    push rsi
.d:
    dec esi
    mov rax, [fb_stack]
    mov ecx, [rax + rsi * 4]
    FNP rbx, ecx
    and dword [rbx + FN_FLAG], ~FF_OPEN
    test dword [rbx + FN_FLAG], FF_SOFT
    jnz .d_soft
    or [rbx + FN_FLAG], edi
.d_soft:
    cmp ecx, r12d
    je .d_last
    call fb_of
    push rdx
    push rdx
    mov rcx, rax
    mov rdx, r13
    call fb_or
    pop rcx
    pop rcx
    mov rdx, r14
    call fb_or
.d_last:
    cmp esi, r15d
    ja .d
    pop rsi
    pop rsi
.w:
    dec esi
    mov rax, [fb_stack]
    FNP rbx, [rax + rsi * 4]
    call fn_weigh
    cmp esi, r15d
    ja .w
    ENDF
; himpunan fungsi ecx digabung ke r13 / r14
.join:
    call fb_of
    push rdx
    push rdx
    mov rdx, rax
    mov rcx, r13
    call fb_or
    pop rdx
    pop rdx
    mov rcx, r14
    jmp fb_or

; fungsi rbx: segede apa, ditempel atau dipanggil beneran?
FUNC fn_weigh
    test dword [rbx + FN_FLAG], FF_SOFT
    jnz .r
    mov esi, [rbx + FN_CLO]
    mov r12d, [rbx + FN_COST]
    xor r13d, r13d
.e:
    cmp esi, [rbx + FN_CHI]
    jae .weighed
    mov eax, esi
    shl rax, 4
    add rax, [g_calls]
    FNP rdx, [rax + 4]
    inc esi
    mov eax, [rdx + FN_FLAG]
    test eax, FF_REAL
    jnz .e
    and eax, FF_LOOP
    or [rbx + FN_FLAG], eax
    add r12d, [rdx + FN_COST]
    mov eax, [rdx + FN_DEEP]
    inc eax
    cmp eax, r13d
    jbe .e
    mov r13d, eax
    jmp .e
.weighed:
    mov [rbx + FN_COST], r12d
    mov [rbx + FN_DEEP], r13d
    cmp dword [rbx + FN_EXT], 0
    jne .real
    test dword [rbx + FN_FLAG], FF_REAL
    jnz .r
    cmp r12d, BIG_FN
    ja .real
    cmp r13d, DEEP_FN
    ja .real
    cmp dword [rbx + FN_USES], 1
    jbe .r
    cmp r12d, SMALL_FN
    ja .real
    imul r12d, [rbx + FN_USES]
    cmp r12d, BIG_FN
    jbe .r
.real:
    or dword [rbx + FN_FLAG], FF_REAL
.r:
    ENDF

; fungsi rekursif yang modal atau hasilnya teks butuh kotak titipan: rumah aslinya punya yang lagi jalan
FUNC fn_spare
    mov dword [sm_fn], 0
    xor esi, esi
.f:
    cmp esi, dword [g_nfn]
    jae .r
    FNP rbx, esi
    inc esi
    mov eax, [rbx + FN_RVAR]
    mov [rbx + FN_OUT], eax
    test dword [rbx + FN_FLAG], FF_REC
    jz .f
    cmp dword [rbx + FN_TYPE], TY_STR
    jne .pars
    ; semua jalannya berakhir di return nilai? abis variabel hasilnya diisi ga ada yang dipanggil lagi,
    ; jadi rumahnya boleh satu dipake bareng
    mov eax, [rbx + FN_FLAG]
    and eax, FF_TAIL | FF_BARE
    cmp eax, FF_TAIL
    je .pars
    mov ecx, [rbx + FN_TOK]
    mov edx, TY_STR
    call var_anon
    mov [rbx + FN_OUT], eax
.pars:
    mov edi, [rbx + FN_NPAR]
    mov r12d, [rbx + FN_PAR]
    shl r12, 4
    add r12, [g_pars]
.p:
    test edi, edi
    jz .f
    dec edi
    cmp dword [r12 + PR_TYPE], TY_STR
    jne .p_next
    mov ecx, [r12 + PR_TOK]
    mov edx, TY_STR
    call var_anon
    mov [r12 + PR_TOK], eax
.p_next:
    add r12, PR_SIZE
    jmp .p
.r:
    ENDF
