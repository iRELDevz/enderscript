; fungsi yang dipanggil di dalam loop, modalnya tetep, dan jawabannya cuma tergantung modal sama variabel yang ga diubah
; loopnya: cukup dipanggil sekali sebelum loopnya. yang mindahin hoist.asm, di sini cuma nentuin boleh apa engga

%define FP_MAX 32               ; paling banyak segini fungsi yang bisa kepanggil dari sana

BSS
fp_list  resd FP_MAX            ; fungsinya sendiri, terus semua yang bisa kepanggil
fp_n     resd 1
fp_memo  resb 1024              ; per fungsi: 1 = murni, 2 = engga
CODE

; semua yang bisa kepanggil dari fungsi ecx masuk fp_list. eax = 0 kalo kebanyakan
FUNC fp_reach
    mov [fp_list], ecx
    mov dword [fp_n], 1
    xor esi, esi
.fn:
    cmp esi, [fp_n]
    jae .yes
    lea rax, [fp_list]
    mov ecx, [rax + rsi * 4]
    inc esi
    FNP rbx, ecx
    mov edi, [rbx + FN_CLO]
.call:
    cmp edi, [rbx + FN_CHI]
    jae .fn
    mov eax, edi
    shl rax, 4
    add rax, [g_calls]
    mov ecx, [rax + 4]
    inc edi
    lea rdx, [fp_list]
    xor r8d, r8d
.seen:
    cmp [rdx + r8 * 4], ecx
    je .call
    inc r8d
    cmp r8d, [fp_n]
    jb .seen
    cmp r8d, FP_MAX
    jae .no
    mov [rdx + r8 * 4], ecx
    inc dword [fp_n]
    jmp .call
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; ekspresi ecx cuma hitungan angka (ga ada teks, angka acak, jam, file, socket)? eax = 1 kalo iya
FUNC fp_expr
    cmp ecx, NO_EXPR
    je .yes
    PART rbx, ecx
    cmp byte [rbx + V_TYPE], TY_STR
    je .no
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_EXPR
    je .op
    cmp eax, VK_CMP
    je .two
    cmp eax, VK_OR
    je .two
    cmp eax, VK_AND
    je .two
    cmp eax, VK_ELEM
    je .right
    cmp eax, VK_CALL
    je .args
    cmp eax, VK_INT
    je .yes
    cmp eax, VK_BOOL
    je .yes
    cmp eax, VK_FLT
    je .yes
    cmp eax, VK_VAR
    je .yes
    cmp eax, VK_LEN
    je .yes
    jmp .no
.op:
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_NEG
    je .left
    cmp eax, OP_PAIR
    jbe .two
    cmp eax, OP_TOINT
    je .left
    cmp eax, OP_TOFLT
    je .left
    cmp eax, OP_TOUNS
    je .left
    cmp eax, OP_UDIV
    jb .no
    cmp eax, OP_USHR
    ja .no
.two:
    mov ecx, [rbx + V_DATA]
    call fp_expr
    test eax, eax
    jz .r
.right:
    mov ecx, [rbx + V_DATA + 4]
    call fp_expr
    jmp .r
.left:
    mov ecx, [rbx + V_DATA]
    call fp_expr
    jmp .r
.args:
    mov ebx, [rbx + V_DATA + 4]
.arg:
    cmp ebx, NO_EXPR
    je .yes
    PART rdi, ebx
    mov ebx, [rdi + V_DATA + 4]
    mov ecx, [rdi + V_DATA]
    call fp_expr
    test eax, eax
    jnz .arg
    jmp .r
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; fungsi ecx (tanpa yang dia panggil): ga nyetak, ga baca input, ga ngisi variabel program? eax = 1 kalo iya
FUNC fp_alone
    FNP rax, ecx
    cmp dword [rax + FN_EXT], 0
    jne .no
    mov esi, [rax + FN_STMT]
    STMT rax, esi
    mov edi, [rax + S_PIECES]
.l:
    inc esi
    cmp esi, edi
    jae .yes
    STMT rbx, esi
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_OUT
    je .no
    cmp eax, SK_INPUT
    je .no
    cmp eax, SK_SPAN
    ja .no
    mov ecx, [rbx + S_VAR]
    cmp eax, SK_DECL
    je .write
    cmp eax, SK_ASSIGN
    je .write
    cmp eax, SK_FOR
    je .write
    cmp eax, SK_ADECL
    je .write
    cmp eax, SK_ASET
    je .write
    cmp eax, SK_KEEP
    je .write
    cmp eax, SK_SPAN
    je .write
    cmp eax, SK_RET
    je .write
    jmp .wrote
.write:
    call .mine
    jnz .no
.wrote:
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_FOR
    je .take
    cmp eax, SK_LOOPS
    jne .roots
.take:
    mov eax, [rbx + S_MODETOK]
    test eax, eax
    jz .roots
    dec eax
    STMT rax, eax
    test word [rax + S_MODE], 1
    jz .roots
    mov ecx, [rax + S_VAR]
    call .mine
    jnz .no
.roots:
    xor r12d, r12d
.root:
    cmp r12d, [rbx + S_NPARTS]
    jae .l
    mov eax, [rbx + S_PARTS]
    add eax, r12d
    inc r12d
    mov rcx, [g_roots]
    mov ecx, [rcx + rax * 4]
    call fp_expr
    test eax, eax
    jnz .root
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF
; variabel ecx punya fungsi, atau bikinan compiler (catatan hasil)? z kalo iya
.mine:
    cmp ecx, -1
    je .m_r
    VARP rax, ecx
    cmp word [rax + VR_TYPE], TY_STR
    je .m_no
    cmp byte [rax + VR_OURS], 1
    je .m_r
    cmp dword [rax + VR_FN], 0
    je .m_no
    cmp eax, eax
.m_r:
    ret
.m_no:
    test rsp, rsp
    ret

; fungsi ecx murni, sekalian semua yang dia panggil? eax = 1 kalo iya. fp_list keisi juga
FUNC fp_pure
    mov r12d, ecx
    cmp r12d, 1024
    jae .no
    call fp_reach
    test eax, eax
    jz .no
    lea rdx, [fp_memo]
    movzx eax, byte [rdx + r12]
    test eax, eax
    jnz .known
    xor esi, esi
.fn:
    lea rax, [fp_list]
    mov ecx, [rax + rsi * 4]
    call fp_alone
    test eax, eax
    jz .impure
    inc esi
    cmp esi, [fp_n]
    jb .fn
    mov eax, 1
    jmp .note
.impure:
    mov eax, 2
.note:
    lea rdx, [fp_memo]
    mov [rdx + r12], al
.known:
    and eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; ---- panggilan yang dihitung duluan. b_loop ngitungnya sebelum badan loopnya dibangun, terus b_expr tinggal make hasilnya

KO_MAX equ 16
KO_LOOP equ 4                   ; paling banyak segini per loop

BSS
ko_n     resd 1
ko_tab   resd KO_MAX * 2        ; node ekspresi panggilannya, nilainya
ko_cand  resd KO_LOOP           ; calon dari loop yang barusan dilihat
ko_cn    resd 1
ko_slots resd 1                 ; yang diisi loop itu: daftarnya, banyaknya, variabel for-nya
ko_sn    resd 1
ko_var   resd 1
CODE

; ekspresi panggilan ecx udah dihitung? eax = nilainya, 0 kalo belum
ko_find:
    mov eax, [ko_n]
    lea rdx, [ko_tab]
.l:
    dec eax
    js .no
    cmp [rdx + rax * 8], ecx
    jne .l
    mov eax, [rdx + rax * 8 + 4]
    ret
.no:
    xor eax, eax
    ret

; variabel ecx diisi loopnya? z kalo iya
ko_filled:
    cmp ecx, [ko_var]
    je .r
    mov eax, [ko_sn]
    mov edx, [ko_slots]
    add rdx, [ir]
.l:
    dec eax
    js .no
    cmp [rdx + rax * 4], ecx
    jne .l
    cmp eax, eax
.r:
    ret
.no:
    test rsp, rsp
    ret

; ekspresi ecx isinya sama terus selama loop, dan ga mungkin error? eax = 1 kalo iya
FUNC ko_fixed
    PART rbx, ecx
    test byte [rbx + V_BAD], VB_FAIL
    jnz .no
    cmp byte [rbx + V_TYPE], TY_STR
    je .no
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_INT
    je .yes
    cmp eax, VK_BOOL
    je .yes
    cmp eax, VK_FLT
    je .yes
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_EXPR
    jne .no
    movzx esi, byte [rbx + V_NEG]
    mov ecx, [rbx + V_DATA]
    cmp esi, OP_NEG
    je .last
    cmp esi, OP_TOFLT
    je .last
    cmp esi, OP_MUL
    jbe .two
    cmp esi, OP_BAND
    jb .no
    cmp esi, OP_USHR
    ja .no
.two:
    call ko_fixed
    test eax, eax
    jz .r
    mov ecx, [rbx + V_DATA + 4]
.last:
    call ko_fixed
    jmp .r
.var:
    mov ecx, [rbx + V_DATA]
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    jne .no
    call ko_filled
    je .no
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; panggilan ecx hasilnya sama terus selama loop? eax = 1 kalo iya
FUNC ko_same
    PART rbx, ecx
    mov r12d, [rbx + V_DATA]
    FNP rax, r12d
    ; yang pendek ditempel dan dihitung di tempat juga udah murah
    test dword [rax + FN_FLAG], FF_LOOP | FF_REC | FF_REAL | FF_CALLS
    jz .no
    mov eax, [rax + FN_TYPE]
    cmp eax, TY_STR
    je .no
    test eax, eax
    jz .no
    mov edi, [rbx + V_DATA + 4]
.arg:
    cmp edi, NO_EXPR
    je .args
    PART rsi, edi
    mov edi, [rsi + V_DATA + 4]
    mov ecx, [rsi + V_DATA]
    call ko_fixed
    test eax, eax
    jnz .arg
    jmp .r
.args:
    mov ecx, r12d
    call fp_pure
    test eax, eax
    jz .r
    ; yang dia baca ga boleh diisi loopnya. catatan hasilnya sendiri ga diitung
    xor esi, esi
.fn:
    cmp esi, [fp_n]
    jae .yes
    lea rax, [fp_list]
    mov ecx, [rax + rsi * 4]
    inc esi
    FNP rax, ecx
    mov edi, [rax + FN_TL]
    mov r13d, [rax + FN_NT]
.touch:
    test r13d, r13d
    jz .fn
    dec r13d
    mov rax, [g_fvl]
    mov ecx, [rax + rdi * 4]
    inc edi
    VARP rax, ecx
    cmp byte [rax + VR_OURS], 1
    je .touch
    call ko_filled
    jne .touch
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF

; nyari calon di ekspresi ecx, urut dari yang duluan dihitung. eax = 0 kalo sesudah ekspresi ini masih boleh lanjut nyari
; (ga ada yang bisa error atau punya efek selain calonnya sendiri)
FUNC ko_seek
    cmp ecx, NO_EXPR
    je .ok
    mov edi, ecx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_CALL
    je .call
    cmp byte [rbx + V_TYPE], TY_STR
    je .stop
    cmp eax, VK_INT
    je .ok
    cmp eax, VK_BOOL
    je .ok
    cmp eax, VK_FLT
    je .ok
    cmp eax, VK_VAR
    je .ok
    cmp eax, VK_LEN
    je .ok
    cmp eax, VK_ELEM
    je .right
    cmp eax, VK_CMP
    je .two
    cmp eax, VK_OR
    je .maybe
    cmp eax, VK_AND
    je .maybe
    cmp eax, VK_EXPR
    jne .stop
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_NEG
    je .left
    cmp eax, OP_MOD
    jbe .two
    cmp eax, OP_TOFLT
    je .left
    cmp eax, OP_TOUNS
    je .left
    cmp eax, OP_UDIV
    jb .stop
    cmp eax, OP_USHR
    ja .stop
.two:
    mov ecx, [rbx + V_DATA]
    call ko_seek
    test eax, eax
    jnz .r
.right:
    mov ecx, [rbx + V_DATA + 4]
    call ko_seek
    test eax, eax
    jnz .r
    jmp .self
.left:
    mov ecx, [rbx + V_DATA]
    call ko_seek
    test eax, eax
    jnz .r
.self:
    ; bisa error, dan bukan gara-gara panggilan di dalamnya? VB_FAIL-nya ga misahin, jadi berenti aja
    test byte [rbx + V_BAD], VB_FAIL
    jnz .stop
    jmp .ok
    ; yang kanan belum tentu dihitung
.maybe:
    mov ecx, [rbx + V_DATA]
    call ko_seek
    jmp .stop
.call:
    mov ecx, edi
    call ko_find
    test eax, eax
    jnz .ok
    mov ecx, edi
    call ko_same
    test eax, eax
    jz .stop
    mov eax, [ko_cn]
    lea rcx, [ko_cand]
    mov [rcx + rax * 4], edi
    inc eax
    mov [ko_cn], eax
    cmp eax, KO_LOOP
    jae .stop
.ok:
    xor eax, eax
    jmp .r
.stop:
    mov eax, 1
.r:
    ENDF

; badan loop statement ecx..edx, yang diisinya r8d (banyaknya r9d), variabel for-nya ko_var: calonnya masuk ko_cand.
; eax = banyaknya
FUNC ko_scan
    mov esi, ecx
    mov edi, edx
    mov [ko_slots], r8d
    mov [ko_sn], r9d
    mov dword [ko_cn], 0
.l:
    cmp esi, edi
    jae .r
    STMT rbx, esi
    inc esi
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_ASSIGN
    je .set
    cmp eax, SK_DECL
    je .set
    cmp eax, SK_IF
    jne .r
    mov edi, esi                    ; isinya belum tentu dijalanin
.set:
    cmp dword [rbx + S_NPARTS], 1
    jb .l
    jne .r
    mov eax, [rbx + S_PARTS]
    mov rcx, [g_roots]
    mov ecx, [rcx + rax * 4]
    call ko_seek
    test eax, eax
    jz .l
.r:
    mov eax, [ko_cn]
    ENDF
