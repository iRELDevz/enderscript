; lapisan x64: source emang udah dialek x64, jadi cuma nambah fungsi sama panggilan OS

%define L(x) rsp + 72 + x

%macro FUNC 1-2 0
%1:
    push rbp
    mov rbp, rsp
    push rbx
    push rsi
    push rdi
    push r12
    push r13
    push r14
    push r15
    sub rsp, 72 + %2
%endmacro
%macro ENDF 0
    lea rsp, [rbp - 56]
    pop r15
    pop r14
    pop r13
    pop r12
    pop rdi
    pop rsi
    pop rbx
    pop rbp
    ret
%endmacro
; posisi FUNC yang lagi jalan disimpen di %1 (24 byte) / dibalikin dari fungsi sedalem apa pun. rax ketimpa
%macro FRAME_SAVE 1
    mov [%1], rsp
    mov [%1 + 8], rbp
%endmacro
%macro FRAME_BACK 1
    mov rsp, [%1]
    mov rbp, [%1 + 8]
%endmacro

%macro callr 1
    call %1
%endmacro
%macro jmpr 1
    jmp %1
%endmacro

; argumen: register, angka, atau &[alamat]. register argumen jangan yang bakal ketimpa duluan
%macro X_ARG 2
    %defstr %%s %2
    %substr %%c %%s 1
    %if %%c == '&'
        %substr %%t %%s 2,-1
        %deftok %%e %%t
        lea %1, %%e
    %else
        %ifnidn %1, %2
            mov %1, %2
        %endif
    %endif
%endmacro

%define XWR_0 rcx
%define XWR_1 rdx
%define XWR_2 r8
%define XWR_3 r9
%macro WIN 1-*
    %define %%f %[IATP]%1
    %assign %%i 0
    %rep %0 - 1
        %rotate 1
        %if %%i < 4
            X_ARG XWR_%[%%i], %1
        %else
            X_ARG rax, %1
            mov [rsp + 8 * %%i], rax
        %endif
        %assign %%i %%i + 1
    %endrep
    call [rel %%f]
%endmacro

%define NR_read 0
%define NR_write 1
%define NR_openat 257
%define NR_close 3
%define NR_lseek 8
%define NR_faccessat 269
%define NR_clone 56
%define NR_execve 59
%define NR_wait4 61
%define NR_mkdirat 258
%define NR_unlinkat 263
%define NR_exit_group 231
%define NR_mmap 9

%define XSR_0 rdi
%define XSR_1 rsi
%define XSR_2 rdx
%define XSR_3 r10
%define XSR_4 r8
%define XSR_5 r9
%macro SYS 1-*
    %assign %%nr NR_%1
    %assign %%i 0
    %rep %0 - 1
        %rotate 1
        %assign %%j 0
        %rep %%i
            %ifidni %1, XSR_%[%%j]
                %error register argumen SYS udah ketimpa argumen sebelumnya
            %endif
            %assign %%j %%j + 1
        %endrep
        X_ARG XSR_%[%%i], %1
        %assign %%i %%i + 1
    %endrep
    mov eax, %%nr
    syscall
%endmacro

%macro ENTRY 0
%ifdef OS_LINUX
    mov rax, rsp
%endif
    and rsp, -16
    sub rsp, 80
%endmacro

%macro ALIGN_CODE 0
%endmacro

; r32 = r32 * r32, lompat ke %3 kalo ga muat di 32-bit bertanda
%macro IMULO 3
    imul %1, %2
    jo %3
%endmacro
