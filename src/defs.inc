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
%define TK_KINT     13
%define TK_KSTR     14
%define TK_KBOOL    15
%define TK_TRUE     16
%define TK_FALSE    17
%define TK_NULL     18
%define TK_PLUS     19
%define TK_STAR     20
%define TK_SLASH    21
%define TK_PERCENT  22
%define TK_LPAREN   23
%define TK_RPAREN   24
%define TK_FNUM     25
%define TK_IF       26
%define TK_IS       27
%define TK_ISNOT    28
%define TK_OR       29
%define TK_LT       30
%define TK_GT       31
%define TK_COLON    32
%define TK_INDENT   33
%define TK_DEDENT   34
%define TK_FOR      35
%define TK_IN       36
%define TK_RANGE    37
%define TK_LOOPS    38
%define TK_ELSE     39
%define TK_AND      40
%define TK_LE       41
%define TK_GE       42
%define TK_ELIF     43
%define TK_COMMA    44
%define TK_BREAK    45
%define TK_CONTINUE 46
%define TK_INPUT    47
%define TK_LBRACK   48
%define TK_RBRACK   49
%define TK_DECLARE  50
%define TK_VARIABLE 51

%define T_KIND      0
%define T_COL       2
%define T_LINE      4
%define T_OFF       8
%define T_LEN       12
%define T_SIZE      16

%define TY_INT      1
%define TY_STR      2
%define TY_BOOL     3
%define TY_NULL     4

%define VK_INT      1
%define VK_STR      2
%define VK_BOOL     3
%define VK_NULL     4
%define VK_VAR      5
%define VK_EXPR     6
%define VK_CMP      7
%define VK_OR       8
%define VK_AND      9
%define VK_TAKE     10
%define VK_ELEM     11
%define VK_LEN      12

%define CMP_IS      1
%define CMP_ISNOT   2
%define CMP_LT      3
%define CMP_GT      4
%define CMP_LE      5
%define CMP_GE      6
%define MAX_NEST    4200
%define MAX_ELIF    2000

%define V_KIND      0
%define V_NEG       1
%define V_TYPE      2
%define V_BAD       3
%define VB_LIT      1
%define VB_FAIL     2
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

%define VR_HASH     0
%define VR_TOK      8
%define VR_TYPE     12
%define VR_OFF      16
%define VR_LINE     20
%define VR_ALEN     24
%define VR_SIZE     32

%define PK_TEXT     1
%define PK_INT      2
%define PK_BOOL     3
%define PK_STR      4
%define PK_EXPR     5
%define PK_ELEM     6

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

; baris baru di output: windows CRLF, linux LF
%ifdef OS_LINUX
%define NL_BYTES 10
%define NL_LEN 1
%else
%define NL_BYTES 13, 10
%define NL_LEN 2
%endif
