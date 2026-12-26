; loop luar yang berat dibagi ke beberapa inti, sendiri tanpa disuruh. syaratnya kebukti dari IR: tiap putaran
; ngisi bagian arraynya sendiri, dan yang dibawa keluar cuma jumlah, yang paling gede / kecil, atau isi putaran
; terakhir. hasilnya jadi persis sama biarpun putarannya dikerjain ga urut.
;
; jalannya tiga langkah:
; 1. par_scan: seluruh program dibangun sekali lagi tanpa ditulis (sweep = 2), par_note meriksa tiap loop.
; 2. unitnya dibangun kayak biasa dulu. loop yang masih ada di situ (ga hilang jadi rumus, ga dipindah ke luar
;    loop lain) baru dipilih sama par_go, terus unitnya diulang.
; 3. par_loop ngebangun dua versi: loop biasa, sama loop potongan yang isinya loop yang sama tapi putarannya
;    lo + 1 .. lo + n. lo sama n-nya dari runtime (rt/par.asm), semua inti jalanin kode yang itu-itu juga.

%define PAR_MAX   1024          ; paling banyak loop yang dicatet
%define PAR_VARS  32            ; variabel yang berubah di satu loop
%define PAR_WORK  300000        ; kira-kira instruksi sekali masuk loop, biar pantes dicoba. yang lebih kecil ga
                                ; bakal dibagi juga pas jalan (PAR_WORTH), malah versi satu intinya kurang register
%define PAR_NODES 30000

%define PE_STMT   0
%define PE_CTX    4             ; jalur panggilan fungsinya
%define PE_STATE  8             ; 0 = ga boleh, 1 = boleh, 2 = dipake, 3 = boleh tapi ga jadi
%define PE_MIN    12            ; jumlah putaran paling sedikit
%define PE_CMAX   16            ; paling banyak (biar index ga muter lewat 2^32)
%define PE_VAR    20            ; variabel yang jadi jarak antar baris, harus di antara SMIN sama SMAX. -1 = ga ada
%define PE_SMIN   24
%define PE_SMAX   28
%define PE_N      32
%define PE_FROM   36            ; statement badannya
%define PE_TO     40
%define PE_UNIT   44            ; statement pertama unitnya
%define PE_CHI    48            ; jumlah putarannya ga lebih dari ini
%define PE_IR0    52            ; bangunan terakhirnya ada di antara node ini
%define PE_IR1    56
%define PE_SEEN   60
%define PE_SLOTS  64
%define PE_SIZE   (PE_SLOTS + PAR_VARS * SL_SIZE)
%define SL_VAR    0
%define SL_CLS    4
%define SL_AUX    8
%define SL_LO     12            ; jangkauan isinya pas loopnya kelar
%define SL_HI     16
%define SL_LIVE   20
%define SL_PHI    24            ; (pas diperiksa) phi-nya, sama isinya di ujung putaran
%define SL_LATCH  28
%define SL_EXIT   32            ; sama isinya pas keluar. (bisa beda: yang ga dibaca putaran berikutnya ga diterusin)
%define SL_SIZE   40

; nasib variabel sesudah loopnya
%define PC_DEAD   1             ; ga dibaca lagi
%define PC_LAST   2             ; isi dari putaran terakhir
%define PC_ADD    3             ; jumlah
%define PC_IND    4             ; naik rata tiap putaran, aux = naiknya
%define PC_MAX    5
%define PC_MIN    6
%define PC_PAY    7             ; ikut keisi bareng yang paling gede / kecil, aux = slotnya
%define PC_MAYBE  8             ; (sementara) kadang keisi kadang engga

; panggilan ke runtime: O_INPUT aux IN_PAR + 256 * ini. nilainya a, angkanya d
%define PO_FORK   0
%define PO_CLAIM  1
%define PO_SIZE   2
%define PO_ADD    3
%define PO_PUT    4
%define PO_GET    5
%define PO_HAS    6
%define PO_LOCK   7
%define PO_UNLOCK 8
%define PO_BEST   9
%define PO_JOIN   10
%define PO_N      11

BSS
par_tab  resq 1
par_n    resd 1
par_un   resd 1                 ; yang udah pasti (unit sebelumnya)
par_unit resd 1
par_ctx  resd 1
par_in   resd 1                 ; lagi ngebangun isi loop yang udah dibagi
par_base resd 1                 ; node: variabel for-nya mulai dari sini + 1
u_par    resd 1                 ; ada di unit ini
par_n0   resd 1                 ; catatan punya program aslinya, sisanya punya salinan fuse.asm
par_box  resd 1                 ; kotak simd titipannya di frame, tiap inti punya sendiri
par_ent  resq 1                 ; catatan loop yang mau dibangun
par_link resd PO_N              ; panggilan terakhir ke tiap fungsi runtime
pn_id    resd 1                 ; cap buat node di badan loop yang lagi diperiksa
pn_cs    resd 1                 ; cap buat nilai yang nyambung ke satu variabel
pn_from  resd 1
pn_to    resd 1
pn_end   resd 1
pn_loop  resd 1
pn_cnt   resd 1
pn_ctr   resd 1
pn_n     resd 1
pn_stmt  resd 1
pn_more  resd 1
pn_slot  resq 1
pn_edge  resq 1                 ; jalan keluarnya
pn_phi   resq 1
pn_cost  resd 1
pn_mul   resd 64
pn_sym   resd 1
pn_me    resq 1                 ; slot yang lagi diperiksa
pn_upd   resd 16 * 2            ; di mana aja yang paling gede keganti: endif / kondisi sel-nya, sisinya
pn_nupd  resd 1
pn_dir   resd 1
pn_arr   resd 16
pn_narr  resd 1
; bentuk satu index: lo..hi + i * counter + sk * sc * counter + jumlah v
lf_lo    resd 1
lf_hi    resd 1
lf_i     resd 1
lf_sc    resd 1
lf_sk    resd 1
lf_m     resd 1                 ; 1 = hi-nya masih ditambah lf_ms
lf_ms    resd 1
lf_nv    resd 1
lf_v     resd 4 * 2
; gabungan semua index array yang sama
la_n     resd 1
la_lo    resd 1
la_hi    resd 1
la_him   resd 1
la_ms    resd 1
la_i     resd 1
la_sc    resd 1
la_sk    resd 1
la_nv    resd 1
la_v     resd 4 * 2
; yang lagi dibangun par_loop
pz_from  resd 1
pz_to    resd 1
pz_slots resd 1
pz_ns    resd 1
pz_path  resd 1
pz_stmt  resd 1
pz_hi    resd 1                 ; jumlah putarannya ga lebih dari ini
pz_xv    resd 1
pz_dirty resd 1                 ; ln_dirty sebelum loopnya dibangun dua versi
pz_site  resd 1
pz_init  resq 1                 ; isi tiap slot sebelum loop
pz_cond  resd 1
pz_cf    resq 1
pz_phi   resd 1
pz_lo    resd 1                 ; potongannya: mulai dari sini, sebanyak ini
pz_cnt   resd 1
pz_last  resd 1
pz_if    resd 1
pz_if2   resd 1
    alignb 8
pe_new   resb PE_SIZE
CODE

%macro PENT 2                   ; %1 = catatan nomor %2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    imul %1, %1, PE_SIZE
    add %1, [par_tab]
%endmacro

; ---- langkah 1

; dipanggil abis arr_scan
FUNC par_scan
    mov dword [par_n], 0
    mov dword [par_un], 0
    ; ada loopnya?
    xor esi, esi
.s:
    cmp esi, dword [g_nstmt]
    jae .r
    STMT rax, esi
    inc esi
    mov ecx, [rax + S_KIND]
    cmp ecx, SK_WHILE
    je .s
    movzx ecx, cx
    cmp ecx, SK_FOR
    je .go
    cmp ecx, SK_LOOPS
    jne .s
.go:
    mov ecx, PAR_MAX * PE_SIZE
    call mem_alloc
    mov [par_tab], rax
    cmp qword [av_seen], 0
    jne .seen
    mov ecx, dword [g_nvars]
    lea ecx, [rcx * 4 + 16]
    call mem_alloc
    mov [av_seen], rax
    mov ecx, dword [g_nvars]
    lea ecx, [rcx * 8 + 16]
    call mem_alloc
    mov [av_init], rax
.seen:
    mov dword [sweep], 2
    call run_units
    call arr_scan.zero
    mov dword [sweep], 0
    mov eax, [par_n]
    mov [par_n0], eax
.r:
    ENDF

; salinan fuse.asm (statement ecx sampai edx) yang mau dibangun diperiksa juga. nomor statementnya lain dari aslinya
FUNC par_copy
    mov esi, ecx
    mov edi, edx
    cmp qword [par_tab], 0
    je .r
    ; tempat statementnya dipake gantian: catatan salinan sebelumnya udah ga berlaku
    mov eax, [par_n0]
    mov [par_n], eax
    xor ecx, ecx
    call fs_put
    mov dword [sweep], 2
    mov ecx, esi
    mov edx, edi
    call run_range
    mov dword [sweep], 0
    xor ecx, ecx
    call fs_get
.r:
    ENDF

; unit ecx..edx mau dibangun
par_begin:
    mov [par_unit], ecx
    mov eax, [par_n]
    mov [par_un], eax
    ret

; unit mulai dibangun (lagi)
par_try:
    mov dword [u_par], 0
    mov dword [par_ctx], 0
    mov dword [par_in], 0
    mov dword [par_base], 0
    cmp dword [sweep], 2
    jne .build
    mov eax, [par_un]
    mov [par_n], eax
    ret
.build:
    mov ecx, [par_n]
.l:
    dec ecx
    js .r
    PENT rax, ecx
    mov dword [rax + PE_IR0], INT_MAX
    mov dword [rax + PE_IR1], 0
    mov dword [rax + PE_SEEN], 0
    jmp .l
.r:
    ret

; catatan loop statement ecx di jalur yang sekarang -> rax, 0 = ga ada
par_find:
    mov edx, [par_n]
.l:
    dec edx
    js .none
    PENT rax, edx
    cmp [rax + PE_STMT], ecx
    jne .l
    mov r8d, [rax + PE_CTX]
    cmp r8d, [par_ctx]
    jne .l
    ret
.none:
    xor eax, eax
    ret

; loop ecx ga boleh dibagi
par_veto:
    push rcx
    push rcx
    call par_find
    pop rcx
    pop rcx
    test rax, rax
    jnz .set
    call par_new
.set:
    mov dword [rax + PE_STATE], 0
    ret
; catatan baru -> rax
par_new:
    mov eax, [par_n]
    cmp eax, PAR_MAX
    jae too_large
    inc dword [par_n]
    imul rax, rax, PE_SIZE
    add rax, [par_tab]
    mov [rax + PE_STMT], ecx
    mov edx, [par_ctx]
    mov [rax + PE_CTX], edx
    mov edx, [par_unit]
    mov [rax + PE_UNIT], edx
    ret

; loop yang barusan selesai dibangun: ecx..edx badannya, r8d = endloop, rbx = frame, r15d = jumlah putarannya,
; pn_stmt sama pn_more diisi yang manggil
FUNC par_note, 16
    mov [pn_from], ecx
    mov [pn_to], edx
    mov [pn_end], r8d
    mov [pn_cnt], r15d
    mov eax, [rbx + CF_MARK]
    mov [pn_loop], eax
    ND rcx, eax
    mov eax, [rcx + N_C]
    mov [pn_ctr], eax
    mov eax, [rbx + CF_PHI]
    add rax, [ir]
    mov [pn_phi], rax
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov [pn_slot], rax
    mov eax, [rbx + CF_N]
    mov [pn_n], eax
    mov eax, [rbx + CF_EDGE]
    test eax, eax
    jz .bad
    add rax, [ir]
    mov [pn_edge], rax
    cmp dword [rax + EG_NEXT], 0
    jne .bad
    lea rcx, [pe_new]
    mov edx, PE_SIZE
    call mem_zero
    mov dword [pe_new + PE_STATE], 1
    mov dword [pe_new + PE_CMAX], INT_MAX
    mov dword [pe_new + PE_VAR], -1
    call pn_walk
    test eax, eax
    jz .bad
    ; seberapa banyak putarannya biar ada gunanya
    mov eax, PAR_WORK
    xor edx, edx
    mov ecx, [pn_cost]
    inc ecx
    div ecx
    cmp eax, 2
    jae .min
    mov eax, 2
.min:
    mov [pe_new + PE_MIN], eax
    ND rcx, [pn_cnt]
    mov edx, [rcx + N_HI]
    mov [pe_new + PE_CHI], edx
    cmp edx, eax
    jl .bad
    call pn_arrays
    test eax, eax
    jz .bad
    mov eax, [pe_new + PE_MIN]
    cmp [pe_new + PE_CMAX], eax
    jl .bad
    call pn_vars
    test eax, eax
    jz .bad
    ; dicatet. tempat yang sama kebangun dua kali: dua-duanya harus sepakat
    mov ecx, [pn_stmt]
    call par_find
    test rax, rax
    jnz .again
    mov ecx, [pn_stmt]
    call par_new
    mov rdi, rax
    lea rsi, [pe_new]
    mov eax, [rdi + PE_STMT]
    mov [rsi + PE_STMT], eax
    mov eax, [rdi + PE_CTX]
    mov [rsi + PE_CTX], eax
    mov eax, [rdi + PE_UNIT]
    mov [rsi + PE_UNIT], eax
    mov eax, [pn_from]
    mov [rsi + PE_FROM], eax
    mov eax, [pn_to]
    mov [rsi + PE_TO], eax
    mov rcx, rdi
    mov rdx, rsi
    mov r8d, PE_SIZE
    call mem_copy
    jmp .r
.again:
    mov rdi, rax
    lea rsi, [pe_new]
    cmp dword [rdi + PE_STATE], 1
    jne .r
    mov eax, [rsi + PE_N]
    cmp eax, [rdi + PE_N]
    jne .bad
    mov eax, [rsi + PE_VAR]
    cmp eax, -1
    je .same_var
    cmp dword [rdi + PE_VAR], -1
    je .take_var
    cmp eax, [rdi + PE_VAR]
    jne .bad
    mov eax, [rsi + PE_SMIN]
    cmp eax, [rdi + PE_SMIN]
    jle .smin
    mov [rdi + PE_SMIN], eax
.smin:
    mov eax, [rsi + PE_SMAX]
    cmp eax, [rdi + PE_SMAX]
    jge .same_var
    mov [rdi + PE_SMAX], eax
    jmp .same_var
.take_var:
    mov [rdi + PE_VAR], eax
    mov eax, [rsi + PE_SMIN]
    mov [rdi + PE_SMIN], eax
    mov eax, [rsi + PE_SMAX]
    mov [rdi + PE_SMAX], eax
.same_var:
    mov eax, [rsi + PE_MIN]
    cmp eax, [rdi + PE_MIN]
    jle .min_ok
    mov [rdi + PE_MIN], eax
.min_ok:
    mov eax, [rsi + PE_CMAX]
    cmp eax, [rdi + PE_CMAX]
    jge .cmax_ok
    mov [rdi + PE_CMAX], eax
.cmax_ok:
    mov eax, [rsi + PE_CHI]
    cmp eax, [rdi + PE_CHI]
    jle .chi_ok
    mov [rdi + PE_CHI], eax
.chi_ok:
    mov r12d, [rsi + PE_N]
    add rsi, PE_SLOTS
    add rdi, PE_SLOTS
.sl:
    dec r12d
    js .r
    mov eax, [rsi + SL_VAR]
    cmp eax, [rdi + SL_VAR]
    jne .bad
    mov eax, [rsi + SL_CLS]
    cmp eax, [rdi + SL_CLS]
    jne .bad
    mov eax, [rsi + SL_AUX]
    cmp eax, [rdi + SL_AUX]
    jne .bad
    mov eax, [rsi + SL_LO]
    cmp eax, [rdi + SL_LO]
    jge .sl_hi
    mov [rdi + SL_LO], eax
.sl_hi:
    mov eax, [rsi + SL_HI]
    cmp eax, [rdi + SL_HI]
    jle .sl_n
    mov [rdi + SL_HI], eax
.sl_n:
    add rsi, SL_SIZE
    add rdi, SL_SIZE
    jmp .sl
.bad:
    mov ecx, [pn_stmt]
    call par_veto
.r:
    ENDF

; node berikutnya di badan loop -> esi, rbx = alamatnya. z = abis
pn_next:
    ND rbx, esi
    mov esi, [rbx + N_NEXT]
    ND rbx, esi
    cmp esi, [pn_end]
    ret

; semua node badannya dikasih cap, sekalian dikira-kira beratnya. ada yang efeknya kelihatan dari luar: eax = 0
FUNC pn_walk
    inc dword [pn_id]
    mov esi, [pn_loop]
    xor edi, edi                    ; banyak node
    xor r12d, r12d                  ; beratnya
    xor r13d, r13d                  ; kedalaman loop
    xor r14d, r14d                  ; jalan keluarnya
    mov dword [pn_mul], 1
.l:
    call pn_next
    je .done
    mov eax, [pn_id]
    mov [rbx + N_POS], eax
    inc edi
    cmp edi, PAR_NODES
    ja .no
    movzx eax, byte [rbx + N_OP]
    mov ecx, 1
    cmp eax, O_PUREEND
    jbe .value
    cmp eax, O_IF
    je .if
    cmp eax, O_LOOP
    je .loop
    cmp eax, O_ENDLOOP
    je .endloop
    cmp eax, O_BR
    je .br
    cmp eax, O_STORE
    je .mem
    cmp eax, O_CHECK
    je .add
    cmp eax, O_DIVCHK
    je .add
    cmp eax, O_ARG
    jb .no
    cmp eax, O_BR
    jbe .l
.no:
    xor eax, eax
    jmp .r
.value:
    cmp eax, O_PI
    je .l
    cmp eax, O_PHI
    je .l
    cmp eax, O_DIV
    je .div
    cmp eax, O_MOD
    je .div
    cmp eax, O_FDIV
    je .heavy
    cmp eax, O_SQRT
    je .heavy
    cmp eax, O_GCD
    je .heavy
    jmp .add
.div:
    ND rax, [rbx + N_B]
    mov ecx, 4
    cmp byte [rax + N_OP], O_CONST
    je .add
.heavy:
    mov ecx, 10
    jmp .add
.mem:
    inc ecx
.add:
    lea rax, [pn_mul]
    imul ecx, [rax + r13 * 4]
    add r12d, ecx
    cmp r12d, 0x10000000
    jb .l
    mov r12d, 0x10000000
    jmp .l
.if:
    ; endif ke if-nya, biar gampang dicari
    ND rcx, [rbx + N_B]
    mov [rcx + N_LOC], esi
    mov eax, [rbx + N_B]
    ND rcx, [rcx + N_B]
    mov [rcx + N_LOC], eax
    jmp .l
.loop:
    lea rcx, [pn_mul]
    mov ecx, [rcx + r13 * 4]
    inc r13d
    cmp r13d, 64
    jae .no
    ; putarannya ga ketauan: anggep aja segini
    mov eax, 16
    test word [rbx + N_AUX], 3
    jnz .trip
    ND rdx, [rbx + N_A]
    mov eax, [rdx + N_HI]
    cmp eax, [rdx + N_LO]
    je .trip
    cmp eax, 100
    jle .trip
    mov eax, 100
.trip:
    cmp eax, 0x10000
    jbe .t_ok
    mov eax, 0x10000
.t_ok:
    cmp ecx, 0x1000
    jbe .m_ok
    mov ecx, 0x1000
.m_ok:
    imul eax, ecx
    lea rcx, [pn_mul]
    mov [rcx + r13 * 4], eax
    jmp .l
.endloop:
    dec r13d
    jmp .l
.br:
    ; keluarnya cuma boleh dari ujung putaran
    mov eax, [rbx + N_B]
    cmp eax, [pn_loop]
    jne .in
    inc r14d
    jmp .l
.in:
    ND rcx, eax
    mov eax, [pn_id]
    cmp [rcx + N_POS], eax
    je .l
    jmp .no
.done:
    mov [pn_cost], r12d
    cmp r14d, 1
    jne .no
    mov eax, 1
.r:
    ENDF

; ---- array: putaran yang beda pasti nyentuh tempat yang beda?

FUNC pn_arrays
    mov dword [pn_narr], 0
    mov esi, [pn_loop]
.l:
    call pn_next
    je .yes
    cmp byte [rbx + N_OP], O_STORE
    jne .l
    mov ecx, [rbx + N_C]
    lea rdx, [pn_arr]
    xor eax, eax
.seen:
    cmp eax, [pn_narr]
    jae .new
    cmp [rdx + rax * 4], ecx
    je .l
    inc eax
    jmp .seen
.new:
    cmp eax, 16
    jae .no
    mov [rdx + rax * 4], ecx
    inc dword [pn_narr]
    ; jangkauan angka dulu, ga bisa baru batasnya pakai nama variabel
    mov dword [pn_sym], 0
    mov edi, ecx
    call pn_array
    test eax, eax
    jnz .l
    mov dword [pn_sym], 1
    mov ecx, edi
    call pn_array
    test eax, eax
    jnz .l
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF

; semua yang nyentuh array ecx. eax = 1 kalo aman
FUNC pn_array, 8
    mov [L(0)], ecx
    mov dword [la_n], 0
    mov esi, [pn_loop]
.l:
    call pn_next
    je .done
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_LOAD
    je .ref
    cmp eax, O_STORE
    jne .l
.ref:
    mov eax, [L(0)]
    cmp [rbx + N_C], eax
    jne .l
    cmp word [rbx + N_AUX], 0
    jne .no
    mov eax, [rbx + N_D]
    mov [lf_lo], eax
    mov [lf_hi], eax
    xor eax, eax
    mov [lf_i], eax
    mov [lf_sc], eax
    mov [lf_sk], eax
    mov [lf_m], eax
    mov [lf_ms], eax
    mov [lf_nv], eax
    mov ecx, [rbx + N_A]
    mov edx, 1
    call pn_lf
    test eax, eax
    jz .no
    call .merge
    test eax, eax
    jnz .l
.no:
    xor eax, eax
    jmp .r
.done:
    call .apart
.r:
    ENDF

; bentuk yang baru digabung ke yang udah ada
.merge:
    inc dword [la_n]
    cmp dword [la_n], 1
    jne .cmp
    mov eax, [lf_i]
    mov [la_i], eax
    mov eax, [lf_sc]
    mov [la_sc], eax
    mov eax, [lf_sk]
    mov [la_sk], eax
    mov eax, [lf_nv]
    mov [la_nv], eax
    mov eax, [lf_lo]
    mov [la_lo], eax
    mov eax, INT_MIN
    mov [la_hi], eax
    mov [la_him], eax
    mov dword [la_ms], 0
    xor ecx, ecx
.cp:
    lea rax, [lf_v]
    mov edx, [rax + rcx * 4]
    lea rax, [la_v]
    mov [rax + rcx * 4], edx
    inc ecx
    cmp ecx, 8
    jb .cp
    jmp .range
.cmp:
    mov eax, [lf_i]
    cmp eax, [la_i]
    jne .m_no
    mov eax, [lf_sk]
    cmp eax, [la_sk]
    jne .m_no
    test eax, eax
    jz .cmp_v
    mov eax, [lf_sc]
    cmp eax, [la_sc]
    jne .m_no
.cmp_v:
    ; tiap nama di sini harus ada di sana, sama banyaknya, dan sebaliknya
    lea r8, [lf_v]
    mov r9d, [lf_nv]
    lea r10, [la_v]
    mov r11d, [la_nv]
    call .subset
    test eax, eax
    jz .m_no
    lea r8, [la_v]
    mov r9d, [la_nv]
    lea r10, [lf_v]
    mov r11d, [lf_nv]
    call .subset
    test eax, eax
    jz .m_no
    mov eax, [lf_lo]
    cmp eax, [la_lo]
    jge .range
    mov [la_lo], eax
.range:
    mov eax, [lf_hi]
    cmp dword [lf_m], 0
    jne .with
    cmp eax, [la_hi]
    jle .m_yes
    mov [la_hi], eax
    jmp .m_yes
.with:
    mov ecx, [la_ms]
    test ecx, ecx
    jz .ms
    cmp ecx, [lf_ms]
    jne .m_no
.ms:
    mov ecx, [lf_ms]
    mov [la_ms], ecx
    cmp eax, [la_him]
    jle .m_yes
    mov [la_him], eax
.m_yes:
    mov eax, 1
    ret
.m_no:
    xor eax, eax
    ret
.subset:
    dec r9d
    js .m_yes
    mov eax, [r8 + r9 * 8]
    mov edx, [r8 + r9 * 8 + 4]
    test edx, edx
    jz .subset
    mov ecx, r11d
.ss:
    dec ecx
    js .m_no
    cmp [r10 + rcx * 8], eax
    jne .ss
    cmp [r10 + rcx * 8 + 4], edx
    jne .m_no
    jmp .subset

; udah kekumpul: jarak antar putaran lebih lebar dari semua yang disentuh satu putaran?
.apart:
    mov eax, [la_i]
    cmp dword [la_sk], 0
    jne .stride
    ; jaraknya angka
    test eax, eax
    jz .m_no
    jns .pos
    neg eax
    js .m_no
.pos:
    mov r12d, eax
    mov ecx, [la_hi]
    cmp ecx, INT_MIN
    je .no_flat
    sub ecx, [la_lo]
    jo .m_no
    cmp ecx, r12d
    jge .m_no
.no_flat:
    cmp dword [la_ms], 0
    je .count
    ; satu putaran nyentuh sebanyak variabel: variabelnya ga boleh lewat jaraknya
    mov ecx, [la_him]
    sub ecx, [la_lo]
    jo .m_no
    mov r8d, r12d
    dec r8d
    sub r8d, ecx
    jo .m_no
    cmp r8d, 1
    jl .m_no
    mov ecx, [la_ms]
    mov edx, INT_MIN
    call pn_guard
    test eax, eax
    jz .m_no
.count:
    mov eax, -1
    xor edx, edx
    div r12d
    test eax, eax
    jns .cmax
    mov eax, INT_MAX
.cmax:
    cmp eax, [pe_new + PE_CMAX]
    jge .m_yes
    mov [pe_new + PE_CMAX], eax
    jmp .m_yes
.stride:
    test eax, eax
    jnz .m_no
    mov eax, [la_sk]
    cmp eax, 1
    je .one
    cmp eax, -1
    jne .m_no
.one:
    cmp dword [la_ms], 0
    je .s_flat
    mov eax, [la_ms]
    cmp eax, [la_sc]
    jne .m_no
    mov ecx, [la_him]
    sub ecx, [la_lo]
    jo .m_no
    cmp ecx, 0
    jge .m_no
.s_flat:
    mov edx, 1
    mov ecx, [la_hi]
    cmp ecx, INT_MIN
    je .s_go
    sub ecx, [la_lo]
    jo .m_no
    inc ecx
    jo .m_no
    cmp ecx, edx
    jle .s_go
    mov edx, ecx
.s_go:
    mov ecx, [la_sc]
    mov r8d, 32767
    call pn_guard
    test eax, eax
    jz .m_no
    mov eax, 65535
    jmp .cmax

; node ecx harus di antara edx..r8d pas loopnya mau mulai. eax = 1 kalo bisa dicek
FUNC pn_guard, 16
    cmp edx, r8d
    jg .no
    ND rax, ecx
    cmp [rax + N_LO], edx
    jl .need
    cmp [rax + N_HI], r8d
    jle .yes
.need:
    mov [L(0)], edx
    mov [L(4)], r8d
    mov r12d, ecx
    ; variabel apa yang isinya itu, dan ga diubah di dalam
    xor esi, esi
.v:
    cmp esi, [n_touch]
    jae .no
    mov rax, [v_touch]
    mov edi, [rax + rsi * 4]
    inc esi
    VARP rax, edi
    cmp dword [rax + VR_ALEN], 0
    jne .v
    cmp word [rax + VR_TYPE], TY_INT
    jne .v
    mov rax, [cur]
    mov eax, [rax + rdi * 4]
    test eax, eax
    jz .v
    call strip
    cmp eax, r12d
    jne .v
    mov ecx, [pn_n]
    mov rdx, [pn_slot]
.mod:
    dec ecx
    js .found
    cmp [rdx + rcx * 4], edi
    je .v
    jmp .mod
.found:
    mov edx, [L(0)]
    mov r8d, [L(4)]
    mov eax, [pe_new + PE_VAR]
    cmp eax, -1
    je .first
    cmp eax, edi
    jne .v
    cmp edx, [pe_new + PE_SMIN]
    jle .hi
    mov [pe_new + PE_SMIN], edx
.hi:
    cmp r8d, [pe_new + PE_SMAX]
    jge .both
    mov [pe_new + PE_SMAX], r8d
.both:
    mov eax, [pe_new + PE_SMIN]
    cmp eax, [pe_new + PE_SMAX]
    jg .no
    jmp .yes
.first:
    mov [pe_new + PE_VAR], edi
    mov [pe_new + PE_SMIN], edx
    mov [pe_new + PE_SMAX], r8d
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; lf_* += node ecx * edx. eax = 0 kalo bentuknya ga ketauan
FUNC pn_lf, 16
    mov esi, ecx
    mov edi, edx
.again:
    test edi, edi
    jz .yes
    ND rbx, esi
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_CONST
    je .const
    cmp esi, [pn_ctr]
    je .ctr
    cmp eax, O_PI
    je .pi
    cmp eax, O_ADD
    je .add
    cmp eax, O_SUB
    je .sub
    cmp eax, O_NEG
    je .neg
    cmp eax, O_SHL
    je .shl
    cmp eax, O_MUL
    je .mul
    call .inside
    jne .name
    call .inner
    test eax, eax
    jnz .r
.leaf:
    mov ecx, [rbx + N_LO]
    mov edx, [rbx + N_HI]
.span:
    ; di antara ecx..edx
    test edi, edi
    jns .up
    xchg ecx, edx
.up:
    IMULO ecx, edi, .no
    IMULO edx, edi, .no
    add ecx, [lf_lo]
    jo .no
    add edx, [lf_hi]
    jo .no
    mov [lf_lo], ecx
    mov [lf_hi], edx
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
.const:
    mov ecx, [rbx + N_LO]
    mov edx, ecx
    jmp .span
.ctr:
    mov eax, edi
    add eax, [lf_i]
    mov [lf_i], eax
    jmp .yes
.pi:
    mov eax, esi
    call strip
    mov ecx, eax
    ND rdx, eax
    movzx eax, byte [rdx + N_OP]
    cmp ecx, [pn_ctr]
    je .through
    cmp eax, O_ADD
    je .through
    cmp eax, O_SUB
    je .through
    cmp eax, O_NEG
    je .through
    cmp eax, O_SHL
    je .through
    cmp eax, O_MUL
    je .through
    cmp eax, O_CONST
    je .through
    mov eax, [pn_id]
    cmp [rdx + N_POS], eax
    jne .through
    ; nilai dari dalam loop yang jangkauannya dipersempit. counter loop dalam boleh pakai nama batasnya
    push rbx
    push rbx
    mov rbx, rdx
    mov esi, ecx
    call .inner
    pop rbx
    pop rbx
    test eax, eax
    jnz .r
    jmp .leaf
.through:
    mov esi, ecx
    jmp .again
.add:
    mov ecx, [rbx + N_A]
    mov edx, edi
    call pn_lf
    test eax, eax
    jz .r
    mov esi, [rbx + N_B]
    jmp .again
.sub:
    mov ecx, [rbx + N_A]
    mov edx, edi
    call pn_lf
    test eax, eax
    jz .r
    mov esi, [rbx + N_B]
    neg edi
    jmp .again
.neg:
    mov esi, [rbx + N_A]
    neg edi
    jmp .again
.shl:
    mov ecx, [rbx + N_C]
    cmp ecx, 24
    ja .no
    mov eax, 1
    shl eax, cl
    IMULO edi, eax, .no
    mov esi, [rbx + N_A]
    jmp .again
.mul:
    mov eax, [rbx + N_B]
    call strip
    cmp byte [rcx + N_OP], O_CONST
    jne .mul_a
    mov eax, [rcx + N_LO]
    IMULO edi, eax, .no
    mov esi, [rbx + N_A]
    jmp .again
.mul_a:
    mov r12d, eax
    mov eax, [rbx + N_A]
    call strip
    cmp byte [rcx + N_OP], O_CONST
    jne .product
    mov eax, [rcx + N_LO]
    IMULO edi, eax, .no
    mov esi, [rbx + N_B]
    jmp .again
.product:
    ; (counter + angka) * variabel yang ga berubah
    mov r13d, eax
    mov eax, [pn_id]
    cmp [rcx + N_POS], eax
    jne .prod_go
    ND rcx, r12d
    cmp [rcx + N_POS], eax
    je .leaf                        ; dua-duanya berubah: jangkauannya aja
    xchg r12d, r13d
.prod_go:
    ; r13d yang tetep, r12d satunya
    ND rcx, r12d
    mov eax, [pn_id]
    cmp [rcx + N_POS], eax
    jne .name                       ; dua-duanya tetep
    xor r14d, r14d
.ctr_of:
    mov eax, r12d
    call strip
    cmp eax, [pn_ctr]
    je .prod_ok
    cmp byte [rcx + N_OP], O_ADD
    jne .leaf
    mov r12d, [rcx + N_A]
    ND rcx, [rcx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .leaf
    add r14d, [rcx + N_LO]
    jmp .ctr_of
.prod_ok:
    mov eax, [lf_sk]
    test eax, eax
    jz .prod_new
    cmp [lf_sc], r13d
    jne .no
.prod_new:
    mov [lf_sc], r13d
    add eax, edi
    mov [lf_sk], eax
    imul edi, r14d
    test edi, edi
    jz .yes
    mov esi, r13d
.name:
    ; nilai dari luar loop, sebut namanya aja
    mov eax, esi
    call strip
    mov esi, eax
    lea rdx, [lf_v]
    xor ecx, ecx
.nm:
    cmp ecx, [lf_nv]
    jae .nm_new
    cmp [rdx + rcx * 8], esi
    je .nm_add
    inc ecx
    jmp .nm
.nm_new:
    cmp ecx, 4
    jae .no
    inc dword [lf_nv]
    mov [rdx + rcx * 8], esi
    mov dword [rdx + rcx * 8 + 4], 0
.nm_add:
    mov eax, [rdx + rcx * 8 + 4]
    add eax, edi
    mov [rdx + rcx * 8 + 4], eax
    jmp .yes
; node rbx dihitung di badan loop? z kalo iya
.inside:
    mov ecx, [pn_id]
    cmp [rbx + N_POS], ecx
    ret
; node esi (rbx) counter loop dalam yang batasnya variabel? eax = 1 kalo udah dicatet
.inner:
    cmp dword [pn_sym], 0
    je .in_no
    cmp edi, 1
    jne .in_no
    cmp dword [lf_m], 0
    jne .in_no
    cmp byte [rbx + N_OP], O_PHI
    jne .in_no
    ND rdx, [rbx + N_B]
    cmp byte [rdx + N_OP], O_LOOP
    jne .in_no
    cmp [rdx + N_C], esi
    jne .in_no
    cmp dword [rbx + N_LO], 1
    jne .in_no
    test word [rdx + N_AUX], 3
    jnz .in_no
    mov eax, [rdx + N_A]
    call strip
    xor r8d, r8d
    mov edx, [pn_id]
    cmp byte [rcx + N_OP], O_ADD
    jne .in_at
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    mov edx, [pn_id]
    jne .in_at
    push rcx
    push rcx
    mov eax, [rcx + N_A]
    call strip
    pop rdx
    pop rdx
    ND rdx, [rdx + N_B]
    mov r8d, [rdx + N_LO]
    mov edx, [pn_id]
.in_at:
    cmp byte [rcx + N_OP], O_CONST
    je .in_no
    cmp [rcx + N_POS], edx
    je .in_no
    mov [lf_ms], eax
    mov dword [lf_m], 1
    inc dword [lf_lo]
    mov eax, [lf_hi]
    add eax, r8d
    jo .no
    mov [lf_hi], eax
    mov eax, 1
    ret
.in_no:
    xor eax, eax
    ret

; ---- variabel yang berubah di dalam

; cap nilai yang nyambung ke phi ecx lewat pi, phi, sel. edx = 1: lewat tambah kurang juga,
; 2: kondisinya juga, capnya pn_cs + 1
FUNC pn_flow
    mov r12d, edx
    add dword [pn_cs], 2
    mov r13d, [pn_cs]
    ND rax, ecx
    mov [rax + N_SEG], r13d
.pass:
    xor r14d, r14d
    mov esi, [pn_loop]
.l:
    call pn_next
    je .end
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ARG
    je .arg
    mov ecx, [rbx + N_SEG]
    sub ecx, r13d
    cmp ecx, 1
    jbe .l
    cmp eax, O_PI
    je .one
    cmp eax, O_SEL
    je .sel
    cmp eax, O_ADD
    je .add
    cmp eax, O_SUB
    je .add
    cmp r12d, 2
    jne .l
    cmp eax, O_CMP
    je .cmp
    cmp eax, O_AND
    jne .l
    ; kondisi gabungan
    ND rax, [rbx + N_A]
    ND rcx, [rbx + N_B]
    lea edx, [r13 + 1]
    cmp [rax + N_SEG], edx
    je .cond
    cmp [rcx + N_SEG], edx
    jne .l
.cond:
    lea eax, [r13 + 1]
    mov [rbx + N_SEG], eax
    inc r14d
    jmp .l
.cmp:
    ND rax, [rbx + N_A]
    ND rcx, [rbx + N_B]
    cmp [rax + N_SEG], r13d
    je .cond
    cmp [rcx + N_SEG], r13d
    je .cond
    jmp .l
.add:
    cmp r12d, 1
    jne .l
    ND rax, [rbx + N_A]
    cmp [rax + N_SEG], r13d
    je .mark
    ND rax, [rbx + N_B]
    cmp [rax + N_SEG], r13d
    je .mark
    jmp .l
.sel:
    ND rax, [rbx + N_B]
    cmp [rax + N_SEG], r13d
    je .mark
    ND rax, [rbx + N_C]
    cmp [rax + N_SEG], r13d
    je .mark
    jmp .l
.one:
    ND rax, [rbx + N_A]
    cmp [rax + N_SEG], r13d
    jne .l
.mark:
    mov [rbx + N_SEG], r13d
    inc r14d
    jmp .l
.arg:
    ND rax, [rbx + N_A]
    cmp [rax + N_SEG], r13d
    jne .l
    ND rcx, [rbx + N_B]
    cmp [rcx + N_SEG], r13d
    je .l
    ; phi loopnya sendiri itu putaran berikutnya
    mov eax, [pn_loop]
    cmp [rcx + N_B], eax
    je .l
    mov [rcx + N_SEG], r13d
    inc r14d
    jmp .l
.end:
    test r14d, r14d
    jnz .pass
    ENDF

; node ecx kena cap? z kalo iya. rax = alamatnya
pn_has:
    ND rax, ecx
    mov edx, [pn_cs]
    cmp [rax + N_SEG], edx
    ret
; kondisinya yang kena?
pn_hask:
    ND rax, ecx
    mov edx, [pn_cs]
    inc edx
    cmp [rax + N_SEG], edx
    ret

; phi rbx: eax = banyak arg yang ga kena cap, edx = arg terakhir yang kayak gitu, ecx = yang kena
pn_args:
    push rsi
    push rdi
    push r12
    push r13
    xor esi, esi
    xor edi, edi
    xor r13d, r13d
    mov r12d, [rbx + N_A]
.l:
    test r12d, r12d
    jz .r
    ND rcx, r12d
    mov ecx, [rcx + N_A]
    call pn_has
    jne .not
    mov r13d, r12d
    jmp .n
.not:
    inc esi
    mov edi, r12d
.n:
    ND rcx, r12d
    mov r12d, [rcx + N_C]
    jmp .l
.r:
    mov eax, esi
    mov edx, edi
    mov ecx, r13d
    pop r13
    pop r12
    pop rdi
    pop rsi
    ret

; arg ecx dari cabang mana? eax = 1 benar, 0 salah, -1 bukan dari if
pn_side:
    ND rcx, ecx
.l:
    mov ecx, [rcx + N_NEXT]
    ND rcx, ecx
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_ARG
    je .l
    cmp eax, O_ELSE
    je .yes
    cmp eax, O_ENDIF
    je .no
    mov eax, -1
    ret
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; phi rbx di ujung if yang mana -> eax = kondisinya, 0 = bukan if
pn_cond:
    ND rax, [rbx + N_B]
    cmp byte [rax + N_OP], O_ENDIF
    jne .no
    ND rax, [rax + N_LOC]
    ND rax, [rax + N_LOC]
    mov eax, [rax + N_A]
    ret
.no:
    xor eax, eax
    ret

; phi ecx: isinya dari putaran sebelumnya ga pernah dipake? eax = 1 kalo iya. capnya masih nempel
FUNC pn_private
    mov r14d, ecx
    xor edx, edx
    call pn_flow
    mov esi, [pn_loop]
.l:
    call pn_next
    je .yes
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_PI
    je .l
    cmp eax, O_PHI
    je .l
    cmp eax, O_ARG
    je .l
    cmp eax, O_LOOP
    je .a
    call op_uses
    mov r12d, eax
    test r12d, 1
    jz .b
.a:
    mov ecx, [rbx + N_A]
    call pn_has
    je .no
    cmp byte [rbx + N_OP], O_LOOP
    je .l
.b:
    cmp byte [rbx + N_OP], O_SEL
    je .l
    test r12d, 2
    jz .c
    mov ecx, [rbx + N_B]
    call pn_has
    je .no
.c:
    test r12d, 4
    jz .l
    mov ecx, [rbx + N_C]
    call pn_has
    je .no
    jmp .l
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF

; phi ecx cuma ditambah-tambahin doang? eax = 1 kalo iya
FUNC pn_sum
    mov r14d, ecx
    mov edx, 1
    call pn_flow
    mov esi, [pn_loop]
.l:
    call pn_next
    je .yes
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_PI
    je .l
    cmp eax, O_PHI
    je .phi
    cmp eax, O_ARG
    je .arg
    cmp eax, O_LOOP
    je .loop
    call op_uses
    mov r12d, eax
    ; yang mana aja yang kena
    xor r13d, r13d
    test r12d, 1
    jz .b
    mov ecx, [rbx + N_A]
    call pn_has
    jne .b
    or r13d, 1
.b:
    test r12d, 2
    jz .c
    mov ecx, [rbx + N_B]
    call pn_has
    jne .c
    or r13d, 2
.c:
    test r12d, 4
    jz .which
    mov ecx, [rbx + N_C]
    call pn_has
    jne .which
    or r13d, 4
.which:
    test r13d, r13d
    jz .l
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ADD
    je .add
    cmp eax, O_SUB
    je .sub
    cmp eax, O_SEL
    jne .no
    cmp r13d, 6
    je .l
    jmp .no
.add:
    cmp r13d, 3
    jne .l
    jmp .no
.sub:
    cmp r13d, 1
    je .l
    jmp .no
.loop:
    mov ecx, [rbx + N_A]
    call pn_has
    jne .l
    jmp .no
.phi:
    cmp esi, r14d
    je .l
    mov ecx, esi
    call pn_has
    jne .l
    call pn_args
    test eax, eax
    jz .l
    jmp .no
.arg:
    ; ke variabel lain di putaran berikutnya: ga boleh
    mov ecx, [rbx + N_A]
    call pn_has
    jne .l
    ND rcx, [rbx + N_B]
    mov eax, [pn_loop]
    cmp [rcx + N_B], eax
    jne .l
    cmp [rbx + N_B], r14d
    je .l
.no:
    xor eax, eax
    jmp .r
.yes:
    ; ujungnya sendiri harus nyambung juga
    ND rbx, r14d
    call pn_args
    xor ecx, ecx
    cmp eax, 1                      ; (yang ga kena cuma nilai awalnya)
    sete cl
    mov eax, ecx
.r:
    ENDF

; kondisi ecx nentuin yang paling gede (r8d) diganti di sisi edx, yang ga diganti r9d. eax = 0 kalo bukan
FUNC pn_strict, 16
    mov esi, ecx
    mov edi, edx
    mov r12d, r8d
    mov r13d, r9d
.l:
    ND rbx, esi
    cmp byte [rbx + N_OP], O_CMP
    je .cmp
    cmp byte [rbx + N_OP], O_AND
    jne .no
    test edi, edi
    jz .no
    mov esi, [rbx + N_A]
    mov ecx, esi
    call pn_hask
    je .l
    mov esi, [rbx + N_B]
    mov ecx, esi
    call pn_hask
    je .l
.no:
    xor eax, eax
    jmp .r
.cmp:
    movzx r14d, word [rbx + N_AUX]
    test edi, edi
    jnz .side
    xor r14d, 1
.side:
    mov esi, [rbx + N_A]
    mov edi, [rbx + N_B]
    mov ecx, edi
    call pn_has
    je .right
    ; yang paling gede ada di kiri: dibalik
    xchg esi, edi
    cmp r14d, C_LT
    je .to_gt
    cmp r14d, C_GT
    jne .no
    mov r14d, C_LT
    jmp .right
.to_gt:
    mov r14d, C_GT
.right:
    ; esi (r14d) edi, edi yang paling gede
    mov eax, esi
    call strip
    mov esi, eax
    mov eax, r12d
    call strip
    cmp eax, esi
    jne .no
    mov eax, edi
    call strip
    mov edi, eax
    mov eax, r13d
    call strip
    cmp eax, edi
    jne .no
    mov eax, PC_MAX
    cmp r14d, C_GT
    je .dir
    mov eax, PC_MIN
    cmp r14d, C_LT
    jne .no
.dir:
    cmp dword [pn_dir], 0
    jne .have
    mov [pn_dir], eax
.have:
    cmp [pn_dir], eax
    jne .no
    mov eax, 1
.r:
    ENDF

; catet tempat ecx sisi edx. eax = 0 kalo penuh
pn_note:
    mov eax, [pn_nupd]
    cmp eax, 16
    jae .full
    lea r8, [pn_upd]
    mov [r8 + rax * 8], ecx
    mov [r8 + rax * 8 + 4], edx
    inc dword [pn_nupd]
    mov eax, 1
    ret
.full:
    xor eax, eax
    ret
; udah dicatet? z kalo iya
pn_noted:
    mov eax, [pn_nupd]
    lea r8, [pn_upd]
.l:
    dec eax
    js .no
    cmp [r8 + rax * 8], ecx
    jne .l
    cmp [r8 + rax * 8 + 4], edx
    jne .l
    cmp eax, eax
    ret
.no:
    test eax, eax
    ret

; phi ecx itu yang paling gede / kecil sejauh ini? eax = 1 kalo iya, arahnya di pn_dir
FUNC pn_best, 16
    mov r14d, ecx
    mov edx, 2
    call pn_flow
    mov dword [pn_dir], 0
    mov dword [pn_nupd], 0
    mov esi, [pn_loop]
.l:
    call pn_next
    je .yes
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_PI
    je .l
    cmp eax, O_PHI
    je .phi
    cmp eax, O_ARG
    je .arg
    cmp eax, O_SEL
    je .sel
    cmp eax, O_LOOP
    je .loop
    call op_uses
    mov r12d, eax
    xor r13d, r13d                  ; + 1 tiap nilainya kepake, + 16 tiap kondisinya
    test r12d, 1
    jz .b
    mov ecx, [rbx + N_A]
    call .count
.b:
    test r12d, 2
    jz .c
    mov ecx, [rbx + N_B]
    call .count
.c:
    test r12d, 4
    jz .which
    mov ecx, [rbx + N_C]
    call .count
.which:
    test r13d, r13d
    jz .l
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_CMP
    je .cmp
    cmp r13d, 16
    jne .no
    cmp eax, O_AND
    je .l
    cmp eax, O_IF
    je .if
.no:
    xor eax, eax
    jmp .r
.cmp:
    cmp r13d, 1
    je .l
    jmp .no
.loop:
    mov ecx, [rbx + N_A]
    call pn_has
    je .no
    jmp .l
.if:
    ; jalannya bisa lebih sering dari aslinya, jadi isinya ga boleh ada efeknya
    ND rcx, [rbx + N_B]
    mov edx, [rcx + N_B]
    mov ecx, [rbx + N_NEXT]
.in:
    cmp ecx, edx
    je .l
    ND rax, ecx
    mov ecx, [rax + N_NEXT]
    movzx eax, byte [rax + N_OP]
    cmp eax, O_PUREEND
    jbe .in
    cmp eax, O_ARG
    je .in
    cmp eax, O_IF
    je .in
    cmp eax, O_ELSE
    je .in
    cmp eax, O_ENDIF
    je .in
    jmp .no
.arg:
    mov ecx, [rbx + N_A]
    call pn_hask
    je .no
    mov ecx, [rbx + N_A]
    call pn_has
    jne .l
    ND rcx, [rbx + N_B]
    mov eax, [pn_loop]
    cmp [rcx + N_B], eax
    jne .l
    cmp [rbx + N_B], r14d
    je .l
    jmp .no
.phi:
    cmp esi, r14d
    je .l
    mov ecx, esi
    call pn_has
    jne .l
    call pn_args
    mov [L(0)], ecx
    mov [L(4)], edx
    mov r12d, eax
    call pn_cond
    mov r13d, eax
    test r12d, r12d
    jnz .phi_new
    ; ga ada yang baru
    test r13d, r13d
    jz .l
    mov ecx, r13d
    call pn_hask
    je .no
    jmp .l
.phi_new:
    cmp r12d, 1
    jne .no
    test r13d, r13d
    jz .no
    cmp dword [L(0)], 0
    je .no
    mov ecx, [L(4)]
    call pn_side
    cmp eax, -1
    je .no
    mov edi, eax
    mov ecx, [L(4)]
    ND rax, ecx
    mov r8d, [rax + N_A]
    mov ecx, [L(0)]
    ND rax, ecx
    mov r9d, [rax + N_A]
    mov ecx, r13d
    mov edx, edi
    call .strict
    jz .no
    mov ecx, [rbx + N_B]
    mov edx, edi
    call pn_note
    test eax, eax
    jnz .l
    jmp .no
.sel:
    mov ecx, [rbx + N_A]
    call pn_has
    je .no
    mov ecx, [rbx + N_B]
    call pn_hask
    je .no
    mov ecx, [rbx + N_C]
    call pn_hask
    je .no
    mov ecx, esi
    call pn_has
    jne .l
    xor r12d, r12d
    mov ecx, [rbx + N_B]
    call pn_has
    jne .s_c
    or r12d, 1
.s_c:
    mov ecx, [rbx + N_C]
    call pn_has
    jne .s_which
    or r12d, 2
.s_which:
    cmp r12d, 3
    jne .s_new
    mov ecx, [rbx + N_A]
    call pn_hask
    je .no
    jmp .l
.s_new:
    mov ecx, [rbx + N_A]
    call pn_hask
    jne .no
    xor edi, edi
    mov r8d, [rbx + N_C]
    mov r9d, [rbx + N_B]
    cmp r12d, 1
    je .s_go
    inc edi
    xchg r8d, r9d
.s_go:
    mov ecx, [rbx + N_A]
    mov edx, edi
    call .strict
    jz .no
    mov ecx, [rbx + N_A]
    mov edx, edi
    call pn_note
    test eax, eax
    jnz .l
    jmp .no
.yes:
    cmp dword [pn_nupd], 0
    je .no
    ND rbx, r14d
    call pn_args
    cmp eax, 1
    jne .no
    mov eax, 1
.r:
    ENDF
.count:
    call pn_has
    jne .ck
    inc r13d
    ret
.ck:
    inc edx
    cmp [rax + N_SEG], edx
    jne .cr
    add r13d, 16
.cr:
    ret
.strict:
    push rcx
    push rcx
    push r8
    push r9
    push rdx
    push rdx
    call pn_hask
    pop rdx
    pop rdx
    pop r9
    pop r8
    pop rcx
    pop rcx
    jne .st_no
    call pn_strict
    test eax, eax
    ret
.st_no:
    xor eax, eax
    test eax, eax
    ret

; phi ecx (ga pernah dipake) keisinya pas persis barengan sama yang dicatet pn_best? eax = 1 kalo iya
FUNC pn_pay
    xor edx, edx
    call pn_flow
    xor r14d, r14d
    mov r13d, [pn_cs]
    mov esi, [pn_loop]
.l:
    call pn_next
    je .end
    cmp [rbx + N_SEG], r13d
    jne .l
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_SEL
    je .sel
    cmp eax, O_PHI
    jne .l
    mov eax, [pn_loop]
    cmp [rbx + N_B], eax
    je .l
    call pn_args
    test eax, eax
    jz .l
    cmp eax, 1
    jne .no
    mov ecx, edx
    call pn_side
    mov edx, eax
    mov ecx, [rbx + N_B]
    jmp .place
.sel:
    mov ecx, [rbx + N_B]
    call pn_has
    mov edi, 1
    jne .one
    mov ecx, [rbx + N_C]
    call pn_has
    je .l
    dec edi
.one:
    mov edx, edi
    mov ecx, [rbx + N_A]
.place:
    call pn_noted
    jne .no
    inc r14d
    jmp .l
.end:
    cmp r14d, [pn_nupd]
    jne .no
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; phi sama sel yang kena cap boleh beda dari aslinya, ga ada yang baca
pn_claim:
    push rbx
    push rsi
    mov esi, [pn_loop]
.l:
    call pn_next
    je .r
    mov eax, [pn_cs]
    cmp [rbx + N_SEG], eax
    jne .l
    mov eax, [pn_id]
    mov [rbx + N_W], eax
    jmp .l
.r:
    pop rsi
    pop rbx
    ret

; yang dipilih kondisinya pn_best cuma yang udah diurus? eax = 1 kalo iya
FUNC pn_ruled
    mov esi, [pn_loop]
.l:
    call pn_next
    je .yes
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_SEL
    je .sel
    cmp eax, O_PHI
    jne .l
    call pn_cond
    test eax, eax
    jz .l
    mov ecx, eax
    jmp .cond
.sel:
    mov ecx, [rbx + N_A]
.cond:
    call pn_hask
    jne .l
    mov ecx, esi
    call pn_has
    je .l
    mov eax, [pn_id]
    cmp [rbx + N_W], eax
    je .l
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF

; nasib tiap variabel. eax = 0 kalo ada yang ga bisa
FUNC pn_vars, 32
    xor esi, esi
.s:
    cmp esi, [pn_n]
    jae .listed
    mov rax, [pn_slot]
    mov edi, [rax + rsi * 4]
    mov r12d, esi
    inc esi
    VARP rax, edi
    cmp dword [rax + VR_ALEN], 0
    jne .s
    movzx r14d, word [rax + VR_TYPE]
    cmp edi, dword [g_nvars]
    jae .no
    mov eax, [pe_new + PE_N]
    cmp eax, PAR_VARS
    jae .no
    inc dword [pe_new + PE_N]
    imul eax, eax, SL_SIZE
    lea rbx, [pe_new + PE_SLOTS]
    add rbx, rax
    mov [rbx + SL_VAR], edi
    ; masih dibaca sesudahnya?
    mov ecx, edi
    mov edx, [pn_stmt]
    mov r8d, [pn_more]
    call lv_live
    mov eax, 0
    jz .live
    inc eax
.live:
    mov [rbx + SL_LIVE], eax
    mov dword [rbx + SL_LO], INT_MIN
    mov dword [rbx + SL_HI], INT_MAX
    mov rax, [pn_phi]
    mov ecx, [rax + r12 * 4]
    test ecx, ecx
    jnz .phi
    ; ngikutin counter
    mov edx, [pn_n]
    add edx, r12d
    mov ecx, [rax + rdx * 4]
    test ecx, ecx
    jz .no
    add rcx, [pt_tab]
    mov eax, [rcx + PT_SAFE]
    call iv_dec
    mov [rbx + SL_AUX], eax
    mov dword [rbx + SL_CLS], PC_IND
    jmp .s
.phi:
    mov [rbx + SL_PHI], ecx
    ND rax, ecx
    mov eax, [rax + N_A]
    ND rax, eax
    mov eax, [rax + N_C]
    test eax, eax
    jz .no
    ND rax, eax
    mov ecx, [rax + N_A]
    mov [rbx + SL_LATCH], ecx
    mov rax, [pn_edge]
    mov ecx, [rax + r12 * 4 + EG_VALS]
    test ecx, ecx
    jz .no
    mov [rbx + SL_EXIT], ecx
    cmp r14d, TY_FLOAT
    je .typed
    ND rax, ecx
    mov ecx, [rax + N_LO]
    mov [rbx + SL_LO], ecx
    mov ecx, [rax + N_HI]
    mov [rbx + SL_HI], ecx
.typed:
    mov [rbx + SL_AUX], r14d        ; (sementara: tipenya)
    jmp .s
.listed:
    ; yang isinya dari putaran sebelumnya ga kepake
    xor r12d, r12d
.p:
    cmp r12d, [pe_new + PE_N]
    jae .priv_done
    call .slot
    cmp dword [rbx + SL_CLS], PC_IND
    je .p
    mov ecx, [rbx + SL_PHI]
    call pn_private
    test eax, eax
    jz .p
    ; kalo bocor ke variabel lain yang masih dibaca, tetep ga boleh
    xor esi, esi
    lea rdi, [pe_new + PE_SLOTS]
.leak:
    cmp esi, [pe_new + PE_N]
    jae .tight
    cmp rdi, rbx
    je .leak_n
    cmp dword [rdi + SL_CLS], PC_IND
    je .leak_n
    cmp dword [rdi + SL_LIVE], 0
    je .leak_n
    mov ecx, [rdi + SL_LATCH]
    call pn_has
    je .no
    mov ecx, [rdi + SL_EXIT]
    call pn_has
    je .no
.leak_n:
    inc esi
    add rdi, SL_SIZE
    jmp .leak
.tight:
    mov dword [rbx + SL_CLS], PC_DEAD
    cmp dword [rbx + SL_LIVE], 0
    je .claim
    cmp dword [rbx + SL_AUX], TY_FLOAT
    je .no
    mov dword [rbx + SL_CLS], PC_LAST
    mov ecx, [rbx + SL_EXIT]
    call pn_has
    jne .claim
    mov dword [rbx + SL_CLS], PC_MAYBE
    mov ecx, [rbx + SL_LATCH]
    call pn_has
    jne .no
    jmp .p
.claim:
    call pn_claim
    jmp .p
.priv_done:
    xor r12d, r12d
.q:
    cmp r12d, [pe_new + PE_N]
    jae .last
    call .slot
    cmp dword [rbx + SL_CLS], 0
    jne .q
    cmp dword [rbx + SL_AUX], TY_INT
    jne .no
    mov ecx, [rbx + SL_PHI]
    call pn_sum
    test eax, eax
    jz .best
    mov dword [rbx + SL_CLS], PC_ADD
    jmp .q
.best:
    mov ecx, [rbx + SL_PHI]
    call pn_best
    test eax, eax
    jz .no
    mov eax, [pn_dir]
    mov [rbx + SL_CLS], eax
    ; siapa yang ikut
    lea rdi, [pe_new + PE_SLOTS]
    mov r13d, [pe_new + PE_N]
.pay:
    cmp dword [rdi + SL_CLS], PC_MAYBE
    jne .pay_n
    mov ecx, [rdi + SL_PHI]
    call pn_pay
    test eax, eax
    jz .pay_n
    mov dword [rdi + SL_CLS], PC_PAY
    lea eax, [r12 - 1]
    mov [rdi + SL_AUX], eax
    call pn_claim
.pay_n:
    add rdi, SL_SIZE
    dec r13d
    jnz .pay
    mov ecx, [rbx + SL_PHI]
    mov edx, 2
    call pn_flow
    call pn_ruled
    test eax, eax
    jz .no
    jmp .q
.last:
    ; ga boleh ada yang masih ngambang. sekalian dirapihin
    xor r12d, r12d
.f:
    cmp r12d, [pe_new + PE_N]
    jae .yes
    call .slot
    mov eax, [rbx + SL_CLS]
    cmp eax, PC_MAYBE
    je .no
    cmp eax, PC_IND
    je .f
    cmp eax, PC_PAY
    je .f_same
    mov dword [rbx + SL_AUX], 0
    cmp eax, PC_ADD
    jb .f                           ; dead, last
.f_same:
    ; yang nyambung antar putaran: keluarnya harus sama kayak yang diterusin
    mov eax, [rbx + SL_EXIT]
    call strip
    mov esi, eax
    mov eax, [rbx + SL_LATCH]
    call strip
    cmp eax, esi
    je .f
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF
; slot r12d -> rbx, r12d maju
.slot:
    mov eax, r12d
    inc r12d
    imul eax, eax, SL_SIZE
    lea rbx, [pe_new + PE_SLOTS]
    add rbx, rax
    ret

; ---- langkah 2

; unitnya (yang mulai dari par_unit) udah jadi. ada loop yang pantes dibagi? eax = 1: bangun ulang
FUNC par_go
    cmp dword [par_n], 0
    je .no
    mov eax, [sweep]
    or eax, [fu_id]
    or eax, [fs_dry]
    test eax, eax
    jnz .no
    mov esi, H_FIRST
.l:
    ND rbx, esi
    mov esi, [rbx + N_NEXT]
    cmp esi, H_LAST
    je .seen
    ND rbx, esi
    cmp byte [rbx + N_OP], O_LOOP
    jne .l
    ; regionnya persis sesudah nodenya. loop yang udah dikeluarin dari loop luarnya ga usah
    lea edi, [esi + N_SIZE]
    ND r12, edi
    cmp [r12 + RG_LOOP], esi
    jne .l
.up:
    ND rax, edi
    cmp dword [rax + N_W], 0
    jne .l
    mov edi, [rax + RG_PAR]
    test edi, edi
    jnz .up
    mov r12d, [r12 + RG_S0]
    mov ecx, [par_n]
.e:
    dec ecx
    js .l
    PENT rax, ecx
    cmp [rax + PE_FROM], r12d
    jne .e
    cmp dword [rax + PE_STATE], 1
    jne .e
    cmp esi, [rax + PE_IR0]
    jb .e
    cmp esi, [rax + PE_IR1]
    jae .e
    mov dword [rax + PE_SEEN], 1
    jmp .e
.seen:
    xor r13d, r13d
    mov r12d, [par_n]
.p:
    dec r12d
    js .r
    PENT rbx, r12d
    cmp dword [rbx + PE_STATE], 1
    jne .p
    ; (fuse.asm bisa motong unitnya di tempat lain dari pas diperiksa)
    cmp dword [rbx + PE_SEEN], 0
    jne .mine
    mov eax, [par_unit]
    cmp [rbx + PE_UNIT], eax
    jne .p
.mine:
    mov dword [rbx + PE_STATE], 3
    cmp dword [rbx + PE_SEEN], 0
    je .p
    ; putarannya cuma beberapa: kalo dalemnya bisa dibagi, mending yang itu
    cmp dword [rbx + PE_CHI], 11
    jg .use
    mov ecx, [par_n]
.in:
    dec ecx
    js .use
    PENT rax, ecx
    cmp rax, rbx
    je .in
    cmp dword [rax + PE_SEEN], 0
    je .in
    mov edx, [rax + PE_IR0]
    cmp edx, [rbx + PE_IR0]
    jb .in
    mov edx, [rax + PE_IR1]
    cmp edx, [rbx + PE_IR1]
    jbe .p
    jmp .in
.use:
    mov dword [rbx + PE_STATE], 2
    inc r13d
    jmp .p
.r:
    mov eax, r13d
    test eax, eax
    jz .no
    mov eax, 1
    jmp .out
.no:
    xor eax, eax
.out:
    ENDF

; ---- langkah 3

; panggil runtime: ecx = PO_*, edx = nilainya (node, 0 = ga ada), r8d = angkanya -> rax / edx nodenya
par_op:
    push rbx
    push rsi
    push rdi
    push rdi
    mov ebx, ecx
    mov esi, edx
    mov edi, r8d
    mov ecx, O_INPUT
    call nd_new
    shl ebx, 8
    or ebx, IN_PAR
    mov [rax + N_AUX], bx
    mov [rax + N_A], esi
    mov [rax + N_D], edi
    mov dword [rax + N_LO], INT_MIN
    mov dword [rax + N_HI], INT_MAX
    pop rdi
    pop rdi
    pop rsi
    pop rbx
    ret

; if kecil tanpa slot, kondisinya ecx. eax = 0 pasti ga jalan, 1 pasti jalan, 2 if-nya kebuka
par_if:
    ND rax, ecx
    cmp byte [rax + N_OP], O_CONST
    je .const
    xor edx, edx
    xor r8d, r8d
    call b_if
    mov eax, 2
    ret
.const:
    mov eax, [rax + N_LO]
    ret
; tutupnya, ecx = dari par_if
par_fi:
    cmp ecx, 2
    jne .r
    call b_else
    jmp b_endif
.r:
    ret

; bangun loop di catatan par_ent jadi dua versi. ecx..edx badannya, r8d = jumlah putarannya, esi / edi = slotnya,
; r12 = statementnya
FUNC par_loop
    mov [pz_from], ecx
    mov [pz_to], edx
    mov r15d, r8d
    mov [pz_slots], esi
    mov [pz_ns], edi
    mov rbx, [par_ent]
    mov eax, [bl_path]
    mov [pz_path], eax
    mov eax, [bl_stmt]
    mov [pz_stmt], eax
    mov dword [par_in], 1
    mov eax, [ln_dirty]
    mov [pz_dirty], eax
    ND rax, r15d
    mov eax, [rax + N_HI]
    mov [pz_hi], eax
    mov ecx, dword [g_nvars]
    mov rax, [cur]
    mov eax, [rax + rcx * 4]
    mov [pz_xv], eax
    mov rax, rbx
    sub rax, [par_tab]
    xor edx, edx
    mov ecx, PE_SIZE
    div ecx
    and eax, PAR_SITES - 1
    mov [pz_site], eax
    ; isinya sebelum loop
    mov ecx, [rbx + PE_N]
    lea ecx, [rcx * 4 + 4]
    call ir_bytes
    mov [pz_init], rax
    xor r13d, r13d
.init:
    call .slot
    jz .inited
    mov ecx, [rdi + SL_VAR]
    call var_read
    mov rcx, [pz_init]
    mov [rcx + r13 * 4 - 4], eax
    jmp .init
.inited:
    ; syaratnya
    mov ecx, [rbx + PE_MIN]
    call mk_const
    MK O_CMP, r15d, eax, 0, C_GE
    mov [pz_cond], eax
    mov ecx, [rbx + PE_CMAX]
    cmp ecx, INT_MAX
    je .cmax
    call mk_const
    MK O_CMP, r15d, eax, 0, C_LE
    call .and
.cmax:
    mov ecx, [rbx + PE_VAR]
    cmp ecx, -1
    je .cond
    call var_read
    mov r14d, eax
    mov ecx, [rbx + PE_SMIN]
    call mk_const
    MK O_CMP, r14d, eax, 0, C_GE
    call .and
    mov ecx, [rbx + PE_SMAX]
    call mk_const
    MK O_CMP, r14d, eax, 0, C_LE
    call .and
.cond:
    ; boleh? nomor intinya dititipin di variabel tambahan
    mov ecx, [pz_cond]
    ND rax, ecx
    cmp byte [rax + N_OP], O_CONST
    jne .ask
    cmp dword [rax + N_LO], 0
    jne .sure
    call .normal
    jmp .r
.sure:
    call .fork
    mov r14d, eax
    jmp .forked
.ask:
    mov ecx, -1
    call mk_const
    mov edx, eax
    mov ecx, dword [g_nvars]
    call var_write
    mov ecx, 4
    call ir_bytes
    mov ecx, dword [g_nvars]
    mov [rax], ecx
    sub rax, [ir]
    mov r8d, eax
    mov ecx, [pz_cond]
    mov edx, 1
    call b_if
    call .fork
    mov edx, eax
    mov ecx, dword [g_nvars]
    call var_write
    call b_else
    call b_endif
    mov ecx, dword [g_nvars]
    call var_read
    mov r14d, eax
.forked:
    xor ecx, ecx
    call mk_const
    MK O_CMP, r14d, eax, 0, C_GE
    mov ecx, eax
    mov edx, [pz_ns]
    mov r8d, [pz_slots]
    call b_if
    call .chunks
    call .merge
    call b_else
    call .normal
    call b_endif
.r:
    ; (nol: di ujung unit ga boleh ikut disimpen, dia ga punya tempat)
    mov eax, [pz_xv]
    test eax, eax
    jnz .xv
    xor ecx, ecx
    call mk_const
.xv:
    mov edx, eax
    mov ecx, dword [g_nvars]
    call var_write
    mov dword [par_in], 0
    mov dword [u_par], 1
    mov eax, [pz_path]
    mov [bl_path], eax
    mov eax, [pz_stmt]
    mov [bl_stmt], eax
    ENDF
; slot ke r13d -> rdi, r13d maju. z = abis
.slot:
    xor edi, edi
    cmp r13d, [rbx + PE_N]
    jae .slot_r
    imul edi, r13d, SL_SIZE
    add rdi, rbx
    add rdi, PE_SLOTS
    inc r13d
.slot_r:
    test rdi, rdi
    ret
.and:
    MK O_AND, [pz_cond], eax, 0
    mov [pz_cond], eax
    ret
.fork:
    mov ecx, PO_FORK
    mov edx, r15d
    mov r8d, [pz_site]
    call par_op
    mov dword [rax + N_LO], -1
    mov dword [rax + N_HI], PAR_THREADS
    mov eax, edx
    ret
; loop biasanya
.normal:
    mov eax, [pz_path]
    mov [bl_path], eax
    mov eax, [pz_stmt]
    mov [bl_stmt], eax
    ; versi satu inti dibangun seolah versi banyak intinya ga ada: jangan ikut kehambat simd di sana
    mov eax, [pz_dirty]
    mov [ln_dirty], eax
    mov dword [fc_arm], 32
    mov ecx, [pz_from]
    mov edx, [pz_to]
    mov r8d, r15d
    call b_loop
    ret
; nilai awal slot r13d - 1
.start:
    mov rcx, [pz_init]
    mov eax, [rcx + r13 * 4 - 4]
    ret
.now:
    mov ecx, [rdi + SL_VAR]
    jmp var_read

; loop yang ngambil potongan sampai abis
.chunks:
    push rsi
    ; yang ikut cuma arraynya: tiap potongan variabelnya mulai dari awal lagi
    mov ecx, [pz_ns]
    lea ecx, [rcx * 4 + 4]
    call ir_bytes
    mov rdi, rax
    xor esi, esi
    xor r13d, r13d
.ar:
    cmp r13d, [pz_ns]
    jae .ar_r
    mov eax, [pz_slots]
    add rax, [ir]
    mov ecx, [rax + r13 * 4]
    inc r13d
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    je .ar
    mov [rdi + rsi * 4], ecx
    inc esi
    jmp .ar
.ar_r:
    mov ecx, 2
    mov edx, esi
    mov r8, rdi
    sub r8, [ir]
    call cf_push
    mov [pz_cf], rax
    mov ecx, INT_MAX
    call mk_const
    push rax
    mov ecx, O_LOOP
    call nd_new
    pop rcx
    mov [rax + N_A], ecx
    mov dword [rax + N_D], 1
    mov dword [rax + N_HI], 0
    mov word [rax + N_AUX], 7
    mov rcx, [pz_cf]
    mov [rcx + CF_MARK], edx
    mov ecx, edx
    xor edx, edx
    call rg_open
    ND rcx, eax
    mov eax, [pz_from]
    mov [rcx + RG_S0], eax
    mov [rcx + RG_S1], eax
    mov ecx, esi
    shl ecx, 4
    add ecx, 8
    call ir_bytes
    sub rax, [ir]
    mov rcx, [pz_cf]
    mov [rcx + CF_PHI], eax
    ND rcx, [rcx + CF_MARK]
    lea eax, [rax + rsi * 4]
    mov [rcx + N_LO], eax
.bump:
    dec esi
    js .bumped
    mov ecx, [rdi + rsi * 4]
    call mem_bump
    jmp .bump
.bumped:
    mov ecx, 1
    call mk_const
    mov ecx, eax
    call phi_head
    mov dword [rdx + N_LO], 1
    mov dword [rdx + N_HI], INT_MAX
    mov [pz_phi], eax
    mov rcx, [pz_cf]
    ND rcx, [rcx + CF_MARK]
    mov [rcx + N_C], eax
    ; potongan berikutnya
    mov ecx, PO_CLAIM
    mov edx, r14d
    xor r8d, r8d
    call par_op
    mov dword [rax + N_LO], -1
    mov ecx, [pz_hi]
    dec ecx
    mov [rax + N_HI], ecx
    mov [pz_lo], edx
    xor ecx, ecx
    call mk_const
    MK O_CMP, [pz_lo], eax, 0, C_LT
    mov ecx, eax
    mov rdx, [pz_cf]
    call b_br_if
    mov ecx, [pz_lo]
    xor edx, edx
    mov r8d, [pz_hi]
    dec r8d
    call mk_pi_range
    mov [pz_lo], eax
    mov ecx, PO_SIZE
    mov edx, r14d
    xor r8d, r8d
    call par_op
    mov dword [rax + N_LO], 1
    mov ecx, [pz_hi]
    mov [rax + N_HI], ecx
    mov [pz_cnt], edx
    xor r13d, r13d
.st:
    call .slot
    jz .st_r
    ; jumlahan juga mulai dari isi aslinya, bukan nol: if yang dibuang pas diperiksa (udah pasti dari
    ; jangkauannya) bisa nongol lagi di sini
    call .start
    cmp dword [rdi + SL_CLS], PC_IND
    jne .st_put
    mov ecx, [pz_lo]
    call .ahead
.st_put:
    mov ecx, [rdi + SL_VAR]
    mov edx, eax
    call var_write
    jmp .st
.st_r:
    imul eax, dword [pz_path], 0x9E3779B1
    add eax, 0x51ED270B
    mov [bl_path], eax
    mov eax, [pz_stmt]
    mov [bl_stmt], eax
    mov eax, [pz_lo]
    mov [par_base], eax
    mov dword [fc_arm], 32
    mov ecx, [pz_from]
    mov edx, [pz_to]
    mov r8d, [pz_cnt]
    push rsi
    call b_loop
    pop rsi
    ; hasilnya dikumpulin
    mov dword [pz_last], 0
    xor r13d, r13d
.out:
    call .slot
    jz .out_r
    mov eax, [rdi + SL_CLS]
    cmp eax, PC_ADD
    je .o_add
    cmp eax, PC_LAST
    je .o_last
    cmp eax, PC_MAX
    je .o_best
    cmp eax, PC_MIN
    je .o_best
    jmp .out
.o_add:
    cmp dword [rdi + SL_LIVE], 0
    je .out
    ; yang dititipin tambahannya doang
    call .now
    mov rcx, [pz_init]
    mov ecx, [rcx + r13 * 4 - 4]
    MK O_SUB, eax, ecx, 0
    mov edx, eax
    mov ecx, PO_ADD
    lea r8d, [r13 - 1]
    call par_op
    jmp .out
.o_last:
    inc dword [pz_last]
    jmp .out
.o_best:
    call .best
    jmp .out
.out_r:
    ; isi putaran terakhir
    cmp dword [pz_last], 0
    je .latch
    MK O_ADD, [pz_lo], [pz_cnt], 0
    MK O_CMP, eax, r15d, 0, C_EQ
    mov ecx, eax
    call par_if
    mov [pz_if], eax
    test eax, eax
    jz .latch
    xor r13d, r13d
.lst:
    call .slot
    jz .lst_r
    cmp dword [rdi + SL_CLS], PC_LAST
    jne .lst
    call .put
    jmp .lst
.lst_r:
    mov ecx, [pz_if]
    call par_fi
.latch:
    mov ecx, O_ENDLOOP
    call nd_new
    mov edi, edx
    mov rcx, [pz_cf]
    mov ecx, [rcx + CF_MARK]
    mov [rax + N_B], ecx
    mov ecx, 1
    call mk_const
    MK O_ADD, [pz_phi], eax, 0
    mov ecx, eax
    mov edx, [pz_phi]
    mov r8d, edi
    call arg_new
    mov rcx, [pz_cf]
    call rf_restore
    call rg_close
    mov ecx, O_EXIT
    call nd_new
    mov esi, edx
    push rbx
    mov rbx, [pz_cf]
    mov ecx, [rbx + CF_MARK]
    mov [rax + N_B], ecx
    ND rcx, ecx
    mov [rcx + N_B], esi
    call b_pop
    pop rbx
    pop rsi
    ret
; simpen isi slotnya (rdi, r13d - 1)
.put:
    push rdi
    call .now
    mov edx, eax
    mov ecx, PO_PUT
    lea r8d, [r13 - 1]
    call par_op
    pop rdi
    ret
; eax + ecx * naiknya slot rdi
.ahead:
    push rax
    push rcx
    mov ecx, [rdi + SL_AUX]
    call mk_const
    pop rcx
    MK O_MUL, ecx, eax, 0
    pop rcx
    MK O_ADD, ecx, eax, 0
    ret
; slot yang paling gede / kecil ikut diadu
.best:
    push rdi
    push r13
    push rsi
    call .now
    mov esi, eax
    mov rcx, [pz_init]
    mov ecx, [rcx + r13 * 4 - 4]
    MK O_CMP, esi, ecx, 0, C_NE
    mov ecx, eax
    call par_if
    mov [pz_if], eax
    test eax, eax
    jz .bs_r
    mov ecx, PO_LOCK
    mov edx, [pz_lo]
    xor r8d, r8d
    call par_op
    cmp dword [rdi + SL_CLS], PC_MIN
    jne .bs_max
    mov ecx, -1
    call mk_const
    MK O_XOR, esi, eax, 0
    mov esi, eax
.bs_max:
    mov ecx, PO_BEST
    mov edx, esi
    lea r8d, [r13 - 1]
    mov esi, r8d
    call par_op
    mov dword [rax + N_LO], 0
    mov dword [rax + N_HI], 1
    push rdx
    push rdx
    xor ecx, ecx
    call mk_const
    pop rdx
    pop rdx
    MK O_CMP, edx, eax, 0, C_NE
    mov ecx, eax
    call par_if
    mov [pz_if2], eax
    xor r13d, r13d
.bs_p:
    call .slot
    jz .bs_put
    cmp dword [rdi + SL_CLS], PC_PAY
    jne .bs_p
    cmp [rdi + SL_AUX], esi
    jne .bs_p
    call .put
    jmp .bs_p
.bs_put:
    mov ecx, [pz_if2]
    call par_fi
    mov ecx, PO_UNLOCK
    xor edx, edx
    xor r8d, r8d
    call par_op
    mov ecx, [pz_if]
    call par_fi
.bs_r:
    pop rsi
    pop r13
    pop rdi
    ret

; semuanya udah kelar: isi variabelnya sesudah loop
.merge:
    mov ecx, PO_JOIN
    mov edx, r14d
    xor r8d, r8d
    call par_op
    xor r13d, r13d
.mg:
    call .slot
    jz .mg_r
    cmp dword [rdi + SL_LIVE], 0
    je .mg_dead
    mov eax, [rdi + SL_CLS]
    cmp eax, PC_ADD
    je .mg_add
    cmp eax, PC_IND
    je .mg_iv
    cmp eax, PC_LAST
    je .mg_last
    cmp eax, PC_MAX
    je .mg_best
    cmp eax, PC_MIN
    je .mg_best
    cmp eax, PC_PAY
    je .mg_pay
.mg_dead:
    mov ecx, [rdi + SL_VAR]
    VARP rax, ecx
    xor ecx, ecx
    cmp word [rax + VR_TYPE], TY_FLOAT
    je .mg_flt
    call mk_const
    jmp .mg_put
.mg_flt:
    xor edx, edx
    call mk_fconst
    jmp .mg_put
.mg_add:
    call .get
    push rax
    call .start
    pop rcx
    MK O_ADD, ecx, eax, 0
    jmp .mg_rng
.mg_iv:
    call .start
    mov ecx, r15d
    call .ahead
    jmp .mg_rng
.mg_last:
    call .get
    jmp .mg_rng
.mg_best:
    lea esi, [r13 - 1]
    call .get
    cmp dword [rdi + SL_CLS], PC_MIN
    jne .mg_sel
    push rax
    push rax
    mov ecx, -1
    call mk_const
    pop rcx
    pop rcx
    MK O_XOR, ecx, eax, 0
    jmp .mg_sel
.mg_pay:
    mov esi, [rdi + SL_AUX]
    call .get
.mg_sel:
    push rax
    push rax
    mov ecx, PO_HAS
    xor edx, edx
    mov r8d, esi
    call par_op
    mov dword [rax + N_LO], 0
    mov dword [rax + N_HI], 1
    push rdx
    push rdx
    xor ecx, ecx
    call mk_const
    pop rdx
    pop rdx
    MK O_CMP, edx, eax, 0, C_NE
    pop rdx
    pop rdx
    push rax
    push rdx
    call .start
    pop rdx
    pop rcx
    MK O_SEL, ecx, edx, eax
.mg_rng:
    mov edx, [rdi + SL_LO]
    mov r8d, [rdi + SL_HI]
    cmp edx, INT_MIN
    jne .mg_pi
    cmp r8d, INT_MAX
    je .mg_put
.mg_pi:
    mov ecx, eax
    call mk_pi_range
.mg_put:
    mov ecx, [rdi + SL_VAR]
    mov edx, eax
    call var_write
    jmp .mg
.mg_r:
    ret
.get:
    push rdi
    mov ecx, PO_GET
    xor edx, edx
    lea r8d, [r13 - 1]
    call par_op
    pop rdi
    mov eax, edx
    ret

; ---- kode mesinnya

%ifdef CPU_ARM64
%define P_AX 9
%define P_CX 10
%define P_DX 11
%else
%define P_AX 0
%define P_CX 1
%define P_DX 2
%endif
; panggilan runtime node rbx, hasilnya di eax
par_emit:
    push rsi
    movzx esi, word [rbx + N_AUX]
    shr esi, 8
    mov edx, [rbx + N_A]
    test edx, edx
    jz .no_a
    mov ecx, P_CX
    call mov_rn
.no_a:
    mov edx, [rbx + N_D]
%ifndef CPU_ARM64
    cmp esi, PO_FORK
    jne .d
    mov eax, [v_avx]
    shl eax, 16
    or edx, eax
.d:
%endif
    mov ecx, P_DX
    call mov_ri
    cmp esi, PO_FORK
    jne .call
    mov edx, [ra_frame]
    add edx, 15
    and edx, -16
    mov ecx, P_AX
    call mov_ri
.call:
    xor eax, eax
    mov [fl_node], eax
%ifndef CPU_ARM64
    mov [fl_val], eax
    mov eax, 0xE8
    call o1
    xor eax, eax
%endif
    cmp dword [o_pass], 0
    je .put
    ; alamatnya diisi par_finish
    lea rdx, [par_link]
    mov eax, [rdx + rsi * 4]
    mov rcx, [o_ptr]
    sub rcx, [g_image]
    mov [rdx + rsi * 4], ecx
.put:
    pop rsi
    jmp o4

%ifndef CPU_ARM64
; kotak simdnya di frame, cuma kelipatan 16: movaps di ecx jadi movups
v_loose:
    cmp dword [u_par], 0
    je .r
    sub ecx, 0x28 - 0x10
.r:
    ret
%endif

; panggilannya macro call mulai di byte keberapa
%ifdef CPU_X64
%define P_CALL 0
%else
%define P_CALL 4
%endif
%macro PPUT 2
    mov rcx, rbx
    add rcx, %1 - tp_start
    mov [rcx], %2
%endmacro
; kodenya udah lengkap: kalo ada yang manggil, runtimenya ditaruh di belakang
FUNC par_finish
    lea rdx, [par_link]
    cmp dword [rdx + PO_FORK * 4], 0
    je .r
    mov rdi, [o_ptr]
.pad:
    test edi, 15
    jz .even
    mov byte [rdi], 0xCC
    inc rdi
    jmp .pad
.even:
    mov rax, rdi
    add rax, par_rt_end - par_rt
    cmp rax, [o_lim]
    ja too_large
    mov [o_ptr], rax
    mov rcx, rdi
    lea rdx, [par_rt]
    mov r8d, par_rt_end - par_rt
    call mem_copy
    ; semua panggilannya
    xor ebx, ebx
.fn:
    lea rdx, [par_link]
    mov r12d, [rdx + rbx * 4]
    lea rdx, [par_entry]
    mov r13d, [rdx + rbx * 4]
    mov rax, rdi
    sub rax, [o_base]
    add r13d, eax
.link:
    test r12d, r12d
    jz .fn_n
    mov ecx, r12d
    mov edx, r13d
    call c_aim
    mov r12d, eax
    jmp .link
.fn_n:
    inc ebx
    cmp ebx, PO_N
    jb .fn
    ; pesan error lewat p_par_fail dulu
    mov rbx, [g_image]
    mov rsi, rdi
    sub rsi, rbx
%ifdef CPU_ARM64
    lea eax, [rsi + p_par_fail - par_rt]
    sub eax, p_fail + P_CALL - tp_start
    sar eax, 2
    and eax, 0x3FFFFFF
    or eax, 0x94000000
    PPUT p_fail + P_CALL, eax
%else
    lea eax, [rsi - 5]
    add eax, p_par_fail - par_rt
    sub eax, p_fail + P_CALL - tp_start
    PPUT p_fail + P_CALL + 1, eax
%endif
%ifdef OS_WINDOWS
    ; import: tabelnya pindah ke sini, isinya yang lama + yang baru
    add esi, T_RVA + T_OFF - P_HEAD
    lea rdx, [par_fix]
    mov r8d, PAR_FIX
.fix:
    mov ecx, [rdx]
    add rdx, 4
    add [rdi + rcx], esi
    dec r8d
    jnz .fix
    cmp dword [g_net], 0
    jne .net
    mov eax, esi
    add eax, par_dir - par_rt
    PPUT tp_imports, eax
    mov eax, par_dir_end - par_dir
    PPUT tp_imports + 4, eax
    jmp .iat
    ; daftarnya udah pindah ke rt/net.asm atau rt/file.asm: tinggal nambah satu
.net:
    mov rcx, rbx
    add rcx, fl_imp_par - tp_start
    test dword [g_net], 1
    jz .slot
    mov rcx, rbx
    add rcx, nw_dir_w - tp_start
    cmp dword [rcx], 0
    je .slot
    add rcx, 20
.slot:
    mov rdx, rdi
    add rdx, par_dir2 - par_rt
    mov r8d, 20
    call mem_copy
.iat:
    mov eax, esi
    add eax, par_iat_end - par_rt
    sub eax, PRVA(p_iat)
    PPUT tp_iat + 4, eax
%endif
.r:
    ENDF
