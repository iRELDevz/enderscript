; layanan OS buat windows. semua cpu pake file ini, bedanya cuma di makro WIN

BSS
g_hout resq 1
g_herr resq 1
CODE

FUNC sys_init
    WIN GetStdHandle, -11
    mov [g_hout], rax
    WIN GetStdHandle, -12
    mov [g_herr], rax
    ENDF

; rcx = ukuran. isinya nol
FUNC mem_alloc
    lea r12, [rcx + 4095]
    and r12, -4096
    WIN VirtualAlloc, 0, r12, 0x3000, 4
    test rax, rax
    jz .oom
    ENDF
.oom:
    lea rcx, [s_oom]
    call fatal

; rax = handle, rcx = buf, rdx = len
FUNC write_handle, 16
    mov r12, rax
    mov r13, rcx
    mov r14, rdx
    test r14, r14
    jz .done
    WIN WriteFile, r12, r13, r14, &[L(0)], 0
.done:
    ENDF

; ecx = exit code
sys_exit:
    and rsp, -16
    sub rsp, 80
    mov r12d, ecx
    WIN ExitProcess, r12

; rcx = path. balik: rax = isi, rdx = panjang. gagal: rax = 0, rdx = 0. kegedean: rax = 0, rdx = 1
FUNC read_file, 16
    mov r12, rcx
    WIN CreateFileA, r12, 0x80000000, 1, 0, 3, 0x80, 0
    cmp rax, -1
    je .fail
    mov r13, rax
    mov qword [L(0)], 0
    mov dword [L(4)], 0
    WIN GetFileSizeEx, r13, &[L(0)]
    test eax, eax
    jz .fail_close
    cmp dword [L(4)], 0
    jne .too_big
    mov r14d, [L(0)]
    cmp r14d, MAX_SOURCE
    ja .too_big
    lea rcx, [r14 + 16]
    call mem_alloc
    mov r15, rax
    test r14d, r14d
    jz .ok
    WIN ReadFile, r13, r15, r14, &[L(8)], 0
    test eax, eax
    jz .fail_close
    mov eax, [L(8)]
    cmp eax, r14d
    jne .fail_close
.ok:
    WIN CloseHandle, r13
    mov rax, r15
    mov rdx, r14
    ENDF
.too_big:
    WIN CloseHandle, r13
    xor eax, eax
    mov edx, 1
    ENDF
.fail_close:
    WIN CloseHandle, r13
.fail:
    xor eax, eax
    xor edx, edx
    ENDF

; rcx = path, rdx = data, r8 = panjang. balik eax = 1 kalo sukses
FUNC write_file, 16
    mov r12, rdx
    mov r13, r8
    mov r14, rcx
    WIN DeleteFileA, r14
    WIN CreateFileA, r14, 0x40000000, 0, 0, 2, 0x80, 0
    cmp rax, -1
    je .fail
    mov r14, rax
    WIN WriteFile, r14, r12, r13, &[L(0)], 0
    mov r15d, eax
    WIN CloseHandle, r14
    test r15d, r15d
    jz .fail
    mov eax, [L(0)]
    cmp eax, r13d
    jne .fail
    mov eax, 1
    ENDF
.fail:
    xor eax, eax
    ENDF

FUNC make_dir
    mov r12, rcx
    WIN CreateDirectoryA, r12, 0
    ENDF

; rcx = path program. balik eax = exit code, atau -1 kalo ga bisa dijalanin
%ifdef CPU_X86
%define SI_SIZE 68
%define PI_THREAD 4
%else
%define SI_SIZE 104
%define PI_THREAD 8
%endif
FUNC run_process, 176
    mov r12, rcx
    call zlen
    mov r13, rax
    lea rcx, [rax + 8]
    call mem_alloc
    mov r14, rax
    mov byte [r14], '"'
    lea rcx, [r14 + 1]
    mov rdx, r12
    mov r8, r13
    call mem_copy
    mov byte [rax], '"'
    mov byte [rax + 1], 0
    lea rcx, [L(16)]
    mov edx, 144
    call mem_zero
    mov dword [L(16)], SI_SIZE
    WIN CreateProcessA, 0, r14, 0, 0, 1, 0, 0, 0, &[L(16)], &[L(128)]
    test eax, eax
    jz .fail
    mov r12, [L(128)]
    WIN WaitForSingleObject, r12, 0xFFFFFFFF
    mov dword [L(160)], 1
    WIN GetExitCodeProcess, r12, &[L(160)]
    WIN CloseHandle, r12
    mov r12, [L(128) + PI_THREAD]
    WIN CloseHandle, r12
    mov eax, [L(160)]
    ENDF
.fail:
    mov eax, -1
    ENDF

; pecah command line jadi argv
FUNC parse_args
    WIN GetCommandLineA
    mov rsi, rax
    mov rcx, rax
    call zlen
    lea rcx, [rax + 64]
    call mem_alloc
    mov rdi, rax
    xor ebx, ebx
    cmp byte [rsi], '"'
    jne .skip0
    inc rsi
.skip0q:
    mov al, [rsi]
    test al, al
    jz .done
    inc rsi
    cmp al, '"'
    jne .skip0q
    jmp .args
.skip0:
    mov al, [rsi]
    test al, al
    jz .done
    cmp al, ' '
    je .args
    cmp al, 9
    je .args
    inc rsi
    jmp .skip0
.args:
    mov al, [rsi]
    test al, al
    jz .done
    cmp al, ' '
    je .ws
    cmp al, 9
    je .ws
    cmp ebx, MAX_ARGS
    jae .done
    lea rcx, [argv]
    mov [rcx + rbx * 8], rdi
    inc ebx
    xor edx, edx
.arg_char:
    mov al, [rsi]
    test al, al
    jz .arg_end
    cmp al, '"'
    jne .not_quote
    xor edx, 1
    inc rsi
    jmp .arg_char
.not_quote:
    test edx, edx
    jnz .copy
    cmp al, ' '
    je .arg_end
    cmp al, 9
    je .arg_end
.copy:
    mov [rdi], al
    inc rdi
    inc rsi
    jmp .arg_char
.arg_end:
    mov byte [rdi], 0
    inc rdi
    jmp .args
.ws:
    inc rsi
    jmp .args
.done:
    mov [argc], rbx
    ENDF

; ---- tabel import ----
RODATA
%macro IMPORTS 1-*
%ifdef CPU_X86
    align 4, db 0
%define %%w dd
%else
    align 8, db 0
%define %%w dq
%endif
iat_start:
%rep %0
iat_%1: %%w RVA(imp_%1)
%rotate 1
%endrep
    %%w 0
iat_end:
imp_ilt:
%rep %0
    %%w RVA(imp_%1)
%rotate 1
%endrep
    %%w 0
imp_dir:
    dd RVA(imp_ilt), 0, 0, RVA(imp_dll), RVA(iat_start)
    dd 0, 0, 0, 0, 0
imp_dir_end:
imp_dll: db "kernel32.dll", 0
%rep %0
    align 2, db 0
imp_%1: dw 0
    db %str(%1), 0
%rotate 1
%endrep
%endmacro
    IMPORTS GetCommandLineA, GetStdHandle, WriteFile, ReadFile, CreateFileA, GetFileSizeEx, CloseHandle, ExitProcess, CreateProcessA, WaitForSingleObject, GetExitCodeProcess, CreateDirectoryA, VirtualAlloc, DeleteFileA
CODE_AFTER_RODATA
