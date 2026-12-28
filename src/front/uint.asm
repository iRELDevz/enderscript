; uint: angka 0 sampai 4294967295. isinya 32 bit yang sama persis kayak int, jadi optimizer ga perlu tau ada uint:
; yang hasilnya beda (bagi, sisa, geser kanan, banding, cetak, jadi float) ditandain di sini terus ditulis ulang
; jadi hitungan int

RODATA
s_a_uint     db "a uint variable", 0
s_a_uint_arr db "a uint array", 0
s_tn_uint    db "uint", 0
s_uint_one   db "'uint' needs one value, like 'uint(text)'", 0
CODE_AFTER_RODATA

BSS
g_uint  resd 1                  ; ada kata uint di programnya
un_par  resq 1                  ; per modal: 1 = uint
CODE

; nama di token ecx ditulis uint (nama.uint, declare.nama = uint)? eax = 0/1. ecx tetep
un_decl:
    lea eax, [ecx + 2]
    shl rax, 4
    add rax, [g_tokens]
; token jenis di rax
un_word:
    cmp word [rax + T_KIND], TK_KINT
    jne .no
    cmp dword [rax + T_LEN], 4
    jne .no
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; variabel yang mau diisi (token ecx) uint? eax = 0/1
un_dst:
    push rcx
    push rcx
    call un_decl
    pop rcx
    pop rcx
    test eax, eax
    jnz .r
    call var_lookup
    cmp eax, -1
    je .no
    VARP rax, eax
    movzx eax, byte [rax + VR_UNS]
    shr eax, 2
.r:
    ret
.no:
    xor eax, eax
    ret

; variabel ecx baru dibikin dari token edx
FUNC un_mark
    mov ebx, ecx
    mov ecx, edx
    call un_decl
    test eax, eax
    jz .r
    VARP rbx, ebx
    mov byte [rbx + VR_UNS], VB_UNS
.r:
    ENDF

; modal sama fungsi yang jenisnya ditulis
FUNC un_prep
    cmp dword [g_uint], 0
    je .r
    mov ecx, dword [g_npar]
    add ecx, 16
    call mem_alloc
    mov [un_par], rax
    mov rdi, rax
    xor esi, esi
.p:
    cmp esi, dword [g_npar]
    jae .p_ok
    mov eax, esi
    shl rax, 4
    add rax, [g_pars]
    mov ecx, [rax + PR_TOK]
    call un_decl
    mov [rdi + rsi], al
    inc esi
    jmp .p
.p_ok:
    xor esi, esi
.f:
    cmp esi, dword [g_nfn]
    jae .r
    FNP rbx, esi
    inc esi
    cmp dword [rbx + FN_TYPE], TY_INT
    jne .f
    mov ecx, [rbx + FN_TOK]
    call un_decl
    test eax, eax
    jz .f
    or dword [rbx + FN_FLAG], FF_UNS
    jmp .f
.r:
    ENDF

; variabel buat modal rcx (nomor edx) baru dibikin
un_popen:
    cmp dword [g_uint], 0
    je .r
    cmp dword [rcx + PR_TYPE], TY_INT
    jne .r
    sub rcx, [g_pars]
    shr rcx, 4
    add rcx, [un_par]
    cmp byte [rcx], 0
    je .r
    VARP rdx, edx
    mov byte [rdx + VR_UNS], VB_UNS
.r:
    ret

; modal rdx (fungsi r8) dikasih node rcx, yang udah diperiksa. yang ga ditulis jenisnya ikut pemanggil sebelum
; badannya diperiksa
FUNC un_arg
    cmp byte [rcx + V_TYPE], TY_INT
    jne .r
    test byte [rcx + V_BAD], VB_UNS
    jz .r
    mov rbx, rcx
    mov rsi, rdx
    sub rsi, [g_pars]
    shr rsi, 4
    add rsi, [un_par]
    mov eax, [rdx + PR_TOK]
    inc eax
    shl rax, 4
    add rax, [g_tokens]
    cmp word [rax + T_KIND], TK_DOT
    je .typed
    cmp dword [rdx + PR_TYPE], TY_INT
    ja .typed
    test dword [r8 + FN_FLAG], FF_TAKEN
    jnz .typed
    mov byte [rsi], 1
.typed:
    cmp byte [rsi], 0
    je .r
    and byte [rbx + V_BAD], ~VB_BIG
.r:
    ENDF

; fn_guess buat modal rdi, sekalian nebak uint-nya
FUNC un_garg
    mov ebx, ecx
    mov r12d, edx
    cmp dword [g_uint], 0
    je .go
    call un_guess
    test eax, eax
    jz .go
    mov rcx, rdi
    sub rcx, [g_pars]
    shr rcx, 4
    add rcx, [un_par]
    mov byte [rcx], 1
.go:
    mov ecx, ebx
    mov edx, r12d
    call fn_guess
    ENDF

; hasil fungsi ecx (int, ditebak dari return-nya) uint?
FUNC un_result
    mov r12d, ecx
    FNP rbx, ecx
    mov esi, [rbx + FN_STMT]
    STMT rcx, esi
    mov edi, [rcx + S_PIECES]
.l:
    inc esi
    cmp esi, edi
    jae .r
    STMT rax, esi
    cmp word [rax + S_KIND], SK_RET
    jne .l
    mov eax, [rax + S_PARTS]
    mov rcx, [g_roots]
    mov ecx, [rcx + rax * 4]
    mov edx, r12d
    call un_guess
    test eax, eax
    jz .l
    or dword [rbx + FN_FLAG], FF_UNS
.r:
    ENDF

; node ecx di fungsi edx (-1 = di luar fungsi) bakal uint? eax = 0/1. cuma berarti kalo jenisnya int
FUNC un_guess
    mov r12d, edx
    PART rbx, ecx
    cmp byte [rbx + V_TYPE], 0
    je .new
    movzx eax, byte [rbx + V_BAD]
    shr eax, 2
    and eax, 1
    jmp .r
.new:
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_VAR
    je .name
    cmp eax, VK_ELEM
    je .name
    cmp eax, VK_CALL
    je .call
    cmp eax, VK_EXPR
    jne .no
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_TOUNS
    je .yes
    cmp eax, OP_NEG
    je .left
    jb .two
    cmp eax, OP_BAND
    jb .no
    cmp eax, OP_BSHL
    jae .left
.two:
    mov ecx, [rbx + V_DATA + 4]
    mov edx, r12d
    call un_guess
    test eax, eax
    jnz .r
.left:
    mov ecx, [rbx + V_DATA]
    mov edx, r12d
    call un_guess
    jmp .r
.yes:
    mov eax, 1
    jmp .r
.call:
    mov ecx, [rbx + V_TOK]
    call fn_find
    cmp eax, -1
    je .no
    FNP rbx, eax
    mov eax, [rbx + FN_FLAG]
    and eax, FF_UNS
    shr eax, 15
    jmp .r
.name:
    mov r13d, [rbx + V_TOK]
    mov ecx, r13d
    call tok_arr
    test eax, eax
    jnz .arr
    cmp r12d, -1
    je .global
    FNP rbx, r12d
    mov esi, [rbx + FN_NPAR]
    mov edi, [rbx + FN_PAR]
.par:
    test esi, esi
    jz .local
    mov eax, edi
    shl rax, 4
    add rax, [g_pars]
    mov ecx, r13d
    mov edx, [rax + PR_TOK]
    call tok_same
    je .par_r
    inc edi
    dec esi
    jmp .par
.par_r:
    mov rax, [un_par]
    movzx eax, byte [rax + rdi]
    jmp .r
.local:
    mov ecx, [rbx + FN_STMT]
    STMT rax, ecx
    mov edx, [rax + S_PIECES]
    inc ecx
    call .scan
    cmp eax, -1
    jne .r
    mov ecx, r13d
    xor edx, edx
    call var_find
    cmp eax, -1
    je .global
    VARP rax, eax
    movzx eax, byte [rax + VR_UNS]
    shr eax, 2
    jmp .r
.global:
    xor ecx, ecx
    mov edx, dword [g_nstmt]
    call .scan
    cmp eax, -1
    jne .r
.no:
    xor eax, eax
    jmp .r
.arr:
    dec eax
    shl rax, 4
    add rax, [gv_ar]
    mov eax, [rax + AR_TOK]
    add eax, 2
    shl rax, 4
    add rax, [gv_otok]
    call un_word
.r:
    ENDF
; deklarasi nama token r13d di statement ecx..edx (badan fungsi lain dilewat) -> eax = 0/1, -1 = ga ada
.scan:
    mov esi, ecx
    mov edi, edx
.s_l:
    mov eax, -1
    cmp esi, edi
    jae .s_r
    STMT rbx, esi
    inc esi
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_DECL
    je .s_name
    cmp eax, SK_ADECL
    je .s_name
    cmp eax, SK_DEF
    jne .s_l
    mov esi, [rbx + S_PIECES]
    jmp .s_l
.s_name:
    mov ecx, r13d
    mov edx, [rbx + S_TOK]
    call tok_same
    jne .s_l
    mov ecx, [rbx + S_TOK]
    call un_decl
.s_r:
    ret

; ---- node pengganti

; node baru, 4 byte pertamanya ecx, tokennya r8d -> eax = nomornya, rdx = alamatnya
un_new:
    mov eax, dword [g_nparts]
    inc qword [g_nparts]
    PART rdx, eax
    mov [rdx], ecx
    mov [rdx + V_TOK], r8d
    mov dword [rdx + V_DATA], 0
    mov dword [rdx + V_DATA + 4], 0
    ret

; node int ecx -> eax = node ecx ^ 0x80000000: urutan tanpa minusnya jadi sama kayak urutan int biasa
FUNC un_flip
    mov ebx, ecx
    PART rsi, ecx
    mov r12d, INT_MIN
    cmp byte [rsi + V_KIND], VK_INT
    jne .num
    xor r12d, [rsi + V_DATA]
.num:
    mov ecx, VK_INT | TY_INT << 16
    mov r8d, [rsi + V_TOK]
    call un_new
    mov [rdx + V_DATA], r12d
    cmp byte [rsi + V_KIND], VK_INT
    je .r
    mov r12d, eax
    movzx ecx, byte [rsi + V_BAD]
    and ecx, VB_FAIL
    shl ecx, 24
    or ecx, VK_EXPR | OP_BXOR << 8 | TY_INT << 16
    mov r8d, [rsi + V_TOK]
    call un_new
    mov [rdx + V_DATA], ebx
    mov [rdx + V_DATA + 4], r12d
.r:
    ENDF

; node uint ecx -> eax = node pecahannya: (x ^ 0x80000000) + 2147483648.0
FUNC un_float
    PART rbx, ecx
    call un_flip
    mov esi, eax
    mov ecx, VK_FLT | TY_FLOAT << 16
    mov r8d, [rbx + V_TOK]
    call un_new
    mov dword [rdx + V_DATA + 4], 0x41E00000
    mov edi, eax
    movzx ecx, byte [rbx + V_BAD]
    and ecx, VB_FAIL
    shl ecx, 24
    or ecx, VK_EXPR | OP_ADD << 8 | TY_FLOAT << 16
    mov r8d, [rbx + V_TOK]
    call un_new
    mov [rdx + V_DATA], esi
    mov [rdx + V_DATA + 4], edi
    ENDF

; node rcx dipake sebagai float: yang uint ditulis ulang di tempatnya
FUNC un_here
    mov rbx, rcx
    cmp byte [rbx + V_TYPE], TY_INT
    jne .r
    test byte [rbx + V_BAD], VB_UNS
    jz .r
    call un_dup
    mov ecx, eax
    call un_float
    PART rcx, eax
    call copy_node
.r:
    ENDF
; salinan node rbx -> eax
un_dup:
    mov ecx, [rbx]
    mov r8d, [rbx + V_TOK]
    call un_new
    mov ecx, [rbx + V_DATA]
    mov [rdx + V_DATA], ecx
    mov ecx, [rbx + V_DATA + 4]
    mov [rdx + V_DATA + 4], ecx
    ret

; [rcx] = nomor operand yang dipake sebagai float -> rax = alamat nodenya, yang uint udah diganti
FUNC un_side
    mov rbx, rcx
    PART rax, [rbx]
    cmp byte [rax + V_TYPE], TY_INT
    jne .r
    test byte [rax + V_BAD], VB_UNS
    jz .r
    mov ecx, [rbx]
    call un_float
    mov [rbx], eax
    PART rax, eax
.r:
    ENDF

; node uint rcx dicetak: jadi str(x)
FUNC un_text
    mov rbx, rcx
    call un_dup
    mov esi, eax
    mov ecx, VK_INT | TY_INT << 16
    mov r8d, [rbx + V_TOK]
    call un_new
    mov dword [rbx], VK_EXPR | OP_UTOS << 8 | TY_STR << 16 | VB_FAIL << 24
    mov [rbx + V_DATA], esi
    mov [rbx + V_DATA + 4], eax
    mov dword [g_extra], 1
    mov dword [g_join], 1
    ENDF

; abis semuanya diperiksa: tandanya dibuang, optimizer ga kenal
un_done:
    cmp dword [g_uint], 0
    je .r
    mov rcx, [g_parts]
    mov edx, dword [g_nparts]
.l:
    test edx, edx
    jz .r
    and byte [rcx + V_BAD], VB_LIT | VB_FAIL
    add rcx, V_SIZE
    dec edx
    jmp .l
.r:
    ret
