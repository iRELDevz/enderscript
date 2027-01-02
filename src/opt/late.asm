; perapian hitungan biasa (bukan simd) yang terakhir, sesudah semua loop selesai dibentuk:
;   (x >> 7) | (x << 25)     -> diputer sekali
;   x >= 48 and x <= 57      -> x - 48 < 10 tanpa tanda, cukup satu perbandingan
;   x = (x + a) & 0xFFFF     -> rantainya ga usah nunggu topengnya, kalo yang kepake emang cuma bit bawahnya
;   n * 10 + c - 48          -> n * 10 + (c - 48): n-nya dibawa antar putaran, jadi yang nempel ke dia harus sesedikit mungkin
;   d + f(a) + g(a) + w      -> (d + w) + f(a) + g(a): yang udah siap dijumlahin duluan, yang nunggu putaran sebelumnya belakangan
;   j + (a[j + 1] > a[j])    -> a[j + 1] > a[j] ? j + 1 : j. j + 1-nya dihitung duluan, jadi yang nunggu tinggal milihnya (x86)
;   a[i * 2]                 -> i-nya langsung jadi alamat, skalanya yang dobel (x86)
;   x * 10                   -> x * 5, terus dobel. dua instruksi enteng, lebih cepet dari satu perkalian (x86)

%define LT_ROUNDS 12

BSS
lt_dem   resq 1                 ; per node: bit mana aja dari hasilnya yang kepake
lt_more  resd 1                 ; 1 = masih ada yang berubah
lt_wired resd 1                 ; 1 = ada topeng yang dilewatin
lt_dep   resq 1                 ; per node: 1 = nunggu putaran sebelumnya
lt_dep_n resd 1
CODE

FUNC late_run
    call mark_live
    call lt_bits
    call lt_chains
    call lt_shapes
    call lt_sums
    ; yang kepake dihitung lagi sama ra_run
    mov esi, H_FIRST
.l:
    ND rax, esi
    mov esi, [rax + N_NEXT]
    cmp esi, H_LAST
    je .r
    ND rax, esi
    and byte [rax + N_FL], ~FL_LIVE & 0xFF
    mov dword [rax + N_USE], 0
    jmp .l
.r:
    ENDF

; bit yang kepake dari tiap nilai, dihitung mundur dari pemakainya sampai ga ada yang berubah
FUNC lt_bits, 8
    mov dword [lt_wired], 0
    mov ecx, [ir_top]
    shr ecx, 4
    add ecx, 16
    call ir_bytes
    mov [lt_dem], rax
    mov r14d, LT_ROUNDS
.round:
    mov dword [lt_more], 0
    xor edi, edi
    call .pass
    cmp dword [lt_more], 0
    je .stable
    dec r14d
    jnz .round
    jmp .r
.stable:
    mov edi, 1
    call .pass
    cmp dword [lt_wired], 0
    je .r
    ; jangkauan yang ngandelin topeng tadi udah ga berlaku
    mov esi, H_FIRST
.range:
    ND rax, esi
    mov esi, [rax + N_NEXT]
    cmp esi, H_LAST
    je .r
    ND rbx, esi
    test byte [rbx + N_FL], FL_LIVE
    jz .range
    test byte [rbx + N_FL], FL_VEC
    jnz .range
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_CONST
    je .range
    cmp eax, O_PHI
    ja .range
    mov eax, esi
    call lt_need
    cmp eax, -1
    je .range
    mov dword [rbx + N_LO], INT_MIN
    mov dword [rbx + N_HI], INT_MAX
    jmp .range
.r:
    ENDF
; semua node dari belakang. edi = 0: dicatet, 1: topengnya dilewatin
.pass:
    mov esi, H_LAST
.p_l:
    ND rax, esi
    mov esi, [rax + N_PREV]
    cmp esi, H_FIRST
    je .p_r
    ND rbx, esi
    test byte [rbx + N_FL], FL_LIVE
    jz .p_l
    call lt_node
    jmp .p_l
.p_r:
    ret

; node eax: bit yang kepake -> eax
lt_need:
    shr eax, 6
    mov rcx, [lt_dem]
    mov eax, [rcx + rax * 4]
    ret

; node rbx (nomor esi): tiap operandnya kepake sebanyak apa
FUNC lt_node
    movzx r12d, byte [rbx + N_OP]
    mov eax, esi
    call lt_need
    mov r13d, eax
    test byte [rbx + N_FL], FL_VEC
    jnz .full
    cmp r12d, O_ARG
    je .arg
    cmp r12d, O_STORE
    je .store
    cmp r12d, O_ADD
    jb .full
    cmp r12d, O_MUL
    jbe .low
    cmp r12d, O_AND
    je .and
    cmp r12d, O_XOR
    jbe .both
    cmp r12d, O_NEG
    je .low
    cmp r12d, O_SHL
    je .shl
    cmp r12d, O_SHR
    je .shr
    cmp r12d, O_SEL
    je .sel
    cmp r12d, O_PHI
    je .r                           ; lewat O_ARG-nya
.full:
    mov eax, r12d
    call op_uses
    mov r14d, eax
    mov r15d, -1
    test r14d, 1
    jz .f_b
    lea rdx, [rbx + N_A]
    mov ecx, r15d
    call .one
.f_b:
    test r14d, 2
    jz .f_c
    lea rdx, [rbx + N_B]
    mov ecx, r15d
    call .one
.f_c:
    test r14d, 4
    jz .r
    lea rdx, [rbx + N_C]
    mov ecx, r15d
    call .one
    jmp .r
.arg:
    ND rcx, [rbx + N_B]
    test byte [rcx + N_FL], FL_VEC
    jnz .full
    mov eax, [rbx + N_B]
    call lt_need
    lea rdx, [rbx + N_A]
    mov ecx, eax
    call .one
    jmp .r
.store:
    cmp word [rbx + N_AUX], 0
    jne .full
    mov ecx, [rbx + N_C]
    call el_size
    mov r13d, 0xFF
    cmp eax, 1
    je .st_go
    mov r13d, 0xFFFF
    cmp eax, 2
    jne .full
.st_go:
    lea rdx, [rbx + N_A]
    mov ecx, -1
    call .one
    lea rdx, [rbx + N_B]
    mov ecx, r13d
    call .one
    jmp .r
    ; tambah kurang kali: bit ke-n cuma dipengaruhin bit 0 sampai n
.low:
    mov eax, r13d
    shr eax, 1
    or r13d, eax
    mov eax, r13d
    shr eax, 2
    or r13d, eax
    mov eax, r13d
    shr eax, 4
    or r13d, eax
    mov eax, r13d
    shr eax, 8
    or r13d, eax
    mov eax, r13d
    shr eax, 16
    or r13d, eax
.both:
    lea rdx, [rbx + N_A]
    mov ecx, r13d
    call .one
    cmp r12d, O_NEG
    je .r
    lea rdx, [rbx + N_B]
    mov ecx, r13d
    call .one
    jmp .r
.and:
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .both
    and r13d, [rcx + N_LO]
    jmp .a_only
.shl:
    mov ecx, [rbx + N_C]
    shr r13d, cl
    jmp .a_only
.shr:
    mov ecx, [rbx + N_C]
    shl r13d, cl
.a_only:
    lea rdx, [rbx + N_A]
    mov ecx, r13d
    call .one
    jmp .r
.sel:
    lea rdx, [rbx + N_A]
    mov ecx, -1
    call .one
    lea rdx, [rbx + N_B]
    mov ecx, r13d
    call .one
    lea rdx, [rbx + N_C]
    mov ecx, r13d
    call .one
.r:
    ENDF
; operand di alamat rdx kepake bit ecx
.one:
    mov eax, [rdx]
    test eax, eax
    jz .o_r
    ND r8, eax
    cmp byte [r8 + N_OP], O_CONST
    je .o_r
    test edi, edi
    jnz .wire
    shr eax, 6
    mov r9, [lt_dem]
    mov r10d, [r9 + rax * 4]
    mov r11d, r10d
    or r11d, ecx
    cmp r11d, r10d
    je .o_r
    mov [r9 + rax * 4], r11d
    mov dword [lt_more], 1
.o_r:
    ret
.wire:
    cmp byte [r8 + N_OP], O_AND
    jne .o_r
    test byte [r8 + N_FL], FL_VEC
    jnz .o_r
    ND r9, [r8 + N_B]
    cmp byte [r9 + N_OP], O_CONST
    jne .o_r
    mov r10d, [r9 + N_LO]
    xor r10d, -1
    test ecx, r10d
    jnz .o_r
    dec dword [r8 + N_USE]
    mov eax, [r8 + N_A]
    mov [rdx], eax
    ND r8, eax
    inc dword [r8 + N_USE]
    mov dword [lt_wired], 1
    jmp .wire

; nilai mana aja yang nunggu hasil putaran sebelumnya: phi yang isi berikutnya dihitung dari dia sendiri, sama
; semua yang dihitung dari situ. awalnya semua phi loop dikira gitu, terus dicoret sampai ga ada yang berubah
FUNC lt_chains
    mov ecx, [ir_top]
    shr ecx, 6
    add ecx, 16
    mov [lt_dep_n], ecx
    call ir_bytes
    mov [lt_dep], rax
    mov r13d, LT_ROUNDS
.round:
    xor r14d, r14d                  ; ada yang berubah?
    mov esi, H_FIRST
.l:
    ND rax, esi
    mov esi, [rax + N_NEXT]
    cmp esi, H_LAST
    je .round_end
    ND rbx, esi
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_PHI
    je .phi
    cmp eax, O_ADD
    jb .l
    cmp eax, O_SEL
    ja .l
    call op_uses
    mov edi, eax
    mov ecx, [rbx + N_A]
    call lt_chain
    jnz .set
    test edi, 2
    jz .set_no
    mov ecx, [rbx + N_B]
    call lt_chain
    jnz .set
    test edi, 4
    jz .set_no
    mov ecx, [rbx + N_C]
    call lt_chain
    jmp .set
.phi:
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_LOOP
    jne .l
    cmp [rcx + N_C], esi
    je .l
    mov eax, 1
    cmp r13d, LT_ROUNDS
    je .set
    ; isi awalnya ga ikut
    ND rdi, [rbx + N_A]
.arg:
    mov eax, [rdi + N_C]
    test eax, eax
    jz .set_no
    ND rdi, eax
    mov ecx, [rdi + N_A]
    call lt_chain
    jz .arg
    jmp .set
.set_no:
    xor eax, eax
.set:
    mov ecx, esi
    shr ecx, 6
    mov rdx, [lt_dep]
    cmp [rdx + rcx], al
    je .l
    mov [rdx + rcx], al
    inc r14d
    jmp .l
.round_end:
    test r14d, r14d
    jz .r
    dec r13d
    jnz .round
.r:
    ENDF
; node ecx salah satunya? nz kalo iya, eax = 1
lt_chain:
    mov eax, ecx
    call strip
    shr eax, 6
    cmp eax, [lt_dep_n]
    jae .no
    mov rcx, [lt_dep]
    movzx eax, byte [rcx + rax]
    test eax, eax
    ret
.no:
    xor eax, eax
    test eax, eax
    ret

; x (node ecx) + angka edx, sebelum ins_at di region r8d. yang udah pernah dihitung di depannya dipake lagi -> eax
FUNC lt_plus
    mov esi, ecx
    mov edi, r8d
    mov ecx, edx
    call mk_const
    mov r12d, eax
    mov r13d, 64
    mov ebx, [ins_at]
.back:
    dec r13d
    jz .new
    ND rax, ebx
    mov ebx, [rax + N_PREV]
    cmp ebx, H_FIRST
    je .new
    ND rcx, ebx
    cmp byte [rcx + N_OP], O_ADD
    jne .back
    cmp [rcx + N_A], esi
    jne .back
    cmp [rcx + N_B], r12d
    jne .back
    test byte [rcx + N_FL], FL_VEC
    jnz .back
    ; harus pasti udah kehitung di sini
    mov edx, [rcx + N_RG]
    mov eax, edi
.up:
    cmp eax, edx
    je .hit
    ND rax, eax
    mov eax, [rax + RG_PAR]
    test eax, eax
    jnz .up
    jmp .back
.hit:
    inc dword [rcx + N_USE]
    or byte [rcx + N_FL], FL_LIVE
    mov eax, ebx
    jmp .r
.new:
    mov ecx, O_ADD
    call nd_raw
    mov [rax + N_A], esi
    mov [rax + N_B], r12d
    mov [rax + N_RG], edi
    mov byte [rax + N_FL], FL_LIVE
    mov dword [rax + N_USE], 1
    mov ebx, edx
    call nd_link
    mov eax, ebx
.r:
    ENDF

; bentuk yang ada instruksi lebih singkatnya
FUNC lt_shapes, 16
    mov esi, H_FIRST
.l:
    ND rax, esi
    mov esi, [rax + N_NEXT]
    cmp esi, H_LAST
    je .r
    ND rbx, esi
    test byte [rbx + N_FL], FL_LIVE
    jz .l
    test byte [rbx + N_FL], FL_VEC
    jnz .l
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_ADD
    je .add
    cmp r12d, O_XOR
    je .turn
    cmp r12d, O_OR
    je .turn
    cmp r12d, O_AND
    je .span
    cmp r12d, O_SEL
    je .pick
    cmp r12d, O_CMP
    je .order
%ifndef CPU_ARM64
    cmp r12d, O_MUL
    je .mul
    cmp r12d, O_LOAD
    je .twice
%endif
    jmp .l

    ; angka lawan nilai: angkanya harus di kanan. yang di kiri dimuat dulu ke register bantu, padahal register itu bisa
    ; lagi dipake nilai lain
.order:
    ND rcx, [rbx + N_A]
    cmp byte [rcx + N_OP], O_CONST
    jne .l
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    je .l
    mov eax, [rbx + N_A]
    mov ecx, [rbx + N_B]
    mov [rbx + N_A], ecx
    mov [rbx + N_B], eax
    movzx ecx, word [rbx + N_AUX]
    call cond_swap
    mov [rbx + N_AUX], ax
    jmp .l

    ; (a + b) + angka: angkanya digabung ke yang ga dibawa antar putaran
.add:
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
%ifdef CPU_ARM64
    jne .turn
%else
    jne .step
%endif
    mov r13d, [rcx + N_LO]
    mov eax, [rbx + N_A]
    mov [L(0)], eax
    ND rdi, eax
    cmp byte [rdi + N_OP], O_ADD
    jne .l
    cmp dword [rdi + N_USE], 1
    jne .l
    test byte [rdi + N_FL], FL_VEC
    jnz .l
    ND rcx, [rdi + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .a_vars
    ; (x + angka) + angka: topeng di tengahnya baru aja dilewatin
    mov eax, [rdi + N_A]
    mov [rbx + N_A], eax
    ND rax, eax
    inc dword [rax + N_USE]
    dec dword [rdi + N_USE]
    mov ecx, [rcx + N_LO]
    add ecx, r13d
    call mk_const
    mov [rbx + N_B], eax
    jmp .add
.a_vars:
    mov ecx, [rdi + N_A]
    call lt_chain
    mov r14d, eax
    mov ecx, [rdi + N_B]
    call lt_chain
    cmp eax, r14d
    je .l
    test r14d, r14d
    jnz .a_go
    mov eax, [rdi + N_A]
    mov ecx, [rdi + N_B]
    mov [rdi + N_A], ecx
    mov [rdi + N_B], eax
.a_go:
    mov eax, [L(0)]
    mov [ins_at], eax
    mov ecx, [rdi + N_B]
    mov edx, r13d
    mov r8d, [rdi + N_RG]
    call lt_plus
    mov [rdi + N_B], eax
    mov dword [rdi + N_LO], INT_MIN
    mov dword [rdi + N_HI], INT_MAX
    mov byte [rbx + N_OP], O_PI
    mov dword [rbx + N_B], 0
    ; pemakainya langsung ke jumlahan yang baru
    mov eax, [rbx + N_USE]
    mov [rdi + N_USE], eax
    jmp .l

%ifndef CPU_ARM64
    ; x + perbandingan yang nunggu x
.step:
    mov r13d, [rbx + N_A]
    mov edi, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CMP
    je .st_go
    xchg r13d, edi
    ND rcx, edi
    cmp byte [rcx + N_OP], O_CMP
    jne .turn
.st_go:
    test byte [rcx + N_FL], FL_VEC
    jnz .turn
    mov r14, rcx
    mov eax, [r14 + N_A]
    call .leans
    je .st_yes
    mov eax, [r14 + N_B]
    call .leans
    jne .turn
.st_yes:
    mov ecx, 1
    call mk_const
    mov ecx, O_ADD
    mov edx, r13d
    mov r8d, eax
    call .new
    mov byte [rbx + N_OP], O_SEL
    mov word [rbx + N_AUX], 0
    mov [rbx + N_A], edi
    mov [rbx + N_B], eax
    mov [rbx + N_C], r13d
    ND rcx, r13d
    inc dword [rcx + N_USE]
    jmp .l

    ; i * 2 yang dipake buat index, i-nya sendiri masih dipake juga
.twice:
    cmp word [rbx + N_AUX], 0
    jne .l
    mov eax, [rbx + N_A]
    test eax, eax
    jz .l
    ND rdi, eax
    cmp byte [rdi + N_OP], O_SHL
    jne .l
    cmp dword [rdi + N_C], 1
    jne .l
    test byte [rdi + N_FL], FL_VEC
    jnz .l
    ND r13, [rdi + N_A]
    cmp byte [r13 + N_OP], O_CONST
    je .l
    cmp dword [r13 + N_USE], 2
    jl .l
    cmp dword [r13 + N_LO], 0
    jl .l
    cmp dword [r13 + N_HI], INT_MAX >> 1
    jg .l
    mov ecx, [rbx + N_C]
    call is_win
    jnz .l
    mov ecx, [rbx + N_C]
    call el_size
    cmp eax, 4
    ja .l
    mov eax, [rdi + N_A]
    mov [rbx + N_A], eax
    mov word [rbx + N_AUX], LD_TWICE
    inc dword [r13 + N_USE]
    dec dword [rdi + N_USE]
    jmp .l
%endif

    ; dua geseran berlawanan yang jumlahnya 32
.turn:
    ND rdi, [rbx + N_A]
    ND r13, [rbx + N_B]
    cmp byte [rdi + N_OP], O_SHL
    je .t_right
    xchg rdi, r13
    cmp byte [rdi + N_OP], O_SHL
    jne .t_no
.t_right:
    cmp byte [r13 + N_OP], O_SHR
    jne .t_no
    mov al, [rdi + N_FL]
    or al, [r13 + N_FL]
    test al, FL_VEC
    jnz .t_no
    cmp word [rdi + N_AUX], 0
    jne .t_no
    mov ecx, [rdi + N_C]
    mov eax, [r13 + N_C]
    add eax, ecx
    cmp eax, 32
    jne .t_no
    mov eax, [rdi + N_A]
    cmp eax, [r13 + N_A]
    jne .t_no
    dec dword [rdi + N_USE]
    dec dword [r13 + N_USE]
    mov byte [rbx + N_OP], O_SHL
    mov word [rbx + N_AUX], SHL_TURN
    mov [rbx + N_A], eax
    mov dword [rbx + N_B], 0
    mov [rbx + N_C], ecx
    mov dword [rbx + N_LO], INT_MIN
    mov dword [rbx + N_HI], INT_MAX
    jmp .l
.t_no:
    ; (a & b) ^ (~a & c), atau pake | dan +: c ^ (a & (b ^ c)). a-nya cuma lewat dua langkah
    cmp byte [rdi + N_OP], O_AND
    jne .b_no
    cmp byte [r13 + N_OP], O_AND
    jne .b_no
    cmp dword [rdi + N_USE], 1
    jne .b_no
    cmp dword [r13 + N_USE], 1
    jne .b_no
    ; mana yang kebalikannya siapa. a = eax, b = ecx, kebalikan a = edx, c = r8d
    xor r14d, r14d
.b_try:
    mov eax, [rdi + N_A]
    mov ecx, [rdi + N_B]
    mov edx, [r13 + N_A]
    mov r8d, [r13 + N_B]
    test r14d, 4
    jz .b_1
    xchg eax, edx
    xchg ecx, r8d
.b_1:
    test r14d, 1
    jz .b_2
    xchg eax, ecx
.b_2:
    test r14d, 2
    jz .b_3
    xchg edx, r8d
.b_3:
    call .is_not
    je .b_hit
    inc r14d
    cmp r14d, 8
    jb .b_try
    jmp .b_no
.b_hit:
    mov [L(0)], eax
    mov [L(4)], r8d
    mov edx, ecx
    mov ecx, O_XOR
    call .new
    mov edx, [L(0)]
    mov ecx, O_AND
    mov r8d, eax
    call .new
    dec dword [rdi + N_USE]
    dec dword [r13 + N_USE]
    mov byte [rbx + N_OP], O_XOR
    mov [rbx + N_A], eax
    mov eax, [L(4)]
    mov [rbx + N_B], eax
    mov dword [rbx + N_LO], INT_MIN
    mov dword [rbx + N_HI], INT_MAX
    jmp .l
.b_no:
    cmp r12d, O_OR
    jne .l

    ; x di antara dua angka (and), atau di luarnya (or)
.span:
    ND rdi, [rbx + N_A]
    ND r13, [rbx + N_B]
    mov dword [L(0)], 0             ; 1 = batas bawahnya udah ketemu, 2 = batas atasnya
    mov rcx, rdi
    call .side
    jnz .l
    mov rcx, r13
    call .side
    jnz .l
    cmp dword [L(0)], 3
    jne .l
    mov eax, [rdi + N_A]
    cmp eax, [r13 + N_A]
    jne .l
    mov ecx, [L(4)]
    mov edx, [L(8)]
    cmp ecx, edx
    jg .l
    sub edx, ecx
    inc edx
    jz .l                           ; semua angka masuk
    mov [L(8)], edx
    dec dword [rdi + N_USE]
    dec dword [r13 + N_USE]
    mov edi, eax
    test ecx, ecx
    jz .s_cmp
    neg ecx
    mov edx, ecx
    mov ecx, edi
    mov [ins_at], esi
    mov r8d, [rbx + N_RG]
    call lt_plus
    mov edi, eax
.s_cmp:
    ; < n + 1 cuma liat satu flag, <= n dua: di banyak cpu itu dua kali lebih lama. jadi yang dipake < n + 1
    mov ecx, [L(8)]
    call mk_const
    mov [rbx + N_B], eax
    mov [rbx + N_A], edi
    mov dword [rbx + N_C], 0
    mov byte [rbx + N_OP], O_CMP
    mov eax, C_ULT
    cmp r12d, O_AND
    je .s_set
    mov eax, C_UGE
.s_set:
    mov [rbx + N_AUX], ax
    jmp .l

    ; c ? a : min(p, q), dan cuma p yang nunggu putaran sebelumnya: q-nya disiapin duluan biar p cukup dibandingin
    ; sama dipilih sekali. p < (c ? paling kecil : q) ? p : (c ? a : q). max juga gitu
.pick:
    mov ecx, [rbx + N_A]
    call lt_chain
    jnz .l
    mov ecx, [rbx + N_B]
    call lt_chain
    mov edi, eax
    mov ecx, [rbx + N_C]
    call lt_chain
    cmp eax, edi
    je .l
    mov [L(0)], edi                 ; 1 = min / max-nya kalo kondisinya benar
    mov eax, [rbx + N_B]
    test edi, edi
    jnz .p_m
    mov eax, [rbx + N_C]
.p_m:
    ND rdi, eax
    cmp byte [rdi + N_OP], O_SEL
    jne .l
    cmp dword [rdi + N_USE], 1
    jne .l
    mov al, [rdi + N_FL]
    or al, [rbx + N_FL]
    test al, FL_VEC
    jnz .l
    mov eax, [rdi + N_RG]
    cmp eax, [rbx + N_RG]
    jne .l
    ND r13, [rdi + N_A]
    cmp byte [r13 + N_OP], O_CMP
    jne .l
    cmp dword [r13 + N_USE], 1
    jne .l
    movzx r14d, word [r13 + N_AUX]
    cmp r14d, C_LT
    jb .l
    cmp r14d, C_GT
    ja .l
    ; p itu yang mana
    mov eax, [r13 + N_A]
    mov [L(4)], eax
    mov eax, [r13 + N_B]
    mov [L(8)], eax
    mov ecx, [L(4)]
    call lt_chain
    mov r15d, eax
    mov ecx, [L(8)]
    call lt_chain
    cmp eax, r15d
    je .l
    test r15d, r15d
    jnz .p_first
    mov eax, [L(4)]
    mov ecx, [L(8)]
    mov [L(4)], ecx
    mov [L(8)], eax
    ; q banding p: kebalik
    cmp r14d, C_LT
    je .p_sw
    cmp r14d, C_GT
    je .p_sw
    xor r14d, C_LE ^ C_GE
    jmp .p_first
.p_sw:
    xor r14d, C_LT ^ C_GT
.p_first:
    ; yang dipilih kalo benar harus p, kalo salah q (atau kebalikannya)
    mov eax, [rdi + N_B]
    mov ecx, [rdi + N_C]
    cmp eax, [L(4)]
    je .p_arm
    xchg eax, ecx
    xor r14d, 1
    cmp eax, [L(4)]
    jne .l
.p_arm:
    cmp ecx, [L(8)]
    jne .l
    ; sama besar: isinya sama, jadi <= boleh jadi <
    mov ecx, INT_MIN
    cmp r14d, C_LT
    je .p_go
    cmp r14d, C_LE
    je .p_go
    mov ecx, INT_MAX
    mov r14d, C_GT
.p_go:
    cmp r14d, C_LE
    jne .p_kind
    mov r14d, C_LT
.p_kind:
    call mk_const
    mov r15d, eax
    dec dword [rdi + N_USE]
    dec dword [r13 + N_USE]
    ; batas buat p
    mov r8d, [L(8)]
    mov r9d, r15d
    cmp dword [L(0)], 0
    jne .p_lim
    xchg r8d, r9d
.p_lim:
    mov ecx, O_SEL
    mov edx, [rbx + N_A]
    call .new3
    mov ecx, O_CMP
    mov edx, [L(4)]
    mov r8d, eax
    call .new
    ND rcx, eax
    mov [rcx + N_AUX], r14w
    mov dword [rcx + N_LO], 0
    mov dword [rcx + N_HI], 1
    mov r15d, eax
    ; isinya kalo bukan p
    mov r8d, [rbx + N_B]
    mov r9d, [rbx + N_C]
    cmp dword [L(0)], 0
    je .p_else
    mov r8d, [L(8)]
    jmp .p_rest
.p_else:
    mov r9d, [L(8)]
.p_rest:
    mov ecx, O_SEL
    mov edx, [rbx + N_A]
    call .new3
    mov [rbx + N_C], eax
    mov [rbx + N_A], r15d
    mov eax, [L(4)]
    mov [rbx + N_B], eax
    jmp .l

%ifndef CPU_ARM64
    ; 3 5 9 sekali lea. yang lain: dikali itu dulu, terus digeser atau dikali lagi
.mul:
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .l
    mov eax, [rcx + N_LO]
    lea rcx, [lt_muls]
.m_l:
    movzx edx, byte [rcx]
    test edx, edx
    jz .l
    cmp edx, eax
    je .m_hit
    add rcx, 4
    jmp .m_l
.m_hit:
    movzx r13d, byte [rcx + 1]
    movzx edi, byte [rcx + 2]
    mov ecx, r13d
    call mk_const
    mov r13d, eax
    mov [ins_at], esi
    mov ecx, O_MUL
    call nd_raw
    mov ecx, [rbx + N_A]
    mov [rax + N_A], ecx
    mov [rax + N_B], r13d
    mov ecx, [rbx + N_RG]
    mov [rax + N_RG], ecx
    mov byte [rax + N_FL], FL_LIVE
    mov dword [rax + N_USE], 1
    mov [rbx + N_A], edx
    call nd_link
    cmp edi, 3
    jbe .m_shift
    mov ecx, edi
    call mk_const
    mov [rbx + N_B], eax
    jmp .l
.m_shift:
    mov byte [rbx + N_OP], O_SHL
    mov word [rbx + N_AUX], 0
    mov dword [rbx + N_B], 0
    mov [rbx + N_C], edi
    jmp .l
%endif
.r:
    ENDF
; node op ecx (edx, r8d, r9d) tepat sebelum node rbx (nomor esi) -> eax
.new:
    xor r9d, r9d
.new3:
    push rdx
    push r8
    push r9
    push r9
    mov [ins_at], esi
    call nd_raw
    pop rcx
    pop rcx
    mov [rax + N_C], ecx
    pop rcx
    mov [rax + N_B], ecx
    pop rcx
    mov [rax + N_A], ecx
    mov ecx, [rbx + N_RG]
    mov [rax + N_RG], ecx
    mov byte [rax + N_FL], FL_LIVE
    mov dword [rax + N_USE], 1
    push rdx
    push rdx
    call nd_link
    pop rax
    pop rax
    ret
%ifndef CPU_ARM64
; node eax itu x (r13d), atau elemen array yang indexnya x? z kalo iya
.leans:
    cmp eax, r13d
    je .ln_r
    ND rcx, eax
    cmp byte [rcx + N_OP], O_LOAD
    jne .ln_r
    mov eax, [rcx + N_A]
    cmp word [rcx + N_AUX], LD_TWICE
    je .ln_twice
    cmp eax, r13d
    ret
.ln_twice:
    ND rdx, r13d
    cmp byte [rdx + N_OP], O_SHL
    jne .ln_r
    cmp eax, [rdx + N_A]
.ln_r:
    ret
%endif
; node edx = eax ^ -1? z kalo iya. register lain tetep
.is_not:
    mov r9d, edx
    add r9, [ir]
    cmp byte [r9 + N_OP], O_XOR
    jne .n_r
    cmp [r9 + N_A], eax
    jne .n_r
    mov r9d, [r9 + N_B]
    add r9, [ir]
    cmp byte [r9 + N_OP], O_CONST
    jne .n_r
    cmp dword [r9 + N_LO], -1
.n_r:
    ret
; perbandingan rcx (cabang and / or-nya di r12d) itu salah satu batasnya? z kalo iya
.side:
    cmp byte [rcx + N_OP], O_CMP
    jne .sd_r
    cmp dword [rcx + N_USE], 1
    jne .sd_r
    test byte [rcx + N_FL], FL_VEC
    jnz .sd_r
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .sd_r
    mov edx, [rdx + N_LO]
    movzx eax, word [rcx + N_AUX]
    cmp r12d, O_AND
    je .sd_kind
    xor eax, 1                      ; di luar = bukan di dalam
.sd_kind:
    cmp eax, C_GE
    je .sd_low
    cmp eax, C_LE
    je .sd_high
    cmp eax, C_GT
    je .sd_gt
    cmp eax, C_LT
    jne .sd_r
    cmp edx, INT_MIN
    je .sd_no
    dec edx
.sd_high:
    mov [L(8) + 8], edx
    add dword [L(0) + 8], 2
    jmp .sd_yes
.sd_gt:
    cmp edx, INT_MAX
    je .sd_no
    inc edx
.sd_low:
    mov [L(4) + 8], edx
    add dword [L(0) + 8], 1
.sd_yes:
    cmp eax, eax
.sd_r:
    ret
.sd_no:
    test rcx, rcx
    ret

%ifndef CPU_ARM64
RODATA
; pengalinya, kali dulu sama ini, abis itu (sampai 3: digeser segini, di atasnya: dikali ini)
lt_muls:
    db 6, 3, 1, 0,  10, 5, 1, 0,  18, 9, 1, 0
    db 12, 3, 2, 0,  20, 5, 2, 0,  36, 9, 2, 0
    db 24, 3, 3, 0,  40, 5, 3, 0,  72, 9, 3, 0
    db 15, 3, 5, 0,  25, 5, 5, 0,  27, 3, 9, 0,  45, 5, 9, 0,  81, 9, 9, 0
    db 0
CODE_AFTER_RODATA
%endif

%define LS_MOST 8               ; suku paling banyak
%define LS_LATE 12              ; nilai yang baru kelar di ujung putaran sebelumnya

BSS
ls_leaf resd LS_MOST            ; sukunya
ls_time resd LS_MOST            ; siapnya kapan
ls_n    resd 1
ls_op   resd 1                  ; O_ADD atau O_XOR
ls_rg   resd 1
ls_fuel resd 1
CODE

; jumlah (atau xor) yang sukunya tiga atau lebih, dan nunggu putaran sebelumnya: disusun ulang biar nunggunya sependek
; mungkin. hasilnya sama, cuma urutannya
FUNC lt_sums, 16
    mov esi, H_FIRST
.l:
    ND rax, esi
    mov esi, [rax + N_NEXT]
    cmp esi, H_LAST
    je .r
    ND rbx, esi
    call .kind
    jne .l
    ; ujungnya doang: pemakainya bukan jumlah lain yang bakal nyedot dia
    mov eax, esi
    shr eax, 6
    mov rcx, [lt_dep]
    cmp eax, [lt_dep_n]
    jae .l
    cmp byte [rcx + rax], 0
    je .l
    movzx eax, byte [rbx + N_OP]
    mov [ls_op], eax
    mov eax, [rbx + N_RG]
    mov [ls_rg], eax
    cmp dword [rbx + N_USE], 1
    jne .top
    ND rcx, [rbx + N_NEXT]
    mov r8d, 24
.user:
    movzx eax, byte [rcx + N_OP]
    cmp eax, [ls_op]
    jne .u_n
    test byte [rcx + N_FL], FL_LIVE
    jz .u_n
    cmp [rcx + N_A], esi
    je .u_same
    cmp [rcx + N_B], esi
    jne .u_n
.u_same:
    mov eax, [rcx + N_RG]
    cmp eax, [ls_rg]
    je .l
.u_n:
    mov ecx, [rcx + N_NEXT]
    cmp ecx, H_LAST
    je .top
    add rcx, [ir]
    dec r8d
    jnz .user
.top:
    mov dword [ls_n], 0
    mov ecx, [rbx + N_A]
    call ls_take
    mov r12d, eax
    mov ecx, [rbx + N_B]
    call ls_take
    cmp eax, r12d
    jae .now
    mov eax, r12d
.now:
    inc eax
    mov [L(0)], eax                 ; kelarnya sekarang
    mov eax, [ls_n]
    cmp eax, 3
    jb .l
    cmp eax, LS_MOST
    ja .l
    ; kelarnya kalo disusun ulang
    mov dword [L(4)], 0
    call .best
    cmp eax, [L(0)]
    jae .l
    mov dword [ls_n], 0
    mov ecx, [rbx + N_A]
    call ls_take
    mov ecx, [rbx + N_B]
    call ls_take
    mov [ins_at], esi
    mov eax, [ls_rg]
    mov [rg_cur], eax
    mov dword [L(4)], 1
    call .best
    jmp .l
.r:
    ENDF
; node rbx jumlah atau xor biasa? z kalo iya
.kind:
    test byte [rbx + N_FL], FL_LIVE
    jz .k_no
    test byte [rbx + N_FL], FL_VEC
    jnz .k_no
    cmp byte [rbx + N_OP], O_ADD
    je .k_r
    cmp byte [rbx + N_OP], O_XOR
.k_r:
    ret
.k_no:
    test rsp, rsp
    ret
; dua yang paling duluan siap digabung terus sampai abis -> eax = kapan kelar. [L(4)] = 1: nodenya beneran dibikin
.best:
    call .first
    mov r12d, ecx
    mov r13d, edx
    call .first
    cmp r13d, edx
    jae .b_t
    mov r13d, edx
.b_t:
    inc r13d
    cmp dword [ls_n], 0
    jne .b_mid
    cmp dword [L(4) + 8], 0
    je .b_r
    ND rbx, esi
    mov [rbx + N_A], r12d
    mov [rbx + N_B], ecx
.b_r:
    mov eax, r13d
    ret
.b_mid:
    cmp dword [L(4) + 8], 0
    je .b_put
    mov r14d, ecx
    mov ecx, [ls_op]
    call nd_raw
    mov [rax + N_A], r12d
    mov [rax + N_B], r14d
    mov ecx, [ls_rg]
    mov [rax + N_RG], ecx
    mov byte [rax + N_FL], FL_LIVE
    mov dword [rax + N_USE], 1
    mov dword [rax + N_LO], INT_MIN
    mov dword [rax + N_HI], INT_MAX
    mov r12d, edx
    call nd_link
.b_put:
    mov eax, [ls_n]
    lea rcx, [ls_leaf]
    mov [rcx + rax * 4], r12d
    lea rcx, [ls_time]
    mov [rcx + rax * 4], r13d
    inc dword [ls_n]
    jmp .best
; suku yang paling duluan siap dikeluarin dari daftar -> ecx = nodenya, edx = kapan
.first:
    lea r8, [ls_time]
    xor r9d, r9d
    mov eax, 1
.f_l:
    cmp eax, [ls_n]
    jae .f_r
    mov edx, [r8 + rax * 4]
    cmp edx, [r8 + r9 * 4]
    jae .f_n
    mov r9d, eax
.f_n:
    inc eax
    jmp .f_l
.f_r:
    dec dword [ls_n]
    mov eax, [ls_n]
    mov edx, [r8 + r9 * 4]
    push rdx
    mov edx, [r8 + rax * 4]
    mov [r8 + r9 * 4], edx
    lea r8, [ls_leaf]
    mov ecx, [r8 + r9 * 4]
    mov edx, [r8 + rax * 4]
    mov [r8 + r9 * 4], edx
    pop rdx
    ret

; node ecx masuk daftar suku, atau dibuka kalo jumlah juga -> eax = kapan siapnya
FUNC ls_take
    mov esi, ecx
    ND rbx, esi
    movzx eax, byte [rbx + N_OP]
    cmp eax, [ls_op]
    jne .leaf
    cmp dword [rbx + N_USE], 1
    jne .leaf
    test byte [rbx + N_FL], FL_VEC
    jnz .leaf
    mov eax, [rbx + N_RG]
    cmp eax, [ls_rg]
    jne .leaf
    mov ecx, [rbx + N_A]
    call ls_take
    mov edi, eax
    mov ecx, [rbx + N_B]
    call ls_take
    cmp eax, edi
    jae .max
    mov eax, edi
.max:
    inc eax
    jmp .r
.leaf:
    mov dword [ls_fuel], 24
    mov ecx, esi
    call ls_when
    mov ecx, [ls_n]
    inc dword [ls_n]
    cmp ecx, LS_MOST
    jae .r
    lea rdx, [ls_leaf]
    mov [rdx + rcx * 4], esi
    lea rdx, [ls_time]
    mov [rdx + rcx * 4], eax
.r:
    ENDF

; node ecx kira-kira siap kapan, diitung dari awal putaran -> eax
FUNC ls_when
    mov eax, ecx
    call strip
    mov rbx, rcx
    dec dword [ls_fuel]
    js .zero
    movzx esi, byte [rbx + N_OP]
    cmp esi, O_PHI
    je .phi
    mov eax, [rbx + N_RG]
    cmp eax, [ls_rg]
    jne .zero
    cmp esi, O_LOAD
    je .load
    cmp esi, O_ADD
    jb .zero
    cmp esi, O_SEL
    ja .zero
    mov eax, esi
    call op_uses
    mov r12d, eax
    xor edi, edi
    mov ecx, [rbx + N_A]
    call ls_when
    mov edi, eax
    test r12d, 2
    jz .lat
    mov ecx, [rbx + N_B]
    call ls_when
    cmp eax, edi
    jbe .b_ok
    mov edi, eax
.b_ok:
    test r12d, 4
    jz .lat
    mov ecx, [rbx + N_C]
    call ls_when
    cmp eax, edi
    jbe .lat
    mov edi, eax
.lat:
    lea eax, [edi + 1]
    cmp esi, O_MUL
    je .mul
    cmp esi, O_DIV
    je .div
    cmp esi, O_MOD
    jne .r
.div:
    add eax, 10
    jmp .r
.mul:
    add eax, 2
    jmp .r
.load:
    mov eax, 5
    mov ecx, [rbx + N_A]
    test ecx, ecx
    jz .r
    call ls_when
    add eax, 5
    jmp .r
    ; dibawa dari putaran sebelumnya: kalo cuma geseran dari yang lain udah siap dari tadi
.phi:
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_LOOP
    jne .zero
    mov ecx, eax
    call lt_chain
    jz .zero
    ND rcx, [rbx + N_A]
    mov eax, [rcx + N_C]
    test eax, eax
    jz .zero
    ND rcx, eax
    mov eax, [rcx + N_A]
    call strip
    mov eax, LS_LATE / 2
    cmp byte [rcx + N_OP], O_PHI
    je .r
    mov eax, LS_LATE
    jmp .r
.zero:
    xor eax, eax
.r:
    ENDF
