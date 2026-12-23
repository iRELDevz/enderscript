; loop yang isinya cuma tambah, kurang, sama kali: hasil akhirnya dihitung langsung, loopnya dibuang.
; tiap nilai di putaran berikutnya = campuran linear nilai putaran sekarang (perkalian antar nilai dianggap
; nilai baru), jadi satu putaran = satu matriks A dan T putaran = A pangkat T. semuanya modulo 2^32.
; T konstan: dipangkatin sekarang. T baru ketauan pas jalan: bisa kalo (A - 1)^4 = 0, pakai rumus binomial.
;
; kondisi x is k, x is 3 * k, atau x is k * k cuma bisa benar di satu putaran. putaran itu dicari langsung
; (bagi, atau akar), jadi yang nambahin sesuatu pas ketemu tinggal ditambah sekali di luar.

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
cl_hot  resd CS_MAX + 1                 ; 2 = kondisi yang ketemunya cuma sekali, 1 = yang nambah pas ketemu
cl_node resd CS_MAX + 1                 ; kondisi itu dihitung di luar loop (0 = belum)
cl_any  resd 1                          ; ada yang begitu?
cl_pass resd 1
cl_k    resd 1                          ; bedanya kiri sama kanan: counter dikali berapa, kuadratnya berapa
cl_kk   resd 1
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
    lea r9, [cl_hot]
    mov dword [r9 + rax * 4], 0
    lea r9, [cl_node]
    mov dword [r9 + rax * 4], 0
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

; monomial edx ada kondisi yang ketemu sekalinya? eax = simbolnya (0 = ga ada)
cl_found:
    lea rcx, [cl_hot]
.l:
    mov eax, edx
    and eax, 255
    jz .r
    shr edx, 8
    cmp dword [rcx + rax * 4], 2
    jne .l
.r:
    ret

; simbol yang isinya di putaran berikutnya node ecx -> eax (0 = ga ada)
cl_owner:
    push rbx
    push rsi
    mov ebx, ecx
    mov esi, [cl_ns]
.l:
    test esi, esi
    jz .r
    lea rcx, [cl_next]
    mov eax, [rcx + rsi * 4]
    test eax, eax
    jz .n
    call strip
    cmp eax, ebx
    je .r
.n:
    dec esi
    jmp .l
.r:
    mov eax, esi
    pop rsi
    pop rbx
    ret

; polinom rcx = nilai simbol edx di putaran berikutnya (0 = bukan punya siapa-siapa).
; yang nambah pas ketemu harus x + sesuatu yang tetap, dan x-nya ga boleh dipake yang lain
FUNC cl_hits
    mov rsi, rcx
    mov r12d, edx
    mov edi, [rsi]
.l:
    test edi, edi
    jz .r
    dec edi
    add rsi, 8
    cmp dword [rsi + 4], 0
    je .l
    xor r13d, r13d                  ; berapa kondisi
    xor r14d, r14d                  ; ada yang berubah
    mov ebx, [rsi]
.f:
    mov eax, ebx
    and eax, 255
    jz .f_r
    shr ebx, 8
    lea rcx, [cl_hot]
    mov edx, [rcx + rax * 4]
    cmp edx, 2
    je .f_hit
    lea rcx, [cl_next]
    or r14d, [rcx + rax * 4]
    cmp edx, 1
    jne .f
    ; cuma boleh kepake sama dirinya sendiri
    cmp [rsi], r12d
    jne .bad
    cmp dword [rsi + 4], 1
    jne .bad
    jmp .f
.f_hit:
    inc r13d
    jmp .f
.f_r:
    test r13d, r13d
    jz .l
    cmp r13d, 1
    jne .bad
    test r14d, r14d
    jnz .bad
    test r12d, r12d
    jz .bad
    lea rcx, [cl_hot]
    mov dword [rcx + r12 * 4], 1
    mov dword [cl_any], 1
    jmp .l
.bad:
    mov dword [cl_bad], 1
.r:
    ENDF

; kiri - kanan dari perbandingan rcx -> polinom rdx, tanpa counternya (cl_k, cl_kk).
; eax = 1 kalo samanya cuma bisa di satu putaran dan bisa dicari
FUNC cl_diff, CP_SIZE
    mov rbx, rcx
    mov rdi, rdx
    mov ecx, [rbx + N_A]
    call cl_poly
    mov ecx, [rbx + N_B]
    lea rdx, [L(0)]
    call cl_poly
    mov rcx, rdi
    lea rdx, [L(0)]
    mov r8d, -1
    call cp_add
    ND rcx, [vx_mark]
    mov ecx, [rcx + N_C]
    mov edx, 1
    call cl_symbol
    mov r12d, eax
    cmp dword [cl_bad], 0
    jne .no
    xor eax, eax
    mov [cl_k], eax
    mov [cl_kk], eax
    mov r13d, [rdi]
    mov rsi, rdi
.t:
    test r13d, r13d
    jz .t_r
    dec r13d
    add rsi, 8
    mov ecx, [rsi + 4]
    test ecx, ecx
    jz .t
    mov eax, [rsi]
    cmp eax, r12d
    je .k
    mov edx, r12d
    shl edx, 8
    or edx, r12d
    cmp eax, edx
    je .kk
.f:
    ; sisanya harus tetap
    mov edx, eax
    and edx, 255
    jz .t
    shr eax, 8
    lea rcx, [cl_next]
    cmp dword [rcx + rdx * 4], 0
    jne .no
    lea rcx, [cl_hot]
    cmp dword [rcx + rdx * 4], 2
    jne .f
    jmp .no
.k:
    mov [cl_k], ecx
    jmp .drop
.kk:
    mov [cl_kk], ecx
.drop:
    mov dword [rsi + 4], 0
    jmp .t
.t_r:
    ND rax, [cl_beg]
    mov r8d, [rax + N_LO]
    ND rax, [cl_lim]
    mov r9d, [rax + N_HI]
    mov eax, [cl_k]
    mov edx, [cl_kk]
    test edx, edx
    jz .line
    ; kuadrat: ga boleh kelewat 32 bit, dan loop pendek mending dijembrengin
    test eax, eax
    jnz .no
    cmp edx, 1
    je .square
    cmp edx, -1
    jne .no
.square:
    cmp r8d, 0
    jl .no
    cmp r9d, 46341
    jg .no
    sub r9d, r8d
    cmp r9d, 8
    jle .no
    jmp .yes
.line:
    test eax, eax
    jz .no
    jns .plus
    neg eax
.plus:
    cmp eax, 1
    je .yes
    cmp eax, 0
    jl .no
    cmp r8d, 0
    jl .no
    mov ecx, eax
    mov eax, INT_MAX
    xor edx, edx
    div ecx
    cmp r9d, eax
    jg .no
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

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
    cmp eax, O_CMP
    je .cmp
    cmp eax, O_SEL
    je .sel
    cmp eax, O_AND
    je .and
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
.cmp:
    movzx r12d, word [rbx + N_AUX]
    cmp r12d, C_NE
    ja .bad
    mov rcx, rbx
    lea rdx, [L(0)]
    call cl_diff
    test eax, eax
    jz .bad
    mov ecx, esi
    xor edx, edx
    call cl_symbol
    lea rcx, [cl_hot]
    mov dword [rcx + rax * 4], 2
    mov edx, eax
    mov r8d, 1
    test r12d, r12d
    jz .one
    ; ga sama = 1 - sama
    mov esi, eax
    mov rcx, rdi
    xor edx, edx
    call cp_term
    mov edx, esi
    mov r8d, -1
    jmp .one
.sel:
    ; a ? b : c = c + a * (b - c)
    mov eax, [rbx + N_A]
    call strip
    cmp byte [rcx + N_OP], O_CMP
    jne .bad
    mov ecx, [rbx + N_C]
    lea rdx, [L(0)]
    call cl_poly
    mov rcx, rdi
    lea rdx, [L(0)]
    mov r8d, 1
    call cp_add
    mov ecx, [rbx + N_B]
    lea rdx, [L(CP_SIZE)]
    call cl_poly
    lea rcx, [L(CP_SIZE)]
    lea rdx, [L(0)]
    mov r8d, -1
    call cp_add
    mov ecx, [rbx + N_A]
    lea rdx, [L(0)]
    call cl_poly
    jmp .times
.and:
    ; dua kondisi
    mov eax, [rbx + N_A]
    call strip
    cmp byte [rcx + N_OP], O_CMP
    jne .bad
    mov eax, [rbx + N_B]
    call strip
    cmp byte [rcx + N_OP], O_CMP
    jne .bad
.mul:
    mov ecx, [rbx + N_A]
    lea rdx, [L(0)]
    call cl_poly
    mov ecx, [rbx + N_B]
    lea rdx, [L(CP_SIZE)]
    call cl_poly
.times:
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

; polinom rsi -> baris matriks di rdi. yang ketemunya sekali diurus belakangan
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
    mov edx, [rsi]
    call cl_found
    test eax, eax
    jnz .l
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
    mov dword [cl_any], 0
    mov dword [cl_pass], 0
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
.slots:
    xor r12d, r12d
.slot:
    cmp r12d, [rbx + CF_N]
    jae .slots_ok
    call cl_value
    inc r12d
    test eax, eax
    jz .slot
    mov r13d, eax
    mov ecx, eax
    lea rdx, [L(0)]
    call cl_poly
    mov ecx, r13d
    call cl_owner
    mov edx, eax
    lea rcx, [L(0)]
    call cl_hits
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
    lea rax, [cl_mono]
    mov edx, [rax + r13 * 4]
    cmp edx, 255
    jbe .single
    xor edx, edx
.single:
    lea rcx, [L(0)]
    call cl_hits
    lea rsi, [L(0)]
    mov rdi, r15
    call cl_fill
    add r15, CM_MAX * 4
    inc r13d
    jmp .state
.states_ok:
    ; yang nambah pas ketemu baru ketauan semua sekarang: dicek ulang dari awal
    cmp dword [cl_any], 0
    je .checked
    cmp dword [cl_pass], 0
    jne .checked
    inc dword [cl_pass]
    mov dword [cl_nm], 0
    mov dword [cl_fuel], 1500
    jmp .slots
.checked:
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

; angka ecx * nilai awal semua simbol di monomial edx, kecuali simbol r8d -> eax
FUNC cl_prod
    mov esi, edx
    mov r12d, r8d
    call mk_const
    mov edi, eax
.f:
    mov eax, esi
    and eax, 255
    jz .r
    shr esi, 8
    cmp eax, r12d
    je .f
    lea rcx, [cl_init]
    mov ecx, [rcx + rax * 4]
    MK O_MUL, ecx, edi, 0
    mov edi, eax
    jmp .f
.r:
    mov eax, edi
    ENDF

; simbol ecx: kondisinya benar di salah satu putaran? -> eax = node 0/1, dihitung tanpa loop
FUNC cl_solve, CP_SIZE
    mov r15d, ecx
    lea rax, [cl_node]
    mov eax, [rax + r15 * 4]
    test eax, eax
    jnz .r
    lea rcx, [cl_sym]
    mov ecx, [rcx + r15 * 4]
    ND rcx, ecx
    lea rdx, [L(0)]
    call cl_diff
    mov r13d, [cl_kk]
    mov r12d, [cl_k]
    add r12d, r13d
    ; counter (atau kuadratnya) * r12d = ebx
    xor ecx, ecx
    call mk_const
    mov ebx, eax
    lea rsi, [L(0)]
    mov edi, [rsi]
.t:
    test edi, edi
    jz .t_r
    dec edi
    add rsi, 8
    mov ecx, [rsi + 4]
    test ecx, ecx
    jz .t
    test r12d, r12d
    js .t_go
    neg ecx
.t_go:
    mov edx, [rsi]
    xor r8d, r8d
    call cl_prod
    MK O_ADD, ebx, eax, 0
    mov ebx, eax
    jmp .t
.t_r:
    test r12d, r12d
    jns .t_abs
    neg r12d
.t_abs:
    mov edi, ebx
    mov r14d, -1
    test r13d, r13d
    jz .line
    ND rax, ebx
    cmp dword [rax + N_LO], 0
    jge .root
    mov ecx, INT_MAX
    call mk_const
    MK O_AND, ebx, eax, 0
    mov edi, eax
.root:
    MK O_SQRT, edi, 0, 0
    mov edi, eax
    MK O_MUL, edi, eax, 0
    jmp .exact
.line:
    cmp r12d, 1
    je .in
    mov ecx, r12d
    call mk_const
    mov r13d, eax
    MK O_DIV, ebx, eax, 0
    mov edi, eax
    MK O_MUL, edi, r13d, 0
.exact:
    MK O_CMP, eax, ebx, 0, C_EQ
    mov r14d, eax
.in:
    ; ketemunya harus di antara putaran pertama sama terakhir
    MK O_CMP, edi, [cl_beg], 0, C_GE
    mov esi, eax
    MK O_CMP, edi, [cl_lim], 0, C_LT
    MK O_AND, esi, eax, 0
    cmp r14d, -1
    je .put
    MK O_AND, r14d, eax, 0
.put:
    lea rcx, [cl_node]
    mov [rcx + r15 * 4], eax
.r:
    ENDF

; variabel cl_var keluar dari loop isinya node ecx. jangkauannya tetep yang udah ketauan dari loopnya
cl_put:
    mov eax, [cl_var]
    mov rdx, [cur]
    mov eax, [rdx + rax * 4]
    ND rdx, eax
    mov r8d, [rdx + N_HI]
    mov edx, [rdx + N_LO]
    call mk_pi_range
    mov ecx, [cl_var]
    mov rdx, [cur]
    mov [rdx + rcx * 4], eax
    ret

; loop vx_mark dibuang: dari salinan awal phi-nya sampe phi di pintu keluar
cl_drop:
    mov ecx, [vx_mark]
    call before_loop
    ND rcx, eax
    mov edx, [rcx + N_PREV]
    ND rcx, [vx_mark]
    ND rcx, [rcx + N_B]
.phis:
    mov eax, [rcx + N_NEXT]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_PHI
    je .phis
    mov [rcx + N_PREV], edx
    ND rcx, edx
    mov [rcx + N_NEXT], eax
    ret

; sesudah loopnya ditutup (frame rbx): isi variabel diganti rumusnya, terus loopnya dibuang
FUNC cl_exit, CP_SIZE + 8
    mov dword [cl_fuel], 100000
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
    cmp dword [cl_any], 0
    je .ranged
    ; yang ketemunya cuma sekali ditambahin sekali
    mov r13d, eax
    lea rsi, [L(0)]
    mov edi, [rsi]
.h:
    test edi, edi
    jz .h_r
    dec edi
    add rsi, 8
    cmp dword [rsi + 4], 0
    je .h
    mov edx, [rsi]
    call cl_found
    test eax, eax
    jz .h
    mov r14d, eax
    mov r8d, eax
    mov ecx, [rsi + 4]
    mov edx, [rsi]
    call cl_prod
    mov r15d, eax
    xor ecx, ecx
    call mk_const
    mov [L(CP_SIZE + 4)], eax
    mov ecx, r14d
    call cl_solve
    MK O_SEL, eax, r15d, [L(CP_SIZE + 4)]
    MK O_ADD, r13d, eax, 0
    mov r13d, eax
    jmp .h
.h_r:
    mov eax, r13d
.ranged:
    mov ecx, eax
    call cl_put
    jmp .slot
.drop:
    call cl_drop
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
    lea rax, [cl_mono]
    mov edx, [rax + r13 * 4]
    xor r8d, r8d
    call cl_prod
    MK O_ADD, r14d, eax, 0
    mov r14d, eax
.s_n:
    inc r13d
    jmp .s_l
.s_r:
    mov eax, r14d
    pop r14
    pop r13
    ret
