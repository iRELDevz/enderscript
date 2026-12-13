%include "defs.inc"
%include "state.inc"

; penulis ELF64 buat linux. ekspor simbolnya sama persis kayak pe.asm (pe_R, pe_D, pe_T, ...)
; jadi codegen ga perlu tau formatnya. layout:
;   segmen 1 (R+X): header ELF + konstanta (pool) + kode, file offset 0, va BASE_VA
;   segmen 2 (RW) : data program, cuma di memori (ga ada isi di file), va DATA_VA
; jarak konstanta/kode ke data < 2 GB, jadi alamat relatif rip/r15 32-bit tetep muat.

%ifdef TARGET_LINUX

extern rt_size

%define BASE_VA   0x400000
%define DATA_VA   0x40000000
%define HDR_SIZE  0x200

section .bss
global pe_R, pe_D, pe_I, pe_T, pe_text_file, pe_entry, g_image, g_image_size, g_image_lim
alignb 8
pe_R          resq 1
pe_D          resq 1
pe_I          resq 1
pe_T          resq 1
pe_text_file  resq 1
pe_entry      resq 1
g_image       resq 1
g_image_size  resq 1
g_image_lim   resq 1
el_data_vsz   resq 1

section .text

FUNC pe_layout
    mov qword [pe_R], BASE_VA + HDR_SIZE
    mov rax, [g_pool_len]
    add rax, HDR_SIZE + 15
    and rax, -16
    mov [pe_text_file], rax
    lea rcx, [rax + BASE_VA]
    mov [pe_T], rcx
    mov qword [pe_D], DATA_VA
    mov qword [pe_I], DATA_VA
    mov rcx, [g_vars_size]
    add rcx, RT_VARS
    mov [el_data_vsz], rcx
    ; ukuran buffer image: rumusnya sama kayak versi pe
    mov rcx, [g_nstmt]
    imul rcx, rcx, 384
    mov rdx, [g_npieces]
    shl rdx, 5
    add rcx, rdx
    mov rdx, [g_nparts]
    imul rdx, rdx, 48
    add rcx, rdx
    mov edx, [rt_size]
    add rcx, rdx
    add rcx, 4096 + 65536
    add rcx, rax
    push rcx
    sub rsp, 8
    call mem_alloc
    add rsp, 8
    pop rcx
    mov [g_image], rax
    lea rcx, [rax + rcx - 1024]
    mov [g_image_lim], rcx
    lea rdi, [rax + HDR_SIZE]
    mov rsi, [g_pool]
    mov rcx, [g_pool_len]
    rep movsb
    ENDF

; rcx = ukuran kode
FUNC pe_finish
    mov r12, rcx
    mov rbx, [g_image]
    mov rax, [pe_text_file]
    add rax, r12
    mov [g_image_size], rax
    mov r13, rax

    mov dword [rbx], 0x464C457F
    mov byte [rbx + 4], 2
    mov byte [rbx + 5], 1
    mov byte [rbx + 6], 1
    mov word [rbx + 16], 2
    mov word [rbx + 18], 62
    mov dword [rbx + 20], 1
    mov rax, [pe_T]
    add rax, [pe_entry]
    mov [rbx + 24], rax
    mov qword [rbx + 32], 64
    mov word [rbx + 52], 64
    mov word [rbx + 54], 56
    mov word [rbx + 56], 2

    lea rsi, [rbx + 64]
    mov dword [rsi], 1
    mov dword [rsi + 4], 5
    mov qword [rsi + 8], 0
    mov qword [rsi + 16], BASE_VA
    mov qword [rsi + 24], BASE_VA
    mov [rsi + 32], r13
    mov [rsi + 40], r13
    mov qword [rsi + 48], 0x1000

    add rsi, 56
    mov dword [rsi], 1
    mov dword [rsi + 4], 6
    mov qword [rsi + 8], 0
    mov qword [rsi + 16], DATA_VA
    mov qword [rsi + 24], DATA_VA
    mov qword [rsi + 32], 0
    mov rax, [el_data_vsz]
    mov [rsi + 40], rax
    mov qword [rsi + 48], 0x1000
    ENDF

%endif
