; lapisan x86 (32-bit): source ditulis pake dialek x64, makro di sini yang nurunin ke 32-bit.
; instruksi asli ditulis HURUF BESAR biar ga nyangkut ke makro.
;
;   rax..rdi  jadi eax..edi
;   r8..r15   jadi memori vr8..vr15
;   ebp       scratch makro (source ga boleh pake rbp)
;   push/pop/call tetep geser 8 byte, jadi offset [rsp + n] sama kayak x64
; semua makro mov/lea ga ngerusak flag.

%define rax eax
%define rcx ecx
%define rdx edx
%define rbx ebx
%define rsp esp
%define rsi esi
%define rdi edi

%macro X_NAT 3
%define N_%1 %3
%define Z_%1 %2
%endmacro
X_NAT eax, 4, 0
X_NAT ecx, 4, 1
X_NAT edx, 4, 2
X_NAT ebx, 4, 3
X_NAT esp, 4, 4
X_NAT esi, 4, 6
X_NAT edi, 4, 7
X_NAT ax, 2, 0
X_NAT cx, 2, 1
X_NAT dx, 2, 2
X_NAT bx, 2, 3
X_NAT al, 1, 0
X_NAT cl, 1, 1
X_NAT dl, 1, 2
X_NAT bl, 1, 3
%assign XI 8
%rep 8
%define V_r%[XI] vr%[XI]
%define Z_r%[XI] 4
%define V_r%[XI]d vr%[XI]
%define Z_r%[XI]d 4
%define V_r%[XI]w vr%[XI]
%define Z_r%[XI]w 2
%define V_r%[XI]b vr%[XI]
%define Z_r%[XI]b 1
%assign XI XI + 1
%endrep
; register dari nomor bobot
%define XR_0 eax
%define XR_1 ecx
%define XR_2 edx
%define XR_3 ebx
%define XR_4 esp
%define XR_6 esi
%define XR_7 edi
%define XR_8 [vr8]
%define XR_9 [vr9]
%define XR_10 [vr10]
%define XR_11 [vr11]
%define XR_12 [vr12]
%define XR_13 [vr13]
%define XR_14 [vr14]
%define XR_15 [vr15]

%define X_SZ0 dword
%define X_SZ1 byte
%define X_SZ2 word
%define X_SZ4 dword
%define X_SZ8 dword

%assign MM 0
%macro REGS_ON 0
%define eax (MM)
%define ecx (MM<<4)
%define edx (MM<<8)
%define ebx (MM<<12)
%define esp (MM<<16)
%define esi (MM<<24)
%define edi (MM<<28)
%define r8 (MM<<32)
%define r9 (MM<<36)
%define r10 (MM<<40)
%define r11 (MM<<44)
%define r12 (MM<<48)
%define r13 (MM<<52)
%define r14 (MM<<56)
%define r15 (MM<<60)
%define r8d r8
%define r9d r9
%define r10d r10
%define r11d r11
%define r12d r12
%define r13d r13
%define r14d r14
%define r15d r15
%endmacro
%macro REGS_OFF 0
%undef eax
%undef ecx
%undef edx
%undef ebx
%undef esp
%undef esi
%undef edi
%undef r8
%undef r9
%undef r10
%undef r11
%undef r12
%undef r13
%undef r14
%undef r15
%undef r8d
%undef r9d
%undef r10d
%undef r11d
%undef r12d
%undef r13d
%undef r14d
%undef r15d
%endmacro

; K: 1 register asli, 2 angka, 3 memori biasa, 4 register virtual, 5 memori yang alamatnya pake register virtual
%macro OPND 2
%assign Z%1 0
%assign %%one 0
%iftoken %2
%ifid %2
%assign %%one 1
%endif
%endif
%if %%one
    %ifdef N_%[%2]
        %assign K%1 1
        %assign Z%1 Z_%[%2]
        %assign N%1 N_%[%2]
        %define T%1 %2
    %elifdef V_%[%2]
        %assign K%1 4
        %assign Z%1 Z_%[%2]
        %define T%1 [V_%[%2]]
    %else
        %assign K%1 2
        %define T%1 %2
    %endif
%else
    %defstr %%s %2
    %substr %%c %%s 1
    %assign %%p 0
    %if %%c == '['
        %assign %%p 2
    %elif %%c == 'q'
        %assign Z%1 4
        %assign %%p 8
    %elif %%c == 'd'
        %assign Z%1 4
        %assign %%p 8
    %elif %%c == 'w'
        %assign Z%1 2
        %assign %%p 7
    %elif %%c == 'b'
        %assign Z%1 1
        %assign %%p 7
    %endif
    %if %%p == 0
        %assign K%1 2
        %define T%1 %2
    %else
        %assign K%1 3
        %substr %%t %%s %%p,-2
        %deftok %%e %%t
        %xdefine T%1 [%%e]
        %substr %%f %%t 1,3
        %deftok %%g %%f
        %ifdef V_%[%%g]
            %define %%isreg
        %elifdef N_%[%%g]
            %define %%isreg
        %else
            %substr %%f %%t 1,4
            %deftok %%g %%f
            %ifdef V_%[%%g]
                %define %%isreg
            %endif
        %endif
        %assign W%1 0
        %ifdef %%isreg
            REGS_ON
            %assign MM 0
            %assign D%1 %%e
            %assign MM 1
            %assign W%1 (%%e) - D%1
            REGS_OFF
            %if (W%1 >> 32) != 0
                X_DECODE %1
            %endif
        %endif
    %endif
%endif
%endmacro

%macro X_DECODE 1
    %assign K%1 5
    %assign B%1 -1
    %assign I%1 -1
    %assign S%1 1
    %assign %%w W%1
    %assign %%i 0
    %rep 16
        %if %%w == 0
            %exitrep
        %endif
        %assign %%n %%w & 15
        %if %%n == 1
            %if B%1 < 0
                %assign B%1 %%i
            %else
                %assign I%1 %%i
            %endif
        %elif %%n != 0
            %if %%n & 1
                %assign B%1 %%i
                %assign %%n %%n - 1
            %endif
            %if I%1 >= 0
                %assign B%1 I%1
            %endif
            %assign I%1 %%i
            %assign S%1 %%n
        %endif
        %assign %%w (%%w >> 4) & 0x0FFFFFFFFFFFFFFF
        %assign %%i %%i + 1
    %endrep
%endmacro

; siapin alamat operand memori %1, hasilnya MA (teks operand). XU = 1 kalo ebp kepake
%macro X_EA 1
    %assign XU 0
    %if K%1 == 3
        %xdefine MA T%1
    %else
        %assign XU 1
        %if I%1 < 0
            MOV ebp, XR_%[B%1]
            %xdefine MA [ebp + D%1]
        %elif B%1 < 0
            MOV ebp, XR_%[I%1]
            %xdefine MA [ebp * S%1 + D%1]
        %elif I%1 < 8
            MOV ebp, XR_%[B%1]
            %xdefine MA [ebp + XR_%[I%1] * S%1 + D%1]
        %elif B%1 < 8
            MOV ebp, XR_%[I%1]
            %xdefine MA [XR_%[B%1] + ebp * S%1 + D%1]
        %else
            MOV [vrt], eax
            MOV eax, XR_%[B%1]
            MOV ebp, XR_%[I%1]
            LEA ebp, [eax + ebp * S%1]
            MOV eax, [vrt]
            %xdefine MA [ebp + D%1]
        %endif
    %endif
%endmacro

; pinjem register yang ga dipake alamat operand %1 -> XB (nomor), nilainya disimpen di vrs
%macro X_BORROW 1
    %if K%1 == 3 || K%1 == 5
        %assign %%w W%1 & 0xFFF
    %else
        %assign %%w 0
    %endif
    %if (%%w & 0xF) == 0
        %assign XB 0
        %define XB4 eax
        %define XB2 ax
        %define XB1 al
    %elif (%%w & 0xF0) == 0
        %assign XB 1
        %define XB4 ecx
        %define XB2 cx
        %define XB1 cl
    %else
        %assign XB 2
        %define XB4 edx
        %define XB2 dx
        %define XB1 dl
    %endif
    MOV [vrs], XB4
%endmacro
%macro X_RETURN 0
    MOV XB4, [vrs]
%endmacro

; op dua operand biasa (add sub cmp and or xor test mov). %1 = mnemonik asli
%macro X_ALU 3
    OPND a, %2
    OPND b, %3
    %assign %%z Za
    %if %%z == 0
        %assign %%z Zb
    %endif
    %if Kb == 2
        %if Ka == 5
            X_EA a
            %1 X_SZ%[%%z] MA, Tb
        %elif Ka == 1
            %1 Ta, Tb
        %else
            %1 X_SZ%[%%z] Ta, Tb
        %endif
    %elif Ka == 1
        %if Kb == 5
            X_EA b
            %1 Ta, MA
        %elif Kb == 1
            %1 Ta, Tb
        %else
            %1 Ta, Tb
        %endif
    %elif Kb == 1
        %if Ka == 5
            X_EA a
            %1 MA, Tb
        %else
            %1 Ta, Tb
        %endif
    %elif Ka == 4
        ; register virtual <- memori / register virtual
        %if %%z == 4
            %if Kb == 5
                X_EA b
                MOV ebp, MA
            %else
                MOV ebp, Tb
            %endif
            %1 Ta, ebp
        %else
            X_BORROW a
            %if Kb == 5
                X_EA b
                MOV XB%[%%z], MA
            %else
                MOV XB%[%%z], Tb
            %endif
            %1 Ta, XB%[%%z]
            X_RETURN
        %endif
    %else
        ; memori <- register virtual
        %if Ka == 3 && %%z == 4
            MOV ebp, Tb
            %1 Ta, ebp
        %else
            X_EA a
            X_BORROW a
            MOV XB%[%%z], Tb
            %1 MA, XB%[%%z]
            X_RETURN
        %endif
    %endif
%endmacro

%macro mov 2
    X_ALU MOV, %1, %2
%endmacro
%macro add 2
    X_ALU ADD, %1, %2
%endmacro
%macro sub 2
    X_ALU SUB, %1, %2
%endmacro
%macro cmp 2
    X_ALU CMP, %1, %2
%endmacro
%macro and 2
    X_ALU AND, %1, %2
%endmacro
%macro or 2
    X_ALU OR, %1, %2
%endmacro
%macro xor 2
    X_ALU XOR, %1, %2
%endmacro
%macro test 2
    X_ALU TEST, %1, %2
%endmacro

%macro X_ONE 2
    OPND a, %2
    %if Ka == 1
        %1 Ta
    %elif Ka == 5
        X_EA a
        %1 X_SZ%[Za] MA
    %else
        %1 X_SZ%[Za] Ta
    %endif
%endmacro
%macro inc 1
    X_ONE INC, %1
%endmacro
%macro dec 1
    X_ONE DEC, %1
%endmacro
%macro neg 1
    X_ONE NEG, %1
%endmacro
%macro not 1
    X_ONE NOT, %1
%endmacro
%macro mul 1
    X_ONE MUL, %1
%endmacro
%macro div 1
    X_ONE DIV, %1
%endmacro
%macro idiv 1
    X_ONE IDIV, %1
%endmacro
%macro cqo 0
    CDQ
%endmacro

%macro X_SHIFT 3
    OPND a, %2
    %if Ka == 1
        %1 Ta, %3
    %else
        %1 X_SZ%[Za] Ta, %3
    %endif
%endmacro
%macro shl 2
    X_SHIFT SHL, %1, %2
%endmacro
%macro shr 2
    X_SHIFT SHR, %1, %2
%endmacro
%macro sar 2
    X_SHIFT SAR, %1, %2
%endmacro
%macro ror 2
    X_SHIFT ROR, %1, %2
%endmacro

; hasilnya selalu lewat register asli. %1 mnemonik, %2 tujuan, %3 sumber, %4 = ukuran sumber paksa (0 = ga usah)
%macro movzx 2
    OPND a, %1
    OPND b, %2
    %if Kb == 5
        X_EA b
        %xdefine %%m X_SZ%[Zb] MA
    %elif Kb == 1
        %xdefine %%m Tb
    %else
        %xdefine %%m X_SZ%[Zb] Tb
    %endif
    %if Ka == 1
        MOVZX Ta, %%m
    %else
        MOVZX ebp, %%m
        MOV Ta, ebp
    %endif
%endmacro
%macro movsxd 2
    mov %1, %2
%endmacro

%macro lea 2
    OPND a, %1
    OPND b, %2
    %if Kb == 5
        X_EA b
    %else
        %xdefine MA Tb
    %endif
    %if Ka == 1
        LEA Ta, MA
    %else
        LEA ebp, MA
        MOV Ta, ebp
    %endif
%endmacro

%macro imul 1-3
%if %0 == 1
    X_ONE IMUL, %1
%else
    OPND a, %1
    OPND b, %2
    %if Kb == 5
        X_EA b
        %xdefine %%m MA
    %else
        %xdefine %%m Tb
    %endif
    %if %0 == 3
        %if Ka == 1
            IMUL Ta, %%m, %3
        %else
            IMUL ebp, %%m, %3
            MOV Ta, ebp
        %endif
    %elif Ka == 1
        IMUL Ta, %%m
    %else
        MOV ebp, %%m
        IMUL ebp, Ta
        MOV Ta, ebp
    %endif
%endif
%endmacro

%macro xchg 2
    OPND a, %1
    OPND b, %2
    %if Ka == 1
        MOV ebp, Ta
        MOV Ta, Tb
        MOV Tb, ebp
    %elif Kb == 1
        MOV ebp, Tb
        MOV Tb, Ta
        MOV Ta, ebp
    %else
        PUSH dword Ta
        PUSH dword Tb
        POP dword Ta
        POP dword Tb
    %endif
%endmacro

%macro push 1
    OPND a, %1
    LEA esp, [esp - 4]
    %if Ka == 1
        PUSH Ta
    %elif Ka == 5
        X_EA a
        PUSH dword MA
    %else
        PUSH dword Ta
    %endif
%endmacro
%macro pop 1
    OPND a, %1
    %if Ka == 1
        POP Ta
    %else
        POP dword Ta
    %endif
    LEA esp, [esp + 4]
%endmacro
%macro call 1
    LEA esp, [esp - 4]
    CALL %1
    LEA esp, [esp + 4]
%endmacro
%macro callr 1
    OPND a, %1
    LEA esp, [esp - 4]
    CALL Ta
    LEA esp, [esp + 4]
%endmacro
%macro jmpr 1
    OPND a, %1
    JMP Ta
%endmacro

%macro X_CMOV 3
    OPND a, %2
    OPND b, %3
    %if Ka == 1 && Kb != 5
        %1 Ta, Tb
    %elif Ka == 4 && Kb != 5
        MOV ebp, Ta
        %1 ebp, Tb
        MOV Ta, ebp
    %elif Ka == 1
        X_EA b
        %1 Ta, MA
    %else
        %error cmov ini ga didukung
    %endif
%endmacro
%define sete X_ONE SETE,
%define cmove X_CMOV CMOVE,
%define setz X_ONE SETZ,
%define cmovz X_CMOV CMOVZ,
%define setne X_ONE SETNE,
%define cmovne X_CMOV CMOVNE,
%define setnz X_ONE SETNZ,
%define cmovnz X_CMOV CMOVNZ,
%define setae X_ONE SETAE,
%define cmovae X_CMOV CMOVAE,
%define setc X_ONE SETC,
%define cmovc X_CMOV CMOVC,
%define setb X_ONE SETB,
%define cmovb X_CMOV CMOVB,
%define setnc X_ONE SETNC,
%define cmovnc X_CMOV CMOVNC,
%define sets X_ONE SETS,
%define cmovs X_CMOV CMOVS,
%define setns X_ONE SETNS,
%define cmovns X_CMOV CMOVNS,
%define seto X_ONE SETO,
%define cmovo X_CMOV CMOVO,
%define setno X_ONE SETNO,
%define cmovno X_CMOV CMOVNO,
%define seta X_ONE SETA,
%define cmova X_CMOV CMOVA,
%define setbe X_ONE SETBE,
%define cmovbe X_CMOV CMOVBE,
%define setge X_ONE SETGE,
%define cmovge X_CMOV CMOVGE,
%define setl X_ONE SETL,
%define cmovl X_CMOV CMOVL,
%define setg X_ONE SETG,
%define cmovg X_CMOV CMOVG,
%define setle X_ONE SETLE,
%define cmovle X_CMOV CMOVLE,

; ---- fungsi, panggilan OS, titik masuk ----
%define L(x) rsp + 72 + x

%macro X_PUSH4 1-*
%rep %0
    PUSH dword %1
%rotate 1
%endrep
%endmacro
%macro X_POP4 1-*
%rep %0
%rotate -1
    POP dword %1
%endrep
%endmacro

; posisi frame disimpen di vfp soalnya ebp dipake makro
%macro FUNC 1-2 0
%1:
    X_PUSH4 ebx, esi, edi, [vr12], [vr13], [vr14], [vr15], [vfp]
    MOV [vfp], esp
    SUB esp, 72 + %2
%endmacro
%macro ENDF 0
    MOV esp, [vfp]
    X_POP4 ebx, esi, edi, [vr12], [vr13], [vr14], [vr15], [vfp]
    RET
%endmacro
; posisi FUNC yang lagi jalan disimpen di %1 (24 byte) / dibalikin dari fungsi sedalem apa pun. rax ketimpa
%macro FRAME_SAVE 1
    MOV [%1], esp
    MOV eax, [vfp]
    MOV [%1 + 8], eax
%endmacro
%macro FRAME_BACK 1
    MOV esp, [%1]
    MOV eax, [%1 + 8]
    MOV [vfp], eax
%endmacro

; stdcall: argumen ditulis ke area bawah frame, callee yang bersihin
%macro WIN 1-*
    %define %%f %[IATP]%1
    %assign %%i 0
    %rep %0 - 1
        %rotate 1
        %defstr %%s %1
        %substr %%c %%s 1
        %if %%c == '&'
            %substr %%t %%s 2,-1
            %deftok %%e %%t
            LEA ebp, %%e
            MOV [esp + 4 * %%i], ebp
        %else
            OPND a, %1
            %if Ka == 1
                MOV [esp + 4 * %%i], Ta
            %elif Ka == 2
                MOV dword [esp + 4 * %%i], Ta
            %else
                MOV ebp, Ta
                MOV [esp + 4 * %%i], ebp
            %endif
        %endif
        %assign %%i %%i + 1
    %endrep
    CALL [%%f]
    %if %%i > 0
        SUB esp, 4 * %%i
    %endif
%endmacro

%define NR_read 3
%define NR_write 4
%define NR_openat 295
%define NR_close 6
%define NR_lseek 19
%define NR_faccessat 307
%define NR_clone 120
%define NR_execve 11
%define NR_wait4 114
%define NR_mkdirat 296
%define NR_unlinkat 301
%define NR_exit_group 252
%define NR_mmap 192

%define XSR_0 ebx
%define XSR_1 ecx
%define XSR_2 edx
%define XSR_3 esi
%define XSR_4 edi
%define XSR_5 ebp
; paling banyak satu argumen &[...] per panggilan
%macro SYS 1-*
    %assign %%nr NR_%1
    MOV [VSB], ebx
    %assign %%n %0 - 1
    %rep %%n
        %rotate 1
        %defstr %%s %1
        %substr %%c %%s 1
        %if %%c == '&'
            %substr %%t %%s 2,-1
            %deftok %%e %%t
            LEA ebp, %%e
        %endif
    %endrep
    %rotate 1
    %rep %%n
        %rotate -1
        %defstr %%s %1
        %substr %%c %%s 1
        %if %%c == '&'
            PUSH ebp
        %else
            OPND a, %1
            PUSH dword Ta
        %endif
    %endrep
    %assign %%i 0
    %rep %%n
        POP XSR_%[%%i]
        %assign %%i %%i + 1
    %endrep
    MOV eax, %%nr
    INT 0x80
    MOV ebx, [VSB]
%endmacro

%macro ENTRY 0
%ifdef OS_LINUX
    MOV eax, esp
%endif
    AND esp, -16
    SUB esp, 80
%endmacro

%macro ALIGN_CODE 0
%endmacro

; r32 = r32 * r32, lompat ke %3 kalo ga muat di 32-bit bertanda
%macro IMULO 3
    imul %1, %2
    jo %3
%endmacro
%macro cdq 0
    CDQ
%endmacro
