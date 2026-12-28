; state global + fungsi kecil yang dipake semua bagian

BSS
g_src       resq 1
g_src_len   resq 1
g_file      resq 1
us_seg      resq 1              ; use>>: tiap potongan mulai di byte ke berapa, sama baris pertamanya (2 x 4 byte)
us_nseg     resd 1              ; 0 = programnya cuma satu berkas
us_at       resd 1
g_tokens    resq 1
g_ntok      resq 1
g_stmts     resq 1
g_nstmt     resq 1
g_parts     resq 1
g_nparts    resq 1
g_roots     resq 1
g_nroots    resq 1
g_pieces    resq 1
g_npieces   resq 1
g_vars      resq 1
g_nvars     resq 1
g_htab      resq 1
g_hmask     resq 1
g_pool      resq 1
g_pool_len  resq 1
g_vars_size resq 1
g_fns       resq 1              ; daftar fungsi (FN_*)
g_nfn       resq 1
g_pars      resq 1              ; daftar modal semua fungsi (PR_*)
g_npar      resq 1
g_ncall     resd 1              ; banyak panggilan di seluruh program
argc        resq 1
argv        resq MAX_ARGS
CODE

RODATA
s_oom db "out of memory", 0
CODE_AFTER_RODATA

; rcx = string berakhiran nol. balik rax = panjang
zlen:
    mov rax, rcx
.loop:
    cmp byte [rax], 0
    je .end
    inc rax
    jmp .loop
.end:
    sub rax, rcx
    ret

; rcx = tujuan, rdx = asal, r8 = panjang. balik rax = ujung tujuan
mem_copy:
    mov rax, rcx
.word:
    cmp r8, 8
    jb .tail
    mov ecx, [rdx]
    mov [rax], ecx
    mov ecx, [rdx + 4]
    mov [rax + 4], ecx
    add rdx, 8
    add rax, 8
    sub r8, 8
    jmp .word
.tail:
    test r8, r8
    jz .r
    mov cl, [rdx]
    mov [rax], cl
    inc rdx
    inc rax
    dec r8
    jmp .tail
.r:
    ret

; rcx = tujuan, rdx = panjang
mem_zero:
    test rdx, rdx
    jz .r
    mov byte [rcx], 0
    inc rcx
    dec rdx
    jmp mem_zero
.r:
    ret

write_out:
    mov rax, [g_hout]
    jmp write_handle

write_err:
    mov rax, [g_herr]
    jmp write_handle

write_outz:
    push rcx
    call zlen
    pop rcx
    mov rdx, rax
    jmp write_out

write_errz:
    push rcx
    call zlen
    pop rcx
    mov rdx, rax
    jmp write_err
