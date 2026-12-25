; isi array: seluruh program dibangun dulu tanpa ditulis, buat nyari nilai apa aja yang pernah
; disimpan ke tiap array. tebakan awalnya cuma 0, dilebarin sampai semua simpanan muat. ngelebarinnya
; loncat-loncat biar cepet, jadi terakhir dihitung sekali lagi: yang bener-bener disimpan doang yang dicatat.
; array yang isinya kecil disimpan 1 atau 2 byte per elemen, jadi lebih muat di cache.

%define NARROW_MIN 32   ; array sekecil ini ga usah dipersempit

BSS
sweep    resd 1         ; 1 = lagi ngitung doang, ga ada kode yang ditulis
av_chg   resd 1
av_pass  resd 1
av_exact resd 1         ; 1 = lagi ngitung yang terakhir
av_note  resq 1         ; dicatatnya di sini
av_seen  resq 1         ; per variabel: 0 = belum disentuh, 1 = nol awalnya bisa kebaca, lainnya = 2 + nomor
                        ; loop paling luar yang udah ngisi semuanya
av_init  resq 1         ; jangkauan simpanan pertamanya
av_par   resq 1         ; per variabel: 1 = modal angka punya fungsi yang dipanggil beneran. yang dikirim ke
                        ; sana dicatat juga, sama kayak simpanan ke array. pecahan: AP_*
b_top    resd 1         ; b_range berikutnya jalanin statement paling luar
b_stmt   resd 1         ; statement paling luar yang lagi dibangun
CODE

FUNC arr_scan
    mov ecx, dword [g_nvars]
    add ecx, 16
    call mem_alloc
    mov [av_par], rax
    mov r12, rax
    xor esi, esi
.p_fn:
    cmp esi, dword [g_nfn]
    jae .p_done
    FNP rbx, esi
    inc esi
    mov eax, [rbx + FN_FLAG]
    and eax, FF_REAL | FF_USED
    cmp eax, FF_REAL | FF_USED
    jne .p_fn
    mov ecx, [rbx + FN_NPAR]
    mov edx, [rbx + FN_PAR]
    shl rdx, 4
    add rdx, [g_pars]
.p:
    dec ecx
    js .p_fn
    mov eax, [rdx + PR_VAR]
    cmp dword [rdx + PR_TYPE], TY_INT
    lea rdx, [rdx + PR_SIZE]
    je .p_int
    cmp dword [rdx + PR_TYPE - PR_SIZE], TY_FLOAT
    jne .p
    mov byte [r12 + rax], AP_NEW
    jmp .p
.p_int:
    mov byte [r12 + rax], 1
    jmp .p
.p_done:
    xor esi, esi
    xor edi, edi
.v:
    cmp esi, dword [g_nvars]
    jae .v_done
    mov ecx, esi
    call .int_arr
    jne .v_n
    mov rax, [av_range]
    lea rax, [rax + rsi * 8]
    mov dword [rax], 0
    mov dword [rax + 4], 0
    inc edi
.v_n:
    inc esi
    jmp .v
.v_done:
    test edi, edi
    jz .r
    mov ecx, dword [g_nvars]
    lea ecx, [rcx * 4 + 16]
    call mem_alloc
    mov [av_seen], rax
    mov ecx, dword [g_nvars]
    shl ecx, 3
    call mem_alloc
    mov [av_init], rax
    xor ecx, ecx
.v_init:
    mov dword [rax + rcx * 8], INT_MAX
    mov dword [rax + rcx * 8 + 4], INT_MIN
    inc ecx
    cmp ecx, dword [g_nvars]
    jb .v_init
    ; modal ga punya nol awal
    mov rdx, [av_par]
    mov r8, [av_seen]
    xor ecx, ecx
.v_par:
    movzx eax, byte [rdx + rcx]
    add eax, eax
    mov [r8 + rcx * 4], eax
    inc ecx
    cmp ecx, dword [g_nvars]
    jb .v_par
    mov dword [sweep], 1
    mov dword [av_exact], 0
    mov rax, [av_range]
    mov [av_note], rax
    xor ebx, ebx
.pass:
    mov dword [av_chg], 0
    mov [av_pass], ebx
    call run_units
    call fn_units
    call .zero
    call .first
    cmp dword [av_chg], 0
    je .exact
    inc ebx
    cmp ebx, 24
    jb .pass
    ; ga kelar-kelar: dianggap bisa apa aja
    xor esi, esi
.f:
    cmp esi, dword [g_nvars]
    jae .stable
    mov rax, [av_par]
    cmp byte [rax + rsi], AP_SAME
    jne .f_int
    mov byte [rax + rsi], AP_ANY
.f_int:
    mov ecx, esi
    call .int_arr
    jne .f_n
    mov rax, [av_range]
    lea rax, [rax + rsi * 8]
    mov dword [rax], INT_MIN
    mov dword [rax + 4], INT_MAX
.f_n:
    inc esi
    jmp .f
.exact:
    cmp ebx, 2
    jb .stable
    ; isinya pasti di dalam yang barusan, jadi yang disimpan juga pasti di dalam hitungan ini
    mov dword [av_exact], 1
    mov ecx, dword [g_nvars]
    shl ecx, 3
    call mem_alloc
    mov [av_note], rax
    mov rdx, [av_seen]
    xor ecx, ecx
.e_init:
    cmp dword [rdx + rcx * 4], 2
    jb .e_zero
    mov dword [rax + rcx * 8], INT_MAX
    mov dword [rax + rcx * 8 + 4], INT_MIN
.e_zero:
    inc ecx
    cmp ecx, dword [g_nvars]
    jb .e_init
    call run_units
    call fn_units
    call .zero
    mov rcx, [av_range]
    mov rdx, [av_note]
    xor esi, esi
.e:
    cmp esi, dword [g_nvars]
    jae .stable
    push rcx
    push rdx
    mov ecx, esi
    call .int_arr
    pop rdx
    pop rcx
    jne .e_n
    mov eax, [rdx + rsi * 8]
    cmp eax, [rdx + rsi * 8 + 4]
    jg .e_n
    mov [rcx + rsi * 8], eax
    mov eax, [rdx + rsi * 8 + 4]
    mov [rcx + rsi * 8 + 4], eax
.e_n:
    inc esi
    jmp .e
.stable:
    mov dword [sweep], 0
    ; ukuran elemennya
    xor esi, esi
.s:
    cmp esi, dword [g_nvars]
    jae .r
    mov ecx, esi
    call .int_arr
    jne .s_n
    cmp eax, NARROW_MIN
    jb .s_n
%ifdef CPU_X86
    mov r8d, eax
%endif
    mov rax, [av_range]
    lea rax, [rax + rsi * 8]
    mov edx, [rax]
    mov ecx, [rax + 4]
%ifdef CPU_X86
    ; register yang punya bentuk 8-bit cuma empat: yang kecil 2 byte aja
    cmp r8d, 256
    jb .s_two
%endif
    mov eax, 1
    cmp edx, 0
    jl .s_neg
    cmp ecx, 255
    jle .s_set
    jmp .s_two
.s_neg:
    cmp edx, -128
    jl .s_two
    cmp ecx, 127
    jle .s_set
.s_two:
    mov eax, 2
    cmp edx, -32768
    jl .s_n
    cmp ecx, 32767
    jg .s_n
.s_set:
    mov rcx, [av_sz]
    mov [rcx + rsi * 4], eax
.s_n:
    inc esi
    jmp .s
.r:
    ENDF
; variabel ecx array angka? z kalo iya, eax = banyaknya elemen
.int_arr:
    cmp ecx, [g_nv0]
    jae .ia_flat
    VARP rdx, ecx
    mov eax, [rdx + VR_ALEN]
    test eax, eax
    jz .ia_no
    cmp word [rdx + VR_TYPE], TY_INT
    ret
.ia_no:
    ; modal ikut dihitung, tapi ga bisa dipersempit
    mov rax, [av_par]
    movzx eax, byte [rax + rcx]
    cmp eax, 1
    ret
.ia_flat:
    cmp ecx, INT_MIN
    ret
; isi awal semua variabel balik ke nol
.zero:
    xor ecx, ecx
    mov rax, [v_lo]
    mov rdx, [v_hi]
.z:
    cmp ecx, dword [g_nvars]
    jae .z_r
    mov dword [rax + rcx * 4], 0
    mov dword [rdx + rcx * 4], 0
    inc ecx
    jmp .z
.z_r:
    ret

; nol awalnya: array yang diisi semua dulu baru dibaca ga pernah keliatan nolnya
.first:
    xor ecx, ecx
.fi:
    cmp ecx, dword [g_nvars]
    jae .z_r
    mov rax, [av_seen]
    mov edx, [rax + rcx * 4]
    mov rax, [av_range]
    lea rax, [rax + rcx * 8]
    test edx, edx
    jz .fi_n
    cmp edx, 1
    je .fi_zero
    ; tebakan awalnya diganti isi yang pertama
    cmp dword [av_pass], 0
    jne .fi_n
    mov r8, [av_init]
    lea r8, [r8 + rcx * 8]
    mov edx, [r8]
    cmp edx, [r8 + 4]
    jg .fi_n
    mov [rax], edx
    mov edx, [r8 + 4]
    mov [rax + 4], edx
    jmp .fi_chg
.fi_zero:
    ; bisa baru ketauan belakangan
    xor edx, edx
    cmp [rax], edx
    jle .fi_hi
    mov [rax], edx
    mov dword [av_chg], 1
.fi_hi:
    cmp [rax + 4], edx
    jge .fi_n
    mov [rax + 4], edx
.fi_chg:
    mov dword [av_chg], 1
.fi_n:
    inc ecx
    jmp .fi

; elemen array ecx dibaca. eax ga berubah
av_read:
    mov rdx, [av_seen]
    lea rdx, [rdx + rcx * 4]
    mov ecx, [rdx]
    cmp ecx, 1
    je .r
    test ecx, ecx
    jz .set
    ; dibaca di loop yang ngisinya sendiri, atau sebelumnya
    sub ecx, 2
    cmp ecx, [b_stmt]
    jb .r
.set:
    mov dword [rdx], 1
.r:
    ret

; loop paling luar ecx muter edx kali: array yang elemen ke-counternya diisi tiap putaran jadi penuh
FUNC arr_full
    mov r12d, ecx
    mov r13d, edx
    STMT rsi, r12d
    cmp word [rsi + S_KIND], SK_FOR
    jne .r
    mov r14d, [rsi + S_VAR]
    mov edi, [rsi + S_PIECES]
    ; ga boleh keluar atau lompat di tengah, counternya juga ga boleh diubah
    lea ebx, [r12d + 1]
.l:
    cmp ebx, edi
    jae .sets
    mov ecx, ebx
    call calls_in
    test eax, eax
    jnz .r
    STMT rsi, ebx
    inc ebx
    movzx eax, word [rsi + S_KIND]
    cmp eax, SK_BREAK
    je .r
    cmp eax, SK_CONTINUE
    je .r
    cmp eax, SK_FOR
    je .var
    cmp eax, SK_DECL
    je .var
    cmp eax, SK_ASSIGN
    je .var
    cmp eax, SK_INPUT
    je .var
    cmp eax, SK_GROUP
    jne .l
.var:
    cmp [rsi + S_VAR], r14d
    jne .l
    jmp .r
.sets:
    lea ebx, [r12d + 1]
.s:
    cmp ebx, edi
    jae .r
    STMT rsi, ebx
    inc ebx
    movzx eax, word [rsi + S_KIND]
    cmp eax, SK_ASET
    je .set
    cmp eax, SK_FOR
    je .skip
    cmp eax, SK_LOOPS
    je .skip
    cmp eax, SK_GROUP
    je .skip
    cmp eax, SK_IF
    je .skip
    cmp eax, SK_ELSE
    jne .s
.skip:
    mov ebx, [rsi + S_PIECES]
    jmp .s
.set:
    mov eax, [rsi + S_PARTS]
    mov rcx, [g_roots]
    mov eax, [rcx + rax * 4]
    PART rcx, eax
    cmp byte [rcx + V_KIND], VK_VAR
    jne .s
    cmp [rcx + V_DATA], r14d
    jne .s
    mov ecx, [rsi + S_VAR]
    VARP rdx, ecx
    cmp [rdx + VR_ALEN], r13d
    jne .s
    mov rdx, [av_seen]
    lea rdx, [rdx + rcx * 4]
    cmp dword [rdx], 0
    jne .s
    lea eax, [r12d + 2]
    mov [rdx], eax
    jmp .s
.r:
    ENDF

; unit yang barusan dibangun: jangkauan semua yang disimpan ke array dicatat
FUNC arr_note
    mov esi, H_FIRST
.l:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .r
    mov ebx, esi
    add rbx, [ir]
    movzx ecx, byte [rbx + N_OP]
    mov eax, [rbx + N_B]
    cmp ecx, O_STORE
    je .note
    mov eax, [rbx + N_A]
    cmp ecx, O_FILL
    je .note
    cmp ecx, O_INPUT
    je .call
    cmp ecx, O_STOREV
    jne .l
    ; modal yang dititipin di memori
    mov edi, eax
    mov ecx, [rbx + N_C]
    mov rdx, [av_par]
    add rdx, rcx
    movzx eax, byte [rdx]
    test eax, eax
    jz .l
    cmp eax, AP_ANY
    je .l
    cmp eax, 1
    jne .flt
    call .one
    jmp .l
.flt:
    ND rdi, edi
    mov r8, [av_range]
    lea r8, [r8 + rcx * 8]
    cmp byte [rdi + N_OP], O_FCONST
    jne .flt_any
    mov ecx, [rdi + N_C]
    mov r9d, [rdi + N_D]
    cmp eax, AP_NEW
    je .flt_new
    cmp [r8], ecx
    jne .flt_any
    cmp [r8 + 4], r9d
    je .l
.flt_any:
    mov byte [rdx], AP_ANY
    mov dword [av_chg], 1
    jmp .l
.flt_new:
    mov [r8], ecx
    mov [r8 + 4], r9d
    mov byte [rdx], AP_SAME
    mov dword [av_chg], 1
    jmp .l
.note:
    mov edi, eax
    mov ecx, [rbx + N_C]
    VARP rdx, ecx
    cmp word [rdx + VR_TYPE], TY_INT
    jne .l
    call .one
    jmp .l
.call:
    ; modal yang lewat register
    cmp byte [rbx + N_AUX], 2
    jne .l
    movzx r14d, word [rbx + N_AUX]
    shr r14d, 8
    FNP r12, [rbx + N_D]
    mov r13d, [r12 + FN_PAR]
    shl r13, 4
    add r13, [g_pars]
    xor r12d, r12d
.c_par:
    cmp r12d, r14d
    jae .l
    mov eax, [r13 + PR_TYPE]
    mov ecx, [r13 + PR_VAR]
    add r13, PR_SIZE
    cmp eax, TY_STR
    je .c_par
    cmp eax, TY_FLOAT
    je .c_par
    mov edi, [rbx + r12 * 4 + N_A]
    inc r12d
    cmp eax, TY_INT
    jne .c_par
    call .one
    jmp .c_par
; node edi disimpan ke variabel ecx
.one:
    ND rdi, edi
    mov rdx, [av_init]
    lea rdx, [rdx + rcx * 8]
    mov eax, [rdx]
    cmp eax, [rdx + 4]
    jle .seen
    mov eax, [rdi + N_LO]
    mov [rdx], eax
    mov eax, [rdi + N_HI]
    mov [rdx + 4], eax
.seen:
    mov rdx, [av_note]
    lea rdx, [rdx + rcx * 8]
    mov eax, [rdi + N_LO]
    cmp dword [av_exact], 0
    jne .exact
    cmp eax, [rdx]
    jge .hi
    mov dword [av_chg], 1
    ; dilebarin langsung ke batas ukuran berikutnya
    mov ecx, 1
    cmp eax, ecx
    jge .lo_set
    xor ecx, ecx
    test eax, eax
    jns .lo_set
    mov ecx, -128
    cmp eax, ecx
    jge .lo_set
    mov ecx, -32768
    cmp eax, ecx
    jge .lo_set
    mov ecx, -0x3FFFFFFF
    cmp eax, ecx
    jge .lo_set
    mov ecx, INT_MIN
.lo_set:
    mov [rdx], ecx
.hi:
    mov eax, [rdi + N_HI]
    cmp eax, [rdx + 4]
    jle .o_r
    ; batas atas dicoba pas dulu, biar pengalian vektor tau angkanya kecil
    cmp dword [rdx + 4], 0
    je .hi_set
    mov dword [av_chg], 1
    ; terus ke 2^k - 1 terdekat. kalo masih naik juga, langsung ke batas ukuran berikutnya
    cmp dword [av_pass], 4
    jae .hi_size
    mov ecx, 1
.hi_l:
    lea ecx, [ecx + ecx + 1]
    cmp ecx, eax
    jb .hi_l
    jmp .hi_up
.hi_size:
    mov ecx, 127
    cmp eax, ecx
    jle .hi_up
    mov ecx, 255
    cmp eax, ecx
    jle .hi_up
    mov ecx, 32767
    cmp eax, ecx
    jle .hi_up
    mov ecx, 0xFFFFF
    cmp eax, ecx
    jle .hi_up
    mov ecx, 0x3FFFFFFF             ; dua yang segini dijumlahin masih muat
    cmp eax, ecx
    jle .hi_up
    mov ecx, INT_MAX
.hi_up:
    mov eax, ecx
.hi_set:
    mov dword [av_chg], 1
    mov [rdx + 4], eax
.o_r:
    ret
.exact:
    cmp eax, [rdx]
    jge .ex_hi
    mov [rdx], eax
.ex_hi:
    mov eax, [rdi + N_HI]
    cmp eax, [rdx + 4]
    jle .o_r
    mov [rdx + 4], eax
    ret
.r:
    ENDF
