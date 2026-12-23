; lapisan arm64: source ditulis pake dialek x64, makro di sini yang ngubah jadi kode mesin arm64.
; jadi semua cpu pake source yang sama, dan nasm doang cukup buat build arm64.
;
; peta register:
;   rax x9   rcx x10  rdx x11  r8 x12  r9 x13  r10 x14  r11 x15
;   rbx x19  rsi x20  rdi x21  r12 x23 r13 x24 r14 x25  r15 x26  rbp x27
;   rsp x28 (stack sendiri, sp asli cuma dipake pas manggil OS)
;   scratch makro: x16 alamat, x17 data, x8 angka gede. x18 jangan disentuh (punya windows)
; aturan flag:
;   flag cuma valid abis add sub cmp test and inc dec neg. or xor shl shr sar ga ngisi flag.
;   carry abis add pake jc/jnc, abis cmp/sub pake jb/jae.

%macro A_REG 6
%define A_%2 %1
%define Z_%2 8
%define A_%3 %1
%define Z_%3 4
%define A_%4 %1
%define Z_%4 2
%define A_%5 %1
%define Z_%5 1
%define W_%2 %6
%endmacro
A_REG 9,  rax, eax,  ax,   al,   0
A_REG 10, rcx, ecx,  cx,   cl,   1
A_REG 11, rdx, edx,  dx,   dl,   2
A_REG 19, rbx, ebx,  bx,   bl,   3
A_REG 28, rsp, esp,  sp,   spl,  4
A_REG 27, rbp, ebp,  bp,   bpl,  5
A_REG 20, rsi, esi,  si,   sil,  6
A_REG 21, rdi, edi,  di,   dil,  7
A_REG 12, r8,  r8d,  r8w,  r8b,  8
A_REG 13, r9,  r9d,  r9w,  r9b,  9
A_REG 14, r10, r10d, r10w, r10b, 10
A_REG 15, r11, r11d, r11w, r11b, 11
A_REG 23, r12, r12d, r12w, r12b, 12
A_REG 24, r13, r13d, r13w, r13b, 13
A_REG 25, r14, r14d, r14w, r14b, 14
A_REG 26, r15, r15d, r15w, r15b, 15
; nomor bobot -> nomor register arm
%define AW_0 9
%define AW_1 10
%define AW_2 11
%define AW_3 19
%define AW_4 28
%define AW_5 27
%define AW_6 20
%define AW_7 21
%define AW_8 12
%define AW_9 13
%define AW_10 14
%define AW_11 15
%define AW_12 23
%define AW_13 24
%define AW_14 25
%define AW_15 26

; isi [..] dihitung dua kali: register = 0 dapet displacement, register = 16^nomor dapet basis + indeks
%assign MM 0
%macro REGS_ON 0
%define rax (MM)
%define rcx (MM<<4)
%define rdx (MM<<8)
%define rbx (MM<<12)
%define rsp (MM<<16)
%define rbp (MM<<20)
%define rsi (MM<<24)
%define rdi (MM<<28)
%define r8 (MM<<32)
%define r9 (MM<<36)
%define r10 (MM<<40)
%define r11 (MM<<44)
%define r12 (MM<<48)
%define r13 (MM<<52)
%define r14 (MM<<56)
%define r15 (MM<<60)
%define eax rax
%define ecx rcx
%define edx rdx
%define ebx rbx
%define esi rsi
%define edi rdi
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
%undef rax
%undef rcx
%undef rdx
%undef rbx
%undef rsp
%undef rbp
%undef rsi
%undef rdi
%undef r8
%undef r9
%undef r10
%undef r11
%undef r12
%undef r13
%undef r14
%undef r15
%undef eax
%undef ecx
%undef edx
%undef ebx
%undef esi
%undef edi
%undef r8d
%undef r9d
%undef r10d
%undef r11d
%undef r12d
%undef r13d
%undef r14d
%undef r15d
%endmacro

; bongkar operand %2 ke variabel berakhiran %1.
; K: 1 register, 2 angka, 3 memori lewat register, 4 memori simbol. Z: ukuran (byte), 0 kalo ga ditulis
%macro OPND 2
%assign %%one 0
%iftoken %2
%ifid %2
%ifdef A_%2
%assign %%one 1
%endif
%endif
%endif
%if %%one
    %assign K%1 1
    %assign N%1 A_%2
    %assign Z%1 Z_%2
%else
    %defstr %%s %2
    %substr %%c %%s 1
    %assign Z%1 0
    %assign %%p 0
    %if %%c == '['
        %assign %%p 2
    %elif %%c == 'q'
        %assign Z%1 8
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
        %assign V%1 %2
    %else
        %substr %%t %%s %%p,-2
        %substr %%f %%t 1,3
        %deftok %%g %%f
        %deftok %%e %%t
        %ifdef W_%[%%g]
            %assign K%1 3
            %define %%isreg
        %else
            %substr %%f %%t 1,4
            %deftok %%g %%f
            %ifdef A_%[%%g]
                %assign K%1 3
                %define %%isreg
            %endif
        %endif
        %ifdef %%isreg
            REGS_ON
            %assign MM 0
            %assign D%1 %%e
            %assign MM 1
            %assign %%w (%%e) - D%1
            REGS_OFF
            %assign B%1 -1
            %assign I%1 -1
            %assign S%1 0
            %assign %%i 0
            %rep 16
                %if %%w == 0
                    %exitrep
                %endif
                %assign %%n %%w & 15
                %if %%n != 0
                    %if %%n == 1
                        %if B%1 < 0
                            %assign B%1 AW_%[%%i]
                        %else
                            %assign I%1 AW_%[%%i]
                        %endif
                    %else
                        %if %%n & 1
                            %assign B%1 AW_%[%%i]
                            %assign %%n %%n - 1
                        %endif
                        %if I%1 >= 0
                            %assign B%1 I%1
                        %endif
                        %assign I%1 AW_%[%%i]
                        %if %%n == 2
                            %assign S%1 1
                        %elif %%n == 4
                            %assign S%1 2
                        %elif %%n == 8
                            %assign S%1 3
                        %else
                            %error skala alamat ga valid
                        %endif
                    %endif
                %endif
                %assign %%w (%%w >> 4) & 0x0FFFFFFFFFFFFFFF
                %assign %%i %%i + 1
            %endrep
        %else
            %assign K%1 4
            %xdefine E%1 %%e
        %endif
    %endif
%endif
%endmacro

%define ASF(z) (((z) >> 3) << 31)

; %1 = rd, %2 = angka, %3 = 8 kalo 64-bit
%macro A_MOVI 3
    %assign %%v %2
    %if %3 != 8
        %assign %%v %%v & 0xFFFFFFFF
        %if (%%v >> 16) == 0
            dd 0x52800000 | (%%v << 5) | %1
        %elif ((~%%v) & 0xFFFF0000) == 0
            dd 0x12800000 | (((~%%v) & 0xFFFF) << 5) | %1
        %else
            dd 0x52800000 | ((%%v & 0xFFFF) << 5) | %1
            dd 0x72A00000 | ((%%v >> 16) << 5) | %1
        %endif
    %else
        %if (%%v >> 16) == 0
            dd 0xD2800000 | (%%v << 5) | %1
        %elif ((~%%v) >> 16) == 0
            dd 0x92800000 | (((~%%v) & 0xFFFF) << 5) | %1
        %else
            %assign %%h 0
            %assign %%o 0xD2800000
            %rep 4
                %assign %%q (%%v >> (16 * %%h)) & 0xFFFF
                %if %%q != 0
                    dd %%o | (%%h << 21) | (%%q << 5) | %1
                    %assign %%o 0xF2800000
                %endif
                %assign %%h %%h + 1
            %endrep
        %endif
    %endif
%endmacro

; %1 rd, %2 rn, %3 angka, %4 ukuran, %5 = 1 kalo flag diisi. rd = rn + angka
%macro A_ADDI 5
    %assign %%v %3
    %assign %%o 0x11000000
    %if %%v < 0
        %assign %%v 0 - %%v
        %assign %%o 0x51000000
    %endif
    %assign %%o %%o | ASF(%4) | (%5 << 29) | (%2 << 5) | %1
    %if %%v >= 0 && %%v < 4096
        dd %%o | (%%v << 10)
    %elif (%%v & 4095) == 0 && %%v > 0 && %%v < 0x1000000
        dd %%o | 0x400000 | ((%%v >> 12) << 10)
    %else
        A_MOVI 8, %3, %4
        dd 0x0B000000 | ASF(%4) | (%5 << 29) | (8 << 16) | (%2 << 5) | %1
    %endif
%endmacro

; alamat operand %1 -> register AR + displacement AO
%macro A_EA 1
    %if K%1 == 4
        A_ADR 16, E%1
        %assign AR 16
        %assign AO 0
    %elif I%1 < 0
        %assign AR B%1
        %assign AO D%1
    %else
        %if B%1 < 0
            dd 0x8B000000 | (I%1 << 16) | (S%1 << 10) | (31 << 5) | 16
        %else
            dd 0x8B000000 | (I%1 << 16) | (S%1 << 10) | (B%1 << 5) | 16
        %endif
        %assign AR 16
        %assign AO D%1
    %endif
    %if AO < -256 || AO > 4095
        A_ADDI 16, AR, AO, 8, 0
        %assign AR 16
        %assign AO 0
    %endif
%endmacro

%macro A_ADR 2
    dd 0x10000000 | (((%2 - $) & 3) << 29) | ((((%2 - $) >> 2) & 0x7FFFF) << 5) | %1
%endmacro

; %1 = 1 load / 0 store, %2 rt, %3 ukuran 1/2/4/8, pake AR/AO
%macro A_LS 3
    %if %3 == 8
        %assign %%z 3
    %elif %3 == 4
        %assign %%z 2
    %elif %3 == 2
        %assign %%z 1
    %else
        %assign %%z 0
    %endif
    %if AO >= 0 && (AO & (%3 - 1)) == 0
        dd (%%z << 30) | 0x39000000 | (%1 << 22) | ((AO >> %%z) << 10) | (AR << 5) | %2
    %elif AO < 256
        dd (%%z << 30) | 0x38000000 | (%1 << 22) | ((AO & 0x1FF) << 12) | (AR << 5) | %2
    %else
        A_ADDI 16, AR, AO, 8, 0
        dd (%%z << 30) | 0x39000000 | (%1 << 22) | (16 << 5) | %2
        %assign AR 16
        %assign AO 0
    %endif
%endmacro

; load operand memori %1 ke rt %2, ukuran %3 (byte/word di-nol-in atasnya)
%macro A_LOAD 3
    %if K%1 == 4 && %3 == 8
        dd 0x58000000 | ((((E%1 - $) >> 2) & 0x7FFFF) << 5) | %2
    %elif K%1 == 4 && %3 == 4
        dd 0x18000000 | ((((E%1 - $) >> 2) & 0x7FFFF) << 5) | %2
    %else
        A_EA %1
        A_LS 1, %2, %3
    %endif
%endmacro

; nilai operand %1 siap di register nomor AN. %2 = ukuran, %3 = scratch kalo perlu
%macro A_VAL 3
    %if K%1 == 1
        %if %2 >= 4
            %assign AN N%1
        %else
            dd 0x53000000 | ((%2 * 8 - 1) << 10) | (N%1 << 5) | %3
            %assign AN %3
        %endif
    %elif K%1 == 2
        %if V%1 == 0
            %assign AN 31
        %else
            A_MOVI %3, V%1, %2
            %assign AN %3
        %endif
    %else
        A_LOAD %1, %3, %2
        %assign AN %3
    %endif
%endmacro

; operan %1 wajib register, biar salah pakai ketauan pas nasm
%macro MUSTREG 1
    %if K%1 != 1
        %error operan harus register
    %endif
%endmacro

%macro mov 2
    OPND a, %1
    OPND b, %2
    %if Ka == 1
        %if Kb == 1
            %if Za >= 4
                dd 0x2A0003E0 | ASF(Za) | (Nb << 16) | Na
            %else
                dd 0xB3400000 | ((Za * 8 - 1) << 10) | (Nb << 5) | Na
            %endif
        %elif Kb == 2
            %if Za >= 4
                A_MOVI Na, Vb, Za
            %else
                A_MOVI 17, Vb, 4
                dd 0xB3400000 | ((Za * 8 - 1) << 10) | (17 << 5) | Na
            %endif
        %elif Za >= 4
            A_LOAD b, Na, Za
        %else
            A_LOAD b, 17, Za
            dd 0xB3400000 | ((Za * 8 - 1) << 10) | (17 << 5) | Na
        %endif
    %else
        %if Kb == 1
            %assign Za Zb
            %assign AN Nb
        %elif Vb == 0
            %assign AN 31
        %else
            A_MOVI 17, Vb, Za
            %assign AN 17
        %endif
        %if Za == 0
            %error ukuran memori ga jelas
        %endif
        %assign %%v AN
        A_EA a
        A_LS 0, %%v, Za
    %endif
%endmacro

; load byte/word ke register, atasnya nol
%macro movzx 2
    OPND a, %1
    OPND b, %2
    %if Kb == 1
        dd 0x53000000 | ((Zb * 8 - 1) << 10) | (Nb << 5) | Na
    %else
        A_LOAD b, Na, Zb
    %endif
%endmacro

%macro movsxd 2
    OPND a, %1
    OPND b, %2
    %if Kb == 1
        dd 0x93407C00 | (Nb << 5) | Na
    %else
        A_LOAD b, Na, 4
        dd 0x93407C00 | (Na << 5) | Na
    %endif
%endmacro

%macro lea 2
    OPND a, %1
    OPND b, %2
    %if Kb == 4
        A_ADR Na, Eb
    %elif Ib < 0
        %if Bb < 0
            A_MOVI Na, Db, Za
        %else
            A_ADDI Na, Bb, Db, Za, 0
        %endif
    %else
        %if Bb < 0
            %assign Bb 31
        %endif
        dd 0x0B000000 | ASF(Za) | (Ib << 16) | (Sb << 10) | (Bb << 5) | Na
        %if Db != 0
            A_ADDI Na, Na, Db, Za, 0
        %endif
    %endif
%endmacro

; add/sub. %1 = 0 add, 1 sub
%macro A_ADDSUB 3
    OPND a, %2
    OPND b, %3
    %assign %%f 1
    %if Ka == 1 && Za >= 4
        %if Kb == 2
            %if %1 == 0
                A_ADDI Na, Na, Vb, Za, 1
            %else
                A_SUBSI Na, Na, Vb, Za
            %endif
        %else
            A_VAL b, Za, 17
            dd 0x2B000000 | (%1 << 30) | ASF(Za) | (AN << 16) | (Na << 5) | Na
        %endif
    %elif Ka == 1
        A_VAL b, Za, 17
        dd 0x0B000000 | (%1 << 30) | (AN << 16) | (Na << 5) | 17
        dd 0xB3400000 | ((Za * 8 - 1) << 10) | (17 << 5) | Na
    %else
        %if Kb == 1
            %assign Za Zb
            %assign %%n Nb
        %else
            A_MOVI 8, Vb, Za
            %assign %%n 8
        %endif
        A_EA a
        A_LS 1, 17, Za
        dd 0x2B000000 | (%1 << 30) | ASF(Za) | (%%n << 16) | (17 << 5) | 17
        A_LS 0, 17, Za
    %endif
%endmacro

; subs rd, rn, angka (carry harus persis kayak cmp x86, jadi ga boleh dibalik jadi adds kecuali aman)
%macro A_SUBSI 4
    %assign %%v %3
    %assign %%m 0 - %%v
    %if %4 != 8
        %assign %%v %%v & 0xFFFFFFFF
        %assign %%m 0x100000000 - %%v
    %endif
    %if %%v >= 0 && %%v < 4096
        dd 0x71000000 | ASF(%4) | (%%v << 10) | (%2 << 5) | %1
    %elif %%v > 0 && (%%v & 4095) == 0 && %%v < 0x1000000
        dd 0x71400000 | ASF(%4) | ((%%v >> 12) << 10) | (%2 << 5) | %1
    %elif %%m > 0 && %%m < 4096
        ; cmn: x - (-k) sama x + k, carry-nya juga sama
        dd 0x31000000 | ASF(%4) | (%%m << 10) | (%2 << 5) | %1
    %else
        A_MOVI 8, %3, %4
        dd 0x6B000000 | ASF(%4) | (8 << 16) | (%2 << 5) | %1
    %endif
%endmacro

%macro add 2
    A_ADDSUB 0, %1, %2
%endmacro
%macro sub 2
    A_ADDSUB 1, %1, %2
%endmacro
%macro inc 1
    OPND a, %1
    %if Ka == 1
        A_ADDI Na, Na, 1, Za, 1
    %else
        A_EA a
        A_LS 1, 17, Za
        A_ADDI 17, 17, 1, Za, 1
        A_LS 0, 17, Za
    %endif
%endmacro
%macro dec 1
    OPND a, %1
    %if Ka == 1
        A_SUBSI Na, Na, 1, Za
    %else
        A_EA a
        A_LS 1, 17, Za
        A_SUBSI 17, 17, 1, Za
        A_LS 0, 17, Za
    %endif
%endmacro

%macro cmp 2
    OPND a, %1
    OPND b, %2
    %if Ka == 1
        %assign %%z Za
    %elif Kb == 1
        %assign %%z Zb
    %else
        %assign %%z Za
    %endif
    A_VAL a, %%z, 17
    %assign %%l AN
    %if Kb == 2
        %if %%z < 4
            A_SUBSI 31, %%l, Vb & ((1 << (%%z * 8)) - 1), 4
        %else
            A_SUBSI 31, %%l, Vb, %%z
        %endif
    %else
        ; dua-duanya bisa butuh scratch, yang kanan pake x8
        A_VAL b, %%z, 8
        dd 0x6B00001F | ASF(%%z) | (AN << 16) | (%%l << 5)
    %endif
%endmacro

; logika. %1 = 0 and, 1 or, 2 xor, 3 and+flag
%macro A_LOGIC 3
    OPND a, %2
    OPND b, %3
    %if Ka == 1
        %assign %%z Za
    %elif Kb == 1
        %assign %%z Zb
    %else
        %assign %%z Za
    %endif
    %if Ka == 1 && Kb == 1 && %1 == 2 && %%z >= 4
        %if Na == Nb
            dd 0x52800000 | Na
            %exitmacro
        %endif
    %endif
    %assign %%m 0
    %if Kb == 2
        %if (%1 == 0 || %1 == 3) && %%z >= 4
            %assign %%k 1
            %rep 31
                %if Vb == (1 << %%k) - 1
                    ; 2^k - 1
                    %assign %%m ((%%k - 1) << 10) | ((%%z >> 3) << 22) | 0x1000000000
                    %exitrep
                %elif Vb == 0 - (1 << %%k)
                    %assign %%m ((%%z * 8 - %%k) << 16) | ((%%z * 8 - %%k - 1) << 10) | ((%%z >> 3) << 22) | 0x1000000000
                    %exitrep
                %endif
                %assign %%k %%k + 1
            %endrep
        %endif
    %endif
    %if Ka == 1 && %%z >= 4
        %if %%m != 0
            %assign %%m %%m & 0xFFFFFFFF
            dd 0x72000000 | ASF(%%z) | %%m | (Na << 5) | Na
        %else
            A_VAL b, %%z, 8
            %if %1 == 0
                dd 0x6A000000 | ASF(%%z) | (AN << 16) | (Na << 5) | Na
            %else
                dd 0x0A000000 | (%1 << 29) | ASF(%%z) | (AN << 16) | (Na << 5) | Na
            %endif
        %endif
    %elif Ka == 1
        A_VAL b, %%z, 8
        dd 0x0A000000 | (%1 << 29) | (AN << 16) | (Na << 5) | 17
        dd 0xB3400000 | ((%%z * 8 - 1) << 10) | (17 << 5) | Na
    %else
        A_VAL b, %%z, 8
        %assign %%n AN
        A_EA a
        A_LS 1, 17, %%z
        dd 0x0A000000 | (%1 << 29) | ASF(%%z) | (%%n << 16) | (17 << 5) | 17
        A_LS 0, 17, %%z
    %endif
%endmacro
%macro and 2
    A_LOGIC 0, %1, %2
%endmacro
%macro or 2
    A_LOGIC 1, %1, %2
%endmacro
%macro xor 2
    A_LOGIC 2, %1, %2
%endmacro

%macro test 2
    OPND a, %1
    OPND b, %2
    %if Ka == 1
        %assign %%z Za
    %elif Kb == 1
        %assign %%z Zb
    %else
        %assign %%z Za
    %endif
    A_VAL a, %%z, 17
    %assign %%l AN
    %if Kb == 1 && Ka == 1
        %if Na == Nb
            dd 0x6A00001F | ASF(%%z) | (%%l << 16) | (%%l << 5)
            %exitmacro
        %endif
    %endif
    A_VAL b, %%z, 8
    dd 0x6A00001F | ASF(%%z) | (AN << 16) | (%%l << 5)
%endmacro

%macro neg 1
    OPND a, %1
    MUSTREG a
    dd 0x6B0003E0 | ASF(Za) | (Na << 16) | Na
%endmacro
%macro not 1
    OPND a, %1
    MUSTREG a
    dd 0x2A2003E0 | ASF(Za) | (Na << 16) | Na
%endmacro

; geser. %1 = 0 kiri, 1 kanan, 2 kanan bertanda
%macro A_SHIFT 3
    OPND a, %2
    MUSTREG a
    OPND b, %3
    %assign %%b Za * 8
    %if Kb == 1
        dd 0x1AC02000 | (%1 << 10) | ASF(Za) | (Nb << 16) | (Na << 5) | Na
    %elif Vb == 0
    %elif %1 == 0
        dd 0x53000000 | ASF(Za) | ((Za >> 3) << 22) | (((%%b - Vb) & (%%b - 1)) << 16) | ((%%b - 1 - Vb) << 10) | (Na << 5) | Na
    %elif %1 == 1
        dd 0x53000000 | ASF(Za) | ((Za >> 3) << 22) | (Vb << 16) | ((%%b - 1) << 10) | (Na << 5) | Na
    %else
        dd 0x13000000 | ASF(Za) | ((Za >> 3) << 22) | (Vb << 16) | ((%%b - 1) << 10) | (Na << 5) | Na
    %endif
%endmacro
%macro shl 2
    A_SHIFT 0, %1, %2
%endmacro
%macro shr 2
    A_SHIFT 1, %1, %2
%endmacro
%macro sar 2
    A_SHIFT 2, %1, %2
%endmacro
%macro ror 2
    OPND a, %1
    MUSTREG a
    OPND b, %2
    dd 0x13800000 | ASF(Za) | ((Za >> 3) << 22) | (Na << 16) | (Vb << 10) | (Na << 5) | Na
%endmacro

%macro imul 2-3
    OPND a, %1
    MUSTREG a
    OPND b, %2
    %if %0 == 3
        A_VAL b, Za, 17
        %assign %%l AN
        OPND b, %3
        A_VAL b, Za, 8
        dd 0x1B007C00 | ASF(Za) | (AN << 16) | (%%l << 5) | Na
    %else
        A_VAL b, Za, 17
        dd 0x1B007C00 | ASF(Za) | (AN << 16) | (Na << 5) | Na
    %endif
%endmacro

; edx:eax = eax * r32 (tanpa tanda / bertanda)
%macro mul 1
    OPND a, %1
    A_VAL a, 4, 17
    dd 0x9BA07C00 | (AN << 16) | (9 << 5) | 16
    dd 0x2A1003E9
    dd 0xD360FE0B
%endmacro
%macro imul 1
    OPND a, %1
    A_VAL a, 4, 17
    dd 0x9B207C00 | (AN << 16) | (9 << 5) | 16
    dd 0x2A1003E9
    dd 0xD360FE0B
%endmacro

; bagi: rdx dianggap 0 (div) atau tanda rax (cdq/cqo + idiv)
%macro div 1
    OPND a, %1
    MUSTREG a
    dd 0x1AC00800 | ASF(Za) | (Na << 16) | (9 << 5) | 16
    dd 0x1B008000 | ASF(Za) | (Na << 16) | (9 << 10) | (16 << 5) | 11
    dd 0x2A1003E9 | ASF(Za)
%endmacro
%macro idiv 1
    OPND a, %1
    MUSTREG a
    dd 0x1AC00C00 | ASF(Za) | (Na << 16) | (9 << 5) | 16
    dd 0x1B008000 | ASF(Za) | (Na << 16) | (9 << 10) | (16 << 5) | 11
    dd 0x2A1003E9 | ASF(Za)
%endmacro
%macro cdq 0
    dd 0x131F7D2B
%endmacro
%macro cqo 0
    dd 0x937FFD2B
%endmacro

%macro xchg 2
    OPND a, %1
    OPND b, %2
    MUSTREG a
    MUSTREG b
    dd 0x2A0003E0 | ASF(Za) | (Na << 16) | 17
    dd 0x2A0003E0 | ASF(Za) | (Nb << 16) | Na
    dd 0x2A0003E0 | ASF(Za) | (17 << 16) | Nb
%endmacro

%macro push 1
    OPND a, %1
    A_VAL a, 8, 17
    dd 0xF8000C00 | ((-8 & 0x1FF) << 12) | (28 << 5) | AN
%endmacro
%macro pop 1
    OPND a, %1
    MUSTREG a
    dd 0xF8400400 | (8 << 12) | (28 << 5) | Na
%endmacro

; call: x30 kita sendiri ditaro di stack dulu, jadi offset [rsp + n] di callee sama persis kayak x64
%macro call 1
    dd 0xF8000C00 | ((-8 & 0x1FF) << 12) | (28 << 5) | 30
    dd 0x94000000 | (((%1 - $) >> 2) & 0x3FFFFFF)
    dd 0xF8400400 | (8 << 12) | (28 << 5) | 30
%endmacro
; panggil lewat register
%macro callr 1
    OPND a, %1
    dd 0xF8000C00 | ((-8 & 0x1FF) << 12) | (28 << 5) | 30
    dd 0xD63F0000 | (Na << 5)
    dd 0xF8400400 | (8 << 12) | (28 << 5) | 30
%endmacro
%macro ret 0
    dd 0xD65F03C0
%endmacro
%macro jmp 1
    dd 0x14000000 | (((%1 - $) >> 2) & 0x3FFFFFF)
%endmacro
%macro jmpr 1
    OPND a, %1
    dd 0xD61F0000 | (Na << 5)
%endmacro

%macro A_BCC 2
    dd 0x54000000 | ((((%2 - $) >> 2) & 0x7FFFF) << 5) | %1
%endmacro
%macro A_SETCC 2
    OPND a, %2
    MUSTREG a
    dd 0x1A9F07E0 | ((%1 ^ 1) << 12) | Na
%endmacro
%macro A_CMOV 3
    OPND a, %2
    MUSTREG a
    OPND b, %3
    A_VAL b, Za, 17
    dd 0x1A800000 | ASF(Za) | (Na << 16) | (%1 << 12) | (AN << 5) | Na
%endmacro
%define je A_BCC 0,
%define sete A_SETCC 0,
%define cmove A_CMOV 0,
%define jz A_BCC 0,
%define setz A_SETCC 0,
%define cmovz A_CMOV 0,
%define jne A_BCC 1,
%define setne A_SETCC 1,
%define cmovne A_CMOV 1,
%define jnz A_BCC 1,
%define setnz A_SETCC 1,
%define cmovnz A_CMOV 1,
%define jae A_BCC 2,
%define setae A_SETCC 2,
%define cmovae A_CMOV 2,
%define jc A_BCC 2,
%define setc A_SETCC 2,
%define cmovc A_CMOV 2,
%define jb A_BCC 3,
%define setb A_SETCC 3,
%define cmovb A_CMOV 3,
%define jnc A_BCC 3,
%define setnc A_SETCC 3,
%define cmovnc A_CMOV 3,
%define js A_BCC 4,
%define sets A_SETCC 4,
%define cmovs A_CMOV 4,
%define jns A_BCC 5,
%define setns A_SETCC 5,
%define cmovns A_CMOV 5,
%define jo A_BCC 6,
%define seto A_SETCC 6,
%define cmovo A_CMOV 6,
%define jno A_BCC 7,
%define setno A_SETCC 7,
%define cmovno A_CMOV 7,
%define ja A_BCC 8,
%define seta A_SETCC 8,
%define cmova A_CMOV 8,
%define jbe A_BCC 9,
%define setbe A_SETCC 9,
%define cmovbe A_CMOV 9,
%define jge A_BCC 10,
%define setge A_SETCC 10,
%define cmovge A_CMOV 10,
%define jl A_BCC 11,
%define setl A_SETCC 11,
%define cmovl A_CMOV 11,
%define jg A_BCC 12,
%define setg A_SETCC 12,
%define cmovg A_CMOV 12,
%define jle A_BCC 13,
%define setle A_SETCC 13,
%define cmovle A_CMOV 13,

; ---- fungsi, panggilan OS, titik masuk ----
%define L(x) rsp + 72 + x

%macro FUNC 1-2 0
%1:
    dd 0xD1000000 | (64 << 10) | (28 << 5) | 28
    dd 0xA9000000 | (25 << 10) | (28 << 5) | 26
    dd 0xA9000000 | (2 << 15) | (23 << 10) | (28 << 5) | 24
    dd 0xA9000000 | (4 << 15) | (20 << 10) | (28 << 5) | 21
    dd 0xA9000000 | (6 << 15) | (27 << 10) | (28 << 5) | 19
    dd 0x91000000 | (28 << 5) | 27
    A_ADDI 28, 28, -(72 + %2), 8, 0
%endmacro
%macro ENDF 0
    dd 0x91000000 | (27 << 5) | 28
    dd 0xA9400000 | (25 << 10) | (28 << 5) | 26
    dd 0xA9400000 | (2 << 15) | (23 << 10) | (28 << 5) | 24
    dd 0xA9400000 | (4 << 15) | (20 << 10) | (28 << 5) | 21
    dd 0xA9400000 | (6 << 15) | (27 << 10) | (28 << 5) | 19
    dd 0x91000000 | (64 << 10) | (28 << 5) | 28
    dd 0xD65F03C0
%endmacro
; posisi FUNC yang lagi jalan disimpen di %1 (24 byte) / dibalikin dari fungsi sedalem apa pun. rax ketimpa
%macro FRAME_SAVE 1
    mov [%1], rsp
    mov [%1 + 8], rbp
    OPND a, rax
    dd 0xAA0003E0 | (30 << 16) | Na
    mov [%1 + 16], rax
%endmacro
%macro FRAME_BACK 1
    mov rsp, [%1]
    mov rbp, [%1 + 8]
    mov rax, [%1 + 16]
    OPND a, rax
    dd 0xAA0003E0 | (Na << 16) | 30
%endmacro

; argumen OS ke x%1. %2 = register, angka, atau &[alamat]
%macro A_ARG 2
    %defstr %%s %2
    %substr %%c %%s 1
    %if %%c == '&'
        %substr %%t %%s 2,-1
        %deftok %%e %%t
        OPND b, %%e
        A_EA b
        A_ADDI %1, AR, AO, 8, 0
    %else
        OPND b, %2
        %if Kb == 1
            dd 0xAA0003E0 | (Nb << 16) | %1
        %elif Kb == 2
            A_MOVI %1, Vb, 8
        %else
            A_LOAD b, %1, 8
        %endif
    %endif
%endmacro

%macro WIN 1-*
    %define %%f %[IATP]%1
    %assign %%n %0 - 1
    %if %%n > 8
        dd 0xD10083FF
    %endif
    %assign %%i 0
    %rep %%n
        %rotate 1
        %if %%i < 8
            A_ARG %%i, %1
        %else
            A_ARG 8, %1
            dd 0xF9000000 | ((%%i - 8) << 10) | (31 << 5) | 8
        %endif
        %assign %%i %%i + 1
    %endrep
    A_ADR 16, %%f
    dd 0xF9400210
    dd 0xF8000C00 | ((-8 & 0x1FF) << 12) | (28 << 5) | 30
    dd 0xD63F0200
    dd 0xF8400400 | (8 << 12) | (28 << 5) | 30
    %if %%n > 8
        dd 0x910083FF
    %endif
    dd 0xAA0003E9
%endmacro

%define NR_read 63
%define NR_write 64
%define NR_openat 56
%define NR_close 57
%define NR_lseek 62
%define NR_faccessat 48
%define NR_clone 220
%define NR_execve 221
%define NR_wait4 260
%define NR_mkdirat 34
%define NR_unlinkat 35
%define NR_exit_group 94
%define NR_mmap 222

%macro SYS 1-*
    %assign %%nr NR_%1
    %assign %%i 0
    %rep %0 - 1
        %rotate 1
        A_ARG %%i, %1
        %assign %%i %%i + 1
    %endrep
    A_MOVI 8, %%nr, 4
    dd 0xD4000001
    dd 0xAA0003E9
%endmacro

; stack kita dipisah dari sp asli: OS maunya sp rata 16, sedangkan push di sini 8 byte
%define STACK_SIZE 0x800000
%macro ENTRY 0
%ifdef OS_LINUX
    dd 0x910003F3
    SYS mmap, 0, STACK_SIZE, 3, 0x22, -1, 0
%else
    dd 0xD10103FF
    dd 0x910003FC
    WIN VirtualAlloc, 0, STACK_SIZE, 0x3000, 4
%endif
    A_MOVI 16, STACK_SIZE - 256, 8
    dd 0x8B10013C
%ifdef OS_LINUX
    mov rax, rbx
%endif
%endmacro
; alamat argc di linux: rax

%macro ALIGN_CODE 0
    align 4, db 0
%endmacro

; r32 = r32 * r32, lompat ke %3 kalo ga muat di 32-bit bertanda
%macro IMULO 3
    OPND a, %1
    OPND b, %2
    A_VAL b, 4, 17
    dd 0x9B207C00 | (AN << 16) | (Na << 5) | 16
    dd 0xEB20C000 | (16 << 16) | (16 << 5) | 31
    dd 0x2A1003E0 | Na
    jne %3
%endmacro
