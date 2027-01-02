; if yang isinya cuma hitungan pendek ga perlu lompat: dua cabangnya dihitung semua,
; hasilnya dipilih pakai cmov. cabang yang susah ditebak cpu jadi ga ada harganya.

%define IFC_MAX 10
%define IFC_FLAT 40             ; di potongan dari potong.asm
%define IFJ_MAX 5
%define IFJ_BODY 4
%define IFK_MAX 4

BSS
ifc_cost resd 1
ifj_all  resd 1         ; 1 = loopnya (bakal) simd, isi if gabungan boleh mahal
ifc_n    resd 1         ; simpanan ke array di dalam if-nya
ifc_both resd 1         ; 1 = satu di tiap cabang, elemennya sama
ifc_st   resb 4 * 24    ; node, cabang (1 = else), nilai lama, jangkauan
ifk_n    resd 2         ; cek index di tiap cabang
ifk_tab  resd 2 * IFK_MAX
CODE

; ongkos kondisi ecx (node program) kalo dihitung terus, kepake apa ga. yang mahal: 100
FUNC if_cheap
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_AND
    je .and
    cmp eax, VK_OR
    je .two
    cmp eax, VK_CMP
    je .two
    cmp eax, VK_EXPR
    je .expr
    cmp eax, VK_STR
    je .no
    cmp eax, VK_CALL
    je .no
    xor eax, eax
    cmp byte [rbx + V_KIND], VK_VAR
    jne .r
    mov ecx, [rbx + V_DATA]
    VARP rcx, ecx
    cmp word [rcx + VR_TYPE], TY_STR
    je .no
    jmp .r
.and:
    ; udah gabungan: yang kanan udah lolos sendiri
    cmp byte [rbx + V_NEG], 0
    je .two
    mov ecx, [rbx + V_DATA]
    call if_cheap
    jmp .r
.elem:
    mov ecx, [rbx + V_DATA]
    VARP rcx, ecx
    cmp word [rcx + VR_TYPE], TY_STR
    je .no
    mov ecx, [rbx + V_DATA + 4]
    call if_cheap
    add eax, 2
    jmp .r
.expr:
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_BAND
    jae .two
    cmp eax, OP_ADD
    je .two
    cmp eax, OP_SUB
    jne .no
.two:
    mov ecx, [rbx + V_DATA]
    call if_cheap
    mov esi, eax
    mov ecx, [rbx + V_DATA + 4]
    call if_cheap
    lea eax, [rax + rsi + 1]
    jmp .r
.no:
    mov eax, 100
.r:
    ENDF

; kondisi ecx kayaknya jarang bener? eax = 1 kalo iya: 'is' sama selain 0 / 1, atau sisa bagi 'is' apa pun
FUNC if_rare
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_AND
    je .two
    cmp eax, VK_OR
    je .two
    cmp eax, VK_CMP
    jne .no
    cmp byte [rbx + V_NEG], CMP_IS
    jne .no
    mov ecx, [rbx + V_DATA + 4]
    PART rcx, ecx
    mov eax, [rcx + V_DATA]
    cmp byte [rcx + V_KIND], VK_BOOL
    je .side
    cmp byte [rcx + V_KIND], VK_INT
    jne .yes
    cmp eax, 1
    ja .yes
.side:
    mov ecx, [rbx + V_DATA]
    PART rcx, ecx
    cmp byte [rcx + V_KIND], VK_EXPR
    jne .no
    cmp byte [rcx + V_NEG], OP_MOD
    jne .no
.yes:
    mov eax, 1
    jmp .r
.two:
    mov ecx, [rbx + V_DATA]
    call if_rare
    test eax, eax
    jnz .r
    mov ecx, [rbx + V_DATA + 4]
    call if_rare
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; if yang isinya cuma if lagi (dua-duanya tanpa else) = satu if pakai and, asal kondisi dalemnya murah.
; kalo kondisi luarnya jarang bener, yang di dalem mending tetep dilompatin.
; if dalemnya tetep ada, kondisinya jadi true. baris if dalem dititipin ke node and-nya buat pesan error
FUNC if_join
    ; tiap if paling banyak nambah dua node
    mov edx, dword [g_nparts]
    mov eax, dword [g_nstmt]
    lea r8d, [rdx + rax * 2 + 1]
    shl r8, 4
    shl rdx, 4
    lea rcx, [g_parts]
    call rc_grow
    mov ebx, dword [g_nstmt]
.l:
    ; dari bawah: yang paling dalem duluan
    dec ebx
    js .r
    STMT rsi, ebx
    cmp dword [rsi + S_KIND], SK_IF
    jne .l                          ; punya while (mode-nya 1) jangan disentuh
    lea ecx, [rbx + 1]
    mov r12d, [rsi + S_PIECES]
    cmp ecx, r12d
    jae .l
    STMT rdi, ecx
    cmp word [rdi + S_KIND], SK_IF
    jne .l
    cmp [rdi + S_PIECES], r12d
    jne .l
    call calls_in
    test eax, eax
    jnz .l
    mov ecx, ebx
    call calls_in
    test eax, eax
    jnz .l
    cmp r12d, dword [g_nstmt]
    jae .join
    STMT rax, r12d
    cmp word [rax + S_KIND], SK_ELSE
    jne .join
    cmp [rax + S_VAR], ebx
    je .l
.join:
    mov rdx, [g_roots]
    mov ecx, [rsi + S_PARTS]
    mov ecx, [rdx + rcx * 4]
    call if_rare
    test eax, eax
    jnz .l
    mov rdx, [g_roots]
    mov ecx, [rdi + S_PARTS]
    mov ecx, [rdx + rcx * 4]
    call if_cheap
    cmp eax, IFJ_MAX
    ja .l
    mov r8d, dword [g_nparts]
    add dword [g_nparts], 2
    PART rax, r8d
    mov ecx, [rdi + S_TOK]
    mov byte [rax + V_KIND], VK_AND
    mov byte [rax + V_NEG], 1
    mov byte [rax + V_TYPE], TY_BOOL
    mov byte [rax + V_BAD], 0
    mov [rax + V_TOK], ecx
    mov byte [rax + V_SIZE + V_KIND], VK_BOOL
    mov byte [rax + V_SIZE + V_NEG], 0
    mov byte [rax + V_SIZE + V_TYPE], TY_BOOL
    mov byte [rax + V_SIZE + V_BAD], 0
    mov [rax + V_SIZE + V_TOK], ecx
    mov dword [rax + V_SIZE + V_DATA], 1
    mov dword [rax + V_SIZE + V_DATA + 4], 0
    mov rdx, [g_roots]
    mov ecx, [rsi + S_PARTS]
    mov r9d, [rdx + rcx * 4]
    mov [rax + V_DATA], r9d
    mov [rdx + rcx * 4], r8d
    mov ecx, [rdi + S_PARTS]
    mov r9d, [rdx + rcx * 4]
    mov [rax + V_DATA + 4], r9d
    inc r8d
    mov [rdx + rcx * 4], r8d
    jmp .l
.r:
    ENDF

; and dari if_join (rbx): mulai dari sini barisnya baris if dalemnya
if_line:
    cmp byte [rbx + V_NEG], 0
    je .r
    mov eax, [rbx + V_TOK]
    shl rax, 4
    add rax, [g_tokens]
    mov eax, [rax + T_LINE]
    mov [bl_line], eax
.r:
    ret

; if a and b[i] < c: S1 else: S2, yang kanan cuma boleh dihitung kalo yang kiri lolos. kalo S1 sama S2 cuma
; beberapa simpanan dibangun jadi bertingkat:
;   if a: (if b[i] < c: S1 else: S2) else: S2
; if yang dalem tinggal milih nilai, jadi bisa dilebur if_flat. yang susah ditebak cpu itu yang dalem
%define IP_STMTS 4              ; paling banyak segini statement tiap cabang
%define IP_NODES 16             ; sama segini node di kondisinya
%define IP_LEAVES 4

BSS
ip_nleaf resd 1
ip_elem  resd 1                 ; 1 = kondisinya baca isi array
ip_slot  resd 1                 ; yang diisi di dalamnya, sama banyaknya
ip_nslot resd 1
ip_n     resd 1
ip_sure  resd 1                 ; 1 = kondisi berikutnya cuma penjaga (ip_guard)
ip_late  resd 1                 ; 1 = ada penjaga yang dilebur gara-gara loopnya belum diputusin
ip_twice resd 1                 ; 1 = unitnya udah pernah diulang gara-gara itu
ifj_vec  resd 1                 ; 1 = loopnya beneran simd, bukan cuma belum diputusin
; lanjutan: jenis, x, y, z. jenis 0: statement x..sebelum y. 1: kondisi kanannya node x, terus ke y / z
ip_tab   resd 4 * (IP_LEAVES + 2)
CODE

; kondisi ecx boleh dibangun bertingkat? eax = banyak nodenya, 100 kalo ga boleh
FUNC ip_scan
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_AND
    je .two
    cmp eax, VK_OR
    je .two
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_EXPR
    je .expr
    cmp eax, VK_CMP
    je .cmp
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_INT
    je .one
    cmp eax, VK_BOOL
    je .one
    cmp eax, VK_FLT
    je .one
.no:
    mov eax, 100
    jmp .r
.var:
    call .text
    je .no
.one:
    mov eax, 1
    jmp .r
.elem:
    call .text
    je .no
    mov dword [ip_elem], 1
    mov ecx, [rbx + V_DATA + 4]
    call ip_scan
    inc eax
    jmp .cap
.expr:
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_MUL
    ja .no
    jmp .pair
.cmp:
    inc dword [ip_nleaf]
    jmp .pair
.two:
    cmp dword [ip_nleaf], IP_LEAVES
    ja .no
.pair:
    mov ecx, [rbx + V_DATA]
    call ip_scan
    mov esi, eax
    mov ecx, [rbx + V_DATA + 4]
    call ip_scan
    lea eax, [rax + rsi + 1]
.cap:
    cmp eax, 100
    jbe .r
    mov eax, 100
.r:
    ENDF
; variabel / array di node rbx isinya teks? z kalo iya
.text:
    mov ecx, [rbx + V_DATA]
    VARP rcx, ecx
    cmp word [rcx + VR_TYPE], TY_STR
    ret

; statement ecx..sebelum edx cuma simpanan angka, dan ga kebanyakan? eax = 1 kalo iya
FUNC ip_body
    mov ebx, ecx
    mov edi, edx
    xor r12d, r12d
.l:
    cmp ebx, edi
    jae .yes
    STMT rsi, ebx
    mov ecx, ebx
    inc ebx
    call calls_in
    test eax, eax
    jnz .no
    cmp dword [rsi + S_KIND], SK_IF
    je .if
    movzx eax, word [rsi + S_KIND]
    cmp eax, SK_ASSIGN
    je .set
    cmp eax, SK_ASET
    jne .no
.set:
    mov ecx, [rsi + S_VAR]
    VARP rcx, ecx
    cmp word [rcx + VR_TYPE], TY_STR
    je .no
    inc r12d
    cmp r12d, IP_STMTS
    jbe .l
.no:
    xor eax, eax
    jmp .r
.if:
    ; sisa if_join: kondisinya udah pindah ke if di luarnya
    mov eax, [rsi + S_PARTS]
    mov rdx, [g_roots]
    PART rcx, [rdx + rax * 4]
    cmp byte [rcx + V_KIND], VK_BOOL
    jne .no
    cmp dword [rcx + V_DATA], 1
    je .l
    jmp .no
.yes:
    mov eax, 1
.r:
    ENDF

; kondisi ecx bentuknya 'i < n and a[i] > x', yang kiri cuma ngejaga i-nya? eax = 1 kalo iya. yang kiri hampir selalu
; benar, jadi mending dilompatin kayak biasa daripada hasilnya ikut ditunggu
FUNC ip_guard
    PART rbx, ecx
    cmp word [rbx + V_KIND], VK_AND
    jne .no
    PART rsi, [rbx + V_DATA]
    cmp byte [rsi + V_KIND], VK_CMP
    jne .no
    cmp byte [rsi + V_TYPE], TY_FLOAT
    je .no
    mov ecx, [rsi + V_DATA]
    call wh_flat
    jnz .no
    mov ecx, [rsi + V_DATA + 4]
    call wh_flat
    jnz .no
    mov edi, [rbx + V_DATA]
    mov ecx, [rbx + V_DATA + 4]
    xor edx, edx
    call .reads
    cmp dword [ifj_all], 0
    je .r
    ; mau jadi simd: ga boleh ada lompatan
    cmp dword [ifj_vec], 0
    jne .no
    or [ip_late], eax
.no:
    xor eax, eax
.r:
    ENDF
; ekspresi ecx (edx = 1: di dalam index) baca array yang indexnya nyebut variabel yang ada di edi? eax = 1 kalo iya
.reads:
    push rbx
    push rsi
    mov esi, edx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_ELEM
    je .rd_elem
    cmp eax, VK_VAR
    je .rd_var
    cmp eax, VK_EXPR
    je .rd_two
    cmp eax, VK_CMP
    je .rd_two
    cmp eax, VK_AND
    je .rd_two
    cmp eax, VK_OR
    jne .rd_no
.rd_two:
    mov ecx, [rbx + V_DATA]
    mov edx, esi
    call .reads
    test eax, eax
    jnz .rd_r
    mov ecx, [rbx + V_DATA + 4]
    mov edx, esi
    call .reads
    jmp .rd_r
.rd_elem:
    mov ecx, [rbx + V_DATA + 4]
    mov edx, 1
    call .reads
    jmp .rd_r
.rd_var:
    test esi, esi
    jz .rd_no
    mov ecx, edi
    mov edx, [rbx + V_DATA]
    call .names
    jmp .rd_r
.rd_no:
    xor eax, eax
.rd_r:
    pop rsi
    pop rbx
    ret
; ekspresi polos ecx nyebut variabel edx? eax = 1 kalo iya
.names:
    push rbx
    push rsi
    mov esi, edx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_VAR
    je .nm_var
    cmp eax, VK_EXPR
    je .nm_two
    cmp eax, VK_CMP
    jne .rd_no
.nm_two:
    mov ecx, [rbx + V_DATA]
    mov edx, esi
    call .names
    test eax, eax
    jnz .rd_r
    mov ecx, [rbx + V_DATA + 4]
    mov edx, esi
    call .names
    jmp .rd_r
.nm_var:
    cmp [rbx + V_DATA], esi
    jne .rd_no
    mov eax, 1
    jmp .rd_r

; lanjutan baru: edx, r8d, r9d = isinya, ecx = jenisnya -> eax = nomornya
ip_new:
    mov eax, [ip_n]
    inc dword [ip_n]
    push rax
    shl eax, 4
    lea r10, [ip_tab]
    add r10, rax
    mov [r10], ecx
    mov [r10 + 4], edx
    mov [r10 + 8], r8d
    mov [r10 + 12], r9d
    pop rax
    ret

; if di statement ecx, cabang benarnya sampai edx, semuanya sampai r8d. eax = 1 kalo jadi dibangun bertingkat
FUNC ip_try, 8
    mov r12d, ecx
    mov r13d, edx
    mov r14d, r8d
    mov dword [ip_nleaf], 0
    mov dword [ip_elem], 0
    call calls_in
    test eax, eax
    jnz .no
    STMT rbx, r12d
    mov eax, [rbx + S_PARTS]
    mov rdx, [g_roots]
    mov ebx, [rdx + rax * 4]
    mov ecx, ebx
    call ip_scan
    cmp eax, IP_NODES
    ja .no
    cmp dword [ip_nleaf], IP_LEAVES
    ja .no
    cmp dword [ip_elem], 0
    je .no
    lea ecx, [r12d + 1]
    mov edx, r13d
    call ip_body
    test eax, eax
    jz .no
    ; else-nya mulai sesudah statement else
    mov r15d, r13d
    cmp r13d, r14d
    jae .no_else
    inc r15d
    mov ecx, r15d
    mov edx, r14d
    call ip_body
    test eax, eax
    jz .no
.no_else:
    lea ecx, [r12d + 1]
    mov edx, r14d
    mov r8d, -1
    call scan_mod
    mov [ip_slot], eax
    mov [ip_nslot], edx
    mov dword [ip_n], 0
    xor ecx, ecx
    lea edx, [r12d + 1]
    mov r8d, r13d
    call ip_new
    mov esi, eax
    xor ecx, ecx
    mov edx, r15d
    mov r8d, r14d
    call ip_new
    mov r8d, eax
    mov edx, esi
    mov ecx, ebx
    call ip_cond
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; kondisi ecx: kalo benar lanjut ke edx, kalo salah ke r8d
FUNC ip_cond, 8
    mov eax, [ip_sure]
    mov [L(4)], eax
    mov dword [ip_sure], 0
    mov ebx, ecx
    mov esi, edx
    mov edi, r8d
    PART rax, ecx
    movzx r12d, byte [rax + V_KIND]
    cmp r12d, VK_AND
    je .pair
    cmp r12d, VK_OR
    jne .leaf
.pair:
    call ip_guard
    mov [L(4)], eax
    test eax, eax
    jnz .apart
    mov ecx, ebx
    mov edx, 1
    call cond_cost
    cmp eax, 12
    jbe .leaf
.apart:
    mov ecx, 1
    mov edx, ebx
    mov r8d, esi
    mov r9d, edi
    call ip_new
    PART rcx, ebx
    mov ecx, [rcx + V_DATA]
    mov edx, eax
    mov r8d, edi
    cmp r12d, VK_AND
    je .left
    mov edx, esi
    mov r8d, eax
.left:
    mov eax, [L(4)]
    mov [ip_sure], eax
    call ip_cond
    jmp .r
.leaf:
    mov eax, [bl_line]
    mov [L(0)], eax
    mov ecx, ebx
    call b_cond
    mov ecx, eax
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .branch
    cmp dword [rax + N_LO], 0
    jne .known
    mov esi, edi
.known:
    mov ecx, esi
    call .go
    jmp .r
.branch:
    mov edx, [ip_nslot]
    mov r8d, [ip_slot]
    call b_if
    cmp dword [L(4)], 0
    je .plain
    mov edx, IFH_YES
    call if_hint
.plain:
    mov ecx, esi
    call .go
    call b_else
    mov eax, [L(0)]
    mov [bl_line], eax
    mov ecx, edi
    call .go
    call b_endif
.r:
    ENDF
; jalanin lanjutan ecx
.go:
    shl ecx, 4
    lea rax, [ip_tab]
    add rax, rcx
    mov ecx, [rax + 4]
    mov edx, [rax + 8]
    cmp dword [rax], 0
    jne .go_right
    cmp ecx, edx
    jae .go_r
    jmp b_range
.go_right:
    push rbx
    mov r8d, [rax + 12]
    PART rbx, ecx
    push rdx
    push r8
    call if_line
    pop r8
    pop rdx
    mov ecx, [rbx + V_DATA + 4]
    call ip_cond
    pop rbx
.go_r:
    ret

; buang node rcx dari daftar
nd_unlink:
    mov eax, [rcx + N_PREV]
    mov edx, [rcx + N_NEXT]
    add rax, [ir]
    mov [rax + N_NEXT], edx
    mov edx, [rcx + N_PREV]
    mov eax, [rcx + N_NEXT]
    add rax, [ir]
    mov [rax + N_PREV], edx
    ret

; node eax pecahan? z kalo iya
flt_node:
    ND rcx, eax
    IS_FLT rcx
    ret

; node eax sama edx pasti sama isinya? eax = 1 kalo iya. yang satu di cabang benar, yang satu di cabang salah,
; jadi hitungan yang kembar nodenya bisa beda
FUNC same_val
    push rdx
    push rdx
    call strip
    mov esi, eax
    mov rbx, rcx
    pop rax
    pop rax
    call strip
    cmp eax, esi
    je .yes
    movzx eax, byte [rbx + N_OP]
    cmp al, [rcx + N_OP]
    jne .no
    mov edx, [rbx + N_LO]
    cmp eax, O_CONST
    je .const
    cmp eax, O_ADD
    jb .no
    cmp eax, O_MUL
    ja .no
    mov rdi, rcx
    mov eax, [rbx + N_A]
    mov edx, [rdi + N_A]
    call same_val
    test eax, eax
    jz .r
    mov eax, [rbx + N_B]
    mov edx, [rdi + N_B]
    call same_val
    jmp .r
.const:
    cmp edx, [rcx + N_LO]
    je .yes
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF

; cek index di if (marker ecx, endif edx): kalo dua cabangnya ngecek yang sama persis, cukup sekali di luar.
; eax = 0 kalo ada yang beda, atau ga ada cek sama sekali
FUNC if_checks
    mov r12d, edx
    xor r13d, r13d                  ; 1 = lagi di else
    lea rdi, [ifk_n]
    mov dword [rdi], 0
    mov dword [rdi + 4], 0
    mov ebx, ecx
.l:
    add rbx, [ir]
    mov ebx, [rbx + N_NEXT]
    cmp ebx, r12d
    je .listed
    ND rcx, ebx
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_ELSE
    jne .chk
    mov r13d, 1
    jmp .l
.chk:
    cmp eax, O_CHECK
    jne .l
    cmp word [rcx + N_AUX], 0
    jne .no
    mov eax, [rdi + r13 * 4]
    cmp eax, IFK_MAX
    jae .no
    inc dword [rdi + r13 * 4]
    lea eax, [rax + rax]
    add eax, r13d
    lea rdx, [ifk_tab]
    mov [rdx + rax * 4], ebx
    jmp .l
.listed:
    mov r12d, [rdi]
    cmp r12d, [rdi + 4]
    jne .no
    lea rsi, [ifk_tab]
.same:
    test r12d, r12d
    jz .yes
    ND rbx, [rsi]
    ND rcx, [rsi + 4]
    mov eax, [rbx + N_C]
    cmp eax, [rcx + N_C]
    jne .no
    mov eax, [rbx + N_A]
    mov edx, [rcx + N_A]
    call same_val
    test eax, eax
    jz .r
    add rsi, 8
    dec r12d
    jmp .same
.yes:
    mov eax, [rdi]
    jmp .r
.no:
    mov dword [rdi], 0
    xor eax, eax
.r:
    ENDF

; cek index ebx (alamat rbx) punya if yang lagi dilebur, kondisinya node edx. yang di cabang benar dipake terus,
; barisnya nyimpen dua-duanya. eax = 0 kalo node ini dibuang (yang di else)
if_check:
    mov ecx, [ifk_n]
    lea r8, [ifk_tab]
.l:
    mov eax, [r8 + 4]
    add rax, [ir]
    cmp rax, rbx
    je .drop
    mov r9d, [r8]
    add r9, [ir]
    add r8, 8
    cmp r9, rbx
    je .keep
    dec ecx
    jnz .l
.drop:
    xor eax, eax
    ret
.keep:
    mov eax, [rax + N_D]
    cmp eax, [rbx + N_D]
    je .one_line
    mov [rbx + N_HI], eax
    mov [rbx + N_B], edx
    mov word [rbx + N_AUX], 1
.one_line:
    mov eax, 1
    ret

; ongkos node rbx. eax >= 100 kalo ga boleh dihitung di luar cabangnya
node_cost:
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ARG
    je .zero
    cmp eax, O_CHECK
    je .check
    cmp eax, O_ELSE
    je .zero
    cmp eax, O_PI
    je .zero
    cmp eax, O_STORE
    je .store
    cmp eax, O_PUREEND
    ja .no
    cmp eax, O_FCONST
    jae .float
    cmp eax, O_MUL
    je .mul
    cmp eax, O_DIV
    je .div
    cmp eax, O_MOD
    je .div
    cmp eax, O_LOAD
    je .load
    cmp eax, O_PHI
    je .no
    cmp eax, O_GCD
    je .no
    mov eax, 1
    ret
.zero:
    xor eax, eax
    ret
.float:
    cmp eax, O_FDIV
    je .no
.mul:
    mov eax, 2
    ret
.check:
    cmp dword [ifk_n], 0
    je .no
    mov eax, 1
    ret
.store:
    ; milih pecahan tanpa lompat belum ada
    mov eax, [rbx + N_B]
    call flt_node
    je .no
    mov eax, 2
    ret
.div:
    mov eax, [rbx + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .no
    cmp dword [rax + N_LO], 0
    je .no
    mov eax, 5
    ret
.load:
    ; indexnya harus udah pasti aman tanpa ngandelin kondisi cabangnya
    mov ecx, [rbx + N_C]
    call is_win
    jnz .load_ok                    ; jendela teks: udah dicek buat semua putaran
    mov eax, [rbx + N_C]
    shl rax, 5
    add rax, [g_vars]
    mov edx, [rax + VR_ALEN]
    mov eax, [rbx + N_A]
    test eax, eax
    jz .load_ok
    ; udah dicek sebelum if-nya: aman juga
.load_pi:
    ND rcx, eax
    cmp byte [rcx + N_OP], O_PI
    jne .load_raw
    mov eax, [rcx + N_RG]
    add rax, [ir]
    cmp byte [rax + RG_OPEN], 0
    je .load_deep
    call .load_in
    jz .load_ok
.load_deep:
    mov eax, [rcx + N_A]
    jmp .load_pi
.load_raw:
    mov eax, [rcx + N_RG]
    add rax, [ir]
    cmp byte [rax + RG_OPEN], 0
    je .no
    call .load_in
    jnz .no
.load_ok:
    mov eax, 2
    ret
; index rcx + tambahannya pasti 1..edx? z kalo iya
.load_in:
    mov eax, [rcx + N_LO]
    add eax, [rbx + N_D]
    jo .li_no
    cmp eax, 1
    jl .li_r
    mov eax, [rcx + N_HI]
    add eax, [rbx + N_D]
    jo .li_no
    cmp eax, edx
    jg .li_r
    cmp eax, eax
.li_r:
    ret
.li_no:
    mov eax, 1
    test eax, eax
    ret
.no:
    mov eax, 100
    ret

; if (marker ecx, endif edx) yang isinya nyimpen ke array: boleh jadi simpan tanpa syarat kalo
; elemennya sama di dua cabang, atau nilai lamanya emang udah kebaca. eax = 0 kalo ga bisa
FUNC if_stores, 8
    mov r12d, ecx
    mov r13d, edx
    mov dword [ifc_n], 0
    mov dword [ifc_both], 0
    xor r14d, r14d                  ; 1 = lagi di else
    mov ebx, ecx
.l:
    add rbx, [ir]
    mov ebx, [rbx + N_NEXT]
    cmp ebx, r13d
    je .listed
    mov esi, ebx
    add rsi, [ir]
    movzx eax, byte [rsi + N_OP]
    cmp eax, O_ELSE
    je .else
    cmp eax, O_LOAD
    je .load
    cmp eax, O_STORE
    jne .l
    mov eax, [ifc_n]
    cmp eax, 4
    jae .no
    inc dword [ifc_n]
    imul eax, eax, 24
    lea rdx, [ifc_st]
    add rdx, rax
    mov [rdx], ebx
    mov [rdx + 4], r14d
    mov dword [rdx + 8], 0
    jmp .l
.else:
    mov r14d, 1
    jmp .l
.load:
    ; baca array yang barusan diisi di cabang yang sama: urutannya penting
    mov ecx, [ifc_n]
    lea rdx, [ifc_st]
.load_l:
    test ecx, ecx
    jz .l
    cmp [rdx + 4], r14d
    jne .load_n
    mov eax, [rdx]
    add rax, [ir]
    mov eax, [rax + N_C]
    cmp eax, [rsi + N_C]
    je .no
.load_n:
    add rdx, 24
    dec ecx
    jmp .load_l
.listed:
    mov r15d, [ifc_n]
    test r15d, r15d
    jz .yes
    ; dua cabang ngisi semua?
    lea rdi, [ifc_st]
    mov eax, r15d
    dec eax
    imul eax, eax, 24
    mov eax, [rdi + rax + 4]
    cmp eax, [rdi + 4]
    je .one_arm
    cmp r15d, 2
    jne .no
    mov esi, [rdi]
    add rsi, [ir]
    mov ebx, [rdi + 24]
    add rbx, [ir]
    call .same_el
    jne .no
    mov dword [ifc_both], 1
    mov eax, [rbx + N_B]
    mov [rdi + 8], eax
    mov ecx, [rsi + N_B]
    call .union
    jmp .yes
.one_arm:
    mov esi, [rdi]
    add rsi, [ir]
    ; tumpukan huruf: yang di atas isinya boleh apa aja, jadi selalu ditulis
    mov eax, [g_nv0]
    cmp [rsi + N_C], eax
    jb .old
    mov eax, [rsi + N_B]
    jmp .b_found
.old:
    ; cari yang baca elemen itu, mundur dari endif
    mov ebx, r13d
    mov dword [L(0)], 100
    mov dword [L(4)], 0             ; > 0 = lagi ngelewatin cabang benar if yang di luarnya
    xor r14d, r14d                  ; 0 = masih di dalam if, 1 = udah di luar, 2+ = di dalam if lain yang udah ditutup
.back:
    dec dword [L(0)]
    jz .no
    add rbx, [ir]
    mov ebx, [rbx + N_PREV]
    cmp ebx, r12d
    jne .b1
    mov r14d, 1
.b1:
    add rbx, [ir]
    movzx eax, byte [rbx + N_OP]
    test r14d, r14d
    jz .b_op
    ; kita di else nya if luar: cabang benarnya ga jalan, jadi isinya ga ngaruh
    cmp dword [L(4)], 0
    jne .b_skip
    cmp eax, O_ENDIF
    je .b_closed
    cmp eax, O_IF
    je .b_opened
    cmp eax, O_ELSE
    jne .b_op
    cmp r14d, 1
    jne .b_next
    mov dword [L(4)], 1
    jmp .b_next
.b_closed:
    inc r14d
    jmp .b_next
.b_opened:
    cmp r14d, 1
    je .b_next
    dec r14d
    jmp .b_next
.b_skip:
    cmp eax, O_ENDIF
    jne .b_skip_if
    inc dword [L(4)]
.b_skip_if:
    cmp eax, O_IF
    jne .b_next
    dec dword [L(4)]
    jmp .b_next
.b_op:
    cmp eax, O_LOAD
    je .b_load
    cmp eax, O_LOOP
    je .no
    cmp eax, O_FILL
    je .no
    cmp eax, O_INPUT                ; fungsi yang dipanggil bisa ngisi juga
    je .no
    cmp eax, O_END
    je .no
    cmp eax, O_STORE
    jne .b_next
    test r14d, r14d
    jz .b_next
    mov eax, [rbx + N_C]
    cmp eax, [rsi + N_C]
    jne .b_next
    ; elemen yang sama persis: isinya ya yang disimpan itu. index sama beda angka: ga ngaruh
    call .same_idx
    jne .no
    mov eax, [rsi + N_D]
    cmp eax, [rbx + N_D]
    jne .b_next
    mov eax, [rbx + N_RG]
    add rax, [ir]
    cmp byte [rax + RG_OPEN], 0
    je .no
    mov eax, [rbx + N_B]
    jmp .b_found
.b_next:
    sub rbx, [ir]
    cmp ebx, H_FIRST
    je .no
    jmp .back
.b_load:
    test r14d, r14d
    jz .b_same
    mov eax, [rbx + N_RG]
    add rax, [ir]
    cmp byte [rax + RG_OPEN], 0
    je .b_next
.b_same:
    call .same_el
    jne .b_next
    mov rax, rbx
    sub rax, [ir]
.b_found:
    mov [rdi + 8], eax
    mov ecx, [rsi + N_B]
    call .union
    add rdi, 24
    dec r15d
    jnz .one_arm
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; rsi, rbx = dua akses array. z kalo elemennya sama persis
.same_el:
    mov eax, [rsi + N_C]
    cmp eax, [rbx + N_C]
    jne .se_r
    mov eax, [rsi + N_D]
    cmp eax, [rbx + N_D]
    jne .se_r
.same_idx:
    mov eax, [rbx + N_A]
    test eax, eax
    jz .se_a
    call strip
.se_a:
    mov edx, eax
    mov eax, [rsi + N_A]
    test eax, eax
    jz .se_b
    push rdx
    call strip
    pop rdx
.se_b:
    cmp eax, edx
.se_r:
    ret
; jangkauan gabungan node eax sama ecx -> catatan rdi
.union:
    add rax, [ir]
    add rcx, [ir]
    mov edx, [rax + N_LO]
    cmp edx, [rcx + N_LO]
    jle .u1
    mov edx, [rcx + N_LO]
.u1:
    mov [rdi + 12], edx
    mov edx, [rax + N_HI]
    cmp edx, [rcx + N_HI]
    jge .u2
    mov edx, [rcx + N_HI]
.u2:
    mov [rdi + 16], edx
    ret

; simpanan yang tadi dicatat dipasang lagi tanpa syarat. ecx = kondisi if-nya
FUNC put_stores
    mov r12d, ecx
    lea rdi, [ifc_st]
    mov r13d, [ifc_n]
    cmp dword [ifc_both], 0
    je .l
    mov r13d, 1
.l:
    test r13d, r13d
    jz .r
    mov ebx, [rdi]
    add rbx, [ir]
    mov eax, [rdi + 12]
    mov [mk_lo], eax
    mov eax, [rdi + 16]
    mov [mk_hi], eax
    mov r8d, [rbx + N_B]
    mov r9d, [rdi + 8]
    cmp dword [rdi + 4], 0
    je .sel
    mov r8d, [rdi + 8]
    mov r9d, [rbx + N_B]
.sel:
    mov ecx, O_SEL
    mov edx, r12d
    call mk_r
    mov ecx, [rbx + N_A]
    mov edx, eax
    mov r8d, [rbx + N_C]
    mov r9d, [rbx + N_D]
    call store_new
    add rdi, 24
    dec r13d
    jmp .l
.r:
    ENDF

; h = h * h % m terus if ..: h = h * x % m: sisa baginya ngantri di belakang sisa bagi yang barusan, dan putaran
; berikutnya nunggu lagi hasilnya. kalo dihitung terus, antriannya dobel. mending lompat
BSS
ic_want  resd 1                 ; node yang dicari, 0 = phi loop punya slot ic_slot
ic_slot  resd 1
CODE
; hitungan node ecx butuh yang dicari? edx = sedalem apa. eax = 1 kalo iya
FUNC if_needs
    mov esi, edx
    mov eax, ecx
    call strip
    mov rbx, rcx
    cmp eax, [ic_want]
    je .yes
    movzx ecx, byte [rbx + N_OP]
    cmp ecx, O_PHI
    jne .deep
    cmp dword [ic_want], 0
    jne .no
    mov edx, [rbx + N_B]
    ND rax, edx
    cmp byte [rax + N_OP], O_LOOP
    jne .join
    ; N_D itu urutan di daftar variabel loopnya. loopnya masih kebuka, jadi daftarnya ada di framenya
    mov esi, [rbx + N_D]
    test esi, esi
    js .no
    mov rcx, [cf_top]
.frame:
    cmp rcx, [cf_stack]
    jbe .no
    cmp [rcx + CF_MARK], edx
    je .found
    sub rcx, CF_SIZE
    jmp .frame
.found:
    cmp esi, [rcx + CF_N]
    jae .no
    ND rax, [rcx + CF_SLOT]
    mov eax, [rax + rsi * 4]
    cmp eax, [ic_slot]
    jne .no
    jmp .yes
    ; gabungan dua cabang (putaran yang udah disalin): salah satunya aja cukup
.join:
    dec esi
    js .no
    mov ebx, [rbx + N_A]
.arg:
    test ebx, ebx
    jz .no
    ND rax, ebx
    mov ebx, [rax + N_C]
    mov ecx, [rax + N_A]
    mov edx, esi
    call if_needs
    test eax, eax
    jz .arg
.yes:
    mov eax, 1
    jmp .r
.deep:
    dec esi
    js .no
    cmp ecx, O_ADD
    je .two
    cmp ecx, O_SUB
    je .two
    cmp ecx, O_MUL
    je .two
    cmp ecx, O_DIV
    je .one
    cmp ecx, O_MOD
    jne .no
.one:
    mov ecx, [rbx + N_A]
    mov edx, esi
    call if_needs
    jmp .r
.two:
    mov ecx, [rbx + N_A]
    mov edx, esi
    call if_needs
    test eax, eax
    jnz .r
    mov ecx, [rbx + N_B]
    mov edx, esi
    call if_needs
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; slot edx: cabang benar ngasih node eax, cabang salah node ecx. eax = 1 kalo mending lompat
FUNC if_queue
    mov [ic_slot], edx
    mov ebx, ecx
    call strip
    mov esi, eax
    ; n = n * 10 + c, di cabang satunya n = 0: lompatannya mutus antrian perkaliannya
    mov edx, [rcx + N_OP]
    mov eax, ebx
    call strip
    mov ecx, [rcx + N_OP]
    cmp dl, O_CONST
    je .reset
    cmp cl, O_CONST
    jne .both
    mov eax, esi
.reset:
    call .times
    jz .no
    mov dword [ic_want], 0
    mov edx, 5
    call if_needs
    jmp .r
.both:
    ND rcx, esi
    call .big
    jne .no
    mov eax, ebx
    call strip
    mov ebx, eax
    call .big
    jne .no
    mov [ic_want], ebx
    mov ecx, esi
    mov edx, 4
    call if_needs
    test eax, eax
    jz .r
    ; di fungsi rekursif antriannya lewat panggilannya
    mov eax, [fu_id]
    test eax, eax
    jz .loop
    dec eax
    FNP rcx, eax
    test dword [rcx + FN_FLAG], FF_REC
    jz .loop
    mov ecx, [rg_cur]
.up:
    add rcx, [ir]
    cmp dword [rcx + RG_LOOP], 0
    jne .loop
    mov ecx, [rcx + RG_PAR]
    test ecx, ecx
    jnz .up
    mov eax, 1
    jmp .r
.loop:
    mov dword [ic_want], 0
    mov ecx, ebx
    mov edx, 4
    call if_needs
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; node eax = perkalian / sisa bagi, ditambah ini itu? nz kalo iya, ecx = perkaliannya
.times:
    mov edx, 4
.t_l:
    call strip
    movzx r8d, byte [rcx + N_OP]
    cmp r8d, O_MUL
    je .t_yes
    cmp r8d, O_MOD
    je .t_yes
    cmp r8d, O_ADD
    je .t_in
    cmp r8d, O_SUB
    jne .t_no
.t_in:
    dec edx
    jz .t_no
    push rdx
    push qword [rcx + N_B]
    mov eax, [rcx + N_A]
    call .t_l
    pop rax
    pop rdx
    jnz .t_r
    jmp .t_l
.t_no:
    xor eax, eax
    test eax, eax
    ret
.t_yes:
    mov ecx, eax
    test ecx, ecx
.t_r:
    ret
; node rcx bagi / sisa bagi? z kalo iya
.big:
    cmp byte [rcx + N_OP], O_MOD
    je .b_r
    cmp byte [rcx + N_OP], O_DIV
.b_r:
    ret

; if yang baru ditutup (frame rbx, endif esi) dilebur kalo murah. balik eax = 1 kalo jadi,
; framenya sekalian dibuang
FUNC if_flat, 16
    mov r14d, esi
    mov eax, [rbx + CF_EDGE]
    test eax, eax
    jz .no
    ND r12, eax                     ; nilai dari cabang benar
    mov eax, [r12 + EG_NEXT]
    test eax, eax
    jz .no
    ND r13, eax                     ; dari cabang salah
    cmp dword [r13 + EG_NEXT], 0
    jne .no
    mov eax, [rbx + CF_MARK]
    ND rdi, eax
    ; yang hampir pasti benar mending tetep lompatan
    cmp word [rdi + N_AUX], IFH_YES
    je .no
    mov [L(0)], rbx
    mov [L(8)], eax
    mov ecx, eax
    mov edx, r14d
    call if_checks
    mov dword [ifc_cost], 0
    ; gabungan if: syarat luarnya bisa aja jarang bener
    mov r15d, IFC_MAX
    cmp word [rdi + N_AUX], 1
    jne .limit
    cmp dword [ifj_all], 0
    jne .limit
    mov r15d, IFJ_BODY
.limit:
    cmp dword [pj_flat], 0
    je .limit_ok
    mov r15d, IFC_FLAT
.limit_ok:
    mov ebx, [rdi + N_NEXT]
.cost:
    cmp ebx, r14d
    je .cost_ok
    add rbx, [ir]
    call node_cost
    add eax, [ifc_cost]
    mov [ifc_cost], eax
    cmp eax, r15d
    ja .no_frame
    mov ebx, [rbx + N_NEXT]
    jmp .cost
.cost_ok:
    ; hasilnya ada yang pecahan?
    mov rbx, [L(0)]
    xor esi, esi
.kind:
    cmp esi, [rbx + CF_N]
    jae .kind_ok
    mov eax, [r12 + rsi * 4 + EG_VALS]
    mov ecx, [r13 + rsi * 4 + EG_VALS]
    inc esi
    test eax, eax
    jz .kind
    cmp eax, ecx
    je .kind
    call flt_node
    je .no_frame
    cmp dword [pj_flat], 0
    jne .kind
    mov eax, [r12 + rsi * 4 - 4 + EG_VALS]
    mov ecx, [r13 + rsi * 4 - 4 + EG_VALS]
    mov edx, [rbx + CF_SLOT]
    add rdx, [ir]
    mov edx, [rdx + rsi * 4 - 4]
    call if_queue
    test eax, eax
    jz .kind
    jmp .no_frame
.kind_ok:
    mov ecx, [L(8)]
    mov edx, r14d
    call if_stores
    test eax, eax
    jz .no_frame
    ; jangkauan hasil tiap variabel dicatat dulu, soalnya sebentar lagi fakta kondisinya ilang
    mov rbx, [L(0)]
    mov ecx, [rbx + CF_N]
    lea ecx, [ecx * 8 + 8]
    call ir_bytes
    mov rdi, rax
    xor esi, esi
.rng:
    cmp esi, [rbx + CF_N]
    jae .rng_ok
    mov ecx, [r12 + rsi * 4 + EG_VALS]
    mov edx, [r13 + rsi * 4 + EG_VALS]
    add rcx, [ir]
    add rdx, [ir]
    mov eax, [rcx + N_LO]
    cmp eax, [rdx + N_LO]
    jle .r1
    mov eax, [rdx + N_LO]
.r1:
    mov [rdi + rsi * 8], eax
    mov eax, [rcx + N_HI]
    cmp eax, [rdx + N_HI]
    jge .r2
    mov eax, [rdx + N_HI]
.r2:
    mov [rdi + rsi * 8 + 4], eax
    inc esi
    jmp .rng
.rng_ok:
    push rdi
    push rdi
    ; pindahin isinya ke region luar
    mov ecx, [L(8) + 16]
    add rcx, [ir]
    mov ebx, [rcx + N_NEXT]
    call nd_unlink
.move:
    cmp ebx, r14d
    je .moved
    add rbx, [ir]
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ARG
    je .drop
    cmp eax, O_ELSE
    je .drop
    cmp eax, O_STORE
    je .drop
    cmp eax, O_CHECK
    je .check
    mov ecx, [rg_cur]
    mov [rbx + N_RG], ecx
    call nd_rerange
    jmp .move_n
.check:
    mov ecx, [L(8) + 16]
    add rcx, [ir]
    mov edx, [rcx + N_A]
    call if_check
    test eax, eax
    jz .drop
    mov ecx, [rg_cur]
    mov [rbx + N_RG], ecx
    jmp .move_n
.drop:
    mov rcx, rbx
    call nd_unlink
.move_n:
    mov ebx, [rbx + N_NEXT]
    jmp .move
.moved:
    ND rcx, r14d
    mov ebx, [rcx + N_NEXT]
    call nd_unlink
    ; yang dibikin edge_keep adanya sesudah ENDIF: faktanya juga cuma berlaku di cabangnya
.late:
    cmp ebx, [ins_at]
    je .late_ok
    add rbx, [ir]
    mov ecx, [rg_cur]
    mov [rbx + N_RG], ecx
    call nd_rerange
    mov ebx, [rbx + N_NEXT]
    jmp .late
.late_ok:
    pop rdi
    pop rdi
    ; simpanannya duluan: milih nilainya bisa pake flag perbandingannya langsung, sebelum ketimpa tambah kurang
    mov ecx, [L(8)]
    add rcx, [ir]
    mov ecx, [rcx + N_A]
    call put_stores
    mov rbx, [L(0)]
    xor esi, esi
.sel:
    cmp esi, [rbx + CF_N]
    jae .done
    mov ecx, [r12 + rsi * 4 + EG_VALS]
    mov edx, [r13 + rsi * 4 + EG_VALS]
    test ecx, ecx
    jz .sel_n
    cmp ecx, edx
    je .put
    mov eax, [rdi + rsi * 8]
    mov [mk_lo], eax
    mov eax, [rdi + rsi * 8 + 4]
    mov [mk_hi], eax
    mov r8d, ecx
    mov r9d, edx
    mov ecx, [L(8)]
    add rcx, [ir]
    mov edx, [rcx + N_A]
    mov ecx, O_SEL
    call mk_r
    mov ecx, eax
.put:
    mov edx, [rbx + CF_SLOT]
    add rdx, [ir]
    mov edx, [rdx + rsi * 4]
    mov rax, [cur]
    mov [rax + rdx * 4], ecx
.sel_n:
    inc esi
    jmp .sel
.done:
    sub qword [cf_top], CF_SIZE
    mov eax, 1
    jmp .r
.no_frame:
.no:
    xor eax, eax
.r:
    ENDF

; jangkauan node rbx dihitung ulang dari operandnya (fakta dari kondisi ga berlaku lagi)
FUNC nd_rerange
    movzx r12d, byte [rbx + N_OP]
    mov r13, rbx
    mov esi, [rbx + N_A]
    add rsi, [ir]
    cmp r12d, O_PI
    jne .calc
    mov word [rbx + N_AUX], 0
    mov eax, [rsi + N_LO]
    mov [rbx + N_LO], eax
    mov [rbx + N_C], eax
    mov eax, [rsi + N_HI]
    mov [rbx + N_HI], eax
    mov [rbx + N_D], eax
    jmp .r
.calc:
    mov edi, [rbx + N_B]
    cmp r12d, O_LOAD
    jne .b
    xor edi, edi
.b:
    add rdi, [ir]
    mov r15d, [rbx + N_C]
    movzx ebx, word [rbx + N_AUX]
    call range_of
    mov eax, [rl]
    mov [r13 + N_LO], eax
    mov eax, [rh]
    mov [r13 + N_HI], eax
.r:
    ENDF
