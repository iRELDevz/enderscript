; loop yang tiap putarannya ngebalik satu array utuh:
;   for k in range(m):                     c = 0, d = 1
;     for i in range(n / 2):               for k in range(m):
;       t = a[i]                    ->       c = n + 1 - c, d = 0 - d
;       a[i] = a[n + 1 - i]                  s = s + a[c + d * (k % n + 1)]
;       a[n + 1 - i] = t                   if c isnot 0: a dibalik beneran, sekali
;     s = s + a[k % n + 1]
; dibalik dua kali = kayak semula. jadi cukup dicatet lagi kebalik apa engga: elemen ke-e tempatnya di e atau di
; n + 1 - e. kalo yang satu di luar array yang satunya juga, jadi error index-nya ga berubah.
;
; dikerjain di salinan statement punya fuse.asm, jadi fungsinya udah ditempel semua. syaratnya:
;   - pembaliknya langsung di badan loop luarnya (ga di dalem if), dan kena seluruh arraynya
;   - array itu di loop luarnya cuma disentuh satu-satu, ga ada loop lain yang ngelewatin
;   - variabel yang dipake pembaliknya ga dibaca lagi di luar

%define CM_MOST   4             ; array per daerah
%define CM_REVS   12            ; loop pembalik per daerah
%define CM_ENVS   8             ; variabel di badan pembaliknya
%define CM_LEAST  256           ; array yang lebih kecil dari ini dibiarin

%define CR_L      0             ; loop luarnya, arraynya, pembaliknya yang pertama, jadi apa engga
%define CR_X      4
%define CR_R      8
%define CR_OK     12
%define CR_SIZE   16

; isi variabel di badan pembalik
%define CV_NUM    1             ; k * i + angka
%define CV_WILD   2             ; sama, angkanya belum ketauan (lagi nyari daerah)
%define CV_ELEM   3             ; isi lama elemen i (1) atau n + 1 - i (-1)
%define CV_JUNK   4             ; ga kepake

BSS
cm_pool  resd 1                 ; variabel titipan: c, d per array. 0 = ga ada
cm_want  resd 1
cm_n     resd 1
cm_nr    resd 1
cm_tab   resd CM_MOST * CR_SIZE / 4
cm_rv    resd CM_REVS * 2       ; statementnya, punya catatan ke berapa
cm_on    resd 1                 ; bit per catatan: lagi di dalem loop luarnya
cm_x     resd 1                 ; array yang lagi diliat
cm_an    resd 1
cm_iv    resd 1
cm_r     resd 1                 ; pembaliknya, ujungnya
cm_re    resd 1
cm_ne    resd 1
cm_env   resd CM_ENVS * 4
cm_front resd 1                 ; elemen i sekarang isinya: 0 = belum diisi, selain itu kayak CV_ELEM
cm_back  resd 1
cm_cnt   resd 1
CODE

; ---- nyari

; node int ecx: eax = 1 angkanya pasti edx, 2 belum ketauan, 0 bukan angka tetap
cm_num:
    push rcx
    push rcx
    call fs_rng
    pop rcx
    pop rcx
    test eax, eax
    jz .hope
    xor eax, eax
    cmp edx, r8d
    jne .r
    inc eax
.r:
    ret
.hope:
    cmp dword [fs_hope], 0
    je .r
    mov eax, CV_WILD
    ret

; index eax, edx, r8d (hasil cm_val) -> eax = 1 elemen i, -1 elemen n + 1 - i, 0 bukan dua-duanya
cm_side:
    cmp eax, CV_NUM
    je .sure
    cmp eax, CV_WILD
    jne .no
    mov eax, edx
    cmp edx, 1
    je .r
    cmp edx, -1
    je .r
.no:
    xor eax, eax
.r:
    ret
.sure:
    cmp edx, 1
    jne .back
    test r8d, r8d
    jnz .no
    mov eax, 1
    ret
.back:
    cmp edx, -1
    jne .no
    mov ecx, [cm_an]
    inc ecx
    cmp r8d, ecx
    jne .no
    mov eax, -1
    ret

; isi node ecx di badan pembalik: eax = CV_* (0 = ga ketauan), edx, r8d
FUNC cm_val, 16
    PART rbx, ecx
    mov esi, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_EXPR
    jne .num
    movzx r12d, byte [rbx + V_NEG]
    cmp r12d, OP_ADD
    je .two
    cmp r12d, OP_SUB
    je .two
.num:
    cmp byte [rbx + V_TYPE], TY_INT
    jne .no
    mov ecx, esi
    call cm_num
    mov r8d, edx
    xor edx, edx
    jmp .r
.two:
    cmp byte [rbx + V_TYPE], TY_INT
    jne .no
    mov ecx, [rbx + V_DATA]
    call cm_val
    lea ecx, [eax - 1]
    cmp ecx, 1
    ja .no
    mov [L(0)], eax
    mov edi, edx
    mov r13d, r8d
    mov ecx, [rbx + V_DATA + 4]
    call cm_val
    lea ecx, [eax - 1]
    cmp ecx, 1
    ja .no
    cmp eax, [L(0)]
    jae .most
    mov eax, [L(0)]
.most:
    cmp r12d, OP_SUB
    jne .add
    neg edx
    neg r8d
.add:
    add edx, edi
    add r8d, r13d
    jmp .r
.var:
    mov ecx, [rbx + V_DATA]
    cmp ecx, [cm_iv]
    jne .env
    mov eax, CV_NUM
    mov edx, 1
    xor r8d, r8d
    jmp .r
.env:
    lea r9, [cm_env]
    mov eax, [cm_ne]
.e_l:
    test eax, eax
    jz .outer
    dec eax
    cmp [r9], ecx
    je .known
    add r9, 16
    jmp .e_l
.known:
    mov eax, [r9 + 4]
    mov edx, [r9 + 8]
    mov r8d, [r9 + 12]
    jmp .r
.outer:
    ; diisi di badannya juga tapi belum sampai: isinya dari putaran sebelumnya
    mov edx, [cm_r]
    mov r8d, [cm_re]
    call fs_set_in
    test eax, eax
    jz .num
.no:
    xor eax, eax
    jmp .r
.elem:
    mov eax, [rbx + V_DATA]
    cmp eax, [cm_x]
    jne .no
    mov ecx, [rbx + V_DATA + 4]
    call cm_val
    call cm_side
    test eax, eax
    jz .no
    mov edx, [cm_front]
    cmp eax, 1
    je .stored
    mov edx, [cm_back]
.stored:
    test edx, edx
    jnz .got
    mov edx, eax
.got:
    mov eax, CV_ELEM
.r:
    ENDF

; loop ecx ngebalik satu array utuh? eax = 1 kalo iya, arraynya di cm_x
FUNC cm_rev
    mov esi, ecx
    STMT rbx, ecx
    cmp dword [rbx + S_KIND], SK_FOR
    jne .no
    cmp dword [rbx + S_MODETOK], 0
    jne .no
    mov [cm_r], esi
    mov eax, [rbx + S_VAR]
    mov [cm_iv], eax
    mov edi, [rbx + S_PIECES]
    mov [cm_re], edi
    xor eax, eax
    mov [cm_ne], eax
    mov [cm_front], eax
    mov [cm_back], eax
    lea r12d, [esi + 1]
.find:
    cmp r12d, edi
    jae .no
    STMT rax, r12d
    inc r12d
    cmp word [rax + S_KIND], SK_ASET
    jne .find
    mov ecx, [rax + S_VAR]
    mov [cm_x], ecx
    VARP rax, ecx
    cmp word [rax + VR_TYPE], TY_STR
    je .no
    mov r13d, [rax + VR_ALEN]
    mov [cm_an], r13d
    cmp r13d, CM_LEAST
    jb .no
    ; tepat setengahnya. yang di tengah (n ganjil) tempatnya emang tetep
    mov eax, [rbx + S_PARTS]
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    call cm_num
    test eax, eax
    jz .no
    cmp eax, CV_WILD
    je .body
    shr r13d, 1
    cmp edx, r13d
    jne .no
.body:
    inc esi
.l:
    cmp esi, edi
    jae .done
    mov ecx, esi
    call calls_in
    test eax, eax
    jnz .no
    STMT rbx, esi
    inc esi
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_ASSIGN
    jbe .set
    cmp eax, SK_ASET
    jne .no
    mov eax, [rbx + S_VAR]
    cmp eax, [cm_x]
    jne .no
    cmp dword [rbx + S_NPARTS], 2
    jne .no
    mov eax, [rbx + S_PARTS]
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    mov r12d, [rdx + rax * 4 + 4]
    call cm_val
    call cm_side
    mov r13d, eax
    test eax, eax
    jz .no
    mov ecx, r12d
    call cm_val
    cmp eax, CV_ELEM
    jne .no
    cmp r13d, 1
    jne .back
    mov [cm_front], edx
    jmp .l
.back:
    mov [cm_back], edx
    jmp .l
.set:
    mov r12d, [rbx + S_VAR]
    cmp r12d, [cm_iv]
    je .no
    mov eax, CV_JUNK
    cmp dword [rbx + S_NPARTS], 0
    je .put
    cmp dword [rbx + S_NPARTS], 1
    jne .no
    mov eax, [rbx + S_PARTS]
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    call cm_val
    test eax, eax
    jz .no
    ; jenisnya sama, jadi ga ada yang berubah pas disalin
    mov r9d, TY_INT
    cmp eax, CV_ELEM
    jb .type
    ja .no
    VARP rcx, [cm_x]
    movzx r9d, word [rcx + VR_TYPE]
.type:
    VARP rcx, r12d
    movzx ecx, word [rcx + VR_TYPE]
    cmp ecx, r9d
    jne .no
.put:
    lea r9, [cm_env]
    mov ecx, [cm_ne]
.p_l:
    test ecx, ecx
    jz .p_new
    dec ecx
    cmp [r9], r12d
    je .p_set
    add r9, 16
    jmp .p_l
.p_new:
    cmp dword [cm_ne], CM_ENVS
    jae .no
    inc dword [cm_ne]
    mov [r9], r12d
.p_set:
    mov [r9 + 4], eax
    mov [r9 + 8], edx
    mov [r9 + 12], r8d
    jmp .l
.done:
    cmp dword [cm_front], -1
    jne .no
    cmp dword [cm_back], 1
    jne .no
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; pembalik edx di badan loop ecx dicatet. eax = 0 kalo ga muat
cm_add:
    mov eax, [cm_nr]
    cmp eax, CM_REVS
    jae .no
    xor r8d, r8d
    lea r9, [cm_tab]
.l:
    cmp r8d, [cm_n]
    jae .new
    cmp [r9 + CR_L], ecx
    jne .n
    mov r10d, [cm_x]
    cmp [r9 + CR_X], r10d
    je .have
.n:
    add r9, CR_SIZE
    inc r8d
    jmp .l
.new:
    cmp r8d, CM_MOST
    jae .no
    inc dword [cm_n]
    mov [r9 + CR_L], ecx
    mov r10d, [cm_x]
    mov [r9 + CR_X], r10d
    mov [r9 + CR_R], edx
    mov dword [r9 + CR_OK], 1
.have:
    inc dword [cm_nr]
    lea r9, [cm_rv]
    mov [r9 + rax * 8], edx
    mov [r9 + rax * 8 + 4], r8d
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; semua pembalik di statement ecx sampai edx. r8d = loop yang badannya ini, 0 = belum tentu jalan tiap putaran
FUNC cm_look
    mov esi, ecx
    mov edi, edx
    mov r12d, r8d
.l:
    cmp esi, edi
    jae .r
    STMT rbx, esi
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_FOR
    je .for
    cmp eax, SK_LOOPS
    je .loops
    cmp eax, SK_IF
    je .branch
    cmp eax, SK_ELSE
    je .branch
    cmp eax, SK_DEF
    je .branch
    inc esi
    jmp .l
.branch:
    xor r8d, r8d
    lea ecx, [esi + 1]
.in:
    mov edx, [rbx + S_PIECES]
    call cm_look
.skip:
    mov esi, [rbx + S_PIECES]
    jmp .l
.for:
    test r12d, r12d
    jz .for_in
    mov ecx, esi
    call cm_rev
    test eax, eax
    jz .for_in
    mov ecx, r12d
    mov edx, esi
    call cm_add
    test eax, eax
    jnz .skip
.for_in:
    mov r8d, esi
    lea ecx, [esi + 1]
    jmp .in
.loops:
    mov r8d, esi
    lea ecx, [esi + 1]
    cmp ecx, [rbx + S_PIECES]
    jae .skip
    ; while: badannya di dalem if yang kalo salah keluar loop
    STMT rax, ecx
    cmp word [rax + S_KIND], SK_IF
    jne .in
    cmp word [rax + S_MODE], 0
    je .in
    mov edx, [rax + S_PIECES]
    cmp edx, [rbx + S_PIECES]
    jne .in
    inc ecx
    jmp .in
.r:
    ENDF

; node ecx: tiap elemen array cm_x yang dibaca ditambahin ke cm_cnt
cm_uses:
    push rbx
    push rbx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_EXPR
    jb .r
    je .op
    cmp eax, VK_AND
    ja .r
.two:
    mov ecx, [rbx + V_DATA]
    call cm_uses
.right:
    mov ecx, [rbx + V_DATA + 4]
    call cm_uses
    jmp .r
.op:
    cmp byte [rbx + V_NEG], OP_NEG
    jne .two
    mov ecx, [rbx + V_DATA]
    call cm_uses
    jmp .r
.elem:
    mov eax, [rbx + V_DATA]
    cmp eax, [cm_x]
    jne .right
    inc dword [cm_cnt]
    jmp .right
.r:
    pop rbx
    pop rbx
    ret

; statement ecx itu pembalik punya catatan edx (-1 = catatan mana aja yang jadi)? eax = 1 + catatannya, 0 = bukan
cm_is:
    mov r9d, [cm_nr]
    lea r8, [cm_rv]
.l:
    test r9d, r9d
    jz .no
    dec r9d
    cmp [r8 + r9 * 8], ecx
    jne .l
    mov eax, [r8 + r9 * 8 + 4]
    cmp edx, -1
    je .any
    cmp eax, edx
    jne .l
    inc eax
    ret
.any:
    mov r10d, eax
    shl r10, 4
    lea rdx, [cm_tab]
    cmp dword [rdx + r10 + CR_OK], 0
    je .no
    inc eax
    ret
.no:
    xor eax, eax
    ret

; isi variabel ecx ga dibaca lagi sesudah statement edx sama sesudah statement r8d? eax = 1 kalo iya
cm_dead:
    push rbx
    push rsi
    push rsi
    mov ebx, ecx
    mov esi, r8d
    xor r8d, r8d
    call lv_live
    jnz .no
    mov ecx, ebx
    mov edx, esi
    xor r8d, r8d
    call lv_live
    jnz .no
    mov eax, 1
.r:
    pop rsi
    pop rsi
    pop rbx
    ret
.no:
    xor eax, eax
    jmp .r

; catatan ecx beneran boleh? eax = 1 kalo iya
FUNC cm_good, 16
    mov r14d, ecx
    lea r15, [cm_tab]
    shl rcx, 4
    add r15, rcx
    mov eax, [r15 + CR_X]
    mov [cm_x], eax
    mov esi, [r15 + CR_L]
    STMT rbx, esi
    mov edi, [rbx + S_PIECES]
    inc esi
    xor r12d, r12d                  ; sebelum ini masih di dalem loop lain
    xor r13d, r13d                  ; berapa kali elemennya disentuh
.l:
    cmp esi, edi
    jae .walked
    mov ecx, esi
    mov edx, r14d
    call cm_is
    STMT rbx, esi
    test eax, eax
    jz .look
    mov esi, [rbx + S_PIECES]
    jmp .l
.look:
    mov ecx, esi
    call calls_in
    test eax, eax
    jnz .no
    mov dword [cm_cnt], 0
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_ELSE
    je .n
    cmp eax, SK_BREAK
    je .jump
    cmp eax, SK_CONTINUE
    je .jump
    cmp eax, SK_OUT
    je .out
    cmp eax, SK_LOOPS
    jbe .roots
    cmp eax, SK_ASET
    je .own
    cmp eax, SK_ADECL
    jne .no
    ; ini disalin apa adanya
    call .count
    mov eax, [rbx + S_VAR]
    cmp eax, [cm_x]
    je .no
    cmp dword [cm_cnt], 0
    jne .no
    jmp .n
.own:
    mov eax, [rbx + S_VAR]
    cmp eax, [cm_x]
    jne .roots
    inc dword [cm_cnt]
.roots:
    call .count
    mov eax, [cm_cnt]
    test eax, eax
    jz .block
    cmp esi, r12d
    jb .no
    cmp dword [rbx + S_NPARTS], 4
    ja .no
    add r13d, eax
.block:
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_FOR
    je .deep
    cmp eax, SK_LOOPS
    jne .n
.deep:
    mov eax, [rbx + S_PIECES]
    cmp eax, r12d
    jbe .n
    mov r12d, eax
.n:
    inc esi
    jmp .l
.jump:
    ; cuma boleh keluar sampai loop luarnya
    cmp word [rbx + S_MODE], 0
    jne .no
    mov eax, [rbx + S_VAR]
    cmp eax, [r15 + CR_L]
    jb .no
    jmp .n
.out:
    xor r8d, r8d
.piece:
    cmp r8d, [rbx + S_NPIECES]
    jae .printed
    mov eax, [rbx + S_PIECES]
    add eax, r8d
    inc r8d
    shl rax, 4
    add rax, [g_pieces]
    mov ecx, [rax + P_A]
    mov edx, [rax + P_KIND]
    cmp edx, PK_TEXT
    je .piece
    cmp edx, PK_EXPR
    jae .p_node
    cmp ecx, [cm_x]
    je .no
    jmp .piece
.p_node:
    mov [L(0)], r8d
    call cm_uses
    mov r8d, [L(0)]
    jmp .piece
.printed:
    cmp dword [cm_cnt], 0
    jne .no
    jmp .n

.walked:
    ; tiap sentuhan jadi nambah dikit, jadi jangan sampai lebih mahal dari ngebaliknya
    VARP rax, [cm_x]
    shl r13d, 5
    cmp r13d, [rax + VR_ALEN]
    ja .no
    cmp dword [fs_hope], 0
    jne .yes
    ; pembaliknya pindah ke sesudah loop luarnya: variabelnya ga boleh ada yang dibaca lagi
    xor r12d, r12d
.rev:
    cmp r12d, [cm_nr]
    jae .yes
    lea rax, [cm_rv]
    mov esi, [rax + r12 * 8]
    mov ecx, [rax + r12 * 8 + 4]
    inc r12d
    cmp ecx, r14d
    jne .rev
    STMT rbx, esi
    mov edi, [rbx + S_PIECES]
    mov r13d, esi
.dead:
    cmp r13d, edi
    jae .rev
    STMT rbx, r13d
    inc r13d
    cmp word [rbx + S_KIND], SK_ASET
    je .dead
    mov ecx, [rbx + S_VAR]
    mov edx, esi
    mov r8d, [r15 + CR_L]
    call cm_dead
    test eax, eax
    jnz .dead
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF
; semua akar statement rbx
.count:
    push rsi
    push rsi
    xor esi, esi
.c_l:
    cmp esi, [rbx + S_NPARTS]
    jae .c_r
    mov eax, [rbx + S_PARTS]
    add eax, esi
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    call cm_uses
    inc esi
    jmp .c_l
.c_r:
    pop rsi
    pop rsi
    ret

; salinan fs_cf..fs_ct: eax = berapa array yang cukup dicatet
FUNC cm_find
    xor eax, eax
    mov [cm_n], eax
    mov [cm_nr], eax
    mov [fs_nenv], eax
    mov ecx, [fs_cf]
    mov edx, [fs_ct]
    xor r8d, r8d
    call cm_look
    xor esi, esi
    xor edi, edi
.l:
    cmp esi, [cm_n]
    jae .r
    mov ecx, esi
    call cm_good
    add edi, eax
    mov ecx, esi
    shl rcx, 4
    lea rdx, [cm_tab]
    mov [rdx + rcx + CR_OK], eax
    inc esi
    jmp .l
.r:
    mov eax, edi
    ENDF

; ada daerah yang kena: variabel titipannya dibikin
cm_room:
    cmp dword [cm_want], 0
    je .r
    mov ecx, dword [g_nvars]
    lea r8d, [ecx + CM_MOST * 2]
    cmp r8d, [fs_vlim]
    ja .r
    mov dword [g_nvars], r8d
    mov [cm_pool], ecx
.l:
    VARP rdx, ecx
    ZERO8 rdx
    ZERO8 rdx + 8
    ZERO8 rdx + 16
    ZERO8 rdx + 24
    mov word [rdx + VR_TYPE], TY_INT
    inc ecx
    cmp ecx, r8d
    jb .l
.r:
    ret

; ---- nulis salinannya

; catatan ecx: c = n + 1 - c, d = 0 - d (edx = 0), atau c = 0, d = 1 (edx = 1)
FUNC cm_flip
    mov edi, edx
    lea esi, [ecx * 2]
    add esi, [cm_pool]
    shl rcx, 4
    lea rax, [cm_tab]
    VARP rbx, [rax + rcx + CR_X]
    mov ebx, [rbx + VR_ALEN]
    inc ebx
    test edi, edi
    jz .c
    xor ebx, ebx
.c:
    mov ecx, ebx
    call .side
    inc esi
    mov ecx, edi
    call .side
    ENDF
; variabel esi = ecx, atau ecx dikurang isinya
.side:
    call fj_int
    test edi, edi
    jnz .set
    push rax
    push rax
    mov ecx, esi
    call fs_vnode
    pop rcx
    pop rcx
    mov edx, eax
    mov r8d, OP_SUB
    call fj_two
.set:
    mov ecx, esi
    mov edx, eax
    jmp fj_set

; index edx (node) array ecx -> eax: ditambahin catetannya kalo lagi di dalem loop luarnya
FUNC cm_wrap
    mov edi, edx
    xor esi, esi
    mov ebx, [cm_on]
    lea rdx, [cm_tab]
.l:
    test ebx, ebx
    jz .none
    test ebx, 1
    jz .n
    cmp [rdx + CR_X], ecx
    je .found
.n:
    shr ebx, 1
    add rdx, CR_SIZE
    inc esi
    jmp .l
.none:
    mov eax, edi
    jmp .r
.found:
    add esi, esi
    add esi, [cm_pool]
    lea ecx, [esi + 1]
    call fs_vnode
    mov ecx, eax
    mov edx, edi
    mov r8d, OP_MUL
    call fj_two
    mov edi, eax
    mov ecx, esi
    call fs_vnode
    mov ecx, eax
    mov edx, edi
    mov r8d, OP_ADD
    call fj_two
.r:
    ENDF

; satu statement ecx disalin (isi bloknya belum) -> eax = nomor barunya
FUNC cm_stmt, 16
    mov esi, ecx
    cmp dword [cm_on], 0
    je .raw
    STMT rbx, ecx
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_OUT
    je .raw
    cmp eax, SK_ASET
    je .nodes
    cmp eax, SK_LOOPS
    ja .raw
.nodes:
    mov r12d, [rbx + S_NPARTS]
    cmp r12d, 4
    ja .raw
    xor edi, edi
.node:
    cmp edi, r12d
    jae .rooted
    mov eax, [rbx + S_PARTS]
    add eax, edi
    mov rdx, [g_roots]
    mov ecx, [rdx + rax * 4]
    call fs_node
    test edi, edi
    jnz .got
    cmp word [rbx + S_KIND], SK_ASET
    jne .got
    mov ecx, [rbx + S_VAR]
    mov edx, eax
    call cm_wrap
.got:
    lea rdx, [L(0)]
    mov [rdx + rdi * 4], eax
    inc edi
    jmp .node
.rooted:
    mov r13d, dword [g_nroots]
    xor edi, edi
.root:
    cmp edi, r12d
    jae .same
    lea rdx, [L(0)]
    mov ecx, [rdx + rdi * 4]
    call fs_root
    inc edi
    jmp .root
.same:
    mov ecx, esi
    call fs_same
    mov [rdx + S_PARTS], r13d
    jmp .r
.raw:
    mov ecx, esi
    call fs_same
.r:
    ENDF

; if c isnot 0: pembalik punya catatan ecx
FUNC cm_end
    mov ebx, ecx
    lea ecx, [ebx * 2]
    add ecx, [cm_pool]
    call fs_vnode
    mov esi, eax
    xor ecx, ecx
    call fj_int
    mov ecx, esi
    mov edx, eax
    mov r8d, OP_SUB
    call fj_two
    mov dword [rdx], VK_CMP | CMP_ISNOT << 8 | TY_BOOL << 16
    mov ecx, eax
    call fs_root
    mov edi, eax
    call fs_new
    mov r12d, eax
    mov word [rdx + S_KIND], SK_IF
    mov ecx, [fs_tok]
    mov [rdx + S_TOK], ecx
    mov [rdx + S_PARTS], edi
    mov dword [rdx + S_NPARTS], 1
    shl rbx, 4
    lea rax, [cm_tab]
    mov esi, [rax + rbx + CR_R]
    STMT rbx, esi
    mov edi, [rbx + S_PIECES]
    mov r13d, [fs_top]
.l:
    cmp esi, edi
    jae .r
    mov ecx, esi
    call fs_same
    inc esi
    jmp .l
.r:
    mov eax, [fs_top]
    STMT rdx, r13d
    mov [rdx + S_PIECES], eax
    STMT rdx, r12d
    mov [rdx + S_PIECES], eax
    ENDF

; statement ecx sampai edx disalin
FUNC cm_copy
    mov esi, ecx
    mov edi, edx
.l:
    cmp esi, edi
    jae .r
    cmp dword [fs_fail], 0
    jne .r
    STMT rbx, esi
    mov eax, [rbx + S_TOK]
    mov [fs_tok], eax
    mov ecx, esi
    mov edx, -1
    call cm_is
    test eax, eax
    jz .plain
    lea ecx, [eax - 1]
    xor edx, edx
    call cm_flip
    mov esi, [rbx + S_PIECES]
    jmp .l
.plain:
    ; catatan yang loop luarnya di sini
    xor r14d, r14d
    mov r13d, [cm_n]
.own:
    dec r13d
    js .owned
    mov ecx, r13d
    shl rcx, 4
    lea rax, [cm_tab]
    add rax, rcx
    add r14d, r14d
    cmp dword [rax + CR_OK], 0
    je .own
    cmp [rax + CR_L], esi
    jne .own
    inc r14d
    mov ecx, r13d
    mov edx, 1
    call cm_flip
    jmp .own
.owned:
    mov ecx, esi
    call cm_stmt
    mov r12d, eax
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_IF
    je .block
    cmp eax, SK_ELSE
    je .block
    cmp eax, SK_FOR
    je .block
    cmp eax, SK_LOOPS
    je .block
    cmp eax, SK_DEF
    je .block
    inc esi
    jmp .l
.block:
    mov r13d, [cm_on]
    mov eax, r13d
    or eax, r14d
    mov [cm_on], eax
    lea ecx, [esi + 1]
    mov edx, [rbx + S_PIECES]
    call cm_copy
    mov [cm_on], r13d
    STMT rdx, r12d
    mov eax, [fs_top]
    mov [rdx + S_PIECES], eax
    mov eax, [rbx + S_TOK]
    mov [fs_tok], eax
    xor r13d, r13d
.end:
    test r14d, r14d
    jz .ended
    test r14d, 1
    jz .end_n
    mov ecx, r13d
    call cm_end
.end_n:
    shr r14d, 1
    inc r13d
    jmp .end
.ended:
    mov esi, [rbx + S_PIECES]
    jmp .l
.r:
    ENDF

; salinan fs_cf..fs_ct mau ditimbang: yang bisa dicatet doang ditulis ulang dulu. eax = 1 kalo ada
FUNC cm_go, 16
    cmp dword [cm_pool], 0
    je .no
    ; lv_live liatnya program yang lagi dibangun
    mov ecx, [fs_cf]
    call fs_enter
    mov r12d, [b_fn]
    mov ebx, [fs_fn]
    mov [b_fn], ebx
    test ebx, ebx
    jz .find
    dec ebx
    FNP rbx, ebx
    mov r13d, [rbx + FN_STMT]
    mov eax, [fs_cf]
    mov [rbx + FN_STMT], eax
.find:
    call cm_find
    mov edi, eax
    mov [b_fn], r12d
    test ebx, ebx
    jz .found
    mov [rbx + FN_STMT], r13d
.found:
    call fs_leave
    test edi, edi
    jz .no
    mov eax, dword [g_nparts]
    mov [L(0)], eax
    mov eax, dword [g_nroots]
    mov [L(4)], eax
    lea rdx, [fs_sb]
    mov eax, [rdx]
    mov [fs_top], eax
    mov [fs_nf], eax
    add eax, FS_SIZE
    mov [fs_lim], eax
    xor eax, eax
    mov [fs_fail], eax
    mov [fj_c], eax
    mov [fj_m], eax
    mov [fj_rp], eax
    mov [fs_vlo], eax
    mov [fs_vhi], eax
    mov [fs_nsn], eax
    mov [cm_on], eax
    mov ecx, [fs_cf]
    mov edx, [fs_ct]
    call cm_copy
    mov eax, [fs_top]
    mov [fs_nu], eax
    cmp dword [fs_fail], 0
    jne .undo
    call fs_seal
    cmp dword [fs_fail], 0
    jne .undo
    mov eax, [fs_nf]
    mov [fs_cf], eax
    mov eax, [fs_nu]
    mov [fs_ct], eax
    mov dword [fs_nsn], 0
    mov eax, 1
    jmp .r
.undo:
    mov dword [fs_fail], 0
    call fs_unsee
    mov eax, [L(0)]
    mov dword [g_nparts], eax
    mov eax, [L(4)]
    mov dword [g_nroots], eax
.no:
    xor eax, eax
.r:
    ENDF
