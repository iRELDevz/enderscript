; loop luar yang putarannya dikit dan pasti, isinya loop kecil-kecil (semua pasangan dari 5 benda, matriks 3 x 3): dibuka
; habis. tiap salinan variabelnya udah angka, jadi panjang loop di dalamnya ikut pasti dan biasanya tinggal kode lurus.
; panjangnya baru ketauan pas dibangun: kalo ternyata ga pasti atau kepanjangan, ditandain terus dibangun ulang

%define BU_TRIP 8               ; putaran loop luarnya paling banyak segini
%define BU_BODY 24              ; statement badannya
%define BU_MOST 128             ; statement loop dalam * putarannya, semua salinan

BSS
bu_on   resd 1                  ; 1 = lagi ngebuka
bu_hot  resd 1                  ; 1 = udah ada yang dibuka di unit ini: kode lurusnya panjang, jadi nyarinya lebih jauh
bu_sum  resd 1                  ; udah berapa
bu_bad  resd 1                  ; 1 = ada loop yang panjangnya ga pasti
CODE

; loop bl_stmt: entri keputusannya -> rax, 0 = tabelnya penuh. PT_LO 2 = ga usah
bu_at:
    mov eax, [bl_path]
    push rax
    push rax
    imul eax, eax, 0x9E3779B1
    add eax, 0x1F83D9AB
    mov [bl_path], eax
    mov ecx, [bl_stmt]
    mov edx, -1
    call pt_get
    pop rcx
    pop rcx
    mov [bl_path], ecx
    ret

; badan loop statement ecx..edx pantes dibuka? eax = 1 kalo iya
FUNC bu_scan
    mov esi, ecx
    mov edi, edx
    sub edx, ecx
    cmp edx, BU_BODY
    ja .no
    mov edx, edi
    call has_leave
    jnz .no
    mov ecx, esi
    mov edx, edi
    mov r8d, SK_BREAK
    call has_jump
    test eax, eax
    jnz .no
    mov ecx, esi
    mov edx, edi
    mov r8d, SK_CONTINUE
    call has_jump
    test eax, eax
    jnz .no
    xor ebx, ebx
.l:
    cmp esi, edi
    jae .done
    STMT rcx, esi
    movzx eax, word [rcx + S_KIND]
    cmp eax, SK_INPUT
    je .no
    cmp eax, SK_CALL
    jae .no
    cmp eax, SK_OUT
    je .no
    cmp eax, SK_FOR
    jne .n
    inc ebx
.n:
    mov ecx, esi
    call calls_in
    test eax, eax
    jnz .no
    inc esi
    jmp .l
.done:
    xor eax, eax
    test ebx, ebx
    setnz al
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; loop di dalam yang lagi dibuka: badannya ecx..edx, putarannya node r8d
bu_add:
    sub edx, ecx
    mov eax, r8d
    add rax, [ir]
    mov ecx, [rax + N_HI]
    cmp ecx, [rax + N_LO]
    jne .bad
    cmp ecx, BU_MOST
    ja .bad
    imul ecx, edx
    add [bu_sum], ecx
    cmp dword [bu_sum], BU_MOST
    jbe .r
.bad:
    mov dword [bu_bad], 1
.r:
    ret
