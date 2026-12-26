; panggilan fungsi. fungsi kecil ditempel langsung: badannya dibangun di tempat manggilnya, modalnya
; tinggal nilai ssa biasa. jadi optimizernya ngeliat semuanya, kayak ditulis tangan di situ.
; yang gede atau rekursif ditulis sekali jadi unit sendiri, terus dipanggil beneran:
;   - angka / bool: beberapa yang pertama lewat register, sisanya dititipin di variabel modalnya.
;     hasilnya balik di register pertama. register lain ga boleh berubah.
;   - teks: ditaruh di variabel modalnya (rekursif: di kotak titipan), hasilnya di FN_OUT.
;   - variabel program yang disentuh fungsi kayak gini selalu ada di memori selama unit itu:
;     dianggap array berisi satu, jadi semua urusan urutan baca tulisnya udah keurus

; berapa modal angka yang lewat register, sama register mana yang harus dijaga fungsinya kalo dipake
%ifdef CPU_X86
%define FPAR_MAX 2
%define R_SAVE 0xE8
%elifdef CPU_X64
%define FPAR_MAX 3
%define R_SAVE 0xFEE8
%else
%define FPAR_MAX 3
%define R_SAVE 0x0FF8F0FF
%endif
%define REC_STACK 0x4000000     ; jatah stack kalo ada yang rekursif
; windows x64 / x86 minta stack segitu ke os-nya, yang lain pakai memori programnya sendiri
%ifdef CPU_ARM64
%define OWN_STACK
%elifndef OS_WINDOWS
%define OWN_STACK
%endif

BSS
b_fn     resd 1                 ; badan fungsi mana yang lagi dibangun + 1, 0 = program utama
fn_extra resd 1                 ; kira-kira nambah berapa token gara-gara ditempel
fu_id    resd 1                 ; unit ini badan fungsi mana + 1, 0 = program utama
u_calls  resd 1                 ; 1 = ada panggilan beneran di unit ini
g_rec    resd 1                 ; 1 = ada fungsi rekursif, stacknya dijaga
g_fvec   resd 1                 ; 1 = ada fungsi yang ada loopnya: hasil ngecek avx2 disimpen
fu_max   resd 1                 ; stack semua fungsi dijumlahin: paling banyak segini sebelum dicek lagi
fu_save  resd 1                 ; register yang disimpen fungsi ini
fu_frm   resd 1                 ; stack buat nilai yang ga kebagian register
fu_reg   resd 1                 ; teks sama array yang disalin ke stack: alamat, panjang
fu_regn  resd 1
fu_str   resd 1                 ; bagian teksnya, kalo ada yang disambung: alamat, panjang
fu_strn  resd 1
; tinggal satu panggilan ke dirinya sendiri: ga usah call / ret. yang masih dipake ditaruh di stack,
; terus lompat ke awal. pas return: stacknya udah balik ke dasar berarti beneran selesai, kalo belum
; lompat ke belakang panggilannya
%ifdef CPU_ARM64
FU_PAD equ 1 << 10              ; register modal: abis manggil emang ga kepake
%else
FU_PAD equ 1 << 1
%endif
fu_own   resd 1                 ; node panggilannya, 0 = pake call biasa
fu_live  resd 1                 ; register yang masih dipake sesudahnya
fu_base  resd 1                 ; alamat catatan dasar stacknya
fu_top   resd 1                 ; label awal badannya
fu_back  resd 1                 ; label belakang panggilannya
fu_door  resd 1                 ; tempat pesan kebanyakan rekursinya
fd_link  resd 1                 ; O_DEEP terakhir yang nunggu alamat pesannya, nyambung ke yang sebelumnya
fu_tail  resd 1                 ; ujung pesan yang dipake bareng, 0 = belum ada
fa_node  resd 1                 ; node bohongan yang tempatnya register modal
gm_list  resq 1                 ; variabel program yang disentuh fungsi yang dipanggil beneran
gm_flag  resq 1                 ; per variabel: 1 = ada di daftar itu
gm_n     resd 1
CODE

; semua yang ditempel dijumlahin, buat nentuin gedenya memori. sekalian nyari apa aja yang perlu
; dijaga gara-gara ada panggilan beneran
FUNC fn_total
    xor eax, eax
    mov ecx, [g_ncalls]
.l:
    test ecx, ecx
    jz .sum
    dec ecx
    mov edx, ecx
    shl rdx, 4
    add rdx, [g_calls]
    mov edx, [rdx + 4]
    FNP r8, edx
    test dword [r8 + FN_FLAG], FF_REAL
    jnz .l
    add eax, [r8 + FN_COST]
    cmp eax, 0x400000
    jb .l
.sum:
    mov [fn_extra], eax
    cmp dword [g_nfn], 0
    je .r
    ; yang ditempel tapi di dalamnya ada panggilan beneran
.again:
    xor edi, edi
    xor esi, esi
.f:
    cmp esi, dword [g_nfn]
    jae .f_done
    FNP rbx, esi
    inc esi
    mov eax, [rbx + FN_FLAG]
    test eax, FF_USED
    jz .f
    test eax, FF_REC
    jz .f_go
    mov dword [g_rec], 1
.f_go:
    and eax, FF_REAL | FF_LOOP
    cmp eax, FF_REAL | FF_LOOP
    jne .f_vec
    mov dword [g_fvec], 1
.f_vec:
    mov eax, [rbx + FN_FLAG]
    test eax, FF_CALLS
    jnz .f
    mov r12d, [rbx + FN_CLO]
.c:
    cmp r12d, [rbx + FN_CHI]
    jae .f
    mov eax, r12d
    shl rax, 4
    add rax, [g_calls]
    FNP rdx, [rax + 4]
    inc r12d
    test dword [rdx + FN_FLAG], FF_REAL | FF_CALLS
    jz .c
    or dword [rbx + FN_FLAG], FF_CALLS
    inc edi
    jmp .f
.f_done:
    test edi, edi
    jnz .again
    ; variabel program yang bisa disentuh dari dalam panggilan
    mov ecx, dword [g_nvars]
    lea ecx, [rcx * 8 + 16]
    call mem_alloc
    mov [gm_list], rax
    mov ecx, dword [g_nvars]
    lea rax, [rax + rcx * 4 + 8]
    mov [gm_flag], rax
    xor esi, esi
.v:
    cmp esi, dword [g_nfn]
    jae .r
    mov ecx, esi
    FNP rbx, esi
    inc esi
    mov eax, [rbx + FN_FLAG]
    and eax, FF_REAL | FF_USED
    cmp eax, FF_REAL | FF_USED
    jne .v
    call fb_of
    mov r12, rax
    xor edi, edi
.w:
    mov rcx, r12
    mov edx, edi
    call fb_next
    mov edi, edx
    cmp eax, -1
    je .v
    VARP rdx, eax
    cmp dword [rdx + VR_ALEN], 0
    jne .w
    cmp word [rdx + VR_TYPE], TY_STR
    je .w
    mov rdx, [gm_flag]
    cmp dword [rdx + rax * 4], 0
    jne .w
    mov dword [rdx + rax * 4], 1
    mov rdx, [gm_list]
    mov ecx, [gm_n]
    mov [rdx + rcx * 4], eax
    inc dword [gm_n]
    jmp .w
.r:
    ENDF

; ecx = 1: variabel yang disentuh fungsi jadi isi memori, 0: balik jadi variabel biasa (isinya ga ketauan)
gm_go:
    mov r8d, [gm_n]
.l:
    dec r8d
    js .r
    mov rax, [gm_list]
    mov edx, [rax + r8 * 4]
    VARP rax, edx
    mov [rax + VR_ALEN], ecx
    test ecx, ecx
    jnz .l
    movzx r9d, word [rax + VR_TYPE]
    push rcx
    mov ecx, INT_MIN
    mov eax, INT_MAX
    cmp r9d, TY_BOOL
    jne .set
    xor ecx, ecx
    mov eax, 1
.set:
    mov r9, [v_lo]
    mov [r9 + rdx * 4], ecx
    mov r9, [v_hi]
    mov [r9 + rdx * 4], eax
    pop rcx
    jmp .l
.r:
    ret

; satu unit program utama: statement ecx..edx
FUNC unit_go
    mov esi, ecx
    mov edi, edx
    cmp dword [gm_n], 0
    je .plain
    mov ebx, ecx
.s:
    cmp ebx, edi
    jae .plain
    STMT rax, ebx
    cmp word [rax + S_KIND], SK_DEF
    jne .c
    mov ebx, [rax + S_PIECES]
    jmp .s
.c:
    mov ecx, ebx
    call calls_in
    inc ebx
.n:
    test eax, eax
    jz .s
    dec eax
    shl rax, 4
    add rax, [g_calls]
    FNP rcx, [rax + 4]
    mov eax, [rax + 8]
    test dword [rcx + FN_FLAG], FF_REAL | FF_CALLS
    jz .n
    mov ecx, 1
    call gm_go
    mov ecx, esi
    mov edx, edi
    call do_unit
    xor ecx, ecx
    call gm_go
    jmp .r
.plain:
    mov ecx, esi
    mov edx, edi
    call do_unit
.r:
    ENDF

; semua fungsi yang dipanggil beneran, satu-satu
FUNC fn_units
    xor esi, esi
.f:
    cmp esi, dword [g_nfn]
    jae .r
    mov ecx, esi
    FNP rbx, esi
    inc esi
    mov eax, [rbx + FN_FLAG]
    and eax, FF_REAL | FF_USED
    cmp eax, FF_REAL | FF_USED
    jne .f
    call fn_unit
    jmp .f
.r:
    ENDF

; fungsi ecx jadi satu unit
FUNC fn_unit, 16
    mov esi, ecx
    FNP rbx, ecx
    mov eax, [frame_max]
    mov [L(0)], eax
    mov eax, [tmp_va]
    mov [L(4)], eax
    mov eax, [tmp_max]
    mov [L(8)], eax
    mov eax, [rbx + FN_TMP]
    add eax, [data_va]
    mov [tmp_va], eax
    mov dword [tmp_max], 0
    lea eax, [esi + 1]
    mov [fu_id], eax
    cmp dword [sweep], 0
    jne .go
    mov rcx, rbx
    call c_door
    mov rax, [o_ptr]
    sub rax, [o_base]
    mov [rbx + FN_AT], eax
    ; kodenya dari luar: badan tiruannya ga dipake
    cmp dword [rbx + FN_EXT], 0
    je .go
    mov rcx, rbx
    call c_ext
    jmp .done
.go:
    mov edi, [rbx + FN_STMT]
    mov ecx, esi
    call fs_func
    mov r12d, eax
    mov ecx, 1
    call gm_go
    mov ecx, [rbx + FN_STMT]
    STMT rdx, ecx
    mov edx, [rdx + S_PIECES]
    inc ecx
    call do_unit
    test r12d, r12d
    jz .own
    mov [rbx + FN_STMT], edi
    call fs_leave
.own:
    xor ecx, ecx
    call gm_go
.done:
    mov eax, [tmp_max]
    cmp eax, [rbx + FN_COST]
    ja too_large
    mov eax, [L(0)]
    mov [frame_max], eax
    mov eax, [L(4)]
    mov [tmp_va], eax
    mov eax, [L(8)]
    mov [tmp_max], eax
    xor eax, eax
    mov [fu_id], eax
    mov [b_fn], eax
    ENDF

; alamat semua fungsi udah ketauan: panggilannya diisi. sekalian yang loncat ke pesan kebanyakan rekursi
FUNC fn_link
    mov edi, [fd_link]
    test edi, edi
    jz .fns
    call c_tail
.deep:
    mov ecx, edi
    mov edx, [fu_tail]
    mov rax, [g_image]
    sub rax, [o_base]
    add edx, eax
    call c_aim
%ifdef CPU_ARM64
    ; bukan panggilan: b, bukan bl
    mov rcx, [g_image]
    and dword [rcx + rdi], 0x7FFFFFFF
%endif
    mov edi, eax
    test edi, edi
    jnz .deep
.fns:
    xor esi, esi
.f:
    cmp esi, dword [g_nfn]
    jae .r
    FNP rbx, esi
    inc esi
    mov edi, [rbx + FN_LINK]
.l:
    test edi, edi
    jz .f
    mov ecx, edi
    mov edx, [rbx + FN_AT]
    call c_aim
    mov edi, eax
    jmp .l
.r:
    ENDF

; panggilan / ujung fungsi di node rbx: operandnya enaknya langsung dihitung di register yang diminta
FUNC fn_hint
    lea rdi, [fret_reg]
    mov esi, 1
    cmp byte [rbx + N_OP], O_RET
    je .go
    movzx esi, word [rbx + N_AUX]
    shr esi, 8
    lea rdi, [fpar_regs]
.go:
    lea r12, [rbx + N_A]
.l:
    dec esi
    js .r
    movzx ecx, byte [rdi]
    inc rdi
    mov eax, [r12]
    add r12, 4
    test eax, eax
    jz .l
    ND rdx, eax
    test byte [rdx + N_FL], FL_VEC
    jnz .l
    cmp dword [rdx + N_MAP], 0
    jne .l
    inc ecx
    mov [rdx + N_MAP], ecx
    jmp .l
.r:
    ENDF

; modal register node panggilan rbx disalin ke tempatnya, sekaligus
FUNC fn_args
    mov dword [mv_n], 0
    movzx r13d, word [rbx + N_AUX]
    shr r13d, 8
    xor esi, esi
.l:
    cmp esi, r13d
    jae .go
    mov edi, [rbx + rsi * 4 + N_A]
    mov r12d, esi
    shl r12d, 6
    add r12d, [fa_node]
    ND rax, r12d
    mov byte [rax + N_OP], O_LOADV
    lea rcx, [fpar_regs]
    movzx ecx, byte [rcx + rsi]
    mov [rax + N_LOC], ecx
    inc esi
    mov rcx, rax
    ND rax, edi
    call same_place
    jz .l
    mov rax, [mv_tab]
    mov ecx, [mv_n]
    inc dword [mv_n]
    mov [rax + rcx * 8], r12d
    mov [rax + rcx * 8 + 4], edi
    jmp .l
.go:
    call do_moves
    ENDF

; unit ini badan fungsi: register mana aja yang harus dijaga, stacknya berapa
FUNC fn_frame
    mov eax, [fu_id]
    dec eax
    FNP r12, eax
    xor edi, edi
    mov esi, H_FIRST
.n:
    ND rbx, esi
    mov esi, [rbx + N_NEXT]
    cmp esi, H_LAST
    je .kr
    ND rbx, esi
    cmp byte [rbx + N_OP], O_ARG
    jae .n
    test byte [rbx + N_FL], FL_FUSE
    jnz .n
    mov ecx, [rbx + N_LOC]
    call .use
    jmp .n
    ; angka yang ditaruh di register sepanjang loop
.kr:
    lea rbx, [kr_tab]
    mov esi, [kr_n]
.k:
    dec esi
    js .set
    mov ecx, [rbx + 4]
    add rbx, 16
    call .use
    jmp .k
.set:
    and edi, R_SAVE
    mov [fu_save], edi
    mov eax, [ra_frame]
    add eax, 15
    and eax, -16
    mov [fu_frm], eax
    mov eax, [r12 + FN_REG]
    add eax, [data_va]
    mov [fu_reg], eax
    xor eax, eax
    test dword [r12 + FN_FLAG], FF_REC
    jz .regn
    mov eax, [tmp_max]
    shl eax, 4
    add eax, [r12 + FN_REGN]
.regn:
    mov [fu_regn], eax
    mov dword [fu_strn], 0
    test eax, eax
    jz .strn
    cmp dword [g_join], 0
    je .strn
    mov ecx, [r12 + FN_STRS]
    mov edx, ecx
    add edx, [data_va]
    mov [fu_str], edx
    sub ecx, [r12 + FN_REG]
    mov edx, eax
    sub edx, ecx
    mov [fu_strn], edx
.strn:
    mov dword [fu_own], 0
    test eax, eax
    jnz .full
    test dword [r12 + FN_FLAG], FF_REC
    jz .full
    call .own
    mov eax, [fu_regn]
.full:
    cmp dword [o_pass], 0
    je .r
    add eax, [fu_frm]
    add eax, 256
    add [fu_max], eax
.r:
    ENDF
; cari panggilan ke dirinya sendiri: harus pas satu
.own:
    mov eax, [r12 + FN_BASE]
    add eax, [data_va]
    mov [fu_base], eax
    xor edi, edi
    mov r13d, [fu_id]
    dec r13d
    mov esi, H_FIRST
.o_l:
    ND rbx, esi
    mov esi, [rbx + N_NEXT]
    cmp esi, H_LAST
    je .o_done
    ND rbx, esi
    cmp byte [rbx + N_OP], O_INPUT
    jne .o_l
    cmp byte [rbx + N_AUX], 2
    jne .o_l
    cmp [rbx + N_D], r13d
    jne .o_l
    test edi, edi
    jnz .o_r
    mov edi, esi
    jmp .o_l
.o_done:
    test edi, edi
    jz .o_r
    mov [fu_own], edi
    ; register yang kepake pas di tengah panggilannya. yang dirusak panggilannya emang kosong
    ND rbx, edi
    mov ecx, [rbx + N_POS]
    mov r13d, ecx
    lea ecx, [ecx * 4 + 1]
    mov edx, ecx
    shr edx, 5
    and ecx, 31
    mov rax, [ra_bits]
    lea rsi, [rax + rdx * 4]
    mov r8d, [ra_words]
    xor edi, edi
    xor ebx, ebx
.o_reg:
    mov eax, [rsi]
    lea rsi, [rsi + r8 * 4]
    shr eax, cl
    and eax, 1
    push rcx
    mov ecx, ebx
    shl eax, cl
    pop rcx
    or edi, eax
    inc ebx
    cmp ebx, VEC0
    jb .o_reg
    ; sama angka yang nempel di register selama loop di sekitarnya
    lea rbx, [kr_tab]
    mov esi, [kr_n]
.o_kr:
    dec esi
    js .o_set
    ND rax, [rbx + 8]
    mov ecx, [rbx + 4]
    add rbx, 16
    cmp r13d, [rax + N_POS]
    jb .o_kr
    ND rax, [rax + N_B]
    cmp r13d, [rax + N_POS]
    ja .o_kr
    call .use
    jmp .o_kr
.o_set:
    and edi, [fu_save]
    jnz .o_live
    ; ga ada yang disimpen: tetep harus ada isinya, biar stacknya beda sama dasarnya
    mov edi, FU_PAD
.o_live:
    mov [fu_live], edi
.o_r:
    ret
.use:
    cmp ecx, VEC0
    jae .u_r
    mov eax, 1
    shl eax, cl
    or edi, eax
.u_r:
    ret

; badan fungsi fu_id jadi isi unit ini
FUNC fn_body, 8
    mov eax, [fu_id]
    mov [b_fn], eax
    dec eax
    mov rcx, [in_stk]
    mov [rcx], eax
    mov dword [in_n], 1
    FNP r12, eax
    xor eax, eax
    mov [b_top], eax
    mov [b_stmt], eax
    mov [tmp_str], eax
    call fn_fresh
    ; modalnya diambil dari tempat titipan. yang di register duluan, sebelum ada yang ngerusak
    mov dword [L(0)], 0
.kind:
    xor edi, edi
    xor esi, esi
.par:
    cmp esi, [r12 + FN_NPAR]
    jae .kind_n
    mov ebx, [r12 + FN_PAR]
    add ebx, esi
    shl rbx, 4
    add rbx, [g_pars]
    inc esi
    mov eax, 2
    cmp dword [rbx + PR_TYPE], TY_STR
    je .is
    ; pecahan ga lewat register
    mov eax, 1
    cmp dword [rbx + PR_TYPE], TY_FLOAT
    je .is
    xor eax, eax
    inc edi
    cmp edi, FPAR_MAX
    jbe .is
    inc eax
.is:
    cmp eax, [L(0)]
    jne .par
    cmp eax, 2
    je .str
    mov edx, [rbx + PR_VAR]
    mov rcx, [av_par]
    cmp byte [rcx + rdx], AP_SAME
    jne .load
    ; semua pemanggilnya ngirim angka yang sama
    mov rcx, [av_range]
    lea rcx, [rcx + rdx * 8]
    mov edx, [rcx + 4]
    mov ecx, [rcx]
    call mk_fconst
    mov edx, eax
    mov ecx, [rbx + PR_VAR]
    jmp .set
.load:
    mov ecx, O_LOADV
    call nd_new
    mov ecx, [rbx + PR_VAR]
    mov [rax + N_C], ecx
    or byte [rax + N_FL], FL_NEAR
    cmp dword [L(0)], 0
    jne .typed
    ; aux = register + 1
    lea r8, [fpar_regs]
    movzx r8d, byte [r8 + rdi - 1]
    inc r8d
    mov [rax + N_AUX], r8w
.typed:
    cmp dword [rbx + PR_TYPE], TY_FLOAT
    jne .no_flt
    or byte [rax + N_FL], FL_FLT
.no_flt:
    cmp dword [rbx + PR_TYPE], TY_INT
    jne .no_int
    ; semua yang pernah dikirim ke sini ada di antara ini (array.asm)
    mov r8, [av_range]
    lea r8, [r8 + rcx * 8]
    mov r9d, [r8]
    mov [rax + N_LO], r9d
    mov r9d, [r8 + 4]
    mov [rax + N_HI], r9d
.no_int:
    cmp dword [rbx + PR_TYPE], TY_BOOL
    jne .set
    mov dword [rax + N_LO], 0
    mov dword [rax + N_HI], 1
.set:
    mov rax, [cur]
    mov [rax + rcx * 4], edx
    jmp .par
.str:
    test dword [r12 + FN_FLAG], FF_REC
    jz .par
    mov ecx, O_STRCPY
    call nd_new
    mov ecx, [rbx + PR_VAR]
    mov [rax + N_C], ecx
    mov ecx, [rbx + PR_TOK]
    mov [rax + N_D], ecx
    mov word [rax + N_AUX], 1
    jmp .par
.kind_n:
    inc dword [L(0)]
    cmp dword [L(0)], 3
    jb .kind
    call fn_inner
    xor ebx, ebx
    cmp dword [dead], 0
    jne .out
    mov ecx, [r12 + FN_RVAR]
    cmp ecx, -1
    je .out
    cmp dword [r12 + FN_TYPE], TY_STR
    je .out_str
    mov rax, [cur]
    mov ebx, [rax + rcx * 4]
    jmp .out
.out_str:
    cmp ecx, [r12 + FN_OUT]
    je .out
    mov esi, ecx
    mov ecx, O_STRCPY
    call nd_new
    mov [rax + N_D], esi
    mov ecx, [r12 + FN_OUT]
    mov [rax + N_C], ecx
    mov word [rax + N_AUX], 1
.out:
    mov ecx, O_RET
    call nd_new
    mov [rax + N_A], ebx
    ENDF

; variabel angka punya fungsi r12 mulai dari nol
FUNC fn_fresh
    xor ecx, ecx
    call mk_const
    mov edi, eax
    mov esi, [r12 + FN_VLO]
    dec esi
.n:
    call pj_next
    cmp esi, -1
    je .r
    call fn_scalar
    jnz .n
    mov ecx, esi
    call var_touch
    mov eax, edi
    mov ecx, esi
    call fit_var
    mov rcx, [cur]
    mov [rcx + rsi * 4], eax
    jmp .n
.r:
    ENDF

; variabel esi angka / bool biasa? z kalo iya
fn_scalar:
    VARP rax, esi
    cmp dword [rax + VR_ALEN], 0
    jne .r
    cmp word [rax + VR_TYPE], TY_STR
    je .str
    cmp eax, eax
.r:
    ret
.str:
    cmp esi, -1
    ret

; badan fungsi r12 dibangun di sini. variabel sama modalnya udah siap
FUNC fn_inner
    ; hasil teks: null kalo ujungnya bisa nyampe tanpa return nilai
    cmp dword [r12 + FN_TYPE], TY_STR
    jne .body
    mov eax, [r12 + FN_FLAG]
    and eax, FF_TAIL | FF_BARE
    cmp eax, FF_TAIL
    je .body
    xor ecx, ecx
    mov edx, [r12 + FN_RVAR]
    mov r8d, -1
    call b_strset
.body:
    mov esi, [r12 + FN_STMT]
    STMT r13, esi
    mov edi, [r13 + S_PIECES]
    inc esi
    test word [r13 + S_MODE], 2
    jz .flat
    mov ecx, esi
    mov edx, edi
    mov r8d, [r12 + FN_RVAR]
    call scan_mod
    ; variabelnya sendiri ga kepake lagi abis ini, kecuali hasilnya
    mov r8d, eax
    add rax, [ir]
    mov r9, rax
    xor ecx, ecx
.sift:
    test edx, edx
    jz .sifted
    dec edx
    mov r10d, [rax]
    add rax, 4
    cmp r10d, [r12 + FN_RVAR]
    je .sift_keep
    push rcx
    mov ecx, r10d
    call pj_mine
    pop rcx
    je .sift
.sift_keep:
    mov [r9 + rcx * 4], r10d
    inc ecx
    jmp .sift
.sifted:
    mov edx, ecx
    call b_block
    mov [rax + CF_STMT], esi
    mov ecx, esi
    mov edx, edi
    call b_range
    call b_endblock
    jmp .done
.flat:
    mov ecx, esi
    mov edx, edi
    call b_range
.done:
    ENDF

%define ARG_ALIAS 0x40000000    ; modalnya dituker (tb_alias)
; ecx = node panggilan -> eax = nilai hasilnya. kalo teks: ada di variabel FN_OUT
FUNC b_call, 80
    PART rbx, ecx
    mov [L(0)], ecx
    FNP r12, [rbx + V_DATA]
    mov eax, [tmp_str]
    mov [L(4)], eax
    ; modalnya dihitung dari kiri. teks langsung ditaruh di tempatnya
    mov ecx, [r12 + FN_NPAR]
    lea ecx, [ecx * 4 + 4]
    call ir_bytes
    mov [L(8)], rax
    mov r13d, [r12 + FN_PAR]
    shl r13, 4
    add r13, [g_pars]
    mov r14d, [rbx + V_DATA + 4]
    xor esi, esi
.arg:
    cmp esi, [r12 + FN_NPAR]
    jae .args
    mov ebx, [r13 + PR_DEF]
    cmp r14d, NO_EXPR
    je .default
    PART rcx, r14d
    mov ebx, [rcx + V_DATA]
    mov r14d, [rcx + V_DATA + 4]
.default:
    cmp dword [r13 + PR_TYPE], TY_STR
    je .arg_str
    mov ecx, ebx
    call b_expr
    mov ecx, [r13 + PR_VAR]
    call fit_var
    jmp .arg_put
.arg_str:
    ; minjem doang: belakangan, sesudah semua modalnya dihitung
    mov eax, [r13 + PR_VAR]
    mov rcx, [tb_par]
    cmp byte [rcx + rax], 0
    jne .direct_later
    ; modal sesudahnya manggil fungsi lagi? bisa jadi fungsi yang ini, jadi dititipin dulu
    mov edi, r14d
.later:
    cmp edi, NO_EXPR
    je .direct
    PART rcx, edi
    mov edi, [rcx + V_DATA + 4]
    PART rcx, [rcx + V_DATA]
    call has_call
    jz .later
    PART rcx, ebx
    cmp byte [rcx + V_KIND], VK_VAR
    jb .direct_later
    mov ecx, ebx
    call b_str
    mov ecx, eax
    call b_keep
    jmp .arg_put
.direct_later:
    ; teks konstan ga bakal berubah: ditaruhnya nanti aja
    lea eax, [ebx + 1]
    neg eax
    jmp .arg_put
.direct:
    mov rcx, r13
    call .home
    xor ecx, ecx
    mov r8d, ebx
    call b_strset
    xor eax, eax
.arg_put:
    mov rcx, [L(8)]
    mov [rcx + rsi * 4], eax
    add r13, PR_SIZE
    inc esi
    jmp .arg
.args:
    ; yang dititipin
    xor esi, esi
.move:
    cmp esi, [r12 + FN_NPAR]
    jae .moved
    mov ecx, [r12 + FN_PAR]
    add ecx, esi
    shl rcx, 4
    add rcx, [g_pars]
    call .home
    mov edi, edx
    mov rax, [L(8)]
    mov ebx, [rax + rsi * 4]
    inc esi
    cmp dword [rcx + PR_TYPE], TY_STR
    jne .move
    test ebx, ebx
    jz .move
    js .move_later
    mov ecx, O_STRCPY
    call nd_new
    mov [rax + N_C], edi
    mov [rax + N_D], ebx
    mov word [rax + N_AUX], 1
    jmp .move
.move_later:
    neg ebx
    dec ebx
    test dword [r12 + FN_FLAG], FF_REAL
    jnz .move_lit
    mov ecx, edi
    mov edx, ebx
    call tb_alias
    jz .move_lit
    mov rax, [L(8)]
    mov dword [rax + rsi * 4 - 4], ARG_ALIAS
    jmp .move
.move_lit:
    mov r8d, ebx
    xor ecx, ecx
    mov edx, edi
    call b_strset
    jmp .move
.moved:
    mov eax, [L(4)]
    mov [tmp_str], eax
    test dword [r12 + FN_FLAG], FF_REAL
    jnz .real

    ; keadaan pemanggilnya disimpen
    mov eax, [bl_line]
    mov [L(16)], eax
    mov eax, [bl_stmt]
    mov [L(20)], eax
    mov eax, [bl_path]
    mov [L(24)], eax
    mov eax, [b_fn]
    mov [L(28)], eax
    mov eax, [n_touch]
    mov [L(32)], eax
    mov eax, [rf_top]
    mov [L(36)], eax
    ; tiap tempat manggil itu salinan sendiri
    mov eax, [bl_path]
    imul eax, eax, 0x01000193
    add eax, [L(0)]
    inc eax
    mov [bl_path], eax
%ifdef PAR
    mov eax, [par_ctx]
    mov [L(52)], eax
    imul eax, eax, 0x01000193
    add eax, [L(0)]
    inc eax
    mov [par_ctx], eax
%endif
    ; variabelnya mulai dari nol lagi
    call fn_fresh
    xor esi, esi
.par:
    cmp esi, [r12 + FN_NPAR]
    jae .pars
    mov ecx, [r12 + FN_PAR]
    add ecx, esi
    shl rcx, 4
    add rcx, [g_pars]
    mov edi, [rcx + PR_VAR]
    mov rax, [L(8)]
    mov eax, [rax + rsi * 4]
    inc esi
    cmp dword [rcx + PR_TYPE], TY_STR
    je .par
    mov rcx, [cur]
    mov [rcx + rdi * 4], eax
    jmp .par
.pars:
    mov rax, r12
    sub rax, [g_fns]
    shr rax, 7
    mov rcx, [in_stk]
    mov edx, [in_n]
    mov [rcx + rdx * 4], eax
    inc dword [in_n]
    inc eax
    mov [b_fn], eax
    call fn_inner
    dec dword [in_n]
    xor esi, esi
.back:
    cmp esi, [r12 + FN_NPAR]
    jae .backed
    mov ecx, [r12 + FN_PAR]
    add ecx, esi
    shl rcx, 4
    add rcx, [g_pars]
    mov rax, [L(8)]
    mov eax, [rax + rsi * 4]
    inc esi
    cmp dword [rcx + PR_TYPE], TY_STR
    jne .back
    cmp eax, ARG_ALIAS
    jne .back
    mov ecx, [rcx + PR_VAR]
    call tb_back
    jmp .back
.backed:
    xor ebx, ebx
    mov ecx, [r12 + FN_RVAR]
    cmp ecx, -1
    je .cleanup
    cmp dword [r12 + FN_TYPE], TY_STR
    je .cleanup
    mov rax, [cur]
    mov ebx, [rax + rcx * 4]
.cleanup:
    ; variabelnya dilupain, sekalian dari catatan yang dipersempit
    mov esi, [r12 + FN_VLO]
    dec esi
.wipe:
    call pj_next
    cmp esi, -1
    je .wiped
    call fn_scalar
    jnz .wipe
    mov rax, [cur]
    mov dword [rax + rsi * 4], 0
    jmp .wipe
.wiped:
    mov rdx, [v_touch]
    mov ecx, [L(32)]
    mov esi, ecx
.t:
    cmp ecx, [n_touch]
    jae .t_r
    mov eax, [rdx + rcx * 4]
    inc ecx
    call .own
    jz .t
    mov [rdx + rsi * 4], eax
    inc esi
    jmp .t
.t_r:
    mov [n_touch], esi
    mov edi, [L(36)]
    mov esi, edi
.f:
    cmp edi, [rf_top]
    jae .f_r
    mov ecx, edi
    shl rcx, 4
    add rcx, [rf_tab]
    inc edi
    mov eax, [rcx]
    call .own
    jz .f
    mov edx, esi
    shl rdx, 4
    add rdx, [rf_tab]
    mov [rdx], eax
    mov eax, [rcx + 4]
    mov [rdx + 4], eax
    mov eax, [rcx + 8]
    mov [rdx + 8], eax
    inc esi
    jmp .f
.f_r:
    mov [rf_top], esi
    mov eax, [L(16)]
    mov [bl_line], eax
    mov eax, [L(20)]
    mov [bl_stmt], eax
    mov eax, [L(24)]
    mov [bl_path], eax
%ifdef PAR
    mov eax, [L(52)]
    mov [par_ctx], eax
%endif
    mov eax, [L(28)]
    mov [b_fn], eax
    mov eax, ebx
.r:
    ENDF
; modal rcx: teksnya ditaruh di variabel mana -> edx
.home:
    mov edx, [rcx + PR_VAR]
    test dword [r12 + FN_FLAG], FF_REC
    jz .h_r
    mov edx, [rcx + PR_TOK]
.h_r:
    ret

    ; panggilan beneran: angka yang ga kebagian register dititipin dulu
.real:
    mov dword [u_calls], 1
    xor ebx, ebx
    mov [L(40)], ebx
    mov [L(44)], ebx
    mov [L(48)], ebx
    xor esi, esi
.r_par:
    cmp esi, [r12 + FN_NPAR]
    jae .r_go
    mov ecx, [r12 + FN_PAR]
    add ecx, esi
    shl rcx, 4
    add rcx, [g_pars]
    mov rax, [L(8)]
    mov edi, [rax + rsi * 4]
    inc esi
    cmp dword [rcx + PR_TYPE], TY_STR
    je .r_par
    cmp dword [rcx + PR_TYPE], TY_FLOAT
    je .r_mem
    cmp ebx, FPAR_MAX
    jae .r_mem
    lea rax, [L(40)]
    mov [rax + rbx * 4], edi
    inc ebx
    jmp .r_par
.r_mem:
    mov r13d, [rcx + PR_VAR]
    cmp dword [sweep], 0
    jne .r_store
    mov rcx, [av_par]
    cmp byte [rcx + r13], AP_SAME
    je .r_par
.r_store:
    mov ecx, O_STOREV
    call nd_new
    mov [rax + N_A], edi
    mov [rax + N_C], r13d
    jmp .r_par
.r_go:
    mov ecx, O_INPUT
    call nd_new
    mov esi, edx
    shl ebx, 8
    or ebx, 2
    mov [rax + N_AUX], bx
    mov ecx, [L(40)]
    mov [rax + N_A], ecx
    mov ecx, [L(44)]
    mov [rax + N_B], ecx
    mov ecx, [L(48)]
    mov [rax + N_C], ecx
    mov rcx, r12
    sub rcx, [g_fns]
    shr rcx, 7
    mov [rax + N_D], ecx
    cmp dword [r12 + FN_TYPE], TY_FLOAT
    jne .r_int
    mov byte [rax + N_FL], FL_FLT
.r_int:
    cmp dword [r12 + FN_TYPE], TY_BOOL
    jne .r_typed
    mov dword [rax + N_LO], 0
    mov dword [rax + N_HI], 1
.r_typed:
    ; yang bisa diisi di dalamnya dianggap berubah
    call fb_of
    mov r13, rdx
    xor edi, edi
.r_w:
    mov rcx, r13
    mov edx, edi
    call fb_next
    mov edi, edx
    cmp eax, -1
    je .r_done
    mov ecx, eax
    VARP rdx, eax
    cmp dword [rdx + VR_ALEN], 0
    je .r_w
    call mem_bump
    jmp .r_w
.r_done:
    mov eax, esi
    jmp .r
; variabel eax punya fungsi ini? z kalo iya
.own:
    push rcx
    mov ecx, eax
    call pj_mine
    pop rcx
    ret
