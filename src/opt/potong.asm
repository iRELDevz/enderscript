; loop yang tiap putarannya ngecek penjaga yang hampir selalu sama jawabannya:
;   for k in range(lo, hi):
;     if j > hi: ..
;     else:
;       if i <= m and a[i] <= a[j]: ..
; i sama j paling banyak naik satu tiap putaran, jadi min(m - i, hi - j) putaran ke depan jawabannya
; udah pasti. loopnya dipotong-potong:
;   r = banyak putaran
;   while r > 0:
;     n = min(r, m - i, hi - j)
;     if n cukup panjang: n putaran yang penjaganya dibuang
;     else: beberapa putaran yang penjaganya masih ada
; jangkauan semua indexnya dicek sekali di depan. kalo ga lolos, loop aslinya yang jalan

%define PJ_MOST   64            ; loop yang diubah per program
%define PJ_STMTS  24            ; statement di badannya
%define PJ_NODES  160
%define PJ_CURS   4             ; variabel yang naik di dalam if
%define PJ_K      4             ; entri variabel range, sama penghitungnya
%define PJ_C      5
%define PJ_GRDS   4
%define PJ_LEAVES 8
%define PJ_SUBS   24
%define PJ_STEP   2             ; paling banyak naik segini: baca kelewat ujung array masih aman
%define PJ_BIG    0x10000000
%define PJ_RUN    0x4000000
%define PJ_LONG   6             ; potongan paling pendek
%define PJ_TAIL   16            ; yang penjaganya masih ada: paling banyak segini sekali jalan
%define PJ_VARS   11
%define PJ_EXTRA  (PJ_STMTS * 4 + 112) ; tambahan statement tiap loop

; satu variabel
%define PC_VAR    0
%define PC_STEP   4
%define PC_LO     8             ; index yang boleh, dari semua array yang dibaca pakai variabel ini
%define PC_HI     12
%define PC_NEED   16            ; 1 = ada yang dibaca tanpa dijaga
%define PC_HAS    20            ; 1 = kepake jadi index
%define PC_NEW    24            ; variabel yang jangkauannya udah pasti
%define PC_SIZE   32
; satu penjaga
%define GD_CUR    0
%define GD_NODE   4             ; batasnya
%define GD_OFF    8             ; 0 atau -1
%define GD_SIZE   16

BSS
pj_l    resd 1                  ; loopnya, badannya (sesudah isi variabel range), ujungnya
pj_b    resd 1
pj_e    resd 1
pj_c    resd 1                  ; variabel for
pj_k    resd 1                  ; variabel range, -1 = ga ada
pj_ka   resd 1                  ; dari, sampai (node). -1 = ga usah dipersempit
pj_kf   resd 1                  ; 1 = variabel range naik satu tiap putaran, dimulai dari pj_ka
pj_kb   resd 1
pj_tok  resd 1
pj_used resd 1
pj_nset resd 1
pj_set  resd PJ_STMTS           ; variabel yang diisi di badannya
pj_ncur resd 1
pj_cur  resb PC_SIZE * 6
pj_ngrd resd 1
pj_grd  resb GD_SIZE * PJ_GRDS
pj_nlf  resd 1
pj_lf   resd PJ_LEAVES * 3      ; node perbandingannya, penjaganya, jawabannya selama belum lewat
pj_nsub resd 1
pj_sub  resd PJ_SUBS * 2        ; node variabel di dalam index, entrinya
pj_open resd 1                  ; penjaga yang di sini pasti belum lewat (bit)
pj_mod  resd 1                  ; variabel yang udah naik di putaran ini (bit)
pj_fuel resd 1
pj_in   resd 1                  ; 1 = naiknya di dalam if
pj_how  resd 1                  ; 1 = penjaganya diganti jawabannya
pj_cond resd 1                  ; node syarat di depan, -1 = belum ada
pj_v0   resd 1                  ; variabel baru: sisa, yang udah, potongan, counter, sementara, index
pj_new  resq 1                  ; daftar statement barunya
pj_n    resd 1
pj_at   resq 1                  ; per statement lama: salinannya di mana
pj_map  resq 1                  ; sama, tapi loop yang diubah nunjuk ke awal gantinya
pj_loc  resd PJ_STMTS + 4
CODE

%macro PNEW 2                   ; %1 = alamat statement baru nomor %2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 5
    add %1, [pj_new]
%endmacro
%macro PCUR 2                   ; %1 = alamat entri variabel nomor %2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 5
    push rax
    lea rax, [pj_cur]
    add %1, rax
    pop rax
%endmacro

; ---- cocok ga?

; variabel ecx diisi di badannya? z kalo iya
pj_isset:
    mov eax, [pj_nset]
    lea rdx, [pj_set]
.l:
    test eax, eax
    jz .no
    dec eax
    cmp [rdx + rax * 4], ecx
    jne .l
    ret
.no:
    cmp eax, -1
    ret

; variabel ecx yang ke berapa di pj_cur -> eax, -1 = bukan
pj_which:
    lea rdx, [pj_cur]
    xor eax, eax
.l:
    cmp eax, [pj_ncur]
    jae .special
    cmp [rdx + PC_VAR], ecx
    je .r
    add rdx, PC_SIZE
    inc eax
    jmp .l
.special:
    mov eax, PJ_K
    cmp ecx, [pj_k]
    je .r
    mov eax, PJ_C
    cmp ecx, [pj_c]
    je .r
    mov eax, -1
.r:
    ret

; statement ecx = 'v = v + angka' yang naik? eax = angkanya, 0 = bukan. edx = v-nya
pj_inc:
    push rbx
    push rbx
    STMT rcx, ecx
    mov edx, [rcx + S_VAR]
    cmp dword [rcx + S_NPARTS], 1
    jne .no
    mov eax, [rcx + S_PARTS]
    mov rcx, [g_roots]
    PART rbx, [rcx + rax * 4]
    cmp byte [rbx + V_KIND], VK_EXPR
    jne .no
    cmp byte [rbx + V_NEG], OP_ADD
    jne .no
    PART rax, [rbx + V_DATA]
    PART rcx, [rbx + V_DATA + 4]
    cmp byte [rax + V_KIND], VK_VAR
    je .go
    mov rbx, rax
    mov rax, rcx
    mov rcx, rbx
    cmp byte [rax + V_KIND], VK_VAR
    jne .no
.go:
    cmp [rax + V_DATA], edx
    jne .no
    cmp byte [rcx + V_KIND], VK_INT
    jne .no
    mov eax, [rcx + V_DATA]
    test eax, eax
    jle .no
    cmp eax, PJ_STEP
    jbe .r
.no:
    xor eax, eax
.r:
    pop rbx
    pop rbx
    ret

; variabel r8d paling banyak naik berapa di statement ecx..edx -> eax
FUNC pj_path
    mov ebx, ecx
    mov edi, edx
    mov r12d, r8d
    xor esi, esi
.l:
    cmp ebx, edi
    jae .r
    STMT r13, ebx
    movzx eax, word [r13 + S_KIND]
    cmp eax, SK_IF
    je .if
    cmp eax, SK_ASET
    je .n
    cmp [r13 + S_VAR], r12d
    jne .n
    mov ecx, ebx
    call pj_inc
    add esi, eax
.n:
    inc ebx
    jmp .l
.if:
    lea ecx, [ebx + 1]
    mov edx, [r13 + S_PIECES]
    mov r8d, r12d
    call pj_path
    mov r14d, eax
    push r12
    push r12
    mov r12, r13
    mov ecx, ebx
    call lv_else
    pop r12
    pop r12
    mov r15d, eax
    xor eax, eax
    test edx, edx
    jz .one
    mov ecx, [r13 + S_PIECES]
    inc ecx
    mov edx, r15d
    mov r8d, r12d
    call pj_path
.one:
    cmp eax, r14d
    jge .max
    mov eax, r14d
.max:
    test eax, eax
    jz .if_n
    mov dword [pj_in], 1
.if_n:
    add esi, eax
    mov ebx, r15d
    jmp .l
.r:
    mov eax, esi
    ENDF

; node ecx tetep selama loopnya jalan? eax = 1 kalo iya
FUNC pj_fixed
    PART rbx, ecx
    xor esi, esi
    dec dword [pj_fuel]
    js .r
    cmp byte [rbx + V_TYPE], TY_INT
    jne .r
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_INT
    je .yes
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_EXPR
    jne .r
    cmp byte [rbx + V_NEG], OP_SUB
    ja .r
    mov ecx, [rbx + V_DATA]
    call pj_fixed
    test eax, eax
    jz .r
    mov ecx, [rbx + V_DATA + 4]
    call pj_fixed
    mov esi, eax
    jmp .r
.var:
    mov ecx, [rbx + V_DATA]
    cmp ecx, [pj_k]
    je .r
    cmp ecx, [pj_c]
    je .r
    call pj_isset
    je .r
.yes:
    inc esi
.r:
    mov eax, esi
    ENDF

; penjaga di kondisi ecx dicatet
FUNC pj_find
    mov r15d, ecx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_AND
    je .two
    cmp eax, VK_OR
    je .two
    cmp eax, VK_CMP
    jne .r
    movzx r12d, byte [rbx + V_NEG]
    and r12d, 7
    cmp r12d, CMP_LT
    jb .r
    mov esi, [rbx + V_DATA]
    mov edi, [rbx + V_DATA + 4]
    mov ecx, esi
    mov edx, edi
    call .try
    test eax, eax
    jnz .r
    ; batas < v itu v > batas
    dec r12d
    xor r12d, 1
    inc r12d
    mov ecx, edi
    mov edx, esi
    call .try
    jmp .r
.two:
    mov ecx, [rbx + V_DATA]
    call pj_find
    mov ecx, [rbx + V_DATA + 4]
    call pj_find
.r:
    ENDF
; node ecx (op r12d) node edx: ecx-nya variabel yang naik, edx-nya tetep? dicatet, eax = 1
.try:
    push rdx
    PART rax, ecx
    cmp byte [rax + V_KIND], VK_VAR
    jne .t_no
    mov ecx, [rax + V_DATA]
    call pj_which
    cmp eax, PJ_CURS
    jae .t_no
    mov r13d, eax
    mov dword [pj_fuel], 5
    mov rcx, [rsp]
    call pj_fixed
    test eax, eax
    jz .t_no
    mov ecx, [rsp]
    PART r8, ecx
    ; < sama >= berenti satu lebih awal
    xor r14d, r14d
    cmp r12d, CMP_LT
    je .t_less
    cmp r12d, CMP_GE
    jne .t_off
.t_less:
    dec r14d
.t_off:
    ; penjaga yang sama udah ada?
    lea r9, [pj_grd]
    xor r10d, r10d
.t_l:
    cmp r10d, [pj_ngrd]
    jae .t_new
    cmp [r9 + GD_CUR], r13d
    jne .t_n
    cmp [r9 + GD_OFF], r14d
    jne .t_n
    PART rdx, [r9 + GD_NODE]
    movzx eax, byte [rdx + V_KIND]
    cmp al, [r8 + V_KIND]
    jne .t_n
    cmp eax, VK_VAR
    ja .t_n
    mov eax, [rdx + V_DATA]
    cmp eax, [r8 + V_DATA]
    je .t_leaf
.t_n:
    add r9, GD_SIZE
    inc r10d
    jmp .t_l
.t_new:
    cmp r10d, PJ_GRDS
    jae .t_no
    inc dword [pj_ngrd]
    mov [r9 + GD_CUR], r13d
    mov [r9 + GD_NODE], ecx
    mov [r9 + GD_OFF], r14d
.t_leaf:
    mov eax, [pj_nlf]
    cmp eax, PJ_LEAVES
    jae .t_no
    inc dword [pj_nlf]
    imul eax, eax, 12
    lea rdx, [pj_lf]
    add rdx, rax
    mov [rdx], r15d
    mov [rdx + 4], r10d
    ; < sama <= benar selama belum lewat
    xor eax, eax
    cmp r12d, CMP_LT
    je .t_true
    cmp r12d, CMP_LE
    jne .t_val
.t_true:
    inc eax
.t_val:
    mov [rdx + 8], eax
    pop rdx
    mov eax, 1
    ret
.t_no:
    pop rdx
    xor eax, eax
    ret

; node ecx penjaga yang dicatet? eax = nomor penjaganya, -1 = bukan. edx = jawabannya
pj_leaf:
    lea rdx, [pj_lf]
    mov eax, [pj_nlf]
.l:
    test eax, eax
    jz .no
    dec eax
    cmp [rdx], ecx
    je .yes
    add rdx, 12
    jmp .l
.yes:
    mov eax, [rdx + 4]
    mov edx, [rdx + 8]
    ret
.no:
    mov eax, -1
    ret

; kondisi ecx hasilnya edx: penjaga mana aja yang pasti belum lewat -> eax (bit)
FUNC pj_know
    PART rbx, ecx
    mov r12d, edx
    xor esi, esi
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_CMP
    je .cmp
    mov edi, 1
    cmp eax, VK_AND
    je .two
    xor edi, edi
    cmp eax, VK_OR
    jne .r
.two:
    cmp edi, r12d
    jne .r
    mov ecx, [rbx + V_DATA]
    call pj_know
    mov esi, eax
    mov ecx, [rbx + V_DATA + 4]
    mov edx, r12d
    call pj_know
    or esi, eax
    jmp .r
.cmp:
    call pj_leaf
    cmp eax, -1
    je .r
    cmp edx, r12d
    jne .r
    mov ecx, eax
    inc esi
    shl esi, cl
.r:
    mov eax, esi
    ENDF

; penjaga punya variabel nomor ecx -> eax (bit)
pj_own:
    push rbx
    push rsi
    xor eax, eax
    lea rdx, [pj_grd]
    mov esi, [pj_ngrd]
    mov ebx, 1
.l:
    test esi, esi
    jz .r
    dec esi
    cmp [rdx + GD_CUR], ecx
    jne .n
    or eax, ebx
.n:
    add ebx, ebx
    add rdx, GD_SIZE
    jmp .l
.r:
    pop rsi
    pop rbx
    ret

; index node ecx dipakai buat array edx: variabel yang jadi indexnya dicatet butuh jangkauan berapa
FUNC pj_index
    mov esi, ecx
    VARP rax, edx
    mov r12d, [rax + VR_ALEN]
    xor r13d, r13d
    PART rbx, ecx
    cmp byte [rbx + V_KIND], VK_VAR
    je .var
    cmp byte [rbx + V_KIND], VK_EXPR
    jne .r
    movzx edi, byte [rbx + V_NEG]
    cmp edi, OP_SUB
    ja .r
    mov esi, [rbx + V_DATA]
    PART rax, esi
    PART rcx, [rbx + V_DATA + 4]
    cmp byte [rcx + V_KIND], VK_INT
    je .off
    cmp edi, OP_ADD
    jne .r
    mov esi, [rbx + V_DATA + 4]
    mov rcx, rax
    PART rax, esi
    cmp byte [rcx + V_KIND], VK_INT
    jne .r
.off:
    cmp byte [rax + V_KIND], VK_VAR
    jne .r
    mov r13d, [rcx + V_DATA]
    lea eax, [r13d + 1024]
    cmp eax, 2048
    ja .r
    cmp edi, OP_SUB
    jne .var
    neg r13d
.var:
    PART rbx, esi
    mov ecx, [rbx + V_DATA]
    call pj_which
    cmp eax, -1
    je .r
    mov edi, eax
    PCUR r14, eax
    ; udah naik di putaran ini: biar dicek kayak biasa
    cmp edi, PJ_CURS
    jae .fresh
    mov ecx, edi
    mov eax, 1
    shl eax, cl
    mov ecx, [pj_mod]
    test ecx, eax
    jnz .r
    mov ecx, edi
    call pj_own
    mov ecx, [pj_open]
    test ecx, eax
    jnz .fresh
    mov dword [r14 + PC_NEED], 1
.fresh:
    mov eax, 1
    sub eax, r13d
    cmp eax, [r14 + PC_LO]
    jle .lo
    mov [r14 + PC_LO], eax
.lo:
    sub r12d, r13d
    cmp r12d, [r14 + PC_HI]
    jge .hi
    mov [r14 + PC_HI], r12d
.hi:
    mov dword [r14 + PC_HAS], 1
    mov eax, [pj_nsub]
    cmp eax, PJ_SUBS
    jae .r
    inc dword [pj_nsub]
    lea rdx, [pj_sub]
    lea rdx, [rdx + rax * 8]
    mov [rdx], esi
    mov [rdx + 4], edi
.r:
    ENDF

; node ecx boleh ada di loop yang dipotong? eax = 1 kalo iya. index array di dalemnya sekalian dicatet
FUNC pj_walk
    dec dword [pj_fuel]
    js .no
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_STR
    je .no
    cmp eax, VK_FLT
    jbe .yes
    cmp eax, VK_AND
    ja .no
    cmp eax, VK_EXPR
    jne .two
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_NEG
    jb .two
    je .left
    cmp eax, OP_BAND
    jae .two
    cmp eax, OP_TOINT
    jb .no
    cmp eax, OP_TOFLT
    ja .no
.left:
    mov ecx, [rbx + V_DATA]
    call pj_walk
    jmp .r
.var:
    call .text
    je .no
    jmp .yes
.elem:
    call .text
    je .no
    mov ecx, [rbx + V_DATA + 4]
    call pj_walk
    test eax, eax
    jz .no
    mov ecx, [rbx + V_DATA + 4]
    mov edx, [rbx + V_DATA]
    call pj_index
    jmp .yes
.two:
    mov ecx, [rbx + V_DATA]
    call pj_walk
    test eax, eax
    jz .no
    ; yang kanan cuma kehitung kalo yang kiri benar (and) / salah (or)
    mov esi, [pj_open]
    xor eax, eax
    mov ecx, [rbx + V_DATA]
    mov edx, 1
    cmp byte [rbx + V_KIND], VK_AND
    je .known
    xor edx, edx
    cmp byte [rbx + V_KIND], VK_OR
    jne .right
.known:
    call pj_know
.right:
    or eax, esi
    mov [pj_open], eax
    mov ecx, [rbx + V_DATA + 4]
    call pj_walk
    mov [pj_open], esi
    jmp .r
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF
.text:
    mov ecx, [rbx + V_DATA]
    VARP rcx, ecx
    cmp word [rcx + VR_TYPE], TY_STR
    ret

; statement ecx..edx boleh dipotong? eax = 1 kalo iya
FUNC pj_scan
    mov ebx, ecx
    mov edi, edx
.l:
    cmp ebx, edi
    jae .yes
    STMT r12, ebx
    movzx eax, word [r12 + S_KIND]
    cmp eax, SK_IF
    je .if
    xor esi, esi
.root:
    cmp esi, [r12 + S_NPARTS]
    jae .set
    call .node
    mov r13d, ecx
    call pj_walk
    test eax, eax
    jz .r
    test esi, esi
    jnz .root_n
    cmp word [r12 + S_KIND], SK_ASET
    jne .root_n
    mov ecx, r13d
    mov edx, [r12 + S_VAR]
    call pj_index
.root_n:
    inc esi
    jmp .root
.set:
    inc ebx
    cmp word [r12 + S_KIND], SK_ASET
    je .l
    mov ecx, [r12 + S_VAR]
    call pj_which
    cmp eax, PJ_CURS
    jae .l
    mov esi, eax
    ; naiknya ga dijaga batas: bisa jalan sejauh banyak putarannya
    mov ecx, eax
    call pj_own
    mov ecx, [pj_open]
    test ecx, eax
    jnz .kept
    PCUR rcx, esi
    mov dword [rcx + PC_NEED], 1
.kept:
    mov ecx, esi
    mov eax, 1
    shl eax, cl
    mov ecx, [pj_mod]
    or ecx, eax
    mov [pj_mod], ecx
    call .drop
    jmp .l
.if:
    xor esi, esi
    call .node
    mov r13d, ecx
    call pj_walk
    test eax, eax
    jz .r
    mov r14d, [pj_open]
    mov r15d, [pj_mod]
    mov ecx, r13d
    mov edx, 1
    call pj_know
    or eax, r14d
    mov [pj_open], eax
    lea ecx, [ebx + 1]
    mov edx, [r12 + S_PIECES]
    call pj_scan
    test eax, eax
    jz .r
    mov [pj_open], r14d
    mov ecx, ebx
    call lv_else
    test edx, edx
    jz .if_r
    ; else-nya mulai dari keadaan sebelum if
    mov esi, eax
    push qword [pj_mod]
    push rsi
    mov [pj_mod], r15d
    mov ecx, r13d
    xor edx, edx
    call pj_know
    or eax, r14d
    mov [pj_open], eax
    mov ecx, [r12 + S_PIECES]
    inc ecx
    mov edx, esi
    call pj_scan
    pop rsi
    pop rcx
    test eax, eax
    jz .r
    mov eax, [pj_mod]
    or eax, ecx
    mov [pj_mod], eax
    mov eax, esi
.if_r:
    mov ebx, eax
    mov [pj_open], r14d
    ; yang naik di salah satu cabang: penjaganya ga ketauan lagi
    xor esi, esi
.if_d:
    cmp esi, [pj_ncur]
    jae .l
    mov ecx, esi
    mov eax, 1
    shl eax, cl
    mov ecx, [pj_mod]
    test ecx, eax
    jz .if_n
    call .drop
.if_n:
    inc esi
    jmp .if_d
.yes:
    mov eax, 1
.r:
    ENDF
; akar ke-esi punya statement r12 -> ecx
.node:
    mov eax, [r12 + S_PARTS]
    add eax, esi
    mov rcx, [g_roots]
    mov ecx, [rcx + rax * 4]
    ret
; penjaga variabel nomor esi dilupain
.drop:
    mov ecx, esi
    call pj_own
    not eax
    mov ecx, [pj_open]
    and ecx, eax
    mov [pj_open], ecx
    ret

; loop statement ecx bisa dipotong? eax = 1 kalo iya
FUNC pj_look
    mov ebx, ecx
    mov [pj_l], ecx
    STMT r12, ecx
    cmp word [r12 + S_KIND], SK_FOR
    jne .no
    cmp dword [r12 + S_MODETOK], 0
    jne .no
    mov eax, [r12 + S_TOK]
    mov [pj_tok], eax
    mov eax, [r12 + S_VAR]
    mov [pj_c], eax
    mov eax, [r12 + S_PIECES]
    mov [pj_e], eax
    inc ebx
    mov dword [pj_k], -1
    mov dword [pj_ka], -1
    mov dword [pj_kf], 0
    movzx eax, word [r12 + S_MODE]
    test eax, eax
    jz .plain
    cmp eax, FOR_FROM
    jne .no
    STMT rdi, ebx
    cmp word [rdi + S_KIND], SK_ASSIGN
    jne .no
    mov eax, [rdi + S_VAR]
    mov [pj_k], eax
    inc ebx
.plain:
    mov [pj_b], ebx
    mov eax, [pj_e]
    sub eax, ebx
    cmp eax, 2
    jb .no
    cmp eax, PJ_STMTS
    ja .no
    ; semua yang diisi
    mov dword [pj_nset], 0
    mov dword [pj_ncur], 0
    xor r15d, r15d
.set:
    cmp ebx, [pj_e]
    jae .sets
    mov ecx, ebx
    call calls_in
    test eax, eax
    jnz .no
    STMT rdi, ebx
    inc ebx
    movzx eax, word [rdi + S_KIND]
    cmp eax, SK_ELSE
    je .set
    cmp eax, SK_IF
    je .set_if
    mov ecx, [rdi + S_VAR]
    VARP rdx, ecx
    cmp word [rdx + VR_TYPE], TY_STR
    je .no
    cmp eax, SK_ASET
    je .set
    cmp eax, SK_ASSIGN
    ja .no
    cmp dword [rdx + VR_ALEN], 0
    jne .no
    cmp dword [rdi + S_NPARTS], 1
    ja .no
    cmp ecx, [pj_c]
    je .no
    cmp ecx, [pj_k]
    je .no
    call pj_isset
    je .set
    mov eax, [pj_nset]
    inc dword [pj_nset]
    lea rdx, [pj_set]
    mov [rdx + rax * 4], ecx
    jmp .set
.set_if:
    inc r15d
    cmp word [rdi + S_MODE], 0
    je .set
    jmp .no
.sets:
    test r15d, r15d
    jz .no
    ; yang cuma naik
    xor esi, esi
.cur:
    cmp esi, [pj_nset]
    jae .curs
    lea rax, [pj_set]
    mov r13d, [rax + rsi * 4]
    inc esi
    VARP rax, r13d
    cmp word [rax + VR_TYPE], TY_INT
    jne .cur
    mov ebx, [pj_b]
.cur_s:
    cmp ebx, [pj_e]
    jae .cur_ok
    STMT rdi, ebx
    mov ecx, ebx
    inc ebx
    movzx eax, word [rdi + S_KIND]
    cmp eax, SK_ASSIGN
    ja .cur_s
    cmp [rdi + S_VAR], r13d
    jne .cur_s
    call pj_inc
    test eax, eax
    jnz .cur_s
    jmp .cur
.cur_ok:
    mov dword [pj_in], 0
    mov ecx, [pj_b]
    mov edx, [pj_e]
    mov r8d, r13d
    call pj_path
    cmp eax, PJ_STEP
    ja .cur
    cmp dword [pj_in], 0
    je .cur
    mov ecx, [pj_ncur]
    cmp ecx, PJ_CURS
    jae .curs
    inc dword [pj_ncur]
    PCUR rdx, ecx
    mov [rdx + PC_VAR], r13d
    mov [rdx + PC_STEP], eax
    jmp .cur
.curs:
    cmp dword [pj_ncur], 0
    je .no
    lea rdx, [pj_cur]
    mov ecx, PJ_C + 1
.clean:
    mov dword [rdx + PC_LO], INT_MIN
    mov dword [rdx + PC_HI], INT_MAX
    mov dword [rdx + PC_NEED], 0
    mov dword [rdx + PC_HAS], 0
    mov dword [rdx + PC_NEW], -1
    add rdx, PC_SIZE
    dec ecx
    jnz .clean
    ; penjaganya
    mov dword [pj_ngrd], 0
    mov dword [pj_nlf], 0
    mov dword [pj_nsub], 0
    mov ebx, [pj_b]
.grd:
    cmp ebx, [pj_e]
    jae .grds
    STMT rdi, ebx
    inc ebx
    cmp word [rdi + S_KIND], SK_IF
    jne .grd
    mov eax, [rdi + S_PARTS]
    mov rcx, [g_roots]
    mov ecx, [rcx + rax * 4]
    call pj_find
    jmp .grd
.grds:
    cmp dword [pj_ngrd], 0
    je .no
    mov dword [pj_open], 0
    mov dword [pj_mod], 0
    mov dword [pj_fuel], PJ_NODES
    mov ecx, [pj_b]
    mov edx, [pj_e]
    call pj_scan
    test eax, eax
    jz .no
    ; variabel range: dari sama sampainya
    cmp dword [pj_k], -1
    je .yes
    mov eax, [r12 + S_PARTS]
    mov rcx, [g_roots]
    PART rcx, [rcx + rax * 4]
    cmp word [rcx + V_KIND], VK_EXPR | OP_RANGE << 8
    jne .yes
    mov esi, [rcx + V_DATA]
    PART rcx, [rcx + V_DATA + 4]
    mov edi, [rcx + V_DATA]
    PART rcx, [rcx + V_DATA + 4]
    cmp byte [rcx + V_KIND], VK_INT
    jne .yes
    mov r13d, [rcx + V_DATA]
    test r13d, r13d
    jg .up
    mov eax, esi
    mov esi, edi
    mov edi, eax
.up:
    mov dword [pj_fuel], 8
    mov ecx, esi
    call pj_fixed
    test eax, eax
    jz .yes
    mov ecx, edi
    call pj_fixed
    test eax, eax
    jz .yes
    mov [pj_ka], esi
    mov [pj_kb], edi
    ; naik satu-satu: ga usah lewat nomor putaran
    cmp r13d, 1
    jne .yes
    mov dword [pj_kf], 1
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; ---- bikin gantinya

; statement baru: ecx = jenis | mode << 16, edx = variabel -> eax = nomornya, rdx = alamatnya
pj_st:
    mov r8d, edx
    mov eax, [pj_n]
    inc dword [pj_n]
    PNEW rdx, eax
    ZERO8 rdx
    ZERO8 rdx + 8
    ZERO8 rdx + 16
    ZERO8 rdx + 24
    mov [rdx + S_KIND], ecx
    mov ecx, [pj_tok]
    mov [rdx + S_TOK], ecx
    mov [rdx + S_VAR], r8d
    ret

; akar baru: node ecx, buat statement rdx
pj_root:
    mov eax, dword [g_nroots]
    inc dword [g_nroots]
    cmp dword [rdx + S_NPARTS], 0
    jne .more
    mov [rdx + S_PARTS], eax
.more:
    inc dword [rdx + S_NPARTS]
    mov r8, [g_roots]
    mov [r8 + rax * 4], ecx
    ret

; statement baru jenis ecx (variabel edx) yang isinya node r8d -> eax = nomornya, rdx = alamatnya
pj_put:
    push r8
    push r8
    call pj_st
    pop rcx
    pop rcx
    push rax
    push rax
    call pj_root
    pop rax
    pop rax
    ret

; variabel baru nomor ecx = node edx
pj_let:
    mov r8d, edx
    mov edx, [pj_v0]
    add edx, ecx
    mov ecx, SK_ASSIGN
    jmp pj_put

; node baru: ecx = jenis | isi V_NEG << 8 | V_TYPE << 16, edx sama r8d = datanya -> eax
pj_nd:
    mov eax, dword [g_nparts]
    inc dword [g_nparts]
    push rbx
    push rbx
    PART rbx, eax
    mov [rbx], ecx
    mov dword [rbx + V_TOK], 0
    mov [rbx + V_DATA], edx
    mov [rbx + V_DATA + 4], r8d
    pop rbx
    pop rbx
    ret
pj_int:
    mov edx, ecx
    mov ecx, VK_INT | TY_INT << 16
    xor r8d, r8d
    jmp pj_nd
; variabel ecx dibaca
pj_var:
    mov edx, ecx
    mov ecx, VK_VAR | TY_INT << 16
    xor r8d, r8d
    jmp pj_nd
; variabel baru nomor ecx dibaca
pj_old:
    add ecx, [pj_v0]
    jmp pj_var
; edx (operasi ecx) r8d
pj_op:
    shl ecx, 8
    or ecx, VK_EXPR | TY_INT << 16
    jmp pj_nd
pj_cmp:
    shl ecx, 8
    or ecx, VK_CMP | TY_BOOL << 16
    jmp pj_nd

; syarat di depan ditambah: edx (perbandingan ecx) r8d
pj_must:
    call pj_cmp
    mov r8d, eax
    mov edx, [pj_cond]
    cmp edx, -1
    je .r
    mov ecx, VK_AND | AND_JUMP << 8 | TY_BOOL << 16
    call pj_nd
.r:
    mov [pj_cond], eax
    ret

; node ecx (operasi / perbandingan ..) angka: a = node ecx, r8d = angkanya, edx = jenis perbandingannya
FUNC pj_bound
    mov esi, ecx
    mov edi, edx
    mov ecx, r8d
    call pj_int
    mov r8d, eax
    mov edx, esi
    mov ecx, edi
    call pj_must
    ENDF

; node lama ecx disalin -> eax. penjaganya diganti jawabannya kalo pj_how
FUNC pj_node
    mov esi, ecx
    PART rbx, ecx
    cmp dword [pj_how], 0
    je .copy
    call pj_leaf
    cmp eax, -1
    je .copy
    ; penjaga yang udah lewat jawabannya kebalikannya
    add eax, 2
    cmp eax, [pj_how]
    jne .open
    xor edx, 1
.open:
    mov ecx, VK_BOOL | TY_BOOL << 16
    xor r8d, r8d
    call pj_nd
    jmp .r
.copy:
    movzx r12d, byte [rbx + V_KIND]
    mov r13d, [rbx + V_DATA]
    mov r14d, [rbx + V_DATA + 4]
    cmp r12d, VK_VAR
    je .var
    cmp r12d, VK_ELEM
    je .right
    cmp r12d, VK_EXPR
    jb .new
    mov ecx, r13d
    call pj_node
    mov r13d, eax
    cmp word [rbx + V_KIND], VK_EXPR | OP_NEG << 8
    je .new
.right:
    mov ecx, r14d
    call pj_node
    mov r14d, eax
    ; true and x, false or x: x
    mov edi, 1
    cmp r12d, VK_AND
    je .logic
    xor edi, edi
    cmp r12d, VK_OR
    jne .new
.logic:
    PART rcx, r13d
    mov eax, r14d
    cmp byte [rcx + V_KIND], VK_BOOL
    jne .logic_r
    cmp [rcx + V_DATA], edi
    je .r
    mov eax, r13d
    jmp .r
.logic_r:
    PART rcx, r14d
    cmp byte [rcx + V_KIND], VK_BOOL
    jne .new
    cmp [rcx + V_DATA], edi
    jne .new
    mov eax, r13d
    jmp .r
.var:
    ; index array: pakai yang jangkauannya udah pasti
    lea rdx, [pj_sub]
    mov eax, [pj_nsub]
.sub:
    test eax, eax
    jz .new
    dec eax
    cmp [rdx], esi
    je .sub_yes
    add rdx, 8
    jmp .sub
.sub_yes:
    PCUR rdx, [rdx + 4]
    cmp dword [rdx + PC_NEW], -1
    je .new
    mov r13d, [rdx + PC_NEW]
.new:
    mov ecx, [rbx]
    mov edx, r13d
    mov r8d, r14d
    mov esi, [rbx + V_TOK]
    call pj_nd
    PART rcx, eax
    mov [rcx + V_TOK], esi
.r:
    ENDF

; statement lama ecx disalin
FUNC pj_copy
    mov ebx, ecx
    STMT rsi, ecx
    mov ecx, [rsi + S_KIND]
    mov edx, [rsi + S_VAR]
    call pj_st
    mov rdi, rdx
    mov ecx, ebx
    sub ecx, [pj_b]
    js .no_loc
    lea rdx, [pj_loc]
    mov [rdx + rcx * 4], eax
.no_loc:
    mov eax, [rsi + S_TOK]
    mov [rdi + S_TOK], eax
    mov eax, [rsi + S_PIECES]
    mov [rdi + S_PIECES], eax
    mov eax, [rsi + S_NPIECES]
    mov [rdi + S_NPIECES], eax
    mov eax, [rsi + S_MODETOK]
    mov [rdi + S_MODETOK], eax
    ; node-nya dulu semua, akarnya harus berjejer
    cmp dword [rsi + S_NPARTS], 0
    je .r
    mov eax, [rsi + S_PARTS]
    mov rcx, [g_roots]
    mov ecx, [rcx + rax * 4]
    call pj_node
    mov r12d, eax
    cmp dword [rsi + S_NPARTS], 1
    je .one
    mov eax, [rsi + S_PARTS]
    inc eax
    mov rcx, [g_roots]
    mov ecx, [rcx + rax * 4]
    call pj_node
    mov r13d, eax
.one:
    mov ecx, r12d
    mov rdx, rdi
    call pj_root
    cmp dword [rsi + S_NPARTS], 1
    je .r
    mov ecx, r13d
    mov rdx, rdi
    call pj_root
.r:
    ENDF

; variabel ecx = variabel edx yang pasti ada di jangkauan entri r8. dibaca di b_range (.scalar)
FUNC pj_pin
    mov esi, ecx
    mov ecx, edx
    mov rdi, r8
    call pj_var
    mov r8d, eax
    mov edx, esi
    mov ecx, SK_ASSIGN
    call pj_put
    mov rbx, rdx
    mov ecx, [rdi + PC_LO]
    call pj_int
    mov ecx, eax
    mov rdx, rbx
    call pj_root
    mov ecx, [rdi + PC_HI]
    call pj_int
    mov ecx, eax
    mov rdx, rbx
    call pj_root
    ENDF

; loop sebanyak variabel baru nomor 2: badannya disalin. ecx = 1: penjaganya dibuang, 2 + n: penjaga nomor n udah lewat
FUNC pj_body
    mov [pj_how], ecx
    mov ecx, 2
    call pj_old
    mov r8d, eax
    mov edx, [pj_v0]
    add edx, 3
    mov ecx, SK_FOR | FOR_FLAT << 16
    cmp dword [pj_how], 0
    je .flat
    mov ecx, SK_FOR | FOR_CUT << 16
.flat:
    call pj_put
    mov r12d, eax
    ; variabel for aslinya
    mov ecx, 1
    call pj_old
    mov esi, eax
    mov ecx, 3
    call pj_old
    mov r8d, eax
    mov edx, esi
    mov ecx, OP_ADD
    call pj_op
    mov r8d, eax
    mov edx, [pj_k]
    mov ecx, SK_ASSIGN
    cmp dword [pj_kf], 0
    je .count
    call pj_put
    jmp .pin_k
.count:
    mov edx, [pj_c]
    call pj_put
    PCUR r8, PJ_C
    cmp dword [r8 + PC_NEW], -1
    je .no_c
    mov ecx, [pj_c]
    mov edx, ecx
    call pj_pin
.no_c:
    cmp dword [pj_k], -1
    je .no_k
    mov ecx, [pj_l]
    inc ecx
    call pj_copy
.pin_k:
    PCUR r8, PJ_K
    cmp dword [r8 + PC_NEW], -1
    je .no_k
    mov ecx, [pj_k]
    mov edx, ecx
    call pj_pin
.no_k:
    xor esi, esi
.cur:
    cmp esi, [pj_ncur]
    jae .curs
    PCUR r8, esi
    inc esi
    mov ecx, [r8 + PC_NEW]
    cmp ecx, -1
    je .cur
    mov edx, [r8 + PC_VAR]
    call pj_pin
    jmp .cur
.curs:
    mov ebx, [pj_b]
    mov r13d, [pj_n]
.st:
    mov ecx, ebx
    call pj_copy
    inc ebx
    cmp ebx, [pj_e]
    jb .st
    ; ujung if sama else-nya
    mov ecx, ebx
    sub ecx, [pj_b]
    lea rdx, [pj_loc]
    mov eax, [pj_n]
    mov [rdx + rcx * 4], eax
.fix:
    cmp r13d, [pj_n]
    jae .fixed
    PNEW rbx, r13d
    inc r13d
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_IF
    je .end
    cmp eax, SK_ELSE
    jne .fix
    lea rcx, [rbx + S_VAR]
    call .loc
.end:
    lea rcx, [rbx + S_PIECES]
    call .loc
    jmp .fix
.fixed:
    PNEW rbx, r12d
    mov eax, [pj_n]
    mov [rbx + S_PIECES], eax
    ENDF
.loc:
    mov eax, [rcx]
    sub eax, [pj_b]
    lea rdx, [pj_loc]
    mov eax, [rdx + rax * 4]
    mov [rcx], eax
    ret

; statement baru ecx ujungnya di sini
pj_close:
    PNEW rcx, ecx
    mov eax, [pj_n]
    mov [rcx + S_PIECES], eax
    ret

; else buat if baru ecx -> eax = nomornya
pj_else:
    push rcx
    push rcx
    mov edx, ecx
    mov ecx, SK_ELSE
    call pj_st
    pop rcx
    pop rcx
    PNEW rcx, ecx
    mov [rcx + S_PIECES], eax
    ret

; syarat di depan, semuanya
FUNC pj_pre
    mov dword [pj_cond], -1
    ; banyak putarannya
    PCUR rbx, PJ_C
    mov esi, PJ_RUN
    cmp dword [rbx + PC_HAS], 0
    je .run
    cmp dword [rbx + PC_LO], 1
    jg .run
    cmp [rbx + PC_HI], esi
    jge .run
    mov esi, [rbx + PC_HI]
    mov eax, [pj_c]
    mov [rbx + PC_NEW], eax
    mov dword [rbx + PC_LO], 1
.run:
    ; isi range di dalam array: banyaknya udah pasti segitu juga
    PCUR rcx, PJ_K
    cmp dword [pj_ka], -1
    je .run_go
    cmp dword [rcx + PC_LO], 1
    jl .run_go
    cmp [rcx + PC_HI], esi
    jle .range
.run_go:
    xor ecx, ecx
    call pj_old
    mov ecx, eax
    mov edx, CMP_LE
    mov r8d, esi
    call pj_bound
.range:
    ; variabel range-nya
    PCUR rbx, PJ_K
    cmp dword [rbx + PC_HAS], 0
    je .curs
    mov ecx, [pj_ka]
    cmp ecx, -1
    je .curs
    mov eax, [pj_k]
    mov [rbx + PC_NEW], eax
    mov dword [pj_how], 0
    call pj_node
    mov ecx, eax
    mov edx, CMP_GE
    mov r8d, [rbx + PC_LO]
    call pj_bound
    mov ecx, [pj_kb]
    call pj_node
    mov ecx, eax
    mov edx, CMP_LE
    mov r8d, [rbx + PC_HI]
    call pj_bound
.curs:
    xor esi, esi
.cur:
    cmp esi, [pj_ncur]
    jae .grds
    PCUR rbx, esi
    lea edi, [esi + 5]
    inc esi
    mov r12d, -PJ_BIG
    mov r13d, PJ_BIG
    cmp dword [rbx + PC_HAS], 0
    je .cur_go
    add edi, [pj_v0]
    mov [rbx + PC_NEW], edi
    mov r12d, [rbx + PC_LO]
    mov r13d, [rbx + PC_HI]
    ; baca elemen sesudah yang terakhir masih boleh, hasilnya ga dipake
    cmp dword [rbx + PC_NEED], 0
    jne .cur_go
    inc r13d
.cur_go:
    mov ecx, [rbx + PC_VAR]
    call pj_var
    mov ecx, eax
    mov edx, CMP_GE
    mov r8d, r12d
    call pj_bound
    mov ecx, [rbx + PC_VAR]
    call pj_var
    mov ecx, eax
    mov edx, CMP_LE
    mov r8d, r13d
    call pj_bound
    cmp dword [rbx + PC_NEED], 0
    je .cur
    ; paling jauh: v + naiknya * (putaran - 1)
    xor ecx, ecx
    call pj_old
    mov edi, eax
    cmp dword [rbx + PC_STEP], 1
    je .far
    mov ecx, [rbx + PC_STEP]
    call pj_int
    mov r8d, eax
    mov edx, edi
    mov ecx, OP_MUL
    call pj_op
    mov edi, eax
.far:
    mov ecx, [rbx + PC_VAR]
    call pj_var
    mov edx, eax
    mov r8d, edi
    mov ecx, OP_ADD
    call pj_op
    mov ecx, eax
    mov edx, CMP_LE
    mov r8d, r13d
    add r8d, [rbx + PC_STEP]
    call pj_bound
    jmp .cur
.grds:
    ; batasnya
    xor esi, esi
.grd:
    cmp esi, [pj_ngrd]
    jae .r
    mov eax, esi
    inc esi
    shl eax, 4
    lea r12, [pj_grd]
    add r12, rax
    PCUR rbx, [r12 + GD_CUR]
    mov r13d, PJ_BIG
    cmp dword [rbx + PC_HAS], 0
    je .grd_go
    cmp dword [rbx + PC_NEED], 0
    jne .grd_go
    mov r13d, [rbx + PC_HI]
    sub r13d, [r12 + GD_OFF]
.grd_go:
    mov dword [pj_how], 0
    mov ecx, [r12 + GD_NODE]
    call pj_node
    mov ecx, eax
    mov edx, CMP_GE
    mov r8d, -PJ_BIG
    call pj_bound
    ; batas - v ga bakal kelewat besar kalo v-nya positif
    cmp r13d, PJ_BIG
    jne .grd_hi
    cmp dword [rbx + PC_HAS], 0
    je .grd_hi
    cmp dword [rbx + PC_LO], 0
    jge .grd
.grd_hi:
    mov ecx, [r12 + GD_NODE]
    call pj_node
    mov ecx, eax
    mov edx, CMP_LE
    mov r8d, r13d
    call pj_bound
    jmp .grd
.r:
    ENDF

; n = paling banyak jarak ke batas penjaga nomor ecx
FUNC pj_near
    mov eax, ecx
    shl eax, 4
    lea r12, [pj_grd]
    add r12, rax
    PCUR rbx, [r12 + GD_CUR]
    mov ecx, [r12 + GD_NODE]
    call pj_node
    mov edi, eax
    mov ecx, [rbx + PC_VAR]
    call pj_var
    mov r8d, eax
    mov edx, edi
    mov ecx, OP_SUB
    call pj_op
    mov edi, eax
    cmp dword [r12 + GD_OFF], 0
    je .off
    mov ecx, 1
    call pj_int
    mov r8d, eax
    mov edx, edi
    mov ecx, OP_SUB
    call pj_op
    mov edi, eax
.off:
    cmp dword [rbx + PC_STEP], 1
    je .dist
    mov ecx, [rbx + PC_STEP]
    call pj_int
    mov r8d, eax
    mov edx, edi
    mov ecx, OP_DIV
    call pj_op
    mov edi, eax
.dist:
    mov edx, edi
    mov ecx, 4
    call pj_let
    mov ecx, 2
    call pj_old
    mov edi, eax
    mov ecx, 4
    call pj_old
    mov edx, eax
    mov r8d, edi
    mov ecx, CMP_LT
    call pj_cmp
    mov r8d, eax
    mov ecx, SK_IF
    xor edx, edx
    call pj_put
    mov edi, eax
    mov ecx, 4
    call pj_old
    mov edx, eax
    mov ecx, 2
    call pj_let
    mov ecx, edi
    call pj_close
    ENDF

; if n cukup panjang -> eax = nomor if-nya
pj_long:
    push rbx
    mov ecx, 2
    call pj_old
    mov ebx, eax
    mov ecx, PJ_LONG
    call pj_int
    mov r8d, eax
    mov edx, ebx
    mov ecx, CMP_GE
    pop rbx
; if edx (jenis ecx) r8d -> eax
pj_when:
    push rbx
    call pj_cmp
    mov r8d, eax
    mov ecx, SK_IF
    xor edx, edx
    call pj_put
    pop rbx
    ret

; penjaga yang udah lewat ga bakal kebuka lagi: batasnya tetep, variabelnya cuma naik. kalo sisanya masih banyak,
; potongannya pakai jawaban itu. merge sort: tinggal nyalin dari satu sisi. n = 0 kalo ga ada yang begitu
FUNC pj_shut, 8
    xor ecx, ecx
    call pj_int
    mov edx, eax
    mov ecx, 2
    call pj_let
    cmp dword [pj_ngrd], 2
    ja .r
    xor ecx, ecx
    call pj_old
    mov ebx, eax
    mov ecx, PJ_TAIL
    call pj_int
    mov r8d, eax
    mov edx, ebx
    mov ecx, CMP_GT
    call pj_when
    mov [L(0)], eax
    mov dword [L(4)], -1
    xor esi, esi
.l:
    mov eax, esi
    shl eax, 4
    lea r12, [pj_grd]
    add r12, rax
    mov dword [pj_how], 0
    mov ecx, [r12 + GD_NODE]
    call pj_node
    mov edi, eax
    PCUR rbx, [r12 + GD_CUR]
    mov ecx, [rbx + PC_VAR]
    call pj_var
    mov edx, eax
    mov r8d, edi
    mov ecx, CMP_GT
    cmp dword [r12 + GD_OFF], 0
    je .past
    mov ecx, CMP_GE
.past:
    call pj_when
    mov r12d, eax
    xor ecx, ecx
    call pj_old
    mov edx, eax
    mov ecx, 2
    call pj_let
    cmp dword [pj_ngrd], 1
    je .near
    mov ecx, esi
    xor ecx, 1
    call pj_near
.near:
    call pj_long
    mov ebx, eax
    lea ecx, [esi + 2]
    call pj_body
    mov ecx, ebx
    call pj_else
    mov ebx, eax
    xor ecx, ecx
    call pj_int
    mov edx, eax
    mov ecx, 2
    call pj_let
    mov ecx, ebx
    call pj_close
    inc esi
    cmp esi, [pj_ngrd]
    je .last
    mov ecx, r12d
    call pj_else
    mov [L(4)], eax
    jmp .l
.last:
    mov ecx, r12d
    call pj_close
    mov ecx, [L(4)]
    cmp ecx, -1
    je .one
    call pj_close
.one:
    mov ecx, [L(0)]
    call pj_close
.r:
    ENDF

; loop pj_l ditulis ulang di daftar baru
FUNC pj_make, 16
    mov eax, dword [g_nvars]
    mov [pj_v0], eax
    mov esi, PJ_VARS
.var:
    mov eax, dword [g_nvars]
    inc dword [g_nvars]
    VARP rdx, eax
    ZERO8 rdx
    ZERO8 rdx + 8
    ZERO8 rdx + 16
    ZERO8 rdx + 24
    mov word [rdx + VR_TYPE], TY_INT
    mov eax, [pj_tok]
    mov [rdx + VR_TOK], eax
    mov eax, [pj_fn]
    mov [rdx + VR_FN], eax
    dec esi
    jnz .var
    mov dword [pj_how], 0
    STMT r12, [pj_l]
    mov eax, [r12 + S_PARTS]
    mov rcx, [g_roots]
    mov ecx, [rcx + rax * 4]
    call pj_node
    mov edx, eax
    xor ecx, ecx
    call pj_let
    mov ebx, 1
.zero:
    xor ecx, ecx
    call pj_int
    mov edx, eax
    mov ecx, ebx
    call pj_let
    inc ebx
    cmp ebx, PJ_VARS
    jb .zero
    cmp dword [pj_kf], 0
    je .pre
    ; yang udah lewat langsung dihitung dari awal range-nya
    mov ecx, [pj_ka]
    call pj_node
    mov esi, eax
    mov ecx, 1
    call pj_int
    mov r8d, eax
    mov edx, esi
    mov ecx, OP_SUB
    call pj_op
    mov edx, eax
    mov ecx, 1
    call pj_let
.pre:
    call pj_pre
    mov ecx, SK_IF
    xor edx, edx
    mov r8d, [pj_cond]
    call pj_put
    mov [L(0)], eax
    mov ecx, INT_MAX
    call pj_int
    mov r8d, eax
    mov ecx, SK_WHILE
    xor edx, edx
    call pj_put
    mov [L(4)], eax
    xor ecx, ecx
    call pj_int
    mov esi, eax
    xor ecx, ecx
    call pj_old
    mov edx, eax
    mov r8d, esi
    mov ecx, CMP_GT
    call pj_cmp
    mov r8d, eax
    mov ecx, SK_IF | 1 << 16
    xor edx, edx
    call pj_put
    mov [L(8)], eax
    ; n = paling dikit dari sisa sama jarak ke tiap batas
    xor ecx, ecx
    call pj_old
    mov edx, eax
    mov ecx, 2
    call pj_let
    xor esi, esi
.grd:
    cmp esi, [pj_ngrd]
    jae .grds
    mov ecx, esi
    call pj_near
    inc esi
    jmp .grd
.grds:
    call pj_long
    mov ebx, eax
    mov ecx, 1
    call pj_body
    mov ecx, ebx
    call pj_else
    mov ebx, eax
    call pj_shut
    mov ecx, 2
    call pj_old
    mov esi, eax
    xor ecx, ecx
    call pj_int
    mov r8d, eax
    mov edx, esi
    mov ecx, CMP_IS
    call pj_when
    mov [L(12)], eax
    ; sisanya dikit-dikit
    xor ecx, ecx
    call pj_old
    mov edx, eax
    mov ecx, 2
    call pj_let
    mov ecx, 2
    call pj_old
    mov esi, eax
    mov ecx, PJ_TAIL
    call pj_int
    mov r8d, eax
    mov edx, esi
    mov ecx, CMP_GT
    call pj_cmp
    mov r8d, eax
    mov ecx, SK_IF
    xor edx, edx
    call pj_put
    mov edi, eax
    mov ecx, PJ_TAIL
    call pj_int
    mov edx, eax
    mov ecx, 2
    call pj_let
    mov ecx, edi
    call pj_close
    xor ecx, ecx
    call pj_body
    mov ecx, [L(12)]
    call pj_close
    mov ecx, ebx
    call pj_close
    ; yang udah + n, sisa - n
    mov esi, 1
    mov edi, OP_ADD
.count:
    mov ecx, 2
    call pj_old
    mov ebx, eax
    mov ecx, esi
    call pj_old
    mov edx, eax
    mov r8d, ebx
    mov ecx, edi
    call pj_op
    mov edx, eax
    mov ecx, esi
    call pj_let
    mov edi, OP_SUB
    dec esi
    jns .count
    mov ecx, [L(4)]
    call pj_close
    mov ecx, [L(8)]
    call pj_close
    ; ga lolos: loop aslinya
    mov ecx, [L(0)]
    call pj_else
    mov [L(4)], eax
    mov ecx, [pj_l]
    mov edx, [pj_e]
    call pj_same
    mov ecx, [L(4)]
    call pj_close
    ENDF

; statement lama ecx..edx dipindah apa adanya, nomor-nomornya nanti dibenerin pj_swap
pj_same:
    cmp ecx, edx
    jae .r
    STMT r8, ecx
    mov eax, [pj_n]
    inc dword [pj_n]
    PNEW r9, eax
    mov r10, [pj_at]
    mov [r10 + rcx * 4], eax
    cmp ecx, [pj_l]
    je .kept
    mov r10, [pj_map]
    mov [r10 + rcx * 4], eax
.kept:
    mov r10d, S_SIZE
.w:
    sub r10d, 4
    mov eax, [r8 + r10]
    mov [r9 + r10], eax
    test r10d, r10d
    jnz .w
    inc ecx
    jmp pj_same
.r:
    ret

BSS
pj_fn   resd 1                  ; 1 + fungsi yang lagi diliat, 0 = program
pj_vn   resd 1                  ; variabel sebelum sama sesudah ditambah pj_cut
pj_vm   resd 1
CODE

; semua loop yang cocok dipotong
FUNC pj_cut
    mov eax, dword [g_nvars]
    mov [pj_vn], eax
    mov [pj_vm], eax
    mov dword [pj_used], 0
    mov dword [pj_fn], 0
    xor ebx, ebx
    xor r15d, r15d                  ; ujung fungsinya
.l:
    cmp ebx, dword [g_nstmt]
    jae .end
    cmp ebx, r15d
    jne .in
    mov dword [pj_fn], 0
.in:
    STMT r12, ebx
    movzx eax, word [r12 + S_KIND]
    cmp eax, SK_DEF
    je .def
    cmp eax, SK_FOR
    jne .same
    cmp dword [pj_used], PJ_MOST
    jae .same
    mov ecx, ebx
    call pj_look
    test eax, eax
    jz .same
    cmp dword [pj_used], 0
    jne .room
    call pj_room
    ; yang di atasnya belum disalin
    mov dword [pj_l], -1
    xor ecx, ecx
    mov edx, ebx
    call pj_same
    mov [pj_l], ebx
.room:
    inc dword [pj_used]
    mov rcx, [pj_map]
    mov eax, [pj_n]
    mov [rcx + rbx * 4], eax
    call pj_make
    mov ebx, [pj_e]
    jmp .l
.def:
    mov eax, [r12 + S_VAR]
    inc eax
    mov [pj_fn], eax
    mov r15d, [r12 + S_PIECES]
.same:
    mov edx, ebx
    inc ebx
    cmp dword [pj_used], 0
    je .l
    mov dword [pj_l], -1
    mov ecx, edx
    inc edx
    call pj_same
    jmp .l
.end:
    cmp dword [pj_used], 0
    je .r
    mov eax, dword [g_nvars]
    mov [pj_vm], eax
    call pj_swap
.r:
    ENDF

; tempat buat semuanya sekalian
FUNC pj_room
    mov edx, dword [g_nparts]
    shl edx, 4
    lea r8d, [edx + PJ_MOST * (PJ_NODES * 2 + 512) * V_SIZE]
    lea rcx, [g_parts]
    call rc_grow
    mov edx, dword [g_nroots]
    shl edx, 2
    lea r8d, [edx + PJ_MOST * PJ_EXTRA * 3 * 4]
    lea rcx, [g_roots]
    call rc_grow
    mov edx, dword [g_nvars]
    shl edx, 5
    lea r8d, [edx + (PJ_MOST * PJ_VARS + 16) * VR_SIZE]
    lea rcx, [g_vars]
    call rc_grow
    mov ecx, dword [g_nstmt]
    add ecx, PJ_MOST * PJ_EXTRA + 4
    shl ecx, 5
    call mem_alloc
    mov [pj_new], rax
    mov ecx, dword [g_nstmt]
    lea ecx, [ecx * 8 + 32]
    call mem_alloc
    mov [pj_at], rax
    mov ecx, dword [g_nstmt]
    lea rax, [rax + rcx * 4 + 16]
    mov [pj_map], rax
    mov dword [pj_n], 0
    ENDF

; daftar barunya dipake: semua nomor statement dibenerin
FUNC pj_swap
    mov r12, [pj_map]
    mov eax, dword [g_nstmt]
    mov ecx, [pj_n]
    mov [r12 + rax * 4], ecx
    xor esi, esi
.fix:
    cmp esi, dword [g_nstmt]
    jae .fixed
    mov rax, [pj_at]
    mov eax, [rax + rsi * 4]
    inc esi
    PNEW rbx, eax
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_IF
    je .end
    cmp eax, SK_GROUP
    je .end
    cmp eax, SK_DEF
    je .end
    cmp eax, SK_FOR
    je .loop
    cmp eax, SK_LOOPS
    je .loop
    cmp eax, SK_ELSE
    je .var
    cmp eax, SK_BREAK
    je .jump
    cmp eax, SK_CONTINUE
    jne .fix
.jump:
    lea rcx, [rbx + S_VAR]
    call .moved
    jmp .fix
.loop:
    ; takedata: 1 + statementnya
    mov eax, [rbx + S_MODETOK]
    test eax, eax
    jz .end
    mov eax, [r12 + rax * 4 - 4]
    inc eax
    mov [rbx + S_MODETOK], eax
    jmp .end
.var:
    lea rcx, [rbx + S_VAR]
    call .moved
.end:
    lea rcx, [rbx + S_PIECES]
    call .moved
    jmp .fix
.fixed:
    ; variabel barunya ga pernah disentuh fungsi lain
    cmp qword [fb_bit], 0
    je .no_bit
    mov edx, [pj_vn]
    lea edx, [edx * 4 + 4]
    mov r8d, [pj_vm]
    lea r8d, [r8d * 4 + 4]
    lea rcx, [fb_bit]
    call rc_grow
.no_bit:
    ; panggilan sama fungsinya
    cmp qword [g_scall], 0
    je .fns
    mov ecx, [pj_n]
    lea ecx, [ecx * 4 + 16]
    call mem_alloc
    mov rdi, rax
    xor esi, esi
.sc:
    cmp esi, dword [g_nstmt]
    jae .scs
    mov rax, [g_scall]
    mov edx, [rax + rsi * 4]
    mov rax, [pj_at]
    mov eax, [rax + rsi * 4]
    mov [rdi + rax * 4], edx
    inc esi
    jmp .sc
.scs:
    mov [g_scall], rdi
    xor esi, esi
.call:
    cmp esi, [g_ncalls]
    jae .fns
    mov ecx, esi
    shl rcx, 4
    add rcx, [g_calls]
    call .moved
    inc esi
    jmp .call
.fns:
    xor esi, esi
.fn:
    cmp esi, dword [g_nfn]
    jae .swap
    FNP rcx, esi
    add rcx, FN_STMT
    call .moved
    inc esi
    jmp .fn
.swap:
    mov rax, [pj_new]
    mov [g_stmts], rax
    mov eax, [pj_n]
    mov dword [g_nstmt], eax
    ENDF
.moved:
    mov eax, [rcx]
    mov eax, [r12 + rax * 4]
    mov [rcx], eax
    ret

; variabel ecx punya fungsi r12? z kalo iya. yang ditambah pj_cut ga nyambung sama variabel fungsi lainnya
pj_mine:
    cmp ecx, [r12 + FN_VLO]
    jb .no
    cmp ecx, [r12 + FN_VHI]
    jb .yes
    cmp ecx, [pj_vn]
    jb .no
    cmp ecx, [pj_vm]
    jae .no
    push rax
    push rdx
    mov rax, r12
    sub rax, [g_fns]
    shr rax, 7
    inc eax
    VARP rdx, ecx
    cmp [rdx + VR_FN], eax
    pop rdx
    pop rax
    ret
.yes:
    cmp ecx, ecx
    ret
.no:
    cmp ecx, -1
    ret

; variabel berikutnya punya fungsi r12 sesudah esi -> esi, -1 = abis
pj_next:
    inc esi
    cmp esi, [r12 + FN_VHI]
    jb .r
    cmp esi, [pj_vn]
    jae .more
    mov esi, [pj_vn]
.more:
    cmp esi, [pj_vm]
    jae .end
    mov ecx, esi
    call pj_mine
    je .r
    inc esi
    jmp .more
.end:
    mov esi, -1
.r:
    ret

; ---- sisanya dibikin tanpa lompatan

BSS
pj_flat resd 1                  ; 1 = lagi ngebangun badan potongan yang penjaganya masih ada
CODE

; node eax sama edx isinya sama? eax = 1 kalo iya. baca array yang sama persis dihitung sama juga
FUNC pj_equal
    mov esi, eax
    mov edi, edx
    call same_val
    test eax, eax
    jnz .r
    mov eax, esi
    call strip
    mov rbx, rcx
    mov eax, edi
    call strip
    mov rdi, rcx
    cmp byte [rbx + N_OP], O_LOAD
    jne .r0
    cmp byte [rdi + N_OP], O_LOAD
    jne .r0
    mov eax, [rbx + N_B]
    cmp eax, [rdi + N_B]
    jne .r0
    mov eax, [rbx + N_C]
    cmp eax, [rdi + N_C]
    jne .r0
    mov eax, [rbx + N_D]
    cmp eax, [rdi + N_D]
    jne .r0
    mov eax, [rbx + N_A]
    mov edx, [rdi + N_A]
    test eax, eax
    jz .r0
    test edx, edx
    jz .r0
    call same_val
    jmp .r
.r0:
    xor eax, eax
.r:
    ENDF

; node eax isinya cuma 0 / 1? z kalo iya. eax tetep
pj_bit:
    ND rcx, eax
    cmp dword [rcx + N_LO], 0
    jne .r
    cmp dword [rcx + N_HI], 1
.r:
    ret

; edx (kondisi) milih r8d kalo benar, r9d kalo salah, dan salah satunya pilihan juga: dijadiin satu pilihan.
; eax = 0 kalo ga bisa, selain itu eax = kondisinya, edx sama r8d = pilihannya. eax = -1: nilainya langsung edx
FUNC pj_join, 32
    mov r12d, edx
    mov r13d, r8d
    mov r14d, r9d
    mov eax, r12d
    call pj_bit
    jne .no
    ; x + a atau x + b = x + (a atau b)
    mov eax, r13d
    call strip
    mov rsi, rcx
    mov eax, r14d
    call strip
    mov rdi, rcx
    cmp byte [rsi + N_OP], O_ADD
    jne .bits
    cmp byte [rdi + N_OP], O_ADD
    jne .bits
    mov eax, [rsi + N_A]
    mov edx, [rdi + N_A]
    call pj_equal
    test eax, eax
    jz .bits
    ; cuma kalo tambahannya 0 / 1
    mov eax, [rsi + N_B]
    call .small
    jne .bits
    mov eax, [rdi + N_B]
    call .small
    jne .bits
    mov eax, [rdi + N_A]
    mov [L(0)], eax
    mov r9d, [rdi + N_B]
    mov r8d, [rsi + N_B]
    MK O_SEL, r12d, r8d, r9d
    mov r8d, eax
    MK O_ADD, [L(0)], r8d, 0
    jmp .value
.bits:
    ; 1 atau b: c | b. 0 atau b: b dan bukan c
    cmp byte [rsi + N_OP], O_CONST
    jne .second
    mov eax, r14d
    call pj_bit
    jne .second
    cmp byte [rdi + N_OP], O_CONST
    je .second
    cmp dword [rsi + N_LO], 1
    je .or
    cmp dword [rsi + N_LO], 0
    jne .second
    MK O_CMP, r12d, r14d, 0, C_LT
    jmp .value
.or:
    MK O_OR, r12d, r14d, 0
    jmp .value
.second:
    ; pilihan di dalam lengan salah
    cmp byte [rdi + N_OP], O_SEL
    jne .first
    mov eax, [rdi + N_A]
    mov ebx, eax
    call pj_bit
    jne .first
    mov eax, r13d
    mov edx, [rdi + N_B]
    call pj_equal
    test eax, eax
    jz .second_c
    MK O_OR, r12d, ebx, 0
    mov edx, [rdi + N_B]
    mov r8d, [rdi + N_C]
    jmp .r
.second_c:
    mov eax, r13d
    mov edx, [rdi + N_C]
    call pj_equal
    test eax, eax
    jz .first
    MK O_CMP, r12d, ebx, 0, C_LT
    mov edx, [rdi + N_B]
    mov r8d, [rdi + N_C]
    jmp .r
.first:
    cmp byte [rsi + N_OP], O_SEL
    jne .no
    mov eax, [rsi + N_A]
    mov ebx, eax
    call pj_bit
    jne .no
    mov eax, r14d
    mov edx, [rsi + N_C]
    call pj_equal
    test eax, eax
    jz .first_b
    MK O_AND, r12d, ebx, 0
    mov edx, [rsi + N_B]
    mov r8d, [rsi + N_C]
    jmp .r
.first_b:
    mov eax, r14d
    mov edx, [rsi + N_B]
    call pj_equal
    test eax, eax
    jz .no
    MK O_CMP, r12d, ebx, 0, C_GT
    mov edx, [rsi + N_C]
    mov r8d, [rsi + N_B]
    jmp .r
.value:
    mov edx, eax
    mov eax, -1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; node eax isinya cuma 0 / 1 (angka juga boleh)? z kalo iya
.small:
    ND rcx, eax
    cmp dword [rcx + N_LO], 0
    jl .s_r
    cmp dword [rcx + N_HI], 1
    jg .s_r
    cmp eax, eax
.s_r:
    ret

; penjaga dan x <= y: x-nya diganti angka yang pasti kegedean kalo penjaganya salah. penjaga atau x <= y: y-nya
; yang diganti. jadi cukup satu perbandingan yang hasilnya jadi angka 0 / 1, sisanya cmov.
; ecx = O_AND / O_OR, edx sama r8d = nodenya -> eax = perbandingannya, 0 kalo ga bisa
FUNC pj_mix, 16
    mov r12d, ecx
    mov r13d, edx
    mov r14d, r8d
    call .try
    test eax, eax
    jnz .r
    xchg r13d, r14d
    call .try
.r:
    ENDF
; r13d = penjaga, r14d = perbandingan isi
.try:
    mov eax, r13d
    call pj_bit
    jne .no
    ND rbx, r14d
    cmp byte [rbx + N_OP], O_CMP
    jne .no
    movzx r15d, word [rbx + N_AUX]
    lea eax, [r15d - C_LT]
    cmp eax, C_GT - C_LT
    ja .no
    mov eax, [rbx + N_A]
    call .loaded
    jne .no
    mov esi, eax
    mov edi, edx
    mov eax, [rbx + N_B]
    call .loaded
    jne .no
    ; and: x sejauh-jauhnya dari y. or: y sejauh-jauhnya dari x, sama aja asal kiri kanannya dibalik
    cmp r12d, O_AND
    je .far
    mov eax, edi
    mov edx, esi
    ; x < y benar: y di atas semua x. x > y: di bawah semua x
    cmp r15d, C_LT
    je .up
    cmp r15d, C_LE
    je .use
    mov eax, edx
    cmp r15d, C_GE
    je .use
    jmp .down
.far:
    cmp r15d, C_GE
    je .down
    cmp r15d, C_GT
    je .down
    mov eax, edx
.up:
    cmp eax, INT_MAX
    je .no
    inc eax
    jmp .use
.down:
    cmp eax, INT_MIN
    je .no
    dec eax
.use:
    mov ecx, eax
    call mk_const
    mov ecx, [rbx + N_A]
    mov edx, [rbx + N_B]
    cmp r12d, O_AND
    jne .or
    mov [L(0) + 8], edx
    mov r9d, eax
    mov r8d, ecx
    MK O_SEL, r13d, r8d, r9d
    mov edx, eax
    mov r8d, [L(0) + 8]
    jmp .cmp
.or:
    mov [L(0) + 8], ecx
    mov r9d, edx
    mov r8d, eax
    MK O_SEL, r13d, r8d, r9d
    mov r8d, eax
    mov edx, [L(0) + 8]
.cmp:
    mov ecx, r15d
    shl ecx, 8
    or ecx, O_CMP
    xor r9d, r9d
    call mk
    ret
.no:
    xor eax, eax
    ret
; node eax isi array (atau udah dipilih kayak gini)? z kalo iya, eax..edx = yang mungkin kebaca. ini bukan
; jangkauan isinya: kalo penjaganya udah lewat, yang dibaca bisa sampah di luar array
.loaded:
    call strip
    cmp byte [rcx + N_OP], O_LOAD
    je .lo_el
    cmp byte [rcx + N_OP], O_SEL
    jne .lo_r
    ; penjaga ? isi : angka
    mov r8, rcx
    ND rcx, [r8 + N_B]
    ND r9, [r8 + N_C]
    cmp byte [r9 + N_OP], O_CONST
    je .lo_sel
    xchg rcx, r9
    cmp byte [r9 + N_OP], O_CONST
    jne .lo_r
.lo_sel:
    mov eax, [r9 + N_LO]
    push rax
    push rax
    mov rax, rcx
    sub rax, [ir]
    call strip
    pop r9
    pop r9
    cmp byte [rcx + N_OP], O_LOAD
    jne .lo_r
    push r9
    push r9
    call .lo_el
    pop r9
    pop r9
    cmp eax, r9d
    jle .lo_1
    mov eax, r9d
.lo_1:
    cmp edx, r9d
    jge .lo_2
    mov edx, r9d
.lo_2:
    cmp eax, eax
    ret
.lo_el:
    mov eax, [rcx + N_C]
    mov rdx, [av_range]
    mov edx, [rdx + rax * 8]
    push rdx
    push rdx
    mov ecx, eax
    call el_size
    pop rdx
    pop rdx
    lea ecx, [eax * 8]
    cmp eax, 4
    je .lo_full
    mov eax, 1
    shl eax, cl
    mov ecx, edx
    lea edx, [eax - 1]
    test ecx, ecx
    mov ecx, 0
    jns .lo_uns
    shr eax, 1
    lea edx, [eax - 1]
    mov ecx, eax
    neg ecx
.lo_uns:
    mov eax, ecx
    cmp eax, eax
.lo_r:
    ret
.lo_full:
    mov eax, INT_MIN
    mov edx, INT_MAX
    cmp eax, eax
    ret

; ---- isi array yang lagi ditunjuk dipegang di register

; if a[i] <= a[j]: .., i += 1 else: j += 1. index yang baru nunggu hasil perbandingan, bacanya nunggu index,
; perbandingan berikutnya nunggu bacanya: sekitar sepuluh siklus tiap elemen. jadi a[i] sama a[i + 1] dibawa
; ke putaran berikutnya, a[i + 2] dibaca sebelum ketauan kepake apa ga, terus tinggal dipilih.
; cuma buat potongan dari pj_body: semua elemen itu pasti ada (paling lewat dua dari ujung array)
%define PJ_AHEAD 2

; phi eax (udah dikupas) naik satu tiap putaran kalo kondisi apa? -> eax = kondisinya (0 = bukan gitu),
; edx = 1 kalo naiknya pas benar, 0 pas salah
FUNC pj_moves
    mov esi, eax
    ND rbx, eax
    cmp byte [rbx + N_OP], O_PHI
    jne .no
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    jne .no
    ND rcx, [rbx + N_A]
    mov eax, [rcx + N_C]
    test eax, eax
    jz .no
    ND rcx, eax
    mov eax, [rcx + N_A]
    call strip
    mov rbx, rcx
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_SEL
    je .sel
    cmp eax, O_ADD
    je .add
    cmp eax, O_SUB
    jne .no
    ; p + 1 - bit
    mov ecx, [rbx + N_A]
    call .one
    jne .no
    mov eax, [rbx + N_B]
    call pj_bit
    jne .no
    xor edx, edx
    jmp .r
.add:
    mov eax, [rbx + N_A]
    call strip
    mov edi, [rbx + N_B]
    cmp eax, esi
    je .add_go
    mov eax, [rbx + N_B]
    call strip
    mov edi, [rbx + N_A]
    cmp eax, esi
    jne .no
.add_go:
    mov eax, edi
    call pj_bit
    jne .no
    cmp byte [rcx + N_OP], O_CONST
    je .no
    mov edx, 1
    jmp .r
.sel:
    mov edi, 1
    mov ecx, [rbx + N_B]
    mov edx, [rbx + N_C]
    call .pair
    je .sel_r
    xor edi, edi
    mov ecx, [rbx + N_C]
    mov edx, [rbx + N_B]
    call .pair
    jne .no
.sel_r:
    mov eax, [rbx + N_A]
    mov edx, edi
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; ecx = p + 1, edx = p? z kalo iya
.pair:
    push rcx
    mov eax, edx
    call strip
    pop rcx
    cmp eax, esi
    jne .o_r
; ecx = p + 1? z kalo iya
.one:
    mov eax, ecx
    call strip
    cmp byte [rcx + N_OP], O_ADD
    jne .o_r
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .o_r
    cmp dword [rdx + N_LO], 1
    jne .o_r
    mov eax, [rcx + N_A]
    call strip
    cmp eax, esi
.o_r:
    ret

; loop (statement ecx, region sekarang, vx_mark..vx_end) dari pj_body: isi array yang ditunjuk dipegang.
; edx = 0: cuma ditanya ada ga -> eax
FUNC pj_hold, 48
    mov [L(0)], edx
    xor r12d, r12d
%ifndef CPU_X86                     ; registernya ga cukup
    mov eax, ecx
    STMT rcx, eax
    cmp word [rcx + S_KIND], SK_FOR
    jne .r
    test word [rcx + S_MODE], FOR_CUT
    jz .r
    mov esi, [vx_mark]
.l:
    call vstep
    je .r
    cmp byte [rbx + N_OP], O_LOAD
    jne .l
    test byte [rbx + N_FL], FL_VEC
    jz .int
    IS_FLT rbx
    jne .l
.int:
    mov eax, [rbx + N_RG]
    cmp eax, [rg_cur]
    jne .l
    mov eax, [rbx + N_A]
    test eax, eax
    jz .l
    call strip
    mov [L(4)], eax                 ; index
    call pj_moves
    test eax, eax
    jz .l
    mov [L(8)], eax                 ; kondisinya
    mov [L(12)], edx
    ND rcx, eax
    mov ecx, [rcx + N_RG]
    cmp ecx, [rg_cur]
    jne .l
    ; arraynya ga boleh berubah di loop ini
    mov [L(16)], esi
    mov r13d, [rbx + N_C]
    mov esi, [vx_mark]
.f:
    call vstep
    je .f_ok
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_INPUT
    je .f_no
    cmp eax, O_FILL
    je .f_mem
    cmp eax, O_STORE
    jne .f
.f_mem:
    cmp [rbx + N_C], r13d
    jne .f
.f_no:
    mov esi, [L(16)]
    jmp .l
.f_ok:
    inc r12d
    mov esi, [L(16)]
    cmp dword [L(0)], 0
    je .l
    mov dword [L(20)], PJ_AHEAD
.again:
    mov ecx, esi
    call .one
    mov esi, eax
    dec dword [L(20)]
    jnz .again
    mov esi, [L(16)]
    jmp .l
.r:
%endif
    mov eax, r12d
    ENDF
%ifndef CPU_X86
; ld ecx jadi phi -> eax = ld elemen sesudahnya
.one:
    mov [L(24) + 8], ecx
    ND rbx, ecx
    ; isi awalnya, sebelum loopnya. indexnya pasti di dalam array
    push qword [rg_cur]
    push qword [ins_at]
    mov eax, [rg_cur]
    add rax, [ir]
    mov eax, [rax + RG_PAR]
    mov [rg_cur], eax
    mov ecx, [vx_mark]
    call before_loop
    mov [ins_at], eax
    ND rcx, [L(4) + 24]
    ND rcx, [rcx + N_A]
    mov r14d, [rcx + N_A]
    mov ecx, [rbx + N_D]
    call mk_const
    mov r8d, eax
    MK O_ADD, r14d, r8d, 0
    mov ecx, eax
    mov r13d, [rbx + N_C]
    VARP rax, r13d
    mov edx, 1
    mov r8d, [rax + VR_ALEN]
    call mk_pi_range
    mov r14d, eax
    MK O_LOAD, r14d, 0, r13d
    mov r14d, eax
    pop rcx
    mov [ins_at], ecx
    pop rcx
    mov [rg_cur], ecx
    mov eax, [ins_at]
    mov [L(28) + 8], eax
    ND rax, [vx_mark]
    mov eax, [rax + N_NEXT]
    mov [ins_at], eax
    mov ecx, r14d
    call phi_head
    mov r13d, eax
    mov ecx, [rbx + N_LO]
    mov [rdx + N_LO], ecx
    mov ecx, [rbx + N_HI]
    mov [rdx + N_HI], ecx
    ; elemen sesudahnya dibaca di tempat yang sama
    mov eax, [L(24) + 8]
    mov [ins_at], eax
    mov ecx, O_LOAD
    call nd_new
    mov r14d, edx
    mov ecx, [rbx + N_A]
    mov [rax + N_A], ecx
    mov ecx, [rbx + N_B]
    mov [rax + N_B], ecx
    mov ecx, [rbx + N_C]
    mov [rax + N_C], ecx
    mov ecx, [rbx + N_D]
    inc ecx
    mov [rax + N_D], ecx
    mov ecx, [rbx + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, [rbx + N_HI]
    mov [rax + N_HI], ecx
    movzx ecx, byte [rbx + N_FL]
    mov [rax + N_FL], cl
    ; milihnya langsung sesudah yang lama terakhir kepake: flag perbandingannya masih ada
    mov ecx, [L(24) + 8]
    mov edx, [L(8) + 8]
    call pj_last
    mov [ins_at], eax
    mov ecx, O_SEL
    call nd_new
    mov ecx, [L(8) + 8]
    mov [rax + N_A], ecx
    mov ecx, r14d
    mov r8d, r13d
    cmp dword [L(12) + 8], 0
    jne .arms
    xchg rcx, r8
.arms:
    mov [rax + N_B], ecx
    mov [rax + N_C], r8d
    mov ecx, [rbx + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, [rbx + N_HI]
    mov [rax + N_HI], ecx
    movzx ecx, byte [rbx + N_FL]
    mov [rax + N_FL], cl
    mov ecx, edx
    mov eax, [L(28) + 8]
    mov [ins_at], eax
    ; ld-nya jadi phi itu
    mov byte [rbx + N_OP], O_PI
    mov [rbx + N_A], r13d
    xor eax, eax
    mov [rbx + N_B], eax
    mov [rbx + N_C], eax
    mov [rbx + N_D], eax
    mov [rbx + N_AUX], ax
    mov edx, r13d
    mov r8d, [vx_end]
    call arg_new
    mov eax, r14d
    ret
%endif

; tempat sesudah node ecx terakhir kepake di loop region sekarang, dan sesudah node edx -> eax
FUNC pj_last
    mov r13d, ecx
    mov r14d, edx
    mov r15d, edx
    xor edi, edi                    ; udah lewat node edx?
    mov esi, [vx_mark]
.l:
    call vstep
    je .done
    cmp esi, r14d
    jne .use
    inc edi
.use:
    cmp byte [rbx + N_OP], O_ARG
    je .l
    test edi, edi
    jz .l
    xor r12d, r12d
.op:
    call ho_operand
    jz .l
    call strip
    cmp eax, r13d
    jne .op
    ; dipakenya di dalam if: ditaruh di ujung aja
    mov r15d, esi
    mov eax, [rbx + N_RG]
    cmp eax, [rg_cur]
    je .l
    mov eax, [vx_cmp]
    jmp .r
.done:
    ND rax, r15d
    mov eax, [rax + N_NEXT]
.r:
    ENDF
