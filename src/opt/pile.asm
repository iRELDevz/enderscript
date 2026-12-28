; huruf yang ditempel satu-satu di dalam loop (t = t + s[i]) ditumpuk dulu di array byte, baru disambung
; sekaligus pas loopnya kelar. cuma di versi loop tanpa cek (.two), terus dari awal harus udah pasti:
;   hurufnya satu byte semua, hasilnya muat, sama ga ada yang baca t selama loopnya jalan

%define PILE_MAX 4              ; paling banyak segini teks per loop
%define PILE_VARS 16
%define PILE_LIT 4              ; tempelan konstan paling panjang

BSS
pile_of  resq 1                 ; per variabel teks: array tumpukannya, nomor sesudahnya = isinya berapa. 0 = ga punya
pile_n   resd 1                 ; yang lagi jalan
pile_go  resd 1                 ; 1 = lagi di versi loop yang numpuk
pile_cnd resd 1                 ; node: syaratnya, 0 = selalu boleh
pile_v   resd PILE_MAX          ; variabel teksnya
pile_sn  resd 1
pile_src resd PILE_MAX          ; teks yang diambil hurufnya
CODE

; variabel ecx lagi ditumpuk? eax = arraynya, 0 = nggak. ecx tetep
pile_find:
    xor eax, eax
    cmp dword [pile_go], 0
    je .r
    push rdx
    push rbx
    lea rbx, [pile_v]
    mov edx, [pile_n]
.l:
    dec edx
    js .no
    cmp [rbx + rdx * 4], ecx
    jne .l
    mov rax, [pile_of]
    mov eax, [rax + rcx * 4]
.no:
    pop rbx
    pop rdx
.r:
    ret

; node ecx baca variabel edx? eax = 1 kalo iya
FUNC pile_reads
    mov edi, edx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_AND
    je .two
    cmp eax, VK_OR
    je .two
    cmp eax, VK_CMP
    je .two
    cmp eax, VK_CALL
    je .yes
    cmp eax, VK_EXPR
    jne .no
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_NEG
    je .one
    cmp eax, OP_TOINT
    je .one
    cmp eax, OP_TOFLT
    je .one
    cmp eax, OP_SLEN
    je .one
    cmp eax, OP_TOSTR
    je .one
    cmp eax, OP_UTOS
    je .one
.two:
    mov ecx, [rbx + V_DATA + 4]
    mov edx, edi
    call pile_reads
    test eax, eax
    jnz .r
.one:
    mov ecx, [rbx + V_DATA]
    mov edx, edi
    call pile_reads
    jmp .r
.elem:
    cmp [rbx + V_DATA], edi
    je .yes
    mov ecx, [rbx + V_DATA + 4]
    mov edx, edi
    call pile_reads
    jmp .r
.var:
    cmp [rbx + V_DATA], edi
    jne .no
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; node ecx isinya cuma huruf yang boleh ditumpuk ke teks edx -> eax = banyak hurufnya, 0 = ga boleh.
; teks sumbernya dicatet di pile_src
FUNC pile_text
    mov edi, edx
    PART rbx, ecx
    movzx eax, word [rbx + V_KIND]
    cmp eax, VK_EXPR | OP_JOIN << 8
    je .join
    cmp eax, VK_EXPR | OP_CHAR << 8
    je .char
    cmp al, VK_STR
    jne .no
    mov esi, [rbx + V_DATA + 4]
    lea eax, [rsi - 1]
    cmp eax, PILE_LIT
    jae .no
    mov ecx, [rbx + V_DATA]
    add rcx, [g_pool]
    mov edx, esi
.ascii:
    cmp byte [rcx], 0x80
    jae .no
    inc rcx
    dec edx
    jnz .ascii
    mov eax, esi
    jmp .r
.join:
    mov ecx, [rbx + V_DATA]
    mov edx, edi
    call pile_text
    mov esi, eax
    test eax, eax
    jz .r
    mov ecx, [rbx + V_DATA + 4]
    mov edx, edi
    call pile_text
    test eax, eax
    jz .r
    add eax, esi
    jmp .r
.char:
    PART rcx, [rbx + V_DATA]
    cmp byte [rcx + V_KIND], VK_VAR
    jne .no
    mov esi, [rcx + V_DATA]
    cmp esi, edi
    je .no
    mov rax, [flat_of]
    cmp dword [rax + rsi * 4], 0
    je .no
    mov ecx, [rbx + V_DATA + 4]
    mov edx, edi
    call pile_reads
    test eax, eax
    jnz .no
    lea rdx, [pile_src]
    mov ecx, [pile_sn]
    mov eax, ecx
.old:
    dec ecx
    js .new
    cmp [rdx + rcx * 4], esi
    jne .old
    jmp .one
.new:
    cmp eax, PILE_MAX
    jae .no
    mov [rdx + rax * 4], esi
    inc dword [pile_sn]
.one:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; statement ecx bentuknya t = t + huruf + ... ? eax = banyak hurufnya, 0 = bukan. edx = t
FUNC pile_stmt
    STMT rax, ecx
    mov edi, [rax + S_VAR]
    xor esi, esi
    cmp dword [rax + S_NPARTS], 1
    jne .no
    mov eax, [rax + S_PARTS]
    mov rcx, [g_roots]
    mov eax, [rcx + rax * 4]
.l:
    PART rbx, eax
    cmp word [rbx + V_KIND], VK_EXPR | OP_JOIN << 8
    jne .no
    mov ecx, [rbx + V_DATA + 4]
    mov edx, edi
    call pile_text
    test eax, eax
    jz .no
    add esi, eax
    mov eax, [rbx + V_DATA]
    PART rcx, eax
    cmp byte [rcx + V_KIND], VK_VAR
    jne .l
    cmp [rcx + V_DATA], edi
    jne .no
    mov eax, esi
    jmp .r
.no:
    xor eax, eax
.r:
    mov edx, edi
    ENDF

; statement ecx..edx paling banyak nempelin berapa huruf ke teks r8d? -> eax
FUNC pile_most
    mov esi, ecx
    mov edi, edx
    mov r13d, r8d
    xor ebx, ebx
.l:
    cmp esi, edi
    jae .r
    STMT r12, esi
    mov ecx, esi
    inc esi
    movzx eax, word [r12 + S_KIND]
    cmp eax, SK_IF
    je .if
    cmp eax, SK_ASSIGN
    jne .l
    cmp [r12 + S_VAR], r13d
    jne .l
    call pile_stmt
    add ebx, eax
    jmp .l
    ; yang jalan cuma salah satu cabangnya
.if:
    call lv_else
    mov r14d, eax
    mov r15d, edx
    mov ecx, esi
    mov edx, [r12 + S_PIECES]
    mov r8d, r13d
    call pile_most
    mov esi, r14d
    test r15d, r15d
    jz .add
    mov r15d, eax
    mov ecx, [r12 + S_PIECES]
    inc ecx
    mov edx, r14d
    mov r8d, r13d
    call pile_most
    cmp eax, r15d
    jge .add
    mov eax, r15d
.add:
    add ebx, eax
    jmp .l
.r:
    mov eax, ebx
    ENDF

; dari flat_vars: teks yang ditempelin huruf dikasih array sama counter
FUNC pile_vars
    mov ecx, [g_nv0]
    lea ecx, [ecx * 4 + 16]
    call mem_alloc
    mov [pile_of], rax
    mov ecx, [g_nv0]
.zero:
    mov dword [rax + rcx * 4], 0
    dec ecx
    jns .zero
    xor esi, esi
    xor r12d, r12d
.l:
    cmp esi, dword [g_nstmt]
    jae .r
    mov ecx, esi
    STMT rbx, ecx
    inc esi
    cmp word [rbx + S_KIND], SK_ASSIGN
    jne .l
    mov edi, [rbx + S_VAR]
    VARP rax, edi
    cmp word [rax + VR_TYPE], TY_STR
    jne .l
    mov rdx, [pile_of]
    cmp dword [rdx + rdi * 4], 0
    jne .l
    mov dword [pile_sn], 0
    call pile_stmt
    test eax, eax
    jz .l
    cmp r12d, PILE_VARS
    jae .r
    inc r12d
    mov r13d, TX_FLAT + 65
    call .new
    mov rcx, [pile_of]
    mov [rcx + rdi * 4], eax
    xor r13d, r13d
    call .new
    jmp .l
.r:
    ENDF
.new:
    mov eax, dword [g_nvars]
    inc dword [g_nvars]
    VARP rdx, eax
    ZERO8 rdx
    ZERO8 rdx + 8
    ZERO8 rdx + 16
    ZERO8 rdx + 24
    mov word [rdx + VR_TYPE], TY_INT
    mov [rdx + VR_ALEN], r13d
    ret

; badan loop ecx..edx, r8d = banyak putaran (node): ada yang bisa ditumpuk? syaratnya dibikin di sini.
; eax = 1 kalo ada
FUNC pile_plan, 24
    mov [L(0)], ecx
    mov [L(4)], edx
    mov [L(8)], r8d
    xor eax, eax
    mov [pile_n], eax
    mov [pile_sn], eax
    mov [pile_go], eax
    mov [pile_cnd], eax
    cmp dword [g_extra], eax
    je .no
    mov esi, ecx
    ; siapa aja
.s:
    cmp esi, [L(4)]
    jae .s_ok
    mov ecx, esi
    call calls_in
    test eax, eax
    jnz .no
    STMT rbx, esi
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_IF
    je .s_n
    cmp eax, SK_ELSE
    je .s_n
    cmp eax, SK_CONTINUE
    je .s_n
    cmp eax, SK_ASET
    je .s_n
    cmp eax, SK_DECL
    je .s_n
    cmp eax, SK_ASSIGN
    je .s_set
    cmp eax, SK_BREAK
    jne .no
    ; return keluarnya lebih jauh, jadi ga lewat penyambungannya
    cmp word [rbx + S_MODE], 0
    jne .no
.s_n:
    inc esi
    jmp .s
.s_set:
    mov edi, [rbx + S_VAR]
    VARP rax, edi
    cmp word [rax + VR_TYPE], TY_STR
    jne .s_n
    mov rax, [pile_of]
    cmp dword [rax + rdi * 4], 0
    je .s_n
    mov ecx, esi
    call pile_stmt
    test eax, eax
    jz .no
    lea rdx, [pile_v]
    mov ecx, [pile_n]
    mov eax, ecx
.s_old:
    dec ecx
    js .s_new
    cmp [rdx + rcx * 4], edi
    jne .s_old
    jmp .s_n
.s_new:
    cmp eax, PILE_MAX
    jae .no
    mov [rdx + rax * 4], edi
    inc dword [pile_n]
    jmp .s_n
.s_ok:
    cmp dword [pile_n], 0
    je .no
    ; teksnya ga dibaca, teks sumbernya ga diisi
    mov esi, [L(0)]
.u:
    cmp esi, [L(4)]
    jae .u_ok
    STMT rbx, esi
    inc esi
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_ELSE
    je .u
    cmp eax, SK_IF
    je .u_read
    cmp eax, SK_CONTINUE
    je .u
    cmp eax, SK_BREAK
    je .u
    mov edi, [rbx + S_VAR]
    lea rdx, [pile_src]
    mov ecx, [pile_sn]
.u_src:
    dec ecx
    js .u_dst
    cmp [rdx + rcx * 4], edi
    je .no
    jmp .u_src
.u_dst:
    lea rdx, [pile_v]
    mov ecx, [pile_n]
.u_dl:
    dec ecx
    js .u_read
    cmp [rdx + rcx * 4], edi
    jne .u_dl
    ; yang nempel udah diperiksa pile_stmt. tapi huruf buat yang satu bisa aja nomornya dari yang lain
    cmp eax, SK_ASSIGN
    jne .no
    cmp dword [pile_n], 1
    je .u
    jmp .no
.u_read:
    mov edi, [rbx + S_NPARTS]
.u_root:
    dec edi
    js .u
    mov r12d, [pile_n]
.u_each:
    dec r12d
    js .u_root
    mov ecx, [rbx + S_PARTS]
    add ecx, edi
    mov rax, [g_roots]
    mov ecx, [rax + rcx * 4]
    lea rdx, [pile_v]
    mov edx, [rdx + r12 * 4]
    call pile_reads
    test eax, eax
    jz .u_each
    jmp .no
.u_ok:
    ; hasilnya muat
    mov ecx, TX_FLAT + 1
    call mk_const
    mov r13d, eax
    MK O_CMP, [L(8)], r13d, 0, C_ULT
    call .and
    xor esi, esi
.fit:
    cmp esi, [pile_n]
    jae .src
    mov ecx, O_STREQ
    call nd_new
    mov edi, edx
    lea rcx, [pile_v]
    mov ecx, [rcx + rsi * 4]
    mov [rax + N_C], ecx
    mov word [rax + N_AUX], SQ_BLEN
    mov dword [rax + N_LO], 0
    mov dword [rax + N_HI], TX_MAX
    mov r8d, ecx
    mov ecx, [L(0)]
    mov edx, [L(4)]
    call pile_most
    mov ecx, eax
    call mk_const
    MK O_MUL, [L(8)], eax, 0
    MK O_ADD, eax, edi, 0
    MK O_CMP, eax, r13d, 0, C_ULT
    call .and
    inc esi
    jmp .fit
    ; hurufnya satu byte semua
.src:
    mov esi, [pile_sn]
.sl:
    dec esi
    js .ok
    lea rcx, [pile_src]
    mov edi, [rcx + rsi * 4]
    mov ecx, edi
    call tx_home
    mov ecx, eax
    mov edx, SQ_FLAT
    xor r8d, r8d
    mov r9d, edi
    call tx_read
    mov edi, eax
    xor ecx, ecx
    call mk_const
    MK O_CMP, edi, eax, 0, C_GT
    call .and
    jmp .sl
.ok:
    mov eax, [pile_cnd]
    test eax, eax
    jz .yes
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .yes
    mov dword [pile_cnd], 0
    cmp dword [rcx + N_LO], 0
    je .no
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
    mov [pile_n], eax
.r:
    ENDF
.and:
    mov ecx, [pile_cnd]
    test ecx, ecx
    jz .and_set
    MK O_AND, ecx, eax, 0
.and_set:
    mov [pile_cnd], eax
    ret

; mulai numpuk: semuanya masih kosong
FUNC pile_open
    mov esi, [pile_n]
    test esi, esi
    jz .r
    mov dword [pile_go], 1
.l:
    dec esi
    js .r
    xor ecx, ecx
    call mk_const
    mov edx, eax
    lea rcx, [pile_v]
    mov ecx, [rcx + rsi * 4]
    mov rax, [pile_of]
    mov ecx, [rax + rcx * 4]
    inc ecx
    call var_write
    jmp .l
.r:
    ENDF

; loopnya kelar: tumpukannya disambung ke teksnya
FUNC pile_close
    xor edi, edi
    cmp dword [pile_go], 0
    je .r
    mov dword [pile_go], 0
    cmp dword [dead], 0
    jne .r
.l:
    cmp edi, [pile_n]
    jae .r
    lea rcx, [pile_v]
    mov esi, [rcx + rdi * 4]
    inc edi
    mov rax, [pile_of]
    mov ebx, [rax + rsi * 4]
    lea ecx, [rbx + 1]
    call var_read
    mov r12d, eax
    mov ecx, O_STRADD
    call nd_new
    mov [rax + N_B], r12d
    mov [rax + N_C], esi
    mov [rax + N_D], ebx
    mov word [rax + N_AUX], SA_PILE
    mov ecx, [bl_line]
    mov [rax + N_HI], ecx
    jmp .l
.r:
    mov dword [pile_n], 0
    ENDF

; dari b_ifstmt, sebelum cabangnya: nomor berikutnya dihitung duluan biar dua cabangnya pakai node yang sama
FUNC pile_next
    cmp dword [pile_go], 0
    je .r
    mov esi, [pile_n]
.l:
    dec esi
    js .r
    lea rcx, [pile_v]
    mov ecx, [rcx + rsi * 4]
    mov rax, [pile_of]
    mov ecx, [rax + rcx * 4]
    inc ecx
    call .inc
    jmp .l
.r:
    ENDF
; isi variabel ecx + 1 -> eax
.inc:
    call var_read
    push rax
    push rax
    mov ecx, 1
    call mk_const
    pop rcx
    pop rcx
    MK O_ADD, ecx, eax, 0
    ret

; huruf-huruf di node ecx ditumpuk ke array edx
FUNC pile_put
    mov edi, edx
    PART rbx, ecx
    movzx eax, word [rbx + V_KIND]
    cmp eax, VK_EXPR | OP_JOIN << 8
    je .join
    cmp eax, VK_EXPR | OP_CHAR << 8
    je .char
    cmp al, VK_STR
    jne .r
    xor esi, esi
.lit:
    mov ecx, [rbx + V_DATA]
    add rcx, [g_pool]
    movzx ecx, byte [rcx + rsi]
    call mk_const
    call .one
    inc esi
    cmp esi, [rbx + V_DATA + 4]
    jb .lit
    jmp .r
.join:
    mov ecx, [rbx + V_DATA]
    mov edx, edi
    call pile_put
    mov ecx, [rbx + V_DATA + 4]
    mov edx, edi
    call pile_put
    jmp .r
.char:
    call b_char
    mov ecx, eax
    xor edx, edx
    mov r8d, 127
    call mk_pi_range
    call .one
.r:
    ENDF
.one:
    mov r12d, eax
    lea ecx, [rdi + 1]
    call pile_next.inc
    mov r13d, eax
    lea ecx, [rdi + 1]
    mov edx, eax
    call var_write
    mov ecx, r13d
    mov edx, 1
    mov r8d, TX_FLAT
    call mk_pi_range
    mov ecx, eax
    mov edx, r12d
    mov r8d, edi
    jmp mk_store
