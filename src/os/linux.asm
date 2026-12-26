; layanan OS buat linux: syscall langsung, ga pake libc. semua cpu pake file ini, bedanya cuma di makro SYS
; SYS ngerusak rcx rdx rsi rdi r8-r11, jadi nilai yang masih dipake taro di rbx r12-r15

%define AT_CWD -100

BSS
g_hout resq 1
g_herr resq 1
g_envp resq 1
CODE

FUNC sys_init
    mov qword [g_hout], 1
    mov qword [g_herr], 2
    ENDF

; rcx = ukuran. isinya nol
FUNC mem_alloc
    lea r12, [rcx + 4095]
    and r12, -4096
    SYS mmap, 0, r12, 3, 0x22, -1, 0
    cmp rax, -4096
    ja .oom
    ENDF
.oom:
    lea rcx, [s_oom]
    call fatal

; rax = fd, rcx = buf, rdx = len. nulis sampe abis (write bisa sebagian)
FUNC write_handle
    mov r12, rax
    mov r13, rcx
    mov rbx, rdx
.loop:
    test rbx, rbx
    jz .done
    SYS write, r12, r13, rbx
    test rax, rax
    jle .done
    add r13, rax
    sub rbx, rax
    jmp .loop
.done:
    ENDF

; ecx = exit code
sys_exit:
    mov r12d, ecx
    SYS exit_group, r12

; rcx = path. balik: rax = isi, rdx = panjang. gagal: rax = 0, rdx = 0. kegedean: rax = 0, rdx = 1
FUNC read_file
    mov r12, rcx
    SYS openat, AT_CWD, r12, 0
    test rax, rax
    js .fail
    mov r13, rax
    SYS lseek, r13, 0, 2
    test rax, rax
    js .fail_close
    mov r14, rax
    cmp r14, MAX_SOURCE
    ja .too_big
    SYS lseek, r13, 0, 0
    test rax, rax
    js .fail_close
    lea rcx, [r14 + 16]
    call mem_alloc
    mov r15, rax
    xor ebx, ebx
.rd:
    cmp rbx, r14
    jae .ok
    mov r12, r14
    sub r12, rbx
    lea r8, [r15 + rbx]
    push rbx
    mov rbx, r8
    SYS read, r13, rbx, r12
    pop rbx
    test rax, rax
    jle .fail_close
    add rbx, rax
    jmp .rd
.ok:
    SYS close, r13
    mov rax, r15
    mov rdx, r14
    ENDF
.too_big:
    SYS close, r13
    xor eax, eax
    mov edx, 1
    ENDF
.fail_close:
    SYS close, r13
.fail:
    xor eax, eax
    xor edx, edx
    ENDF

; rcx = path, rdx = data, r8 = panjang. balik eax = 1 kalo sukses
FUNC write_file
    mov r12, rdx
    mov r13, r8
    mov r14, rcx
    SYS unlinkat, AT_CWD, r14, 0
    SYS openat, AT_CWD, r14, 0x241, 493
    test rax, rax
    js .fail
    mov r15, rax
.wr:
    test r13, r13
    jz .done
    SYS write, r15, r12, r13
    test rax, rax
    jle .fail_close
    add r12, rax
    sub r13, rax
    jmp .wr
.done:
    SYS close, r15
    mov eax, 1
    ENDF
.fail_close:
    SYS close, r15
.fail:
    xor eax, eax
    ENDF

FUNC make_dir
    mov r12, rcx
    SYS mkdirat, AT_CWD, r12, 493
    ENDF

; rcx = path program. balik eax = exit code, atau -1 kalo ga bisa dijalanin
FUNC run_process, 16
    PTR_STORE L(0), 0, rcx
    PTR_STORE L(0), 1, 0
    lea rdx, [L(0)]
    call run_args
    ENDF
; rcx = path program, rdx = argv-nya
FUNC run_args, 16
    mov r12, rcx
    mov rbx, rdx
    ; X_OK: belum dibuat = gagal di sini, bukan di anaknya
    SYS faccessat, AT_CWD, r12, 1
    test rax, rax
    jnz .fail
    SYS clone, 17, 0, 0, 0, 0
    test rax, rax
    js .fail
    jz .child
    mov r13, rax
.wait:
    SYS wait4, r13, &[L(0)], 0, 0
    cmp rax, -4
    je .wait
    test rax, rax
    js .fail
    mov eax, [L(0)]
    mov ecx, eax
    and ecx, 0x7F
    jnz .signal
    shr eax, 8
    and eax, 0xFF
    ENDF
.signal:
    lea eax, [rcx + 128]
    ENDF
.child:
    mov r14, [g_envp]
    SYS execve, r12, rbx, r14
    SYS exit_group, 127
.fail:
    mov eax, -1
    ENDF

%ifndef CPU_ARM64
; berkas rcx dirakit nasm jadi rdx, %include-nya dicari di folder r8. balik eax = exit code, atau -1 kalo
; nasm-nya ga ada
RODATA
s_env    db "/usr/bin/env", 0
s_nasm   db "nasm", 0
s_nasm_f db "-f", 0
s_nasm_t db NASM_FORM, 0
s_nasm_o db "-o", 0
s_nasm_i db "-i", 0
CODE_AFTER_RODATA
FUNC run_nasm, 80
    lea rbx, [L(0)]
    PTR_STORE rbx, 5, rdx
    PTR_STORE rbx, 7, r8
    PTR_STORE rbx, 8, rcx
    PTR_STORE rbx, 9, 0
    lea rax, [s_env]
    PTR_STORE rbx, 0, rax
    lea rax, [s_nasm]
    PTR_STORE rbx, 1, rax
    lea rax, [s_nasm_f]
    PTR_STORE rbx, 2, rax
    lea rax, [s_nasm_t]
    PTR_STORE rbx, 3, rax
    lea rax, [s_nasm_o]
    PTR_STORE rbx, 4, rax
    lea rax, [s_nasm_i]
    PTR_STORE rbx, 6, rax
    lea rcx, [s_env]
    mov rdx, rbx
    call run_args
    cmp eax, 127                    ; env ga nemu
    jne .r
    mov eax, -1
.r:
    ENDF
%endif

; rax = alamat argc di stack awal: argc, argv[], 0, envp[]
FUNC parse_args
    mov rsi, rax
    PTR_LOAD rbx, rsi, 0
    lea rdx, [rsi + rbx * PTR_SIZE + 2 * PTR_SIZE]
    mov [g_envp], rdx
    dec rbx
    cmp rbx, MAX_ARGS
    jbe .argc_ok
    mov ebx, MAX_ARGS
.argc_ok:
    mov [argc], rbx
    lea r8, [argv]
    xor ecx, ecx
.copy:
    cmp rcx, rbx
    jae .done
    PTR_LOAD rdx, rsi + rcx * PTR_SIZE, 2
    mov [r8 + rcx * 8], rdx
    inc rcx
    jmp .copy
.done:
    ENDF
