; bagi / sisa bagi sama pembagi yang isinya tetap selama loop: pembaginya dijadiin pengali sekali sebelum
; loop, jadi di dalem loop tinggal kali. pengalinya 64-bit: |M| = 2^62 / |d| dibuletin ke bawah + 1, terus
; x / d = atas(4x * M), tambah 1 kalo minus. |M| selalu kelebihan dikit (biarpun baginya pas), jadi yang
; minus ga pernah bulet, dan lebihnya paling gede |x| / 2^62: ga nyampe ke angka berikutnya.
; d = 0 aman: ga dibagi, toh yang bagi udah dijagain sendiri di dalem.

%define RD_MAX 16

BSS
rd_n    resd 1
rd_tab  resd RD_MAX * 3         ; pembagi, marker loop, node pengalinya
CODE

; semua node unit ini, sesudah share_div
FUNC recip, 16
    mov dword [rd_n], 0
    mov esi, H_FIRST
.l:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .r
    ND rbx, esi
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_DIV
    je .div
    cmp eax, O_MOD
    jne .l
.div:
    test byte [rbx + N_FL], FL_VEC
    jnz .l
    mov eax, [rbx + N_B]
    call strip
    mov r12d, eax                   ; pembaginya
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_CONST
    je .l
    cmp eax, O_SQRT
    je .l
    mov r13d, [rcx + N_RG]
    call .place
    test r14d, r14d
    jz .l
    ; loop itu udah punya pengalinya?
    lea rdi, [rd_tab]
    mov ecx, [rd_n]
.find:
    test ecx, ecx
    jz .new
    mov eax, [rdi + 8]
    cmp [rdi], r12d
    jne .next
    cmp [rdi + 4], r14d
    je .have
.next:
    add rdi, 12
    dec ecx
    jmp .find
.new:
    cmp dword [rd_n], RD_MAX
    jae .l
    inc dword [rd_n]
    mov [rdi], r12d
    mov [rdi + 4], r14d
    ; sebelum salinan awal phi loopnya
    ND rdx, r14d
.args:
    mov eax, [rdx + N_PREV]
    ND rdx, eax
    cmp byte [rdx + N_OP], O_ARG
    je .args
    mov eax, [rdx + N_NEXT]
    mov [ins_at], eax
    mov ecx, O_SQRT
    call nd_raw
    mov word [rax + N_AUX], 1
    mov [rax + N_A], r12d
    ND rcx, r14d
    mov ecx, [rcx + N_RG]
    mov [rax + N_RG], ecx
    ND rcx, r12d
    mov r8d, [rcx + N_LO]
    mov [rax + N_LO], r8d
    mov r8d, [rcx + N_HI]
    mov [rax + N_HI], r8d
    mov [rdi + 8], edx
    call nd_link
    mov eax, [rdi + 8]
.have:
    mov r15d, eax
    ; dua-duanya ga minus: ga usah dibenerin tandanya
    xor r13d, r13d
    ND rcx, [rbx + N_A]
    ND rdx, [rbx + N_B]
    cmp dword [rcx + N_LO], 0
    jl .sign
    cmp dword [rdx + N_LO], 0
    jl .sign
    mov r13d, FL_UNS
.sign:
    cmp byte [rbx + N_OP], O_DIV
    je .set
    ; sisa: x - x / d * d
    mov rcx, rbx
    call share_div.new_div
    mov r12d, eax
    mov rcx, rbx
    mov r8d, eax
    mov r9d, esi
    call share_div.to_sub
    ND rbx, r12d
.set:
    mov [rbx + N_B], r15d
    or [rbx + N_FL], r13b
    jmp .l
.r:
    ENDF

; pembagi di region r13d, yang bagi node rbx -> r14d = marker loop terluar yang pembaginya tetap, 0 kalo ga untung
.place:
    xor r14d, r14d
    xor r15d, r15d                  ; udah ada loop yang putarannya cukup?
    mov edi, [rbx + N_RG]
.up:
    ND rcx, edi
    mov eax, [rcx + RG_LOOP]
    test eax, eax
    jz .par
    ; pembaginya dibikin di dalem loop ini?
    mov edx, r13d
.in:
    cmp edx, edi
    je .p_r
    ND rcx, edx
    mov edx, [rcx + RG_PAR]
    test edx, edx
    jnz .in
    call .many
    test edx, edx
    jz .par
    mov r14d, eax
.par:
    ND rcx, edi
    mov edi, [rcx + RG_PAR]
    test edi, edi
    jnz .up
.p_r:
    ret
; loop marker eax muter cukup banyak? edx = 1 kalo iya. yang ada break-nya ga ketauan
.many:
    ND rcx, eax
    ND rdx, [rcx + N_A]
    cmp dword [rdx + N_HI], 8
    mov edx, 0
    jl .m_r
    mov r8d, eax
    xor r9d, r9d
.m_l:
    mov r8d, [rcx + N_NEXT]
    ND rcx, r8d
    movzx r8d, byte [rcx + N_OP]
    cmp r8d, O_ENDLOOP
    je .m_end
    cmp r8d, O_BR
    jne .m_l
    cmp [rcx + N_B], eax
    jne .m_l
    inc r9d
    jmp .m_l
.m_end:
    cmp [rcx + N_B], eax
    jne .m_l
    cmp r9d, 1
    ja .m_r
    inc edx
.m_r:
    ret
