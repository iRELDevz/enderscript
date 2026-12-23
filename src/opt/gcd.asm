; loop yang isinya cuma x, y = y, x % y sampai y-nya nol itu fpb: diganti satu node O_GCD, loopnya dibuang.
; hasilnya persis sama buat angka apa pun, tandanya juga. yang dua-duanya ga minus dihitung tanpa bagi
; (liat pas nulis kodenya), sisanya tetep dibagi terus kayak aslinya.
; dikerjain paling akhir, soalnya kalo loop luarnya bisa jadi simd bentuk aslinya lebih kenceng.

BSS
gc_x    resd 1                          ; phi x, phi y, sama sisanya
gc_y    resd 1
gc_r    resd 1
CODE

; phi loop vx_mark di node eax -> eax = phi-nya, edx = isinya di putaran berikutnya. z kalo bukan phi
gc_phi:
    call strip
    cmp byte [rcx + N_OP], O_PHI
    jne .no
    mov edx, [rcx + N_B]
    cmp edx, [vx_mark]
    jne .no
    push rax
    push rax
    ND rcx, [rcx + N_A]
    ND rcx, [rcx + N_C]
    mov eax, [rcx + N_A]
    call strip
    mov edx, eax
    pop rax
    pop rax
    test eax, eax
    ret
.no:
    xor eax, eax
    test eax, eax
    ret

; loop vx_mark..vx_end (frame rbx, region sekarang) cuma ngitung fpb? ecx = kondisi keluarnya. eax = 1 kalo iya
FUNC gc_test
    ; keluarnya pas sisanya nol
    mov eax, ecx
    call strip
    cmp byte [rcx + N_OP], O_CMP
    jne .no
    cmp word [rcx + N_AUX], C_EQ
    jne .no
    ND rax, [rcx + N_B]
    cmp byte [rax + N_OP], O_CONST
    jne .no
    cmp dword [rax + N_LO], 0
    jne .no
    mov eax, [rcx + N_A]
    call strip
    cmp byte [rcx + N_OP], O_MOD
    jne .no
    mov [gc_r], eax
    mov rdi, rcx
    mov eax, [rdi + N_B]
    call gc_phi
    jz .no
    mov [gc_y], eax
    cmp edx, [gc_r]
    jne .no
    mov eax, [rdi + N_A]
    call gc_phi
    jz .no
    mov [gc_x], eax
    cmp edx, [gc_y]
    jne .no
    ; ga ada efek lain. (y pasti bukan nol: udah dicek sebelum loop sama di ujung putaran)
    mov rdi, rbx
    mov esi, [vx_mark]
.body:
    call vstep
    je .body_ok
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_INPUT
    je .no
    cmp eax, O_STREQ
    je .no
    cmp eax, O_ENDIF
    jbe .body
    cmp eax, O_BR
    je .br
    cmp eax, O_DIVCHK
    jne .no
    mov eax, [rbx + N_A]
    call strip
    cmp eax, [gc_y]
    je .body
    jmp .no
.br:
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    je .body
    jmp .no
.body_ok:
    ; yang dipake sesudahnya cuma y sama sisanya
    mov rbx, rdi
    mov eax, [rbx + CF_EDGE]
    test eax, eax
    jz .no
    mov [vx_edge], eax
    add rax, [ir]
    cmp dword [rax + EG_NEXT], 0
    jne .no
    mov eax, [rg_cur]
    mov [cl_rg], eax
    xor r12d, r12d
.slot:
    cmp r12d, [rbx + CF_N]
    jae .yes
    call cl_value
    inc r12d
    test eax, eax
    jz .slot
    cmp eax, [gc_y]
    je .slot
    cmp eax, [gc_r]
    je .slot
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF

; sesudah loopnya ditutup (frame rbx): isi variabel diganti, terus loopnya dibuang
FUNC gc_exit
    mov eax, [gc_x]
    call .init
    mov esi, eax
    mov eax, [gc_y]
    call .init
    mov edi, eax
    ND rcx, esi
    ND rdx, edi
    movzx eax, byte [rcx + N_OP]
    cmp al, [rdx + N_OP]
    jne .node
    cmp eax, O_CONST
    jne .node
    ; dua-duanya angka: dihitung sekarang
    mov eax, [rcx + N_LO]
    mov ecx, [rdx + N_LO]
.step:
    test ecx, ecx
    jz .const
    cmp ecx, -1
    je .minus
    cdq
    idiv ecx
    mov eax, ecx
    mov ecx, edx
    jmp .step
.minus:
    mov eax, ecx
.const:
    mov ecx, eax
    call mk_const
    jmp .have
.node:
    MK O_GCD, esi, edi, 0
.have:
    mov r13d, eax
    xor r12d, r12d
.slot:
    cmp r12d, [rbx + CF_N]
    jae .drop
    call cl_value
    inc r12d
    test eax, eax
    jz .slot
    mov ecx, r13d
    cmp eax, [gc_y]
    je .put
    xor ecx, ecx
    call mk_const
    mov ecx, eax
.put:
    call cl_put
    jmp .slot
.drop:
    call cl_drop
    ENDF
; nilai awal phi eax
.init:
    ND rcx, eax
    ND rcx, [rcx + N_A]
    mov eax, [rcx + N_A]
    ret
