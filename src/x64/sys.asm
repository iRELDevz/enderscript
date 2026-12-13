%include "defs.inc"
%define OWN_write_out
%define OWN_write_err
%define OWN_write_outz
%define OWN_write_errz
%define OWN_zlen
%define OWN_sys_exit
%include "state.inc"

%ifdef TARGET_LINUX
; ===== linux: syscall langsung, ga pake libc =====
; konvensi internal tetep (rcx, rdx, r8, r9), cuma isinya diganti syscall.
; syscall ngerusak rcx, r11, rax; rsi/rdi disimpen sama FUNC.

extern g_envp

%define SYS_READ     0
%define SYS_WRITE    1
%define SYS_OPEN     2
%define SYS_CLOSE    3
%define SYS_LSEEK    8
%define SYS_ACCESS   21
%define SYS_FORK     57
%define SYS_EXECVE   59
%define SYS_WAIT4    61
%define SYS_MKDIR    83
%define SYS_UNLINK   87
%define SYS_EXIT_GRP 231

section .text

FUNC sys_init
    mov qword [g_hout], 1
    mov qword [g_herr], 2
    ENDF

; rax = fd, rcx = buf, rdx = len. nulis sampe abis (write bisa sebagian)
FUNC write_handle
    mov r12, rax
    mov rsi, rcx
    mov rbx, rdx
.loop:
    test rbx, rbx
    jz .done
    mov rdi, r12
    mov rdx, rbx
    mov eax, SYS_WRITE
    syscall
    test rax, rax
    jle .done
    add rsi, rax
    sub rbx, rax
    jmp .loop
.done:
    ENDF

global write_out
write_out:
    mov rax, [g_hout]
    jmp write_handle

global write_err
write_err:
    mov rax, [g_herr]
    jmp write_handle

global zlen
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

FUNC write_outz
    mov rbx, rcx
    call zlen
    mov rcx, rbx
    mov rdx, rax
    call write_out
    ENDF

FUNC write_errz
    mov rbx, rcx
    call zlen
    mov rcx, rbx
    mov rdx, rax
    call write_err
    ENDF

global sys_exit
sys_exit:
    mov edi, ecx
    mov eax, SYS_EXIT_GRP
    syscall

; rcx = path. balik: rax = isi, rdx = panjang. gagal: rax = 0, rdx = 0. kegedean: rax = 0, rdx = 1
FUNC read_file
    mov r12, rcx
    mov rdi, rcx
    xor esi, esi
    mov eax, SYS_OPEN
    syscall
    test rax, rax
    js .fail
    mov r13, rax
    mov rdi, r13
    xor esi, esi
    mov edx, 2
    mov eax, SYS_LSEEK
    syscall
    test rax, rax
    js .fail_close
    mov r14, rax
    cmp r14, MAX_SOURCE
    ja .too_big
    mov rdi, r13
    xor esi, esi
    xor edx, edx
    mov eax, SYS_LSEEK
    syscall
    test rax, rax
    js .fail_close
    lea rcx, [r14 + 16]
    call mem_alloc
    mov r15, rax
    xor ebx, ebx
.rd:
    cmp rbx, r14
    jae .ok
    mov rdi, r13
    lea rsi, [r15 + rbx]
    mov rdx, r14
    sub rdx, rbx
    mov eax, SYS_READ
    syscall
    test rax, rax
    jle .fail_close
    add rbx, rax
    jmp .rd
.ok:
    mov rdi, r13
    mov eax, SYS_CLOSE
    syscall
    mov rax, r15
    mov rdx, r14
    ENDF
.too_big:
    mov rdi, r13
    mov eax, SYS_CLOSE
    syscall
    xor eax, eax
    mov edx, 1
    ENDF
.fail_close:
    mov rdi, r13
    mov eax, SYS_CLOSE
    syscall
.fail:
    xor eax, eax
    xor edx, edx
    ENDF

; rcx = path, rdx = data, r8 = panjang. balik eax = 1 kalo sukses
FUNC write_file
    mov r12, rdx
    mov r13, r8
    mov r14, rcx
    mov rdi, r14
    mov eax, SYS_UNLINK
    syscall
    mov rdi, r14
    mov esi, 0x241
    mov edx, 493
    mov eax, SYS_OPEN
    syscall
    test rax, rax
    js .fail
    mov r15, rax
    xor ebx, ebx
.wr:
    cmp rbx, r13
    jae .done
    mov rdi, r15
    lea rsi, [r12 + rbx]
    mov rdx, r13
    sub rdx, rbx
    mov eax, SYS_WRITE
    syscall
    test rax, rax
    jle .fail_close
    add rbx, rax
    jmp .wr
.done:
    mov rdi, r15
    mov eax, SYS_CLOSE
    syscall
    mov eax, 1
    ENDF
.fail_close:
    mov rdi, r15
    mov eax, SYS_CLOSE
    syscall
.fail:
    xor eax, eax
    ENDF

FUNC make_dir
    mov rdi, rcx
    mov esi, 493
    mov eax, SYS_MKDIR
    syscall
    ENDF

; rcx = path program. balik eax = exit code, atau -1 kalo ga bisa dijalanin
FUNC run_process, 16
    mov r12, rcx
    mov rdi, r12
    mov esi, 1
    mov eax, SYS_ACCESS
    syscall
    test rax, rax
    jnz .fail
    mov eax, SYS_FORK
    syscall
    test rax, rax
    js .fail
    jz .anak
    mov r13, rax
.tunggu:
    mov rdi, r13
    lea rsi, [L(0)]
    xor edx, edx
    xor r10d, r10d
    mov eax, SYS_WAIT4
    syscall
    cmp rax, -4
    je .tunggu
    test rax, rax
    js .fail
    mov eax, [L(0)]
    mov ecx, eax
    and ecx, 0x7F
    jnz .sinyal
    shr eax, 8
    and eax, 0xFF
    ENDF
.sinyal:
    lea eax, [rcx + 128]
    ENDF
.anak:
    mov [L(0)], r12
    mov qword [L(8)], 0
    mov rdi, r12
    lea rsi, [L(0)]
    mov rdx, [g_envp]
    mov eax, SYS_EXECVE
    syscall
    mov edi, 127
    mov eax, SYS_EXIT_GRP
    syscall
.fail:
    mov eax, -1
    ENDF

%else

WINAPI GetStdHandle
WINAPI WriteFile
WINAPI ReadFile
WINAPI CreateFileA
WINAPI GetFileSizeEx
WINAPI CloseHandle
WINAPI ExitProcess
WINAPI CreateProcessA
WINAPI WaitForSingleObject
WINAPI GetExitCodeProcess
WINAPI CreateDirectoryA
WINAPI DeleteFileA

section .text

FUNC sys_init
    mov ecx, -11
    CALLAPI GetStdHandle
    mov [g_hout], rax
    mov ecx, -12
    CALLAPI GetStdHandle
    mov [g_herr], rax
    ENDF

FUNC write_handle, 16
    mov r8, rdx
    mov rdx, rcx
    mov rcx, rax
    test r8, r8
    jz .done
    lea r9, [L(0)]
    mov qword [rsp + 32], 0
    CALLAPI WriteFile
.done:
    ENDF

global write_out
write_out:
    mov rax, [g_hout]
    jmp write_handle

global write_err
write_err:
    mov rax, [g_herr]
    jmp write_handle

global zlen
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

FUNC write_outz
    mov rbx, rcx
    call zlen
    mov rcx, rbx
    mov rdx, rax
    call write_out
    ENDF

FUNC write_errz
    mov rbx, rcx
    call zlen
    mov rcx, rbx
    mov rdx, rax
    call write_err
    ENDF

global sys_exit
sys_exit:
    and rsp, -16
    sub rsp, 32
    CALLAPI ExitProcess

FUNC read_file, 16
    mov qword [L(0)], 0
    mov r12, rcx
    mov edx, 0x80000000
    mov r8d, 1
    xor r9d, r9d
    mov qword [rsp + 32], 3
    mov qword [rsp + 40], 0x80
    mov qword [rsp + 48], 0
    CALLAPI CreateFileA
    cmp rax, -1
    je .fail
    mov r13, rax
    mov rcx, r13
    lea rdx, [L(0)]
    CALLAPI GetFileSizeEx
    test eax, eax
    jz .fail_close
    mov r14, [L(0)]
    cmp r14, MAX_SOURCE
    ja .too_big
    lea rcx, [r14 + 16]
    call mem_alloc
    mov r15, rax
    test r14, r14
    jz .ok
    mov rcx, r13
    mov rdx, r15
    mov r8, r14
    lea r9, [L(8)]
    mov qword [rsp + 32], 0
    CALLAPI ReadFile
    test eax, eax
    jz .fail_close
    mov eax, [L(8)]
    cmp rax, r14
    jne .fail_close
.ok:
    mov rcx, r13
    CALLAPI CloseHandle
    mov rax, r15
    mov rdx, r14
    ENDF
.too_big:
    mov rcx, r13
    CALLAPI CloseHandle
    xor eax, eax
    mov edx, 1
    ENDF
.fail_close:
    mov rcx, r13
    CALLAPI CloseHandle
.fail:
    xor eax, eax
    xor edx, edx
    ENDF

FUNC write_file, 16
    mov r12, rdx
    mov r13, r8
    mov r14, rcx
    CALLAPI DeleteFileA
    mov rcx, r14
    mov edx, 0x40000000
    xor r8d, r8d
    xor r9d, r9d
    mov qword [rsp + 32], 2
    mov qword [rsp + 40], 0x80
    mov qword [rsp + 48], 0
    CALLAPI CreateFileA
    cmp rax, -1
    je .fail
    mov r14, rax
    mov rcx, r14
    mov rdx, r12
    mov r8, r13
    lea r9, [L(0)]
    mov qword [rsp + 32], 0
    CALLAPI WriteFile
    mov r15d, eax
    mov rcx, r14
    CALLAPI CloseHandle
    test r15d, r15d
    jz .fail
    mov eax, [L(0)]
    cmp rax, r13
    jne .fail
    mov eax, 1
    ENDF
.fail:
    xor eax, eax
    ENDF

FUNC make_dir
    xor edx, edx
    CALLAPI CreateDirectoryA
    ENDF

FUNC run_process, 176
    mov r12, rcx
    call zlen
    mov r13, rax
    lea rcx, [rax + 8]
    call mem_alloc
    mov r14, rax
    mov byte [r14], '"'
    lea rdi, [r14 + 1]
    mov rsi, r12
    mov rcx, r13
    rep movsb
    mov byte [rdi], '"'
    mov byte [rdi + 1], 0
    lea rdi, [L(16)]
    xor eax, eax
    mov ecx, 144
    rep stosb
    mov dword [L(16)], 104
    xor ecx, ecx
    mov rdx, r14
    xor r8d, r8d
    xor r9d, r9d
    mov qword [rsp + 32], 1
    mov qword [rsp + 40], 0
    mov qword [rsp + 48], 0
    mov qword [rsp + 56], 0
    lea rax, [L(16)]
    mov [rsp + 64], rax
    lea rax, [L(128)]
    mov [rsp + 72], rax
    CALLAPI CreateProcessA
    test eax, eax
    jz .fail
    mov rcx, [L(128)]
    mov edx, 0xFFFFFFFF
    CALLAPI WaitForSingleObject
    mov dword [L(160)], 1
    mov rcx, [L(128)]
    lea rdx, [L(160)]
    CALLAPI GetExitCodeProcess
    mov rcx, [L(128) + 8]
    CALLAPI CloseHandle
    mov rcx, [L(128)]
    CALLAPI CloseHandle
    mov eax, [L(160)]
    ENDF
.fail:
    mov eax, -1
    ENDF

%endif
