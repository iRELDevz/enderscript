; cetakan program hasil: header, import, sama fungsi runtime. compiler tinggal nyalin ini,
; nambahin teks + kode mesin di belakangnya, terus ngisi beberapa angka di header.
;
; susunan di memori: header | data runtime (tetap) | kode | variabel program
; fungsi runtime ngebolehin yang manggil nyimpen apa aja di register selain rax rcx rdx.
; di sini r8 ke atas ga dipake sama sekali, biar x86 kebagian register asli semua.

%define S_RVA   0x10000         ; data runtime
%define T_RVA   0x80000         ; kode
%define P_HEAD  0x200
%ifdef OS_WINDOWS
%define T_OFF   0
%else
%define T_OFF   P_HEAD
%endif
%ifdef CPU_ARM64
%ifdef OS_WINDOWS
%define P_BASE  0x140000000
%endif
%endif
%ifndef P_BASE
%define P_BASE  0x400000
%endif

%define OUT_SIZE 65536
%define RD_SIZE  65536
%define IN_CHUNK 0x400000
%define WIDE_MAX (RD_SIZE / 3)       ; satu huruf utf-16 paling banyak jadi 3 byte
%define STK_TOP  (T_RVA - S_RVA - 64)
%define MAX_FRAME 0x20000

; alamat label cetakan di program hasil
%define PRVA(x) ((x) - tp_text + T_RVA + T_OFF)
%define PVA(x) (P_BASE + PRVA(x))

RODATA
    align 16, db 0
tp_start:
%ifdef OS_WINDOWS
    db "MZ"
    times 0x3C - 2 db 0
    dd 0x40
    db "PE", 0, 0
%ifdef CPU_X64
    dw 0x8664
%elifdef CPU_ARM64
    dw 0xAA64
%else
    dw 0x14C
%endif
    dw 3
    dd 0, 0, 0
    dw tp_opt_end - tp_opt
%ifdef CPU_X86
    dw 0x0103
%elifdef CPU_X64
    dw 0x0023
%else
    dw 0x0022
%endif
tp_opt:
%ifdef CPU_X86
    dw 0x10B
%else
    dw 0x20B
%endif
    db 1, 2
tp_code_size:
    dd 0, 0, 0
tp_entry:
    dd 0, T_RVA
%ifdef CPU_X86
    dd 0
    dd P_BASE
%else
    dq P_BASE
%endif
    dd 0x10000, 0x200
    dw 6, 0, 0, 0, 6, 0
    dd 0
tp_image_size:
    dd 0, P_HEAD, 0
    dw 3
%ifdef CPU_ARM64
    dw 0x8160
%else
    dw 0x8100
%endif
%ifdef CPU_X86
tp_stack:
    dd 0x100000, 0x2000, 0x100000, 0x1000
%else
tp_stack:
    dq 0x100000, 0x2000, 0x100000, 0x1000
%endif
    dd 0, 16
    dd 0, 0
tp_imports:
    dd PRVA(p_imp_dir), p_imp_end - p_imp_dir
    times 10 dd 0, 0
tp_iat:
    dd PRVA(p_iat), p_iat_end - p_iat
    times 3 dd 0, 0
tp_opt_end:
    db ".state", 0, 0
    dd T_RVA - S_RVA, S_RVA, 0, 0, 0, 0, 0, 0xC0000080
    db ".text", 0, 0, 0
tp_text_vsize:
    dd 0, T_RVA
tp_text_raw:
    dd 0, P_HEAD, 0, 0, 0, 0x60000020
    db ".bss", 0, 0, 0, 0
tp_data_size:
    dd 0
tp_data_rva:
    dd 0, 0, 0, 0, 0, 0, 0xC0000080
%else
    db 0x7F, "ELF"
%ifdef CPU_X86
    db 1, 1, 1, 0
    dq 0
    dw 2, 3
    dd 1
tp_entry:
    dd 0, 52, 0, 0
    dw 52, 32, 4, 0, 0, 0
    dd 1, 0, P_BASE + S_RVA, P_BASE + S_RVA, 0, T_RVA - S_RVA, 6, 0x10000
    dd 1, 0, P_BASE + T_RVA, P_BASE + T_RVA
tp_text_vsize:
    dd 0, 0, 5, 0x10000
    dd 1, 0
tp_data_rva:
    dd 0, 0, 0
tp_data_size:
    dd 0, 6, 0x10000
    dd 0x6474E551, 0, 0, 0, 0, 0, 6, 16
%else
    db 2, 1, 1, 0
    dq 0
%ifdef CPU_X64
    dw 2, 62
%else
    dw 2, 183
%endif
    dd 1
tp_entry:
    dq 0, 64, 0
    dd 0
    dw 64, 56, 4, 0, 0, 0
    dd 1, 6
    dq 0, P_BASE + S_RVA, P_BASE + S_RVA, 0, T_RVA - S_RVA, 0x10000
    dd 1, 5
    dq 0, P_BASE + T_RVA, P_BASE + T_RVA
tp_text_vsize:
    dq 0, 0, 0x10000
    dd 1, 6
    dq 0
tp_data_rva:
    dq 0, 0, 0
tp_data_size:
    dq 0, 0x10000
    dd 0x6474E551, 6
    dq 0, 0, 0, 0, 0, 16
%endif
%endif
    times P_HEAD - ($ - tp_start) db 0
    align 4, db 0
tp_text:

; data runtime. di x64/arm64 jaraknya ke kode selalu sama, di x86 alamatnya langsung
%ifdef CPU_X86
%define PST(x) (P_BASE + S_RVA + (x))
%define PL(x) PVA(x)
%else
%define PST(x) (tp_text - T_RVA - T_OFF + S_RVA + (x))
%define PL(x) x
%endif
p_outlen equ PST(0)
p_stdout equ PST(8)
p_stdin  equ PST(16)
p_inpos  equ PST(24)            ; tempat teks input berikutnya
p_inend  equ PST(32)
p_rdpos  equ PST(40)
p_rdlen  equ PST(44)
p_rdbom  equ PST(48)
p_line   equ PST(52)
p_got    equ PST(56)
p_pat    equ PST(64)            ; pola 16 byte buat ngisi array
p_vsb    equ PST(80)
p_outcon equ PST(96)            ; bukan nol = langsung ke layar / dari keyboard, bukan file atau pipe
p_incon  equ PST(100)
p_dec    equ PST(104)           ; huruf yang bytenya baru dateng sebagian + sisa bytenya
p_need   equ PST(108)
%define S_CALM 60               ; (ditulis kode yang dihasilin) partisi yang ga nuker apa-apa, berturut-turut
%define S_SLIM 112              ; (ditulis kode yang dihasilin) rekursi: stack ga boleh lewat sini
%define S_HASV 120              ; hasil ngecek avx2, buat fungsi yang ada simdnya
%define S_LINE 52
%define S_COUNT 232             ; berapa kali diulang, buat p_repeat
%define S_PAT  64
p_seed   equ PST(240)           ; isi pengacak angka
%define S_CURK 124              ; huruf ke berapa (dari nol) yang terakhir diambil p_chr_c,
%define S_CURP 236              ; byte ke berapa,
%define S_CUR  248              ; di isi teks yang mana
p_free   equ PST(0x10140)       ; tempat teks yang kosong, satu daftar tiap kelas (20 biji)
p_count  equ PST(S_COUNT)
p_out    equ PST(0x100)
p_rd     equ PST(0x10200)
p_wide   equ PST(0x20300)       ; teks utf-16 buat konsol windows
%define S_BUF 0x36000            ; (sebelumnya punya par.asm)
p_buf    equ PST(S_BUF)            ; teks dari kode luar, sebelum disalin (64 KB)
%define S_TC  0x460C0            ; punya cut.asm
p_tc     equ PST(S_TC)
p_new    equ PST(0x460F0)       ; hasil p_map
p_big    equ PST(0x46278)       ; sama kayak fl_big
%define S_NET 0x46100            ; punya net.asm
p_stack  equ PST(STK_TOP)
%ifdef CPU_X86
pc_true  equ PL(pt_true)
pc_false equ PL(pt_false)
pc_null  equ PL(pt_null)
pc_dig   equ PL(pt_digits)
pc_divz  equ PL(pt_divz)
pc_index equ PL(pt_index)
pc_big   equ PL(pt_big)
pc_wide  equ PL(pt_wide)
pc_step  equ PL(pt_step)
pc_long  equ PL(pt_long)
pc_nl    equ PL(pt_nl)
%else
%define pc_true  pt_true
%define pc_false pt_false
%define pc_null  pt_null
%define pc_dig   pt_digits
%define pc_divz  pt_divz
%define pc_index pt_index
%define pc_big   pt_big
%define pc_wide  pt_wide
%define pc_step  pt_step
%define pc_long  pt_long
%define pc_nl    pt_nl
%endif

%ifdef OS_WINDOWS
%macro P_IMPORTS 1-*
%ifdef CPU_X86
%define %%w dd
%else
    align 8, db 0
%define %%w dq
%endif
p_iat:
%rep %0
pr_%1: %%w PRVA(p_imp_%1)
%rotate 1
%endrep
    %%w 0
p_iat_end:
p_ilt:
%rep %0
    %%w PRVA(p_imp_%1)
%rotate 1
%endrep
    %%w 0
p_imp_dir:
    dd PRVA(p_ilt), 0, 0, PRVA(p_dll), PRVA(p_iat)
    dd 0, 0, 0, 0, 0
p_imp_end:
p_dll: db "kernel32.dll", 0
%rep %0
    align 2, db 0
p_imp_%1: dw 0
    db %str(%1), 0
%ifdef CPU_X86
iatp_%1 equ PVA(pr_%1)
%else
%define iatp_%1 pr_%1
%endif
%rotate 1
%endrep
%endmacro
    P_IMPORTS GetStdHandle, WriteFile, ReadFile, VirtualAlloc, ExitProcess, GetConsoleMode, WriteConsoleW, ReadConsoleW
%endif
%define IATP iatp_
%define VSB p_vsb

pt_true  db "true"
pt_false db "false"
pt_null  db "null"
pt_nl    db NL_BYTES
pt_divz  db "runtime error: division by zero on line "
pt_divz_len equ $ - pt_divz
pt_index db "runtime error: array index out of range on line "
pt_index_len equ $ - pt_index
pt_wide  db "runtime error: text is longer than 16000000 bytes on line "
pt_wide_len equ $ - pt_wide
pt_big   db "runtime error: out of memory on line "
pt_big_len equ $ - pt_big
pt_step  db "runtime error: range step is 0 on line "
pt_step_len equ $ - pt_step
pt_long  db "runtime error: range is longer than 2147483647 on line "
pt_long_len equ $ - pt_long
pt_digits:
%assign d 0
%rep 100
    db '0' + d / 10, '0' + d % 10
%assign d d + 1
%endrep
CODE_AFTER_RODATA

; salin 16 byte dari [%2] ke [%1]
%ifdef CPU_ARM64
%macro COPY16 2
    dd 0xA9400000 | (17 << 10) | (A_%2 << 5) | 16
    dd 0xA9000000 | (17 << 10) | (A_%1 << 5) | 16
%endmacro
%macro COPY64 2
    %assign %%i 0
    %rep 4
    dd 0xA9400000 | %%i << 15 | (17 << 10) | (A_%2 << 5) | 16
    dd 0xA9000000 | %%i << 15 | (17 << 10) | (A_%1 << 5) | 16
    %assign %%i %%i + 2
    %endrep
%endmacro
%else
%macro COPY16 2
    movups xmm0, [%2]
    movups [%1], xmm0
%endmacro
%macro COPY64 2
    %assign %%i 0
    %rep 4
    movups xmm0, [%2 + %%i]
    movups [%1 + %%i], xmm0
    %assign %%i %%i + 16
    %endrep
%endmacro
%endif

; register yang rusak kalo manggil OS, di luar rax rcx rdx rbx rsi rdi
%macro OS_SAVE 0
    push rax
    push rcx
    push rdx
    push rbx
    push rsi
    push rdi
%ifdef CPU_X64
    push r8
    push r9
    push r10
    push r11
%elifdef CPU_X86
    PUSH ebp
    PUSH ebp
%else
    dd 0xA9BF0780, 0xA9BF0F82, 0xA9BF1784, 0xA9BF1F86   ; stp x0,x1 .. x6,x7, [x28, -16]!
    dd 0xA9BF378C, 0xA9BF3F8E                           ; stp x12,x13 x14,x15
    %ifdef OS_WINDOWS
    ; windows boleh ngerusak register simd: stp q0,q1 .. q6,q7 q16,q17 .. q28,q29
        %assign i 0
        %rep 15
            %if i < 8 || i >= 16
    dd 0xADBF0380 | (i + 1) << 10 | i
            %endif
            %assign i i + 2
        %endrep
    %endif
%endif
    mov rbx, rsp
    and rsp, -16
    sub rsp, 64
%endmacro
%macro OS_LOAD 0
    mov rsp, rbx
%ifdef CPU_X64
    pop r11
    pop r10
    pop r9
    pop r8
%elifdef CPU_X86
    POP ebp
    POP ebp
%else
    %ifdef OS_WINDOWS
        %assign i 28
        %rep 15
            %if i < 8 || i >= 16
    dd 0xACC10380 | (i + 1) << 10 | i
            %endif
            %assign i i - 2
        %endrep
    %endif
    dd 0xA8C13F8E, 0xA8C1378C
    dd 0xA8C11F86, 0xA8C11784, 0xA8C10F82, 0xA8C10780
%endif
    pop rdi
    pop rsi
    pop rbx
    pop rdx
    pop rcx
    pop rax
%endmacro

; dipanggil paling awal. eax = byte stack yang dibutuhin program
p_init:
%ifdef CPU_ARM64
    lea rsp, [p_stack]
    sub rsp, rax
%else
    pop rbx
    and rsp, -16
.probe:
    cmp eax, 4096
    jb .last
    sub rsp, 4096
    test [rsp], eax
    sub eax, 4096
    jmp .probe
.last:
    sub rsp, rax
%endif
%ifdef OS_WINDOWS
    push rbx
    push rbx
    sub rsp, 64
    WIN GetStdHandle, -11
    mov [p_stdout], rax
    WIN GetConsoleMode, rax, &[p_outcon]
    add rsp, 64
    pop rbx
    pop rbx
%endif
%ifdef CPU_ARM64
    ret
%else
    jmpr rbx
%endif

; kosongin buffer output. semua register aman
p_flush:
    cmp dword [p_outlen], 0
    je .r
    OS_SAVE
%ifdef OS_WINDOWS
    mov rsi, [p_stdout]
%else
    mov esi, 1
%endif
    call p_send
    OS_LOAD
.r:
    ret

; kirim isi buffer ke handle rsi
p_send:
    sub rsp, 72
%ifdef OS_WINDOWS
    cmp dword [p_outcon], 0
    jne .con
    mov edi, [p_outlen]
    WIN WriteFile, rsi, &[p_out], rdi, &[rsp + 48], 0
    jmp .sent
    ; konsol: utf-8 dituker ke utf-16 dulu, soalnya byte mentah dibaca pake codepage konsolnya
.con:
    mov [rsp + 56], rbx
    lea rsi, [p_out]
    mov ebx, [p_outlen]
    add rbx, rsi
    mov eax, [p_dec]
    mov ecx, [p_need]
.part:
    lea rdi, [p_wide]
.l:
    cmp rsi, rbx
    jae .show
    lea rdx, [p_wide + WIDE_MAX * 2 - 4]
    cmp rdi, rdx
    ja .show
    movzx edx, byte [rsi]
    test ecx, ecx
    jnz .more
    inc rsi
    mov eax, edx
    cmp edx, 0x80
    jb .put
    cmp edx, 0xC2                   ; c0 sama c1 ga pernah sah
    jb .bad
    inc ecx
    and eax, 0x1F
    cmp edx, 0xE0
    jb .l
    inc ecx
    and eax, 0x0F
    cmp edx, 0xF0
    jb .l
    inc ecx
    and eax, 7
    cmp edx, 0xF8
    jb .l
.bad:
    xor ecx, ecx
    mov eax, 0xFFFD
    jmp .put
.more:
    xor edx, 0x80
    cmp edx, 0x40
    jae .bad
    inc rsi
    shl eax, 6
    or eax, edx
    dec ecx
    jnz .l
    cmp eax, 0x10000
    jb .put
    cmp eax, 0x10FFFF
    ja .bad
    sub eax, 0x10000
    mov edx, eax
    shr edx, 10
    add edx, 0xD800
    mov [rdi], dx
    add rdi, 2
    and eax, 0x3FF
    add eax, 0xDC00
.put:
    mov [rdi], ax
    add rdi, 2
    jmp .l
.show:
    mov [p_dec], eax
    mov [p_need], ecx
    lea rdx, [p_wide]
    sub rdi, rdx
    shr rdi, 1
    jz .shown
    mov rax, [p_stdout]
    WIN WriteConsoleW, rax, &[p_wide], rdi, &[rsp + 48], 0
    mov eax, [p_dec]
    mov ecx, [p_need]
    jmp .part
.shown:
    mov rbx, [rsp + 56]
.sent:
%else
    push rbx
    lea rbx, [p_out]
.l:
    mov edi, [p_outlen]
    test edi, edi
    jz .d
    push rsi
%ifdef CPU_X64
    mov edx, edi
    mov edi, esi
    mov rsi, rbx
    mov eax, 1
    syscall
%else
    SYS write, rsi, rbx, rdi
%endif
    pop rsi
    test eax, eax
    jle .d
    add rbx, rax
    mov ecx, [p_outlen]
    sub ecx, eax
    mov [p_outlen], ecx
    jmp .l
.d:
    pop rbx
%endif
    mov dword [p_outlen], 0
    add rsp, 72
    ret

; selesai normal
p_exit:
    call p_flush
    xor esi, esi
p_quit:
    and rsp, -16
    sub rsp, 64
%ifdef OS_WINDOWS
    WIN ExitProcess, rsi
%else
    SYS exit_group, rsi
%endif

; edx = baris. ga balik
p_div_zero:
    lea rcx, [pc_divz]
    mov eax, pt_divz_len
    jmp p_fail
p_step:
    lea rcx, [pc_step]
    mov eax, pt_step_len
    jmp p_fail
p_long:
    lea rcx, [pc_long]
    mov eax, pt_long_len
    jmp p_fail
p_index:
    lea rcx, [pc_index]
    mov eax, pt_index_len
p_fail:
    call p_flush
    push rdx
    push rdx
    mov edx, eax
    call p_text
    pop rdx
    pop rax
    mov edx, NL_LEN
    lea rcx, [pc_nl]
p_fail_line:
    call p_int                      ; use>>: dituker ke c_where
%ifdef OS_WINDOWS
    and rsp, -16
    sub rsp, 64
    WIN GetStdHandle, -12
    mov rsi, rax
    mov dword [p_outcon], 0         ; pesannya ascii semua, ga perlu dituker
%else
    mov esi, 2
%endif
    call p_send
    mov esi, 1
    jmp p_quit

; rcx = teks, rdx = panjang (15 byte sesudahnya harus boleh dibaca)
p_text:
    mov eax, [p_outlen]
    cmp rdx, 16
    ja .long
    cmp eax, OUT_SIZE - 16
    ja .long
    push rbx
    lea rbx, [p_out]
    add rbx, rax
    COPY16 rbx, rcx
    pop rbx
    add eax, edx
    mov [p_outlen], eax
    ret
.long:
    push rbx
    push rsi
    push rdi
    mov rsi, rcx
    mov rdi, rdx
.chunk:
    test rdi, rdi
    jz .done
    mov eax, [p_outlen]
    mov edx, OUT_SIZE
    sub edx, eax
    jnz .room
    call p_flush
    jmp .chunk
.room:
    cmp rdx, rdi
    jbe .count
    mov edx, edi
.count:
    lea rbx, [p_out]
    add rbx, rax
    add eax, edx
    mov [p_outlen], eax
    mov rcx, rsi
    add rsi, rdx
    sub rdi, rdx
    ; buffer dilebihin 64 byte, jadi blok terakhir boleh kelewat
.block:
    COPY16 rbx, rcx
    add rbx, 16
    add rcx, 16
    sub rdx, 16
    ja .block
    jmp .chunk
.done:
    pop rdi
    pop rsi
    pop rbx
    ret

; eax = angka, rcx = teks sambungan (16 byte harus boleh dibaca), edx = panjangnya (0..16)
p_int:
    push rbx
    push rsi
    push rdi
    mov esi, [p_outlen]
    cmp esi, OUT_SIZE - 32
    ja .full
.go:
    lea rdi, [p_out]
    lea rbx, [rdi + rsi]
    test eax, eax
    jns .pos
    mov byte [rbx], '-'
    inc rbx
    neg eax
.pos:
    ; rbx = ujung angkanya
    cmp eax, 10000
    jae .big
    cmp eax, 100
    jae .d34
    inc rbx
    cmp eax, 10
    jb .counted
    inc rbx
    jmp .counted
.d34:
    add rbx, 3
    cmp eax, 1000
    jb .counted
    inc rbx
    jmp .counted
.big:
    cmp eax, 1000000
    jae .d7
    add rbx, 5
    cmp eax, 100000
    jb .counted
    inc rbx
    jmp .counted
.d7:
    add rbx, 7
    cmp eax, 10000000
    jb .counted
    inc rbx
    cmp eax, 100000000
    jb .counted
    inc rbx
    cmp eax, 1000000000
    jb .counted
    inc rbx
.counted:
    COPY16 rbx, rcx
    lea rcx, [rbx + rdx]
    sub rcx, rdi
    mov [p_outlen], ecx
    lea rdi, [pc_dig]
    mov ecx, 0x51EB851F
.pair:
    cmp eax, 100
    jb .last
    mov esi, eax
    mul ecx
    shr edx, 5
    mov eax, edx
    imul edx, edx, 100
    sub esi, edx
    movzx edx, word [rdi + rsi * 2]
    sub rbx, 2
    mov [rbx], dx
    jmp .pair
.last:
    cmp eax, 10
    jb .one
    movzx edx, word [rdi + rax * 2]
    mov [rbx - 2], dx
    pop rdi
    pop rsi
    pop rbx
    ret
.one:
    add eax, '0'
    mov [rbx - 1], al
    pop rdi
    pop rsi
    pop rbx
    ret
.full:
    call p_flush
    xor esi, esi
    jmp .go

; eax = 0/1
p_bool:
    mov edx, 5
    lea rcx, [pc_false]
    test eax, eax
    jz p_text
    mov edx, 4
    lea rcx, [pc_true]
    jmp p_text

; rcx = alamat variabel teks (pointer, panjang)
p_str:
    mov edx, [rcx + 8]
    mov rcx, [rcx]
    test rcx, rcx
    jnz p_text
    mov edx, 4
    lea rcx, [pc_null]
    jmp p_text

; rcx = alamat teks a, rdx = alamat teks b -> eax = 1 kalo sama
p_str_eq:
    push rbx
    mov eax, [rdx + 8]
    mov rdx, [rdx]
    test rdx, rdx
    jnz p_eq
    ; b null: a juga harus null
    cmp qword [rcx], 0
    jne p_eq_no
    jmp p_eq_yes
; rcx = alamat teks a, rdx = teks konstan, eax = panjangnya -> eax
p_str_lit:
    push rbx
p_eq:
    mov ebx, [rcx + 8]
    mov rcx, [rcx]
    test rcx, rcx
    jz p_eq_no
    cmp ebx, eax
    jne p_eq_no
.l:
    sub ebx, 4
    jb .tail
    mov eax, [rcx]
    cmp eax, [rdx]
    jne p_eq_no
    add rcx, 4
    add rdx, 4
    jmp .l
.tail:
    add ebx, 4
.t:
    test ebx, ebx
    jz p_eq_yes
    mov al, [rcx]
    cmp al, [rdx]
    jne p_eq_no
    inc rcx
    inc rdx
    dec ebx
    jmp .t
p_eq_yes:
    mov eax, 1
    pop rbx
    ret
p_eq_no:
    xor eax, eax
    pop rbx
    ret

; isi array: rcx = tujuan (kelipatan 16), rdx = byte (> 0, dibuletin ke 16), eax = pola 4 byte
p_fill:
    mov [p_pat], eax
    mov [p_pat + 4], eax
    mov [p_pat + 8], eax
    mov [p_pat + 12], eax
    lea rax, [p_pat]
; sama, tapi polanya 16 byte di [rax]
p_fill16:
    COPY16 rcx, rax
    add rcx, 16
    sub rdx, 16
    ja p_fill16
    ret

; baca satu baris dari stdin, edx = baris program.
; balik rax = teksnya (0 kalo inputnya abis), rcx = panjang. sesudah teksnya dikasih \n
p_read_line:
    push rbx
    push rsi
    push rdi
    mov [p_line], edx
    mov rdi, [p_inpos]
    lea rax, [rdi + RD_SIZE + 64]
    cmp rax, [p_inend]
    ja .more
    test rdi, rdi
    jnz .have
.more:
    call p_chunk
    mov rdi, [p_inpos]
.have:
    xor esi, esi
    mov dword [p_got], 0
.scan:
    mov ecx, [p_rdpos]
    mov edx, [p_rdlen]
    cmp ecx, edx
    jae .refill
    mov dword [p_got], 1
    lea rbx, [p_rd]
.cl:
    movzx eax, byte [rbx + rcx]
    inc ecx
    cmp eax, 10
    je .nl
    cmp esi, 65535
    jae .skip
    mov [rdi + rsi], al
    inc esi
.skip:
    cmp ecx, edx
    jb .cl
    mov [p_rdpos], ecx
.refill:
    call p_refill
    test eax, eax
    jnz .scan
    cmp dword [p_got], 0
    jne .done
    xor eax, eax
    xor ecx, ecx
    jmp .ret
.nl:
    mov [p_rdpos], ecx
.done:
    test esi, esi
    jz .out
    lea rax, [rdi + rsi]
    cmp byte [rax - 1], 13
    jne .out
    dec esi
.out:
    mov rax, rdi
    mov ecx, esi
    lea rdx, [rdi + rsi]
    mov byte [rdx], 10
.ret:
    pop rdi
    pop rsi
    pop rbx
    ret

; tempat baru buat teks input. rdi rusak
p_chunk:
    push rax
    mov edi, IN_CHUNK
    call p_map
    mov [p_inpos], rax
    add rax, rdi
    mov [p_inend], rax
    pop rax
    ret

; rax = rdi byte baru dari OS
p_map:
    OS_SAVE
%ifdef OS_WINDOWS
    WIN VirtualAlloc, 0, rdi, 0x3000, 4
    test rax, rax
    jz .full
%else
    mov rsi, rdi                    ; rdi ketimpa modal pertamanya
    SYS mmap, 0, rsi, 3, 0x22, -1, 0
    cmp rax, -4096
    ja .full
%endif
    mov [p_new], rax
    OS_LOAD
    mov rax, [p_new]
    ret
.full:
    mov edx, [p_line]
    lea rcx, [pc_big]
    mov eax, pt_big_len
    jmp p_fail

; isi ulang buffer baca. eax = 0 kalo udah abis
p_refill:
    call p_flush
    OS_SAVE
%ifdef OS_WINDOWS
    mov rsi, [p_stdin]
    test rsi, rsi
    jnz .h
    WIN GetStdHandle, -10
    mov [p_stdin], rax
    mov rsi, rax
    WIN GetConsoleMode, rsi, &[p_incon]
.h:
    mov dword [rsp + 48], 0
    cmp dword [p_incon], 0
    jne .key
    WIN ReadFile, rsi, &[p_rd], RD_SIZE, &[rsp + 48], 0
    mov ecx, 0
    test eax, eax
    jz .set
    mov ecx, [rsp + 48]
    jmp .set
    ; keyboard: windows ngasih utf-16, dituker ke utf-8 biar sama kayak input dari file
.key:
    WIN ReadConsoleW, rsi, &[p_wide], WIDE_MAX - 1, &[rsp + 48], 0
    mov ecx, 0
    test eax, eax
    jz .set
    mov ecx, [rsp + 48]
    test ecx, ecx
    jz .set
    ; kepotong di tengah huruf yang makan dua tempat: ambil satu lagi
    lea rdi, [p_wide]
    lea rdi, [rdi + rcx * 2]
    movzx eax, word [rdi - 2]
    and eax, 0xFC00
    cmp eax, 0xD800
    jne .whole
    mov dword [rsp + 52], 0
    WIN ReadConsoleW, rsi, rdi, 1, &[rsp + 52], 0
    mov ecx, [rsp + 48]
    add ecx, [rsp + 52]
.whole:
    lea rsi, [p_wide]
    lea rdi, [p_rd]
    ; ctrl+z di awal baris artinya inputnya abis
    cmp word [rsi], 26
    jne .u
    xor ecx, ecx
.u:
    test ecx, ecx
    jz .typed
    movzx eax, word [rsi]
    add rsi, 2
    dec ecx
    cmp eax, 0x80
    jb .u1
    mov edx, eax
    cmp eax, 0x800
    jb .u2
    and edx, 0xFC00
    cmp edx, 0xD800
    jne .u3
    test ecx, ecx
    jz .u3
    movzx edx, word [rsi]
    sub edx, 0xDC00
    cmp edx, 0x400
    jae .u3
    add rsi, 2
    dec ecx
    sub eax, 0xD800
    shl eax, 10
    lea eax, [rax + rdx + 0x10000]
    mov edx, eax
    shr edx, 18
    or edx, 0xF0
    mov [rdi], dl
    inc rdi
    mov edx, eax
    shr edx, 12
    and edx, 0x3F
    or edx, 0x80
    jmp .um
.u3:
    mov edx, eax
    shr edx, 12
    or edx, 0xE0
.um:
    mov [rdi], dl
    inc rdi
    mov edx, eax
    shr edx, 6
    and edx, 0x3F
    or edx, 0x80
    jmp .ul
.u2:
    shr edx, 6
    or edx, 0xC0
.ul:
    mov [rdi], dl
    inc rdi
    and eax, 0x3F
    or eax, 0x80
.u1:
    mov [rdi], al
    inc rdi
    jmp .u
.typed:
    lea rcx, [p_rd]
    sub rdi, rcx
    mov ecx, edi
%else
    lea rsi, [p_rd]
%ifdef CPU_X64
    xor edi, edi
    mov edx, RD_SIZE
    xor eax, eax
    syscall
%else
    SYS read, 0, rsi, RD_SIZE
%endif
    mov ecx, eax
    test eax, eax
    jns .set
    xor ecx, ecx
%endif
.set:
    mov dword [p_rdpos], 0
    mov [p_rdlen], ecx
    ; penanda akhir biar pembacaan angka ga perlu ngecek batas
    lea rsi, [p_rd]
    mov eax, ecx
    add rax, rsi
    mov byte [rax], 10
    ; BOM utf-8 di awal bukan bagian input
    cmp dword [p_rdbom], 0
    jne .r
    mov dword [p_rdbom], 1
    cmp ecx, 3
    jb .r
    mov eax, [rsi]
    and eax, 0xFFFFFF
    cmp eax, 0xBFBBEF
    jne .r
    mov dword [p_rdpos], 3
.r:
    OS_LOAD
    mov eax, [p_rdlen]
    ret

; rcx = tujuan, edx = baris program
p_input_str:
    push rbx
    mov rbx, rcx
    call p_read_line
    mov [rbx], rax
    mov [rbx + 8], cx
    test rax, rax
    jz .r
    ; dibuletin ke 16 biar perbandingan sama salinannya cepet
    lea rax, [rax + rcx + 32]
    and rax, -16
    mov [p_inpos], rax
.r:
    pop rbx
    ret

; edx = baris program -> eax = angka di awal baris
p_input_int:
    push rbx
    push rsi
    push rdi
    mov [p_line], edx
    lea rdi, [p_rd]
    mov esi, [p_rdpos]
    add rsi, rdi
    mov ebx, [p_rdlen]
    add rbx, rdi
    cmp rsi, rbx
    jae .slow
    call p_number
    ; lewatin sisa barisnya. penanda di ujung buffer juga \n
.rest:
    cmp byte [rsi], 10
    je .nl
    inc rsi
    jmp .rest
.nl:
    cmp rsi, rbx
    jae .slow
    inc rsi
    sub rsi, rdi
    mov [p_rdpos], esi
    pop rdi
    pop rsi
    pop rbx
    ret
.slow:
    mov edx, [p_line]
    call p_read_line
    test rax, rax
    jz .r
    mov rsi, rax
    call p_number
.r:
    pop rdi
    pop rsi
    pop rbx
    ret

; angka di [rsi], berhenti di karakter pertama yang bukan angka -> eax. rcx rdx rusak
p_number:
    movzx eax, byte [rsi]
    cmp eax, ' '
    je .sp
    cmp eax, 9
    jne .sign
.sp:
    inc rsi
    jmp p_number
.sign:
    xor edx, edx
    cmp eax, '-'
    je .neg
    cmp eax, '+'
    jne .dig
    inc rsi
.dig:
    movzx eax, byte [rsi]
    sub eax, '0'
    cmp eax, 9
    ja .end
    lea edx, [rdx + rdx * 4]
    lea edx, [rax + rdx * 2]
    inc rsi
    jmp .dig
.end:
    mov eax, edx
    ret
.neg:
    inc rsi
.ndig:
    movzx eax, byte [rsi]
    sub eax, '0'
    cmp eax, 9
    ja .nend
    lea edx, [rdx + rdx * 4]
    lea edx, [rax + rdx * 2]
    inc rsi
    jmp .ndig
.nend:
    xor eax, eax
    sub eax, edx
    ret

%ifdef CPU_ARM64
    align 16, db 0
p_iota  db 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15 ; nomor lajur simd
%endif
; dari sini sampe tp_end cuma ikut di program yang nyambung teks (g_join). yang laen berenti di tp_join
tp_join:
; ---- teks yang disambung. TX_OWN itu panjang yang muat di tempatnya. kalo bukan nol, isinya punya dia
; sendiri: boleh ditambahin di situ juga, dan ga ada variabel lain yang nunjuk ke situ. yang udah ga
; kepake masuk daftar kosong, jadi loop yang nyambung terus memorinya muter di situ-situ aja

; eax = panjang + 15 (nyalinnya per 16 byte) -> edx = gede tempatnya, rcx = daftar kosongnya
p_class:
    lea rcx, [p_free]
    mov edx, 32
.l:
    cmp edx, eax
    jae .r
    add edx, edx
    add rcx, 8
    jmp .l
.r:
    ret

; tempat milik teks rcx dibalikin. rax rcx aman
p_drop:
    mov edx, [rcx + TX_OWN]
    test edx, edx
    jz .r
    push rax
    push rcx
    push rbx
    push rbx
    mov dword [rcx + TX_OWN], 0
    mov rbx, [rcx]
    lea eax, [rdx + 15]
    call p_class
    mov rax, [rcx]
    mov [rbx], rax
    mov [rcx], rbx
    pop rbx
    pop rbx
    pop rcx
    pop rax
.r:
    ret

; teks rbx dipindah ke tempat yang muat eax byte. rsi yang nunjuk ke isi lamanya ikut pindah
p_room:
    push rdi
    add eax, 15
    call p_class
    mov rax, [rcx]
    test rax, rax
    jz .fresh
    mov rdi, [rax]
    mov [rcx], rdi
.got:
    sub edx, 15
    cmp edx, TX_MAX
    jbe .cap
    mov edx, TX_MAX
.cap:
    push rdx
    push rax
    mov rdi, rax
    mov rdx, [rbx]
    mov ecx, [rbx + TX_LEN]
    ; (isi yang bukan miliknya ga ke mana-mana, jadi rsi-nya biarin. tambahannya bisa lebih panjang dari isi
    ; lamanya kalo dua-duanya potongan teks yang sama)
    cmp dword [rbx + TX_OWN], 0
    je .copy
    mov rax, rsi
    sub rax, rdx
    cmp rax, rcx
    jae .copy
    lea rsi, [rdi + rax]
.copy:
    test ecx, ecx
    jz .copied
.c:
    COPY16 rdi, rdx
    add rdi, 16
    add rdx, 16
    sub ecx, 16
    ja .c
.copied:
    mov rcx, rbx
    call p_drop
    pop rax
    pop rdx
    mov [rbx], rax
    mov [rbx + TX_OWN], edx
    pop rdi
    ret
.big:
    mov edi, edx
    call p_map
    jmp .got
.fresh:
    cmp edx, IN_CHUNK / 4
    ja .big
    mov rax, [p_inpos]
    add rax, 31
    and rax, -32
    lea rdi, [rax + rdx]
    cmp rdi, [p_inend]
    ja .chunk
    mov [p_inpos], rdi
    jmp .got
.chunk:
    call p_chunk
    jmp .fresh

; salin eax byte (minimal 1) dari rsi ke rdx, boleh kelebihan 15 byte. rax rcx rdx rsi rdi rusak
p_copy:
    cmp eax, 64
    jb .c
%ifndef CPU_ARM64
    cmp eax, 2048
    jae .big
%endif
.b:
    COPY64 rdx, rsi
    add rdx, 64
    add rsi, 64
    sub eax, 64
    jz .r
    cmp eax, 64
    jae .b
.c:
    COPY16 rdx, rsi
    add rdx, 16
    add rsi, 16
    sub eax, 16
    ja .c
.r:
    ret
%ifndef CPU_ARM64
.big:
    mov ecx, eax
    mov rdi, rdx
    rep movsb
    ret
%endif

; rcx = teks tujuan, rdx = asalnya
p_own:
    cmp dword [rdx + TX_OWN], 0
    jne .copy
    mov eax, [rdx + TX_LEN]
    mov rdx, [rdx]
; rcx = tujuan, rdx = isi yang ga bakal berubah (0 = null), eax = panjangnya
p_take:
    cmp dword [rcx + TX_OWN], 0
    jne .has
.put:
    mov [rcx], rdx
    mov [rcx + TX_LEN], eax
    ret
.has:
    test rdx, rdx
    jz .drop
    cmp eax, 16
    ja .drop
    ; pendek: tempatnya dipake terus, siapa tau ditambahin lagi
    mov [rcx + TX_LEN], eax
    mov rcx, [rcx]
    COPY16 rcx, rdx
    ret
.drop:
    push rdx
    push rdx
    call p_drop
    pop rdx
    pop rdx
    jmp .put
p_own.copy:
    cmp rcx, rdx
    je p_drop.r
    mov eax, [rdx + TX_LEN]
    cmp eax, 16
    ja .long
    cmp dword [rcx + TX_OWN], 0
    je .long
    ; pendek: muat di tempat yang udah ada
    mov [rcx + TX_LEN], eax
    mov rdx, [rdx]
    mov rcx, [rcx]
    COPY16 rcx, rdx
    ret
.long:
    mov dword [rcx + TX_LEN], 0
; rcx = teks yang ditambahin, rdx = tambahannya
p_join_var:
    mov eax, [rdx + TX_LEN]
    mov rdx, [rdx]
; rcx = teks yang ditambahin, rdx = isi tambahannya, eax = panjangnya
p_join:
    push rbx
    push rsi
    push rdi
    mov rbx, rcx
    mov rsi, rdx
    mov edx, [rbx + TX_LEN]
    add eax, edx
    mov ecx, [rbx + TX_OWN]
    test ecx, ecx
    jz .grow
    cmp eax, ecx
    ja .grow
.fit:
    mov edx, [rbx + TX_LEN]
    mov [rbx + TX_LEN], eax
    sub eax, edx
    jz .r
    add rdx, [rbx]
    call p_copy
.r:
    pop rdi
    pop rsi
    pop rbx
    ret
.grow:
    call p_need_room
    jmp .fit

; tempat teks rbx dilegain sampai muat eax byte, atau error kalo kepanjangan. rax aman
p_need_room:
    cmp eax, TX_MAX
    ja .long
    push rax
    call p_room
    pop rax
    ret
.long:
    mov edx, [p_line]
    lea rcx, [pc_wide]
    mov eax, pt_wide_len
    jmp p_fail

; rcx = teks yang ditambahin, rdx = tambahannya, diulang sebanyak p_count
p_repeat_var:
    mov eax, [rdx + TX_LEN]
    mov rdx, [rdx]
; rcx = teks yang ditambahin, rdx = isi tambahannya, eax = panjangnya
p_repeat:
    push rbx
    push rsi
    push rdi
    mov rbx, rcx
    mov ecx, [p_count]
    cmp ecx, 0
    jle p_join.r
    mov rsi, rdx
    ; totalnya
    mov edx, eax
    test eax, eax
    jz .total
    push rax
    mul ecx
    test edx, edx
    jnz p_need_room.long
    cmp eax, TX_MAX
    ja p_need_room.long
    mov edx, eax
    pop rax
.total:
    push rdx
    push rax
    mov eax, [rbx + TX_LEN]
    add eax, edx
    cmp dword [rbx + TX_OWN], 0
    je .grow
    cmp eax, [rbx + TX_OWN]
    jbe .fit
.grow:
    call p_need_room
.fit:
    mov edx, [rbx + TX_LEN]
    mov [rbx + TX_LEN], eax
    add rdx, [rbx]
    pop rax
    pop rcx                     ; semuanya yang mau diisi
    test ecx, ecx
    jz p_join.r
    ; yang pertama dari tambahannya, sisanya dilipatgandain dari yang udah keisi
    push rcx
    push rdx
    push rax
    call p_copy
.l:
    pop rax                     ; yang udah keisi
    pop rsi
    pop rcx
    mov edx, ecx
    sub edx, eax
    jz p_join.r
    push rcx
    push rsi
    lea ecx, [rax + rax]
    cmp edx, eax
    jbe .last
    push rcx
    mov ecx, eax
    lea rdx, [rsi + rcx]
    call p_copy
    jmp .l
.last:
    lea ecx, [rax + rdx]
    push rcx
    mov ecx, eax
    mov eax, edx
    lea rdx, [rsi + rcx]
    call p_copy
    jmp .l

; isi teks rcx sama rdx dituker
p_swap:
    push rbx
    mov rax, [rcx]
    mov rbx, [rdx]
    mov [rcx], rbx
    mov [rdx], rax
    mov eax, [rcx + TX_LEN]
    mov ebx, [rdx + TX_LEN]
    mov [rcx + TX_LEN], ebx
    mov [rdx + TX_LEN], eax
    mov eax, [rcx + TX_OWN]
    mov ebx, [rdx + TX_OWN]
    mov [rcx + TX_OWN], ebx
    mov [rdx + TX_OWN], eax
    pop rbx
    ret

; semua teks di rcx sepanjang rdx byte diisi teks rax
p_own_all:
    push rbx
    push rsi
    mov ebx, edx
    add rbx, rcx
    mov rsi, rax
.l:
    push rcx
    push rcx
    mov rdx, rsi
    call p_own
    pop rcx
    pop rcx
    add rcx, 16
    cmp rcx, rbx
    jb .l
    pop rsi
    pop rbx
    ret

; tempat milik semua teks di rcx sepanjang rdx byte dibalikin. rax aman
p_shed:
    push rbx
    push rbx
    mov ebx, edx
    add rbx, rcx
.l:
    call p_drop
    add rcx, 16
    cmp rcx, rbx
    jb .l
    pop rbx
    pop rbx
    ret

; sama kayak p_input_str, tapi tempat lamanya dibalikin dulu
p_own_input:
    push rdx
    push rdx
    call p_drop
    pop rdx
    pop rdx
    jmp p_input_str

; cetak teks rcx, null ga nyetak apa-apa
p_say:
    mov edx, [rcx + TX_LEN]
    mov rcx, [rcx]
    test edx, edx
    jnz p_text
    ret
%ifdef CPU_ARM64
    align 16, db 0
%endif
tp_end:
%include "rt/float.asm"
%ifdef CPU_ARM64
    align 16, db 0
%endif
tf_end:
%include "rt/extra.asm"
%ifdef CPU_ARM64
    align 16, db 0
%endif
tx_end:
%include "rt/file.asm"
%ifdef CPU_ARM64
    align 16, db 0
%endif
fl_end:
%include "rt/net.asm"
%ifdef CPU_ARM64
    align 16, db 0
%endif
tn_end:
%include "rt/cut.asm"
%ifdef CPU_ARM64
    align 16, db 0
%endif
tc_end:
xr_tab:                         ; (ga ikut disalin) yang harus dibetulin kalo rt/extra.asm maju, terus rt/cut.asm
%assign XI 0
%rep XRN
    dw ..@xr_%[XI]
%assign XI XI + 1
%endrep
CODE_AFTER_RODATA
%define IATP iat_
%define VSB vsb
%define POOL_VA PVA(tp_end)
