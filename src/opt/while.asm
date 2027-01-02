; loops(n) yang statement pertamanya 'if kondisi: break' itu sebenernya while. kalo pas counternya abis
; kondisinya pasti udah bener, counternya ga usah ada: kondisinya dicek sekali sebelum loop, terus
; di ujung tiap putaran pakai nilai yang baru.

; loops(n) yang isinya cuma satu if (boleh pakai elif) tanpa else: begitu semua kondisinya salah
; ga ada lagi yang berubah, jadi langsung keluar aja. if yang terakhir ditandain (S_MODE = 1)
FUNC wh_mark
    xor ebx, ebx
.l:
    cmp rbx, [g_nstmt]
    jae .r
    STMT rsi, ebx
    inc ebx
    cmp word [rsi + S_KIND], SK_LOOPS
    jne .l
    cmp word [rsi + S_MODE], 1
    ja .l
    mov edi, [rsi + S_PIECES]
    mov ecx, ebx
.if:
    cmp ecx, edi
    jae .l
    STMT rdx, ecx
    cmp word [rdx + S_KIND], SK_IF
    jne .l
    call calls_in                   ; kondisinya sendiri bisa ngubah sesuatu
    test eax, eax
    jnz .l
    mov eax, [rdx + S_PIECES]
    cmp eax, edi
    je .found
    ja .l
    STMT rdx, eax
    cmp word [rdx + S_KIND], SK_ELSE
    jne .l
    cmp [rdx + S_VAR], ecx
    jne .l
    cmp [rdx + S_PIECES], edi
    jne .l
    lea ecx, [eax + 1]
    jmp .if
.found:
    mov word [rdx + S_MODE], 1
    or word [rsi + S_MODE], 1
    jmp .l
.r:
    ENDF

; 'while true' yang jalan keluarnya cuma satu: apa pun yang dikerjain pas sebelum break dipindah ke
; sesudah loopnya. isi loopnya tinggal yang diulang-ulang, jadi kebaca kayak while biasa
FUNC wh_move, 16
    xor ebx, ebx
.l:
    cmp rbx, [g_nstmt]
    jae .r
    mov r12d, ebx
    STMT rsi, ebx
    inc ebx
    cmp dword [rsi + S_KIND], SK_WHILE
    jne .l
    mov edi, [rsi + S_PIECES]
    mov [L(0)], edi
    STMT rax, ebx
    cmp dword [rax + S_KIND], SK_IF | 1 << 16
    jne .l
    cmp [rax + S_PIECES], edi
    jne .l
    mov eax, [rax + S_PARTS]
    mov rcx, [g_roots]
    PART rcx, [rcx + rax * 4]
    cmp byte [rcx + V_KIND], VK_BOOL
    jne .l
    cmp dword [rcx + V_DATA], 0
    je .l
    ; break-nya cuma satu?
    lea ecx, [r12d + 2]
    xor r13d, r13d
.scan:
    cmp ecx, edi
    jae .scanned
    STMT rdx, ecx
    movzx eax, word [rdx + S_KIND]
    cmp eax, SK_FOR
    je .scan_in
    cmp eax, SK_LOOPS
    je .scan_in
    cmp eax, SK_BREAK
    jne .scan_n
    cmp word [rdx + S_MODE], 0
    jne .scan_n
    test r13d, r13d
    jnz .l
    mov r13d, ecx
.scan_n:
    inc ecx
    jmp .scan
.scan_in:
    mov ecx, [rdx + S_PIECES]
    jmp .scan
.scanned:
    test r13d, r13d
    jz .l
    ; ada di dalam if yang mana
    lea ecx, [r12d + 2]
    xor r14d, r14d
.find:
    cmp ecx, r13d
    jae .found
    STMT rdx, ecx
    call .is_block
    jne .find_n
    cmp [rdx + S_PIECES], r13d
    jbe .find_skip
    mov r14d, ecx
.find_n:
    inc ecx
    jmp .find
.find_skip:
    mov ecx, [rdx + S_PIECES]
    jmp .find
.found:
    test r14d, r14d
    jz .l
    STMT rdx, r14d
    movzx eax, word [rdx + S_KIND]
    cmp eax, SK_ELSE
    je .in_if
    cmp dword [rdx + S_KIND], SK_IF
    jne .l
.in_if:
    lea eax, [r13d + 1]
    cmp [rdx + S_PIECES], eax
    jne .l
    inc r14d                        ; yang dipindah: r14..r13
    cmp r14d, r13d
    je .l
    mov ecx, r14d
.cont:
    cmp ecx, r13d
    jae .move
    STMT rdx, ecx
    inc ecx
    movzx eax, word [rdx + S_KIND]
    cmp eax, SK_CONTINUE
    je .l
    cmp eax, SK_FOR
    je .cont_in
    cmp eax, SK_LOOPS
    jne .cont
.cont_in:
    mov ecx, [rdx + S_PIECES]
    jmp .cont
.move:
    ; blok yang ngebungkus jadi lebih pendek
    mov edi, r13d
    sub edi, r14d                   ; banyaknya yang dipindah
    mov ecx, r12d
.wrap:
    STMT rdx, ecx
    call .is_block
    jne .wrap_n
    cmp [rdx + S_PIECES], r13d
    jbe .wrap_n
    sub [rdx + S_PIECES], edi
.wrap_n:
    inc ecx
    cmp ecx, r14d
    jb .wrap
    ; tuker tempat: dibalik masing-masing, terus dibalik semuanya
    mov ecx, r14d
    mov edx, r13d
    call .flip
    mov ecx, r13d
    mov edx, [L(0)]
    call .flip
    mov ecx, r14d
    mov edx, [L(0)]
    call .flip
    ; nomor-nomor statement di dalamnya ikut digeser
    mov esi, r14d
.fix:
    cmp esi, [L(0)]
    jae .l
    STMT rdx, esi
    call .is_block
    jne .fix_ref
    mov ecx, [L(0)]
    sub ecx, edi
    mov eax, edi
    neg eax
    cmp esi, ecx
    jb .fix_end
    mov eax, [L(0)]
    sub eax, r13d
.fix_end:
    add [rdx + S_PIECES], eax
.fix_ref:
    movzx eax, word [rdx + S_KIND]
    cmp eax, SK_ELSE
    je .fix_var
    cmp eax, SK_BREAK
    je .fix_var
    cmp eax, SK_CONTINUE
    je .fix_var
    cmp eax, SK_LOOPS
    jne .fix_call
    mov eax, [rdx + S_MODETOK]      ; takedata: 1 + statementnya
    test eax, eax
    jz .fix_call
    dec eax
    call .shift
    inc eax
    mov [rdx + S_MODETOK], eax
    jmp .fix_call
.fix_var:
    mov eax, [rdx + S_VAR]
    call .shift
    mov [rdx + S_VAR], eax
.fix_call:
    mov ecx, esi
    call calls_in
.fix_c:
    test eax, eax
    jz .fix_n
    dec eax
    shl rax, 4
    add rax, [g_calls]
    mov [rax], esi
    mov eax, [rax + 8]
    jmp .fix_c
.fix_n:
    inc esi
    jmp .fix
.r:
    ENDF
; statement rdx ada isinya? z kalo iya
.is_block:
    movzx eax, word [rdx + S_KIND]
    cmp eax, SK_IF
    je .ib_r
    cmp eax, SK_FOR
    je .ib_r
    cmp eax, SK_LOOPS
    je .ib_r
    cmp eax, SK_ELSE
    je .ib_r
    cmp eax, SK_GROUP
.ib_r:
    ret
; nomor statement lama eax -> yang baru
.shift:
    cmp eax, r14d
    jb .sh_r
    cmp eax, [L(0) + 8]
    jae .sh_r
    cmp eax, r13d
    jae .sh_b
    add eax, [L(0) + 8]
    sub eax, r13d
    ret
.sh_b:
    sub eax, edi
.sh_r:
    ret
; statement ecx..edx urutannya dibalik
.flip:
    dec edx
    cmp ecx, edx
    jge .fl_r
    STMT r8, ecx
    STMT r9, edx
%assign i 0
%rep S_SIZE / 4
    mov eax, [r8 + i]
    mov r10d, [r9 + i]
    mov [r8 + i], r10d
    mov [r9 + i], eax
%assign i i + 4
%endrep
    mov r8, [g_scall]
    test r8, r8
    jz .fl_n
    mov eax, [r8 + rcx * 4]
    mov r9d, [r8 + rdx * 4]
    mov [r8 + rcx * 4], r9d
    mov [r8 + rdx * 4], eax
.fl_n:
    inc ecx
    jmp .flip
.fl_r:
    ret

; kondisi keluar dari wh_form (ecx), punyanya if di statement edx -> eax = nilainya
wh_cond:
    push rbx
    push rbx
    mov ebx, ecx
    ; dihitungnya bisa di mana aja, tapi baris errornya tetep baris if-nya
    STMT rax, edx
    mov eax, [rax + S_TOK]
    shl rax, 4
    add rax, [g_tokens]
    mov eax, [rax + T_LINE]
    mov [bl_line], eax
    and ecx, 0x7FFFFFFF
    call b_cond
    mov ecx, eax
    call cond_known
    test ebx, ebx
    jns .r
    mov ebx, eax
    xor ecx, ecx
    call mk_const
    MK O_CMP, ebx, eax, 0, C_EQ
.r:
    pop rbx
    pop rbx
    ret

; kondisi keluar ecx (dari wh_form) pasti belum kena di kepala tiap putaran, jadi jangkauan isinya ketauan. cuma dari
; perbandingan yang isinya hitungan polos, soalnya di sini dihitung sekali lagi
wh_known:
    mov edx, ecx
    shr edx, 31
    and ecx, 0x7FFFFFFF
; kondisi ecx pasti benar (edx = 1) atau salah (0)
FUNC wh_fact
    mov edi, ecx
    mov esi, edx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_AND
    je .and
    cmp eax, VK_OR
    je .or
    cmp eax, VK_CMP
    jne .r
    cmp byte [rbx + V_TYPE], TY_FLOAT
    je .r
    mov ecx, [rbx + V_DATA]
    call wh_flat
    jnz .r
    mov ecx, [rbx + V_DATA + 4]
    call wh_flat
    jnz .r
    mov ecx, edi
    call b_leaf
    mov ecx, eax
    mov edx, esi
    call refine
    jmp .r
.and:
    test esi, esi
    jz .r
    jmp .both
.or:
    test esi, esi
    jnz .r
.both:
    mov ecx, [rbx + V_DATA]
    mov edx, esi
    call wh_fact
    mov ecx, [rbx + V_DATA + 4]
    mov edx, esi
    call wh_fact
.r:
    ENDF

; ekspresi ecx cuma angka, variabel angka, sama + - * & | ^ geser? z kalo iya
wh_flat:
    push rbx
    push rbx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_INT
    je .r
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_EXPR
    jne .r
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_NEG
    je .one
    cmp eax, OP_MUL
    jbe .two
    cmp eax, OP_BAND
    jb .r
    cmp eax, OP_USHR
    ja .r
.two:
    mov ecx, [rbx + V_DATA + 4]
    call wh_flat
    jnz .r
.one:
    mov ecx, [rbx + V_DATA]
    call wh_flat
    jmp .r
.var:
    VARP rax, [rbx + V_DATA]
    cmp word [rax + VR_TYPE], TY_INT
.r:
    pop rbx
    pop rbx
    ret

; badan ecx..edx diawali 'if kondisi: break' yang murah, atau cuma satu if yang ditandain?
; eax = akar kondisinya (bit 31 = keluarnya kalo salah), 0 kalo bukan
BSS
wh_any  resd 1                  ; 1 = yang mahal juga boleh
CODE
FUNC wh_form
    xor esi, esi
    lea eax, [ecx + 2]
    cmp eax, edx
    ja .no
    STMT rbx, ecx
    cmp word [rbx + S_KIND], SK_IF
    jne .no
    cmp word [rbx + S_MODE], 0
    je .break
    cmp [rbx + S_PIECES], edx
    jne .no
    mov esi, 0x80000000
    jmp .last_ok
.break:
    cmp [rbx + S_PIECES], eax
    jne .no
    cmp eax, edx
    jae .last
    STMT rcx, eax
    cmp word [rcx + S_KIND], SK_ELSE
    je .no
.last:
    cmp word [rbx + S_SIZE + S_KIND], SK_BREAK
    jne .no
    cmp word [rbx + S_SIZE + S_MODE], 0
    jne .no
.last_ok:
    mov eax, [rbx + S_PARTS]
    mov rcx, [g_roots]
    mov ebx, [rcx + rax * 4]
    cmp dword [g_ncalls], 0
    jne .calls
.pure:
    cmp dword [wh_any], 0
    jne .cheap
    mov ecx, ebx
    mov edx, 1
    call cond_cost
    cmp eax, 12
    ja .no
.cheap:
    mov eax, ebx
    or eax, esi
    jmp .r
.calls:
    ; ngeceknya ga boleh kelebihan sekali
    PART rcx, ebx
    call has_call
    jz .pure
.no:
    xor eax, eax
.r:
    ENDF

; statement ecx..edx dikit dan ga ada loopnya? nz kalo iya
wh_small:
    mov r8d, 6
; sama, paling banyak r8d
wh_fewer:
    mov eax, edx
    sub eax, ecx
    cmp eax, r8d
    ja .no
.l:
    cmp ecx, edx
    jae .yes
    call calls_in
    test eax, eax
    jnz .no
    STMT rax, ecx
    inc ecx
    movzx eax, word [rax + S_KIND]
    cmp eax, SK_FOR
    je .no
    cmp eax, SK_LOOPS
    jne .l
.no:
    xor eax, eax
    test eax, eax
    ret
.yes:
    mov eax, 1
    test eax, eax
    ret

%ifndef CPU_ARM64
; ---- nyari di array: while yang isinya cuma i = i + 1 (atau - 1), berentinya kalo a[i + k] <kondisi> x,
; x-nya tetap. elemen-elemennya bisa dicek sekaligus pakai simd, terus langsung loncat ke yang kena

; loop frame rbx udah kebukti ga butuh counter, kondisi keluarnya ecx, jalan paling dikit edx putaran.
; bentuknya pencarian? eax = 1 kalo engga, selain itu kuncinya: 2 / 3 = arraynya di kiri / kanan
; perbandingannya, + k (digeser WS_MID biar ga minus) * 4, + arraynya * 4096
%define WS_MID 512
FUNC wh_seek, 16
    mov edi, ecx
    mov [L(0)], edx
    cmp dword [rbx + CF_N], 1
    jne .no
    mov eax, [rbx + CF_PHI]
    add rax, [ir]
    mov r12d, [rax]                 ; i
    test r12d, r12d
    jz .no
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov ecx, [rax]
    mov rax, [cur]
    mov r13d, [rax + rcx * 4]       ; i yang baru
    mov ecx, r13d
    mov edx, r12d
    call iv_diff
    jz_ eax, .no
    inc edx
    test edx, ~2
    jnz .no
    mov eax, edi
    call strip
    mov rdi, rcx
    cmp byte [rdi + N_OP], O_CMP
    jne .no
    cmp word [rdi + N_AUX], C_GT
    ja .no
    mov dword [L(4)], 2
    mov ecx, [rdi + N_A]
    mov edx, [rdi + N_B]
    call .side
    jnz .found
    mov dword [L(4)], 3
    mov ecx, [rdi + N_B]
    mov edx, [rdi + N_A]
    call .side
    jz .no
.found:
    ; ga ada efek lain, dan cek batasnya cuma buat elemen yang itu
    mov esi, [vx_mark]
.l:
    call vstep
    je .yes
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_CHECK
    je .check
    cmp eax, O_INPUT
    je .no
    cmp eax, O_STREQ
    je .no
    cmp eax, O_ARG
    jb .l
    cmp eax, O_ENDIF
    jbe .l
    cmp eax, O_BR
    je .l
.no:
    mov eax, 1
    jmp .r
.check:
    mov ecx, [rbx + N_A]
    mov edx, r13d
    call iv_diff
    jz_ eax, .no
    mov ecx, [L(4)]
    shr ecx, 2
    and ecx, WS_MID * 2 - 1
    sub ecx, WS_MID
    cmp ecx, edx
    jne .no
    mov ecx, [L(4)]
    shr ecx, 12
    VARP rax, ecx
    mov eax, [rax + VR_ALEN]
    cmp eax, [rbx + N_C]
    je .l
    jmp .no
.yes:
    mov eax, [L(4)]
.r:
    ENDF
; node ecx itu a[i + k], node edx tetap di loop ini? nz kalo iya
.side:
    mov r14d, edx
    mov eax, ecx
    call strip
    cmp byte [rcx + N_OP], O_LOAD
    jne .s_no
    mov rsi, rcx
    mov ecx, [rcx + N_A]
    jz_ ecx, .s_no
    mov edx, r13d
    call iv_diff
    jz_ eax, .s_no
    mov eax, [L(4) + 8]
    call ws_key
    jz .s_no
    mov [L(4) + 8], eax
    mov eax, r14d
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .s_yes
    mov eax, [rcx + N_RG]
.s_up:
    cmp eax, [rg_cur]
    je .s_no
    ND rcx, eax
    mov eax, [rcx + RG_PAR]
    jnz_ eax, .s_up
.s_yes:
    mov eax, 1
    test eax, eax
    ret
.s_no:
    xor eax, eax
    test eax, eax
    ret

; eax = sisi, edx = selisih index node baca rsi (tanpa angkanya) sama i yang baru -> eax = kuncinya, z = ga muat
ws_key:
    add edx, [rsi + N_D]
    add edx, WS_MID - 1             ; 2 sama 3 dipake fpb
    cmp edx, WS_MID * 2 - 1
    jae .no
    inc edx
    mov ecx, [rsi + N_C]
    cmp ecx, 1 << 20
    jae .no
    shl ecx, 12
    lea edx, [rcx + rdx * 4]
    or eax, edx
    test eax, eax
    ret
.no:
    xor eax, eax
    test eax, eax
    ret

; putaran pertamanya udah dicek ga berenti. sisanya jadi satu node pencarian: ecx = kondisi keluarnya,
; edx = if-nya, r8d = statement sesudah loop, r9d = variabelnya, [ws_want] = kunci dari wh_seek, [ws_cnt] = jumlah putaran.
; eax = 0 kalo ternyata ga bisa
BSS
ws_want resd 1
ws_cnt  resd 1
CODE
FUNC wh_find, 48
    mov [L(0)], ecx
    mov [L(4)], edx
    mov [L(8)], r9d
    mov ebx, r8d
    ND rax, [ins_at]
    mov eax, [rax + N_PREV]
    mov [L(12)], eax
    mov ecx, r9d
    call var_read
    mov r12d, eax                   ; i di putaran pertama
    ; putaran kedua: kondisinya jadi contoh buat semua putaran sesudahnya
    mov eax, [L(0)]
    shr eax, 31
    mov ecx, [L(4)]
    add ecx, 2
    sub ecx, eax
    mov edx, ebx
    call b_range
    mov ecx, [L(8)]
    call var_read
    mov r13d, eax
    mov ecx, [L(0)]
    mov edx, [L(4)]
    call wh_cond
    call strip
    mov rdi, rcx
    cmp byte [rdi + N_OP], O_CMP
    jne .no
    movzx ecx, word [rdi + N_AUX]
    mov eax, [rdi + N_A]
    mov r14d, [rdi + N_B]
    mov edx, [ws_want]
    and edx, 3
    mov [L(28)], edx
    cmp edx, 2
    je .sided
    xchg eax, r14d
    push rax
    push rax
    call cond_swap
    mov ecx, eax
    pop rax
    pop rax
.sided:
    mov [L(16)], ecx
    call strip
    mov rsi, rcx                    ; a[i + k]
    cmp byte [rsi + N_OP], O_LOAD
    jne .no
    ; arraynya cukup kecil buat jumlah putarannya, terus x-nya muat di elemennya
    mov ecx, [rsi + N_C]
    VARP rax, ecx
    mov r15d, [rax + VR_ALEN]
    lea eax, [r15 + 2]
    cmp eax, [ws_cnt]
    jge .no
    call el_size
    cmp eax, 4
    ja .no
    je .fits
    mov ecx, 0x7F
    mov edx, 0x7FFF
    cmp eax, 1
    jne .lim
    mov edx, ecx
    mov ecx, [rsi + N_C]
    mov rax, [av_range]
    cmp dword [rax + rcx * 8], 0
    jl .lim
    mov edx, 0xFF
.lim:
    ND rcx, r14d
    cmp [rcx + N_HI], edx
    jg .no
    not edx
    cmp edx, ~0xFF
    jne .lim_lo
    xor edx, edx
.lim_lo:
    cmp [rcx + N_LO], edx
    jl .no
.fits:
    ; k: selisih indexnya sama i yang baru
    mov ecx, [rsi + N_A]
    test ecx, ecx
    jnz .var
    ND rcx, r13d
    cmp byte [rcx + N_OP], O_CONST
    jne .no
    xor edx, edx
    sub edx, [rcx + N_LO]
    jmp .far
.var:
    mov edx, r13d
    call iv_diff
    jz_ eax, .no
.far:
    ; harus node yang sama kayak yang di loop
    mov eax, [L(28)]
    call ws_key
    jz .no
    cmp eax, [ws_want]
    jne .no
    shr eax, 2
    and eax, WS_MID * 2 - 1
    sub eax, WS_MID
    mov [L(20)], eax
    ; maju apa mundur
    mov ecx, r13d
    mov edx, r12d
    call iv_diff
    jz_ eax, .no
    mov [L(24)], edx
    ; mundur: yang kebaca bisa sampai sebelum elemen pertama
    cmp edx, 0
    jg .front_ok
    mov ecx, [rsi + N_C]
    VARP rax, ecx
    cmp dword [rax + VR_OFF], 64
    jb .no
.front_ok:
    ; cek batas elemen kedua ga usah: diganti cek hasilnya, di baris yang sama
    mov edi, [L(12)]
    mov dword [L(32)], 0
.cks:
    ND rbx, edi
    mov edi, [rbx + N_NEXT]
    cmp edi, [ins_at]
    je .made
    ND rbx, edi
    cmp byte [rbx + N_OP], O_CHECK
    jne .cks
    cmp [rbx + N_C], r15d
    jne .cks
    mov ecx, [rbx + N_A]
    mov edx, r13d
    call iv_diff
    jz_ eax, .cks
    cmp edx, [L(20)]
    jne .cks
    cmp dword [L(32)], 0
    jne .cks_cut
    mov eax, [rbx + N_D]
    mov [L(32)], eax
.cks_cut:
    mov edi, [rbx + N_PREV]
    mov rcx, rbx
    call nd_unlink
    jmp .cks
.made:
    mov ecx, O_STREQ
    call nd_new
    mov ecx, [rsi + N_A]
    mov [rax + N_A], ecx
    mov [rax + N_B], r14d
    mov ecx, [rsi + N_C]
    mov [rax + N_C], ecx
    mov ecx, [rsi + N_D]
    mov [rax + N_D], ecx
    mov ecx, [L(16)]
    shl ecx, 8
    or ecx, 3
    ; lewat ujungnya paling jauh selebar simd
    mov dword [rax + N_LO], 1
    lea r8d, [r15 + 33]
    cmp dword [L(24)], 0
    jg .dir
    or ecx, FIND_BACK
    mov dword [rax + N_LO], -32
    mov r8d, r15d
.dir:
    mov [rax + N_HI], r8d
    mov [rax + N_AUX], cx
    mov ecx, edx
    mov edx, [rsi + N_C]
    mov r8d, [L(32)]
    test r8d, r8d
    jnz .line
    mov r8d, [bl_line]
.line:
    call mk_check
    mov ebx, eax
    ; i = index - k
    xor ecx, ecx
    sub ecx, [L(20)]
    jz .same
    call mk_const
    MK O_ADD, ebx, eax, 0
    mov ebx, eax
.same:
    mov ecx, [L(8)]
    mov edx, ebx
    call var_write
    mov eax, 1
    jmp .r
.no:
    mov ecx, [L(8)]
    mov edx, r12d
    call var_write
    xor eax, eax
.r:
    ENDF
%endif

; loop vx_mark (region sekarang) masih bentuk biasa: kondisi break pertamanya -> eax, 0 kalo ga ketemu
wh_first:
    push rbx
    push rsi
    mov esi, [vx_mark]
.l:
    call vstep
    je .no
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ARG
    jb .l
    cmp eax, O_IF
    jne .no
    mov rcx, rbx
.pi:
    ND rcx, [rcx + N_NEXT]
    cmp byte [rcx + N_OP], O_PI
    je .pi
    cmp byte [rcx + N_OP], O_BR
    jne .no
    mov eax, [rcx + N_B]
    cmp eax, [vx_mark]
    jne .no
    mov eax, [rbx + N_A]
    jmp .r
.no:
    xor eax, eax
.r:
    pop rsi
    pop rbx
    ret

; loop vx_mark..vx_end jalan paling dikit ecx putaran. ada cek batas array yang pasti kena duluan?
; indexnya geser terus tiap putaran, jadi sesudah sebanyak elemennya pasti keluar jalur. eax = 1 kalo iya
FUNC wh_index
    mov r12d, ecx
    mov esi, [vx_mark]
.l:
    call vstep
    je .no
    cmp byte [rbx + N_OP], O_CHECK
    jne .l
    ; harus kejalan di tiap putaran
    mov eax, [rbx + N_RG]
    cmp eax, [rg_cur]
    jne .l
    mov eax, [rbx + N_C]
    add eax, 2
    jo .l
    cmp eax, r12d
    jge .l
    mov eax, [rbx + N_A]
    test eax, eax
    jz .l
    call strip
    cmp byte [rcx + N_OP], O_ADD
    jne .phi
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .phi
    mov eax, [rcx + N_A]
    call strip
.phi:
    ; bisa juga nilai tetap + counter, atau nilai tetap - counter
    movzx edx, byte [rcx + N_OP]
    cmp edx, O_SUB
    je .minus
    cmp edx, O_ADD
    jne .one
    mov edi, [rcx + N_B]
    mov eax, [rcx + N_A]
    call .still
    jz .other
    mov eax, edi
    mov edi, [rcx + N_A]
    call .still
    jnz .l
    jmp .other
.minus:
    mov edi, [rcx + N_B]
    mov eax, [rcx + N_A]
    call .still
    jnz .l
.other:
    mov eax, edi
    call strip
.one:
    cmp byte [rcx + N_OP], O_PHI
    jne .l
    mov edi, eax
    mov eax, [rcx + N_B]
    cmp eax, [vx_mark]
    jne .l
    ND rcx, [rcx + N_A]
    mov eax, [rcx + N_C]
    test eax, eax
    jz .l
    ND rcx, eax
    mov eax, [rcx + N_A]
    call strip
    cmp byte [rcx + N_OP], O_ADD
    jne .l
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .l
    mov eax, [rcx + N_A]
    call strip
    cmp eax, edi
    jne .l
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; node eax udah ada sebelum loopnya? z kalo iya
.still:
    push rbx
    ND rbx, eax
    call carry_in
    pop rbx
    ret

; ecx = kondisi, edx = 0: ngecek nilai awal putaran, 1: ngecek nilai buat putaran berikutnya.
; r8d = paling dikit berapa putaran. eax = 1 kalo sesudah segitu putaran kondisinya pasti bener (frame rbx)
FUNC wh_ends, 48
    mov [L(12)], edx
    mov [L(0)], r8d
    mov [L(24)], rbx
    mov dword [L(8)], 0
    mov dword [L(20)], 0
    mov dword [L(44)], 0
    mov eax, ecx
    call strip
    mov [L(32)], rcx
    cmp byte [rcx + N_OP], O_CMP
    jne .never
.again:
    mov rbx, [L(24)]
    mov rsi, [L(32)]
    mov dword [L(4)], 0
    mov dword [L(40)], 0
    movzx r13d, word [rsi + N_AUX]
    cmp r13d, C_GT
    ja .never
    cmp r13d, C_NE
    je .never
    mov edx, [rsi + N_A]
    mov r12d, [rsi + N_B]
    cmp dword [L(20)], 0
    je .side
    mov ecx, r13d
    call cond_swap
    mov r13d, eax
    mov edx, [rsi + N_B]
    mov r12d, [rsi + N_A]
.side:
    mov eax, edx
    call .phi
    jz .no
    ; r14d = phi, r12 = pembandingnya, rbx = nilai awal, rsi = nilai putaran berikutnya
    add r12, [ir]
    ND rcx, r14d
    ND rcx, [rcx + N_A]
    ND rbx, [rcx + N_A]
    ND rcx, [rcx + N_C]
    mov eax, [rcx + N_A]
    call strip
    mov rsi, rcx
    movzx eax, byte [rsi + N_OP]
    cmp eax, O_ADD
    je .add
    cmp eax, O_SUB
    je .sub
    cmp eax, O_SHR
    je .shr
    cmp eax, O_MOD
    je .euclid
    cmp eax, O_DIV
    jne .no
    mov eax, [rsi + N_A]
    call strip
    cmp eax, r14d
    jne .no
    ND rcx, [rsi + N_B]
    mov edi, [rcx + N_LO]
    cmp edi, 2
    jge .shrink
.no:
    ; phi lain mungkin nilainya sama, atau phi-nya di sisi satunya
    cmp dword [L(12)], 0
    je .other
    mov rbx, [L(24)]
    mov eax, [L(8)]
    cmp eax, [rbx + CF_N]
    jb .again
.other:
    mov dword [L(8)], 0
    mov dword [L(44)], 0
    inc dword [L(20)]
    cmp dword [L(20)], 2
    jb .again
.never:
    xor eax, eax
    jmp .r
.shr:
    mov eax, [rsi + N_A]
    call strip
    cmp eax, r14d
    jne .no
    mov edi, 2
    jmp .shrink
.euclid:
    ; x, y = y, x % y: y-nya makin deket ke nol, minus atau engga. n putaran butuh y paling dikit fibonacci(n + 1)
    mov eax, [rsi + N_B]
    call strip
    cmp eax, r14d
    jne .no
    mov eax, [rsi + N_A]
    call strip
    cmp byte [rcx + N_OP], O_PHI
    jne .no
    mov eax, [rcx + N_B]
    cmp eax, [vx_mark]
    jne .no
    ND rcx, [rcx + N_A]
    ND rcx, [rcx + N_C]
    mov eax, [rcx + N_A]
    call strip
    cmp eax, r14d
    jne .no
    mov dword [L(4)], 1
.shrink:
    ; makin kecil sampe nol
    cmp r13d, C_LE
    ja .no
    cmp r13d, C_GE
    je .no
    mov eax, [r12 + N_LO]
    cmp r13d, C_LT
    jne .s_le
    dec eax
.s_le:
    test eax, eax
    js .no
    cmp r13d, C_EQ
    jne .s_go
    cmp dword [r12 + N_HI], 0
    jne .no
.s_go:
    cmp dword [L(4)], 0
    jne .fib
    ; (yang mulainya minus langsung keluar, kecuali kalo yang ditunggu pas nol)
    xor r8d, r8d
    mov eax, [rbx + N_HI]
    cmp dword [rbx + N_LO], 0
    jge .s_l
    cmp r13d, C_EQ
    je .no
    test eax, eax
    js .count
.s_l:
    test eax, eax
    jz .count
    xor edx, edx
    div edi
    inc r8d
    jmp .s_l
.fib:
    ; y awal yang paling jauh dari nol
    mov ecx, [rbx + N_HI]
    test ecx, ecx
    jns .f_hi
    neg ecx
.f_hi:
    mov eax, [rbx + N_LO]
    test eax, eax
    jns .f_lo
    neg eax
.f_lo:
    cmp ecx, eax
    jae .f_max
    mov ecx, eax
.f_max:
    xor r8d, r8d
    mov eax, 1                      ; fibonacci r8d + 1, terus yang sesudahnya
    mov edx, 1
.f_l:
    cmp edx, ecx
    ja .count
    inc r8d
    add eax, edx
    xchg eax, edx
    jmp .f_l
.add:
    mov edi, [rsi + N_B]
    mov eax, [rsi + N_A]
    call strip
    cmp eax, r14d
    je .step
    mov edi, [rsi + N_A]
    mov eax, [rsi + N_B]
    call strip
    cmp eax, r14d
    jne .no
.step:
    ; langkahnya antara edx sama ecx
    ND rcx, edi
    mov edx, [rcx + N_LO]
    mov ecx, [rcx + N_HI]
    jmp .linear
.sub:
    mov eax, [rsi + N_A]
    call strip
    cmp eax, r14d
    jne .no
    ND rcx, [rsi + N_B]
    mov edx, [rcx + N_HI]
    mov ecx, [rcx + N_LO]
    cmp ecx, INT_MIN
    je .no
    neg edx
    neg ecx
.linear:
    cmp r13d, C_GE
    je .up
    cmp r13d, C_GT
    je .up
    cmp r13d, C_EQ
    je .no
    ; turun: dianggap naik pakai kebalikannya
    cmp ecx, 0
    jge .no
    neg ecx
    mov edi, ecx
    mov eax, [r12 + N_LO]
    add eax, edx
    jo .no
    mov eax, [rbx + N_HI]
    sub eax, [r12 + N_LO]
    jo .no
    jmp .far
.up:
    cmp edx, 0
    jle .no
    mov edi, edx
    mov eax, [r12 + N_HI]
    add eax, ecx
    jo .no
    mov eax, [r12 + N_HI]
    sub eax, [rbx + N_LO]
    jo .no
.far:
    ; harus maju eax (tambah satu kalo pas sama belum keluar), minimal edi per putaran
    cmp r13d, C_LE
    je .no_plus
    cmp r13d, C_GE
    je .no_plus
    add eax, 1
    jo .no
.no_plus:
    xor r8d, r8d
    cmp eax, 0
    jle .count
    lea eax, [eax + edi - 1]
    xor edx, edx
    div edi
    mov r8d, eax
.count:
    add r8d, [L(40)]
    cmp r8d, [L(0)]
    ja .no
    mov eax, 1
.r:
    ENDF
; nilai eax -> r14d = phi loop ini yang dicek. z kalo bukan
.phi:
    call strip
    cmp dword [L(12) + 8], 0
    jne .ph_next
    mov r14d, eax
    cmp byte [rcx + N_OP], O_PHI
    jne .ph_no
    mov edx, [rcx + N_B]
    cmp edx, [vx_mark]
    jne .ph_no
.ph_yes:
    mov eax, 1
    test eax, eax
    ret
.ph_next:
    mov edx, eax
    ; "n - 2 < 2" udah disederhanain jadi "n < 4": yang dicek nilai awal putarannya, jadi telat satu
    cmp dword [L(44) + 8], 0
    jne .ph_l
    mov dword [L(44) + 8], 1
    cmp byte [rcx + N_OP], O_PHI
    jne .ph_l
    mov r14d, eax
    mov eax, [rcx + N_B]
    cmp eax, [vx_mark]
    jne .ph_l
    mov dword [L(40) + 8], 1
    jmp .ph_yes
.ph_l:
    mov r8d, [L(8) + 8]
    cmp r8d, [rbx + CF_N]
    jae .ph_no
    mov eax, [rbx + CF_PHI]
    add rax, [ir]
    mov r14d, [rax + r8 * 4]
    inc r8d
    mov [L(8) + 8], r8d
    test r14d, r14d
    jz .ph_l
    ND rcx, r14d
    ND rcx, [rcx + N_A]
    ND rcx, [rcx + N_C]
    mov eax, [rcx + N_A]
    call strip
    cmp eax, edx
    jne .ph_l
    jmp .ph_yes
.ph_no:
    xor eax, eax
    test eax, eax
    ret

; PT_SAFE variabel (eax) -> naiknya tiap putaran. 1, 3, 5 = 1, 2, 3 terus -1, -3, -5 = -1, -2, -3
iv_dec:
    test eax, eax
    js .neg
    inc eax
    sar eax, 1
    ret
.neg:
    dec eax
    sar eax, 1
    ret

; ---- selisih dua nilai

IV_MAX equ 12
BSS
iv_n    resd 1
iv_c    resd 1                  ; jumlah konstantanya
iv_fuel resd 1
iv_tab  resd IV_MAX * 2         ; node, dikali berapa
CODE

; node ecx sama edx bedanya cuma konstanta? eax = 1 kalo iya, edx = bedanya (ecx - edx)
FUNC iv_diff
    mov esi, edx
    xor eax, eax
    mov [iv_n], eax
    mov [iv_c], eax
    mov dword [iv_fuel], 40
    mov edx, 1
    call iv_term
    mov ecx, esi
    mov edx, -1
    call iv_term
    xor eax, eax
    cmp dword [iv_fuel], 0
    jle .r
    mov edx, [iv_n]
    lea rcx, [iv_tab]
.l:
    test edx, edx
    jz .ok
    cmp dword [rcx + 4], 0
    jne .r
    add rcx, 8
    dec edx
    jmp .l
.ok:
    mov eax, 1
.r:
    mov edx, [iv_c]
    ENDF

; tambahin node ecx dikali edx ke daftarnya
iv_term:
    push rbx
    push rsi
    mov esi, edx
.next:
    dec dword [iv_fuel]
    jle .r
    mov eax, ecx
    call strip
    mov rbx, rcx
    movzx ecx, byte [rbx + N_OP]
    cmp ecx, O_CONST
    je .const
    cmp ecx, O_ADD
    je .add
    cmp ecx, O_SUB
    je .sub
    cmp ecx, O_NEG
    je .neg
    lea rcx, [iv_tab]
    mov edx, [iv_n]
.find:
    test edx, edx
    jz .new
    cmp [rcx], eax
    je .found
    add rcx, 8
    dec edx
    jmp .find
.new:
    cmp dword [iv_n], IV_MAX
    jae .full
    inc dword [iv_n]
    mov [rcx], eax
    mov dword [rcx + 4], 0
.found:
    add [rcx + 4], esi
.r:
    pop rsi
    pop rbx
    ret
.full:
    mov dword [iv_fuel], 0
    jmp .r
.const:
    mov eax, [rbx + N_LO]
    imul eax, esi
    add [iv_c], eax
    jmp .r
.sub:
    mov ecx, [rbx + N_B]
    mov edx, esi
    neg edx
    call iv_term
    mov ecx, [rbx + N_A]
    jmp .next
.add:
    mov ecx, [rbx + N_B]
    mov edx, esi
    call iv_term
    mov ecx, [rbx + N_A]
    jmp .next
.neg:
    neg esi
    mov ecx, [rbx + N_A]
    jmp .next

; ---- jumlah putaran dari kondisi keluarnya

; loops(n) yang diawali 'if i > n: break' (atau isinya cuma if i <= n: ..), kalo i-nya naik / turun rata:
; berapa putaran sampai keluarnya bisa dihitung duluan, jadi loopnya loop biasa tanpa break.
; yang dianggap rata itu kata bangunan sebelumnya (PT_SAFE variabelnya), dibuktiin lagi sama loop_core
%define TR_LAST 12              ; node: isi variabel for pas loopnya abis
%define TR_N    16
%define TR_LIST 20              ; variabel, naiknya, entri tebakannya
%define TR_MAX  4
%define TR_SIZE (TR_LIST + TR_MAX * 12)

BSS
b_trip   resd 1                 ; buat b_loop berikutnya: kondisi yang udah dibuang
tr_chain resd 1
tr_var   resd 1                 ; variabel for-nya
tr_inv   resd 1
tr_part  resd 1                 ; 1 = kondisinya cuma sebagian, if-nya tetep ada
tr_leaf  resd 1
tr_n     resd 1
tr_list  resd TR_MAX * 3
tr_a     resd 1                 ; sisi yang makin gede, sisi yang makin kecil: node ekspresi terus node nilainya
tr_b     resd 1
tr_sa    resd 1                 ; naiknya masing-masing
tr_sb    resd 1
tr_cc    resd 1
tr_cnt   resd 1                 ; node: jumlah putaran aslinya
tr_blk   resd 1
tr_c0    resd 1                 ; node: langsung keluar di putaran pertama?
tr_t     resd 1                 ; node: hasilnya
tr_from  resd 1
tr_free  resd 1                 ; 1 = while: tr_cnt cuma pajangan
tr_need  resd 1                 ; yang harus dicek pas jalan. 1: tr_b <= tr_lb, 2: tr_a >= tr_la, 4: putarannya muat
tr_la    resd 1
tr_lb    resd 1
wh_cold  resd 1                 ; > 0 = lagi di versi yang jarang kejalan: jangan bikin versi lagi
CODE

; ekspresi ecx naik berapa tiap putaran -> edx. eax = 0 kalo ga ketauan
FUNC tr_slope
    PART rbx, ecx
    xor edi, edi
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_INT
    je .yes
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_EXPR
    jne .no
    movzx r12d, byte [rbx + V_NEG]
    cmp r12d, OP_SLEN
    je .len
    cmp r12d, OP_NEG
    ja .no
    mov ecx, [rbx + V_DATA]
    call tr_slope
    test eax, eax
    jz .no
    mov edi, edx
    cmp r12d, OP_NEG
    je .neg
    mov ecx, [rbx + V_DATA + 4]
    call tr_slope
    test eax, eax
    jz .no
    mov esi, edx
    cmp r12d, OP_ADD
    je .add
    cmp r12d, OP_SUB
    je .sub
    mov eax, esi
    or eax, edi
    cmp r12d, OP_MUL
    je .mul
    ; bagi: cuma kalo dua-duanya tetap, sama pembaginya angka
    test eax, eax
    jnz .no
    mov ecx, [rbx + V_DATA + 4]
    call .int
    jz .no
    jmp .yes
.mul:
    test eax, eax
    jz .yes
    mov ecx, [rbx + V_DATA + 4]
    call .int
    jnz .scale
    mov edi, esi
    mov ecx, [rbx + V_DATA]
    call .int
    jz .no
.scale:
    cmp eax, 1024
    ja .no
    imul edi, eax
    jmp .lim
    ; panjang teks yang ga berubah di loop ini
.len:
    PART rcx, [rbx + V_DATA]
    cmp byte [rcx + V_KIND], VK_VAR
    jne .no
    mov ecx, [rcx + V_DATA]
    call tr_text
    jz .no
    jmp .yes
.neg:
    neg edi
    jmp .yes
.sub:
    neg esi
.add:
    add edi, esi
.lim:
    cmp edi, 1024
    jg .no
    cmp edi, -1024
    jl .no
.yes:
    mov edx, edi
    mov eax, 1
    jmp .r
.var:
    mov esi, [rbx + V_DATA]
    VARP rax, esi
    cmp word [rax + VR_TYPE], TY_INT
    jne .no
    cmp dword [rax + VR_ALEN], 0
    jne .no
    mov rax, [v_mark]
    mov eax, [rax + rsi * 4]
    cmp eax, [stamp]
    je .moves
    cmp esi, [tr_var]
    jne .yes
    inc edi
    jmp .yes
.moves:
    cmp esi, [tr_var]
    je .no
    mov ecx, [bl_stmt]
    mov edx, esi
    call pt_get
    test rax, rax
    jz .no
    mov edi, [rax + PT_SAFE]
    lea ecx, [edi + 1]
    test ecx, 1
    jnz .no
    ; dicatet, soalnya harus dibuktiin
    mov ecx, [tr_n]
    cmp ecx, TR_MAX
    jae .no
    inc dword [tr_n]
    lea ecx, [ecx + ecx * 2]
    lea rdx, [tr_list]
    lea rdx, [rdx + rcx * 4]
    mov [rdx], esi
    mov [rdx + 4], edi
    sub rax, [pt_tab]
    mov [rdx + 8], eax
    mov eax, edi
    call iv_dec
    mov edi, eax
    jmp .yes
.no:
    xor eax, eax
.r:
    ENDF
; node ekspresi ecx angka positif? nz kalo iya, eax = isinya
.int:
    PART rax, ecx
    cmp byte [rax + V_KIND], VK_INT
    mov eax, [rax + V_DATA]
    jne .int_no
    cmp eax, 0
    jg .int_r
.int_no:
    xor eax, eax
.int_r:
    test eax, eax
    ret

; teks variabel ecx pasti tetep selama loop bl_stmt? nz kalo iya
tr_text:
    mov rax, [tw_head]
    mov eax, [rax + rcx * 4]
    cmp eax, -1
    je .no
    mov ecx, [bl_stmt]
    STMT rdx, ecx
    mov edx, [rdx + S_PIECES]
.l:
    test eax, eax
    jz .yes
    dec eax
    cmp eax, ecx
    jbe .skip
    cmp eax, edx
    jb .no
.skip:
    mov r8, [tw_next]
    mov eax, [r8 + rax * 4]
    jmp .l
.yes:
    mov eax, 1
    test eax, eax
    ret
.no:
    xor eax, eax
    test eax, eax
    ret

; ngitung ekspresi ecx bisa error (index, bagi nol)? eax = 1 kalo iya
FUNC tr_risky
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_EXPR
    je .expr
    cmp eax, VK_CALL
    je .yes
    cmp eax, VK_CMP
    je .two
    cmp eax, VK_AND
    je .two
    cmp eax, VK_OR
    je .two
.no:
    xor eax, eax
    jmp .r
.elem:
    ; (index angka udah dicek duluan sama sema)
    PART rcx, [rbx + V_DATA + 4]
    cmp byte [rcx + V_KIND], VK_INT
    je .no
.yes:
    mov eax, 1
    jmp .r
.expr:
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_NEG
    je .one
    cmp eax, OP_RAND
    je .yes
    cmp eax, OP_CHAR
    je .yes
    cmp eax, OP_BYTE
    je .yes
    cmp eax, OP_NUM
    je .yes
    cmp eax, OP_UDIV
    je .div
    cmp eax, OP_UMOD
    je .div
    cmp eax, OP_DIV
    je .div
    cmp eax, OP_MOD
    jne .two
.div:
    PART rcx, [rbx + V_DATA + 4]
    cmp byte [rcx + V_KIND], VK_INT
    jne .yes
    cmp dword [rcx + V_DATA], 0
    je .yes
.two:
    mov ecx, [rbx + V_DATA + 4]
    call tr_risky
    test eax, eax
    jnz .r
.one:
    mov ecx, [rbx + V_DATA]
    call tr_risky
.r:
    ENDF

; cari perbandingan yang rata di kondisi ecx. eax = 1 kalo ketemu
FUNC tr_find
    mov esi, ecx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_CMP
    je .cmp
    mov edx, VK_OR
    cmp dword [tr_inv], 0
    je .pair
    mov edx, VK_AND
.pair:
    cmp eax, edx
    jne .no
    mov dword [tr_part], 1
    mov ecx, [rbx + V_DATA]
    call tr_find
    test eax, eax
    jnz .r
    ; yang kiri tetep dihitung di putaran yang keluar, tapi putaran itu dibuang: errornya ga boleh ikut ilang
    mov ecx, [rbx + V_DATA]
    call tr_risky
    test eax, eax
    jnz .no
    mov ecx, [rbx + V_DATA + 4]
    call tr_find
    jmp .r
.cmp:
    mov eax, [tr_chain]
.c_l:
    test eax, eax
    jz .c_ok
    add rax, [ir]
    cmp [rax + TR_LEAF], esi
    je .no
    mov eax, [rax + TR_NEXT]
    jmp .c_l
.c_ok:
    mov [tr_leaf], esi
    mov dword [tr_n], 0
    movzx eax, byte [rbx + V_NEG]
    dec eax
    lea rcx, [cmp_conds]
    movzx edi, byte [rcx + rax]
    xor edi, [tr_inv]
    mov esi, [rbx + V_DATA]
    mov ecx, esi
    call tr_slope
    test eax, eax
    jz .no
    mov r12d, edx
    mov ebx, [rbx + V_DATA + 4]
    mov ecx, ebx
    call tr_slope
    test eax, eax
    jz .no
    mov r13d, edx
    ; yang kiri dibikin yang makin gede
    mov eax, r12d
    sub eax, r13d
    jz .no
    jns .sides
    xchg r12d, r13d
    xchg esi, ebx
    mov ecx, edi
    call cond_swap
    mov edi, eax
    mov eax, r12d
    sub eax, r13d
.sides:
    cmp r12d, 0
    jl .no
    cmp r13d, 0
    jg .no
    lea ecx, [eax - 1]
    test ecx, eax
    jz .even
    cmp dword [tr_free], 0          ; baginya cuma buat yang selisihnya pasti ga minus
    je .no
.even:
    cmp edi, C_GE
    je .set
    cmp edi, C_GT
    je .set
    cmp edi, C_EQ
    jne .no
    cmp eax, 1
    jne .no
.set:
    mov [tr_a], esi
    mov [tr_b], ebx
    mov [tr_sa], r12d
    mov [tr_sb], r13d
    mov [tr_cc], edi
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; variabel edx dipake buat ngitung jumlah putaran di r8d (TR_*)? ecx = naiknya, 0 = engga. rax tetep
tr_has:
    push rax
    push rbx
.l:
    xor ecx, ecx
    test r8d, r8d
    jz .r
    ND rbx, r8d
    mov r8d, [rbx + TR_NEXT]
    mov ecx, [rbx + TR_N]
.f:
    test ecx, ecx
    jz .l
    cmp [rbx + TR_LIST], edx
    je .yes
    add rbx, 12
    dec ecx
    jmp .f
.yes:
    mov ecx, [rbx + TR_LIST + 4]
.r:
    pop rbx
    pop rax
    ret

; badan ecx..edx (r8d = jumlah putarannya, tr_var, tr_chain) bisa dihitung? eax = 0 kalo engga.
; tr_c0 = langsung keluar?, tr_from = badan yang baru. jumlah putarannya dari tr_trip
FUNC tr_make, 16
    mov [L(0)], ecx
    mov [L(4)], edx
    mov [tr_cnt], r8d
    mov dword [tr_need], 0
    ND rax, r8d
    cmp dword [rax + N_HI], 2
    jl .no
    cmp dword [tr_var], -1
    je .form
    cmp dword [rax + N_LO], 1
    jl .no
.form:
    ; yang dihitung duluan cuma satu perbandingannya, sisanya tetep dicek tiap putaran
    mov dword [wh_any], 1
    call wh_form
    mov dword [wh_any], 0
    test eax, eax
    jz .no
    mov ebx, eax
    shr eax, 31
    mov [tr_inv], eax
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8d, -1
    call scan_mod
    mov ecx, [tr_var]
    cmp ecx, -1
    je .find
    mov rax, [v_mark]
    mov eax, [rax + rcx * 4]
    cmp eax, [stamp]
    je .no
.find:
    mov dword [tr_part], 0
    mov ecx, ebx
    and ecx, 0x7FFFFFFF
    call tr_find
    test eax, eax
    jz .no
    ; nilai di putaran pertama
    mov dword [L(8)], 0
    mov ecx, [tr_var]
    cmp ecx, -1
    je .eval
    call var_read
    mov [L(8)], eax
    mov ecx, 1
    call mk_const
    mov edx, eax
    mov ecx, [tr_var]
    call var_write
.eval:
    mov ecx, [tr_a]
    call b_expr
    mov [tr_a], eax
    mov r12d, eax
    mov ecx, [tr_b]
    call b_expr
    mov [tr_b], eax
    mov r13d, eax
    ; ga boleh muter balik sebelum keluar: paling jauh lewat dikit dari sisi satunya, atau sebanyak putarannya
    ND rsi, r12d
    ND rdi, r13d
    cmp dword [tr_free], 0
    jne .free
    ND rbx, [tr_cnt]
    mov ebx, [rbx + N_HI]
    mov ecx, [tr_sa]
    test ecx, ecx
    jz .down
    call .past
    add ecx, [rdi + N_HI]
    jno .down
    mov ecx, [tr_sa]
    IMULO ecx, ebx, .undo
    add ecx, [rsi + N_HI]
    jo .undo
.down:
    mov ecx, [tr_sb]
    neg ecx
    jz .fits
    call .past
    neg ecx
    add ecx, [rsi + N_LO]
    jno .fits
    mov ecx, [tr_sb]
    IMULO ecx, ebx, .undo
    add ecx, [rdi + N_LO]
    jo .undo
.fits:
    mov ecx, [tr_cc]
    shl ecx, 8
    or ecx, O_CMP
    mov edx, r12d
    mov r8d, r13d
    xor r9d, r9d
    call mk
    mov [tr_c0], eax
    ND rcx, [tr_cnt]
    cmp dword [rcx + N_LO], 1
    jge .block
    mov ecx, 1
    call mk_const
    MK O_CMP, [tr_cnt], eax, 0, C_LT
    MK O_OR, [tr_c0], eax, 0
    mov [tr_c0], eax
.block:
    mov ecx, TR_SIZE
    call ir_bytes
    mov rdi, rax
    sub rax, [ir]
    mov [tr_blk], eax
    mov eax, [tr_chain]
    mov [rdi + TR_NEXT], eax
    mov eax, [tr_leaf]
    mov [rdi + TR_LEAF], eax
    mov eax, [tr_inv]
    mov [rdi + TR_INV], eax
    mov ecx, [tr_n]
    mov [rdi + TR_N], ecx
    lea ecx, [ecx + ecx * 2]
    lea rsi, [tr_list]
    lea rdi, [rdi + TR_LIST]
.copy:
    test ecx, ecx
    jz .copied
    mov eax, [rsi]
    mov [rdi], eax
    add rsi, 4
    add rdi, 4
    dec ecx
    jmp .copy
.copied:
    mov eax, [L(0)]
    cmp dword [tr_part], 0
    jne .from
    add eax, 2
    sub eax, [tr_inv]
.from:
    mov [tr_from], eax
    mov eax, 1
    jmp .r
.undo:
    mov ecx, [tr_var]
    cmp ecx, -1
    je .no
    mov edx, [L(8)]
    call var_write
.no:
    xor eax, eax
.r:
    ENDF
; pas keluar paling jauh lewat ecx - 1 (kalo > atau <: ecx) dari sisi satunya
.past:
    cmp dword [tr_cc], C_GT
    je .past_r
    dec ecx
.past_r:
    ret
    ; while: muter baliknya harus beneran ga mungkin, putarannya juga harus muat di int
.free:
    mov r8d, [rdi + N_HI]
    mov r9d, [rsi + N_LO]
    mov ecx, [tr_sa]
    test ecx, ecx
    jz .f_b
    call .past
    mov edx, INT_MAX
    sub edx, ecx
    mov [tr_lb], edx
    cmp r8d, edx
    jle .f_b
    cmp [rdi + N_LO], edx
    jg .undo
    mov r8d, edx
    or dword [tr_need], 1
.f_b:
    mov ecx, [tr_sb]
    neg ecx
    jz .f_gap
    call .past
    mov edx, INT_MIN
    add edx, ecx
    mov [tr_la], edx
    cmp r9d, edx
    jge .f_gap
    cmp [rsi + N_HI], edx
    jl .undo
    mov r9d, edx
    or dword [tr_need], 2
.f_gap:
    cmp dword [tr_cc], C_EQ
    jne .f_sub
    mov eax, [rsi + N_HI]
    cmp eax, [rdi + N_LO]
    jg .f_dyn
.f_sub:
    sub r8d, r9d
    jo .f_dyn
    cmp dword [tr_cc], C_GT
    je .f_fit
    dec r8d
.f_fit:
    cmp r8d, INT_MAX
    jl .f_ok
.f_dyn:
    or dword [tr_need], 4
.f_ok:
    cmp dword [tr_need], 0
    je .fits
    cmp dword [wh_cold], 0
    jne .undo
    mov ecx, [L(0)]
    mov edx, [L(4)]
    call tr_worth
    jz .undo
    jmp .fits

; badan ecx..edx untung kalo jumlah putarannya dihitung duluan, biarpun kodenya jadi dua? nz kalo iya
tr_worth:
    mov eax, edx
    sub eax, ecx
    cmp eax, 40
    ja .no
.l:
    cmp ecx, edx
    jae .yes
    call calls_in
    test eax, eax
    jnz .no
    STMT rax, ecx
    inc ecx
    movzx eax, word [rax + S_KIND]
    cmp eax, SK_OUT
    je .no
    cmp eax, SK_INPUT
    je .no
    cmp eax, SK_DEEP
    jne .l
.no:
    xor eax, eax
    test eax, eax
    ret
.yes:
    mov eax, 1
    test eax, eax
    ret

; tr_need jadi satu kondisi -> eax
FUNC tr_guard
    xor ebx, ebx
    test dword [tr_need], 1
    jz .a
    mov ecx, [tr_lb]
    call mk_const
    MK O_CMP, [tr_b], eax, 0, C_LE
    mov ebx, eax
.a:
    test dword [tr_need], 2
    jz .d
    mov ecx, [tr_la]
    call mk_const
    MK O_CMP, [tr_a], eax, 0, C_GE
    call .and
.d:
    test dword [tr_need], 4
    jz .r
    MK O_SUB, [tr_b], [tr_a], 0
    mov esi, eax
    cmp dword [tr_cc], C_GT
    je .gap
    mov ecx, -1
    call mk_const
    MK O_ADD, esi, eax, 0
    mov esi, eax
.gap:
    mov ecx, INT_MAX
    call mk_const
    MK O_CMP, esi, eax, 0, C_ULT
    call .and
.r:
    mov eax, ebx
    ENDF
.and:
    test ebx, ebx
    jz .and_r
    MK O_AND, ebx, eax, 0
.and_r:
    mov ebx, eax
    ret

; jumlah putarannya (yang langsung keluar udah disingkirin) -> eax
FUNC tr_trip, 8
    ; yang barusan dicek tr_guard
    test dword [tr_need], 1
    jz .lim_a
    ND rcx, [tr_b]
    mov edx, [rcx + N_LO]
    mov ecx, [tr_b]
    mov r8d, [tr_lb]
    call mk_pi_range
    mov [tr_b], eax
.lim_a:
    test dword [tr_need], 2
    jz .lim_ok
    ND rcx, [tr_a]
    mov r8d, [rcx + N_HI]
    mov ecx, [tr_a]
    mov edx, [tr_la]
    call mk_pi_range
    mov [tr_a], eax
.lim_ok:
    ND rcx, [tr_cnt]
    mov r8d, [rcx + N_HI]
    mov ecx, [tr_cnt]
    mov edx, 1
    call mk_pi_range
    mov r14d, eax
    MK O_SUB, [tr_b], [tr_a], 0
    mov ebx, eax
    xor esi, esi
    cmp dword [tr_cc], C_GT
    je .gap
    mov ecx, -1
    call mk_const
    MK O_ADD, ebx, eax, 0
    mov ebx, eax
    inc esi
.gap:
    ; bedanya pasti >= 0, muat di int?
    xor edi, edi
    cmp dword [tr_cc], C_EQ
    jne .gap_go
    cmp dword [tr_free], 0
    je .sign
    test dword [tr_need], 4
    jnz .sign
.gap_go:
    ND rcx, [tr_b]
    mov r8d, [rcx + N_HI]
    ND rcx, [tr_a]
    mov eax, r8d
    sub eax, [rcx + N_LO]
    jo .sign
    sub eax, esi
    cmp eax, 0
    jl .sign
    mov ecx, ebx
    xor edx, edx
    mov r8d, eax
    call mk_pi_range
    mov ebx, eax
.sign:
    test dword [tr_need], 4
    jz .grow
    mov ecx, ebx
    xor edx, edx
    mov r8d, INT_MAX - 1
    call mk_pi_range
    mov ebx, eax
.grow:
    mov ecx, [tr_sa]
    sub ecx, [tr_sb]
    cmp ecx, 1
    je .less
    lea eax, [ecx - 1]
    test eax, ecx
    jnz .div
    call bit_no
    MK O_SHR, ebx, 0, eax
    mov ebx, eax
    jmp .less
.div:
    mov edi, ecx
    mov ecx, ebx
    xor edx, edx
    mov r8d, INT_MAX
    call mk_pi_range
    mov ebx, eax
    mov ecx, edi
    call mk_const
    MK O_DIV, ebx, eax, 0
    mov ebx, eax
.less:
    ND rcx, ebx
    cmp dword [rcx + N_LO], 0
    jl .uns
    MK O_CMP, ebx, r14d, 0, C_LT
    jmp .min
.uns:
    MK O_CMP, ebx, r14d, 0, C_ULT
.min:
    mov edi, eax
    mov ecx, 1
    call mk_const
    mov [L(0)], eax
    MK O_ADD, ebx, eax, 0
    MK O_SEL, edi, eax, r14d
    ND rcx, r14d
    mov r8d, [rcx + N_HI]
    mov ecx, eax
    mov edx, 1
    call mk_pi_range
    mov ebx, eax
    ; variabel for: yang bikin keluar itu putaran sesudahnya, kecuali emang udah abis
    cmp dword [tr_var], -1
    je .r
    mov edi, r14d
    mov eax, [tr_chain]
    test eax, eax
    jz .last
    add rax, [ir]
    mov edi, [rax + TR_LAST]
.last:
    MK O_CMP, ebx, r14d, 0, C_LT
    mov esi, eax
    MK O_ADD, ebx, [L(0)], 0
    MK O_SEL, esi, eax, edi
    ND rcx, [tr_blk]
    mov [rcx + TR_LAST], eax
.r:
    mov eax, ebx
    ENDF
