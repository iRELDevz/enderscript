; fungsi rekursif ditulis ulang jadi loop, sebelum optimizernya jalan:
;   return f(..)               -> modalnya diisi ulang, balik ke awal. ga ada panggilan
;   return a + f(..), a * f(..) -> a dikumpulin di variabel, sisanya sama kayak di atas
;   return g(..), g manggil f  -> isi g dipindah ke sini, jadi sama lagi kayak di atas
; yang masih harus manggil: 'if ..: return ..' di awal fungsinya dicek di tempat manggilnya (fungsi penjaga),
; jadi lapis terakhirnya ga pernah beneran dipanggil.
; fungsi angka yang hasilnya cuma tergantung modalnya, terus manggil dirinya lebih dari sekali: hasilnya
; dicatat di array, jadi modal yang sama cuma dihitung sekali.
; hasilnya statement biasa: loops(2147483647) sama break, jadi semua optimasi loop kepake juga.
; semuanya disalin ke daftar baru, daftar lamanya ga diubah.

%define RC_PARS 16              ; modal lebih dari ini: biarin
%define RC_SIZE 2000            ; statement
%define RC_FUEL 4000            ; statement yang boleh disalin per fungsi, sekalian yang coba-coba
%define RC_INTO 120             ; fungsi segede ini (token) masih boleh dipindah ke pemanggilnya
%define RC_COPY 100              ; fungsi sekecil ini (token) badannya ditempel sekali lagi di tempat manggilnya
%define RC_MORE 0x100000         ; tempat tambahan paling banyak
%define RC_DEEP 3               ; lapis pindahan
%define RW_MAX 12
%define RW_BIG 0x100000
%define RL_CALL 1               ; isi ekspresi: manggil fungsi
%define RL_FAIL 2               ; bisa error
%define RL_OUT  4               ; baca variabel program
%define RL_SUB  8               ; baca variabel yang lagi diganti
%define RL_RAND 16              ; ada angka acaknya
%define RM_SIZE 40

BSS
rs_base resq 1                  ; statement baru
rs_map  resq 1                  ; statement lama -> baru
rs_n    resd 1
rs_lim  resd 1
rl_base resq 1                  ; panggilan baru (g_calls), per statement (g_scall)
rl_sc   resq 1
rl_n    resd 1
rl_lim  resd 1
rp_lim  resd 1                  ; batas node, akar, potongan teks, variabel, catatan sentuhan
rr_lim  resd 1
rk_lim  resd 1
rv_lim  resd 1
rt_lim  resd 1
rf_old  resq 1                  ; fungsi sebelum diubah
rc_top0 resq 3                  ; kalo tempatnya penuh: balik ke rc_func yang ini
rc_fn   resd 1                  ; fungsi aslinya yang lagi ditulis
rc_own  resd 1                  ; hasilnya jadi fungsi nomor berapa
rc_c0   resd 1                  ; panggilannya mulai dari sini
rc_t0   resd 1                  ; catatan sentuhannya juga
rc_n0   resd 1                  ; banyaknya fungsi sebelum nambah
rc_memo resd 1                  ; 1 = hasilnya dicatat
rm_arr  resd 1                  ; array catatannya
rm_far  resd 1                  ; fungsi buat modal yang ga muat dicatat, -1 = badannya juga
rm_out  resd 1                  ; 1 = lagi nulis kebalikannya: ada modal yang ga muat
rm_lim  resd 1                  ; modal dari 0 sampai sebelum ini yang dicatat
rc_new  resd 1                  ; def barunya
rc_base resd 1                  ; variabel barunya mulai dari sini
rc_loop resd 1                  ; 1 = jadi loop
rc_top  resd 1                  ; statement loopnya
rc_back resd 1                  ; berapa kali balik ke awal
rc_self resd 1                  ; panggilan ke dirinya yang masih sisa
rc_ops  resd 1                  ; 1 = butuh variabel jumlah, 2 = butuh variabel kali
rc_opt  resd 1                  ; yang dibutuhin return yang lagi dicek
rc_acc  resd 1                  ; variabel jumlah, -1 = ga ada
rc_mul  resd 1                  ; variabel kali, -1 = ga ada
rc_pass resd 1                  ; 1 = jumlahnya ikut jadi modal
rc_ward resd 1                  ; fungsi penjaganya + 1, 0 = ga ada
rc_nest resd 1                  ; lagi di dalam berapa loop asli
rc_fuel resd 1
rc_cost resd 1                  ; gedenya yang dipindah ke sini
rc_subv resd 1                  ; variabel yang diganti sama isinya, -1 = ga ada
rc_subx resd 1
rc_subt resd 1                  ; token statementnya, buat nomor baris
rc_thru resd 1                  ; 1 = panggilan ujungnya ada di dalam isi variabel itu
rc_refv resd 1                  ; variabel yang dicari rc_ref
rc_vf   resq 1                  ; per variabel lama: 1 = ada deklarasinya, 2 = adanya mulai dari for
ra_val  resd RC_PARS            ; rc_again: node nilai barunya. -1 = ga ada, di bawah itu = titipan
; rc_way: variabel yang nilainya masih modal + angka: nomornya, angkanya
rw_n    resd 1
rw_tab  resd RW_MAX * 2
rw_dir  resd 1                  ; 1 = modalnya pernah turun, 2 = pernah naik
rw_lo   resd 1                  ; jalan keluar yang lain kenanya kalo modalnya segini: paling kecil, paling gede
rw_hi   resd 1
; badan siapa yang lagi disalin
cx_fn   resd 1
cx_vlo  resd 1
cx_vhi  resd 1
cx_new  resd 1
cx_def  resd 1
cx_rvar resd 1
cx_deep resd 1
; 'if' pertama fungsinya
sh_if   resd 1                  ; statementnya, 0 = ga bisa dipake
sh_inv  resd 1                  ; 1 = berentinya kalo kondisinya salah
sh_in   resd 4                  ; yang diulang: dua potong, dari..sampai
sh_out  resd 4                  ; yang jalan pas berenti
CODE

%macro FNO 2                    ; %1 = alamat fungsi nomor %2 sebelum diubah
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 7
    add %1, [rf_old]
%endmacro
%macro RST 2                    ; %1 = alamat statement baru nomor %2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 5
    add %1, [rs_base]
%endmacro

; ---- tempat baru

; tempatnya penuh. ga usah diterusin dari sini: langsung balik ke rc_func, fungsinya dipake apa adanya
rc_full:
    FRAME_BACK rc_top0
    jmp rc_func.full

rc_pnew:
    mov eax, dword [g_nparts]
    cmp eax, [rp_lim]
    jae rc_full
    inc dword [g_nparts]
    PART rdx, eax
    ret

; akar baru: node ecx
rc_root:
    mov eax, dword [g_nroots]
    cmp eax, [rr_lim]
    jae rc_full
    inc dword [g_nroots]
    mov rdx, [g_roots]
    mov [rdx + rax * 4], ecx
    ret

; variabel baru jenis ecx -> eax
rc_vnew:
    mov eax, dword [g_nvars]
    cmp eax, [rv_lim]
    jae rc_full
    inc dword [g_nvars]
    VARP rdx, eax
    ZERO8 rdx
    ZERO8 rdx + 8
    ZERO8 rdx + 16
    ZERO8 rdx + 24
    mov [rdx + VR_TYPE], cx
    mov ecx, [rc_own]
    inc ecx
    mov [rdx + VR_FN], ecx
    ret

; statement baru jenis ecx, token edx, variabel r8d -> eax = nomornya, rdx = alamatnya
rc_put:
    mov r9d, edx
    mov eax, [rs_n]
    cmp eax, [rs_lim]
    jae rc_full
    inc dword [rs_n]
    RST rdx, eax
    ZERO8 rdx
    ZERO8 rdx + 8
    ZERO8 rdx + 16
    ZERO8 rdx + 24
    mov [rdx + S_KIND], cx
    mov [rdx + S_TOK], r9d
    mov [rdx + S_VAR], r8d
    ret

; catat panggilan fungsi ecx di node edx, punya statement berikutnya
rc_note:
    mov eax, [rl_n]
    cmp eax, [rl_lim]
    jae rc_full
    inc dword [rl_n]
    mov r9d, eax
    shl r9, 4
    add r9, [rl_base]
    mov [r9 + 4], ecx
    mov [r9 + 12], edx
    mov ecx, [rs_n]
    mov [r9], ecx
    mov rdx, [rl_sc]
    lea rdx, [rdx + rcx * 4]
    mov ecx, [rdx]
    mov [r9 + 8], ecx
    inc eax
    mov [rdx], eax
    ret

; keadaan sekarang disimpen di rcx (RM_SIZE byte) / dibalikin
rc_save:
    mov eax, [rs_n]
    mov [rcx], eax
    mov eax, dword [g_nparts]
    mov [rcx + 4], eax
    mov eax, dword [g_nroots]
    mov [rcx + 8], eax
    mov eax, dword [g_npieces]
    mov [rcx + 12], eax
    mov eax, dword [g_nvars]
    mov [rcx + 16], eax
    mov eax, [rl_n]
    mov [rcx + 20], eax
    mov eax, [g_nfvl]
    mov [rcx + 24], eax
    mov eax, [rc_self]
    mov [rcx + 28], eax
    mov eax, [rc_ops]
    mov [rcx + 32], eax
    mov eax, [rc_cost]
    mov [rcx + 36], eax
    ret
rc_undo:
    mov eax, [rcx]
    mov edx, [rs_n]
    mov [rs_n], eax
    mov r8, [rl_sc]
.l:
    mov dword [r8 + rdx * 4], 0
    cmp edx, eax
    je .r
    dec edx
    jmp .l
.r:
    mov eax, [rcx + 4]
    mov dword [g_nparts], eax
    mov eax, [rcx + 8]
    mov dword [g_nroots], eax
    mov eax, [rcx + 12]
    mov dword [g_npieces], eax
    mov eax, [rcx + 16]
    mov dword [g_nvars], eax
    mov eax, [rcx + 20]
    mov [rl_n], eax
    mov eax, [rcx + 24]
    mov [g_nfvl], eax
    mov eax, [rcx + 28]
    mov [rc_self], eax
    mov eax, [rcx + 32]
    mov [rc_ops], eax
    mov eax, [rcx + 36]
    mov [rc_cost], eax
    ret

; ---- salin node

; variabel lama ecx -> eax = yang baru. edx r8 ke atas tetep
rc_var:
    mov eax, ecx
    cmp ecx, [cx_vlo]
    jb .r
    cmp ecx, [cx_vhi]
    jae .r
    sub eax, [cx_vlo]
    add eax, [cx_new]
.r:
    ret

; node isi variabel baru ecx -> eax
rc_vnode:
    push rcx
    push rcx
    call rc_pnew
    pop rcx
    pop rcx
    mov [rdx + V_DATA], ecx
    mov dword [rdx + V_DATA + 4], 0
    VARP rcx, ecx
    mov ecx, [rcx + VR_TYPE]
    mov byte [rdx + V_KIND], VK_VAR
    mov byte [rdx + V_NEG], 0
    mov [rdx + V_TYPE], cl
    mov byte [rdx + V_BAD], 0
    mov dword [rdx + V_TOK], 0
    ret

; node angka ecx -> eax
rc_int:
    push rcx
    push rcx
    call rc_pnew
    pop rcx
    pop rcx
    mov [rdx + V_DATA], ecx
    mov dword [rdx + V_DATA + 4], 0
    mov byte [rdx + V_KIND], VK_INT
    mov byte [rdx + V_NEG], 0
    mov byte [rdx + V_TYPE], TY_INT
    mov byte [rdx + V_BAD], 0
    mov dword [rdx + V_TOK], 0
    ret

; node hitungan: edx (operasi ecx) r8d -> eax
rc_op:
    push rcx
    push rdx
    push r8
    push r8
    call rc_pnew
    pop r8
    pop r8
    mov [rdx + V_DATA + 4], r8d
    pop r8
    mov [rdx + V_DATA], r8d
    pop rcx
    mov byte [rdx + V_KIND], VK_EXPR
    mov [rdx + V_NEG], cl
    mov byte [rdx + V_TYPE], TY_INT
    mov byte [rdx + V_BAD], 0
    mov dword [rdx + V_TOK], 0
    ret

; node lama ecx disalin -> eax
FUNC rc_node
    PART rsi, ecx
    cmp byte [rsi + V_KIND], VK_CALL
    je .call
    call rc_pnew
    mov edi, eax
    mov rbx, rdx
    mov eax, [rsi]
    mov [rbx], eax
    mov eax, [rsi + 4]
    mov [rbx + 4], eax
    mov eax, [rsi + 8]
    mov [rbx + 8], eax
    mov eax, [rsi + 12]
    mov [rbx + 12], eax
    movzx eax, byte [rsi + V_KIND]
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_EXPR
    jb .r
    je .op
    cmp eax, VK_AND
    ja .r
.two:
    mov ecx, [rsi + V_DATA]
    call rc_node
    mov [rbx + V_DATA], eax
.right:
    mov ecx, [rsi + V_DATA + 4]
    call rc_node
    mov [rbx + V_DATA + 4], eax
    jmp .r
.op:
    cmp byte [rsi + V_NEG], OP_NEG
    jne .two
    mov ecx, [rsi + V_DATA]
    call rc_node
    mov [rbx + V_DATA], eax
    jmp .r
.elem:
    mov ecx, [rsi + V_DATA]
    call rc_var
    mov [rbx + V_DATA], eax
    jmp .right
.var:
    mov ecx, [rsi + V_DATA]
    call rc_var
    mov [rbx + V_DATA], eax
    jmp .r
.call:
    mov edx, -1
    call rc_call
    mov edi, eax
.r:
    mov eax, edi
    ENDF

; panggilan di node lama ecx disalin -> eax. edx = variabel jumlah yang ikut jadi modal, -1 = ga ada
FUNC rc_call, 16
    mov [L(0)], edx
    PART rsi, ecx
    mov r12d, [rsi + V_DATA]
    call rc_pnew
    mov edi, eax
    mov rbx, rdx
    mov eax, [rsi]
    mov [rbx], eax
    mov eax, [rsi + V_TOK]
    mov [rbx + V_TOK], eax
    mov [rbx + V_DATA], r12d
    mov dword [rbx + V_DATA + 4], NO_EXPR
    lea r13, [rbx + V_DATA + 4]
    mov r14d, [rsi + V_DATA + 4]
    xor r15d, r15d
.arg:
    cmp r14d, NO_EXPR
    je .args
    PART rsi, r14d
    mov r14d, [rsi + V_DATA + 4]
    mov ecx, [rsi + V_DATA]
    call rc_node
    mov ecx, eax
    call .add
    jmp .arg
.args:
    cmp dword [L(0)], -1
    je .go
    ; yang ga ditulis: nilai bawaannya
    FNO rsi, r12d
.def:
    cmp r15d, [rsi + FN_NPAR]
    jae .acc
    mov eax, [rsi + FN_PAR]
    add eax, r15d
    shl rax, 4
    add rax, [g_pars]
    mov ecx, [rax + PR_DEF]
    call .add
    jmp .def
.acc:
    mov ecx, [L(0)]
    call rc_vnode
    mov ecx, eax
    call .add
.go:
    cmp r12d, [rc_fn]
    jne .note
    inc dword [rc_self]
    mov eax, [rc_ward]
    test eax, eax
    jz .note
    lea r12d, [eax - 1]
    mov [rbx + V_DATA], r12d
.note:
    mov ecx, r12d
    mov edx, edi
    call rc_note
    mov eax, edi
    ENDF
; satu modal lagi: node ecx
.add:
    push rcx
    call rc_pnew
    pop rcx
    mov [rdx + V_DATA], ecx
    mov dword [rdx + V_DATA + 4], NO_EXPR
    mov byte [rdx + V_KIND], VK_ARG
    mov byte [rdx + V_NEG], 0
    mov byte [rdx + V_TYPE], 0
    mov byte [rdx + V_BAD], 0
    mov dword [rdx + V_TOK], 0
    mov [r13], eax
    lea r13, [rdx + V_DATA + 4]
    inc r15d
    ret

; kondisi lama ecx disalin -> eax. edx = 1: dibalik
FUNC rc_cond
    mov r12d, edx
    call rc_node
    test r12d, r12d
    jz .r
    mov ebx, eax
    mov ecx, eax
    call .flip
    mov eax, ebx
.r:
    ENDF
.flip:
    push rbx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_BOOL
    je .bool
    cmp eax, VK_CMP
    je .cmp
    ; and jadi or, or jadi and
    xor eax, VK_AND ^ VK_OR
    mov [rbx + V_KIND], al
    mov ecx, [rbx + V_DATA]
    call .flip
    mov ecx, [rbx + V_DATA + 4]
    pop rbx
    jmp .flip
.bool:
    xor dword [rbx + V_DATA], 1
    pop rbx
    ret
.cmp:
    movzx eax, byte [rbx + V_NEG]
    lea rcx, [rc_flips]
    mov al, [rcx + rax - 1]
    mov [rbx + V_NEG], al
    pop rbx
    ret
RODATA
rc_flips db CMP_ISNOT, CMP_IS, CMP_GE, CMP_LE, CMP_GT, CMP_LT
CODE_AFTER_RODATA

; isi node lama ecx -> eax = RL_*
FUNC rc_look
    PART rbx, ecx
    xor esi, esi
    test byte [rbx + V_BAD], VB_FAIL
    jz .kind
    mov esi, RL_FAIL
.kind:
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_CALL
    je .call
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_EXPR
    jb .r
    je .op
    cmp eax, VK_AND
    ja .r
.two:
    mov ecx, [rbx + V_DATA]
    call rc_look
    or esi, eax
.right:
    mov ecx, [rbx + V_DATA + 4]
    call rc_look
    or esi, eax
    jmp .r
.op:
    cmp byte [rbx + V_NEG], OP_RAND
    jne .op_neg
    or esi, RL_RAND
.op_neg:
    cmp byte [rbx + V_NEG], OP_NEG
    jne .two
    mov ecx, [rbx + V_DATA]
    call rc_look
    or esi, eax
    jmp .r
.elem:
    or esi, RL_OUT
    jmp .right
.call:
    or esi, RL_CALL | RL_FAIL
    mov ebx, [rbx + V_DATA + 4]
.arg:
    cmp ebx, NO_EXPR
    je .r
    PART rdi, ebx
    mov ebx, [rdi + V_DATA + 4]
    mov ecx, [rdi + V_DATA]
    call rc_look
    or esi, eax
    jmp .arg
.var:
    mov ecx, [rbx + V_DATA]
    cmp ecx, [rc_subv]
    jne .own
    or esi, RL_SUB
.own:
    cmp ecx, [cx_vlo]
    jb .out
    cmp ecx, [cx_vhi]
    jb .r
.out:
    or esi, RL_OUT
.r:
    mov eax, esi
    ENDF

; node lama ecx baca variabel lama edx? eax = 1 kalo iya
rc_ref:
    mov [rc_refv], edx
FUNC rc_ref_go
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_CALL
    je .call
    cmp eax, VK_ELEM
    je .right
    cmp eax, VK_EXPR
    jb .no
    je .op
    cmp eax, VK_AND
    ja .no
.two:
    mov ecx, [rbx + V_DATA]
    call rc_ref_go
    test eax, eax
    jnz .r
.right:
    mov ecx, [rbx + V_DATA + 4]
    call rc_ref_go
    jmp .r
.op:
    cmp byte [rbx + V_NEG], OP_NEG
    jne .two
    mov ecx, [rbx + V_DATA]
    call rc_ref_go
    jmp .r
.call:
    mov ebx, [rbx + V_DATA + 4]
.arg:
    cmp ebx, NO_EXPR
    je .no
    PART rdi, ebx
    mov ebx, [rdi + V_DATA + 4]
    mov ecx, [rdi + V_DATA]
    call rc_ref_go
    test eax, eax
    jnz .r
    jmp .arg
.var:
    mov ecx, [rbx + V_DATA]
    cmp ecx, [rc_refv]
    jne .no
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; ---- salin statement

; isi variabel baru ecx = node baru edx (-1 = nol), token r8d
FUNC rc_set
    mov ebx, ecx
    mov esi, edx
    mov ecx, SK_ASSIGN
    mov edx, r8d
    mov r8d, ebx
    call rc_put
    mov rdi, rdx
    VARP rcx, ebx
    mov ecx, [rcx + VR_TYPE]
    mov [rdi + S_MODE], cx
    cmp esi, -1
    je .r
    mov eax, dword [g_nroots]
    mov [rdi + S_PARTS], eax
    mov dword [rdi + S_NPARTS], 1
    mov ecx, esi
    call rc_root
.r:
    ENDF

; statement lama ecx disalin -> eax = nomor barunya
FUNC rc_copy, 48
    mov r12d, ecx
    STMT rsi, ecx
    mov edi, [rsi + S_NPARTS]
    xor ebx, ebx
    ; akarnya harus berjejer: node-nya dulu, akarnya langsung sesudah itu
    mov eax, dword [g_nroots]
    mov [L(0)], eax
.root:
    cmp ebx, edi
    jae .roots
    mov eax, [rsi + S_PARTS]
    add eax, ebx
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    call rc_node
    mov ecx, eax
    call rc_root
    inc ebx
    jmp .root
.roots:
    movzx r13d, word [rsi + S_KIND]
    mov r14d, [rsi + S_MODETOK]
    cmp r13d, SK_INPUT
    jne .put
    cmp r14d, NO_TOKEN
    je .put
    mov ecx, r14d
    call rc_node
    mov r14d, eax
.put:
    mov ecx, r13d
    mov edx, [rsi + S_TOK]
    mov r8d, [rsi + S_VAR]
    call rc_put
    mov [L(4)], eax
    mov rbx, rdx
    mov rcx, [rs_map]
    mov [rcx + r12 * 4], eax
    mov ax, [rsi + S_MODE]
    mov [rbx + S_MODE], ax
    mov [rbx + S_NPARTS], edi
    mov eax, [L(0)]
    mov [rbx + S_PARTS], eax
    mov [rbx + S_MODETOK], r14d
    mov eax, [rsi + S_NPIECES]
    mov [rbx + S_NPIECES], eax
    mov eax, [rsi + S_PIECES]
    mov [rbx + S_PIECES], eax
    cmp r13d, SK_DECL
    je .var
    cmp r13d, SK_ASSIGN
    je .var
    cmp r13d, SK_FOR
    je .loop
    cmp r13d, SK_LOOPS
    je .loop
    cmp r13d, SK_ASET
    je .var
    cmp r13d, SK_INPUT
    je .var
    cmp r13d, SK_OUT
    je .pieces
    jmp .r
.loop:
    ; takedata
    test r14d, r14d
    jz .var
    mov rcx, [rs_map]
    mov eax, [rcx + r14 * 4 - 4]
    inc eax
    mov [rbx + S_MODETOK], eax
.var:
    mov ecx, [rsi + S_VAR]
    call rc_var
    mov [rbx + S_VAR], eax
    cmp r13d, SK_INPUT
    jne .r
.pieces:
    mov eax, dword [g_npieces]
    mov [rbx + S_PIECES], eax
    mov r14d, [rsi + S_PIECES]
    mov r15d, [rsi + S_NPIECES]
.p:
    test r15d, r15d
    jz .r
    dec r15d
    mov eax, dword [g_npieces]
    cmp eax, [rk_lim]
    jae rc_full
    inc dword [g_npieces]
    shl rax, 4
    add rax, [g_pieces]
    mov rbx, rax
    mov r13d, r14d
    inc r14d
    shl r13, 4
    add r13, [g_pieces]
    mov eax, [r13 + P_KIND]
    mov [rbx + P_KIND], eax
    mov ecx, [r13 + P_B]
    mov [rbx + P_B], ecx
    mov ecx, [r13 + P_A]
    mov [rbx + P_A], ecx
    cmp eax, PK_TEXT
    je .p
    cmp eax, PK_EXPR
    jae .p_node
    call rc_var
    mov [rbx + P_A], eax
    jmp .p
.p_node:
    ; node-nya salah satu akar statement ini
    xor edx, edx
.p_find:
    cmp edx, edi
    jae .p
    mov eax, [rsi + S_PARTS]
    add eax, edx
    mov r8, [g_roots]
    cmp [r8 + rax * 4], ecx
    je .p_found
    inc edx
    jmp .p_find
.p_found:
    add edx, [L(0)]
    mov eax, [r8 + rdx * 4]
    mov [rbx + P_A], eax
    jmp .p
.r:
    mov eax, [L(4)]
    ENDF

; ---- return

; fungsi ecx boleh dipindah ke sini? nz kalo iya
rc_can:
    mov eax, [cx_deep]
    cmp eax, RC_DEEP
    jae .no
    cmp dword [rc_fuel], 0
    jle .no
    FNO rdx, ecx
    mov eax, [rdx + FN_FLAG]
    test eax, FF_SEEN
    jz .no
    test eax, FF_OPEN
    jnz .no
    cmp dword [rdx + FN_COST], RC_INTO
    ja .no
    FNO rax, [rc_fn]
    mov eax, [rax + FN_TYPE]
    cmp eax, [rdx + FN_TYPE]
    jne .no
    push rcx
    call rc_fit
    pop rcx
    test eax, eax
    ret
.no:
    xor eax, eax
    test eax, eax
    ret

; badan fungsi ecx ga ada yang aneh-aneh? eax = 1 kalo iya
rc_fit:
    FNO rdx, ecx
    xor eax, eax
    cmp dword [rdx + FN_NPAR], RC_PARS
    ja .r
    mov ecx, [rdx + FN_STMT]
    STMT rdx, ecx
    mov ecx, [rdx + S_PIECES]
    mov r8d, ecx
    sub r8d, [rdx + S_VAR]
    STMT r8, ecx
    xor ecx, ecx
.l:
    add rdx, S_SIZE
    cmp rdx, r8
    jae .ok
    inc ecx
    cmp ecx, RC_SIZE
    ja .r
    cmp word [rdx + S_KIND], SK_ADECL
    je .r
    cmp word [rdx + S_KIND], SK_GROUP
    jne .l
    test word [rdx + S_MODE], 1
    jz .l
    ret
.ok:
    inc eax
.r:
    ret

; nilai lama ecx yang di-return ujungnya manggil fungsi yang bisa dijadiin loop? eax = 1 kalo iya,
; rc_opt = yang dibutuhin
FUNC rc_find
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_CALL
    je .call
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_EXPR
    jne .no
    movzx r12d, byte [rbx + V_NEG]
    cmp r12d, OP_NEG
    je .neg
    cmp r12d, OP_MUL
    ja .no
    mov ecx, [rbx + V_DATA]
    call rc_look
    mov esi, eax
    mov ecx, [rbx + V_DATA + 4]
    call rc_look
    mov edi, eax
    test edi, RL_CALL | RL_SUB
    jz .left
    ; panggilannya di kanan: yang kiri emang dihitung duluan (kalo variabel ganti: harus bisa digeser)
    mov ecx, 1
    cmp r12d, OP_MUL
    jne .right_sub
    mov ecx, 2
    jmp .right_ops
.right_sub:
    cmp r12d, OP_SUB
    jne .right_ops
    mov ecx, 3
.right_ops:
    or [rc_opt], ecx
    test esi, RL_SUB
    jnz .no
    test edi, RL_SUB
    jz .right_go
    test esi, RL_CALL | RL_FAIL | RL_OUT
    jnz .no
.right_go:
    mov ecx, [rbx + V_DATA + 4]
    call rc_find
    jmp .r
.left:
    ; di kiri: yang kanan jadi dihitung duluan, jadi harus ga peduli kapan dihitungnya
    test esi, RL_CALL | RL_SUB
    jz .no
    test edi, RL_FAIL | RL_OUT
    jnz .no
    mov ecx, 1
    cmp r12d, OP_MUL
    jne .left_ops
    mov ecx, 2
.left_ops:
    or [rc_opt], ecx
    mov ecx, [rbx + V_DATA]
    call rc_find
    jmp .r
.neg:
    or dword [rc_opt], 2
    mov ecx, [rbx + V_DATA]
    call rc_find
    jmp .r
.var:
    mov eax, [rbx + V_DATA]
    cmp eax, [rc_subv]
    jne .no
    mov esi, eax
    mov dword [rc_thru], 1
    mov dword [rc_subv], -1
    mov ecx, [rc_subx]
    call rc_find
    mov [rc_subv], esi
    jmp .r
.call:
    mov ecx, [rbx + V_DATA]
    mov eax, 1
    cmp ecx, [rc_fn]
    je .r
    call rc_can
    mov eax, 1
    jnz .r
.no:
    xor eax, eax
.r:
    ENDF

; jumlahnya ditambah node lama ecx. edx = 1: dikurang. token r8d
FUNC rc_plus
    mov esi, ecx
    mov edi, edx
    mov r12d, r8d
    cmp dword [rc_acc], -1
    jne .go
    ; masih nyoba: panggilan di dalamnya tetep kehitung
    call rc_node
    jmp .r
.go:
    PART rbx, ecx
    call rc_look
    test eax, RL_CALL
    jz .one
    cmp byte [rbx + V_KIND], VK_CALL
    je .call
    cmp byte [rbx + V_KIND], VK_EXPR
    jne .one
    movzx r13d, byte [rbx + V_NEG]
    cmp r13d, OP_SUB
    ja .one
    ; satu-satu, biar panggilannya bisa langsung nerusin jumlahnya
    mov ecx, [rbx + V_DATA]
    mov edx, edi
    mov r8d, r12d
    call rc_plus
    mov ecx, [rbx + V_DATA + 4]
    lea edx, [r13d - OP_ADD]
    xor edx, edi
    mov r8d, r12d
    call rc_plus
    jmp .r
.call:
    mov eax, [rbx + V_DATA]
    cmp eax, [rc_fn]
    jne .one
    test edi, edi
    jnz .one
    cmp dword [rc_pass], 0
    je .one
    mov ecx, esi
    mov edx, [rc_acc]
    call rc_call
    mov edx, eax
    jmp .set
.one:
    mov ecx, esi
    call rc_node
    mov esi, eax
    mov ecx, [rc_mul]
    cmp ecx, -1
    je .sum
    call rc_vnode
    mov ecx, OP_MUL
    mov edx, eax
    mov r8d, esi
    call rc_op
    mov esi, eax
.sum:
    mov ecx, [rc_acc]
    call rc_vnode
    mov edx, eax
    lea ecx, [edi + OP_ADD]
    mov r8d, esi
    call rc_op
    mov edx, eax
.set:
    mov ecx, [rc_acc]
    mov r8d, r12d
    call rc_set
.r:
    ENDF

; pengalinya dikali node lama ecx (-1 = dikali minus satu). token edx
FUNC rc_times
    mov esi, ecx
    mov r12d, edx
    mov edi, -1
    cmp ecx, -1
    je .go
    call rc_node
    mov edi, eax
.go:
    cmp dword [rc_mul], -1
    je .r
    mov ecx, [rc_mul]
    call rc_vnode
    mov edx, eax
    mov ecx, OP_NEG
    mov r8d, NO_EXPR
    cmp edi, -1
    je .op
    mov ecx, OP_MUL
    mov r8d, edi
.op:
    call rc_op
    mov ecx, [rc_mul]
    mov edx, eax
    mov r8d, r12d
    call rc_set
.r:
    ENDF

; return nilai lama ecx (rc_find udah bilang bisa). token edx, r8d = 2 kalo sesudah ini ujung loopnya
FUNC rc_apply
    mov r12d, edx
    mov r13d, r8d
    mov esi, ecx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_CALL
    je .call
    cmp eax, VK_VAR
    je .var
    movzx edi, byte [rbx + V_NEG]
    cmp edi, OP_NEG
    je .neg
    mov ecx, [rbx + V_DATA + 4]
    call rc_look
    test eax, RL_CALL | RL_SUB
    jz .left
    mov ecx, [rbx + V_DATA]
    cmp edi, OP_MUL
    je .r_mul
    call .plus
    cmp edi, OP_SUB
    jne .r_go
    mov ecx, -1
.r_mul:
    mov edx, r12d
    call rc_times
.r_go:
    mov ecx, [rbx + V_DATA + 4]
    jmp .down
.left:
    mov ecx, [rbx + V_DATA + 4]
    cmp edi, OP_MUL
    je .l_mul
    xor edx, edx
    cmp edi, OP_SUB
    jne .l_add
    inc edx
.l_add:
    call .plus_go
    jmp .l_go
.l_mul:
    mov edx, r12d
    call rc_times
.l_go:
    mov ecx, [rbx + V_DATA]
.down:
    mov edx, r12d
    mov r8d, r13d
    call rc_apply
    jmp .r
.neg:
    mov ecx, -1
    mov edx, r12d
    call rc_times
    jmp .l_go
.var:
    mov ebx, [rc_subv]
    mov dword [rc_subv], -1
    mov ecx, [rc_subx]
    mov edx, [rc_subt]
    mov r8d, r13d
    call rc_apply
    mov [rc_subv], ebx
    jmp .r
.call:
    mov ecx, esi
    mov edx, r12d
    mov r8d, r13d
    mov eax, [rbx + V_DATA]
    cmp eax, [rc_fn]
    jne .into
    call rc_again
    jmp .r
.into:
    call rc_into
.r:
    ENDF
.plus:
    xor edx, edx
.plus_go:
    mov r8d, r12d
    jmp rc_plus

; modal diisi ulang dari panggilan di node lama ecx, terus balik ke awal
FUNC rc_again, 8
    mov r12d, edx
    mov [L(0)], r8d
    inc dword [rc_back]
    FNO r13, [rc_fn]
    ; nilai barunya, -1 = ga berubah
    PART rax, ecx
    mov r14d, [rax + V_DATA + 4]
    xor esi, esi
    xor edi, edi                    ; isinya apa aja
    xor r15d, r15d                  ; yang bisa error
.arg:
    cmp esi, [r13 + FN_NPAR]
    jae .args
    call .par
    mov ebx, [rdx + PR_DEF]
    cmp r14d, NO_EXPR
    je .val
    PART rcx, r14d
    mov ebx, [rcx + V_DATA]
    mov r14d, [rcx + V_DATA + 4]
    PART rcx, ebx
    cmp byte [rcx + V_KIND], VK_VAR
    jne .val
    push rax
    mov ecx, [rcx + V_DATA]
    call rc_var
    pop rcx
    cmp eax, ecx
    jne .val
    mov ebx, -1
.val:
    lea rax, [ra_val]
    mov [rax + rsi * 4], ebx
    inc esi
    cmp ebx, -1
    je .arg
    mov ecx, ebx
    call rc_look
    or edi, eax
    test eax, RL_FAIL
    jz .arg
    inc r15d
    jmp .arg
.args:
    test edi, RL_CALL
    jnz .strict
    cmp r15d, 1
    ja .strict
    ; urutannya bebas: yang modalnya ga dibaca yang lain duluan
.pick:
    xor esi, esi
    mov r14d, -1                    ; yang pertama masih nunggu
.p_l:
    cmp esi, [r13 + FN_NPAR]
    jae .p_none
    lea rax, [ra_val]
    mov eax, [rax + rsi * 4]
    cmp eax, -1
    je .p_n
    cmp r14d, -1
    jne .p_try
    ; yang udah dititipin ga usah lagi, nanti muter terus
    test eax, eax
    js .p_try
    mov r14d, esi
.p_try:
    call .needed
    jz .p_do
.p_n:
    inc esi
    jmp .p_l
.p_do:
    call .par
    mov r15d, eax
    lea rax, [ra_val]
    mov ecx, [rax + rsi * 4]
    mov dword [rax + rsi * 4], -1
    call .new
    mov ecx, r15d
    mov edx, eax
    mov r8d, r12d
    call rc_set
    jmp .pick
.p_none:
    cmp r14d, -1
    je .done
    ; muter-muter: satu dititipin dulu
    mov esi, r14d
    call .stash
    jmp .pick
.strict:
    ; harus urut. semua dititipin, kecuali yang terakhir
    xor esi, esi
    mov r14d, -1
.s_l:
    cmp esi, [r13 + FN_NPAR]
    jae .s_last
    lea rax, [ra_val]
    cmp dword [rax + rsi * 4], -1
    je .s_n
    cmp r14d, -1
    je .s_keep
    mov r15d, esi
    mov esi, r14d
    call .stash
    mov esi, r15d
.s_keep:
    mov r14d, esi
.s_n:
    inc esi
    jmp .s_l
.s_last:
    cmp r14d, -1
    je .done
    mov esi, r14d
    call .put
    xor esi, esi
.s_put:
    cmp esi, [r13 + FN_NPAR]
    jae .done
    lea rax, [ra_val]
    cmp dword [rax + rsi * 4], -1
    je .s_put_n
    call .put
.s_put_n:
    inc esi
    jmp .s_put
.done:
    mov ecx, [rc_fn]
    mov edx, [rc_base]
    mov r8d, r12d
    call rc_fresh
    cmp dword [L(0)], 2
    je .r
    mov ecx, SK_CONTINUE
    mov edx, r12d
    mov r8d, [rc_top]
    call rc_put
.r:
    ENDF
; modal ke-esi -> eax = variabel barunya, rdx = catatannya
.par:
    mov edx, [r13 + FN_PAR]
    add edx, esi
    shl rdx, 4
    add rdx, [g_pars]
    mov eax, [rdx + PR_VAR]
    sub eax, [r13 + FN_VLO]
    add eax, [rc_base]
    ret
; nilai ecx (di bawah -1: titipan) -> eax = node barunya
.new:
    test ecx, ecx
    js .n_kept
    sub rsp, 8
    call rc_node
    add rsp, 8
    ret
.n_kept:
    neg ecx
    sub ecx, 2
    jmp rc_vnode
; modal esi diisi nilainya
.put:
    push r15
    call .par
    mov r15d, eax
    lea rax, [ra_val]
    mov ecx, [rax + rsi * 4]
    mov dword [rax + rsi * 4], -1
    test ecx, ecx
    js .pt_kept
    call rc_node
    jmp .pt_go
.pt_kept:
    neg ecx
    sub ecx, 2
    push rcx
    call rc_vnode
    pop rcx
.pt_go:
    mov ecx, r15d
    mov edx, eax
    mov r8d, r12d
    call rc_set
    pop r15
    ret
; nilai modal esi dihitung sekarang, ditaruh di variabel titipan
.stash:
    push rbx
    lea rax, [ra_val]
    mov ebx, [rax + rsi * 4]
    test ebx, ebx
    js .st_r
    call .par
    mov ecx, [rdx + PR_TYPE]
    call rc_vnew
    lea rcx, [ra_val]
    lea edx, [eax + 2]
    neg edx
    mov [rcx + rsi * 4], edx
    push rax
    push rax
    mov ecx, ebx
    sub rsp, 8
    call rc_node
    add rsp, 8
    pop rcx
    pop rcx
    mov edx, eax
    mov r8d, r12d
    call rc_set
.st_r:
    pop rbx
    ret
; modal esi masih dibaca nilai lain yang belum diisi? nz kalo iya
.needed:
    mov eax, [cx_fn]
    cmp eax, [rc_fn]
    jne .nd_no
    push rbx
    call .par
    mov r15d, [rdx + PR_VAR]
    xor ebx, ebx
.nd_l:
    cmp ebx, [r13 + FN_NPAR]
    jae .nd_free
    lea rax, [ra_val]
    mov ecx, [rax + rbx * 4]
    cmp ebx, esi
    je .nd_n
    test ecx, ecx
    js .nd_n
    mov edx, r15d
    call rc_ref
    test eax, eax
    jnz .nd_r
.nd_n:
    inc ebx
    jmp .nd_l
.nd_free:
    xor eax, eax
    test eax, eax
.nd_r:
    pop rbx
    ret
.nd_no:
    xor eax, eax
    test eax, eax
    ret

; panggilan fungsi lain di node lama ecx: badannya dipindah ke sini
FUNC rc_into, 40
    mov r12d, edx
    mov r15d, r8d
    PART rax, ecx
    mov r14d, [rax + V_DATA + 4]
    mov ebx, [rax + V_DATA]
    FNO r13, ebx
    mov eax, [r13 + FN_COST]
    add [rc_cost], eax
    mov rcx, r13
    call rc_block
    mov edi, eax
    ; modalnya
    xor esi, esi
.arg:
    cmp esi, [r13 + FN_NPAR]
    jae .args
    mov eax, [r13 + FN_PAR]
    add eax, esi
    shl rax, 4
    add rax, [g_pars]
    mov ecx, [rax + PR_VAR]
    sub ecx, [r13 + FN_VLO]
    add ecx, edi
    mov [L(32)], ecx
    mov ecx, [rax + PR_DEF]
    cmp r14d, NO_EXPR
    je .val
    PART rcx, r14d
    mov r14d, [rcx + V_DATA + 4]
    mov ecx, [rcx + V_DATA]
.val:
    call rc_node
    mov ecx, [L(32)]
    mov edx, eax
    mov r8d, r12d
    call rc_set
    inc esi
    jmp .arg
.args:
    mov ecx, ebx
    mov edx, edi
    mov r8d, r12d
    call rc_fresh
    lea rcx, [L(0)]
    call rc_cx_keep
    inc dword [cx_deep]
    mov ecx, ebx
    mov edx, edi
    call rc_cx_set
    or dword [r13 + FN_FLAG], FF_OPEN
    mov rcx, r13
    call rc_touch
    mov esi, [r13 + FN_STMT]
    STMT rax, esi
    mov edi, [rax + S_PIECES]
    inc esi
    cmp r15d, 2
    jne .go
    mov ecx, esi
    mov edx, edi
    mov r8d, 1
    call rc_exits
    lea r15d, [eax + 1]
.go:
    mov ecx, esi
    mov edx, edi
    mov r8d, r15d
    call rc_range
    test eax, eax
    jnz .dead
    mov ecx, -1
    mov edx, r12d
    call rc_ret
.dead:
    and dword [r13 + FN_FLAG], ~FF_OPEN
    lea rcx, [L(0)]
    call rc_cx_back
    ENDF

; variabel for fungsi ecx balik jadi nol: kalo loopnya nanti ga jalan, isinya bukan sisa putaran
; sebelumnya. salinannya mulai dari edx, token r8d
FUNC rc_fresh
    mov edi, edx
    mov r12d, r8d
    FNO rbx, ecx
    mov esi, [rbx + FN_VLO]
.l:
    cmp esi, [rbx + FN_VHI]
    jae .r
    mov rax, [rc_vf]
    cmp byte [rax + rsi], 2
    jne .n
    mov ecx, edi
    mov edx, -1
    mov r8d, r12d
    call rc_set
.n:
    inc esi
    inc edi
    jmp .l
.r:
    ENDF

; yang disentuh fungsi rcx (sebelum diubah) ditambahin ke catatan yang ini
rc_touch:
    mov edx, [rcx + FN_TL]
    mov ecx, [rcx + FN_NT]
    mov r8, [g_fvl]
.l:
    test ecx, ecx
    jz .r
    mov eax, [g_nfvl]
    cmp eax, [rt_lim]
    jae rc_full
    inc dword [g_nfvl]
    mov r9d, [r8 + rdx * 4]
    mov [r8 + rax * 4], r9d
    inc edx
    dec ecx
    jmp .l
.r:
    ret

; variabel fungsi rcx (sebelum diubah) disalin -> eax = salinan pertamanya
FUNC rc_block
    mov rbx, rcx
    mov esi, [rbx + FN_VLO]
    mov edi, dword [g_nvars]
.l:
    cmp esi, [rbx + FN_VHI]
    jae .r
    VARP r12, esi
    inc esi
    mov ecx, [r12 + VR_TYPE]
    and ecx, 0xFFFF
    call rc_vnew
    mov ecx, [r12 + VR_TOK]
    mov [rdx + VR_TOK], ecx
    mov ecx, [r12 + VR_LINE]
    mov [rdx + VR_LINE], ecx
    jmp .l
.r:
    mov eax, edi
    ENDF

rc_cx_keep:
    mov eax, [cx_fn]
    mov [rcx], eax
    mov eax, [cx_vlo]
    mov [rcx + 4], eax
    mov eax, [cx_vhi]
    mov [rcx + 8], eax
    mov eax, [cx_new]
    mov [rcx + 12], eax
    mov eax, [cx_def]
    mov [rcx + 16], eax
    mov eax, [cx_rvar]
    mov [rcx + 20], eax
    mov eax, [cx_deep]
    mov [rcx + 24], eax
    ret
rc_cx_back:
    mov eax, [rcx]
    mov [cx_fn], eax
    mov eax, [rcx + 4]
    mov [cx_vlo], eax
    mov eax, [rcx + 8]
    mov [cx_vhi], eax
    mov eax, [rcx + 12]
    mov [cx_new], eax
    mov eax, [rcx + 16]
    mov [cx_def], eax
    mov eax, [rcx + 20]
    mov [cx_rvar], eax
    mov eax, [rcx + 24]
    mov [cx_deep], eax
    ret
; yang disalin sekarang: fungsi ecx, variabel barunya mulai edx
rc_cx_set:
    mov [cx_fn], ecx
    mov [cx_new], edx
    FNO rax, ecx
    mov ecx, [rax + FN_VLO]
    mov [cx_vlo], ecx
    mov ecx, [rax + FN_VHI]
    mov [cx_vhi], ecx
    mov ecx, [rax + FN_STMT]
    mov [cx_def], ecx
    mov ecx, [rax + FN_RVAR]
    mov [cx_rvar], ecx
    ret

; return biasa: nilai lama ecx (-1 = ga ada), token edx
FUNC rc_ret
    mov r12d, edx
    mov esi, ecx
    FNO rbx, [rc_fn]
    mov edi, [rbx + FN_RVAR]
    cmp edi, -1
    je .jump
    sub edi, [rbx + FN_VLO]
    add edi, [rc_base]
    cmp esi, -1
    jne .value
    ; ga ada nilainya: nol, jadi tinggal jumlahnya
    mov ecx, [rc_acc]
    cmp ecx, -1
    je .jump
    call rc_vnode
    mov esi, eax
    jmp .set
.value:
    mov ecx, esi
    call rc_node
    mov esi, eax
    mov ecx, [rc_mul]
    cmp ecx, -1
    je .sum
    call rc_vnode
    mov edx, eax
    mov ecx, OP_MUL
    mov r8d, esi
    call rc_op
    mov esi, eax
.sum:
    mov ecx, [rc_acc]
    cmp ecx, -1
    je .set
    call rc_vnode
    mov edx, eax
    mov ecx, OP_ADD
    mov r8d, esi
    call rc_op
    mov esi, eax
.set:
    mov ecx, edi
    mov edx, esi
    mov r8d, r12d
    call rc_set
.jump:
    mov ecx, SK_BREAK
    mov edx, r12d
    mov r8d, [rc_new]
    call rc_put
    mov word [rdx + S_MODE], 1
    ENDF

; return nilai lama ecx, token edx, r8d = 2 kalo sesudah ini ujung loopnya. jadi loop kalo bisa
FUNC rc_return, RM_SIZE + 8
    mov esi, ecx
    mov r12d, edx
    mov r13d, r8d
    cmp dword [rc_loop], 0
    je .plain
    cmp dword [rc_nest], 0
    jne .plain
    mov dword [rc_opt], 0
    mov dword [rc_thru], 0
    call rc_find
    test eax, eax
    jz .plain
    cmp dword [rc_thru], 0
    jne .thru
    ; variabelnya cuma dibaca modalnya: isinya dihitung duluan
    call .fill
.thru:
    mov edi, [rc_opt]
    test edi, edi
    jz .try
    FNO rax, [rc_fn]
    cmp dword [rax + FN_TYPE], TY_INT
    jne .plain
.try:
    lea rcx, [L(0)]
    call rc_save
    or [rc_ops], edi
    mov ebx, [rc_back]
    mov ecx, esi
    mov edx, r12d
    mov r8d, r13d
    call rc_apply
    cmp [rc_back], ebx
    jne .r
    lea rcx, [L(0)]
    call rc_undo
.plain:
    call .fill
    mov ecx, esi
    mov edx, r12d
    call rc_ret
.r:
    mov dword [rc_subv], -1
    ENDF
; variabel yang ditunda tadi diisi beneran
.fill:
    mov eax, [rc_subv]
    cmp eax, -1
    je .fill_r
    push rdi
    mov dword [rc_subv], -1
    mov ecx, eax
    call rc_var
    mov edi, eax
    mov ecx, [rc_subx]
    call rc_node
    mov ecx, edi
    mov edx, eax
    mov r8d, [rc_subt]
    call rc_set
    pop rdi
.fill_r:
    ret

; ---- badan fungsi

; statement lama ecx itu return kosong punya fungsi yang lagi disalin? z kalo iya
rc_leave:
    STMT rax, ecx
    cmp word [rax + S_KIND], SK_BREAK
    jne .r
    cmp word [rax + S_MODE], 0
    je .no
    mov eax, [rax + S_VAR]
    cmp eax, [cx_def]
.r:
    ret
.no:
    cmp eax, -1
    ret

; statement lama ecx..edx pasti keluar dari fungsinya? eax = 1 kalo iya.
; r8d = 1: sesudah edx fungsinya emang kelar
FUNC rc_exits
    mov esi, ecx
    mov edi, edx
    mov r15d, r8d
.l:
    xor eax, eax
    cmp esi, edi
    jae .r
    mov ecx, esi
    call rc_leave
    je .yes
    STMT rbx, esi
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_IF
    je .if
    cmp eax, SK_FOR
    je .skip
    cmp eax, SK_LOOPS
    je .skip
    cmp eax, SK_GROUP
    je .group
    cmp eax, SK_ASSIGN
    je .assign
    cmp eax, SK_BREAK
    je .no
    cmp eax, SK_CONTINUE
    je .no
    inc esi
    cmp eax, SK_CALL
    jne .l
    ; manggil dirinya sendiri di ujung
    mov ecx, esi
    call .last
    jz .l
    cmp dword [cx_rvar], -1
    jne .l
    mov eax, [rbx + S_PARTS]
    mov rcx, [g_roots]
    PART rcx, [rcx + rax * 4]
    mov eax, [rcx + V_DATA]
    cmp eax, [rc_fn]
    jne .l
    jmp .yes
.assign:
    inc esi
    mov eax, [rbx + S_VAR]
    cmp eax, [cx_rvar]
    jne .l
    jmp .yes
.group:
    test word [rbx + S_MODE], 2
    jnz .skip
    mov ecx, [rbx + S_PIECES]
    call .last
    mov r8d, eax
    lea ecx, [esi + 1]
    mov edx, [rbx + S_PIECES]
    call rc_exits
    test eax, eax
    jnz .r
.skip:
    mov esi, [rbx + S_PIECES]
    jmp .l
.if:
    mov r12, rbx
    mov ecx, esi
    call lv_else
    mov r13d, eax
    test edx, edx
    jz .if_n
    mov ecx, r13d
    call .last
    mov r14d, eax
    mov r8d, eax
    lea ecx, [esi + 1]
    mov edx, [rbx + S_PIECES]
    call rc_exits
    test eax, eax
    jz .if_n
    mov ecx, [rbx + S_PIECES]
    inc ecx
    mov edx, r13d
    mov r8d, r14d
    call rc_exits
    test eax, eax
    jnz .r
.if_n:
    mov esi, r13d
    jmp .l
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; di statement ecx (sampai edi) fungsinya kelar? eax = 1 / nz kalo iya
.last:
    cmp ecx, edi
    jae .last_end
    call rc_leave
    mov eax, 1
    je .last_yes
    xor eax, eax
.last_yes:
    test eax, eax
    ret
.last_end:
    mov eax, r15d
    test eax, eax
    ret

; statement lama ecx..edx disalin. r8d: sesudahnya 0 = masih ada yang lain, 1 = fungsinya kelar,
; 2 = ujung loopnya. eax = 1 kalo ujungnya ga pernah nyampe
FUNC rc_range, 16
    mov esi, ecx
    mov edi, edx
    mov r15d, r8d
.l:
    xor eax, eax
    cmp esi, edi
    jae .r
    dec dword [rc_fuel]
    STMT r12, esi
    movzx eax, word [r12 + S_KIND]
    cmp eax, SK_IF
    je .if
    cmp eax, SK_FOR
    je .loop
    cmp eax, SK_LOOPS
    je .loop
    cmp eax, SK_GROUP
    je .group
    cmp eax, SK_BREAK
    je .break
    cmp eax, SK_CONTINUE
    je .jump
    cmp eax, SK_ASSIGN
    je .assign
    cmp eax, SK_DECL
    je .decl
    cmp eax, SK_CALL
    je .call
.copy:
    mov ecx, esi
    call rc_copy
    inc esi
    jmp .l

.if:
    mov ecx, esi
    call rc_copy
    mov r13d, eax
    mov ecx, esi
    call lv_else
    mov r14d, eax
    mov [L(0)], edx
    mov ecx, r14d
    call .after
    mov [L(4)], eax
    lea ecx, [esi + 1]
    mov edx, [r12 + S_PIECES]
    mov r8d, eax
    call rc_range
    mov [L(8)], eax
    mov ecx, r13d
    call .close
    cmp dword [L(0)], 0
    je .if_open
    mov ecx, [r12 + S_PIECES]
    STMT rax, ecx
    mov ecx, SK_ELSE
    mov edx, [rax + S_TOK]
    mov r8d, r13d
    call rc_put
    mov r13d, eax
    mov ecx, [r12 + S_PIECES]
    inc ecx
    mov edx, r14d
    mov r8d, [L(4)]
    call rc_range
    and [L(8)], eax
    mov ecx, r13d
    call .close
    mov eax, [L(8)]
    test eax, eax
    jnz .r
.if_open:
    mov esi, r14d
    jmp .l

.loop:
    mov ecx, esi
    call rc_copy
    mov r13d, eax
    inc dword [rc_nest]
    lea ecx, [esi + 1]
    mov edx, [r12 + S_PIECES]
    xor r8d, r8d
    call rc_range
    dec dword [rc_nest]
    jmp .block
.group:
    mov ecx, esi
    call rc_copy
    mov r13d, eax
    mov ecx, [r12 + S_PIECES]
    call .after
    mov r8d, eax
    lea ecx, [esi + 1]
    mov edx, [r12 + S_PIECES]
    call rc_range
    test word [r12 + S_MODE], 2
    jnz .block
    test eax, eax
    jz .block
    mov ecx, r13d
    call .close
    mov eax, 1
    jmp .r
.block:
    mov ecx, r13d
    call .close
    mov esi, [r12 + S_PIECES]
    jmp .l

.break:
    mov ecx, esi
    call rc_leave
    jne .jump
    mov ecx, -1
    mov edx, [r12 + S_TOK]
    call rc_ret
    jmp .dead
.jump:
    mov ecx, esi
    call rc_copy
    RST rdx, eax
    mov eax, [r12 + S_VAR]
    mov rcx, [rs_map]
    mov eax, [rcx + rax * 4]
    mov [rdx + S_VAR], eax
.dead:
    mov eax, 1
    jmp .r

.decl:
    ; "x = .. f(..)" langsung diikutin "return .. x ..": dianggap satu
    call .joined
    jz .copy
    mov ecx, [r12 + S_VAR]
    mov [rc_subv], ecx
    mov eax, [r12 + S_TOK]
    mov [rc_subt], eax
    call .root
    mov [rc_subx], eax
    inc esi
    STMT r12, esi
    jmp .value
.assign:
    mov eax, [r12 + S_VAR]
    cmp eax, [cx_rvar]
    jne .decl
.value:
    ; return: lompatannya (kalo ada) ikut
    lea ecx, [esi + 1]
    call .after
    mov r8d, eax
    cmp ecx, edi
    jae .value_go
    push r8
    push r8
    call rc_leave
    pop r8
    pop r8
    jne .value_go
    lea ecx, [esi + 2]
    call .after
    mov r8d, eax
.value_go:
    call .root
    mov ecx, eax
    mov edx, [r12 + S_TOK]
    call rc_return
    jmp .dead

.call:
    ; panggilan di ujung fungsi yang ga ada hasilnya
    cmp dword [rc_loop], 0
    je .copy
    cmp dword [rc_nest], 0
    jne .copy
    cmp dword [cx_rvar], -1
    jne .copy
    lea ecx, [esi + 1]
    call .after
    test eax, eax
    jz .copy
    mov r13d, eax
    call .root
    mov r14d, eax
    PART rax, r14d
    mov ecx, [rax + V_DATA]
    cmp ecx, [rc_fn]
    je .call_go
    call rc_can
    jz .copy
.call_go:
    mov ecx, r14d
    mov edx, [r12 + S_TOK]
    mov r8d, r13d
    call rc_tail
    test eax, eax
    jnz .r
    jmp .copy
.r:
    ENDF
; sesudah statement ecx (sampai edi, terus r15d) ngapain? -> eax kayak r8d-nya rc_range. ecx tetep
.after:
    mov eax, r15d
    cmp ecx, edi
    jae .a_r
    push rcx
    call rc_leave
    pop rcx
    mov eax, 1
    je .a_r
    xor eax, eax
.a_r:
    ret
; blok baru ecx ujungnya di sini. eax tetep
.close:
    push rax
    RST rdx, ecx
    mov eax, [rs_n]
    mov [rdx + S_PIECES], eax
    pop rax
    ret
; akar pertama statement r12 -> eax. ecx r8 tetep
.root:
    mov eax, [r12 + S_PARTS]
    mov rdx, [g_roots]
    mov eax, [rdx + rax * 4]
    ret
; statement esi (r12) isi variabel angka punya sendiri dari panggilan, terus langsung dipake return? nz kalo iya
.joined:
    cmp dword [rc_loop], 0
    je .j_no
    cmp dword [rc_nest], 0
    jne .j_no
    cmp dword [r12 + S_NPARTS], 1
    jne .j_no
    cmp word [r12 + S_MODE], TY_INT
    jne .j_no
    mov eax, [r12 + S_VAR]
    cmp eax, [cx_vlo]
    jb .j_no
    cmp eax, [cx_vhi]
    jae .j_no
    lea ecx, [esi + 1]
    cmp ecx, edi
    jae .j_no
    STMT rdx, ecx
    cmp word [rdx + S_KIND], SK_ASSIGN
    jne .j_no
    mov eax, [rdx + S_VAR]
    cmp eax, [cx_rvar]
    jne .j_no
    ; return-nya harus beneran make, kalo ga panggilannya ilang
    mov eax, [rdx + S_PARTS]
    mov rcx, [g_roots]
    mov ecx, [rcx + rax * 4]
    mov edx, [r12 + S_VAR]
    call rc_ref
    test eax, eax
    jz .j_no
    call .root
    PART rax, eax
    test byte [rax + V_BAD], VB_FAIL
    ret
.j_no:
    xor eax, eax
    test eax, eax
    ret

; panggilan lama ecx di ujung fungsi tanpa hasil, token edx, r8d kayak rc_range. eax = 0 kalo ga jadi
FUNC rc_tail, RM_SIZE + 8
    mov esi, ecx
    mov edi, edx
    mov r12d, r8d
    lea rcx, [L(0)]
    call rc_save
    mov ebx, [rc_back]
    mov ecx, esi
    mov edx, edi
    mov r8d, r12d
    call rc_apply
    mov eax, 1
    cmp [rc_back], ebx
    jne .r
    lea rcx, [L(0)]
    call rc_undo
    xor eax, eax
.r:
    ENDF

; ---- satu fungsi

; statement lama ecx..edx manggil sesuatu? nz kalo iya
rc_calls:
    mov r8, [g_scall]
.l:
    cmp ecx, edx
    jae .no
    mov eax, [r8 + rcx * 4]
    inc ecx
    test eax, eax
    jz .l
    ret
.no:
    xor eax, eax
    test eax, eax
    ret

; 'if' pertama fungsi rc_fn bisa jadi syarat berentinya? hasilnya di sh_*
FUNC rc_shape
    mov dword [sh_if], 0
    mov dword [sh_inv], 0
    FNO rax, [rc_fn]
    mov ebx, [rax + FN_STMT]
    STMT rax, ebx
    mov edi, [rax + S_PIECES]
    inc ebx
    mov [sh_in], ebx
    mov [sh_in + 4], edi
    mov [sh_in + 8], edi
    mov [sh_in + 12], edi
    cmp ebx, edi
    jae .r
    STMT r12, ebx
    cmp word [r12 + S_KIND], SK_IF
    jne .r
    mov ecx, [r12 + S_PARTS]
    mov rdx, [g_roots]
    mov ecx, [rdx + rcx * 4]
    call rc_look
    test eax, RL_CALL | RL_FAIL
    jnz .r
    mov ecx, ebx
    call lv_else
    mov r13d, eax                   ; ujung semuanya
    mov r14d, edx                   ; ada else-nya
    xor r8d, r8d
    cmp r13d, edi
    jne .inner
    inc r8d
.inner:
    lea ecx, [ebx + 1]
    mov edx, [r12 + S_PIECES]
    call rc_exits
    mov r15d, eax
    lea ecx, [ebx + 1]
    mov edx, [r12 + S_PIECES]
    call rc_calls
    jnz .busy
    ; isinya tinggal keluar
    test r15d, r15d
    jz .r
    mov [sh_if], ebx
    lea eax, [ebx + 1]
    mov [sh_out], eax
    mov eax, [r12 + S_PIECES]
    mov [sh_out + 4], eax
    mov [sh_out + 8], eax
    mov [sh_out + 12], eax
    lea rdx, [sh_in]
.rest:
    ; else-nya, terus sisanya
    mov eax, [r12 + S_PIECES]
    add eax, r14d
    mov [rdx], eax
    mov [rdx + 4], r13d
    mov [rdx + 8], r13d
    mov [rdx + 12], edi
    jmp .r
.busy:
    ; kebalik: yang ngulang di dalam if-nya
    cmp r13d, edi
    je .alone
    test r15d, r15d
    jz .r
.alone:
    mov ecx, [r12 + S_PIECES]
    add ecx, r14d
    mov edx, edi
    call rc_calls
    jnz .r
    mov [sh_if], ebx
    mov dword [sh_inv], 1
    lea eax, [ebx + 1]
    mov [sh_in], eax
    mov eax, [r12 + S_PIECES]
    mov [sh_in + 4], eax
    mov [sh_in + 8], eax
    mov [sh_in + 12], eax
    lea rdx, [sh_out]
    jmp .rest
.r:
    ENDF

; dua potong di rcx disalin, abis itu fungsinya kelar. edx = 1 kalo sesudahnya ujung loop, token r8d
FUNC rc_parts
    mov rbx, rcx
    mov r12d, edx
    mov r13d, r8d
    mov esi, [rbx + 8]
    mov edi, [rbx + 12]
    mov ecx, [rbx]
    mov edx, [rbx + 4]
    cmp esi, edi
    jae .one
    xor r8d, r8d
    call rc_exits
    test eax, eax
    jnz .one
    mov ecx, [rbx]
    mov edx, [rbx + 4]
    xor r8d, r8d
    call rc_range
    mov ecx, esi
    mov edx, edi
    jmp .last
.one:
    mov ecx, [rbx]
    mov edx, [rbx + 4]
.last:
    mov esi, ecx
    mov edi, edx
    test r12d, r12d
    jz .go
    mov r8d, 1
    call rc_exits
    mov r12d, eax
.go:
    mov ecx, esi
    mov edx, edi
    lea r8d, [r12d + 1]
    call rc_range
    test eax, eax
    jnz .r
    mov ecx, -1
    mov edx, r13d
    call rc_ret
.r:
    ENDF

; if baru: kondisi 'if' pertamanya. ecx = 1: dibalik -> eax = nomornya
FUNC rc_if
    mov edx, ecx
    STMT rsi, [sh_if]
    mov eax, [rsi + S_PARTS]
    mov rcx, [g_roots]
    mov ecx, [rcx + rax * 4]
    call rc_cond
    mov ebx, eax
    mov ecx, SK_IF
    mov edx, [rsi + S_TOK]
    xor r8d, r8d
    call rc_put
    mov esi, eax
    mov eax, dword [g_nroots]
    mov [rdx + S_PARTS], eax
    mov dword [rdx + S_NPARTS], 1
    mov ecx, ebx
    call rc_root
    mov eax, esi
    ENDF

; ---- 'if n is 0' yang modalnya selalu gerak ke arah nol

; loopnya baru kelar ditulis, if pertamanya statement ecx. kalo modalnya cuma bisa turun, terus ga ada yang
; keliatan dari luar: 'n is 0' jadi 'n <= 0'. yang kelewatan ketauan sesudah loop (kedaleman), jadi loopnya
; ga butuh counter
FUNC rc_way
    RST rax, ecx
    mov esi, [rax + S_PIECES]
    mov eax, [rax + S_PARTS]
    mov rdx, [g_roots]
    mov ebx, [rdx + rax * 4]
    ; kondisinya: n is a, atau n is a or n is b. angkanya harus berurutan
    xor r12d, r12d
    mov r13d, -1
    mov ecx, ebx
    call .values
    jz .r
    mov eax, r12d
    neg eax
    and eax, r12d
    add eax, r12d
    test eax, r12d
    jnz .r
    mov dword [rw_n], 1
    mov [rw_tab], r13d
    xor eax, eax
    mov [rw_tab + 4], eax
    mov [rw_dir], eax
    mov dword [rw_lo], INT_MAX
    mov dword [rw_hi], INT_MIN
    RST rax, [rc_top]
    mov edx, [rax + S_PIECES]
    mov ecx, esi
    xor r8d, r8d
    call rw_walk
    test eax, eax
    jz .r
    cmp eax, 1
    jne .ends
    call rw_back
    jz .r
.ends:
    ; ecx = angka paling kecil, edx = paling gede
    mov eax, r12d
    xor ecx, ecx
.low:
    test eax, 1
    jnz .low_ok
    shr eax, 1
    inc ecx
    jmp .low
.low_ok:
    lea edx, [ecx - 1]
.high:
    inc edx
    shr eax, 1
    test eax, eax
    jnz .high
    mov eax, [rw_dir]
    cmp eax, 1
    je .down
    cmp eax, 2
    jne .r
    cmp [rw_hi], edx
    jg .r
    mov edi, CMP_GE
    jmp .set
.down:
    cmp [rw_lo], ecx
    jl .r
    mov ecx, edx
    mov edi, CMP_LE
.set:
    call rc_int
    mov esi, eax
    mov ecx, r13d
    call rc_vnode
    PART rcx, ebx
    mov [rcx + V_DATA], eax
    mov [rcx + V_DATA + 4], esi
    mov byte [rcx + V_KIND], VK_CMP
    mov eax, edi
    mov [rcx + V_NEG], al
.r:
    ENDF
; node ecx: angka yang ditunggu masuk ke r12d (bit), modalnya r13d. z kalo bentuknya lain
.values:
    push rbx
    PART rbx, ecx
    cmp byte [rbx + V_KIND], VK_OR
    jne .v_one
    mov ecx, [rbx + V_DATA]
    call .values
    jz .v_r
    mov ecx, [rbx + V_DATA + 4]
    call .values
    jmp .v_r
.v_one:
    cmp byte [rbx + V_KIND], VK_CMP
    jne .v_no
    cmp byte [rbx + V_NEG], CMP_IS
    jne .v_no
    mov eax, [rbx + V_DATA]
    PART rax, eax
    cmp byte [rax + V_KIND], VK_VAR
    jne .v_no
    mov ecx, [rax + V_DATA]
    cmp r13d, -1
    jne .v_same
    mov r13d, ecx
.v_same:
    cmp r13d, ecx
    jne .v_no
    mov eax, [rbx + V_DATA + 4]
    call rw_num
    jz .v_no
    cmp edx, 30
    ja .v_no
    mov ecx, edx
    mov eax, 1
    shl eax, cl
    or r12d, eax
    jmp .v_r
.v_no:
    xor eax, eax
    test eax, eax
.v_r:
    pop rbx
    ret

; node eax angka biasa? nz kalo iya, edx = isinya
rw_num:
    PART rax, eax
    cmp byte [rax + V_KIND], VK_INT
    jne .no
    cmp byte [rax + V_NEG], 0
    jne .no
    mov edx, [rax + V_DATA]
    cmp edx, RW_BIG
    jae .no
    mov eax, 1
    test eax, eax
    ret
.no:
    xor eax, eax
    test eax, eax
    ret

; variabel ecx = modal + berapa? nz kalo ketauan, edx = angkanya, r8 = tempatnya
rw_find:
    lea r8, [rw_tab]
    mov eax, [rw_n]
.l:
    test eax, eax
    jz .r
    cmp [r8], ecx
    je .hit
    add r8, 8
    dec eax
    jmp .l
.hit:
    mov edx, [r8 + 4]
    test eax, eax
.r:
    ret

; variabel ecx sekarang modal + edx (r8d = 1), atau ga ketauan (r8d = 0)
rw_put:
    push rdx
    push r8
    call rw_find
    jz .new
    ; yang lama ketimpa sama yang terakhir
    dec dword [rw_n]
    mov eax, [rw_n]
    lea rdx, [rw_tab]
    lea rdx, [rdx + rax * 8]
    mov eax, [rdx]
    mov [r8], eax
    mov eax, [rdx + 4]
    mov [r8 + 4], eax
.new:
    pop r8
    pop rdx
    test r8d, r8d
    jz .r
    mov eax, [rw_n]
    cmp eax, RW_MAX
    jae .r
    inc dword [rw_n]
    lea r8, [rw_tab]
    lea r8, [r8 + rax * 8]
    mov [r8], ecx
    mov [r8 + 4], edx
.r:
    ret

; balik ke awal loop: modalnya harus udah gerak. z kalo ga ketauan
rw_back:
    mov ecx, r13d
    call rw_find
    jz .r
    mov eax, 1
    test edx, edx
    js .set
    jz .r
    mov eax, 2
.set:
    or [rw_dir], eax
    test eax, eax
.r:
    ret

; node ecx -> eax = 1 kalo isinya modal + edx
FUNC rw_off
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_EXPR
    jne .no
    cmp byte [rbx + V_NEG], OP_SUB
    ja .no
    mov eax, [rbx + V_DATA + 4]
    call rw_num
    jz .swap
    mov esi, edx
    cmp byte [rbx + V_NEG], OP_ADD
    je .left
    neg esi
.left:
    mov ecx, [rbx + V_DATA]
    jmp .sum
.swap:
    cmp byte [rbx + V_NEG], OP_ADD
    jne .no
    mov eax, [rbx + V_DATA]
    call rw_num
    jz .no
    mov esi, edx
    mov ecx, [rbx + V_DATA + 4]
.sum:
    call rw_off
    test eax, eax
    jz .no
    add edx, esi
    lea eax, [edx + RW_BIG]
    cmp eax, RW_BIG * 2
    ja .no
    jmp .yes
.var:
    mov ecx, [rbx + V_DATA]
    call rw_find
    jz .no
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; node ecx cuma ngitung, ga bisa error? eax = 1 kalo iya
FUNC rw_pure
    PART rbx, ecx
    test byte [rbx + V_BAD], VB_FAIL
    jnz .no
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_INT
    je .yes
    cmp eax, VK_BOOL
    je .yes
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_EXPR
    je .expr
    cmp eax, VK_CMP
    je .two
    cmp eax, VK_AND
    je .two
    cmp eax, VK_OR
    jne .no
.two:
    mov ecx, [rbx + V_DATA + 4]
    call rw_pure
    test eax, eax
    jz .r
.one:
    mov ecx, [rbx + V_DATA]
    call rw_pure
    jmp .r
.expr:
    cmp byte [rbx + V_NEG], OP_NEG
    je .one
    jmp .two
.var:
    mov ecx, [rbx + V_DATA]
    VARP rax, ecx
    cmp word [rax + VR_TYPE], TY_STR
    je .no
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; statement baru ecx..edx, modalnya r13d. r8d = 1: cuma nyampe sini pas modalnya kena angka tertentu.
; eax = 0 ga bisa dipastiin, 1 = lewat sampe ujung, 2 = selalu pergi sebelum ujungnya
FUNC rw_walk, RW_MAX * 8 + 16
    mov esi, ecx
    mov edi, edx
    mov r14d, r8d
.l:
    cmp esi, edi
    jae .end
    RST rbx, esi
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_ASSIGN
    je .set
    cmp eax, SK_DECL
    je .set
    cmp eax, SK_IF
    je .if
    cmp eax, SK_ELSE
    je .else
    cmp eax, SK_CONTINUE
    je .again
    cmp eax, SK_BREAK
    jne .no
    ; keluar: cuma boleh di tempat yang modalnya udah pasti
    test r14d, r14d
    jz .no
    jmp .gone
.again:
    mov eax, [rbx + S_VAR]
    cmp eax, [rc_top]
    jne .no
    call rw_back
    jz .no
.gone:
    mov eax, 2
    jmp .r
.set:
    cmp dword [rbx + S_NPARTS], 1
    jne .no
    mov ecx, [rbx + S_VAR]
    VARP rax, ecx
    cmp dword [rax + VR_FN], 0
    je .no
    cmp word [rax + VR_TYPE], TY_STR
    je .no
    call .root
    mov r12d, ecx
    call rw_pure
    test eax, eax
    jz .no
    mov ecx, r12d
    call rw_off
    mov r8d, eax
    mov ecx, [rbx + S_VAR]
    call rw_put
    inc esi
    jmp .l
.if:
    call .root
    mov r12d, ecx
    call rw_pure
    test eax, eax
    jz .no
    ; modalnya + sekian is angka?
    mov r15d, r14d
    PART rcx, r12d
    cmp byte [rcx + V_KIND], VK_CMP
    jne .block
    cmp byte [rcx + V_NEG], CMP_IS
    jne .block
    mov eax, [rcx + V_DATA + 4]
    mov ecx, [rcx + V_DATA]
    push rax
    push rax
    call rw_off
    mov r12d, edx
    mov edx, eax
    pop rax
    pop rax
    test edx, edx
    jz .block
    call rw_num
    jz .block
    sub edx, r12d
    mov r15d, 1
    cmp edx, [rw_lo]
    jge .hi
    mov [rw_lo], edx
.hi:
    cmp edx, [rw_hi]
    jle .block
    mov [rw_hi], edx
    jmp .block
.else:
    mov r15d, r14d
.block:
    ; isinya dijalanin pake salinan catatan
    mov eax, [rw_n]
    mov [L(RW_MAX * 8)], eax
    lea rcx, [L(0)]
    lea rdx, [rw_tab]
    mov r8d, RW_MAX * 8
    call mem_copy
    lea ecx, [esi + 1]
    mov edx, [rbx + S_PIECES]
    mov r8d, r15d
    call rw_walk
    test eax, eax
    jz .r
    mov r12d, eax
    mov eax, [L(RW_MAX * 8)]
    mov [rw_n], eax
    lea rcx, [rw_tab]
    lea rdx, [L(0)]
    mov r8d, RW_MAX * 8
    call mem_copy
    inc esi
    mov r15d, [rbx + S_PIECES]
.lost:
    ; yang diisi di dalamnya jadi ga ketauan, kecuali isinya selalu pergi
    cmp esi, r15d
    jae .l
    RST rax, esi
    inc esi
    cmp r12d, 2
    je .lost
    movzx ecx, word [rax + S_KIND]
    cmp ecx, SK_ASSIGN
    je .lose
    cmp ecx, SK_DECL
    jne .lost
.lose:
    mov ecx, [rax + S_VAR]
    xor r8d, r8d
    call rw_put
    jmp .lost
.end:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; akar pertama statement rbx -> ecx
.root:
    mov eax, [rbx + S_PARTS]
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    ret

; fungsi rc_fn ditulis sekali. rc_loop, rc_ops, rc_pass, rc_ward udah diisi
FUNC rc_write
    xor eax, eax
    mov [rc_back], eax
    mov [rc_self], eax
    mov [rc_nest], eax
    mov [rc_cost], eax
    mov [cx_deep], eax
    mov dword [rc_subv], -1
    mov dword [rc_acc], -1
    mov dword [rc_mul], -1
    mov dword [rc_fuel], RC_FUEL
    mov ebx, [rc_fn]
    FNO r12, ebx
    mov rcx, r12
    call rc_touch
    mov rcx, r12
    call rc_block
    mov [rc_base], eax
    mov ecx, ebx
    mov edx, eax
    call rc_cx_set
    STMT rsi, [r12 + FN_STMT]
    mov r13d, [rsi + S_TOK]
    mov ecx, SK_DEF
    mov edx, r13d
    mov r8d, [rc_own]
    call rc_put
    mov [rc_new], eax
    mov ax, [rsi + S_MODE]
    or eax, 2
    mov [rdx + S_MODE], ax
    mov r14d, [rc_ops]
    mov dword [rc_ops], 0
    test r14d, 1
    jz .no_acc
    mov ecx, TY_INT
    call rc_vnew
    mov [rc_acc], eax
.no_acc:
    test r14d, 2
    jz .no_mul
    mov ecx, TY_INT
    call rc_vnew
    mov [rc_mul], eax
    mov ecx, 1
    call rc_int
    mov ecx, [rc_mul]
    mov edx, eax
    mov r8d, r13d
    call rc_set
.no_mul:
    cmp dword [rc_loop], 0
    jne .loop
    mov ecx, [r12 + FN_STMT]
    mov edx, [rsi + S_PIECES]
    inc ecx
    mov r8d, 1
    call rc_range
    jmp .close
.loop:
    mov ecx, INT_MAX
    call rc_int
    mov edi, eax
    mov ecx, SK_LOOPS
    mov edx, r13d
    xor r8d, r8d
    call rc_put
    mov [rc_top], eax
    mov word [rdx + S_MODE], 1
    mov eax, dword [g_nroots]
    mov [rdx + S_PARTS], eax
    mov dword [rdx + S_NPARTS], 1
    mov ecx, edi
    call rc_root
    cmp dword [sh_if], 0
    je .body
    mov ecx, [sh_inv]
    call rc_if
    mov edi, eax
    mov ecx, SK_BREAK
    mov edx, r13d
    mov r8d, [rc_top]
    call rc_put
    mov ecx, edi
    call rc_range.close
.body:
    lea rcx, [sh_in]
    mov edx, 1
    mov r8d, r13d
    call rc_parts
    mov ecx, [rc_top]
    call rc_range.close
    cmp dword [sh_if], 0
    je .way
    mov ecx, edi
    call rc_way
.way:
    ; nyampe sini tanpa berenti: kedaleman
    mov dword [rc_loop], 0
    mov edi, -1
    cmp dword [sh_if], 0
    je .deep
    mov ecx, [sh_inv]
    xor ecx, 1
    call rc_if
    mov edi, eax
.deep:
    mov ecx, SK_DEEP
    mov edx, [r12 + FN_TOK]
    xor r8d, r8d
    call rc_put
    cmp edi, -1
    je .looped
    mov ecx, edi
    call rc_range.close
    lea rcx, [sh_out]
    xor edx, edx
    mov r8d, r13d
    call rc_parts
.looped:
    mov dword [rc_loop], 1
.close:
    mov ecx, [rc_new]
    call rc_range.close
    ENDF

; 'if' pertamanya cukup simpel buat dicek di tempat manggilnya? eax = 1 kalo iya
FUNC rc_simple
    cmp dword [sh_if], 0
    je .no
    FNO rbx, [rc_fn]
    cmp dword [rbx + FN_TYPE], TY_STR
    je .no
    mov ecx, [rbx + FN_NPAR]
    mov eax, [rbx + FN_PAR]
    shl rax, 4
    add rax, [g_pars]
.par:
    test ecx, ecx
    jz .pars
    cmp dword [rax + PR_TYPE], TY_STR
    je .no
    add rax, PR_SIZE
    dec ecx
    jmp .par
.pars:
    ; yang jalan pas berenti: kosong, return, atau return nilai yang ga manggil apa-apa
    lea rsi, [sh_out]
    mov ecx, [rsi]
    mov edx, [rsi + 4]
    cmp ecx, edx
    jb .first
    mov ecx, [rsi + 8]
    mov edx, [rsi + 12]
    cmp ecx, edx
    jae .yes
    jmp .one
.first:
    mov eax, [rsi + 8]
    cmp eax, [rsi + 12]
    jae .one
    ; else sama sisanya dua-duanya ada isinya: else-nya harus keluar
    mov edi, ecx
    mov r12d, edx
    xor r8d, r8d
    call rc_exits
    test eax, eax
    jz .no
    mov ecx, edi
    mov edx, r12d
.one:
    mov edi, ecx
    mov r12d, edx
    call rc_leave
    je .yes
    STMT rax, edi
    cmp word [rax + S_KIND], SK_ASSIGN
    jne .no
    mov ecx, [rax + S_VAR]
    cmp ecx, [rbx + FN_RVAR]
    jne .no
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; fungsi baru rc_own, sifatnya sama kayak rc_fn. selalu ditempel
FUNC rc_born
    mov eax, dword [g_nfn]
    inc dword [g_nfn]
    mov [rc_own], eax
    FNP rbx, eax
    FNO rsi, [rc_fn]
    mov ecx, FN_SIZE
.zero:
    sub ecx, 4
    mov dword [rbx + rcx], 0
    jnz .zero
    mov eax, [rsi + FN_TOK]
    mov [rbx + FN_TOK], eax
    mov eax, [rsi + FN_TYPE]
    mov [rbx + FN_TYPE], eax
    mov eax, [rsi + FN_COST]
    mov [rbx + FN_COST], eax
    mov eax, [rsi + FN_FLAG]
    and eax, FF_VAL | FF_BARE | FF_TAIL
    or eax, FF_SEEN | FF_CALLED | FF_SOFT
    mov [rbx + FN_FLAG], eax
    ENDF

; yang barusan ditulis rc_write dicatet jadi fungsi rc_own
FUNC rc_fill
    FNP rbx, [rc_own]
    FNO rsi, [rc_fn]
    mov eax, [rc_new]
    mov [rbx + FN_STMT], eax
    mov ecx, [rc_base]
    mov [rbx + FN_VLO], ecx
    mov eax, dword [g_nvars]
    mov [rbx + FN_VHI], eax
    mov eax, [rsi + FN_RVAR]
    cmp eax, -1
    je .rvar
    sub eax, [rsi + FN_VLO]
    add eax, ecx
.rvar:
    mov [rbx + FN_RVAR], eax
    call rc_pars
    mov [rbx + FN_PAR], eax
    mov eax, [rsi + FN_NPAR]
    add eax, [rc_pass]
    mov [rbx + FN_NPAR], eax
    mov eax, [rc_c0]
    mov [rbx + FN_CLO], eax
    mov eax, [rl_n]
    mov [rbx + FN_CHI], eax
    mov eax, [rc_t0]
    mov [rbx + FN_TL], eax
    mov ecx, [g_nfvl]
    sub ecx, eax
    mov [rbx + FN_NT], ecx
    mov eax, [rc_cost]
    test eax, eax
    jz .r
    add [rbx + FN_COST], eax
    ; yang dipindah ke sini mungkin ada return kosongnya
    or dword [rbx + FN_FLAG], FF_BARE
.r:
    ENDF

; fungsi penjaga buat rc_fn: kondisinya dicek duluan, kalo belum berenti baru manggil fungsi ecx.
; ditempel di semua tempat manggilnya
FUNC rc_guard, 16
    mov edi, ecx
    mov r15d, [rl_n]
    FNP r12, [rc_fn]
    FNO r13, [rc_fn]
    call rc_born
    FNP rbx, [rc_own]
    mov eax, [r12 + FN_TL]
    mov [rbx + FN_TL], eax
    mov eax, [r12 + FN_NT]
    mov [rbx + FN_NT], eax
    or dword [rbx + FN_FLAG], FF_VAL | FF_TAIL
    mov eax, [r12 + FN_NPAR]
    lea eax, [eax * 4 + 40]
    mov [rbx + FN_COST], eax
    ; variabelnya
    mov rcx, r13
    call rc_block
    mov [rbx + FN_VLO], eax
    mov esi, eax
    mov ecx, [rc_fn]
    mov edx, eax
    call rc_cx_set
    mov eax, [r13 + FN_RVAR]
    cmp eax, -1
    je .rvar
    sub eax, [r13 + FN_VLO]
    add eax, esi
.rvar:
    mov [rbx + FN_RVAR], eax
    mov dword [rc_mul], -1
    mov dword [rc_acc], -1
    mov dword [rc_loop], 0
    cmp dword [rc_pass], 0
    je .no_acc
    mov ecx, TY_INT
    call rc_vnew
    mov [rc_acc], eax
.no_acc:
    mov eax, dword [g_nvars]
    mov [rbx + FN_VHI], eax
    mov ecx, esi
    call rc_pars
    mov [rbx + FN_PAR], eax
    mov eax, [r12 + FN_NPAR]
    mov [rbx + FN_NPAR], eax
    mov [rc_base], esi
    ; badannya
    STMT rax, [r13 + FN_STMT]
    mov r14d, [rax + S_TOK]
    mov ecx, SK_DEF
    mov edx, r14d
    mov r8d, [rc_own]
    call rc_put
    mov [rbx + FN_STMT], eax
    mov [rc_new], eax
    mov word [rdx + S_MODE], 2
    mov ecx, [sh_inv]
    call rc_if
    mov esi, eax
    lea rcx, [sh_out]
    xor edx, edx
    mov r8d, r14d
    call rc_parts
    mov ecx, esi
    call rc_range.close
    ; sisanya beneran
    call rc_pnew
    mov [L(4)], eax
    mov ecx, [r12 + FN_TYPE]
    mov byte [rdx + V_KIND], VK_CALL
    mov byte [rdx + V_NEG], 0
    mov [rdx + V_TYPE], cl
    mov byte [rdx + V_BAD], VB_FAIL
    mov [rdx + V_TOK], r14d
    mov [rdx + V_DATA], edi
    mov dword [rdx + V_DATA + 4], NO_EXPR
    lea r13, [rdx + V_DATA + 4]
    xor esi, esi
.arg:
    cmp esi, [rbx + FN_NPAR]
    jae .args
    mov eax, [rbx + FN_PAR]
    add eax, esi
    shl rax, 4
    add rax, [g_pars]
    mov ecx, [rax + PR_VAR]
    call rc_vnode
    mov ecx, eax
    push r15
    push r15
    call rc_call.add
    pop r15
    pop r15
    inc esi
    jmp .arg
.args:
    mov ecx, edi
    mov edx, [L(4)]
    call rc_note
    mov ecx, [rbx + FN_RVAR]
    cmp ecx, -1
    je .void
    mov edx, [L(4)]
    mov r8d, r14d
    call rc_set
    jmp .made
.void:
    mov ecx, SK_CALL
    mov edx, r14d
    xor r8d, r8d
    call rc_put
    mov eax, dword [g_nroots]
    mov [rdx + S_PARTS], eax
    mov dword [rdx + S_NPARTS], 1
    mov ecx, [L(4)]
    call rc_root
.made:
    mov ecx, [rc_new]
    call rc_range.close
    mov [rbx + FN_CLO], r15d
    mov eax, [rl_n]
    mov [rbx + FN_CHI], eax
    ENDF

; hasil fungsi rc_fn pantes dicatat? eax = 1 kalo iya, 2 kalo yang ga muat harus pindah ke versi
; tanpa catatan (hasilnya jadi modal lagi, angkanya gampang kegedean). ecx = sisa panggilan ke dirinya, edx = berapa kali
; balik ke awal
FUNC rc_worth
    mov r15d, 1
    mov r12d, ecx
    mov r13d, edx
    mov ebx, [rc_fn]
    FNO rsi, ebx
    cmp dword [rsi + FN_TYPE], TY_INT
    jne .no
    ; ga nyentuh apa-apa di luar
    cmp dword [rsi + FN_NT], 0
    jne .no
    mov ecx, [rsi + FN_NPAR]
    lea eax, [ecx - 1]
    cmp eax, 3
    jae .no
    mov eax, [rsi + FN_PAR]
    shl rax, 4
    add rax, [g_pars]
.par:
    cmp dword [rax + PR_TYPE], TY_INT
    jne .no
    add rax, PR_SIZE
    dec ecx
    jnz .par
    ; yang dipanggil cuma dirinya sendiri
    mov edi, [rsi + FN_CLO]
.call:
    cmp edi, [rsi + FN_CHI]
    jae .calls
    mov eax, edi
    shl rax, 4
    add rax, [g_calls]
    inc edi
    cmp [rax + 4], ebx
    jne .no
    ; hasilnya jadi modal lagi? (modalnya cuma satu: catatannya panjang, ga usah pindah)
    cmp dword [rsi + FN_NPAR], 1
    je .call
    mov eax, [rax + 12]
    PART rdx, eax
    mov r14d, [rdx + V_DATA + 4]
.arg:
    cmp r14d, NO_EXPR
    je .call
    PART rdx, r14d
    mov r14d, [rdx + V_DATA + 4]
    mov ecx, [rdx + V_DATA]
    call rc_look
    test eax, RL_CALL
    jz .arg
    mov r15d, 2
    jmp .call
.calls:
    ; dua panggilan, atau satu tapi diulang
    dec r12d
    or r13d, r12d
    mov ecx, [rsi + FN_STMT]
    STMT rdx, ecx
    mov edi, [rdx + S_PIECES]
    sub edi, ecx
.stmt:
    dec edi
    jz .stmts
    add rdx, S_SIZE
    movzx eax, word [rdx + S_KIND]
    cmp eax, SK_OUT
    je .no
    cmp eax, SK_INPUT
    je .no
    cmp eax, SK_FOR
    je .loop
    cmp eax, SK_LOOPS
    jne .stmt
.loop:
    or r13d, 1
    jmp .stmt
.stmts:
    test r13d, r13d
    jz .no
    ; angka acak: modalnya sama, hasilnya beda
    cmp dword [g_extra], 0
    je .fixed
    mov r12d, [rsi + FN_STMT]
    STMT rax, r12d
    mov r13d, [rax + S_PIECES]
.rand:
    cmp r12d, r13d
    jae .fixed
    STMT r14, r12d
    inc r12d
    xor edi, edi
.root:
    cmp edi, [r14 + S_NPARTS]
    jae .rand
    mov eax, [r14 + S_PARTS]
    add eax, edi
    inc edi
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    call rc_look
    test eax, RL_RAND
    jz .root
    jmp .no
.fixed:
    mov eax, r15d
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; fungsi rc_fn jadi: catatannya ada -> pake itu. ga ada -> panggil fungsi ecx (badannya), terus dicatat.
; nol artinya belum dicatat, jadi hasil nol dihitung lagi
FUNC rc_note_fn, 16
    mov edi, ecx
    mov r15d, [rl_n]
    mov eax, [rc_fn]
    mov [rc_own], eax
    FNP rbx, eax
    FNO r13, eax
    STMT rax, [r13 + FN_STMT]
    mov r14d, [rax + S_TOK]
    ; arraynya variabel program
    mov eax, [g_nfvl]
    mov [rbx + FN_TL], eax
    mov dword [rbx + FN_NT], 1
    mov ecx, [r13 + FN_NPAR]
    lea rdx, [rm_sizes]
    movzx eax, word [rdx + rcx * 2 - 2]
    mov [rm_lim], eax
    mov esi, 1
.size:
    imul esi, eax
    dec ecx
    jnz .size
    mov ecx, TY_INT
    call rc_vnew
    mov [rm_arr], eax
    mov [rdx + VR_ALEN], esi
    mov dword [rdx + VR_FN], 0
    mov [rdx + VR_TOK], r14d
    mov ecx, [g_nfvl]
    cmp ecx, [rt_lim]
    jae rc_full
    inc dword [g_nfvl]
    mov rdx, [g_fvl]
    mov [rdx + rcx * 4], eax
    ; variabelnya
    mov rcx, r13
    call rc_block
    mov [rbx + FN_VLO], eax
    mov esi, eax
    mov ecx, [rc_fn]
    mov edx, eax
    call rc_cx_set
    mov eax, dword [g_nvars]
    mov [rbx + FN_VHI], eax
    mov eax, [r13 + FN_RVAR]
    sub eax, [r13 + FN_VLO]
    add eax, esi
    mov [rbx + FN_RVAR], eax
    mov ecx, esi
    call rc_pars
    mov [rbx + FN_PAR], eax
    or dword [rbx + FN_FLAG], FF_VAL | FF_TAIL
    mov eax, [r13 + FN_NPAR]
    lea eax, [eax + eax * 8]
    lea eax, [eax * 4 + 60]
    mov [rbx + FN_COST], eax
    mov ecx, SK_DEF
    mov edx, r14d
    mov r8d, [rc_own]
    call rc_put
    mov [rbx + FN_STMT], eax
    mov [rc_new], eax
    mov word [rdx + S_MODE], 2
    cmp dword [rm_far], -1
    je .near
    ; if ada yang ga muat: hasil = versi tanpa catatan, seterusnya di sana
    mov dword [rm_out], 1
    call .fits
    mov [L(8)], eax
    mov ecx, [rm_far]
    call .body
    mov ecx, [L(8)]
    call rc_range.close
.near:
    mov dword [rm_out], 0
    ; if modalnya muat: hasil = catatan
    call .fits
    mov [L(8)], eax
    call .elem
    mov ecx, [rbx + FN_RVAR]
    mov edx, eax
    mov r8d, r14d
    call rc_set
    cmp dword [rm_far], -1
    jne .found
    mov ecx, [L(8)]
    call rc_range.close
.found:
    ; if hasil is 0
    mov ecx, [rbx + FN_RVAR]
    call rc_vnode
    mov ecx, CMP_IS
    mov edx, eax
    xor r8d, r8d
    call .cmp
    call .if
    mov [L(0)], eax
    mov ecx, edi
    call .body
    cmp dword [rm_far], -1
    jne .store
    ; if modalnya muat: catatan = hasil
    call .fits
    mov [L(4)], eax
.store:
    call .index
    mov r12d, eax
    mov ecx, [rbx + FN_RVAR]
    call rc_vnode
    mov edi, eax
    mov ecx, SK_ASET
    mov edx, r14d
    mov r8d, [rm_arr]
    call rc_put
    mov eax, dword [g_nroots]
    mov [rdx + S_PARTS], eax
    mov dword [rdx + S_NPARTS], 2
    mov ecx, r12d
    call rc_root
    mov ecx, edi
    call rc_root
    cmp dword [rm_far], -1
    jne .stored
    mov ecx, [L(4)]
    call rc_range.close
.stored:
    mov ecx, [L(0)]
    call rc_range.close
    cmp dword [rm_far], -1
    je .all
    mov ecx, [L(8)]
    call rc_range.close
.all:
    mov ecx, [rc_new]
    call rc_range.close
    mov [rbx + FN_CLO], r15d
    mov eax, [rl_n]
    mov [rbx + FN_CHI], eax
.r:
    ENDF
; hasil = fungsi ecx (modalnya sama)
.body:
    push rsi
    push rdi
    sub rsp, 8
    mov edi, ecx
    call rc_pnew
    mov r12d, eax
    mov byte [rdx + V_KIND], VK_CALL
    mov byte [rdx + V_NEG], 0
    mov byte [rdx + V_TYPE], TY_INT
    mov byte [rdx + V_BAD], VB_FAIL
    mov [rdx + V_TOK], r14d
    mov [rdx + V_DATA], edi
    mov dword [rdx + V_DATA + 4], NO_EXPR
    lea r13, [rdx + V_DATA + 4]
    xor esi, esi
.arg:
    cmp esi, [rbx + FN_NPAR]
    jae .args
    mov ecx, esi
    call .par
    mov ecx, eax
    push r15
    push r15
    call rc_call.add
    pop r15
    pop r15
    inc esi
    jmp .arg
.args:
    mov ecx, edi
    mov edx, r12d
    call rc_note
    mov ecx, [rbx + FN_RVAR]
    mov edx, r12d
    mov r8d, r14d
    call rc_set
    add rsp, 8
    pop rdi
    pop rsi
    ret
; modal ke ecx -> eax = nodenya
.par:
    mov eax, [rbx + FN_PAR]
    add eax, ecx
    shl rax, 4
    add rax, [g_pars]
    mov ecx, [rax + PR_VAR]
    jmp rc_vnode
; node edx (perbandingan ecx) angka r8d -> eax
.cmp:
    push rcx
    push rdx
    mov ecx, r8d
    call rc_int
    mov r8d, eax
    pop rdx
    pop rcx
    call rc_op
    mov byte [rdx + V_KIND], VK_CMP
    mov byte [rdx + V_TYPE], TY_BOOL
    ret
; if eax -> eax = statementnya
.if:
    push rsi
    push rdi
    mov edi, eax
    mov ecx, SK_IF
    mov edx, r14d
    xor r8d, r8d
    call rc_put
    mov esi, eax
    mov eax, dword [g_nroots]
    mov [rdx + S_PARTS], eax
    mov dword [rdx + S_NPARTS], 1
    mov ecx, edi
    call rc_root
    mov eax, esi
    pop rdi
    pop rsi
    ret
; if semua modalnya 0 .. rm_lim - 1 -> eax = statementnya
.fits:
    push rsi
    push rdi
    mov esi, [rbx + FN_NPAR]
    mov edi, -1
.f_l:
    dec esi
    js .f_r
    mov ecx, esi
    call .par
    mov ecx, CMP_LT
    cmp dword [rm_out], 0
    je .f_lt
    mov ecx, CMP_GE
.f_lt:
    mov edx, eax
    mov r8d, [rm_lim]
    call .cmp
    call .f_and
    mov ecx, esi
    call .par
    mov ecx, CMP_GE
    cmp dword [rm_out], 0
    je .f_ge
    mov ecx, CMP_LT
.f_ge:
    mov edx, eax
    xor r8d, r8d
    call .cmp
    call .f_and
    jmp .f_l
.f_r:
    mov eax, edi
    pop rdi
    pop rsi
    jmp .if
.f_and:
    cmp edi, -1
    je .f_one
    mov edx, eax
    mov r8d, edi
    xor ecx, ecx
    push rcx
    call rc_op
    pop rcx
    mov ecx, VK_AND
    sub ecx, [rm_out]
    mov [rdx + V_KIND], cl
    mov byte [rdx + V_TYPE], TY_BOOL
.f_one:
    mov edi, eax
    ret
; tempat catatannya -> eax
.index:
    push rsi
    push rdi
    xor ecx, ecx
    call .par
    mov edi, eax
    mov esi, 1
.i_l:
    cmp esi, [rbx + FN_NPAR]
    jae .i_r
    mov ecx, [rm_lim]
    call rc_int
    mov ecx, OP_MUL
    mov edx, edi
    mov r8d, eax
    call rc_op
    mov edi, eax
    mov ecx, esi
    call .par
    mov ecx, OP_ADD
    mov edx, edi
    mov r8d, eax
    call rc_op
    mov edi, eax
    inc esi
    jmp .i_l
.i_r:
    mov ecx, 1
    call rc_int
    mov ecx, OP_ADD
    mov edx, edi
    mov r8d, eax
    call rc_op
    pop rdi
    pop rsi
    ret
.elem:
    call .index
    mov ecx, [rm_arr]
    mov edx, ecx
    mov r8d, eax
    xor ecx, ecx
    push rcx
    call rc_op
    pop rcx
    mov byte [rdx + V_KIND], VK_ELEM
    mov byte [rdx + V_BAD], VB_FAIL
    mov [rdx + V_TOK], r14d
    ret
RODATA
rm_sizes dw 4096, 256, 32
CODE_AFTER_RODATA

; modal rc_fn disalin, variabelnya mulai dari ecx. jumlahnya (rc_pass) ikut di belakang -> eax = yang pertama
FUNC rc_pars
    mov edi, ecx
    FNO rbx, [cx_fn]
    mov esi, dword [g_npar]
    mov r12d, [rbx + FN_PAR]
    shl r12, 4
    add r12, [g_pars]
    mov r13d, [rbx + FN_NPAR]
.l:
    test r13d, r13d
    jz .acc
    dec r13d
    call .new
    mov ecx, [r12 + PR_TOK]
    mov [rax + PR_TOK], ecx
    mov ecx, [r12 + PR_TYPE]
    mov [rax + PR_TYPE], ecx
    mov ecx, [r12 + PR_DEF]
    mov [rax + PR_DEF], ecx
    mov ecx, [r12 + PR_VAR]
    sub ecx, [rbx + FN_VLO]
    add ecx, edi
    mov [rax + PR_VAR], ecx
    add r12, PR_SIZE
    jmp .l
.acc:
    cmp dword [rc_pass], 0
    je .r
    call .new
    mov r12, rax
    mov ecx, [rbx + FN_TOK]
    mov [r12 + PR_TOK], ecx
    mov dword [r12 + PR_TYPE], TY_INT
    mov ecx, [rc_acc]
    mov [r12 + PR_VAR], ecx
    xor ecx, ecx
    call rc_int
    mov [r12 + PR_DEF], eax
.r:
    mov eax, esi
    ENDF
.new:
    mov eax, dword [g_npar]
    inc dword [g_npar]
    shl rax, 4
    add rax, [g_pars]
    ret

; fungsi yang def-nya di statement lama ecx
FUNC rc_func, RM_SIZE + 8
    mov esi, ecx
    STMT rax, ecx
    mov edi, [rax + S_PIECES]
    mov ebx, [rax + S_VAR]
    mov [rc_fn], ebx
    mov [rc_own], ebx
    FNO r12, ebx
    test dword [r12 + FN_FLAG], FF_SEEN
    jz .plain
    mov eax, [r12 + FN_CLO]
    cmp eax, [r12 + FN_CHI]
    jae .plain
    mov ecx, ebx
    call rc_fit
    test eax, eax
    jz .plain
    lea rcx, [L(0)]
    call rc_save
    mov eax, dword [g_nfn]
    mov [rc_n0], eax
    FRAME_SAVE rc_top0
    ; coba dulu: butuh apa aja
    mov ecx, ebx
    xor edx, edx
    call rc_cx_set
    call rc_shape
    xor eax, eax
    mov [rc_ops], eax
    mov [rc_pass], eax
    mov [rc_ward], eax
    mov [rc_memo], eax
    inc eax
    mov [rc_loop], eax
    call rc_write
    lea rcx, [L(0)]
    mov r13d, [rc_ops]
    mov r14d, [rc_self]
    call rc_undo
    mov eax, [rc_back]
    test eax, eax
    jnz .loops
    test r14d, r14d
    jz .plain
    mov dword [rc_loop], 0
    xor r13d, r13d
.loops:
    mov [rc_ops], r13d
    ; sisa panggilannya ada yang bisa langsung ketauan hasilnya?
    test r14d, r14d
    jz .write
    mov ecx, r14d
    mov edx, [rc_back]
    call rc_worth
    mov [rc_memo], eax
    call rc_simple
    cmp dword [rc_memo], 0
    jne .memo
    test eax, eax
    jz .no_ward
    mov eax, dword [g_nfn]
    inc eax
    mov [rc_ward], eax
    jmp .pass
.no_ward:
    mov eax, [rc_back]
    test eax, eax
    jz .plain
.pass:
    ; jumlahnya dititipin ke panggilannya, asal muat di register modal
    cmp r13d, 1
    jne .write
    mov ecx, [r12 + FN_NPAR]
    mov eax, [r12 + FN_PAR]
    shl rax, 4
    add rax, [g_pars]
    xor edx, edx
.count:
    test ecx, ecx
    jz .counted
    dec ecx
    cmp dword [rax + PR_TYPE], TY_STR
    lea rax, [rax + PR_SIZE]
    je .count
    inc edx
    jmp .count
.counted:
    cmp edx, FPAR_MAX
    jae .write
    mov dword [rc_pass], 1
    jmp .write
.memo:
    ; badannya jadi fungsi sendiri, fungsi aslinya tinggal ngurus catatan
    mov r14d, eax
    mov r15d, [rc_loop]
    call .start
    call rc_born
    lea eax, [ebx + 1]
    test r14d, r14d
    jz .memo_w
    mov eax, dword [g_nfn]
    inc eax
.memo_w:
    mov [rc_ward], eax
    call rc_write
    call rc_fill
    call .kin
    ; versi tanpa catatan bakal dibikin sesudah penjaganya
    mov eax, -1
    cmp dword [rc_memo], 2
    jne .near
    mov eax, dword [g_nfn]
    test r14d, r14d
    jz .near
    inc eax
.near:
    mov [rm_far], eax
    mov ecx, [rc_own]
    call rc_note_fn
    test r14d, r14d
    jz .far
    mov ecx, ebx
    call rc_guard
.far:
    cmp dword [rc_memo], 2
    jne .r
    call rc_born
    mov ebx, [rc_own]
    FNP rax, ebx
    and dword [rax + FN_FLAG], ~FF_SOFT
    lea eax, [ebx + 1]
    test r14d, r14d
    jz .far_w
    mov eax, dword [g_nfn]
    inc eax
.far_w:
    mov [rc_ward], eax
    mov [rc_ops], r13d
    mov [rc_loop], r15d
    call .start
    test r14d, r14d
    jnz .write_go
    call rc_write
    call rc_fill
    jmp .r
    ; rc_own barusan jadi salinan yang ditempel di fungsi ebx: teks lokalnya ikut disimpen kalo rekursi
.kin:
    FNP rdx, [rc_own]
    lea eax, [ebx + 1]
    mov [rdx + FN_KIN], eax
    ret
.start:
    mov eax, [rl_n]
    mov [rc_c0], eax
    mov eax, [g_nfvl]
    mov [rc_t0], eax
    ret
.write:
    call .start
.write_go:
    mov r14d, [rc_loop]
    call rc_write
    call rc_fill
    cmp dword [rc_ward], 0
    je .r
    ; tinggal manggil dirinya di satu tempat, terus badannya kecil: sekalian ditempel selapis
    mov eax, [rc_self]
    dec eax
    cmp eax, 3
    jae .guard
    cmp dword [rc_cost], 0
    jne .guard
    cmp dword [r12 + FN_COST], RC_COPY
    ja .guard
    mov ecx, dword [g_nfn]
    inc ecx
    call rc_guard
    mov eax, [rl_n]
    mov [rc_c0], eax
    mov eax, [g_nfvl]
    mov [rc_t0], eax
    call rc_born
    mov eax, dword [g_nfn]
    inc eax
    mov [rc_ward], eax
    mov [rc_ops], r13d
    mov [rc_loop], r14d
    call rc_write
    call rc_fill
    call .kin
.guard:
    mov ecx, ebx
    call rc_guard
    jmp .r
.full:
    ; ga muat: balik kayak semula
    mov ebx, [rc_fn]
    FNO r12, ebx
    mov esi, [r12 + FN_STMT]
    STMT rax, esi
    mov edi, [rax + S_PIECES]
    mov eax, [rc_n0]
    mov dword [g_nfn], eax
    FNP r13, ebx
    mov ecx, FN_SIZE
.old:
    sub ecx, 4
    mov eax, [r12 + rcx]
    mov [r13 + rcx], eax
    jnz .old
    lea rcx, [L(0)]
    call rc_undo
.plain:
    mov ecx, esi
    mov edx, edi
    call rc_same
    ; panggilannya pindah tempat
    FNP r13, ebx
    mov edi, [r12 + FN_CLO]
    mov esi, [rl_n]
    mov [r13 + FN_CLO], esi
    sub esi, edi
.c:
    cmp edi, [r12 + FN_CHI]
    jae .c_r
    mov ecx, edi
    mov edx, esi
    call rc_moved
    inc edi
    inc dword [rl_n]
    jmp .c
.c_r:
    mov eax, [rl_n]
    mov [r13 + FN_CHI], eax
    test dword [r12 + FN_FLAG], FF_SEEN
    jnz .placed
    mov eax, [rl_n]
    mov [r13 + FN_CLO], eax
.placed:
    mov eax, [r12 + FN_STMT]
    mov rcx, [rs_map]
    mov eax, [rcx + rax * 4]
    mov [r13 + FN_STMT], eax
.r:
    ENDF

; panggilan lama ecx pindah ke ecx + edx
rc_moved:
    mov r8d, ecx
    shl r8, 4
    add r8, [g_calls]
    lea r9d, [ecx + edx]
    shl r9, 4
    add r9, [rl_base]
    mov eax, [r8 + 4]
    mov [r9 + 4], eax
    mov eax, [r8 + 12]
    mov [r9 + 12], eax
    mov eax, [r8 + 8]
    test eax, eax
    jz .link
    add eax, edx
.link:
    mov [r9 + 8], eax
    mov eax, [r8]
    mov r8, [rs_map]
    mov eax, [r8 + rax * 4]
    mov [r9], eax
    lea ecx, [ecx + edx + 1]
    mov r8, [rl_sc]
    mov [r8 + rax * 4], ecx         ; panggilan terakhir yang menang
    ret

; statement lama ecx..edx disalin apa adanya
FUNC rc_same
    mov esi, ecx
    mov edi, edx
    mov ebx, ecx
    mov r12, [rs_map]
.l:
    cmp ebx, edi
    jae .fix
    STMT rcx, ebx
    mov eax, [rs_n]
    inc dword [rs_n]
    mov [r12 + rbx * 4], eax
    RST rdx, eax
    mov r8d, S_SIZE
.w:
    sub r8d, 4
    mov eax, [rcx + r8]
    mov [rdx + r8], eax
    jnz .w
    inc ebx
    jmp .l
.fix:
    mov eax, [rs_n]
    mov [r12 + rdi * 4], eax
.f:
    cmp esi, edi
    jae .r
    mov eax, [r12 + rsi * 4]
    inc esi
    RST rdx, eax
    movzx eax, word [rdx + S_KIND]
    cmp eax, SK_IF
    je .end
    cmp eax, SK_FOR
    je .loop
    cmp eax, SK_LOOPS
    je .loop
    cmp eax, SK_ELSE
    je .var
    cmp eax, SK_GROUP
    je .end
    cmp eax, SK_DEF
    je .end
    cmp eax, SK_BREAK
    je .jump
    cmp eax, SK_CONTINUE
    jne .f
.jump:
    mov eax, [rdx + S_VAR]
    mov eax, [r12 + rax * 4]
    mov [rdx + S_VAR], eax
    jmp .f
.loop:
    mov eax, [rdx + S_MODETOK]
    test eax, eax
    jz .end
    mov eax, [r12 + rax * 4 - 4]
    inc eax
    mov [rdx + S_MODETOK], eax
    jmp .end
.var:
    mov eax, [rdx + S_VAR]
    mov eax, [r12 + rax * 4]
    mov [rdx + S_VAR], eax
.end:
    mov eax, [rdx + S_PIECES]
    mov eax, [r12 + rax * 4]
    mov [rdx + S_PIECES], eax
    jmp .f
.r:
    ENDF

; ---- semuanya

; daftar rcx (alamat pointernya) dipindah ke tempat yang lebih gede: edx = isinya sekarang (byte),
; r8d = tempat barunya (byte)
FUNC rc_grow
    mov rbx, rcx
    mov esi, edx
    mov ecx, r8d
    call mem_alloc
    mov rdi, rax
    mov rcx, rax
    mov rdx, [rbx]
    mov r8d, esi
    call mem_copy
    mov [rbx], rdi
    ENDF

FUNC rec_all
    ; ga ada fungsi yang manggil fungsi: ga ada yang rekursif
    mov eax, [g_ncalls]
    cmp eax, [sm_main]
    je .r
    mov eax, dword [g_nstmt]
    cmp eax, 0x400000
    ja .r
%macro RC_ROOM 6                ; pointer, banyaknya, byte per isi (geseran), tambahan, batasnya, cadangan
    mov eax, dword [%2]
    lea r8d, [eax + eax + %4]
    cmp r8d, RC_MORE
    jbe %%ok
    mov r8d, RC_MORE
%%ok:
    add r8d, eax
    mov [%5], r8d
    add r8d, %6
    shl r8d, %3
    mov edx, eax
    shl edx, %3
    lea rcx, [%1]
    call rc_grow
%endmacro
    RC_ROOM g_parts, g_nparts, 4, 16384, rp_lim, 16
    RC_ROOM g_roots, g_nroots, 2, 4096, rr_lim, 16
    RC_ROOM g_pieces, g_npieces, 4, 4096, rk_lim, 16
    RC_ROOM g_fvl, g_nfvl, 2, 4096, rt_lim, 16
    ; variabel: fn_spare masih nambah titipan
    mov eax, dword [g_nvars]
    lea ebx, [eax + eax + 4096]
    cmp ebx, RC_MORE
    jbe .vars
    mov ebx, RC_MORE
.vars:
    add ebx, eax
    mov [rv_lim], ebx
    mov ecx, dword [g_npar]
    add ecx, dword [g_nfn]
    lea ecx, [ecx + ecx * 2 + 16]
    lea r8d, [ebx + ecx * 2]
    shl r8d, 5
    mov edx, eax
    shl edx, 5
    lea rcx, [g_vars]
    call rc_grow
    ; tiap fungsi paling banyak nambah enam fungsi, tujuh daftar modal
    mov eax, dword [g_npar]
    mov edx, eax
    shl edx, 4
    mov ecx, dword [g_nfn]
    lea r8d, [eax * 8 + 16]
    lea r8d, [r8d + ecx * 8]
    shl r8d, 4
    lea rcx, [g_pars]
    call rc_grow
    mov rax, [g_fns]
    mov [rf_old], rax
    mov edx, dword [g_nfn]
    shl edx, 7
    lea r8d, [edx * 8 + FN_SIZE]
    lea rcx, [g_fns]
    call rc_grow
    ; statement sama panggilan: sisanya selalu cukup buat nyalin yang lama
    mov eax, dword [g_nstmt]
    lea ebx, [eax + eax + 4096]
    mov [rs_lim], ebx
    add ebx, eax
    add ebx, 16
    mov ecx, ebx
    shl rcx, 5
    call mem_alloc
    mov [rs_base], rax
    lea ecx, [ebx * 4]
    call mem_alloc
    mov [rl_sc], rax
    mov ecx, dword [g_nstmt]
    lea ecx, [ecx * 4 + 16]
    call mem_alloc
    mov [rs_map], rax
    mov eax, [g_ncalls]
    lea ecx, [eax + eax + 4096]
    mov [rl_lim], ecx
    lea ecx, [ecx + eax + 16]
    shl rcx, 4
    call mem_alloc
    mov [rl_base], rax
    mov dword [rs_n], 0
    mov eax, [sm_main]
    mov [rl_n], eax
    mov r15d, dword [g_nfn]
    ; variabel yang adanya baru dari for
    mov ecx, dword [g_nvars]
    add ecx, 16
    call mem_alloc
    mov [rc_vf], rax
    mov rcx, [g_pars]
    mov edx, dword [g_npar]
.vp:
    test edx, edx
    jz .vps
    mov r8d, [rcx + PR_VAR]
    mov byte [rax + r8], 1
    add rcx, PR_SIZE
    dec edx
    jmp .vp
.vps:
    mov rcx, [g_stmts]
    mov edx, dword [g_nstmt]
.vs:
    test edx, edx
    jz .vss
    movzx r9d, word [rcx + S_KIND]
    mov r8d, [rcx + S_VAR]
    add rcx, S_SIZE
    dec edx
    cmp r9d, SK_DECL
    je .vs_decl
    cmp r9d, SK_FOR
    jne .vs
    cmp byte [rax + r8], 0
    jne .vs
    mov byte [rax + r8], 2
    jmp .vs
.vs_decl:
    cmp byte [rax + r8], 0
    jne .vs
    mov byte [rax + r8], 1
    jmp .vs
.vss:
    ; satu-satu dari atas
    xor esi, esi
.stmt:
    cmp esi, dword [g_nstmt]
    jae .main
    STMT r12, esi
    movzx eax, word [r12 + S_KIND]
    cmp eax, SK_DEF
    je .def
    lea edi, [esi + 1]
    cmp eax, SK_IF
    je .if
    cmp eax, SK_FOR
    je .block
    cmp eax, SK_LOOPS
    je .block
    cmp eax, SK_GROUP
    jne .same
.block:
    mov edi, [r12 + S_PIECES]
    jmp .same
.if:
    mov ecx, esi
    call lv_else
    mov edi, eax
.same:
    mov ecx, esi
    mov edx, edi
    call rc_same
    mov esi, edi
    jmp .stmt
.def:
    mov ecx, esi
    call rc_func
    mov esi, [r12 + S_PIECES]
    mov rcx, [rs_map]
    mov eax, [rs_n]
    mov [rcx + rsi * 4], eax
    jmp .stmt
.main:
    ; panggilan dari program utama nomornya tetep
    xor edi, edi
.m:
    cmp edi, [sm_main]
    jae .swap
    mov ecx, edi
    xor edx, edx
    call rc_moved
    inc edi
    jmp .m
.swap:
    mov rax, [rs_base]
    mov [g_stmts], rax
    mov eax, [rs_n]
    mov dword [g_nstmt], eax
    mov rax, [rl_base]
    mov [g_calls], rax
    mov eax, [rl_n]
    mov [g_ncalls], eax
    mov rax, [rl_sc]
    mov [g_scall], rax
    ; variabel lama fungsi yang ditulis ulang ga kepake lagi
    xor esi, esi
.dead:
    cmp esi, r15d
    jae .r
    FNO rbx, esi
    FNP rdi, esi
    inc esi
    mov ecx, [rbx + FN_VLO]
    cmp ecx, [rdi + FN_VLO]
    je .dead
    mov dword [rdi + FN_SPARE], 0
.dead_v:
    cmp ecx, [rbx + FN_VHI]
    jae .dead
    VARP rax, ecx
    mov word [rax + VR_TYPE], TY_INT
    inc ecx
    jmp .dead_v
.r:
    ENDF
