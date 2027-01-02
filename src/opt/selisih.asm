; dua index array yang ga mungkin sama: a[i] sama a[j] kalo j = i + 1 + sesuatu yang ga minus. dikurangin dulu, yang sama
; dicoret, terus dilihat jangkauan sisanya kena nol apa engga.
; sekalian pembagi pecahan yang ga mungkin nol: x * x + y * y + 0.01

%define IX_MAX 8                ; paling banyak segini suku yang beda

BSS
ix_node resd IX_MAX             ; sukunya
ix_mul  resd IX_MAX             ; dikali berapa
ix_n    resd 1
ix_sum  resd 1                  ; jumlah angkanya
ix_eq   resd 1                  ; 1 = malah pasti sama
CODE

; node ecx (0 = ga ada) * edx ikut dijumlah. eax = 0 kalo kebanyakan
FUNC ix_add
    test ecx, ecx
    jz .yes
    mov esi, edx
    mov eax, ecx
    call strip
    mov edi, eax
    mov rbx, rcx
    test byte [rbx + N_FL], FL_VEC
    jnz .no
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_CONST
    je .const
    cmp eax, O_ADD
    je .two
    cmp eax, O_SUB
    je .two
    cmp eax, O_SHL
    jne .leaf
    cmp word [rbx + N_AUX], 0
    jne .leaf
    mov ecx, [rbx + N_C]
    cmp ecx, 8
    ja .leaf
    shl esi, cl
    lea eax, [esi + 0x10000]
    cmp eax, 0x20000
    ja .no
    mov ecx, [rbx + N_A]
    mov edx, esi
    call ix_add
    jmp .r
.two:
    mov ecx, [rbx + N_A]
    mov edx, esi
    call ix_add
    test eax, eax
    jz .r
    cmp byte [rbx + N_OP], O_ADD
    je .right
    neg esi
.right:
    mov ecx, [rbx + N_B]
    mov edx, esi
    call ix_add
    jmp .r
.const:
    imul esi, [rbx + N_LO]
    add [ix_sum], esi
    jmp .yes
.leaf:
    lea rdx, [ix_node]
    lea rbx, [ix_mul]
    xor ecx, ecx
.seek:
    cmp ecx, [ix_n]
    jae .new
    cmp [rdx + rcx * 4], edi
    je .found
    inc ecx
    jmp .seek
.found:
    add [rbx + rcx * 4], esi
    jmp .yes
.new:
    cmp ecx, IX_MAX
    jae .no
    mov [rdx + rcx * 4], edi
    mov [rbx + rcx * 4], esi
    inc dword [ix_n]
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; index ecx + edx sama index r8d + r9d pasti beda? eax = 1 kalo iya
FUNC ix_apart
    mov dword [ix_eq], 0
    mov esi, r8d
    sub edx, r9d
    mov [ix_sum], edx
    mov dword [ix_n], 0
    mov edx, 1
    call ix_add
    test eax, eax
    jz .r
    mov ecx, esi
    mov edx, -1
    call ix_add
    test eax, eax
    jz .r
    ; jangkauan jumlahnya: esi..edi. yang ga muat int dianggep ga ketauan
    mov esi, [ix_sum]
    mov edi, esi
    xor r12d, r12d
.term:
    cmp r12d, [ix_n]
    jae .sum
    lea rax, [ix_mul]
    mov ecx, [rax + r12 * 4]
    lea rax, [ix_node]
    mov eax, [rax + r12 * 4]
    inc r12d
    test ecx, ecx
    jz .term
    ND rbx, eax
    mov eax, [rbx + N_LO]
    mov edx, [rbx + N_HI]
    cmp ecx, 1
    je .times
    ; hasil kalinya harus pasti muat
    lea r8d, [ecx + 1024]
    cmp r8d, 2048
    ja .no
    lea r8d, [eax + 0x100000]
    cmp r8d, 0x200000
    ja .no
    lea r8d, [edx + 0x100000]
    cmp r8d, 0x200000
    ja .no
    imul eax, ecx
    imul edx, ecx
.times:
    test ecx, ecx
    jns .order
    xchg eax, edx
.order:
    add esi, eax
    jo .no
    add edi, edx
    jo .no
    jmp .term
.sum:
    test esi, esi
    jg .yes
    test edi, edi
    jl .yes
    or esi, edi
    test esi, esi
    jnz .no
    inc dword [ix_eq]
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF

; pecahan ecx, edx = boleh sedalem apa lagi. eax = 2: pasti di atas nol, 1: ga minus, 0: ga tau. yang bisa nan tetep
; diitung, soalnya nan juga bukan nol
FUNC fl_pos
    mov eax, ecx
    call strip
    mov rbx, rcx
    lea esi, [edx - 1]
    test edx, edx
    jz .no
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_FCONST
    je .const
    cmp eax, O_I2F
    je .int
    cmp eax, O_FMUL
    je .mul
    cmp eax, O_FADD
    je .two
    cmp eax, O_FDIV
    je .two
    cmp eax, O_SEL
    jne .no
    mov ecx, [rbx + N_B]
    mov edx, esi
    call fl_pos
    mov edi, eax
    mov ecx, [rbx + N_C]
    mov edx, esi
    call fl_pos
    cmp eax, edi
    jb .r
    mov eax, edi
    jmp .r
.const:
    mov eax, [rbx + N_D]
    test eax, eax
    js .no
    or eax, [rbx + N_C]
    test eax, eax
    jz .one
    jmp .pos
.int:
    ND rcx, [rbx + N_A]
    cmp dword [rcx + N_LO], 0
    jg .pos
    je .one
    jmp .no
.mul:
    ; x * x. hasilnya bisa kekecilan sampai jadi nol
    mov eax, [rbx + N_A]
    call strip
    mov edi, eax
    mov eax, [rbx + N_B]
    call strip
    cmp eax, edi
    je .one
.two:
    mov ecx, [rbx + N_A]
    mov edx, esi
    call fl_pos
    test eax, eax
    jz .r
    mov edi, eax
    mov ecx, [rbx + N_B]
    mov edx, esi
    call fl_pos
    test eax, eax
    jz .r
    cmp byte [rbx + N_OP], O_FADD
    jne .one
    or eax, edi
    shr eax, 1
    test eax, eax
    jz .one
.pos:
    mov eax, 2
    jmp .r
.one:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; elemen ecx + edx array r8d barusan diisi atau dibaca, dan yang ngisi array itu di antaranya pasti elemen lain?
; eax = nilainya, 0 kalo ga ketauan. cuma jalan lurus ke belakang
FUNC fw_walk, 16
    mov r12d, ecx
    mov r13d, edx
    mov r14d, r8d
    mov esi, FW_NEAR
    cmp dword [bu_hot], 0
    je .go
    mov esi, FW_FAR
.go:
    ND rbx, [ins_at]
.l:
    dec esi
    js .no
    ND rbx, [rbx + N_PREV]
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_LOAD
    je .mem
    cmp eax, O_STORE
    je .mem
    cmp eax, O_INPUT
    jb .plain
    cmp eax, O_CHECK
    je .l
    cmp eax, O_DIVCHK
    je .l
    cmp eax, O_IF
    je .l
    jmp .no
.plain:
    test eax, eax
    jz .no
    jmp .l
.mem:
    cmp [rbx + N_C], r14d
    jne .l
    test byte [rbx + N_FL], FL_VEC
    jz .one
    IS_FLT rbx
    jne .no
.one:
    mov ecx, [rbx + N_A]
    mov edx, [rbx + N_D]
    mov r8d, r12d
    mov r9d, r13d
    call ix_apart
    test eax, eax
    jnz .l
    cmp dword [ix_eq], 0
    jne .same
    ; baca dari tempat yang ga jelas ga apa-apa
    cmp byte [rbx + N_OP], O_LOAD
    je .l
.no:
    xor eax, eax
    jmp .r
.same:
    mov eax, [rbx + N_B]
    cmp byte [rbx + N_OP], O_STORE
    je .r
    mov rax, rbx
    sub rax, [ir]
.r:
    ENDF

; loop vx_mark..vx_end yang putarannya dikit baca array yang barusan diisi satu-satu? eax = 1 kalo iya. kalo dibaca selebar
; simd, prosesornya ga bisa nyomot dari simpanan yang belum turun ke cache: nunggu dulu, lebih lama dari hitungannya
FUNC fw_stall
    mov esi, [vx_mark]
.l:
    call vstep
    je .no
    cmp byte [rbx + N_OP], O_LOAD
    jne .l
    mov eax, [rbx + N_A]
    test eax, eax
    jz .l
    mov r12d, [rbx + N_C]
    mov r13d, FW_FAR / 2
    ND rdi, [vx_mark]
.b:
    dec r13d
    js .l
    ND rdi, [rdi + N_PREV]
    movzx eax, byte [rdi + N_OP]
    test eax, eax
    jz .l
    cmp eax, O_LOOP
    je .l
    cmp eax, O_STORE
    jne .b
    cmp [rdi + N_C], r12d
    jne .b
    ND rcx, [rdi + N_B]
    test byte [rcx + N_FL], FL_VEC
    jz .yes
    IS_FLT rcx
    jne .l
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
