; loop yang berurutan, putarannya sama banyak, dan ngelewatin array yang sama digabung jadi satu badan:
;   for i in range(n): x[i] = x[i] + y[i] * k     ->    for i in range(n):
;   for i in range(n): y[i] = y[i] + x[i] * m             x[i] = .., y[i] = ..
; jadi arraynya cuma dibaca dari cache sekali, dan yang barusan diisi langsung dipake dari register.
;
; caranya di tingkat statement: daerah yang ada calonnya disalin ke belakang daftar statement (fungsi yang
; ada loopnya sekalian ditempel di situ), loop-loopnya digabung di salinannya, terus salinannya dibangun
; kering dulu (ga jadi kode) buat ditimbang. gabungannya dipake cuma kalo biaya per elemennya emang turun:
; gabungan yang bikin lajur simd-nya lebih lebar atau ga jadi simd ketauan di situ. yang aslinya ga pernah
; disentuh, jadi program yang ga kena hasilnya sama persis kayak sebelumnya.
;
; boleh digabung kalo:
;   - elemen yang diisi salah satunya cuma diakses pake index i + angka, dan di badan gabungannya loop
;     kedua ga pernah nyentuh elemen yang belum dilewatin loop pertama
;   - variabel biasa yang dipake dua-duanya selalu diisi dulu tiap putaran
;   - yang di antaranya bisa pindah ke atas atau ke bawah tanpa ngelewatin yang dia butuhin
;   - pesan error sama cetakan urutannya tetep: paling banyak satu loop yang bisa error

%define FS_MOST   48            ; daerah per program
%define FS_SIZE   600           ; statement per daerah
%define FS_ITEMS  200           ; statement sejajar per blok
%define FS_FAR    24            ; pasangannya dicari paling jauh segini statement
%define FS_BODY   48            ; statement badan gabungannya
%define FS_ACC    64            ; sentuhan ke elemen array
%define FS_XS     16
%define FS_ENV    8
%define FS_TRIES  32            ; paling banyak segini kali ditimbang per daerah
%define FS_LEFT   8000          ; statement yang dibangun kering buat seprogram, biar kompilasinya ga jadi lama
%define FS_DEEP   8
%define FS_RATES  128
%define FS_RATE   28
%define FS_OPEN   6             ; siklus buat buka tutup satu loop
%define FS_QUEUE  140           ; uop yang bisa nunggu barengan di mesinnya

; akibat statement
%define FE_OUT    1
%define FE_ERR    2
%define FE_BAR    4             ; ga ketauan: ga boleh dilewatin apa pun

; loop calon
%define FL_S      0             ; statementnya, ujungnya, badannya
%define FL_E      4
%define FL_B      8
%define FL_IV     12            ; variabelnya = FL_A + (putaran - 1) * FL_C
%define FL_CNT    16
%define FL_A      20
%define FL_C      24
%define FL_T      28            ; penghitung titipan (range yang ga mulai dari 1)
%define FL_FROM   32
%define FL_SIZE   36

; sentuhan elemen: array, tambahan index, tanda
%define FA_SET    1
%define FA_AFF    2
%define FA_SURE   4             ; pasti kejadian tiap putaran
%define FA_SAFE   8             ; ga mungkin di luar array

; daerah
%define FR_FROM   0
%define FR_TO     4
%define FR_CF     8             ; salinannya
%define FR_CT     12
%define FR_FN     16            ; 1 + fungsinya, 0 = program utama
%define FR_SIZE   20

; beberapa putaran loop luar sekali lewat
%define FJ_MOST   4             ; putaran per lintasan paling banyak
%define FJ_W      4             ; array yang diisi loop dalemnya
%define FJ_S      3             ; variabel badan k yang dibaca loop dalemnya
%define FJ_R      4             ; elemen yang dihitung duluan per statement
%define FJ_BODY   96            ; statement badan k
; variabel titipannya. yang lima pertama int, sisanya ada versi int sama floatnya
%define FJ_TE     0
%define FJ_KK     1
%define FJ_Q      2
%define FJ_B      3
%define FJ_REM    4
%define FJ_TW     5
%define FJ_TR     (FJ_TW + FJ_W)
%define FJ_TS     (FJ_TR + FJ_R)
%define FJ_INTS   (FJ_TS + FJ_S * (FJ_MOST - 1))
%define FJ_VARS   (FJ_INTS * 2 - FJ_TW)

BSS
fs_n     resd 1                 ; banyak daerah
fs_dry   resd 1                 ; 1 = unitnya dibangun cuma buat ditimbang
fs_at    resd 1                 ; awal salinan yang lagi dibangun, 0 = program aslinya
fs_busy  resd 1
fs_hope  resd 1                 ; 1 = lagi nyari daerah: isi variabelnya belum ketauan, dianggep bakal cocok
fs_v0    resd 1                 ; variabel tambahannya: nomor sesudah ini sampai fs_v1
fs_v1    resd 1
fs_main  resd 1                 ; banyak statement aslinya
fs_all_n resd 1                 ; sekalian semua salinan
fs_top   resd 1
fs_lim   resd 1
fs_plim  resd 1
fs_rlim  resd 1
fs_vlim  resd 1
fs_fail  resd 1
fs_sb    resd 2                 ; dua tempat buat hasil gabungan
fs_tab   resd FS_MOST * FR_SIZE / 4
fs_map   resq 1                 ; per statement lama: nomor barunya
fs_tag   resq 1                 ; per variabel: angkatan * 4 + (1 dibaca, 2 diisi)
fs_gen   resd 1
fs_wm    resd 1                 ; fs_walk ngapain: 1 nandain, 2 ngadu, 3 nyatet elemen, 4 ngadu variabel biasa,
                                ; 5 statement di sekitar loop dalem
fs_eff   resd 1
fs_hit   resd 1
fs_skip  resd 1                 ; variabel mulai nomor ini ga diadu
fs_cnd   resd 1                 ; > 0 = belum tentu kejadian
fs_nenv  resd 1
fs_bn    resd 1                 ; segini yang punya loop di luarnya
fs_env   resd FS_ENV * 4        ; variabel, paling kecil, paling gede, berlaku sampai statement
fs_nx    resd 1
fs_xs    resd FS_XS
fs_nt    resd 1
fs_nt1   resd 1                 ; yang punya loop pertama
fs_ta    resd FS_ACC * 3
fs_iv    resd 1
fs_ll    resb FL_SIZE * 2
fs_nit   resd 1
fs_it    resd FS_ITEMS + 2
fs_nd    resb FS_ITEMS + 2
; ganti nama pas nyalin
fs_vlo   resd 1
fs_vhi   resd 1
fs_vnew  resd 1
fs_deep  resd 1
fs_tok   resd 1
fs_keep  resd 1                 ; 1 = panggilan fungsi jangan ditempel
; daerah yang lagi ditimbang
fs_fn    resd 1
fs_rt    resd 1                 ; sesudah daerahnya lanjut ke statement ini
fs_cf    resd 1
fs_ct    resd 1
fs_nf    resd 1                 ; hasil fs_fuse
fs_nu    resd 1
fs_np    resd 1
fs_slot  resd 1
fs_tries resd 1
fs_left  resd 1
fs_sav   resq 4                 ; jangkauan variabel yang disimpen
fs_nr    resd 1
fs_rt_a  resd FS_RATES * 7      ; badan loop, langkah, biaya per putaran, array yang dibaca, diisi, simd?, di dalem berapa loop
fs_rt_b  resd FS_RATES * 7
fs_cr    resd 1                 ; bit per array yang beneran dibaca / diisi di kode jadinya
fs_cw    resd 1
fs_csi   resd 1                 ; 1 = ada yang simd, 2 = lajurnya sempit (8 / 16 bit)
fs_cd    resd 1                 ; di dalem berapa loop
fs_m     resd 12                ; dibaca, diisi, simd, di dalem berapa: loop pertama, kedua, gabungannya
fs_cu    resd 1                 ; uop, baca, tulis
fs_cl    resd 1
fs_cs    resd 1
fs_cv    resd 1                 ; port hitungan simd
fs_cx    resd 1
fs_ca   resd 1
CODE

; ---- tempat baru. penuh = fs_fail, yang manggil dikasih tempat sampah

; statement kosong -> eax = nomornya, rdx = alamatnya
fs_new:
    mov eax, [fs_top]
    cmp eax, [fs_lim]
    jb .ok
    mov dword [fs_fail], 1
    mov eax, [fs_all_n]
    jmp .at
.ok:
    inc dword [fs_top]
.at:
    STMT rdx, eax
    ZERO8 rdx
    ZERO8 rdx + 8
    ZERO8 rdx + 16
    ZERO8 rdx + 24
    mov rcx, [g_scall]
    test rcx, rcx
    jz .r
    mov dword [rcx + rax * 4], 0
.r:
    ret

; node kosong -> eax, rdx
fs_part:
    mov eax, dword [g_nparts]
    cmp eax, [fs_plim]
    jae .full
    inc dword [g_nparts]
    PART rdx, eax
    ret
.full:
    mov dword [fs_fail], 1
    PART rdx, eax
    ret

; akar baru: node ecx -> eax
fs_root:
    mov eax, dword [g_nroots]
    cmp eax, [fs_rlim]
    jae .full
    inc dword [g_nroots]
.put:
    mov rdx, [g_roots]
    mov [rdx + rax * 4], ecx
    ret
.full:
    mov dword [fs_fail], 1
    jmp .put

; node isi variabel ecx -> eax
fs_vnode:
    push rcx
    push rcx
    call fs_part
    pop rcx
    pop rcx
    mov [rdx + V_DATA], ecx
    mov dword [rdx + V_DATA + 4], 0
    VARP rcx, ecx
    movzx ecx, word [rcx + VR_TYPE]
    mov byte [rdx + V_KIND], VK_VAR
    mov byte [rdx + V_NEG], 0
    mov [rdx + V_TYPE], cl
    mov byte [rdx + V_BAD], 0
    mov ecx, [fs_tok]
    mov [rdx + V_TOK], ecx
    push rax
    push rax
    mov ecx, [rdx + V_DATA]
    call fs_seen
    pop rax
    pop rax
    ret

; ---- salin

; variabel ecx -> eax = nama barunya
fs_var:
    mov eax, [fj_c]
    or eax, [fj_rp]
    test eax, eax
    jnz fj_name
    mov eax, ecx
    cmp ecx, [fs_vlo]
    jb .r
    cmp ecx, [fs_vhi]
    jae .r
    sub eax, [fs_vlo]
    add eax, [fs_vnew]
.r:
    ret

; node ecx disalin -> eax. fungsi yang dipanggil di dalemnya ditempel sebelum statement berikutnya
FUNC fs_node
    PART rsi, ecx
    movzx eax, byte [rsi + V_KIND]
    cmp eax, VK_CALL
    je .call
    call fs_part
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
    cmp dword [fs_fail], 0
    jne .r
    movzx eax, byte [rsi + V_KIND]
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_EXPR
    je .op
    cmp eax, VK_CMP
    je .two
    cmp eax, VK_OR
    je .logic
    cmp eax, VK_AND
    jne .r
.logic:
    mov ecx, [rsi + V_DATA]
    call fs_node
    mov [rbx + V_DATA], eax
    inc dword [fs_cnd]
    mov ecx, [rsi + V_DATA + 4]
    call fs_node
    mov [rbx + V_DATA + 4], eax
    dec dword [fs_cnd]
    jmp .r
.op:
    movzx eax, byte [rsi + V_NEG]
    cmp eax, OP_NEG
    je .left
    cmp eax, OP_TOINT
    jb .two
    cmp eax, OP_RAND
    je .two
    cmp eax, OP_PACK
    je .two
    cmp eax, OP_CHAR
    je .two
    cmp eax, OP_BYTE
    je .two
    cmp eax, OP_CUT
    jae .two
.left:
    mov ecx, [rsi + V_DATA]
    call fs_node
    mov [rbx + V_DATA], eax
    jmp .r
.two:
    mov ecx, [rsi + V_DATA]
    call fs_node
    mov [rbx + V_DATA], eax
.right:
    mov ecx, [rsi + V_DATA + 4]
    call fs_node
    mov [rbx + V_DATA + 4], eax
    jmp .r
.elem:
    mov ecx, [rsi + V_DATA]
    mov eax, [fj_m]
    or eax, [fj_rp]
    test eax, eax
    jz .elem_go
    call fj_wr
    cmp eax, 0
    jl .elem_go
    cmp dword [fj_rp], 0
    jne .held
    mov edx, [rsi + V_DATA + 4]
    call fj_elem
    mov edi, eax
    jmp .r
.held:
    mov edx, ecx
    lea ecx, [rax + FJ_TW]
    call fj_var
    mov [rbx + V_DATA], eax
    mov dword [rbx + V_DATA + 4], 0
    mov byte [rbx + V_KIND], VK_VAR
    mov ecx, eax
    call fs_seen
    jmp .r
.elem_go:
    call fs_var
    mov [rbx + V_DATA], eax
    mov ecx, [rsi + V_DATA + 4]
    call fs_node
    cmp dword [cm_on], 0
    je .index
    mov ecx, [rsi + V_DATA]
    mov edx, eax
    call cm_wrap
.index:
    mov [rbx + V_DATA + 4], eax
    jmp .r
.var:
    mov ecx, [rsi + V_DATA]
    call fs_var
    mov [rbx + V_DATA], eax
    jmp .r
.call:
    call fs_inline
    mov edi, eax
.r:
    mov eax, edi
    ENDF

; badan fungsi ecx boleh ditempel sebagai statement? eax = 1 kalo iya
fs_can:
    push rbx
    FNP rbx, ecx
    xor eax, eax
    mov edx, [rbx + FN_FLAG]
    test edx, FF_REAL | FF_REC | FF_SOFT | FF_ARR
    jnz .r
    cmp dword [rbx + FN_TYPE], TY_STR
    je .r
    cmp dword [rbx + FN_COST], 1500
    ja .r
    mov ecx, [rbx + FN_STMT]
    STMT rdx, ecx
    test word [rdx + S_MODE], 2
    jnz .r
    ; variabelnya angka semua
    mov ecx, [rbx + FN_VLO]
.v:
    cmp ecx, [rbx + FN_VHI]
    jae .yes
    VARP rdx, ecx
    inc ecx
    cmp dword [rdx + VR_ALEN], 0
    jne .r
    cmp word [rdx + VR_TYPE], TY_STR
    jne .v
.r:
    pop rbx
    ret
.yes:
    ; modalnya emang di situ semua?
    mov ecx, [rbx + FN_NPAR]
    mov edx, [rbx + FN_PAR]
    shl rdx, 4
    add rdx, [g_pars]
.p:
    test ecx, ecx
    jz .good
    dec ecx
    mov r8d, [rdx + PR_VAR]
    add rdx, PR_SIZE
    cmp r8d, [rbx + FN_VLO]
    jb .r
    cmp r8d, [rbx + FN_VHI]
    jb .p
    jmp .r
.good:
    mov ecx, [rbx + FN_RVAR]
    cmp ecx, -1
    je .ok
    cmp ecx, [rbx + FN_VLO]
    jb .r
    cmp ecx, [rbx + FN_VHI]
    jae .r
.ok:
    inc eax
    jmp .r

; panggilan (node ecx) ditulis jadi statement biasa pake variabel baru -> eax = node hasilnya
FUNC fs_inline, 48
    PART rbx, ecx
    mov ecx, [rbx + V_DATA]
    mov [L(0)], ecx
    mov eax, [fs_cnd]
    or eax, [fs_keep]
    test eax, eax
    jnz .no
    cmp dword [fs_deep], FS_DEEP
    jae .no
    call fs_can
    test eax, eax
    jz .no
    FNP r13, [L(0)]
    mov ecx, [r13 + FN_VHI]
    sub ecx, [r13 + FN_VLO]
    mov eax, dword [g_nvars]
    mov [L(4)], eax
    add ecx, eax
    cmp ecx, [fs_vlim]
    ja .no
    mov dword [g_nvars], ecx
    mov esi, [r13 + FN_VLO]
.vars:
    cmp esi, [r13 + FN_VHI]
    jae .args
    VARP rcx, esi
    mov eax, [L(4)]
    add eax, esi
    sub eax, [r13 + FN_VLO]
    VARP rdx, eax
    ZERO8 rdx
    ZERO8 rdx + 8
    ZERO8 rdx + 16
    ZERO8 rdx + 24
    mov eax, [rcx + VR_TOK]
    mov [rdx + VR_TOK], eax
    mov ax, [rcx + VR_TYPE]
    mov [rdx + VR_TYPE], ax
    inc esi
    jmp .vars
.args:
    ; modalnya masih pake nama punya pemanggilnya
    mov r14d, [r13 + FN_PAR]
    shl r14, 4
    add r14, [g_pars]
    mov r15d, [rbx + V_DATA + 4]
    xor esi, esi
.arg:
    cmp esi, [r13 + FN_NPAR]
    jae .body
    mov ecx, [r14 + PR_DEF]
    cmp r15d, NO_EXPR
    je .arg_go
    PART rax, r15d
    mov ecx, [rax + V_DATA]
    mov r15d, [rax + V_DATA + 4]
.arg_go:
    call fs_node
    mov ecx, eax
    call fs_root
    mov edi, eax
    call .set
    mov [rdx + S_PARTS], edi
    mov dword [rdx + S_NPARTS], 1
    mov eax, [r14 + PR_VAR]
    sub eax, [r13 + FN_VLO]
    add eax, [L(4)]
    mov [rdx + S_VAR], eax
    add r14, PR_SIZE
    inc esi
    jmp .arg
.body:
    ; yang bukan modal mulai dari nol
    mov esi, [r13 + FN_VLO]
.zero:
    cmp esi, [r13 + FN_VHI]
    jae .zeroed
    mov edx, [r13 + FN_NPAR]
    mov ecx, [r13 + FN_PAR]
    shl rcx, 4
    add rcx, [g_pars]
.z_p:
    test edx, edx
    jz .z_do
    dec edx
    cmp [rcx + PR_VAR], esi
    je .z_n
    add rcx, PR_SIZE
    jmp .z_p
.z_do:
    call .set
    mov eax, esi
    sub eax, [r13 + FN_VLO]
    add eax, [L(4)]
    mov [rdx + S_VAR], eax
.z_n:
    inc esi
    jmp .zero
.zeroed:
    mov eax, [fs_vlo]
    mov [L(8)], eax
    mov eax, [fs_vhi]
    mov [L(12)], eax
    mov eax, [fs_vnew]
    mov [L(16)], eax
    mov eax, [fs_tok]
    mov [L(20)], eax
    mov eax, [r13 + FN_VLO]
    mov [fs_vlo], eax
    mov eax, [r13 + FN_VHI]
    mov [fs_vhi], eax
    mov eax, [L(4)]
    mov [fs_vnew], eax
    inc dword [fs_deep]
    mov ecx, [r13 + FN_STMT]
    STMT rdx, ecx
    mov edx, [rdx + S_PIECES]
    inc ecx
    call fs_range
    dec dword [fs_deep]
    mov eax, [L(8)]
    mov [fs_vlo], eax
    mov eax, [L(12)]
    mov [fs_vhi], eax
    mov eax, [L(16)]
    mov [fs_vnew], eax
    mov eax, [L(20)]
    mov [fs_tok], eax
    xor eax, eax
    mov ecx, [r13 + FN_RVAR]
    cmp ecx, -1
    je .r
    sub ecx, [r13 + FN_VLO]
    add ecx, [L(4)]
    call fs_vnode
    jmp .r
.no:
    mov dword [fs_fail], 1
    xor eax, eax
.r:
    ENDF
; isi variabel kosong -> rdx
.set:
    call fs_new
    mov word [rdx + S_KIND], SK_ASSIGN
    mov ecx, [fs_tok]
    mov [rdx + S_TOK], ecx
    ret

; statement ecx sampai edx disalin
FUNC fs_range
    mov esi, ecx
    mov edi, edx
.l:
    cmp esi, edi
    jae .r
    cmp dword [fs_fail], 0
    jne .r
    STMT rbx, esi
    movzx r12d, word [rbx + S_KIND]
    cmp r12d, SK_DEF
    je .skip
    mov ecx, esi
    call fs_head
    ; ga jadi: eax-nya bukan nomor statement
    cmp dword [fs_fail], 0
    jne .r
    inc esi
    cmp r12d, SK_IF
    je .block
    cmp r12d, SK_ELSE
    je .block
    cmp r12d, SK_FOR
    je .block
    cmp r12d, SK_LOOPS
    jne .l
.block:
    mov r13d, eax
    mov ecx, esi
    mov esi, [rbx + S_PIECES]
    mov edx, esi
    call fs_range
    STMT rdx, r13d
    mov eax, [fs_top]
    mov [rdx + S_PIECES], eax
    jmp .l
.skip:
    mov esi, [rbx + S_PIECES]
    jmp .l
.r:
    ENDF

; satu statement ecx disalin (isi bloknya belum) -> eax = nomor barunya
FUNC fs_head, 64
    mov esi, ecx
    STMT rbx, ecx
    movzx r12d, word [rbx + S_KIND]
    mov eax, [rbx + S_TOK]
    mov [fs_tok], eax
    call calls_in
    mov r13d, eax
    or eax, [fs_vhi]
    test eax, eax
    jz .raw
    cmp dword [fs_vhi], 0
    jne .go
    cmp dword [fs_keep], 0
    jne .raw
    ; panggilannya ga bisa ditempel: statementnya dipake apa adanya
    mov eax, [fs_top]
    mov [L(0)], eax
    mov eax, dword [g_nparts]
    mov [L(4)], eax
    mov eax, dword [g_nroots]
    mov [L(8)], eax
    mov eax, dword [g_nvars]
    mov [L(12)], eax
    call .copy
    cmp dword [fs_fail], 0
    je .r
    mov dword [fs_fail], 0
    mov eax, [L(0)]
    mov [fs_top], eax
    mov eax, [L(4)]
    mov dword [g_nparts], eax
    mov eax, [L(8)]
    mov dword [g_nroots], eax
    mov eax, [L(12)]
    mov dword [g_nvars], eax
    mov dword [fs_cnd], 0
.raw:
    ; teks yang diisi dicatet per nomor statement (tx_scan), jadi yang ngisi teks ga boleh disalin
    cmp r12d, SK_ASSIGN
    jbe .raw_var
    cmp r12d, SK_ASET
    je .raw_var
    cmp r12d, SK_ADECL
    je .raw_var
    cmp r12d, SK_CALL
    je .raw_go
    cmp r12d, SK_CONTINUE
    ja .bad
    cmp r12d, SK_FOR
    jb .raw_go
    cmp r12d, SK_LOOPS
    ja .raw_go
    cmp dword [rbx + S_MODETOK], 0
    jne .bad
    jmp .raw_go
.raw_var:
    VARP rax, [rbx + S_VAR]
    cmp word [rax + VR_TYPE], TY_STR
    je .bad
.raw_go:
    mov ecx, esi
    call fs_same
    jmp .r
.go:
    call .copy
    jmp .r
.bad:
    mov dword [fs_fail], 1
.r:
    ENDF

; node-nodenya disalin
.copy:
    cmp r12d, SK_BREAK
    je .same
    cmp r12d, SK_CONTINUE
    je .same
    cmp r12d, SK_ELSE
    je .same
    cmp r12d, SK_DECL
    je .can
    cmp r12d, SK_ASSIGN
    je .can
    cmp r12d, SK_ASET
    je .can
    cmp r12d, SK_CALL
    je .can
    cmp r12d, SK_IF
    je .can_if
    cmp r12d, SK_FOR
    je .can_loop
    cmp r12d, SK_LOOPS
    jne .cant
.can_loop:
    cmp dword [rbx + S_MODETOK], 0
    jne .cant
    jmp .can
.can_if:
    ; kondisi while harus tetep di awal badannya
    test r13d, r13d
    jz .can
    cmp word [rbx + S_MODE], 0
    jne .cant
.can:
    cmp dword [rbx + S_NPARTS], 4
    ja .cant
    mov eax, [fs_top]
    mov [L(16) + 8], eax
    mov eax, dword [g_nvars]
    mov [L(20) + 8], eax
    xor edi, edi
.node:
    cmp edi, [rbx + S_NPARTS]
    jae .nodes
    mov eax, [rbx + S_PARTS]
    add eax, edi
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    call fs_node
    lea rdx, [L(24) + 8]
    mov [rdx + rdi * 4], eax
    inc edi
    jmp .node
.nodes:
    cmp dword [fs_fail], 0
    jne .c_r
    mov eax, [fs_top]
    cmp eax, [L(16) + 8]
    je .leaf_ok
    cmp r12d, SK_CALL
    je .none
    ; sisanya sekarang dihitung sesudah fungsinya, bukan di sela-selanya
    lea rax, [L(24) + 8]
    mov r8, rax
    mov ecx, [L(16) + 8]
    mov edx, [L(20) + 8]
    mov r9d, edi
    call fs_leaf
    test eax, eax
    jnz .cant
.leaf_ok:
    cmp r12d, SK_CALL
    je .none
    mov eax, dword [g_nroots]
    mov [L(16) + 8], eax
    xor r14d, r14d
.root:
    cmp r14d, edi
    jae .rooted
    lea rdx, [L(24) + 8]
    mov ecx, [rdx + r14 * 4]
    call fs_root
    inc r14d
    jmp .root
.rooted:
    mov ecx, esi
    call fs_same
    mov r14, rdx
    mov edi, eax
    mov rcx, [g_scall]
    test rcx, rcx
    jz .no_sc
    mov dword [rcx + rax * 4], 0
.no_sc:
    mov eax, [L(16) + 8]
    mov [r14 + S_PARTS], eax
    cmp r12d, SK_IF
    je .c_done
    cmp r12d, SK_LOOPS
    je .c_done
    mov ecx, [rbx + S_VAR]
    call fs_var
    mov [r14 + S_VAR], eax
.c_done:
    mov eax, edi
.c_r:
    ret
.none:
    mov eax, [fs_top]
    ret
.same:
    mov ecx, esi
    jmp fs_same
.cant:
    mov dword [fs_fail], 1
    ret

; statement ecx disalin apa adanya -> eax = nomornya, rdx = alamatnya
fs_same:
    push rsi
    push rsi
    mov esi, ecx
    call fs_new
    mov rcx, [fs_map]
    mov [rcx + rsi * 4], eax
    STMT r8, esi
    mov r9d, S_SIZE
.l:
    sub r9d, 4
    mov ecx, [r8 + r9]
    mov [rdx + r9], ecx
    test r9d, r9d
    jnz .l
    mov r8, [g_scall]
    test r8, r8
    jz .refs
    mov ecx, [r8 + rsi * 4]
    mov [r8 + rax * 4], ecx
.refs:
    movzx ecx, word [rdx + S_KIND]
    cmp ecx, SK_ELSE
    je .ref
    cmp ecx, SK_BREAK
    je .ref
    cmp ecx, SK_CONTINUE
    jne .r
.ref:
    mov ecx, [rdx + S_VAR]
    mov r8, [fs_map]
    mov ecx, [r8 + rcx * 4]
    mov [rdx + S_VAR], ecx
.r:
    pop rsi
    pop rsi
    ret

; node-node di r8 (r9d biji) dihitung sesudah statement ecx sampai fs_top, padahal tadinya bisa sebelumnya.
; variabel mulai nomor edx itu hasil fungsinya sendiri. eax = 1 kalo jadi beda
FUNC fs_leaf
    mov esi, edx
    mov rdi, r8
    mov r12d, r9d
    mov ebx, ecx
    call fs_reset
    mov ecx, ebx
    mov edx, [fs_top]
    call fs_walk
    mov r13d, [fs_eff]
    mov dword [fs_eff], 0
    mov dword [fs_wm], 2
    mov [fs_skip], esi
.l:
    test r12d, r12d
    jz .done
    dec r12d
    mov ecx, [rdi + r12 * 4]
    call fs_wnode
    jmp .l
.done:
    mov eax, r13d
    mov edx, [fs_eff]
    call fs_clash
    or eax, [fs_hit]
    ENDF

; ---- siapa nyentuh apa

; mulai catatan baru: nandain
fs_reset:
    inc dword [fs_gen]
    xor eax, eax
    mov [fs_eff], eax
    mov [fs_hit], eax
    mov [fs_cnd], eax
    mov [fs_nx], eax
    mov eax, [fs_bn]
    mov [fs_nenv], eax
    mov dword [fs_wm], 1
    mov dword [fs_skip], INT_MAX
    ret

; akibat eax sama edx ga boleh ditukar urutannya? eax = 1 / 0, z kalo boleh
fs_clash:
    mov ecx, eax
    or ecx, edx
    test ecx, FE_BAR
    jnz .yes
    test eax, FE_OUT | FE_ERR
    jz .no
    test edx, FE_OUT | FE_ERR
    jz .no
.yes:
    mov eax, 1
    test eax, eax
    ret
.no:
    xor eax, eax
    test eax, eax
    ret

; variabel ecx dibaca (edx = 1) / diisi (2)
fs_acc:
    cmp ecx, [fs_skip]
    jae .r
    mov rax, [fs_tag]
    lea rax, [rax + rcx * 4]
    mov r9d, [rax]
    mov r8d, r9d
    shr r8d, 2
    and r9d, 3
    cmp r8d, [fs_gen]
    je .have
    xor r9d, r9d
.have:
    mov r8d, [fs_wm]
    cmp r8d, 3
    je .r
    cmp r8d, 5
    je .around
    cmp r8d, 1
    jne .test
    or r9d, edx
    mov r8d, [fs_gen]
    shl r8d, 2
    or r8d, r9d
    mov [rax], r8d
.r:
    ret
.test:
    cmp edx, 2
    je .write
    and r9d, 2
.write:
    test r9d, r9d
    jz .r
    cmp r8d, 2
    jne .plain
.hit:
    mov dword [fs_hit], 1
    ret
    ; elemen array diurus sendiri
.plain:
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    jne .r
    mov eax, [fs_nx]
    cmp eax, FS_XS
    jae .hit
    inc dword [fs_nx]
    lea rdx, [fs_xs]
    mov [rdx + rax * 4], ecx
    ret
    ; r9d = loop dalemnya ngapain
.around:
    test r9d, r9d
    jz .r
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    je .a_var
    cmp edx, 2
    je .hit
    ret
.a_var:
    ; yang diisi loop dalemnya ga boleh dibaca. diisi boleh: ketimpa lagi
    test r9d, 2
    jz .a_in
    cmp edx, 2
    jne .hit
    ret
.a_in:
    cmp edx, 2
    jne .r
    cmp word [rax + VR_TYPE], TY_INT
    je .a_keep
    cmp word [rax + VR_TYPE], TY_FLOAT
    jne .hit
.a_keep:
    mov r8d, [fj_ns]
    lea rdx, [fj_s]
.a_l:
    test r8d, r8d
    jz .a_new
    dec r8d
    cmp [rdx + r8 * 4], ecx
    jne .a_l
    ret
.a_new:
    mov eax, [fj_ns]
    cmp eax, FJ_S
    jae .hit
    inc dword [fj_ns]
    mov [rdx + rax * 4], ecx
    ret

; jangkauan node int ecx: eax = 1 kalo ketauan, edx..r8d
FUNC fs_rng
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_INT
    je .int
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_EXPR
    jne .no
    cmp byte [rbx + V_TYPE], TY_INT
    jne .no
    movzx r12d, byte [rbx + V_NEG]
    cmp r12d, OP_MOD
    ja .no
    mov ecx, [rbx + V_DATA + 4]
    call fs_rng
    test eax, eax
    jz .no
    mov esi, edx
    mov edi, r8d
    mov ecx, [rbx + V_DATA]
    call fs_rng
    cmp r12d, OP_DIV
    jae .divide
    test eax, eax
    jz .no
    cmp r12d, OP_ADD
    je .add
    cmp r12d, OP_SUB
    je .sub
    ; kali angka positif
    cmp esi, edi
    jne .no
    cmp esi, 0
    jle .no
    IMULO edx, esi, .no
    IMULO r8d, esi, .no
    jmp .yes
.add:
    add edx, esi
    jo .no
    add r8d, edi
    jo .no
    jmp .yes
.sub:
    sub edx, edi
    jo .no
    sub r8d, esi
    jo .no
    jmp .yes
.divide:
    cmp esi, edi
    jne .no
    cmp esi, 0
    jle .no
    cmp r12d, OP_MOD
    je .mod
    test eax, eax
    jz .no
    mov edi, r8d
    mov eax, edx
    cdq
    idiv esi
    mov r13d, eax
    mov eax, edi
    cdq
    idiv esi
    mov r8d, eax
    mov edx, r13d
    jmp .yes
.mod:
    dec esi
    test eax, eax
    jz .mod_any
    cmp edx, 0
    jl .mod_any
    xor edx, edx
    cmp r8d, esi
    jle .yes
    mov r8d, esi
    jmp .yes
.mod_any:
    mov r8d, esi
    mov edx, esi
    neg edx
    jmp .yes
.int:
    mov edx, [rbx + V_DATA]
    mov r8d, edx
    jmp .yes
.var:
    mov ecx, [fs_nenv]
    lea rax, [fs_env]
.v_l:
    test ecx, ecx
    jz .known
    dec ecx
    mov edx, ecx
    shl edx, 4
    add rdx, rax
    mov r8d, [rdx]
    cmp r8d, [rbx + V_DATA]
    jne .v_l
    mov r8d, [rdx + 8]
    mov edx, [rdx + 4]
    jmp .yes
    ; ga diisi di seluruh daerahnya: jangkauannya masih yang pas daerahnya mulai
.known:
    mov eax, [fs_hope]
    or eax, [fs_fn]
    test eax, eax
    jnz .no
    cmp byte [rbx + V_TYPE], TY_INT
    jne .no
    mov ecx, [rbx + V_DATA]
    mov edx, [fs_cf]
    mov r8d, [fs_ct]
    call fs_set_in
    test eax, eax
    jnz .no
    mov ecx, [rbx + V_DATA]
    mov rax, [v_lo]
    mov edx, [rax + rcx * 4]
    mov rax, [v_hi]
    mov r8d, [rax + rcx * 4]
    cmp edx, r8d
    jg .no
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; index (node edx) pasti di dalam array ecx? eax = 1 kalo iya
fs_inb:
    push rbx
    push rbx
    mov ebx, ecx
    mov ecx, edx
    call fs_rng
    test eax, eax
    jz .r
    VARP rcx, ebx
    xor eax, eax
    cmp edx, 1
    jl .r
    cmp r8d, [rcx + VR_ALEN]
    jg .r
    inc eax
.r:
    pop rbx
    pop rbx
    ret

; index (node ecx) = variabel loopnya + edx? eax = 1 kalo iya
fs_aff:
    PART r8, ecx
    xor eax, eax
    movzx ecx, byte [r8 + V_KIND]
    cmp ecx, VK_VAR
    je .var
    cmp ecx, VK_EXPR
    jne .no
    movzx ecx, byte [r8 + V_NEG]
    PART r9, [r8 + V_DATA]
    PART r10, [r8 + V_DATA + 4]
    cmp ecx, OP_SUB
    je .right
    cmp ecx, OP_ADD
    jne .no
    cmp byte [r9 + V_KIND], VK_INT
    jne .right
    ; angka + i
    mov rax, r9
    mov r9, r10
    mov r10, rax
    xor eax, eax
.right:
    cmp byte [r10 + V_KIND], VK_INT
    jne .no
    mov edx, [r10 + V_DATA]
    lea r10d, [edx + 0x10000]
    cmp r10d, 0x20000
    jae .no
    cmp ecx, OP_SUB
    jne .base
    neg edx
.base:
    cmp byte [r9 + V_KIND], VK_VAR
    jne .no
    mov ecx, [r9 + V_DATA]
    jmp .same
.var:
    xor edx, edx
    mov ecx, [r8 + V_DATA]
.same:
    cmp ecx, [fs_iv]
    jne .no
    inc eax
.no:
    ret

; elemen array ecx index edx dicatet. r8d = 1 dibaca, 2 diisi
FUNC fs_note
    mov esi, ecx
    mov edi, edx
    mov r12d, r8d
    VARP rax, ecx
    cmp word [rax + VR_TYPE], TY_STR
    je .bar
    mov eax, [fs_nt]
    cmp eax, FS_ACC
    jae .bar
    inc dword [fs_nt]
    imul eax, eax, 12
    lea rbx, [fs_ta]
    add rbx, rax
    mov [rbx], esi
    xor r13d, r13d
    cmp r12d, 2
    jne .aff
    or r13d, FA_SET
.aff:
    mov ecx, edi
    call fs_aff
    mov [rbx + 4], edx
    test eax, eax
    jz .sure
    or r13d, FA_AFF
.sure:
    cmp dword [fs_cnd], 0
    jne .safe
    or r13d, FA_SURE
.safe:
    mov ecx, esi
    mov edx, edi
    call fs_inb
    test eax, eax
    jz .put
    or r13d, FA_SAFE
.put:
    mov [rbx + 8], r13d
    jmp .r
.bar:
    or dword [fs_eff], FE_BAR
.r:
    ENDF

; node ecx dihitung
FUNC fs_wnode
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_EXPR
    je .op
    cmp eax, VK_CMP
    je .two
    cmp eax, VK_CALL
    je .call
    cmp eax, VK_OR
    je .logic
    cmp eax, VK_AND
    jne .r
.logic:
    mov ecx, [rbx + V_DATA]
    call fs_wnode
    inc dword [fs_cnd]
    mov ecx, [rbx + V_DATA + 4]
    call fs_wnode
    dec dword [fs_cnd]
    jmp .r
.var:
    mov ecx, [rbx + V_DATA]
    mov edx, 1
    call fs_acc
    jmp .r
.call:
    or dword [fs_eff], FE_BAR
    jmp .r
.elem:
    mov ecx, [rbx + V_DATA]
    mov edx, [rbx + V_DATA + 4]
    mov r8d, 1
    call fs_welem
    mov ecx, [rbx + V_DATA + 4]
    call fs_wnode
    jmp .r
.op:
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_NEG
    je .left
    cmp eax, OP_DIV
    jb .two
    cmp eax, OP_MOD
    jbe .divide
    cmp eax, OP_NUM
    je .num
    cmp eax, OP_UDIV
    je .divide
    cmp eax, OP_UMOD
    je .divide
    cmp eax, OP_CUT
    jae .two
    cmp eax, OP_RANGE
    je .maybe
    cmp eax, OP_PAIR
    je .two
    cmp eax, OP_TOFLT
    je .conv
    cmp eax, OP_TOINT
    je .conv
    or dword [fs_eff], FE_ERR
    cmp eax, OP_BYTE
    je .two
    cmp eax, OP_CHAR
    je .two
    cmp eax, OP_JOIN
    je .two
    cmp eax, OP_RAND
    jne .left
    or dword [fs_eff], FE_OUT       ; urutan angka acaknya
    jmp .two
.num:
    or dword [fs_eff], FE_ERR
    jmp .two
.conv:
    PART rax, [rbx + V_DATA]
    cmp byte [rax + V_TYPE], TY_STR
    jne .left
    or dword [fs_eff], FE_ERR
.left:
    mov ecx, [rbx + V_DATA]
    call fs_wnode
    jmp .r
.maybe:
    test byte [rbx + V_BAD], VB_FAIL
    jz .two
    or dword [fs_eff], FE_ERR
    jmp .two
.divide:
    ; pembaginya pasti bukan nol?
    PART rax, [rbx + V_DATA + 4]
    cmp byte [rax + V_KIND], VK_FLT
    jne .d_int
    mov ecx, [rax + V_DATA + 4]
    add ecx, ecx
    or ecx, [rax + V_DATA]
    test ecx, ecx
    jnz .two
    jmp .d_bad
.d_int:
    cmp byte [rax + V_TYPE], TY_FLOAT
    je .d_bad
    mov ecx, [rbx + V_DATA + 4]
    call fs_rng
    test eax, eax
    jz .d_bad
    cmp edx, 0
    jg .two
    cmp r8d, 0
    jl .two
.d_bad:
    or dword [fs_eff], FE_ERR
.two:
    mov ecx, [rbx + V_DATA]
    call fs_wnode
    mov ecx, [rbx + V_DATA + 4]
    call fs_wnode
.r:
    ENDF

; elemen array ecx index edx disentuh: r8d = 1 dibaca, 2 diisi
FUNC fs_welem
    cmp dword [fs_wm], 3
    je .note
    mov esi, ecx
    mov edi, edx
    cmp dword [fs_wm], 5
    jne .plain
    cmp r8d, 1
    jne .plain
    call fj_wr
    cmp eax, 0
    jl .plain
    ; bakal dihitung duluan: harus ketauan pasti dilewatin loop dalemnya
    cmp dword [fs_hope], 0
    jne .r
    mov ecx, edi
    call fs_rng
    test eax, eax
    jz .bad
    cmp edx, 1
    jl .bad
    cmp r8d, [fj_n]
    jg .bad
    mov ecx, edi
    call fj_deep
    test eax, eax
    jz .r
.bad:
    mov dword [fs_hit], 1
    jmp .r
.plain:
    mov edx, r8d
    call fs_acc
    PART rax, edi
    cmp byte [rax + V_KIND], VK_INT
    je .r
    mov ecx, esi
    mov edx, edi
    call fs_inb
    test eax, eax
    jnz .r
    or dword [fs_eff], FE_ERR
    jmp .r
.note:
    call fs_note
.r:
    ENDF

; banyak putaran (node ecx) kalo pasti segitu -> eax, 0 = ga ketauan
fs_fixed:
    call fs_rng
    test eax, eax
    jz .r
    xor eax, eax
    cmp edx, r8d
    jne .r
    cmp edx, 0
    jle .r
    mov eax, edx
.r:
    ret

; variabel ecx diisi di statement edx sampai r8d? eax = 1 kalo iya (atau ga ketauan)
fs_set_in:
    mov r9d, ecx
    mov r10d, edx
.l:
    xor eax, eax
    cmp r10d, r8d
    jae .r
    mov ecx, r10d
    call calls_in
    test eax, eax
    jnz .yes
    STMT rdx, r10d
    inc r10d
    movzx eax, word [rdx + S_KIND]
    cmp eax, SK_ASSIGN
    jbe .var
    cmp eax, SK_FOR
    je .var
    cmp eax, SK_LOOPS
    je .loops
    cmp eax, SK_GROUP
    je .yes
    cmp eax, SK_INPUT
    jne .l
.var:
    cmp [rdx + S_VAR], r9d
    jne .l
.yes:
    mov eax, 1
.r:
    ret
.loops:
    cmp dword [rdx + S_MODETOK], 0
    je .l
    jmp .yes

; isi variabel for yang pake range(a, b, c), for-nya statement ecx: a + (titipan - 1) * c, dua-duanya
; angka? eax = 1 kalo iya, edx = a, r8d = c
fs_from:
    STMT r9, ecx
    mov r10d, [r9 + S_VAR]
    add r9, S_SIZE
    xor eax, eax
    cmp word [r9 + S_KIND], SK_ASSIGN
    jne .r
    cmp dword [r9 + S_NPARTS], 1
    jne .r
    mov ecx, [r9 + S_PARTS]
    mov rdx, [g_roots]
    PART r9, [rdx + rcx * 4]
    xor edx, edx
    mov r8d, 1
    cmp word [r9 + V_KIND], VK_EXPR | OP_ADD << 8
    jne .mul
    PART rcx, [r9 + V_DATA]
    cmp byte [rcx + V_KIND], VK_INT
    jne .r
    mov edx, [rcx + V_DATA]
    PART r9, [r9 + V_DATA + 4]
.mul:
    cmp word [r9 + V_KIND], VK_EXPR | OP_MUL << 8
    jne .sub
    PART rcx, [r9 + V_DATA + 4]
    cmp byte [rcx + V_KIND], VK_INT
    jne .r
    mov r8d, [rcx + V_DATA]
    PART r9, [r9 + V_DATA]
.sub:
    cmp word [r9 + V_KIND], VK_EXPR | OP_SUB << 8
    jne .r
    PART rcx, [r9 + V_DATA]
    cmp byte [rcx + V_KIND], VK_VAR
    jne .r
    cmp [rcx + V_DATA], r10d
    jne .r
    PART rcx, [r9 + V_DATA + 4]
    cmp byte [rcx + V_KIND], VK_INT
    jne .r
    cmp dword [rcx + V_DATA], 1
    jne .r
    inc eax
.r:
    ret

; variabel ecx isinya edx..r8d sampai statement r9d
fs_push:
    mov eax, [fs_nenv]
    cmp eax, FS_ENV
    jae .r
    inc dword [fs_nenv]
    shl eax, 4
    push rbx
    lea rbx, [fs_env]
    add rbx, rax
    mov [rbx], ecx
    mov [rbx + 4], edx
    mov [rbx + 8], r8d
    mov [rbx + 12], r9d
    pop rbx
.r:
    ret

; variabel punya for statement ecx jangkauannya dicatet
FUNC fs_iter
    mov esi, ecx
    STMT rbx, ecx
    mov eax, [rbx + S_PARTS]
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    call fs_rng
    mov edi, INT_MAX
    test eax, eax
    jz .many
    mov edi, r8d
.many:
    cmp edi, 1
    jl .r
    mov ecx, [rbx + S_VAR]
    lea edx, [esi + 1]
    mov r8d, [rbx + S_PIECES]
    call fs_set_in
    test eax, eax
    jnz .r
    mov ecx, [rbx + S_VAR]
    mov edx, 1
    mov r8d, edi
    mov r9d, [rbx + S_PIECES]
    call fs_push
    cmp dword [rbx + S_KIND], SK_FROM
    jne .r
    mov ecx, esi
    call fs_from
    test eax, eax
    jz .r
    mov r12d, edx
    mov r13d, r8d
    mov ecx, [rbx + S_SIZE + S_VAR]
    lea edx, [esi + 2]
    mov r8d, [rbx + S_PIECES]
    call fs_set_in
    test eax, eax
    jnz .r
    ; yang terakhir
    dec edi
    IMULO edi, r13d, .r
    add edi, r12d
    jo .r
    mov ecx, [rbx + S_SIZE + S_VAR]
    mov edx, r12d
    mov r8d, edi
    cmp edx, r8d
    jle .up
    xchg edx, r8d
.up:
    mov r9d, [rbx + S_PIECES]
    call fs_push
.r:
    ENDF

; semua yang disentuh statement ecx sampai edx
FUNC fs_walk, 16
    mov esi, ecx
    mov edi, edx
    mov [L(0)], ecx
    mov eax, [fs_nenv]
    mov [L(4)], eax
    mov eax, [fs_cnd]
    mov [L(8)], eax
    mov dword [L(12)], 0            ; sampai sini belum tentu kejadian
.l:
    mov eax, [fs_nenv]
    cmp eax, [L(4)]
    jbe .env
    dec eax
    mov ecx, eax
    shl ecx, 4
    lea rdx, [fs_env]
    cmp [rdx + rcx + 12], esi
    ja .env
    mov [fs_nenv], eax
    jmp .l
.env:
    cmp esi, edi
    jae .r
    mov eax, [L(8)]
    cmp esi, [L(12)]
    jae .cond
    inc eax
.cond:
    mov [fs_cnd], eax
    mov r13d, esi
    STMT rbx, esi
    inc esi
    movzx r12d, word [rbx + S_KIND]
    cmp r12d, SK_ELSE
    je .inside
    cmp r12d, SK_OUT
    je .out
    cmp r12d, SK_BREAK
    je .jump
    cmp r12d, SK_CONTINUE
    je .jump
    cmp r12d, SK_LOOPS
    jbe .roots
    cmp r12d, SK_ADECL
    je .roots
    cmp r12d, SK_ASET
    je .roots
    or dword [fs_eff], FE_BAR
    jmp .l
.jump:
    ; keluar dari yang lagi diliat?
    mov eax, [rbx + S_VAR]
    cmp eax, [L(0)]
    jb .bar
    cmp word [rbx + S_MODE], 0
    je .l
.bar:
    or dword [fs_eff], FE_BAR
    jmp .l
.roots:
    xor r14d, r14d
.root:
    cmp r14d, [rbx + S_NPARTS]
    jae .rooted
    mov eax, [rbx + S_PARTS]
    add eax, r14d
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    call fs_wnode
    inc r14d
    jmp .root
.rooted:
    cmp r12d, SK_IF
    je .inside
    cmp r12d, SK_FOR
    je .loop
    cmp r12d, SK_LOOPS
    je .loops
    VARP rax, [rbx + S_VAR]
    cmp word [rax + VR_TYPE], TY_STR
    je .bar
    cmp r12d, SK_ASET
    je .elem
    mov ecx, [rbx + S_VAR]
    mov edx, 2
    call fs_acc
    jmp .l
.elem:
    mov eax, [rbx + S_PARTS]
    mov rdx, [g_roots]
    mov edx, [rdx + rax * 4]
    mov ecx, [rbx + S_VAR]
    mov r8d, 2
    call fs_welem
    jmp .l
.loops:
    cmp dword [rbx + S_MODETOK], 0
    jne .bar
    cmp dword [rbx + S_KIND], SK_WHILE
    jne .inside
    ; bisa ga kelar-kelar
    or dword [fs_eff], FE_OUT | FE_ERR
    jmp .inside
.loop:
    cmp dword [rbx + S_MODETOK], 0
    jne .bar
    mov ecx, [rbx + S_VAR]
    mov edx, 2
    call fs_acc
    mov ecx, r13d
    call fs_iter
.inside:
    mov eax, [rbx + S_PIECES]
    cmp eax, [L(12)]
    jbe .l
    mov [L(12)], eax
    jmp .l
.out:
    or dword [fs_eff], FE_OUT
    xor r14d, r14d
.piece:
    cmp r14d, [rbx + S_NPIECES]
    jae .l
    mov eax, [rbx + S_PIECES]
    add eax, r14d
    inc r14d
    shl rax, 4
    add rax, [g_pieces]
    mov ecx, [rax + P_A]
    mov edx, [rax + P_KIND]
    cmp edx, PK_TEXT
    je .piece
    cmp edx, PK_EXPR
    jae .p_node
    mov edx, 1
    call fs_acc
    jmp .piece
.p_node:
    call fs_wnode
    jmp .piece
.r:
    mov eax, [L(8)]
    mov [fs_cnd], eax
    ENDF

; ---- boleh digabung?

; loop ecx bisa jadi calon? eax = 1 kalo iya, catatannya di rdx (FL_*)
FUNC fs_cand
    mov esi, ecx
    mov rdi, rdx
    STMT rbx, ecx
    cmp word [rbx + S_KIND], SK_FOR
    jne .no
    cmp dword [rbx + S_MODETOK], 0
    jne .no
    mov [rdi + FL_S], esi
    mov eax, [rbx + S_PIECES]
    mov [rdi + FL_E], eax
    lea eax, [esi + 1]
    mov [rdi + FL_B], eax
    mov eax, [rbx + S_VAR]
    mov [rdi + FL_T], eax
    mov [rdi + FL_IV], eax
    mov eax, [rbx + S_PARTS]
    mov rdx, [g_roots]
    mov eax, [rdx + rax * 4]
    mov [rdi + FL_CNT], eax
    mov eax, 1
    mov [rdi + FL_A], eax
    mov [rdi + FL_C], eax
    mov dword [rdi + FL_FROM], 0
    cmp dword [rbx + S_KIND], SK_FOR
    je .body
    cmp dword [rbx + S_KIND], SK_FROM
    jne .no
    call fs_from
    test eax, eax
    jz .no
    test r8d, r8d
    jz .no
    mov [rdi + FL_FROM], eax
    mov [rdi + FL_A], edx
    mov [rdi + FL_C], r8d
    mov eax, [rbx + S_SIZE + S_VAR]
    mov [rdi + FL_IV], eax
    inc dword [rdi + FL_B]
.body:
    mov esi, [rdi + FL_B]
    cmp esi, [rdi + FL_E]
    jae .no
.l:
    cmp esi, [rdi + FL_E]
    jae .yes
    mov ecx, esi
    call calls_in
    test eax, eax
    jnz .no
    STMT rbx, esi
    inc esi
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_ELSE
    je .l
    cmp eax, SK_IF
    je .if
    cmp eax, SK_ASET
    je .var
    cmp eax, SK_ASSIGN
    ja .no
.var:
    mov ecx, [rbx + S_VAR]
    cmp ecx, [rdi + FL_IV]
    je .no
    cmp ecx, [rdi + FL_T]
    je .no
    VARP rax, ecx
    cmp word [rax + VR_TYPE], TY_STR
    jne .l
    jmp .no
.if:
    cmp word [rbx + S_MODE], 0
    je .l
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF

; variabel ecx di badan loop rdx selalu diisi dulu sebelum dibaca? eax = 1 kalo iya
FUNC fs_priv
    mov r12d, ecx
    mov rdi, rdx
    cmp ecx, [rdi + FL_IV]
    je .yes
    cmp ecx, [rdi + FL_T]
    je .yes
    mov [lv_var], ecx
    mov esi, [rdi + FL_B]
    xor r13d, r13d
.l:
    cmp esi, [rdi + FL_E]
    jae .yes
    STMT rbx, esi
    xor r14d, r14d
.root:
    cmp r14d, [rbx + S_NPARTS]
    jae .rooted
    mov eax, [rbx + S_PARTS]
    add eax, r14d
    inc r14d
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    call lv_part
    test eax, eax
    jnz .no
    jmp .root
.rooted:
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_IF
    je .if
    cmp eax, SK_ELSE
    je .if
    cmp eax, SK_ASSIGN
    ja .n
    cmp [rbx + S_VAR], r12d
    jne .n
    cmp esi, r13d
    jae .yes
.no:
    xor eax, eax
    jmp .r
.if:
    mov eax, [rbx + S_PIECES]
    cmp eax, r13d
    jbe .n
    mov r13d, eax
.n:
    inc esi
    jmp .l
.yes:
    mov eax, 1
.r:
    ENDF

; badan loop rcx diliat pake cara edx (fs_wm), variabel loopnya udah ketauan jangkauannya
FUNC fs_body
    mov rdi, rcx
    mov [fs_wm], edx
    mov eax, [rdi + FL_IV]
    mov [fs_iv], eax
    mov eax, [fs_bn]
    mov [fs_nenv], eax
    mov ecx, [rdi + FL_S]
    call fs_iter
    mov ecx, [rdi + FL_B]
    mov edx, [rdi + FL_E]
    call fs_walk
    mov eax, [fs_bn]
    mov [fs_nenv], eax
    ENDF

; statement ke-ecx di fs_it diliat pake cara edx
fs_item:
    mov [fs_wm], edx
    lea rax, [fs_it]
    mov edx, [rax + rcx * 4 + 4]
    mov ecx, [rax + rcx * 4]
    jmp fs_walk

; loop fs_it[edx] boleh digabung ke belakang badan loop fs_it[ecx]? eax = 1 kalo iya.
; fs_nd: yang di antaranya harus pindah ke depan loop pertama
FUNC fs_legal, 32
    mov [L(0)], ecx
    mov [L(4)], edx
    lea rax, [fs_it]
    mov ecx, [rax + rcx * 4]
    lea rdx, [fs_ll]
    call fs_cand
    test eax, eax
    jz .no
    mov ecx, [L(4)]
    lea rax, [fs_it]
    mov ecx, [rax + rcx * 4]
    lea rdx, [fs_ll + FL_SIZE]
    call fs_cand
    test eax, eax
    jz .no
    lea rbx, [fs_ll]
    mov eax, [rbx + FL_FROM]
    cmp eax, [rbx + FL_SIZE + FL_FROM]
    jne .no
    mov eax, [rbx + FL_A]
    cmp eax, [rbx + FL_SIZE + FL_A]
    jne .no
    mov eax, [rbx + FL_C]
    cmp eax, [rbx + FL_SIZE + FL_C]
    jne .no
    mov ecx, [rbx + FL_CNT]
    mov edx, [rbx + FL_SIZE + FL_CNT]
    call lf_same
    jne .no
    mov eax, [rbx + FL_E]
    sub eax, [rbx + FL_B]
    add eax, [rbx + FL_SIZE + FL_E]
    sub eax, [rbx + FL_SIZE + FL_B]
    cmp eax, FS_BODY
    ja .no
    ; yang di antaranya, dari belakang: yang dibutuhin loop kedua (atau yang ikut pindah) ikut pindah
    call fs_reset
    mov ecx, [L(4)]
    mov edx, 1
    call fs_item
    mov r12d, [fs_eff]
    mov esi, [L(4)]
.between:
    dec esi
    cmp esi, [L(0)]
    jbe .moved
    xor eax, eax
    mov [fs_eff], eax
    mov [fs_hit], eax
    lea rdx, [fs_nd]
    mov [rdx + rsi], al
    mov ecx, esi
    mov edx, 2
    call fs_item
    mov eax, r12d
    mov edx, [fs_eff]
    call fs_clash
    or eax, [fs_hit]
    test eax, eax
    jz .between
    lea rdx, [fs_nd]
    mov byte [rdx + rsi], 1
    mov ecx, esi
    mov edx, 1
    call fs_item
    or r12d, [fs_eff]
    jmp .between
.moved:
    ; yang pindah ga boleh ada urusan sama loop pertama
    call fs_reset
    mov ecx, [L(0)]
    mov edx, 1
    call fs_item
    mov r12d, [fs_eff]
    mov esi, [L(0)]
.over:
    inc esi
    cmp esi, [L(4)]
    jae .bodies
    lea rdx, [fs_nd]
    cmp byte [rdx + rsi], 0
    je .over
    mov dword [fs_eff], 0
    mov ecx, esi
    mov edx, 2
    call fs_item
    mov eax, r12d
    mov edx, [fs_eff]
    call fs_clash
    or eax, [fs_hit]
    test eax, eax
    jz .over
    jmp .no
.bodies:
    call fs_reset
    lea rcx, [fs_ll]
    mov edx, 1
    call fs_body
    test dword [fs_eff], FE_BAR | FE_OUT
    jnz .no
    mov ecx, [rbx + FL_IV]
    mov edx, 2
    call fs_acc
    mov ecx, [rbx + FL_T]
    mov edx, 2
    call fs_acc
    ; banyak putaran loop kedua ga boleh diubah yang pertama
    mov dword [fs_eff], 0
    mov dword [fs_hit], 0
    mov dword [fs_wm], 2
    mov ecx, [rbx + FL_SIZE + FL_CNT]
    call fs_wnode
    cmp dword [fs_hit], 0
    jne .no
    ; variabel biasa yang dipake bareng
    mov dword [fs_eff], 0
    lea rcx, [fs_ll + FL_SIZE]
    mov edx, 4
    call fs_body
    test dword [fs_eff], FE_BAR | FE_OUT
    jnz .no
    mov ecx, [rbx + FL_SIZE + FL_IV]
    mov edx, 2
    call fs_acc
    mov ecx, [rbx + FL_SIZE + FL_T]
    mov edx, 2
    call fs_acc
    cmp dword [fs_hit], 0
    jne .no
    xor esi, esi
.shared:
    cmp esi, [fs_nx]
    jae .arrays
    lea rax, [fs_xs]
    mov ecx, [rax + rsi * 4]
    lea rdx, [fs_ll]
    call fs_priv
    test eax, eax
    jz .no
    lea rax, [fs_xs]
    mov ecx, [rax + rsi * 4]
    lea rdx, [fs_ll + FL_SIZE]
    call fs_priv
    test eax, eax
    jz .no
    inc esi
    jmp .shared
.arrays:
    ; r13d = 1: loop pertama bisa error, r14d = 1: yang kedua
    xor eax, eax
    mov [fs_nt], eax
    mov [fs_eff], eax
    lea rcx, [fs_ll]
    mov edx, 3
    call fs_body
    mov eax, [fs_nt]
    mov [fs_nt1], eax
    mov r13d, [fs_eff]
    mov dword [fs_eff], 0
    lea rcx, [fs_ll + FL_SIZE]
    mov edx, 3
    call fs_body
    mov r14d, [fs_eff]
    mov eax, r13d
    or eax, r14d
    test eax, FE_BAR
    jnz .no
    xor r12d, r12d                  ; ada array yang sama?
    lea rsi, [fs_ta]
    xor edi, edi
.one:
    cmp edi, [fs_nt1]
    jae .two
    test dword [rsi + 8], FA_SAFE
    jnz .o_safe
    inc r13d
.o_safe:
    mov ecx, [fs_nt1]
    imul eax, ecx, 12
    lea rdx, [fs_ta]
    add rdx, rax
.pair:
    cmp ecx, [fs_nt]
    jae .paired
    mov eax, [rsi]
    cmp eax, [rdx]
    jne .pair_n
    inc r12d
    mov eax, [rsi + 8]
    or eax, [rdx + 8]
    test eax, FA_SET
    jz .pair_n
    mov eax, [rsi + 8]
    and eax, [rdx + 8]
    test eax, FA_AFF
    jz .no
    ; elemennya harus udah dilewatin loop pertama
    mov eax, [rsi + 4]
    sub eax, [rdx + 4]
    cmp dword [rbx + FL_C], 0
    jg .forward
    neg eax
.forward:
    cmp eax, 0
    jl .no
.pair_n:
    add rdx, 12
    inc ecx
    jmp .pair
.paired:
    add rsi, 12
    inc edi
    jmp .one
.two:
    test r12d, r12d
    jz .no
    test r13d, r13d
    jz .yes
    ; loop pertama bisa error: yang kedua ga boleh, kecuali index yang di putaran yang sama udah lolos di
    ; loop pertama
.check:
    test r14d, r14d
    jnz .no
    cmp edi, [fs_nt]
    jae .yes
    mov rcx, rsi
    add rsi, 12
    inc edi
    test dword [rcx + 8], FA_SAFE
    jnz .check
    test dword [rcx + 8], FA_AFF
    jz .no
    call .covered
    test eax, eax
    jnz .check
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF
; sentuhan rcx ke-cover sama yang pasti kejadian di loop pertama? eax = 1 kalo iya
.covered:
    VARP r8, [rcx]
    mov r8d, [r8 + VR_ALEN]
    sub r8d, [rcx + 4]              ; variabelnya paling gede segini
    xor r9d, r9d
    lea rdx, [fs_ta]
    mov r10d, [fs_nt1]
.c_l:
    test r10d, r10d
    jz .c_r
    dec r10d
    mov eax, [rdx + 8]
    and eax, FA_AFF | FA_SURE
    cmp eax, FA_AFF | FA_SURE
    jne .c_n
    mov eax, [rdx + 4]
    cmp eax, [rcx + 4]
    jg .c_top
    or r9d, 1
.c_top:
    VARP rax, [rdx]
    mov eax, [rax + VR_ALEN]
    sub eax, [rdx + 4]
    cmp eax, r8d
    jg .c_n
    or r9d, 2
.c_n:
    add rdx, 12
    jmp .c_l
.c_r:
    xor eax, eax
    cmp r9d, 3
    jne .c_no
    inc eax
.c_no:
    ret

; ---- gabungin

; statement ecx sampai edx disalin apa adanya, nama variabelnya bisa ganti
FUNC fs_cp, 16
    mov esi, ecx
    mov edi, edx
.l:
    cmp esi, edi
    jae .r
    mov ecx, esi
    call fs_same
    mov rbx, rdx
    inc esi
    cmp dword [fs_vhi], 0
    je .l
    mov r12d, [rbx + S_NPARTS]
    cmp r12d, 2
    ja .bad
    xor r13d, r13d
.node:
    cmp r13d, r12d
    jae .nodes
    mov eax, [rbx + S_PARTS]
    add eax, r13d
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    call fs_node
    lea rdx, [L(0)]
    mov [rdx + r13 * 4], eax
    inc r13d
    jmp .node
.nodes:
    mov eax, dword [g_nroots]
    mov [rbx + S_PARTS], eax
    xor r13d, r13d
.root:
    cmp r13d, r12d
    jae .l
    lea rdx, [L(0)]
    mov ecx, [rdx + r13 * 4]
    call fs_root
    inc r13d
    jmp .root
.bad:
    mov dword [fs_fail], 1
.r:
    ENDF

; loop fs_it[edx] ditaruh di belakang badan loop fs_it[ecx]. catatannya masih yang dari fs_legal.
; hasilnya di fs_nf..fs_nu, loop gabungannya fs_np
FUNC fs_fuse, 32
    mov [L(0)], ecx
    mov [L(4)], edx
    lea rbx, [fs_ll]
    mov eax, [fs_slot]
    xor eax, 1
    lea rdx, [fs_sb]
    mov eax, [rdx + rax * 4]
    mov [fs_top], eax
    mov [fs_nf], eax
    add eax, FS_SIZE
    mov [fs_lim], eax
    mov dword [fs_fail], 0
    mov ecx, [fs_cf]
    mov edx, [rbx + FL_S]
    call fs_cp
    mov eax, 1
    call .between
    mov eax, [fs_top]
    mov [fs_np], eax
    mov ecx, [rbx + FL_S]
    mov edx, [rbx + FL_E]
    call fs_cp
    mov eax, [fs_top]
    mov [L(8)], eax
    mov ecx, [rbx + FL_SIZE + FL_IV]
    cmp ecx, [rbx + FL_IV]
    je .second
    ; variabelnya beda: isinya sama terus, jadi yang dibaca variabel loop pertama aja
    STMT rdx, [rbx + FL_SIZE + FL_S]
    mov eax, [rdx + S_TOK]
    mov [fs_tok], eax
    mov ecx, [rbx + FL_IV]
    call fs_vnode
    mov ecx, eax
    call fs_root
    mov esi, eax
    call fs_new
    mov word [rdx + S_KIND], SK_ASSIGN
    mov eax, [fs_tok]
    mov [rdx + S_TOK], eax
    mov [rdx + S_PARTS], esi
    mov dword [rdx + S_NPARTS], 1
    mov ecx, [rbx + FL_SIZE + FL_IV]
    mov [rdx + S_VAR], ecx
    mov [fs_vlo], ecx
    inc ecx
    mov [fs_vhi], ecx
    mov eax, [rbx + FL_IV]
    mov [fs_vnew], eax
.second:
    mov ecx, [rbx + FL_SIZE + FL_B]
    mov edx, [rbx + FL_SIZE + FL_E]
    call fs_cp
    xor eax, eax
    mov [fs_vlo], eax
    mov [fs_vhi], eax
    mov ecx, [fs_top]
    sub ecx, [L(8)]
    mov [L(8)], ecx                 ; badannya nambah segini
    call .between
    mov ecx, [rbx + FL_SIZE + FL_E]
    mov edx, [fs_ct]
    call fs_cp
    mov eax, [fs_top]
    mov [fs_nu], eax
    cmp dword [fs_fail], 0
    jne .r
    sub eax, [fs_nf]
    add eax, [fs_cf]
    sub eax, [fs_ct]
    mov [L(12)], eax                ; semuanya nambah segini
    ; ujung-ujung bloknya
    mov esi, [fs_cf]
.fix:
    cmp esi, [fs_ct]
    jae .r
    cmp esi, [rbx + FL_SIZE + FL_S]
    jne .fix_go
    mov esi, [rbx + FL_SIZE + FL_B]
.fix_go:
    STMT rdi, esi
    movzx eax, word [rdi + S_KIND]
    cmp eax, SK_IF
    je .block
    cmp eax, SK_ELSE
    je .block
    cmp eax, SK_FOR
    je .block
    cmp eax, SK_LOOPS
    je .block
    cmp eax, SK_DEF
    jne .fix_n
.block:
    mov rcx, [fs_map]
    mov ecx, [rcx + rsi * 4]
    mov r8d, [rdi + S_PIECES]
    lea eax, [r8d + ecx]
    sub eax, esi
    cmp esi, [rbx + FL_S]
    ja .set
    je .grown
    cmp r8d, [rbx + FL_SIZE + FL_S]
    jbe .set
    add eax, [L(12)]
    jmp .set
.grown:
    add eax, [L(8)]
.set:
    STMT rdx, ecx
    mov [rdx + S_PIECES], eax
.fix_n:
    inc esi
    jmp .fix
.r:
    ENDF
; yang di antara dua loopnya: eax = 1 yang harus pindah ke depan, 0 sisanya
.between:
    push rsi
    push rdi
    mov edi, eax
    mov esi, [L(0) + 24]
.bt_l:
    inc esi
    cmp esi, [L(4) + 24]
    jae .bt_r
    lea rax, [fs_nd]
    movzx eax, byte [rax + rsi]
    cmp eax, edi
    jne .bt_l
    lea rax, [fs_it]
    mov ecx, [rax + rsi * 4]
    mov edx, [rax + rsi * 4 + 4]
    call fs_cp
    jmp .bt_l
.bt_r:
    pop rdi
    pop rsi
    ret

; ujung statement ecx, sekalian else-nya -> eax
fs_end:
    STMT r8, ecx
    movzx edx, word [r8 + S_KIND]
    lea eax, [ecx + 1]
    cmp edx, SK_IF
    je .if
    cmp edx, SK_FOR
    je .block
    cmp edx, SK_LOOPS
    je .block
    cmp edx, SK_GROUP
    je .block
    cmp edx, SK_DEF
    jne .r
.block:
    mov eax, [r8 + S_PIECES]
    ret
.if:
    mov eax, [r8 + S_PIECES]
    STMT r8, eax
    cmp word [r8 + S_KIND], SK_ELSE
    jne .r
    cmp [r8 + S_VAR], ecx
    jne .r
    mov eax, [r8 + S_PIECES]
.r:
    ret

; statement-statement sejajar di blok yang ada statement ecx-nya: fs_it. eax = statement itu yang ke berapa,
; -1 kalo kebanyakan
FUNC fs_block
    mov esi, ecx
    mov ebx, [fs_cf]
    xor edi, edi
    mov [fs_bn], edi
    mov [fs_nenv], edi
.l:
    cmp edi, FS_ITEMS
    jae .no
    lea rax, [fs_it]
    mov [rax + rdi * 4], ebx
    mov ecx, ebx
    call fs_end
    cmp esi, eax
    jae .next
    cmp esi, ebx
    je .found
    ; di dalemnya
    xor edi, edi
    STMT rdx, ebx
    cmp word [rdx + S_KIND], SK_IF
    jne .in
    cmp esi, [rdx + S_PIECES]
    jb .in
    mov ebx, [rdx + S_PIECES]
.in:
    cmp word [rdx + S_KIND], SK_FOR
    jne .down
    mov ecx, ebx
    call fs_iter
    mov eax, [fs_nenv]
    mov [fs_bn], eax
.down:
    inc ebx
    jmp .l
.next:
    inc edi
    mov ebx, eax
    jmp .l
.found:
    lea rcx, [fs_it]
    mov [rcx + rdi * 4 + 4], eax
    mov eax, edi
    jmp .r
.no:
    mov eax, -1
.r:
    ENDF

; for ke-ecx di salinan yang sekarang -> eax, -1 = abis
fs_nth:
    mov edx, [fs_cf]
.l:
    mov eax, -1
    cmp edx, [fs_ct]
    jae .r
    STMT r8, edx
    inc edx
    cmp word [r8 + S_KIND], SK_FOR
    jne .l
    dec ecx
    jns .l
    lea eax, [edx - 1]
.r:
    ret

; ada yang bisa digabung di salinan yang sekarang? eax = 1 kalo iya
FUNC fs_any
    xor ebx, ebx
.q:
    mov ecx, ebx
    call fs_nth
    cmp eax, -1
    je .no
    inc ebx
    mov r13d, eax
    mov ecx, eax
    call fj_ok
    test eax, eax
    jnz .r
    mov ecx, r13d
    call fs_block
    mov esi, eax
    cmp eax, -1
    je .q
    mov edi, eax
    mov r12d, FS_FAR
.p:
    dec r12d
    js .q
    dec edi
    js .q
    lea rax, [fs_it]
    STMT rcx, [rax + rdi * 4]
    cmp word [rcx + S_KIND], SK_FOR
    jne .p
    mov ecx, edi
    mov edx, esi
    call fs_legal
    test eax, eax
    jz .p
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; ---- biaya

; nilai eax (N_MAP) siap sesudah berapa siklus: 0 = ga gantung sama yang lagi diliat
fs_reach:
    test eax, eax
    jz .r
    call strip
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_LOADV
    jbe .none
    cmp eax, O_FCONST
    je .none
    mov eax, [rcx + N_MAP]
.r:
    ret
.none:
    xor eax, eax
    ret

; badan loop ecx (sampai ENDLOOP edx) dari phi r8d: siklus paling lama sampai balik ke phi itu lagi -> eax.
; r8d = 0: dari mana aja, siklus paling lama dari awal badan sampai nilai terakhirnya
FUNC fs_path, 16
    mov [L(0)], ecx
    mov [L(4)], edx
    mov r15d, r8d
    xor r14d, r14d
    mov edi, ecx
.zero:
    ND rax, edi
    mov edi, [rax + N_NEXT]
    ND rcx, edi
    mov dword [rcx + N_MAP], 0
    cmp edi, [L(4)]
    jne .zero
    test r15d, r15d
    jz .go
    ND rax, r15d
    mov dword [rax + N_MAP], 1
.go:
    mov edi, [L(0)]
.n:
    ND rax, edi
    mov edi, [rax + N_NEXT]
    cmp edi, [L(4)]
    je .r
    ND rbx, edi
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_PHI
    je .n
    cmp r12d, O_ARG
    je .arg
    cmp r12d, O_LOADV
    jbe .n
    cmp r12d, O_FCONST
    je .n
    cmp r12d, O_VSUM
    jbe .calc
    cmp r12d, O_VLAST
    jb .n
    cmp r12d, O_VREV
    ja .n
.calc:
    cmp r12d, O_VACC
    je .sum
    cmp r12d, O_VDOT
    je .sum
    mov eax, [rbx + N_A]
    call fs_reach
    mov r13d, eax
    cmp r12d, O_LOAD
    je .got
    mov eax, [rbx + N_B]
    call fs_reach
    cmp eax, r13d
    jbe .b
    mov r13d, eax
.b:
    cmp r12d, O_SEL
    jne .got
    mov eax, [rbx + N_C]
    call fs_reach
    cmp eax, r13d
    jbe .got
    mov r13d, eax
.got:
    test r15d, r15d
    jz .late
    test r13d, r13d
    jz .n
.late:
    call .lat
    add r13d, eax
.ready:
    mov [rbx + N_MAP], r13d
    test r15d, r15d
    jnz .n
    cmp r13d, r14d
    jbe .n
    mov r14d, r13d
    jmp .n
    ; penampung a cuma ditambahin di ujungnya
.sum:
    mov eax, [rbx + N_B]
    call fs_reach
    mov r13d, eax
    cmp r12d, O_VDOT
    jne .sum_b
    mov eax, [rbx + N_C]
    call fs_reach
    cmp eax, r13d
    jbe .sum_b
    mov r13d, eax
.sum_b:
    test r13d, r13d
    jz .sum_a
    add r13d, 5
.sum_a:
    mov eax, [rbx + N_A]
    call fs_reach
    test eax, eax
    jz .sum_r
    inc eax
    cmp eax, r13d
    jbe .sum_r
    mov r13d, eax
.sum_r:
    test r13d, r13d
    jz .n
    jmp .ready
.arg:
    mov eax, [rbx + N_A]
    call fs_reach
    test eax, eax
    jz .n
    cmp r15d, [rbx + N_B]
    jne .join
    cmp eax, r14d
    jbe .n
    mov r14d, eax
    jmp .n
.join:
    ND rcx, [rbx + N_B]
    cmp eax, [rcx + N_MAP]
    jbe .n
    mov [rcx + N_MAP], eax
    jmp .n
.r:
    mov eax, r14d
    ENDF
.lat:
    ; kali angka bulat simd: 5 (32 bit 10), biasa 3
    cmp r12d, O_MUL
    jne .lt
    movzx ecx, byte [rbx + N_FL]
    test ecx, FL_VEC
    jz .lt
    mov eax, 5
    test ecx, FL_L16
    jnz .lt_r0
    add eax, eax
.lt_r0:
    ret
.lt:
    lea rcx, [fs_lat]
.lt_l:
    movzx eax, byte [rcx]
    test eax, eax
    jz .lt_one
    cmp eax, r12d
    je .lt_r
    add rcx, 2
    jmp .lt_l
.lt_r:
    movzx eax, byte [rcx + 1]
    ret
.lt_one:
    inc eax
    ret

; hitungan yang nyambung dari putaran ke putaran di badan loop ecx (sampai ENDLOOP edx), yang paling panjang -> eax
FUNC fs_loopy
    mov esi, ecx
    mov edi, edx
    mov ebx, ecx
    xor r12d, r12d
    mov r13d, 24                    ; paling banyak segini phi
.phi:
    ND rax, esi
    mov esi, [rax + N_NEXT]
    cmp esi, edi
    je .r
    ND rcx, esi
    cmp byte [rcx + N_OP], O_PHI
    jne .phi
    cmp [rcx + N_B], ebx
    jne .phi
    dec r13d
    js .r
    mov ecx, ebx
    mov edx, edi
    mov r8d, esi
    call fs_path
    cmp eax, r12d
    jbe .phi
    mov r12d, eax
    jmp .phi
.r:
    mov eax, r12d
    test eax, eax
    jz .none
    dec eax                         ; mulainya dari 1
.none:
    ENDF
fs_lat:
    db O_FADD, 3, O_FSUB, 3, O_FMUL, 4, O_FDIV, 14, O_SQRT, 16, O_MUL, 3, O_DIV, 12, O_MOD, 12
    db O_F2I, 5, O_I2F, 5, O_LOAD, 5, O_VSUM, 3, O_VLAST, 3, O_VQUO, 16, O_GCD, 30, O_MULH, 5, O_FCMP, 3
    db O_SEL, 2, 0
    align 4, db 0

; unit yang barusan dibangun kering: biaya tiap loop paling dalemnya dicatet di fs_rt_a.
; satuannya siklus * 64 * 256 per putaran loop aslinya
FUNC fs_rates, 16
    mov esi, H_FIRST
    mov dword [L(0)], 0
    mov dword [L(12)], 0
.l:
    ND rax, esi
    mov esi, [rax + N_NEXT]
    cmp esi, H_LAST
    je .r
    ND rbx, esi
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_LOOP
    je .open
    cmp eax, O_ENDLOOP
    je .close
    cmp dword [L(0)], 0
    je .l
    call .count
    jmp .l
.open:
    inc dword [L(12)]
    mov [L(0)], esi
    xor eax, eax
    mov [fs_cu], eax
    mov [fs_cl], eax
    mov [fs_cs], eax
    mov [fs_cv], eax
    mov [fs_cx], eax
    mov [fs_ca], eax
    mov [fs_cr], eax
    mov [fs_cw], eax
    mov [fs_csi], eax
    jmp .l
.close:
    dec dword [L(12)]
    mov ecx, [L(0)]
    test ecx, ecx
    jz .l
    mov [L(8)], ecx
    mov dword [L(0)], 0
    mov eax, [fs_nr]
    cmp eax, FS_RATES
    jae .l
    inc dword [fs_nr]
    imul eax, eax, FS_RATE
    lea rdi, [fs_rt_a]
    add rdi, rax
    ND rdx, [rbx + N_RG]
    mov eax, [rdx + RG_S0]
    mov [rdi], eax
    ND rdx, ecx
    mov eax, [rdx + N_D]
    cmp eax, 1
    jge .step
    mov eax, 1
.step:
    mov [rdi + 4], eax
    ; yang di luar loopnya udah siap dari tadi
    mov ecx, H_FIRST
.clean:
    ND rax, ecx
    mov dword [rax + N_MAP], 0
    mov ecx, [rax + N_NEXT]
    cmp ecx, H_LAST
    jne .clean
    mov ecx, [L(8)]
    mov edx, esi
    call fs_loopy
    shl eax, 6
    mov [L(4)], eax
    ; putaran yang beda dikerjain barengan, tapi antrean hitungannya cuma muat segini: rantai yang
    ; panjang bikin mesinnya nungguin
    mov ecx, [L(8)]
    mov edx, esi
    xor r8d, r8d
    call fs_path
    imul eax, [fs_cu]
    shl eax, 6
    xor edx, edx
    mov ecx, FS_QUEUE
    div ecx
    mov ecx, eax
    mov eax, [L(4)]
    call .most
    ; yang paling macet yang nentuin: lebar mesinnya, baca, tulis, atau port hitungan simd
    imul ecx, [fs_cu], 13
    call .most
    imul ecx, [fs_cl], 32
    call .most
    ; satu array doang yang diisi: dua simpanan ke baris yang sama bisa barengan
    imul ecx, [fs_cs], 32
    mov edx, [fs_cw]
    lea r8d, [rdx - 1]
    and r8d, edx
    test r8d, r8d
    jz .one
    add ecx, ecx
.one:
    call .most
    imul ecx, [fs_cv], 21
    call .most
    imul ecx, [fs_cx], 32
    call .most
    imul ecx, [fs_ca], 32
    call .most
    shl eax, 8
    xor edx, edx
    mov ecx, [rdi + 4]
    div ecx
    inc eax
    mov [rdi + 8], eax
    mov eax, [fs_cr]
    mov [rdi + 12], eax
    mov eax, [fs_cw]
    mov [rdi + 16], eax
    mov eax, [fs_csi]
    mov [rdi + 20], eax
    mov eax, [L(12)]
    mov [rdi + 24], eax
    jmp .l
.r:
    ENDF
.most:
    cmp eax, ecx
    jae .m_r
    mov eax, ecx
.m_r:
    ret
; node rbx (op eax)
.count:
    movzx ecx, byte [rbx + N_FL]
    and ecx, FL_VEC | FL_BYTE
    cmp ecx, FL_VEC
    jne .c_one
    or dword [fs_csi], 1
    movzx ecx, byte [rbx + N_FL]
    and ecx, FL_L16 | FL_L8
    jz_ ecx, .c_one
    cmp ecx, FL_L16 | FL_L8         ; double
    je .c_one
    or dword [fs_csi], 2
.c_one:
    cmp eax, O_LOAD
    je .c_load
    test byte [rbx + N_FL], FL_FUSE
    jnz .c_r
    cmp eax, O_STORE
    je .c_store
    mov edx, eax
    lea rcx, [fs_uops]
.c_l:
    movzx eax, byte [rcx]
    test eax, eax
    jz .c_got
    cmp eax, edx
    je .c_got
    add rcx, 4
    jmp .c_l
.c_got:
    movzx eax, byte [rcx + 1]
    add [fs_cu], eax
    test byte [rbx + N_FL], FL_VEC
    jz .c_r
    movzx eax, byte [rcx + 2]
    add [fs_cv], eax
    movzx eax, byte [rcx + 3]
    add [fs_cx], eax
    cmp edx, O_FADD
    je .c_fadd
    cmp edx, O_FSUB
    je .c_fadd
    cmp edx, O_MUL
    jne .c_r
    ; kali 32 bit simd dua kali kerja
    test byte [rbx + N_FL], FL_L16
    jnz .c_r
    inc dword [fs_cu]
    inc dword [fs_cv]
    inc dword [fs_cx]
.c_r:
    ret
.c_fadd:
    inc dword [fs_ca]
    ret
.c_load:
    call .c_bit
    or [fs_cr], eax
    inc dword [fs_cl]
    test byte [rbx + N_FL], FL_FUSE
    jnz .c_wide
    inc dword [fs_cu]
.c_wide:
    call .c_lane
    jz .c_r
    ; dilebarin dulu
    inc dword [fs_cv]
    inc dword [fs_cu]
    ret
.c_store:
    call .c_bit
    or [fs_cw], eax
    inc dword [fs_cs]
    inc dword [fs_cu]
    call .c_lane
    jz .c_r
    add dword [fs_cv], 2
    add dword [fs_cu], 2
    ret
.c_bit:
    mov ecx, [rbx + N_C]
    mov eax, 1
    shl eax, cl
    ret
; simd rbx lebar lajurnya beda sama isi arraynya? nz kalo iya
.c_lane:
    movzx eax, byte [rbx + N_FL]
    test eax, FL_VEC
    jz .c_r
    mov edx, 4
    and eax, FL_L16 | FL_L8 | FL_BYTE
    jz_ eax, .c_size
    mov edx, 8
    cmp eax, FL_L16
    jne .c_l8
    mov edx, 2
.c_l8:
    cmp eax, FL_L8
    jne .c_size
    mov edx, 1
.c_size:
    mov ecx, [rbx + N_C]
    push rdx
    call el_size
    pop rdx
    cmp eax, edx
    ret
; op, uop, terus kalo simd / float: yang butuh port hitungan simd (ada tiga), yang cuma bisa di dua di antaranya
fs_uops:
    db O_PHI, 0, 0, 0, O_ARG, 0, 0, 0, O_BR, 0, 0, 0, O_ELSE, 0, 0, 0, O_ENDIF, 0, 0, 0, O_EXIT, 0, 0, 0
    db O_CONST, 0, 0, 0, O_PI, 0, 0, 0, O_FCONST, 0, 0, 0, O_BLOCK, 0, 0, 0, O_ENDBLK, 0, 0, 0, O_LOADV, 0, 0, 0
    db O_MUL, 1, 1, 1, O_MULH, 5, 5, 2, O_SHL, 1, 1, 1, O_SHR, 1, 1, 1, O_SAR, 1, 1, 1, O_CMP, 1, 1, 1, O_FCMP, 1, 1, 1
    db O_FMUL, 1, 1, 1, O_FDIV, 20, 20, 0, O_SQRT, 12, 12, 0, O_DIV, 24, 24, 0, O_MOD, 24, 24, 0, O_VQUO, 30, 30, 0
    db O_SEL, 2, 2, 0, O_VMM, 1, 1, 1, O_VACC, 3, 3, 2, O_VDOT, 2, 2, 1, O_VLAST, 2, 2, 0, O_VSUM, 4, 4, 0
    db O_I2F, 2, 2, 1, O_F2I, 2, 2, 1, O_GCD, 200, 0, 0, O_INPUT, 100, 0, 0, O_STREQ, 40, 0, 0
    db 0, 1, 1, 0
    align 4, db 0

; loop punya statement ecx -> eax = biaya per putarannya, edx = yang salinannya paling dikit. 0 = ga ada
fs_rate:
    push rbx
    push rsi
    inc ecx                         ; dicatetnya per badan
    xor eax, eax
    xor edx, edx
    xor r8d, r8d                    ; langkah paling gede, paling kecil
    mov r9d, INT_MAX
    lea rbx, [fs_rt_a]
    mov r10d, [fs_nr]
.l:
    test r10d, r10d
    jz .r
    dec r10d
    cmp [rbx], ecx
    jne .n
    mov r11d, [rbx + 4]
    mov esi, [rbx + 8]
    cmp r11d, r8d
    jl .small
    jg .big
    cmp esi, eax
    jae .small
.big:
    mov r8d, r11d
    mov eax, [rbx + 12]
    mov [fs_cr], eax
    mov eax, [rbx + 16]
    mov [fs_cw], eax
    mov eax, [rbx + 20]
    mov [fs_csi], eax
    mov eax, [rbx + 24]
    mov [fs_cd], eax
    mov eax, esi
.small:
    cmp r11d, r9d
    jge .n
    mov r9d, r11d
    mov edx, esi
.n:
    add rbx, FS_RATE
    jmp .l
.r:
    mov ecx, r8d
    pop rsi
    pop rbx
    ret

; sama, tapi sekalian pembuka, penutup, sama sisa putarannya. banyak putarannya r8d, 0 = ga ketauan
FUNC fs_cost
    mov edi, r8d
    call fs_rate
    test eax, eax
    jz .r
    test edi, edi
    jz .r
    mov ebx, eax
    mov r12d, edx
    mov esi, ecx
    ; sisanya jalan satu-satu
    cmp edi, 0x10000
    jae .long
    mov eax, edi
    xor edx, edx
    div esi
    mov eax, edx
    shl eax, 8
    xor edx, edx
    div edi
    mov ecx, r12d
    sub ecx, ebx
    jbe .long
    shr ecx, 8
    imul eax, ecx
    add ebx, eax
.long:
    mov eax, FS_OPEN << 14
    xor edx, edx
    div edi
    add eax, ebx
.r:
    ENDF

; yang barusan dicatet fs_rate disimpen: ecx = 0 loop pertama, 1 kedua, 2 gabungannya. eax tetep
fs_mark:
    shl ecx, 4
    lea rdx, [fs_m]
    add rdx, rcx
    mov ecx, [fs_cr]
    mov [rdx], ecx
    mov ecx, [fs_cw]
    mov [rdx + 4], ecx
    mov ecx, [fs_csi]
    mov [rdx + 8], ecx
    mov ecx, [fs_cd]
    mov [rdx + 12], ecx
    ret

; sentuhan ke-ecx: arraynya baru ketemu? eax = byte per elemennya, 0 = udah. edx = bitnya
fs_uniq:
    push rbx
    push rsi
    lea rbx, [fs_ta]
    imul eax, ecx, 12
    mov esi, [rbx + rax]
.l:
    dec ecx
    js .new
    imul eax, ecx, 12
    cmp [rbx + rax], esi
    jne .l
    xor eax, eax
    jmp .r
.new:
    mov ecx, esi
    call el_size
    mov ecx, esi
    mov edx, 1
    shl edx, cl
.r:
    pop rsi
    pop rbx
    ret

; loop ke-ecx (kayak fs_mark): byte per putaran array yang langsung diisi tanpa dibaca, padahal ada array lain
; yang diisi juga -> eax
FUNC fs_blind
    shl ecx, 4
    lea rbx, [fs_m]
    add rbx, rcx
    xor esi, esi
    xor edi, edi
    xor r12d, r12d                  ; yang pertama
    xor r13d, r13d                  ; ada yang dibaca terus diisi
.l:
    cmp esi, [fs_nt]
    jae .done
    mov ecx, esi
    inc esi
    call fs_uniq
    test eax, eax
    jz .l
    mov ecx, [rbx + 4]
    test ecx, edx
    jz .l
    mov ecx, [rbx]
    test ecx, edx
    jnz .both
    add edi, eax
    test r12d, r12d
    jnz .l
    mov r12d, eax
    jmp .l
.both:
    mov r13d, 1
    jmp .l
.done:
    mov eax, edi
    test r13d, r13d
    jnz .r
    sub eax, r12d
.r:
    ENDF

; yang diirit dari cache gara-gara arraynya cuma dilewatin sekali -> eax, satuannya sama kayak biaya. bisa minus.
; r8d = banyak putarannya, 0 = ga ketauan. yang diliat kode jadinya: baca yang udah kebuang ga dihitung
FUNC fs_mem, 16
    mov [L(0)], r8d
    xor r12d, r12d                  ; semuanya segede apa
    xor r13d, r13d                  ; byte per putaran yang ga usah diambil lagi
    xor esi, esi
.l:
    cmp esi, [fs_nt]
    jae .sum
    mov ecx, esi
    call fs_uniq
    mov ebx, esi
    inc esi
    test eax, eax
    jz .l
    mov r14d, eax
    ; disentuh di loop mana aja?
    mov ecx, [fs_m]
    mov r8d, [fs_m + 4]
    or ecx, r8d
    and ecx, edx
    mov r9d, [fs_m + 16]
    mov r10d, [fs_m + 20]
    or r9d, r10d
    and r9d, edx
    mov eax, ecx
    or eax, r9d
    test eax, eax
    jz .l
    and ecx, r9d
    test ecx, ecx
    jz .size
    add r13d, r14d
    and r8d, r10d
    test r8d, edx
    jz .size
    add r13d, r14d
.size:
    imul ebx, ebx, 12
    lea rcx, [fs_ta]
    add rbx, rcx
    VARP rcx, [rbx]
    mov edx, [rcx + VR_ALEN]
    mov eax, [L(0)]
    test eax, eax
    jz .len
    cmp eax, edx
    jae .len
    mov edx, eax
.len:
    imul edx, r14d
    add r12d, edx
    jmp .l
.sum:
    xor eax, eax
    cmp r12d, 0xA000
    jbe .r
    imul eax, r13d, 2048
    cmp r12d, 0x140000
    ja .r
    ; di cache kedua: simpanan ke baris yang belum ada di cache pertama harus antri urut. dua array yang
    ; diisi selang-seling jadi saling nungguin
    xor ecx, ecx
    call fs_blind
    mov edi, eax
    mov ecx, 1
    call fs_blind
    add edi, eax
    mov ecx, 2
    call fs_blind
    sub edi, eax
    shl edi, 11
    imul eax, r13d, 683
    add eax, edi
.r:
    ENDF

; ---- milih

; salinan fs_top ditutup: abis itu lanjut ke fs_rt
fs_seal:
    inc dword [fs_lim]
    call fs_new
    mov word [rdx + S_KIND], SK_DEF
    mov ecx, [fs_rt]
    test ecx, ecx
    jnz .set
    lea ecx, [eax + 1]
.set:
    mov [rdx + S_PIECES], ecx
    ret

; jangkauan semua variabel disimpen di tempat ke-ecx (0 / 2) / dibalikin
fs_put:
    push rbx
    push rsi
    lea rbx, [fs_sav]
    lea rbx, [rbx + rcx * 8]
    mov esi, dword [g_nvars]
    shl esi, 2
    mov rcx, [rbx]
    mov rdx, [v_lo]
    mov r8d, esi
    call mem_copy
    mov rcx, [rbx + 8]
    mov rdx, [v_hi]
    jmp fs_get.last
fs_get:
    push rbx
    push rsi
    lea rbx, [fs_sav]
    lea rbx, [rbx + rcx * 8]
    mov esi, dword [g_nvars]
    shl esi, 2
    mov rcx, [v_lo]
    mov rdx, [rbx]
    mov r8d, esi
    call mem_copy
    mov rcx, [v_hi]
    mov rdx, [rbx + 8]
.last:
    mov r8d, esi
    call mem_copy
    pop rsi
    pop rbx
    ret

; salinan ecx sampai edx jadi programnya / balik ke aslinya
fs_enter:
    mov [fs_at], ecx
    mov eax, [fs_all_n]
    mov dword [g_nstmt], eax
    ret
fs_leave:
    mov dword [fs_at], 0
    mov eax, [fs_main]
    mov dword [g_nstmt], eax
    ret

; salinan ecx sampai edx dibangun kering, biayanya dicatet
FUNC fs_weigh
    mov esi, ecx
    mov edi, edx
    mov eax, ecx
    sub eax, edx
    add [fs_left], eax
    mov dword [fs_nr], 0
    mov dword [fs_dry], 1
    call fs_enter
    mov ebx, [fs_fn]
    test ebx, ebx
    jnz .fn
    mov ecx, esi
    mov edx, edi
    call run_range
    mov ecx, 2
    call fs_get
    jmp .r
.fn:
    dec ebx
    FNP rbx, ebx
    mov r12d, [rbx + FN_STMT]
    mov [rbx + FN_STMT], esi
    mov ecx, 1
    call gm_go
    lea ecx, [esi + 1]
    STMT rdx, esi
    mov edx, [rdx + S_PIECES]
    call do_unit
    xor ecx, ecx
    call gm_go
    mov [rbx + FN_STMT], r12d
.r:
    call fs_leave
    mov dword [fs_dry], 0
    ENDF

; salinan fs_cf..fs_ct digabung-gabungin selama jadi lebih murah. eax = 1 kalo ada yang jadi
FUNC fs_pick, 48
    mov dword [L(0)], 0
    cmp dword [fs_left], 0
    jle .r
    mov dword [fs_slot], 0
    mov dword [fs_tries], FS_TRIES
    mov ecx, [fs_cf]
    mov edx, [fs_ct]
    call fs_weigh
    xor ebx, ebx
.q:
    mov ecx, ebx
    call fs_nth
    cmp eax, -1
    je .done
    mov ecx, eax
    call fs_block
    mov esi, eax
    cmp eax, -1
    je .next
    mov edi, eax
    mov r12d, FS_FAR
.p:
    dec r12d
    js .next
    dec edi
    js .next
    lea rax, [fs_it]
    STMT rcx, [rax + rdi * 4]
    cmp word [rcx + S_KIND], SK_FOR
    jne .p
    mov ecx, edi
    mov edx, esi
    call fs_legal
    test eax, eax
    jz .p
    ; sekarang berapa?
    lea r14, [fs_ll]
    mov eax, [fs_bn]
    mov [fs_nenv], eax
    mov ecx, [r14 + FL_CNT]
    call fs_fixed
    mov r13d, eax
    mov ecx, [r14 + FL_S]
    mov r8d, r13d
    call fs_cost
    mov [L(4)], eax
    test eax, eax
    jz .p
    xor ecx, ecx
    call fs_mark
    mov ecx, [r14 + FL_SIZE + FL_S]
    mov r8d, r13d
    call fs_cost
    test eax, eax
    jz .p
    mov ecx, 1
    call fs_mark
    add [L(4)], eax
    cmp dword [fs_left], 0
    jle .done
    dec dword [fs_tries]
    js .done
    mov eax, dword [g_nparts]
    mov [L(8)], eax
    mov eax, dword [g_nroots]
    mov [L(12)], eax
    mov dword [fs_nsn], 0
    mov ecx, edi
    mov edx, esi
    call fs_fuse
    cmp dword [fs_fail], 0
    jne .undo
    call fs_seal
    mov eax, [fs_nr]
    mov [L(20)], eax
    lea rcx, [fs_rt_b]
    lea rdx, [fs_rt_a]
    mov r8d, FS_RATES * FS_RATE
    call mem_copy
    mov ecx, [fs_nf]
    mov edx, [fs_nu]
    call fs_weigh
    mov ecx, [fs_np]
    mov r8d, r13d
    call fs_cost
    test eax, eax
    jz .worse
    mov [L(16)], eax
    mov ecx, 2
    call fs_mark
    ; loop simd ga boleh jadi satu-satu atau jadi lebih lebar lajurnya gara-gara digabung
    mov ecx, [fs_m + 8]
    or ecx, [fs_m + 24]
    mov edx, [fs_m + 40]
    not edx
    and ecx, edx
    test ecx, ecx
    jnz .worse
    ; yang hasilnya sama terus udah dikeluarin dari loop luarnya, dihitung sekali doang: jangan ditarik masuk lagi
    mov ecx, [fs_m + 44]
    cmp ecx, [fs_m + 12]
    jne .worse
    cmp ecx, [fs_m + 28]
    jne .worse
    mov r8d, r13d
    call fs_mem
    mov edx, eax
    mov eax, [L(16)]
    mov [L(16)], edx
    ; harus kerasa bedanya
    mov ecx, [L(4)]
    mov edx, ecx
    shr edx, 5
    sub ecx, edx
    add ecx, [L(16)]
    cmp eax, ecx
    jge .worse
    mov eax, [fs_nf]
    mov [fs_cf], eax
    mov eax, [fs_nu]
    mov [fs_ct], eax
    xor dword [fs_slot], 1
    mov dword [L(0)], 1
    jmp .q
.worse:
    mov eax, [L(20)]
    mov [fs_nr], eax
    lea rcx, [fs_rt_a]
    lea rdx, [fs_rt_b]
    mov r8d, FS_RATES * FS_RATE
    call mem_copy
.undo:
    mov dword [fs_fail], 0
    call fs_unsee
    mov eax, [L(8)]
    mov dword [g_nparts], eax
    mov eax, [L(12)]
    mov dword [g_nroots], eax
    jmp .p
.next:
    inc ebx
    jmp .q
.done:
    call fj_pick
    or [L(0)], eax
.r:
    mov eax, [L(0)]
    ENDF

; daerah rbx dipilih. eax = 1: yang dipake salinan fs_cf..fs_ct
fs_choose:
    mov eax, [rbx + FR_FN]
    mov [fs_fn], eax
    mov ecx, [rbx + FR_TO]
    test eax, eax
    jz .main
    xor ecx, ecx
.main:
    mov [fs_rt], ecx
    mov eax, [rbx + FR_CF]
    mov [fs_cf], eax
    mov eax, [rbx + FR_CT]
    mov [fs_ct], eax
    push rbx
    call cm_go
    mov ebx, eax
    call fs_pick
    or eax, ebx
    pop rbx
    ret

; satu unit program utama, statement ecx sampai edx -> eax = lanjutnya dari mana
FUNC fs_go, 16
    mov esi, ecx
    mov edi, edx
    mov eax, [fs_n]
    test eax, eax
    jz .plain
    mov ecx, [sweep]
    or ecx, [fs_busy]
    test ecx, ecx
    jnz .plain
    lea rbx, [fs_tab]
.find:
    cmp dword [rbx + FR_FN], 0
    jne .find_n
    mov ecx, [rbx + FR_FROM]
    cmp ecx, esi
    jb .find_n
    cmp ecx, edi
    jb .found
.find_n:
    add rbx, FR_SIZE
    dec eax
    jnz .find
    jmp .plain
.found:
    mov dword [fs_busy], 1
    xor ecx, ecx
    call fs_put
    ; yang sebelum daerahnya: jangkauan variabelnya aja
    mov ecx, [rbx + FR_FROM]
    cmp esi, ecx
    je .ready
    mov dword [fs_dry], 1
    mov edx, ecx
    mov ecx, esi
    call unit_go
    mov dword [fs_dry], 0
.ready:
    mov ecx, 2
    call fs_put
    call fs_choose
    mov r12d, eax
    xor ecx, ecx
    call fs_get
    test r12d, r12d
    jz .none
    mov edx, [rbx + FR_FROM]
    cmp esi, edx
    je .copy
    mov ecx, esi
    call unit_go
.copy:
    mov ecx, [fs_cf]
    call fs_enter
%ifdef PAR
    mov ecx, [fs_cf]
    mov edx, [fs_ct]
    call par_copy
%endif
    mov ecx, [fs_cf]
    mov edx, [fs_ct]
    call run_range
    call fs_leave
    mov eax, [rbx + FR_TO]
    mov dword [fs_busy], 0
    jmp .r
.none:
    mov dword [fs_busy], 0
.plain:
    mov ecx, esi
    mov edx, edi
    call unit_go
    mov eax, edi
.r:
    ENDF

; fungsi ecx mau dibangun: kalo ada gabungannya, itu yang jadi badannya. eax = 1 kalo iya
FUNC fs_func
    mov esi, ecx
    inc esi
    mov eax, [fs_n]
    cmp dword [sweep], 0
    jne .no
    lea rbx, [fs_tab]
.find:
    test eax, eax
    jz .no
    cmp [rbx + FR_FN], esi
    je .found
    add rbx, FR_SIZE
    dec eax
    jmp .find
.found:
    call fs_choose
    test eax, eax
    jz .r
    FNP rcx, [rbx + FR_FN]
    mov eax, [fs_cf]
    mov [rcx - FN_SIZE + FN_STMT], eax
    mov ecx, eax
    call fs_enter
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; ---- nyari daerahnya

; statement paling luar ecx sampai sebelum edx: 0 = ga boleh ikut, 1 = biasa, 2 = ada loop biasa, 3 = loop di dalem loop
FUNC fs_class
    mov esi, ecx
    mov edi, edx
    xor r12d, r12d                  ; banyak loop
    STMT rbx, ecx
    movzx r13d, word [rbx + S_KIND]
.l:
    cmp esi, edi
    jae .done
    STMT rbx, esi
    mov ecx, esi
    call calls_in
    inc esi
.call:
    test eax, eax
    jz .called
    dec eax
    shl rax, 4
    add rax, [g_calls]
    FNP rcx, [rax + 4]
    mov eax, [rax + 8]
    mov ecx, [rcx + FN_FLAG]
    and ecx, FF_REAL | FF_LOOP
    cmp ecx, FF_LOOP
    jne .call
    inc r12d
    jmp .call
.called:
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_LOOPS
    ja .more
    cmp eax, SK_FOR
    jae .loop
    cmp eax, SK_ASSIGN
    ja .l
.var:
    VARP rax, [rbx + S_VAR]
    cmp word [rax + VR_TYPE], TY_STR
    jne .l
    jmp .bad
.loop:
    cmp dword [rbx + S_MODETOK], 0
    jne .bad
    inc r12d
    jmp .l
.more:
    cmp eax, SK_CONTINUE
    jbe .l
    cmp eax, SK_ADECL
    je .var
    cmp eax, SK_ASET
    je .var
    cmp eax, SK_CALL
    je .l
.bad:
    xor eax, eax
    jmp .r
.done:
    mov eax, 1
    test r12d, r12d
    jz .r
    inc eax
    cmp r13d, SK_IF
    je .nest
    cmp r13d, SK_LOOPS
    je .nest
    cmp r13d, SK_FOR
    jne .r
    cmp r12d, 1
    je .r
.nest:
    mov eax, 3
.r:
    ENDF

; daerah ecx sampai sebelum edx disalin, disimpen kalo ada yang bisa digabung. r8d = 1 + fungsinya
FUNC fs_try, 32
    mov esi, ecx
    mov edi, edx
    mov r12d, r8d
    cmp dword [fs_n], FS_MOST
    jae .r
    mov eax, [fs_top]
    mov [L(0)], eax
    mov eax, dword [g_nparts]
    mov [L(4)], eax
    mov eax, dword [g_nroots]
    mov [L(8)], eax
    mov eax, dword [g_nvars]
    mov [L(12)], eax
    xor eax, eax
    mov [fs_fail], eax
    mov [fs_vlo], eax
    mov [fs_vhi], eax
    mov [fs_cnd], eax
    mov [fs_deep], eax
    mov [fs_bn], eax
    mov [fs_keep], r12d
    mov eax, edi
    test r12d, r12d
    jz .rest
    xor eax, eax
.rest:
    mov [fs_rt], eax
    test r12d, r12d
    jz .main
    ; fungsi: sekalian def-nya
    mov ecx, esi
    call fs_same
    mov ebx, eax
    lea ecx, [esi + 1]
    mov edx, edi
    call fs_range
    STMT rdx, ebx
    mov eax, [fs_top]
    mov [rdx + S_PIECES], eax
    jmp .copied
.main:
    mov ecx, esi
    mov edx, edi
    call fs_range
.copied:
    cmp dword [fs_fail], 0
    jne .undo
    mov eax, [L(0)]
    mov [fs_cf], eax
    mov eax, [fs_top]
    mov [fs_ct], eax
    sub eax, [fs_cf]
    cmp eax, FS_SIZE - 8
    ja .undo
    mov eax, [fs_lim]
    mov [L(16)], eax
    call fs_seal
    mov eax, [L(16)]
    mov [fs_lim], eax
    cmp dword [fs_fail], 0
    jne .undo
    call cm_find
    mov ebx, eax
    or [cm_want], eax
    call fs_any
    or eax, ebx
    test eax, eax
    jz .undo
    mov eax, [fs_n]
    inc dword [fs_n]
    imul eax, eax, FR_SIZE
    lea rbx, [fs_tab]
    add rbx, rax
    mov [rbx + FR_FROM], esi
    mov [rbx + FR_TO], edi
    mov eax, [fs_cf]
    mov [rbx + FR_CF], eax
    mov eax, [fs_ct]
    mov [rbx + FR_CT], eax
    mov [rbx + FR_FN], r12d
    ; ada loop di dalem loop: mungkin butuh titipan
    mov esi, [fs_cf]
    xor edi, edi
.nest:
    cmp esi, [fs_ct]
    jae .r
    STMT rdx, esi
    cmp word [rdx + S_KIND], SK_FOR
    jne .nest_n
    cmp esi, edi
    jb .nested
    mov edi, [rdx + S_PIECES]
.nest_n:
    inc esi
    jmp .nest
.nested:
    mov dword [fj_want], 1
    jmp .r
.undo:
    mov eax, [L(0)]
    mov [fs_top], eax
    mov eax, [L(4)]
    mov dword [g_nparts], eax
    mov eax, [L(8)]
    mov dword [g_nroots], eax
    mov eax, [L(12)]
    mov dword [g_nvars], eax
.r:
    ENDF

; dipanggil sebelum tabel per variabel dibikin
FUNC fs_scan, 16
    mov dword [fs_left], FS_LEFT
    mov eax, dword [g_nstmt]
    mov [fs_main], eax
    cmp eax, 30000
    ja .r
    ; paling dikit dua loop, terus ada array angkanya
    xor ecx, ecx
    xor edx, edx
.pre:
    cmp ecx, [fs_main]
    jae .r
    STMT r8, ecx
    inc ecx
    cmp word [r8 + S_KIND], SK_FOR
    jne .pre
    inc edx
    cmp edx, 2
    jb .pre
    xor ecx, ecx
.arr:
    cmp ecx, dword [g_nvars]
    jae .r
    VARP r8, ecx
    inc ecx
    cmp dword [r8 + VR_ALEN], 0
    je .arr
    cmp word [r8 + VR_TYPE], TY_STR
    je .arr
    call .room
    mov dword [fs_hope], 1
    mov eax, dword [g_nvars]
    mov [fs_v0], eax
    ; program utama
    xor esi, esi
.l:
    cmp esi, [fs_main]
    jae .fns
    mov ecx, esi
    call fs_end
    mov edi, eax
    STMT rdx, esi
    cmp word [rdx + S_KIND], SK_DEF
    je .skip
    mov ecx, esi
    mov edx, eax
    call fs_class
    cmp eax, 2
    jb .skip
    je .run
    mov ecx, esi
    mov edx, edi
    xor r8d, r8d
    call fs_try
.skip:
    mov esi, edi
    jmp .l
    ; statement biasa sama loop biasa yang sejajar: sekalian semuanya
.run:
    mov ebx, edi                    ; ujung loop terakhir
.more:
    cmp edi, [fs_main]
    jae .ran
    mov ecx, edi
    call fs_end
    mov r12d, eax
    mov ecx, edi
    mov edx, eax
    call fs_class
    mov edi, r12d
    cmp eax, 1
    je .more
    cmp eax, 2
    jne .ran
    mov eax, edi
    sub eax, esi
    cmp eax, FS_SIZE / 2
    ja .ran
    mov ebx, edi
    jmp .more
.ran:
    mov ecx, esi
    mov edx, ebx
    xor r8d, r8d
    call fs_try
    mov esi, ebx
    jmp .l
.fns:
    ; fungsi yang dipanggil beneran
    xor esi, esi
.fn:
    cmp esi, dword [g_nfn]
    jae .done
    FNP rbx, esi
    inc esi
    mov eax, [rbx + FN_FLAG]
    and eax, FF_REAL | FF_USED | FF_LOOP
    cmp eax, FF_REAL | FF_USED | FF_LOOP
    jne .fn
    mov ecx, [rbx + FN_STMT]
    STMT rdx, ecx
    mov edx, [rdx + S_PIECES]
    mov r8d, esi
    call fs_try
    jmp .fn
.done:
    mov dword [fs_hope], 0
    cmp dword [fs_n], 0
    je .r
    call cm_room
    cmp dword [fj_want], 0
    je .stop
    mov esi, dword [g_nvars]
    lea edi, [esi + FJ_VARS]
    cmp edi, [fs_vlim]
    ja .stop
    mov dword [g_nvars], edi
    mov [fj_pool], esi
.pool:
    dec edi
    cmp edi, esi
    jl .stop
    VARP rdx, edi
    ZERO8 rdx
    ZERO8 rdx + 8
    ZERO8 rdx + 16
    ZERO8 rdx + 24
    mov eax, edi
    sub eax, esi
    mov ecx, TY_INT
    cmp eax, FJ_INTS
    jb .pool_t
    mov ecx, TY_FLOAT
.pool_t:
    mov [rdx + VR_TYPE], cx
    jmp .pool
.stop:
    ; program aslinya berenti di sini, belakangnya salinan semua
    STMT rdx, [fs_main]
    mov word [rdx + S_KIND], SK_DEF
    mov eax, [fs_all_n]
    mov [rdx + S_PIECES], eax
    mov eax, dword [g_nvars]
    mov [fs_v1], eax
.r:
    ENDF
.room:
    mov ebx, dword [g_nstmt]
    lea eax, [ebx + ebx + 2000]
    lea ecx, [ebx + 1]
    mov [fs_top], ecx
    add eax, ecx
    mov [fs_lim], eax
    inc eax
    lea rdx, [fs_sb]
    mov [rdx], eax
    add eax, FS_SIZE + 2
    mov [rdx + 4], eax
    add eax, FS_SIZE + 2
    mov [fs_all_n], eax
    lea esi, [eax + 4]
    mov edx, ebx
    shl edx, 5
    mov r8d, esi
    shl r8d, 5
    lea rcx, [g_stmts]
    call rc_grow
    lea ecx, [esi * 4]
    call mem_alloc
    mov [fs_map], rax
    cmp qword [g_scall], 0
    je .no_sc
    lea edx, [ebx * 4]
    lea r8d, [esi * 4]
    lea rcx, [g_scall]
    call rc_grow
.no_sc:
    mov eax, dword [g_nparts]
    mov edx, eax
    shl edx, 4
    lea eax, [eax * 4 + 16384]
    mov [fs_plim], eax
    lea r8d, [eax + 16]
    shl r8d, 4
    lea rcx, [g_parts]
    call rc_grow
    mov eax, dword [g_nroots]
    lea edx, [eax * 4]
    lea eax, [eax * 4 + 8192]
    mov [fs_rlim], eax
    lea r8d, [eax * 4 + 16]
    lea rcx, [g_roots]
    call rc_grow
    mov eax, dword [g_nvars]
    mov edx, eax
    shl edx, 5
    lea eax, [eax * 2 + 2048]
    mov [fs_vlim], eax
    lea r8d, [eax + 16]
    shl r8d, 5
    lea rcx, [g_vars]
    call rc_grow
    mov ecx, [fs_vlim]
    lea ecx, [ecx * 4 + 64]
    call mem_alloc
    mov [fs_tag], rax
    ret

; tabel per variabel udah ada: tempat buat nyimpen jangkauannya
FUNC fs_ready
    cmp dword [fs_n], 0
    je .r
    mov esi, dword [g_nvars]
    lea esi, [esi * 4 + 16]
    mov ecx, esi
    shl ecx, 2
    call mem_alloc
    lea rdx, [fs_sav]
    mov ecx, 4
.l:
    mov [rdx], rax
    add rax, rsi
    add rdx, 8
    dec ecx
    jnz .l
.r:
    ENDF

; ---- beberapa putaran loop luar sekali lewat
;   for k in range(m):                              for kk in range(m / 4):
;     for i in range(n): x[i] = f(x[i], y[i])   ->    for i in range(n): x[i] = f(f(f(f(..))))
;     s = s + x[k % n + 1]                            sisanya (m % 4) kayak biasa
; elemen yang satu ga pernah liat elemen lain, jadi empat putaran k boleh dikerjain elemen demi elemen: arraynya
; diambil dari cache sekali doang, yang di tengah-tengah ga pernah keluar dari register.
; statement lain di badan k jalannya tetep urut, semuanya sebelum loop dalemnya. kalo dia butuh x[e] yang harusnya
; udah kena j putaran, elemen itu doang dihitung duluan j kali ke variabel titipan (loop dalemnya ga bisa error, jadi
; ga ada yang keliatan). variabel yang dibaca loop dalem tapi diisi di badan k disimpen per putaran.

BSS
fj_pool  resd 1                 ; variabel titipan pertama, 0 = ga ada
fj_want  resd 1
fj_k     resd 1                 ; loop luarnya, ujungnya
fj_ke    resd 1
fj_e     resd 1                 ; loop dalemnya
fj_ee    resd 1
fj_nk    resd 1                 ; banyak putarannya, -1 = isi variabel
fj_n     resd 1                 ; punya loop dalemnya
fj_u     resd 1
fj_nw    resd 1
fj_w     resd FJ_W
fj_ns    resd 1
fj_s     resd FJ_S
fj_c     resd 1                 ; lagi nyalin putaran ke berapa, 0 = variabelnya yang asli
fj_m     resd 1                 ; elemen yang dibaca harusnya udah kena segini putaran
fj_rp    resd 1                 ; 1 = lagi ngitung duluan
fj_nr    resd 1
fj_work  resd 1                 ; statement yang ditambahin
fj_pos   resd FJ_BODY + 2
fs_nsn   resd 1                 ; variabel yang baru ditandain dibaca
fs_sn    resd 64
CODE

; variabel ecx sekarang dibaca
fs_seen:
    mov r8, [vr_read]
    test r8, r8
    jz .r
    cmp dword [r8 + rcx * 4], 0
    jne .r
    mov dword [r8 + rcx * 4], 1
    mov r9d, [fs_nsn]
    cmp r9d, 64
    jae .r
    inc dword [fs_nsn]
    lea r8, [fs_sn]
    mov [r8 + r9 * 4], ecx
.r:
    ret

; ga jadi
fs_unsee:
    mov r8, [vr_read]
    lea rdx, [fs_sn]
.l:
    mov ecx, [fs_nsn]
    test ecx, ecx
    jz .r
    dec ecx
    mov [fs_nsn], ecx
    mov ecx, [rdx + rcx * 4]
    mov dword [r8 + rcx * 4], 0
    jmp .l
.r:
    ret

; titipan nomor ecx yang jenisnya sama kayak variabel edx -> eax
fj_var:
    mov eax, [fj_pool]
    add eax, ecx
    VARP rcx, edx
    cmp word [rcx + VR_TYPE], TY_FLOAT
    jne .r
    add eax, FJ_INTS - FJ_TW
.r:
    ret

; array ecx diisi loop dalemnya? eax = yang ke berapa, -1 kalo engga
fj_wr:
    mov eax, [fj_nw]
    lea rdx, [fj_w]
.l:
    dec eax
    js .r
    cmp [rdx + rax * 4], ecx
    jne .l
.r:
    ret

; variabel ecx pas nyalin -> eax
fj_name:
    push rcx
    push rcx
    cmp dword [fj_rp], 0
    je .snap
    cmp ecx, [fs_ll + FL_IV]
    jne .snap
    mov eax, [fj_pool]              ; FJ_TE
    jmp .r
.snap:
    mov eax, [fj_c]
    test eax, eax
    jz .same
    mov edx, [fj_ns]
    lea r8, [fj_s]
.l:
    dec edx
    js .same
    cmp [r8 + rdx * 4], ecx
    jne .l
    imul edx, edx, FJ_MOST - 1
    lea ecx, [rdx + rax + FJ_TS - 1]
    mov edx, [rsp]
    call fj_var
    jmp .r
.same:
    pop rax
    pop rcx
    ret
.r:
    mov ecx, eax
    call fs_seen
    mov eax, ecx
    pop rcx
    pop rcx
    ret

; node angka ecx -> eax
fj_int:
    push rcx
    push rcx
    call fs_part
    pop rcx
    pop rcx
    mov dword [rdx], VK_INT | TY_INT << 16
    jmp fj_two.data
; node ecx (operator r8d) edx -> eax
fj_two:
    push rcx
    push rdx
    push r8
    push r8
    call fs_part
    pop r8
    pop r8
    pop r9
    pop rcx
    shl r8d, 8
    or r8d, VK_EXPR | TY_INT << 16
    mov [rdx], r8d
    mov [rdx + V_DATA + 4], r9d
    jmp fj_two.put
.data:
    mov dword [rdx + V_DATA + 4], 0
.put:
    mov [rdx + V_DATA], ecx
    mov ecx, [fs_tok]
    mov [rdx + V_TOK], ecx
    ret

; variabel ecx = node edx
fj_set:
    push rbx
    push rsi
    push rdi
    mov ebx, ecx
    mov ecx, edx
    call fs_root
    mov esi, eax
    call fs_new
    mov word [rdx + S_KIND], SK_ASSIGN
    mov ecx, [fs_tok]
    mov [rdx + S_TOK], ecx
    mov [rdx + S_VAR], ebx
    mov [rdx + S_PARTS], esi
    mov dword [rdx + S_NPARTS], 1
    pop rdi
    pop rsi
    pop rbx
    ret

; titipan ecx = titipan / variabel edx (operator r8d) angka r9d
fj_calc:
    push rbx
    push rsi
    push rdi
    mov ebx, ecx
    mov esi, r8d
    mov edi, r9d
    mov ecx, edx
    call fs_vnode
    push rax
    push rax
    mov ecx, edi
    call fj_int
    pop rcx
    pop rcx
    mov edx, eax
    mov r8d, esi
    call fj_two
    mov ecx, ebx
    mov edx, eax
    call fj_set
    pop rdi
    pop rsi
    pop rbx
    ret

; node index ecx ada elemen array atau yang bisa error di dalemnya? eax = 1 kalo iya
fj_deep:
    push rbx
    push rbx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_INT
    je .no
    cmp eax, VK_VAR
    je .no
    cmp eax, VK_EXPR
    jne .yes
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_MOD
    ja .yes
    cmp eax, OP_DIV
    jb .both
    mov ecx, [rbx + V_DATA + 4]
    call fs_rng
    test eax, eax
    jz .yes
    cmp edx, 0
    jg .both
    cmp r8d, 0
    jge .yes
.both:
    mov ecx, [rbx + V_DATA]
    call fj_deep
    test eax, eax
    jnz .r
    mov ecx, [rbx + V_DATA + 4]
    call fj_deep
    jmp .r
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    pop rbx
    pop rbx
    ret

; for statement ecx bisa dikerjain beberapa putaran sekali lewat? eax = 1 kalo iya
FUNC fj_ok
    mov esi, ecx
    STMT rbx, ecx
    cmp dword [rbx + S_MODETOK], 0
    jne .no
    cmp dword [rbx + S_KIND], SK_FOR
    je .kind
    cmp dword [rbx + S_KIND], SK_FROM
    jne .no
.kind:
    xor eax, eax
    mov [fs_nenv], eax
    mov eax, [rbx + S_PARTS]
    mov rdx, [g_roots]
    mov edi, [rdx + rax * 4]
    mov ecx, edi
    call fs_fixed
    test eax, eax
    jnz .count
    PART rcx, edi
    cmp byte [rcx + V_KIND], VK_VAR
    jne .no
    cmp byte [rcx + V_TYPE], TY_INT
    jne .no
    mov eax, -1
    jmp .counted
.count:
    cmp eax, 4
    jl .no
.counted:
    mov [fj_nk], eax
    mov [fj_k], esi
    mov edi, [rbx + S_PIECES]
    mov [fj_ke], edi
    mov eax, edi
    sub eax, esi
    cmp eax, FJ_BODY
    ja .no
    ; badannya: satu loop di tingkat paling luar, sisanya statement biasa
    mov r13d, [rbx + S_VAR]
    xor r12d, r12d                  ; ujung blok
    mov dword [fj_e], 0
    inc esi
.scan:
    cmp esi, edi
    jae .scanned
    mov ecx, esi
    call calls_in
    test eax, eax
    jnz .no
    STMT rbx, esi
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_FOR
    je .inner
    inc esi
    cmp eax, SK_OUT
    je .scan
    cmp eax, SK_IF
    je .if
    cmp eax, SK_ELSE
    je .block
    cmp eax, SK_ASET
    je .var
    cmp eax, SK_ASSIGN
    ja .no
    cmp [rbx + S_VAR], r13d
    je .no
.var:
    VARP rax, [rbx + S_VAR]
    cmp word [rax + VR_TYPE], TY_STR
    jne .scan
    jmp .no
.if:
    cmp word [rbx + S_MODE], 0
    jne .no
.block:
    mov eax, [rbx + S_PIECES]
    cmp eax, r12d
    jbe .scan
    mov r12d, eax
    jmp .scan
.inner:
    cmp dword [fj_e], 0
    jne .no
    cmp esi, r12d
    jb .no
    mov [fj_e], esi
    mov esi, [rbx + S_PIECES]
    mov [fj_ee], esi
    jmp .scan
.scanned:
    cmp dword [fj_e], 0
    je .no
    mov ecx, [fj_k]
    call fs_block
    cmp eax, -1
    je .no
    mov ecx, [fj_k]
    call fs_iter
    mov eax, [fs_nenv]
    mov [fs_bn], eax
    mov ecx, [fj_e]
    lea rdx, [fs_ll]
    call fs_cand
    test eax, eax
    jz .no
    cmp dword [fs_ll + FL_FROM], 0
    jne .no
    mov ecx, [fs_ll + FL_CNT]
    call fs_fixed
    test eax, eax
    jnz .inner_n
    cmp dword [fs_hope], 0
    je .no
.inner_n:
    mov [fj_n], eax
    ; elemennya: yang diisi cuma dipake di putaran yang sama, ga ada yang bisa error
    call fs_reset
    xor eax, eax
    mov [fs_nt], eax
    mov [fj_nw], eax
    lea rcx, [fs_ll]
    mov edx, 3
    call fs_body
    cmp dword [fs_eff], 0
    jne .no
    cmp dword [fs_nt], FS_ACC / 2
    ja .no
    xor r12d, r12d                  ; dua kali: nyari yang diisi, terus diperiksa semua
.pass:
    lea rsi, [fs_ta]
    mov edi, [fs_nt]
.acc:
    test edi, edi
    jz .passed
    dec edi
    mov ecx, [rsi]
    call fj_wr
    mov ecx, [rsi + 8]
    test ecx, FA_SAFE
    jnz .safe
    cmp dword [fs_hope], 0
    je .no
.safe:
    test r12d, r12d
    jnz .check
    test ecx, FA_SET
    jz .acc_n
    cmp eax, 0
    jge .acc_n
    mov eax, [fj_nw]
    cmp eax, FJ_W
    jae .no
    inc dword [fj_nw]
    lea rdx, [fj_w]
    mov ecx, [rsi]
    mov [rdx + rax * 4], ecx
    VARP rcx, ecx
    cmp word [rcx + VR_TYPE], TY_INT
    je .acc_n
    cmp word [rcx + VR_TYPE], TY_FLOAT
    je .acc_n
    jmp .no
.check:
    cmp eax, 0
    jl .acc_n
    test ecx, FA_AFF
    jz .no
    cmp dword [rsi + 4], 0
    jne .no
.acc_n:
    add rsi, 12
    jmp .acc
.passed:
    inc r12d
    cmp r12d, 2
    jb .pass
    cmp dword [fj_nw], 0
    je .no
    ; variabel biasa yang diisi di situ selalu diisi dulu
    call fs_reset
    lea rcx, [fs_ll]
    mov edx, 1
    call fs_body
    mov dword [fs_wm], 1
    mov ecx, [fs_ll + FL_IV]
    mov edx, 2
    call fs_acc
    mov esi, [fs_ll + FL_B]
.priv:
    cmp esi, [fs_ll + FL_E]
    jae .outer
    STMT rbx, esi
    inc esi
    cmp word [rbx + S_KIND], SK_ASSIGN
    ja .priv
    mov ecx, [rbx + S_VAR]
    lea rdx, [fs_ll]
    call fs_priv
    test eax, eax
    jnz .priv
    jmp .no
.outer:
    ; statement yang lain
    xor eax, eax
    mov [fj_ns], eax
    mov [fs_hit], eax
    mov [fs_eff], eax
    mov dword [fs_wm], 5
    mov ecx, r13d
    mov edx, 2
    call fs_acc
    mov esi, [fj_k]
    inc esi
.rest:
    cmp esi, [fj_e]
    jne .rest_go
    mov esi, [fj_ee]
.rest_go:
    cmp esi, [fj_ke]
    jae .rested
    STMT rax, esi
    mov ecx, 5
    cmp word [rax + S_KIND], SK_OUT
    jne .rest_wm
    mov ecx, 2
.rest_wm:
    mov [fs_wm], ecx
    mov ecx, esi
    inc esi
    mov edx, esi
    call fs_walk
    jmp .rest
.rested:
    test dword [fs_eff], FE_BAR
    jnz .no
    cmp dword [fs_hit], 0
    jne .no
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; elemen array ecx index edx (node lama) harusnya udah kena fj_m putaran: dihitung dulu. eax = node hasilnya
FUNC fj_elem, 32
    mov [L(0)], ecx
    mov [L(4)], edx
    mov eax, [fs_tok]
    mov [L(8)], eax
    mov eax, [fj_nr]
    cmp eax, FJ_R
    jae .full
    mov [L(12)], eax
    inc dword [fj_nr]
    mov r13d, [fj_m]
    mov dword [fj_m], 0
    mov ecx, edx
    call fs_node
    mov edx, eax
    mov ecx, [fj_pool]
    call fj_set
    xor esi, esi
.load:
    cmp esi, [fj_nw]
    jae .loaded
    mov ecx, [fj_pool]
    call fs_vnode
    mov edi, eax
    call fs_part
    mov ebx, eax
    lea rax, [fj_w]
    mov ecx, [rax + rsi * 4]
    mov [rdx + V_DATA], ecx
    mov [rdx + V_DATA + 4], edi
    mov eax, [fs_tok]
    mov [rdx + V_TOK], eax
    VARP rax, ecx
    movzx eax, word [rax + VR_TYPE]
    shl eax, 16
    or eax, VK_ELEM
    mov [rdx], eax
    mov edx, ecx
    lea ecx, [rsi + FJ_TW]
    call fj_var
    mov ecx, eax
    mov edx, ebx
    call fj_set
    inc esi
    jmp .load
.loaded:
    mov dword [fj_rp], 1
    xor esi, esi
.copy:
    cmp esi, r13d
    jae .copied
    inc esi
    mov [fj_c], esi
    mov ecx, [fs_ll + FL_B]
    mov edx, [fs_ll + FL_E]
    call fj_cp
    jmp .copy
.copied:
    xor eax, eax
    mov [fj_c], eax
    mov [fj_rp], eax
    mov [fj_m], r13d
    mov eax, [L(8)]
    mov [fs_tok], eax
    ; hasilnya disimpen: titipannya bisa kepake lagi di statement yang sama
    mov ecx, [L(0)]
    call fj_wr
    lea ecx, [rax + FJ_TW]
    mov edx, [L(0)]
    call fj_var
    mov ecx, eax
    call fs_vnode
    mov edi, eax
    mov ecx, [L(12)]
    add ecx, FJ_TR
    mov edx, [L(0)]
    call fj_var
    mov ebx, eax
    mov ecx, eax
    mov edx, edi
    call fj_set
    mov ecx, ebx
    call fs_vnode
    jmp .r
.full:
    mov dword [fs_fail], 1
    xor eax, eax
.r:
    ENDF

; statement ecx sampai edx di badan loop luarnya disalin sesuai fj_c, fj_m, fj_rp
FUNC fj_cp, 32
    mov esi, ecx
    mov edi, edx
    mov [L(16)], ecx
.l:
    cmp esi, edi
    jae .fix
    cmp dword [fs_fail], 0
    jne .r
    cmp dword [fj_rp], 0
    jne .kept
    mov dword [fj_nr], 0
.kept:
    mov eax, [fj_rp]
    add [fj_work], eax
    mov eax, esi
    sub eax, [fj_k]
    mov ecx, [fs_top]
    lea rdx, [fj_pos]
    mov [rdx + rax * 4], ecx
    STMT rbx, esi
    movzx r12d, word [rbx + S_KIND]
    cmp r12d, SK_OUT
    je .plain
    cmp r12d, SK_ELSE
    je .plain
    cmp dword [rbx + S_NPARTS], 2
    ja .bad
    mov eax, [rbx + S_TOK]
    mov [fs_tok], eax
    xor r13d, r13d
.node:
    cmp r13d, [rbx + S_NPARTS]
    jae .nodes
    mov eax, [rbx + S_PARTS]
    add eax, r13d
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    call fs_node
    lea rdx, [L(0)]
    mov [rdx + r13 * 4], eax
    inc r13d
    jmp .node
.nodes:
    mov eax, dword [g_nroots]
    mov [L(8)], eax
    xor r13d, r13d
.root:
    cmp r13d, [rbx + S_NPARTS]
    jae .rooted
    lea rdx, [L(0)]
    mov ecx, [rdx + r13 * 4]
    call fs_root
    inc r13d
    jmp .root
.rooted:
    mov ecx, esi
    call fs_same
    mov r14, rdx
    mov eax, [L(8)]
    mov [r14 + S_PARTS], eax
    inc esi
    cmp r12d, SK_ASET
    je .elem
    cmp r12d, SK_ASSIGN
    ja .l
    mov ecx, [rbx + S_VAR]
    call fj_name
    mov [r14 + S_VAR], eax
    jmp .l
.elem:
    ; lagi ngitung satu elemen: isinya ke variabel titipan
    cmp dword [fj_rp], 0
    je .l
    mov ecx, [rbx + S_VAR]
    call fj_wr
    lea ecx, [rax + FJ_TW]
    mov edx, [rbx + S_VAR]
    call fj_var
    mov [r14 + S_VAR], eax
    mov dword [r14 + S_KIND], SK_ASSIGN
    inc dword [r14 + S_PARTS]
    mov dword [r14 + S_NPARTS], 1
    jmp .l
.plain:
    mov ecx, esi
    call fs_same
    inc esi
    jmp .l
.bad:
    mov dword [fs_fail], 1
    jmp .r
.fix:
    mov esi, [L(16)]
.fix_l:
    cmp esi, edi
    jae .r
    STMT rbx, esi
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_IF
    je .fix_b
    cmp eax, SK_ELSE
    je .fix_b
    cmp eax, SK_FOR
    jne .fix_n
.fix_b:
    mov ecx, [fs_top]
    mov eax, [rbx + S_PIECES]
    cmp eax, edi
    jae .fix_set
    sub eax, [fj_k]
    lea rdx, [fj_pos]
    mov ecx, [rdx + rax * 4]
.fix_set:
    mov rdx, [fs_map]
    mov eax, [rdx + rsi * 4]
    STMT rdx, eax
    mov [rdx + S_PIECES], ecx
.fix_n:
    inc esi
    jmp .fix_l
.r:
    ENDF

; loop luar fj_k jadi ecx putaran per lintasan. hasilnya di fs_nf..fs_nu, loop dalemnya fs_np
FUNC fj_make, 32
    mov [fj_u], ecx
    mov eax, [fs_slot]
    xor eax, 1
    lea rdx, [fs_sb]
    mov eax, [rdx + rax * 4]
    mov [fs_top], eax
    mov [fs_nf], eax
    add eax, FS_SIZE
    mov [fs_lim], eax
    xor eax, eax
    mov [fs_fail], eax
    mov [fj_c], eax
    mov [fj_m], eax
    mov [fj_rp], eax
    mov [fs_vlo], eax
    mov [fs_vhi], eax
    mov ecx, [fs_cf]
    mov edx, [fj_k]
    call fs_cp
    mov dword [fj_work], 0
    STMT rbx, [fj_k]
    mov eax, [rbx + S_TOK]
    mov [fs_tok], eax
    ; berapa lintasan, sisanya berapa
    mov eax, [fj_nk]
    cmp eax, -1
    je .var
    xor edx, edx
    mov ecx, [fj_u]
    div ecx
    mov [L(0)], edx                 ; sisanya
    mov esi, eax
    imul eax, ecx
    mov [L(4)], eax                 ; yang udah kena
    mov ecx, esi
    call fj_int
    jmp .counted
.var:
    mov eax, [rbx + S_PARTS]
    mov rdx, [g_roots]
    PART rcx, [rdx + rax * 4]
    mov esi, [rcx + V_DATA]
    mov edi, [fj_pool]
    lea ecx, [rdi + FJ_Q]
    mov edx, esi
    mov r8d, OP_DIV
    mov r9d, [fj_u]
    call fj_calc
    lea ecx, [rdi + FJ_B]
    lea edx, [rdi + FJ_Q]
    mov r8d, OP_MUL
    mov r9d, [fj_u]
    call fj_calc
    mov ecx, esi
    call fs_vnode
    mov esi, eax
    lea ecx, [rdi + FJ_B]
    call fs_vnode
    mov ecx, esi
    mov edx, eax
    mov r8d, OP_SUB
    call fj_two
    lea ecx, [rdi + FJ_REM]
    mov edx, eax
    call fj_set
    lea ecx, [rdi + FJ_Q]
    call fs_vnode
.counted:
    call .head
    mov r12d, 1
.pass:
    ; k = kk * u - (u - j)
    mov edi, [fj_pool]
    lea ecx, [rdi + FJ_KK]
    call fs_vnode
    mov esi, eax
    mov ecx, [fj_u]
    call fj_int
    mov ecx, esi
    mov edx, eax
    mov r8d, OP_MUL
    call fj_two
    mov ecx, [fj_u]
    sub ecx, r12d
    jz .k_set
    mov esi, eax
    call fj_int
    mov ecx, esi
    mov edx, eax
    mov r8d, OP_SUB
    call fj_two
.k_set:
    mov ecx, [rbx + S_VAR]
    mov edx, eax
    call fj_set
    lea eax, [r12d - 1]
    mov [fj_m], eax
    mov ecx, [fj_k]
    inc ecx
    mov edx, [fj_e]
    call fj_cp
    cmp r12d, [fj_u]
    jae .passed
    ; yang dibaca loop dalemnya di putaran ini
    xor esi, esi
.snap:
    cmp esi, [fj_ns]
    jae .snapped
    lea rax, [fj_s]
    mov r13d, [rax + rsi * 4]
    mov ecx, r13d
    call fs_vnode
    mov edi, eax
    imul ecx, esi, FJ_MOST - 1
    lea ecx, [ecx + r12d + FJ_TS - 1]
    mov edx, r13d
    call fj_var
    mov ecx, eax
    mov edx, edi
    call fj_set
    inc esi
    jmp .snap
.snapped:
    mov [fj_m], r12d
    mov ecx, [fj_ee]
    mov edx, [fj_ke]
    call fj_cp
    inc r12d
    jmp .pass
.passed:
    mov dword [fj_m], 0
    ; loop dalemnya, badannya u kali
    mov ecx, [fj_e]
    call fs_same
    mov [fs_np], eax
    xor r12d, r12d
.body:
    inc r12d
    mov eax, r12d
    cmp eax, [fj_u]
    jb .body_c
    xor eax, eax
.body_c:
    mov [fj_c], eax
    mov ecx, [fs_ll + FL_B]
    mov edx, [fs_ll + FL_E]
    call fj_cp
    cmp r12d, [fj_u]
    jb .body
    mov dword [fj_c], 0
    mov ecx, [fs_np]
    call .close
    mov ecx, [fj_ee]
    mov edx, [fj_ke]
    call fj_cp
    mov ecx, [L(8)]
    call .close
    ; sisanya
    mov edi, [fj_pool]
    lea ecx, [rdi + FJ_REM]
    cmp dword [fj_nk], -1
    je .rem_var
    mov ecx, [L(0)]
    test ecx, ecx
    jz .after
    call fj_int
    call .head
    mov ecx, [L(4)]
    call fj_int
    jmp .rem
.rem_var:
    call fs_vnode
    call .head
    lea ecx, [rdi + FJ_B]
    call fs_vnode
.rem:
    mov esi, eax
    lea ecx, [rdi + FJ_KK]
    call fs_vnode
    mov ecx, esi
    mov edx, eax
    mov r8d, OP_ADD
    call fj_two
    mov ecx, [rbx + S_VAR]
    mov edx, eax
    call fj_set
    mov ecx, [fj_k]
    inc ecx
    mov edx, [fj_ke]
    call fj_cp
    mov ecx, [L(8)]
    call .close
.after:
    mov eax, [fs_top]
    mov [L(12)], eax
    mov ecx, [fj_ke]
    mov edx, [fs_ct]
    call fs_cp
    mov eax, [fs_top]
    mov [fs_nu], eax
    cmp dword [fs_fail], 0
    jne .r
    ; blok di luarnya
    mov esi, [fs_cf]
.fix:
    cmp esi, [fj_k]
    jne .fix_go
    mov esi, [fj_ke]
.fix_go:
    cmp esi, [fs_ct]
    jae .r
    STMT rdi, esi
    movzx eax, word [rdi + S_KIND]
    cmp eax, SK_IF
    je .block
    cmp eax, SK_ELSE
    je .block
    cmp eax, SK_FOR
    je .block
    cmp eax, SK_LOOPS
    je .block
    cmp eax, SK_DEF
    jne .fix_n
.block:
    mov eax, [rdi + S_PIECES]
    cmp eax, [fj_ke]
    jae .far
    sub eax, [fs_cf]
    add eax, [fs_nf]
    jmp .set
.far:
    sub eax, [fj_ke]
    add eax, [L(12)]
.set:
    mov rdx, [fs_map]
    mov ecx, [rdx + rsi * 4]
    STMT rdx, ecx
    mov [rdx + S_PIECES], eax
.fix_n:
    inc esi
    jmp .fix
.r:
    ENDF
; for kk in range(node eax)
.head:
    mov ecx, eax
    call fs_root
    push rax
    push rax
    call fs_new
    pop rcx
    pop rcx
    mov [L(8) + 8], eax
    mov dword [rdx + S_KIND], SK_FOR
    mov [rdx + S_PARTS], ecx
    mov dword [rdx + S_NPARTS], 1
    mov eax, [fs_tok]
    mov [rdx + S_TOK], eax
    mov eax, [fj_pool]
    inc eax                         ; FJ_KK
    mov [rdx + S_VAR], eax
    ret
.close:
    STMT rdx, ecx
    mov eax, [fs_top]
    mov [rdx + S_PIECES], eax
    ret

; salinan yang sekarang: loop luar yang bisa dikerjain beberapa putaran sekali lewat, kalo emang lebih murah.
; eax = 1 kalo ada yang jadi
FUNC fj_pick, 48
    mov dword [L(0)], 0
    mov dword [fs_tries], FS_TRIES
    cmp dword [fj_pool], 0
    je .done
    xor ebx, ebx
.q:
    mov ecx, ebx
    call fs_nth
    cmp eax, -1
    je .done
    inc ebx
    mov ecx, eax
    call fj_ok
    test eax, eax
    jz .q
    mov ecx, [fj_e]
    mov r8d, [fj_n]
    call fs_cost
    test eax, eax
    jz .q
    mov r12d, eax
    shr eax, 5
    sub r12d, eax
    ; arraynya dilewatin sekali, bukan dua kali
    xor ecx, ecx
    call fs_mark
    mov ecx, 1
    call fs_mark
    mov ecx, 2
    call fs_mark
    mov r8d, [fj_n]
    call fs_mem
    mov r13d, eax
    add r12d, eax                   ; yang harus dikalahin
    mov dword [L(4)], 0             ; yang paling murah
    mov eax, [fs_nr]
    mov [L(20)], eax
    lea rcx, [fs_rt_b]
    lea rdx, [fs_rt_a]
    mov r8d, FS_RATES * FS_RATE
    call mem_copy
    mov esi, 2
.u:
    mov eax, [fj_nk]
    cmp eax, -1
    je .u_go
    shr eax, 1
    cmp eax, esi
    jb .u_done
.u_go:
    cmp dword [fs_left], 0
    jle .u_done
    dec dword [fs_tries]
    js .u_done
    call .build
    test eax, eax
    jz .u_n
    mov ecx, [fs_np]
    mov r8d, [fj_n]
    call fs_cost
    test eax, eax
    jz .u_n
    mov ecx, [fs_m + 8]
    mov edx, [fs_csi]
    not edx
    and ecx, edx
    test ecx, ecx
    jnz .u_n
    mov ecx, [fs_cd]
    cmp ecx, [fs_m + 12]
    jne .u_n
    add eax, r13d
    xor edx, edx
    div esi
    mov edi, eax
    ; yang dihitung duluan, dibagi rata ke semua elemen
    mov eax, [fj_work]
    shl eax, 14
    xor edx, edx
    div esi
    xor edx, edx
    mov ecx, [fj_n]
    div ecx
    add eax, edi
    cmp eax, r12d
    jge .u_n
    mov r12d, eax
    mov [L(4)], esi
.u_n:
    call .undo
    add esi, esi
    cmp esi, FJ_MOST
    jbe .u
.u_done:
    mov esi, [L(4)]
    test esi, esi
    jz .q
    call .build
    mov dword [fs_nsn], 0
    mov eax, [fs_nf]
    mov [fs_cf], eax
    mov eax, [fs_nu]
    mov [fs_ct], eax
    xor dword [fs_slot], 1
    mov dword [L(0)], 1
    ; loop dalemnya, terus loop sisanya sama dalemannya
    inc ebx
    mov eax, [fj_nk]
    cmp eax, -1
    je .rest
    dec esi
    test eax, esi
    jz .q
.rest:
    add ebx, 2
    jmp .q
.done:
    mov eax, [L(0)]
    ENDF
; esi putaran per lintasan, terus ditimbang. eax = 0 kalo ga jadi
.build:
    mov eax, dword [g_nparts]
    mov [L(8) + 8], eax
    mov eax, dword [g_nroots]
    mov [L(12) + 8], eax
    push rsi
    push rsi
    mov dword [fs_nsn], 0
    mov ecx, esi
    call fj_make
    xor eax, eax
    cmp dword [fs_fail], 0
    jne .b_r
    call fs_seal
    mov ecx, [fs_nf]
    mov edx, [fs_nu]
    call fs_weigh
    mov eax, 1
.b_r:
    pop rsi
    pop rsi
    ret
.undo:
    call fs_unsee
    mov dword [fs_fail], 0
    mov eax, [L(8) + 8]
    mov dword [g_nparts], eax
    mov eax, [L(12) + 8]
    mov dword [g_nroots], eax
    mov eax, [L(20) + 8]
    mov [fs_nr], eax
    push rsi
    push rsi
    lea rcx, [fs_rt_a]
    lea rdx, [fs_rt_b]
    mov r8d, FS_RATES * FS_RATE
    call mem_copy
    pop rsi
    pop rsi
    ret
