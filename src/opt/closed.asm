; loop yang isinya cuma tambah, kurang, sama kali: hasil akhirnya dihitung langsung, loopnya dibuang.
; tiap nilai di putaran berikutnya = campuran linear nilai putaran sekarang (perkalian antar nilai dianggap
; nilai baru), jadi satu putaran = satu matriks A dan T putaran = A pangkat T. semuanya modulo 2^32.
; T konstan: dipangkatin sekarang. T baru ketauan pas jalan: bisa kalo (A - 1)^4 = 0, pakai rumus binomial.

%define CP_MAX  24                      ; suku per polinom
%define CP_SIZE (CP_MAX * 8 + 8)
%define CM_MAX  14                      ; ukuran matriks
%define CS_MAX  24

BSS
cl_bad  resd 1                          ; 1 = ga bisa
cl_fuel resd 1
cl_rg   resd 1                          ; region badan loopnya
cl_beg  resd 1                          ; counter awal, batas counter, putaran terakhir (dari 0)
cl_lim  resd 1
cl_trip resd 1
cl_var  resd 1
cl_ns   resd 1                          ; simbol: phi loop ini atau nilai yang ga berubah
cl_sym  resd CS_MAX + 1
cl_next resd CS_MAX + 1                 ; nilainya di putaran berikutnya, 0 = tetap
cl_init resd CS_MAX + 1
cl_nm   resd 1                          ; monomial yang jadi baris matriks
cl_mono resd CM_MAX
cl_bin  resd 4                          ; node T di atas k
cl_row  resd CM_MAX * 2
cl_a    resd CM_MAX * CM_MAX
cl_p    resd CM_MAX * CM_MAX
cl_t    resd CM_MAX * CM_MAX
CODE

; ---- polinom: jumlah suku, terus pasangan (monomial, angka).
; monomial = sampai empat nomor simbol, satu byte satu, dari yang paling gede. 0 = angka doang

; tambahin r8d * monomial edx ke polinom rcx
cp_term:
    test r8d, r8d
    jz .r
    mov r9d, [rcx]
    lea rax, [rcx + 8]
.l:
    test r9d, r9d
    jz .new
    cmp [rax], edx
    je .add
    add rax, 8
    dec r9d
    jmp .l
.add:
    add [rax + 4], r8d
    ret
.new:
    cmp dword [rcx], CP_MAX
    jae .bad
    inc dword [rcx]
    mov [rax], edx
    mov [rax + 4], r8d
.r:
    ret
.bad:
    mov dword [cl_bad], 1
    ret

; polinom rcx += r8d * polinom rdx
FUNC cp_add
    mov rdi, rcx
    mov rsi, rdx
    mov r12d, r8d
    mov ebx, [rsi]
.l:
    test ebx, ebx
    jz .r
    add rsi, 8
    mov rcx, rdi
    mov edx, [rsi]
    mov r8d, [rsi + 4]
    imul r8d, r12d
    call cp_term
    dec ebx
    jmp .l
.r:
    ENDF

; monomial ecx * edx -> eax
cp_mm:
    push rbx
    push rsi
    mov eax, ecx
    mov ebx, edx
.next:
    mov edx, ebx
    and edx, 255
    jz .r
    shr ebx, 8
    cmp eax, 0xFFFFFF
    ja .bad
    xor ecx, ecx
.pos:
    mov esi, eax
    shr esi, cl
    and esi, 255
    cmp esi, edx
    jbe .ins
    add ecx, 8
    jmp .pos
.ins:
    mov esi, 1
    shl esi, cl
    dec esi
    and esi, eax
    shr eax, cl
    shl eax, 8
    or eax, edx
    shl eax, cl
    or eax, esi
    jmp .next
.bad:
    mov dword [cl_bad], 1
.r:
    pop rsi
    pop rbx
    ret

; polinom rcx += rdx * r8
FUNC cp_mul
    mov rdi, rcx
    mov rsi, rdx
    mov r12, r8
    mov ebx, [rsi]
.a:
    test ebx, ebx
    jz .r
    add rsi, 8
    mov r13, r12
    mov r14d, [r12]
.b:
    test r14d, r14d
    jz .a_n
    add r13, 8
    mov ecx, [rsi]
    mov edx, [r13]
    call cp_mm
    mov edx, eax
    mov r8d, [rsi + 4]
    mov ecx, [r13 + 4]
    imul r8d, ecx
    mov rcx, rdi
    call cp_term
    dec r14d
    jmp .b
.a_n:
    dec ebx
    jmp .a
.r:
    ENDF

; node eax ada di dalam loopnya? nz kalo iya
cl_in:
    ND rcx, eax
    mov edx, [rcx + N_RG]
.up:
    cmp edx, [cl_rg]
    je .yes
    ND rcx, edx
    mov edx, [rcx + RG_PAR]
    test edx, edx
    jnz .up
    ret
.yes:
    mov edx, 1
    test edx, edx
    ret

; node ecx jadi simbol, edx = 1 kalo phi loop ini -> eax = nomornya
cl_symbol:
    mov eax, [cl_ns]
    lea r8, [cl_sym]
.l:
    test eax, eax
    jz .new
    cmp [r8 + rax * 4], ecx
    je .r
    dec eax
    jmp .l
.new:
    mov eax, [cl_ns]
    cmp eax, CS_MAX
    jae .bad
    inc eax
    mov [cl_ns], eax
    mov [r8 + rax * 4], ecx
    lea r8, [cl_init]
    lea r9, [cl_next]
    mov dword [r9 + rax * 4], 0
    mov [r8 + rax * 4], ecx
    test edx, edx
    jz .r
    ND rdx, ecx
    ND rcx, [rdx + N_A]
    mov edx, [rcx + N_A]
    mov [r8 + rax * 4], edx
    ND rdx, [rcx + N_C]
    mov edx, [rdx + N_A]
    mov [r9 + rax * 4], edx
.r:
    ret
.bad:
    mov dword [cl_bad], 1
    mov eax, 1
    ret

; node ecx -> polinom di rdx
FUNC cl_poly, CP_SIZE * 2
    mov rdi, rdx
    mov dword [rdi], 0
    cmp dword [cl_bad], 0
    jne .r
    dec dword [cl_fuel]
    js .bad
    mov eax, ecx
    call strip
    mov esi, eax
    mov rbx, rcx
    cmp byte [rbx + N_OP], O_CONST
    je .const
    call cl_in
    jz .same
    movzx eax, byte [rbx + N_OP]
    mov r12d, 1
    cmp eax, O_ADD
    je .add
    cmp eax, O_PHI
    je .phi
    cmp eax, O_MUL
    je .mul
    neg r12d
    cmp eax, O_SUB
    je .add
    cmp eax, O_NEG
    je .scale
    cmp eax, O_SHL
    jne .bad
    mov ecx, [rbx + N_C]
    mov r12d, 1
    shl r12d, cl
.scale:
    mov ecx, [rbx + N_A]
    jmp .last
.const:
    mov r8d, [rbx + N_LO]
    xor edx, edx
    jmp .one
.phi:
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    jne .bad
    mov edx, 1
    jmp .sym
.same:
    xor edx, edx
.sym:
    mov ecx, esi
    call cl_symbol
    mov edx, eax
    mov r8d, 1
.one:
    mov rcx, rdi
    call cp_term
    jmp .r
.add:
    mov ecx, [rbx + N_A]
    lea rdx, [L(0)]
    call cl_poly
    mov rcx, rdi
    lea rdx, [L(0)]
    mov r8d, 1
    call cp_add
    mov ecx, [rbx + N_B]
.last:
    lea rdx, [L(0)]
    call cl_poly
    mov rcx, rdi
    lea rdx, [L(0)]
    mov r8d, r12d
    call cp_add
    jmp .r
.mul:
    mov ecx, [rbx + N_A]
    lea rdx, [L(0)]
    call cl_poly
    mov ecx, [rbx + N_B]
    lea rdx, [L(CP_SIZE)]
    call cl_poly
    mov rcx, rdi
    lea rdx, [L(0)]
    lea r8, [L(CP_SIZE)]
    call cp_mul
    jmp .r
.bad:
    mov dword [cl_bad], 1
.r:
    ENDF

; monomial ecx -> eax = nomor barisnya
cl_state:
    lea rdx, [cl_mono]
    xor eax, eax
.l:
    cmp eax, [cl_nm]
    jae .new
    cmp [rdx + rax * 4], ecx
    je .r
    inc eax
    jmp .l
.new:
    cmp eax, CM_MAX
    jae .bad
    mov [rdx + rax * 4], ecx
    inc dword [cl_nm]
.r:
    ret
.bad:
    mov dword [cl_bad], 1
    xor eax, eax
    ret

; polinom rsi -> baris matriks di rdi
FUNC cl_fill
    xor eax, eax
.zero:
    mov dword [rdi + rax * 4], 0
    inc eax
    cmp eax, CM_MAX
    jb .zero
    mov ebx, [rsi]
.l:
    test ebx, ebx
    jz .r
    add rsi, 8
    dec ebx
    mov edx, [rsi + 4]
    test edx, edx
    jz .l
    mov ecx, [rsi]
    call cl_state
    mov edx, [rsi + 4]
    mov [rdi + rax * 4], edx
    jmp .l
.r:
    ENDF

; cl_t = matriks rcx * rdx, r8d = banyak baris rcx
FUNC cl_mult
    mov r12, rcx
    mov r13, rdx
    lea rdi, [cl_t]
    mov r14d, r8d
.i:
    xor ebx, ebx
.j:
    xor esi, esi
    xor r8d, r8d
    lea rdx, [r13 + rbx * 4]
.k:
    mov eax, [r12 + rsi * 4]
    mov ecx, [rdx]
    imul eax, ecx
    add r8d, eax
    add rdx, CM_MAX * 4
    inc esi
    cmp esi, [cl_nm]
    jb .k
    mov [rdi + rbx * 4], r8d
    inc ebx
    cmp ebx, [cl_nm]
    jb .j
    add rdi, CM_MAX * 4
    add r12, CM_MAX * 4
    dec r14d
    jnz .i
    ENDF

; cl_t -> matriks rcx
cl_copy:
    lea rdx, [cl_t]
    mov r8d, CM_MAX * CM_MAX * 4
    jmp mem_copy

; slot r12d di frame rbx -> eax = nilai akhirnya yang ada di dalam loop, 0 = ga perlu diurus
cl_value:
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov ecx, [rax + r12 * 4]
    mov [cl_var], ecx
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    jne .none
    mov eax, [vx_edge]
    add rax, [ir]
    mov eax, [rax + r12 * 4 + EG_VALS]
    test eax, eax
    jz .r
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .none
    push rax
    call cl_in
    pop rax
    jnz .r
.none:
    xor eax, eax
.r:
    ret

; loop vx_mark..vx_end (frame rbx, region sekarang) bisa dihitung langsung? eax = 1 kalo iya
FUNC cl_test, CP_SIZE * 3
    mov dword [cl_bad], 0
    mov dword [cl_fuel], 1500
    mov dword [cl_ns], 0
    mov dword [cl_nm], 0
    mov eax, [rg_cur]
    mov [cl_rg], eax
    ND rax, [vx_cmp]
    cmp byte [rax + N_OP], O_CONST
    je .no
    mov eax, [rbx + CF_EDGE]
    test eax, eax
    jz .no
    mov [vx_edge], eax
    add rax, [ir]
    cmp dword [rax + EG_NEXT], 0
    jne .no
    ; ga boleh ada efek apa pun, apalagi lompatan
    mov rdi, rbx
    mov esi, [vx_mark]
.body:
    call vstep
    je .no
    cmp esi, [vx_cmp]
    je .body_ok
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ARG
    jae .no
    cmp eax, O_INPUT
    je .no
    cmp eax, O_STREQ
    jne .body
.no:
    xor eax, eax
    jmp .r
.body_ok:
    mov rbx, rdi
    xor r12d, r12d
.slot:
    cmp r12d, [rbx + CF_N]
    jae .slots_ok
    call cl_value
    inc r12d
    test eax, eax
    jz .slot
    mov ecx, eax
    lea rdx, [L(0)]
    call cl_poly
    cmp dword [cl_bad], 0
    jne .no
    lea rsi, [L(0)]
    lea rdi, [cl_row]
    call cl_fill
    jmp .slot
.slots_ok:
    ; satu baris per monomial, yang muncul di jalan ditambahin
    xor r13d, r13d
    lea r15, [cl_a]
.state:
    cmp dword [cl_bad], 0
    jne .no
    cmp r13d, [cl_nm]
    jae .states_ok
    lea rax, [cl_mono]
    mov r14d, [rax + r13 * 4]
    lea rcx, [L(0)]
    mov dword [rcx], 0
    xor edx, edx
    mov r8d, 1
    call cp_term
.factor:
    mov eax, r14d
    and eax, 255
    jz .factor_ok
    shr r14d, 8
    lea rcx, [cl_next]
    mov ecx, [rcx + rax * 4]
    lea rdx, [L(CP_SIZE)]
    test ecx, ecx
    jz .same
    call cl_poly
    jmp .times
.same:
    mov dword [rdx], 0
    mov rcx, rdx
    mov edx, eax
    mov r8d, 1
    call cp_term
.times:
    lea rcx, [L(CP_SIZE * 2)]
    mov dword [rcx], 0
    lea rdx, [L(0)]
    lea r8, [L(CP_SIZE)]
    call cp_mul
    lea rcx, [L(0)]
    lea rdx, [L(CP_SIZE * 2)]
    mov r8d, CP_SIZE
    call mem_copy
    jmp .factor
.factor_ok:
    lea rsi, [L(0)]
    mov rdi, r15
    call cl_fill
    add r15, CM_MAX * 4
    inc r13d
    jmp .state
.states_ok:
    MK O_SUB, [cl_lim], [cl_beg], 0
    mov esi, eax
    mov ecx, -1
    call mk_const
    MK O_ADD, esi, eax, 0
    mov [cl_trip], eax
    cmp dword [cl_nm], 0
    je .yes
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .binom
    ; T konstan: cl_p = A pangkat T
    mov r14d, [rcx + N_LO]
    mov ecx, 1
    call .diag
.pow:
    test r14d, 1
    jz .pow_sq
    lea rcx, [cl_p]
    lea rdx, [cl_a]
    mov r8d, [cl_nm]
    call cl_mult
    lea rcx, [cl_p]
    call cl_copy
.pow_sq:
    shr r14d, 1
    test r14d, r14d
    jz .yes
    lea rcx, [cl_a]
    lea rdx, [cl_a]
    mov r8d, [cl_nm]
    call cl_mult
    lea rcx, [cl_a]
    call cl_copy
    jmp .pow
.binom:
    ; cl_a -= 1, pangkat empatnya harus nol
    lea rdi, [cl_a]
    mov ecx, [cl_nm]
.minus:
    dec dword [rdi]
    add rdi, CM_MAX * 4 + 4
    dec ecx
    jnz .minus
    lea rcx, [cl_a]
    lea rdx, [cl_a]
    mov r8d, [cl_nm]
    call cl_mult
    lea rcx, [cl_p]
    call cl_copy
    lea rcx, [cl_p]
    lea rdx, [cl_p]
    mov r8d, [cl_nm]
    call cl_mult
    lea rdi, [cl_t]
    mov ecx, [cl_nm]
.z_i:
    xor eax, eax
.z_j:
    cmp dword [rdi + rax * 4], 0
    jne .no
    inc eax
    cmp eax, [cl_nm]
    jb .z_j
    add rdi, CM_MAX * 4
    dec ecx
    jnz .z_i
.yes:
    mov eax, 1
.r:
    ENDF
; cl_p = matriks satuan
.diag:
    lea rdi, [cl_p]
    mov ecx, CM_MAX * CM_MAX
.d_z:
    dec ecx
    mov dword [rdi + rcx * 4], 0
    jnz .d_z
    mov ecx, CM_MAX
.d_1:
    mov dword [rdi], 1
    add rdi, CM_MAX * 4 + 4
    dec ecx
    jnz .d_1
    ret

; sesudah loopnya ditutup (frame rbx): isi variabel diganti rumusnya, terus loopnya dibuang
FUNC cl_exit, CP_SIZE + 8
    ND rax, [cl_trip]
    movzx eax, byte [rax + N_OP]
    mov [L(CP_SIZE)], eax
    cmp eax, O_CONST
    je .slots
    ; T di atas 1, 2, 3. yang dua: salah satu dari T, T - 1 pasti genap. yang tiga: dibagi 3 = dikali kebalikannya
    lea rdi, [cl_bin]
    mov esi, [cl_trip]
    mov [rdi + 4], esi
    MK O_SHR, esi, 0, 1
    mov r12d, eax
    mov ecx, -1
    call .plus_k
    mov r13d, eax
    mov ecx, 1
    call mk_const
    MK O_OR, r13d, eax, 0
    MK O_MUL, r12d, eax, 0
    mov [rdi + 8], eax
    mov r12d, eax
    mov ecx, -2
    call .plus_k
    MK O_MUL, r12d, eax, 0
    mov r12d, eax
    mov ecx, 0xAAAAAAAB
    call mk_const
    MK O_MUL, r12d, eax, 0
    mov [rdi + 12], eax
.slots:
    xor r12d, r12d
.slot:
    cmp r12d, [rbx + CF_N]
    jae .drop
    call cl_value
    inc r12d
    test eax, eax
    jz .slot
    mov ecx, eax
    lea rdx, [L(0)]
    call cl_poly
    lea rsi, [L(0)]
    lea rdi, [cl_row]
    call cl_fill
    cmp dword [L(CP_SIZE)], O_CONST
    jne .binom
    lea rdx, [cl_p]
    call .step
    call .sum
    jmp .put
.binom:
    call .sum
    mov r14d, eax
    mov r13d, 1
.k:
    lea rdx, [cl_a]
    call .step
    call .sum
    lea rcx, [cl_bin]
    mov ecx, [rcx + r13 * 4]
    MK O_MUL, ecx, eax, 0
    MK O_ADD, r14d, eax, 0
    mov r14d, eax
    inc r13d
    cmp r13d, 4
    jb .k
.put:
    ; jangkauannya tetep yang udah ketauan dari loopnya
    mov ecx, eax
    mov r14d, [cl_var]
    mov rax, [cur]
    mov eax, [rax + r14 * 4]
    ND rdx, eax
    mov r8d, [rdx + N_HI]
    mov edx, [rdx + N_LO]
    call mk_pi_range
    mov rcx, [cur]
    mov [rcx + r14 * 4], eax
    jmp .slot
.drop:
    ; dari salinan awal phi-nya sampe phi di pintu keluar
    mov ecx, [vx_mark]
    call before_loop
    ND rcx, eax
    mov esi, [rcx + N_PREV]
    ND rcx, [vx_mark]
    ND rcx, [rcx + N_B]
.phis:
    mov edi, [rcx + N_NEXT]
    ND rcx, edi
    cmp byte [rcx + N_OP], O_PHI
    je .phis
    mov [rcx + N_PREV], esi
    ND rcx, esi
    mov [rcx + N_NEXT], edi
    ENDF
; node esi + ecx -> eax
.plus_k:
    call mk_const
    MK O_ADD, esi, eax, 0
    ret
; cl_row = cl_row * matriks rdx
.step:
    lea rcx, [cl_row]
    mov r8d, 1
    call cl_mult
    lea rcx, [cl_row]
    lea rdx, [cl_t]
    mov r8d, CM_MAX * 4
    jmp mem_copy
; cl_row dikali nilai awal tiap monomial -> eax
.sum:
    push r13
    push r14
    xor ecx, ecx
    call mk_const
    mov r14d, eax
    xor r13d, r13d
.s_l:
    cmp r13d, [cl_nm]
    jae .s_r
    lea rax, [cl_row]
    mov ecx, [rax + r13 * 4]
    test ecx, ecx
    jz .s_n
    call mk_const
    mov edi, eax
    lea rax, [cl_mono]
    mov esi, [rax + r13 * 4]
.s_f:
    mov eax, esi
    and eax, 255
    jz .s_add
    shr esi, 8
    lea rcx, [cl_init]
    mov ecx, [rcx + rax * 4]
    MK O_MUL, ecx, edi, 0
    mov edi, eax
    jmp .s_f
.s_add:
    MK O_ADD, r14d, edi, 0
    mov r14d, eax
.s_n:
    inc r13d
    jmp .s_l
.s_r:
    mov eax, r14d
    pop r14
    pop r13
    ret
