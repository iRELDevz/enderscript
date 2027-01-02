; EnderScript: compilernya satu source buat semua target.
;   nasm -f bin -D CPU_X64|CPU_X86|CPU_ARM64 -D OS_WINDOWS|OS_LINUX -o ender ender.asm
; hasilnya langsung exe / elf, ga perlu linker.

%define VERSION "1.4.1"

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

; loop luar yang berat dibagi ke beberapa inti (opt/par.asm). hapus baris ini = fiturnya ilang semua
%define PAR

%define IATP iat_
%define VSB vsb
%include "defs.inc"
%include "opt/ir.inc"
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
%include "front/use.asm"
%include "front/asm.asm"
%include "front/type.asm"
%include "front/parser.asm"
%include "front/spread.asm"
%include "front/func.asm"
%include "front/uint.asm"
%include "front/sema.asm"
%include "rt/program.asm"
%ifdef PAR
%include "rt/par.asm"
%endif
%include "opt/ir.asm"
%include "opt/range.asm"
%include "opt/ifconv.asm"
%include "opt/build.asm"
%include "opt/uint.asm"
%include "opt/call.asm"
%include "opt/rec.asm"
%include "opt/vec.asm"
%include "opt/jalar.asm"
%include "opt/lane.asm"
%include "opt/sekali.asm"
%include "opt/hoist.asm"
%include "opt/check.asm"
%include "opt/pile.asm"
%include "opt/closed.asm"
%include "opt/gcd.asm"
%include "opt/while.asm"
%include "opt/fold.asm"
%include "opt/skip.asm"
%include "opt/potong.asm"
%include "opt/jepit.asm"
%include "opt/fuse.asm"
%include "opt/cermin.asm"
%include "opt/live.asm"
%include "opt/part.asm"
%ifdef PAR
%include "opt/par.asm"
%endif
%include "opt/kupas.asm"
%include "opt/selisih.asm"
%include "opt/gabung.asm"
%include "opt/pegang.asm"
%include "opt/buka.asm"
%include "opt/duluan.asm"
%include "opt/loop.asm"
%include "opt/array.asm"
%include "opt/late.asm"
%include "opt/ra.asm"
%include "opt/tile.asm"
%ifdef CPU_X64
%include "opt/recip.asm"
%endif
%include "opt/ext.asm"
%include "emit/common.asm"
%ifdef CPU_ARM64
%include "emit/arm64.asm"
%include "emit/arm64v.asm"
%include "emit/arm64f.asm"
%include "emit/arm64x.asm"
%else
%include "emit/x86.asm"
%include "emit/x86v.asm"
%include "emit/x86f.asm"
%include "emit/x86p.asm"
%include "emit/x86x.asm"
%endif
%include "opt/unit.asm"
%include "front/main.asm"

    ALIGN_CODE
%ifdef OS_WINDOWS
    align 512, db 0
%endif
TEXT_FILE equ $ - text_start
times -((HEAD_SIZE + TEXT_FILE) / (TEXT_MAX + 1)) db 0  ; TEXT_MAX (os/image.inc) kurang gede
BSS_SIZE equ bss_e%[BSS_N] - bss_e0
