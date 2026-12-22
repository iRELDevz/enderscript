; if yang isinya cuma hitungan pendek ga perlu lompat: dua cabangnya dihitung semua,
; hasilnya dipilih pakai cmov. cabang yang susah ditebak cpu jadi ga ada harganya.

%define IFC_MAX 10

BSS
ifc_cost resd 1
CODE

; buang node rcx dari daftar
nd_unlink:
    mov eax, [rcx + N_PREV]
    mov edx, [rcx + N_NEXT]
    add rax, [ir]
    mov [rax + N_NEXT], edx
    mov edx, [rcx + N_PREV]
    mov eax, [rcx + N_NEXT]
    add rax, [ir]
    mov [rax + N_PREV], edx
    ret

; ongkos node rbx. eax >= 100 kalo ga boleh dihitung di luar cabangnya
node_cost:
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ARG
    je .zero
    cmp eax, O_ELSE
    je .zero
    cmp eax, O_PI
    je .zero
    cmp eax, O_PUREEND
    ja .no
    cmp eax, O_MUL
    je .mul
    cmp eax, O_DIV
    je .div
    cmp eax, O_MOD
    je .div
    cmp eax, O_LOAD
    je .load
    cmp eax, O_PHI
    je .no
    mov eax, 1
    ret
.zero:
    xor eax, eax
    ret
.mul:
    mov eax, 2
    ret
.div:
    mov eax, [rbx + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .no
    cmp dword [rax + N_LO], 0
    je .no
    mov eax, 5
    ret
.load:
    ; indexnya harus udah pasti aman tanpa ngandelin kondisi cabangnya
    mov eax, [rbx + N_C]
    shl rax, 5
    add rax, [g_vars]
    mov edx, [rax + VR_ALEN]
    mov eax, [rbx + N_A]
    test eax, eax
    jz .load_ok
    push rdx
    call strip
    pop rdx
    mov eax, [rcx + N_RG]
    add rax, [ir]
    cmp byte [rax + RG_OPEN], 0
    je .no
    mov eax, [rcx + N_LO]
    add eax, [rbx + N_D]
    jo .no
    cmp eax, 1
    jl .no
    mov eax, [rcx + N_HI]
    add eax, [rbx + N_D]
    jo .no
    cmp eax, edx
    jg .no
.load_ok:
    mov eax, 2
    ret
.no:
    mov eax, 100
    ret

; if yang baru ditutup (frame rbx, endif esi) dilebur kalo murah. balik eax = 1 kalo jadi,
; framenya sekalian dibuang
FUNC if_flat, 16
    mov r14d, esi
    mov eax, [rbx + CF_EDGE]
    test eax, eax
    jz .no
    ND r12, eax                     ; nilai dari cabang benar
    mov eax, [r12 + EG_NEXT]
    test eax, eax
    jz .no
    ND r13, eax                     ; dari cabang salah
    cmp dword [r13 + EG_NEXT], 0
    jne .no
    mov eax, [rbx + CF_MARK]
    ND rdi, eax
    mov [L(0)], rbx
    mov [L(8)], eax
    mov dword [ifc_cost], 0
    mov ebx, [rdi + N_NEXT]
.cost:
    cmp ebx, r14d
    je .cost_ok
    add rbx, [ir]
    call node_cost
    add eax, [ifc_cost]
    mov [ifc_cost], eax
    cmp eax, IFC_MAX
    ja .no_frame
    mov ebx, [rbx + N_NEXT]
    jmp .cost
.cost_ok:
    ; jangkauan hasil tiap variabel dicatat dulu, soalnya sebentar lagi fakta kondisinya ilang
    mov rbx, [L(0)]
    mov ecx, [rbx + CF_N]
    lea ecx, [ecx * 8 + 8]
    call ir_bytes
    mov rdi, rax
    xor esi, esi
.rng:
    cmp esi, [rbx + CF_N]
    jae .rng_ok
    mov ecx, [r12 + rsi * 4 + EG_VALS]
    mov edx, [r13 + rsi * 4 + EG_VALS]
    add rcx, [ir]
    add rdx, [ir]
    mov eax, [rcx + N_LO]
    cmp eax, [rdx + N_LO]
    jle .r1
    mov eax, [rdx + N_LO]
.r1:
    mov [rdi + rsi * 8], eax
    mov eax, [rcx + N_HI]
    cmp eax, [rdx + N_HI]
    jge .r2
    mov eax, [rdx + N_HI]
.r2:
    mov [rdi + rsi * 8 + 4], eax
    inc esi
    jmp .rng
.rng_ok:
    push rdi
    push rdi
    ; pindahin isinya ke region luar
    mov ecx, [L(8) + 16]
    add rcx, [ir]
    mov ebx, [rcx + N_NEXT]
    call nd_unlink
.move:
    cmp ebx, r14d
    je .moved
    add rbx, [ir]
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ARG
    je .drop
    cmp eax, O_ELSE
    je .drop
    mov ecx, [rg_cur]
    mov [rbx + N_RG], ecx
    call nd_rerange
    jmp .move_n
.drop:
    mov rcx, rbx
    call nd_unlink
.move_n:
    mov ebx, [rbx + N_NEXT]
    jmp .move
.moved:
    ND rcx, r14d
    call nd_unlink
    pop rdi
    pop rdi
    mov rbx, [L(0)]
    xor esi, esi
.sel:
    cmp esi, [rbx + CF_N]
    jae .done
    mov ecx, [r12 + rsi * 4 + EG_VALS]
    mov edx, [r13 + rsi * 4 + EG_VALS]
    test ecx, ecx
    jz .sel_n
    cmp ecx, edx
    je .put
    mov eax, [rdi + rsi * 8]
    mov [mk_lo], eax
    mov eax, [rdi + rsi * 8 + 4]
    mov [mk_hi], eax
    mov r8d, ecx
    mov r9d, edx
    mov ecx, [L(8)]
    add rcx, [ir]
    mov edx, [rcx + N_A]
    mov ecx, O_SEL
    call mk_r
    mov ecx, eax
.put:
    mov edx, [rbx + CF_SLOT]
    add rdx, [ir]
    mov edx, [rdx + rsi * 4]
    mov rax, [cur]
    mov [rax + rdx * 4], ecx
.sel_n:
    inc esi
    jmp .sel
.done:
    sub qword [cf_top], CF_SIZE
    mov eax, 1
    jmp .r
.no_frame:
.no:
    xor eax, eax
.r:
    ENDF

; jangkauan node rbx dihitung ulang dari operandnya (fakta dari kondisi ga berlaku lagi)
FUNC nd_rerange
    movzx r12d, byte [rbx + N_OP]
    mov r13, rbx
    mov esi, [rbx + N_A]
    add rsi, [ir]
    cmp r12d, O_PI
    jne .calc
    mov word [rbx + N_AUX], 0
    mov eax, [rsi + N_LO]
    mov [rbx + N_LO], eax
    mov [rbx + N_C], eax
    mov eax, [rsi + N_HI]
    mov [rbx + N_HI], eax
    mov [rbx + N_D], eax
    jmp .r
.calc:
    mov edi, [rbx + N_B]
    cmp r12d, O_LOAD
    jne .b
    xor edi, edi
.b:
    add rdi, [ir]
    mov r15d, [rbx + N_C]
    movzx ebx, word [rbx + N_AUX]
    call range_of
    mov eax, [rl]
    mov [r13 + N_LO], eax
    mov eax, [rh]
    mov [r13 + N_HI], eax
.r:
    ENDF
