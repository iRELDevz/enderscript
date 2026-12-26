; ---- kode luar (asm>>). modalnya dipindah ke tempat yang biasa dipake compiler c, terus dipanggil. semua
; register yang dijaga pemanggil kita disimpen di sini, jadi kode luarnya bebas make register apa aja

%ifdef CPU_X64
RODATA
%ifdef OS_WINDOWS
xt_regs db 1, 2, 8, 9
%define XT_REGS 4
%else
xt_regs db 7, 6, 2, 1, 8, 9
%define XT_REGS 6
%endif
xt_from db 3, 12, 13            ; modal yang dateng di fpar_regs dipindah dulu ke sini
CODE_AFTER_RODATA
%endif

BSS
xe_int  resd 1                  ; modal register bikinan c yang udah kepake: angka, pecahan
xe_flt  resd 1
xe_stk  resd 1                  ; byte stack yang udah kepake
xe_var  resd 1                  ; variabel modal yang lagi dikirim
CODE

; yang dikerjain di awal program: jam sama socketnya disiapin, isi awal data punya kode luar disalin ke
; tempatnya
c_data:
    test dword [g_net], 1
    jz .copy
    lea rcx, [nw_start]
    call c_call
%ifdef OS_WINDOWS
    test dword [g_net], 2
    jz .copy
    lea rcx, [nw_up]
    call c_call
%endif
.copy:
    cmp dword [xt_ninit], 0
    je .r
    mov ecx, 6
    mov edx, [xt_cva]
    add edx, [xt_init]
    call mov_ri
    mov ecx, 7
    mov edx, [xt_dva]
    call mov_ri
    mov ecx, 1
    mov edx, [xt_ninit]
    call mov_ri
    mov eax, 0xF3
    call o1
    mov eax, 0xA4
    call o1
.r:
    ret

; tempat angka berikutnya -> eax = registernya, atau -1 = stack di xe_stk
xe_next:
%ifdef CPU_X64
    mov eax, [xe_int]
    cmp eax, XT_REGS
    jae .stack
    inc dword [xe_int]
    lea rcx, [xt_regs]
    movzx eax, byte [rcx + rax]
    ret
.stack:
%endif
    mov eax, -1
    ret

; angka di r/m m_* (opcode ecx) dijadiin modal berikutnya
FUNC xe_load
    mov ebx, ecx
    call xe_next
    mov esi, eax
    mov edx, eax
    cmp eax, -1
    jne .go
    xor edx, edx
.go:
    mov ecx, ebx
    call ins
    cmp esi, -1
    jne .r
    call xe_push
.r:
    ENDF
; eax program hasil ditaruh di stack
xe_push:
    mov ecx, 4
    mov edx, [xe_stk]
    call rm_base
    add dword [xe_stk], PTR_SIZE
    xor edx, edx
    mov ecx, 0x89 | XW
    jmp ins

; angka edx (alamat atau panjang) jadi modal berikutnya
FUNC xe_num
    mov ebx, edx
    call xe_next
    mov esi, eax
    mov ecx, eax
    cmp eax, -1
    jne .go
    xor ecx, ecx
.go:
    mov edx, ebx
%ifdef CPU_X64
    test edx, edx
    jns .plus
    call rm_reg
    mov edx, ebx
    mov ecx, 0xC7 | XW              ; yang minus dipanjangin tandanya
    call mov_mi.op
    jmp .put
.plus:
%endif
    call mov_ri
.put:
    cmp esi, -1
    jne .r
    call xe_push
.r:
    ENDF

; variabel xe_var itu modal angka ke berapa punya fungsi rbx -> eax (ga ada = banyaknya)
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
    add rdx, PR_SIZE
    cmp r9d, TY_STR
    je .w
    cmp r9d, TY_FLOAT
    je .w
    cmp [rdx + PR_VAR - PR_SIZE], ecx
    je .r
    inc eax
    jmp .w
.r:
    ret

; fungsi bawaan (rbx, r12 = sambungannya): modalnya ke nw_arg, terus dipanggil
FUNC xe_inner
    mov edi, STATE_VA + S_NET       ; nw_arg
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
    cmp eax, FPAR_MAX
    jae .mem
    lea rcx, [fpar_regs]
    movzx r13d, byte [rcx + rax]
    jmp .put
.mem:
    mov ecx, [xe_var]
    call var_va
    mov ecx, eax
    call rm_abs
    xor edx, edx
    mov ecx, 0x8B
    call ins
    xor r13d, r13d
.put:
    mov r14d, 0x89
.store:
    mov ecx, edi
    call rm_abs
    mov edx, r13d
    mov ecx, r14d
    call ins
    add edi, 8
    jmp .arg
.str:
    mov ecx, [xe_var]
    call var_va
    mov r14d, eax
    mov ecx, eax
    call rm_abs
    xor edx, edx
    mov ecx, 0x8B | XW
    call ins
    mov ecx, edi
    call rm_abs
    xor edx, edx
    mov ecx, 0x89 | XW
    call ins
    add edi, 8
    lea ecx, [r14 + TX_LEN]
    call rm_abs
    xor edx, edx
    mov ecx, 0xB7 | X0F
    call ins
    xor r13d, r13d
    jmp .put
.call:
    lea rcx, [tp_start]
    mov eax, [r12 + XT_VAL]
    add rcx, rax
    mov eax, 0xE8
    call c_rel
    ENDF

; badan fungsi rcx: panggilan ke kode luarnya
FUNC c_ext
    mov rbx, rcx
    mov eax, [rbx + FN_EXT]
    dec eax
    XTP r12, eax
    xor eax, eax
    mov [fl_node], eax
    mov [fl_val], eax
    mov [xe_int], eax
    mov [xe_flt], eax
    mov [xe_stk], eax
    mov eax, R_SAVE
    call c_pushes
%ifdef CPU_X86
    ; runtime kita bebas ngerusak ebp, stacknya juga ga usah rata
    cmp dword [r12 + XT_SEC], 0
    jne .frame
    call xe_inner
    jmp .result
.frame:
%endif
    ; rbp = rsp, terus tempat modalnya, rata 16
    mov ecx, 5
    call rm_reg
    mov edx, 4
    mov ecx, 0x89 | XW
    call ins
    mov ecx, 4
    mov edx, -(XT_MAX * 8 + 32)
    call reg_add
    mov ecx, 4
    call rm_reg
    mov dword [e_ilen], 1
    mov edx, 4
    mov ecx, 0x83 | XW
    call ins
    mov eax, 0xF0
    call o1
%ifdef CPU_X64
    cmp dword [r12 + XT_SEC], 0
    jne .outer
    call xe_inner
    jmp .result
.outer:
%ifdef OS_WINDOWS
    mov dword [xe_stk], 32          ; empat tempat pertama jatah yang dipanggil
%endif
    ; modal yang dateng lewat register diamanin dulu, soalnya bisa ketimpa
    call .regs
    mov r13d, eax
    xor esi, esi
.move:
    cmp esi, r13d
    jae .moved
    lea rcx, [fpar_regs]
    movzx ecx, byte [rcx + rsi]
    call rm_reg
    lea rdx, [xt_from]
    movzx edx, byte [rdx + rsi]
    mov ecx, 0x63 | XW
    call ins
    inc esi
    jmp .move
.moved:
%endif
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
    ; modal register nomor berapa?
    call xe_which
    cmp eax, FPAR_MAX
    jae .mem
%ifdef CPU_X64
    lea rcx, [xt_from]
%else
    lea rcx, [fpar_regs]
%endif
    movzx ecx, byte [rcx + rax]
    call rm_reg
    jmp .int
.mem:
    mov ecx, [xe_var]
    call var_va
    mov ecx, eax
    call rm_abs
%ifdef CPU_X64
    mov ecx, 0x63 | XW
    call xe_load
    jmp .arg
%endif
.int:
    mov ecx, 0x8B | XW
    call xe_load
    jmp .arg
.str:
    mov ecx, [xe_var]
    call var_va
    mov edi, eax
    mov ecx, eax
    call rm_abs
    mov ecx, 0x8B | XW
    call xe_load
    lea ecx, [rdi + TX_LEN]
    call rm_abs
    mov ecx, 0xB7 | X0F
    call xe_load
    jmp .arg
.arr:
    mov ecx, [xe_var]
    call var_va
    mov edx, eax
    call xe_num
    mov edx, [rdi + VR_ALEN]
    call xe_num
    jmp .arg
.flt:
    ; semua pemanggilnya ngirim angka yang sama: ga pernah disimpen
    mov ecx, [xe_var]
    mov rax, [av_par]
    cmp byte [rax + rcx], AP_SAME
    je .flt_same
%ifdef CPU_X64
    call .flt_reg
    cmp eax, -1
    je .flt_mem
    mov edi, eax
    mov ecx, [xe_var]
    call var_va
    mov ecx, eax
    call rm_abs
    mov edx, edi
    mov ecx, 0x10 | X0F | XF2
    call ins
    jmp .arg
.flt_mem:
    call .home
    xor edx, edx
    mov ecx, 0x8B | XW
    call ins
    call xe_push
    jmp .arg
.flt_same:
    call .same
    mov edi, edx
    push rcx
    push rcx
    mov eax, 0x48
    call o1
    mov eax, 0xB8
    call o1
    pop rax
    pop rax
    call o4
    mov eax, edi
    call o4
    call .flt_reg
    mov edi, eax
    cmp eax, -1
    je .flt_put
    xor ecx, ecx
    call rm_reg
    mov edx, edi
    mov ecx, 0x6E | X0F | X66 | XW
    call ins
    jmp .arg
.flt_put:
    call xe_push
    jmp .arg
%else
    ; dua kali 4 byte
    call .home
    xor edx, edx
    mov ecx, 0x8B
    call ins
    call xe_push
    mov ecx, [xe_var]
    call var_va
    lea ecx, [rax + 4]
    call rm_abs
    xor edx, edx
    mov ecx, 0x8B
    call ins
    call xe_push
    jmp .arg
.flt_same:
    call .same
    mov edi, edx
    mov edx, ecx
    call xe_num
    mov edx, edi
    call xe_num
    jmp .arg
%endif
.call:
    cmp dword [rbx + FN_TYPE], TY_STR
    jne .go
    mov edx, STATE_VA + S_BUF
    call xe_num
.go:
    mov eax, 0xE8
    call o1
    mov rcx, r12
    call xt_va
    mov rcx, [o_ptr]
    sub rcx, [g_image]
    add ecx, IMG_VA + 4
    sub eax, ecx
    call o4
.result:
    mov eax, [rbx + FN_TYPE]
    cmp eax, TY_BOOL
    jne .not_bool
    ; test al, al; setnz al; movzx eax, al: apa aja selain nol = true
    mov eax, 0xC084
    call .o2x
    mov eax, 0x0F
    call o1
    mov eax, 0xC095
    call .o2x
    mov eax, 0x0F
    call o1
    mov eax, 0xC0B6
    call .o2x
.not_bool:
%ifdef CPU_X86
    cmp dword [rbx + FN_TYPE], TY_FLOAT
    jne .back
    ; fstp qword [esp], movsd xmm0, [esp]
    mov eax, 0x241CDD
    call o4
    dec qword [o_ptr]
    mov ecx, 4
    xor edx, edx
    call rm_base
    xor edx, edx
    mov ecx, 0x10 | X0F | XF2
    call ins
.back:
    cmp dword [r12 + XT_SEC], 0
    je .pops
%endif
    mov ecx, 4
    call rm_reg
    mov edx, 5
    mov ecx, 0x89 | XW
    call ins
.pops:
    mov eax, R_SAVE
    call c_pops
    cmp dword [rbx + FN_TYPE], TY_STR
    je .text
    mov eax, 0xC3
    call o1
    jmp .r
.text:
    ; isinya disalin, terus langsung balik ke pemanggilnya
    mov ecx, [rbx + FN_OUT]
    call str_va
    mov edx, eax
    mov ecx, 1
    call mov_ri
    lea rcx, [p_give]
    mov eax, [tx_move]
    sub rcx, rax
    mov eax, 0xE9
    call c_rel
.r:
    ENDF
.o2x:
    push rax
    call o1
    pop rax
    shr eax, 8
    jmp o1
.home:
    mov ecx, [xe_var]
    call var_va
    mov ecx, eax
    jmp rm_abs
; pecahan yang selalu sama -> ecx, edx = isinya
.same:
    mov ecx, [xe_var]
    mov rax, [av_range]
    lea rax, [rax + rcx * 8]
    mov ecx, [rax]
    mov edx, [rax + 4]
    ret
%ifdef CPU_X64
; register simd buat pecahan berikutnya -> eax, -1 = lewat stack
.flt_reg:
%ifdef OS_WINDOWS
    ; di windows angka sama pecahan barengan urutannya
    mov eax, [xe_int]
    cmp eax, XT_REGS
    jae .fr_no
    inc dword [xe_int]
    ret
%else
    mov eax, [xe_flt]
    cmp eax, 8
    jae .fr_no
    inc dword [xe_flt]
    ret
%endif
.fr_no:
    mov eax, -1
    ret
; modal rbx yang dateng lewat register ada berapa -> eax
.regs:
    mov dword [xe_var], -1
    call xe_which
    cmp eax, FPAR_MAX
    jbe .rg_r
    mov eax, FPAR_MAX
.rg_r:
    ret
%endif
