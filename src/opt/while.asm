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

; kondisi keluar dari wh_form (ecx) -> eax = nilainya
wh_cond:
    push rbx
    push rbx
    mov ebx, ecx
    and ecx, 0x7FFFFFFF
    call b_cond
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

; badan ecx..edx diawali 'if kondisi: break' yang murah, atau cuma satu if yang ditandain?
; eax = akar kondisinya (bit 31 = keluarnya kalo salah), 0 kalo bukan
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
    mov ecx, ebx
    mov edx, 1
    call cond_cost
    cmp eax, 12
    ja .no
    mov eax, ebx
    or eax, esi
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; statement ecx..edx dikit dan ga ada loopnya? nz kalo iya
wh_small:
    mov eax, edx
    sub eax, ecx
    cmp eax, 6
    ja .no
.l:
    cmp ecx, edx
    jae .yes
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

; ecx = kondisi, edx = 0: ngecek nilai awal putaran, 1: ngecek nilai buat putaran berikutnya.
; r8d = paling dikit berapa putaran. eax = 1 kalo sesudah segitu putaran kondisinya pasti bener (frame rbx)
FUNC wh_ends, 40
    mov [L(12)], edx
    mov [L(0)], r8d
    mov [L(24)], rbx
    mov dword [L(8)], 0
    mov dword [L(20)], 0
    mov eax, ecx
    call strip
    mov [L(32)], rcx
    cmp byte [rcx + N_OP], O_CMP
    jne .never
.again:
    mov rbx, [L(24)]
    mov rsi, [L(32)]
    mov dword [L(4)], 0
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
    ; x, y = y, x % y: tiap dua putaran y-nya jadi kurang dari separo
    mov dword [L(4)], 1
    mov edi, 2
    mov eax, [rsi + N_B]
    call strip
    cmp eax, r14d
    jne .no
    cmp dword [rcx + N_LO], 0
    jl .no
    mov eax, [rsi + N_A]
    call strip
    cmp byte [rcx + N_OP], O_PHI
    jne .no
    mov eax, [rcx + N_B]
    cmp eax, [vx_mark]
    jne .no
    cmp dword [rcx + N_LO], 0
    jl .no
    ND rcx, [rcx + N_A]
    ND rcx, [rcx + N_C]
    mov eax, [rcx + N_A]
    call strip
    cmp eax, r14d
    jne .no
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
    mov eax, [rbx + N_HI]
    cmp dword [rbx + N_LO], 0
    jl .no
    xor r8d, r8d
.s_l:
    test eax, eax
    jz .count
    xor edx, edx
    div edi
    inc r8d
    add r8d, [L(4)]
    jmp .s_l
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
