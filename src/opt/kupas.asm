; loop yang make nilai dari putaran sebelumnya (kata baru = bukan spasi sesudah spasi, prev = a[i]), dan nilai itu cuma
; hasil baca array di putaran yang itu: putaran pertamanya dikerjain sendiri di depan. di sisanya nilai tadi tinggal
; dihitung ulang dari a[i - 1], jadi ga ada yang saling nunggu dan loopnya bisa simd

BSS
b_shift  resd 1                 ; node: variabel for loop berikutnya = counter + ini. 0 = ga digeser
kp_path  resd 1                 ; jalur loop yang lagi dibangun, sebelum dipecah jadi beberapa versi
kp_any   resd 1                 ; berapa loop yang udah dipisah di unit ini
kp_dry   resd 1                 ; 1 = cuma nanya, ga bikin node
kp_fuel  resd 1
kp_hit   resd 1                 ; berapa kali baca array
lp_shift resd 1                 ; loop yang lagi diputusin: sisanya loop yang dipisah
lp_slow  resd 1                 ;                          versi yang masih ngecek batas
CODE

; loop bl_stmt di jalur kp_path: entri keputusannya -> rax, 0 = tabelnya penuh. PT_LO: 1 = dipisah, 2 = percuma
kp_at:
    mov eax, [bl_path]
    push rax
    push rax
    mov eax, [kp_path]
    imul eax, eax, 0x9E3779B1
    add eax, 0x51ED270B
    mov [bl_path], eax
    mov ecx, [bl_stmt]
    mov edx, -1
    call pt_get
    pop rcx
    pop rcx
    mov [bl_path], ecx
    ret

; node eax pas putaran sebelumnya -> eax, 0 = ga bisa. isinya cuma boleh hitungan dari array yang ga diubah loop ini
; (vx_mark..vx_end, region sekarang). nodenya disalin mentah: kalo lewat mk bisa dapet kembaran yang letaknya di belakang
FUNC kp_eval
    dec dword [kp_fuel]
    js .no
    call strip
    mov esi, eax
    mov rbx, rcx
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_CONST
    je .same
    cmp r12d, O_FCONST
    je .same
    mov eax, [rbx + N_RG]
    cmp eax, [rg_cur]
    jne .out
    cmp r12d, O_LOAD
    je .load
    cmp r12d, O_FCMP
    je .calc
    cmp r12d, O_ADD
    jb .no
    cmp r12d, O_SEL
    ja .no
    cmp r12d, O_DIV
    je .no
    cmp r12d, O_MOD
    je .no
.calc:
    mov eax, r12d
    call op_uses
    mov edi, eax
    mov eax, [rbx + N_A]
    call kp_eval
    test eax, eax
    jz .r
    mov r13d, eax
    mov r14d, [rbx + N_B]
    mov r15d, [rbx + N_C]
    test edi, 2
    jz .made
    mov eax, r14d
    call kp_eval
    test eax, eax
    jz .r
    mov r14d, eax
    test edi, 4
    jz .made
    mov eax, r15d
    call kp_eval
    test eax, eax
    jz .r
    mov r15d, eax
.made:
    mov eax, esi
    cmp dword [kp_dry], 0
    jne .r
    call .copy
    mov [rax + N_A], r13d
    mov [rax + N_B], r14d
    mov [rax + N_C], r15d
    jmp .put
.load:
    ; indexnya harus counternya langsung
    mov eax, [rbx + N_A]
    test eax, eax
    jz .no
    call strip
    mov edi, eax
    ND rcx, [vx_mark]
    cmp eax, [rcx + N_C]
    jne .no
    mov r13d, [rbx + N_C]
    mov r14, rbx
    mov r15d, esi
    mov esi, [vx_mark]
.scan:
    call vstep
    je .clean
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_INPUT                ; fungsi yang dipanggil bisa ngisi juga
    je .no
    cmp eax, O_FILL
    je .mem
    cmp eax, O_STORE
    jne .scan
.mem:
    cmp [rbx + N_C], r13d
    jne .scan
    jmp .no
.clean:
    inc dword [kp_hit]
    mov eax, r15d
    cmp dword [kp_dry], 0
    jne .r
    mov rbx, r14
    call .copy
    mov [rax + N_A], edi
    dec dword [rax + N_D]
.put:
    mov esi, edx
    call nd_link
    mov eax, esi
    jmp .r
    ; dari luar loop: selama loop isinya itu terus
.out:
    mov ecx, [rg_cur]
.up:
    ND rdx, ecx
    mov ecx, [rdx + RG_PAR]
    test ecx, ecx
    jz .no
    cmp ecx, eax
    jne .up
.same:
    mov eax, esi
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; salinan node rbx yang belum disambungin -> rax, edx
.copy:
    mov ecx, r12d
    call nd_raw
    mov cl, [rbx + N_FL]
    mov [rax + N_FL], cl
    mov cx, [rbx + N_AUX]
    mov [rax + N_AUX], cx
    mov ecx, [rbx + N_B]
    mov [rax + N_B], ecx
    mov ecx, [rbx + N_C]
    mov [rax + N_C], ecx
    mov ecx, [rbx + N_D]
    mov [rax + N_D], ecx
    mov ecx, [rbx + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, [rbx + N_HI]
    mov [rax + N_HI], ecx
    mov ecx, [rbx + N_RG]
    mov [rax + N_RG], ecx
    ret

; slot ecx loop frame rbx: phi-nya -> edx, nilainya di ujung putaran -> eax (0 = ga ada yang bisa diapa-apain)
kp_slot:
    ND rax, [rbx + CF_PHI]
    mov edx, [rax + rcx * 4]
    test edx, edx
    jz .no
    ND rax, edx
    cmp byte [rax + N_OP], O_PHI
    jne .no
    mov eax, [rax + N_A]
    test eax, eax
    jz .no
    ND rax, eax
    mov eax, [rax + N_C]
    test eax, eax
    jz .no
    ND rcx, eax
    cmp dword [rcx + N_C], 0
    jne .no
    mov eax, [rcx + N_A]
    call strip
    cmp eax, edx
    je .no
    test eax, eax
    ret
.no:
    xor eax, eax
    test eax, eax
    ret

; phi ecx beneran dipake di loop vx_*? eax = 1 kalo iya
FUNC kp_used
    mov r12d, ecx
    mov esi, [vx_mark]
.l:
    call vstep
    je .no
    movzx eax, byte [rbx + N_OP]
    call op_uses
    mov edi, eax
    test edi, 1
    jz .b
    mov eax, [rbx + N_A]
    call .is
    je .yes
.b:
    test edi, 2
    jz .c
    mov eax, [rbx + N_B]
    call .is
    je .yes
.c:
    test edi, 4
    jz .l
    mov eax, [rbx + N_C]
    call .is
    jne .l
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
.is:
    test eax, eax
    jz .is_no
    call strip
    cmp eax, r12d
    ret
.is_no:
    cmp eax, r12d                   ; nomor phi ga pernah nol
    ret

; loop vx_* (frame rbx) punya variabel kayak gitu? eax = banyaknya
FUNC kp_find
    mov dword [kp_dry], 1
    xor esi, esi
    xor edi, edi
.slot:
    cmp esi, [rbx + CF_N]
    jae .done
    mov ecx, esi
    inc esi
    call kp_slot
    jz .slot
    mov r12d, edx
    mov dword [kp_fuel], 12
    mov dword [kp_hit], 0
    call kp_eval
    test eax, eax
    jz .slot
    cmp dword [kp_hit], 0
    je .slot
    mov ecx, r12d
    call kp_used
    add edi, eax
    jmp .slot
.done:
    mov dword [kp_dry], 0
    mov eax, edi
    ENDF

; sisa loop yang putaran pertamanya udah dipisah (frame rbx, ujungnya ecx): phi kayak gitu diganti hitungan dari a[i - 1]
FUNC kp_apply, 16
    mov [vx_end], ecx
    mov eax, [rbx + CF_MARK]
    mov [vx_mark], eax
    mov eax, [ins_at]
    mov [L(0)], eax
    ; taruhnya sesudah semua phi
    mov esi, [vx_mark]
.top:
    ND rax, esi
    mov esi, [rax + N_NEXT]
    ND rax, esi
    cmp byte [rax + N_OP], O_PHI
    je .top
    mov r14d, esi
    xor esi, esi
.slot:
    cmp esi, [rbx + CF_N]
    jae .done
    mov ecx, esi
    inc esi
    call kp_slot
    jz .slot
    mov r12d, edx
    mov r13d, eax
    mov dword [kp_dry], 1
    mov dword [kp_fuel], 12
    mov dword [kp_hit], 0
    call kp_eval
    mov dword [kp_dry], 0
    test eax, eax
    jz .slot
    cmp dword [kp_hit], 0
    je .slot
    mov [ins_at], r14d
    mov dword [kp_fuel], 12
    mov eax, r13d
    call kp_eval
    mov r15d, eax
    ND rdi, r12d
    mov r13d, [rdi + N_A]
.arg:
    ND rcx, r13d
    mov r13d, [rcx + N_C]
    call nd_unlink
    test r13d, r13d
    jnz .arg
    ; phi di kepala loop harus berjejer semua: yang ini pindah ke belakang hitungannya
    mov rcx, rdi
    call nd_unlink
    mov [ins_at], r14d
    mov rax, rdi
    mov edx, r12d
    call nd_link
    mov byte [rdi + N_OP], O_PI
    mov [rdi + N_A], r15d
    mov [rdi + N_B], r13d
    mov [rdi + N_AUX], r13w
    mov eax, [rdi + N_LO]
    mov [rdi + N_C], eax
    mov eax, [rdi + N_HI]
    mov [rdi + N_D], eax
    ; slotnya ga punya phi lagi, dan bukan yang ngikutin counter juga
    ND rax, [rbx + CF_PHI]
    mov [rax + rsi * 4 - 4], r13d
    mov ecx, [rbx + CF_N]
    add ecx, esi
    mov [rax + rcx * 4 - 4], r13d
    jmp .slot
.done:
    mov eax, [L(0)]
    mov [ins_at], eax
    ENDF
