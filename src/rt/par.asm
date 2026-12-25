; runtime buat loop yang dibagi ke beberapa inti (opt/par.asm). cuma ikut di program yang ada loop begitunya,
; disalin ke belakang kode program. jadi yang di luar potongan ini ga boleh ditunjuk pakai jarak, dan semua
; datanya dipegang lewat rbx.
;
; caranya: p_par_fork nyatet semua register sama frame program utama. pekerja nyalin catatan itu ke stacknya
; sendiri terus balik dari p_par_fork juga, jadi yang jalan persis kode yang sama. tiap potongan putaran
; diambil lewat p_par_claim, pekerja berentinya di p_par_join.
;
; program utama selalu mulai sendirian. pekerja baru dibangunin kalo dari potongan pertamanya kelihatan sisanya
; masih lama, jadi loop yang cepet cuma kena beberapa puluh nanodetik.

%define PAR_OFF   0x2B000               ; tempat datanya: di antara p_wide sama ujung stack arm64
%define PAR_CELLS 64
%define PAR_SITES 128
%define PAR_THREADS 48
%define PAR_FRAME 0x8000                ; frame paling gede yang masih mau disalin

; yang ditulis rame-rame punya baris cache sendiri
%define PR_NEXT  0x000                  ; putaran berikutnya yang belum diambil
%define PR_GATE  0x040                  ; berapa pekerja di dalam, bit 31 = ditutup
%define PR_EPOCH 0x080                  ; naik tiap ada kerjaan baru
%define PR_SLEEP 0x0C0                  ; berapa pekerja yang tidur
%define PR_LOCK  0x100
%define PR_TMP   0x104
%define PR_COUNT 0x140
%define PR_MODE  0x144                  ; 1 = pekerja lagi ikut
%define PR_GMIN  0x148                  ; potongan paling kecil
%define PR_FRSZ  0x14C
%define PR_AVX   0x150
%define PR_GSH   0x154                  ; satu potongan = sisanya >> ini
%define PR_SP    0x158
%define PR_RET   0x160
%define PR_SITE  0x168
%define PR_TUS   0x170                  ; satu mikrodetik berapa detak
%define PR_SEM   0x178
%define PR_P     0x180                  ; paling banyak berapa yang kerja, sekalian program utama. 0 = belum tau
%define PR_POOL  0x184
%define PR_T0    0x188
%define PR_EST   0x18C                  ; kira-kira lamanya kalo sendirian
%define PR_CRED  0x190                  ; tabungan: pekerja baru dibikin kalo kerjaannya udah kekumpul banyak
%define PR_ONCE  0x194
%define PR_NOOP  0x198                  ; 1 = kali ini sendirian sampai habis, buat ngukur
%define PR_FRESH 0x19C                  ; pekerjanya baru aja dibikin
%define PR_MASK  0x1A0
%define PR_CELL  0x200                  ; hasil gabungan: isi, terus putaran asalnya
%define PR_SITES 0x400
%define PR_REGS  0xC00
%define PR_REG2  0xF00
%define PR_THR   0x1200
%define PR_IAT   0x1E00
%define PR_SNAP  0x2000

%define ST_SKIP  0                      ; berapa kali lagi langsung pakai loop biasa
%define ST_FAIL  4
%define ST_SOLO  8                      ; lamanya kalo sendirian, -1 = tolong diukur
%define ST_CNT   12
%define TH_CUR   0                      ; putaran pertama potongan yang lagi dikerjain
%define TH_SIZE  4
%define TH_SEEN  8
%define TH_T     12
%define TH_SP    16
%define PAR_IDLE 0x7FFFFFFF

%define PAR_WORTH 100                   ; (mikrodetik) sisanya segini baru manggil pekerja
%define PAR_TINY  30                    ; segini ke bawah ga usah dicoba lagi dulu
%define PAR_SAVED 3000                  ; tabungan sebelum bikin pekerja
%define PAR_SPIN  100                   ; pekerja nunggu segini sebelum tidur

%ifdef CPU_ARM64
; semuanya sekalian pagar penuh (dmb ish), kayak lock di x86
%macro P_AT 1                           ; x16 = alamatnya
    OPND p, %1
    A_EA p
    %if AR != 16 || AO != 0
    A_ADDI 16, AR, AO, 8, 0
    %endif
%endmacro
%macro P_XADD 2
    P_AT %1
    dd 0x885FFE11                       ; ldaxr w17, [x16]
    dd 0x0B000231 | A_%2 << 16
    dd 0x8808FE11                       ; stlxr w8, w17, [x16]
    dd 0x35FFFFA8
    dd 0x4B000220 | A_%2 << 16 | A_%2   ; %2 = w17 - %2
    dd 0xD5033BBF
%endmacro
%macro P_CAS 2
    P_AT %1
    dd 0x885FFE11
    dd 0x6B09023F                       ; cmp w17, w9
    dd 0x54000061
    dd 0x8808FE00 | A_%2
    dd 0x35FFFF88
    dd 0x2A1103E9
    dd 0xD5033BBF
%endmacro
%macro P_XCHG 2
    P_AT %1
    dd 0x885FFE11
    dd 0x8808FE00 | A_%2
    dd 0x35FFFFC8
    dd 0x2A1103E0 | A_%2
    dd 0xD5033BBF
%endmacro
%macro P_LDA 2
    P_AT %2
    dd 0x88DFFE00 | A_%1                ; ldar
%endmacro
%macro P_STL 2
    P_AT %1
    dd 0x889FFE00 | A_%2                ; stlr
%endmacro
%macro P_PAUSE 0
    dd 0xD503203F
%endmacro
%macro P_TICK 0
    dd 0xD53BE049                       ; mrs x9, cntvct_el0
    shr rax, 2
%endmacro
%macro P_SCALE 0
    dd 0x2A1503F5                       ; mov w21, w21
    dd 0x9BAA7D29                       ; umull x9, w9, w10
    dd 0x9AD50929                       ; udiv x9, x9, x21
    mov edx, -1
    cmp rax, rdx
    jbe %%r
    mov eax, -1
%%r:
%endmacro
%ifdef OS_WINDOWS
; programnya bisa dimuat di mana aja: awalnya ada di peb
%macro P_IMG 0
    dd 0xF9403250                       ; ldr x16, [x18, 0x60]
    dd 0xF9400A10                       ; ldr x16, [x16, 0x10]
%endmacro
%macro P_DATA 1
    P_IMG
    A_ADDI A_%1, 16, S_RVA + PAR_OFF, 8, 0
%endmacro
%else
%macro P_DATA 1
    mov %1, P_BASE + S_RVA + PAR_OFF
%endmacro
%endif
%else
; [%1] += %2, %2 = isi lamanya
%macro P_XADD 2
    lock xadd %1, %2
%endmacro
; kalo [%1] = eax diisi %2 (z), kalo engga eax = isinya
%macro P_CAS 2
    lock cmpxchg %1, %2
%endmacro
%macro P_XCHG 2
    XCHG %1, %2
%endmacro
; baca / tulis yang ngatur urutan baca tulis lainnya. di x86 emang udah begitu
%macro P_LDA 2
    mov %1, %2
%endmacro
%macro P_STL 2
    mov %1, %2
%endmacro
%macro P_PAUSE 0
    pause
%endmacro
; eax = jam. edx rusak
%macro P_TICK 0
    rdtsc
    shrd eax, edx, 6
%endmacro
; eax = eax * ecx / edi, mentok kalo ga muat. edx rusak
%macro P_SCALE 0
    MUL ecx
    cmp edx, edi
    jb %%ok
    mov eax, -1
    jmp %%r
%%ok:
    DIV edi
%%r:
%endmacro
%macro P_DATA 1
    mov %1, P_BASE + S_RVA + PAR_OFF
%endmacro
%endif

%ifdef CPU_ARM64
; semua register program selain x9 x10 x11 x19 x20 ke / dari catatan %2. cuma x16 yang rusak
%macro P_REGS 2
    A_ADDI 16, 19, %2, 8, 0
    %assign %%i 2
    %rep 10
    %if %%i < 10
        %assign %%a %%i - 2
    %elif %%i < 14
        %assign %%a %%i + 2
    %else
        %assign %%a %%i + 7
    %endif
    %assign %%b %%a + 1 + (%%a == 27)
    dd 0xA9000000 | %1 << 22 | %%i << 15 | %%b << 10 | 16 << 5 | %%a
    %assign %%i %%i + 2
    %endrep
    A_ADDI 16, 19, %2 + 0x100, 8, 0
    %assign %%i 0
    %rep 16
    dd 0xAD000000 | %1 << 22 | %%i << 15 | (%%i + 1) << 10 | 16 << 5 | %%i
    %assign %%i %%i + 2
    %endrep
%endmacro
%macro P_SAVE 1
    P_REGS 0, %1
%endmacro
%macro P_LOAD 1
    P_REGS 1, %1
%endmacro
%define P_PTR 8
%elifdef CPU_X64
; semua register selain rax rcx rdx rbx rsi ke / dari catatan %1
%macro P_SAVE 1
    mov [rbx + %1 + 16], rdi
    mov [rbx + %1 + 24], rbp
    %assign %%i 8
    %rep 8
    mov [rbx + %1 + %%i * 8 - 32], r%[%%i]
    %assign %%i %%i + 1
    %endrep
    P_SIMD vmovups, movups, 1, %1
%endmacro
%macro P_LOAD 1
    P_SIMD vmovups, movups, 0, %1
    mov rdi, [rbx + %1 + 16]
    mov rbp, [rbx + %1 + 24]
    %assign %%i 8
    %rep 8
    mov r%[%%i], [rbx + %1 + %%i * 8 - 32]
    %assign %%i %%i + 1
    %endrep
%endmacro
%define P_NSIMD 16
%define P_PTR 8
%else
%macro P_SAVE 1
    mov [rbx + %1 + 16], rdi
    MOV [ebx + %1 + 24], ebp
    P_SIMD vmovups, movups, 1, %1
%endmacro
%macro P_LOAD 1
    P_SIMD vmovups, movups, 0, %1
    mov rdi, [rbx + %1 + 16]
    MOV ebp, [ebx + %1 + 24]
%endmacro
%define P_NSIMD 8
%define P_PTR 4
%endif
%ifndef CPU_ARM64
%macro P_SIMD 4
    cmp dword [rbx + PR_AVX], 0
    je %%sse
    %assign %%i 0
    %rep P_NSIMD
    %if %3
    %1 [rbx + %4 + 0x100 + %%i * 32], ymm%[%%i]
    %else
    %1 ymm%[%%i], [rbx + %4 + 0x100 + %%i * 32]
    %endif
    %assign %%i %%i + 1
    %endrep
    jmp %%r
%%sse:
    %assign %%i 0
    %rep P_NSIMD
    %if %3
    %2 [rbx + %4 + 0x100 + %%i * 32], xmm%[%%i]
    %else
    %2 xmm%[%%i], [rbx + %4 + 0x100 + %%i * 32]
    %endif
    %assign %%i %%i + 1
    %endrep
%%r:
%endmacro
%endif

%ifdef OS_WINDOWS
; panggilan OS dari tabel import sendiri. stacknya udah rata 16 + ada tempat argumennya
%assign PW_n 0
%macro P_IMPS 1-*
%rep %0
%define PW_%1 PW_i%[PW_n]
%assign PW_i%[PW_n] PW_n
%assign PW_n PW_n + 1
%rotate 1
%endrep
%endmacro
    P_IMPS CreateThread, CreateSemaphoreW, ReleaseSemaphore, WaitForSingleObject, GetCurrentProcess, GetProcessAffinityMask, SwitchToThread
%ifdef CPU_ARM64
%macro P_WIN 1-*
    %define %%f PW_%1
    %assign %%i 0
    %rep %0 - 1
        %rotate 1
        A_ARG %%i, %1
        %assign %%i %%i + 1
    %endrep
    dd 0xF9400000 | (PR_IAT / 8 + %%f) << 10 | 19 << 5 | 16
    dd 0xF8000C00 | ((-8 & 0x1FF) << 12) | (28 << 5) | 30
    dd 0xD63F0200
    dd 0xF8400400 | (8 << 12) | (28 << 5) | 30
    dd 0xAA0003E9
%endmacro
%elifdef CPU_X64
%macro P_WIN 1-*
    %define %%f PW_%1
    %assign %%i 0
    %rep %0 - 1
        %rotate 1
        %if %%i < 4
            X_ARG XWR_%[%%i], %1
        %else
            X_ARG rax, %1
            mov [rsp + 8 * %%i], rax
        %endif
        %assign %%i %%i + 1
    %endrep
    call [rbx + PR_IAT + 8 * %%f]
%endmacro
%else
%macro P_WIN 1-*
    %define %%f PW_%1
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
            %else
                MOV dword [esp + 4 * %%i], Ta
            %endif
        %endif
        %assign %%i %%i + 1
    %endrep
    CALL [ebx + PR_IAT + 4 * %%f]
    %if %%i > 0
        SUB esp, 4 * %%i
    %endif
%endmacro
%endif
%else
; linux: syscall langsung
%define P_STACK 0x40000
%define P_THREAD 0x50F00                ; vm fs files sighand thread sysvsem
%define P_WAIT 128                      ; futex punya proses ini doang
%define P_WAKE 129
%ifdef CPU_X64
%define NR_futex 202
%define NR_sched_getaffinity 204
%define NR_sched_yield 24
%elifdef CPU_X86
%define NR_futex 240
%define NR_sched_getaffinity 242
%define NR_sched_yield 158
%else
%define NR_futex 98
%define NR_sched_getaffinity 123
%define NR_sched_yield 124
%endif
; rdi rsi aman, hasilnya di rax
%ifdef CPU_X86
; (SYS nitip ebx di memori, di sini bisa ketuker sama thread lain)
%macro P_SYS 1-*
    PUSHAD
    %assign %%n %0 - 1
    %rep %%n
        %rotate -1
        %defstr %%s %1
        %substr %%c %%s 1
        %if %%c == '&'
            %substr %%t %%s 2,-1
            %deftok %%e %%t
            LEA ebp, %%e
            PUSH ebp
        %else
            OPND a, %1
            PUSH dword Ta
        %endif
    %endrep
    %rotate -1
    %assign %%i 0
    %rep %%n
        POP XSR_%[%%i]
        %assign %%i %%i + 1
    %endrep
    MOV eax, NR_%1
    INT 0x80
    MOV [esp + 28], eax
    POPAD
%endmacro
%else
%macro P_SYS 1-*
    push rsi
    push rdi
    SYS %{1:-1}
    pop rdi
    pop rsi
%endmacro
%endif
%endif
; stack buat manggil OS. rdi aslinya disimpen dulu sama yang manggil
%macro P_OS 0
    mov rdi, rsp
    and rsp, -16
    sub rsp, 64
%endmacro
%macro P_OS_R 0
    mov rsp, rdi
%endmacro

; alamat baliknya ada di stack ga? halaman stack tambahan yang disentuh
%ifdef CPU_ARM64
%define P_LR 0
%define P_GAP 8
%else
%define P_LR P_PTR
%define P_GAP 0
%endif

RODATA
    align 16, db 0
par_rt:
CODE_AFTER_RODATA

; ecx = jumlah putaran, edx = tempat + 65536 kalo avx, eax = byte frame.
; balik eax: -1 = pakai loop biasa aja, 0 = program utama, lainnya = nomor pekerja.
; semua yang dipanggil kode program di sini cuma ngerusak rax rcx rdx
p_par_fork:
    push rbx
    push rsi
    P_DATA rbx
%ifdef CPU_ARM64
    dd 0xF9000000 | PR_RET / 8 << 10 | 19 << 5 | 30
%endif
    cmp eax, PAR_FRAME
    ja .no
    mov esi, edx
    and esi, 0xFFFF
    shl esi, 4
    lea rsi, [rbx + rsi + PR_SITES]
    cmp dword [rsi + ST_SKIP], 0
    je .go
    dec dword [rsi + ST_SKIP]
.no:
    mov eax, -1
    pop rsi
    pop rbx
    ret
.go:
    mov [rbx + PR_SITE], rsi
    mov [rbx + PR_FRSZ], eax
    mov [rbx + PR_COUNT], ecx
    shr edx, 16
    mov [rbx + PR_AVX], edx
    mov rax, [rsp + 8]
    mov [rbx + PR_REGS], rax
    mov rax, [rsp]
    mov [rbx + PR_REGS + 8], rax
%ifndef CPU_ARM64
    mov rax, [rsp + 16]
    mov [rbx + PR_RET], rax
%endif
    lea rax, [rsp + 16 + P_LR]
    mov [rbx + PR_SP], rax
    P_SAVE PR_REGS
    cmp dword [rbx + PR_P], 0
    jne .cpus
    call p_par_cpus
    P_LOAD PR_REGS
.cpus:
    cmp dword [rbx + PR_P], 1
    jne .many
    mov dword [rsi + ST_SKIP], -1   ; ga ada temennya. (habisnya lama banget, abis itu ya dicek lagi)
    jmp .no
.many:
    ; frame-nya
    mov ecx, [rbx + PR_FRSZ]
.f:
    sub ecx, P_PTR
    js .framed
    mov rax, [rsp + rcx + 16 + P_LR]
    mov [rbx + rcx + PR_SNAP], rax
    jmp .f
.framed:
    mov rax, [rbx + PR_SP]
    mov [rbx + PR_THR + TH_SP], rax
    xor eax, eax
    mov [rbx + PR_NEXT], eax
    mov [rbx + PR_MODE], eax
    mov [rbx + PR_ONCE], eax
    cmp dword [rsi + ST_SOLO], -1
    jne .noop
    inc eax
.noop:
    mov [rbx + PR_NOOP], eax
    xor ecx, ecx
.cells:
    mov dword [rbx + rcx * 8 + PR_CELL], 0
    mov dword [rbx + rcx * 8 + PR_CELL + 4], PAR_IDLE
    inc ecx
    cmp ecx, PAR_CELLS
    jb .cells
    P_TICK
    mov [rbx + PR_T0], eax
    xor eax, eax
    pop rsi
    pop rbx
    ret

; ecx = nomor -> eax = putaran pertama potongan berikutnya (dari 0), -1 = habis
p_par_claim:
    push rbx
    push rsi
    push rdi
    P_DATA rbx
    shl ecx, 6
    lea rsi, [rbx + rcx + PR_THR]
    cmp dword [rbx + PR_MODE], 0
    je .solo
.try:
    P_LDA eax, [rbx + PR_NEXT]
    mov edi, eax
    mov edx, [rbx + PR_COUNT]
    sub edx, eax
    jle .none                       ; (pas ada error, putaran berikutnya dilompatin ke ujung)
    mov eax, edx
    mov ecx, [rbx + PR_GSH]
    shr eax, cl
    cmp eax, [rbx + PR_GMIN]
    jae .big
    mov eax, [rbx + PR_GMIN]
.big:
    cmp eax, edx
    jbe .size
    mov eax, edx
.size:
    mov ecx, eax
    ; dicatet dulu baru diambil, biar yang lagi nunggu di p_par_fail ga salah liat
    P_STL [rsi + TH_CUR], edi
    mov eax, edi
    lea edx, [rdi + rcx]
    P_CAS [rbx + PR_NEXT], edx
    jne .try
.got:
    mov [rsi + TH_SIZE], ecx
    mov eax, edi
.r:
    pop rdi
    pop rsi
    pop rbx
    ret
.none:
    mov dword [rsi + TH_CUR], PAR_IDLE
    mov eax, -1
    jmp .r

    ; masih sendirian: potongannya digedein dua kali terus, sambil dikira-kira sisanya berapa lama lagi
.solo:
    P_TICK
    mov edi, [rbx + PR_NEXT]
    sub eax, [rbx + PR_T0]
    mov ecx, [rbx + PR_COUNT]
    sub ecx, edi
    jz .none
    test edi, edi
    jz .first
    cmp dword [rbx + PR_NOOP], 0
    jne .twice
    mov [rbx + PR_EST], eax
    P_SCALE
    mov edx, [rbx + PR_TUS]
    imul edx, edx, PAR_WORTH
    cmp eax, edx
    jb .twice
    add [rbx + PR_EST], eax
    cmp dword [rbx + PR_POOL], 0
    jne .open
    ; loop yang sama cuma nabung sekali, sebanyak kira-kira yang paling gede
    shr eax, 1                      ; (dibagi dua biar ga kelewat 32 bit)
    sub eax, [rbx + PR_ONCE]
    jbe .enough
    add [rbx + PR_ONCE], eax
    add [rbx + PR_CRED], eax
.enough:
    mov edx, [rbx + PR_TUS]
    imul edx, edx, PAR_SAVED / 2
    cmp [rbx + PR_CRED], edx
    jb .twice
    call p_par_pool
.open:
    ; pekerja masuk
    mov eax, [rbx + PR_COUNT]
    mov ecx, [rbx + PR_GSH]
    add ecx, 3
    shr eax, cl
    cmp eax, 1
    jae .least
    mov eax, 1
.least:
    mov [rbx + PR_GMIN], eax
    mov dword [rbx + PR_MODE], 1
    mov eax, 0x80000000
    P_XADD [rbx + PR_GATE], eax
    mov eax, 1
    P_XADD [rbx + PR_EPOCH], eax
    cmp dword [rbx + PR_SLEEP], 0
    je .try
    P_SAVE PR_REG2
    call p_par_wake
    P_LOAD PR_REG2
    jmp .try
.first:
    mov eax, ecx
    shr eax, 8
    test eax, eax
    jnz .take
    inc eax
    jmp .take
.twice:
    mov eax, edi
.take:
    cmp eax, ecx
    jbe .fits
    mov eax, ecx
.fits:
    mov ecx, eax
    add eax, edi
    mov [rbx + PR_NEXT], eax
    mov [rsi + TH_CUR], edi
    jmp .got

; ecx = nomor -> eax = banyak putaran di potongan yang barusan diambil
p_par_size:
    push rbx
    P_DATA rbx
    shl ecx, 6
    mov eax, [rbx + rcx + PR_THR + TH_SIZE]
    pop rbx
    ret

; hasil sel edx ditambah ecx
p_par_add:
    push rbx
    P_DATA rbx
    P_XADD [rbx + rdx * 8 + PR_CELL], ecx
    pop rbx
    ret

; sel edx = ecx
p_par_put:
    push rbx
    P_DATA rbx
    mov [rbx + rdx * 8 + PR_CELL], ecx
    pop rbx
    ret

; -> eax = isi sel edx
p_par_get:
    push rbx
    P_DATA rbx
    mov eax, [rbx + rdx * 8 + PR_CELL]
    pop rbx
    ret

; -> eax = sel edx pernah diisi p_par_best?
p_par_has:
    push rbx
    P_DATA rbx
    xor eax, eax
    cmp dword [rbx + rdx * 8 + PR_CELL + 4], PAR_IDLE
    je .r
    inc eax
.r:
    pop rbx
    ret

; giliran nyatet yang paling gede, ecx = putaran pertama potongannya
p_par_lock:
    push rbx
    P_DATA rbx
.l:
    mov eax, 1
    P_XCHG [rbx + PR_LOCK], eax
    test eax, eax
    jz .r
.w:
    P_PAUSE
    P_LDA eax, [rbx + PR_LOCK]
    test eax, eax
    jnz .w
    jmp .l
.r:
    mov [rbx + PR_TMP], ecx
    pop rbx
    ret
p_par_unlock:
    push rbx
    P_DATA rbx
    xor eax, eax
    P_STL [rbx + PR_LOCK], eax
    pop rbx
    ret

; ecx lebih gede dari sel edx, atau sama tapi putarannya lebih duluan? eax = 1 kalo iya, sekalian dicatet
p_par_best:
    push rbx
    P_DATA rbx
    lea rdx, [rbx + rdx * 8 + PR_CELL]
    mov eax, [rbx + PR_TMP]
    cmp dword [rdx + 4], PAR_IDLE
    je .yes
    cmp ecx, [rdx]
    jg .yes
    jl .no
    cmp eax, [rdx + 4]
    jl .yes
.no:
    xor eax, eax
    pop rbx
    ret
.yes:
    mov [rdx], ecx
    mov [rdx + 4], eax
    mov eax, 1
    pop rbx
    ret

; ecx = nomor. pekerja ga balik lagi, program utama nunggu semuanya kelar
p_par_join:
    test ecx, ecx
    jnz .worker
    push rbx
    push rsi
    push rdi
    P_DATA rbx
    mov rsi, [rbx + PR_SITE]
    cmp dword [rbx + PR_MODE], 0
    jne .many
    P_TICK
    sub eax, [rbx + PR_T0]
    cmp dword [rbx + PR_NOOP], 0
    je .short
    mov ecx, [rbx + PR_COUNT]
    mov [rsi + ST_CNT], ecx
    cmp eax, -1
    jne .solo
    dec eax
.solo:
    mov [rsi + ST_SOLO], eax
    jmp .r
.short:
    mov edx, [rbx + PR_TUS]
    imul edx, edx, PAR_TINY
    cmp eax, edx
    jae .r
    mov dword [rsi + ST_SKIP], 255
.r:
    pop rdi
    pop rsi
    pop rbx
    ret
.worker:
    P_DATA rbx
    mov esi, ecx
    shl ecx, 6
    lea rdi, [rbx + rcx + PR_THR]
    mov dword [rdi + TH_CUR], PAR_IDLE
    mov rsp, [rdi + TH_SP]
    jmp p_par_leave
.many:
    mov eax, 0x80000000
    P_XADD [rbx + PR_GATE], eax
    xor edi, edi
.wait:
    P_LDA eax, [rbx + PR_GATE]
    cmp eax, 0x80000000
    je .all
    P_PAUSE
    inc edi
    cmp edi, 1000
    jb .wait
    call p_par_yield
    jmp .wait
.all:
    mov dword [rbx + PR_MODE], 0
    ; ada untungnya ga? kalo engga, beberapa kali ke depan pakai loop biasa. (pas pekerjanya baru dibikin
    ; ya jelas lama, jangan dinilai dulu)
    cmp dword [rbx + PR_FRESH], 0
    mov dword [rbx + PR_FRESH], 0
    jne .r
    P_TICK
    sub eax, [rbx + PR_T0]
    mov edx, [rsi + ST_SOLO]
    mov ecx, [rsi + ST_CNT]
    cmp ecx, [rbx + PR_COUNT]
    je .known
    xor edx, edx
.known:
    mov edi, edx
    test edx, edx
    jnz .ref
    mov edx, [rbx + PR_EST]
.ref:
    mov ecx, edx
    shr ecx, 2
    sub edx, ecx
    cmp eax, edx
    ja .slow
    mov dword [rsi + ST_FAIL], 0
    jmp .r
.slow:
    test edi, edi
    jnz .sure
    mov dword [rsi + ST_SOLO], -1   ; kira-kiranya belum tentu bener: kali depan diukur beneran
.sure:
    ; tiap gagal datanya jadi kesebar ke cache inti lain juga, jadi jedanya langsung panjang: 8, 64, 512, ..
    mov ecx, [rsi + ST_FAIL]
    cmp ecx, 24
    jae .longest
    add ecx, 3
    mov [rsi + ST_FAIL], ecx
.longest:
    mov eax, 1
    shl eax, cl
    mov [rsi + ST_SKIP], eax
    jmp .r

; ---- pekerja

; esi = nomor, rbx = data, rdi = catatan dia
p_par_leave:
    mov eax, -1
    P_XADD [rbx + PR_GATE], eax
.wait:
    P_TICK
    mov [rdi + TH_T], eax
.spin:
    P_LDA eax, [rbx + PR_EPOCH]
    cmp eax, [rdi + TH_SEEN]
    jne .enter
    %rep 8
    P_PAUSE
    %endrep
    P_TICK
    sub eax, [rdi + TH_T]
    mov ecx, [rbx + PR_TUS]
    imul ecx, ecx, PAR_SPIN
    cmp eax, ecx
    jb .spin
    ; kelamaan: tidur
    mov eax, 1
    P_XADD [rbx + PR_SLEEP], eax
    P_LDA eax, [rbx + PR_EPOCH]
    cmp eax, [rdi + TH_SEEN]
    je .block
    ; ga jadi. kalo keburu diitung yang ngebangunin, jatahnya tetep harus diambil
    P_LDA eax, [rbx + PR_SLEEP]
.cancel:
    test eax, eax
    jz .block
    lea ecx, [rax - 1]
    P_CAS [rbx + PR_SLEEP], ecx
    jne .cancel
    jmp .enter
.block:
%ifdef OS_WINDOWS
    mov rax, [rbx + PR_SEM]
    P_WIN WaitForSingleObject, rax, -1
%else
    P_LDA eax, [rbx + PR_SEM]
.token:
    test eax, eax
    jz .futex
    lea ecx, [rax - 1]
    P_CAS [rbx + PR_SEM], ecx
    jne .token
    jmp .awake
.futex:
    P_SYS futex, &[rbx + PR_SEM], P_WAIT, 0, 0
    jmp .block
.awake:
%endif
    call p_par_wake                 ; bangunnya berantai, biar program utama ga lama di sini
    jmp .wait
.enter:
    P_LDA eax, [rbx + PR_EPOCH]
    mov [rdi + TH_SEEN], eax
    mov eax, 1
    P_XADD [rbx + PR_GATE], eax
    test eax, eax
    js p_par_leave
    P_LDA eax, [rbx + PR_NEXT]
    cmp eax, [rbx + PR_COUNT]
    jge p_par_leave
    ; jadi salinan program utama: frame-nya, terus registernya
    mov [rdi + TH_SP], rsp
    mov edx, [rbx + PR_FRSZ]
    mov rcx, rsp
    sub rcx, rdx
    sub rcx, 64
    mov rax, [rbx + PR_SP]
    sub rcx, rax
    and rcx, -64
    add rcx, rax                    ; geseran dari kelipatan 64-nya sama
    mov rsp, rcx
.f:
    sub edx, P_PTR
    js .framed
    mov rax, [rbx + rdx + PR_SNAP]
    mov [rsp + rdx], rax
    jmp .f
.framed:
    P_LOAD PR_REGS
%ifdef CPU_X64
    push qword [rbx + PR_RET]
%elifdef CPU_X86
    PUSH dword [ebx + PR_RET]
%else
    dd 0xF9400000 | PR_RET / 8 << 10 | 19 << 5 | 30
%endif
    mov eax, esi
    mov rsi, [rbx + PR_REGS + 8]
    mov rbx, [rbx + PR_REGS]
    ret

; mulainya pekerja
%ifdef OS_WINDOWS
p_par_start:
%ifdef CPU_X64
    mov esi, ecx
%elifdef CPU_X86
    MOV esi, [esp + 4]
%else
    dd 0xAA0003F4                       ; mov x20, x0
    dd 0x910003FC                       ; stack kita jauh di bawah sp, yang di atasnya buat OS
    sub rsp, 0x8000
%endif
%else
; esp-nya udah di ujung stack baru, isinya nomornya
p_par_child:
%ifdef CPU_ARM64
    dd 0x910003FC
%endif
    mov esi, [rsp]
%ifdef CPU_ARM64
    sub rsp, 0x1000
%endif
%endif
    and rsp, -16
    sub rsp, 64
    P_DATA rbx
%ifdef OS_WINDOWS
    ; stacknya disentuh sekalian, kode program ga ngecek halamannya
%ifdef CPU_ARM64
    dd 0x910003E9
%else
    mov rax, rsp
%endif
%rep (PAR_FRAME + 0x4000) / 4096 + P_GAP
    sub rax, 4096
    test [rax], eax
%endrep
%endif
    ; temennya dibikin berantai juga
    lea ecx, [rsi + rsi + 1]
    call p_par_make
    lea ecx, [rsi + rsi + 2]
    call p_par_make
    mov ecx, esi
    shl ecx, 6
    lea rdi, [rbx + rcx + PR_THR]
    jmp p_par_leave.wait

; ---- urusan OS. rax rcx rdx rusak, kecuali ditulis lain

; bikin pekerja nomor ecx. rbx = data
p_par_make:
    cmp ecx, [rbx + PR_P]
    jae .r
    push rdi
    push rsi
%ifdef OS_WINDOWS
    mov esi, ecx
%ifdef CPU_X86
    CALL .here
.here:
    POP eax
    add eax, p_par_start - .here
%else
    lea rax, [p_par_start]
%endif
    P_OS
    P_WIN CreateThread, 0, 0x40000, rax, rsi, 0x10000, 0
    P_OS_R
%else
    push rcx
    push rcx
    P_SYS mmap, 0, P_STACK, 3, 0x22, -1, 0
    pop rcx
    pop rcx
    cmp rax, -4096
    ja .skip
    add rax, P_STACK - 64
    mov [rax], rcx
%ifdef CPU_X86
    PUSH ebp
    PUSH ebx
    MOV ecx, eax
    MOV ebx, P_THREAD
    XOR edx, edx
    XOR esi, esi
    XOR edi, edi
    MOV eax, NR_clone
    INT 0x80
    TEST eax, eax
    JZ p_par_child
    POP ebx
    POP ebp
%else
    SYS clone, P_THREAD, rax, 0, 0, 0
    test eax, eax
    jz p_par_child
%endif
.skip:
%endif
    pop rsi
    pop rdi
.r:
    ret

; semua pekerja. register lainnya aman
p_par_pool:
    P_SAVE PR_REG2
    mov dword [rbx + PR_POOL], 1
    mov dword [rbx + PR_FRESH], 1
    mov dword [rbx + PR_GATE], 0x80000000
    mov ecx, PAR_THREADS
    shl ecx, 6
.idle:
    sub ecx, 64
    mov dword [rbx + rcx + PR_THR + TH_CUR], PAR_IDLE
    jnz .idle
%ifdef OS_WINDOWS
    P_OS
    P_WIN CreateSemaphoreW, 0, 0, 0x7FFF, 0
    P_OS_R
    mov [rbx + PR_SEM], rax
    test rax, rax
    jz .r
%endif
    mov ecx, 1
    call p_par_make
    mov ecx, 2
    call p_par_make
.r:
    P_LOAD PR_REG2
    ret

; bangunin dua yang tidur, sisanya dibangunin mereka. rdi sama register simd rusak
p_par_wake:
    P_LDA eax, [rbx + PR_SLEEP]
.l:
    test eax, eax
    jz .r
    mov ecx, eax
    sub ecx, 2
    jae .some
    xor ecx, ecx
.some:
    mov edx, eax
    sub edx, ecx
    P_CAS [rbx + PR_SLEEP], ecx
    jne .l
%ifdef OS_WINDOWS
    push rdi
    mov rax, [rbx + PR_SEM]
    P_OS
    P_WIN ReleaseSemaphore, rax, rdx, 0
    P_OS_R
    pop rdi
%else
    mov eax, edx
    P_XADD [rbx + PR_SEM], eax
    P_SYS futex, &[rbx + PR_SEM], P_WAKE, rdx, 0
%endif
.r:
    ret

; kasih jalan yang lain. register lainnya aman
p_par_yield:
    P_SAVE PR_REG2
%ifdef OS_WINDOWS
    P_OS
    P_WIN SwitchToThread
    P_OS_R
%else
    P_SYS sched_yield
%endif
    P_LOAD PR_REG2
    ret

; ada berapa inti yang boleh dipake? diambil dua pertiganya: kalo semuanya, satu aja kepake program lain
; sisanya nungguin dia
p_par_cpus:
%ifdef OS_WINDOWS
%ifdef CPU_X86
    CALL .here
.here:
    POP edx
    add edx, par_iat - .here
%else
    lea rdx, [par_iat]
%endif
    xor ecx, ecx
.imp:
    mov rax, [rdx + rcx]
    mov [rbx + rcx + PR_IAT], rax
    add ecx, P_PTR
    cmp ecx, PW_n * P_PTR
    jb .imp
    push rdi
    P_OS
    P_WIN GetCurrentProcess
    P_WIN GetProcessAffinityMask, rax, &[rbx + PR_MASK], &[rbx + PR_MASK + 8]
    P_OS_R
    pop rdi
    mov rax, [rbx + PR_MASK]
    xor ecx, ecx
.bit:
    test rax, rax
    jz .bits
    mov edx, eax
    and edx, 1
    add ecx, edx
    shr rax, 1
    jmp .bit
%else
    P_SYS sched_getaffinity, 0, 1024, &[rbx + PR_SNAP]
    xor ecx, ecx
.byte:
    dec eax
    js .bits
    movzx edx, byte [rbx + rax + PR_SNAP]
.bit:
    test edx, edx
    jz .byte
    lea edi, [rdx - 1]
    and edx, edi
    inc ecx
    jmp .bit
%endif
.bits:
%ifdef CPU_ARM64
    dd 0xD53BE009                   ; mrs x9, cntfrq_el0
    shr rax, 22
    test eax, eax
    jnz .hz
    inc eax
.hz:
    mov [rbx + PR_TUS], eax
%else
    mov dword [rbx + PR_TUS], 45    ; jam x86 kira-kira 2,9 ghz, dibagi 64
%endif
    mov eax, ecx
    xor edx, edx
    mov ecx, 3
    push rax
    div ecx
    pop rcx
    sub ecx, eax
    cmp ecx, PAR_THREADS
    jbe .fits
    mov ecx, PAR_THREADS
.fits:
    test ecx, ecx
    jnz .some
    inc ecx
.some:
    mov [rbx + PR_P], ecx
    ; besar potongannya
    lea eax, [rcx + rcx * 4]
    shr eax, 1
    xor ecx, ecx
.sh:
    inc ecx
    shr eax, 1
    test eax, eax
    jnz .sh
    mov [rbx + PR_GSH], ecx
    ret

; dipanggil p_fail, gantinya p_flush. kalo loopnya lagi dikerjain rame-rame, error yang duluan itu yang putarannya
; paling kecil: tunggu dulu semua potongan sebelumnya. mereka ada yang error juga = yang ini nunggu selamanya
p_par_fail:
%ifdef CPU_X64
    push PVA(p_flush)
%elifdef CPU_X86
    PUSH dword PVA(p_flush)
%endif
    push rax
    push rcx
    push rdx
    push rbx
    push rsi
    P_DATA rbx
    cmp dword [rbx + PR_MODE], 0
    je .go
    ; siapa ini? yang stacknya paling deket
    xor ecx, ecx
    mov rdx, -1
    xor esi, esi
.who:
    mov rax, [rbx + rcx + PR_THR + TH_SP]
    sub rax, rsp
    cmp rax, rdx
    jae .not
    mov rdx, rax
    mov esi, ecx
.not:
    add ecx, 64
    cmp ecx, PAR_THREADS * 64
    jb .who
    mov edx, [rbx + rsi + PR_THR + TH_CUR]
    mov eax, PAR_IDLE
    P_XCHG [rbx + PR_NEXT], eax
.again:
    P_PAUSE
    xor ecx, ecx
.each:
    P_LDA eax, [rbx + rcx + PR_THR + TH_CUR]
    cmp eax, edx
    jl .again
    add ecx, 64
    cmp ecx, PAR_THREADS * 64
    jb .each
.go:
    pop rsi
    pop rbx
    pop rdx
    pop rcx
    pop rax
%ifdef CPU_ARM64
%ifdef OS_WINDOWS
    P_IMG
    A_ADDI 16, 16, PRVA(p_flush), 8, 0
%else
    A_MOVI 16, PVA(p_flush), 8
%endif
    dd 0xD61F0200                       ; br x16
%else
    ret
%endif

%ifdef OS_WINDOWS
; ---- import tambahannya. alamatnya disalin ke data runtime sama p_par_cpus
    align 8, db 0
par_dir:
    dd PRVA(p_ilt), 0, 0, PRVA(p_dll), PRVA(p_iat)
par_dir2:
    dd par_ilt - par_rt, 0, 0, PRVA(p_dll), par_iat - par_rt
    dd 0, 0, 0, 0, 0
par_dir_end:
    align 8, db 0
%macro P_THUNKS 1-*
%rep %0
%ifdef CPU_X86
    dd par_n_%1 - par_rt
%else
    dq par_n_%1 - par_rt
%endif
%rotate 1
%endrep
%ifdef CPU_X86
    dd 0
%else
    dq 0
%endif
%endmacro
%macro P_NAMES 1-*
par_ilt:
    P_THUNKS %{1:-1}
par_iat:
    P_THUNKS %{1:-1}
par_iat_end:
%rep %0
    align 2, db 0
par_n_%1: dw 0
    db %str(%1), 0
%rotate 1
%endrep
%endmacro
    P_NAMES CreateThread, CreateSemaphoreW, ReleaseSemaphore, WaitForSingleObject, GetCurrentProcess, GetProcessAffinityMask, SwitchToThread
    align 4, db 0
%endif
par_rt_end:

%ifdef OS_WINDOWS
; yang isinya jarak dari par_rt, jadinya harus rva
par_fix:
    dd par_dir2 - par_rt, par_dir2 - par_rt + 16
%assign PW_k 0
%rep PW_n
    dd par_ilt - par_rt + PW_k * P_PTR, par_iat - par_rt + PW_k * P_PTR
%assign PW_k PW_k + 1
%endrep
PAR_FIX equ ($ - par_fix) / 4
%endif

; tempat tiap fungsinya, urut PO_*
par_entry:
    dd p_par_fork - par_rt, p_par_claim - par_rt, p_par_size - par_rt, p_par_add - par_rt, p_par_put - par_rt
    dd p_par_get - par_rt, p_par_has - par_rt, p_par_lock - par_rt, p_par_unlock - par_rt, p_par_best - par_rt
    dd p_par_join - par_rt
CODE_AFTER_RODATA
