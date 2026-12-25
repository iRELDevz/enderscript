; kode mesin buat O_INPUT aux 5 (opt/part.asm): langkah-langkah pertama partisi, tanpa salah tebak lompatan.
; berentinya loop cari itu ga ketebak, jadi elemennya dicek dulu 16 sekaligus jadi topeng bit: kiri yang bikin
; pencarian dari kiri berenti, kanan yang bikin pencarian dari kanan berenti. yang ke-n dari kiri ditukar sama yang
; ke-n dari kanan, persis pasangan yang bakal ditukar loop aslinya. sse2 cukup: yang lama tukarnya, bukan ngeceknya.
;
; instruksinya HURUF BESAR: ini kode buat program hasil, jangan kena makro lapisan x86. yang tergantung programnya
; dicatat di tabel, diisi pas disalin:
%define PV_BASE 0       ; + alamat elemen ke-0
%define PV_END  1       ; + alamat elemen terakhir
%define PV_N    2       ; + banyak elemen
%define PV_CALM 3       ; + alamat catatan berapa partisi kecil berturut-turut yang ga nuker apa-apa
; sisanya cuma satu byte, di-xor
%define PV_LO   4       ; pembanding kiri / kanan: operandnya dituker
%define PV_RO   5
%define PV_LV   6       ; hasilnya dibalik (int: -1) / jenis perbandingannya (float)
%define PV_RV   7
%define PV_UN   8       ; isi byte tanpa tanda
%define PV_FWD  9       ; abis ditukar i maju / j mundur satu elemen
%define PV_BACK 10
%define PV_BAIL 11      ; yang harus balik ke tukar terakhir kalo ga ada yang nahan pencariannya
; ujung-ujungnya (part_ends) ditulis sekali buat elemen dua byte:
%define PV_MUL  12      ; pengali index
%define PV_UP   13      ; + satu elemen
%define PV_DN   14      ; - satu elemen

; data yang udah urut lompatannya ketebak semua, loop aslinya lebih murah. abis PQ_CALM partisi yang ga ngubah
; apa-apa (yang dituker isinya sama juga ga ngubah), PQ_NAP partisi berikutnya diserahin ke loop asli, terus
; dicoba satu lagi. yang panjangnya PQ_LONG ke atas tetep dikerjain di sini: kalo salah kira ruginya kebanyakan
%define PQ_FEW  3
%define PQ_CALM 10
%define PQ_NAP  110
%define PQ_LONG 512

%ifdef CPU_X64
%define PW 64
%define PQ_TAIL 56      ; byte tiap ujung
%define pn rbp
%define pL r8          ; topeng yang belum ditukar
%define pR r9
%define pLn r10         ; topengnya sesudah yang ini
%define pRn r11
%define pl esi          ; posisi yang mau ditukar
%define pr edi
%define plq rsi
%define prq rdi
%define pt rax
%define pA r10d         ; yang terakhir ditukar
%define pB r11d
%define pI [rsp]        ; alamat i sama j sesudah pertukaran terakhir di blok-blok gede
%define pJ [rsp + 8]
%define PQ_BACK 7       ; byte buat ngambil dua-duanya
%else
%define PW 32
%define PQ_TAIL 56
%define pn ebp
%define pL esi
%define pR edi
%define pl eax
%define pr ebx
%define plq eax
%define prq ebx
%define pt ebp
%define pA DWORD [esp]
%define pB DWORD [esp + 4]
%define pI [esp + 8]
%define pJ [esp + 12]
%define PQ_BACK 8
%endif

%macro PQ_AT 2                      ; %1 byte di belakang sini diisi menurut %2
%%at:
    %xdefine PQA_%[PQN] (%%at - %1 - PQS) | (%2 << 11)
    %assign PQN PQN + 1
%endmacro
; dua xmm %1 (dari xmm0) berisi hasil banding elemen di %2 sama xmm5. %3 = LO / RO
%macro PQ_CMP 3
    MOVDQU xmm0, [%2]
%if PQE == 8
    MOVAPD %1, xmm0
    PQ_AT 1, PV_%[%3]O
    CMPPD %1, xmm5, 0
    PQ_AT 1, PV_%[%3]V
    PQ_AT 2, PV_%[%3]O
%else
 %if PQE == 1
    PXOR xmm0, xmm4
 %endif
    MOVDQA %1, xmm5
    PQ_AT 1, PV_%[%3]O
 %if PQE == 1
    PCMPGTB %1, xmm0
 %elif PQE == 2
    PCMPGTW %1, xmm0
 %else
    PCMPGTD %1, xmm0
 %endif
    PQ_AT 1, PV_%[%3]O
%endif
%endmacro
; topeng 16 elemen mulai alamat %2 -> %1
%macro PQ_MASK 3
    PQ_CMP xmm1, %2, %3
%if PQE == 2
    PQ_CMP xmm2, %2 + 16, %3
    PACKSSWB xmm1, xmm2
%elif PQE == 4
    PQ_CMP xmm2, %2 + 16, %3
    PACKSSDW xmm1, xmm2
    PQ_CMP xmm2, %2 + 32, %3
    PQ_CMP xmm3, %2 + 48, %3
    PACKSSDW xmm2, xmm3
    PACKSSWB xmm1, xmm2
%elif PQE == 8
    PQ_CMP xmm2, %2 + 16, %3
    PACKSSDW xmm1, xmm2
    PQ_CMP xmm2, %2 + 32, %3
    PQ_CMP xmm3, %2 + 48, %3
    PACKSSDW xmm2, xmm3
    PACKSSDW xmm1, xmm2
    PQ_CMP xmm2, %2 + 64, %3
    PQ_CMP xmm3, %2 + 80, %3
    PACKSSDW xmm2, xmm3
    PQ_CMP xmm3, %2 + 96, %3
    PQ_CMP xmm4, %2 + 112, %3
    PACKSSDW xmm3, xmm4
    PACKSSDW xmm2, xmm3
    PACKSSWB xmm1, xmm2
%endif
    PMOVMSKB %1, xmm1
%endmacro
; yang topengnya 'masih lanjut' dibalik jadi 'berenti'. float udah langsung berenti
%macro PQ_FLIP 0
%if PQE != 8
    XOR pL, STRICT BYTE 0
    PQ_AT 1, PV_LV
    XOR pR, STRICT BYTE 0
    PQ_AT 1, PV_RV
%endif
%endmacro
; tukar elemen %1 + pl sama %1 + pr (%2: basis yang kanan)
%macro PQ_SWAP 2
%define %%l %1 + plq * PQE
%define %%r %2 + prq * PQE
%ifdef CPU_X64
 %if PQE == 1
    MOVZX eax, BYTE [%%l]
    MOVZX ebx, BYTE [%%r]
    MOV [%%l], bl
    MOV [%%r], al
 %elif PQE == 2
    MOVZX eax, WORD [%%l]
    MOVZX ebx, WORD [%%r]
    MOV [%%l], bx
    MOV [%%r], ax
 %elif PQE == 4
    MOV eax, [%%l]
    MOV ebx, [%%r]
    MOV [%%l], ebx
    MOV [%%r], eax
 %else
    MOV rax, [%%l]
    MOV rbx, [%%r]
    MOV [%%l], rbx
    MOV [%%r], rax
 %endif
%elif PQE == 1
    MOV ebp, eax
    MOV al, [%1 + ebp]
    MOV ah, [%%r]
    MOV [%1 + ebp], ah
    MOV [%%r], al
    MOV eax, ebp
%elif PQE == 2
    MOVD xmm0, [%%l]
    MOVZX ebp, WORD [%%r]
    MOV [%%l], bp
    MOVD ebp, xmm0
    MOV [%%r], bp
%elif PQE == 4
    MOVD xmm0, [%%l]
    MOV ebp, [%%r]
    MOV [%%l], ebp
    MOVD [%%r], xmm0
%else
    MOVSD xmm0, [%%l]
    MOVSD xmm1, [%%r]
    MOVSD [%%l], xmm1
    MOVSD [%%r], xmm0
%endif
%endmacro
; isi elemen ke-ebp dari ecx -> %1. yang pecahan setengah atasnya aja
%macro PQ_PEEK 1
%if PQE == 1
    MOVZX %1, BYTE [ecx + ebp]
%elif PQE == 2
    MOVZX %1, WORD [ecx + ebp * 2]
%else
    MOV %1, [ecx + ebp * PQE + PQE - 4]
%endif
%endmacro
; satu langkah ngebalik urutan bit pR: tetangga sejauh %1 dituker
%macro PQ_REV 3
%ifdef CPU_X64
    MOV rbx, %2
    MOV rax, r9
    SHR rax, %1
    AND rax, rbx
    AND r9, rbx
%else
    MOV eax, edi
    SHR eax, %1
    AND eax, %3
    AND edi, %3
%endif
%if %1 == 4
    SHL pR, 4
    OR pR, rax
%else
    LEA pR, [rax + pR * (1 << %1)]
%endif
%endmacro
%macro PQ_SC 2                       ; isian yang cuma ada di part_ends
%ifdef PQ_SHARE
    PQ_AT %1, %2
%endif
%endmacro
%macro PQ_ENDS 1                    ; ujung %1. rcx = alamat elemen sebelum i, flagnya masih dari pl lawan pr
%%s:
%if %1 == PQ_FULL
    SETE dl
    MOVZX edx, dl
    ADD pl, edx
    SUB pr, edx
%endif
%if %1 <= PQ_STOP
    LEA edx, [rcx + prq * PQE]
    PQ_SC 1, PV_MUL
    LEA ecx, [rcx + plq * PQE]
    PQ_SC 1, PV_MUL
%else
 %if %1 == PQ_MEET || %1 == PQ_GLUE
    LEA eax, [rcx + plq * PQE]
    PQ_SC 1, PV_MUL
 %elif %1 == PQ_MEER || %1 == PQ_GLUR
    LEA eax, [rcx + prq * PQE]
    PQ_SC 1, PV_MUL
 %endif
 %ifdef CPU_X86
    MOV ebp, pA
    MOV esi, pB
    %define %%a ebp
    %define %%b esi
 %else
    %define %%a r10
    %define %%b r11
 %endif
 %if %1 <= PQ_MEER
    LEA edx, [rcx + %%b * PQE - PQE]
    PQ_SC 2, PV_MUL
    PQ_SC 1, PV_DN
    LEA ecx, [rcx + %%a * PQE + PQE]
    PQ_SC 2, PV_MUL
    PQ_SC 1, PV_UP
 %else
    LEA edx, [rcx + %%b * PQE]
    PQ_SC 1, PV_MUL
    LEA ecx, [rcx + %%a * PQE]
    PQ_SC 1, PV_MUL
 %endif
    TEST %%a, %%a
    CMOVZ ecx, pI
    CMOVZ edx, pJ
 %if %1 != PQ_HEAD && %1 != PQ_LAST
  %if %1 <= PQ_MEER
    CMP ecx, edx
    JAE %%r
  %endif
  %if %1 == PQ_MEET || %1 == PQ_GLUE
    CMP eax, edx
    CMOVA eax, edx
  %else
    CMP eax, ecx
    CMOVB eax, ecx
  %endif
    MOV ecx, eax
    MOV edx, eax
 %endif
 %%r:
%endif
    TIMES PQ_TAIL - ($ - %%s) NOP
%endmacro

; pembandingnya di xmm5 disebar ke semua lajur
%macro PQ_FIT 1
%if PQE < 4
    MOVD eax, xmm5
    ; pembandingnya ga muat di elemennya: jarang, dibiarin
 %if PQE == 1
    ADD eax, STRICT DWORD 0x80
    PQ_AT 4, PV_UN
    CMP eax, 0xFF
 %else
    ADD eax, 0x8000
    CMP eax, 0xFFFF
 %endif
    JA %1
%endif
%endmacro
%macro PQ_WIDE 0
%if PQE == 8
    UNPCKLPD xmm5, xmm5
%else
 %if PQE == 1
    MOV eax, STRICT DWORD 0
    PQ_AT 4, PV_UN
    PQ_AT 3, PV_UN
    PQ_AT 2, PV_UN
    PQ_AT 1, PV_UN
    MOVD xmm4, eax
    PSHUFD xmm4, xmm4, 0
    PUNPCKLBW xmm5, xmm5
 %endif
 %if PQE < 4
    PSHUFLW xmm5, xmm5, 0
 %endif
    PSHUFD xmm5, xmm5, 0
 %if PQE == 1
    PXOR xmm5, xmm4
 %endif
%endif
%endmacro
%macro PQ_CODE 1
%push ptk
%assign PQE %1
%assign PQG PQE / 2 - PQE / 8       ; log2 PQE
%assign PQN 0
part_%1:
%define PQS part_%1
    ; ecx = i, edx = j, xmm5 = pembandingnya. yang tinggal segelintir lebih murah di loop aslinya
    LEA eax, [rcx + PQ_FEW]
    CMP edx, eax
    JL %$same
    CMP DWORD [ABS NOSPLIT DWORD 0], STRICT BYTE PQ_CALM
    PQ_AT 5, PV_CALM
    JAE %$calm
%$wake:
    CMP ecx, 1
    JL %$same
    CMP edx, STRICT DWORD 0
    PQ_AT 4, PV_N
    JG %$same
    CMP ecx, edx
    JG %$same
    PQ_FIT %$same
    PUSH rbx
    PUSH rsi
    PUSH rdi
    PUSH pn
%ifdef CPU_X64
    PUSH r8
    PUSH r9
    PUSH r10
    PUSH r11
%endif
    PQ_WIDE
    LEA ecx, [NOSPLIT DWORD rcx * PQE + 0]
    PQ_AT 4, PV_BASE
    LEA edx, [NOSPLIT DWORD rdx * PQE + 0]
    PQ_AT 4, PV_BASE
    PUSH rdx
    PUSH rcx
%ifdef CPU_X86
    SUB esp, 8
%endif
%$round:
    MOV ebp, edx
    SUB ebp, ecx                    ; (n - 1) * PQE
    CMP ebp, (PW - 2) * PQE
    JL %$small
    ; dua blok di ujung-ujungnya, ga pernah ketemu
%if PQE < 4 || PW == 32
 %assign PQK 0
 %rep PW / 16
    PQ_MASK eax, rcx + PQK * 16 * PQE, L
    PQ_MASK ebx, rdx + (PQK * 16 - PW + 1) * PQE, R
  %if PQK == 0
   %ifdef CPU_X64
    MOV r8d, eax
    MOV r9d, ebx
   %else
    MOV esi, eax
    MOV edi, ebx
   %endif
  %else
    SHL rax, 16 * PQK
    SHL rbx, 16 * PQK
    OR pL, rax
    OR pR, rbx
  %endif
 %assign PQK PQK + 1
 %endrep
%else
    XOR esi, esi
%$masks:
    PQ_MASK eax, rcx + rsi, L
    PQ_MASK ebx, rdx + rsi - (PW - 1) * PQE, R
    SHL rax, 48
    SHL rbx, 48
    SHR r8, 16
    SHR r9, 16
    OR r8, rax
    OR r9, rbx
    ADD esi, 16 * PQE
    CMP esi, 64 * PQE
    JB %$masks
%endif
    PQ_FLIP
    ; yang kanan urutannya dibalik: nyari bit paling bawah lebih murah dari yang paling atas
    BSWAP pR
    PQ_REV 4, 0x0F0F0F0F0F0F0F0F, 0x0F0F0F0F
    PQ_REV 2, 0x3333333333333333, 0x33333333
    PQ_REV 1, 0x5555555555555555, 0x55555555
    ; bit terakhir jadi penjaga, biar topengnya ga pernah kosong
    CMP ebp, (PW * 2 - 1) * PQE
    JL %$short
    BTS pL, PW - 1
    BTS pR, PW - 1
%$go:
%ifdef CPU_X64
    LEA r10, [r8 - 1]
    LEA r11, [r9 - 1]
    AND r10, r8
    JZ %$zero
    AND r11, r9
    JZ %$zero
%$sw:
    TZCNT rsi, r8                  ; cpu lama bacanya bsf: sama aja, ga pernah nol
    TZCNT rdi, r9
    NEG rdi
    MOV r8, r10
    MOV r9, r11
    PQ_SWAP rcx, rdx
    LEA r10, [r8 - 1]
    LEA r11, [r9 - 1]
    AND r10, r8
    JZ %$none
    AND r11, r9
    JNZ %$sw
%else
    LEA ebp, [esi - 1]
    TEST ebp, esi
    JZ %$zero
    LEA ebp, [edi - 1]
    TEST ebp, edi
    JZ %$zero
%$sw:
    TZCNT eax, esi
    LEA ebp, [esi - 1]
    TZCNT ebx, edi
    AND esi, ebp
    LEA ebp, [edi - 1]
    NEG ebx
    AND edi, ebp
    PQ_SWAP ecx, edx
    LEA ebp, [esi - 1]
    TEST ebp, esi
    JZ %$none
    LEA ebp, [edi - 1]
    TEST ebp, edi
    JNZ %$sw
%endif
%$none:
    LEA eax, [BYTE rcx + plq * PQE + 0]
    PQ_AT 1, PV_FWD
    LEA ebx, [BYTE rdx + prq * PQE + 0]
    PQ_AT 1, PV_BACK
    MOV pI, rax
    MOV pJ, rbx
%$zero:
    ; satu blok abis. i sama j maju ke yang belum ditukar
    TZCNT plq, pL
    TZCNT prq, pR
    NEG prq
    LEA ecx, [rcx + plq * PQE]
    LEA edx, [rdx + prq * PQE]
    JMP %$round
%$short:
    ; bloknya separo dari yang tersisa. selalu nyisa dua: i harus tetep di bawah j, kalo ga loop luarnya
    ; udahan padahal pencariannya masih di tengah jalan
    SUB ebp, PQE
    SHR ebp, PQG + 1
    XOR eax, eax
    BTS rax, pn
    LEA rbx, [rax * 2 - 1]
    OR pL, rax
    OR pR, rax
    AND pL, rbx
    AND pR, rbx
    JMP %$go

%$small:
    ; sisanya muat satu topeng: bit k = elemen i - 1 + k. sebelah luarnya ikut, itu yang nahan pencariannya
%if PQG
    SAR ebp, PQG
%endif
    INC ebp                         ; n, paling dikit 1
%ifdef CPU_X64
    PQ_MASK r8d, rcx - PQE, L
    PQ_MASK r9d, rcx - PQE, R
%else
    PQ_MASK esi, rcx - PQE, L
    PQ_MASK edi, rcx - PQE, R
%endif
    CMP ebp, 14
    JA %$more
%$got:
    PQ_FLIP
    XOR eax, eax
    BTS rax, pn
    LEA rax, [rax * 2 - 1]
    AND pR, rax                     ; 0..n
    ADD rax, rax
    AND pL, rax                     ; 1..n + 1
    ; di luar array ga ada yang nahan
    CMP ecx, STRICT DWORD PQE
    PQ_AT 4, PV_BASE
    JE %$left
%$lok:
    CMP edx, STRICT DWORD 0
    PQ_AT 4, PV_END
    JE %$right
%$rok:
    TEST pL, pL
    JZ %$bail
    TEST pR, pR
    JZ %$bail
    SUB ecx, PQE
%ifdef CPU_X64
    XOR r10d, r10d
    LEA r11d, [pn + 1]
%else
    INC ebp
    MOV pB, ebp
    MOV pA, 0
%endif
    TZCNT plq, pL
    BSR prq, pR
    CMP pl, pr
    JAE %$still
%$s2:
    ; yang ditukar sekarang nahan pencarian dari arah satunya
%ifdef CPU_X64
    MOV r10d, esi
    MOV r11d, edi
    LEA rax, [r8 - 1]
    AND r8, rax
    BTR r9, rdi
    BTS r8, rdi
    BTS r9, rsi
    PQ_SWAP rcx, rcx
%else
    MOV pA, eax
    MOV pB, ebx
    LEA ebp, [esi - 1]
    AND esi, ebp
    BTR edi, ebx
    BTS esi, ebx
    BTS edi, eax
    PQ_SWAP ecx, ecx
%endif
    TZCNT plq, pL
    BSR prq, pR
    CMP pl, pr
    JB %$s2
    ; yang terakhir dituker isinya sama? catatannya nambah satu, kalo beda balik ke nol
%ifdef CPU_X64
    XOR rax, rbx
    CMP rax, 1
%else
    MOV ebp, pA
    PQ_PEEK edx
    MOV ebp, pB
    PQ_PEEK ebp
    XOR edx, ebp
    CMP edx, 1
%endif
    SBB edx, edx
    MOV ebp, [ABS NOSPLIT DWORD 0]
    PQ_AT 4, PV_CALM
    INC ebp
    AND ebp, edx
    MOV [ABS NOSPLIT DWORD 0], ebp
    PQ_AT 4, PV_CALM
    CMP pl, pr
%$done:
part_t%1:
    PQ_ENDS PQ_FULL
    JMP SHORT %$out
%$bail:
    JMP SHORT %$out
    PQ_AT 1, PV_BAIL
    MOV ecx, pI
    MOV edx, pJ
%$out:
    SUB ecx, STRICT DWORD 0
    PQ_AT 4, PV_BASE
    SUB edx, STRICT DWORD 0
    PQ_AT 4, PV_BASE
    MOV eax, ecx
%if PQG
    SHR eax, PQG
    SHR edx, PQG
%endif
    ADD rsp, 16
%ifdef CPU_X64
    POP r11
    POP r10
    POP r9
    POP r8
%endif
    POP pn
    POP rdi
    POP rsi
    POP rbx
    JMP %$end
%$again:
    MOV DWORD [ABS NOSPLIT DWORD 0], STRICT DWORD PQ_CALM - 1
    PQ_AT 8, PV_CALM
    JMP %$wake
    ; ga ada yang ditukar: biasanya karena pembandingnya emang udah di tengah-tengah. posisinya diambil dari
    ; panjangnya, bukan dari topeng, jadi cpu bisa nebak terus dan ngerjain partisi berikutnya duluan
%$still:
    INC DWORD [ABS NOSPLIT DWORD 0]
    PQ_AT 4, PV_CALM
%ifdef CPU_X64
    INC ebp
%endif
    SHR ebp, 1
    CMP pl, ebp
    JNE %$guess
    CMP pr, ebp
    JNE %$guess
    MOV pl, ebp
    MOV pr, ebp
%$guess:
    CMP pl, pr
    JMP %$done
%$left:
    AND pR, -2
    JMP %$lok
%$right:
    LEA eax, [pn + 1]
    BTR pL, rax
    JMP %$rok
%$more:
%ifdef CPU_X64
    SHL r8, 48
    SHL r9, 48
    MOV esi, 16 * PQE
%$rest:
    PQ_MASK eax, rcx + rsi - PQE, L
    PQ_MASK ebx, rcx + rsi - PQE, R
    SHL rax, 48
    SHL rbx, 48
    SHR r8, 16
    SHR r9, 16
    OR r8, rax
    OR r9, rbx
    ADD esi, 16 * PQE
    CMP esi, 64 * PQE
    JB %$rest
%else
    PQ_MASK eax, ecx + 15 * PQE, L
    PQ_MASK ebx, ecx + 15 * PQE, R
    SHL eax, 16
    SHL ebx, 16
    OR esi, eax
    OR edi, ebx
%endif
    JMP %$got
%$calm:
    MOV eax, edx
    SUB eax, ecx
    CMP eax, PQ_LONG
    JGE %$wake
    MOV eax, [ABS NOSPLIT DWORD 0]
    PQ_AT 4, PV_CALM
    INC eax
    CMP eax, PQ_CALM + PQ_NAP
    JAE %$again
    MOV [ABS NOSPLIT DWORD 0], eax
    PQ_AT 4, PV_CALM
%$same:
    MOV eax, ecx
%$end:
part_e%1:
%assign PQK 0
%rep PQN
    dw PQA_%[PQK]
%assign PQK PQK + 1
%endrep
    dw 0xFFFF
%pop
%endmacro

; partisi satu arah (aux IN_PACK): elemen ecx..edx yang lolos dituker ke depan satu-satu, mulai dari tempat ecx.
; eax = tempat berikutnya, -1 = ga dikerjain. yang belum dicek ga pernah kesentuh pertukaran, jadi topengnya
; boleh dibikin sekaligus
%macro PQ_FRONT 0
%if PQE == 8
 %ifdef CPU_X64
    MOV rbx, [rcx]
    MOV rbp, [rsi + rdi * 8]
    MOV [rcx], rbp
    MOV [rsi + rdi * 8], rbx
 %else
    MOVSD xmm0, [ecx]
    MOVSD xmm1, [esi + edi * 8]
    MOVSD [ecx], xmm1
    MOVSD [esi + edi * 8], xmm0
 %endif
%elif PQE == 4
    MOV ebx, [rcx]
    MOV ebp, [rsi + rdi * 4]
    MOV [rcx], ebp
    MOV [rsi + rdi * 4], ebx
%elif PQE == 2
    MOVZX ebx, WORD [rcx]
    MOVZX ebp, WORD [rsi + rdi * 2]
    MOV [rcx], bp
    MOV [rsi + rdi * 2], bx
%elifdef CPU_X64
    MOVZX ebx, BYTE [rcx]
    MOVZX ebp, BYTE [rsi + rdi]
    MOV [rcx], bpl
    MOV [rsi + rdi], bl
%else
    MOVZX ebx, BYTE [ecx]
    MOVD xmm0, ebx
    MOVZX ebx, BYTE [esi + edi]
    MOV [ecx], bl
    MOVD ebx, xmm0
    MOV [esi + edi], bl
%endif
%endmacro
%macro PQ_PACK 1
%push plk
%assign PQE %1
%assign PQG PQE / 2 - PQE / 8
%assign PQN 0
pack_%1:
%define PQS pack_%1
    CMP ecx, 1
    JL %$no
    CMP edx, STRICT DWORD 0
    PQ_AT 4, PV_N
    JG %$no
    LEA eax, [rcx + PQ_FEW]         ; ga bakal muter: ecx udah pasti ga lewat edx
    CMP ecx, edx
    JG %$no
    CMP edx, eax
    JL %$no
    PQ_FIT %$no
    PUSH rbx
    PUSH rsi
    PUSH rdi
    PUSH pn
    PQ_WIDE
    LEA ecx, [NOSPLIT DWORD rcx * PQE + 0]
    PQ_AT 4, PV_BASE
    LEA edx, [NOSPLIT DWORD rdx * PQE + 0]
    PQ_AT 4, PV_BASE
    MOV esi, ecx
%$block:
    PQ_MASK eax, rsi, L
    MOV ebp, edx
    SUB ebp, esi
%if PQG
    SHR ebp, PQG                    ; sisanya, kurang satu
%endif
%ifdef CPU_X64
    CMP ebp, 16
    JB %$got
    SHL rax, 48
    MOV edi, 16 * PQE
%$more:
    PQ_MASK ebx, rsi + rdi, L
    SHL rbx, 48
    SHR rax, 16
    OR rax, rbx
    ADD edi, 16 * PQE
    CMP edi, 64 * PQE
    JB %$more
%$got:
%else
    PQ_MASK ebx, esi + 16 * PQE, L
    SHL ebx, 16
    OR eax, ebx
%endif
%if PQE != 8
    XOR rax, STRICT BYTE 0
    PQ_AT 1, PV_LV
%endif
    NOT rax                         ; topengnya yang bikin berenti, di sini butuhnya yang lolos
    CMP ebp, PW - 1
    JAE %$whole
    XOR ebx, ebx
    BTS rbx, pn
    LEA rbx, [rbx * 2 - 1]
    AND rax, rbx
%$whole:
    ; selama belum ada yang gagal, semuanya dituker sama dirinya sendiri
    CMP ecx, esi
    JNE %$go
    MOV rbx, rax
    NOT rbx
    TEST rbx, rbx
    JZ %$all
    TZCNT rdi, rbx
    LEA ecx, [rcx + rdi * PQE]
    LEA rbx, [rax + 1]
    AND rax, rbx
%$go:
    TEST rax, rax
    JZ %$next
%$swap:
    TZCNT rdi, rax
    PQ_FRONT
    LEA ecx, [rcx + PQE]
    LEA rbx, [rax - 1]
    AND rax, rbx
    JNZ %$swap
%$next:
    ADD esi, PW * PQE
    CMP esi, edx
    JBE %$block
    MOV eax, ecx
    SUB eax, STRICT DWORD 0
    PQ_AT 4, PV_BASE
%if PQG
    SHR eax, PQG
%endif
    POP pn
    POP rdi
    POP rsi
    POP rbx
    JMP %$end
%$all:
    ADD ecx, PW * PQE
    JMP %$next
%$no:
    MOV eax, -1
%$end:
packe_%1:
%assign PQK 0
%rep PQN
    dw PQA_%[PQK]
%assign PQK PQK + 1
%endrep
    dw 0xFFFF
%pop
%endmacro

BSS
pq_val  resd 15
CODE

RODATA
part_tab:                           ; per log2 byte per elemen: kode, tabel isian, ujungnya
%assign PQG 0
%rep 4
%assign PQK 1 << PQG
    dw part_%[PQK] - part_1, part_e%[PQK] - part_1, part_t%[PQK] - part_%[PQK]
%assign PQG PQG + 1
%endrep
%assign PQG 0                       ; yang satu arah
%rep 4
%assign PQK 1 << PQG
    dw pack_%[PQK] - part_1, packe_%[PQK] - part_1, 0
%assign PQG PQG + 1
%endrep
part_ends:                          ; ujung yang lain: kode, terus tabel isiannya
%assign PQE 2
%define PQ_SHARE
%assign PQK PQ_STOP
%rep 7
 %assign PQN 0
 %define PQS (part_ends + (PQK - 1) * PQ_TAIL)
    PQ_ENDS PQK
 %xdefine PQL_%[PQK] PQN
 %assign PQJ 0
 %rep PQN
  %xdefine PQT_%[PQK]_%[PQJ] PQA_%[PQJ]
  %assign PQJ PQJ + 1
 %endrep
%assign PQK PQK + 1
%endrep
%undef PQ_SHARE
part_mul:
%assign PQK PQ_STOP
%rep 7
 %assign PQJ 0
 %rep 6
  %if PQJ < PQL_%[PQK]
    dw PQT_%[PQK]_%[PQJ]
  %else
    dw 0xFFFF
  %endif
  %assign PQJ PQJ + 1
 %endrep
%assign PQK PQK + 1
%endrep
%undef PQE
    PQ_CODE 1
    PQ_CODE 2
    PQ_CODE 4
    PQ_CODE 8
    PQ_PACK 1
    PQ_PACK 2
    PQ_PACK 4
    PQ_PACK 8
CODE_AFTER_RODATA

; node partisi rbx: i masuk ecx, j masuk edx, pembandingnya xmm5
FUNC c_part, 16
    cmp dword [v_avx], 0
    je .piv
    call v_done
.piv:
    mov edx, [rbx + N_C]
    ND rax, edx
    IS_FLT rax
    jne .int
    mov ecx, VEC0 + 5
    call f_get
    jmp .ends
.int:
    xor ecx, ecx
    call mov_rn
    mov eax, 0xE86E0F66             ; movd xmm5, eax
    call o4
.ends:
    mov esi, [rbx + N_A]
    mov edi, [rbx + N_B]
    mov ecx, edi
    call loc_of
    cmp eax, 1
    jne .i_first
    mov ecx, esi
    call loc_of
    cmp eax, 2
    je .swap
    mov ecx, 2
    mov edx, edi
    call mov_rn
    mov ecx, 1
    mov edx, esi
    call mov_rn
    jmp .copy
.swap:
    mov eax, 0x87
    call o1
    mov eax, 0xCA                   ; xchg ecx, edx
    call o1
    jmp .copy
.i_first:
    mov ecx, 1
    mov edx, esi
    call mov_rn
    mov ecx, 2
    mov edx, edi
    call mov_rn
.copy:
    mov ecx, [rbx + N_D]
    call el_size
    mov r12d, eax
    call bit_size
    mov r13d, eax                   ; log2 byte per elemen
    cmp byte [rbx + N_AUX], IN_PACK
    jne .both
    add eax, 4
.both:
    lea eax, [eax + eax * 2]
    lea rsi, [part_tab]
    lea rsi, [rsi + rax * 2]
    movzx edx, word [rsi]
    movzx edi, word [rsi + 2]
    lea rax, [part_1]
    mov r8d, edi
    sub r8d, edx
    add rdi, rax                    ; tabel isiannya
    add rdx, rax
    mov r14, [o_ptr]
    mov rcx, r14
    mov eax, r8d
    add rax, r14
    mov [o_ptr], rax
    call mem_copy
    movzx eax, word [rsi + 4]
    mov [L(0)], eax                 ; tempat ujungnya
    movzx r15d, byte [rbx + N_AUX + 1]
    and r15d, 7
    lea rsi, [pq_val]
    mov ecx, [rbx + N_D]
    call var_va
    sub eax, r12d
    mov [rsi + PV_BASE * 4], eax
    mov ecx, [rbx + N_D]
    VARP rdx, ecx
    mov edx, [rdx + VR_ALEN]
    mov [rsi + PV_N * 4], edx
    imul edx, r12d
    add eax, edx
    mov [rsi + PV_END * 4], eax
    mov dword [rsi + PV_CALM * 4], STATE_VA + S_CALM
    movzx eax, word [rbx + N_AUX]
    shr eax, PN_L
    and eax, 3
    xor edx, edx
    call .cmp
    movzx eax, word [rbx + N_AUX]
    shr eax, PN_R
    mov edx, 1
    call .cmp
    xor eax, eax
    cmp r12d, 1
    jne .signed
    mov ecx, [rbx + N_D]
    mov rdx, [av_range]
    cmp dword [rdx + rcx * 8], 0
    jl .signed
    mov eax, 0x80
.signed:
    mov [rsi + PV_UN * 4], eax
    ; yang diem di tempat: nol
    xor eax, eax
    cmp r15d, PQ_LAST
    jae .stay
    mov eax, r12d
.stay:
    mov [rsi + PV_FWD * 4], eax
    neg eax
    mov [rsi + PV_BACK * 4], eax
    mov eax, PQ_BACK
    cmp r15d, PQ_HEAD
    je .bail
    cmp r15d, PQ_LAST
    je .bail
    xor eax, eax
.bail:
    mov [rsi + PV_BAIL * 4], eax
    call .fix
    ; ujung yang lain: ditulis buat elemen dua byte, jadi pengalinya ikut diisi
    test r15d, r15d
    jz .r
    dec r15d
    lea rdx, [part_ends]
    imul eax, r15d, PQ_TAIL
    add rdx, rax
    mov eax, [L(0)]
    add r14, rax
    mov rcx, r14
    mov r8d, PQ_TAIL
    call mem_copy
    mov eax, r13d
    xor eax, 1
    shl eax, 6
    mov [rsi + PV_MUL * 4], eax
    mov eax, r12d
    xor eax, 2
    mov [rsi + PV_UP * 4], eax
    mov eax, r12d
    neg eax
    xor eax, -2
    mov [rsi + PV_DN * 4], eax
    lea rdi, [part_mul]
    imul eax, r15d, 12
    add rdi, rax
    call .fix
.r:
    xor eax, eax
    mov [fl_node], eax
    mov [fl_val], eax
    ENDF
; isian tabel rdi ditaruh di kode mulai r14
.fix:
    movzx eax, word [rdi]
    add rdi, 2
    cmp eax, 0xFFFF
    je .f_r
    mov ecx, eax
    shr ecx, 11
    and eax, 0x7FF
    add rax, r14
    mov edx, [rsi + rcx * 4]
    cmp ecx, PV_CALM
    ja .byte
    add [rax], edx
    jmp .fix
.byte:
    xor [rax], dl
    jmp .fix
.f_r:
    ret
; perbandingan eax (PO_*) sisi edx jadi isian. yang ada di simd cuma > (int), sama 'bukan <' / 'bukan <=' (float)
.cmp:
    lea rcx, [part_cmp]
    cmp r12d, 8
    jne .c_int
    add eax, 4
.c_int:
    movzx eax, word [rcx + rax * 2]
    movzx ecx, al
    mov [rsi + rdx * 4 + PV_LO * 4], ecx
    shr eax, 8
    mov [rsi + rdx * 4 + PV_LV * 4], eax
    ret
RODATA
part_cmp:                           ; < > <= >=: dituker, terus dibalik
    db 0, -1, 5, -1, 5, 0, 0, 0
    db 0, 5, 5, 5, 0, 6, 5, 6
CODE_AFTER_RODATA
