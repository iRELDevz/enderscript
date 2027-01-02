; header PE / ELF compilernya sendiri. nasm -f bin langsung jadi exe, ga perlu linker.
; layout: header, satu section kode (sekalian teks konstan + import), terus data kosong (bss).

; tempat buat kode + teks konstan. kepenuhan: buildnya gagal (dicek di ujung ender.asm), tinggal digedein
%ifdef CPU_X86
%define TEXT_MAX 0xA0000
%else
%define TEXT_MAX 0x80000
%endif

%ifdef OS_WINDOWS

%define TEXT_RVA 0x1000
%ifdef CPU_X86
%define BASE 0x400000
%else
%define BASE 0x140000000
%endif
%define HEAD_SIZE 0x200
%define BSS_OFF TEXT_MAX
%define RVA(x) ((x) - text_start + TEXT_RVA)

%assign HEAD_VA BASE
section .head start=0 vstart=HEAD_VA align=1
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
    dw 2
    dd 0, 0, 0
    dw opt_end - opt_start
%ifdef CPU_X86
    dw 0x0103
%else
    dw 0x0022
%endif
opt_start:
%ifdef CPU_X86
    dw 0x10B
%else
    dw 0x20B
%endif
    db 1, 0
    dd TEXT_FILE, 0, BSS_SIZE
    dd RVA(start), TEXT_RVA
%ifdef CPU_X86
    dd TEXT_RVA + BSS_OFF
    dd BASE
%else
    dq BASE
%endif
    dd 0x1000, 0x200
    dw 6, 0, 0, 0, 6, 0
    dd 0
    dd TEXT_RVA + BSS_OFF + ((BSS_SIZE + 0xFFF) & ~0xFFF)
    dd HEAD_SIZE, 0
    dw 3
%ifdef CPU_X86
    dw 0x8100
    dd 0x400000, 0x10000, 0x100000, 0x1000
%else
    dw 0x8160
    dq 0x400000, 0x10000, 0x100000, 0x1000
%endif
    dd 0, 16
    dd 0, 0
    dd RVA(imp_dir), imp_dir_end - imp_dir
    times 10 dd 0, 0
    dd RVA(iat_start), iat_end - iat_start
    times 3 dd 0, 0
opt_end:
    db ".text", 0, 0, 0
    dd TEXT_MAX, TEXT_RVA, TEXT_FILE, HEAD_SIZE
    dd 0, 0, 0, 0x60000020
    db ".bss", 0, 0, 0, 0
    dd BSS_SIZE, TEXT_RVA + BSS_OFF, 0, 0
    dd 0, 0, 0, 0xC0000080
    times HEAD_SIZE - ($ - $$) db 0

%assign HEAD_LEN HEAD_SIZE
%assign TEXT_VA BASE + TEXT_RVA
section .text start=HEAD_LEN vstart=TEXT_VA align=1
text_start:

%else

%define BASE 0x400000
%ifdef CPU_X86
%define HEAD_SIZE (52 + 3 * 32)
%else
%define HEAD_SIZE (64 + 3 * 56)
%endif
%define BSS_OFF (TEXT_MAX - HEAD_SIZE)

%assign HEAD_VA BASE
section .head start=0 vstart=HEAD_VA align=1
%ifdef CPU_X86
    db 0x7F, "ELF", 1, 1, 1, 0
    dq 0
    dw 2, 3
    dd 1, start, 52, 0, 0
    dw 52, 32, 3, 0, 0, 0
    dd 1, 0, BASE, BASE, HEAD_SIZE + TEXT_FILE, HEAD_SIZE + TEXT_FILE, 5, 0x1000
    dd 1, 0, BASE + TEXT_MAX, BASE + TEXT_MAX, 0, BSS_SIZE, 6, 0x1000
    dd 0x6474E551, 0, 0, 0, 0, 0, 6, 16
%else
    db 0x7F, "ELF", 2, 1, 1, 0
    dq 0
%ifdef CPU_X64
    dw 2, 62
%else
    dw 2, 183
%endif
    dd 1
    dq start, 64, 0
    dd 0
    dw 64, 56, 3, 0, 0, 0
    dd 1, 5
    dq 0, BASE, BASE, HEAD_SIZE + TEXT_FILE, HEAD_SIZE + TEXT_FILE, 0x10000
    dd 1, 6
    dq 0, BASE + TEXT_MAX, BASE + TEXT_MAX, 0, BSS_SIZE, 0x10000
    dd 0x6474E551, 6
    dq 0, 0, 0, 0, 0, 16
%endif

%assign HEAD_LEN HEAD_SIZE
%assign TEXT_VA BASE + HEAD_SIZE
section .text start=HEAD_LEN vstart=TEXT_VA align=1
text_start:

%endif

; bss: label-nya angka relatif ke text_start, jadi bisa dihitung langsung sama nasm
bss_e0 equ text_start + BSS_OFF
%assign BSS_N 0
%macro BSS 0
    absolute bss_e%[BSS_N]
%endmacro
%macro CODE 0
    %assign BSS_N BSS_N + 1
    resb (-($ - bss_e0)) & 15
    bss_e%[BSS_N]:
    section .text
    ALIGN_CODE
%endmacro
; teks konstan ditaro di section kode juga
%macro RODATA 0
%endmacro
%macro CODE_AFTER_RODATA 0
    ALIGN_CODE
%endmacro
