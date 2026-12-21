; EnderScript: compilernya satu source buat semua target.
;   nasm -f bin -D CPU_X64|CPU_X86|CPU_ARM64 -D OS_WINDOWS|OS_LINUX -o ender ender.asm
; hasilnya langsung exe / elf, ga perlu linker.

%define VERSION "1.2.1"

%ifdef CPU_X86
bits 32
%include "cpu/x86.inc"
%elifdef CPU_ARM64
bits 64
%include "cpu/arm64.inc"
%else
bits 64
default rel
%include "cpu/x64.inc"
%endif

%include "defs.inc"
%include "os/image.inc"

%ifdef CPU_X86
BSS
vr8  resd 1
vr9  resd 1
vr10 resd 1
vr11 resd 1
vr12 resd 1
vr13 resd 1
vr14 resd 1
vr15 resd 1
vrt  resd 1
vrs  resd 1
vfp  resd 1
vsb  resd 1
CODE
%endif

%ifdef OS_WINDOWS
%include "os/windows.asm"
%else
%include "os/linux.asm"
%endif
%include "front/base.asm"
%include "front/diag.asm"
%include "front/lexer.asm"
%include "front/parser.asm"
%include "front/sema.asm"
%include "back/stub.asm"
%include "front/main.asm"

    ALIGN_CODE
%ifdef OS_WINDOWS
    align 512, db 0
%endif
TEXT_FILE equ $ - text_start
BSS_SIZE equ bss_e%[BSS_N] - bss_e0
