; tuker s[i] sama s[j], dan j-nya ngikutin isi s[i] yang barusan dibaca (rc4): putaran berikutnya mau baca s[i + 1], tapi
; cpu harus nunggu alamat s[j] ketauan dulu, siapa tau yang diisi itu. makanya s[i + 1] dibaca sebelum s[j] diisi, terus
; dibenerin kalo ternyata emang kena. antrian lewat memorinya jadi ilang

%ifndef CPU_X86                     ; registernya ga cukup
BSS
du_at    resd 1                 ; simpanan yang alamatnya telat ketauan
du_to    resd 1                 ; bacaan yang ditunggu sama alamat itu
CODE

; node eax ngikutin node du_to (di putaran yang sama)? eax = 1 kalo iya
FUNC du_late
    test eax, eax
    jz .no
    dec dword [kp_fuel]
    js .no
    call strip
    cmp eax, [du_to]
    je .yes
    mov rbx, rcx
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_PHI
    je .no
    cmp eax, O_PUREEND
    ja .no
    call op_uses
    mov edi, eax
    test edi, 1
    jz .no
    mov eax, [rbx + N_A]
    call du_late
    test eax, eax
    jnz .r
    test edi, 2
    jz .no
    mov eax, [rbx + N_B]
    call du_late
    test eax, eax
    jnz .r
    test edi, 4
    jz .no
    mov eax, [rbx + N_C]
    call du_late
    jmp .r
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; nilai node eax di putaran berikutnya, dihitung sebelum du_at -> eax, 0 = ga bisa. salinannya mentah, kayak kp_eval
FUNC du_next
    dec dword [kp_fuel]
    js .no
    call strip
    mov esi, eax
    mov rbx, rcx
    call carry_in
    jz .same
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_PHI
    je .phi
    cmp r12d, O_ADD
    jb .no
    cmp r12d, O_SEL
    ja .no
    cmp r12d, O_DIV
    je .no
    cmp r12d, O_MOD
    je .no
    mov eax, r12d
    call op_uses
    mov edi, eax
    mov eax, [rbx + N_A]
    call du_next
    test eax, eax
    jz .r
    mov r13d, eax
    mov r14d, [rbx + N_B]
    mov r15d, [rbx + N_C]
    test edi, 2
    jz .made
    mov eax, r14d
    call du_next
    test eax, eax
    jz .r
    mov r14d, eax
    test edi, 4
    jz .made
    mov eax, r15d
    call du_next
    test eax, eax
    jz .r
    mov r15d, eax
.made:
    cmp dword [kp_dry], 0
    jne .same
    call kp_eval.copy
    mov [rax + N_A], r13d
    mov [rax + N_B], r14d
    mov [rax + N_C], r15d
    mov rbx, rax
    mov esi, edx
    call nd_link
    call nd_rerange
    jmp .same
.phi:
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    jne .no
    ND rcx, [rbx + N_A]
    mov eax, [rcx + N_C]
    test eax, eax
    jz .no
    ND rcx, eax
    cmp dword [rcx + N_C], 0
    jne .no
    mov eax, [rcx + N_A]
    call strip
    mov esi, eax
    mov rbx, rcx
    call carry_in
    jz .same
    ; udah kehitung sebelum simpanannya?
    mov edi, [vx_mark]
.seek:
    ND rax, edi
    mov edi, [rax + N_NEXT]
    cmp edi, esi
    je .same
    cmp edi, [du_at]
    jne .seek
.no:
    xor eax, eax
    jmp .r
.same:
    mov eax, esi
.r:
    ENDF

; nilai node eax di putaran pertama -> eax. mk yang nentuin taruhnya di mana
FUNC du_first
    call strip
    mov esi, eax
    mov rbx, rcx
    call carry_in
    jz .same
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_PHI
    je .phi
    mov eax, r12d
    call op_uses
    mov edi, eax
    mov eax, [rbx + N_A]
    call du_first
    mov r13d, eax
    mov r14d, [rbx + N_B]
    mov r15d, [rbx + N_C]
    test edi, 2
    jz .made
    mov eax, r14d
    call du_first
    mov r14d, eax
    test edi, 4
    jz .made
    mov eax, r15d
    call du_first
    mov r15d, eax
.made:
    movzx ecx, word [rbx + N_AUX]
    shl ecx, 8
    or ecx, r12d
    mov edx, r13d
    mov r8d, r14d
    mov r9d, r15d
    call mk
    jmp .r
.phi:
    ND rcx, [rbx + N_A]
    mov esi, [rcx + N_A]
.same:
    mov eax, esi
.r:
    ENDF

; loop region sekarang, vx_mark..vx_end, badannya udah jadi
FUNC early, 32
    cmp dword [sweep], 0
    jne .r
    ND rax, [vx_mark]
    test word [rax + N_AUX], 4
    jnz .r
    ; badannya lurus doang. if-nya cuma satu, yang di ujung: keluar dari loop
    xor r12d, r12d
    mov esi, [vx_mark]
.flat:
    call vstep
    je .flat_ok
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_INPUT
    je .r
    cmp eax, O_FILL
    je .r
    cmp eax, O_IF
    je .flat_if
    cmp eax, O_LOOP
    je .r
    cmp eax, O_BLOCK
    je .r
    test r12d, r12d
    jz .flat
    cmp eax, O_LOAD
    je .r
    cmp eax, O_STORE
    je .r
    jmp .flat
.flat_if:
    inc r12d
    jmp .flat
.flat_ok:
    cmp r12d, 1
    jne .r
    mov esi, [vx_mark]
.l:
    call vstep
    je .r
    cmp byte [rbx + N_OP], O_LOAD
    jne .l
    test byte [rbx + N_FL], FL_VEC
    jnz .l
    mov eax, [rbx + N_A]
    test eax, eax
    jz .l
    mov [L(4)], esi
    mov [du_to], esi
    mov r13d, [rbx + N_C]
    mov r14d, [rbx + N_D]
    ; simpanan pertama yang alamatnya nunggu bacaan ini
    xor edi, edi
    mov esi, [vx_mark]
.s:
    call vstep
    je .next
    cmp esi, [L(4)]
    jne .s_1
    inc edi
.s_1:
    cmp byte [rbx + N_OP], O_STORE
    jne .s
    cmp [rbx + N_C], r13d
    jne .s
    test edi, edi
    jz .next
    mov dword [kp_fuel], 24
    mov eax, [rbx + N_A]
    call du_late
    test eax, eax
    jz .s
    mov [du_at], esi
    ND rbx, [L(4)]
    mov dword [kp_dry], 1
    mov dword [kp_fuel], 16
    mov eax, [rbx + N_A]
    call du_next
    mov dword [kp_dry], 0
    test eax, eax
    jz .next
    ; index buat putaran berikutnya, harus pasti di dalam array: putaran itu belum tentu ada
    mov eax, [ins_at]
    mov [L(0)], eax
    mov eax, [du_at]
    mov [ins_at], eax
    mov dword [kp_fuel], 16
    mov eax, [rbx + N_A]
    call du_next
    mov [L(8)], eax
    mov ecx, [L(0)]
    mov [ins_at], ecx
    call .inside
    jnz .next
    ; isi buat putaran pertama, dibaca sebelum loopnya (versi arraynya dipalsuin sebentar, kayak carry)
    mov eax, [rbx + N_A]
    call du_first
    mov r12d, eax
    call .inside
    jnz .next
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
    mov [mk_d], r14d
    MK O_LOAD, r12d, 0, r13d
    mov r12d, eax
    mov rcx, [av_ver]
    mov eax, [L(16)]
    mov [rcx + r13 * 4], eax
    mov rcx, [av_rg]
    mov eax, [L(20)]
    mov [rcx + r13 * 4], eax
    ND rbx, r12d
    call carry_in
    jnz .next
    ND rax, [vx_mark]
    mov eax, [rax + N_NEXT]
    mov [ins_at], eax
    mov ecx, r12d
    call phi_head
    mov r15d, eax
    ND rbx, [L(4)]
    mov ecx, [rbx + N_LO]
    mov [rdx + N_LO], ecx
    mov ecx, [rbx + N_HI]
    mov [rdx + N_HI], ecx
    ; yang dibaca duluan
    mov eax, [du_at]
    mov [ins_at], eax
    mov r12d, O_LOAD
    call kp_eval.copy
    mov ecx, [L(8)]
    mov [rax + N_A], ecx
    mov [L(12)], edx
    call nd_link
    ; tiap simpanan sesudahnya: kena?
    mov esi, [du_at]
.fix:
    ND rdi, esi
    mov esi, [rdi + N_NEXT]
    cmp byte [rdi + N_OP], O_STORE
    jne .fix_n
    cmp [rdi + N_C], r13d
    jne .fix_n
    mov [ins_at], esi
    mov ecx, [rdi + N_D]
    sub ecx, r14d
    mov eax, [rdi + N_A]
    test eax, eax
    jz .fix_const
    mov [L(16)], ecx
    call strip
    mov r12d, eax
    mov ecx, [L(16)]
    test ecx, ecx
    jz .fix_cmp
    call mk_const
    mov [L(16)], eax
    mov ecx, O_ADD
    call .node
    mov [rax + N_A], r12d
    mov ecx, [L(16)]
    mov [rax + N_B], ecx
    mov r12d, edx
    jmp .fix_cmp
.fix_const:
    call mk_const
    mov r12d, eax
.fix_cmp:
    ; dua-duanya angka: udah ketauan kena apa ga
    ND rcx, [L(8)]
    cmp byte [rcx + N_OP], O_CONST
    jne .fix_mk
    ND rdx, r12d
    cmp byte [rdx + N_OP], O_CONST
    jne .fix_mk
    mov eax, [rcx + N_LO]
    cmp eax, [rdx + N_LO]
    jne .fix_n
    mov ecx, [rdi + N_B]
    mov [L(12)], ecx
    jmp .fix_n
.fix_mk:
    mov ecx, O_CMP
    call .node
    mov ecx, [L(8)]
    mov [rax + N_A], ecx
    mov [rax + N_B], r12d
    mov word [rax + N_AUX], C_EQ
    mov dword [rax + N_LO], 0
    mov dword [rax + N_HI], 1
    mov r12d, edx
    mov ecx, O_SEL
    call .node
    mov [rax + N_A], r12d
    mov ecx, [rdi + N_B]
    mov [rax + N_B], ecx
    mov ecx, [L(12)]
    mov [rax + N_C], ecx
    mov ecx, [rbx + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, [rbx + N_HI]
    mov [rax + N_HI], ecx
    mov [L(12)], edx
.fix_n:
    cmp esi, [vx_end]
    jne .fix
    mov eax, [L(0)]
    mov [ins_at], eax
    mov ecx, [L(12)]
    mov edx, r15d
    mov r8d, [vx_end]
    call arg_new
    mov byte [rbx + N_OP], O_PI
    mov [rbx + N_A], r15d
    xor eax, eax
    mov [rbx + N_B], eax
    mov [rbx + N_C], eax
    mov [rbx + N_D], eax
    mov [rbx + N_AUX], ax
    jmp .r
.next:
    mov esi, [L(4)]
    jmp .l
.r:
    ENDF
; node op ecx kosong di region loopnya, sebelum ins_at -> rax, edx
.node:
    call nd_raw
    mov ecx, [rg_cur]
    mov [rax + N_RG], ecx
    push rax
    push rdx
    call nd_link
    pop rdx
    pop rax
    ret
; index eax + r14d pasti di dalam array r13d? z kalo iya
.inside:
    ND rcx, eax
    mov eax, [rcx + N_LO]
    add eax, r14d
    jo .in_no
    cmp eax, 1
    jl .in_no
    mov eax, [rcx + N_HI]
    add eax, r14d
    jo .in_no
    VARP rdx, r13d
    cmp eax, [rdx + VR_ALEN]
    jg .in_no
    cmp eax, eax
    ret
.in_no:
    mov eax, 1
    test eax, eax
    ret
%endif
