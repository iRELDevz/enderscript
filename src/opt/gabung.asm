; a[j] sesudah 'if a[j + 1] > a[j]: j += 1': dua-duanya udah kebaca pas ngecek if-nya, jadi tinggal dipilih, ga usah
; nunggu j yang baru ketauan dulu.
;
; kalo if-nya masih lompatan (if j < n and a[j + 1] > a[j]), di cabang yang satu udah ada, di cabang lainnya belum. bacanya
; dipindah ke ujung tiap cabang: yang udah ada dipake, yang belum dibaca di situ, terus digabung sama kayak j-nya. yang
; dibaca ga nambah

%define LJ_MAX 8
%define LJ_FAR 48               ; dicari ke belakang sejauh ini

BSS
lj_n     resd 1
lj_tab   resd LJ_MAX * 5        ; yang udah pernah: index, tambahannya, array, versi isinya, hasilnya
CODE

; elemen ecx + edx array r8d, versi isinya r9d. eax = nilainya, 0 kalo ga ada untungnya
FUNC ld_join, 64
    mov r13d, edx
    mov r14d, r8d
    mov [L(0)], r9d
    mov eax, ecx
    call strip
    movzx edx, byte [rcx + N_OP]
    cmp edx, O_ADD
    je .flat
    cmp edx, O_SEL
    je .flat
    cmp edx, O_PHI
    jne .no
    mov esi, eax
    mov rbx, rcx
    lea rdi, [lj_tab]
    mov r12d, [lj_n]
.m_l:
    dec r12d
    js .m_no
    cmp [rdi], esi
    jne .m_n
    cmp [rdi + 4], r13d
    jne .m_n
    cmp [rdi + 8], r14d
    jne .m_n
    mov eax, [L(0)]
    cmp [rdi + 12], eax
    jne .m_n
    mov eax, [rdi + 16]
    call visible
    jz .no
    jmp .r
.m_n:
    add rdi, 20
    jmp .m_l
.m_no:
    cmp dword [lj_n], LJ_MAX
    jae .no
    mov ecx, r14d
    call is_win
    jnz .no
    VARP rax, r14d
    cmp word [rax + VR_TYPE], TY_STR
    je .no
    mov edx, [rax + VR_ALEN]
    mov eax, [rbx + N_RG]
    cmp eax, [rg_cur]
    jne .no
    mov edi, [rbx + N_B]
    ND rcx, edi
    cmp byte [rcx + N_OP], O_ENDIF
    jne .no
    ; di cabang mana pun pasti di dalam arraynya
    mov eax, [rbx + N_LO]
    add eax, r13d
    jo .no
    cmp eax, 1
    jl .no
    mov eax, [rbx + N_HI]
    add eax, r13d
    jo .no
    cmp eax, edx
    jg .no
    ; isinya dari dua cabang: nilainya sama penanda ujung cabangnya
    mov ecx, [rbx + N_A]
    call .end_of
    mov [L(4)], eax
    mov [L(8)], edx
    ND rcx, [rbx + N_A]
    mov ecx, [rcx + N_C]
    test ecx, ecx
    jz .no
    mov r12d, ecx
    call .end_of
    mov [L(12)], eax
    mov [L(16)], edx
    ND rcx, r12d
    cmp dword [rcx + N_C], 0
    jne .no
    cmp edx, edi
    jne .no
    ; mundur sampai if-nya: isinya lurus semua, dan arraynya ga diisi
    mov r15d, LJ_FAR
    xor r12d, r12d
    ND rbx, [ins_at]
.b:
    dec r15d
    js .no
    mov eax, [rbx + N_PREV]
    ND rbx, eax
    movzx ecx, byte [rbx + N_OP]
    test ecx, ecx
    jz .no
    cmp ecx, O_INPUT
    jb .b
    je .no
    cmp ecx, O_ARG
    jbe .b
    cmp ecx, O_CHECK
    je .b
    cmp ecx, O_DIVCHK
    je .b
    cmp ecx, O_STORE
    je .b_store
    cmp ecx, O_ENDIF
    je .b_end
    cmp ecx, O_ELSE
    je .b_else
    cmp ecx, O_IF
    jne .no
    cmp r12d, 2
    jne .no
    jmp .found
.b_store:
    cmp [rbx + N_C], r14d
    jne .b
    jmp .no
.b_end:
    cmp eax, edi
    jne .no
    inc r12d
    jmp .b
.b_else:
    cmp eax, [L(8)]
    jne .no
    inc r12d
    jmp .b

.found:
    push qword [mk_lo]
    push qword [mk_hi]
    mov ecx, [L(4) + 16]
    mov edx, [L(8) + 16]
    call .arm
    mov [L(20) + 16], eax
    mov ecx, [L(12) + 16]
    mov edx, [L(16) + 16]
    call .arm
    mov [L(24) + 16], eax
    or eax, [L(20) + 16]
    test eax, eax
    jz .none
    ; yang belum ada dibaca di cabangnya sendiri
    cmp dword [L(20) + 16], 0
    jne .two
    mov ecx, [L(4) + 16]
    mov edx, [L(8) + 16]
    call .fetch
    mov [L(20) + 16], eax
.two:
    cmp dword [L(24) + 16], 0
    jne .both
    mov ecx, [L(12) + 16]
    mov edx, [L(16) + 16]
    call .fetch
    mov [L(24) + 16], eax
.both:
    pop rcx
    mov [mk_hi], ecx
    pop rcx
    mov [mk_lo], ecx
    ; digabung di deretan phi if-nya
    mov eax, edi
.p_l:
    ND rcx, eax
    mov eax, [rcx + N_NEXT]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_PHI
    je .p_l
    push qword [ins_at]
    push qword [ins_at]
    mov [ins_at], eax
    mov ecx, O_PHI
    call nd_new
    pop rcx
    pop rcx
    mov [ins_at], ecx
    mov rbx, rax
    mov r12d, edx
    mov [rbx + N_B], edi
    mov dword [rbx + N_D], -1
    mov ecx, [L(20)]
    call flt_flag
    mov [rbx + N_FL], cl
    ND rcx, [L(20)]
    ND rdx, [L(24)]
    mov eax, [rcx + N_LO]
    cmp eax, [rdx + N_LO]
    jle .lo
    mov eax, [rdx + N_LO]
.lo:
    mov [rbx + N_LO], eax
    mov eax, [rcx + N_HI]
    cmp eax, [rdx + N_HI]
    jge .hi
    mov eax, [rdx + N_HI]
.hi:
    mov [rbx + N_HI], eax
    mov ecx, [L(20)]
    mov edx, r12d
    mov r8d, [L(8)]
    call arg_new
    mov ecx, [L(24)]
    mov edx, r12d
    mov r8d, [L(16)]
    call arg_new
    mov eax, [lj_n]
    inc dword [lj_n]
    imul eax, eax, 20
    lea rcx, [lj_tab]
    add rcx, rax
    mov [rcx], esi
    mov [rcx + 4], r13d
    mov [rcx + 8], r14d
    mov eax, [L(0)]
    mov [rcx + 12], eax
    mov [rcx + 16], r12d
    mov eax, r12d
    jmp .r
    ; if-nya udah ga ada: j-nya j + (0 / 1)
.flat:
    push qword [mk_lo]
    push qword [mk_hi]
    call .pick
    mov r12d, eax
    pop rcx
    mov [mk_hi], ecx
    pop rcx
    mov [mk_lo], ecx
    mov eax, r12d
    jmp .r
.none:
    pop rcx
    mov [mk_hi], ecx
    pop rcx
    mov [mk_lo], ecx
.no:
    xor eax, eax
.r:
    ENDF
; arg ecx -> eax = nilainya, edx = penanda yang ditujunya
.end_of:
    ND rdx, ecx
    mov eax, [rdx + N_A]
.eo_l:
    mov ecx, [rdx + N_NEXT]
    ND rdx, ecx
    cmp byte [rdx + N_OP], O_ARG
    je .eo_l
    mov edx, ecx
    ret

; pindah ke ujung cabang yang penandanya edx. balikinnya .back. ecx tetep
.enter:
    mov eax, [ins_at]
    mov [L(28) + 40], eax
    mov eax, [rg_cur]
    mov [L(32) + 40], eax
    ND rax, edx
    mov r8d, [rax + N_RG]
    mov [rg_cur], r8d
    ND r8, r8d
    mov byte [r8 + RG_OPEN], 1
.en_l:
    mov r8d, [rax + N_PREV]
    ND r9, r8d
    cmp byte [r9 + N_OP], O_ARG
    jne .en_r
    mov edx, r8d
    mov rax, r9
    jmp .en_l
.en_r:
    mov [ins_at], edx
    ret
.back:
    ND rcx, [rg_cur]
    mov byte [rcx + RG_OPEN], 0
    mov ecx, [L(32) + 40]
    mov [rg_cur], ecx
    mov ecx, [L(28) + 40]
    mov [ins_at], ecx
    ret

; elemen index ecx, di cabang yang penandanya edx: udah ada isinya? eax = 0 kalo belum
.arm:
    push rcx
    call .enter
    pop rax
    call strip
    call .pick
.a_back:
    push rax
    call .back
    pop rax
    ret
; elemen index eax (rcx = alamatnya), dari yang udah kebaca sebelum sini -> eax, 0 = ga ada
.pick:
    mov rbx, rcx
    mov edx, r13d
    call .seek
    test eax, eax
    jnz .a_r
    movzx ecx, byte [rbx + N_OP]
    cmp ecx, O_SEL
    je .a_sel
    cmp ecx, O_ADD
    jne .a_r
    ; x + (0 / 1)
    mov eax, [rbx + N_B]
    call strip
    mov r12d, eax
    mov r15d, [rbx + N_A]
    cmp byte [rcx + N_OP], O_CMP
    je .a_step
    mov eax, [rbx + N_A]
    call strip
    mov r12d, eax
    mov r15d, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CMP
    jne .a_no
.a_step:
    mov eax, r15d
    call strip
    lea edx, [r13 + 1]
    call .seek
    test eax, eax
    jz .a_r
    push rax
    mov eax, r15d
    call strip
    mov edx, r13d
    call .seek
    pop rdx
    jmp .a_two
.a_sel:
    mov r12d, [rbx + N_A]
    mov eax, [rbx + N_B]
    call strip
    mov edx, r13d
    call .seek
    test eax, eax
    jz .a_r
    push rax
    mov eax, [rbx + N_C]
    call strip
    mov edx, r13d
    call .seek
    pop rdx
.a_two:
    test eax, eax
    jz .a_r
    mov r15d, eax
    MK O_SEL, r12d, edx, r15d
.a_r:
    ret
.a_no:
    xor eax, eax
    ret

; dibaca di situ
.fetch:
    push rcx
    call .enter
    pop r12
    mov eax, r12d
    test r13d, r13d
    jz .f_go
    mov ecx, r13d
    call mk_const
    MK O_ADD, r12d, eax, 0
.f_go:
    MK O_LOAD, eax, 0, r14d
    jmp .a_back

; elemen eax (rcx = alamatnya) + edx yang udah kebaca dari ins_at ke belakang, dan belum ada yang ngisi arraynya -> eax,
; 0 = ga ada
.seek:
    cmp byte [rcx + N_OP], O_ADD
    jne .k_go
    ND r8, [rcx + N_B]
    cmp byte [r8 + N_OP], O_CONST
    jne .k_go
    add edx, [r8 + N_LO]
    mov eax, [rcx + N_A]
    call strip
    jmp .seek
.k_go:
    mov r9d, eax
    ND r8, [ins_at]
    mov r10d, LJ_FAR
.k_l:
    dec r10d
    js .k_no
    mov ecx, [r8 + N_PREV]
    ND r8, ecx
    movzx eax, byte [r8 + N_OP]
    cmp eax, O_LOAD
    je .k_load
    test eax, eax
    jz .k_no
    cmp eax, O_INPUT
    jb .k_l
    je .k_no
    cmp eax, O_IF
    jbe .k_l
    cmp eax, O_CHECK
    je .k_l
    cmp eax, O_DIVCHK
    je .k_l
    cmp eax, O_STORE
    jne .k_no
    cmp [r8 + N_C], r14d
    jne .k_l
    jmp .k_no
.k_load:
    cmp [r8 + N_C], r14d
    jne .k_l
    cmp [r8 + N_D], edx
    jne .k_l
    mov eax, [r8 + N_A]
    test eax, eax
    jz .k_l
    push rcx
    call strip
    pop rcx
    cmp eax, r9d
    jne .k_l
    mov eax, ecx
    ret
.k_no:
    xor eax, eax
    ret
