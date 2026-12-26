; array yang jadi modal: fungsinya disalin buat tiap array yang dikasih, nama modalnya diganti langsung ke
; arraynya. jadi di dalamnya sama aja kayak array program: ga ada alamat yang dibawa-bawa, index cukup dicek
; sekali, simd tetep jalan. nyalinnya di daftar token, abis itu semuanya dibaca ulang sama parser

%define GV_MORE  0x800000       ; isi tabel paling banyak
%define GV_TOK   0x1000000      ; token sesudah disalin paling banyak

; satu tempat nama dicari: 0 = program utama, 1 + nomor fungsi, sesudahnya salinan fungsi
%define CX_FN    0              ; fungsi aslinya, -1 = program utama
%define CX_BIND  4              ; posisi di gv_bd: per modal 1 + nomor arraynya, 0 = bukan array
%define CX_NEXT  8              ; salinan lain fungsi yang sama
%define CX_LOC   12             ; array miliknya yang dikasih ke fungsi lain (1 + nomor)
%define CX_LVL   16             ; berapa lapis array milik fungsi yang lagi dibawa
%define CX_SIZE  32
; satu array yang dikasih ke fungsi
%define AR_TOK   0              ; token nama di deklarasinya
%define AR_CX    4              ; punya siapa
%define AR_NEXT  8
%define AR_SIZE  16
; satu deklarasi array
%define AD_TOK   0
%define AD_FN    4              ; di badan fungsi mana, -1 = program utama
%define AD_NEXT  8              ; yang hash namanya sama
%define AD_ARR   12             ; 1 + nomor arraynya, 0 = belum pernah dikasih
%define AD_SIZE  16

RODATA
s_gv_big   db "the program is too big, its functions are copied for every array they are given", 0
s_gv_self1 db "cannot give array '", 0
s_gv_self2 db "' to '", 0
s_gv_self3 db "', the function would get a new array from every call it makes to itself", 0
w_takedat  db "takedata"

BSS
gv_cx    resq 1                 ; tabel: alamat, banyaknya, muatnya
gv_cx_n  resd 2
gv_ar    resq 1
gv_ar_n  resd 2
gv_bd    resq 1
gv_bd_n  resd 2
gv_ad    resq 1
gv_ad_n  resd 1
gv_nf    resd 1                 ; banyak fungsi sebelum disalin
gv_hh    resd 1024              ; deklarasi array per hash nama
gv_pf    resq 1                 ; per modal: array pertama yang masuk situ (1 + nomor)
gv_fr    resq 1                 ; per fungsi: token pertama, token sesudahnya
gv_ih    resq 1                 ; per fungsi: salinan terakhirnya
gv_b     resq 1                 ; panggilan yang lagi diliat: per modal, arraynya
gv_as    resq 1                 ; sama token awalnya
gv_skip  resq 1                 ; per token lama: 1 = ga ikut
gv_nb    resd 1                 ; berapa modal yang dikasih array
gv_miss  resd 1                 ; 1 = ada yang harusnya array tapi bukan, atau kebanyakan
gv_raw   resd 1
gv_names resd 1                 ; nama buatan mulai dari sini di g_src
gv_out   resq 1                 ; token baru
gv_on    resd 1
gv_len   resd 1
gv_otok  resq 1                 ; token sebelum disalin
gv_old   resq 1                 ; per token baru: token lamanya
gv_arr   resq 1                 ; per token baru: 1 + nomor array, kalo namanya udah diganti
gv_warn  resq 1                 ; per token lama: udah pernah dikasih peringatan
CODE

%macro CX 2             ; %1 = alamat tempat nomor %2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 5
    add %1, [gv_cx]
%endmacro

; jenis token lama ecx -> eax. ecx tetep
gv_kind:
    mov eax, ecx
    shl rax, 4
    add rax, [gv_otok]
    movzx eax, word [rax + T_KIND]
    ret

; jenis isi array eax (1 + nomornya) -> eax
arr_type:
    dec eax
    shl rax, 4
    add rax, [gv_ar]
    mov eax, [rax + AR_TOK]
    add eax, 2
    shl rax, 4
    add rax, [gv_otok]
    movzx eax, word [rax + T_KIND]
    sub eax, TK_KINT - TY_INT
    ret

; token ecx nyebut array yang dikasih? -> eax = 1 + nomornya, 0 = engga. ecx tetep
tok_arr:
    mov rax, [gv_arr]
    test rax, rax
    jz .r
    mov edx, ecx
    mov eax, [rax + rdx * 4]
.r:
    ret

; nama di token ecx punya siapa (kayak VR_FN) -> edx. ecx tetep
tok_scope:
    call tok_arr
    mov edx, [sm_fn]
    test eax, eax
    jz .r
    xor edx, edx
.r:
    ret

gv_full:
    lea rcx, [s_gv_big]
    call fatal

; tabel rcx ditambah r8d isi, satu isinya edx byte -> eax = nomor yang pertama
FUNC gv_new
    mov rbx, rcx
    mov esi, edx
    mov r12d, [rbx + 8]
    lea edi, [r12 + r8]
    cmp edi, GV_MORE
    ja gv_full
    cmp edi, [rbx + 12]
    jbe .ok
    lea r8d, [rdi + rdi + 64]
    mov [rbx + 12], r8d
    imul r8d, esi
    mov edx, r12d
    imul edx, esi
    mov rcx, rbx
    call rc_grow
.ok:
    mov [rbx + 8], edi
    mov eax, r12d
    ENDF

; deklarasi array yang namanya kayak token ecx, punya fungsi edx (-1 = program utama) -> rax, 0 = ga ada.
; rdx = 1 kalo namanya dipake array siapa aja
FUNC gv_decl, 8
    mov ebx, ecx
    mov r12d, edx
    mov dword [L(0)], 0
    call fn_hash
    and eax, 1023
    lea rcx, [gv_hh]
    mov esi, [rcx + rax * 4]
.l:
    test esi, esi
    jz .none
    dec esi
    shl rsi, 4
    add rsi, [gv_ad]
    mov rdi, rsi
    mov esi, [rdi + AD_NEXT]
    mov ecx, ebx
    mov edx, [rdi + AD_TOK]
    call tok_same
    jne .l
    mov dword [L(0)], 1
    cmp [rdi + AD_FN], r12d
    jne .l
    mov rax, rdi
    jmp .r
.none:
    xor eax, eax
.r:
    mov edx, [L(0)]
    ENDF

; array baru: token ecx, punya edx -> eax = 1 + nomornya
FUNC gv_made
    mov ebx, ecx
    mov esi, edx
    lea rcx, [gv_ar]
    mov edx, AR_SIZE
    mov r8d, 1
    call gv_new
    mov edx, eax
    shl rdx, 4
    add rdx, [gv_ar]
    mov [rdx + AR_TOK], ebx
    mov [rdx + AR_CX], esi
    inc eax
    ENDF

; nama di token ecx, dipake di tempat edx: array yang mana? -> eax = 1 + nomornya, 0 = bukan array
FUNC gv_find
    mov ebx, ecx
    mov r12d, edx
    CX r14, edx
    mov ecx, [r14 + CX_FN]
    cmp ecx, -1
    je .main
    FNP r13, ecx
    ; modal
    xor esi, esi
.par:
    cmp esi, [r13 + FN_NPAR]
    jae .local
    mov eax, [r13 + FN_PAR]
    add eax, esi
    shl rax, 4
    add rax, [g_pars]
    mov edx, [rax + PR_TOK]
    mov ecx, ebx
    call tok_same
    je .bound
    inc esi
    jmp .par
.bound:
    mov ecx, [r14 + CX_BIND]
    xor eax, eax
    test ecx, ecx
    jz .r
    add ecx, esi
    mov rax, [gv_bd]
    mov eax, [rax + rcx * 4]
    jmp .r
    ; variabel yang dibuat di fungsinya, sebelum baris ini
.local:
    mov ecx, ebx
    mov edx, -1
    call gv_decl
    mov rdi, rax
    xor eax, eax
    test edx, edx
    jz .r
    mov esi, [r13 + FN_STMT]
    STMT rax, esi
    mov r13d, [rax + S_PIECES]
.st:
    inc esi
    cmp esi, r13d
    jae .global
    STMT rax, esi
    movzx ecx, word [rax + S_KIND]
    cmp ecx, SK_ADECL
    je .name
    cmp ecx, SK_DECL
    je .name
    cmp ecx, SK_FOR
    jne .st
.name:
    mov edx, [rax + S_TOK]
    cmp edx, ebx
    jae .global
    mov ecx, ebx
    call tok_same
    jne .st
    STMT rcx, esi
    xor eax, eax
    cmp word [rcx + S_KIND], SK_ADECL
    jne .r
    mov ebx, [rcx + S_TOK]
    ; udah pernah dikasih?
    mov eax, [r14 + CX_LOC]
.own:
    test eax, eax
    jz .own_new
    mov edx, eax
    dec eax
    shl rax, 4
    add rax, [gv_ar]
    cmp [rax + AR_TOK], ebx
    mov eax, [rax + AR_NEXT]
    jne .own
    mov eax, edx
    jmp .r
.own_new:
    mov ecx, ebx
    mov edx, r12d
    call gv_made
    mov edx, eax
    dec edx
    shl rdx, 4
    add rdx, [gv_ar]
    CX rcx, r12d
    mov r8d, [rcx + CX_LOC]
    mov [rdx + AR_NEXT], r8d
    mov rax, rdx
    sub rax, [gv_ar]
    shr rax, 4
    inc eax
    mov [rcx + CX_LOC], eax
    jmp .r
    ; array program
.main:
    mov ecx, ebx
    mov edx, -1
    call gv_decl
    mov rdi, rax
    xor eax, eax
    test rdi, rdi
    jz .r
    cmp [rdi + AD_TOK], ebx         ; belum dibuat
    ja .r
.global:
    xor eax, eax
    test rdi, rdi
    jz .r
    mov eax, [rdi + AD_ARR]
    test eax, eax
    jnz .r
    mov ecx, [rdi + AD_TOK]
    xor edx, edx
    call gv_made
    mov [rdi + AD_ARR], eax
.r:
    ENDF

; panggilan yang namanya token ecx, ada di tempat edx -> eax = fungsinya, -1 = bukan fungsi.
; isi gv_b, gv_as, gv_nb, gv_miss
FUNC gv_call, 16
    mov ebx, ecx
    mov [L(0)], edx
    mov dword [gv_nb], 0
    mov dword [gv_miss], 0
    call fn_find
    mov [L(4)], eax
    cmp eax, -1
    je .r
    FNP r12, eax
    lea edi, [rbx + 2]
    xor esi, esi
    mov ecx, edi
    call gv_kind
    cmp eax, TK_RPAREN
    je .rest
.arg:
    mov r13d, edi
    xor r14d, r14d
.scan:
    mov ecx, edi
    call gv_kind
    cmp eax, TK_LPAREN
    je .open
    cmp eax, TK_LBRACK
    je .open
    cmp eax, TK_RPAREN
    je .close
    cmp eax, TK_RBRACK
    je .close
    cmp eax, TK_COMMA
    jne .next
    test r14d, r14d
    jz .end
    jmp .next
.open:
    inc r14d
    jmp .next
.close:
    test r14d, r14d
    jz .end
    dec r14d
.next:
    inc edi
    jmp .scan
.end:
    cmp esi, [r12 + FN_NPAR]
    jae .many
    mov rax, [gv_as]
    mov [rax + rsi * 4], r13d
    xor r14d, r14d                  ; arraynya
    lea eax, [r13 + 1]
    cmp eax, edi
    jne .got
    mov ecx, r13d
    call gv_kind
    cmp eax, TK_IDENT
    jne .got
    mov ecx, r13d
    mov edx, [L(0)]
    call gv_find
    test eax, eax
    jz .got
    ; jenis modalnya ditulis?
    mov r14d, eax
    mov ecx, [r12 + FN_PAR]
    add ecx, esi
    shl rcx, 4
    add rcx, [g_pars]
    mov r13d, [rcx + PR_TYPE]
    test r13d, r13d
    jz .got
    call arr_type
    or eax, PT_ARR
    cmp eax, r13d
    je .got
    xor r14d, r14d
.got:
    mov ecx, r14d
    call .put
    inc esi
    mov ecx, edi
    inc edi
    call gv_kind
    cmp eax, TK_COMMA
    je .arg
.rest:
    cmp esi, [r12 + FN_NPAR]
    jae .r
    mov rax, [gv_as]
    mov dword [rax + rsi * 4], 0
    xor ecx, ecx
    call .put
    inc esi
    jmp .rest
.many:
    mov dword [gv_miss], 1
.r:
    mov eax, [L(4)]
    ENDF
; modal ke-esi dikasih array ecx (0 = bukan array)
.put:
    mov rax, [gv_b]
    mov [rax + rsi * 4], ecx
    mov edx, [r12 + FN_PAR]
    add edx, esi
    mov rax, [gv_pf]
    lea rax, [rax + rdx * 4]
    test ecx, ecx
    jz .put_no
    inc dword [gv_nb]
    cmp dword [rax], 0
    jne .put_r
    mov [rax], ecx
.put_r:
    ret
.put_no:
    mov ecx, [rax]
    shl rdx, 4
    add rdx, [g_pars]
    mov eax, [rdx + PR_TYPE]
    shr eax, 8
    or ecx, eax
    test ecx, ecx
    jz .put_r
    mov dword [gv_miss], 1
    ret

; salinan fungsi ecx buat array di gv_b -> eax = tempatnya. belum ada: dibuat, token panggilannya edx
FUNC gv_inst
    mov r12d, ecx
    mov r14d, edx
    FNP r13, ecx
    mov rax, [gv_ih]
    mov ebx, [rax + r12 * 4]
.l:
    test ebx, ebx
    jz .new
    CX rdi, ebx
    mov edi, [rdi + CX_BIND]
    shl rdi, 2
    add rdi, [gv_bd]
    mov ecx, [r13 + FN_NPAR]
    mov rdx, [gv_b]
.same:
    dec ecx
    js .found
    mov eax, [rdi + rcx * 4]
    cmp eax, [rdx + rcx * 4]
    je .same
    CX rdi, ebx
    mov ebx, [rdi + CX_NEXT]
    jmp .l
.found:
    mov eax, ebx
    jmp .r
.new:
    lea rcx, [gv_cx]
    mov edx, CX_SIZE
    mov r8d, 1
    call gv_new
    mov ebx, eax
    lea rcx, [gv_bd]
    mov edx, 4
    mov r8d, [r13 + FN_NPAR]
    call gv_new
    mov ecx, eax
    CX rdi, ebx
    mov [rdi + CX_BIND], ecx
    mov [rdi + CX_FN], r12d
    mov rax, [gv_ih]
    mov edx, [rax + r12 * 4]
    mov [rdi + CX_NEXT], edx
    mov [rax + r12 * 4], ebx
    shl rcx, 2
    add rcx, [gv_bd]
    mov r8d, [r13 + FN_NPAR]
.copy:
    dec r8d
    js .made
    mov rax, [gv_b]
    mov eax, [rax + r8 * 4]
    mov [rcx + r8 * 4], eax
    test eax, eax
    jz .copy
    ; punya fungsi yang lagi jalan: tiap lapis nambah satu. ga ada abisnya = fungsinya manggil dirinya sendiri
    dec eax
    shl rax, 4
    add rax, [gv_ar]
    mov eax, [rax + AR_CX]
    test eax, eax
    jz .copy
    CX rdx, eax
    mov eax, [rdx + CX_LVL]
    inc eax
    cmp eax, [rdi + CX_LVL]
    jbe .copy
    mov [rdi + CX_LVL], eax
    cmp eax, dword [g_nfn]
    ja .self
    jmp .copy
.made:
    mov eax, ebx
.r:
    ENDF
.self:
    mov rax, [gv_as]
    mov ebx, [rax + r8 * 4]
    call msg_reset
    lea rcx, [s_gv_self1]
    mov edx, ebx
    call msg_ztok
    lea rcx, [s_gv_self2]
    mov edx, r14d
    call msg_ztok
    lea rcx, [s_gv_self3]
    jmp err_tail

; token ecx..edx punya tempat r8d: catet panggilan yang ngasih array
FUNC gv_walk
    mov ebx, ecx
    mov esi, edx
    mov edi, r8d
.l:
    cmp ebx, esi
    jae .r
    mov eax, ebx
    shl rax, 4
    add rax, [gv_otok]
    inc ebx
    cmp word [rax + T_KIND], TK_IDENT
    jne .l
    cmp word [rax + T_SIZE + T_KIND], TK_LPAREN
    jne .l
    cmp ebx, 1
    je .call
    cmp word [rax - T_SIZE + T_KIND], TK_DEF
    je .l
.call:
    lea ecx, [rbx - 1]
    mov edx, edi
    call gv_call
    cmp dword [gv_nb], 0
    je .l
    mov ecx, eax
    lea edx, [rbx - 1]
    call gv_inst
    jmp .l
.r:
    ENDF

; fungsi ecx punya modal array? nz kalo iya
gv_takes:
    FNP rax, ecx
    mov ecx, [rax + FN_PAR]
    mov edx, [rax + FN_NPAR]
.l:
    dec edx
    js .no
    mov rax, [gv_pf]
    cmp dword [rax + rcx * 4], 0
    jne .r
    mov eax, ecx
    shl rax, 4
    add rax, [g_pars]
    cmp dword [rax + PR_TYPE], PT_ARR
    jae .yes
    inc ecx
    jmp .l
.yes:
    or eax, 1
    test eax, eax
    ret
.no:
    xor eax, eax
    test eax, eax
.r:
    ret

; dipanggil abis parser: programnya ditulis ulang kalo ada array yang dikasih ke fungsi
FUNC spread, 16
    mov rax, [g_tokens]
    mov [gv_otok], rax
    cmp dword [g_ncall], 0
    je .r
    mov ebx, dword [g_npar]
    test ebx, ebx
    jz .r
    ; deklarasi array, dari belakang biar yang paling atas ketemu duluan
    mov esi, dword [g_nstmt]
    xor edi, edi
.cnt:
    test esi, esi
    jz .cnt_ok
    dec esi
    STMT rax, esi
    cmp word [rax + S_KIND], SK_ADECL
    jne .cnt
    inc edi
    jmp .cnt
.cnt_ok:
    test edi, edi
    jz .r
    mov ecx, edi
    shl rcx, 4
    call mem_alloc
    mov [gv_ad], rax
    ; nama fungsi. yang kembar biar sema yang ngomel
    call fn_table
    xor esi, esi
.name:
    cmp esi, dword [g_nfn]
    jae .named
    FNP rax, esi
    mov ecx, [rax + FN_TOK]
    call fn_find
    inc esi
    cmp eax, -1
    jne .r
    mov [rdx], esi
    jmp .name
.named:
    mov esi, dword [g_nfn]
    dec esi
    mov edi, dword [g_nstmt]
.decl:
    dec edi
    js .decls
    STMT rbx, edi
    ; di badan fungsi mana
.in:
    mov r12d, -1
    test esi, esi
    js .in_ok
    FNP rcx, esi
    cmp edi, [rcx + FN_STMT]
    ja .in_body
    dec esi
    jmp .in
.in_body:
    STMT rcx, [rcx + FN_STMT]
    cmp edi, [rcx + S_PIECES]
    jae .in_ok
    mov r12d, esi
.in_ok:
    cmp word [rbx + S_KIND], SK_ADECL
    jne .decl
    mov ecx, [rbx + S_TOK]
    call fn_hash
    and eax, 1023
    lea rcx, [gv_hh]
    lea rcx, [rcx + rax * 4]
    mov edx, [gv_ad_n]
    inc dword [gv_ad_n]
    mov eax, edx
    shl rax, 4
    add rax, [gv_ad]
    mov r8d, [rbx + S_TOK]
    mov [rax + AD_TOK], r8d
    mov [rax + AD_FN], r12d
    mov r8d, [rcx]
    mov [rax + AD_NEXT], r8d
    inc edx
    mov [rcx], edx
    jmp .decl
.decls:
    ; tempat kerja
    mov eax, dword [g_nfn]
    mov [gv_nf], eax
    mov ecx, dword [g_npar]
    lea ecx, [rcx * 4 + 16]
    call mem_alloc
    mov [gv_pf], rax
    mov ecx, dword [g_npar]
    lea ecx, [rcx * 8 + 32]
    call mem_alloc
    mov [gv_b], rax
    mov ecx, dword [g_npar]
    lea rax, [rax + rcx * 4 + 16]
    mov [gv_as], rax
    mov ecx, dword [g_nfn]
    lea ecx, [rcx * 8 + 16]
    call mem_alloc
    mov [gv_fr], rax
    mov ecx, dword [g_nfn]
    lea ecx, [rcx * 4 + 16]
    call mem_alloc
    mov [gv_ih], rax
    ; program utama sama fungsi aslinya, posisi 0 di gv_bd artinya ga ada array
    lea rcx, [gv_bd]
    mov edx, 4
    mov r8d, 1
    call gv_new
    lea rcx, [gv_cx]
    mov edx, CX_SIZE
    mov r8d, [gv_nf]
    inc r8d
    call gv_new
    xor esi, esi
.cx:
    CX rcx, esi
    lea edx, [rsi - 1]
    mov [rcx + CX_FN], edx
    inc esi
    cmp esi, [gv_nf]
    jbe .cx
    ; token tiap fungsi
    xor esi, esi
.fr:
    cmp esi, [gv_nf]
    jae .fr_ok
    FNP rax, esi
    mov ecx, [rax + FN_TOK]
    dec ecx
    mov rdx, [gv_fr]
    mov [rdx + rsi * 8], ecx
    xor edi, edi
.fr_l:
    inc ecx
    call gv_kind
    cmp eax, TK_INDENT
    je .fr_in
    cmp eax, TK_DEDENT
    jne .fr_l
    dec edi
    jnz .fr_l
    inc ecx
    mov rdx, [gv_fr]
    mov [rdx + rsi * 8 + 4], ecx
    inc esi
    jmp .fr
.fr_in:
    inc edi
    jmp .fr_l
.fr_ok:
    ; program utama
    xor esi, esi
    xor edi, edi
.main:
    mov edx, dword [g_ntok]
    cmp esi, [gv_nf]
    jae .main_go
    mov rax, [gv_fr]
    mov edx, [rax + rsi * 8]
.main_go:
    mov ecx, edi
    xor r8d, r8d
    call gv_walk
    cmp esi, [gv_nf]
    jae .main_ok
    mov rax, [gv_fr]
    mov edi, [rax + rsi * 8 + 4]
    inc esi
    jmp .main
.main_ok:
    ; terus salinannya, terus fungsi asli yang modalnya belum pernah dikasih array
    mov ebx, [gv_nf]
    xor esi, esi
.work:
    inc ebx
    cmp ebx, [gv_cx_n]
    jae .orig
    CX rcx, ebx
    mov eax, [rcx + CX_FN]
    mov r8d, ebx
    call .walk
    jmp .work
.orig:
    dec ebx
.orig_l:
    cmp esi, [gv_nf]
    jae .walked
    mov ecx, esi
    inc esi
    call gv_takes
    jnz .orig_l
    lea eax, [rsi - 1]
    mov r8d, esi
    call .walk
    jmp .work
.walked:
    mov eax, [gv_nf]
    inc eax
    cmp eax, [gv_cx_n]
    jae .r
    call gv_write
.r:
    ENDF
; semua token fungsi eax, tempatnya r8d
.walk:
    mov rdx, [gv_fr]
    lea rdx, [rdx + rax * 8]
    mov ecx, [rdx]
    mov edx, [rdx + 4]
    jmp gv_walk

; ---- tulis ulang

; koma di sebelah modal rsi yang dibuang ikut dibuang. gv_b, gv_as udah siap, r12 = fungsinya. ecx = 1 kalo di
; panggilan, 0 kalo di def (awalnya dari PR_TOK)
FUNC gv_drop, 8
    mov [L(0)], ecx
    mov esi, [r12 + FN_NPAR]
    xor r13d, r13d                  ; ada yang tetep di belakangnya?
.l:
    dec esi
    js .r
    mov rax, [gv_b]
    mov edi, [rax + rsi * 4]
    ; awal modalnya
    mov rax, [gv_as]
    mov ebx, [rax + rsi * 4]
    cmp dword [L(0)], 0
    jne .at
    mov eax, [r12 + FN_PAR]
    add eax, esi
    shl rax, 4
    add rax, [g_pars]
    mov ebx, [rax + PR_TOK]
.at:
    test edi, edi
    jz .keep
    mov r14d, ebx
    test r13d, r13d
    jnz .cut
    dec r14d                        ; koma sebelumnya
    mov ecx, r14d
    call gv_kind
    cmp eax, TK_COMMA
    je .cut
    inc r14d
.cut:
    mov rax, [gv_skip]
    mov byte [rax + r14], 1
    inc r14d
    cmp r14d, ebx
    jbe .cut
    ; sampai ujungnya: ')' atau koma berikutnya. bisa ada jenis atau nilai bawaannya
.tail:
    mov ecx, r14d
    call gv_kind
    cmp eax, TK_RPAREN
    je .l
    cmp eax, TK_COMMA
    je .comma
    mov rax, [gv_skip]
    mov byte [rax + r14], 1
    inc r14d
    jmp .tail
.comma:
    test r13d, r13d
    jz .l
    mov rax, [gv_skip]
    mov byte [rax + r14], 1
    jmp .l
.keep:
    ; modal yang ga dikasih nilai ga keitung
    mov rax, [gv_as]
    cmp dword [rax + rsi * 4], 0
    je .l
    mov r13d, 1
    jmp .l
.r:
    ENDF

; nama di token ecx, dipake di tempat edx, sekarang nunjuk array mana? -> eax = 1 + nomornya, 0 = biarin
FUNC gv_uses
    mov ebx, ecx
    CX r12, edx
    mov edi, [r12 + CX_BIND]
    test edi, edi
    jz .local
    shl rdi, 2
    add rdi, [gv_bd]
    FNP r13, [r12 + CX_FN]
    xor esi, esi
.par:
    cmp esi, [r13 + FN_NPAR]
    jae .local
    cmp dword [rdi + rsi * 4], 0
    je .par_n
    mov eax, [r13 + FN_PAR]
    add eax, esi
    shl rax, 4
    add rax, [g_pars]
    mov edx, [rax + PR_TOK]
    mov ecx, ebx
    call tok_same
    mov eax, [rdi + rsi * 4]
    je .r
.par_n:
    inc esi
    jmp .par
.local:
    mov esi, [r12 + CX_LOC]
.loc:
    mov eax, esi
    test esi, esi
    jz .r
    mov edi, esi
    dec esi
    shl rsi, 4
    add rsi, [gv_ar]
    mov edx, [rsi + AR_TOK]
    mov esi, [rsi + AR_NEXT]
    cmp edx, ebx
    ja .loc
    mov ecx, ebx
    call tok_same
    jne .loc
    mov eax, edi
.r:
    ENDF

; token lama ecx..edx, tempatnya r8d, disalin ke token baru
FUNC gv_put, 16
    mov ebx, ecx
    mov [L(0)], edx
    mov [L(4)], r8d
.l:
    cmp ebx, [L(0)]
    jae .r
    mov esi, ebx
    inc ebx
    mov rax, [gv_skip]
    cmp byte [rax + rsi], 0
    je .take
    mov byte [rax + rsi], 0
    jmp .l
.take:
    mov eax, [gv_on]
    mov ecx, eax
    inc eax
    cmp eax, GV_TOK
    jae gv_full
    mov [gv_on], eax
    mov edi, ecx
    shl rdi, 4
    add rdi, [gv_out]
    mov rax, [gv_old]
    mov [rax + rcx * 4], esi
    mov eax, esi
    shl rax, 4
    add rax, [gv_otok]
    mov r12, rax
    mov eax, [r12]
    mov [rdi], eax
    mov eax, [r12 + 4]
    mov [rdi + 4], eax
    mov eax, [r12 + 8]
    mov [rdi + 8], eax
    mov eax, [r12 + 12]
    mov [rdi + 12], eax
    add eax, 2
    add [gv_len], eax
    cmp dword [gv_raw], 0
    jne .l
    cmp word [r12 + T_KIND], TK_IDENT
    jne .l
    xor r13d, r13d                  ; token sebelumnya, sama yang sebelumnya lagi
    xor r14d, r14d
    test esi, esi
    jz .edge
    movzx r13d, word [r12 - T_SIZE + T_KIND]
    cmp esi, 1
    je .edge
    movzx r14d, word [r12 - 2 * T_SIZE + T_KIND]
.edge:
    cmp r13d, TK_DEF                ; def nama( atau def nama.jenis(
    je .def
    movzx eax, word [r12 + T_SIZE + T_KIND]
    cmp eax, TK_LPAREN
    je .paren
    ; nama variabel, bukan sebutan sesudah titik atau label loop
    cmp r13d, TK_DOT
    jne .not_dot
    cmp r14d, TK_DECLARE
    jne .l
.not_dot:
    cmp r14d, TK_LOOPS
    jne .not_label
    cmp eax, TK_COMMA
    jne .not_label
    cmp r13d, TK_LPAREN
    je .l
.not_label:
    cmp eax, TK_DOT
    jne .var
    lea ecx, [rsi + 2]
    lea rdx, [w_takedat]
    mov r8d, 8
    call tok_word
    je .l
.var:
    cmp dword [L(4)], 0
    je .l
    mov ecx, esi
    mov edx, [L(4)]
    call gv_uses
    test eax, eax
    jz .l
    mov ecx, [gv_on]
    dec ecx
    mov rdx, [gv_arr]
    mov [rdx + rcx * 4], eax
    dec eax
    mov ecx, eax
    shl rax, 4
    add rax, [gv_ar]
    cmp dword [rax + AR_CX], 0
    jne .own
    ; punya program utama: namanya emang cuma satu
    mov eax, [rax + AR_TOK]
    shl rax, 4
    add rax, [gv_otok]
    mov ecx, [rax + T_OFF]
    mov [rdi + T_OFF], ecx
    mov ecx, [rax + T_LEN]
    mov [rdi + T_LEN], ecx
    jmp .l
.own:
    add ecx, [gv_cx_n]
    call .rename
    jmp .l
.paren:
    mov ecx, esi
    mov edx, [L(4)]
    call gv_call
    cmp dword [gv_nb], 0
    je .l
    cmp dword [gv_miss], 0
    jne .l
    FNP r12, eax
    mov ecx, eax
    mov edx, esi
    call gv_inst
    mov ecx, eax
    call .rename
    mov ecx, 1
    call gv_drop
    jmp .l
.def:
    mov ecx, [L(4)]
    CX rdx, ecx
    mov eax, [rdx + CX_BIND]
    test eax, eax
    jz .l
    call .rename
    CX rdx, [L(4)]
    FNP r12, [rdx + CX_FN]
    mov ecx, [rdx + CX_BIND]
    shl rcx, 2
    add rcx, [gv_bd]
    mov edx, [r12 + FN_NPAR]
.bind:
    dec edx
    js .bound
    mov eax, [rcx + rdx * 4]
    mov r8, [gv_b]
    mov [r8 + rdx * 4], eax
    mov r8, [gv_as]
    mov dword [r8 + rdx * 4], 1
    jmp .bind
.bound:
    xor ecx, ecx
    call gv_drop
    jmp .l
.r:
    ENDF
; token rdi dikasih nama buatan ke-ecx
.rename:
    shl ecx, 3
    add ecx, [gv_names]
    mov [rdi + T_OFF], ecx
    mov dword [rdi + T_LEN], 6
    ret

FUNC gv_write
    ; nama buatan: diawali byte yang ga mungkin ada di nama biasa
    mov r12d, [gv_cx_n]
    add r12d, [gv_ar_n]
    mov eax, dword [g_src_len]
    mov [gv_names], eax
    lea ecx, [rax + r12 * 8 + 16]
    call mem_alloc
    mov rbx, rax
    mov rcx, rax
    mov rdx, [g_src]
    mov r8, [g_src_len]
    call mem_copy
    mov [g_src], rbx
    mov eax, [gv_names]
    add rbx, rax
    xor esi, esi
.name:
    cmp esi, r12d
    jae .named
    mov byte [rbx], 1
    mov eax, esi
    mov edx, 1
.digit:
    mov ecx, eax
    and ecx, 31
    add ecx, 'A'
    mov [rbx + rdx], cl
    shr eax, 5
    inc edx
    cmp edx, 6
    jb .digit
    add rbx, 8
    inc esi
    jmp .name
.named:
    ; paling banyak segini tokennya
    mov edi, dword [g_ntok]
    mov ebx, [gv_nf]
.size:
    inc ebx
    cmp ebx, [gv_cx_n]
    jae .sized
    CX rax, ebx
    mov eax, [rax + CX_FN]
    mov rcx, [gv_fr]
    lea rcx, [rcx + rax * 8]
    add edi, [rcx + 4]
    sub edi, [rcx]
    cmp edi, GV_TOK
    ja gv_full
    jmp .size
.sized:
    lea ecx, [rdi + 8]
    shl rcx, 4
    call mem_alloc
    mov [gv_out], rax
    lea ecx, [rdi * 4 + 32]
    call mem_alloc
    mov [gv_old], rax
    lea ecx, [rdi * 4 + 32]
    call mem_alloc
    mov rsi, rax
    mov ecx, dword [g_ntok]
    add ecx, 16
    call mem_alloc
    mov [gv_skip], rax
    mov ecx, dword [g_ntok]
    add ecx, 16
    call mem_alloc
    mov [gv_warn], rax
    mov [gv_arr], rsi
    ; program utama sama fungsi aslinya, urutannya tetep
    xor esi, esi
    xor edi, edi
.main:
    mov edx, dword [g_ntok]
    dec edx
    cmp esi, [gv_nf]
    jae .main_go
    mov rax, [gv_fr]
    mov edx, [rax + rsi * 8]
.main_go:
    mov ecx, edi
    xor r8d, r8d
    call gv_put
    cmp esi, [gv_nf]
    jae .main_ok
    ; yang modalnya array tinggal buat dicek namanya
    mov ecx, esi
    call gv_takes
    jz .plain
    mov dword [gv_raw], 1
.plain:
    mov rax, [gv_fr]
    mov ecx, [rax + rsi * 8]
    mov edx, [rax + rsi * 8 + 4]
    mov edi, edx
    inc esi
    mov r8d, esi
    call gv_put
    mov dword [gv_raw], 0
    jmp .main
.main_ok:
    mov dword [gv_len], 0
    mov ebx, [gv_nf]
.copy:
    inc ebx
    cmp ebx, [gv_cx_n]
    jae .copied
    CX rax, ebx
    mov eax, [rax + CX_FN]
    mov rcx, [gv_fr]
    lea rcx, [rcx + rax * 8]
    mov edx, [rcx + 4]
    mov ecx, [rcx]
    mov r8d, ebx
    call gv_put
    jmp .copy
.copied:
    mov ecx, dword [g_ntok]
    mov edx, ecx
    dec ecx
    xor r8d, r8d
    call gv_put
    ; teks salinannya ikut makan tempat
    mov eax, [gv_len]
    add [g_src_len], rax
    mov rax, [gv_out]
    mov [g_tokens], rax
    mov eax, [gv_on]
    mov [g_ntok], rax
    xor eax, eax
    mov [g_fns], rax
    mov [g_nfn], rax
    mov [g_npar], rax
    mov [g_ncall], eax
    call parse
    ENDF
