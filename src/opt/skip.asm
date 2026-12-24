; loop yang isinya cuma nilai yang geser rata, tapi keluarnya bisa dari beberapa tempat: di putaran ke berapa
; tiap jalan keluar kena itu ada rumusnya. yang paling duluan yang dipake: semua nilainya langsung diisi
; buat putaran itu, terus badannya jalan sekali doang, ga pakai loop.
; hitungannya modulo 2^32, jadi yang muter lewat ujung int juga pas. syarat yang ga ketauan rumusnya
; (baca array, manggil fungsi), atau badan yang ada efeknya: loopnya dibiarin.

BSS
sk_rg   resd 1                  ; region badan loopnya
sk_mk   resd 1                  ; 0 = baru dicek, 1 = nodenya beneran dibikin
sk_fuel resd 1
sk_t    resd 1                  ; node: keluarnya di putaran ke berapa (dari 0)
sk_if   resd 1                  ; if terakhir yang keluar, br-nya, 1 = br-nya di cabang else
sk_br   resd 1
sk_side resd 1
sk_num  resd 1                  ; 1 = ada nilai awal yang jadi angka pasti
CODE

; node rcx ada di badan loopnya? nz kalo iya. eax rcx tetep
sk_in:
    mov edx, [rcx + N_RG]
.up:
    cmp edx, [sk_rg]
    je .yes
    ND rdx, edx
    mov edx, [rdx + RG_PAR]
    test edx, edx
    jnz .up
    ret
.yes:
    test edx, edx
    ret

; kayak strip, sekalian lewatin phi di dalam badan yang masuknya cuma dari satu tempat
sk_strip:
    call strip
    cmp byte [rcx + N_OP], O_PHI
    jne .r
    mov edx, [rcx + N_B]
    cmp edx, [vx_mark]
    je .r
    call sk_in
    jz .r
    ND rdx, [rcx + N_A]
    cmp dword [rdx + N_C], 0
    jne .r
    mov eax, [rdx + N_A]
    jmp sk_strip
.r:
    ret

; node ecx geser rata? eax = 1 kalo iya, edx = gesernya tiap putaran, ecx = node isinya di putaran pertama
; (pas baru dicek cuma bener buat yang tetap)
FUNC sk_line
    dec dword [sk_fuel]
    js .no
    mov eax, ecx
    call sk_strip
    mov esi, eax
    mov rbx, rcx
    xor edi, edi
    call sk_in
    jz .yes
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_PHI
    je .phi
    cmp r12d, O_ADD
    je .two
    cmp r12d, O_SUB
    je .two
    cmp r12d, O_SHL
    je .one
    cmp r12d, O_NEG
    je .one
    cmp r12d, O_MUL
    jne .no
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .no
.one:
    mov ecx, [rbx + N_A]
    call sk_line
    test eax, eax
    jz .r
    mov esi, ecx
    mov edi, edx
    cmp r12d, O_SHL
    je .shl
    cmp r12d, O_NEG
    je .neg
    ND rcx, [rbx + N_B]
    imul edi, [rcx + N_LO]
    jmp .same
.shl:
    mov ecx, [rbx + N_C]
    shl edi, cl
    jmp .same
.neg:
    neg edi
.same:
    mov r8d, [rbx + N_B]
    mov r9d, [rbx + N_C]
    jmp .put
.two:
    mov ecx, [rbx + N_A]
    call sk_line
    test eax, eax
    jz .r
    mov esi, ecx
    mov edi, edx
    mov ecx, [rbx + N_B]
    call sk_line
    test eax, eax
    jz .r
    cmp r12d, O_ADD
    je .add
    neg edx
.add:
    add edi, edx
    mov r8d, ecx
    xor r9d, r9d
.put:
    cmp dword [sk_mk], 0
    je .yes
    mov edx, esi
    mov ecx, r12d
    call mk
    mov esi, eax
.yes:
    mov eax, 1
    mov ecx, esi
    mov edx, edi
    jmp .r
.phi:
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    jne .no
    mov r13d, esi
    ND rcx, [rbx + N_A]
    mov esi, [rcx + N_A]
    mov eax, [rcx + N_C]
    test eax, eax
    jz .no
    ND rcx, eax
    mov eax, [rcx + N_A]
    call sk_strip
    cmp eax, r13d
    je .yes
    cmp byte [rcx + N_OP], O_ADD
    jne .no
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .no
    mov edi, [rdx + N_LO]
    mov eax, [rcx + N_A]
    call sk_strip
    cmp eax, r13d
    je .yes
.no:
    xor eax, eax
.r:
    ENDF

; yang duluan dari putaran ecx sama edx (ecx = 0: belum ada) -> eax
FUNC sk_min
    mov esi, ecx
    mov edi, edx
    mov eax, edx
    test esi, esi
    jz .r
    cmp dword [sk_mk], 0
    je .r
    MK O_CMP, esi, edi, 0, C_ULT
    MK O_SEL, eax, esi, edi
.r:
    ENDF

; kondisi ecx (edx = 1: kebalikannya) pertama kali bener di putaran ke berapa? -> eax = nodenya, -1 kalo ga
; bakal pernah. 0 = ga ketauan. pas baru dicek: 1 = ketauan
FUNC sk_when, 16
    mov r15d, edx
    dec dword [sk_fuel]
    js .no
    mov eax, ecx
    call sk_strip
    mov esi, eax
    mov rbx, rcx
    call .is_bool
    jne .no
    call sk_in
    jz .const
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_CMP
    je .cmp
    ; a or b (kebalikannya a and b): yang duluan
    mov eax, O_OR
    sub eax, r15d
    cmp r12d, eax
    jne .no
    mov ecx, [rbx + N_A]
    mov edx, r15d
    call sk_when
    test eax, eax
    jz .r
    mov esi, eax
    mov ecx, [rbx + N_B]
    mov edx, r15d
    call sk_when
    test eax, eax
    jz .r
    mov ecx, esi
    mov edx, eax
    call sk_min
    jmp .r
.const:
    ; tetap: dari awal, atau ga pernah
    mov r13d, -1
    mov edi, r15d
    neg edi
    sub r13d, edi
    jmp .choose
.cmp:
    movzx r13d, word [rbx + N_AUX]
    cmp r13d, C_GT
    ja .no
    cmp r13d, C_NE
    ja .sides
    ; bool == 0
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .sides
    cmp dword [rcx + N_LO], 0
    jne .sides
    mov eax, [rbx + N_A]
    call sk_strip
    call .is_bool
    jne .sides
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_CMP
    je .flip
    cmp eax, O_AND
    je .flip
    cmp eax, O_OR
    jne .sides
.flip:
    mov ecx, [rbx + N_A]
    mov edx, r15d
    xor edx, r13d
    xor edx, 1
    call sk_when
    jmp .r
.sides:
    xor r13d, r15d
    mov ecx, [rbx + N_A]
    mov [L(0)], ecx
    call sk_line
    test eax, eax
    jz .r
    mov esi, ecx
    mov edi, edx
    mov ecx, [rbx + N_B]
    mov [L(12)], ecx
    call sk_line
    test eax, eax
    jz .r
    mov r12d, ecx
    cmp r13d, C_NE
    jbe .equal
    ; lebih kecil / lebih besar: satu sisi harus tetap, dibikin di kanan (r12)
    test edx, edx
    jz .left
    test edi, edi
    jnz .no
    mov edi, edx
    mov r12d, esi
    mov esi, ecx
    mov eax, [rbx + N_B]
    mov edx, [L(0)]
    mov [L(0)], eax
    mov [L(12)], edx
    mov ecx, r13d
    call cond_swap
    mov r13d, eax
.left:
    mov r14d, edi                   ; langkahnya tanpa tanda
    test edi, edi
    jz .no
    jns .abs
    neg r14d
.abs:
    cmp r14d, 0
    jl .no
    ; begitu nyampe ga boleh ada yang kelompatan: yang bener harus sepanjang selangkah
    ; (jangkauannya dari yang di dalam loop: pas dibikin jawabannya harus sama kayak pas dicek)
    mov eax, [L(12)]
    call sk_strip
    test r13d, 1
    jz .low
    mov eax, [rcx + N_HI]
    add eax, r14d
    jo .no
    jmp .wide
.low:
    mov eax, [rcx + N_LO]
    sub eax, r14d
    jo .no
.wide:
    ; geser ke arah syaratnya, atau ngejauh terus muter lewat ujung int?
    mov eax, edi
    shr eax, 31
    xor eax, r13d
    and eax, 1
    mov [L(4)], eax
    lea eax, [r14d - 1]
    test eax, r14d
    jz .fits
    ; bukan pangkat dua: jaraknya paling jauh berapa? 0 = bisa lewat dari int
    ND rdx, [L(0)]
    cmp dword [L(4)], 0
    je .f_far
    test r13d, 1
    jz .f_low
    mov eax, [rcx + N_HI]
    sub eax, [rdx + N_LO]
    jmp .f_ok
.f_low:
    mov eax, [rdx + N_HI]
    sub eax, [rcx + N_LO]
    jmp .f_ok
.f_far:
    test edi, edi
    js .f_down
    mov eax, INT_MAX
    sub eax, [rdx + N_LO]
    jmp .f_ok
.f_down:
    mov eax, [rdx + N_HI]
    mov ecx, INT_MIN
    sub eax, ecx
.f_ok:
    jo .f_big
    cmp eax, 0
    jge .f_put
.f_big:
    xor eax, eax
.f_put:
    mov [L(8)], eax
    ; ketauan bakal keluar sebelum 8 putaran? baginya malah lebih lama dari loopnya
    cmp dword [sk_mk], 0
    jne .fits
    test eax, eax
    jz .fits
    shr eax, 3
    cmp eax, r14d
    jb .no
.fits:
    cmp dword [sk_mk], 0
    je .ok
    mov ecx, r13d
    shl ecx, 8
    or ecx, O_CMP
    mov edx, esi
    mov r8d, r12d
    xor r9d, r9d
    call mk
    mov r15d, eax                   ; dari awal udah kena
    ; kurang berapa lagi, dikurang satu
    cmp dword [L(4)], 0
    je .far
    test r13d, 1
    jz .near
    xchg esi, r12d
.near:
    MK O_SUB, esi, r12d, 0
    mov esi, eax
    cmp r13d, C_GE
    je .less
    cmp r13d, C_LE
    jne .steps
.less:
    mov ecx, -1
    call mk_const
    MK O_ADD, esi, eax, 0
    jmp .dist
.far:
    test edi, edi
    js .down
    mov ecx, INT_MAX
    call mk_const
    MK O_SUB, eax, esi, 0
    jmp .dist
.down:
    mov ecx, INT_MIN
    call mk_const
    MK O_ADD, esi, eax, 0
.dist:
    mov esi, eax
.steps:
    lea eax, [r14d - 1]
    test eax, r14d
    jz .shift
    mov ecx, r14d
    call mk_const
    mov r12d, eax
    mov r8d, [L(8)]
    test r8d, r8d
    jz .big
    mov ecx, esi
    xor edx, edx
    call mk_pi_range
    MK O_DIV, eax, r12d, 0
    jmp .stepped
.big:
    ; tanpa tanda: separonya dibagi, dikali dua. kurangnya paling banyak satu
    MK O_SHR, esi, 0, 1
    MK O_DIV, eax, r12d, 0
    MK O_SHL, eax, 0, 1
    mov edi, eax
    MK O_MUL, eax, r12d, 0
    MK O_SUB, esi, eax, 0
    MK O_CMP, eax, r12d, 0, C_UGE
    MK O_ADD, edi, eax, 0
    jmp .stepped
.shift:
    mov ecx, r14d
    call bit_no
    MK O_SHR, esi, 0, eax
.stepped:
    mov esi, eax
    mov ecx, 1
    call mk_const
    MK O_ADD, esi, eax, 0
    mov r14d, eax
    xor ecx, ecx
    call mk_const
    MK O_SEL, r15d, eax, r14d
    jmp .r
.equal:
    sub edi, edx
    test edi, edi
    jz .no
    cmp dword [sk_mk], 0
    je .ok
    cmp r13d, C_NE
    jne .meet
    MK O_CMP, esi, r12d, 0, C_NE
    mov esi, eax
    xor edi, edi
    mov r13d, 1
    jmp .choose
.meet:
    ; langkah * t = jaraknya (mod 2^32). langkahnya ganjil * 2^k: yang ganjil punya kebalikan, sisanya
    ; cuma bisa kalo jaraknya kelipatan 2^k
    test edi, edi
    jns .m_up
    neg edi
    xchg esi, r12d
.m_up:
    MK O_SUB, r12d, esi, 0
    mov esi, eax
    mov r12d, eax
    xor r14d, r14d
.m_odd:
    test edi, 1
    jnz .m_go
    shr edi, 1
    inc r14d
    jmp .m_odd
.m_go:
    cmp edi, 1
    je .m_shift
    mov ecx, edi
    call inverse
    mov ecx, eax
    call mk_const
    MK O_MUL, esi, eax, 0
    mov r12d, eax
.m_shift:
    mov eax, r12d
    test r14d, r14d
    jz .r
    MK O_SHR, r12d, 0, r14d
    mov r12d, eax
    mov ecx, r14d
    mov eax, 1
    shl eax, cl
    lea ecx, [eax - 1]
    call mk_const
    MK O_AND, esi, eax, 0
    mov esi, eax
    xor ecx, ecx
    call mk_const
    MK O_CMP, esi, eax, 0, C_EQ
    mov esi, eax
    mov ecx, -1
    call mk_const
    MK O_SEL, esi, r12d, eax
    jmp .r
.choose:
    ; node esi ? edi : r13d (angka)
    cmp dword [sk_mk], 0
    je .ok
    mov ecx, edi
    call mk_const
    mov edi, eax
    mov ecx, r13d
    call mk_const
    MK O_SEL, esi, edi, eax
    jmp .r
.ok:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; node rcx isinya 0 atau 1? z kalo iya. rcx tetep
.is_bool:
    cmp dword [rcx + N_LO], 0
    jne .ib_r
    cmp dword [rcx + N_HI], 1
.ib_r:
    ret

; semua jalan keluarnya di badan vx_mark..vx_end -> sk_t. eax = 0 kalo ada yang ga ketauan, atau ada efeknya.
; kalo satu cabang if-nya keluar, lanjutannya ya cabang satunya
FUNC sk_exits
    xor eax, eax
    mov [sk_t], eax
    mov [sk_if], eax
    mov dword [sk_fuel], 100
    mov esi, [vx_mark]
.l:
    call vstep
    je .end
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_IF
    je .if
    cmp eax, O_ENDIF
    je .l
    cmp eax, O_ELSE
    je .skip
    call .plain
    jz .l
    jmp .no
.skip:
    ; cabang benernya abis, yang salah tadi keluar
    mov esi, [rbx + N_B]
    jmp .l
.if:
    mov edi, esi
    mov r14d, [rbx + N_A]
    mov r12d, [rbx + N_B]
    call .arm
    mov r13d, edx
    mov r15d, eax
    mov r12d, [rbx + N_B]
    call .arm
    ND rbx, edi
    test r13d, r13d
    jnz .then
    test edx, edx
    jnz .else
    ; ga ada yang keluar: isinya harus cuma hitungan
    add eax, r15d
    test eax, eax
    jz .l
    jmp .no
.then:
    test edx, edx
    jnz .no
    mov esi, [rbx + N_B]
    jmp .event
.else:
    mov esi, edi
    mov r13d, edx
    mov edx, 1
.event:
    mov [sk_if], edi
    mov [sk_br], r13d
    mov [sk_side], edx
    mov ecx, r14d
    call sk_when
    test eax, eax
    jz .r
    mov ecx, [sk_t]
    mov edx, eax
    call sk_min
    mov [sk_t], eax
    jmp .l
.end:
    mov eax, [sk_if]
    test eax, eax
    jz .r
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; cabang if edi dari sesudah esi sampai r12d. edx = br yang keluar dari loopnya (0 = ga ada), eax = ada efeknya?
.arm:
    xor r8d, r8d
    xor r9d, r9d
.a_l:
    call vstep
    cmp esi, r12d
    je .a_r
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_BR
    je .a_br
    cmp eax, O_IF
    jb .a_plain
    cmp eax, O_ENDIF
    jbe .a_l
.a_plain:
    call .plain
    jz .a_l
.a_eff:
    mov r9d, 1
    jmp .a_l
.a_br:
    ; harus langsung di cabangnya: selain itu belum tentu keluar
    ND rcx, [rbx + N_RG]
    mov ecx, [rcx + RG_PAR]
    ND rax, edi
    cmp ecx, [rax + N_RG]
    jne .a_eff
    mov r8d, esi
    jmp .a_l
.a_r:
    mov edx, r8d
    mov eax, r9d
    ret
; node jenis eax cuma hitungan? z kalo iya
.plain:
    cmp eax, O_INPUT
    je .p_no
    cmp eax, O_STREQ
    je .p_no
    cmp eax, O_ARG
    ja .p_no
    cmp eax, eax
    ret
.p_no:
    mov eax, 1
    test eax, eax
    ret

; phi di kepala loopnya: isinya pas putaran sk_t dicatet di N_POS. eax = 0 kalo ada yang ga ketauan
FUNC sk_heads, 8
    mov dword [sk_fuel], 200
    mov esi, [vx_mark]
.l:
    call vstep
    je .yes
    cmp byte [rbx + N_OP], O_PHI
    jne .l
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    jne .l
    mov [L(0)], rbx
    ND rcx, [rbx + N_A]
    mov edi, [rcx + N_A]            ; awalnya
    mov eax, [rcx + N_C]
    test eax, eax
    jz .no
    ND rcx, eax
    mov eax, [rcx + N_A]
    call sk_strip
    cmp eax, esi
    je .put
    mov r12d, eax
    ; phi + sesuatu yang geser rata?
    movzx r13d, byte [rcx + N_OP]
    mov r14d, [rcx + N_B]
    mov rbx, rcx
    mov eax, [rbx + N_A]
    cmp r13d, O_ADD
    je .add
    cmp r13d, O_SUB
    jne .late
    call sk_strip
    cmp eax, esi
    jne .late
    jmp .sum
.add:
    call sk_strip
    cmp eax, esi
    je .sum
    mov eax, r14d
    call sk_strip
    cmp eax, esi
    jne .late
    mov r14d, [rbx + N_A]
.sum:
    mov ecx, r14d
    call sk_line
    test eax, eax
    jz .r
    cmp dword [sk_mk], 0
    je .next
    ; awal + tambahan pertama * t + gesernya * (t * (t - 1) / 2)
    mov r14d, ecx
    mov r12d, edx
    ND rcx, r14d
    cmp byte [rcx + N_OP], O_CONST
    jne .s_mul
    mov eax, [rcx + N_LO]
    test eax, eax
    jns .s_mul
    ; tambah minus = kurang
    test r12d, r12d
    jnz .s_mul
    mov ecx, eax
    neg ecx
    call mk_const
    mov r14d, eax
    xor r13d, O_ADD ^ O_SUB
.s_mul:
    MK O_MUL, [sk_t], r14d, 0
    mov r14d, eax
    test r12d, r12d
    jz .s_put
    MK O_SHR, [sk_t], 0, 1
    mov r15d, eax
    call .prev
    mov ebx, eax
    mov ecx, 1
    call mk_const
    MK O_OR, ebx, eax, 0
    MK O_MUL, r15d, eax, 0
    mov r15d, eax
    mov ecx, r12d
    call mk_const
    MK O_MUL, r15d, eax, 0
    MK O_ADD, r14d, eax, 0
    mov r14d, eax
.s_put:
    mov edx, edi
    mov r8d, r14d
    xor r9d, r9d
    mov ecx, r13d
    call mk
    mov edi, eax
    jmp .put
.late:
    ; isinya punya putaran sebelumnya: di putaran pertama masih yang awal
    mov ecx, r12d
    call sk_line
    test eax, eax
    jz .r
    cmp dword [sk_mk], 0
    je .next
    mov r12d, ecx
    mov ecx, edx
    call mk_const
    mov r14d, eax
    call .prev
    MK O_MUL, eax, r14d, 0
    MK O_ADD, r12d, eax, 0
    mov r12d, eax
    xor ecx, ecx
    call mk_const
    MK O_CMP, [sk_t], eax, 0, C_EQ
    MK O_SEL, eax, edi, r12d
    mov edi, eax
.put:
    mov eax, edi
    call strip
    mov rbx, [L(0)]
    mov [rbx + N_POS], eax
    cmp byte [rcx + N_OP], O_CONST
    jne .next
    ; (yang tebakannya satu angka emang ga pernah dibaca, badannya udah pakai angkanya)
    mov eax, [rbx + N_LO]
    cmp eax, [rbx + N_HI]
    je .next
    mov dword [sk_num], 1
.next:
    jmp .l
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; t - 1 -> eax
.prev:
    mov ecx, -1
    call mk_const
    MK O_ADD, [sk_t], eax, 0
    ret

; loop vx_mark..vx_end (region sekarang) bisa langsung dilompatin ke putaran terakhirnya? eax = 1 kalo iya.
; yang manggil udah mastiin loopnya bakal keluar
FUNC sk_test
    mov eax, [rg_cur]
    mov [sk_rg], eax
    mov dword [sk_mk], 0
    call sk_exits
    test eax, eax
    jz .r
    call sk_heads
.r:
    ENDF

; loopnya udah ditutup: nilai awalnya diganti, terus ujungnya dipotong. loopnya jadi blok biasa, kecuali ada yang
; mulai dari angka pasti: badannya ga nyangka ketemu konstanta di situ, jadi phi-nya tetep dipake
FUNC sk_exit
    mov dword [sk_mk], 1
    mov dword [sk_num], 0
    mov r12d, [ins_at]
    mov ecx, [vx_mark]
    call before_loop
    mov [ins_at], eax
    call sk_exits
    test eax, eax
    jz .made
    call sk_heads
.made:
    mov [ins_at], r12d
    test eax, eax
    jz .r                           ; berubah pikiran: loopnya dibiarin
    call sk_block
.r:
    ENDF

; loop vx_* cuma jalan sekali dan udah ditutup: jadi blok biasa. keluarnya cuma lewat vx_cmp di ujung
FUNC sk_once
    xor eax, eax
    mov [sk_num], eax
    mov [sk_side], eax
    mov esi, [vx_mark]
.l:
    call vstep
    je .r
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_PHI
    je .phi
    cmp eax, O_IF
    jne .l
    mov eax, [rbx + N_A]
    cmp eax, [vx_cmp]
    jne .l
    mov [sk_if], esi
.br:
    mov esi, [rbx + N_NEXT]
    ND rbx, esi
    cmp byte [rbx + N_OP], O_ARG
    je .br
    mov [sk_br], esi
    call sk_block
.r:
    ENDF
.phi:
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    jne .l
    mov eax, [rbx + N_RG]
    mov [sk_rg], eax
    ND rcx, [rbx + N_A]
    mov eax, [rcx + N_A]
    mov [rbx + N_POS], eax
    call strip
    cmp byte [rcx + N_OP], O_CONST
    jne .l
    mov dword [sk_num], 1
    jmp .l

; loop vx_* dipotong di jalan keluar sk_if / sk_br. nilai awal phi-nya ada di N_POS
FUNC sk_block
    mov esi, [vx_mark]
.p:
    call vstep
    je .tail
    cmp byte [rbx + N_OP], O_PHI
    jne .p
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    jne .p
    mov eax, [rbx + N_POS]
    ND rcx, [rbx + N_A]
    mov [rcx + N_A], eax
    mov dword [rcx + N_C], 0
    cmp dword [sk_num], 0
    jne .p
    call nd_unlink
    mov eax, [rbx + N_POS]
    mov byte [rbx + N_OP], O_PI
    mov [rbx + N_A], eax
    xor eax, eax
    mov [rbx + N_B], eax
    mov [rbx + N_AUX], ax
    mov eax, [rbx + N_LO]
    mov [rbx + N_C], eax
    mov eax, [rbx + N_HI]
    mov [rbx + N_D], eax
    jmp .p
.tail:
    ; kalo nyampe ke jalan keluar yang terakhir udah pasti kena: if-nya ga usah, sesudahnya ga ada apa-apa lagi
    ND rbx, [sk_if]
    mov edi, [rbx + N_B]            ; else, terus endif
    ND rcx, edi
    mov r12d, [rcx + N_B]
    mov esi, [sk_if]
    ND rcx, [sk_br]
    ND rcx, [rcx + N_RG]
    xor eax, eax
    mov [rcx + RG_ELSE], eax
    mov [rcx + RG_IF], eax
    cmp dword [sk_side], 0
    jne .else
    mov rcx, rbx
    call nd_unlink
    mov ecx, edi
    mov edx, r12d
    call .drop
    jmp .rest
.else:
    mov ecx, esi
    mov edx, edi
    call .drop
    ND rcx, r12d
    call nd_unlink
.rest:
    ; (tutup if yang masih kebuka, sama cabang else-nya yang keluar, tetep)
    ND rbx, r12d
    mov esi, [rbx + N_NEXT]
.t_l:
    ND rbx, esi
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ENDIF
    je .t_n
    mov ecx, esi
    mov edx, esi
    cmp eax, O_ELSE
    je .t_else
    cmp eax, O_ENDLOOP
    je .t_end
    cmp eax, O_IF
    jne .t_drop
    ND rdx, [rbx + N_B]
    mov edx, [rdx + N_B]
.t_drop:
    mov esi, edx
    call .drop
    jmp .t_n
.t_else:
    mov esi, [rbx + N_B]
.t_n:
    ND rbx, esi
    mov esi, [rbx + N_NEXT]
    jmp .t_l
.t_end:
    mov word [rbx + N_AUX], 1
    cmp dword [sk_num], 0
    jne .r
    call .drop
    ; loop -> blok. aux 1: dulunya loop, jadi masih pantes dipindah hoist
    ND rcx, [sk_rg]
    xor eax, eax
    mov [rcx + RG_LOOP], eax
    ND rbx, [vx_mark]
    mov byte [rbx + N_OP], O_BLOCK
    mov word [rbx + N_AUX], 1
    mov [rbx + N_A], eax
    mov [rbx + N_C], eax
    mov [rbx + N_D], eax
    mov dword [rbx + N_LO], INT_MIN
    mov dword [rbx + N_HI], INT_MAX
    mov eax, [rbx + N_B]
    mov [vx_end], eax
    ND rcx, eax
    mov byte [rcx + N_OP], O_ENDBLK
    ; isinya sekarang satu loop lebih dangkal
    mov esi, [vx_mark]
.d:
    call vstep
    je .r
    ND rcx, [rbx + N_RG]
    ND rdx, [rcx + RG_PAR]
    mov eax, [rdx + RG_DEP]
    cmp dword [rcx + RG_LOOP], 0
    je .d_put
    inc eax
.d_put:
    mov [rcx + RG_DEP], eax
    jmp .d
.r:
    ENDF
; node ecx..edx dibuang dari daftar
.drop:
    ND rcx, ecx
    ND rdx, edx
    mov eax, [rcx + N_PREV]
    mov ecx, [rdx + N_NEXT]
    ND rdx, eax
    mov [rdx + N_NEXT], ecx
    ND rdx, ecx
    mov [rdx + N_PREV], eax
    ret
