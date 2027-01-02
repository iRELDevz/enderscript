; loop: dibangun langsung dari statementnya, jadi unroll itu cuma ngebangun badannya beberapa kali
; dengan counter yang beda. berapa kalinya diputusin dari IR hasil bangunan sebelumnya.

BSS
lc_from  resd 1         ; badan: statement dari..sampai
lc_to    resd 1
lc_start resd 1         ; node: nilai counter pertama
lc_end   resd 1         ; node: nilai counter pas berhenti
lc_count resd 1         ; node: berapa putaran
lc_hi    resd 1         ; angka: counter paling besar
lc_step  resd 1         ; tambahan counter tiap putaran = banyak salinan badan
lc_var   resd 1         ; variabel for, -1 kalo ga ada
lc_mem   resd 1         ; variabel for yang isinya di memori, -1 kalo ga ada
lc_slots resd 1
lc_n     resd 1
lc_vec   resd 1         ; byte per lajur kalo loop ini mau dijadiin simd, 0 = biasa
lc_wide  resd 1         ; badan simdnya disalin berapa kali
lc_vf    resd 1         ; putaran per salinan
lc_while resd 1         ; akar kondisi keluarnya kalo loopnya jalan tanpa counter
lc_more  resd 1         ; 1 = sisa putarannya dilanjutin salinan loop yang lain
lc_trip  resd 1         ; kondisi keluar yang udah kehitung di jumlah putarannya (TR_*)
tr_known resd 1         ; punyanya badan yang lagi dibangun: pasti belum kena
lc_dep   resd 1         ; 1 = loop simdnya dibungkus if yang ngecek jarak
lc_lane  resd 1         ; 1 = simd bertopeng: loop dalamnya boleh berenti beda-beda
lc_fast  resd 1         ; 1 = cek batas array dipindah ke sebelum loop
lc_plan  resq 1         ; entri keputusan unroll, 0 = jangan dipikirin
lc_inf   resd 1         ; while: 1 = lagi dibuktiin putarannya ga lewat INT_MAX, 2 = ga ada batesnya
lc_learn resd 1         ; 1 = variabel yang naik / turun rata dicatet di jalur lc_outer
lc_outer resd 1
lc_seek  resd 1         ; > 0 = pencarian sebelum while: batas putarannya bohongan
lc_add   resd 1         ; node: variabel for-nya = counter + ini. 0 = ga ada
lc_base  resd 1         ; node: isi variabelnya sekarang punya counter segini. 0 = sama kayak lc_start
lc_shift resd 1         ; node: sama kayak lc_add, tapi buat sisa loop yang putaran pertamanya dipisah (kupas.asm)
lc_slow  resd 1         ; 1 = versi yang masih ngecek batas array
lc_over  resd 1         ; 1 = simd buat sisanya, mundur ke putaran yang udah jalan
b_cold   resd 1         ; 1 = b_loop berikutnya while yang jumlah putarannya ga boleh dihitung
pl_simd  resd 1         ; marker loop terakhir yang diputusin jadi simd
pl_new   resd 1         ; 1 = ada keputusan baru, bangun ulang
ld_cost  resd 1
ld_lcm   resd 1
ld_rec   resd 1
vr_read  resq 1         ; per variabel: 0 = ga pernah dibaca
CODE

%define SEEK_MAX 0x40000000     ; pencarian simd sebelum while paling jauh segini putaran
%define PH_REDO  18             ; bit di PT_HI: putaran yang udah jalan boleh diulang

; loop dari statement r12 (for / loops). badan = ecx..edx, r8d = jumlah putaran (node)
FUNC b_loop, 224
    mov [L(112)], ecx
    mov eax, [b_shift]
    mov [L(160)], eax
    mov dword [b_shift], 0
    mov eax, [kp_path]
    mov [L(164)], eax
    mov eax, [fc_arm]
    and eax, 64 | 128
    mov [L(172)], eax               ; 64 = panggilan yang tetep udah dihitung, 128 = elemennya udah dipegang
    mov eax, [fc_arm]
    and eax, ~(64 | 128)
    mov [L(48)], eax
    mov dword [fc_arm], 0
    and eax, ~32
    or eax, [L(160)]
    test eax, eax
    jnz .pathed
    mov eax, [bl_path]
    mov [kp_path], eax
.pathed:
    mov eax, [b_trip]
    mov [L(80)], eax
    mov dword [b_trip], 0
    mov eax, [b_cold]
    mov [L(96)], eax
    mov dword [b_cold], 0
%ifdef PAR
    mov eax, [par_base]
    mov [L(156)], eax
    mov dword [par_base], 0
%endif
    mov [L(0)], ecx
    mov [L(4)], edx
    mov r15d, r8d
    cmp dword [bu_on], 0
    je .not_in
    mov eax, [L(48)]
    or eax, [L(172)]
    or eax, [L(160)]
    or eax, [L(80)]
    or eax, [L(96)]
    test eax, eax
    jnz .not_in
    call bu_add
.not_in:
    ; takedata
    cmp dword [L(48)], 0
    jne .no_take
    mov eax, [r12 + S_MODETOK]
    test eax, eax
    jz .no_take
    dec eax
    STMT rax, eax
    test word [rax + S_MODE], 1
    jz .no_take
    mov ecx, [rax + S_VAR]
    mov edx, r15d
    call var_write
.no_take:
    mov eax, r15d
    add rax, [ir]
    cmp dword [rax + N_HI], 1
    jl .ret
    ; while: ga ada batesnya, kecuali jumlah putarannya udah dihitung
    mov dword [L(92)], 0
    test dword [L(48)], 8
    jnz .bounded
    cmp dword [r12 + S_KIND], SK_WHILE
    jne .bounded
    cmp dword [L(80)], 0
    jne .bounded
    inc dword [L(92)]
    STMT rax, [L(0)]
    cmp dword [rax + S_KIND], SK_IF | 1 << 16
    jne .bounded
    mov ecx, [L(4)]
    cmp [rax + S_PIECES], ecx
    jne .bounded
    mov eax, [rax + S_PARTS]
    mov rcx, [g_roots]
    PART rcx, [rcx + rax * 4]
    cmp byte [rcx + V_KIND], VK_BOOL
    jne .bounded
    ; while true: if-nya ga usah ada
    cmp dword [rcx + V_DATA], 0
    je .ret
    inc dword [L(0)]
.bounded:
    mov r14d, -1
    cmp word [r12 + S_KIND], SK_FOR
    jne .no_var
    ; ga pernah dibaca: sama aja kayak loops
    mov eax, [r12 + S_VAR]
    mov rcx, [vr_read]
    cmp dword [rcx + rax * 4], 0
    je .no_var
    mov r14d, eax
.no_var:
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8d, r14d
    call scan_mod
    mov esi, eax
    mov edi, edx
    ; ada panggilan fungsi yang jawabannya sama terus?
    mov eax, [L(48)]
    and eax, ~32
    or eax, [L(160)]
    or eax, [L(80)]
    or eax, [L(96)]
    or eax, [sweep]
%ifdef PAR
    or eax, [L(156)]
%endif
    mov [L(200)], eax
    or eax, [L(172)]
%ifdef PAR
    or eax, [par_in]
%endif
    test eax, eax
    jnz .no_once
    cmp dword [ko_n], KO_MAX - KO_LOOP
    ja .no_once
    mov [ko_var], r14d
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8d, esi
    mov r9d, edi
    call ko_scan
    test eax, eax
    jnz .once
.no_once:
    ; elemen array yang itu-itu lagi?
    mov eax, [L(172)]
    and eax, 128
    or eax, [L(200)]
    or eax, [hd_n]
    or eax, [ln_on]
    test eax, eax
    jnz .no_held
    mov [ko_var], r14d
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8d, esi
    mov r9d, edi
    call hd_scan
    test eax, eax
    jz .no_held
    call hd_at
    test rax, rax
    jz .no_held
    cmp dword [rax + PT_LO], 2
    jne .held
.no_held:
    ; variabel for-nya ada di memori: diisi tiap putaran aja
    mov dword [L(88)], -1
    cmp r14d, -1
    je .in_reg
    VARP rax, r14d
    cmp dword [rax + VR_ALEN], 0
    je .in_reg
    mov [L(88)], r14d
    mov r14d, -1
    jmp .no_trip
.in_reg:
    ; kondisi keluarnya bisa dihitung duluan?
    mov eax, [L(48)]
    test eax, 3 | 8 | 16
    jnz .no_trip
    cmp dword [L(160)], 0
    jne .no_trip
%ifdef PAR
    cmp dword [L(156)], 0
    jne .no_trip
%endif
    cmp dword [L(96)], 0
    jne .no_trip
    mov eax, [L(92)]
    mov [tr_free], eax
    mov [tr_var], r14d
    mov eax, [L(80)]
    mov [tr_chain], eax
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8d, r15d
    call tr_make
    test eax, eax
    jnz .trip
.no_trip:
    cmp dword [L(92)], 0
    jne .endless
%ifdef PAR
    ; dibagi ke beberapa inti?
    mov eax, [L(48)]
    or eax, [L(80)]
    or eax, [L(96)]
    or eax, [sweep]
    or eax, [fu_id]
    or eax, [par_in]
    or eax, [ln_on]
    or eax, [fs_dry]
    or eax, [L(160)]
    or eax, [hd_n]
    test eax, eax
    jnz .alone
    cmp dword [L(88)], -1
    jne .alone
    mov ecx, [bl_stmt]
    call par_find
    test rax, rax
    jz .alone
    cmp dword [rax + PE_STATE], 2
    je .split
    cmp dword [rax + PE_STATE], 1
    jne .alone
    ; belum diputusin: dibangun biasa dulu, sambil dicatet nodenya dari mana sampai mana
    mov ecx, [ir_top]
    cmp ecx, [rax + PE_IR0]
    jae .from_ok
    mov [rax + PE_IR0], ecx
.from_ok:
    sub rax, [par_tab]
    mov [L(156)], eax
    mov dword [fc_arm], 32
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8d, r15d
    call b_loop
    mov eax, [L(156)]
    add rax, [par_tab]
    mov ecx, [ir_top]
    cmp ecx, [rax + PE_IR1]
    jbe .ret
    mov [rax + PE_IR1], ecx
    jmp .ret
.split:
    mov [par_ent], rax
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8d, r15d
    call par_loop
    jmp .ret
.alone:
%endif
    ; putaran pertamanya dipisah?
    cmp dword [kp_any], 0
    je .whole
    mov eax, [L(48)]
    and eax, ~32
    or eax, [L(160)]
    or eax, [L(80)]
    or eax, [L(96)]
    or eax, [sweep]
    test eax, eax
    jnz .whole
    call kp_at
    test rax, rax
    jz .whole
    cmp dword [rax + PT_CNT], 1
    jne .whole
    cmp dword [rax + PT_LO], 1
    je .peel
.whole:
    ; putarannya dikit, isinya loop kecil-kecil: dibuka semua?
    mov eax, [L(200)]
    or eax, [ln_on]
    or eax, [hd_n]
    or eax, [bu_on]
    test eax, eax
    jnz .closed
    cmp r14d, -1
    je .closed
    ND rax, r15d
    mov ecx, [rax + N_LO]
    cmp ecx, [rax + N_HI]
    jne .closed
    cmp ecx, 2
    jl .closed
    cmp ecx, BU_TRIP
    jg .closed
    ND rcx, [rg_cur]
    cmp dword [rcx + RG_DEP], 0
    je .closed
    mov ecx, [L(0)]
    mov edx, [L(4)]
    call bu_scan
    test eax, eax
    jz .closed
    call bu_at
    test rax, rax
    jz .closed
    cmp dword [rax + PT_LO], 2
    jne .full
.closed:
    ; udah diputusin mau diapain?
    mov r13d, 1
    xor ebx, ebx
    cmp dword [sweep], 0
    jne .plain
    cmp dword [L(48)], 2
    je .plain
    mov ecx, [bl_stmt]
    mov edx, -1
    call pt_get
    mov rbx, rax
    test rbx, rbx
    jz .plain
    cmp dword [rbx + PT_CNT], 0
    je .plain
    mov eax, [rbx + PT_SAFE]
    cmp eax, 1
    je .two
    ja .while
    mov r13d, [rbx + PT_LO]
    cmp r13d, 1
    ja .unroll
    xor ebx, ebx
.plain:
    call .set
    mov [lc_plan], rbx
    mov dword [lc_step], 1
    mov [lc_count], r15d
    mov ecx, r15d
    add rcx, [ir]
    mov eax, [rcx + N_HI]
    mov [lc_hi], eax
    mov ecx, 1
    call mk_const
    mov [lc_start], eax
    MK O_ADD, r15d, eax, 0
    mov [lc_end], eax
    call loop_core
    jmp .ret

    ; dihitung di sini, terus loopnya dibangun kayak biasa. loop yang ga jalan sama sekali ga boleh manggil juga
.once:
    mov [L(176)], eax
    mov eax, [ko_cand]
    mov [L(180)], eax
    mov eax, [ko_cand + 4]
    mov [L(184)], eax
    mov eax, [ko_cand + 8]
    mov [L(188)], eax
    mov eax, [ko_cand + 12]
    mov [L(192)], eax
    mov eax, [ko_n]
    mov [L(196)], eax
    call .sure
    xor r13d, r13d
.on_l:
    lea rax, [L(180)]
    mov ecx, [rax + r13 * 4]
    call b_expr
    lea rdx, [L(180)]
    mov ecx, [rdx + r13 * 4]
    mov edx, [ko_n]
    inc dword [ko_n]
    lea r8, [ko_tab]
    mov [r8 + rdx * 8], ecx
    mov [r8 + rdx * 8 + 4], eax
    inc r13d
    cmp r13d, [L(176)]
    jb .on_l
    mov eax, [L(48)]
    or eax, [L(172)]
    or eax, 64
    mov [fc_arm], eax
    mov ecx, [L(112)]
    mov edx, [L(4)]
    mov r8d, r15d
    call b_loop
    mov eax, [L(196)]
    mov [ko_n], eax
.sure_end:
    cmp dword [L(168)], 0
    je .ret
    call b_else
    call b_endif
    jmp .ret
; loopnya dibungkus if kalo belum tentu jalan sama sekali
.sure:
    mov dword [L(168) + 8], 0
    cmp dword [L(92) + 8], 0
    jne .su_r
    ND rax, r15d
    cmp dword [rax + N_LO], 1
    jge .su_r
    mov ecx, 1
    call mk_const
    MK O_CMP, r15d, eax, 0, C_GE
    mov ecx, eax
    mov edx, edi
    mov r8d, esi
    call b_if
    inc dword [L(168) + 8]
    mov ecx, r15d
    mov edx, 1
    mov r8d, INT_MAX
    call mk_pi_range
    mov r15d, eax
.su_r:
    ret

.held:
    call .sure
    call hd_open
    mov eax, [L(48)]
    or eax, [L(172)]
    or eax, 128
    mov [fc_arm], eax
    mov ecx, [L(112)]
    mov edx, [L(4)]
    mov r8d, r15d
    call b_loop
    call hd_shut
    jmp .sure_end

.full:
    mov eax, [bl_path]
    mov [L(176)], eax
    ND rax, r15d
    mov eax, [rax + N_LO]
    mov [L(180)], eax
    mov dword [bu_on], 1
    mov dword [bu_hot], 1
    mov dword [bu_sum], 0
    mov dword [bu_bad], 0
    xor r13d, r13d
.fu_l:
    imul eax, [L(176)], 0x9E3779B1
    lea ecx, [r13d + 1]
    imul ecx, ecx, 0x2C1B3C6D
    add eax, ecx
    mov [bl_path], eax
    test r13d, r13d
    jz .fu_first
    mov ecx, r13d
    call mk_const
    mov [b_shift], eax
.fu_first:
    mov ecx, 1
    call mk_const
    mov r8d, eax
    mov dword [fc_arm], 4
    mov ecx, [L(0)]
    mov edx, [L(4)]
    call b_loop
    inc r13d
    cmp r13d, [L(180)]
    jb .fu_l
    mov eax, [L(176)]
    mov [bl_path], eax
    mov dword [bu_on], 0
    cmp dword [bu_bad], 0
    je .ret
    call bu_at
    test rax, rax
    jz .ret
    mov dword [rax + PT_LO], 2
    mov dword [rax + PT_CNT], 1
    mov dword [pl_new], 1
    jmp .ret

.peel:
    mov r13d, [bl_path]
    call .sure
    imul eax, r13d, 0x9E3779B1
    add eax, 0x7A3B19C5
    mov [bl_path], eax
    mov ecx, 1
    call mk_const
    mov r8d, eax
    mov dword [fc_arm], 4
    mov ecx, [L(0)]
    mov edx, [L(4)]
    call b_loop
    ; sisanya: counternya tetep mulai dari 1, variabelnya yang digeser satu
    mov ecx, -1
    call mk_const
    MK O_ADD, r15d, eax, 0
    mov r15d, eax
    imul eax, r13d, 0x9E3779B1
    add eax, 0x36D1E6AB
    mov [bl_path], eax
    mov ecx, 1
    call mk_const
    mov [b_shift], eax
    mov dword [fc_arm], 4
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8d, r15d
    call b_loop
    mov [bl_path], r13d
    jmp .sure_end

.endless:
    ; while selalu tanpa counter. dianggap ga bakal lewat INT_MAX putaran dulu, loop_core yang buktiin
    mov dword [L(92)], 2
    xor ebx, ebx
    cmp dword [sweep], 0
    jne .w_plain
    mov ecx, [bl_stmt]
    mov edx, -1
    call pt_get
    mov rbx, rax
    test rbx, rbx
    jz .w_plain
    cmp dword [rbx + PT_CNT], 0
    jne .e_known
    mov dword [rbx + PT_CNT], 1
    mov dword [rbx + PT_LO], 1
    mov dword [rbx + PT_HI], 0
    mov dword [rbx + PT_SAFE], 2
.e_known:
    cmp dword [rbx + PT_SAFE], 3
    je .while
    dec dword [L(92)]
    jmp .while

.trip:
    mov r13d, [bl_path]
    mov eax, [L(0)]
    mov [L(100)], eax
    mov dword [L(104)], 0
    mov eax, [tr_from]
    mov [L(0)], eax
    mov eax, [tr_blk]
    mov [L(80)], eax
    mov ecx, [tr_c0]
    ND rax, ecx
    cmp byte [rax + N_OP], O_CONST
    jne .t_guard
    cmp dword [rax + N_LO], 0
    jne .ret
    jmp .t_go
.t_guard:
    mov edx, edi
    mov r8d, esi
    call b_if
    mov edx, IFH_NO
    call if_hint
    call b_else
    inc dword [L(104)]
.t_go:
    cmp dword [tr_need], 0
    je .t_one
    ; while yang jumlah putarannya baru ketauan muat pas jalan: dicek dulu. ga muat = versi tanpa counter
    call tr_guard
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    je .t_known
    mov ecx, eax
    mov edx, edi
    mov r8d, esi
    call b_if
    mov edx, IFH_YES
    call if_hint
    call .t_loop
    call b_else
    call .t_cold
    call b_endif
    jmp .t_done
.t_known:
    cmp dword [rcx + N_LO], 0
    jne .t_one
    call .t_cold
    jmp .t_done
.t_one:
    call .t_loop
.t_done:
    cmp dword [L(104)], 0
    je .t_r
    call b_endif
.t_r:
    mov [bl_path], r13d
    jmp .ret
.t_cold:
    push rax
    imul eax, r13d, 0x9E3779B1
    add eax, 0x2545F491
    mov [bl_path], eax
    mov eax, 1
    mov [b_cold], eax
    add [wh_cold], eax
    mov ecx, [L(100) + 16]
    mov edx, [L(4) + 16]
    mov r8d, r15d
    call b_loop
    dec dword [wh_cold]
    pop rax
    ret
.t_loop:
    call tr_trip
    mov r8d, eax
    ; ditambah angka bulet doang ga cukup: dikali di b_call bisa balik lagi ke kunci yang lama
    imul eax, r13d, 0x9E3779B1
    add eax, 0x5F356495
    mov [bl_path], eax
    mov dword [fc_arm], 4
    mov eax, [L(80) + 8]
    mov [b_trip], eax
    mov ecx, [L(0) + 8]
    mov edx, [L(4) + 8]
    jmp b_loop

.while:
    ; terakhir kali udah kebukti, dan ga ada tebakan yang meleset: badannya boleh disalin dua kali
    mov eax, [rbx + PT_HI]
    inc eax
    cmp eax, [pl_no]
    jne .w_plain
    cmp dword [ln_on], 0
    jne .w_plain
    cmp dword [pl_good], 0
    je .w_plain
    cmp dword [rbx + PT_LO], 2
    je .w_gcd
    call .seek_at
    test rax, rax
    jz .w_twice
    cmp dword [rax + PT_CNT], 1
    je .w_plain
    cmp dword [rax + PT_CNT], 3
    jne .w_twice
    mov dword [rax + PT_CNT], 1
    call .seeds
    jmp .w_plain
.w_twice:
    mov dword [rbx + PT_CNT], 2
    jmp .w_plain
.w_gcd:
    mov dword [rbx + PT_LO], 3      ; fpb: malah ga usah pakai loop
.w_plain:
    ; nyari doang sambil bagi-bagi (n % j): dicek selebar simd dulu, abis itu while biasanya ngelanjutin
    ; dari putaran yang kena
    test rbx, rbx
    jz .w_scalar
    cmp dword [L(96)], 0
    jne .w_scalar
    test dword [L(48)], 16
    jnz .w_scalar
    cmp dword [ln_on], 0
    jne .w_scalar
    call .seek_at
    test rax, rax
    jz .w_scalar
    cmp dword [rax + PT_CNT], 1
    jne .w_scalar
    mov r13, rax
    mov eax, 3
    call .seek_in
    test rax, rax
    jz .w_scalar
    cmp dword [rax + PT_CNT], 0
    je .w_seek
    cmp dword [rax + PT_LO], 1
    ja .w_seek
    ; ternyata ga bisa
    mov dword [r13 + PT_CNT], 2
    jmp .w_scalar
.w_seek:
    ; yang langsung berenti ga usah nyiapin simd
    mov dword [L(116)], 0
    mov ecx, [L(0)]
    STMT rax, ecx
    cmp word [rax + S_KIND], SK_IF
    jne .s_go
    mov edx, [rax + S_PIECES]
    xor r9d, r9d
    cmp word [rax + S_MODE], 0
    je .s_brk
    ; isinya semua di dalam if-nya
    cmp edx, [L(4)]
    jne .s_go
    mov r9d, 0x80000000
    jmp .s_cond
.s_brk:
    lea r8d, [ecx + 2]
    cmp edx, r8d
    jne .s_go
    cmp word [rax + S_SIZE + S_KIND], SK_BREAK
    jne .s_go
    cmp word [rax + S_SIZE + S_MODE], 0
    jne .s_go
.s_cond:
    mov eax, [rax + S_PARTS]
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    or ecx, r9d
    mov edx, [L(0)]
    call wh_cond
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .s_guard
    cmp dword [rcx + N_LO], 0
    jne .ret
    jmp .s_go
.s_guard:
    mov ecx, eax
    mov edx, edi
    mov r8d, esi
    call b_if
    mov edx, IFH_NO
    call if_hint
    call b_else
    inc dword [L(116)]
.s_go:
    mov r13d, [bl_path]
    lea eax, [r13 + r13 * 4 + 3]
    mov [bl_path], eax
    mov ecx, SEEK_MAX
    call mk_const
    mov r8d, eax
    mov dword [fc_arm], 4 | 8
    mov ecx, [L(0)]
    mov edx, [L(4)]
    call b_loop
    mov [bl_path], r13d
    mov dword [fc_arm], 4 | 16
    mov ecx, [L(112)]
    mov edx, [L(4)]
    mov r8d, r15d
    call b_loop
    cmp dword [L(116)], 0
    je .ret
    call b_endif
    jmp .ret
; keputusan pencariannya -> rax (0 = tabelnya penuh). PT_CNT: 3 = kayaknya bisa, 1 = jadi, 2 = ga bisa
.seek_at:
    mov eax, 4
; entri keputusan di jalur anak ke-eax
.seek_in:
    push qword [bl_path]
    mov ecx, [bl_path]
    lea ecx, [rcx + rcx * 4]
    add ecx, eax
    mov [bl_path], ecx
    mov ecx, [bl_stmt]
    mov edx, -1
    call pt_get
    pop rcx
    mov [bl_path], ecx
    ret
; yang udah kebukti di while-nya (naik berapa, jangkauannya) disalin buat pencariannya
.seeds:
    mov r13d, [bl_path]
    mov dword [L(120) + 8], 0
.sd_l:
    mov ecx, [L(120) + 8]
    cmp ecx, edi
    jae .sd_r
    inc dword [L(120) + 8]
    mov eax, esi
    add rax, [ir]
    mov edx, [rax + rcx * 4]
    mov [L(124) + 8], edx
    mov eax, r13d
    call .sd_at
    test rax, rax
    jz .sd_l
    mov ecx, [rax + PT_SAFE]
    mov [L(128) + 8], ecx
    lea eax, [r13 + r13 * 4 + 1]
    mov edx, [L(124) + 8]
    call .sd_at
    test rax, rax
    jz .sd_n
    mov ecx, [rax + PT_LO]
    mov [L(132) + 8], ecx
    mov ecx, [rax + PT_HI]
    mov [L(136) + 8], ecx
    lea eax, [r13 + r13 * 4 + 3]
    call .seed
    ; bentuk simdnya punya jalur sendiri
    mov eax, [bl_path]
    lea eax, [rax + rax * 4 + 1]
    call .seed
.sd_n:
    mov [bl_path], r13d
    jmp .sd_l
.sd_r:
    ret
.seed:
    mov edx, [L(124) + 16]
    call .sd_at
    test rax, rax
    jz .sd_r
    mov ecx, [L(128) + 16]
    mov [rax + PT_SAFE], ecx
    mov ecx, [L(132) + 16]
    mov [rax + PT_LO], ecx
    mov ecx, [L(136) + 16]
    mov [rax + PT_HI], ecx
    ret
.sd_at:
    mov [bl_path], eax
    mov ecx, [bl_stmt]
    jmp pt_get
.w_scalar:
    ; ga pakai counter: kondisi keluarnya dicek dulu sekali, sisanya di ujung putaran. di sana variabelnya
    ; udah beda, jadi yang diisi loopnya dicap dulu
    inc dword [stamp]
    mov eax, [stamp]
    mov [cc_mod], eax
    mov r8, [v_mark]
    mov ecx, edi
    mov rdx, [ir]
    add rdx, rsi
.w_mark:
    dec ecx
    js .w_marked
    mov r9d, [rdx + rcx * 4]
    mov [r8 + r9 * 4], eax
    jmp .w_mark
.w_marked:
    mov ecx, [L(0)]
    mov edx, [L(4)]
    call wh_form
    mov dword [cc_mod], 0
    mov [L(8)], eax
    test eax, eax
    jnz .w_first
    ; kondisinya ga bisa dipindah ke ujung: if-nya tetep di badan, baliknya langsung lompat
    mov dword [L(92)], 2
    call .set
    call .w_loop
    jmp .ret
.w_first:
    mov ecx, eax
    mov edx, [L(0)]
    call wh_cond
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .w_guard
    cmp dword [rcx + N_LO], 0
    jne .ret
    call .set
    call .w_loop
    jmp .ret
.w_guard:
    mov ecx, eax
    mov edx, edi
    mov r8d, esi
    call b_if
    mov edx, IFH_NO
    call if_hint
    call b_else
    call .set
    call .w_loop
    call b_endif
    jmp .ret

.two:
    ; dua versi: tanpa cek batas array, sama yang biasa. kondisinya diisi sambil jalan
    mov r13d, [bl_path]
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8d, r15d
    call pile_plan
    call .hold
    mov [L(8)], edx
    mov ecx, edx
    mov edx, edi
    mov r8d, esi
    call b_if
    mov edx, IFH_YES
    call if_hint
    mov ebx, [rax + CF_MARK]
    mov [fc_if], ebx
    mov [tx_if], ebx
    mov eax, [rg_cur]
    mov [fc_rg], eax
    mov [fc_n], r15d
    xor eax, eax
    mov [fc_cond], eax
    mov [fc_cnt], eax
    cmp [pile_n], eax
    je .two_go
    mov eax, [pile_cnd]
    test eax, eax
    jz .two_pile
    mov [fc_cond], eax
    mov [fc_list], eax
    inc dword [fc_cnt]
.two_pile:
    call pile_open
.two_go:
    mov eax, 1
    call .version
    call pile_close
    mov eax, [fc_cond]
    test eax, eax
    jz .no_cond
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    je .no_cond
    ND rcx, ebx
    mov [rcx + N_A], eax
    ND rcx, [L(8)]
    call nd_unlink
.no_cond:
    xor eax, eax
    mov [fc_if], eax
    mov [fc_phi], eax
    call b_else
    mov eax, 2
    call .version
    mov dword [tx_if], 0
    call b_endif
    mov [bl_path], r13d
    jmp .ret

.unroll:
    ; n / U putaran isi U salinan (atau U lajur simd), sisanya n % U putaran biasa
    mov eax, [rbx + PT_HI]
    mov ecx, eax
    and eax, 0xFF
    mov [L(32)], eax
    shr ecx, 8
    mov eax, ecx
    and ecx, 3
    mov [L(52)], ecx
    shr eax, 2
    mov ecx, eax
    shr ecx, PH_REDO - 10
    mov [L(144)], ecx
    and eax, 0xFF
    mov [L(56)], eax
    mov eax, [rbx + PT_CNT]
    mov [L(36)], eax
    mov [L(40)], rbx
    mov ebx, [bl_path]
    lea eax, [rbx + rbx * 4 + 1]
    mov [bl_path], eax
    ; putarannya bisa minus? dijadiin 0 dulu, bagi-baginya jadi geseran doang
    ND rcx, r15d
    cmp dword [rcx + N_LO], 0
    jge .u_pos
    xor ecx, ecx
    call mk_const
    mov [L(20)], eax
    MK O_CMP, r15d, eax, 0, C_GT
    MK O_SEL, eax, r15d, [L(20)]
    ND rcx, r15d
    mov r8d, [rcx + N_HI]
    mov ecx, eax
    xor edx, edx
    call mk_pi_range
    mov r15d, eax
.u_pos:
    mov ecx, 1
    call mk_const
    mov [L(20)], eax
    mov [L(24)], eax
    cmp dword [L(52)], 2
    jae .search
    cmp dword [L(56)], 0
    je .parts
    ; simdnya cuma boleh kalo jarak antar aksesnya aman. sampai mana jalannya dititipin di variabel tambahan
    mov edx, eax
    mov ecx, dword [g_nvars]
    call var_write
    mov eax, esi
    add rax, [ir]
    mov ecx, dword [g_nvars]
    mov [rax + rdi * 4], ecx
    mov eax, [dr_if]
    mov [L(60)], eax
    mov eax, [dr_rg]
    mov [L(64)], eax
    mov eax, [dr_cond]
    mov [L(68)], eax
    mov eax, [dr_cnt]
    mov [L(72)], eax
    mov eax, [dr_n]
    mov [L(84)], eax
    call .hold
    mov [L(76)], edx
    mov ecx, edx
    lea edx, [edi + 1]
    mov r8d, esi
    call b_if
    mov edx, IFH_YES
    call if_hint
    mov eax, [rax + CF_MARK]
    mov [dr_if], eax
    mov eax, [rg_cur]
    mov [dr_rg], eax
    xor eax, eax
    mov [dr_cond], eax
    mov [dr_cnt], eax
    mov [dr_n], r15d
.parts:
    cmp dword [L(144)], 0
    jne .over
.parts_go:
    mov r8d, r15d
    mov edx, [L(36)]
    cmp edx, 1
    je .last
    ; simd dobel dulu, sisanya yang cukup buat satu simd belakangan
    imul r13d, edx
    call .part
    MK O_MOD, r15d, [L(8)], 0
    push rax
    push rax
    lea eax, [rbx + rbx * 4 + 3]
    mov [bl_path], eax
    mov eax, r13d
    xor edx, edx
    mov ecx, [L(36) + 16]
    div ecx
    mov r13d, eax
    pop r8
    pop r8
    mov edx, 1
.last:
    call .part
    ; avx2: sisanya masih cukup buat yang 16 byte?
    mov eax, r13d
    imul eax, [L(32)]
    cmp eax, 32
    jne .rest
    MK O_MOD, r15d, [L(8)], 0
    mov r8d, eax
    shr r13d, 1
    ND rcx, eax
    cmp [rcx + N_HI], r13d
    jl .rest
    lea eax, [rbx + rbx * 4 + 4]
    mov [bl_path], eax
    mov edx, 1
    call .part
.rest:
    lea eax, [rbx + rbx * 4 + 2]
    mov [bl_path], eax
    cmp dword [L(56)], 0
    jne .rejoin
    MK O_MOD, r15d, [L(8)], 0
    mov [L(12)], eax
    MK O_ADD, r15d, [L(20)], 0
    mov [L(28)], eax
.rest_go:
    call .set
    mov eax, [L(24)]
    mov [lc_start], eax
    mov eax, [L(28)]
    mov [lc_end], eax
    mov eax, [L(12)]
    mov [lc_count], eax
    mov dword [lc_step], 1
    mov ecx, r15d
    add rcx, [ir]
    mov eax, [rcx + N_HI]
    mov [lc_hi], eax
    call loop_core
    mov [bl_path], ebx
.ret:
    mov eax, [L(164)]
    mov [kp_path], eax
    ENDF
.rejoin:
    mov edx, [L(24)]
    mov ecx, dword [g_nvars]
    call var_write
    mov eax, [dr_cond]
    test eax, eax
    jz .no_dep
    ND rcx, [dr_if]
    mov [rcx + N_A], eax
    ND rcx, [L(76)]
    call nd_unlink
.no_dep:
    mov eax, [L(60)]
    mov [dr_if], eax
    mov eax, [L(64)]
    mov [dr_rg], eax
    mov eax, [L(68)]
    mov [dr_cond], eax
    mov eax, [L(72)]
    mov [dr_cnt], eax
    mov eax, [L(84)]
    mov [dr_n], eax
    call b_else
    call b_endif
    call .stopped
    xor edx, edx
    call .left
    jmp .rest_go
    ; sisanya ga usah satu-satu: satu simd lagi yang ujungnya pas di putaran terakhir. depannya numpuk ke putaran
    ; yang udah jalan, ga apa-apa soalnya hasilnya pasti sama
.over:
    mov ecx, r13d
    call mk_const
    MK O_MOD, r15d, eax, 0
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .o_some
    cmp dword [rcx + N_LO], 2       ; tinggal satu dua putaran: satu-satu aja
    jbe .parts_go
.o_some:
    MK O_ADD, r15d, [L(20)], 0
    mov [L(28)], eax
    mov dword [L(148)], 0
    call .o_fits
    jz .parts_go
    js .o_main
    inc dword [L(148)]
.o_main:
    ND rcx, r15d
    mov r8d, [rcx + N_HI]
    mov edx, r13d
    mov ecx, r15d
    call mk_pi_range
    mov [L(152)], eax
    mov r8d, eax
    mov edx, [L(36)]
    cmp edx, 1
    je .o_one
    imul r13d, edx
    call .part
    MK O_MOD, [L(152)], [L(8)], 0
    mov [L(152)], eax
    lea eax, [rbx + rbx * 4 + 3]
    mov [bl_path], eax
    mov eax, r13d
    xor edx, edx
    mov ecx, [L(36)]
    div ecx
    mov r13d, eax
    mov r8d, [L(152)]
    mov edx, 1
.o_one:
    call .part
    call .o_back
    cmp dword [L(148)], 0
    je .o_done
    call b_else
    ; dari sini belum ada yang jalan
    mov eax, [L(20)]
    mov [L(24)], eax
    ; ga nyampe satu simd penuh. avx2: yang 16 byte dulu, sama caranya
    mov eax, r13d
    imul eax, [L(32)]
    cmp eax, 32
    jne .o_rest
    shr r13d, 1
    call .o_fits
    jz .o_rest
    js .o_half
    inc dword [L(148)]
.o_half:
    lea ecx, [r13 + 1]
    call mk_const
    mov [L(152)], eax
    mov ecx, [L(20)]
    mov edx, eax
    mov r8d, [L(24)]
    mov r9d, 1
    call .o_vec
    mov eax, [L(152)]
    mov [L(24)], eax
    call .o_back
    cmp dword [L(148)], 2
    jne .o_close
    call b_else
.o_rest:
    lea eax, [rbx + rbx * 4 + 2]
    mov [bl_path], eax
    call .set
    mov eax, [L(20)]
    mov [lc_start], eax
    mov eax, [L(28)]
    mov [lc_end], eax
    mov dword [lc_step], 1
    lea r8d, [r13 - 1]
    mov [lc_hi], r8d
    ND rcx, r15d
    mov edx, [rcx + N_LO]
    mov ecx, r15d
    call mk_pi_range
    mov [lc_count], eax
    call loop_core
.o_close:
    call b_endif
    dec dword [L(148)]
    cmp dword [L(148)], 0
    jne .o_close
.o_done:
    mov [bl_path], ebx
    jmp .ret
; putarannya cukup buat r13d lajur? z = pasti engga, minus = pasti cukup, selain itu if-nya dibuka
.o_fits:
    mov ecx, r13d
    call mk_const
    MK O_CMP, r15d, eax, 0, C_GE
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    je .o_sure
    mov ecx, eax
    mov edx, edi
    mov r8d, esi
    call b_if
    mov eax, 1
    test eax, eax
    ret
.o_sure:
    mov eax, [rcx + N_LO]
    neg eax
    test eax, eax
    ret
; r13d putaran terakhir
.o_back:
    ND rcx, r15d
    mov r8d, [rcx + N_HI]
    mov edx, r13d
    mov ecx, r15d
    call mk_pi_range
    push rax
    lea ecx, [r13 - 1]
    call mk_const
    pop rcx
    MK O_SUB, ecx, eax, 0
    mov ecx, eax
    mov edx, [L(28) + 8]
    mov r8d, [L(24) + 8]
    xor r9d, r9d
; satu simd: putaran ecx sampai sebelum edx, variabelnya masih di putaran r8d. r9d = 1 kalo abis ini masih ada lagi
.o_vec:
    mov [L(124) + 8], r8d
    mov [L(128) + 8], r9d
    push rcx
    push rdx
    mov eax, [L(148) + 24]
    lea eax, [rax * 2 + r9]
    imul ecx, ebx, 0x9E3779B1
    lea eax, [rax + rcx + 0x3C6EF372]
    mov [bl_path], eax
    call .set2
    mov ecx, r13d
    call mk_const
    mov [lc_count], eax
    pop rax
    mov [lc_end], eax
    pop rax
    mov [lc_start], eax
    mov eax, [L(124) + 8]
    mov [lc_base], eax
    mov eax, [L(128) + 8]
    mov [lc_more], eax
    mov [lc_vf], r13d
    mov eax, 1
    mov [lc_over], eax
    mov [lc_step], eax
    mov [lc_wide], eax
    mov eax, [L(32) + 8]
    mov [lc_vec], eax
    mov rax, [L(40) + 8]
    mov [lc_plan], rax
    ND rcx, r15d
    mov eax, [rcx + N_HI]
    mov [lc_hi], eax
    jmp loop_core
; if sementara: kondisinya diisi belakangan -> rax / edx
.hold:
    mov ecx, O_CMP
    call nd_new
    mov [rax + N_A], r15d
    mov [rax + N_B], r15d
    mov dword [rax + N_LO], 0
    mov dword [rax + N_HI], 1
    ret
; loop biasanya ngelanjutin dari sini
.stopped:
    mov ecx, dword [g_nvars]
    call var_read
    mov [L(24) + 8], eax
    xor ecx, ecx
    call mk_const
    mov edx, eax
    mov ecx, dword [g_nvars]
    jmp var_write
; sisa putarannya, paling dikit edx
.left:
    push rdx
    MK O_ADD, r15d, [L(20) + 16], 0
    mov [L(28) + 16], eax
    MK O_SUB, eax, [L(24) + 16], 0
    ND rcx, r15d
    mov r8d, [rcx + N_HI]
    mov ecx, eax
    pop rdx
    call mk_pi_range
    mov [L(12) + 8], eax
    ret
.search:
    ; dicek selebar simd dulu sampai ada yang kena. sisanya, paling dikit satu putaran, versi biasa.
    ; berentinya di mana dititipin di satu variabel tambahan (nomornya persis sesudah variabel terakhir)
    mov edx, eax
    mov ecx, dword [g_nvars]
    call var_write
    mov eax, esi
    add rax, [ir]
    mov ecx, dword [g_nvars]
    mov [rax + rdi * 4], ecx
    mov ecx, r13d
    call mk_const
    mov [L(8)], eax
    cmp dword [L(52)], 3
    jne .s_some
    ; yang dijalarin boleh jalan sampai abis
    MK O_DIV, r15d, eax, 0
    jmp .s_mul
.s_some:
    mov eax, r15d
    ND rcx, r15d
    cmp dword [rcx + N_LO], 1
    jge .s_min
    MK O_CMP, r15d, [L(20)], 0, C_GT
    MK O_SEL, eax, r15d, [L(20)]
.s_min:
    mov edx, eax
    MK O_SUB, edx, [L(20)], 0
    MK O_DIV, eax, [L(8)], 0
.s_mul:
    MK O_MUL, eax, [L(8)], 0
    mov [L(16)], eax
    MK O_ADD, eax, [L(20)], 0
    mov [L(28)], eax
    call .set
    inc dword [lc_n]
    mov eax, [L(24)]
    mov [lc_start], eax
    mov eax, [L(28)]
    mov [lc_end], eax
    mov eax, [L(16)]
    mov [lc_count], eax
    mov eax, [L(32)]
    mov [lc_vec], eax
    mov eax, 1
    mov [lc_step], eax
    mov [lc_wide], eax
    mov [lc_more], eax
    mov eax, [L(52)]
    mov [lc_lane], eax
    mov [lc_vf], r13d
    mov rax, [L(40)]
    mov [lc_plan], rax
    ND rcx, r15d
    mov eax, [rcx + N_HI]
    mov [lc_hi], eax
    call loop_core
    lea eax, [rbx + rbx * 4 + 2]
    mov [bl_path], eax
    call .stopped
    cmp dword [L(52)], 3
    jne .s_found
    ; ga ada yang dicek: pasti sampai abis
    xor edx, edx
    cmp dword [sc_br], 0
    jne .s_rest
    mov eax, [L(28)]
    mov [L(24)], eax
    jmp .s_rest
.s_found:
    test dword [L(48)], 8
    jz .s_left
    mov [bl_path], ebx
    jmp .ret
.s_left:
    ND rcx, r15d
    mov edx, [rcx + N_LO]
    cmp edx, 1
    jle .s_rest
    mov edx, 1
.s_rest:
    call .left
    jmp .rest_go
; .set udah dipanggil
.w_loop:
%ifndef CPU_ARM64
    test rbx, rbx
    jz .w_plain_loop
    cmp dword [rbx + PT_CNT], 2
    jne .w_plain_loop
    mov eax, [rbx + PT_LO]
    test eax, 2
    jz .w_plain_loop
    mov [ws_want], eax
    ND rax, r15d
    mov eax, [rax + N_LO]
    mov [ws_cnt], eax
    mov ecx, [L(8) + 8]
    mov edx, [L(0) + 8]
    mov r8d, [L(4) + 8]
    mov eax, esi
    add rax, [ir]
    mov r9d, [rax]
    call wh_find
    test eax, eax
    jnz .w_found
.w_plain_loop:
%endif
    ; tebakan jangkauan dari bentuk biasanya kegedean, mulai dari awal lagi
    mov eax, [bl_path]
    push rax
    push rax
    lea eax, [rax + rax * 4 + 1]
    mov [bl_path], eax
    ; badannya sesudah 'if ..: break', atau isi if yang ditandain
    xor ecx, ecx
    mov eax, [L(8) + 24]
    mov [lc_while], eax
    test eax, eax
    jz .w_from
    mov ecx, 2
    test eax, eax
    jns .w_from
    dec ecx
.w_from:
    add [lc_from], ecx
    mov eax, [L(92) + 24]
    mov [lc_inf], eax
    cmp dword [L(96) + 24], 0
    jne .w_cold
    mov [lc_learn], eax
.w_cold:
    mov eax, [rsp]
    mov [lc_outer], eax
    mov [lc_plan], rbx
    mov eax, 1
    test rbx, rbx
    jz .w_step
    mov eax, [rbx + PT_CNT]
.w_step:
    mov [lc_step], eax
    mov [lc_count], r15d
    ND rcx, r15d
    mov eax, [rcx + N_HI]
    mov [lc_hi], eax
    mov ecx, 1
    call mk_const
    mov [lc_start], eax
    MK O_ADD, r15d, eax, 0
    mov [lc_end], eax
    call loop_core
    pop rax
    pop rax
    mov [bl_path], eax
.w_found:
    ret
; versi eax
.version:
    push rax
    mov [fc_arm], eax
    mov ecx, [L(160) + 16]
    mov [b_shift], ecx
%ifdef PAR
    mov ecx, [L(156) + 16]
    mov [par_base], ecx
%endif
    mov ecx, [L(80) + 16]
    mov [b_trip], ecx
    lea ecx, [r13 + r13 * 4]
    add ecx, eax
    mov [bl_path], ecx
    mov ecx, [L(0) + 16]
    mov edx, [L(4) + 16]
    mov r8d, r15d
    call b_loop
    pop rax
    ret
; r8d putaran (node) dibagi per r13d, mulai dari counter L(24). edx = salinan badan simdnya
.part:
    push rdx
    push r8
    mov ecx, r13d
    call mk_const
    mov [L(8) + 24], eax
    pop rcx
    push rcx
    MK O_DIV, ecx, eax, 0
    mov [L(12) + 24], eax
    MK O_MUL, eax, [L(8) + 24], 0
    mov [L(16) + 24], eax
    call .set2
    mov dword [lc_more], 1
    mov eax, [L(24) + 24]
    mov [lc_start], eax
    MK O_ADD, [L(16) + 24], eax, 0
    mov [L(24) + 24], eax
    mov [lc_end], eax
    pop rdx
    pop rdx
    mov [lc_wide], edx
    mov eax, r13d
    cmp edx, 1
    je .one
    mov ecx, edx
    xor edx, edx
    div ecx
.one:
    mov [lc_vf], eax
    mov eax, [L(12) + 8]
    mov [lc_count], eax
    mov [lc_step], r13d
    mov ecx, r15d
    add rcx, [ir]
    mov eax, [rcx + N_HI]
    sub eax, r13d
    inc eax
    cmp dword [L(32) + 8], 0
    je .main
    ; simd: dibangun kayak loop biasa n / U * U putaran, diubahnya belakangan
    mov eax, [L(16) + 8]
    mov [lc_count], eax
    mov dword [lc_step], 1
    mov eax, [L(32) + 8]
    mov [lc_vec], eax
    mov eax, [L(52) + 8]
    mov [lc_lane], eax
    mov eax, [L(56) + 8]
    mov [lc_dep], eax
    mov rax, [L(40) + 8]
    mov [lc_plan], rax
    mov eax, [rcx + N_HI]
.main:
    mov [lc_hi], eax
    jmp loop_core
.set2:
    mov ecx, [L(160) + 32]
    mov [lc_shift], ecx
%ifdef PAR
    mov ecx, [L(156) + 32]
    mov [lc_add], ecx
%endif
    mov ecx, [L(88) + 32]
    mov [lc_mem], ecx
    mov ecx, [L(80) + 32]
    mov [lc_trip], ecx
    mov ecx, [L(0) + 32]
    mov edx, [L(4) + 32]
    mov eax, [L(48) + 32]
    jmp .set_go
.set:
    mov ecx, [L(160) + 8]
    mov [lc_shift], ecx
%ifdef PAR
    mov ecx, [L(156) + 8]
    mov [lc_add], ecx
%endif
    mov ecx, [L(88) + 8]
    mov [lc_mem], ecx
    mov ecx, [L(80) + 8]
    mov [lc_trip], ecx
    mov ecx, [L(0) + 8]
    mov edx, [L(4) + 8]
    mov eax, [L(48) + 8]
.set_go:
    mov [lc_from], ecx
    mov [lc_to], edx
    mov ecx, eax
    and ecx, 8
    mov [lc_seek], ecx
    mov ecx, eax
    shr ecx, 1
    and ecx, 1
    mov [lc_slow], ecx
    and eax, 1
    mov [lc_fast], eax
    mov [lc_var], r14d
    mov [lc_slots], esi
    mov [lc_n], edi
    xor eax, eax
    mov [lc_plan], rax
    mov [lc_vec], eax
    mov [lc_lane], eax
    mov [lc_dep], eax
    mov [lc_more], eax
    mov [lc_while], eax
    mov [lc_inf], eax
    mov [lc_learn], eax
    mov [lc_base], eax
    mov [lc_over], eax
%ifdef PAR
    ; ini baru sepotong: sesudahnya masih ada putaran lain
    cmp [lc_add], eax
    je .set_r
    inc dword [lc_more]
.set_r:
%endif
    ret

; while vx_mark..vx_end isinya cuma ngitung, terus ada yang dibagi angka yang ga tetap? eax = 1 kalo iya
FUNC sr_good
    xor edi, edi
    mov esi, [vx_mark]
.l:
    call vstep
    je .done
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_DIV
    je .div
    cmp eax, O_MOD
    je .div
    cmp eax, O_LOOP
    je .no
    cmp eax, O_INPUT
    je .no
    cmp eax, O_STREQ
    je .no
    cmp eax, O_BR
    jbe .l
.no:
    xor edi, edi
    jmp .done
.div:
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    je .l
    ; pembaginya bisa nol: errornya harus di putaran yang bener
    cmp dword [rcx + N_LO], 1
    jl .no
    inc edi
    jmp .l
.done:
    mov eax, edi
    test eax, eax
    jz .r
    mov eax, 1
.r:
    ENDF

; if yang barusan dibuka (frame rax) hampir pasti benar / salah: edx = IFH_*
if_hint:
    ND rcx, [rax + CF_MARK]
    mov [rcx + N_AUX], dx
    ret

; satu loop beneran, isinya dari lc_*
FUNC loop_core, 224
    mov eax, [lc_shift]
    mov [L(192)], eax
    mov eax, [lc_slow]
    mov [L(196)], eax
    mov eax, [lc_inf]
    mov [L(160)], eax
    mov eax, [lc_learn]
    mov [L(164)], eax
    mov eax, [lc_outer]
    mov [L(168)], eax
    mov eax, [lc_seek]
    mov [L(172)], eax
    mov eax, [lc_mem]
    mov [L(144)], eax
    mov eax, [lc_trip]
    mov [L(136)], eax
    mov eax, [lc_more]
    mov [L(128)], eax
    mov eax, [lc_dep]
    mov [L(132)], eax
    mov eax, [lc_from]
    mov [L(0)], eax
    mov eax, [lc_to]
    mov [L(4)], eax
    mov eax, [lc_slots]
    mov [L(8)], eax
    mov eax, [lc_n]
    mov [L(12)], eax
    mov eax, [lc_end]
    mov [L(20)], eax
    mov eax, [lc_step]
    mov [L(60)], eax
    mov eax, [lc_start]
    mov [L(64)], eax
    mov ecx, [lc_base]
    test ecx, ecx
    jz .based
    mov eax, ecx
.based:
    mov [L(176)], eax
    mov eax, [lc_over]
    mov [L(180)], eax
%ifdef PAR
    mov eax, [lc_add]
    mov [L(184)], eax
%endif
    mov eax, [lc_hi]
    mov [L(68)], eax
    mov rax, [lc_plan]
    mov [L(72)], rax
    mov eax, [lc_vec]
    mov [L(92)], eax
    mov eax, [lc_wide]
    mov [L(100)], eax
    mov eax, [lc_vf]
    mov [L(116)], eax
    mov eax, [lc_fast]
    mov [L(108)], eax
    mov dword [L(96)], 0
    mov dword [L(112)], 0
    mov dword [L(156)], 0
    mov eax, [lc_while]
    mov [L(120)], eax
    ; if-nya persis sebelum badannya (sama break-nya kalo ada)
    shr eax, 31
    add eax, [lc_from]
    sub eax, 2
    mov [L(152)], eax
    mov eax, [lc_lane]
    xor ecx, ecx
    cmp eax, 3
    jne .lanes
    xor eax, eax
    inc ecx
.lanes:
    mov [L(124)], eax
    mov [L(200)], ecx               ; 1 = nilainya dijalarin (jalar.asm)
    mov dword [L(204)], 0           ; 1 = barusan diputusin di sini
    mov eax, [bl_stmt]
    mov [L(80)], eax
    ; simd, atau belum diputusin
    mov eax, [ifj_all]
    mov [L(148)], eax
    mov ecx, [ifj_vec]
    mov [L(212)], ecx
    or ecx, [lc_vec]
    mov [ifj_vec], ecx
    or eax, [lc_vec]
    mov rcx, [lc_plan]
    test rcx, rcx
    jz .known
    cmp dword [rcx + PT_CNT], 0
    jne .known
    inc eax
.known:
    mov [ifj_all], eax
    mov r15d, [lc_count]
    mov r14d, [lc_var]
    mov dword [L(16)], 0
    mov dword [L(140)], 0
    mov eax, r15d
    add rax, [ir]
    cmp dword [rax + N_HI], 1
    jl .ret
    cmp dword [rax + N_LO], 1
    jge .no_guard
    mov ecx, 1
    call mk_const
    MK O_CMP, r15d, eax, 0, C_GE
    mov ecx, eax
    mov edx, [L(12)]
    mov r8d, [L(8)]
    call b_if
    mov dword [L(16)], 1
    ; ga ada break sama jumlahnya ga mungkin minus: rumus yang ngikutin counter kepake juga kalo loopnya dilewat
    ND rax, r15d
    cmp dword [rax + N_LO], 0
    jl .guarded
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8d, SK_BREAK
    call has_jump
    xor eax, 1
    cmp dword [L(200)], 0
    jne .guard_mid
    cmp dword [L(124)], 2
    jne .guard_iv
.guard_mid:
    xor eax, eax                    ; nyari return, atau tebakannya meleset: bisa berenti di tengah juga
.guard_iv:
    mov [L(140)], eax
.guarded:
    mov ecx, r15d
    mov edx, 1
    mov r8d, INT_MAX
    call mk_pi_range
    mov r15d, eax
.no_guard:
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8d, SK_CONTINUE
    call has_jump
    mov [L(36)], eax
    ; cuma sekali: ga usah loop
    mov eax, r15d
    add rax, [ir]
    cmp dword [rax + N_HI], 1
    jne .real
    cmp dword [L(136)], 0
    jne .real
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8d, SK_BREAK
    call has_jump
    test eax, eax
    jnz .real
    mov eax, [L(64)]
    mov [L(32)], eax
    call .bodies
    mov dword [L(140)], 0
    jmp .close
.real:
    ; while paling luar yang belum tentu kelar: yang udah dicetak harus keliatan duluan. node-nya sendiri,
    ; soalnya konstanta simd yang dikeluarin dari loop harus ditaruh sesudahnya
    cmp dword [L(160)], 2
    jne .no_flush
    mov eax, [sweep]
    or eax, [fu_id]
    ND rcx, [rg_cur]
    or eax, [rcx + RG_DEP]
    test eax, eax
    jnz .no_flush
    mov ecx, O_FLUSH
    call nd_new
.no_flush:
    mov eax, [ver_no]
    mov [L(104)], eax
    mov ecx, 2
    mov edx, [L(12)]
    mov r8d, [L(8)]
    call cf_push
    mov rbx, rax
    mov ecx, O_LOOP
    call nd_new
    mov [rbx + CF_MARK], edx
    mov [rax + N_A], r15d
    mov ecx, [L(60)]
    mov [rax + N_D], ecx
    mov dword [rax + N_HI], 0
    ; 1 = ga ada counternya, + 2 = putarannya ga ada batesnya, + 4 = di ujungnya ga ada jalan keluar
    xor ecx, ecx
    cmp dword [L(120)], 0
    je .inf
    inc ecx
.inf:
    cmp dword [L(160)], 2
    jne .mark
    mov ecx, 3
    cmp dword [L(120)], 0
    jne .mark
    mov ecx, 7
.mark:
    mov [rax + N_AUX], cx
    mov ecx, edx
    xor edx, edx
    call rg_open
    ND rcx, eax
    mov eax, [L(0)]
    mov [rcx + RG_S0], eax
    mov eax, [L(4)]
    mov [rcx + RG_S1], eax
    ; phi buat tiap variabel yang berubah di dalam, sesudahnya nomor tebakan jangkauannya
    ; (yang ngikutin counter ga butuh phi: phi-nya 0, terus nilai di kepala putaran sama nilai awalnya)
    mov ecx, [rbx + CF_N]
    shl ecx, 4
    add ecx, 8
    call ir_bytes
    mov rdi, rax
    sub rax, [ir]
    mov [rbx + CF_PHI], eax
    ND rcx, [rbx + CF_MARK]
    mov edx, [rbx + CF_N]
    lea eax, [rax + rdx * 4]
    mov [rcx + N_LO], eax           ; tebakannya, buat ln_check
    xor esi, esi
.phis:
    cmp esi, [rbx + CF_N]
    jae .phis_done
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov ecx, [rax + rsi * 4]
    mov [L(24)], ecx
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    je .phi_var
    call mem_bump
    jmp .phi_next
.phi_var:
    movzx eax, word [rax + VR_TYPE]
    mov [L(28)], eax
    call .iv_slot
    jnz .phi_next
    mov ecx, [L(24)]
    mov rax, [cur]
    mov ecx, [rax + rcx * 4]
    call phi_head
    mov [rdx + N_D], esi
    mov [rdi + rsi * 4], eax
    cmp dword [L(28)], TY_BOOL
    jne .phi_int
    mov dword [rdx + N_LO], 0
    mov dword [rdx + N_HI], 1
    jmp .phi_set
.phi_int:
    mov ecx, [L(24)]
    cmp ecx, r14d
    je .phi_set
    mov [L(52)], rdx
    mov edx, ecx
    mov ecx, [L(80)]
    call pt_get
    test rax, rax
    jz .phi_none
    mov ecx, [rbx + CF_N]
    add ecx, esi
    mov rdx, rax
    sub rdx, [pt_tab]
    mov [rdi + rcx * 4], edx
    push rax
    mov rcx, rax
    mov rax, [cur]
    mov edx, [L(24) + 8]
    mov eax, [rax + rdx * 4]
    add rax, [ir]
    mov edx, [rax + N_LO]
    mov r8d, [rax + N_HI]
    call pt_union
    pop rcx
    mov rdx, [L(52)]
    mov eax, [rcx + PT_LO]
    mov [rdx + N_LO], eax
    mov r8d, [rcx + PT_HI]
    mov [rdx + N_HI], r8d
    cmp eax, r8d
    jne .phi_none
    ; ditebak konstan
    mov ecx, eax
    call mk_const
    jmp .phi_set
.phi_none:
    mov eax, [rdi + rsi * 4]
.phi_set:
    mov ecx, [L(24)]
    mov rdx, [cur]
    mov [rdx + rcx * 4], eax
.phi_next:
    inc esi
    jmp .phis
.phis_done:
    ; counter
    mov ecx, [L(64)]
    call phi_head
    mov [L(32)], eax
    mov ecx, [L(64)]
    add rcx, [ir]
    mov ecx, [rcx + N_LO]
    mov [rdx + N_LO], ecx
    mov ecx, [L(68)]
    mov [rdx + N_HI], ecx
    mov ecx, [rbx + CF_MARK]
    add rcx, [ir]
    mov [rcx + N_C], eax
    call .iv_heads
    mov eax, [L(124)]
    add [ln_on], eax                ; isinya jangan diapa-apain dulu
    call .bodies
    mov eax, [L(124)]
    sub [ln_on], eax
    cmp dword [dead], 0
    jne .never
    mov ecx, [L(60)]
    call mk_const
    MK O_ADD, [L(32)], eax, 0
    mov [L(40)], eax
    mov ecx, [L(120)]
    test ecx, ecx
    jz .count
    mov edx, [L(152)]
    call wh_cond
    jmp .tested
.count:
    cmp dword [L(160)], 2
    jne .counter
    xor ecx, ecx
    call mk_const
    jmp .tested
.counter:
    ; yang dibandingin nilai barunya, biar counter cukup satu register.
    ; dibikin langsung (ga lewat mk) soalnya mk bakal balikin ke nilai lama
    mov ecx, eax
    add rcx, [ir]
    mov edx, 1
    cmp byte [rcx + N_OP], O_CONST
    jne .test
    mov ecx, 1
    call mk_const
    jmp .tested
.test:
    mov ecx, O_CMP
    call nd_new
    mov ecx, [L(40)]
    mov [rax + N_A], ecx
    mov ecx, [L(20)]
    mov [rax + N_B], ecx
    mov dword [rax + N_LO], 0
    mov dword [rax + N_HI], 1
    mov eax, edx
.tested:
    mov [L(44)], eax
    ; variabel for yang ga diubah: pas keluar isinya pasti counter terakhir
    mov dword [L(48)], 0
    cmp r14d, -1
    je .test_go
    mov eax, r14d
    mov rcx, [cur]
    mov eax, [rcx + rax * 4]
    mov [L(84)], eax
    call strip
    cmp eax, [L(88)]
    jne .test_go
    mov dword [L(48)], 1
    mov eax, [L(136)]
    test eax, eax
    jz .for_end
    add rax, [ir]
    mov eax, [rax + TR_LAST]
    jmp .for_set
.for_end:
    mov ecx, -1
    call mk_const
    MK O_ADD, [L(20)], eax, 0
    mov ecx, [L(192)]
    test ecx, ecx
    jz .for_plain
    MK O_ADD, eax, ecx, 0
    jmp .for_set
.for_plain:
%ifdef PAR
    mov ecx, [L(184)]
    test ecx, ecx
    jz .for_set
    MK O_ADD, eax, ecx, 0
%endif
.for_set:
    mov ecx, r14d
    mov rdx, [cur]
    mov [rdx + rcx * 4], eax
.test_go:
    call .iv_ends
    call .tr_check
    mov ecx, [L(44)]
    mov rdx, rbx
    call b_br_if
    cmp dword [L(48)], 0
    je .test_done
    mov ecx, r14d
    mov rax, [cur]
    mov edx, [L(84)]
    mov [rax + rcx * 4], edx
.test_done:
.never:
    mov ecx, O_ENDLOOP
    call nd_new
    mov edi, edx
    mov ecx, [rbx + CF_MARK]
    mov [rax + N_B], ecx
    cmp dword [dead], 0
    je .latch
    mov word [rax + N_AUX], 1
    jmp .exit
.latch:
    mov ecx, [L(40)]
    mov edx, [L(32)]
    mov r8d, edi
    call arg_new
    mov ecx, [L(0)]
    cmp dword [L(120)], 0
    je .latch_wd
    mov ecx, [L(152)]
.latch_wd:
    mov edx, [L(4)]
    mov r8, rbx
    mov r9d, [L(160)]
    call wd_scan
    xor esi, esi
.latch_l:
    cmp esi, [rbx + CF_N]
    jae .latched
    mov eax, [rbx + CF_PHI]
    add rax, [ir]
    mov edx, [rax + rsi * 4]
    test edx, edx
    jz .latch_n
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov ecx, [rax + rsi * 4]
    mov rax, [cur]
    mov ecx, [rax + rcx * 4]
    mov [L(24)], ecx
    mov r8d, edi
    call arg_new
    mov eax, [rbx + CF_PHI]
    add rax, [ir]
    mov edx, [rax + rsi * 4]
    mov ecx, [rbx + CF_N]
    add ecx, esi
    mov r8d, [rax + rcx * 4]
    test r8d, r8d
    jz .latch_n
    add r8, [pt_tab]
    mov eax, r15d
    add rax, [ir]
    mov r9d, [rax + N_HI]
    cmp dword [L(160)], 2
    jne .rounds
    xor r9d, r9d
.rounds:
    mov ecx, [L(24)]
    call phi_check
    call .iv_find
.latch_n:
    inc esi
    jmp .latch_l
.latched:
    mov dword [wd_n], 0
    mov dword [wd_if], 0
%ifdef PAR
    ; bangunan khusus buat meriksa: catet kalo putarannya boleh dibagi-bagi
    cmp dword [sweep], 2
    jne .no_note
    mov eax, [L(60)]
    dec eax
    or eax, [L(120)]
    or eax, [L(124)]
    or eax, [L(136)]
    or eax, [L(160)]
    or eax, [L(172)]
    or eax, [fu_id]
    test eax, eax
    jnz .no_note
    mov eax, [L(80)]
    mov [pn_stmt], eax
    mov eax, [L(128)]
    mov [pn_more], eax
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8d, edi
    call par_note
.no_note:
%endif
    call .forget
    cmp dword [sweep], 0
    jne .hoisted
    mov eax, [rbx + CF_MARK]
    mov [vx_mark], eax
    mov [vx_end], edi
    ; hasil akhirnya bisa langsung dihitung?
    mov eax, [L(60)]
    dec eax
    or eax, [L(92)]
    or eax, [L(108)]
    test eax, eax
    jnz .no_closed
    cmp dword [L(160)], 2
    je .endless
    ND rcx, r15d
    mov r8d, [rcx + N_LO]
    cmp dword [L(120)], 0
    je .counted
    ; beneran bakal berenti sendiri?
    mov ecx, [L(44)]
    mov edx, 1
    call wh_ends
    test eax, eax
    jnz .ends
    ND rcx, r15d
    mov ecx, [rcx + N_LO]
    call wh_index
    test eax, eax
.ends:
    mov rax, [L(72)]
    jz .wrong
    call sk_test
    mov [L(156)], eax
    test eax, eax
    jnz .leave
    mov ecx, [L(44)]
    call gc_test
    mov rcx, [L(72)]
    mov edx, [rcx + PT_LO]
    test eax, eax
    jz .no_gcd
    cmp edx, 3
    je .gcd
    cmp dword [ln_on], 0
    jne .no_closed
    mov dword [rcx + PT_LO], 2
    jmp .want
.gcd:
    mov dword [L(112)], 2
    jmp .leave
.no_gcd:
    cmp edx, 3
    je .no_closed
    ja .no_gcd_mark                 ; (itu kunci wh_seek)
    mov dword [rcx + PT_LO], 1
.no_gcd_mark:
    mov ecx, [L(0)]
    mov edx, [L(4)]
    call wh_small
    jz .no_closed
    cmp dword [ln_on], 0
    jne .no_closed
%ifndef CPU_ARM64
    mov ecx, [L(44)]
    call wh_seek
    mov rcx, [L(72)]
    mov [rcx + PT_LO], eax
%endif
.want:
    mov rax, [L(72)]
    mov ecx, [pl_no]
    mov [rax + PT_HI], ecx
    mov dword [pl_want], 1
    jmp .no_closed
.endless:
    ; jumlah putarannya ga bisa diandelin buat apa-apa. nyari doang?
    cmp dword [L(164)], 0
    je .twice
    mov eax, [L(168)]
    push qword [bl_path]
    push rax
    lea eax, [rax + rax * 4 + 4]
    mov [bl_path], eax
    mov ecx, [L(80) + 16]
    mov edx, -1
    call pt_get
    pop rcx
    pop rcx
    mov [bl_path], ecx
    test rax, rax
    jz .twice
    mov ecx, [rax + PT_CNT]
    cmp ecx, 1
    je .no_closed
    cmp ecx, 2
    je .twice
    mov dword [rax + PT_CNT], 0
    mov r13, rax
    call sr_good
    test eax, eax
    jz .twice
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8d, 12
    call wh_fewer
    jz .twice
    mov dword [r13 + PT_CNT], 3
    cmp dword [ln_on], 0
    je .want
    jmp .no_closed
.twice:
    ; badannya disalin dua kali aja
    cmp dword [L(120)], 0
    je .no_closed
    mov rax, [L(72)]
    test rax, rax
    jz .no_closed
    mov ecx, [L(0)]
    mov edx, [L(4)]
    call wh_small
    jz .no_closed
    cmp dword [ln_on], 0
    je .want
    jmp .no_closed
.wrong:
    cmp dword [L(160)], 0
    je .wrong_n
    ; while: selama masih ada tebakan yang meleset, belum tentu
    cmp dword [pl_again], 0
    jne .no_closed
    mov dword [rax + PT_SAFE], 3
    mov dword [rax + PT_LO], 1
    mov dword [pl_new], 1
    mov dword [pl_again], 1
    jmp .no_closed
.wrong_n:
    mov dword [rax + PT_SAFE], 0
    mov dword [rax + PT_LO], 1
    mov dword [pl_new], 1
    jmp .no_closed
.counted:
    mov eax, [L(44)]
    mov [vx_cmp], eax
    mov eax, [L(64)]
    mov [cl_beg], eax
    mov eax, [L(20)]
    mov [cl_lim], eax
    call cl_test
    mov [L(112)], eax
    test eax, eax
    jnz .leave
    ; counternya mubazir?
    mov rax, [L(72)]
    test rax, rax
    jz .skip
    cmp r14d, -1
    jne .skip
    mov ecx, [L(0)]
    mov edx, [L(4)]
    call wh_form
    test eax, eax
    jz .skip
    ND rcx, r15d
    mov ecx, [rcx + N_LO]
    call wh_index
    test eax, eax
    jnz .useless
    call wh_first
    test eax, eax
    jz .skip
    mov ecx, eax
    xor edx, edx
    ND rax, r15d
    mov r8d, [rax + N_LO]
    call wh_ends
    test eax, eax
    jz .skip
.useless:
    mov rax, [L(72)]
    mov dword [rax + PT_CNT], 1
    mov dword [rax + PT_LO], 1
    mov dword [rax + PT_HI], 0
    mov dword [rax + PT_SAFE], 2
    mov dword [pl_new], 1
    ; loop luarnya lagi dicoba jadi simd: jangan keburu nyerah gara-gara bentuk yang ini
    mov eax, [ln_on]
    or [pl_again], eax
.skip:
    call sk_test
    mov [L(156)], eax
    test eax, eax
    jnz .leave
.no_closed:
    cmp dword [L(192)], 0
    je .kp_no
    cmp dword [L(60)], 1
    jne .kp_no
    mov ecx, edi
    call kp_apply
.kp_no:
    mov ecx, [L(104)]
    call hoist
.hoisted:
    mov rax, [L(72)]
    test rax, rax
    jz .exit
    mov ecx, [L(120)]
    or ecx, [L(160)]
    test ecx, ecx
    jnz .exit
    cmp dword [rax + PT_SAFE], 2
    je .exit
    mov ecx, [pl_again]
    or ecx, [pl_hold]
    test ecx, ecx
    jnz .exit
    mov eax, [rbx + CF_MARK]
    mov [vx_mark], eax
    mov [vx_end], edi
    mov eax, [L(44)]
    mov [vx_cmp], eax
    mov [vx_frame], rbx
    cmp dword [L(124)], 0
    jne .picked
    call sel_load
.picked:
%ifdef AVX2
    mov rcx, [L(72)]
    mov edx, [vx_mark]
    xor eax, eax
    call far_note
%endif
    mov ecx, [L(92)]
    test ecx, ecx
    jz .plan
    mov eax, [L(116)]
    imul eax, ecx
    mov [vx_size], eax
    cmp dword [L(200)], 0
    jne .spread
    mov ecx, [L(124)]
    test ecx, ecx
    jz .fit
    call ln_make
    test eax, eax
    jnz .apply
    cmp dword [pl_again], 0
    jne .exit
    jmp .no_simd
.spread:
    ; bentuknya harus sama kayak pas dicek
    mov ecx, [L(80)]
    mov edx, 1
    call pj_hold
    call carry
    mov dword [sc_on], 1
    jmp .apply_go
.fit:
    call jp_fit
.apply:
    ; beneran boleh diulang?
    cmp dword [L(180)], 0
    je .apply_go
    call vec_redo
    test eax, eax
    jz .exit
.apply_go:
    mov eax, [L(132)]
    add eax, eax
    mov [dr_on], eax
    mov ecx, [L(92)]
    call vec_apply
    mov dword [dr_on], 0
    mov dword [sc_on], 0
    mov [L(96)], eax
    test eax, eax
    jz .no_simd
%ifdef AVX2
    call far_drop
%endif
    mov ecx, [L(100)]
    call vec_wide
    cmp dword [L(180)], 0
    jne .leave                      ; cuma sekali jalan
    jmp .exit
.no_simd:
    ; ternyata ga bisa: balik jadi loop biasa
    cmp dword [L(180)], 0
    jne .exit
    mov rax, [L(72)]
    mov dword [rax + PT_LO], 1
    mov dword [rax + PT_HI], 0
    mov dword [pl_new], 1
    jmp .exit
.plan:
    ; pencarian wajib diputusin (bentuk biasanya ga nitipin berentinya di mana), biarpun loop simd
    ; sebelumnya di unit ini keburu nandain ir-nya udah dibongkar
    cmp dword [L(172)], 0
    je .plan_go
    mov dword [ln_dirty], 0
.plan_go:
    mov eax, [L(192)]
    mov [lp_shift], eax
    mov eax, [L(196)]
    mov [lp_slow], eax
    mov rax, [L(72)]
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8, rax
    mov eax, [kp_any]
    mov [L(208)], eax
    call loop_plan
    inc dword [L(204)]
    ; pencarian sebelum while yang ga jadi simd ga ada gunanya
    cmp dword [L(172)], 0
    je .exit
    mov rax, [L(72)]
    cmp dword [rax + PT_CNT], 0
    je .exit
    mov dword [pl_new], 1
    mov ecx, [rax + PT_HI]
    shr ecx, 8
    and ecx, 3
    cmp ecx, 2
    je .exit
    mov dword [rax + PT_LO], 1
.exit:
    ; yang ngulang putaran wajib jadi simd. kalo engga, sisanya satu-satu aja
    cmp dword [L(180)], 0
    je .redo_ok
    mov eax, [L(96)]
    or eax, [pl_again]
    or eax, [pl_hold]
    test eax, eax
    jnz .redo_ok
    mov rax, [L(72)]
    and dword [rax + PT_HI], (1 << PH_REDO) - 1
    mov dword [pl_new], 1
.redo_ok:
    cmp dword [sweep], 0
    jne .leave
    mov eax, [ln_on]
    or eax, [ln_dirty]
    test eax, eax
    jnz .leave
    mov eax, [rbx + CF_MARK]
    mov [vx_mark], eax
    mov [vx_end], edi
    cmp dword [L(96)], 0
    jne .down
    mov ecx, [L(80)]
    mov edx, 1
    call pj_hold
    call carry
    ; ga bisa simd gara-gara nilai putaran sebelumnya? siapa tau bisa dijalarin
    cmp dword [L(204)], 0
    je .alone
    mov rcx, [L(72)]
    mov eax, [kp_any]
    sub eax, [L(208)]
    or eax, [rcx + PT_HI]
    or eax, [rcx + PT_SAFE]
    or eax, [L(172)]
    test eax, eax
    jnz .alone
    cmp dword [rcx + PT_CNT], 1
    jne .alone
    call sc_plan
.alone:
%ifndef CPU_X86
    call early
%endif
.down:
    call down
.leave:
    mov rcx, rbx
    call rf_restore
    call rg_close
    mov ecx, O_EXIT
    call nd_new
    mov esi, edx
    mov ecx, [rbx + CF_MARK]
    mov [rax + N_B], ecx
    add rcx, [ir]
    mov [rcx + N_B], esi
    call b_pop
    mov eax, [L(112)]
    test eax, eax
    jz .not_closed
    cmp eax, 2
    je .fpb
    call cl_exit
    jmp .close
.fpb:
    call gc_exit
    jmp .close
.not_closed:
    cmp dword [L(156)], 0
    je .not_skipped
    call sk_exit
    jmp .close
.not_skipped:
    cmp dword [L(96)], 0
    je .close
    cmp dword [L(200)], 0
    jne .spread_end
    cmp dword [L(124)], 2
    je .stopped
    call vec_exit
    cmp dword [L(180)], 0
    je .close
    call sk_once
    jmp .close
.spread_end:
    call sc_exit
    ; berentinya di putaran keberapa: yang belum jalan
    ND rdi, [rbx + CF_MARK]
    mov edi, [rdi + N_C]
    mov ecx, O_PHI
    call nd_new
    mov [rax + N_B], esi
    mov r12d, edx
    ND rcx, edi
    mov edx, [rcx + N_LO]
    mov [rax + N_LO], edx
    mov edx, [rcx + N_HI]
    cmp edx, INT_MAX
    je .se_hi
    inc edx
.se_hi:
    mov [rax + N_HI], edx
    ND rdx, [vx_edge]
    mov r8d, [rdx + EG_JUMP]
    ND rcx, [rcx + N_A]
    ND rcx, [rcx + N_C]
    mov ecx, [rcx + N_A]
    mov edx, r12d
    call arg_new
    mov r8d, [sc_br]
    test r8d, r8d
    jz .se_all
    mov ecx, edi
    mov edx, r12d
    call arg_new
.se_all:
    call vec_exit
    mov ecx, dword [g_nvars]
    mov edx, r12d
    call var_write
    cmp dword [sc_br], 0
    je .close
    call .iv_stop
    jmp .close
.stopped:
    ; berentinya di putaran keberapa
    ND rdi, [rbx + CF_MARK]
    mov edi, [rdi + N_C]
    mov ecx, O_PHI
    call nd_new
    mov [rax + N_B], esi
    mov r12d, edx
    ND rcx, edi
    mov edx, [rcx + N_LO]
    mov [rax + N_LO], edx
    mov edx, [rcx + N_HI]
    mov [rax + N_HI], edx
    mov ecx, edi
    mov edx, r12d
    mov r8d, [ln_br]
    call arg_new
    mov ecx, [ln_tail]
    call ln_grp
    mov r8d, eax
    ND rdi, edi
    ND rcx, [rdi + N_A]
    ND rcx, [rcx + N_C]
    mov ecx, [rcx + N_A]
    mov edx, r12d
    call arg_new
    mov ecx, dword [g_nvars]
    mov edx, r12d
    call var_write
    call .iv_stop
    call .is_sure
.close:
    cmp dword [L(16)], 0
    je .ret
    cmp dword [L(140)], 0
    je .shut
    call .iv_before
.shut:
    call b_else
    call b_endif
    cmp dword [L(140)], 0
    je .ret
    mov r12d, [L(20)]
    call .iv_stop
.ret:
    mov eax, [L(148)]
    mov [ifj_all], eax
    mov eax, [L(212)]
    mov [ifj_vec], eax
    ; isinya bisa punya loop sendiri. salinan berikutnya tetep loop yang ini
    mov eax, [L(80)]
    mov [bl_stmt], eax
    ENDF

; ---- variabel yang tiap putaran naik / turun satu (i = i + 1) itu cuma nama lain dari counter:
; isinya nilai awal + counter - 1, jadi ga usah phi sendiri. ketauannya dari bangunan sebelumnya,
; dibuktiin lagi di ujung putaran

; slot esi (variabel L(24)) ngikutin counter? nz kalo iya, phi-nya ga usah
.iv_slot:
    cmp dword [L(28) + 8], TY_BOOL
    je .iv_no
    mov eax, [L(120) + 8]
    or eax, [L(160) + 8]
    test eax, eax
    jnz .iv_no
    mov edx, [L(24) + 8]
    cmp edx, r14d
    je .iv_no
    mov ecx, [L(80) + 8]
    call pt_get
    test rax, rax
    jz .iv_no
    cmp dword [rax + PT_SAFE], 0
    jne .iv_known
    ; jumlah putarannya udah dihitung dari dia: ga usah nunggu ketauan lagi
    mov edx, [L(24) + 8]
    mov r8d, [L(136) + 8]
    call tr_has
    test ecx, ecx
    jz .iv_no
    mov [rax + PT_SAFE], ecx
.iv_known:
    mov ecx, [rax + PT_SAFE]
    inc ecx
    test ecx, 1
    jnz .iv_no
    mov rcx, rax
    sub rcx, [pt_tab]
    mov edx, [rbx + CF_N]
    add edx, esi
    mov [rdi + rdx * 4], ecx
    add edx, [rbx + CF_N]
    add edx, [rbx + CF_N]
    push rax
    push rax
    mov ecx, [L(24) + 24]
    push rdx
    push rdx
    call var_read
    pop rdx
    pop rdx
    mov [rdi + rdx * 4], eax
    pop rcx
    pop rcx
    add rax, [ir]
    mov edx, [rax + N_LO]
    mov r8d, [rax + N_HI]
    call pt_union
    mov eax, 1
    test eax, eax
    ret
.iv_no:
    xor eax, eax
    test eax, eax
    ret

; slot esi: ngikutin counter? nz kalo iya, rcx = entrinya
.iv_is:
    mov eax, [rbx + CF_PHI]
    add rax, [ir]
    cmp dword [rax + rsi * 4], 0
    jne .iv_no
    mov ecx, [rbx + CF_N]
    add ecx, esi
    mov ecx, [rax + rcx * 4]
    test ecx, ecx
    jz .iv_no
    add rcx, [pt_tab]
    ret

; nilainya di kepala putaran, counternya baru aja dibikin
.iv_heads:
    xor esi, esi
.ih_l:
    cmp esi, [rbx + CF_N]
    jae .ih_r
    call .iv_is
    jz .ih_n
    mov [L(52) + 8], rcx
    mov edx, [L(32) + 8]
    call .iv_at
    mov rcx, [L(52) + 8]
    ; jangkauan aslinya ga kegedean? pakai itu aja
    ND rax, [L(28) + 8]
    mov edx, [rax + N_LO]
    mov r8d, [rax + N_HI]
    cmp edx, INT_MIN
    je .ih_guess
    cmp r8d, INT_MAX
    je .ih_guess
    cmp dword [L(172) + 8], 0
    jne .ih_guess
    call pt_union
    mov rcx, [L(52) + 8]
.ih_guess:
    mov edx, [rcx + PT_LO]
    mov r8d, [rcx + PT_HI]
    mov ecx, [L(28) + 8]
    call mk_pi_range
    mov edx, [rbx + CF_N]
    add edx, edx
    add edx, esi
    mov [rdi + rdx * 4], eax
    mov edx, eax
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov ecx, [rax + rsi * 4]
    call var_write
.ih_n:
    inc esi
    jmp .ih_l
.ih_r:
    ret

; nilai awalnya dibaca sesudah penjaga loopnya dibuka, jadi bisa ketempelan "putarannya minimal satu". yang mau
; dipakai di luar penjaganya ya nilai sebelum itu
.iv_before:
    mov rdx, [cf_top]
    mov edx, [rdx + CF_SAVE]
    add rdx, [ir]
    mov eax, [rbx + CF_PHI]
    add rax, [ir]
    mov ecx, [rbx + CF_N]
    lea r8d, [ecx + ecx * 2]
    lea r8, [rax + r8 * 4]
.ib_l:
    dec ecx
    js .ih_r
    mov eax, [rdx + rcx * 4]
    test eax, eax
    jz .ib_l
    mov [r8 + rcx * 4], eax
    jmp .ib_l

; loopnya berenti pas counternya r12d: isi variabelnya juga dari situ
.iv_stop:
    xor esi, esi
.is_l:
    cmp esi, [rbx + CF_N]
    jae .ih_r
    call .iv_is
    jz .is_n
    mov [L(52) + 8], rcx
    mov edx, r12d
    call .iv_at
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov ecx, [rax + rsi * 4]
    call var_write
.is_n:
    inc esi
    jmp .is_l

; pencarian berentinya selalu di kepala putaran, jadi jangkauannya ga lebih dari tebakannya
.is_sure:
    xor esi, esi
.iu_l:
    cmp esi, [rbx + CF_N]
    jae .ih_r
    call .iv_is
    jz .iu_n
    mov edx, [rcx + PT_LO]
    mov r8d, [rcx + PT_HI]
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov ecx, [rax + rsi * 4]
    mov [L(24) + 8], ecx
    mov rax, [cur]
    mov ecx, [rax + rcx * 4]
    call mk_pi_range
    mov edx, eax
    mov ecx, [L(24) + 8]
    call var_write
.iu_n:
    inc esi
    jmp .iu_l

; isi slot esi (entrinya di L(52)) pas counternya node edx -> edx, dicatet juga di L(28)
.iv_at:
    push rdx
    mov eax, [rbx + CF_PHI]
    add rax, [ir]
    mov edx, [rbx + CF_N]
    lea edx, [edx + edx * 2]
    add edx, esi
    mov edx, [rax + rdx * 4]
    mov rcx, [L(52) + 24]
    mov eax, [rcx + PT_SAFE]
    cmp eax, -1
    je .ia_down
    cmp eax, 1
    jne .ia_far
    MK O_SUB, edx, [L(176) + 24], 0
    pop r8
    MK O_ADD, eax, r8d, 0
    jmp .ia_r
.ia_down:
    MK O_ADD, edx, [L(176) + 24], 0
    pop r8
    MK O_SUB, eax, r8d, 0
    jmp .ia_r
    ; naiknya lebih dari satu: awal - naik * counter awal + naik * counter
.ia_far:
    mov [L(28) + 24], edx
    call iv_dec
    mov ecx, eax
    call mk_const
    push rax
    MK O_MUL, [L(176) + 32], eax, 0
    MK O_SUB, [L(28) + 32], eax, 0
    mov [L(28) + 32], eax
    pop r8
    pop rax
    MK O_MUL, eax, r8d, 0
    MK O_ADD, eax, [L(28) + 16], 0
.ia_r:
    mov [L(28) + 16], eax
    mov edx, eax
    ret

; ujung putaran: beneran jadi nilai putaran berikutnya? yang keluar loop langsung dihitung dari ujungnya
.iv_ends:
    xor esi, esi
.ie_l:
    cmp esi, [rbx + CF_N]
    jae .ih_r
    call .iv_is
    jz .ie_n
    mov [L(52) + 8], rcx
    mov edx, [rbx + CF_N]
    add edx, edx
    add edx, esi
    mov edi, [rax + rdx * 4]
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov ecx, [rax + rsi * 4]
    mov [L(24) + 8], ecx
    mov rax, [cur]
    mov ecx, [rax + rcx * 4]
    mov edx, edi
    call iv_diff
    mov rcx, [L(52) + 8]
    test eax, eax
    jz .ie_bad
    mov eax, [rcx + PT_SAFE]
    call iv_dec
    imul eax, [L(60) + 8]
    cmp eax, edx
    jne .ie_bad
    ; jangkauannya kalo dipersempit dari tebakan harus kebukti juga
    ND rax, edi
    cmp byte [rax + N_OP], O_CONST
    je .ie_rng
    cmp byte [rax + N_OP], O_PI
    jne .ie_out
    ; (dari rumusnya aja udah masuk tebakan: beres)
    mov eax, edi
    call strip
    mov rax, rcx
    mov rcx, [L(52) + 8]
    call .ie_in
    jz .ie_out
.ie_rng:
    mov edx, [L(24) + 8]
    mov rax, [cur]
    mov eax, [rax + rdx * 4]
    add rax, [ir]
    call .ie_in
    jz .ie_out
    mov r8, rcx
    mov edx, [L(24) + 8]
    mov rax, [cur]
    mov ecx, [rax + rdx * 4]
    mov edx, edi
    xor r9d, r9d
    call phi_check
.ie_out:
    mov eax, [rbx + CF_PHI]
    add rax, [ir]
    mov edx, [rbx + CF_N]
    lea edx, [edx + edx * 2]
    add edx, esi
    mov edx, [rax + rdx * 4]
    mov ecx, [L(24) + 8]
    mov rax, [cur]
    mov r8d, [rax + rcx * 4]
    mov rcx, [L(52) + 8]
    call nar_note
    mov edx, [L(20) + 8]
    call .iv_at
    mov ecx, [L(24) + 8]
    call var_write
    jmp .ie_n
.ie_bad:
    mov dword [rcx + PT_SAFE], 2
    mov dword [pl_again], 1
.ie_n:
    inc esi
    jmp .ie_l
; jangkauan node rax masuk semua ke tebakan rcx? z kalo iya
.ie_in:
    mov edx, [rax + N_LO]
    cmp edx, [rcx + PT_LO]
    jl .ie_far
    mov edx, [rax + N_HI]
    cmp edx, [rcx + PT_HI]
    jg .ie_far
    xor eax, eax
    test eax, eax
.ie_far:
    ret

; jumlah putarannya dihitung dari variabel yang naik / turun rata: beneran rata?
.tr_check:
    mov eax, [L(136) + 8]
    test eax, eax
    jz .if_r
    add rax, [ir]
    mov r12, rax
    mov eax, [r12 + TR_N]
    mov [L(28) + 8], eax
    lea r13, [r12 + TR_LIST]
.tc_l:
    dec dword [L(28) + 8]
    js .tc_next
    xor esi, esi
.tc_slot:
    cmp esi, [rbx + CF_N]
    jae .tc_bad
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov eax, [rax + rsi * 4]
    cmp eax, [r13]
    je .tc_var
    inc esi
    jmp .tc_slot
.tc_var:
    call .iv_is
    jz .tc_phi
    mov eax, [rcx + PT_SAFE]
    cmp eax, [r13 + 4]
    je .tc_ok
    jmp .tc_bad
.tc_phi:
    mov eax, [rbx + CF_PHI]
    add rax, [ir]
    mov edx, [rax + rsi * 4]
    test edx, edx
    jz .tc_bad
    ; tebakannya masih konstan: badannya pakai angkanya
    ND rcx, edx
    mov ecx, [rcx + N_LO]
    ND rax, edx
    cmp ecx, [rax + N_HI]
    jne .tc_diff
    call mk_const
    mov edx, eax
.tc_diff:
    mov ecx, [r13]
    mov rax, [cur]
    mov ecx, [rax + rcx * 4]
    call iv_diff
    test eax, eax
    jz .tc_bad
    mov eax, [r13 + 4]
    call iv_dec
    imul eax, [L(60) + 8]
    cmp eax, edx
    je .tc_ok
.tc_bad:
    mov ecx, [r13 + 8]
    add rcx, [pt_tab]
    mov dword [rcx + PT_SAFE], 2
    mov dword [pl_again], 1
.tc_ok:
    add r13, 12
    jmp .tc_l
.tc_next:
    mov eax, [r12 + TR_NEXT]
    test eax, eax
    jz .if_r
    add rax, [ir]
    mov r12, rax
    mov eax, [r12 + TR_N]
    mov [L(28) + 8], eax
    lea r13, [r12 + TR_LIST]
    jmp .tc_l

; phi slot esi (nilai putaran berikutnya L(24)) ternyata naik / turun bareng counter?
.iv_find:
    mov eax, [rbx + CF_PHI]
    add rax, [ir]
    mov edx, [rax + rsi * 4]
    mov ecx, [rbx + CF_N]
    add ecx, esi
    mov ecx, [rax + rcx * 4]
    add rcx, [pt_tab]
    cmp dword [L(164) + 8], 0
    jne .if_out
    mov eax, [L(120) + 8]
    or eax, [L(160) + 8]
    test eax, eax
    jnz .if_r
.if_new:
    cmp dword [rcx + PT_SAFE], 0
    jne .if_r
    mov [L(52) + 8], rcx
    mov ecx, [L(24) + 8]
    call iv_diff
    test eax, eax
    jz .if_r
    cmp dword [L(164) + 8], 0
    je .if_one
    ; while: berapa aja boleh
    mov eax, edx
    mov ecx, [L(60) + 8]
    cdq
    idiv ecx
    test edx, edx
    jnz .if_r
    test eax, eax
    jz .if_r
    lea ecx, [eax + 1024]
    cmp ecx, 2048
    ja .if_r
    add eax, eax
    test eax, eax
    js .if_neg
    dec eax
    jmp .if_set
.if_neg:
    inc eax
    jmp .if_set
.if_one:
    mov eax, 1
    cmp edx, [L(60) + 8]
    je .if_set
    neg eax
    neg edx
    cmp edx, [L(60) + 8]
    jne .if_r
.if_set:
    mov rcx, [L(52) + 8]
    mov [rcx + PT_SAFE], eax
    mov eax, 1
    mov [pl_again], eax
    mov [pl_new], eax
.if_r:
    ret
    ; while: dicatetnya di jalur luar, di situ tr_make nyarinya
.if_out:
    push rdx
    mov eax, [bl_path]
    push rax
    mov eax, [L(168) + 24]
    mov [bl_path], eax
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov edx, [rax + rsi * 4]
    mov ecx, [L(80) + 24]
    call pt_get
    mov rcx, rax
    pop rax
    mov [bl_path], eax
    pop rdx
    test rcx, rcx
    jnz .if_new
    ret

; variabel yang ga dibaca lagi sesudah loopnya: yang keluar nol aja
.forget:
    xor esi, esi
.fg_l:
    cmp esi, [rbx + CF_N]
    jae .fg_r
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov ecx, [rax + rsi * 4]
    inc esi
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    jne .fg_l
    cmp dword [L(124) + 8], 2
    jne .fg_live
    ; pencarian: yang ngikutin counter dihitung dari putaran terakhirnya (iv_stop)
    push rcx
    push rcx
    dec esi
    call .iv_is
    lea esi, [esi + 1]
    pop rcx
    pop rcx
    jnz .fg_zero
.fg_live:
    mov edx, [L(80) + 8]
    mov r8d, [L(128) + 8]
    call lv_live
    jnz .fg_l
.fg_zero:
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov ecx, [rax + rsi * 4 - 4]
    VARP rax, ecx
    xor ecx, ecx
    cmp word [rax + VR_TYPE], TY_FLOAT
    je .fg_flt
    call mk_const
    jmp .fg_put
.fg_flt:
    xor edx, edx
    call mk_fconst
.fg_put:
    mov ecx, [rbx + CF_EDGE]
.fg_e:
    test ecx, ecx
    jz .fg_l
    ND rdx, ecx
    mov ecx, [rdx + EG_NEXT]
    cmp dword [rdx + rsi * 4 + EG_VALS - 4], 0
    je .fg_e
    mov [rdx + rsi * 4 + EG_VALS - 4], eax
    jmp .fg_e
.fg_r:
    ret

; badan loopnya, sebanyak lc_step salinan. counter di [L(32)]
.bodies:
    push rbx
    push qword [fc_phi]
    push qword [fc_u]
    xor ebx, ebx
.copy:
    ; loop lain di dalam versi tanpa cek: ceknya biasa aja
    mov eax, [L(32) + 32]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_PHI
    jne .fast_ok
    cmp dword [L(108) + 32], 0
    jne .fast
    xor eax, eax
.fast:
    mov [fc_phi], eax
    mov [fc_u], ebx
.fast_ok:
    mov ecx, ebx
    call mk_const
    MK O_ADD, [L(32) + 32], eax, 0
%ifdef PAR
    mov ecx, [L(184) + 32]
    test ecx, ecx
    jz .no_add
    MK O_ADD, eax, ecx, 0
    mov ecx, eax
    mov edx, 1
    mov r8d, [pz_hi]
    call mk_pi_range
.no_add:
%endif
    mov ecx, [L(192) + 32]
    test ecx, ecx
    jz .no_shift
    MK O_ADD, eax, ecx, 0
.no_shift:
    mov [L(88) + 32], eax
    cmp r14d, -1
    je .no_set
    mov ecx, r14d
    mov edx, eax
    call var_write
.no_set:
    mov ecx, [L(144) + 32]
    cmp ecx, -1
    je .no_mem
    mov edx, [L(88) + 32]
    call var_write
.no_mem:
    mov eax, [L(88) + 32]
    call strip
    mov [L(88) + 32], eax
    ; loop tanpa counter: kondisi keluarnya barusan dicek
    mov ecx, [L(120) + 32]
    test ecx, ecx
    jz .no_fact
    test ebx, ebx
    jnz .no_fact
    call wh_known
.no_fact:
    ; kondisi keluar yang udah kehitung pasti belum kena
    mov esi, [L(136) + 32]
.fact:
    test esi, esi
    jz .facts_ok
    ND rax, esi
    mov ecx, [rax + TR_LEAF]
    call b_leaf
    mov ecx, eax
    ND rdx, esi
    mov esi, [rdx + TR_NEXT]
    mov edx, [rdx + TR_INV]
    call refine
    jmp .fact
.facts_ok:
    cmp dword [L(36) + 32], 0
    je .body
    mov edx, [L(12) + 32]
    mov r8d, [L(8) + 32]
    call b_block
    mov dword [rax + CF_KIND], 4    ; tujuan continue
.body:
    push qword [tr_known]
    push qword [tr_known]
    mov eax, [L(136) + 48]
    mov [tr_known], eax
    mov ecx, [L(0) + 48]
    mov edx, [L(4) + 48]
    call b_range
    pop rax
    pop rax
    mov [tr_known], eax
    cmp dword [L(36) + 32], 0
    je .copy_n
    call b_endblock
.copy_n:
    inc ebx
    cmp dword [dead], 0
    jne .copies_r
    cmp ebx, [L(60) + 32]
    jae .copies_r
    mov ecx, [L(120) + 32]
    test ecx, ecx
    jz .copy
    ; loop tanpa counter: kondisi keluarnya dicek di antara salinan
    mov edx, [L(152) + 32]
    call wh_cond
    mov ecx, eax
    mov rdx, [rsp + 16]
    call b_br_if
    cmp dword [dead], 0
    je .copy
.copies_r:
    pop rax
    mov [fc_u], eax
    pop rax
    mov [fc_phi], eax
    pop rbx
    ret

; ---- nilai yang dibawa ke putaran berikutnya

; elemen array yang diisi di putaran ini terus dibaca di putaran berikutnya (a[j + 1] jadi a[j])
; dibawa lewat register, ga usah bolak-balik ke memori. loop region sekarang, vx_mark..vx_end
FUNC carry, 48
    ND rax, [vx_mark]
    test word [rax + N_AUX], 4
    jnz .r
    ; ga boleh ada jalan keluar lain selain di ujung
    xor r12d, r12d
    xor r13d, r13d
    mov esi, [vx_mark]
.s:
    call vstep
    je .s_done
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_BR
    jne .s_1
    inc r12d
.s_1:
    cmp eax, O_LOOP
    jne .s_2
    test word [rbx + N_AUX], 4
    jnz .r
    dec r12d
.s_2:
    cmp eax, O_INPUT                ; fungsi yang dipanggil bisa baca tulis juga
    jne .s_3
    cmp byte [rbx + N_AUX], 2
    je .r
    cmp byte [rbx + N_AUX], IN_PART
    je .r
    cmp byte [rbx + N_AUX], IN_PACK
    je .r
.s_3:
    cmp eax, O_STORE
    jne .s
    inc r13d
    jmp .s
.s_done:
    cmp r12d, 1
    jne .r
    test r13d, r13d
    jz .r
    mov dword [L(0)], 6             ; paling banyak segini, registernya terbatas
    mov esi, [vx_mark]
.l:
    call vstep
    je .r
    cmp byte [rbx + N_OP], O_LOAD
    jne .l
    mov eax, [rbx + N_RG]
    cmp eax, [rg_cur]
    jne .l
    mov eax, [rbx + N_A]
    mov r13d, [rbx + N_D]
    xor edx, edx
    mov [L(24)], edx
    test eax, eax
    jz .step
    call .base
    mov [L(24)], ecx
    add r13d, edx
    mov r12d, eax
    call carry_step
    test ecx, ecx
    jz .l
    cmp dword [L(24)], 0
    je .up
    neg edx
.up:
    mov eax, r12d
.step:
    mov r12d, eax                   ; index, tanpa angkanya
    lea r14d, [r13d + edx]          ; elemen yang bakal dibaca putaran depan
    ; cari simpanan terakhir ke elemen itu
    mov [L(4)], esi
    mov [L(8)], ebx
    xor r15d, r15d
    xor edi, edi                    ; udah lewat yang baca?
    mov r8d, [rbx + N_C]
    mov [L(12)], r8d
    mov esi, [vx_mark]
.f:
    call vstep
    je .f_done
    movzx eax, byte [rbx + N_OP]
    cmp esi, [L(4)]
    jne .f_1
    inc edi
    jmp .f
.f_1:
    cmp eax, O_FILL
    je .f_eff
    cmp eax, O_STORE
    jne .f
.f_eff:
    mov ecx, [rbx + N_C]
    cmp ecx, [L(12)]
    jne .f
    cmp eax, O_FILL
    je .no
    ; elemen lain, sekarang atau putaran depan? biarin
    mov ecx, [rbx + N_A]
    mov edx, [rbx + N_D]
    ND rax, [L(4)]
    mov r8d, [rax + N_A]
    mov r9d, [rax + N_D]
    call ix_apart
    test eax, eax
    jz .f_near
    mov ecx, [rbx + N_A]
    mov edx, [rbx + N_D]
    ND rax, [L(4)]
    mov r8d, [rax + N_A]
    mov r9d, [rax + N_D]
    add r9d, r14d
    sub r9d, r13d
    call ix_apart
    test eax, eax
    jnz .f
.f_near:
    mov eax, [rbx + N_A]
    xor ecx, ecx
    xor edx, edx
    test eax, eax
    jz .f_idx
    call .base
.f_idx:
    cmp eax, r12d
    jne .no
    cmp ecx, [L(24)]
    jne .no
    mov eax, [rbx + N_D]
    add eax, edx
    cmp eax, r14d
    jne .f_2
    mov r15d, esi
.f_2:
    test edi, edi
    jnz .f
    cmp eax, r13d
    je .no
    jmp .f
.f_done:
    test r15d, r15d
    jz .no
    ND rdi, r15d
    mov eax, [rdi + N_RG]
    cmp eax, [rg_cur]
    jne .no
    ; isi elemennya sebelum loop
    xor eax, eax
    test r12d, r12d
    jz .start
    mov eax, r12d
    call carry_start
    mov r12d, eax
    mov ecx, r13d
    call mk_const
    test r12d, r12d
    jz .index
    cmp dword [L(24)], 0
    jne .back
    MK O_ADD, r12d, eax, 0
    jmp .index
.back:
    MK O_SUB, eax, r12d, 0
    jmp .index
.start:
    mov ecx, r13d
    call mk_const
.index:
    mov r12d, eax
    ND rcx, eax
    mov edx, [L(12)]
    VARP rax, edx
    cmp dword [rcx + N_LO], 1
    jl .no
    mov ecx, [rcx + N_HI]
    cmp ecx, [rax + VR_ALEN]
    jg .no
    ; barusan diisi sebelum loopnya? ga usah dibaca lagi
    mov ecx, [vx_mark]
    call before_loop
    push qword [ins_at]
    push qword [ins_at]
    mov [ins_at], eax
    mov ecx, r12d
    xor edx, edx
    mov r8d, [L(12) + 16]
    call fw_walk
    pop rcx
    pop rcx
    mov [ins_at], ecx
    test eax, eax
    jz .read
    mov r12d, eax
    jmp .first
.read:
    ; versinya dipalsuin sebentar: isi array pas mau masuk loop
    mov r13d, [L(12)]
    mov rcx, [av_ver]
    mov eax, [rcx + r13 * 4]
    mov [L(16)], eax
    mov rdx, [av_rg]
    mov eax, [rdx + r13 * 4]
    mov [L(20)], eax
    inc dword [ver_no]
    mov eax, [ver_no]
    mov [rcx + r13 * 4], eax
    ND rax, [vx_mark]
    mov eax, [rax + N_RG]
    mov [rdx + r13 * 4], eax
    MK O_LOAD, r12d, 0, r13d
    mov r12d, eax
    mov rcx, [av_ver]
    mov eax, [L(16)]
    mov [rcx + r13 * 4], eax
    mov rcx, [av_rg]
    mov eax, [L(20)]
    mov [rcx + r13 * 4], eax
.first:
    ; index yang jangkauannya baru dipersempit di sini nahan bacaannya di dalam loop: ga ada yang ngisi
    ; phi-nya sebelum putaran pertama, jadi batal aja
    ND rbx, r12d
    call carry_in
    jnz .no
    ; phi baru
    push qword [ins_at]
    push qword [ins_at]
    ND rax, [vx_mark]
    mov eax, [rax + N_NEXT]
    mov [ins_at], eax
    mov ecx, r12d
    call phi_head
    pop rcx
    pop rcx
    mov [ins_at], ecx
    mov r13d, eax
    mov esi, [L(4)]
    ND rbx, esi
    mov ecx, [rbx + N_LO]
    mov [rdx + N_LO], ecx
    mov ecx, [rbx + N_HI]
    mov [rdx + N_HI], ecx
    ND rdi, r15d
    mov ecx, [rdi + N_B]
    mov edx, r13d
    mov r8d, [vx_end]
    call arg_new
    mov byte [rbx + N_OP], O_PI
    mov [rbx + N_A], r13d
    xor eax, eax
    mov [rbx + N_B], eax
    mov [rbx + N_C], eax
    mov [rbx + N_D], eax
    mov [rbx + N_AUX], ax
    dec dword [L(0)]
    jnz .l
    jmp .r
.no:
    mov esi, [L(4)]
    jmp .l
.r:
    ENDF
; index node eax dikupas -> eax. bentuknya angka - node? ecx = 1, angkanya di edx
.base:
    call strip
    cmp byte [rcx + N_OP], O_SUB
    jne .b_no
    ND rdx, [rcx + N_A]
    cmp byte [rdx + N_OP], O_CONST
    jne .b_no
    mov edx, [rdx + N_LO]
    mov eax, [rcx + N_B]
    push rdx
    push rdx
    call strip
    pop rdx
    pop rdx
    mov ecx, 1
    ret
.b_no:
    xor ecx, ecx
    xor edx, edx
    ret

; if a[j] < a[m]: m = j -> a[m] dibawa di register: tiap m ganti, isinya ya a[j] yang barusan dibaca.
; loop region sekarang, vx_mark..vx_cmp..vx_end
FUNC sel_load, 24
    cmp dword [sweep], 0
    jne .r
    mov esi, [vx_mark]
.l:
    call vstep
    je .r
    cmp byte [rbx + N_OP], O_LOAD
    jne .l
    test byte [rbx + N_FL], FL_VEC
    jnz .l
    mov eax, [rbx + N_RG]
    cmp eax, [rg_cur]
    jne .l
    mov eax, [rbx + N_D]
    test eax, eax
    jnz .l
    mov eax, [rbx + N_A]
    test eax, eax
    jz .l
    call strip
    cmp byte [rcx + N_OP], O_PHI
    jne .l
    mov r12d, eax                   ; m
    mov eax, [rcx + N_B]
    cmp eax, [vx_mark]
    jne .l
    ND r13, [rcx + N_A]
    mov eax, [r13 + N_C]
    test eax, eax
    jz .l
    ND rcx, eax
    mov eax, [rcx + N_A]
    call strip
    cmp byte [rcx + N_OP], O_SEL
    jne .l
    mov eax, [rcx + N_RG]
    cmp eax, [rg_cur]
    jne .l
    mov rdi, rcx
    ; sisi mana yang m lama?
    mov eax, [rdi + N_C]
    call strip
    mov r14d, [rdi + N_B]
    cmp eax, r12d
    mov dword [L(0)], 0
    je .side
    mov eax, [rdi + N_B]
    call strip
    mov r14d, [rdi + N_C]
    cmp eax, r12d
    jne .l
    mov dword [L(0)], 1
.side:
    ; m yang baru = r14d + r15d
    mov eax, r14d
    call strip
    mov r14d, eax
    xor r15d, r15d
    cmp byte [rcx + N_OP], O_ADD
    jne .plain
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .plain
    mov r15d, [rdx + N_LO]
    mov eax, [rcx + N_A]
    call strip
    mov r14d, eax
.plain:
    ; harus ada yang baca a[m baru] di putaran yang sama, dan arraynya ga diubah
    mov [L(4)], esi
    mov eax, [rbx + N_C]
    mov [L(8)], eax
    mov dword [L(12)], 0
    mov esi, [vx_mark]
.f:
    call vstep
    je .f_done
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_INPUT
    jne .f_go
    cmp byte [rbx + N_AUX], 2
    je .no
    cmp byte [rbx + N_AUX], IN_PART
    je .no
    cmp byte [rbx + N_AUX], IN_PACK
    je .no
.f_go:
    cmp eax, O_LOAD
    je .f_mem
    cmp eax, O_STORE
    je .f_mem
    cmp eax, O_FILL
    jne .f
.f_mem:
    mov ecx, [rbx + N_C]
    cmp ecx, [L(8)]
    jne .f
    cmp eax, O_LOAD
    jne .no
    cmp esi, [L(4)]
    je .f
    mov eax, [rbx + N_RG]
    cmp eax, [rg_cur]
    jne .f
    mov eax, [rbx + N_D]
    cmp eax, r15d
    jne .f
    mov eax, [rbx + N_A]
    test eax, eax
    jz .f
    call strip
    cmp eax, r14d
    jne .f
    mov [L(12)], esi
    jmp .f
.f_done:
    cmp dword [L(12)], 0
    je .no
    ; m yang awal pasti ada di dalam array?
    mov eax, [r13 + N_A]
    ND rcx, eax
    cmp dword [rcx + N_LO], 1
    jl .no
    mov ecx, [rcx + N_HI]
    mov edx, [L(8)]
    VARP rdx, edx
    mov r15d, [rdx + VR_ALEN]
    cmp ecx, r15d
    jg .no
    mov r9d, [L(8)]
    MK O_LOAD, eax, 0, r9d
    mov r14d, eax
    push qword [ins_at]
    push qword [ins_at]
    ND rax, [vx_mark]
    mov eax, [rax + N_NEXT]
    mov [ins_at], eax
    mov ecx, r14d
    call phi_head
    mov r13d, eax
    mov r14, rdx
    mov eax, [vx_cmp]
    mov [ins_at], eax
    mov ecx, O_SEL
    call nd_new
    mov ecx, [rdi + N_A]
    mov [rax + N_A], ecx
    mov ecx, [L(12) + 16]
    mov r8d, r13d
    cmp dword [L(0) + 16], 0
    je .arms
    xchg rcx, r8
.arms:
    mov [rax + N_B], ecx
    mov [rax + N_C], r8d
    pop rcx
    pop rcx
    mov [ins_at], ecx
    ; ld-nya jadi phi itu
    ND rbx, [L(4)]
    mov ecx, [rbx + N_LO]
    mov [rax + N_LO], ecx
    mov [r14 + N_LO], ecx
    mov ecx, [rbx + N_HI]
    mov [rax + N_HI], ecx
    mov [r14 + N_HI], ecx
    mov byte [rbx + N_OP], O_PI
    mov [rbx + N_A], r13d
    xor eax, eax
    mov [rbx + N_B], eax
    mov [rbx + N_C], eax
    mov [rbx + N_D], eax
    mov [rbx + N_AUX], ax
    mov ecx, edx
    mov edx, r13d
    mov r8d, [vx_end]
    call arg_new
    ; m ga usah dicek lagi: a[m baru] udah pasti dicek waktu dibaca
    mov rcx, rdi
    call .inside
    ND rcx, r12d
    call .inside
    mov esi, [vx_mark]
.c:
    call vstep
    je .no
    cmp byte [rbx + N_OP], O_CHECK
    jne .c
    cmp [rbx + N_C], r15d
    jne .c
    mov eax, [rbx + N_A]
    call strip
    cmp eax, r12d
    jne .c
    mov edi, [rbx + N_PREV]
    mov rcx, rbx
    call nd_unlink
    mov esi, edi
    jmp .c
.no:
    mov esi, [L(4)]
    jmp .l
.r:
    ENDF
; node rcx pasti 1..r15d
.inside:
    cmp dword [rcx + N_LO], 1
    jge .in_hi
    mov dword [rcx + N_LO], 1
.in_hi:
    cmp [rcx + N_HI], r15d
    jle .in_r
    mov [rcx + N_HI], r15d
.in_r:
    ret

; index yang jalan mundur (n - counter) dikasih penghitung sendiri yang turun: satu instruksi per putaran, bukan dua
; per pemakaian. yang beda angkanya doang (n - counter + 1) ikut nebeng. loop region sekarang, vx_mark..vx_end
FUNC down, 32
    ND rax, [vx_mark]
    mov r12d, [rax + N_C]
    test r12d, r12d
    jz .r
    mov eax, [rax + N_D]
    mov [L(16)], eax                ; langkahnya
    test eax, eax
    jle .r
    ND rcx, r12d
    cmp byte [rcx + N_OP], O_PHI
    jne .r
    ND rcx, [rcx + N_A]
    mov eax, [rcx + N_A]
    mov [L(20)], eax                ; awalnya
    mov eax, [rcx + N_C]
    test eax, eax
    jz .r
    ; turunnya bareng sama naiknya counter, jangan sesudah lompatan keluarnya
    ND rcx, eax
    mov eax, [rcx + N_A]
    call strip
    mov [L(24)], eax
    cmp byte [rcx + N_OP], O_ADD
    jne .r
    mov eax, [rcx + N_RG]
    cmp eax, [rg_cur]
    jne .r
%ifdef CPU_X86
    mov dword [L(0)], 1             ; registernya dikit
%else
    mov dword [L(0)], 3
%endif
    mov esi, [vx_mark]
.l:
    call vstep
    je .r
    call .split
    test ecx, ecx
    jz .l
    ; harus kepake buat alamat
    mov [L(4)], eax
    mov [L(8)], edx
    mov [L(12)], esi
    call .address
    mov esi, [L(12)]
    test eax, eax
    jz .l
    ; yang dipake angkanya yang paling gede. sisanya tinggal dikurangin, jadi pas alamatnya
    ; kepake penghitungnya ga mungkin minus
    mov esi, [vx_mark]
.max:
    call vstep
    je .max_ok
    call .split
    test ecx, ecx
    jz .max
    cmp eax, [L(4)]
    jne .max
    mov ecx, edx
    sub ecx, [L(8)]
    jo .max
    cmp ecx, 0
    jle .max
    cmp ecx, FOLD_MAX               ; kejauhan: bukan tetangganya
    ja .max
    mov [L(8)], edx
    jmp .max
.max_ok:
    ; isinya di putaran pertama
    mov ecx, [L(8)]
    call mk_const
    mov r13d, eax
    MK O_SUB, r13d, [L(20)], 0
    mov r13d, [L(4)]
    test r13d, r13d
    jz .init
    MK O_ADD, r13d, eax, 0
.init:
    mov r13d, eax
    push qword [ins_at]
    push qword [ins_at]
    ND rax, [vx_mark]
    mov eax, [rax + N_NEXT]
    mov [ins_at], eax
    mov ecx, r13d
    call phi_head
    mov r13d, eax
    ; jangkauannya: dasar + angka - counter
    mov rbx, rdx
    mov ecx, [L(8) + 16]
    mov edx, ecx
    mov eax, [L(4) + 16]
    test eax, eax
    jz .rng_cnt
    add rax, [ir]
    add ecx, [rax + N_LO]
    jo .rng_all
    add edx, [rax + N_HI]
    jo .rng_all
.rng_cnt:
    ND rax, r12d
    sub ecx, [rax + N_HI]
    jo .rng_all
    sub edx, [rax + N_LO]
    jno .rng_put
.rng_all:
    mov ecx, INT_MIN
    mov edx, INT_MAX
.rng_put:
    mov [rbx + N_LO], ecx
    mov [rbx + N_HI], edx
    mov eax, [L(24) + 16]
    mov [ins_at], eax
    mov ecx, [L(16) + 16]
    neg ecx
    call mk_const
    mov r14d, eax
    mov ecx, O_ADD
    call nd_new
    mov [rax + N_A], r13d
    mov [rax + N_B], r14d
    mov r14d, edx
    pop rcx
    pop rcx
    mov [ins_at], ecx
    mov ecx, r14d
    mov edx, r13d
    mov r8d, [vx_end]
    call arg_new
    ; semua yang beda angkanya doang
    mov esi, [vx_mark]
.same:
    call vstep
    je .mem
    call .split
    test ecx, ecx
    jz .same
    cmp eax, [L(4)]
    jne .same
    mov r14d, edx
    sub r14d, [L(8)]
    mov [rbx + N_A], r13d
    xor eax, eax
    mov [rbx + N_B], eax
    mov [rbx + N_C], eax
    mov [rbx + N_D], eax
    mov [rbx + N_AUX], ax
    mov byte [rbx + N_OP], O_PI
    test r14d, r14d
    jz .same
    mov ecx, r14d
    call mk_const
    mov [rbx + N_B], eax
    mov byte [rbx + N_OP], O_ADD
    jmp .same
.mem:
    ; angkanya dilebur ke alamat
    mov esi, [vx_mark]
.m:
    call vstep
    je .next
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_LOAD
    je .m_go
    cmp eax, O_STORE
    jne .m
.m_go:
    mov eax, [rbx + N_A]
    test eax, eax
    jz .m
    call strip
    cmp byte [rcx + N_OP], O_ADD
    jne .m
    mov r14, rcx
    ND rdx, [r14 + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .m
    mov r15d, [rdx + N_LO]
    mov eax, [r14 + N_A]
    call strip
    cmp eax, r13d
    jne .m
    add r15d, [rbx + N_D]
%ifndef CPU_X86
    ; alamat 64-bit: angkanya harus kecil, penghitungnya ga boleh minus. index mulai dari 1, jadi
    ; aman kalo ga ditambah lebih dari 1
    lea eax, [r15d + FOLD_MAX]
    cmp eax, FOLD_MAX * 2
    ja .m
    cmp r15d, 1
    jle .m_ok
    ND rax, r13d
    mov ecx, [rax + N_LO]
    test ecx, ecx
    js .m
    mov ecx, [rax + N_HI]
    add ecx, r15d
    jo .m
.m_ok:
%endif
    mov [rbx + N_A], r13d
    mov [rbx + N_D], r15d
    jmp .m
.next:
    mov esi, [L(12)]
    dec dword [L(0)]
    jnz .l
.r:
    ENDF
; node rbx = dasar eax + angka edx - counter r12d? ecx = 1 kalo iya. dasar 0 = angka doang
.split:
    cmp byte [rbx + N_OP], O_SUB
    jne .no
    test byte [rbx + N_FL], FL_VEC
    jnz .no
    xor r8d, r8d
    mov eax, [rbx + N_B]
    call strip
    cmp eax, r12d
    je .base
    cmp byte [rcx + N_OP], O_ADD
    jne .no
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .no
    sub r8d, [rdx + N_LO]
    mov eax, [rcx + N_A]
    call strip
    cmp eax, r12d
    jne .no
.base:
    mov eax, [rbx + N_A]
    call strip
    cmp byte [rcx + N_OP], O_ADD
    jne .b_1
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .b_1
    add r8d, [rdx + N_LO]
    mov eax, [rcx + N_A]
    call strip
.b_1:
    cmp byte [rcx + N_OP], O_CONST
    jne .b_2
    add r8d, [rcx + N_LO]
    xor eax, eax
    jmp .yes
.b_2:
    ; dasarnya dari luar loop
    push rbx
    push rbx
    mov rbx, rcx
    mov r9d, eax
    call carry_in
    pop rbx
    pop rbx
    jnz .no
    mov eax, r9d
.yes:
    mov edx, r8d
    mov ecx, 1
    ret
.no:
    xor ecx, ecx
    ret
; ada yang make node esi buat alamat? eax = 1 kalo iya
.address:
    mov r13d, esi
    mov esi, [vx_mark]
.a:
    call vstep
    je .a_no
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_LOAD
    je .a_go
    cmp eax, O_STORE
    jne .a
.a_go:
    mov eax, [rbx + N_A]
    test eax, eax
    jz .a
    call strip
    cmp eax, r13d
    jne .a
    mov eax, 1
    ret
.a_no:
    xor eax, eax
    ret

; node eax (udah dikupas) naik berapa tiap putaran -> edx. ecx = 0 kalo ga tetap
FUNC carry_step
    mov esi, eax
    ND rbx, eax
    call carry_in
    mov ecx, 1
    mov edx, 0
    jz .r
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_PHI
    je .phi
    cmp eax, O_SHL
    je .shl
    cmp eax, O_ADD
    je .two
    cmp eax, O_SUB
    jne .no
.two:
    mov eax, [rbx + N_A]
    call strip
    call carry_step
    test ecx, ecx
    jz .no
    mov edi, edx
    mov eax, [rbx + N_B]
    call strip
    call carry_step
    test ecx, ecx
    jz .no
    cmp byte [rbx + N_OP], O_ADD
    je .add
    neg edx
.add:
    add edx, edi
    jmp .r
.shl:
    mov eax, [rbx + N_A]
    call strip
    call carry_step
    test ecx, ecx
    jz .no
    mov ecx, [rbx + N_C]
    shl edx, cl
    mov ecx, 1
    jmp .r
.phi:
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
    cmp byte [rcx + N_OP], O_ADD
    jne .no
    mov rdi, rcx
    mov eax, [rdi + N_A]
    call strip
    cmp eax, esi
    jne .no
    ND rcx, [rdi + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .no
    mov edx, [rcx + N_LO]
    mov ecx, 1
    jmp .r
.no:
    xor ecx, ecx
.r:
    ENDF

; nilai node eax di putaran pertama -> eax
FUNC carry_start
    mov esi, eax
    ND rbx, eax
    call carry_in
    mov eax, esi
    jz .r
    movzx edi, byte [rbx + N_OP]
    cmp edi, O_PHI
    je .phi
    mov eax, [rbx + N_A]
    call strip
    call carry_start
    mov esi, eax
    cmp edi, O_SHL
    je .shl
    mov eax, [rbx + N_B]
    call strip
    call carry_start
    cmp edi, O_SUB
    je .sub
    MK O_ADD, esi, eax, 0
    jmp .r
.sub:
    MK O_SUB, esi, eax, 0
    jmp .r
.shl:
    MK O_SHL, esi, 0, [rbx + N_C]
    jmp .r
.phi:
    ND rcx, [rbx + N_A]
    mov eax, [rcx + N_A]
.r:
    ENDF

; node rbx ada di dalam loopnya? nz kalo iya
carry_in:
    cmp byte [rbx + N_OP], O_CONST
    je .r
    mov eax, [rbx + N_RG]
.up:
    cmp eax, [rg_cur]
    je .in
    ND rcx, eax
    mov eax, [rcx + RG_PAR]
    test eax, eax
    jnz .up
    ret
.in:
    mov eax, 1
    test eax, eax
.r:
    ret

; ecx = nilai awal. phi di kepala loop region sekarang -> eax = phi, rdx = alamatnya
phi_head:
    push rbx
    push rsi
    mov esi, ecx
    mov ecx, O_PHI
    call nd_new
    mov ebx, edx
    mov ecx, [rg_cur]
    add rcx, [ir]
    mov r8d, [rcx + RG_LOOP]
    mov [rax + N_B], r8d
    mov dword [rax + N_D], -1
    mov ecx, esi
    call flt_flag
    mov [rax + N_FL], cl
    mov ecx, esi
    mov edx, ebx
    call arg_new
    mov eax, ebx
    mov edx, ebx
    add rdx, [ir]
    pop rsi
    pop rbx
    ret

; statement ecx..edx punya 'continue' / 'break' (jenisnya r8d) buat loop ini (bukan loop di dalamnya)?
has_jump:
    cmp ecx, edx
    jae .no
    STMT rax, ecx
    inc ecx
    movzx r9d, word [rax + S_KIND]
    cmp r9d, SK_FOR
    je .skip
    cmp r9d, SK_LOOPS
    je .skip
    cmp r9d, SK_IF
    je .if
    cmp r9d, r8d
    jne has_jump
    cmp word [rax + S_MODE], 0
    jne has_jump
    mov eax, 1
    ret
.if:
    ; if yang ditandain wh_mark nyimpen break
    cmp r8d, SK_BREAK
    jne has_jump
    cmp word [rax + S_MODE], 0
    je has_jump
    mov eax, 1
    ret
.skip:
    mov ecx, [rax + S_PIECES]
    jmp has_jump
.no:
    xor eax, eax
    ret

; statement ecx..edx ada yang keluar lebih jauh dari loopnya (return)? nz kalo iya
has_leave:
    cmp ecx, edx
    jae .no
    STMT rax, ecx
    inc ecx
    cmp word [rax + S_KIND], SK_BREAK
    jne has_leave
    cmp word [rax + S_MODE], 0
    je has_leave
    test ecx, ecx
    ret
.no:
    xor eax, eax
    test eax, eax
    ret

; ---- mau di-unroll berapa kali?

; loop yang barusan dibangun (frame rbx, badan ecx..edx) diputusin nasibnya, dicatat di entri r8
FUNC loop_plan, 16
    cmp dword [ln_dirty], 0
    jne .r                          ; unitnya bakal diulang
    mov r12, r8
    mov esi, ecx
    mov edi, edx
    mov [L(8)], ecx
    mov [L(12)], edx
    mov dword [r12 + PT_CNT], 1
    mov dword [r12 + PT_LO], 1
    mov dword [r12 + PT_HI], 0
    cmp dword [ln_on], 0
    jne .r
    mov r8d, SK_BREAK
    call has_jump
    test eax, eax
    jnz .find
    ; nyari doang, ketemu langsung return
    cmp dword [r12 + PT_SAFE], 8
    je .stay
    mov ecx, esi
    mov edx, edi
    call has_leave
    jz .stay
    ND rcx, [vx_mark]
    ND rcx, [rcx + N_A]
    cmp dword [rcx + N_HI], 32
    jl .stay
    mov ecx, 2
    call ln_make
    test eax, eax
    jnz .leave_ok
    cmp dword [pl_again], 0
    je .stay
    jmp .undecided
.leave_ok:
    mov dword [pl_new], 1
    call vec_analyze
    mov ecx, eax
    mov r13d, 2
    test ecx, ecx
    jnz .v_go
    mov dword [r12 + PT_SAFE], 8
    mov dword [r12 + PT_CNT], 0
    jmp .r
.stay:
    call fc_worth
    mov [r12 + PT_SAFE], eax
    test eax, eax
    jz .no_check
    mov dword [pl_new], 1
    jmp .r
.no_check:
    ; simd dulu. lajurnya dilebarin kalo putarannya sedikit
    xor r13d, r13d
    ND rax, [vx_mark]
    ND rax, [rax + N_A]
    mov ecx, [rax + N_HI]
    cmp ecx, 8
    jg .smooth
    cmp ecx, [rax + N_LO]
    jne .smooth
    call fw_stall
    test eax, eax
    jnz .no_kp
.smooth:
    mov ecx, 1
    call jp_fit
    mov [dr_want], r13d
    mov dword [dr_on], 1
    call vec_analyze
    mov [dr_on], r13d
    mov ecx, eax
    test ecx, ecx
    jz .no_vec
.v_go:
    mov eax, [vx_mark]
    mov [pl_simd], eax
    ND rax, [rbx + CF_MARK]
    ND rax, [rax + N_A]
    mov r8d, [rax + N_HI]
    mov dword [L(0)], 0
    cmp r8d, [rax + N_LO]
    jne .v_loose
    inc dword [L(0)]
.v_loose:
    mov r9d, [vec_max]
    mov edi, ecx
.v_w:
    lea eax, [r9 + r9]
    xor edx, edx
    div ecx
    cmp r8d, eax
    jge .v_ok
    ; putarannya pasti, dan pas (atau sisa satu): sekali jalan juga udah untung
    cmp dword [L(0)], 0
    je .v_narrow
    mov [L(4)], eax
    shr eax, 1
    cmp r8d, eax
    je .v_fit
    inc eax
    cmp r8d, eax
    jne .v_narrow
.v_fit:
    mov eax, [L(4)]
    jmp .v_ok
.v_narrow:
    shl ecx, 1
    cmp ecx, 4
    jbe .v_w
    ; registernya kegedean buat putaran segini: pakai yang 16 byte
    mov ecx, edi
    shr r9d, 1
    cmp r9d, 16
    jae .v_w
    jmp .no_vec
.v_ok:
    shr eax, 1
    test r13d, r13d
    jz .v_set
    mov [r12 + PT_LO], eax
    shl r13d, 8
    or ecx, r13d
    mov [r12 + PT_HI], ecx
    jmp .r
.v_set:
    mov [r12 + PT_LO], eax
    mov edx, [dr_want]
    shl edx, 10
    or edx, ecx
    mov [r12 + PT_HI], edx
    mov dword [pl_new], 1
    ; putarannya pasti dan dikit: salinannya sebanyak putarannya, jadi ga ada loopnya lagi
    mov ecx, eax
    mov dword [vm_pin], 0
    cmp dword [L(0)], 0
    je .v_many
    mov eax, r8d
    xor edx, edx
    div ecx
    cmp edx, 1
    ja .v_many
    cmp eax, 2
    je .v_pin
    cmp eax, 4
    jne .v_many
.v_pin:
    mov [vm_pin], eax
.v_many:
    mov edx, r8d
    call vec_many
    mov [r12 + PT_CNT], eax
    cmp dword [dr_want], 0
    jne .r
    call vec_redo
    shl eax, PH_REDO
    or [r12 + PT_HI], eax
    jmp .r
.no_vec:
    test r13d, r13d
    jnz .r
    call jp_undo
    ; gara-gara nilai dari putaran sebelumnya?
    cmp dword [lp_slow], 0
    jne .kp_done
    cmp dword [lp_shift], 0
    jne .kp_fail
    mov ecx, [L(8)]
    mov edx, [L(12)]
    call has_leave
    jnz .kp_done
    ND rax, [vx_mark]
    ND rax, [rax + N_A]
    cmp dword [rax + N_HI], 64
    jl .kp_done
    call kp_find
    test eax, eax
    jz .kp_done
    call kp_at
    test rax, rax
    jz .kp_done
    cmp dword [rax + PT_CNT], 0
    jne .kp_done
    mov dword [rax + PT_CNT], 1
    mov dword [rax + PT_LO], 1
    inc dword [kp_any]
    mov dword [pl_new], 1
    jmp .kp_done
    ; udah dipisah tetep ga bisa: balik kayak semula
.kp_fail:
    call kp_at
    test rax, rax
    jz .kp_done
    cmp dword [rax + PT_LO], 1
    jne .kp_done
    mov dword [rax + PT_LO], 2
    mov dword [pl_new], 1
.no_kp:
.kp_done:
%ifdef AVX2
    cmp dword [far_hit], 0
    je .no_far
    ND rax, [rbx + CF_MARK]
    ND rax, [rax + N_A]
    cmp dword [rax + N_HI], 16
    jl .no_far
    mov rcx, r12
    mov edx, [vx_mark]
    mov eax, 1
    call far_note
.no_far:
%endif
    mov dword [ld_cost], 0
    mov dword [ld_lcm], 1
    mov dword [ld_rec], 0
    mov eax, [rbx + CF_MARK]
    ND r13, eax                     ; marker loop
    mov esi, [r13 + N_NEXT]
.scan:
    ND rdi, esi
    mov esi, [rdi + N_NEXT]
    movzx eax, byte [rdi + N_OP]
    cmp eax, O_ENDLOOP
    je .scanned
    cmp eax, O_LOOP
    je .lanes
    cmp eax, O_PTEXT
    jae .r
    cmp eax, O_INPUT
    je .r
    cmp eax, O_STREQ
    je .r
    mov ecx, 1
    cmp eax, O_PI
    je .scan
    cmp eax, O_PHI
    je .scan
    cmp eax, O_ARG
    je .scan
    cmp eax, O_MOD
    je .mod
    cmp eax, O_DIV
    je .mod
    cmp eax, O_AND
    je .and
    cmp eax, O_CMP
    je .cmp
.add:
    add [ld_cost], ecx
    jmp .scan
.mod:
    mov eax, [rdi + N_B]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    mov ecx, [rcx + N_LO]
    mov eax, 5
    jne .heavy
    mov edx, [rdi + N_A]
    call .period
    mov eax, 5
.heavy:
    mov ecx, eax
    jmp .add
.and:
    mov eax, [rdi + N_B]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .and_r
    mov ecx, [rcx + N_LO]
    inc ecx
    lea eax, [ecx - 1]
    test eax, ecx
    jnz .and_r
    mov edx, [rdi + N_A]
    call .period
.and_r:
    mov ecx, 1
    jmp .add
.cmp:
    ; x % d == 0 udah jadi x * (1 / d) <= batas: balikin d-nya
    movzx eax, word [rdi + N_AUX]
    cmp eax, C_ULE
    je .cmp_u
    cmp eax, C_UGT
    jne .and_r
.cmp_u:
    mov eax, [rdi + N_A]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_MUL
    jne .and_r
    mov eax, [rcx + N_B]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .and_r
    mov ecx, [rcx + N_LO]
    test ecx, 1
    jz .and_r
    call inverse
    mov ecx, eax
    mov eax, [rdi + N_A]
    add rax, [ir]
    mov edx, [rax + N_A]
    call .period
    jmp .and_r
.scanned:
    ; rantai x = x * a + c atau x = (.. x ..) % m
    xor esi, esi
.slot:
    cmp esi, [rbx + CF_N]
    jae .choose
    mov eax, [rbx + CF_PHI]
    add rax, [ir]
    mov ecx, [rax + rsi * 4]
    inc esi
    test ecx, ecx
    jz .slot
    mov edi, ecx
    ND rax, ecx
    mov eax, [rax + N_A]
    ND rax, eax
    mov eax, [rax + N_C]
    test eax, eax
    jz .slot
    ND rax, eax
    mov eax, [rax + N_A]
    call strip
    cmp byte [rcx + N_OP], O_MOD
    je .chain
    ; + angka dulu, terus * angka
    cmp byte [rcx + N_OP], O_ADD
    jne .is_mul
    mov eax, [rcx + N_A]
    call strip
.is_mul:
    cmp byte [rcx + N_OP], O_MUL
    jne .slot
.chain:
    mov dword [dl_fuel], 60
    mov eax, [rcx + N_A]
    mov edx, edi
    call reaches
    test eax, eax
    jz .slot
    mov dword [ld_rec], 1
    jmp .slot
.choose:
    mov eax, [r13 + N_A]
    ND rcx, eax
    mov r14d, [rcx + N_HI]          ; putaran paling banyak
    mov edi, [ld_cost]
    ; jumlah putarannya pasti dan sedikit: dijembrengin semua
    cmp r14d, [rcx + N_LO]
    jne .many
    cmp r14d, 8
    ja .many
    mov eax, r14d
    imul eax, edi
    mov ecx, 80
    cmp dword [bu_on], 0
    je .all
    mov ecx, 200
.all:
    cmp eax, ecx
    ja .many
    mov esi, r14d
    jmp .set
.lanes:
    ; loop dalamnya berenti sendiri-sendiri? kalo udah ada yang jadi simd di dalam ga usah
    mov eax, [pl_simd]
    cmp eax, [vx_mark]
    ja .r
    ND rcx, [r13 + N_A]
    cmp dword [rcx + N_HI], 16
    jl .r
    mov r13d, 1
    jmp .try
.find:
    ; ada break-nya: loop pencarian?
    ND rcx, [vx_mark]
    ND rcx, [rcx + N_A]
    cmp dword [rcx + N_HI], 32
    jl .r
    mov r13d, 2
.try:
    mov ecx, r13d
    call ln_make
    test eax, eax
    jnz .lane_ok
    cmp dword [pl_again], 0
    je .find_no
.undecided:
    mov [r12 + PT_LO], eax          ; belum jadi diputusin
    mov [r12 + PT_CNT], eax
    jmp .r
.lane_ok:
    mov dword [pl_new], 1
    call vec_analyze
    mov ecx, eax
    test ecx, ecx
    jnz .v_go
    jmp .r
    ; belum bisa simd: siapa tau cuma gara-gara cek batasnya
.find_no:
    cmp r13d, 2
    jne .r
    call fc_worth
    test eax, eax
    jz .r
    mov [r12 + PT_SAFE], eax
    mov dword [pl_new], 1
    jmp .r
.many:
    ; isi arraynya bakal dipegang: disalin beberapa kali malah nambah bacaan
    mov ecx, [bl_stmt]
    xor edx, edx
    call pj_hold
    test eax, eax
    jnz .r
    mov esi, [ld_lcm]
    mov eax, esi
    imul eax, edi
    cmp eax, 1500
    jbe .lcm_ok
    mov esi, 1
.lcm_ok:
    cmp dword [ld_rec], 0
    je .rec_no
    ; kelipatan 4
    mov eax, esi
    and eax, 3
    test eax, eax
    jz .rec_no
    mov eax, esi
    shl eax, 1
    test esi, 1
    jz .rec_try
    shl eax, 1
.rec_try:
    mov ecx, eax
    imul ecx, edi
    cmp ecx, 400
    ja .rec_no
    mov esi, eax
.rec_no:
    ; badannya kecil banget: digandain biar ongkos muter sama tukeran registernya kebagi
    cmp esi, 1
    jne .worth
    cmp r14d, 32
    jl .r
    mov esi, 4
    cmp edi, 14
    ja .big
    ; putarannya udah pasti banyak: sisanya ga kerasa
    ND rcx, [r13 + N_A]
    cmp dword [rcx + N_LO], 512
    jl .worth
    mov esi, 8
    jmp .worth
.big:
    mov esi, 2
    cmp edi, 20
    jbe .worth
    mov esi, 1
.worth:
    ; putarannya kudu cukup banyak biar ada gunanya
    lea eax, [rsi + rsi]
    cmp r14d, eax
    jl .r
.set:
    cmp esi, 1
    jbe .r
    mov [r12 + PT_LO], esi
    mov dword [pl_new], 1
.r:
    ENDF
; node edx % ecx: kalo nilainya jalan bareng counter, ikutin periodenya
.period:
    cmp ecx, 2
    jl .p_r
    cmp ecx, 64
    ja .p_r
    push rsi
    push rdi
    push r14
    push r15
    mov esi, ecx
    mov ecx, edx
    call cong
    cmp edx, 0
    jle .p_out
    ; perlu salinan sebanyak ecx / gcd(ecx, langkahnya)
    mov ecx, esi
    call gcd
    mov ecx, eax
    mov eax, esi
    xor edx, edx
    div ecx
    mov esi, eax
    ; lcm sama yang udah ada
    mov ecx, eax
    mov edx, [ld_lcm]
    call gcd
    mov ecx, eax
    mov eax, esi
    xor edx, edx
    div ecx
    imul eax, [ld_lcm]
    cmp eax, 60
    ja .p_out
    mov [ld_lcm], eax
.p_out:
    pop r15
    pop r14
    pop rdi
    pop rsi
.p_r:
    ret

; ecx = angka ganjil -> eax = kebalikannya, ecx * eax = 1 (mod 2^32)
inverse:
    mov eax, ecx
    mov r8d, 4
.l:
    mov edx, ecx
    imul edx, eax
    neg edx
    add edx, 2
    imul eax, edx
    dec r8d
    jnz .l
    ret

; ecx, edx (> 0) -> eax = fpb
gcd:
    mov eax, ecx
    mov ecx, edx
.l:
    test ecx, ecx
    jz .r
    xor edx, edx
    div ecx
    mov eax, ecx
    mov ecx, edx
    jmp .l
.r:
    ret

; nilai eax dihitung dari node edx (lewat tambah / kali / sisa bagi)? eax = 1 kalo iya
FUNC reaches
    mov edi, edx
    dec dword [dl_fuel]
    js .no
    call strip
    cmp eax, edi
    je .yes
    mov rbx, rcx
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ADD
    je .two
    cmp eax, O_SUB
    je .two
    cmp eax, O_MUL
    je .one
    cmp eax, O_SHL
    je .one
    cmp eax, O_MOD
    je .one
    jmp .no
.two:
    mov eax, [rbx + N_B]
    mov edx, edi
    call reaches
    test eax, eax
    jnz .r
.one:
    mov eax, [rbx + N_A]
    mov edx, edi
    call reaches
    jmp .r
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; node ecx = kelipatan edx + eax (hasilnya eax, edx). edx = -1 kalo ga ketauan, 0 = pasti eax
FUNC cong
    mov eax, ecx
    call strip
    mov rbx, rcx
    mov esi, eax
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_CONST
    je .const
    cmp eax, O_PHI
    je .phi
    cmp eax, O_ADD
    je .add
    cmp eax, O_MUL
    je .mul
    cmp eax, O_SHL
    je .shl
.no:
    xor eax, eax
    mov edx, -1
    jmp .r
.const:
    mov eax, [rbx + N_LO]
    xor edx, edx
    jmp .r
.phi:
    ; counter loop: mulai dari angka pasti, naik tetap
    mov eax, [rbx + N_B]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_LOOP
    jne .no
    cmp [rcx + N_C], esi
    jne .no
    mov edx, [rcx + N_D]
    mov eax, [rbx + N_A]
    ND rcx, eax
    mov eax, [rcx + N_A]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .no
    mov eax, [rcx + N_LO]
    jmp .r
.add:
    ; jumlahnya ga boleh muter
    mov eax, [rbx + N_A]
    ND rsi, eax
    mov eax, [rbx + N_B]
    ND rdi, eax
    mov eax, [rsi + N_LO]
    add eax, [rdi + N_LO]
    jo .no
    mov eax, [rsi + N_HI]
    add eax, [rdi + N_HI]
    jo .no
    mov ecx, [rbx + N_A]
    call cong
    cmp edx, -1
    je .no
    mov r12d, eax
    mov r13d, edx
    mov ecx, [rbx + N_B]
    call cong
    cmp edx, -1
    je .no
    add r12d, eax
    jo .no
    ; fpb kedua langkahnya
    mov ecx, r13d
    test ecx, ecx
    jz .add_r
    test edx, edx
    jz .add_l
    call gcd
    mov edx, eax
    jmp .add_r
.add_l:
    mov edx, r13d
.add_r:
    mov eax, r12d
    jmp .r
.shl:
    mov ecx, [rbx + N_C]
    cmp ecx, 30
    ja .no
    mov r12d, 1
    shl r12d, cl
    jmp .scale
.mul:
    mov eax, [rbx + N_B]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .no
    mov r12d, [rcx + N_LO]
    cmp r12d, 0
    jle .no
.scale:
    mov eax, [rbx + N_A]
    ND rsi, eax
    mov eax, [rsi + N_LO]
    IMULO eax, r12d, .no
    mov eax, [rsi + N_HI]
    IMULO eax, r12d, .no
    mov ecx, [rbx + N_A]
    call cong
    cmp edx, -1
    je .no
    IMULO eax, r12d, .no
    mov ecx, edx
    IMULO ecx, r12d, .no
    mov edx, ecx
.r:
    ENDF
