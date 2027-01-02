; variabel yang isinya ga bakal dibaca lagi sesudah loop: nilai akhirnya ga usah dibawa keluar.
; dicek dari statementnya, bukan dari ir, jadi sisa program sesudah unit ini juga kelihatan

%define LV_FUEL 2000

BSS
lv_var  resd 1
lv_jump resd 1                  ; 1 = ada jalan yang lompat (break / continue) sebelum nyampe ujungnya
lv_fuel resd 1
CODE

; node ecx baca variabel lv_var? eax = 1 kalo iya
lv_part:
    push rbx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_ELEM
    je .right
    cmp eax, VK_EXPR
    jb .no
    je .op
    cmp eax, VK_CALL
    je .call
    cmp eax, VK_AND
    ja .no
.two:
    mov ecx, [rbx + V_DATA]
    call lv_part
    test eax, eax
    jnz .r
.right:
    mov ecx, [rbx + V_DATA + 4]
    pop rbx
    jmp lv_part
.op:
    cmp byte [rbx + V_NEG], OP_NEG
    jne .two
    mov ecx, [rbx + V_DATA]
    pop rbx
    jmp lv_part
.var:
    mov ecx, [rbx + V_DATA]
    cmp ecx, [lv_var]
    jne .no
    mov eax, 1
.r:
    pop rbx
    ret
.no:
    xor eax, eax
    pop rbx
    ret
    ; badan fungsinya, terus modalnya
.call:
    mov ecx, [rbx + V_DATA]
    mov edx, [lv_var]
    call fn_uses
    test eax, eax
    jnz .r
    mov ebx, [rbx + V_DATA + 4]
.arg:
    cmp ebx, NO_EXPR
    je .no
    PART rcx, ebx
    mov ebx, [rcx + V_DATA + 4]
    mov ecx, [rcx + V_DATA]
    call lv_part
    test eax, eax
    jnz .r
    jmp .arg

; else punya if ecx (alamat r12) -> eax = ujung semuanya, edx = 1 kalo ada else-nya
lv_else:
    xor edx, edx
    mov eax, [r12 + S_PIECES]
    cmp rax, [g_nstmt]
    jae .r
    STMT r8, eax
    cmp word [r8 + S_KIND], SK_ELSE
    jne .r
    cmp [r8 + S_VAR], ecx
    jne .r
    mov eax, [r8 + S_PIECES]
    inc edx
.r:
    ret

; loop r12 pasti jalan paling dikit sekali? z kalo iya
lv_once:
    mov eax, [r12 + S_PARTS]
    mov rcx, [g_roots]
    mov ecx, [rcx + rax * 4]
    PART rax, ecx
    cmp byte [rax + V_KIND], VK_INT
    jne .r
    cmp dword [rax + V_DATA], 1
    jge .yes
.r:
    ret
.yes:
    cmp eax, eax
    ret

; jalan dari statement ecx sampai sebelum edx: lv_var diapain duluan?
; eax = 0 ga disentuh, 1 dibaca, 2 pasti ketimpa
FUNC lv_range, 16
    mov esi, ecx
    mov edi, edx
.l:
    cmp esi, edi
    jae .pass
    dec dword [lv_fuel]
    js .live
    STMT r12, esi
    movzx eax, word [r12 + S_KIND]
    cmp eax, SK_IF
    je .if
    cmp eax, SK_FOR
    je .loop
    cmp eax, SK_LOOPS
    je .loop
    cmp eax, SK_GROUP
    je .group
    cmp eax, SK_BREAK
    je .jump
    cmp eax, SK_CONTINUE
    je .jump
    cmp eax, SK_OUT
    je .out
    cmp eax, SK_INPUT
    je .input
    cmp eax, SK_DEF
    je .skip
    ; isi variabel atau array: semua nilainya
    xor ebx, ebx
.roots:
    cmp ebx, [r12 + S_NPARTS]
    jae .roots_r
    mov ecx, ebx
    call .root
    test eax, eax
    jnz .live
    inc ebx
    jmp .roots
.roots_r:
    movzx eax, word [r12 + S_KIND]
    cmp eax, SK_ASSIGN
    ja .next
.write:
    mov eax, [r12 + S_VAR]
    cmp eax, [lv_var]
    je .dead
.next:
    inc esi
    jmp .l

.out:
    call .pieces
    test eax, eax
    jnz .live
    jmp .next
.input:
    call .pieces
    test eax, eax
    jnz .live
    mov ecx, [r12 + S_MODETOK]
    cmp ecx, NO_TOKEN
    je .write
    call lv_part
    test eax, eax
    jnz .live
    jmp .next

.jump:
    mov dword [lv_jump], 1
    jmp .pass

.if:
    xor ecx, ecx
    call .root
    test eax, eax
    jnz .live
    mov ecx, esi
    call lv_else
    mov r13d, eax                   ; ujung semuanya
    mov r14d, edx
    lea ecx, [esi + 1]
    mov edx, [r12 + S_PIECES]
    call lv_range
    cmp eax, 1
    je .r
    mov ebx, eax
    cmp word [r12 + S_MODE], 0
    je .if_2
    mov dword [lv_jump], 1          ; kondisinya salah = keluar loop
.if_2:
    test r14d, r14d
    jz .if_r
    mov ecx, [r12 + S_PIECES]
    inc ecx
    mov edx, r13d
    call lv_range
    cmp eax, 1
    je .r
    ; ketimpa di dua-duanya
    and ebx, eax
    test ebx, ebx
    jnz .dead
.if_r:
    mov esi, r13d
    jmp .l

.loop:
    xor ecx, ecx
    call .root
    test eax, eax
    jnz .live
    cmp word [r12 + S_KIND], SK_FOR
    jne .body
    mov eax, [r12 + S_VAR]
    cmp eax, [lv_var]
    jne .body
    call lv_once
    je .dead
    jmp .skip
.body:
    mov r13d, [lv_jump]
    mov dword [lv_jump], 0
    lea ecx, [esi + 1]
    mov edx, [r12 + S_PIECES]
    call lv_range
    mov ebx, eax
    mov r14d, [lv_jump]
    mov [lv_jump], r13d
    cmp ebx, 1
    je .live
    test ebx, ebx
    jz .skip
    test r14d, r14d
    jnz .skip
    call lv_once
    je .dead
.skip:
    mov esi, [r12 + S_PIECES]
    jmp .l
.group:
    lea ecx, [esi + 1]
    mov edx, [r12 + S_PIECES]
    call lv_range
    cmp eax, 1
    je .r
    test eax, eax
    jz .skip
    ; ada yang bisa keluar dari tengah kelompoknya?
    test word [r12 + S_MODE], 2
    jz .dead
    jmp .skip

.live:
    mov eax, 1
    jmp .r
.dead:
    mov eax, 2
    jmp .r
.pass:
    xor eax, eax
.r:
    ENDF
; akar ke-ecx punya statement r12 baca variabelnya? eax = 1 kalo iya
.root:
    add ecx, [r12 + S_PARTS]
    mov rax, [g_roots]
    mov ecx, [rax + rcx * 4]
    jmp lv_part
; potongan teks punya statement r12 baca variabelnya? eax = 1 kalo iya
.pieces:
    mov ebx, [r12 + S_PIECES]
    mov r13d, [r12 + S_NPIECES]
    add r13d, ebx
.p_l:
    cmp ebx, r13d
    jae .p_no
    mov eax, ebx
    shl rax, 4
    add rax, [g_pieces]
    inc ebx
    mov ecx, [rax + P_A]
    mov edx, [rax + P_KIND]
    cmp edx, PK_EXPR
    je .p_node
    cmp edx, PK_ELEM
    je .p_node
    cmp edx, PK_CALL
    je .p_node
    cmp edx, PK_INT
    je .p_var
    cmp edx, PK_BOOL
    jne .p_l
.p_var:
    cmp ecx, [lv_var]
    jne .p_l
    mov eax, 1
    ret
.p_node:
    call lv_part
    test eax, eax
    jz .p_l
    ret
.p_no:
    xor eax, eax
    ret

; abis statement r8d kelar, terus jalan sampai sebelum edx (ecx = awal daftarnya): sama kayak lv_range
FUNC lv_after, 16
    mov esi, ecx
    mov edi, edx
    mov r15d, r8d
.find:
    ; statement mana di tingkat ini yang isinya r15d
    STMT r12, esi
    movzx eax, word [r12 + S_KIND]
    lea r13d, [esi + 1]
    cmp eax, SK_IF
    jne .f_1
    mov ecx, esi
    call lv_else
    mov r13d, eax
    jmp .f_go
.f_1:
    cmp eax, SK_FOR
    je .f_blk
    cmp eax, SK_LOOPS
    je .f_blk
    cmp eax, SK_DEF
    je .f_blk
    cmp eax, SK_GROUP
    jne .f_go
.f_blk:
    mov r13d, [r12 + S_PIECES]
.f_go:
    cmp r15d, r13d
    jb .found
    mov esi, r13d
    jmp .find
.found:
    cmp esi, r15d
    je .rest
    movzx eax, word [r12 + S_KIND]
    lea ecx, [esi + 1]
    mov edx, [r12 + S_PIECES]
    cmp eax, SK_IF
    je .if
    cmp eax, SK_GROUP
    je .group
    ; loop: bisa muter lagi dari awal badannya
    mov ebx, [lv_jump]
    mov dword [lv_jump], 0
    mov r8d, r15d
    call lv_after
    cmp eax, 1
    je .r
    mov ecx, [lv_jump]
    mov [lv_jump], ebx
    test eax, eax
    jz .again
    test ecx, ecx
    jz .r
.again:
    cmp word [r12 + S_KIND], SK_FOR
    jne .wrap
    mov eax, [r12 + S_VAR]
    cmp eax, [lv_var]
    je .rest
.wrap:
    lea ecx, [esi + 1]
    mov edx, [r12 + S_PIECES]
    call lv_range
    mov [lv_jump], ebx
    cmp eax, 1
    je .r
    jmp .rest
.if:
    cmp r15d, edx
    jb .in
    lea ecx, [edx + 1]
    mov edx, r13d
.in:
    mov r8d, r15d
    call lv_after
    test eax, eax
    jnz .r
    jmp .rest
.group:
    mov r8d, r15d
    call lv_after
    cmp eax, 1
    je .r
    test eax, eax
    jz .rest
    test word [r12 + S_MODE], 2
    jz .r
.rest:
    mov ecx, r13d
    mov edx, edi
    call lv_range
.r:
    ENDF

; nilai variabel ecx sesudah loop statement edx masih dipake? r8d = 1 kalo loopnya disambung
; salinan lain dari badan yang sama. nz kalo iya
lv_live:
    call hd_is
    je .held
    ; banyak isi tumpukan huruf ga kelihatan di statementnya, dibacanya di pile_close
    cmp ecx, [g_nv0]
    jb .seen
    cmp ecx, dword [g_nvars]
    jae .seen
    cmp dword [pile_go], 0
    jne .hidden
.seen:
    push rbx
    push rsi
    mov ebx, edx
    mov esi, r8d
    mov [lv_var], ecx
    mov dword [lv_jump], 0
    mov dword [lv_fuel], LV_FUEL
    test esi, esi
    jz .after
    STMT rax, ebx
    cmp word [rax + S_KIND], SK_FOR
    jne .more
    cmp [rax + S_VAR], ecx
    je .after
.more:
    lea ecx, [ebx + 1]
    mov edx, [rax + S_PIECES]
    call lv_range
    mov dword [lv_jump], 0
    cmp eax, 1
    je .r
.after:
    mov r8d, ebx
    mov ecx, [b_fn]
    test ecx, ecx
    jnz .fn
    mov ecx, [fs_at]
    mov edx, dword [g_nstmt]
    call lv_after
    cmp eax, 1
.r:
    ; dibaca = masih dipake
    mov ecx, 0
    jne .dead
    inc ecx
.dead:
    test ecx, ecx
    pop rsi
    pop rbx
.hidden:
    ret
.held:
    test rsp, rsp
    ret
    ; di badan fungsi: sampai ujungnya aja
.fn:
    dec ecx
    FNP rsi, ecx
    mov ecx, [rsi + FN_STMT]
    STMT rbx, ecx
    inc ecx
    mov edx, [rbx + S_PIECES]
    call lv_after
    cmp eax, 1
    je .r
    ; sesudah itu yang masih kebaca cuma variabel program sama hasilnya
    mov ecx, [lv_var]
    cmp ecx, [rsi + FN_RVAR]
    je .fn_out
    VARP rdx, ecx
    cmp dword [rdx + VR_FN], 0
    je .fn_out
    xor ecx, ecx
    jmp .dead
.fn_out:
    ; pasti ketimpa, dan ga ada return yang bisa lewat duluan?
    mov ecx, 1
    cmp eax, 2
    jne .dead
    test word [rbx + S_MODE], 2
    jnz .dead
    xor ecx, ecx
    jmp .dead
