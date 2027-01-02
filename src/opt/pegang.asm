; elemen array yang itu-itu lagi selama loop dalam dipegang sebagai variabel, ditulisnya sekali sesudah loop:
;   for j in range(i + 1, n):            t = v[i]
;     v[i] += d              ->          for j in range(i + 1, n):
;     v[j] -= d                            t += d, v[j] -= d
;                                        v[i] = t
; buat optimizer jadinya jumlah biasa, jadi loopnya bisa simd. syaratnya index-nya ga berubah, pasti di dalam array, dan
; yang lain ke array itu pasti elemen lain. yang terakhir ini baru ketauan pas badannya dibangun: kalo ternyata ga
; jelas, loopnya ditandain terus unitnya dibangun ulang

BSS
hd_v0   resd 1                  ; variabel bayangannya: HD_MAX pecahan, terus HD_MAX int. 0 = belum ada
hd_n    resd 1                  ; yang lagi dipegang
hd_cn   resd 1                  ; calon dari loop yang barusan dilihat
hd_bad  resd 1                  ; 1 = ada yang ga jelas
hd_arr  resd HD_MAX             ; arraynya
hd_idx  resd HD_MAX             ; node indexnya
hd_var  resd HD_MAX             ; variabel bayangannya
hd_back resd 1                  ; node terakhir sebelum loopnya
CODE

; variabel bayangannya dibikin sekali di awal
FUNC hd_vars
    mov edx, dword [g_nvars]
    mov [hd_v0], edx
    shl edx, 5
    lea r8d, [edx + (HD_MAX * 2 + 1) * VR_SIZE]
    lea rcx, [g_vars]
    call rc_grow
    xor esi, esi
.l:
    mov eax, dword [g_nvars]
    inc dword [g_nvars]
    VARP rdx, eax
    ZERO8 rdx
    ZERO8 rdx + 8
    ZERO8 rdx + 16
    ZERO8 rdx + 24
    mov byte [rdx + VR_OURS], 2
    mov word [rdx + VR_TYPE], TY_FLOAT
    cmp esi, HD_MAX
    jb .n
    mov word [rdx + VR_TYPE], TY_INT
.n:
    inc esi
    cmp esi, HD_MAX * 2
    jb .l
    ENDF

; variabel ecx itu bayangan? z kalo iya
hd_is:
    push rcx
    sub ecx, [hd_v0]
    cmp ecx, HD_MAX * 2
    pop rcx
    jae .no
    cmp eax, eax
    ret
.no:
    test rsp, rsp
    ret

; loop bl_stmt: entri keputusannya -> rax, 0 = tabelnya penuh. PT_LO 2 = ga bisa
hd_at:
    mov eax, [bl_path]
    push rax
    push rax
    imul eax, eax, 0x9E3779B1
    add eax, 0x4F1BBCDC
    mov [bl_path], eax
    mov ecx, [bl_stmt]
    mov edx, -1
    call pt_get
    pop rcx
    pop rcx
    mov [bl_path], ecx
    ret

; badan loop statement ecx..edx, yang diisinya r8d (banyaknya r9d), variabel for-nya ko_var: calonnya masuk tabel.
; eax = banyaknya
FUNC hd_scan
    mov esi, ecx
    mov edi, edx
    mov [ko_slots], r8d
    mov [ko_sn], r9d
    mov dword [hd_cn], 0
    mov ecx, esi
    mov edx, edi
    call has_leave
    jnz .none
    mov r12d, esi
    ; cuma loop paling dalam yang ga manggil apa-apa
.look:
    cmp r12d, edi
    jae .looked
    STMT rbx, r12d
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_FOR
    je .none
    cmp eax, SK_LOOPS
    je .none
    cmp eax, SK_INPUT
    je .none
    cmp eax, SK_CALL
    jae .none
    mov ecx, r12d
    call calls_in
    test eax, eax
    jnz .none
    inc r12d
    jmp .look
.looked:
    cmp esi, edi
    jae .r
    STMT rbx, esi
    inc esi
    cmp word [rbx + S_KIND], SK_ASET
    jne .looked
    mov r13d, [rbx + S_VAR]
    VARP rax, r13d
    xor r14d, r14d
    cmp word [rax + VR_TYPE], TY_FLOAT
    je .type
    mov r14d, HD_MAX
    cmp word [rax + VR_TYPE], TY_INT
    jne .looked
.type:
    mov eax, [rbx + S_PARTS]
    mov rcx, [g_roots]
    mov r15d, [rcx + rax * 4]
    mov ecx, r15d
    call ko_fixed
    test eax, eax
    jz .looked
    mov ecx, r15d
    call b_expr
    mov r15d, eax
    ND rcx, eax
    VARP rdx, r13d
    cmp dword [rcx + N_LO], 1
    jl .looked
    mov ecx, [rcx + N_HI]
    cmp ecx, [rdx + VR_ALEN]
    jg .looked
    ; udah ada, atau bisa jadi elemen yang sama kayak yang udah ada?
    xor r12d, r12d
.same:
    cmp r12d, [hd_cn]
    jae .new
    lea rax, [hd_arr]
    cmp [rax + r12 * 4], r13d
    jne .next
    lea rax, [hd_idx]
    mov r8d, [rax + r12 * 4]
    xor r9d, r9d
    xor edx, edx
    mov ecx, r15d
    call ix_apart
    test eax, eax
    jz .looked
.next:
    inc r12d
    jmp .same
.new:
    lea rax, [hd_arr]
    mov [rax + r12 * 4], r13d
    lea rax, [hd_idx]
    mov [rax + r12 * 4], r15d
    add r14d, r12d
    add r14d, [hd_v0]
    lea rax, [hd_var]
    mov [rax + r12 * 4], r14d
    inc r12d
    mov [hd_cn], r12d
    cmp r12d, HD_MAX
    jb .looked
    jmp .r
.none:
    mov dword [hd_cn], 0
.r:
    mov eax, [hd_cn]
    ENDF

; calonnya mulai dipegang: isinya dibaca di sini
FUNC hd_open
    xor esi, esi
.l:
    lea rax, [hd_idx]
    mov ecx, [rax + rsi * 4]
    lea rax, [hd_arr]
    mov edx, [rax + rsi * 4]
    MK O_LOAD, ecx, 0, edx
    lea rcx, [hd_var]
    mov ecx, [rcx + rsi * 4]
    mov rdx, [cur]
    mov [rdx + rcx * 4], eax
    inc esi
    cmp esi, [hd_cn]
    jb .l
    mov [hd_n], esi
    mov dword [hd_bad], 0
    ND rax, [ins_at]
    mov eax, [rax + N_PREV]
    mov [hd_back], eax
    ENDF

; loopnya udah dibangun: dicek lagi, terus ditulis
FUNC hd_shut
    mov edi, [hd_back]
.scan:
    ND rbx, edi
    mov edi, [rbx + N_NEXT]
    cmp edi, [ins_at]
    je .scanned
    ND rbx, edi
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_LOAD
    je .mem
    cmp eax, O_STORE
    je .mem
    cmp eax, O_FILL
    je .any
    cmp eax, O_STREQ
    je .any
    cmp eax, O_INPUT
    jne .scan
    ; partisi: arraynya di d
    mov ecx, [rbx + N_D]
    jmp .whole
.any:
    mov ecx, [rbx + N_C]
.whole:
    xor esi, esi
.w_l:
    lea rax, [hd_arr]
    cmp [rax + rsi * 4], ecx
    je .bad
    inc esi
    cmp esi, [hd_n]
    jb .w_l
    jmp .scan
.mem:
    mov ecx, [rbx + N_A]
    mov edx, [rbx + N_D]
    mov r8d, [rbx + N_C]
    call hd_find
    cmp eax, -1
    je .scan
.bad:
    mov dword [hd_bad], 1
.scanned:
    mov esi, [hd_n]
    mov dword [hd_n], 0
    cmp dword [hd_bad], 0
    je .put
    call hd_at
    test rax, rax
    jz .put
    mov dword [rax + PT_LO], 2
    mov dword [rax + PT_CNT], 1
    mov dword [pl_new], 1
.put:
    dec esi
    js .r
    lea rax, [hd_var]
    mov ecx, [rax + rsi * 4]
    mov rdx, [cur]
    lea rdx, [rdx + rcx * 4]
    mov ebx, [rdx]
    mov dword [rdx], 0
    cmp dword [dead], 0
    jne .put
    lea rax, [hd_idx]
    mov ecx, [rax + rsi * 4]
    lea rax, [hd_arr]
    mov r8d, [rax + rsi * 4]
    mov edx, ebx
    call mk_store
    jmp .put
.r:
    ENDF

; elemen ecx + edx dari array r8d lagi dipegang? eax = yang keberapa, -1 = elemen lain. yang ga jelas: hd_bad = 1
FUNC hd_find
    mov esi, ecx
    mov edi, edx
    mov r12d, r8d
    xor ebx, ebx
.l:
    lea rax, [hd_arr]
    cmp [rax + rbx * 4], r12d
    jne .n
    mov ecx, esi
    mov edx, edi
    lea rax, [hd_idx]
    mov r8d, [rax + rbx * 4]
    xor r9d, r9d
    call ix_apart
    test eax, eax
    jnz .n
    mov eax, ebx
    cmp dword [ix_eq], 0
    jne .r
    mov dword [hd_bad], 1
.n:
    inc ebx
    cmp ebx, [hd_n]
    jb .l
    mov eax, -1
.r:
    ENDF

; baca elemen ecx + edx dari array r8d -> eax = nilainya kalo lagi dipegang, 0 = baca biasa
FUNC hd_load
    mov esi, r8d
    call hd_find
    cmp eax, -1
    je .no
    lea rcx, [hd_var]
    mov ecx, [rcx + rax * 4]
    mov rdx, [cur]
    mov ecx, [rdx + rcx * 4]
    mov eax, ecx
    VARP rdx, esi
    cmp word [rdx + VR_TYPE], TY_INT
    jne .r
    mov rax, [av_range]
    mov edx, [rax + rsi * 8]
    mov r8d, [rax + rsi * 8 + 4]
    call mk_pi_range
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; simpan edx ke elemen ecx array r8d: eax = 1 kalo lagi dipegang, jadi cukup dicatet
FUNC hd_store
    mov esi, edx
    xor edx, edx
    call hd_find
    cmp eax, -1
    je .no
    lea rcx, [hd_var]
    mov ecx, [rcx + rax * 4]
    mov rdx, [cur]
    mov [rdx + rcx * 4], esi
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; statement rsi (SK_ASET) di scan_mod: yang keisi variabel bayangannya juga. ecx = yang keberapa (dari hd_n - 1 turun)
; -> ecx = variabelnya, -1 = ga ada lagi, edx = lanjutannya
hd_slot:
    lea rax, [hd_arr]
    mov r8d, [rsi + S_VAR]
.l:
    dec ecx
    js .none
    cmp [rax + rcx * 4], r8d
    jne .l
    mov edx, ecx
    lea rax, [hd_var]
    mov ecx, [rax + rcx * 4]
    ret
.none:
    mov ecx, -1
    ret
