; partisi (dasarnya quicksort): dua pencarian dari dua ujung, yang ketemu ditukar, diulang sampai ketemu di tengah.
;   while i <= j:
;     while a[i] < p: i += 1
;     while a[j] > p: j -= 1
;     if i <= j: tukar a[i] sama a[j], i += 1, j -= 1
; berentinya tiap pencarian ga bisa ditebak cpu, jadi waktunya abis buat salah tebak lompatan. di sini langkah-
; langkah awalnya dikerjain duluan sama satu node (kodenya di emit/x86p.asm) yang ngecek sekaligus banyak elemen.
; loop aslinya tetep ada di belakangnya: yang nyisa, sama semua yang bisa error, tetep dia yang ngerjain. jadi yang
; dikenali cuma perlu bener selama i < j. bentuk lain yang ikut kena:
;   - i sama j dimajuin sebelum dicari (while true ala do while), atau ga dimajuin sama sekali abis ditukar
;   - pencariannya dijaga (while i < j and .., while i <= akhir and ..)
;   - 'if i >= j: break' terus tukarnya di bawah, atau tukarnya punya else

%ifndef CPU_ARM64

; pasangan yang ditukar udah abis, terus i sama j ditaruh di mana:
%define PQ_FULL 0       ; di tempat berentinya, yang ketemu di tengah ikut 'ditukar'
%define PQ_STOP 1       ; sama, tapi yang ketemu di tengah dibiarin
%define PQ_HEAD 2       ; sesudah tukar terakhir, nyari ujungnya loop aslinya aja
%define PQ_MEET 3       ; pencariannya dijaga i < j, yang kiri duluan: ujungnya di tempat yang sama
%define PQ_MEER 4       ; yang kanan duluan
; abis ditukar i sama j ga dimajuin, yang ngelewatin pencarian berikutnya:
%define PQ_LAST 5       ; kayak PQ_HEAD
%define PQ_GLUE 6       ; kayak PQ_MEET
%define PQ_GLUR 7       ; kayak PQ_MEER

; perbandingan yang bikin pencariannya lanjut
%define PO_LT 0
%define PO_GT 1
%define PO_LE 2
%define PO_GE 3

; penjaga pencarian
%define PG_NO   0
%define PG_LT   1               ; i < j
%define PG_LE   2               ; i <= j
%define PG_FREE 3               ; batesnya tetap

BSS
pq_arr  resd 1                  ; arraynya, -1 = belum ketemu
pq_piv  resd 1                  ; pembandingnya (node ekspresi)
pq_tmp  resd 1                  ; variabel buat nukar
pq_n    resd 1                  ; udah berapa pencarian
; kiri, terus kanan
pq_var  resd 2                  ; variabelnya, -1 = belum ketemu
pq_op   resd 2                  ; PO_*
pq_grd  resd 2                  ; PG_*
pq_gx   resd 2                  ; penjaganya (node ekspresi)
pq_pre  resd 2                  ; 1 = dimajuin sebelum nyari
pq_post resd 2                  ; 1 = dimajuin abis ditukar
pq_used resd 1                  ; 1 = ada partisi di program ini
pq_ord  resd 1                  ; yang nyari duluan: 0 kiri, 1 kanan
CODE

; node ecx = perbandingan variabel edx sama sesuatu? eax = CMP_* dengan variabelnya di kiri (0 = bukan),
; edx = sesuatunya
pq_cmp:
    push rbx
    push rsi
    PART rbx, ecx
    xor eax, eax
    cmp byte [rbx + V_KIND], VK_CMP
    jne .r
    mov esi, edx
    PART rcx, [rbx + V_DATA]
    mov edx, [rbx + V_DATA + 4]
    movzx r8d, byte [rbx + V_NEG]
    cmp r8d, CMP_GE
    ja .r
    call .is_var
    je .got
    PART rcx, [rbx + V_DATA + 4]
    mov edx, [rbx + V_DATA]
    call .is_var
    jne .r
    call pq_turn
.got:
    mov eax, r8d
.r:
    pop rsi
    pop rbx
    ret
.is_var:
    cmp byte [rcx + V_KIND], VK_VAR
    jne .iv_r
    cmp [rcx + V_DATA], esi
.iv_r:
    ret

; CMP_* r8d kalo kiri kanannya dituker
pq_turn:
    cmp r8d, CMP_LT
    jb .r
    dec r8d
    xor r8d, 1
    inc r8d
.r:
    ret

; statement ecx = v = v + 1 atau v - 1? eax = 0 kiri (maju), 1 kanan (mundur), -1 bukan. edx = v
pq_inc:
    push rbx
    STMT rbx, ecx
    mov eax, -1
    cmp word [rbx + S_KIND], SK_ASSIGN
    jne .r
    cmp dword [rbx + S_NPARTS], 1
    jne .r
    mov edx, [rbx + S_VAR]
    mov ecx, [rbx + S_PARTS]
    mov r8, [g_roots]
    PART rbx, [r8 + rcx * 4]
    cmp byte [rbx + V_KIND], VK_EXPR
    jne .r
    PART rcx, [rbx + V_DATA]
    PART r8, [rbx + V_DATA + 4]
    movzx r9d, byte [rbx + V_NEG]
    cmp r9d, OP_ADD
    je .add
    cmp r9d, OP_SUB
    jne .r
    mov r9d, 1
    jmp .left
.add:
    xor r9d, r9d
    cmp byte [rcx + V_KIND], VK_INT
    jne .left
    xchg rcx, r8
.left:
    cmp byte [rcx + V_KIND], VK_VAR
    jne .r
    cmp [rcx + V_DATA], edx
    jne .r
    cmp byte [r8 + V_KIND], VK_INT
    jne .r
    mov ecx, [r8 + V_DATA]
    cmp ecx, 1
    je .got
    cmp ecx, -1
    jne .r
    xor r9d, 1
.got:
    mov eax, r9d
.r:
    pop rbx
    ret

; node ecx isinya tetap selama loop, dan ngitungnya duluan ga bisa error? z kalo iya
pq_free:
    push rbx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_INT
    je .r
    cmp eax, VK_FLT
    je .r
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_EXPR
    jne .r
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_NEG
    je .one
    cmp eax, OP_MUL
    ja .no
    mov ecx, [rbx + V_DATA + 4]
    call pq_free
    jne .r
.one:
    mov ecx, [rbx + V_DATA]
    pop rbx
    jmp pq_free
.var:
    mov ecx, [rbx + V_DATA]
    cmp ecx, [pq_var]
    je .no
    cmp ecx, [pq_var + 4]
    je .no
    cmp ecx, [pq_tmp]
    je .no
    VARP rax, ecx
    cmp word [rax + VR_TYPE], TY_STR
    je .no
    cmp eax, eax
    jmp .r
.no:
    test rsp, rsp
.r:
    pop rbx
    ret

; node ecx = elemen arraynya di variabel sisi edx? z kalo iya. arraynya boleh baru ketauan di sini
pq_elem:
    push rbx
    PART rbx, ecx
    cmp byte [rbx + V_KIND], VK_ELEM
    jne .r
    mov eax, [rbx + V_DATA]
    PART rcx, [rbx + V_DATA + 4]
    cmp byte [rcx + V_KIND], VK_VAR
    jne .r
    lea rbx, [pq_var]
    mov edx, [rbx + rdx * 4]
    cmp [rcx + V_DATA], edx
    jne .r
    cmp dword [pq_arr], -1
    je .new
    cmp eax, [pq_arr]
.r:
    pop rbx
    ret
.new:
    mov [pq_arr], eax
    cmp eax, eax
    jmp .r

; node ecx sama edx isinya persis sama? z kalo iya. yang ga bakal lolos pq_free ga usah bener
pq_same:
    push rbx
    push rsi
    PART rbx, ecx
    PART rsi, edx
    movzx eax, word [rbx + V_KIND]
    cmp ax, [rsi + V_KIND]
    jne .r
    and eax, 0xFF
    cmp eax, VK_EXPR
    je .two
    mov ecx, [rbx + V_DATA]
    cmp ecx, [rsi + V_DATA]
    jne .r
    cmp eax, VK_FLT
    jne .same
    mov ecx, [rbx + V_DATA + 4]
    cmp ecx, [rsi + V_DATA + 4]
    jmp .r
.same:
    cmp eax, eax
    jmp .r
.two:
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_NEG
    je .one
    cmp eax, OP_MUL
    ja .r
    mov ecx, [rbx + V_DATA + 4]
    mov edx, [rsi + V_DATA + 4]
    call pq_same
    jne .r
.one:
    mov ecx, [rbx + V_DATA]
    mov edx, [rsi + V_DATA]
    pop rsi
    pop rbx
    jmp pq_same
.r:
    pop rsi
    pop rbx
    ret

; statement ecx = pencarian (while elemen <banding> pembanding: maju)? dicatat. eax = 0 kalo bukan
FUNC pq_scan
    mov esi, ecx
    STMT rbx, ecx
    lea r14d, [ecx + 3]
    cmp dword [rbx + S_KIND], SK_WHILE
    jne .no
    cmp [rbx + S_PIECES], r14d
    jne .no
    add rbx, S_SIZE
    cmp dword [rbx + S_KIND], SK_IF | 1 << 16
    jne .no
    cmp [rbx + S_PIECES], r14d
    jne .no
    lea ecx, [esi + 2]
    call pq_inc
    cmp eax, -1
    je .no
    mov r12d, eax                   ; sisi
    lea rcx, [pq_op]
    cmp dword [rcx + r12 * 4], -1
    jne .no
    ; kalo udah dimajuin duluan harus variabel yang sama
    lea rcx, [pq_var]
    cmp dword [rcx + r12 * 4], -1
    je .side
    cmp [rcx + r12 * 4], edx
    jne .no
.side:
    mov [rcx + r12 * 4], edx
    cmp dword [pq_n], 0
    jne .second
    mov [pq_ord], r12d
.second:
    inc dword [pq_n]
    mov ecx, [rbx + S_PARTS]
    mov rax, [g_roots]
    mov ecx, [rax + rcx * 4]
    PART rbx, ecx
    cmp byte [rbx + V_KIND], VK_AND
    jne .test
    ; penjaganya boleh di kiri atau di kanan 'and'
    lea rcx, [pq_grd]
    mov dword [rcx + r12 * 4], PG_FREE
    mov r13d, [rbx + V_DATA + 4]
    mov ecx, [rbx + V_DATA]
    call .elem
    je .guard
    mov ecx, r13d
    mov r13d, [rbx + V_DATA]
    call .elem
    jne .no
.guard:
    lea rcx, [pq_gx]
    mov [rcx + r12 * 4], r13d
    jmp .found
.test:
    call .elem
    jne .no
.found:
    lea rcx, [pq_op]
    mov [rcx + r12 * 4], r15d
    mov eax, 1
    cmp dword [pq_piv], -1
    jne .same
    mov [pq_piv], edi
    jmp .r
.same:
    ; pembanding dua-duanya harus sama
    mov ecx, edi
    mov edx, [pq_piv]
    call pq_same
    mov eax, 1
    je .r
.no:
    xor eax, eax
.r:
    ENDF
; node ecx = elemen sisi r12d dibandingin sama sesuatu? z kalo iya, r15d = PO_*, edi = sesuatunya
.elem:
    PART rsi, ecx
    cmp byte [rsi + V_KIND], VK_CMP
    jne .e_r
    movzx r15d, byte [rsi + V_NEG]
    sub r15d, CMP_LT
    cmp r15d, CMP_GE - CMP_LT
    ja .e_r
    mov edi, [rsi + V_DATA + 4]
    mov ecx, [rsi + V_DATA]
    mov edx, r12d
    call pq_elem
    je .e_r
    xor r15d, 1
    mov edi, [rsi + V_DATA]
    mov ecx, [rsi + V_DATA + 4]
    mov edx, r12d
    call pq_elem
.e_r:
    ret

; penjaga pencarian sisi ecx bener selama i < j? pq_grd-nya dirapihin. eax = 0 kalo ga ketauan
FUNC pq_guard
    mov ebx, ecx
    lea rsi, [pq_grd]
    cmp dword [rsi + rbx * 4], PG_NO
    je .yes
    lea rdi, [pq_gx]
    mov r12d, [rdi + rbx * 4]
    ; dibandingin sama variabel satunya
    mov ecx, r12d
    mov edx, [pq_var]
    call pq_cmp
    test eax, eax
    jz .free
    PART rcx, edx
    cmp byte [rcx + V_KIND], VK_VAR
    jne .free
    mov edx, [pq_var + 4]
    cmp [rcx + V_DATA], edx
    jne .free
    mov ecx, PG_LT
    cmp eax, CMP_LT
    je .set
    mov ecx, PG_LE
    cmp eax, CMP_LE
    jne .no
.set:
    mov [rsi + rbx * 4], ecx
    jmp .yes
.free:
    ; batesnya tetap (variabelnya jangan yang di memori: isinya bakal diganti bentar): cukup dicek sekali buat posisi yang paling jauh
    lea rax, [pq_var]
    mov edx, [rax + rbx * 4]
    VARP rcx, edx
    cmp dword [rcx + VR_ALEN], 0
    jne .no
    mov ecx, r12d
    call pq_cmp
    sub eax, CMP_LT
    cmp eax, CMP_GE - CMP_LT
    ja .no
    and eax, 1
    cmp eax, ebx
    jne .no
    mov ecx, edx
    call pq_free
    jne .no
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; statement ecx = tmp = a[x], a[x] = a[y], a[y] = tmp? z kalo iya, tmp-nya ke pq_tmp
pq_swap:
    push rbx
    push rsi
    push rdi
    STMT rbx, ecx
    movzx eax, word [rbx + S_KIND]
    dec eax
    cmp eax, SK_ASSIGN - 1          ; DECL atau ASSIGN
    ja .no
    cmp dword [rbx + S_NPARTS], 1
    jne .r
    mov eax, [rbx + S_VAR]
    mov [pq_tmp], eax
    mov ecx, [rbx + S_PARTS]
    call pq_root
    mov edi, ecx
    xor esi, esi
    xor edx, edx
    call pq_elem
    je .side
    inc esi
    mov ecx, edi
    mov edx, esi
    call pq_elem
    jne .r
.side:
    ; esi = sisi yang diambil duluan
    add rbx, S_SIZE
    call .aset
    jne .r
    mov edx, esi
    xor edx, 1
    call pq_elem
    jne .r
    xor esi, 1
    add rbx, S_SIZE
    call .aset
    jne .r
    PART rcx, ecx
    cmp byte [rcx + V_KIND], VK_VAR
    jne .r
    mov eax, [rcx + V_DATA]
    cmp eax, [pq_tmp]
    jmp .r
.no:
    test rsp, rsp
.r:
    pop rdi
    pop rsi
    pop rbx
    ret
; statement rbx = isi elemen sisi esi? z kalo iya, ecx = isinya
.aset:
    cmp word [rbx + S_KIND], SK_ASET
    jne .as_r
    cmp dword [rbx + S_NPARTS], 2
    jne .as_r
    mov eax, [rbx + S_VAR]
    cmp eax, [pq_arr]
    jne .as_r
    mov ecx, [rbx + S_PARTS]
    call pq_root
    PART rcx, ecx
    cmp byte [rcx + V_KIND], VK_VAR
    jne .as_r
    lea rax, [pq_var]
    mov eax, [rax + rsi * 4]
    cmp [rcx + V_DATA], eax
    jne .as_r
    mov ecx, [rbx + S_PARTS]
    inc ecx
    call pq_root
    cmp eax, eax
.as_r:
    ret

; akar nomor ecx -> ecx = node ekspresinya
pq_root:
    mov rax, [g_roots]
    mov ecx, [rax + rcx * 4]
    ret

; tipenya cocok (int semua, atau elemennya pecahan), sama pembandingnya tetap? z kalo iya
pq_types:
    push rbx
    mov ecx, [pq_arr]
    VARP rax, ecx
    movzx ebx, word [rax + VR_TYPE]
    mov ecx, [pq_tmp]
    VARP rax, ecx
    cmp [rax + VR_TYPE], bx
    jne .r
    mov ecx, [pq_piv]
    call pq_free
    jne .r
    cmp ebx, TY_FLOAT
    je .r
    cmp ebx, TY_INT
    jne .r
    PART rax, [pq_piv]
    cmp byte [rax + V_TYPE], TY_INT
.r:
    pop rbx
    ret

; pembandingnya -> eax = node
pq_pivot:
    mov ecx, [pq_arr]
    VARP rax, ecx
    mov ecx, [pq_piv]
    cmp word [rax + VR_TYPE], TY_FLOAT
    je b_flt
    jmp b_expr

; semua catatan dikosongin
pq_reset:
    mov eax, -1
    mov [pq_arr], eax
    mov [pq_piv], eax
    mov [pq_tmp], eax
    mov [pq_var], eax
    mov [pq_var + 4], eax
    mov [pq_op], eax
    mov [pq_op + 4], eax
    xor eax, eax
    mov [pq_n], eax
    mov [pq_grd], eax
    mov [pq_grd + 4], eax
    mov [pq_pre], eax
    mov [pq_pre + 4], eax
    mov [pq_post], eax
    mov [pq_post + 4], eax
    ret

; loop di statement ecx = partisi? langkah-langkah awalnya dikerjain di sini
FUNC pq_try, 48
    cmp dword [sweep], 0
    jne .r
    mov esi, ecx
    mov [L(32)], ecx
    STMT rbx, ecx
    cmp dword [rbx + S_KIND], SK_WHILE
    jne .r
    mov r13d, [rbx + S_PIECES]      ; ujung loopnya
    lea eax, [esi + 12]             ; paling dikit: if, dua pencarian, if, tukar, sama dua langkah maju
    cmp eax, r13d
    ja .r
    add rbx, S_SIZE
    cmp dword [rbx + S_KIND], SK_IF | 1 << 16
    jne .r
    cmp [rbx + S_PIECES], r13d
    jne .r
    mov [L(0)], rbx                 ; if kondisi loopnya
    call pq_reset
    add esi, 2
    ; dua pencarian, boleh dimajuin dulu
.scans:
    STMT rbx, esi
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_LOOPS
    je .scan
    cmp eax, SK_IF
    je .found
    mov ecx, esi
    call pq_inc
    cmp eax, -1
    je .r
    lea rcx, [pq_var]
    cmp dword [rcx + rax * 4], -1
    jne .r
    mov [rcx + rax * 4], edx
    lea rcx, [pq_pre]
    mov dword [rcx + rax * 4], 1
    inc esi
    jmp .scans
.scan:
    mov ecx, esi
    call pq_scan
    test eax, eax
    jz .r
    add esi, 3
    jmp .scans
.found:
    cmp dword [pq_n], 2
    jne .r
    mov eax, [pq_pre]
    cmp eax, [pq_pre + 4]
    jne .r
    mov eax, [pq_var]
    cmp eax, [pq_var + 4]
    je .r
    ; if yang milih: ditukar kalo i <= j, atau keluar kalo engga
    cmp word [rbx + S_MODE], 0
    jne .r
    mov ecx, [rbx + S_PARTS]
    call .pair
    mov [L(8)], eax
    mov edi, [rbx + S_PIECES]
    lea r12d, [esi + 1]
    mov r14d, edi                   ; isi yang nukar: r12..r14, yang engga: r15..edi
    mov r15d, edi
    mov dword [L(12)], 1            ; 1 = kalo i > j ga ada yang dikerjain
    sub eax, CMP_LT
    cmp eax, CMP_GE - CMP_LT
    ja .r
    test eax, 1
    jnz .swap_else
    cmp edi, r13d
    je .swap
    ; ada else-nya
    call .else
    jne .r
    lea r15d, [edi + 1]
    mov edi, r13d
    mov dword [L(12)], 0
    jmp .swap
.swap_else:
    mov r15d, r12d
    mov r12d, edi
    mov r14d, r13d
    mov dword [L(12)], 0
    cmp edi, r13d
    jae .r
    call .else
    jne .swap
    inc r12d
.swap:
    mov [L(16)], r15d
    mov [L(20)], edi
    ; tmp = a[x], a[x] = a[y], a[y] = tmp
    lea eax, [r12d + 3]
    cmp eax, r14d
    ja .r
    mov ecx, r12d
    call pq_swap
    jne .r
    ; terus maju
    add r12d, 3
.post:
    cmp r12d, r14d
    jae .post_ok
    mov ecx, r12d
    call pq_inc
    cmp eax, -1
    je .r
    lea rcx, [pq_var]
    cmp [rcx + rax * 4], edx
    jne .r
    lea rcx, [pq_post]
    cmp dword [rcx + rax * 4], 0
    jne .r
    mov dword [rcx + rax * 4], 1
    inc r12d
    jmp .post
.post_ok:
    mov eax, [pq_post]
    cmp eax, [pq_post + 4]
    jne .r
    and eax, [pq_pre]
    jnz .r
    mov ecx, [pq_arr]
    VARP rsi, ecx
    cmp dword [rsi + VR_OFF], 64    ; yang kebaca bisa satu elemen sebelum elemen pertama
    jb .r
    call pq_types
    jne .r
    movzx ebx, word [rsi + VR_TYPE]
    mov [L(24)], ebx
    xor ecx, ecx
    call pq_guard
    test eax, eax
    jz .r
    mov ecx, 1
    call pq_guard
    test eax, eax
    jz .r
    ; kondisi loopnya: harus bener selama i < j
    mov rbx, [L(0)]
    mov ecx, [rbx + S_PARTS]
    call .pair
    cmp eax, CMP_LT
    je .outer
    cmp eax, CMP_LE
    je .outer
    mov ecx, [rbx + S_PARTS]
    call pq_root
    PART rcx, ecx
    cmp byte [rcx + V_KIND], VK_BOOL
    jne .r
    cmp dword [rcx + V_DATA], 0
    je .r
    xor eax, eax
.outer:
    mov [L(28)], eax
    ; isi tmp-nya ga boleh ada yang butuh: di sini ga pernah diisi
    mov eax, [pq_tmp]
    mov [lv_var], eax
    mov dword [lv_fuel], LV_FUEL
    mov ecx, [L(16)]
    mov edx, [L(20)]
    call lv_range
    cmp eax, 1
    je .r
    mov ecx, [pq_tmp]
    mov edx, [L(32)]
    xor r8d, r8d
    call lv_live
    jnz .r
    call .ends
    jnz .r
    mov r15d, ecx
    jmp .build

; akar nomor ecx = i dibandingin sama j? eax = CMP_*, 0 kalo bukan
.pair:
    call pq_root
    mov edx, [pq_var]
    call pq_cmp
    test eax, eax
    jz .p_r
    PART rcx, edx
    cmp byte [rcx + V_KIND], VK_VAR
    jne .p_no
    mov edx, [rcx + V_DATA]
    cmp edx, [pq_var + 4]
    je .p_r
.p_no:
    xor eax, eax
.p_r:
    ret
; statement edi = else sampai ujung loop? z kalo iya
.else:
    STMT rax, edi
    cmp word [rax + S_KIND], SK_ELSE
    jne .el_r
    cmp [rax + S_PIECES], r13d
.el_r:
    ret
; ujungnya gimana -> ecx = PQ_*. nz kalo ga bisa
.ends:
    ; isi yang bikin lanjut, dilihat dari pembandingnya: 1 di bawah, 2 pas, 4 di atas
    lea rcx, [pq_set]
    mov eax, [pq_op]
    movzx eax, byte [rcx + rax]
    mov edx, [pq_op + 4]
    movzx edx, byte [rcx + rdx]
    lea r8d, [eax + edx]
    and eax, edx
    mov r9d, [pq_grd]
    or r9d, [pq_grd + 4]
    mov edx, [L(28) + 8]
    cmp dword [pq_pre], 0
    jne .e_run
    cmp dword [pq_post], 0
    je .e_stay
    mov ecx, PQ_HEAD
    test edx, edx
    jz .e_run
    cmp dword [L(12) + 8], 0
    je .e_r
    cmp edx, [L(8) + 8]
    jne .e_ok
    test r9d, r9d
    jnz .e_guarded
    cmp edx, CMP_LE
    jne .e_ok
    mov ecx, PQ_FULL
.e_ok:
    cmp eax, eax
.e_r:
    ret
    ; loopnya ga ngecek apa-apa: berenti di mana aja boleh, nanti dilanjutin dari situ
.e_run:
    mov ecx, PQ_HEAD
    or edx, r9d
    test edx, edx
    jnz .e_ok
    mov ecx, PQ_STOP
    jmp .e_ok
.e_guarded:
    ; ga ada isi yang dilewatin dua-duanya: ketemunya pasti pas
    mov ecx, PQ_MEET
    test eax, eax
    jnz .e_head
    call .both
    je .e_ok
.e_head:
    mov ecx, PQ_HEAD
    jmp .e_ok
    ; abis ditukar diem di tempat: isi yang baru harus dilewatin, kalo ga loopnya muter terus
.e_stay:
    test eax, eax
    jnz .e_r
    cmp r8d, 7
    jne .e_r
    cmp dword [L(24) + 8], TY_INT
    jne .e_r
    mov ecx, PQ_GLUE
    cmp dword [L(12) + 8], 0
    je .e_last
    call .both
    je .e_ok
.e_last:
    mov ecx, PQ_LAST
    jmp .e_ok
; dua-duanya dijaga i < j, sama kayak loopnya? z kalo iya, ecx + 1 kalo yang kanan nyari duluan
.both:
    add ecx, [pq_ord]
    cmp edx, CMP_LT
    jne .b_r
    cmp dword [pq_grd], PG_LT
    jne .b_r
    cmp dword [pq_grd + 4], PG_LT
.b_r:
    ret

.build:
    mov ecx, [pq_var]
    call var_read
    mov esi, eax
    mov ecx, [pq_var + 4]
    call var_read
    mov edi, eax
    mov ecx, 1
    call mk_const
    mov r13d, eax
    cmp dword [pq_pre], 0
    je .at
    MK O_ADD, esi, r13d, 0
    mov esi, eax
    MK O_SUB, edi, r13d, 0
    mov edi, eax
.at:
    ; penjaga yang batesnya tetap: dites di posisi paling jauh yang bakal didatengin
    xor r12d, r12d
    MK O_SUB, edi, r13d, 0
    xor ecx, ecx
    mov edx, eax
    call .guard
    MK O_ADD, esi, r13d, 0
    mov ecx, 1
    mov edx, eax
    call .guard
    mov ebx, edi
    test r12d, r12d
    jz .free
    ND rax, r12d
    cmp dword [rax + N_LO], 0
    jne .sure
    cmp dword [rax + N_HI], 0
    je .r
    ; ga lolos: j-nya dibikin nol, jadi ga ngapa-ngapain
    xor ecx, ecx
    call mk_const
    MK O_SEL, r12d, edi, eax
    mov ebx, eax
    jmp .free
.sure:
    xor r12d, r12d
.free:
    call pq_pivot
    mov [L(0)], eax
    mov dword [pq_used], 1
    mov ecx, O_INPUT
    call nd_new
    mov r14d, edx
    mov ecx, [pq_op + 4]
    shl ecx, PN_R - PN_L
    or ecx, [pq_op]
    shl ecx, PN_L - 8
    or ecx, r15d
    shl ecx, 8
    or ecx, IN_PART
    mov [rax + N_AUX], cx
    mov [rax + N_A], esi
    mov [rax + N_B], ebx
    mov ecx, [L(0)]
    mov [rax + N_C], ecx
    mov ecx, [pq_arr]
    mov [rax + N_D], ecx
    ; i maju paling jauh sampai sesudah j, j mundur sampai sebelum i
    ND r8, esi
    ND r9, ebx
    VARP rdx, ecx
    mov ecx, [r9 + N_HI]
    cmp ecx, [rdx + VR_ALEN]
    jle .hi
    mov ecx, [rdx + VR_ALEN]
.hi:
    inc ecx
    cmp ecx, [r8 + N_HI]
    jge .hi_set
    mov ecx, [r8 + N_HI]
.hi_set:
    mov [rax + N_HI], ecx
    mov ecx, [r8 + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, O_INPUT
    call nd_new
    mov word [rax + N_AUX], IN_PART_J
    mov [rax + N_A], r14d           ; biar hasil node pertama ga ditaruh di tempat j-nya nunggu
    ND r8, esi
    ND r9, ebx
    mov ebx, edx
    mov ecx, [r9 + N_HI]
    mov [rax + N_HI], ecx
    mov ecx, [r8 + N_LO]
    dec ecx
    jns .lo
    xor ecx, ecx
.lo:
    cmp ecx, [r9 + N_LO]
    jle .lo_set
    mov ecx, [r9 + N_LO]
.lo_set:
    mov [rax + N_LO], ecx
    mov ecx, [pq_arr]
    call mem_bump
    cmp dword [pq_pre], 0
    je .out
    MK O_SUB, r14d, r13d, 0
    mov r14d, eax
    MK O_ADD, ebx, r13d, 0
    mov ebx, eax
    MK O_ADD, edi, r13d, 0
    mov edi, eax
.out:
    test r12d, r12d
    jz .put
    MK O_SEL, r12d, ebx, edi
    mov ebx, eax
.put:
    mov ecx, [pq_var]
    mov edx, r14d
    call var_write
    mov ecx, [pq_var + 4]
    mov edx, ebx
    call var_write
.r:
    ENDF
; penjaga sisi ecx dites di posisi edx, digabung ke r12d
.guard:
    lea rax, [pq_grd]
    cmp dword [rax + rcx * 4], PG_FREE
    jne .g_r
    mov ebx, ecx
    mov r14d, edx
    lea rax, [pq_var]
    mov ecx, [rax + rbx * 4]
    call var_read
    push rax
    push rax
    lea rax, [pq_var]
    mov ecx, [rax + rbx * 4]
    mov edx, r14d
    call var_write
    lea rax, [pq_gx]
    mov ecx, [rax + rbx * 4]
    call b_cond
    mov r14d, eax
    pop rdx
    pop rdx
    lea rax, [pq_var]
    mov ecx, [rax + rbx * 4]
    call var_write
    test r12d, r12d
    jz .g_one
    MK O_AND, r12d, r14d, 0
    mov r14d, eax
.g_one:
    mov r12d, r14d
.g_r:
    ret
; loop di statement ecx = partisi satu arah (dasarnya quicksort ala lomuto)? yang lolos dituker ke depan satu-satu:
;   for j in range(awal, akhir):
;     if a[j] < p: i += 1, tukar a[i] sama a[j]
; atau i-nya maju abis nukar, atau while j <= akhir. lolosnya ga ketebak juga, jadi dikerjain satu node: hasilnya
; tempat berikutnya, atau -1 kalo ga dikerjain (kependekan, ada yang bakal keluar array). dibikin
;   if hasil >= 0: i sama j diisi, else: loop aslinya
; eax = 1: loop aslinya dibangun pemanggil, terus dia yang b_endif. 0 = bukan
FUNC pq_one, 32
    cmp dword [sweep], 0
    jne .no
    mov esi, ecx
    STMT rbx, ecx
    mov r13d, [rbx + S_PIECES]
    lea eax, [esi + 6]              ; paling dikit: loop, if, tukar, maju
    cmp eax, r13d
    ja .no
    cmp dword [rbx + S_MODETOK], 0
    jne .no
    call pq_reset
    xor r14d, r14d                  ; node ekspresi j pertama (for), 0 = dari satu
    mov [L(16)], esi
    inc esi
    cmp dword [rbx + S_KIND], SK_WHILE
    je .while
    cmp word [rbx + S_KIND], SK_FOR
    jne .no
    mov edi, [rbx + S_VAR]
    mov [L(8)], r13d
    mov ecx, [rbx + S_PARTS]
    call pq_root
    mov r12d, ecx                   ; dari sini elemen terakhirnya:
    mov dword [L(4)], 0             ; 0 = ini jumlah putarannya, CMP_LE = ini posisinya, CMP_LT = satu sebelumnya
    ; for j in range(b, c): j = b + (counter - 1)
    add rbx, S_SIZE
    cmp word [rbx + S_KIND], SK_ASSIGN
    jne .for_j
    cmp dword [rbx + S_NPARTS], 1
    jne .no
    mov ecx, [rbx + S_PARTS]
    call pq_root
    mov edx, OP_ADD
    call .expr
    jne .no
    mov r14d, [rax + V_DATA]
    mov ecx, [rax + V_DATA + 4]
    mov edx, OP_SUB
    call .expr
    jne .no
    cmp byte [rcx + V_KIND], VK_VAR
    jne .no
    cmp [rcx + V_DATA], edi
    jne .no
    PART rcx, [rax + V_DATA + 4]
    cmp byte [rcx + V_KIND], VK_INT
    jne .no
    cmp dword [rcx + V_DATA], 1
    jne .no
    mov edi, [rbx + S_VAR]
    inc esi
    ; jumlahnya (c + 1) - b: langsung c aja
    mov ecx, r12d
    mov edx, OP_RANGE
    call .expr
    jne .for_j
    mov edx, r14d
    mov ecx, [rax + V_DATA]
    push rax
    push rax
    call pq_same
    pop rax
    pop rax
    jne .no
    mov ecx, [rax + V_DATA + 4]
    mov edx, OP_PAIR
    call .expr
    jne .no
    mov r12d, [rax + V_DATA]
    PART rcx, [rax + V_DATA + 4]
    cmp dword [rcx + V_DATA], 1
    jne .no
    cmp byte [rcx + V_KIND], VK_INT
    jne .no
    mov dword [L(4)], CMP_LE
.for_j:
    mov [pq_var + 4], edi
    jmp .if
.while:
    ; while j < akhir / j <= akhir, ujungnya j += 1
    lea ecx, [r13d - 1]
    mov [L(8)], ecx
    call pq_inc
    test eax, eax
    jnz .no
    mov [pq_var + 4], edx
    add rbx, S_SIZE
    cmp dword [rbx + S_KIND], SK_IF | 1 << 16
    jne .no
    cmp [rbx + S_PIECES], r13d
    jne .no
    mov ecx, [rbx + S_PARTS]
    call pq_root
    mov edx, [pq_var + 4]
    call pq_cmp
    mov r12d, edx
    mov [L(4)], eax
    cmp eax, CMP_LT
    je .bound
    cmp eax, CMP_LE
    jne .no
.bound:
    inc esi
.if:
    ; if a[j] <banding> pembanding, ga ada apa-apa lagi sesudahnya
    STMT rbx, esi
    cmp dword [rbx + S_KIND], SK_IF
    jne .no
    mov eax, [L(8)]
    cmp [rbx + S_PIECES], eax
    jne .no
    lea ecx, [esi + 5]
    cmp ecx, eax
    jne .no
    mov ecx, [rbx + S_PARTS]
    call pq_root
    PART rbx, ecx
    cmp byte [rbx + V_KIND], VK_CMP
    jne .no
    movzx edi, byte [rbx + V_NEG]
    sub edi, CMP_LT
    cmp edi, CMP_GE - CMP_LT
    ja .no
    mov ecx, [rbx + V_DATA]
    mov edx, 1
    call pq_elem
    mov eax, [rbx + V_DATA + 4]
    je .piv
    xor edi, 1
    mov ecx, [rbx + V_DATA + 4]
    mov edx, 1
    call pq_elem
    jne .no
    mov eax, [rbx + V_DATA]
.piv:
    mov [pq_piv], eax
    mov [L(12)], edi
    ; i-nya maju duluan atau belakangan
    inc esi
    mov ecx, esi
    call pq_inc
    mov edi, 1
    test eax, eax
    jz .pre
    lea ecx, [esi + 3]
    call pq_inc
    xor edi, edi
    test eax, eax
    jnz .no
.pre:
    mov [pq_pre], edi
    cmp edx, [pq_var + 4]
    je .no
    mov [pq_var], edx
    lea ecx, [rsi + rdi]
    call pq_swap
    jne .no
    call pq_types
    jne .no
    mov ecx, r12d
    call pq_free
    jne .no
    PART rcx, r12d
    cmp byte [rcx + V_TYPE], TY_INT
    jne .no
    test r14d, r14d
    jz .first
    mov ecx, r14d
    call pq_free
    jne .no
.first:
    ; isi tmp-nya ga boleh ada yang butuh
    mov ecx, [pq_tmp]
    mov edx, [L(16)]
    xor r8d, r8d
    call lv_live
    jnz .no
    ; tempat pertamanya harus pas di j pertama
    mov ecx, 1
    call mk_const
    mov r15d, eax
    mov ecx, [pq_var]
    call var_read
    mov esi, eax
    cmp dword [pq_pre], 0
    je .at
    MK O_ADD, esi, r15d, 0
    mov esi, eax
.at:
    mov edi, r15d
    STMT rax, [L(16)]
    cmp dword [rax + S_KIND], SK_WHILE
    jne .from
    mov ecx, [pq_var + 4]
    call var_read
    mov edi, eax
    jmp .last
.from:
    test r14d, r14d
    jz .last
    mov ecx, r14d
    call b_expr
    mov edi, eax
.last:
    mov ecx, r12d
    call b_expr
    mov ebx, eax
    cmp dword [L(4)], CMP_LE
    je .test
    cmp dword [L(4)], CMP_LT
    je .less
    MK O_ADD, edi, ebx, 0
    mov ebx, eax
.less:
    MK O_SUB, ebx, r15d, 0
    mov ebx, eax
.test:
    mov r14d, ebx                   ; r14d = yang terakhir, ebx = nol kalo tempatnya ga pas
    MK O_CMP, esi, edi, 0, C_EQ
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .maybe
    cmp dword [rcx + N_LO], 0
    je .no
    jmp .node
.maybe:
    mov esi, eax
    xor ecx, ecx
    call mk_const
    MK O_SEL, esi, r14d, eax
    mov ebx, eax
.node:
    call pq_pivot
    mov esi, eax
    mov dword [pq_used], 1
    mov ecx, O_INPUT
    call nd_new
    mov r12d, edx
    mov ecx, [L(12)]
    shl ecx, PN_L
    or ecx, IN_PACK
    mov [rax + N_AUX], cx
    mov [rax + N_A], edi
    mov [rax + N_B], ebx
    mov [rax + N_C], esi
    mov ecx, [pq_arr]
    mov [rax + N_D], ecx
    VARP rdx, ecx
    mov edx, [rdx + VR_ALEN]
    inc edx
    mov [rax + N_HI], edx
    mov dword [rax + N_LO], -1
    call mem_bump
    ; dikerjain?
    xor ecx, ecx
    call mk_const
    MK O_CMP, r12d, eax, 0, C_GE
    mov edi, eax
    STMT rax, [L(16)]
    mov r8d, -1
    cmp word [rax + S_KIND], SK_FOR
    jne .slots
    mov r8d, [rax + S_VAR]
.slots:
    mov ecx, [L(16)]
    inc ecx
    mov edx, r13d
    call scan_mod
    mov r8d, eax
    mov ecx, edi
    call b_if
    cmp dword [pq_pre], 0
    je .put
    MK O_SUB, r12d, r15d, 0
    mov r12d, eax
.put:
    mov ecx, [pq_var]
    mov edx, r12d
    call var_write
    STMT rax, [L(16)]
    cmp dword [rax + S_KIND], SK_WHILE
    jne .j
    MK O_ADD, r14d, r15d, 0
    mov r14d, eax
.j:
    mov ecx, [pq_var + 4]
    mov edx, r14d
    call var_write
    call b_else
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; node ecx = hitungan edx? z kalo iya, rax = nodenya, rcx = sisi kirinya
.expr:
    PART rax, ecx
    cmp byte [rax + V_KIND], VK_EXPR
    jne .x_r
    PART rcx, [rax + V_DATA]
    cmp byte [rax + V_NEG], dl
.x_r:
    ret
RODATA
pq_set  db 1, 4, 3, 6
CODE_AFTER_RODATA

%endif
