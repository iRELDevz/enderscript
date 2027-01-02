; konstanta yang dipake bareng semua bagian

%define TK_EOF      0
%define TK_NL       1
%define TK_IDENT    2
%define TK_INT      3
%define TK_STR      4
%define TK_DOT      5
%define TK_EQ       6
%define TK_MINUS    7
%define TK_SHR      8
%define TK_LBRACE   9
%define TK_RBRACE   10
%define TK_PRINT    11
%define TK_SHOW     12
; urutannya sama kayak TY_INT, TY_STR, TY_BOOL, TY_FLOAT
%define TK_KINT     13
%define TK_KSTR     14
%define TK_KBOOL    15
%define TK_KFLOAT   16
%define TK_TRUE     17
%define TK_FALSE    18
%define TK_NULL     19
%define TK_PLUS     20
%define TK_STAR     21
%define TK_SLASH    22
%define TK_PERCENT  23
%define TK_LPAREN   24
%define TK_RPAREN   25
%define TK_FNUM     26
%define TK_IF       27
%define TK_IS       28
%define TK_ISNOT    29
%define TK_OR       30
%define TK_LT       31
%define TK_GT       32
%define TK_COLON    33
%define TK_INDENT   34
%define TK_DEDENT   35
%define TK_FOR      36
%define TK_IN       37
%define TK_RANGE    38
%define TK_LOOPS    39
%define TK_ELSE     40
%define TK_AND      41
%define TK_LE       42
%define TK_GE       43
%define TK_ELIF     44
%define TK_COMMA    45
%define TK_BREAK    46
%define TK_CONTINUE 47
%define TK_INPUT    48
%define TK_LBRACK   49
%define TK_RBRACK   50
%define TK_DECLARE  51
%define TK_VARIABLE 52
%define TK_DEF      53
%define TK_RETURN   54
%define TK_WHILE    55
%define TK_NOT      56
%define TK_AMP      57
%define TK_PIPE     58
%define TK_CARET    59
%define TK_SHL      60
%define TK_TILDE    61
; urutannya sama kayak OP_ADD .. OP_MOD, terus OP_BAND .. OP_BSHR
%define TK_ADDEQ    62
%define TK_SUBEQ    63
%define TK_MULEQ    64
%define TK_DIVEQ    65
%define TK_MODEQ    66
%define TK_ANDEQ    67
%define TK_OREQ     68
%define TK_XOREQ    69
%define TK_SHLEQ    70
%define TK_SHREQ    71

%define T_KIND      0
%define T_COL       2
%define T_LINE      4
%define T_OFF       8
%define T_LEN       12
%define T_SIZE      16

%define TY_INT      1
%define TY_STR      2
%define TY_BOOL     3
%define TY_FLOAT    4
%define TY_NULL     5
%define TY_UINT     6         ; buat pesan error doang: uint itu TY_INT yang ditandain (front/uint.asm)

%define VK_INT      1
%define VK_STR      2
%define VK_BOOL     3
%define VK_NULL     4
%define VK_FLT      5         ; data = 8 byte double-nya
%define VK_VAR      6
%define VK_EXPR     7
%define VK_CMP      8
%define VK_OR       9
%define VK_AND      10
%define VK_TAKE     11
%define VK_ELEM     12
%define VK_LEN      13
%define VK_CALL     14        ; panggilan: data = fungsinya, data + 4 = VK_ARG pertama
%define VK_ARG      15        ; data = nilainya, data + 4 = VK_ARG berikutnya

%define CMP_IS      1
%define CMP_ISNOT   2
%define CMP_LT      3
%define CMP_GT      4
%define CMP_LE      5
%define CMP_GE      6
%define MAX_NEST    4300
%define MAX_ELIF    2000

%define V_KIND      0
%define V_NEG       1
%define V_TYPE      2
%define V_BAD       3
; V_NEG perbandingan yang baru dibaca parser, dibuang sema
%define CMP_LONE    0x80      ; ga ditulis perbandingannya: 'if a' = a is true
%define CMP_SHARE   0x40      ; numpang perbandingan di belakangnya: 'a or b is 3'
; asalnya kebalikan (dari not). buat int udah beres di kodenya, buat float beda kalo ada nan
%define CMP_FLIP    8
; V_NEG kondisi yang ditulis di dalam kurung
%define CG_PAREN    0x20
%define CG_NOT      0x10      ; ada not di depan kurungnya
%define VB_LIT      1
%define VB_FAIL     2
%define VB_UNS      4         ; int tanpa minus. dibuang lagi begitu sema selesai
%define VB_BIG      8         ; angka di atas 2147483647, cuma boleh jadi uint
%define V_TOK       4
%define V_DATA      8
%define V_SIZE      16

%define SK_DECL     1
%define SK_ASSIGN   2
%define SK_OUT      3
%define SK_IF       4
%define SK_FOR      5
%define SK_LOOPS    6
%define SK_ELSE     7
%define SK_BREAK    8
%define SK_CONTINUE 9
%define SK_GROUP    10
%define SK_INPUT    11
%define SK_ADECL    12
%define SK_ASET     13
%define SK_DEF      14
%define SK_CALL     15
%define SK_RET      16        ; abis sema jadi SK_ASSIGN ke variabel hasilnya
%define SK_DEEP     17        ; dari rec.asm: berenti, rekursinya kedaleman
%define SK_KEEP     18        ; index 'a[f()] += ..' dititipin dulu. abis sema jadi SK_ASSIGN
%define SK_SPAN     19        ; nilai di range(a, b, c) dititipin dulu. abis sema jadi SK_ASSIGN
%define SK_EXT      20        ; asm>>"berkas" (front/asm.asm). abis sema ga ada kerjaannya lagi

%define BK_IF       1
%define BK_LOOP     2
%define BK_FOR      3
%define BK_LOOPS    4
%define BK_GROUP    5
%define MAX_REG_LOOPS 6

%define S_KIND      0
%define S_MODE      2
%define S_TOK       4
%define S_VAR       8
%define S_NPARTS    12
%define S_PARTS     16
%define S_MODETOK   20
%define S_NPIECES   24
%define S_PIECES    28
%define S_SIZE      32

; S_KIND + S_MODE for yang pakai range(a, b, c): variabelnya penghitung titipan, statement sesudahnya
; yang ngisi variabel aslinya
%define FOR_FROM    4
; potongan loop dari potong.asm: penjaganya udah dibuang / masih ada, dibangun tanpa lompatan
%define FOR_CUT     16
%define AND_JUMP    8           ; V_NEG and: selalu lompatan satu-satu, hampir selalu benar semua
%define FOR_FLAT    32
%define SK_FROM     (SK_FOR | FOR_FROM << 16)
; S_KIND + S_MODE loop yang asalnya while: mode 1 = ada jalan keluarnya, 2 = putarannya ga ada batesnya
%define SK_WHILE    (SK_LOOPS | 3 << 16)

%define VR_HASH     0
%define VR_TOK      8
%define VR_TYPE     12
%define VR_UNS      14        ; VB_UNS = uint
%define VR_OURS     15        ; 1 = variabel bikinan rec.asm, ga kelihatan dari programnya. 2 = punya pegang.asm
%define VR_OFF      16
%define VR_LINE     20
%define VR_ALEN     24
%define VR_FN       28        ; 0 = variabel program, lainnya = 1 + nomor fungsi yang punya
%define VR_SIZE     32

; satu fungsi
%define FN_TOK      0         ; namanya
%define FN_STMT     4         ; statement def-nya
%define FN_PAR      8         ; nomor modal pertama
%define FN_NPAR     12
%define FN_TYPE     16        ; jenis hasil: 0 = ga ada, -1 = belum ketauan
%define FN_FLAG     20
%define FN_RVAR     24        ; variabel tempat hasilnya
%define FN_RETS     28        ; berapa return yang harus lompat
%define FN_VLO      32        ; variabel miliknya: dari..sampai
%define FN_VHI      36
%define FN_CLO      40        ; panggilan di badannya: dari..sampai
%define FN_CHI      44
%define FN_USES     48        ; dipanggil dari berapa tempat
%define FN_COST     52        ; kira-kira gedenya (token), sekalian yang ditempel di dalamnya
%define FN_DEEP     56        ; berapa lapis fungsi yang ditempel di dalamnya
%define FN_TL       60        ; variabel program yang disentuh langsung: posisi di g_fvl, banyaknya
%define FN_NT       64
%define FN_NUM      68        ; buat nyari yang saling manggil
%define FN_LOW      72
%define FN_AT       76        ; tempat kodenya
%define FN_OUT      80        ; variabel tempat hasil teksnya dibaca pemanggil
%define FN_REG      84        ; teks sama array miliknya di memori: mulai, panjang
%define FN_REGN     88
%define FN_TMP      92        ; teks sementaranya mulai di sini
%define FN_LINK     96        ; panggilan terakhir yang nunggu alamatnya, nyambung ke yang sebelumnya
%define FN_BASE     100       ; rekursi tanpa call: tempat nyatet dasar stacknya
%define FN_SPARE    104       ; variabel cadangan buat fold.asm, 0 = ga ada
%define FN_STRS     108       ; di FN_REG, teksnya mulai dari sini sampai habis
%define FN_KIN      112       ; salinan dari rec.asm yang ditempelnya cuma di dalam fungsi ini + 1, 0 = bukan
%define FN_EXT      116       ; kodenya dari luar: nomor sambungannya + 1 (opt/ext.asm), 0 = bukan
%define FN_SIZE     128
%define FF_VAL      1         ; ada return yang bawa nilai
%define FF_BARE     2         ; ada return kosong
%define FF_TAIL     4         ; baris terakhirnya return nilai
%define FF_BUSY     8         ; hasilnya lagi ditebak
%define FF_SEEN     16        ; udah masuk antrian diperiksa
%define FF_USED     32        ; kepanggil dari program
%define FF_REC      64        ; bisa manggil dirinya sendiri
%define FF_REAL     128       ; dipanggil beneran, bukan ditempel
%define FF_OPEN     256
%define FF_CALLED   512       ; ada yang manggil, selain dirinya sendiri
%define FF_LOOP     1024      ; ada loopnya, sekalian yang ditempel di dalamnya
%define FF_CALLS    2048      ; kalo ditempel, di dalamnya masih ada panggilan beneran
%define FF_SOFT     4096      ; fungsi penjaga dari rec.asm: selalu ditempel, biarpun ikut rekursi
%define FF_ARR      8192      ; modalnya ada yang array. yang jalan salinannya, ini cuma buat dicocokin
%define FF_COPY     16384     ; salinan buat array tertentu, dari spread.asm
%define FF_UNS      32768     ; hasilnya uint
%define FF_TAKEN    65536     ; badannya lagi / udah diperiksa
%define PR_TOK      0         ; sesudah diperiksa: tempat nitip modal teksnya (fungsi rekursif)
%define PR_TYPE     4         ; 0 = belum ketauan. + PT_ARR = array
%define PT_ARR      0x100
%define PR_DEF      8         ; node nilai bawaan
%define PR_VAR      12
%define PR_SIZE     16

%define PK_TEXT     1
%define PK_INT      2
%define PK_BOOL     3
%define PK_STR      4
%define PK_EXPR     5
%define PK_ELEM     6
%define PK_CALL     7         ; atau teks yang disambung

; satu tempat teks (16 byte): alamat, panjang, terus panjang yang muat di tempatnya. 0 = isinya pinjeman
; (teks konstan, input), selain itu isinya di tempat milik dia sendiri
%define TX_LEN      8
%define TX_OWN      12
%define TX_MAX      16000000    ; harus di bawah 2^24, lihat tc_search
%define TX_FLAT     65535       ; paling panjang yang disalin ke array (SQ_FLAT, pile)

%define P_KIND      0
%define P_A         4
%define P_B         8
%define P_SIZE      16

%define OP_ADD      1
%define OP_SUB      2
%define OP_MUL      3
%define OP_DIV      4
%define OP_MOD      5
%define OP_NEG      6
%define OP_RANGE    7         ; banyak putaran range(a, b, c): kiri a, kanan OP_PAIR
%define OP_PAIR     8         ; b, c
%define OP_JOIN     9         ; + antar teks: disambung. dibikin sema dari OP_ADD
; dari sini operand kanannya kosong (angka 0), kecuali OP_RAND, OP_PACK, OP_CHAR, OP_BYTE, sama OP_CUT ke bawah
%define OP_TOINT    10        ; int(x)
%define OP_TOFLT    11        ; float(x)
%define OP_SLEN     12        ; banyak huruf teks
%define OP_RAND     13        ; random(a, b), dibikin sema dari VK_CALL
%define OP_TOUNS    14        ; uint(x), x-nya pecahan
%define OP_TOSTR    15        ; str(x)
%define OP_UTOS     16        ; str(x), x-nya uint
%define OP_PACK     17        ; char(n, banyak): angka jadi teks beberapa byte. kanannya VK_INT: 1..4, minus = dibalik
%define OP_CHAR     18        ; teks[n], hurufnya jadi teks. yang variabel biasa dibikin sema dari VK_ELEM
                              ; kalo teksnya VK_NULL: char(n), teks satu byte
%define OP_BYTE     19        ; byte(teks, n)
%define OP_SIZE     20        ; teks.size, banyak byte teks
%define OP_CUT      21        ; cut(teks, mulai, banyak): kiri teksnya, kanan OP_PAIR
%define OP_CUTB     22        ; cutbyte: sama, yang diitung byte
%define OP_FIND     23        ; find(teks, kata, mulai): kiri teksnya, kanan OP_PAIR
%define OP_FINDB    24        ; findbyte
%define OP_NUM      25        ; byte(teks, n, banyak): kiri teksnya, kanan OP_PAIR (n, banyaknya kayak OP_PACK)
%define OP_UDIV     26        ; bagi sama sisa uint. dibikin sema
%define OP_UMOD     27
%define OP_BAND     28        ; int doang: & | ^ << >>. ~x itu x ^ -1
%define OP_BOR      29
%define OP_BXOR     30
%define OP_BSHL     31        ; geserannya diambil 5 bit terbawah
%define OP_BSHR     32        ; tandanya ikut
%define OP_USHR     33        ; yang masuk nol. dibikin sema buat uint

%define NO_TOKEN    0xFFFFFFFF
%define NO_EXPR     0xFFFFFFFF
%define MAX_DEPTH   1000
%define MAX_NODES   2000
%define MAX_BLOCKS  100
%define MAX_OR      64
%define MAX_COND    8000
%define MAX_ALEN    1048576
%define MAX_DATA    0x60000000
%define MAX_SOURCE  (16 * 1024 * 1024)
; use>>: nomor baris = nomor berkas << US_BITS | baris
%define US_BITS     22
%define US_MASK     ((1 << US_BITS) - 1)
%define US_MAX      500           ; berkas
%define US_LOG      4000          ; use>> di semua berkasnya
%define MAX_ARGS    64

; ukuran pointer asli mesin (field struct kita tetep 8 byte biar offsetnya sama di semua cpu)
%ifdef CPU_X86
%define PTR_SIZE 4
%else
%define PTR_SIZE 8
%endif
%macro PTR_LOAD 3
    mov %1, [%2 + %3 * PTR_SIZE]
%endmacro
%macro PTR_STORE 3
    %ifnnum %3
        mov [%1 + %2 * PTR_SIZE], %3
    %elifdef CPU_X86
        mov dword [%1 + %2 * PTR_SIZE], %3
    %else
        mov qword [%1 + %2 * PTR_SIZE], %3
    %endif
%endmacro

%ifdef OS_LINUX
%define OS_NAME "Linux"
%define DIR_SEP "/"
%define DIR_PRE ""
%else
%define OS_NAME "Windows"
%define DIR_SEP "\"
%define DIR_PRE ".\"
%endif
%ifdef CPU_X64
%define CPU_NAME "x64"
%elifdef CPU_ARM64
%define CPU_NAME "ARM64"
%else
%define CPU_NAME "x86"
%endif
%define DIR_BUILD ".ender", DIR_SEP
%ifdef CPU_X64
%define NASM_BITS "64"
%else
%define NASM_BITS "32"
%endif
%ifdef OS_LINUX
%define NASM_FORM "elf", NASM_BITS
%else
%define NASM_FORM "win", NASM_BITS
%endif

; baris baru di output: windows CRLF, linux LF
%ifdef OS_LINUX
%define NL_BYTES 10
%define NL_LEN 1
%else
%define NL_BYTES 13, 10
%define NL_LEN 2
%endif

; tempat kerja float.asm (baca tulis angka pecahan)
%define F_BIG 400               ; satu angka gede: 100 dword, dari yang paling kecil
%define F_A   0
%define F_B   F_BIG
%define F_M   (F_BIG * 2)
%define F_T   (F_BIG * 3)
%define F_N   1600              ; banyak dwordnya
%define F_NB  1604
%define F_X   1608              ; pangkat 2
%define F_E   1612              ; pangkat 10
%define F_SIG 1616
%define F_DOT 1620
%define F_MORE 1624
%define F_Q   1632
%define F_ODD 1640
%define F_ASY 1644
%define F_OUT 1648
%define F_WORK 1664
