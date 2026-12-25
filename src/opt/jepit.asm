; if p[i] > batas, p array sempit tapi batas bisa sampai jutaan: simd-nya kepaksa selebar batas, padahal batas di luar
; jangkauan isi p jawabannya udah pasti. jadi batasnya dijepit dulu sebelum loop ke angka paling pinggir yang
; jawabannya masih sama, terus perbandingannya cukup selebar isi p.
;   x > b, x <= b: b dijepit ke lo - 1 .. hi
;   x < b, x >= b: lo .. hi + 1
;   x == b, x != b: lo - 1 .. hi + 1
; kalo pinggirnya sendiri ga muat 16 bit (x bisa -32768 dan b bisa di bawahnya) dibiarin

%define JP_MAX  32

BSS
jp_n    resd 1
jp_tab  resd JP_MAX * 2         ; perbandingannya, kanan / kiri lamanya
jp_old  resd 2                  ; rg_cur sama ins_at loopnya
CODE

; loop region sekarang (vx_mark..vx_end). ecx = 1: dicatet, bisa dibalikin jp_undo
FUNC jp_fit, 24
    mov [L(0)], ecx
    mov dword [jp_n], 0
    mov esi, [vx_mark]
.l:
    call vstep
    je .r
    cmp byte [rbx + N_OP], O_CMP
    jne .l
    cmp esi, [vx_cmp]
    je .l
    movzx r12d, word [rbx + N_AUX]
    cmp r12d, C_GT
    ja .l
    test byte [rbx + N_FL], FL_VEC
    jnz .l
    lea rdi, [rbx + N_B]
    mov ecx, [rbx + N_A]
    call .try
    je .l
    ; kebalik: b < x itu x > b
    lea rdi, [rbx + N_A]
    mov ecx, [rbx + N_B]
    cmp r12d, C_LT
    jb .swap
    xor r12d, C_LT ^ C_GT
.swap:
    call .try
    jmp .l
.r:
    ENDF
; x = node ecx, b = isi [rdi], jenis r12d. z kalo jadi (atau emang ga usah)
.try:
    ND rcx, ecx
    cmp byte [rcx + N_OP], O_CONST
    je .no
    mov r13d, [rcx + N_LO]
    mov r14d, [rcx + N_HI]
    cmp r13d, -0x8000
    jl .no
    cmp r14d, 0x7FFF
    jg .no
    ND r8, [rdi]
    cmp byte [r8 + N_OP], O_CONST
    je .no
    ; dihitung di luar loopnya?
    mov eax, [r8 + N_RG]
    cmp eax, [rg_cur]
    je .no
    add rax, [ir]
    cmp byte [rax + RG_OPEN], 0
    je .no
    cmp r12d, C_LT
    je .up
    cmp r12d, C_GE
    je .up
    dec r13d
    cmp r12d, C_LE
    jae .edges
.up:
    inc r14d
.edges:
    mov ecx, [r8 + N_LO]
    mov edx, [r8 + N_HI]
    cmp ecx, -0x8000
    jl .wide
    cmp edx, 0x7FFF
    jle .no
.wide:
    ; pinggir yang kepake harus muat
    cmp ecx, r13d
    jge .lo_ok
    cmp r13d, -0x8000
    jl .no
.lo_ok:
    cmp edx, r14d
    jle .hi_ok
    cmp r14d, 0x7FFF
    jg .no
.hi_ok:
    cmp dword [L(0) + 8], 0
    je .go
    mov eax, [jp_n]
    cmp eax, JP_MAX
    jae .no
    inc dword [jp_n]
    lea r9, [jp_tab]
    lea r9, [r9 + rax * 8]
    mov rax, rdi
    sub rax, [ir]
    mov [r9], eax
    mov eax, [rdi]
    mov [r9 + 4], eax
.go:
    mov eax, [rg_cur]
    mov [jp_old], eax
    add rax, [ir]
    mov eax, [rax + RG_PAR]
    mov [rg_cur], eax
    mov eax, [ins_at]
    mov [jp_old + 4], eax
    mov ecx, [vx_mark]
    call before_loop
    mov [ins_at], eax
    mov r15d, [rdi]
    mov ecx, r13d
    mov edx, C_LT
    call .edge
    mov ecx, r14d
    mov edx, C_GT
    call .edge
    mov [rdi], r15d
    mov eax, [jp_old]
    mov [rg_cur], eax
    mov eax, [jp_old + 4]
    mov [ins_at], eax
    cmp eax, eax
    ret
.no:
    or eax, 1
    ret
; r15d (jenis edx) ecx: jadi ecx
.edge:
    ND rax, r15d
    cmp edx, C_GT
    je .e_hi
    cmp [rax + N_LO], ecx
    jge .e_r
    mov [L(4) + 16], ecx
    mov eax, [rax + N_HI]
    cmp eax, ecx
    jge .e_1
    mov eax, ecx
.e_1:
    mov [L(8) + 16], eax
    jmp .e_go
.e_hi:
    cmp [rax + N_HI], ecx
    jle .e_r
    mov [L(8) + 16], ecx
    mov eax, [rax + N_LO]
    cmp eax, ecx
    jle .e_2
    mov eax, ecx
.e_2:
    mov [L(4) + 16], eax
.e_go:
    push rdx
    push rdx
    call mk_const
    pop rdx
    pop rdx
    mov [L(12) + 16], eax
    mov ecx, edx
    shl ecx, 8
    or ecx, O_CMP
    mov edx, r15d
    mov r8d, eax
    xor r9d, r9d
    call mk
    mov ecx, [L(4) + 16]
    mov [mk_lo], ecx
    mov ecx, [L(8) + 16]
    mov [mk_hi], ecx
    mov edx, eax
    mov ecx, O_SEL
    mov r8d, [L(12) + 16]
    mov r9d, r15d
    call mk_r
    mov r15d, eax
.e_r:
    ret

; ternyata ga jadi simd: dibalikin kayak semula
jp_undo:
    mov ecx, [jp_n]
    lea rdx, [jp_tab]
.l:
    test ecx, ecx
    jz .r
    dec ecx
    ND rax, [rdx]
    mov r8d, [rdx + 4]
    mov [rax], r8d
    add rdx, 8
    jmp .l
.r:
    mov [jp_n], ecx
    ret
