; bentuk antara (IR) yang dipake semua cpu: ssa terstruktur, satu node 64 byte.
; nomor node = jarak byte dari awal arena, 0 = ga ada.

%define N_OP    0
%define N_FL    1
%define N_AUX   2
%define N_A     4
%define N_B     8
%define N_C     12
%define N_D     16
%define N_LO    20
%define N_HI    24
%define N_RG    28
%define N_NEXT  32
%define N_PREV  36
%define N_MAP   40
%define N_USE   44      ; jumlah pemakai, habis itu dipake ra buat induk grupnya
%define N_POS   48
%define N_SEG   52
%define N_LOC   56
%define N_W     60
%define N_SIZE  64

; region: node juga, tapi ga masuk daftar. nentuin apa yang kelihatan dari mana
%define RG_OPEN N_FL
%define RG_PAR  N_A
%define RG_LOOP N_B     ; marker loopnya kalo region ini badan loop
%define RG_LVL  N_C
%define RG_DEP  N_D     ; berapa loop di luarnya (termasuk diri sendiri)
%define RG_ELSE N_LO    ; marker else kalo region ini cabang else
%define RG_IF   N_HI    ; marker if-nya
%define RG_S0   N_SEG   ; loop: statement badannya, dari..sebelum
%define RG_S1   N_LOC
%define RG_SIB  N_POS   ; cabang else: region cabang satunya yang barusan ditutup

; nilai
%define O_CONST   1
%define O_LOADV   2     ; c = variabel. aux: modal, isinya di register aux - 1
%define O_ADD     3
%define O_SUB     4
%define O_MUL     5
%define O_AND     6
%define O_OR      7
%define O_XOR     8
%define O_NEG     9
%define O_SHL     10    ; c = geseran. aux SHL_TURN: yang keluar di atas masuk lagi dari bawah (cuma dari late.asm)
%define SHL_TURN  1
%define O_SHR     11
%define O_SAR     12
%define O_DIV     13
%define O_MOD     14
%define O_CMP     15    ; aux = kondisi, hasil 0/1
%define O_SEL     16    ; a = kondisi, b = kalo benar, c = kalo salah
%define O_LOAD    17    ; a = index, b = versi isi array, c = variabel, d = tambahan index
                        ; x86, simd, aux 1: satu elemen langsung disebar ke semua lajur, aux LD_AHEAD: yang
                        ; LD_BYTES di depannya sekalian mulai diambil ke cache
%define LD_AHEAD  2
%define LD_BYTES  1024
%define LD_TWICE  4       ; x86, bukan simd: index a dikali dua dulu
%define O_PI      18    ; a dengan jangkauan [c, d], ga ada kodenya
%define O_PHI     19    ; a = arg pertama, b = marker pemiliknya
%define O_MULH    20    ; simd: separo atas a * b (tanpa tanda). aux 1: lajur 32 bit tapi isinya muat 16
%define O_VQUO    21    ; simd: a / b, dua-duanya isinya bebas. aux 1: semuanya di bawah 2^24, cukup float
%define O_SQRT    22    ; akar a yang ga minus, dibuletin (bisa kelebihan satu). aux 1: pengali 64-bit buat bagi a
%define O_GCD     23    ; ujungnya x, y = y, x % y sampai y nol. x = a, y = b
                        ; aux SH_*: a digeser b, yang kepake cuma 5 bit terbawah b
%define SH_L      1
%define SH_R      2     ; tandanya ikut
%define SH_U      3     ; yang masuk nol
%define SH_DIV    4     ; bukan geser: a / b tanpa tanda, b udah pasti bukan nol
%define SH_MOD    5     ; sisanya
; angka pecahan (double). nodenya selalu ditandain FL_FLT, jangkauannya ga dicatat
%define O_FCONST  24    ; c = separo bawah, d = separo atas
%define O_FADD    25
%define O_FSUB    26
%define O_FMUL    27
%define O_FDIV    28
%define O_FNEG    29    ; b = topeng tandanya (x86 doang)
%define O_I2F     30    ; int a jadi pecahan
%define O_FCMP    31    ; aux = FC_*, hasil 0/1
%define O_F2I     32    ; pecahan a jadi int, dibuletin ke arah nol. kelewatan: mentok, nan: 0
%define O_PUREEND 32    ; op biasa sampai sini
%define O_VSPLAT  33    ; a disebar ke semua lajur, aux 1: + 0 1 2 3 .., aux 2: - 0 1 2 3 ..
%define VS_PUT    0xFFFF ; aux-nya segini: a itu udah simd, cuma disalin biar bisa dititip di memori
%define VS_GET    0xFFFE ; sama, tapi buat ngambil titipannya ke register
%define O_VSUM    34    ; jumlah semua lajur 32 bit a
%define O_INPUT   35    ; d = baris. aux 2 + 256 * n: manggil fungsi d, n modal di a b c. aux 3: angka acak a..b
                        ; aux 4: yang dibaca pecahan
                        ; aux IN_PART: langkah-langkah awal partisi array d (part.asm). a = i, b = j, c = pembandingnya,
                        ; sisa aux-nya ujungnya (PQ_*), terus perbandingan kiri sama kanan (PO_*). hasilnya i.
                        ; j-nya diambil node IN_PART_J (a = node partisinya) yang selalu persis di belakangnya
%define IN_PART   5
%define IN_PART_J 6
                        ; aux IN_PACK: partisi satu arah array d, elemen a..b. hasilnya tempat berikutnya, -1 = ga dikerjain
%define IN_PACK   7
%define IN_PAR    8             ; bagi loop ke beberapa inti (par.asm)
%define PN_L      11
%define PN_R      13
%define O_STREQ   36    ; a,c = kiri, b,d = kanan (aux 1: kanan teks konstan d,w ; aux 2: kanan null)
                        ; aux 3 + 256 * kondisi (+ 2048: mundur): nyari index dari a + d yang isi array c-nya
                        ; <kondisi> b. ga ada yang kena: hasilnya index di luar array
                        ; aux SQ_*: a, c doang
%define SQ_INT 4        ; teksnya dibaca jadi int
%define SQ_FLT 5        ; jadi pecahan
%define SQ_LEN 6        ; banyak hurufnya
%define SQ_CHAR 7       ; kode huruf ke-b (byte-bytenya, yang pertama paling bawah). d = baris. bisa error
%define SQ_CHARF 8      ; sama, tapi a = SQ_ONE teks itu, dan isinya belum berubah dari situ
                        ; + 256 * NB_*: beberapa byte dijadiin angka, b = byte terakhirnya, a = SQ_BLEN
%define NB_N    7       ; banyak bytenya, 1..4
%define NB_REV  8       ; yang pertama paling kecil
%define SQ_ONE 9        ; panjangnya kalo hurufnya satu byte semua, selain itu 0
%define SQ_FLAT 10      ; sama, sekalian isinya disalin ke array d
%define SQ_BLEN 11      ; panjangnya, dalam byte
%define SQ_FIND 12      ; letak kata di teks c, 0 kalo ga ada. a = mulai dari mana, d = teks katanya, atau tempat
                        ; posisi pool sama panjangnya dari [ir] (SF_LIT). aux + 256 * SF_*
%define SF_LIT  1       ; urutannya sama kayak CF_* di rt/cut.asm
%define SF_BYTE 2       ; yang diitung byte
%define SF_NEAR 4       ; teksnya punya catatan (tc_var)
%define SQ_AT   13      ; di teks c mulai dari a ada kata d (kayak SF_LIT, 1 sampai 16 byte)? aux + 256 * AT_*
%define AT_BYTE 1       ; yang diitung byte
%define AT_HOME 2       ; yang diitung huruf, b = SQ_ONE teksnya. katanya ascii semua
%define AT_NEAR 3       ; sama, tapi SQ_ONE-nya ga ada. dua-duanya teksnya punya catatan (tc_var)
%define FIND_BACK 0x800
; efek
%define O_VLAST   37    ; lajur terakhir a, aux 1: lajur pertama. kalo a isinya double: aux = lajur keberapa
%define O_VACC    38    ; a (lajur 32 bit) + jumlah tetangga lajur sempit b. aux 1: dikurangin
%define O_VMM     39    ; tiap lajur yang lebih gede dari a sama b. aux + 1: yang lebih kecil,
                        ; + 2: bisa negatif, + 4: muat 16 bit bertanda, + 8: urutannya sama kayak float
%define O_VROT    40    ; a digeser turun aux byte (yang kepake cuma lajur bawahnya), atau RT_*
%define RT_SHUF  0x100  ; lajur 32 bit diacak per 16 byte, urutannya di byte bawah aux (x86)
%define RT_UP    0x200  ; digeser naik segini byte per 16 byte, diisi nol (x86)
%define RT_HALF  0x300  ; separo bawah pindah ke atas, bawahnya nol (avx2)
%define RT_LAST  0x400  ; lajur 32 bit terakhir disebar ke semua lajur
%define O_VDOT    41    ; a (lajur 32 bit) + jumlah tetangga b * c (lajur 16 bit). aux 1: dikurangin
%define O_VREV    42    ; urutan lajur a dibalik
%define O_VMIX    43    ; campuran a sama b, lajur 32 bit. aux n: n lajur terakhir a, terus b (x86: n-nya 1 aja)
%define MX_PERM  0x10   ; lajur a sesuai nomor di b (avx2)
%define MX_LOW   0x11   ; separo bawah a, separo bawah b (avx2)

%define O_ARG     44    ; a = nilai, b = phi, c = arg berikutnya dari phi yang sama
%define O_IF      45    ; a = kondisi, b = else. aux 1: dari if_join, atau IFH_*
%define IFH_NO    8     ; hampir pasti salah
%define IFH_YES   9     ; hampir pasti benar
%define CH_MARK   0x5C  ; aux and / or yang udah FL_FUSE: dites satu-satu, langsung lompat begitu ketauan
%define CH_FLAG   0x5D  ; sama, tapi dikumpulin di flag cpu: satu lompatan aja (arm64)
%define O_ELSE    46    ; b = endif
%define O_ENDIF   47
%define O_LOOP    48    ; a = nilai counter terakhir, b = exit, c = phi counter, d = langkah
%define O_ENDLOOP 49    ; b = loop
%define O_EXIT    50    ; b = loop
%define O_BLOCK   51    ; b = endblk
%define O_ENDBLK  52    ; b = block
%define O_BR      53    ; b = loop / block yang dikeluarin
%define O_STOREV  54    ; a = nilai, c = variabel
%define O_STORE   55    ; a = index, b = nilai, c = variabel, d = tambahan index. x86, aux 1 / 2: isinya ditambah / dikurangin b
%define O_CHECK   56    ; a = index, c = jumlah elemen, d = baris
                        ; aux 1: punya dua cabang if yang udah dilebur. b ga nol: baris d, b nol: baris hi
%define O_DIVCHK  57    ; a = yang ga boleh nol, d = baris. c = pesannya: bagi nol, atau GD_*. a simd: tiap lajur dicek
%define GD_STEP 1       ; langkah range
%define GD_LONG 2       ; range kepanjangan
%define O_PTEXT   58    ; c = posisi pool, d = panjang
%define O_PINT    59    ; a = nilai, c,d = teks sambungan (d = 0 kalo ga ada). aux 1: tanpa minus
%define O_PBOOL   60    ; aux 1: a itu kode huruf
%define O_PSTR    61    ; a = index, c = alamat dasar. aux 1: null ga dicetak
%define O_STRSET  62    ; a,c = tujuan, d = posisi pool, w = panjang, aux 1 = null
%define O_STRCPY  63    ; a,c = tujuan, b,d = asal. aux 1: asalnya ga dibaca lagi abis ini
%define O_INSTR   64    ; a,c = tujuan, d = baris
%define O_FILL    65    ; c = variabel, a = nilai (int/bool), aux 1 = teks: b,d = asal
%define O_RET     66    ; ujung badan fungsi, a = hasilnya (0 = ga ada)
%define O_DEEP    67    ; berenti: rekursinya kedaleman. d = baris
%define O_FLUSH   68    ; yang udah dicetak ditampilin dulu. nilai simd ga boleh lewat sini
%define O_STRADD  69    ; a,c = teks yang ditambahin, b,d = tambahannya (aux 1: konstan d,w), hi = baris
                        ; aux SA_*: tambahannya tulisan nilai b. + SA_SET: isi lamanya dibuang
%define SA_INT  4
%define SA_BOOL 5
%define SA_FLT  6
%define SA_CHAR 7
%define SA_SET  8
%define SA_UNS  0x100   ; SA_INT: tanpa minus
                        ; SA_CHAR + 256 * NB_*: angka b jadi beberapa byte
%define SA_PILE 9       ; b huruf pertama dari array d (pile.asm)
%define O_STRREP  70    ; a = berapa kali, c = teks yang ditambahin, d = tambahannya (aux 1: konstan d,w), hi = baris
%define O_CUT     71    ; w = potongan teks d (VW_*, belum disalin), a = mulai dari mana, b = banyaknya
                        ; aux 0: per byte, 1: per huruf, 2: sama, tapi c = SQ_ONE teksnya, 3: teksnya punya
                        ; catatan (tc_var). yang 2 juga punya
%define WIN_MAX 32              ; jendela teks paling banyak (win_vars)
%define VW_BASE 0x1000000       ; nomor variabel potongan: segini di atas banyak variabel
%define O_END     127

; kondisi. xor 1 = kebalikannya
%define C_EQ  0
%define C_NE  1
%define C_LT  2
%define C_GE  3
%define C_LE  4
%define C_GT  5
%define C_ULT 6
%define C_UGE 7
%define C_ULE 8
%define C_UGT 9
%define C_NEG 10          ; cuma di emit: di bawah nol, diliat dari tandanya doang

%define C_NP  12                ; emitter x86 doang: ga ada nan-nya, xor 1 = ada

; kondisi O_FCMP. xor 1 = kebalikannya. nan ga pernah lebih kecil atau sama dengan apa pun
%define FC_LT 0
%define FC_LE 2
%define FC_EQ 4

; modal pecahan fungsi yang dipanggil beneran (av_par di array.asm)
%define AP_NEW   2      ; belum pernah dikirimin
%define AP_SAME  3      ; dikirimin angka yang itu-itu aja, isinya di av_range
%define AP_ANY   4

%define INT_MIN 0x80000000
%define INT_MAX 0x7FFFFFFF

; register bantu emitter, awal register simd, banyaknya semua register
%ifdef CPU_ARM64
%define SCRATCH 16
%define VEC0 32
%else
%define SCRATCH 0
%define VEC0 16
%define AVX2
%endif
%define NREGS (VEC0 * 2)

%define D_eax eax
%define D_ecx ecx
%define D_edx edx
%define D_ebx ebx
%define D_esi esi
%define D_edi edi
%define D_rax eax
%define D_rcx ecx
%define D_rdx edx
%define D_rbx ebx
%define D_rsi esi
%define D_rdi edi
%define D_r8  r8d
%define D_r9  r9d
%define D_r10 r10d
%define D_r11 r11d
%define D_r12 r12d
%define D_r13 r13d
%define D_r14 r14d
%define D_r15 r15d

%define HD_MAX   4      ; elemen array yang dipegang sekaligus (pegang.asm)
%define FW_NEAR  64     ; isi elemen yang barusan ditulis dicari ke belakang sejauh ini (selisih.asm)
%define FW_FAR   600    ; sama, di unit yang loopnya ada yang dibuka habis

%macro STMT 2           ; %1 = alamat statement nomor %2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 5
    add %1, [g_stmts]
%endmacro
%macro VARP 2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 5
    add %1, [g_vars]
%endmacro
%macro PART 2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 4
    add %1, [g_parts]
%endmacro
%macro FNP 2            ; %1 = alamat fungsi nomor %2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 7
    add %1, [g_fns]
%endmacro

; register 64-bit %1 = alamat node nomor %2 (di arena baru / arena lama)
%macro ND 2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    add %1, [ir]
%endmacro
%macro OD 2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    add %1, [irx]
%endmacro

; bikin nilai: MK op, a, b, c [, aux]. hasilnya eax
%macro MK 4-5 0
    %ifnidn %4, r9d
    mov r9d, %4
    %endif
    %ifnidn %3, r8d
    mov r8d, %3
    %endif
    %ifnidn %2, edx
    mov edx, %2
    %endif
    mov ecx, %1 | (%5 << 8)
    call mk
%endmacro

; kondisi keluar loop yang udah kehitung di jumlah putarannya, sisanya di while.asm
%define TR_NEXT 0               ; kondisi lain yang udah dibuang dari loop yang sama
%define TR_LEAF 4               ; perbandingannya (node ekspresi)
%define TR_INV  8               ; 1 = keluarnya kalo salah

; bendera node (N_FL) sesudah dirapihin
%define FL_LIVE 1
%define FL_FUSE 2       ; nilainya dihitung di tempat pemakainya, ga punya register
%define FL_UNS  4       ; bagi: dua-duanya pasti >= 0
%define FL_M1   8       ; bagi: bisa ketemu -2147483648 / -1. cek index: yang salah cuma nol
%define FL_VEC  16      ; 16 byte di register simd, lajurnya 32 bit
%define FL_L16  4       ; simd: lajurnya 16 bit
%define FL_L8   8       ; simd: lajurnya 8 bit
%define FL_BYTE 64      ; grup ini harus dapet register yang punya bentuk byte (x86)
%define FL_GROUP 128    ; beberapa nilai berbagi satu tempat
%define FL_NEAR 32      ; loadv: ga boleh dibaca langsung dari rumahnya
%define FL_Y    32      ; simd: 32 byte (avx2), bukan 16
%define FL_FLT  (FL_VEC | FL_BYTE) ; angka pecahan: satu double di register simd
%define FL_PD   (FL_VEC | FL_L16 | FL_L8) ; simd: lajurnya double

; node di alamat %1 angka pecahan? z kalo iya. eax rusak
%macro IS_FLT 1
    movzx eax, byte [%1 + N_FL]
    and eax, FL_FLT
    cmp eax, FL_FLT
%endmacro

; lompat kalo register %1 nol / bukan nol
%macro jz_ 2
    test %1, %1
    jz %2
%endmacro
%macro jnz_ 2
    test %1, %1
    jnz %2
%endmacro

; kosongin 8 byte di alamat %1 (di x86 mov qword cuma nulis 4)
%macro ZERO8 1
%ifdef CPU_X86
    mov dword [%1], 0
    mov dword [%1 + 4], 0
%else
    mov qword [%1], 0
%endif
%endmacro

; %1 = isi byte bawah %2 (bertanda)
%macro movsx_b 2
    mov %1, %2
    shl %1, 24
    sar %1, 24
%endmacro

; tempat nilai (N_LOC): di bawah VEC0 register biasa, sisanya register simd
%define LOC_NONE  0xFF
%define LOC_STACK 0x100  ; di stack, N_W = jaraknya
%define LOC_VMEM  0x200  ; + n: nilai simd di memori, kotak ke-n (32 byte). x86 aja
%define VS_MAX    24     ; paling banyak segini kotak
%define LOC_HOME  0x200  ; masih di variabelnya sendiri (O_LOADV)

; frame yang lagi dibuka pas ngebangun
%define CF_KIND  0      ; 1 = if, 2 = loop, 3 = block, 4 = block tujuan continue
%define CF_RG    4
%define CF_MARK  8      ; marker pembuka
%define CF_N     12     ; banyak slot (nilai yang digabung di ujungnya)
%define CF_SLOT  16     ; daftar slot: nomor variabel (build) atau phi lama (salin)
%define CF_EDGE  20     ; lompatan yang masuk ke ujungnya
%define CF_ETAIL 24
%define CF_STMT  28
%define CF_PHI   32     ; loop: phi tiap slot
%define CF_SAVE  36     ; if: nilai sebelum cabang
%define CF_MID   40     ; if: marker else
%define CF_RF    44     ; tinggi tumpukan rf_tab pas frame dibuka
%define CF_MEM   48     ; array yang diisi di dalamnya
%define CF_KC    52     ; tinggi tumpukan kc_tab pas frame dibuka
%define CF_SIZE  64
%define MAX_CF   20000

%define EG_NEXT  0
%define EG_JUMP  4
%define EG_VALS  8
