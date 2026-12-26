; loop luar yang tiap putarannya cuma nambahin angka ke elemen-elemen yang itu-itu lagi:
;   while r < n:                          while r < n:
;     i = 1                                 f += r
;     while i <= m:            ->           c += 1
;       a[i] += r                           r += 1
;       i += 1                            if c isnot 0:
;     r += 1                                i = 1, while i <= m: a[i] += f ..
; arraynya jadi cuma dilewatin sekali. angkanya boleh campuran, asal tiap sukunya bisa dipisah jadi
; (dari loop luar) * (dari loop dalam)

%define LF_SUMS   4             ; paling banyak segini jumlah per loop
%define LF_VARS   (LF_SUMS + 1) ; sama penghitung putarannya
%define LF_MOST   32            ; loop yang diubah per program
%define LF_EXTRA  (LF_SUMS * 2 + 3)
%define LF_NODES  64
%define LF_LONG   400           ; statement loop dalamnya

; tanda variabel
%define LV_OUT    1             ; diubah loop luar
%define LV_IN     2             ; diubah loop dalam (sekalian nilai awalnya)
%define LV_ARR    4             ; array yang ditambahin
; golongan nilai
%define LC_OUT    1             ; ikut loop luar
%define LC_IN     2             ; ikut loop dalam
%define LC_BAD    4
%define LC_RISK   8             ; bisa error

BSS
lf_var  resq 1                  ; per variabel: nomor loopnya * 256 + tanda, isinya pasti baru sampai statement
lf_id   resd 1
lf_o    resd 1                  ; loop luarnya: statement, badannya, ujungnya
lf_b    resd 1
lf_e    resd 1
lf_l    resd 1                  ; loop dalemnya
lf_le   resd 1
lf_at   resd 1                  ; statement yang lagi diliat
lf_nf   resd 1
lf_nf_all resd 1
lf_nn   resd 1
lf_put  resd 1                  ; 1 = beneran diubah
lf_arr  resd 1                  ; array sama index yang lagi diisi
lf_ix   resd 1
lf_v0   resd 1                  ; variabel jumlahnya, yang terakhir penghitung
lf_k    resd 1                  ; nambah berapa statement
lf_used resd 1
lf_buf  resq 1
lf_n    resd 1
lf_tok  resd 1
lf_f    resd LF_SUMS
CODE

; fungsi yang def-nya statement ecx punya loop di dalam loop yang ngisi array? eax = 1 kalo iya
lf_want:
    STMT rdx, ecx
    mov r10d, [rdx + S_PIECES]
    xor r8d, r8d
    xor r9d, r9d
.l:
    inc ecx
    xor eax, eax
    cmp ecx, r10d
    jae .r
    STMT rdx, ecx
    movzx eax, word [rdx + S_KIND]
    cmp eax, SK_FOR
    je .loop
    cmp eax, SK_LOOPS
    je .loop
    cmp eax, SK_ASET
    jne .l
    cmp ecx, r9d
    jae .l
    mov eax, 1
.r:
    ret
.loop:
    mov eax, [rdx + S_PIECES]
    cmp ecx, r8d
    jb .in
    mov r8d, eax
    jmp .l
.in:
    cmp eax, r9d
    jbe .l
    mov r9d, eax
    jmp .l

; dipanggil abis semuanya diperiksa
FUNC lp_fold
    xor ebx, ebx
    mov [lf_used], ebx
    mov [lf_id], ebx
.l:
    cmp ebx, dword [g_nstmt]
    jae .r
    mov esi, ebx
    STMT rdi, ebx
    inc ebx
    movzx eax, word [rdi + S_KIND]
    cmp eax, SK_FOR
    je .loop
    cmp eax, SK_LOOPS
    je .loop
    cmp eax, SK_DEF
    jne .l
    ; fungsi yang ga dikasih variabel cadangan ga usah diliat
    FNP rcx, [rdi + S_VAR]
    cmp dword [rcx + FN_SPARE], 0
    jne .l
    mov ebx, [rdi + S_PIECES]
    jmp .l
.loop:
    mov ecx, esi
    call lf_look
    test eax, eax
    jz .l
    call lf_make
    jmp .l
.r:
    ENDF

; tanda variabel ecx -> eax, rdx = tempatnya
lf_flag:
    mov rdx, [lf_var]
    lea rdx, [rdx + rcx * 8]
    mov eax, [rdx]
    mov r8d, eax
    shr r8d, 8
    cmp r8d, [lf_id]
    jne .none
    and eax, 0xFF
    ret
.none:
    xor eax, eax
    ret
; variabel ecx ditandain r9d
lf_mark:
    call lf_flag
    test eax, eax
    jnz .set
    mov dword [rdx + 4], 0
.set:
    or eax, r9d
    mov r8d, [lf_id]
    shl r8d, 8
    or eax, r8d
    mov [rdx], eax
    ret

; variabel ecx angka / bool biasa? z kalo iya. ecx tetep
lf_plain:
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    jne .r
    movzx eax, word [rax + VR_TYPE]
    cmp eax, TY_BOOL
    je .r
    cmp eax, TY_INT
.r:
    ret

; statement rdx ada isinya? z kalo iya
lf_block:
    movzx eax, word [rdx + S_KIND]
    cmp eax, SK_IF
    je .r
    cmp eax, SK_FOR
    je .r
    cmp eax, SK_LOOPS
    je .r
    cmp eax, SK_ELSE
.r:
    ret

; akar ke-ecx statement rbx -> ecx = node-nya
lf_root:
    add ecx, [rbx + S_PARTS]
    mov rax, [g_roots]
    mov ecx, [rax + rcx * 4]
    ret

; loop ecx bisa digabung? eax = 1 kalo iya. semuanya dicatet di lf_*
FUNC lf_look
    mov [lf_o], ecx
    STMT rsi, ecx
    lea ebx, [ecx + 1]
    mov edi, [rsi + S_PIECES]
    mov [lf_e], edi
    movzx eax, word [rsi + S_KIND]
    cmp eax, SK_FOR
    je .body
    cmp dword [rsi + S_KIND], SK_WHILE
    je .while
    cmp dword [rsi + S_KIND], SK_LOOPS
    jne .no
    cmp dword [rsi + S_MODETOK], 0
    jne .no
    jmp .body
.while:
    STMT rax, ebx
    cmp dword [rax + S_KIND], SK_IF | 1 << 16
    jne .no
    cmp [rax + S_PIECES], edi
    jne .no
    inc ebx
.body:
    mov [lf_b], ebx
    ; isinya cuma satu loop sama isi variabel biasa
    mov dword [lf_l], 0
    mov ecx, ebx
.top:
    cmp ecx, edi
    jae .topped
    STMT rdx, ecx
    movzx eax, word [rdx + S_KIND]
    cmp eax, SK_ASSIGN
    je .top_n
    cmp eax, SK_DECL
    je .top_n
    cmp eax, SK_FOR
    je .top_l
    cmp eax, SK_LOOPS
    jne .no
.top_l:
    cmp dword [lf_l], 0
    jne .no
    mov [lf_l], ecx
    mov ecx, [rdx + S_PIECES]
    mov [lf_le], ecx
    jmp .top
.top_n:
    inc ecx
    jmp .top
.topped:
    mov eax, [lf_l]
    test eax, eax
    jz .no
    mov ecx, [lf_le]
    sub ecx, eax
    cmp ecx, LF_LONG
    ja .no
    cmp dword [lf_used], LF_MOST
    jae .no
    ; tabelnya
    cmp dword [lf_id], 0
    jne .have
    mov ecx, dword [g_nvars]
    lea ecx, [ecx * 8 + LF_MOST * LF_VARS * 8 + 16]
    call mem_alloc
    mov [lf_var], rax
    mov ecx, dword [g_nvars]
    add ecx, LF_MOST * LF_VARS
.zero:
    mov dword [rax + rcx * 8], 0
    dec ecx
    jns .zero
.have:
    inc dword [lf_id]
    cmp word [rsi + S_KIND], SK_FOR
    jne .marks
    mov ecx, [rsi + S_VAR]
    mov r9d, LV_OUT
    call lf_mark
.marks:
    ; yang diubah loop dalemnya
    mov esi, [lf_l]
    xor r13d, r13d
.m:
    cmp esi, [lf_le]
    jae .marked
    STMT rbx, esi
    inc esi
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_IF
    je .m
    cmp eax, SK_ELSE
    je .m
    cmp eax, SK_FOR
    je .m_set
    cmp eax, SK_ASSIGN
    je .m_set
    cmp eax, SK_DECL
    je .m_set
    cmp eax, SK_LOOPS
    je .m_loops
    cmp eax, SK_ASET
    je .m_arr
    cmp eax, SK_BREAK
    je .m_jump
    cmp eax, SK_CONTINUE
    jne .no
.m_jump:
    cmp word [rbx + S_MODE], 0
    jne .no
    mov eax, [rbx + S_VAR]
    cmp eax, [lf_l]
    jb .no
    jmp .m
.m_loops:
    cmp dword [rbx + S_MODETOK], 0
    jne .no
    jmp .m
.m_set:
    mov ecx, [rbx + S_VAR]
    call lf_plain
    jne .no
    call lf_flag
    test eax, LV_OUT
    jnz .no
    mov r9d, LV_IN
    call lf_mark
    jmp .m
.m_arr:
    mov ecx, [rbx + S_VAR]
    VARP rax, ecx
    cmp word [rax + VR_TYPE], TY_INT
    jne .no
    mov r9d, LV_ARR
    call lf_mark
    inc r13d
    jmp .m
.marked:
    test r13d, r13d
    jz .no
    ; sisanya punya loop luar, kecuali nilai awal buat yang di dalem
    mov esi, [lf_b]
.t:
    cmp esi, [lf_l]
    jne .t_in
    mov esi, [lf_le]
.t_in:
    cmp esi, [lf_e]
    jae .t_done
    STMT rbx, esi
    mov ecx, [rbx + S_VAR]
    call lf_plain
    jne .no
    call lf_flag
    test eax, LV_IN
    jnz .t_first
    mov r9d, LV_OUT
    call lf_mark
    jmp .t_n
.t_first:
    cmp esi, [lf_l]
    ja .no
.t_n:
    inc esi
    jmp .t
.t_done:
    mov dword [lf_put], 0
    mov dword [lf_nf], 0
    mov dword [lf_nn], 0
    ; kondisi while luarnya: ga liat apa-apa dari loop dalem, terus pasti kelar
    STMT rbx, [lf_o]
    cmp dword [rbx + S_KIND], SK_WHILE
    jne .check
    add rbx, S_SIZE
    mov dword [lf_at], -1
    xor ecx, ecx
    call lf_root
    mov esi, ecx
    call lf_class
    test eax, ~LC_OUT
    jnz .no
    mov ecx, esi
    call lf_ends
    test eax, eax
    jz .no
.check:
    ; satu-satu, urut
    mov esi, [lf_b]
.c:
    cmp esi, [lf_e]
    jae .yes
    STMT rbx, esi
    movzx edi, word [rbx + S_KIND]
    cmp esi, [lf_l]
    jb .c_top
    cmp esi, [lf_le]
    jae .c_top
    mov [lf_at], esi
    cmp edi, SK_ELSE
    je .c_n
    cmp edi, SK_BREAK
    je .c_n
    cmp edi, SK_CONTINUE
    je .c_n
    cmp edi, SK_DECL
    je .c_set
    cmp edi, SK_ASSIGN
    je .c_set
    ; kondisi, banyak putaran, index
    xor ecx, ecx
    call lf_root
    call lf_class
    test eax, LC_OUT | LC_BAD
    jnz .no
    cmp edi, SK_ASET
    je .c_arr
    cmp edi, SK_FOR
    jne .c_n
    mov eax, [rbx + S_PIECES]
    jmp .c_def
.c_arr:
    call lf_elem
    cmp eax, -1
    je .no
    jmp .c_n
.c_top:
    ; di luar loop dalem
    mov ecx, [rbx + S_VAR]
    call lf_flag
    mov [lf_at], esi
    test eax, LV_IN
    jnz .c_set
    mov dword [lf_at], -1
    cmp dword [rbx + S_NPARTS], 0
    je .c_n
    xor ecx, ecx
    call lf_root
    call lf_class
    test eax, ~LC_OUT
    jnz .no
    jmp .c_n
.c_set:
    cmp dword [rbx + S_NPARTS], 0
    je .c_val
    xor ecx, ecx
    call lf_root
    call lf_class
    test eax, LC_OUT | LC_BAD
    jnz .no
.c_val:
    ; dari sini sampai ujung bloknya isinya pasti dari putaran ini
    mov eax, [lf_e]
    mov ecx, [lf_l]
.c_b:
    cmp ecx, esi
    jae .c_def
    STMT rdx, ecx
    inc ecx
    mov r8d, eax
    call lf_block
    mov eax, r8d
    jne .c_b
    mov r8d, [rdx + S_PIECES]
    cmp r8d, esi
    jbe .c_b
    cmp r8d, eax
    jae .c_b
    mov eax, r8d
    jmp .c_b
.c_def:
    mov edi, eax
    mov ecx, [rbx + S_VAR]
    call lf_flag
    cmp edi, [rdx + 4]
    jbe .c_n
    mov [rdx + 4], edi
.c_n:
    inc esi
    jmp .c
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; golongan node ecx -> eax
FUNC lf_class
    PART rbx, ecx
    mov eax, LC_BAD
    test byte [rbx + V_BAD], VB_FAIL
    jnz .r
    movzx ecx, byte [rbx + V_KIND]
    cmp ecx, VK_VAR
    je .var
    cmp ecx, VK_EXPR
    je .op
    cmp ecx, VK_ELEM
    je .elem
    cmp ecx, VK_CMP
    je .two
    cmp ecx, VK_AND
    je .two
    cmp ecx, VK_OR
    je .two
    cmp ecx, VK_INT
    je .zero
    cmp ecx, VK_BOOL
    jne .r
.zero:
    xor eax, eax
    jmp .r
.var:
    mov ecx, [rbx + V_DATA]
    call lf_plain
    mov eax, LC_BAD
    jne .r
    call lf_flag
    test eax, LV_IN
    jz .r                           ; LV_OUT sama kayak LC_OUT
    ; isinya harus dari putaran ini, bukan sisa putaran sebelumnya
    mov ecx, [rdx + 4]
    cmp ecx, [lf_at]
    mov eax, LC_BAD
    jbe .r
    mov eax, LC_IN
    jmp .r
.elem:
    mov ecx, [rbx + V_DATA]
    VARP rax, ecx
    cmp word [rax + VR_TYPE], TY_STR
    mov eax, LC_BAD
    je .r
    call lf_flag
    test eax, eax
    mov eax, LC_BAD
    jnz .r
    mov ecx, [rbx + V_DATA + 4]
    call lf_class
    or eax, LC_IN | LC_RISK
    jmp .r
.op:
    movzx ecx, byte [rbx + V_NEG]
    cmp ecx, OP_NEG
    jne .div
    mov ecx, [rbx + V_DATA]
    call lf_class
    jmp .r
.div:
    cmp ecx, OP_DIV
    jb .two
    cmp ecx, OP_BAND
    jae .two
    mov esi, LC_RISK
    cmp ecx, OP_BYTE
    je .both
    PART rdx, [rbx + V_DATA + 4]
    mov esi, LC_RISK
    cmp byte [rdx + V_KIND], VK_INT
    jne .both
    cmp dword [rdx + V_DATA], 0
    je .both
.two:
    xor esi, esi
.both:
    mov ecx, [rbx + V_DATA]
    call lf_class
    or esi, eax
    mov ecx, [rbx + V_DATA + 4]
    call lf_class
    or eax, esi
.r:
    ENDF

; node ecx sama node edx isinya sama persis? z kalo iya
FUNC lf_same
    cmp ecx, edx
    je .r
    PART rbx, ecx
    PART rsi, edx
    movzx eax, word [rbx + V_KIND]  ; sekalian operasinya
    cmp ax, [rsi + V_KIND]
    jne .r
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_EXPR
    je .op
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_VAR
    je .leaf
    cmp eax, VK_INT
    jne .r
.leaf:
    mov eax, [rbx + V_DATA]
    cmp eax, [rsi + V_DATA]
    jmp .r
.elem:
    mov eax, [rbx + V_DATA]
    cmp eax, [rsi + V_DATA]
    jne .r
    jmp .right
.op:
    mov ecx, [rbx + V_DATA]
    mov edx, [rsi + V_DATA]
    call lf_same
    jne .r
    cmp byte [rbx + V_NEG], OP_NEG
    je .r
    cmp byte [rbx + V_NEG], OP_RAND
    je .differ
.right:
    mov ecx, [rbx + V_DATA + 4]
    mov edx, [rsi + V_DATA + 4]
    call lf_same
.r:
    ENDF
.differ:
    mov eax, 1
    test eax, eax
    ENDF

; statement rbx: a[index] = a[index] + angka? angkanya dijumlahin. eax = -1 kalo ga bisa
lf_elem:
    push rsi
    mov eax, [rbx + S_VAR]
    mov [lf_arr], eax
    xor ecx, ecx
    call lf_root
    mov [lf_ix], ecx
    mov ecx, 1
    call lf_root
    call lf_keep
    pop rsi
    ret

; node ecx yang di dalemnya ada elemen itu sendiri
FUNC lf_keep
    mov esi, ecx
    PART rbx, ecx
    cmp byte [rbx + V_KIND], VK_ELEM
    je .elem
    cmp byte [rbx + V_KIND], VK_EXPR
    jne .no
    movzx edi, byte [rbx + V_NEG]
    cmp edi, OP_SUB
    ja .no
    mov ecx, [rbx + V_DATA]
    call lf_self
    test eax, eax
    jz .right
    mov ecx, [rbx + V_DATA]
    call lf_keep
    cmp eax, -1
    je .r
    mov ecx, [rbx + V_DATA + 4]
    call lf_sum
    cmp eax, -1
    je .r
    cmp dword [lf_put], 0
    je .ok
    mov [rbx + V_DATA + 4], eax
    jmp .ok
.right:
    cmp edi, OP_ADD
    jne .no
    mov ecx, [rbx + V_DATA]
    call lf_sum
    cmp eax, -1
    je .r
    cmp dword [lf_put], 0
    je .right_go
    mov [rbx + V_DATA], eax
.right_go:
    mov ecx, [rbx + V_DATA + 4]
    call lf_keep
    cmp eax, -1
    je .r
.ok:
    mov eax, esi
    jmp .r
.elem:
    mov eax, [rbx + V_DATA]
    cmp eax, [lf_arr]
    jne .no
    mov ecx, [rbx + V_DATA + 4]
    mov edx, [lf_ix]
    call lf_same
    je .ok
.no:
    mov eax, -1
.r:
    ENDF

; di jalur tambah / kurang node ecx ada elemen array itu? eax = 1 kalo iya
lf_self:
    PART rdx, ecx
    movzx eax, byte [rdx + V_KIND]
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_EXPR
    jne .no
    cmp byte [rdx + V_NEG], OP_SUB
    ja .no
    push qword [rdx + V_DATA + 4]
    mov ecx, [rdx + V_DATA]
    call lf_self
    pop rcx
    test eax, eax
    jnz .r
    mov ecx, ecx
    jmp lf_self
.elem:
    mov eax, [rdx + V_DATA]
    cmp eax, [lf_arr]
    jne .no
    mov eax, 1
.r:
    ret
.no:
    xor eax, eax
    ret

; node ecx dijumlahin sepanjang loop luar -> eax = node-nya, -1 = ga bisa
FUNC lf_sum
    mov esi, ecx
    PART rbx, ecx
    inc dword [lf_nn]
    cmp dword [lf_nn], LF_NODES
    ja .no
    call lf_class
    test eax, LC_BAD
    jnz .no
    test eax, LC_OUT
    jz .times
    test eax, LC_IN
    jnz .mixed
    ; cuma ikut loop luar: dijumlahin di sana
    test eax, LC_RISK
    jnz .no
    mov edi, [lf_nf]
    cmp edi, LF_SUMS
    jae .no
    inc dword [lf_nf]
    lea rax, [lf_f]
    mov [rax + rdi * 4], esi
    cmp dword [lf_put], 0
    je .same
    mov ecx, [lf_v0]
    add ecx, edi
    call lf_nvar
    jmp .r
.times:
    ; sama terus: dikali banyaknya putaran
    cmp dword [lf_put], 0
    je .same
    mov ecx, [lf_v0]
    add ecx, [lf_nf_all]
    call lf_nvar
    mov r8d, eax
    mov edx, esi
    mov ecx, OP_MUL
    call lf_nop
    jmp .r
.mixed:
    cmp byte [rbx + V_KIND], VK_EXPR
    jne .no
    movzx edi, byte [rbx + V_NEG]
    cmp edi, OP_NEG
    je .left
    cmp edi, OP_MUL
    ja .no
    je .mul
    call .do_left
    cmp eax, -1
    je .r
    jmp .right
.left:
    call .do_left
    cmp eax, -1
    je .r
    jmp .same
.right:
    mov ecx, [rbx + V_DATA + 4]
    call lf_sum
    cmp eax, -1
    je .r
    cmp dword [lf_put], 0
    je .same
    mov [rbx + V_DATA + 4], eax
    jmp .same
.mul:
    ; (luar) * (dalam)
    mov ecx, [rbx + V_DATA]
    call lf_class
    mov edi, eax
    mov ecx, [rbx + V_DATA + 4]
    call lf_class
    mov r12d, eax
    mov ecx, edi
    or ecx, eax
    test edi, LC_IN
    jnz .mul_r
    test r12d, LC_OUT
    jnz .no
    jmp .left
.mul_r:
    test edi, LC_OUT
    jnz .no
    test r12d, LC_IN
    jz .right
.no:
    mov eax, -1
    jmp .r
.same:
    mov eax, esi
.r:
    ENDF
.do_left:
    mov ecx, [rbx + V_DATA]
    call lf_sum
    cmp eax, -1
    je .dl_r
    cmp dword [lf_put], 0
    je .dl_r
    mov [rbx + V_DATA], eax
.dl_r:
    ret

; node baru -> eax, rdx = alamatnya
lf_node:
    mov eax, dword [g_nparts]
    inc dword [g_nparts]
    PART rdx, eax
    ZERO8 rdx
    ZERO8 rdx + 8
    mov r9d, [lf_tok]
    mov [rdx + V_TOK], r9d
    mov byte [rdx + V_TYPE], TY_INT
    ret
; node isi variabel ecx
lf_nvar:
    call lf_node
    mov byte [rdx + V_KIND], VK_VAR
    mov [rdx + V_DATA], ecx
    ret
; node angka ecx
lf_nint:
    call lf_node
    mov byte [rdx + V_KIND], VK_INT
    mov [rdx + V_DATA], ecx
    ret
; node hitungan: edx (operasi ecx) r8d
lf_nop:
    mov r10d, edx
    call lf_node
    mov byte [rdx + V_KIND], VK_EXPR
    mov [rdx + V_NEG], cl
    mov [rdx + V_DATA], r10d
    mov [rdx + V_DATA + 4], r8d
    ret

; kondisi while luar (node ecx) pasti suatu saat salah? eax = 1 kalo iya
FUNC lf_ends
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_AND
    jne .one
    mov ecx, [rbx + V_DATA]
    call lf_ends
    test eax, eax
    jnz .r
    mov ecx, [rbx + V_DATA + 4]
    call lf_ends
    jmp .r
.one:
    cmp eax, VK_CMP
    jne .no
    movzx edi, byte [rbx + V_NEG]
    cmp edi, CMP_LT
    jb .no
    mov esi, [rbx + V_DATA + 4]     ; batasnya
    mov ecx, [rbx + V_DATA]
    call .moves
    jnz .go
    mov esi, [rbx + V_DATA]
    mov ecx, [rbx + V_DATA + 4]
    call .moves
    jz .no
    ; kebalik: n > i sama aja i < n
    sub edi, CMP_LT
    xor edi, 1
    add edi, CMP_LT
.go:
    ; edi = pembanding, r12d = variabelnya
    mov ecx, esi
    call lf_class
    test eax, eax
    jnz .no
    call .step
    test r13d, r13d
    jz .no
    PART rsi, esi
    cmp edi, CMP_GT
    je .down
    cmp edi, CMP_GE
    je .down
    test r13d, r13d
    js .no
    cmp edi, CMP_LT
    jne .up_n
    cmp r13d, 1
    je .yes
.up_n:
    cmp byte [rsi + V_KIND], VK_INT
    jne .no
    mov eax, INT_MAX
    sub eax, r13d
    cmp [rsi + V_DATA], eax
    jle .yes
    jmp .no
.down:
    test r13d, r13d
    jns .no
    cmp edi, CMP_GT
    jne .down_n
    cmp r13d, -1
    je .yes
.down_n:
    cmp byte [rsi + V_KIND], VK_INT
    jne .no
    mov eax, INT_MIN
    sub eax, r13d
    cmp [rsi + V_DATA], eax
    jge .yes
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF
; node ecx variabel yang diubah loop luar? nz kalo iya, r12d = variabelnya
.moves:
    PART rax, ecx
    cmp byte [rax + V_KIND], VK_VAR
    jne .mv_no
    mov r12d, [rax + V_DATA]
    mov ecx, r12d
    call lf_flag
    test eax, LV_OUT
    ret
.mv_no:
    xor eax, eax
    test eax, eax
    ret
; tiap putaran r12d ditambah berapa -> r13d, 0 = ga ketauan
.step:
    xor r13d, r13d
    mov ecx, [lf_b]
.s_l:
    cmp ecx, [lf_l]
    jne .s_in
    mov ecx, [lf_le]
.s_in:
    cmp ecx, [lf_e]
    jae .s_r
    STMT rdx, ecx
    inc ecx
    cmp [rdx + S_VAR], r12d
    jne .s_l
    test r13d, r13d
    jnz .s_no                       ; diubah dua kali
    cmp dword [rdx + S_NPARTS], 1
    jne .s_no
    mov eax, [rdx + S_PARTS]
    mov r8, [g_roots]
    PART r8, [r8 + rax * 4]
    cmp byte [r8 + V_KIND], VK_EXPR
    jne .s_no
    movzx eax, byte [r8 + V_NEG]
    cmp eax, OP_SUB
    ja .s_no
    PART r9, [r8 + V_DATA]
    PART r10, [r8 + V_DATA + 4]
    cmp byte [r9 + V_KIND], VK_VAR
    jne .s_no
    cmp [r9 + V_DATA], r12d
    jne .s_no
    cmp byte [r10 + V_KIND], VK_INT
    jne .s_no
    mov r13d, [r10 + V_DATA]
    lea r8d, [r13 + 0x40000000]
    test r8d, r8d
    js .s_no
    test r13d, r13d
    jz .s_no
    cmp eax, OP_SUB
    jne .s_l
    neg r13d
    jmp .s_l
.s_no:
    xor r13d, r13d
.s_r:
    ret

; yang dicatet lf_look dikerjain
FUNC lf_make, 16
    mov eax, [lf_nf]
    mov [lf_nf_all], eax
    lea eax, [eax * 2 + 3]
    mov [lf_k], eax
    STMT rax, [lf_l]
    mov eax, [rax + S_TOK]
    mov [lf_tok], eax
    ; variabelnya
    mov ecx, [lf_o]
    call .owner
    test rax, rax
    jz .main
    mov ecx, [rax + FN_SPARE]
    mov dword [rax + FN_SPARE], 0
    test ecx, ecx
    jz .r
    mov [lf_v0], ecx
.main:
    mov r15, rax
    cmp dword [lf_used], 0
    jne .room
    ; tempat buat semuanya sekalian
    mov edx, dword [g_nstmt]
    shl edx, 5
    lea r8d, [edx + LF_MOST * LF_EXTRA * S_SIZE + S_SIZE]
    lea rcx, [g_stmts]
    call rc_grow
    mov edx, dword [g_nparts]
    shl edx, 4
    lea r8d, [edx + LF_MOST * (LF_NODES * 2 + 32) * V_SIZE]
    lea rcx, [g_parts]
    call rc_grow
    mov edx, dword [g_nroots]
    shl edx, 2
    lea r8d, [edx + LF_MOST * LF_EXTRA * 4]
    lea rcx, [g_roots]
    call rc_grow
    mov edx, dword [g_nvars]
    shl edx, 5
    mov eax, dword [g_npar]
    add eax, dword [g_nfn]
    shl eax, 6
    lea r8d, [edx + eax]
    add r8d, (LF_MOST * LF_VARS + 16) * VR_SIZE
    lea rcx, [g_vars]
    call rc_grow
    cmp qword [g_scall], 0
    je .room
    mov edx, dword [g_nstmt]
    shl edx, 2
    lea r8d, [edx + LF_MOST * LF_EXTRA * 4 + 16]
    lea rcx, [g_scall]
    call rc_grow
.room:
    inc dword [lf_used]
    test r15, r15
    jnz .vars
    mov eax, dword [g_nvars]
    mov [lf_v0], eax
    mov esi, [lf_nf_all]
.new_var:
    mov eax, dword [g_nvars]
    inc dword [g_nvars]
    VARP rdx, eax
    ZERO8 rdx
    ZERO8 rdx + 8
    ZERO8 rdx + 16
    ZERO8 rdx + 24
    mov word [rdx + VR_TYPE], TY_INT
    mov eax, [lf_tok]
    mov [rdx + VR_TOK], eax
    dec esi
    jns .new_var
.vars:
    ; angka yang ditambahin diganti jumlahnya
    mov dword [lf_put], 1
    mov dword [lf_nf], 0
    mov dword [lf_nn], 0
    mov esi, [lf_l]
.sum:
    cmp esi, [lf_le]
    jae .summed
    STMT rbx, esi
    mov [lf_at], esi
    inc esi
    cmp word [rbx + S_KIND], SK_ASET
    jne .sum
    call lf_elem
    jmp .sum
.summed:
    ; urutan barunya ditulis di tempat lain dulu
    mov ecx, [lf_e]
    sub ecx, [lf_o]
    add ecx, [lf_k]
    shl ecx, 5
    call mem_alloc
    mov [lf_buf], rax
    mov dword [lf_n], 0
    ; jumlahnya mulai dari nol
    xor esi, esi
.init:
    call .assign
    inc esi
    cmp esi, [lf_nf_all]
    jbe .init
    ; loop luar tanpa loop dalemnya
    mov r12d, [lf_n]
    mov esi, [lf_o]
.head:
    call .copy
    inc esi
    cmp esi, [lf_b]
    jb .head
    mov r13d, [lf_n]
.pre:
    cmp esi, [lf_l]
    jae .adds
    call .is_in
    jnz .pre_n
    call .copy
.pre_n:
    inc esi
    jmp .pre
.adds:
    xor esi, esi
.add:
    cmp esi, [lf_nf_all]
    ja .post
    je .add_one
    lea rax, [lf_f]
    mov eax, [rax + rsi * 4]
    jmp .add_go
.add_one:
    mov ecx, 1
    call lf_nint
.add_go:
    mov edi, eax
    mov ecx, [lf_v0]
    add ecx, esi
    call lf_nvar
    mov edx, eax
    mov r8d, edi
    mov ecx, OP_ADD
    call lf_nop
    mov edi, eax
    call .assign
    call .value
    inc esi
    jmp .add
.post:
    mov esi, [lf_le]
.post_l:
    cmp esi, [lf_e]
    jae .ends
    call .copy
    inc esi
    jmp .post_l
.ends:
    mov eax, [lf_n]
    add eax, [lf_o]
.end:
    mov ecx, r12d
    shl ecx, 5
    add rcx, [lf_buf]
    mov [rcx + S_PIECES], eax
    inc r12d
    cmp r12d, r13d
    jb .end
    ; if putarannya ga nol: loop dalemnya sekali aja
    mov ecx, [lf_v0]
    add ecx, [lf_nf_all]
    call lf_nvar
    mov edi, eax
    xor ecx, ecx
    call lf_nint
    mov r8d, eax
    mov edx, edi
    mov ecx, CMP_ISNOT
    call lf_nop
    mov byte [rdx + V_KIND], VK_CMP
    mov byte [rdx + V_TYPE], TY_BOOL
    mov edi, eax
    call .blank
    mov word [rbx + S_KIND], SK_IF
    mov eax, [lf_e]
    add eax, [lf_k]
    mov [rbx + S_PIECES], eax
    call .value
    mov esi, [lf_b]
.first:
    cmp esi, [lf_l]
    jae .inner
    call .is_in
    jz .first_n
    call .copy
.first_n:
    inc esi
    jmp .first
.inner:
    mov edi, [lf_n]
    add edi, [lf_o]
    sub edi, [lf_l]                 ; geserannya
.in_l:
    call .copy
    mov rdx, rbx
    call lf_block
    jne .in_ref
    add [rbx + S_PIECES], edi
.in_ref:
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_ELSE
    je .in_var
    cmp eax, SK_BREAK
    je .in_var
    cmp eax, SK_CONTINUE
    jne .in_n
.in_var:
    add [rbx + S_VAR], edi
.in_n:
    inc esi
    cmp esi, [lf_le]
    jb .in_l
    ; yang di belakangnya mundur dulu
    mov esi, dword [g_nstmt]
    mov edi, [lf_k]
.tail:
    cmp esi, [lf_e]
    jbe .tailed
    dec esi
    STMT rcx, esi
    lea edx, [esi + edi]
    STMT rdx, edx
    mov r8d, S_SIZE
.tail_w:
    sub r8d, 4
    mov eax, [rcx + r8]
    mov [rdx + r8], eax
    test r8d, r8d
    jnz .tail_w
    mov rcx, [g_scall]
    test rcx, rcx
    jz .tail
    mov eax, [rcx + rsi * 4]
    lea rcx, [rcx + rsi * 4]
    mov [rcx + rdi * 4], eax
    jmp .tail
.tailed:
    add dword [g_nstmt], edi
    ; nomor-nomor statementnya
    xor esi, esi
.fix:
    cmp esi, [lf_o]
    jne .fix_in
    mov esi, [lf_e]
    add esi, edi
.fix_in:
    cmp esi, dword [g_nstmt]
    jae .fixed
    STMT rdx, esi
    inc esi
    call lf_block
    je .fix_end
    cmp eax, SK_GROUP
    je .fix_end
    cmp eax, SK_DEF
    jne .fix_ref
.fix_end:
    lea rcx, [rdx + S_PIECES]
    call .moved
.fix_ref:
    movzx eax, word [rdx + S_KIND]
    lea rcx, [rdx + S_VAR]
    cmp eax, SK_ELSE
    je .fix_var
    cmp eax, SK_BREAK
    je .fix_var
    cmp eax, SK_CONTINUE
    je .fix_var
    cmp eax, SK_LOOPS
    jne .fix
    mov eax, [rdx + S_MODETOK]
    cmp eax, [lf_e]
    jbe .fix                        ; 1 + nomornya
    add eax, edi
    mov [rdx + S_MODETOK], eax
    jmp .fix
.fix_var:
    call .moved
    jmp .fix
.fixed:
    ; yang baru masuk
    mov ecx, [lf_o]
    STMT rcx, ecx
    mov rdx, [lf_buf]
    mov r8d, [lf_n]
    shl r8d, 5
    call mem_copy
    mov rcx, [g_scall]
    test rcx, rcx
    jz .r
    mov esi, [lf_o]
    mov edx, [lf_e]
    add edx, edi
.none:
    mov dword [rcx + rsi * 4], 0
    inc esi
    cmp esi, edx
    jb .none
    xor esi, esi
.calls:
    cmp esi, [g_ncalls]
    jae .fns
    mov ecx, esi
    shl rcx, 4
    add rcx, [g_calls]
    call .moved
    inc esi
    jmp .calls
.fns:
    xor esi, esi
.fn:
    cmp esi, dword [g_nfn]
    jae .r
    FNP rcx, esi
    add rcx, FN_STMT
    call .moved
    inc esi
    jmp .fn
.r:
    ENDF
; nomor statement di [rcx] digeser kalo di belakang loopnya
.moved:
    mov eax, [rcx]
    cmp eax, [lf_e]
    jb .mv_r
    add eax, [lf_k]
    mov [rcx], eax
.mv_r:
    ret
; fungsi yang punya statement ecx -> rax, 0 = program utama
.owner:
    xor r8d, r8d
.ow_l:
    xor eax, eax
    cmp r8d, dword [g_nfn]
    jae .ow_r
    FNP rax, r8d
    inc r8d
    mov edx, [rax + FN_STMT]
    cmp ecx, edx
    jb .ow_l
    STMT rdx, edx
    cmp ecx, [rdx + S_PIECES]
    jae .ow_l
.ow_r:
    ret
; statement kosong di ujung lf_buf -> rbx
.blank:
    mov ebx, [lf_n]
    inc dword [lf_n]
    shl rbx, 5
    add rbx, [lf_buf]
    ZERO8 rbx
    ZERO8 rbx + 8
    ZERO8 rbx + 16
    ZERO8 rbx + 24
    mov eax, [lf_tok]
    mov [rbx + S_TOK], eax
    ret
; jumlah ke-esi = kosong (nol)
.assign:
    call .blank
    mov word [rbx + S_KIND], SK_ASSIGN
    mov word [rbx + S_MODE], TY_INT
    mov eax, [lf_v0]
    add eax, esi
    mov [rbx + S_VAR], eax
    ret
; isi statement rbx = node edi
.value:
    mov eax, dword [g_nroots]
    inc dword [g_nroots]
    mov [rbx + S_PARTS], eax
    mov dword [rbx + S_NPARTS], 1
    mov rdx, [g_roots]
    mov [rdx + rax * 4], edi
    ret
; statement lama esi disalin ke ujung lf_buf -> rbx
.copy:
    call .blank
    STMT rcx, esi
    mov r8d, S_SIZE
.cp_l:
    sub r8d, 4
    mov eax, [rcx + r8]
    mov [rbx + r8], eax
    test r8d, r8d
    jnz .cp_l
    ret
; statement esi ngisi nilai awal loop dalem? nz kalo iya
.is_in:
    STMT rax, esi
    mov ecx, [rax + S_VAR]
    call lf_flag
    test eax, LV_IN
    ret
