; cek batas array di dalam loop. kalo indexnya naik / turun rata ngikutin counter, cukup dicek pas awal
; sama akhirnya aja sebelum loopnya mulai:
;   if index awal sama akhirnya aman: loop tanpa cek (jadi bisa simd)
;   else: loop biasa, errornya tetep keluar di putaran yang bener

%define FC_MAX 16

BSS
fc_arm  resd 1                  ; buat b_loop berikutnya: 1 = versi tanpa cek, 2 = versi biasa
fc_if   resd 1                  ; marker if-nya
fc_rg   resd 1                  ; region cabang tanpa cek
fc_n    resd 1                  ; node: banyak putaran
fc_cond resd 1
fc_phi  resd 1                  ; counter loop yang lagi dibangun, 0 = cek kayak biasa
fc_u    resd 1                  ; salinan badan ke berapa
fc_cnt  resd 1
fc_list resd FC_MAX
CODE

; node eax udah ada sebelum region fc_rg? z kalo iya
fc_outside:
    push rcx
    push rdx
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    je .r
    mov edx, [rcx + N_RG]
.up:
    cmp edx, [fc_rg]
    je .in
    add rdx, [ir]
    mov edx, [rdx + RG_PAR]
    test edx, edx
    jnz .up
    jmp .r
.in:
    mov ecx, 1
    test ecx, ecx
.r:
    pop rdx
    pop rcx
    ret

; index eax naik berapa tiap putaran -> edx. eax = 0 kalo ga rata
FUNC fc_slope
    call strip
    mov esi, eax
    mov rbx, rcx
    xor edi, edi
    call fc_outside
    jz .yes
    mov edi, 1
    cmp esi, [fc_phi]
    je .yes
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_ADD
    je .go
    cmp r12d, O_SUB
    je .go
    cmp r12d, O_MUL
    je .go
    cmp r12d, O_SHL
    je .go
    cmp r12d, O_NEG
    jne .no
.go:
    mov eax, [rbx + N_A]
    call fc_slope
    test eax, eax
    jz .no
    mov edi, edx
    cmp r12d, O_NEG
    je .neg
    cmp r12d, O_SHL
    je .shl
    mov eax, [rbx + N_B]
    call fc_slope
    test eax, eax
    jz .no
    cmp r12d, O_ADD
    je .add
    cmp r12d, O_SUB
    je .sub
    ; kali: salah satunya harus tetap. dikali yang ga ketauan: naiknya juga ga ketauan
    mov eax, edx
    or eax, edi
    test eax, eax
    jz .yes
    test edx, edx
    jnz .no
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .no
    mov eax, [rcx + N_LO]
    cmp eax, 0x7FFF
    jg .no
    cmp eax, -0x7FFF
    jl .no
    imul edi, eax
    jmp .lim
.neg:
    neg edi
    jmp .yes
.shl:
    mov ecx, [rbx + N_C]
    cmp ecx, 15
    ja .no
    shl edi, cl
    jmp .lim
.sub:
    neg edx
.add:
    add edi, edx
.lim:
    cmp edi, 0xFFFF
    jg .no
    cmp edi, -0xFFFF
    jl .no
.yes:
    mov edx, edi
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; index eax (udah pasti rata) pas counternya ecx -> eax
FUNC fc_eval
    mov edi, ecx
    call strip
    mov esi, eax
    mov rbx, rcx
    call fc_outside
    mov eax, esi
    jz .r
    cmp esi, [fc_phi]
    je .phi
    mov eax, [rbx + N_A]
    mov ecx, edi
    call fc_eval
    mov r12d, eax
    movzx ecx, byte [rbx + N_OP]
    cmp ecx, O_NEG
    je .neg
    cmp ecx, O_SHL
    je .shl
    mov eax, [rbx + N_B]
    mov ecx, edi
    call fc_eval
    movzx ecx, byte [rbx + N_OP]
    mov edx, r12d
    mov r8d, eax
    xor r9d, r9d
    call mk
    jmp .r
.neg:
    MK O_NEG, r12d, 0, 0
    jmp .r
.shl:
    MK O_SHL, r12d, 0, [rbx + N_C]
    jmp .r
.phi:
    mov ecx, [fc_u]
    neg ecx
    call mk_const
    MK O_ADD, edi, eax, 0
.r:
    ENDF

; region dari sekarang sampai fc_rg dibuka (cl = 1) / ditutup (cl = 0)
fc_regions:
    mov eax, [rg_cur]
.l:
    ND rdx, eax
    mov [rdx + RG_OPEN], cl
    cmp eax, [fc_rg]
    mov eax, [rdx + RG_PAR]
    jne .l
    ret

; index ecx ke array isi edx elemen: ceknya dipindah ke sebelum loop. eax = 1 kalo bisa.
; edx minus: banyak elemennya di node -edx, yang udah ada sebelum loopnya
FUNC fc_try, 24
    mov ebx, ecx
    mov [L(0)], edx
    mov eax, ebx
    call fc_slope
    test eax, eax
    jz .r
    mov eax, [fc_cnt]
    cmp eax, FC_MAX - 3
    jg .no
    mov edi, edx
    xor ecx, ecx
    call fc_regions
    mov eax, [ins_at]
    mov [L(4)], eax
    mov eax, [rg_cur]
    mov [L(8)], eax
    mov eax, [fc_if]
    mov [ins_at], eax
    ND rcx, eax
    mov eax, [rcx + N_RG]
    mov [rg_cur], eax
    ; putarannya kebanyakan bisa bikin indexnya muter balik
    mov r12d, 1
    mov eax, edi
    test eax, eax
    jns .abs
    neg eax
.abs:
    cmp eax, 1
    jbe .ends
    mov ecx, eax
    mov eax, INT_MAX
    xor edx, edx
    div ecx
    ND rcx, [fc_n]
    cmp [rcx + N_HI], eax
    jle .ends
    mov ecx, eax
    call mk_const
    MK O_CMP, [fc_n], eax, 0, C_LE
    call .put
.ends:
    mov ecx, 1
    call mk_const
    mov ecx, eax
    call .one
    test edi, edi
    jz .ok
    mov ecx, [fc_n]
    call .one
.ok:
    mov eax, [L(4)]
    mov [ins_at], eax
    mov eax, [L(8)]
    mov [rg_cur], eax
    mov ecx, 1
    call fc_regions
    mov eax, r12d
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; pas counternya ecx: 1 <= index <= isi
.one:
    push rcx
    mov eax, ebx
    call fc_eval
    mov esi, eax
    mov ecx, -1
    call mk_const
    MK O_ADD, esi, eax, 0
    mov esi, eax
    mov ecx, [L(0) + 16]
    mov eax, ecx
    neg eax
    test ecx, ecx
    js .top
    call mk_const
.top:
    MK O_CMP, esi, eax, 0, C_ULT
    pop rcx
; kondisi eax ikut dicek. kalo pasti salah: r12d = 0, ceknya tetep di dalam loop
.put:
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .p_find
    cmp dword [rcx + N_LO], 0
    jne .p_r
    xor r12d, r12d
    ret
.p_find:
    lea rdx, [fc_list]
    mov ecx, [fc_cnt]
.p_l:
    test ecx, ecx
    jz .p_new
    cmp [rdx], eax
    je .p_r
    add rdx, 4
    dec ecx
    jmp .p_l
.p_new:
    mov [rdx], eax
    inc dword [fc_cnt]
    mov ecx, [fc_cond]
    test ecx, ecx
    jz .p_set
    MK O_AND, ecx, eax, 0
.p_set:
    mov [fc_cond], eax
.p_r:
    ret

; loop di vx_* (region sekarang) punya cek yang bisa dipindah? eax = 1 kalo iya
FUNC fc_worth
    xor edi, edi
    cmp dword [fc_if], 0
    jne .r
    mov eax, [rg_cur]
    mov [fc_rg], eax
    ND rcx, [vx_mark]
    mov eax, [rcx + N_C]
    mov [fc_phi], eax
    ND rcx, [rcx + N_A]
    cmp dword [rcx + N_HI], 8
    jl .done
    mov esi, [vx_mark]
.l:
    call vstep
    je .done
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_LOOP
    je .loop
    cmp eax, O_STREQ
    je .char
    cmp eax, O_CHECK
    jne .l
    mov eax, [rbx + N_A]
    jmp .slope
    ; huruf teks yang ada salinannya
.char:
    cmp word [rbx + N_AUX], SQ_CHARF
    jne .l
    ND rcx, [rbx + N_A]
    cmp word [rcx + N_AUX], SQ_BLEN
    je .window
    cmp word [rcx + N_AUX], SQ_FLAT
    jne .l
.char_idx:
    mov eax, [rbx + N_B]
.slope:
    call fc_slope
    or edi, eax
    jmp .l
    ; byte teks: bisa lewat jendelanya?
.window:
    mov ecx, [rbx + N_C]
    call win_get
    test eax, eax
    jz .l
    jmp .char_idx
.loop:
    xor edi, edi
.done:
    mov dword [fc_phi], 0
.r:
    mov eax, edi
    ENDF
