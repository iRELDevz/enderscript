; layanan OS buat windows. semua cpu pake file ini, bedanya cuma di makro WIN

BSS
g_hout resq 1
g_herr resq 1
CON_CAP equ 4096
con_buf resw CON_CAP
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

; ---- nama file: di dalem compiler semuanya utf-8, windows maunya utf-16. dituker pas mau manggil windows aja

; rcx = teks utf-8, rdx = panjang, r8 = tujuan. balik rax = ujung tujuan. byte yang ngaco jadi U+FFFD
FUNC utf8_16
    mov rsi, rcx
    mov rdi, rcx
    add rdi, rdx
    mov r12, r8
.l:
    cmp rsi, rdi
    jae .done
    movzx eax, byte [rsi]
    inc rsi
    cmp eax, 0x80
    jb .put
    ; ecx = byte lanjutannya ada berapa
    mov ecx, 1
    cmp eax, 0xC2                   ; c0 sama c1 ga pernah sah
    jb .bad
    mov edx, 0x1F
    cmp eax, 0xE0
    jb .lead
    inc ecx
    mov edx, 0x0F
    cmp eax, 0xF0
    jb .lead
    inc ecx
    mov edx, 7
    cmp eax, 0xF8
    jae .bad
.lead:
    and eax, edx
.more:
    cmp rsi, rdi
    jae .bad
    movzx edx, byte [rsi]
    mov ebx, edx
    and ebx, 0xC0
    cmp ebx, 0x80
    jne .bad
    inc rsi
    and edx, 0x3F
    shl eax, 6
    or eax, edx
    dec ecx
    jnz .more
    cmp eax, 0x10000
    jb .put
    cmp eax, 0x10FFFF
    ja .bad
    ; kegedean buat 16 bit: jadi dua
    sub eax, 0x10000
    mov edx, eax
    shr edx, 10
    add edx, 0xD800
    mov [r12], dx
    add r12, 2
    and eax, 0x3FF
    add eax, 0xDC00
    jmp .put
.bad:
    mov eax, 0xFFFD
.put:
    mov [r12], ax
    add r12, 2
    jmp .l
.done:
    mov rax, r12
    ENDF

; rcx = teks utf-16 berakhiran nol, rdx = tujuan (3 byte per huruf cukup). pasangan yang kepisah
; ditulis apa adanya biar pas dibalikin namanya tetep sama
FUNC utf16_8
    mov rsi, rcx
    mov rdi, rdx
.l:
    movzx eax, word [rsi]
    add rsi, 2
    test eax, eax
    jz .done
    cmp eax, 0x80
    jb .one
    cmp eax, 0x800
    jb .two
    mov ecx, eax
    and ecx, 0xFC00
    cmp ecx, 0xD800
    jne .three
    movzx edx, word [rsi]
    mov ecx, edx
    and ecx, 0xFC00
    cmp ecx, 0xDC00
    jne .three
    add rsi, 2
    sub eax, 0xD800
    shl eax, 10
    add eax, edx
    add eax, 0x10000 - 0xDC00
    mov ecx, eax
    shr ecx, 18
    or ecx, 0xF0
    mov [rdi], cl
    inc rdi
    mov ecx, eax
    shr ecx, 12
    and ecx, 0x3F
    or ecx, 0x80
    jmp .mid
.three:
    mov ecx, eax
    shr ecx, 12
    or ecx, 0xE0
.mid:
    mov [rdi], cl
    inc rdi
    mov ecx, eax
    shr ecx, 6
    and ecx, 0x3F
    or ecx, 0x80
    jmp .last
.two:
    mov ecx, eax
    shr ecx, 6
    or ecx, 0xC0
.last:
    mov [rdi], cl
    inc rdi
    and eax, 0x3F
    or eax, 0x80
.one:
    mov [rdi], al
    inc rdi
    jmp .l
.done:
    mov byte [rdi], 0
    ENDF

; rcx = nama utf-8 berakhiran nol -> rax = salinannya di utf-16
FUNC wide
    mov rsi, rcx
    call zlen
    mov rdi, rax
    lea rcx, [rax + 8]
    add rcx, rcx
    call mem_alloc
    mov rbx, rax
    mov rcx, rsi
    mov rdx, rdi
    mov r8, rbx
    call utf8_16
    mov rax, rbx
    ENDF

; rax = handle, rcx = buf, rdx = len
FUNC write_handle, 16
    mov r12, rax
    mov r13, rcx
    mov r14, rdx
    test r14, r14
    jz .done
    ; langsung ke layar: dikirim sebagai utf-16 biar kebaca di codepage apapun
    cmp r14, CON_CAP
    ja .file
    WIN GetConsoleMode, r12, &[L(8)]
    test eax, eax
    jz .file
    mov rcx, r13
    mov rdx, r14
    lea r8, [con_buf]
    call utf8_16
    lea rcx, [con_buf]
    sub rax, rcx
    shr rax, 1
    mov r14, rax
    lea r13, [con_buf]
    WIN WriteConsoleW, r12, r13, r14, &[L(0)], 0
    jmp .done
.file:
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
    call wide
    mov r12, rax
    WIN CreateFileW, r12, 0x80000000, 1, 0, 3, 0x80, 0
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
    call wide
    mov r14, rax
    WIN DeleteFileW, r14
    WIN CreateFileW, r14, 0x40000000, 0, 0, 2, 0x80, 0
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
    call wide
    mov r12, rax
    WIN CreateDirectoryW, r12, 0
    ENDF

; rcx = path program. balik eax = exit code, atau -1 kalo ga bisa dijalanin
%ifdef CPU_X86
%define SI_SIZE 68
%define PI_THREAD 4
%else
%define SI_SIZE 104
%define PI_THREAD 8
%endif
FUNC run_process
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
    mov rcx, r14
    call run_line
    ENDF

; rcx = perintah lengkap. balik eax = exit code, atau -1 kalo ga bisa dijalanin
FUNC run_line, 176
    call wide
    mov r14, rax
    lea rcx, [L(16)]
    mov edx, 144
    call mem_zero
    mov dword [L(16)], SI_SIZE
    WIN CreateProcessW, 0, r14, 0, 0, 1, 0, 0, 0, &[L(16)], &[L(128)]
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

%ifndef CPU_ARM64
; berkas rcx dirakit nasm jadi rdx, %include-nya dicari di folder r8. balik eax = exit code, atau -1 kalo
; nasm-nya ga ada
RODATA
s_nasm_1 db "nasm -f ", NASM_FORM, " -o ", '"', 0
s_nasm_2 db '" -i "', 0
s_nasm_3 db '" "', 0
s_nasm_4 db '"', 0
CODE_AFTER_RODATA
FUNC run_nasm, 64
    mov [L(16)], rcx
    mov [L(8)], rdx
    mov [L(0)], r8
    lea rax, [s_nasm_1]
    mov [L(32)], rax
    lea rax, [s_nasm_2]
    mov [L(40)], rax
    lea rax, [s_nasm_3]
    mov [L(48)], rax
    call zlen
    lea rbx, [rax * 2 + 64]
    mov rcx, [L(8)]
    call zlen
    lea rcx, [rax + rbx]
    call mem_alloc
    mov r12, rax
    mov rdi, rax
    xor esi, esi
.part:
    ; pembuka, hasilnya, folder, berkasnya
    lea rax, [L(0)]
    mov rcx, [rax + rsi * 8 + 32]
    call .put
    mov eax, 1
    sub eax, esi
    jns .which
    mov eax, 2
.which:
    lea rcx, [L(0)]
    mov rcx, [rcx + rax * 8]
    call .put
    inc esi
    cmp esi, 3
    jb .part
    lea rcx, [s_nasm_4]
    call .put
    mov rcx, r12
    call run_line
    ENDF
.put:
    mov al, [rcx]
    inc rcx
    test al, al
    jz .put_r
    mov [rdi], al
    inc rdi
    jmp .put
.put_r:
    ret
%endif

; pecah command line jadi argv
FUNC parse_args
    WIN GetCommandLineW
    mov rbx, rax
    mov ecx, 32768 * 3              ; windows ga ngasih lebih dari 32767 huruf
    call mem_alloc
    mov rsi, rax
    mov rcx, rbx
    mov rdx, rsi
    call utf16_8
    mov rcx, rsi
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
    IMPORTS GetCommandLineW, GetStdHandle, WriteFile, ReadFile, CreateFileW, GetFileSizeEx, CloseHandle, ExitProcess, CreateProcessW, WaitForSingleObject, GetExitCodeProcess, CreateDirectoryW, VirtualAlloc, DeleteFileW, GetConsoleMode, WriteConsoleW
CODE_AFTER_RODATA
