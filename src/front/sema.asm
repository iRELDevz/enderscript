RODATA
s_semantic   db "semantic", 0
s_type       db "type", 0
s_undef      db "undefined variable '", 0
s_var_q      db "variable '", 0
s_already_as db "' is already declared as ", 0
s_an_int     db "an int variable", 0
s_a_str      db "a str variable", 0
s_a_bool     db "a bool variable", 0
s_a_float    db "a float variable", 0
s_already_at db "' is already declared at line ", 0
s_latest     db ", the latest declaration claims the value", 0
s_cannot     db "cannot assign ", 0
s_to         db " to ", 0
s_variable_q db " variable '", 0
s_array_q    db " array '", 0
s_int_lit    db "int literal ", 0
s_outside    db " is outside -2147483648..2147483647", 0
s_outside_u  db " is outside 0..4294967295", 0
s_flt_big    db "float literal is larger than 1.7976931348623157e+308", 0
s_str_long   db "string is longer than 16000000 bytes", 0
s_mode1      db "unknown print mode '.", 0
s_mode2      db "', expected '.s'", 0
s_overflow   db "integer overflow in constant expression, the result wraps to ", 0
s_div_zero   db "division by zero", 0
s_operator   db "operator '", 0
s_needs_bin  db "' needs int operands, got ", 0
s_needs_num  db "' needs int or float operands, got ", 0
s_needs_two  db "' needs two numbers or two str operands, got ", 0
s_and        db " and ", 0
s_needs_un   db "' needs an int or float operand, got ", 0
op_chars     db " +-*/%-"
s_cmp1       db "cannot compare ", 0
s_with       db " with ", 0
s_need_cond  db "condition needs a bool or a comparison like 'x is 1', got ", 0
s_in_if1     db "variable '", 0
s_in_if2     db "' must be declared before the if block", 0
s_str_if1    db "cannot declare str variable '", 0
s_str_if2    db "' inside an if block", 0
s_in_loop2   db "' must be declared before the loop", 0
s_str_loop2  db "' inside a loop", 0
s_count1     db "loop count must be int, got ", 0
s_range_int  db "range needs int values, got ", 0
s_range_0    db "range step cannot be 0", 0
s_range_big  db "range is longer than 2147483647", 0
s_in_bool    db "cannot read input into bool variable '", 0
s_lvar1      db "loop variable '", 0
s_lvar2      db "' must be int, it is declared as ", 0
cmp_chars    db "   <><>"
s_tn_int     db "int", 0
s_tn_str     db "str", 0
s_tn_bool    db "bool", 0
s_tn_null    db "null", 0
s_tn_float   db "float", 0
s_true       db "true"
s_false      db "false"
s_null       db "null"
s_an_int_arr db "an int array", 0
s_a_str_arr  db "a str array", 0
s_a_bool_arr db "a bool array", 0
s_a_flt_arr  db "a float array", 0
s_not_arr    db "' is not an array", 0
s_len_type   db "'.len' needs an array or a str, got ", 0
s_conv1      db "cannot turn ", 0
s_conv2      db " into ", 0
s_chr_type   db "only a letter of a str can be taken with '[ ]', got ", 0
s_chr_idx    db "text index must be int, got ", 0
s_chr_low1   db "text index ", 0
s_chr_low2   db " is too small, the first letter is number 1", 0
s_chr_set    db "letters of text '", 0
s_chr_set2   db "' can only be read, not changed", 0
s_rnd_type   db "'random' needs int values, got ", 0
s_rnd_two    db "'random' needs two values, like 'random(1, 6)'", 0
s_size_type  db "'.size' needs a str, got ", 0
s_byte_type  db "'byte' needs a str and an int, got ", 0
s_char_type  db "'char' needs an int, got ", 0
s_byte_two   db "'byte' needs two or three values, like 'byte(text, 1)' or 'byte(text, 1, 4)'", 0
s_num_size   db "the number of bytes must be written as 1 to 4, or as -1 to -4 for the reverse order", 0
s_cut_two    db "' needs two or three values, like '", 0
s_cut_like   db "(text, 1, 5)'", 0
s_find_like  db '(text, "a")', "'", 0
s_cut_type   db "' needs a str and int values, got ", 0
s_find_type  db "' needs two str values and maybe an int, got ", 0
s_char_one   db "'char' needs one or two values, like 'char(65)' or 'char(1000, 4)'", 0
s_lone1      db "the result of '", 0
s_lone2      db "' is not used", 0
; fungsi yang sebenernya operasi: nama, panjangnya, banyak modalnya, operasinya
w_ops        db "random  ", 6, 2, OP_RAND, 0
             db "byte    ", 4, 2, OP_BYTE, 0
             db "char    ", 4, 1, OP_CHAR, 0
             db "uint    ", 4, 1, OP_TOUNS, 0
             db "cut     ", 3, 3, OP_CUT, 0
             db "cutbyte ", 7, 3, OP_CUTB, 0
             db "find    ", 4, 3, OP_FIND, 0
             db "findbyte", 8, 3, OP_FINDB, 0
W_OPS equ ($ - w_ops) / 12
s_arr_q      db "array '", 0
s_need_idx   db "' needs an index, like ", 0
s_idx_one    db "[1]", 0
s_idx_type   db "array index must be int, got ", 0
s_idx1       db "index ", 0
s_idx2       db " is outside 1..", 0
s_idx3       db " of array '", 0
s_has        db "' has ", 0
s_elems_got  db " elements, got ", 0
s_values     db " values", 0
s_arr_size   db "array size must be between 1 and 1048576", 0
s_data_big   db "variables and arrays need more than 1536 MB in total", 0
s_decl_with  db "' is already declared with ", 0
s_elements   db " elements", 0
s_arr_blk1   db "cannot declare array '", 0

BSS
last_slot resq 1
last_hash resd 2
ca_arr    resq 1
sm_carry  resq 1
sm_bdepth resq 1
sm_chr    resq 1         ; node huruf teks yang lagi dibandingin: ga perlu jadi teks beneran
g_join    resd 1         ; ada teks yang disambung pas jalan
sm_lone   resd 1         ; ada yang tadinya numpang perbandingan ternyata bool yang berdiri sendiri
cj_and    resd 1
flt_work  resb F_WORK
g_fltio   resd 1                ; 1 = ada float yang dicetak atau dibaca
g_extra   resd 1                ; 1 = ada yang butuh rt/extra.asm
g_cut     resd 1                ; banyak cut sama find
cj_or     resd 1
cj_orn    resd 1
cj_pend   resd 1
sm_bstack resq MAX_NEST + 1
sm_bkind  resq MAX_NEST + 1

CODE

tok_text:
    mov eax, ecx
    shl rax, 4
    add rax, [g_tokens]
    mov edx, [rax + T_LEN]
    mov eax, [rax + T_OFF]
    add rax, [g_src]
    ret

tok_line:
    mov eax, ecx
    shl rax, 4
    add rax, [g_tokens]
    mov eax, [rax + T_LINE]
    ret

type_name:
    lea rax, [s_tn_int]
    cmp ecx, TY_INT
    je .r
    lea rax, [s_tn_str]
    cmp ecx, TY_STR
    je .r
    lea rax, [s_tn_bool]
    cmp ecx, TY_BOOL
    je .r
    lea rax, [s_tn_float]
    cmp ecx, TY_FLOAT
    je .r
    lea rax, [s_tn_uint]
    cmp ecx, TY_UINT
    je .r
    lea rax, [s_tn_null]
.r:
    ret

pool_add:
    mov r8, [g_pool]
    add r8, [g_pool_len]
    add [g_pool_len], rdx
.loop:
    test rdx, rdx
    jz .end
    mov al, [rcx]
    mov [r8], al
    inc rcx
    inc r8
    dec rdx
    jmp .loop
.end:
    ret

new_piece:
    mov rax, [g_npieces]
    inc qword [g_npieces]
    shl rax, 4
    add rax, [g_pieces]
    mov [rax + P_KIND], ecx
    mov [rax + P_A], edx
    mov dword [rax + P_B], 0
    ret

value_pos:
    cmp byte [rcx + V_KIND], VK_EXPR
    jne .leaf
    cmp byte [rcx + V_NEG], OP_NEG
    je .neg
    cmp byte [rcx + V_NEG], OP_UDIV
    jae .left
    cmp byte [rcx + V_NEG], OP_TOINT
    jae .neg
.left:
    mov eax, [rcx + V_DATA]
    shl rax, 4
    add rax, [g_parts]
    mov rcx, rax
    jmp value_pos
.neg:
    mov edx, [rcx + V_TOK]
    ret
.leaf:
    movzx eax, byte [rcx + V_NEG]
    mov edx, [rcx + V_TOK]
    sub edx, eax
    ret

node_ptr:
    mov eax, ecx
    shl rax, 4
    add rax, [g_parts]
    ret

set_const:
    mov rcx, rbx
    call value_pos
    mov byte [rbx + V_KIND], VK_INT
    mov byte [rbx + V_NEG], 0
    mov byte [rbx + V_BAD], 0
    mov [rbx + V_TOK], edx
    mov [rbx + V_DATA], r10d
    ret

copy_node:
    mov eax, [rcx]
    mov [rbx], eax
    mov eax, [rcx + 4]
    mov [rbx + 4], eax
    mov eax, [rcx + 8]
    mov [rbx + 8], eax
    mov eax, [rcx + 12]
    mov [rbx + 12], eax
    ret

; int(x), float(x), str(x), teks.len, random(a, b), teks[n], operasi per bit, .. di node rcx -> eax = jenis
; hasilnya
FUNC check_conv, 16
    mov rbx, rcx
    movzx r12d, byte [rbx + V_NEG]
    PART r13, [rbx + V_DATA]
    mov rcx, r13
    call check_value
    mov r14d, eax
    cmp r12d, OP_BAND
    jae .big_ok
    cmp r12d, OP_TOFLT
    je .big_ok
    cmp r12d, OP_PACK
    je .big_ok
    cmp r12d, OP_TOSTR
    je .big_ok
    cmp r12d, OP_TOUNS
    jne .big_no
.big_ok:
    and byte [r13 + V_BAD], ~VB_BIG
.big_no:
    mov rcx, r13
    call value_finish
    cmp r12d, OP_BAND
    jae .bits
    cmp r12d, OP_TOUNS
    je .to_uns
    mov byte [rbx + V_BAD], VB_FAIL ; jangan digeser, jangan dibuang
    cmp r12d, OP_BYTE
    je .byte
    cmp r12d, OP_SIZE
    je .size
    cmp r12d, OP_RAND
    je .rand
    cmp r12d, OP_NUM
    je .num
    cmp r12d, OP_CUT
    jae .cut
    cmp r12d, OP_PACK
    je .pack
    cmp r12d, OP_SLEN
    je .len
    cmp r12d, OP_CHAR
    je .char
    cmp r12d, OP_TOSTR
    je .to_str
    cmp r14d, TY_STR
    je .text
    cmp r12d, OP_TOFLT
    je .to_flt
    cmp r14d, TY_INT
    je .same
    cmp r14d, TY_FLOAT
    jne .bad
    cmp byte [r13 + V_KIND], VK_FLT
    jne .int
    mov eax, [r13 + V_DATA]
    mov edx, [r13 + V_DATA + 4]
    call flt_int
    mov r10d, eax
    call set_const
.int:
    mov eax, TY_INT
    ENDF
.to_flt:
    cmp r14d, TY_FLOAT
    je .same
    cmp r14d, TY_INT
    jne .bad
    test byte [r13 + V_BAD], VB_UNS
    jz .flt
    mov ecx, [rbx + V_DATA]
    call un_float
    PART rcx, eax
    call copy_node
.flt:
    mov eax, TY_FLOAT
    ENDF
    ; emang udah jenis itu
.same:
    mov rcx, r13
    call copy_node
    and byte [rbx + V_BAD], ~VB_UNS
    mov eax, r14d
    ENDF
    ; uint(x)
.to_uns:
    cmp r14d, TY_INT
    jne .uns_flt
    mov rcx, r13
    call copy_node
    or byte [rbx + V_BAD], VB_UNS
    jmp .int
.uns_flt:
    mov byte [rbx + V_BAD], VB_FAIL | VB_UNS
    cmp r14d, TY_FLOAT
    je .int
    cmp r14d, TY_STR
    jne .bad
    ; teks: dijadiin float dulu
    mov dword [g_extra], 1
    mov dword [g_fltio], 1
    call un_dup
    mov dword [rdx], VK_EXPR | OP_TOFLT << 8 | TY_FLOAT << 16 | VB_FAIL << 24
    mov [rbx + V_DATA], eax
    jmp .int
.to_str:
    cmp r14d, TY_STR
    je .same
    cmp r14d, TY_NULL
    je .bad
    cmp r14d, TY_FLOAT
    jne .str_int
    mov dword [g_fltio], 1
    jmp .str_run
.str_int:
    cmp byte [r13 + V_KIND], VK_BOOL
    je .str_bool
    cmp byte [r13 + V_KIND], VK_INT
    je .str_lit
    test byte [r13 + V_BAD], VB_UNS
    jz .str_run
    mov byte [rbx + V_NEG], OP_UTOS
.str_run:
    mov dword [g_extra], 1
    mov dword [g_join], 1
.str:
    mov eax, TY_STR
    ENDF
    ; udah ketauan: jadi teks konstan
.str_bool:
    mov rsi, [g_pool_len]
    lea rcx, [s_true]
    mov edx, 4
    cmp dword [r13 + V_DATA], 0
    jne .str_add
    lea rcx, [s_false]
    mov edx, 5
    jmp .str_add
.str_lit:
    mov rsi, [g_pool_len]
    mov ecx, [r13 + V_DATA]
    test byte [r13 + V_BAD], VB_UNS
    jnz .str_dec
    test ecx, ecx
    jns .str_dec
    lea rcx, [s_minus_char]
    mov edx, 1
    call pool_add
    mov ecx, [r13 + V_DATA]
    neg ecx
.str_dec:
    call u64_to_dec
    mov rcx, rax
.str_add:
    call pool_add
    mov rcx, rbx
    call value_pos
    mov [rbx + V_TOK], edx
    mov byte [rbx + V_KIND], VK_STR
    mov byte [rbx + V_NEG], 0
    mov byte [rbx + V_BAD], 0
    mov [rbx + V_DATA], esi
    mov rax, [g_pool_len]
    sub eax, esi
    mov [rbx + V_DATA + 4], eax
    jmp .str

    ; per bit: int doang
.bits:
    cmp r14d, TY_INT
    jne .bad_bits
    call .right
    cmp r14d, TY_INT
    jne .bad_bits
    mov al, [r15 + V_BAD]
    cmp r12d, OP_BSHL
    jb .b_uns
    and al, VB_FAIL                 ; geseran: ikut yang kiri doang
.b_uns:
    or al, [r13 + V_BAD]
    mov [rbx + V_BAD], al
    and eax, VB_UNS
    mov [L(0)], eax
    jz .b_signed
    cmp r12d, OP_BSHR
    jne .b_signed
    mov byte [rbx + V_NEG], OP_USHR
.b_signed:
    cmp byte [r13 + V_KIND], VK_INT
    jne .int
    cmp byte [r15 + V_KIND], VK_INT
    jne .int
    mov r10d, [r13 + V_DATA]
    mov ecx, [r15 + V_DATA]
    cmp r12d, OP_BOR
    jb .b_and
    je .b_or
    cmp r12d, OP_BSHL
    jb .b_xor
    je .b_shl
    cmp dword [L(0)], 0
    jne .b_shr
    sar r10d, cl
    jmp .b_put
.b_shr:
    shr r10d, cl
    jmp .b_put
.b_and:
    and r10d, ecx
    jmp .b_put
.b_or:
    or r10d, ecx
    jmp .b_put
.b_xor:
    xor r10d, ecx
    jmp .b_put
.b_shl:
    shl r10d, cl
.b_put:
    call set_const
    mov eax, [L(0)]
    or [rbx + V_BAD], al
    jmp .int
.bad_bits:
    call msg_reset
    lea rcx, [s_operator]
    call msg_addz
    mov ecx, [rbx + V_TOK]
    call msg_tok
    lea rcx, [s_needs_bin]
    call msg_addz
    mov ecx, r14d
    jmp .bad_name
; operand kanan dicek -> r15 = nodenya, r14d = jenisnya
.right:
    PART r15, [rbx + V_DATA + 4]
.right_go:
    push r12
    push r12
    mov rcx, r15
    call check_value
    mov r14d, eax
    mov rcx, r15
    cmp r12d, OP_BAND
    jb .right_big
    and byte [r15 + V_BAD], ~VB_BIG
.right_big:
    call value_finish
    pop r12
    pop r12
    ret

.byte:
    lea rsi, [s_byte_type]
    cmp r14d, TY_STR
    jne .bad_type
    call .right
    lea rsi, [s_byte_type]
    cmp r14d, TY_INT
    jne .bad_type
    cmp byte [r15 + V_KIND], VK_INT
    jne .text
    cmp dword [r15 + V_DATA], 1
    jl .char_low
    jmp .text
    ; byte(teks, angka, banyak)
.num:
    lea rsi, [s_byte_type]
    cmp r14d, TY_STR
    jne .bad_type
    PART rax, [rbx + V_DATA + 4]
    mov byte [rax + V_TYPE], TY_INT
    mov byte [rax + V_BAD], VB_FAIL
    mov [L(0)], rax
    PART r15, [rax + V_DATA]
    call .right_go
    lea rsi, [s_byte_type]
    cmp r14d, TY_INT
    jne .bad_type
    cmp byte [r15 + V_KIND], VK_INT
    jne .num_n
    cmp dword [r15 + V_DATA], 1
    jl .char_low
.num_n:
    mov rax, [L(0)]
    PART r15, [rax + V_DATA + 4]
    call .right_go
    call .num_size
    jmp .text
    ; banyak byte di node r15: harus langsung ditulis
.num_size:
    cmp byte [r15 + V_KIND], VK_INT
    jne .num_bad
    mov eax, [r15 + V_DATA]
    test eax, eax
    jz .num_bad
    add eax, 4
    cmp eax, 8
    ja .num_bad
    ret
.num_bad:
    call msg_reset
    lea rcx, [s_num_size]
    call msg_addz
    mov rcx, r15
    call value_pos
    lea rcx, [s_semantic]
    call diag_error_tok
    ; char(angka, banyak)
.pack:
    lea rsi, [s_char_type]
    cmp r14d, TY_INT
    jne .bad_type
    call .right
    call .num_size
    cmp byte [r13 + V_KIND], VK_INT
    jne .str_run
    ; udah ketauan: jadi teks konstan. byte-bytenya disusun di node banyaknya
    mov edx, [r15 + V_DATA]
    mov eax, [r13 + V_DATA]
    test edx, edx
    jns .pack_front
    neg edx
    jmp .pack_put
.pack_front:
    mov r8d, eax
    xor eax, eax
    mov ecx, edx
.pack_l:
    shl eax, 8
    movzx esi, r8b
    or eax, esi
    shr r8d, 8
    dec ecx
    jnz .pack_l
.pack_put:
    mov [r15 + V_DATA], eax
    mov rsi, [g_pool_len]
    lea rcx, [r15 + V_DATA]
    jmp .str_add
    ; cut(teks, angka, angka), find(teks, teks, angka)
.cut:
    inc dword [g_cut]
    lea rsi, [s_cut_type]
    mov edi, TY_INT
    cmp r12d, OP_FIND
    jb .cut_go
    lea rsi, [s_find_type]
    mov edi, TY_STR
.cut_go:
    cmp r14d, TY_STR
    jne .bad_call
    PART rax, [rbx + V_DATA + 4]
    mov byte [rax + V_TYPE], TY_INT
    mov byte [rax + V_BAD], VB_FAIL
    mov [L(0)], rax
    PART r15, [rax + V_DATA]
    call .right_go
    cmp r14d, edi
    jne .bad_call
    cmp edi, TY_INT
    jne .cut_last
    cmp byte [r15 + V_KIND], VK_INT
    jne .cut_last
    cmp dword [r15 + V_DATA], 1
    jl .char_low
.cut_last:
    mov rax, [L(0)]
    PART r15, [rax + V_DATA + 4]
    call .right_go
    cmp r14d, TY_INT
    jne .bad_call
    cmp r12d, OP_FIND
    jb .str
    cmp byte [r15 + V_KIND], VK_INT
    jne .int
    cmp dword [r15 + V_DATA], 1
    jl .char_low
    jmp .int
.bad_call:
    call msg_reset
    mov cl, "'"
    call msg_addc
    mov ecx, [rbx + V_TOK]
    call msg_tok
    mov rcx, rsi
    call msg_addz
    mov ecx, r14d
    jmp .bad_name
.size:
    lea rsi, [s_size_type]
    cmp r14d, TY_STR
    jne .bad_type
    jmp .int
    ; char(n): yang angkanya udah ketauan jadi teks konstan
.make:
    call .right
    lea rsi, [s_char_type]
    cmp r14d, TY_INT
    jne .bad_type
    cmp byte [r15 + V_KIND], VK_INT
    jne .char_ok
    mov rsi, [g_pool_len]
    lea rcx, [r15 + V_DATA]
    mov edx, 1
    jmp .str_add
.char:
    cmp byte [r13 + V_KIND], VK_NULL
    je .make
    cmp r14d, TY_STR
    lea rsi, [s_chr_type]
    jne .bad_type
    call .right
    cmp r14d, TY_INT
    jne .char_idx
    cmp byte [r15 + V_KIND], VK_INT
    jne .char_ok
    cmp dword [r15 + V_DATA], 1
    jl .char_low
.char_ok:
    mov dword [g_extra], 1
    cmp [sm_chr], rbx
    je .str
    mov dword [g_join], 1
    jmp .str
.char_idx:
    lea rsi, [s_chr_idx]
    mov rbx, r15
    jmp .bad_type
.char_low:
    call msg_reset
    lea rcx, [s_chr_low1]
    call msg_addz
    mov ecx, [r15 + V_DATA]
    test ecx, ecx
    jns .low_pos
    mov cl, '-'
    call msg_addc
    mov ecx, [r15 + V_DATA]
    neg ecx
.low_pos:
    call msg_addu
    lea rcx, [s_chr_low2]
    call msg_addz
    mov rcx, r15
    call value_pos
    lea rcx, [s_semantic]
    call diag_error_tok

.text:
    mov dword [g_extra], 1
    cmp r12d, OP_TOFLT
    jne .int
    mov dword [g_fltio], 1
    jmp .flt
.len:
    cmp r14d, TY_STR
    je .text
    lea rsi, [s_len_type]
    jmp .bad_type
.rand:
    cmp r14d, TY_INT
    jne .bad_rand
    PART r15, [rbx + V_DATA + 4]
    mov rcx, r15
    call check_value
    mov r14d, eax
    mov rcx, r15
    call value_finish
    cmp r14d, TY_INT
    je .text
.bad_rand:
    lea rsi, [s_rnd_type]
.bad_type:
    call msg_reset
    mov rcx, rsi
    call msg_addz
    mov ecx, r14d
    jmp .bad_name
.bad:
    call msg_reset
    lea rcx, [s_conv1]
    call msg_addz
    mov ecx, r14d
    call type_name
    mov rcx, rax
    call msg_addz
    lea rcx, [s_conv2]
    call msg_addz
    mov ecx, TY_INT
    cmp r12d, OP_TOINT
    je .bad_name
    mov ecx, TY_STR
    cmp r12d, OP_TOSTR
    je .bad_name
    mov ecx, TY_UINT
    cmp r12d, OP_TOUNS
    je .bad_name
    mov ecx, TY_FLOAT
.bad_name:
    call type_name
    mov rcx, rax
    call msg_addz
    lea rcx, [s_type]
    mov edx, [rbx + V_TOK]
    call diag_error_tok

; panggilan random(a, b), byte(teks, n), char(n), cut, sama find dijadiin operasi biasa, kecuali programnya
; punya fungsi itu sendiri
rand_prep:
    push rbx
    xor ebx, ebx
.l:
    lea eax, [rbx + rbx * 2]
    lea rcx, [w_ops]
    lea rcx, [rcx + rax * 4]
    call op_prep
    inc ebx
    cmp ebx, W_OPS
    jb .l
    pop rbx
    ret
; rcx = satu baris w_ops
FUNC op_prep
    mov r13, rcx
    cmp dword [g_ncall], 0
    je .r
    xor esi, esi
.fn:
    cmp esi, dword [g_nfn]
    jae .own_no
    FNP rax, esi
    inc esi
    mov ecx, [rax + FN_TOK]
    call .is_rand
    jne .fn
    jmp .r
.own_no:
    xor esi, esi
.l:
    cmp esi, dword [g_nparts]
    jae .r
    PART rbx, esi
    inc esi
    cmp byte [rbx + V_KIND], VK_CALL
    jne .l
    mov ecx, [rbx + V_TOK]
    call .is_rand
    jne .l
    mov r14d, [rbx + V_DATA + 4]
    cmp r14d, NO_EXPR
    je .count
    PART rdi, r14d
    mov ecx, [rdi + V_DATA + 4]
    cmp byte [r13 + 9], 1
    je .one
    cmp ecx, NO_EXPR
    je .count
    PART r12, ecx
    cmp byte [r13 + 9], 3
    je .three
    mov r8d, [r12 + V_DATA + 4]
    cmp r8d, NO_EXPR
    jne .third
    mov al, [r13 + 10]
    mov byte [rbx + V_KIND], VK_EXPR
    mov [rbx + V_NEG], al
    mov eax, [rdi + V_DATA]
    mov [rbx + V_DATA], eax
    mov eax, [r12 + V_DATA]
    mov [rbx + V_DATA + 4], eax
    jmp .l
    ; byte(teks, n, banyak) = OP_NUM(teks, OP_PAIR(n, banyak))
.third:
    cmp byte [r13 + 10], OP_BYTE
    jne .count
    PART r9, r8d
    cmp dword [r9 + V_DATA + 4], NO_EXPR
    jne .count
    mov r8d, [r9 + V_DATA]
    mov al, OP_NUM
    jmp .pair_op
    ; cut(teks, a, b) = OP_CUT(teks, OP_PAIR(a, b)). modal ketiganya boleh ga ditulis: cut sampai ujung (-1),
    ; find dari depan (1). node barunya pake node modal
.three:
    mov r8d, [r12 + V_DATA + 4]
    cmp r8d, NO_EXPR
    je .short
    PART r9, r8d
    cmp dword [r9 + V_DATA + 4], NO_EXPR
    jne .count
    mov r8d, [r9 + V_DATA]
    jmp .pair
.short:
    mov r8d, ecx
.pair:
    mov al, [r13 + 10]
.pair_op:
    mov byte [rbx + V_KIND], VK_EXPR
    mov [rbx + V_NEG], al
    mov eax, [rdi + V_DATA]
    mov [rbx + V_DATA], eax
    mov [rbx + V_DATA + 4], r14d
    mov eax, [rbx + V_TOK]
    mov [rdi + V_TOK], eax
    mov dword [rdi], VK_EXPR | OP_PAIR << 8 | TY_INT << 16
    mov eax, [r12 + V_DATA]
    mov [rdi + V_DATA], eax
    mov [rdi + V_DATA + 4], r8d
    cmp r8d, ecx
    jne .l
    mov eax, [rbx + V_TOK]
    mov [r12 + V_TOK], eax
    mov dword [r12], VK_INT | TY_INT << 16
    mov dword [r12 + V_DATA + 4], 0
    mov eax, -1
    cmp byte [r13 + 10], OP_FIND
    jb .last
    mov eax, 1
.last:
    mov [r12 + V_DATA], eax
    jmp .l
    ; char(n) = huruf dari null: node modalnya dipake buat null-nya
.one:
    cmp ecx, NO_EXPR
    jne .pack
    cmp byte [r13 + 10], OP_TOUNS
    je .uns
    mov word [rbx + V_KIND], VK_EXPR | OP_CHAR << 8
    mov eax, [rdi + V_DATA]
    mov [rbx + V_DATA + 4], eax
    mov [rbx + V_DATA], r14d
    mov dword [rdi], VK_NULL | TY_NULL << 16
    mov dword [rdi + V_DATA], 0
    mov dword [rdi + V_DATA + 4], 0
    jmp .l
    ; uint(x) = operasi yang kanannya angka 0, kayak int(x)
.uns:
    mov word [rbx + V_KIND], VK_EXPR | OP_TOUNS << 8
    mov eax, [rdi + V_DATA]
    mov [rbx + V_DATA], eax
    mov [rbx + V_DATA + 4], r14d
    mov dword [rdi], VK_INT | TY_INT << 16
    mov dword [rdi + V_DATA], 0
    mov dword [rdi + V_DATA + 4], 0
    jmp .l
    ; char(n, banyak)
.pack:
    cmp byte [r13 + 10], OP_TOUNS
    je .count
    PART r12, ecx
    cmp dword [r12 + V_DATA + 4], NO_EXPR
    jne .count
    mov word [rbx + V_KIND], VK_EXPR | OP_PACK << 8
    mov eax, [rdi + V_DATA]
    mov [rbx + V_DATA], eax
    mov eax, [r12 + V_DATA]
    mov [rbx + V_DATA + 4], eax
    jmp .l
.count:
    call msg_reset
    cmp byte [r13 + 9], 3
    je .count_cut
    lea rcx, [s_rnd_two]
    cmp byte [r13 + 10], OP_RAND
    je .say
    lea rcx, [s_byte_two]
    cmp byte [r13 + 10], OP_BYTE
    je .say
    lea rcx, [s_uint_one]
    cmp byte [r13 + 10], OP_TOUNS
    je .say
    lea rcx, [s_char_one]
.say:
    call msg_addz
.said:
    lea rcx, [s_semantic]
    mov edx, [rbx + V_TOK]
    call diag_error_tok
.count_cut:
    mov cl, "'"
    call msg_addc
    mov ecx, [rbx + V_TOK]
    call msg_tok
    lea rcx, [s_cut_two]
    call msg_addz
    mov ecx, [rbx + V_TOK]
    call msg_tok
    lea rcx, [s_cut_like]
    cmp byte [r13 + 10], OP_FIND
    jb .like
    lea rcx, [s_find_like]
.like:
    call msg_addz
    jmp .said
.r:
    ENDF
.is_rand:
    mov rdx, r13
    movzx r8d, byte [r13 + 8]
    jmp tok_word

FUNC check_expr, 16
    mov rbx, rcx
    mov dword [L(0)], 0             ; VB_UNS kalo hasilnya uint
    movzx r12d, byte [rbx + V_NEG]
    mov ecx, [rbx + V_DATA]
    call node_ptr
    mov r13, rax
    mov rcx, r13
    call check_value
    mov r14d, eax
    and byte [r13 + V_BAD], ~VB_BIG
    mov rcx, r13
    call value_finish
    cmp r14d, TY_INT
    je .left_ok
    cmp r14d, TY_FLOAT
    je .left_ok
    cmp r12d, OP_ADD
    jne .bad_operand
    cmp r14d, TY_STR
    jne .bad_operand
.left_ok:
    cmp r12d, OP_NEG
    je .unary
    mov ecx, [rbx + V_DATA + 4]
    call node_ptr
    mov r15, rax
    mov rcx, r15
    call check_value
    mov r14d, eax
    and byte [r15 + V_BAD], ~VB_BIG
    mov rcx, r15
    call value_finish
    cmp r12d, OP_ADD
    jne .ints
    cmp byte [r13 + V_TYPE], TY_STR
    je .text
    cmp r14d, TY_STR
    je .bad_pair
.ints:
    cmp r14d, TY_FLOAT
    je .float
    cmp r14d, TY_INT
    jne .bad_operand
    cmp byte [r13 + V_TYPE], TY_FLOAT
    je .float
    mov al, [r13 + V_BAD]
    or al, [r15 + V_BAD]
    and eax, VB_UNS
    mov [L(0)], eax
    xor esi, esi
    cmp byte [r13 + V_KIND], VK_INT
    jne .left_done
    or esi, 1
.left_done:
    cmp byte [r15 + V_KIND], VK_INT
    jne .right_done
    or esi, 2
.right_done:
    mov r8d, [r13 + V_DATA]
    mov r9d, [r15 + V_DATA]
    test esi, 2
    jz .no_zero_check
    test r9d, r9d
    jnz .no_zero_check
    cmp r12d, OP_DIV
    je .div_zero
    cmp r12d, OP_MOD
    je .div_zero
.no_zero_check:
    cmp dword [L(0)], 0
    je .signed
    cmp r12d, OP_DIV
    je .u_div
    cmp r12d, OP_MOD
    je .u_div
.signed:
    cmp esi, 3
    je .fold
    test esi, 2
    jnz .right_const
    test esi, 1
    jnz .left_const
    jmp .int_result

    ; bagi sama sisa uint
.u_div:
    cmp esi, 3
    jne .u_run
    mov eax, r8d
    xor edx, edx
    div r9d
    mov r10d, eax
    cmp r12d, OP_DIV
    je .fold_ok
    mov r10d, edx
    jmp .fold_ok
.u_run:
    test esi, 2
    jz .u_op
    cmp r9d, 1
    jne .u_op
    cmp r12d, OP_DIV
    je .take_left
    cmp byte [r13 + V_KIND], VK_VAR
    je .make_zero
.u_op:
    lea eax, [r12d + OP_UDIV - OP_DIV]
    mov [rbx + V_NEG], al
    jmp .int_result

.right_const:
    cmp r12d, OP_ADD
    je .r_add_sub
    cmp r12d, OP_SUB
    je .r_add_sub
    cmp r12d, OP_MUL
    je .r_mul
    cmp r12d, OP_DIV
    je .r_div
    jmp .r_mod
.r_add_sub:
    test r9d, r9d
    jz .take_left
    jmp .int_result
.r_mul:
    test r9d, r9d
    jnz .r_div
    cmp byte [r13 + V_KIND], VK_VAR
    je .make_zero
    jmp .int_result
.r_div:
    cmp r9d, 1
    je .take_left
    cmp r9d, -1
    jne .int_result
    mov rcx, r13
    call value_pos
    mov [rbx + V_TOK], edx
    mov byte [rbx + V_NEG], OP_NEG
    mov dword [rbx + V_DATA + 4], NO_EXPR
    jmp .int_result
.r_mod:
    cmp byte [r13 + V_KIND], VK_VAR
    jne .int_result
    cmp r9d, 1
    je .make_zero
    cmp r9d, -1
    je .make_zero
    jmp .int_result

.left_const:
    cmp r12d, OP_ADD
    je .l_add
    cmp r12d, OP_SUB
    je .l_sub
    cmp r12d, OP_MUL
    jne .int_result
    test r8d, r8d
    jnz .l_mul_one
    cmp byte [r15 + V_KIND], VK_VAR
    je .make_zero
    jmp .int_result
.l_mul_one:
    cmp r8d, 1
    je .take_right
    jmp .int_result
.l_add:
    test r8d, r8d
    jz .take_right
    jmp .int_result
.l_sub:
    test r8d, r8d
    jnz .int_result
    mov eax, [r13 + V_TOK]
    mov [rbx + V_TOK], eax
    mov eax, [rbx + V_DATA + 4]
    mov [rbx + V_DATA], eax
    mov byte [rbx + V_NEG], OP_NEG
    mov dword [rbx + V_DATA + 4], NO_EXPR
    jmp .int_result

.take_left:
    mov rcx, r13
    call copy_node
    jmp .int_result
.take_right:
    mov rcx, r15
    call copy_node
    jmp .int_result
.make_zero:
    xor r10d, r10d
    call set_const
    jmp .int_result

    ; salah satunya float: dihitung sebagai float. int-nya diubah di build.asm
.float:
    cmp r12d, OP_MOD
    je .float_mod
    lea rcx, [rbx + V_DATA]
    call un_side
    mov r13, rax
    lea rcx, [rbx + V_DATA + 4]
    call un_side
    mov r15, rax
    mov al, [r13 + V_BAD]
    or al, [r15 + V_BAD]
    cmp r12d, OP_DIV
    jne .float_put
    cmp byte [r15 + V_KIND], VK_FLT
    je .float_by
    cmp byte [r15 + V_KIND], VK_INT
    jne .float_div
    cmp dword [r15 + V_DATA], 0
    je .div_zero
    jmp .float_put
.float_by:
    mov ecx, [r15 + V_DATA + 4]
    add ecx, ecx
    or ecx, [r15 + V_DATA]
    test ecx, ecx
    jz .div_zero
    jmp .float_put
.float_div:
    or al, VB_FAIL
.float_put:
    mov [rbx + V_BAD], al
    mov eax, TY_FLOAT
    ENDF
.float_mod:
    mov r14d, TY_FLOAT
    jmp .bad_operand
.float_neg:
    mov al, [r13 + V_BAD]
    cmp byte [r13 + V_KIND], VK_FLT
    jne .float_put
    mov word [rbx + V_KIND], VK_FLT
    mov eax, [r13 + V_DATA]
    mov [rbx + V_DATA], eax
    mov eax, [r13 + V_DATA + 4]
    xor eax, 0x80000000
    mov [rbx + V_DATA + 4], eax
    xor eax, eax
    jmp .float_put

.unary:
    cmp r14d, TY_FLOAT
    je .float_neg
    movzx eax, byte [r13 + V_BAD]
    and eax, VB_UNS
    mov [L(0)], eax
    cmp byte [r13 + V_KIND], VK_INT
    jne .int_result
    mov r10d, [r13 + V_DATA]
    neg r10d
    jo .wrap
    jmp .fold_ok

    ; hitung di 32-bit. kalo kelewat, hasilnya yang udah muter + warning
.fold:
    mov r10d, r8d
    cmp r12d, OP_ADD
    jne .f_sub
    add r10d, r9d
    jo .wrap
    jmp .fold_ok
.f_sub:
    cmp r12d, OP_SUB
    jne .f_mul
    sub r10d, r9d
    jo .wrap
    jmp .fold_ok
.f_mul:
    cmp r12d, OP_MUL
    jne .f_div
    IMULO r10d, r9d, .wrap
    jmp .fold_ok
.f_div:
    cmp r9d, -1
    je .f_minus_one
    mov eax, r8d
    cdq
    idiv r9d
    mov r10d, eax
    cmp r12d, OP_DIV
    je .fold_ok
    mov r10d, edx
    jmp .fold_ok
.f_minus_one:
    ; -2147483648 / -1 bikin idiv error, jadi dipisah
    xor r10d, r10d
    cmp r12d, OP_DIV
    jne .fold_ok
    sub r10d, r8d
    jno .fold_ok
.wrap:
    cmp dword [L(0)], 0
    jne .fold_ok                    ; uint emang muter
    push r10
    push r10
    call msg_reset
    lea rcx, [s_overflow]
    call msg_addz
    mov r10, [rsp]
    test r10d, r10d
    jns .ov_pos
    mov cl, '-'
    call msg_addc
    mov r10, [rsp]
    neg r10d
.ov_pos:
    mov ecx, r10d
    call msg_addu
    mov ecx, [rbx + V_TOK]
    call diag_warn_tok
    pop r10
    pop r10
.fold_ok:
    call set_const

.int_result:
    cmp byte [rbx + V_KIND], VK_EXPR
    jne .no_fail
    ; tandain hitungan yang bisa error pas jalan (bagi nol, index), biar gak kebuang sama fold or/and
    mov al, [r13 + V_BAD]
    cmp r12d, OP_NEG
    je .set_fail
    or al, [r15 + V_BAD]
    cmp r12d, OP_DIV
    je .may_div
    cmp r12d, OP_MOD
    jne .set_fail
.may_div:
    cmp byte [r15 + V_KIND], VK_INT
    je .set_fail
    or al, VB_FAIL
.set_fail:
    mov [rbx + V_BAD], al
.no_fail:
    mov eax, [L(0)]
    or [rbx + V_BAD], al
    mov eax, TY_INT
    ENDF

    ; teks + teks
.text:
    cmp r14d, TY_STR
    jne .bad_pair
    cmp byte [r15 + V_KIND], VK_STR
    jne .join
    mov rcx, r13
    cmp byte [r13 + V_KIND], VK_STR
    je .glue
    ; x + "a" + "b" = x + "ab"
    cmp byte [r13 + V_KIND], VK_EXPR
    jne .join
    mov ecx, [r13 + V_DATA + 4]
    call node_ptr
    mov rcx, rax
    cmp byte [rcx + V_KIND], VK_STR
    jne .join
    ; dua konstanta yang dibaca berurutan di pool udah nempel sendiri
.glue:
    mov eax, [rcx + V_DATA]
    mov edx, [rcx + V_DATA + 4]
    add eax, edx
    cmp eax, [r15 + V_DATA]
    jne .join
    add edx, [r15 + V_DATA + 4]
    cmp rcx, r13
    je .glue_put
    cmp edx, TX_MAX
    ja .join
.glue_put:
    mov [rcx + V_DATA + 4], edx
    mov rcx, r13
    call copy_node
    cmp byte [rbx + V_KIND], VK_STR
    jne .str_result
    cmp dword [rbx + V_DATA + 4], TX_MAX
    jbe .str_result
    mov byte [rbx + V_BAD], VB_LIT
    jmp .str_result
.join:
    mov byte [rbx + V_NEG], OP_JOIN
    mov byte [rbx + V_BAD], VB_FAIL ; bisa kepanjangan
    mov dword [g_join], 1
.str_result:
    mov eax, TY_STR
    ENDF

.div_zero:
    ; x / (nilai.len - 3) di salinan fungsi: panjangnya beda-beda, siapa tau dijaga
    call in_copy
    jz .div_bad
    cmp byte [r15 + V_KIND], VK_INT
    jne .div_bad
    mov eax, [r15 + V_TOK]
    shl rax, 4
    add rax, [g_tokens]
    cmp word [rax + T_KIND], TK_INT
    jne .div_late
    mov eax, [rax + T_OFF]
    add rax, [g_src]
    cmp byte [rax], '0'
    je .div_bad
.div_late:
    mov rcx, r15
    call late_int
    cmp byte [r13 + V_TYPE], TY_FLOAT
    jne .int_result
    mov al, VB_FAIL
    jmp .float_put
.div_bad:
    call msg_reset
    lea rcx, [s_div_zero]
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, [rbx + V_TOK]
    call diag_error_tok

    ; teks + yang bukan teks
.bad_pair:
    call .op_name
    lea rcx, [s_needs_two]
    call msg_addz
    movzx ecx, byte [r13 + V_TYPE]
    call type_name
    mov rcx, rax
    call msg_addz
    lea rcx, [s_and]
    jmp .bad_got
.bad_operand:
    call .op_name
    lea rcx, [s_needs_bin]
    cmp r12d, OP_MOD
    je .bad_got
    lea rcx, [s_needs_num]
    cmp r12d, OP_NEG
    jne .bad_got
    lea rcx, [s_needs_un]
.bad_got:
    call msg_addz
    mov ecx, r14d
    call type_name
    mov rcx, rax
    call msg_addz
    lea rcx, [s_type]
    mov edx, [rbx + V_TOK]
    call diag_error_tok
.op_name:
    call msg_reset
    lea rcx, [s_operator]
    call msg_addz
    lea rax, [op_chars]
    mov cl, [rax + r12]
    call msg_addc
    ; dari +=, -=, *=, /=, %=
    mov eax, [rbx + V_TOK]
    shl rax, 4
    add rax, [g_tokens]
    cmp word [rax + T_KIND], TK_ADDEQ
    jb .op_r
    mov cl, '='
    call msg_addc
.op_r:
    ret

; statement r12 itu for yang pakai range(a, b)? z kalo iya
is_from:
    mov eax, [r12 + S_KIND]
    and eax, 0xFFFF | FOR_FROM << 16
    cmp eax, SK_FROM
    ret

; range(a, b, c) di node rcx: kalo angka semua, langsung jadi jumlah putarannya
FUNC check_range
    mov rbx, rcx
    PART r13, [rbx + V_DATA]
    PART rsi, [rbx + V_DATA + 4]
    PART r14, [rsi + V_DATA]
    PART r15, [rsi + V_DATA + 4]
    mov byte [rsi + V_TYPE], TY_INT
    mov byte [rbx + V_TYPE], TY_INT
    mov byte [rbx + V_BAD], VB_FAIL
    mov rcx, r13
    call .value
    mov rcx, r14
    call .value
    mov rcx, r15
    call .value
    cmp byte [r15 + V_KIND], VK_INT
    jne .r
    mov ecx, [r15 + V_DATA]
    test ecx, ecx
    jz .zero
    jns .up
    xchg r13, r14
    neg ecx
.up:
    ; mulai dari angka positif, atau langkahnya gede: pasti ga kepanjangan
    cmp ecx, 3
    jae .short
    cmp byte [r13 + V_KIND], VK_INT
    jne .r
    cmp dword [r13 + V_DATA], 1
    jl .all
.short:
    mov byte [rbx + V_BAD], 0
.all:
    cmp byte [r13 + V_KIND], VK_INT
    jne .r
    cmp byte [r14 + V_KIND], VK_INT
    jne .r
    xor r10d, r10d
    mov eax, [r14 + V_DATA]
    cmp eax, [r13 + V_DATA]
    jl .set
    sub eax, [r13 + V_DATA]
    xor edx, edx
    div ecx
    lea r10d, [rax + 1]
    cmp r10d, 0
    jle .big
.set:
    mov byte [rbx + V_KIND], VK_INT
    mov byte [rbx + V_NEG], 0
    mov byte [rbx + V_BAD], 0
    mov [rbx + V_DATA], r10d
.r:
    ENDF
.value:
    push rcx
    call check_value
    pop rcx
    jmp value_finish
.zero:
    call msg_reset
    lea rcx, [s_range_0]
    call msg_addz
    mov rcx, r15
    jmp .err
.big:
    call msg_reset
    lea rcx, [s_range_big]
    call msg_addz
    mov rcx, r14
.err:
    call value_pos
    lea rcx, [s_semantic]
    call diag_error_tok

; nama di token ecx: punya fungsi yang lagi diperiksa dulu, baru variabel program -> eax, -1 = ga ada
FUNC var_lookup
    mov ebx, ecx
    call tok_scope
    mov esi, edx
    call var_find
    cmp eax, -1
    je .outer
    cmp esi, [sm_fn]
    je .r
    call fn_touch
    jmp .r
.outer:
    test esi, esi
    jz .r
    mov ecx, ebx
    xor edx, edx
    call var_find
    cmp eax, -1
    je .r
    call fn_touch
.r:
    ENDF

; variabel token ecx yang punyanya edx (kayak VR_FN) -> eax, -1 = ga ada
FUNC var_find, 16
    mov [L(0)], edx
    call tok_text
    mov rsi, rax
    mov rdi, rdx
    mov ebx, 0x811C9DC5
    xor ecx, ecx
.hash:
    cmp rcx, rdi
    jae .hashed
    movzx eax, byte [rsi + rcx]
    xor ebx, eax
    imul ebx, ebx, 0x01000193
    inc rcx
    jmp .hash
.hashed:
    ; bit bawah dicampur sama bit atas, soalnya yang dipake buat tabel cuma bit bawah
    imul edx, dword [L(0)], 0x9E3779B1
    xor ebx, edx
    mov eax, ebx
    shr eax, 15
    xor ebx, eax
    mov [last_hash], ebx
    mov r13, [g_hmask]
    mov r14, rbx
    and r14, r13
    mov r15, [g_htab]
.probe:
    lea rax, [r15 + r14 * 4]
    mov [last_slot], rax
    mov eax, [rax]
    test eax, eax
    jz .missing
    dec eax
    mov r10d, eax
    shl rax, 5
    add rax, [g_vars]
    cmp [rax + VR_HASH], ebx
    jne .next
    mov ecx, [rax + VR_FN]
    cmp ecx, [L(0)]
    jne .next
    mov ecx, [rax + VR_TOK]
    call tok_text
    cmp rdx, rdi
    jne .next
    xor ecx, ecx
.cmp:
    cmp rcx, rdi
    jae .found
    mov r8b, [rax + rcx]
    cmp r8b, [rsi + rcx]
    jne .next
    inc rcx
    jmp .cmp
.found:
    mov eax, r10d
    ENDF
.next:
    inc r14
    and r14, r13
    jmp .probe
.missing:
    mov eax, -1
    ENDF

; variabel baru: ecx = token namanya, edx = jenisnya -> eax
FUNC var_insert
    mov ebx, ecx
    mov r12d, edx
    call fn_find
    lea rsi, [s_taken_fn]
    cmp eax, -1
    jne err_name
    mov ecx, ebx
    call tok_scope
    mov esi, edx
    call var_find
    mov ecx, ebx
    mov edx, r12d
    call var_anon
    mov r12d, eax
    VARP rdx, eax
    cmp [rdx + VR_FN], esi
    je .mine
    ; dikasih ke fungsi lain: dianggap array program
    mov [rdx + VR_FN], esi
    call fn_touch
.mine:
    lea ecx, [eax + 1]
    mov rdx, [last_slot]
    mov [rdx], ecx
    mov ecx, ebx
    call tok_line
    VARP rdx, r12d
    mov [rdx + VR_LINE], eax
    mov ecx, [last_hash]
    mov [rdx + VR_HASH], ecx
    mov eax, r12d
    ENDF

; variabel yang ga bisa dicari lewat namanya
FUNC var_anon
    mov r13d, edx
    mov r14, [g_nvars]
    inc qword [g_nvars]
    VARP rbx, r14d
    mov [rbx + VR_TOK], ecx
    mov [rbx + VR_TYPE], r13w
    mov eax, [sm_fn]
    mov [rbx + VR_FN], eax
    mov ecx, 4
    mov edx, 4
    cmp r13d, TY_INT
    je .size
    mov ecx, 1
    mov edx, 1
    cmp r13d, TY_BOOL
    je .size
    mov ecx, 8
    mov edx, 8
    cmp r13d, TY_FLOAT
    je .size
    mov ecx, 16
    mov edx, 16
.size:
    mov rax, [g_vars_size]
    lea rax, [rax + rcx - 1]
    neg rcx
    and rax, rcx
    mov [rbx + VR_OFF], eax
    add rax, rdx
    mov [g_vars_size], rax
    mov eax, r14d
    ENDF

FUNC check_value
    mov rbx, rcx
    movzx eax, byte [rbx + V_TYPE]
    test eax, eax
    jnz .already
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_INT
    je .int
    cmp eax, VK_STR
    je .str
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_EXPR
    je .expr
    cmp eax, VK_TAKE
    je .take
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_LEN
    je .len
    cmp eax, VK_CALL
    je .call
    cmp eax, VK_FLT
    je .flt
    mov r12d, TY_BOOL
    cmp eax, VK_BOOL
    je .done
    mov r12d, TY_NULL
    jmp .done

.int:
    mov r12d, TY_INT
    mov ecx, [rbx + V_TOK]
    call tok_text
    xor r8d, r8d
    xor r9d, r9d
    cmp edx, 3
    jb .digit
    movzx ecx, byte [rax + 1]
    or ecx, 0x20
    cmp ecx, 'x'
    je .hex
    cmp ecx, 'b'
    je .bin
.digit:
    cmp r9, rdx
    jae .digits_done
    movzx ecx, byte [rax + r9]
    sub ecx, '0'
    inc r9
    cmp r8d, 429496729
    ja .int_bad
    imul r8d, r8d, 10
    add r8d, ecx
    cmp r8d, ecx
    jb .int_bad
    jmp .digit
.digits_done:
    cmp byte [rbx + V_NEG], 0
    jne .int_neg
    cmp r8d, 0x7FFFFFFF
    ja .int_big
    mov [rbx + V_DATA], r8d
    jmp .done
.int_neg:
    cmp r8d, 0x80000000
    ja .int_bad
    neg r8d
    mov [rbx + V_DATA], r8d
    jmp .done
    ; muat di uint
.int_big:
    cmp dword [g_uint], 0
    je .int_bad
    mov [rbx + V_DATA], r8d
    mov byte [rbx + V_BAD], VB_UNS | VB_BIG
    jmp .done
.int_bad:
    mov byte [rbx + V_BAD], VB_LIT
    jmp .done
    ; 0b1010
.bin:
    add rax, 2
    sub edx, 2
.bin_l:
    movzx ecx, byte [rax]
    sub ecx, '0'
    cmp r8d, 0
    jl .int_bad
    add r8d, r8d
    or r8d, ecx
    inc rax
    dec edx
    jnz .bin_l
    jmp .radix
    ; 0xFF: 32 bitnya boleh dipake semua, jadi 0xFFFFFFFF itu -1
.hex:
    add rax, 2
    sub edx, 2
.hex_l:
    movzx ecx, byte [rax]
    sub ecx, '0'
    cmp ecx, 9
    jbe .hex_put
    or ecx, 0x20
    sub ecx, 'a' - '0' - 10
.hex_put:
    test r8d, 0xF0000000
    jnz .int_bad
    shl r8d, 4
    or r8d, ecx
    inc rax
    dec edx
    jnz .hex_l
.radix:
    cmp byte [rbx + V_NEG], 0
    jne .int_neg
    mov [rbx + V_DATA], r8d
    jmp .done

.flt:
    mov r12d, TY_FLOAT
    mov ecx, [rbx + V_TOK]
    call tok_text
    mov rsi, rax
    call flt_read
    mov [rbx + V_DATA], eax
    cmp edx, 0x7FF00000
    jb .flt_ok
    mov byte [rbx + V_BAD], VB_LIT
.flt_ok:
    cmp byte [rbx + V_NEG], 0
    je .flt_put
    or edx, 0x80000000
.flt_put:
    mov [rbx + V_DATA + 4], edx
    jmp .done

.str:
    mov r12d, TY_STR
    mov ecx, [rbx + V_TOK]
    call tok_text
    lea rsi, [rax + 1]
    lea rdi, [rax + rdx - 1]
    mov r13, [g_pool_len]
    mov r14, [g_pool]
    add r14, r13
    mov r15, r14
.dec:
    cmp rsi, rdi
    jae .dec_done
    mov al, [rsi]
    inc rsi
    cmp al, '\'
    jne .dec_put
    mov al, [rsi]
    inc rsi
    cmp al, 'n'
    jne .e1
    mov al, 10
    jmp .dec_put
.e1:
    cmp al, 't'
    jne .e2
    mov al, 9
    jmp .dec_put
.e2:
    cmp al, 'r'
    jne .e3
    mov al, 13
    jmp .dec_put
.e3:
    cmp al, '0'
    jne .dec_put
    xor eax, eax
.dec_put:
    mov [r15], al
    inc r15
    jmp .dec
.dec_done:
    sub r15, r14
    add [g_pool_len], r15
    mov [rbx + V_DATA], r13d
    mov [rbx + V_DATA + 4], r15d
    cmp r15, TX_MAX
    jbe .done
    mov byte [rbx + V_BAD], VB_LIT
    jmp .done

.var:
    mov ecx, [rbx + V_TOK]
    call var_lookup
    cmp eax, -1
    je .undefined
    mov [rbx + V_DATA], eax
    shl rax, 5
    add rax, [g_vars]
    cmp dword [rax + VR_ALEN], 0
    je .var_scalar
    mov ecx, [rbx + V_TOK]
    jmp err_need_index
.var_scalar:
    movzx r12d, word [rax + VR_TYPE]
    mov al, [rax + VR_UNS]
    mov [rbx + V_BAD], al
    jmp .done
.elem:
    mov ecx, [rbx + V_TOK]
    call var_lookup
    cmp eax, -1
    je .undefined
    mov r13d, eax
    shl rax, 5
    add rax, [g_vars]
    cmp dword [rax + VR_ALEN], 0
    jne .elem_arr
    cmp word [rax + VR_TYPE], TY_STR
    je .elem_char
    mov ecx, [rbx + V_TOK]
    jmp err_not_array
    ; huruf teks: variabelnya dikasih node sendiri
.elem_char:
    mov eax, dword [g_nparts]
    inc qword [g_nparts]
    PART rcx, eax
    mov [rbx + V_DATA], eax
    mov dword [rcx], VK_VAR | TY_STR << 16
    mov eax, [rbx + V_TOK]
    mov [rcx + V_TOK], eax
    mov [rcx + V_DATA], r13d
    mov dword [rcx + V_DATA + 4], 0
    mov word [rbx + V_KIND], VK_EXPR | OP_CHAR << 8
    jmp .conv
.elem_arr:
    movzx r12d, word [rax + VR_TYPE]
    mov ecx, [rbx + V_DATA + 4]
    call node_ptr
    mov r14, rax
    mov rcx, rax
    mov edx, r13d
    mov r8d, [rbx + V_TOK]
    call check_index
    mov [rbx + V_DATA], r13d
    VARP rax, r13d
    mov al, [rax + VR_UNS]
    cmp byte [r14 + V_KIND], VK_INT
    je .elem_put
    or al, VB_FAIL
.elem_put:
    mov [rbx + V_BAD], al
    jmp .done
.len:
    movzx r14d, byte [rbx + V_BAD]
    mov byte [rbx + V_BAD], 0
    mov word [rbx + V_KIND], VK_EXPR | OP_SLEN << 8
    test r14d, r14d
    jz .len_go
    mov byte [rbx + V_NEG], OP_SIZE
.len_go:
    PART r13, [rbx + V_DATA]
    cmp byte [r13 + V_KIND], VK_VAR
    jne .conv
    mov ecx, [rbx + V_TOK]
    call var_lookup
    cmp eax, -1
    je .undefined
    shl rax, 5
    add rax, [g_vars]
    mov r10d, [rax + VR_ALEN]
    test r10d, r10d
    jz .conv
    mov ecx, [rbx + V_TOK]
    test r14d, r14d
    jnz err_need_index
    ; panjang array: angkanya udah ketauan
    mov byte [r13 + V_KIND], VK_INT
    mov byte [r13 + V_TYPE], TY_INT
    mov r12d, TY_INT
    call set_const
    jmp .done
.conv:
    mov rcx, rbx
    call check_conv
    mov r12d, eax
    jmp .done
.undefined:
    mov ecx, [rbx + V_TOK]
    jmp err_undef

.call:
    mov rcx, rbx
    xor edx, edx
    call check_call
    mov r12d, eax
    jmp .done

.expr:
    cmp byte [rbx + V_NEG], OP_TOINT
    jae .conv
    mov rcx, rbx
    call check_expr
    mov r12d, eax
    jmp .done

.take:
    mov r12d, TY_INT
    mov eax, [rbx + V_DATA]
    cmp eax, -1
    je .take_zero
    shl rax, 5
    add rax, [g_stmts]
    mov eax, [rax + S_VAR]
    mov byte [rbx + V_KIND], VK_VAR
    mov [rbx + V_DATA], eax
    jmp .done
.take_zero:
    xor r10d, r10d
    call set_const

.done:
    mov [rbx + V_TYPE], r12b
    mov eax, r12d
    ENDF
.already:
    ENDF

FUNC value_finish
    mov rbx, rcx
    test byte [rbx + V_BAD], VB_LIT | VB_BIG
    jz .ok
    call msg_reset
    lea rcx, [s_flt_big]
    cmp byte [rbx + V_KIND], VK_FLT
    je .text
    cmp byte [rbx + V_KIND], VK_INT
    jne .str
    lea rcx, [s_int_lit]
    call msg_addz
    cmp byte [rbx + V_NEG], 0
    je .digits
    mov cl, '-'
    call msg_addc
.digits:
    mov ecx, [rbx + V_TOK]
    call msg_tok
    lea rcx, [s_outside]
    cmp dword [g_uint], 0
    je .range
    mov al, [rbx + V_BAD]
    and al, VB_BIG
    or al, [rbx + V_NEG]
    test al, al
    jnz .range
    lea rcx, [s_outside_u]
.range:
    call msg_addz
    jmp .err
.str:
    lea rcx, [s_str_long]
.text:
    call msg_addz
.err:
    mov rcx, rbx
    call value_pos
    lea rcx, [s_type]
    call diag_error_tok
.ok:
    ENDF

FUNC check_assign
    mov rbx, rcx
    mov r12d, edx
    mov r13d, r8d
    call check_value
    cmp eax, r12d
    je .ok
    cmp eax, TY_INT
    je .int
    cmp eax, TY_NULL
    jne .bad
    cmp r12d, TY_STR
    je .ok
    jmp .bad
.int:
    cmp r12d, TY_FLOAT
    jne .bad
    mov rcx, rbx
    call value_finish
    mov rcx, rbx
    call un_here
    ENDF
.bad:
    mov r14d, eax
    test byte [rbx + V_BAD], VB_UNS
    jz .bad_dst
    mov r14d, TY_UINT
.bad_dst:
    cmp r12d, TY_INT
    jne .bad_say
    mov ecx, r13d
    call un_dst
    test eax, eax
    jz .bad_say
    mov r12d, TY_UINT
.bad_say:
    call msg_reset
    lea rcx, [s_cannot]
    call msg_addz
    mov ecx, r14d
    call type_name
    mov rcx, rax
    call msg_addz
    lea rcx, [s_to]
    call msg_addz
    mov ecx, r12d
    call type_name
    mov rcx, rax
    call msg_addz
    lea rcx, [s_variable_q]
    cmp qword [ca_arr], 0
    je .var_word
    lea rcx, [s_array_q]
.var_word:
    call msg_addz
    mov ecx, r13d
    call msg_tok
    lea rcx, [s_quote]
    call msg_addz
    mov rcx, rbx
    call value_pos
    lea rcx, [s_type]
    call diag_error_tok
.ok:
    test byte [rbx + V_BAD], VB_BIG
    jz .fin
    mov ecx, r13d
    call un_dst
    test eax, eax
    jz .fin
    and byte [rbx + V_BAD], ~VB_BIG
.fin:
    mov rcx, rbx
    call value_finish
    ENDF

FUNC sema
    ; tiap statement paling banyak satu variabel, ditambah modal sama hasil fungsi (sama titipannya)
    mov rbx, [g_npar]
    add rbx, [g_nfn]
    add rbx, rbx
    add rbx, [g_nstmt]
    add rbx, 4                      ; plus punya optimizer sendiri (unit.asm, tile.asm)
    mov rcx, rbx
    shl rcx, 5
    call mem_alloc
    mov [g_vars], rax
    mov qword [g_nvars], 0
    mov rcx, rbx
    shl rcx, 1
    mov eax, 16
.cap:
    cmp rax, rcx
    jae .cap_ok
    shl rax, 1
    jmp .cap
.cap_ok:
    lea rdx, [rax - 1]
    mov [g_hmask], rdx
    lea rcx, [rax * 4]
    call mem_alloc
    mov [g_htab], rax
    mov rcx, [g_src_len]
    shl rcx, 1
    add rcx, 4096
    call mem_alloc
    mov [g_pool], rax
    mov qword [g_pool_len], 0
    mov rcx, [g_nparts]
    add rcx, [g_nstmt]
    inc rcx
    shl rcx, 4
    call mem_alloc
    mov [g_pieces], rax
    mov qword [g_npieces], 0
    mov qword [g_vars_size], 0

    call rand_prep
    call un_prep
    cmp qword [g_nfn], 0
    je .main
    call fn_prep
.main:
    mov r12, [g_stmts]
    mov r13, [g_nstmt]
    shl r13, 5
    add r13, r12
.start:
    mov qword [sm_bdepth], 0
    mov qword [sm_carry], 0
.stmt:
    cmp r12, r13
    jae .finish
    mov rax, r12
    sub rax, [g_stmts]
    shr rax, 5
    mov [sm_stmt], eax
.block_end:
    mov rcx, [sm_bdepth]
    test rcx, rcx
    jz .block_ok
    lea rdx, [sm_bstack]
    cmp [rdx + rcx * 8 - 8], rax
    jne .block_ok
    dec qword [sm_bdepth]
    mov qword [sm_carry], 0
    jmp .block_end
.block_ok:
    movzx eax, word [r12 + S_KIND]
    cmp eax, SK_IF
    je .if_stmt
    cmp eax, SK_ELSE
    je .else_stmt
    cmp eax, SK_FOR
    je .loop_stmt
    cmp eax, SK_LOOPS
    je .loop_stmt
    cmp eax, SK_DECL
    je .decl
    cmp eax, SK_ASSIGN
    je .assign
    cmp eax, SK_GROUP
    je .group_stmt
    cmp eax, SK_INPUT
    je .input_stmt
    cmp eax, SK_ADECL
    je .adecl
    cmp eax, SK_ASET
    je .aset
    cmp eax, SK_BREAK
    je .jump_stmt
    cmp eax, SK_CONTINUE
    je .jump_stmt
    cmp eax, SK_DEF
    je .def_stmt
    cmp eax, SK_CALL
    je .call_stmt
    cmp eax, SK_RET
    je .ret_stmt
    cmp eax, SK_KEEP
    je .keep_stmt
    cmp eax, SK_SPAN
    je .span_stmt
    cmp eax, SK_EXT
    je .ext_stmt
    jmp .out

    ; asm>>: dicatet di daftar sambungan, statementnya sendiri jadi kosong
.ext_stmt:
    cmp qword [g_xt], 0
    jne .ext_have
    mov ecx, dword [g_nfn]
    inc ecx
    shl ecx, 6
    call mem_alloc
    mov [g_xt], rax
.ext_have:
    mov eax, [g_nxt]
    inc dword [g_nxt]
    XTP rbx, eax
    mov eax, [r12 + S_MODETOK]
    mov [rbx + XT_FILE], eax
    mov eax, [r12 + S_VAR]
    mov [rbx + XT_NAME], eax
    xor esi, esi
.ext_arg:
    cmp esi, [r12 + S_NPARTS]
    jae .ext_done
    mov eax, [r12 + S_PARTS]
    add eax, esi
    mov rdx, [g_roots]
    PART rdi, [rdx + rax * 4]
    mov ecx, [rdi + V_TOK]
    call var_lookup
    mov [rdi + V_DATA], eax
    mov [rbx + rsi * 4 + XT_ARG], eax
    inc esi
    jmp .ext_arg
.ext_done:
    mov [rbx + XT_N], esi
    mov ecx, [sm_fn]
    dec ecx
    FNP rdx, ecx
    mov eax, [g_nxt]
    mov [rdx + FN_EXT], eax
    cmp dword [rdx + FN_TYPE], TY_STR
    jne .ext_out
    mov dword [g_join], 1
    mov dword [g_extra], 1
.ext_out:
    xor eax, eax
    mov [r12 + S_KIND], ax
    mov [r12 + S_NPARTS], eax
    mov [r12 + S_PIECES], eax
    mov dword [r12 + S_MODETOK], NO_TOKEN
    jmp .jump_stmt

    ; badannya diperiksa belakangan
.def_stmt:
    STMT r12, [r12 + S_PIECES]
    mov qword [sm_carry], 0
    jmp .stmt

.call_stmt:
    call .first_value
    cmp byte [rcx + V_KIND], VK_CALL
    jne .lone_rand
    mov edx, 1
    call check_call
    jmp .jump_stmt
.lone_rand:
    mov rbx, rcx
    call check_value
    mov rcx, rbx
    call value_finish
    call msg_reset
    lea rcx, [s_lone1]
    call msg_addz
    mov ecx, [rbx + V_TOK]
    call msg_tok
    lea rcx, [s_lone2]
    call msg_addz
    mov ecx, [rbx + V_TOK]
    call diag_warn_tok
    jmp .keep_it

    ; index buat statement sesudahnya
.keep_stmt:
    mov ecx, [r12 + S_TOK]
    call var_lookup
    cmp eax, -1
    je .assign
    mov r14d, eax
    VARP rax, eax
    mov ecx, [r12 + S_TOK]
    cmp dword [rax + VR_ALEN], 0
    je err_not_array
    call .first_value
    mov edx, r14d
    mov r8d, [r12 + S_TOK]
    call check_index
.keep_it:
    mov ecx, [r12 + S_TOK]
    mov edx, TY_INT
    call var_anon
    mov [r12 + S_VAR], eax
    mov word [r12 + S_KIND], SK_ASSIGN
    mov word [r12 + S_MODE], TY_INT
    jmp .jump_stmt

.span_stmt:
    call .first_value
    mov rbx, rcx
    call check_value
    mov r14d, eax
    mov rcx, rbx
    call value_finish
    cmp r14d, TY_INT
    je .keep_it
    lea rsi, [s_range_int]
    jmp .bad_count

.ret_stmt:
    STMT rcx, [r12 + S_VAR]
    FNP r14, [rcx + S_VAR]
    call .first_value
    mov rbx, rcx
    call check_value
    mov r15d, eax
    test dword [r14 + FN_FLAG], FF_UNS
    jz .ret_fin
    and byte [rbx + V_BAD], ~VB_BIG
.ret_fin:
    mov rcx, rbx
    call value_finish
    mov ecx, [r14 + FN_TYPE]
    cmp ecx, r15d
    je .ret_ok
    cmp r15d, TY_INT
    je .ret_int
    cmp r15d, TY_NULL
    jne .ret_bad
    cmp ecx, TY_STR
    jne .ret_bad
.ret_ok:
    mov word [r12 + S_KIND], SK_ASSIGN
    mov [r12 + S_MODE], cx
    mov eax, [r14 + FN_RVAR]
    mov [r12 + S_VAR], eax
    jmp .jump_stmt
.ret_int:
    cmp ecx, TY_FLOAT
    jne .ret_bad
    mov rcx, rbx
    call un_here
    mov ecx, TY_FLOAT
    jmp .ret_ok
.ret_bad:
    call msg_reset
    lea rcx, [s_cant_ret]
    call msg_addz
    mov ecx, r15d
    call type_name
    mov rcx, rax
    call msg_addz
    lea rcx, [s_cant_ret2]
    mov edx, [r14 + FN_TOK]
    call msg_ztok
    lea rcx, [s_cant_ret3]
    call msg_addz
    mov ecx, [r14 + FN_TYPE]
    call type_name
    mov rcx, rax
    call msg_addz
    mov rcx, rbx
    call value_pos
    lea rcx, [s_type]
    call diag_error_tok

.jump_stmt:
    mov qword [sm_carry], 0
    jmp .next

.input_stmt:
    mov ecx, [r12 + S_TOK]
    call var_lookup
    cmp eax, -1
    je .assign
    mov [r12 + S_VAR], eax
    mov r14d, eax
    shl rax, 5
    add rax, [g_vars]
    mov rbx, rax
    cmp dword [r12 + S_MODETOK], NO_TOKEN
    jne .input_elem
    cmp dword [rbx + VR_ALEN], 0
    je .input_type
    mov ecx, [r12 + S_TOK]
    jmp err_need_index
.input_elem:
    cmp dword [rbx + VR_ALEN], 0
    jne .input_elem_arr
    mov ecx, [r12 + S_TOK]
    jmp err_not_array
.input_elem_arr:
    mov ecx, [r12 + S_MODETOK]
    call node_ptr
    mov rcx, rax
    mov edx, r14d
    mov r8d, [r12 + S_TOK]
    call check_index
.input_type:
    movzx eax, word [rbx + VR_TYPE]
    cmp byte [rbx + VR_UNS], 0
    jne .input_flt                  ; uint dibaca lewat float
    cmp eax, TY_FLOAT
    jne .input_kind
.input_flt:
    mov dword [g_fltio], 1
.input_kind:
    cmp eax, TY_BOOL
    jne .out_parts
    call msg_reset
    lea rcx, [s_in_bool]
    call msg_addz
    mov ecx, [r12 + S_TOK]
    call msg_tok
    lea rcx, [s_quote]
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, [r12 + S_TOK]
    call diag_error_tok

.group_stmt:
    mov qword [sm_carry], 0
    test word [r12 + S_MODE], 1
    jz .next
    mov ecx, [r12 + S_TOK]
    mov edx, TY_INT
    call var_anon
    mov [r12 + S_VAR], eax
    jmp .next

.decl:
    mov qword [sm_carry], 0
    cmp qword [sm_bdepth], 0
    jne .decl_in_block
.decl_top:
    mov ecx, [r12 + S_TOK]
    call tok_scope
    call var_find
    mov r14d, eax
    cmp eax, -1
    je .decl_value
    shl rax, 5
    add rax, [g_vars]
    mov rbx, rax
    movzx eax, word [rbx + VR_TYPE]
    cmp dword [rbx + VR_ALEN], 0
    jne .redecl_arr_type
    movzx ecx, word [r12 + S_MODE]
    cmp eax, ecx
    jne .redecl_type
    call .same_uns
    jne .redecl_type
    call msg_reset
    lea rcx, [s_var_q]
    call msg_addz
    mov ecx, [r12 + S_TOK]
    call msg_tok
    lea rcx, [s_already_at]
    call msg_addz
    mov ecx, [rbx + VR_LINE]
    mov edx, [r12 + S_TOK]
    call msg_line
    lea rcx, [s_latest]
    call msg_addz
    mov ecx, [r12 + S_TOK]
    call diag_warn_tok
.decl_value:
    cmp dword [r12 + S_NPARTS], 0
    je .decl_store
    mov eax, [r12 + S_PARTS]
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    shl rcx, 4
    add rcx, [g_parts]
    movzx edx, word [r12 + S_MODE]
    mov r8d, [r12 + S_TOK]
    call check_assign
.decl_store:
    cmp r14d, -1
    jne .decl_known
    mov ecx, [r12 + S_TOK]
    movzx edx, word [r12 + S_MODE]
    call var_insert
    mov r14d, eax
    mov ecx, eax
    mov edx, [r12 + S_TOK]
    call un_mark
.decl_known:
    mov [r12 + S_VAR], r14d
    mov ecx, [r12 + S_TOK]
    call tok_line
    mov ecx, r14d
    shl rcx, 5
    add rcx, [g_vars]
    mov [rcx + VR_LINE], eax
    jmp .next

    ; deklarasi statement r12 sama variabel rbx sama-sama uint, atau sama-sama bukan? z kalo iya
.same_uns:
    mov ecx, [r12 + S_TOK]
    call un_decl
    shl eax, 2
    cmp al, [rbx + VR_UNS]
    ret

.redecl_type:
    mov r15d, eax
    cmp byte [rbx + VR_UNS], 0
    je .redecl_say
    mov r15d, TY_UINT
.redecl_say:
    call msg_reset
    lea rcx, [s_var_q]
    call msg_addz
    mov ecx, [r12 + S_TOK]
    call msg_tok
    lea rcx, [s_already_as]
    call msg_addz
    lea rcx, [s_an_int]
    cmp r15d, TY_INT
    je .redecl_msg
    lea rcx, [s_a_str]
    cmp r15d, TY_STR
    je .redecl_msg
    lea rcx, [s_a_float]
    cmp r15d, TY_FLOAT
    je .redecl_msg
    lea rcx, [s_a_uint]
    cmp r15d, TY_UINT
    je .redecl_msg
    lea rcx, [s_a_bool]
.redecl_msg:
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, [r12 + S_TOK]
    call diag_error_tok

.decl_in_block:
    cmp word [r12 + S_MODE], TY_STR
    je .str_in_block
    mov ecx, [r12 + S_TOK]
    call tok_scope
    call var_find
    cmp eax, -1
    je .undeclared_in_block
    shl rax, 5
    add rax, [g_vars]
    mov rbx, rax
    cmp dword [rax + VR_ALEN], 0
    movzx eax, word [rax + VR_TYPE]
    jne .redecl_arr_type
    movzx ecx, word [r12 + S_MODE]
    cmp eax, ecx
    jne .decl_top
    call .same_uns
    jne .decl_top
    mov word [r12 + S_KIND], SK_ASSIGN
    jmp .assign
.str_in_block:
    call msg_reset
    lea rcx, [s_str_if1]
    call msg_addz
    mov ecx, [r12 + S_TOK]
    call msg_tok
    lea rcx, [s_str_if2]
    call block_is_loop
    jne .str_msg
    lea rcx, [s_str_loop2]
.str_msg:
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, [r12 + S_TOK]
    call diag_error_tok
.undeclared_in_block:
    call msg_reset
    lea rcx, [s_in_if1]
    call msg_addz
    mov ecx, [r12 + S_TOK]
    call msg_tok
    lea rcx, [s_in_if2]
    call block_is_loop
    jne .undecl_msg
    lea rcx, [s_in_loop2]
.undecl_msg:
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, [r12 + S_TOK]
    call diag_error_tok

.adecl:
    mov qword [sm_carry], 0
    cmp qword [sm_bdepth], 0
    je .ad_top
    call msg_reset
    lea rcx, [s_arr_blk1]
    call msg_addz
    mov ecx, [r12 + S_TOK]
    call msg_tok
    lea rcx, [s_str_if2]
    call block_is_loop
    jne .ad_blk_msg
    lea rcx, [s_str_loop2]
.ad_blk_msg:
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, [r12 + S_TOK]
    call diag_error_tok
.ad_top:
    mov ecx, [r12 + S_MODETOK]
    call tok_text
    xor r15d, r15d
    xor ecx, ecx
.ad_digit:
    cmp ecx, edx
    jae .ad_digits_done
    movzx r8d, byte [rax + rcx]
    sub r8d, '0'
    inc ecx
    cmp r8d, 9
    ja .ad_bad_size
    cmp r15d, MAX_ALEN
    ja .ad_digit
    imul r15d, r15d, 10
    add r15d, r8d
    jmp .ad_digit
.ad_digits_done:
    test r15, r15
    jz .ad_bad_size
    cmp r15, MAX_ALEN
    jbe .ad_size_ok
.ad_bad_size:
    call msg_reset
    lea rcx, [s_arr_size]
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, [r12 + S_MODETOK]
    call diag_error_tok
.ad_size_ok:
    mov ecx, [r12 + S_TOK]
    call tok_scope
    call var_find
    mov r14d, eax
    cmp eax, -1
    je .ad_values
    shl rax, 5
    add rax, [g_vars]
    mov rbx, rax
    movzx eax, word [rbx + VR_TYPE]
    cmp dword [rbx + VR_ALEN], 0
    je .redecl_type
    cmp ax, [r12 + S_MODE]
    jne .redecl_arr_type
    call .same_uns
    movzx eax, word [rbx + VR_TYPE]
    jne .redecl_arr_type
    cmp [rbx + VR_ALEN], r15d
    jne .ad_len_diff
    call msg_reset
    lea rcx, [s_var_q]
    call msg_addz
    mov ecx, [r12 + S_TOK]
    call msg_tok
    lea rcx, [s_already_at]
    call msg_addz
    mov ecx, [rbx + VR_LINE]
    mov edx, [r12 + S_TOK]
    call msg_line
    lea rcx, [s_latest]
    call msg_addz
    mov ecx, [r12 + S_TOK]
    call diag_warn_tok
    mov dword [r12 + S_NPIECES], 1
.ad_values:
    mov eax, [r12 + S_NPARTS]
    cmp rax, r15
    ja .ad_too_many
    xor esi, esi
.ad_check:
    cmp esi, [r12 + S_NPARTS]
    jae .ad_store
    mov eax, [r12 + S_PARTS]
    add eax, esi
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    shl rcx, 4
    add rcx, [g_parts]
    movzx edx, word [r12 + S_MODE]
    mov r8d, [r12 + S_TOK]
    mov qword [ca_arr], 1
    call check_assign
    mov qword [ca_arr], 0
    inc esi
    jmp .ad_check
.ad_store:
    cmp dword [sm_fn], 0
    je .ad_new
    mov dword [r12 + S_NPIECES], 1  ; array punya fungsi kosong lagi tiap dipanggil
.ad_new:
    cmp r14d, -1
    jne .ad_known
    mov ecx, [r12 + S_TOK]
    movzx edx, word [r12 + S_MODE]
    call var_insert
    mov r14d, eax
    mov ecx, eax
    mov edx, [r12 + S_TOK]
    call un_mark
    VARP rax, r14d
    mov [rax + VR_ALEN], r15d
    movzx ecx, word [r12 + S_MODE]
    call elem_size
    lea rdx, [r15 - 1]
    imul rdx, rax
    add [g_vars_size], rdx
    cmp qword [g_vars_size], MAX_DATA
    ja .ad_too_big
.ad_known:
    mov [r12 + S_VAR], r14d
    mov ecx, [r12 + S_TOK]
    call tok_line
    mov ecx, r14d
    shl rcx, 5
    add rcx, [g_vars]
    mov [rcx + VR_LINE], eax
    jmp .next
.ad_too_big:
    call msg_reset
    lea rcx, [s_data_big]
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, [r12 + S_TOK]
    call diag_error_tok
.ad_too_many:
    call msg_reset
    lea rcx, [s_arr_q]
    call msg_addz
    mov ecx, [r12 + S_TOK]
    call msg_tok
    lea rcx, [s_has]
    call msg_addz
    mov rcx, r15
    call msg_addu
    lea rcx, [s_elems_got]
    call msg_addz
    mov ecx, [r12 + S_NPARTS]
    call msg_addu
    lea rcx, [s_values]
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, [r12 + S_TOK]
    call diag_error_tok
.ad_len_diff:
    call msg_reset
    lea rcx, [s_arr_q]
    call msg_addz
    mov ecx, [r12 + S_TOK]
    call msg_tok
    lea rcx, [s_decl_with]
    call msg_addz
    mov ecx, [rbx + VR_ALEN]
    call msg_addu
    lea rcx, [s_elements]
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, [r12 + S_TOK]
    call diag_error_tok

.redecl_arr_type:
    mov r15d, eax
    cmp byte [rbx + VR_UNS], 0
    je .redecl_arr_say
    mov r15d, TY_UINT
.redecl_arr_say:
    call msg_reset
    lea rcx, [s_var_q]
    call msg_addz
    mov ecx, [r12 + S_TOK]
    call msg_tok
    lea rcx, [s_already_as]
    call msg_addz
    mov ecx, r15d
    mov edx, 1
    call type_desc
    mov rcx, rax
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, [r12 + S_TOK]
    call diag_error_tok

.aset:
    mov qword [sm_carry], 0
    mov ecx, [r12 + S_TOK]
    call var_lookup
    cmp eax, -1
    je .assign
    mov [r12 + S_VAR], eax
    mov r14d, eax
    shl rax, 5
    add rax, [g_vars]
    cmp dword [rax + VR_ALEN], 0
    jne .aset_arr
    mov ecx, [r12 + S_TOK]
    jmp err_not_array
.aset_arr:
    movzx eax, word [rax + VR_TYPE]
    mov [r12 + S_MODE], ax
    mov eax, [r12 + S_PARTS]
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    shl rcx, 4
    add rcx, [g_parts]
    mov edx, r14d
    mov r8d, [r12 + S_TOK]
    call check_index
    cmp dword [r12 + S_NPARTS], 2
    jb .next
    mov eax, [r12 + S_PARTS]
    inc eax
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    shl rcx, 4
    add rcx, [g_parts]
    movzx edx, word [r12 + S_MODE]
    mov r8d, [r12 + S_TOK]
    mov qword [ca_arr], 1
    call check_assign
    mov qword [ca_arr], 0
    jmp .next

.if_stmt:
    mov qword [sm_carry], 0
    mov ecx, [r12 + S_PARTS]
    call check_if
    mov rcx, [sm_bdepth]
    lea rdx, [sm_bstack]
    mov eax, [r12 + S_PIECES]
    mov [rdx + rcx * 8], rax
    lea rdx, [sm_bkind]
    mov eax, BK_IF
    cmp word [r12 + S_MODE], 0
    je .if_push
    mov eax, BK_LOOP                ; punya while
.if_push:
    mov [rdx + rcx * 8], rax
    inc qword [sm_bdepth]
    jmp .next

.else_stmt:
    mov qword [sm_carry], 0
    mov rcx, [sm_bdepth]
    lea rdx, [sm_bstack]
    mov eax, [r12 + S_PIECES]
    mov [rdx + rcx * 8], rax
    lea rdx, [sm_bkind]
    mov qword [rdx + rcx * 8], BK_IF
    inc qword [sm_bdepth]
    jmp .next

.loop_stmt:
    mov qword [sm_carry], 0
    mov eax, [r12 + S_PARTS]
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    shl rcx, 4
    add rcx, [g_parts]
    mov rbx, rcx
    cmp dword [r12 + S_KIND], SK_WHILE
    jne .loop_count
    mov byte [rbx + V_TYPE], TY_INT ; angkanya cuma pajangan
    mov dword [rbx + V_DATA], INT_MAX
.loop_count:
    call is_from
    jne .loop_value
    call check_range
    mov rcx, rbx
.loop_value:
    call check_value
    mov r14d, eax
    mov rcx, rbx
    call value_finish
    lea rsi, [s_count1]
    cmp r14d, TY_INT
    jne .bad_count
    mov rax, [g_vars_size]
    add rax, 3
    and rax, -4
    mov [r12 + S_NPIECES], eax
    add rax, 8
    mov [g_vars_size], rax
    cmp word [r12 + S_KIND], SK_FOR
    jne .loop_push
    mov ecx, [r12 + S_TOK]
    call tok_scope
    call var_find
    cmp eax, -1
    je .loop_new_var
    mov r15d, eax
    shl rax, 5
    add rax, [g_vars]
    movzx ecx, word [rax + VR_TYPE]
    cmp dword [rax + VR_ALEN], 0
    jne .bad_loop_var
    cmp ecx, TY_INT
    jne .bad_loop_var
    mov [r12 + S_VAR], r15d
    jmp .loop_push
.loop_new_var:
    cmp qword [sm_bdepth], 0
    jne .undeclared_in_block
    mov ecx, [r12 + S_TOK]
    mov edx, TY_INT
    call var_insert
    mov [r12 + S_VAR], eax
.loop_push:
    call is_from
    jne .loop_in
    mov ecx, [r12 + S_TOK]
    mov edx, TY_INT
    call var_anon
    mov [r12 + S_VAR], eax
.loop_in:
    mov rcx, [sm_bdepth]
    lea rdx, [sm_bstack]
    mov eax, [r12 + S_PIECES]
    mov [rdx + rcx * 8], rax
    lea rdx, [sm_bkind]
    mov qword [rdx + rcx * 8], BK_LOOP
    inc qword [sm_bdepth]
    jmp .next
.bad_count:
    call msg_reset
    mov rcx, rsi
    call msg_addz
    mov ecx, r14d
    call type_name
    mov rcx, rax
    call msg_addz
    mov rcx, rbx
    call value_pos
    lea rcx, [s_type]
    call diag_error_tok
.bad_loop_var:
    mov r14d, ecx
    mov ebx, [rax + VR_ALEN]
    call msg_reset
    lea rcx, [s_lvar1]
    call msg_addz
    mov ecx, [r12 + S_TOK]
    call msg_tok
    lea rcx, [s_lvar2]
    call msg_addz
    mov ecx, r14d
    mov edx, ebx
    call type_desc
    mov rcx, rax
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, [r12 + S_TOK]
    call diag_error_tok

.assign:
    mov qword [sm_carry], 0
    mov ecx, [r12 + S_TOK]
    call var_lookup
    cmp eax, -1
    mov ecx, [r12 + S_TOK]
    je err_undef
    mov [r12 + S_VAR], eax
    shl rax, 5
    add rax, [g_vars]
    cmp dword [rax + VR_ALEN], 0
    je .assign_scalar
    mov ecx, [r12 + S_TOK]
    jmp err_need_index
.assign_scalar:
    movzx edx, word [rax + VR_TYPE]
    mov [r12 + S_MODE], dx
    cmp dword [r12 + S_NPARTS], 0
    je .next
    mov r14d, edx
    mov eax, [r12 + S_PARTS]
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    shl rcx, 4
    add rcx, [g_parts]
    mov edx, r14d
    mov r8d, [r12 + S_TOK]
    call check_assign
    jmp .next

.out:
    mov ecx, [r12 + S_MODETOK]
    cmp ecx, NO_TOKEN
    je .out_parts
    call tok_text
    cmp edx, 1
    jne .bad_mode
    cmp byte [rax], 's'
    je .out_parts
.bad_mode:
    call msg_reset
    lea rcx, [s_mode1]
    call msg_addz
    mov ecx, [r12 + S_MODETOK]
    call msg_tok
    lea rcx, [s_mode2]
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, [r12 + S_MODETOK]
    dec edx
    call diag_error_tok

.out_parts:
    mov rax, [g_npieces]
    mov [r12 + S_PIECES], eax
    cmp dword [g_ncall], 0
    jne .out_calls
.out_carry:
    mov r15, [sm_carry]
    xor r14d, r14d
.part:
    cmp r14d, [r12 + S_NPARTS]
    jae .parts_done
    mov eax, [r12 + S_PARTS]
    add eax, r14d
    mov rdx, [g_roots]
    mov ebx, [rdx + rax * 4]
    shl rbx, 4
    add rbx, [g_parts]
    mov rsi, [g_pool_len]
    mov rcx, rbx
    call check_value
    mov edi, eax
    and byte [rbx + V_BAD], ~VB_BIG
    mov rcx, rbx
    call value_finish
    cmp edi, TY_FLOAT
    jne .part_kind
    mov dword [g_fltio], 1
.part_kind:
    cmp edi, TY_INT
    jne .part_sort
    test byte [rbx + V_BAD], VB_UNS
    jz .part_sort
    cmp byte [rbx + V_KIND], VK_INT
    je .part_sort
    mov rcx, rbx
    call un_text
    mov edi, TY_STR
.part_sort:
    movzx eax, byte [rbx + V_KIND]
    mov ecx, PK_ELEM
    cmp eax, VK_ELEM
    je .part_elem
    mov ecx, PK_CALL
    cmp eax, VK_CALL
    je .part_elem
    cmp eax, VK_EXPR
    jne .part_plain
    cmp edi, TY_STR
    je .part_elem
    jmp .part_expr
.part_plain:
    cmp edi, TY_FLOAT
    je .part_expr
    cmp eax, VK_VAR
    je .part_var
    cmp eax, VK_INT
    je .part_int
    cmp eax, VK_BOOL
    je .part_bool
    cmp eax, VK_NULL
    jne .part_text
    lea rcx, [s_null]
    mov edx, 4
    call pool_add
    jmp .part_text
.part_bool:
    lea rcx, [s_true]
    mov edx, 4
    cmp dword [rbx + V_DATA], 0
    jne .part_bool_add
    lea rcx, [s_false]
    mov edx, 5
.part_bool_add:
    call pool_add
    jmp .part_text
.part_int:
    mov eax, [rbx + V_DATA]
    test byte [rbx + V_BAD], VB_UNS
    jnz .part_int_pos
    test eax, eax
    jns .part_int_pos
    lea rcx, [s_minus_char]
    mov edx, 1
    call pool_add
    mov ecx, [rbx + V_DATA]
    neg ecx
    jmp .part_int_dec
.part_int_pos:
    mov ecx, eax
.part_int_dec:
    call u64_to_dec
    mov rcx, rax
    call pool_add
.part_text:
    test r15, r15
    jnz .part_extend
    mov ecx, PK_TEXT
    mov edx, esi
    call new_piece
    mov r15, rax
.part_extend:
    mov rax, [g_pool_len]
    sub eax, [r15 + P_A]
    mov [r15 + P_B], eax
    jmp .part_next
.part_var:
    xor r15d, r15d
    mov eax, [rbx + V_DATA]
    shl rax, 5
    add rax, [g_vars]
    mov edx, [rbx + V_DATA]
    mov ecx, PK_INT
    cmp edi, TY_INT
    je .part_var_add
    mov ecx, PK_BOOL
    cmp edi, TY_BOOL
    je .part_var_add
    mov ecx, PK_STR
.part_var_add:
    call new_piece
    jmp .part_next
.part_expr:
    xor r15d, r15d
    mov rdx, rbx
    sub rdx, [g_parts]
    shr rdx, 4
    mov ecx, PK_EXPR
    call new_piece
    jmp .part_next
.part_elem:
    xor r15d, r15d
    mov rdx, rbx
    sub rdx, [g_parts]
    shr rdx, 4
    call new_piece
    mov [rax + P_B], edi
.part_next:
    inc r14d
    jmp .part

    ; fungsi yang dipanggil di sini jalan sebelum apa pun di baris ini dicetak,
    ; jadi teksnya ga boleh nempel ke baris sebelumnya
.out_calls:
    xor r14d, r14d
.out_call:
    cmp r14d, [r12 + S_NPARTS]
    jae .out_carry
    mov eax, [r12 + S_PARTS]
    add eax, r14d
    inc r14d
    mov rdx, [g_roots]
    PART rcx, [rdx + rax * 4]
    call has_call
    jz .out_call
    mov qword [sm_carry], 0
    jmp .out_carry

.parts_done:
    cmp word [r12 + S_MODE], 0
    jne .out_count
    test r15, r15
    jnz .crlf
    mov ecx, PK_TEXT
    mov rdx, [g_pool_len]
    call new_piece
    mov r15, rax
.crlf:
    lea rcx, [s_crlf]
    mov edx, NL_LEN
    call pool_add
    mov rax, [g_pool_len]
    sub eax, [r15 + P_A]
    mov [r15 + P_B], eax
.out_count:
    cmp word [r12 + S_KIND], SK_INPUT
    jne .carry_keep
    xor r15d, r15d
.carry_keep:
    mov [sm_carry], r15
    mov rax, [g_npieces]
    sub eax, [r12 + S_PIECES]
    mov [r12 + S_NPIECES], eax

.next:
    add r12, S_SIZE
    jmp .stmt
.finish:
    cmp qword [g_nfn], 0
    jne .fns
    call un_done
    call lp_fold
    jmp .r
.fns:
    call fn_next
    test rax, rax
    jz .graph
    lea r12, [rax + S_SIZE]
    STMT r13, [rax + S_PIECES]
    jmp .start
.graph:
    call un_done
    call fn_graph
    call fn_spare
.r:
    ENDF

; rcx = node nilai pertama statement r12
.first_value:
    mov eax, [r12 + S_PARTS]
    mov rdx, [g_roots]
    PART rcx, [rdx + rax * 4]
    ret

RODATA
s_minus_char db "-"

BSS
pc_new  resq 1
pc_len  resq 1
pc_tab  resq 1
pc_mask resq 1

CODE

FUNC pool_compact
    mov rcx, [g_pool_len]
    add rcx, 16
    call mem_alloc
    mov [pc_new], rax
    mov qword [pc_len], 0
    mov rcx, [g_npieces]
    add rcx, [g_nparts]
    shl rcx, 1
    mov eax, 16
.cap:
    cmp rax, rcx
    jae .cap_ok
    shl rax, 1
    jmp .cap
.cap_ok:
    lea rdx, [rax - 1]
    mov [pc_mask], rdx
    shl rax, 4
    mov rcx, rax
    call mem_alloc
    mov [pc_tab], rax

    mov r12, [g_pieces]
    mov r13, [g_npieces]
    shl r13, 4
    add r13, r12
.pieces:
    cmp r12, r13
    jae .stmts
    cmp dword [r12 + P_KIND], PK_EXPR
    jae .piece_tree
    cmp dword [r12 + P_KIND], PK_TEXT
    jne .piece_next
    mov ecx, [r12 + P_A]
    mov edx, [r12 + P_B]
    call intern
    mov [r12 + P_A], eax
.piece_next:
    add r12, P_SIZE
    jmp .pieces
.piece_tree:
    PART rcx, [r12 + P_A]
    call intern_tree
    jmp .piece_next

.stmts:
    ; nilai bawaan modal
    mov r12, [g_pars]
    mov r13, [g_npar]
.par:
    test r13, r13
    jz .bodies
    mov ecx, [r12 + PR_DEF]
    cmp ecx, NO_EXPR
    je .par_next
    call node_ptr
    mov rcx, rax
    call intern_tree
.par_next:
    add r12, PR_SIZE
    dec r13
    jmp .par

.bodies:
    mov r12, [g_stmts]
    mov r13, [g_nstmt]
    shl r13, 5
    add r13, r12
.stmt:
    cmp r12, r13
    jae .done
    cmp word [r12 + S_KIND], SK_OUT
    je .stmt_next
    cmp word [r12 + S_KIND], SK_INPUT
    je .stmt_input
    cmp word [r12 + S_KIND], SK_IF
    je .stmt_if
    cmp word [r12 + S_KIND], SK_ADECL
    je .stmt_all
    cmp word [r12 + S_KIND], SK_ASET
    je .stmt_all
    cmp dword [r12 + S_NPARTS], 0
    je .stmt_next
    mov eax, [r12 + S_PARTS]
    mov rdx, [g_roots]
    mov eax, [rdx + rax * 4]
    shl rax, 4
    add rax, [g_parts]
    mov r14, rax
    mov rcx, r14
    call intern_tree
    jmp .stmt_next
.stmt_input:
    mov ecx, [r12 + S_MODETOK]
    cmp ecx, NO_TOKEN
    je .stmt_next
    call node_ptr
    mov rcx, rax
    call intern_tree
    jmp .stmt_next
.stmt_if:
    mov eax, [r12 + S_PARTS]
    mov rdx, [g_roots]
    mov eax, [rdx + rax * 4]
    shl rax, 4
    add rax, [g_parts]
    mov rcx, rax
    call intern_tree
    jmp .stmt_next
.stmt_all:
    xor r15d, r15d
.all_loop:
    cmp r15d, [r12 + S_NPARTS]
    jae .stmt_next
    mov eax, [r12 + S_PARTS]
    add eax, r15d
    mov rdx, [g_roots]
    mov eax, [rdx + rax * 4]
    shl rax, 4
    add rax, [g_parts]
    mov rcx, rax
    call intern_tree
    inc r15d
    jmp .all_loop
.stmt_next:
    add r12, S_SIZE
    jmp .stmt
.done:
    mov rax, [pc_new]
    mov [g_pool], rax
    mov rax, [pc_len]
    mov [g_pool_len], rax
    ENDF

; cari teks yang isinya sama di pool baru, kalo ga ada baru ditambahin.
; ecx = posisi di pool lama, edx = panjang. balik eax = posisi di pool baru
FUNC intern
    mov r12d, ecx
    mov r13d, edx
    mov rsi, [g_pool]
    add rsi, r12
    lea r14, [rsi + r13]
    imul ebx, r13d, 0x01000193
    mov rcx, rsi
.hash:
    cmp rcx, r14
    jae .hashed
    call .word
    xor ebx, eax
    imul ebx, ebx, 0x01000193
    mov eax, ebx
    shr eax, 15
    xor ebx, eax
    add rcx, 4
    jmp .hash
.hashed:
    mov r12d, ebx
.probe:
    and r12, [pc_mask]
    mov r15, r12
    shl r15, 4
    add r15, [pc_tab]
    mov eax, [r15 + 8]
    test eax, eax
    jz .insert
    cmp [r15], ebx
    jne .next
    cmp [r15 + 12], r13d
    jne .next
    lea rdi, [rax - 1]
    add rdi, [pc_new]
    sub rdi, rsi
    mov rcx, rsi
.cmp:
    cmp rcx, r14
    jae .equal
    mov al, [rcx]
    cmp al, [rcx + rdi]
    jne .next
    inc rcx
    jmp .cmp
.equal:
    mov eax, [r15 + 8]
    dec eax
    ENDF
.next:
    inc r12
    jmp .probe
.insert:
    mov rcx, [pc_new]
    add rcx, [pc_len]
    mov rdx, rsi
    mov r8, r13
    call mem_copy
    mov rax, [pc_len]
    mov [r15], ebx
    lea edx, [rax + 1]
    mov [r15 + 8], edx
    mov [r15 + 12], r13d
    add [pc_len], r13
    ENDF

; 4 byte dari rcx, byte yang lewat ujung (r14) dianggap nol
.word:
    lea rax, [r14 - 4]
    cmp rcx, rax
    ja .tail
    mov eax, [rcx]
    ret
.tail:
    xor eax, eax
    mov rdx, r14
.tl:
    dec rdx
    shl eax, 8
    mov al, [rdx]
    cmp rdx, rcx
    ja .tl
    ret

; teks angka di rsi -> edx:eax = isi double-nya
flt_read:
    push rbx
    lea rbx, [flt_work]
    call p_atof
    pop rbx
    ret

make_bool_const:
    mov byte [rbx + V_KIND], VK_BOOL
    mov byte [rbx + V_TYPE], TY_BOOL
    mov byte [rbx + V_NEG], 0
    mov byte [rbx + V_BAD], 0
    mov [rbx + V_DATA], eax
    ret

pool_equal:
    mov eax, [rcx + V_DATA + 4]
    cmp eax, [rdx + V_DATA + 4]
    jne .no
    mov r8d, [rcx + V_DATA]
    mov r9d, [rdx + V_DATA]
    add r8, [g_pool]
    add r9, [g_pool]
    xor r10d, r10d
.loop:
    cmp r10d, eax
    jae .yes
    mov r11b, [r8 + r10]
    cmp r11b, [r9 + r10]
    jne .no
    inc r10d
    jmp .loop
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; kondisi di akar nomor ecx
FUNC check_if
    mov ebx, ecx
    mov rax, [g_roots]
    mov ecx, [rax + rbx * 4]
    call cond_types
    mov esi, edx
    test eax, eax
    jz .check
    mov ecx, esi
    call cond_order
    mov esi, eax
.check:
    mov rax, [g_roots]
    mov [rax + rbx * 4], esi
    PART rcx, esi
    call check_cond
    ENDF

; periksa semua perbandingan di node ecx. eax = 1 kalo ada bool yang ternyata berdiri sendiri:
; 'menang or x is 3' itu menang atau x is 3, soalnya menang ga bisa dibandingin sama 3.
; yang di dalam kurung diberesin di situ juga. edx = nodenya, bisa pindah kalo isinya disusun ulang
FUNC cond_types
    mov edi, ecx
    PART rbx, ecx
    movzx r12d, byte [rbx + V_NEG]
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_OR
    je .pair
    cmp eax, VK_AND
    je .pair
    mov dword [sm_lone], 0
    mov rcx, rbx
    call check_cond
    mov esi, [sm_lone]
    jmp .whole
.pair:
    mov ecx, [rbx + V_DATA]
    call cond_types
    mov [rbx + V_DATA], edx
    mov esi, eax
    mov ecx, [rbx + V_DATA + 4]
    call cond_types
    mov [rbx + V_DATA + 4], edx
    or esi, eax
    test esi, esi
    jz .whole
    mov byte [rbx + V_NEG], 0       ; kelompoknya bubar
    test r12d, CG_PAREN
    jz .whole
    mov ecx, edi
    call cond_order
    mov edi, eax
    PART rcx, eax
    mov byte [rcx + V_NEG], 1
    xor esi, esi
.whole:
    test r12d, CG_NOT
    jz .r
    mov ecx, edi
    call rc_cond.flip
.r:
    mov eax, esi
    mov edx, edi
    ENDF

; and/or di node ecx disusun ulang -> eax = nodenya
cond_order:
    mov dword [cj_and], -1
    mov dword [cj_or], -1
    call cond_join
    call cond_flush
    mov eax, [cj_or]
    ret

; susun ulang and/or di node ecx: and duluan, kelompok yang masih utuh ga dibongkar
FUNC cond_join
    mov ebx, ecx
    PART rsi, ecx
    movzx eax, byte [rsi + V_KIND]
    cmp eax, VK_OR
    je .pair
    cmp eax, VK_AND
    jne .atom
.pair:
    cmp byte [rsi + V_NEG], 0
    jne .atom
    mov edi, [rsi + V_DATA + 4]
    mov ecx, [rsi + V_DATA]
    call cond_join
    mov [cj_pend], ebx
    mov ecx, edi
    call cond_join
    ENDF
.atom:
    cmp dword [cj_and], -1
    je .set
    mov edi, [cj_pend]
    PART rsi, edi
    cmp byte [rsi + V_KIND], VK_AND
    jne .or
    mov eax, [cj_and]
    mov [rsi + V_DATA], eax
    mov [rsi + V_DATA + 4], ebx
    mov ebx, edi
    jmp .set
.or:
    call cond_flush
    mov [cj_orn], edi
.set:
    mov [cj_and], ebx
    ENDF

cond_flush:
    mov eax, [cj_and]
    cmp dword [cj_or], -1
    je .r
    PART rcx, [cj_orn]
    mov [rcx + V_DATA + 4], eax
    mov eax, [cj_or]
    mov [rcx + V_DATA], eax
    mov eax, [cj_orn]
.r:
    mov [cj_or], eax
    ret

FUNC check_cond
    mov rbx, rcx
    cmp byte [rbx + V_KIND], VK_OR
    je .or
    cmp byte [rbx + V_KIND], VK_AND
    je .and
    cmp byte [rbx + V_KIND], VK_BOOL
    je .bool
    movzx r12d, byte [rbx + V_NEG]
    mov edi, r12d
    and r12d, 7
    mov [rbx + V_NEG], r12b
    mov ecx, [rbx + V_DATA]
    call node_ptr
    mov r13, rax
    mov [sm_chr], rax
    mov rcx, r13
    call check_value
    mov r14d, eax
    and byte [r13 + V_BAD], ~VB_BIG
    mov rcx, r13
    call value_finish
    cmp r14d, TY_BOOL
    je .left_bool
    test edi, CMP_LONE
    jnz .bad_lone
.left_bool:
    mov ecx, [rbx + V_DATA + 4]
    call node_ptr
    mov r15, rax
    mov [sm_chr], rax
    mov rcx, r15
    call check_value
    mov esi, eax
    and byte [r15 + V_BAD], ~VB_BIG
    mov rcx, r15
    call value_finish
    mov qword [sm_chr], 0
    ; huruf lawan teks yang bukan huruf atau konstanta: hurufnya harus jadi teks dulu
    mov rcx, r13
    mov rdx, r15
    call .chr_text
    mov rcx, r15
    mov rdx, r13
    call .chr_text
    cmp r14d, TY_BOOL
    jne .kinds
    cmp esi, TY_BOOL
    je .kinds
    test edi, CMP_SHARE
    jz .kinds
    ; ga nyambung sama perbandingannya, jadi maksudnya 'is true'
    mov dword [sm_lone], 1
    mov dword [rbx + V_DATA + 4], 0
    mov r12d, CMP_IS
    mov [rbx + V_NEG], r12b
    mov r15, [g_parts]
    mov rcx, r15
    call check_value
    mov esi, eax
.kinds:
    cmp r14d, TY_FLOAT
    jne .not_float
    cmp esi, TY_FLOAT
    je .float
    cmp esi, TY_INT
    je .float
.not_float:
    cmp esi, TY_FLOAT
    jne .no_float
    cmp r14d, TY_INT
    je .float
.no_float:
    cmp r12d, CMP_LT
    jae .ordered
    cmp r14d, esi
    je .types_ok
    mov eax, r14d
    or eax, esi
    cmp r14d, TY_NULL
    je .one_null
    cmp esi, TY_NULL
    jne .bad_compare
.one_null:
    cmp r14d, TY_STR
    je .types_ok
    cmp esi, TY_STR
    je .types_ok
    jmp .bad_compare
    ; int lawan float: dibandingin sebagai float
.float:
    lea rcx, [rbx + V_DATA]
    call un_side
    mov r13, rax
    lea rcx, [rbx + V_DATA + 4]
    call un_side
    mov r15, rax
    cmp r12d, CMP_LT
    jb .float_type
    mov eax, edi
    and eax, CMP_FLIP
    or eax, r12d
    mov [rbx + V_NEG], al
.float_type:
    mov byte [rbx + V_TYPE], TY_FLOAT
    mov cl, [r13 + V_BAD]
    or cl, [r15 + V_BAD]
    mov [rbx + V_BAD], cl
    ENDF
.ordered:
    cmp r14d, TY_FLOAT
    je .left_num
    cmp r14d, TY_INT
    jne .bad_ordered_left
.left_num:
    cmp esi, TY_INT
    jne .bad_ordered_right
    mov al, [r13 + V_BAD]
    or al, [r15 + V_BAD]
    test al, VB_UNS
    jz .types_ok
    ; salah satunya uint: dua-duanya digeser biar bisa dibandingin sebagai int
    mov ecx, [rbx + V_DATA]
    call un_flip
    mov [rbx + V_DATA], eax
    PART r13, eax
    mov ecx, [rbx + V_DATA + 4]
    call un_flip
    mov [rbx + V_DATA + 4], eax
    PART r15, eax
.types_ok:
    mov eax, r14d
    cmp eax, TY_NULL
    jne .store_type
    mov eax, esi
.store_type:
    mov [rbx + V_TYPE], al
    mov cl, [r13 + V_BAD]
    or cl, [r15 + V_BAD]
    mov [rbx + V_BAD], cl
    movzx edi, byte [r13 + V_KIND]
    movzx ecx, byte [r15 + V_KIND]
    cmp eax, TY_STR
    je .fold_str
    cmp eax, TY_NULL
    je .fold_null_null
    cmp edi, ecx
    jne .done
    cmp edi, VK_INT
    je .fold_num
    cmp edi, VK_BOOL
    je .fold_num
    jmp .done
.fold_num:
    mov r8d, [r13 + V_DATA]
    mov r9d, [r15 + V_DATA]
    xor eax, eax
    cmp r12d, CMP_IS
    je .f_is
    cmp r12d, CMP_ISNOT
    je .f_isnot
    cmp r12d, CMP_LT
    je .f_lt
    cmp r12d, CMP_LE
    je .f_le
    cmp r12d, CMP_GE
    je .f_ge
    cmp r8d, r9d
    setg al
    jmp .fold_set
.f_is:
    cmp r8d, r9d
    sete al
    jmp .fold_set
.f_isnot:
    cmp r8d, r9d
    setne al
    jmp .fold_set
.f_lt:
    cmp r8d, r9d
    setl al
    jmp .fold_set
.f_le:
    cmp r8d, r9d
    setle al
    jmp .fold_set
.f_ge:
    cmp r8d, r9d
    setge al
    jmp .fold_set
.fold_null_null:
    mov eax, 1
    jmp .fold_eq
.fold_str:
    ; cuma yang dua-duanya teks konstan atau null
    cmp edi, VK_VAR
    jae .done
    cmp ecx, VK_VAR
    jae .done
    cmp edi, ecx
    jne .fold_diff
    cmp edi, VK_NULL
    je .fold_same
    mov rcx, r13
    mov rdx, r15
    call pool_equal
    jmp .fold_eq
.fold_same:
    mov eax, 1
    jmp .fold_eq
.fold_diff:
    xor eax, eax
.fold_eq:
    cmp r12d, CMP_ISNOT
    jne .fold_set
    xor eax, 1
.fold_set:
    movzx eax, al
    call make_bool_const
.done:
    ENDF
    ; udah ketauan hasilnya
.bool:
    mov byte [rbx + V_TYPE], TY_BOOL
    ENDF

.or:
    mov byte [rbx + V_NEG], 0
    mov ecx, [rbx + V_DATA]
    call node_ptr
    mov r13, rax
    mov rcx, r13
    call check_cond
    mov ecx, [rbx + V_DATA + 4]
    call node_ptr
    mov r15, rax
    mov rcx, r15
    call check_cond
    cmp byte [r13 + V_KIND], VK_BOOL
    jne .or_right
    cmp dword [r13 + V_DATA], 0
    jne .or_true
    mov rcx, r15
    call copy_node
    ENDF
.or_right:
    cmp byte [r15 + V_KIND], VK_BOOL
    jne .or_done
    cmp dword [r15 + V_DATA], 0
    jne .or_drop
    mov rcx, r13
    call copy_node
    ENDF
.or_drop:
    test byte [r13 + V_BAD], VB_FAIL
    jnz .or_done
.or_true:
    mov eax, 1
    call make_bool_const
    ENDF
.or_done:
    mov al, [r13 + V_BAD]
    or al, [r15 + V_BAD]
    mov [rbx + V_BAD], al
    ENDF

.and:
    mov byte [rbx + V_NEG], 0
    mov ecx, [rbx + V_DATA]
    call node_ptr
    mov r13, rax
    mov rcx, r13
    call check_cond
    mov ecx, [rbx + V_DATA + 4]
    call node_ptr
    mov r15, rax
    mov rcx, r15
    call check_cond
    cmp byte [r13 + V_KIND], VK_BOOL
    jne .and_right
    cmp dword [r13 + V_DATA], 0
    je .and_false
    mov rcx, r15
    call copy_node
    ENDF
.and_right:
    cmp byte [r15 + V_KIND], VK_BOOL
    jne .and_done
    cmp dword [r15 + V_DATA], 0
    je .and_drop
    mov rcx, r13
    call copy_node
    ENDF
.and_drop:
    test byte [r13 + V_BAD], VB_FAIL
    jnz .or_done
.and_false:
    xor eax, eax
    call make_bool_const
    ENDF
.and_done:
    jmp .or_done

.bad_lone:
    call msg_reset
    lea rcx, [s_need_cond]
    call msg_addz
    mov ecx, r14d
    call type_name
    mov rcx, rax
    call msg_addz
    mov rcx, r13
    call value_pos
    lea rcx, [s_type]
    call diag_error_tok

.bad_ordered_left:
    mov esi, r14d
.bad_ordered_right:
    call msg_reset
    lea rcx, [s_operator]
    call msg_addz
    lea rax, [cmp_chars]
    mov cl, [rax + r12]
    call msg_addc
    cmp r12d, CMP_LE
    jb .op_done
    mov cl, '='
    call msg_addc
.op_done:
    lea rcx, [s_needs_num]
    call msg_addz
    mov ecx, esi
    call type_name
    mov rcx, rax
    call msg_addz
    lea rcx, [s_type]
    mov edx, [rbx + V_TOK]
    call diag_error_tok

.bad_compare:
    call msg_reset
    lea rcx, [s_cmp1]
    call msg_addz
    mov ecx, r14d
    call type_name
    mov rcx, rax
    call msg_addz
    lea rcx, [s_with]
    call msg_addz
    mov ecx, esi
    call type_name
    mov rcx, rax
    call msg_addz
    lea rcx, [s_type]
    mov edx, [rbx + V_TOK]
    call diag_error_tok

check_cond.chr_text:
    cmp word [rcx + V_KIND], VK_EXPR | OP_CHAR << 8
    jne .chr_r
    cmp word [rdx + V_KIND], VK_EXPR | OP_CHAR << 8
    je .chr_r
    cmp byte [rdx + V_KIND], VK_STR
    je .chr_r
    cmp byte [rdx + V_KIND], VK_NULL
    je .chr_r
    mov dword [g_join], 1
.chr_r:
    ret

FUNC intern_tree
    mov rbx, rcx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_CMP
    je .pair
    cmp eax, VK_OR
    je .pair
    cmp eax, VK_AND
    je .pair
    cmp eax, VK_EXPR
    je .expr
    cmp eax, VK_ELEM
    je .right
    cmp eax, VK_CALL
    je .args
    cmp eax, VK_STR
    jne .done
    cmp byte [rbx + V_NEG], 0
    jne .done
    cmp byte [rbx + V_TYPE], 0
    je .done
    mov ecx, [rbx + V_DATA]
    mov edx, [rbx + V_DATA + 4]
    call intern
    mov [rbx + V_DATA], eax
    mov byte [rbx + V_NEG], 1
    jmp .done
.pair:
    mov ecx, [rbx + V_DATA]
    call node_ptr
    mov rcx, rax
    call intern_tree
    mov ecx, [rbx + V_DATA + 4]
    call node_ptr
    mov rcx, rax
    call intern_tree
.done:
    ENDF
.expr:
    cmp byte [rbx + V_NEG], OP_NEG
    jne .pair
    mov ecx, [rbx + V_DATA]
    jmp .last
.right:
    mov ecx, [rbx + V_DATA + 4]
.last:
    call node_ptr
    mov rcx, rax
    call intern_tree
    ENDF
.args:
    mov esi, [rbx + V_DATA + 4]
.arg:
    cmp esi, NO_EXPR
    je .done
    PART rdi, esi
    mov ecx, [rdi + V_DATA]
    call node_ptr
    mov rcx, rax
    call intern_tree
    mov esi, [rdi + V_DATA + 4]
    jmp .arg

block_is_loop:
    mov rax, [sm_bdepth]
    lea rdx, [sm_bkind]
    cmp qword [rdx + rax * 8 - 8], BK_LOOP
    ret

elem_size:
    mov eax, 4
    cmp ecx, TY_INT
    je .r
    mov eax, 1
    cmp ecx, TY_BOOL
    je .r
    mov eax, 8
    cmp ecx, TY_FLOAT
    je .r
    mov eax, 16
.r:
    ret

type_desc:
    test edx, edx
    jnz .arr
    lea rax, [s_an_int]
    cmp ecx, TY_INT
    je .r
    lea rax, [s_a_str]
    cmp ecx, TY_STR
    je .r
    lea rax, [s_a_float]
    cmp ecx, TY_FLOAT
    je .r
    lea rax, [s_a_bool]
    ret
.arr:
    lea rax, [s_an_int_arr]
    cmp ecx, TY_INT
    je .r
    lea rax, [s_a_str_arr]
    cmp ecx, TY_STR
    je .r
    lea rax, [s_a_flt_arr]
    cmp ecx, TY_FLOAT
    je .r
    lea rax, [s_a_uint_arr]
    cmp ecx, TY_UINT
    je .r
    lea rax, [s_a_bool_arr]
.r:
    ret

err_not_array:
    mov ebx, ecx
    call var_lookup
    VARP rsi, eax
    call msg_reset
    lea rcx, [s_var_q]
    lea rdi, [s_not_arr]
    cmp word [rsi + VR_TYPE], TY_STR
    jne .put
    lea rcx, [s_chr_set]
    lea rdi, [s_chr_set2]
.put:
    call msg_addz
    mov ecx, ebx
    call msg_tok
    mov rcx, rdi
    call msg_addz
    lea rcx, [s_semantic]
    mov edx, ebx
    call diag_error_tok

err_need_index:
    mov ebx, ecx
    call msg_reset
    lea rcx, [s_arr_q]
    call msg_addz
    mov ecx, ebx
    call msg_tok
    lea rcx, [s_need_idx]
    call msg_addz
    ; kolomnya type: nomornya di belakang nama type-nya
    mov ecx, ebx
    call tok_span
    mov rsi, rcx
    mov edi, edx
    xor edx, edx
.dot:
    cmp edx, edi
    jae .name
    cmp byte [rsi + rdx], '.'
    je .name
    inc edx
    jmp .dot
.name:
    mov r12d, edx
    mov rcx, rsi
    call msg_add
    lea rcx, [s_idx_one]
    call msg_addz
    mov rcx, rsi
    add rcx, r12
    mov edx, edi
    sub edx, r12d
    call msg_add
    lea rcx, [s_semantic]
    mov edx, ebx
    call diag_error_tok

; lagi meriksa salinan fungsi? nz kalo iya
in_copy:
    mov eax, [sm_fn]
    test eax, eax
    jz .r
    dec eax
    FNP rax, eax
    mov eax, [rax + FN_FLAG]
    and eax, FF_COPY
    test eax, eax
.r:
    ret

; angka di node rcx disamarin jadi hitungan, biar salahnya baru ketauan pas jalan
late_int:
    mov edx, dword [g_nparts]
    add qword [g_nparts], 2
    PART rax, edx
    mov dword [rax], VK_INT | TY_INT << 16
    mov r8d, [rcx + V_TOK]
    mov [rax + V_TOK], r8d
    mov r8d, [rcx + V_DATA]
    mov [rax + V_DATA], r8d
    mov dword [rax + V_SIZE], VK_INT | TY_INT << 16
    mov dword [rax + V_SIZE + V_DATA], 0
    mov dword [rcx], VK_EXPR | OP_ADD << 8 | TY_INT << 16
    mov [rcx + V_DATA], edx
    inc edx
    mov [rcx + V_DATA + 4], edx
    ret

FUNC check_index
    mov rbx, rcx
    mov r13d, edx
    mov esi, r8d
    call check_value
    mov r12d, eax
    mov rcx, rbx
    call value_finish
    cmp r12d, TY_INT
    jne .bad
    cmp byte [rbx + V_KIND], VK_INT
    jne .ok
    mov eax, r13d
    shl rax, 5
    add rax, [g_vars]
    mov r14, rax
    mov r15d, [rbx + V_DATA]
    cmp r15d, 1
    jl .low
    cmp r15d, [r14 + VR_ALEN]
    jle .ok
.low:
    ; di salinan fungsi belum tentu salah: siapa tau dijaga 'if nilai.len >= 5'
    call in_copy
    jz .out
    cmp r15d, 1
    jge .late
    ; nilai[0] sama nilai[-1] ga bakal pernah bener
    mov eax, [rbx + V_TOK]
    shl rax, 4
    add rax, [g_tokens]
    movzx ecx, word [rax + T_KIND]
    cmp ecx, TK_INT
    je .out
    cmp ecx, TK_MINUS
    jne .late
    cmp word [rax - T_SIZE + T_KIND], TK_LBRACK
    je .out
.late:
    mov rcx, rbx
    call late_int
.ok:
    ENDF
.bad:
    call msg_reset
    lea rcx, [s_idx_type]
    call msg_addz
    mov ecx, r12d
    call type_name
    mov rcx, rax
    call msg_addz
    mov rcx, rbx
    call value_pos
    lea rcx, [s_type]
    call diag_error_tok
.out:
    call msg_reset
    lea rcx, [s_idx1]
    call msg_addz
    test r15d, r15d
    jns .out_pos
    mov cl, '-'
    call msg_addc
    neg r15d
.out_pos:
    mov ecx, r15d
    call msg_addu
    lea rcx, [s_idx2]
    call msg_addz
    mov ecx, [r14 + VR_ALEN]
    call msg_addu
    lea rcx, [s_idx3]
    call msg_addz
    mov ecx, esi
    call msg_tok
    lea rcx, [s_quote]
    call msg_addz
    mov rcx, rbx
    call value_pos
    lea rcx, [s_semantic]
    call diag_error_tok
