; penggerak backend. program dipecah jadi unit: paling banyak satu loop luar per unit.
; di antara unit, isi variabel ada di memori, tapi jangkauannya (atau nilai pastinya) tetep diinget.

%define UNIT_MAX 400

BSS
tp_len       resd 1             ; panjang cetakan yang kepake: bagian floatnya cuma kalo perlu
tp_base      resd 1             ; sama, tanpa rt/extra.asm
tx_move      resd 1             ; rt/extra.asm maju segini dari tempat aslinya
tc_move      resd 1             ; rt/cut.asm juga
tp_mid       resd 1             ; panjang cetakan sebelum rt/cut.asm
g_image      resq 1
g_image_size resq 1
v_base   resq 1
irs_size resq 1
data_len resd 1
tmp_va   resd 1
u_from   resd 1
CODE

; statement ecx -> eax = statement sesudahnya, edx = 1 kalo ada loop di dalamnya, r8d = segede apa
stmt_end:
    push rbx
    mov ebx, ecx
    STMT rax, ecx
    movzx edx, word [rax + S_KIND]
    cmp edx, SK_IF
    je .if
    cmp edx, SK_FOR
    je .body
    cmp edx, SK_LOOPS
    je .body
    cmp edx, SK_GROUP
    je .body
    cmp edx, SK_DEF
    je .def
    lea eax, [rbx + 1]
    xor edx, edx
    jmp .r
.def:
    mov eax, [rax + S_PIECES]
    xor edx, edx
    xor r8d, r8d
    pop rbx
    ret
.body:
    mov eax, [rax + S_PIECES]
    jmp .scan
.if:
    mov eax, [rax + S_PIECES]
    cmp eax, dword [g_nstmt]
    jae .scan
    mov ecx, eax
    STMT rcx, ecx
    cmp word [rcx + S_KIND], SK_ELSE
    jne .scan
    cmp [rcx + S_VAR], ebx
    jne .scan
    mov eax, [rcx + S_PIECES]
.scan:
    xor edx, edx
    mov ecx, ebx
.l:
    cmp ecx, eax
    jae .r
    mov r8d, ecx
    shl r8, 5
    add r8, [g_stmts]
    movzx r8d, word [r8 + S_KIND]
    inc ecx
    cmp r8d, SK_FOR
    je .yes
    cmp r8d, SK_LOOPS
    jne .l
.yes:
    mov edx, 1
.r:
    mov r8d, eax
    sub r8d, ebx
    test edx, edx
    jnz .done
    cmp dword [g_ncalls], 0
    jne .calls
.done:
    pop rbx
    ret
    ; fungsi yang ditempel di sini ikut kehitung
.calls:
    push rax
.c_s:
    cmp ebx, [rsp]
    jae .c_r
    mov ecx, ebx
    call calls_in
    inc ebx
.c_l:
    test eax, eax
    jz .c_s
    dec eax
    shl rax, 4
    add rax, [g_calls]
    FNP rcx, [rax + 4]
    mov eax, [rax + 8]
    test dword [rcx + FN_FLAG], FF_REAL
    jnz .c_l
    test dword [rcx + FN_FLAG], FF_LOOP
    jz .c_small
    mov edx, 1
.c_small:
    mov ecx, [rcx + FN_COST]
    shr ecx, 3
    add r8d, ecx
    jmp .c_l
.c_r:
    pop rax
    pop rbx
    ret

; tempat tiap variabel: skalar 4 byte dulu, terus teks, terus array (rata 64)
FUNC layout
    xor edi, edi                    ; posisi
    xor r12d, r12d                  ; putaran
.pass:
    xor ebx, ebx
.v:
    cmp ebx, dword [g_nvars]
    jae .next_pass
    VARP rsi, ebx
    inc ebx
    ; golongan: 0 angka, 1 teks, 2 array, 3 bikinan fuse.asm (biar yang asli tempatnya ga geser). punya
    ; fungsi rekursif: belakangan
    xor eax, eax
    mov ecx, 4
    movzx edx, word [rsi + VR_TYPE]
    cmp edx, TY_FLOAT
    jne .not_flt
    mov ecx, 8
.not_flt:
    cmp edx, TY_STR
    jne .kind
    mov eax, 1
    mov ecx, 16
.kind:
    mov edx, [rsi + VR_ALEN]
    test edx, edx
    jz .kind_ok
    lea ecx, [rbx - 1]
    call is_win
    mov eax, 2
    mov ecx, 0
    jnz .kind_ok                    ; jendela teks: isinya numpang
    lea ecx, [rbx - 1]
    push rdx
    call el_size
    pop rdx
    mov ecx, eax
    imul ecx, edx
    mov eax, 2
.kind_ok:
    cmp ebx, [fs_v0]
    jbe .old
    cmp ebx, [fs_v1]
    ja .old
    mov eax, 3
.old:
    cmp byte [rsi + VR_OURS], 2
    jne .kinds
    mov eax, 3
.kinds:
    cmp eax, r12d
    jne .v
    cmp dword [g_rec], 0
    je .put
    test eax, eax
    jz .put
    call .rec
    jnz .v
.put:
    cmp ecx, 8
    jne .even
    add edi, 7
    and edi, -8
.even:
    mov [rsi + VR_OFF], edi
    add edi, ecx
    cmp r12d, 2
    jne .v
    add edi, 63
    and edi, -64
    jmp .v
.next_pass:
    add edi, 63
    and edi, -64
    inc r12d
    cmp r12d, 4
    jb .pass
    ; tiap fungsi yang dipanggil beneran: teks sama array yang harus disimpen kalo rekursif, terus
    ; teks sementaranya
    xor r12d, r12d
.fn:
    cmp r12d, dword [g_nfn]
    jae .r
    FNP r13, r12d
    inc r12d
    mov eax, [r13 + FN_FLAG]
    and eax, FF_REAL | FF_USED
    cmp eax, FF_REAL | FF_USED
    jne .fn
    ; sel dasar stacknya di luar blok yang disimpen
    mov [r13 + FN_BASE], edi
    add edi, 16
    mov [r13 + FN_REG], edi
    test dword [r13 + FN_FLAG], FF_REC
    jz .fn_tmp
    ; array angka dulu, terus teks (sama array teks) nyambung sampai teks sementaranya. punya salinan yang
    ; ditempel di sini juga
    call .kin0
.fv:
    call .kin
    jz .fv_strs
    VARP rsi, ebx
    inc ebx
    cmp dword [rsi + VR_ALEN], 0
    je .fv
    cmp word [rsi + VR_TYPE], TY_STR
    je .fv
    add edi, 63
    and edi, -64
    mov [rsi + VR_OFF], edi
    lea ecx, [rbx - 1]
    call el_size
    imul eax, [rsi + VR_ALEN]
    lea edi, [rdi + rax + 15]
    and edi, -16
    jmp .fv
.fv_strs:
    mov [r13 + FN_STRS], edi
    call .kin0
.fs:
    call .kin
    jz .fn_tmp
    VARP rsi, ebx
    inc ebx
    cmp word [rsi + VR_TYPE], TY_STR
    jne .fs
    lea eax, [rbx - 1]
    cmp eax, [r13 + FN_OUT]
    je .fs
    mov [rsi + VR_OFF], edi
    mov eax, [rsi + VR_ALEN]
    test eax, eax
    jnz .fs_n
    inc eax
.fs_n:
    shl eax, 4
    add edi, eax
    jmp .fs
.fn_tmp:
    mov eax, edi
    sub eax, [r13 + FN_REG]
    mov [r13 + FN_REGN], eax
    mov [r13 + FN_TMP], edi
    mov eax, [r13 + FN_COST]
    shl eax, 4
    lea edi, [rdi + rax + 63]
    and edi, -64
    jmp .fn
.r:
    mov [data_len], edi
    ENDF
; variabel ebx punya fungsi r13 (nomornya r12d - 1) atau salinannya. z kalo udah abis
.kin0:
    xor r14d, r14d
    mov r15d, [r13 + FN_VHI]
    mov ebx, [r13 + FN_VLO]
    ret
.kin:
    cmp ebx, r15d
    jb .kin_r
    cmp r14d, dword [g_nfn]
    jae .kin_no
    FNP rdx, r14d
    inc r14d
    cmp [rdx + FN_KIN], r12d
    jne .kin
    mov ebx, [rdx + FN_VLO]
    mov r15d, [rdx + FN_VHI]
    jmp .kin
.kin_no:
    cmp eax, eax
.kin_r:
    ret

; variabel rsi punya fungsi rekursif yang kepake? nz kalo iya. eax ecx tetep
.rec:
    mov edx, [rsi + VR_FN]
    test edx, edx
    jz .rec_r
    dec edx
    FNP rdx, edx
    push rax
    lea eax, [rbx - 1]
    cmp eax, [rdx + FN_OUT]
    pop rax
    je .rec_r
    cmp dword [rdx + FN_KIN], 0
    je .rec_own
    mov edx, [rdx + FN_KIN]
    dec edx
    FNP rdx, edx
.rec_own:
    mov edx, [rdx + FN_FLAG]
    and edx, FF_REC | FF_USED
    cmp edx, FF_REC | FF_USED
    je .rec_yes
    xor edx, edx
.rec_yes:
    test edx, edx
.rec_r:
    ret

; variabel yang ga pernah dibaca ditandain 0 di vr_read
FUNC vars_read
    mov ecx, [g_nvars]
    lea ecx, [ecx * 4 + 16]
    call mem_alloc
    mov [vr_read], rax
    mov ecx, [g_nvars]
.zero:
    mov dword [rax + rcx * 4], 0
    dec ecx
    jns .zero
    xor esi, esi
.l:
    cmp esi, dword [g_nparts]
    jae .r
    PART rcx, esi
    inc esi
    cmp byte [rcx + V_KIND], VK_VAR
    jne .l
    mov ecx, [rcx + V_DATA]
    mov dword [rax + rcx * 4], 1
    jmp .l
.r:
    mov ecx, [hd_v0]
    mov edx, HD_MAX * 2
.held:
    mov dword [rax + rcx * 4], 1
    inc ecx
    dec edx
    jnz .held
    ; salinan sama tumpukan teks dibaca lewat runtime
    mov ecx, [g_nv0]
.hidden:
    cmp ecx, dword [g_nvars]
    jae .done
    mov dword [rax + rcx * 4], 1
    inc ecx
    jmp .hidden
.done:
    ENDF

; teks biasa yang diambil per huruf dikasih satu array buat salinan isinya. nomornya di flat_of
%define FLAT_MAX 64
BSS
g_nv0    resd 1         ; mulai sini isinya array salinan teks
flat_of  resq 1         ; per variabel teks: nomor array salinannya, 0 = ga punya
CODE
FUNC flat_vars, 8
    call hd_vars
    mov eax, dword [g_nvars]
    mov [g_nv0], eax
    cmp dword [g_extra], 0
    je .none
    lea ecx, [rax * 4 + 16]
    call mem_alloc
    mov [flat_of], rax
    mov ecx, dword [g_nvars]
.zero:
    mov dword [rax + rcx * 4], 0
    dec ecx
    jns .zero
    mov edx, dword [g_nvars]
    shl edx, 5
    lea r8d, [edx + (FLAT_MAX + WIN_MAX + PILE_VARS * 2 + 5) * VR_SIZE]
    lea rcx, [g_vars]
    call rc_grow
    xor esi, esi
.l:
    cmp esi, dword [g_nparts]
    jae .piles
    PART rbx, esi
    inc esi
    cmp word [rbx + V_KIND], VK_EXPR | OP_CHAR << 8
    jne .l
    PART rcx, [rbx + V_DATA]
    cmp byte [rcx + V_KIND], VK_VAR
    jne .l
    mov edi, [rcx + V_DATA]
    mov rax, [flat_of]
    cmp dword [rax + rdi * 4], 0
    jne .l
    ; punya fungsi rekursif: salinannya bisa ketimpa panggilan yang di dalam
    VARP rcx, edi
    mov eax, [rcx + VR_FN]
    test eax, eax
    jz .new
    dec eax
    FNP rcx, eax
    test dword [rcx + FN_FLAG], FF_REC
    jnz .l
.new:
    mov eax, dword [g_nvars]
    mov ecx, eax
    sub ecx, [g_nv0]
    cmp ecx, FLAT_MAX
    jae .piles
    inc dword [g_nvars]
    mov rcx, [flat_of]
    mov [rcx + rdi * 4], eax
    VARP rdx, eax
    ZERO8 rdx
    ZERO8 rdx + 8
    ZERO8 rdx + 16
    ZERO8 rdx + 24
    mov word [rdx + VR_TYPE], TY_INT
    mov dword [rdx + VR_ALEN], TX_FLAT + 65
    jmp .l
.piles:
    call win_vars
    call pile_vars
.none:
    ENDF

; jendela teks: array byte bayangan yang isinya ya isi teksnya langsung, jadi ga punya tempat sendiri. dipake
; byte() di loop versi tanpa cek: buat optimizer sama aja kayak array biasa. yang kepake dibagi win_get
BSS
g_nw0    resd 1         ; nomor variabel jendela pertama
win_n    resd 1         ; 0 = programnya ga pake byte()
win_tab  resd WIN_MAX   ; teks yang diliatin, -1 = masih nganggur
CODE
FUNC win_vars
    xor esi, esi
.l:
    cmp esi, dword [g_nparts]
    jae .r
    PART rbx, esi
    inc esi
    cmp word [rbx + V_KIND], VK_EXPR | OP_BYTE << 8
    jne .l
    mov eax, dword [g_nvars]
    mov [g_nw0], eax
    xor esi, esi
.new:
    mov eax, dword [g_nvars]
    inc dword [g_nvars]
    VARP rdx, eax
    ZERO8 rdx
    ZERO8 rdx + 8
    ZERO8 rdx + 16
    ZERO8 rdx + 24
    mov word [rdx + VR_TYPE], TY_INT
    mov dword [rdx + VR_ALEN], TX_MAX
    lea rcx, [win_tab]
    mov dword [rcx + rsi * 4], -1
    inc esi
    cmp esi, WIN_MAX
    jb .new
    mov [win_n], esi
.r:
    ENDF

; variabel ecx itu jendela? nz kalo iya, eax = yang keberapa
is_win:
    mov eax, ecx
    sub eax, [g_nw0]
    cmp eax, [win_n]
    jae .no
    cmp eax, -1
    ret
.no:
    cmp eax, eax
    ret
; sama, eax = variabel teksnya
win_text:
    call is_win
    jz .r
    lea rdx, [win_tab]
    mov eax, [rdx + rax * 4]
    cmp eax, -1
.r:
    ret

; jendela buat teks ecx -> eax, 0 kalo ga dapet
win_get:
    cmp ecx, [g_nv0]
    jae .no
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    jne .no
    ; punya fungsi rekursif: isinya bisa ganti di panggilan yang di dalam
    mov eax, [rax + VR_FN]
    test eax, eax
    jz .look
    dec eax
    FNP rdx, eax
    test dword [rdx + FN_FLAG], FF_REC
    jnz .no
.look:
    lea rdx, [win_tab]
    xor eax, eax
.l:
    cmp eax, [win_n]
    jae .no
    cmp [rdx + rax * 4], ecx
    je .hit
    cmp dword [rdx + rax * 4], -1
    je .new
    inc eax
    jmp .l
.new:
    mov [rdx + rax * 4], ecx
.hit:
    add eax, [g_nw0]
    ret
.no:
    xor eax, eax
    ret

FUNC codegen, 16
    call pool_compact
    call pj_cut
    call fn_total
    call if_join
    call wh_mark
    call wh_move
    call fs_scan
    call flat_vars
    call fs_ready
    ; catatan per variabel
    mov ebx, dword [g_nvars]
    lea ecx, [rbx + 4]
    shl ecx, 3 + 3
    call mem_alloc
    mov [av_range], rax
    lea edx, [rbx * 8 + 32]
    add rax, rdx
    lea edx, [rbx * 4 + 16]
%macro VTAB 1
    mov [%1], rax
    add rax, rdx
%endmacro
    VTAB cur
    VTAB v_lo
    VTAB v_hi
    VTAB v_mark
    VTAB v_touch
    VTAB av_ver
    VTAB av_rg
    VTAB fw_ver
    VTAB fw_idx
    VTAB fw_d
    VTAB fw_val
%ifdef AVX2
    VTAB vs_list
    VTAB vs_lo
    VTAB vs_hi
%endif
    mov ecx, ebx
    shl ecx, 4
    add ecx, 16
    call mem_alloc
    mov [fw_old], rax
    lea ecx, [rbx * 4 + 16]
    call mem_alloc
    mov [av_sz], rax
    xor esi, esi
.vars:
    cmp esi, ebx
    jae .vars_done
    mov rax, [av_range]
    mov dword [rax + rsi * 8], INT_MIN
    mov dword [rax + rsi * 8 + 4], INT_MAX
    VARP rax, esi
    movzx eax, word [rax + VR_TYPE]
    mov ecx, 4
    cmp eax, TY_INT
    je .sz
    mov ecx, 1
    cmp eax, TY_BOOL
    je .sz
    mov ecx, 8
    cmp eax, TY_FLOAT
    je .sz
    mov ecx, 16
.sz:
    mov rax, [av_sz]
    mov [rax + rsi * 4], ecx
    inc esi
    jmp .vars
.vars_done:
    ; salinan isi teks: satu byte per huruf, 0 sampai 127
    mov esi, [g_nv0]
.flats:
    cmp esi, ebx
    jae .flats_done
    mov rax, [av_range]
    mov dword [rax + rsi * 8], 0
    mov dword [rax + rsi * 8 + 4], 127
    mov rax, [av_sz]
    mov dword [rax + rsi * 4], 1
    inc esi
    jmp .flats
.flats_done:
    mov esi, [g_nw0]
    mov edi, [win_n]
.wins:
    dec edi
    js .wins_done
    mov rax, [av_range]
    mov dword [rax + rsi * 8 + 4], 255
    inc esi
    jmp .wins
.wins_done:
    call vars_read
    ; satu variabel tambahan buat optimizernya sendiri, ga pernah punya tempat di memori
    VARP rax, ebx
    mov word [rax + VR_TYPE], TY_INT
    call pk_open
    mov ecx, MAX_PT * PT_SIZE + MAX_RF * 16
    call mem_alloc
    mov [pt_tab], rax
    add rax, MAX_PT * PT_SIZE
    mov [rf_tab], rax
    mov ecx, MAX_CF * CF_SIZE
    call mem_alloc
    mov [cf_stack], rax
    ; arena node
    mov eax, dword [g_nstmt]
    add eax, dword [g_nparts]
    add eax, dword [g_npieces]
    add eax, [fn_extra]
    add eax, [fs_top]
    cmp eax, 0x60000
    jbe .ir_ok
    mov eax, 0x60000
.ir_ok:
    shl eax, 10
    add eax, 0x800000
    mov [ir_cap], rax
    mov ecx, eax
    call mem_alloc
    mov [ir], rax
    call tx_scan
    call tx_borrow
    call tx_marks
    call tx_uses
    call arr_scan
%ifdef PAR
    call par_scan
%endif
    call ext_load
    call layout
    call ext_room
    ; image: cetakan + teks + kode luar + kode
    mov eax, dword [g_nstmt]
    add eax, dword [g_npieces]
    lea eax, [rax + rax * 2]
    add eax, dword [g_nparts]
    add eax, [fn_extra]
    cmp eax, 0x400000
    jbe .code_ok
    mov eax, 0x400000
.code_ok:
    shl eax, 6
    add eax, 0x100000
    mov esi, eax                    ; paling banyak segini kodenya
    ; ada fungsi bawaan (rt/net.asm, rt/file.asm): semua yang di depannya ikut
    mov eax, tn_end - tp_start
    mov dword [tx_move], 0
    mov [tp_base], eax
    test dword [g_net], 1
    jnz .tp_go
    mov eax, fl_end - tp_start
    mov [tp_base], eax
    cmp dword [g_net], 0
    jne .tp_go
    ; bagian teks sambungan paling ujung: ga ikut kalo ga ada yang butuh
    mov eax, tp_end - tp_start
    mov ecx, [g_join]
    or ecx, [g_extra]
    test ecx, ecx
    jnz .tp_flt
    mov eax, tp_join - tp_start
.tp_flt:
    cmp dword [g_fltio], 0
    je .tp
    mov eax, tf_end - tp_start
.tp:
    mov [tp_base], eax
    mov edx, tf_end - tp_start
    sub edx, eax
    mov [tx_move], edx
    cmp dword [g_extra], 0
    je .tp_go
    add eax, tx_end - tf_end
.tp_go:
    mov [tp_mid], eax
    mov dword [tc_move], 0
    cmp dword [g_cut], 0
    je .no_cut
    mov edx, tn_end - tp_start
    sub edx, eax
    mov [tc_move], edx
    add eax, tc_end - tn_end
.no_cut:
    mov [tp_len], eax
    mov rcx, [g_pool_len]
    lea edi, [rcx + 31]
    add edi, eax
    and edi, -16                    ; kode mulai di sini
    mov ebx, [xt_code]
    test ebx, ebx
    jz .no_ext
    add edi, 63
    and edi, -64
    lea eax, [rdi + IMG_VA]
    mov [xt_cva], eax
    add edi, ebx
.no_ext:
    lea ecx, [rsi + rdi + 0x20000]
    call mem_alloc
    mov [g_image], rax
    lea rcx, [rax + rdi]
    mov [o_base], rcx
    mov [o_ptr], rcx
    lea rcx, [rcx + rsi]
    mov [o_lim], rcx
    ; alamat variabel: sesudah jatah kode
    lea eax, [rsi + rdi + T_RVA + 0x2FFFF]
    and eax, -0x10000
%ifdef CPU_ARM64
    mov [data_va], eax
%else
    add eax, P_BASE
    mov [data_va], eax
%endif
    add [xt_dva], eax
    add eax, [data_len]
%ifndef CPU_ARM64
    ; kotak-kotak simd dulu, pas di kelipatan 32
    add eax, 31
    and eax, -32
    mov [vs_va], eax
    add eax, VS_MAX * 32
%endif
    mov edx, [g_cut]
    test edx, edx
    jz .no_view
    ; satu cut / find paling banyak megang tiga potongan
    lea edx, [rdx + rdx * 2 + 64]
    mov [vw_max], edx
    mov [vw_va], eax
    shl edx, 4
    add eax, edx
.no_view:
    mov [tmp_va], eax
    call pk_place
    mov eax, [tp_len]
    add eax, IMG_VA
    mov [pool_va], eax
    mov rcx, [g_image]
    lea rdx, [tp_start]
    mov r8d, [tp_base]
    call mem_copy
    mov ecx, [tp_mid]
    cmp ecx, [tp_base]
    je .tp_done
    mov rcx, rax
    lea rdx, [tf_end]
    mov r8d, tx_end - tf_end
    push rax
    push rax
    call mem_copy
    pop rcx
    pop rcx
    push rax
    push rax
    mov r9d, [tx_move]
    lea rdx, [xr_tab]
    mov r10d, XRN_X
    call xr_fix
    pop rax
    pop rax
.tp_done:
    cmp dword [g_cut], 0
    je .cut_done
    mov rcx, rax
    lea rdx, [tn_end]
    mov r8d, tc_end - tn_end
    push rax
    push rax
    call mem_copy
    pop rcx
    pop rcx
%if XRN > XRN_X                     ; di x86 ga ada
    push rax
    push rax
    mov r9d, [tc_move]
    lea rdx, [xr_tab + XRN_X * 2]
    mov r10d, XRN - XRN_X
    call xr_fix
    pop rax
    pop rax
%endif
.cut_done:
    mov rcx, rax
    mov rdx, [g_pool]
    mov r8, [g_pool_len]
    call mem_copy
    mov eax, [xt_cva]
    test eax, eax
    jz .no_blob
    sub eax, IMG_VA
    mov ecx, eax
    add rcx, [g_image]
    call ext_copy
.no_blob:
    mov dword [frame_max], 0
    mov ecx, 0
    call c_start
    call c_data

    call run_units
    call c_stop
    call fn_units
    call fn_link
%ifdef OS_WINDOWS
    call net_finish
%endif
    call c_where
%ifdef PAR
    call par_finish
%endif
    ; pembuka diisi ulang, sekarang ukuran stacknya udah ketauan
    push qword [o_ptr]
    push qword [o_ptr]
    mov rax, [o_base]
    mov [o_ptr], rax
    mov ecx, [frame_max]
    add ecx, 15
    and ecx, -16
    cmp ecx, MAX_FRAME
    ja too_large
    call c_start
    pop rax
    pop rax
    mov [o_ptr], rax
%ifndef CPU_ARM64
    call fk_write
%endif
    call finish_image
    ENDF

; bagian cetakan yang dipindah: yang nunjuk ke luar jadi lebih jauh. rcx = tempatnya, rdx = daftar letaknya
; (r10d biji), r9d = majunya
xr_fix:
    push rbx
.xr:
    movzx eax, word [rdx]
    add rdx, 2
    add rax, rcx
%ifdef CPU_ARM64
    mov r8d, [rax]
    mov r11d, r8d
    and r11d, 0x7C000000
    cmp r11d, 0x14000000
    mov r11d, r9d
    je .xr_b
    ; adr
    shl r11d, 3
    add r8d, r11d
    jmp .xr_put
    ; b, bl
.xr_b:
    shr r11d, 2
    mov ebx, r8d
    and ebx, 0xFC000000
    add r8d, r11d
    and r8d, 0x03FFFFFF
    or r8d, ebx
.xr_put:
    mov [rax], r8d
%else
    add [rax], r9d
%endif
    dec r10d
    jnz .xr
    pop rbx
    ret

; unit demi unit
run_units:
    xor ecx, ecx
    mov edx, dword [g_nstmt]
; statement ecx sampai edx
FUNC run_range, 16
    mov ebx, ecx
    mov esi, edx
.unit:
    cmp ebx, esi
    jae .end
    mov [L(0)], ebx
    mov dword [L(4)], 0
.grow:
    mov ecx, ebx
    call stmt_end
    mov ebx, eax
    add [L(4)], r8d
    test edx, edx
    jnz .full
    cmp eax, esi
    jae .full
    cmp dword [L(4)], UNIT_MAX
    jb .grow
.full:
    mov ecx, [L(0)]
    mov edx, ebx
%ifdef PAR
    call par_begin
%endif
    call fs_go
    mov ebx, eax
    jmp .unit
.end:
    ENDF

%ifdef AVX2
; jangkauan akhir variabel menurut versi sse2 unit yang lagi dibikin
BSS
vs_list resq 1
vs_lo   resq 1
vs_hi   resq 1
vs_n    resd 1
CODE
vs_save:
    xor ecx, ecx
.l:
    cmp ecx, [n_touch]
    jae .r
    mov rax, [v_touch]
    mov edx, [rax + rcx * 4]
    mov rax, [vs_list]
    mov [rax + rcx * 4], edx
    mov rax, [v_lo]
    mov r8d, [rax + rdx * 4]
    mov rax, [vs_lo]
    mov [rax + rcx * 4], r8d
    mov rax, [v_hi]
    mov r8d, [rax + rdx * 4]
    mov rax, [vs_hi]
    mov [rax + rcx * 4], r8d
    inc ecx
    jmp .l
.r:
    mov [vs_n], ecx
    ret
vs_load:
    xor ecx, ecx
.l:
    cmp ecx, [vs_n]
    jae .r
    mov rax, [vs_list]
    mov edx, [rax + rcx * 4]
    mov rax, [vs_lo]
    mov r8d, [rax + rcx * 4]
    mov rax, [v_lo]
    mov [rax + rdx * 4], r8d
    mov rax, [vs_hi]
    mov r8d, [rax + rcx * 4]
    mov rax, [v_hi]
    mov [rax + rdx * 4], r8d
    inc ecx
    jmp .l
.r:
    ret
; variabel ebx -> edx, r8d = jangkauannya. ga ada di daftar: tetep
vs_find:
    mov ecx, [vs_n]
    mov rax, [vs_list]
.l:
    dec ecx
    js .r
    cmp [rax + rcx * 4], ebx
    jne .l
    mov rax, [vs_lo]
    mov edx, [rax + rcx * 4]
    mov rax, [vs_hi]
    mov r8d, [rax + rcx * 4]
.r:
    ret
%endif

; satu unit: statement ecx..edx
FUNC do_unit
    mov esi, ecx
    mov edi, edx
    mov dword [vec_max], 16
%ifdef AVX2
    mov dword [vs_n], 0
    mov dword [v_avx], 0
    xor r14d, r14d                  ; lompatan ke ujung, 0 = belum ada versi lain
    cmp dword [fs_dry], 0
    je .version
    mov dword [vec_max], 32
    mov dword [v_avx], 1
.version:
%endif
    mov dword [vec_off], 0
    mov dword [pk_off], 0
.fresh:
%ifdef AVX2
    mov dword [far_ok], 0
    mov dword [far_n], 0
    mov dword [sc_any], 0
%endif
    mov dword [ip_twice], 0
    call pt_reset
    mov dword [pl_no], 0
    mov dword [pl_again], 1
.try:
    mov eax, [pl_again]
    xor eax, 1
    mov [pl_good], eax
    mov dword [pl_want], 0
    inc dword [pl_no]
    inc dword [pl_try]
    mov dword [pl_again], 0
    mov dword [pl_new], 0
    call nar_start
    mov dword [pl_simd], 0
    mov dword [ln_on], 0
    mov dword [ln_dirty], 0
    mov dword [vec_any], 0
    mov dword [rf_top], 0
    mov dword [kc_top], 0
    mov dword [bl_path], 0
%ifdef PAR
    call par_try
%endif
    call ir_reset
    mov dword [ko_n], 0
    mov dword [lj_n], 0
    mov dword [ip_late], 0
    mov dword [ifj_vec], 0
    mov dword [bu_hot], 0
    mov rax, [cf_stack]
    mov [cf_top], rax
    mov dword [rax + CF_KIND], 0
    mov dword [rax + CF_STMT], 0
    mov dword [n_touch], 0
    mov dword [u_calls], 0
    cmp dword [fu_id], 0
    jne .fn
    mov ecx, esi
    mov edx, edi
    mov dword [b_top], 1
    call b_range
    jmp .made
.fn:
    call fn_body
.made:
    cmp dword [pl_hold], 0
    je .held
    cmp dword [pl_again], 0
    jne .held
    call nar_apply
.held:
    mov eax, [pl_again]
    or eax, [pl_new]
    or eax, [pl_want]
    test eax, eax
    jz .built
    ; ada tebakan yang meleset atau keputusan loop yang baru: ulang dari awal
    cmp dword [pl_new], 0
    je .old_plan
    mov dword [pl_try], 0
.old_plan:
    xor ebx, ebx
.undo:
    cmp ebx, [n_touch]
    jae .try
    mov rax, [v_touch]
    mov ecx, [rax + rbx * 4]
    mov rax, [cur]
    mov dword [rax + rcx * 4], 0
    inc ebx
    jmp .undo
.built:
    ; semua loop udah diputusin: penjaga yang tadi dilebur dulu balik jadi lompatan
    mov eax, [ip_twice]
    xor eax, 1
    and eax, [ip_late]
    test eax, eax
    jz .guarded
    mov dword [ip_twice], 1
    mov dword [pl_try], 0
    jmp .old_plan
.guarded:
%ifdef AVX2
    call far_go
    jz .final
    mov dword [pl_try], 0
    jmp .old_plan
.final:
%endif
%ifdef PAR
    call par_go
    test eax, eax
    jz .final_go
    mov dword [pl_try], 0
    jmp .old_plan
.final_go:
%endif
    push rsi
    push rdi
%ifdef AVX2
    ; yang disentuh versi sse2 kudu kesentuh juga di sini
    xor esi, esi
.same:
    cmp esi, [vs_n]
    jae .same_ok
    mov rax, [vs_list]
    mov ecx, [rax + rsi * 4]
    call var_read
    inc esi
    jmp .same
.same_ok:
%endif
    ; simpan yang berubah
    mov ecx, [n_touch]
    shl ecx, 3
    call ir_bytes
    mov r12, rax                    ; jangkauan lama, buat jaga-jaga kalo diulang
    cmp dword [fu_id], 0
    jne .fn_vars
    xor esi, esi
.s:
    cmp esi, [n_touch]
    jae .stored
    mov rax, [v_touch]
    mov ebx, [rax + rsi * 4]
    inc esi
    cmp dword [dead], 0
    jne .s_never
    mov rax, [cur]
    lea rax, [rax + rbx * 4]
    mov edi, [rax]
    mov dword [rax], 0
    mov ecx, edi
    add rcx, [ir]
    mov edx, [rcx + N_LO]
    mov rax, [v_lo]
    mov r8d, [rax + rbx * 4]
    mov [r12 + rsi * 8 - 8], r8d
    mov [rax + rbx * 4], edx
    mov rax, [v_hi]
    mov r8d, [rax + rbx * 4]
    mov [r12 + rsi * 8 - 4], r8d
    mov r8d, [rcx + N_HI]
    mov [rax + rbx * 4], r8d
%ifdef AVX2
    ; unit sesudahnya percaya jangkauan dari versi sse2: yang di sana ga konstan harus disimpen
    cmp dword [vec_max], 32
    jne .s_own
    cmp dword [fs_dry], 0
    jne .s_own
    mov edx, [r12 + rsi * 8 - 8]
    mov r8d, [r12 + rsi * 8 - 4]
    call vs_find
.s_own:
%endif
    cmp edx, r8d
    je .same_val
.s_put:
    mov eax, edi
    call strip
    cmp byte [rcx + N_OP], O_LOADV
    jne .store
    cmp [rcx + N_C], ebx
    je .s
    ; isi variabel lain: rumahnya bisa keburu ditimpa
    or byte [rcx + N_FL], FL_NEAR
.store:
    mov ecx, O_STOREV
    call nd_new
    mov [rax + N_A], edi
    mov [rax + N_C], ebx
    jmp .s
    ; unitnya diakhiri while yang ga ada keluarnya
.s_never:
    mov rax, [cur]
    mov dword [rax + rbx * 4], 0
    mov rax, [v_lo]
    mov r8d, [rax + rbx * 4]
    mov [r12 + rsi * 8 - 8], r8d
    mov rax, [v_hi]
    mov r8d, [rax + rbx * 4]
    mov [r12 + rsi * 8 - 4], r8d
    jmp .s
    ; isinya pasti. kalo ada fungsi yang baca dari memori tetep harus disimpen, kecuali emang udah itu
.same_val:
    cmp dword [gm_n], 0
    je .s
    mov rax, [gm_flag]
    cmp dword [rax + rbx * 4], 0
    je .s
    mov edx, [r12 + rsi * 8 - 8]
    cmp edx, [r12 + rsi * 8 - 4]
    jne .s_put
    ND rcx, edi
    cmp edx, [rcx + N_LO]
    jne .s_put
    cmp edx, [rcx + N_HI]
    jne .s_put
    jmp .s
    ; variabel fungsi: abis ini ga ada lagi
.fn_vars:
    mov ecx, [n_touch]
    mov rdx, [v_touch]
.fv:
    dec ecx
    js .fv_r
    mov esi, [rdx + rcx * 4]
    mov rax, [cur]
    mov dword [rax + rsi * 4], 0
    jmp .fv
.fv_r:
    mov dword [n_touch], 0
.stored:
    pop rdi
    pop rsi
    cmp dword [sweep], 0
    je .emit
%ifdef PAR
    cmp dword [sweep], 2
    je .r
%endif
    call arr_note
    jmp .r
.emit:
    call pk_run
    call share_div
%ifdef CPU_X64
    call recip
%endif
    call late_run
    call ra_run
    cmp dword [ra_vspill], 0
    je .fits
    ; register simd ga cukup: jangkauan dibalikin, terus ulang tanpa simd
    call .back
    ; yang bikin sempit bisa jadi titipan matriksnya
    mov eax, [pk_on]
    mov [pk_off], eax
    test eax, eax
    jnz .fresh
    inc dword [vec_off]
    jmp .fresh
.fits:
    cmp dword [fs_dry], 0
    jne .weigh
%ifdef AVX2
    cmp dword [v_avx], 0
    jne .avx
    mov eax, [vec_any]
    or eax, [far_n]
    or eax, [sc_any]
    test eax, eax
    jz .only
    ; ada simdnya: versi sse2 dulu, terus versi avx2
    call v_gate
    mov r13, rax
    call emit_unit
    cmp dword [fu_id], 0
    jne .landed
    mov eax, 0xE9
    call v_jump
    mov r14, rax
.landed:
    mov rcx, r13
    call v_land
    call vs_save
    call .back
    mov dword [vec_max], 32
    mov dword [v_avx], 1
    jmp .version
.avx:
    call emit_unit
    cmp dword [fu_id], 0
    jne .avx_fn
    call v_done
    mov dword [v_avx], 0
    mov rcx, r14
    call v_land
    call .back
    call vs_load
    jmp .r
.avx_fn:
    mov dword [v_avx], 0
    jmp .r
.only:
%endif
    call emit_unit
.r:
    ENDF
.weigh:
%ifdef AVX2
    mov dword [v_avx], 0
%endif
    call fs_rates
    ENDF
; jangkauan variabel dibalikin kayak sebelum unit ini
.back:
    xor ecx, ecx
.b_l:
    cmp ecx, [n_touch]
    jae .b_r
    mov rax, [v_touch]
    mov ebx, [rax + rcx * 4]
    mov edx, [r12 + rcx * 8]
    mov rax, [v_lo]
    mov [rax + rbx * 4], edx
    mov edx, [r12 + rcx * 8 + 4]
    mov rax, [v_hi]
    mov [rax + rbx * 4], edx
    inc ecx
    jmp .b_l
.b_r:
    ret

; ujung data program -> eax. kalo stack buat rekursinya di sini juga, stacknya di paling belakang
data_end:
    mov eax, [tmp_max]
    shl eax, 4
    add eax, [tmp_va]
    add eax, 16
    cmp dword [pk_need], 0
    je .no_pack
    cmp eax, [pk_va]
    ja too_large
    mov eax, [pk_va]
    add eax, [pk_need]
    add eax, 16
.no_pack:
%ifndef CPU_ARM64
    cmp dword [pq_used], 0          ; partisi bacanya kelebihan
    je .part
    add eax, 512
.part:
%endif
%ifdef OWN_STACK
    cmp dword [g_rec], 0
    je .r
    add eax, 63
    and eax, -64
    add eax, REC_STACK
.r:
%endif
    ret

; isi angka-angka di header
FUNC finish_image
    mov rax, [o_ptr]
    sub rax, [g_image]
%ifdef OS_WINDOWS
    add eax, 511
    and eax, -512
%endif
    mov [g_image_size], rax
    mov esi, eax
    call data_end
    sub eax, [data_va]
    mov edi, eax                    ; byte variabel
    mov rbx, [g_image]
    mov r12d, [data_va]
%ifdef OS_WINDOWS
%ifndef CPU_ARM64
    sub r12d, P_BASE
%endif
    mov rax, [o_base]
    sub rax, rbx
    add eax, T_RVA - P_HEAD
    HPUT tp_entry, eax
    lea eax, [rsi - P_HEAD]
    HPUT tp_code_size, eax
    HPUT tp_text_raw, eax
    lea eax, [r12 - T_RVA]
    HPUT tp_text_vsize, eax
    HPUT tp_data_rva, r12d
    HPUT tp_data_size, edi
    lea eax, [r12 + rdi + 0xFFFF]
    and eax, -0x10000
    HPUT tp_image_size, eax
%ifndef OWN_STACK
    cmp dword [g_rec], 0
    je .stk
    mov eax, REC_STACK + 0x100000
    HPUT tp_stack, eax
.stk:
%endif
%else
%ifdef CPU_ARM64
    add r12d, P_BASE
%endif
    mov rax, [o_base]
    sub rax, rbx
    add eax, P_BASE + T_RVA
    HPUT tp_entry, eax
    HPUT tp_text_vsize, esi
    HPUT tp_data_rva, r12d
    HPUT tp_data_size, edi
%ifdef CPU_X86
    HPUT tp_text_vsize + 4, esi
    HPUT tp_data_rva + 4, r12d
%else
    HPUT tp_text_vsize + 8, esi
    HPUT tp_data_rva + 8, r12d
%endif
%endif
    ENDF
