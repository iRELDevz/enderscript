; ---- kode luar (asm>>). modalnya dipindah ke tempat yang biasa dipake compiler c, terus dipanggil pake
; stack yang asli (sp). semua register yang dijaga pemanggil kita disimpen di sini, jadi kode luarnya bebas
; make register apa aja kecuali x18

RODATA
xt_save db 0, 1, 2, 3, 4, 5, 6, 7, 12, 13, 14, 15, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30
XT_SAVES equ $ - xt_save
CODE_AFTER_RODATA

BSS
xe_int  resd 1                  ; modal register yang udah kepake: angka, pecahan
xe_flt  resd 1
xe_var  resd 1                  ; variabel modal yang lagi dikirim
CODE

; yang dikerjain di awal program: jam sama socketnya disiapin, isi awal data punya kode luar disalin ke
; tempatnya
FUNC c_data
    test dword [g_net], 1
    jz .copy
    lea rcx, [nw_start]
    mov eax, 0x94000000
    call c_rel
%ifdef OS_WINDOWS
    test dword [g_net], 2
    jz .copy
    lea rcx, [nw_up]
    mov eax, 0x94000000
    call c_rel
%endif
.copy:
    cmp dword [xt_ninit], 0
    je .r
    mov ecx, 10
    mov edx, [xt_cva]
    add edx, [xt_init]
    call adr_to
    mov ecx, 9
    mov edx, [xt_dva]
    call adr_to
    mov ecx, 11
    mov edx, [xt_ninit]
    add edx, 7
    and edx, -8
    call mov_ri
    mov eax, 0xF840854C             ; ldr x12, [x10], 8
    call o4
    mov eax, 0xF800852C             ; str x12, [x9], 8
    call o4
    mov eax, 0x7100216B             ; subs w11, w11, 8
    call o4
    mov eax, 0x54FFFFA1             ; b.ne
    call o4
.r:
    ENDF

; semua register di xt_save disimpen (eax = stp) atau dibalikin (ldp)
FUNC xe_regs
    mov ebx, eax
    xor esi, esi
.l:
    lea rdx, [xt_save]
    movzx eax, byte [rdx + rsi]
    movzx ecx, byte [rdx + rsi + 1]
    shl ecx, 10
    or eax, ecx
    mov ecx, esi
    shl ecx, 15
    or eax, ecx
    or eax, ebx
    call o4
    add esi, 2
    cmp esi, XT_SAVES
    jb .l
    ENDF

; variabel xe_var itu modal angka ke berapa punya fungsi rbx -> eax (ga ada = banyaknya). tiga yang pertama
; lewat register
xe_which:
    mov ecx, [xe_var]
    mov edx, [rbx + FN_PAR]
    shl rdx, 4
    add rdx, [g_pars]
    mov r8d, [rbx + FN_NPAR]
    xor eax, eax
.w:
    test r8d, r8d
    jz .r
    dec r8d
    mov r9d, [rdx + PR_TYPE]
    mov r10d, [rdx + PR_VAR]
    add rdx, PR_SIZE
    cmp r9d, TY_STR
    je .w
    cmp r9d, TY_FLOAT
    je .w
    cmp r10d, ecx
    je .r
    inc eax
    jmp .w
.r:
    ret

; fungsi bawaan (rbx, r12 = sambungannya): modalnya ke nw_arg, terus dipanggil
FUNC xe_inner
    mov edi, S_RVA + S_NET          ; nw_arg
    xor esi, esi
.arg:
    cmp esi, [r12 + XT_N]
    jae .call
    mov ecx, [r12 + rsi * 4 + XT_ARG]
    mov [xe_var], ecx
    inc esi
    VARP rax, ecx
    cmp word [rax + VR_TYPE], TY_STR
    je .str
    call xe_which
    mov r13d, X17
    cmp eax, FPAR_MAX
    jae .mem
    lea rcx, [fpar_regs]
    movzx r13d, byte [rcx + rax]
    jmp .put
.mem:
    mov ecx, [xe_var]
    call var_va
    mov edx, eax
    mov ecx, X17
    mov eax, LDR_W
    mov r8d, 2
    call mem_abs
.put:
    mov ecx, r13d
    mov edx, edi
    mov eax, STR_W
    mov r8d, 2
    call mem_abs
    add edi, 8
    jmp .arg
.str:
    mov ecx, [xe_var]
    call var_va
    mov r14d, eax
    mov edx, eax
    mov ecx, X17
    mov eax, 0xF9400000             ; ldr x
    mov r8d, 3
    call mem_abs
    mov ecx, X17
    mov edx, edi
    mov eax, 0xF9000000             ; str x
    mov r8d, 3
    call mem_abs
    add edi, 8
    lea edx, [r14 + TX_LEN]
    mov ecx, X17
    mov eax, 0x79400000             ; ldrh w
    mov r8d, 1
    call mem_abs
    mov r13d, X17
    jmp .put
.call:
    lea rcx, [tp_start]
    mov eax, [r12 + XT_VAL]
    add rcx, rax
    mov eax, 0x94000000
    call c_rel
    mov eax, 0x2A0903E0             ; mov w0, w9
    call o4
    ENDF

; badan fungsi rcx: panggilan ke kode luarnya
FUNC c_ext
    mov rbx, rcx
    mov eax, [rbx + FN_EXT]
    dec eax
    XTP r12, eax
    xor eax, eax
    mov [fl_node], eax
    mov [xe_int], eax
    mov [xe_flt], eax
    mov eax, 0xD10003FF | (XT_SAVES * 8 << 10)
    call o4
    mov eax, 0xA9000000 | (31 << 5)
    call xe_regs
    cmp dword [r12 + XT_SEC], 0
    jne .outer
    call xe_inner
    jmp .result
.outer:
    xor esi, esi
.arg:
    cmp esi, [r12 + XT_N]
    jae .call
    mov ecx, [r12 + rsi * 4 + XT_ARG]
    mov [xe_var], ecx
    inc esi
    VARP rdi, ecx
    cmp dword [rdi + VR_ALEN], 0
    jne .arr
    movzx eax, word [rdi + VR_TYPE]
    cmp eax, TY_STR
    je .str
    cmp eax, TY_FLOAT
    je .flt
    call xe_which
    cmp eax, FPAR_MAX
    jae .mem
    lea rcx, [fpar_regs]
    movzx eax, byte [rcx + rax]
    shl eax, 5
    or eax, 0x93407C00              ; sxtw
    or eax, [xe_int]
    inc dword [xe_int]
    call o4
    jmp .arg
.mem:
    mov ecx, [xe_var]
    call var_va
    mov edx, eax
    mov eax, 0xB9800000             ; ldrsw
    mov r8d, 2
    call .load
    jmp .arg
.str:
    mov ecx, [xe_var]
    call var_va
    mov edi, eax
    mov edx, eax
    mov eax, 0xF9400000             ; ldr x
    mov r8d, 3
    call .load
    lea edx, [rdi + TX_LEN]
    mov eax, 0x79400000             ; ldrh w
    mov r8d, 1
    call .load
    jmp .arg
.arr:
    mov ecx, [xe_var]
    call var_va
    mov edx, eax
    call .next
    call adr_to
    mov edx, [rdi + VR_ALEN]
    call .next
    call mov_ri
    jmp .arg
.flt:
    ; semua pemanggilnya ngirim angka yang sama: ga pernah disimpen
    mov ecx, [xe_var]
    mov rax, [av_par]
    cmp byte [rax + rcx], AP_SAME
    je .flt_same
    call var_va
    mov edx, eax
    mov ecx, [xe_flt]
    inc dword [xe_flt]
    mov eax, LDR_D
    mov r8d, 3
    call mem_abs
    jmp .arg
.flt_same:
    mov rax, [av_range]
    lea rax, [rax + rcx * 8]
    mov edi, [rax + 4]
    mov ecx, [rax]
    mov eax, 0xD2800000 | X17       ; movz
    call .part
    mov eax, 0xF2A00000 | X17       ; movk
    call .part
    mov ecx, edi
    mov eax, 0xF2C00000 | X17
    call .part
    mov eax, 0xF2E00000 | X17
    call .part
    mov eax, 0x9E670000 | (X17 << 5) ; fmov d, x
    or eax, [xe_flt]
    inc dword [xe_flt]
    call o4
    jmp .arg
.call:
    cmp dword [rbx + FN_TYPE], TY_STR
    jne .go
    mov edx, S_RVA + S_BUF
    call .next
    call adr_to
.go:
    call here_va
    mov esi, eax
    mov rcx, r12
    call xt_va
    sub eax, esi
    sar eax, 2
    and eax, 0x3FFFFFF
    or eax, 0x94000000
    call o4
.result:
    mov eax, 0x2A0003E0 | 9         ; mov w9, w0
    cmp dword [rbx + FN_TYPE], TY_BOOL
    jne .not_bool
    mov eax, 0x72001C1F             ; tst w0, 0xff: apa aja selain nol = true
    call o4
    mov eax, 0x1A9F07E0 | 9         ; cset w9, ne
.not_bool:
    call o4
    mov eax, 0x1E604000 | F30       ; fmov d30, d0
    call o4
    mov eax, 0xA9400000 | (31 << 5)
    call xe_regs
    mov eax, 0x910003FF | (XT_SAVES * 8 << 10)
    call o4
    cmp dword [rbx + FN_TYPE], TY_STR
    je .text
    mov eax, 0xD65F03C0
    call o4
    jmp .r
.text:
    ; isinya disalin, terus langsung balik ke pemanggilnya
    mov ecx, [rbx + FN_OUT]
    call str_va
    mov edx, eax
    mov ecx, 10
    call adr_to
    lea rcx, [p_give]
    mov eax, [tx_move]
    sub rcx, rax
    mov eax, 0x14000000
    call c_rel
.r:
    ENDF
; register angka berikutnya -> ecx
.next:
    mov ecx, [xe_int]
    inc dword [xe_int]
    ret
.load:
    call .next
    jmp mem_abs
; 16 bit terbawah ecx digabung ke instruksi eax, ditulis, terus ecx geser 16
.part:
    push rcx
    push rcx
    and ecx, 0xFFFF
    shl ecx, 5
    or eax, ecx
    call o4
    pop rcx
    pop rcx
    shr ecx, 16
    ret
