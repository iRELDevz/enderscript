; kode luar dibaca terus dijadiin satu sama programnya. isinya bisa kode mentah (.bin) atau berkas objek
; bikinan assembler / compiler lain: coff di windows, elf di linux. yang .asm dirakit pake nasm dulu.
; bagian yang ga pernah berubah nempel di depan kode program, yang bisa berubah di belakang variabelnya.

; satu berkas
%define XO_TOK  0
%define XO_LEN  4
%define XO_PTR  8
%define XO_SEC  16              ; daftar bagiannya
%define XO_SYM  24              ; daftar nama: letaknya, banyaknya, tulisannya, panjang tulisannya
%define XO_NSYM 32
%define XO_NSEC 36
%define XO_STR  40
%define XO_STRN 44
%define XO_FLAT 48              ; 1 = kode mentah
%define XO_SIZE 64
; satu bagian
%define XS_SRC  0
%define XS_LEN  4
%define XS_WHERE 8              ; 0 = ga dipake, 1 = nempel di kode, 2 = di belakang variabel
%define XS_AT   12
%define XS_REL  16              ; daftar alamat yang harus diisi
%define XS_NREL 20
%define XS_INIT 24              ; 0 = nol semua
%define XS_ALIGN 28
%define XS_SIZE 32
; cara ngisi alamatnya
%define XR_NONE 0
%define XR_A64  1               ; alamat 8 byte
%define XR_A32  2               ; alamat 4 byte
%define XR_RVA  3               ; dihitung dari awal image
%define XR_REL  4               ; jarak dari sini. +8 .. = ditambah segitu lagi
%define XR_BAD  0xFF
%define XR_B26  5               ; dari sini arm64 semua
%define XR_B19  6
%define XR_B14  7
%define XR_ADR  8
%define XR_ADRP 9
%define XR_LO12 10
%define XR_LD12 11
%define XR_REL64 12
%define XR_GOT  13              ; lewat tabel alamat: instruksinya diganti jadi langsung

%macro HPUT 2
    mov rcx, rbx
    add rcx, %1 - tp_start
    mov [rcx], %2
%endmacro

RODATA
s_xo_err   db "asm", 0
s_xo_read  db "cannot read '", 0
s_xo_kind1 db "' is not an object file for ", OS_NAME, " ", CPU_NAME, 0
s_xo_none  db "' has nothing named '", 0
s_xo_need1 db "' needs '", 0
s_xo_need2 db "', which is not inside it", 0
s_xo_rel1  db "' uses an address in a way that is not supported (kind ", 0
s_xo_rel2  db ")", 0
s_xo_nasm1 db "cannot run nasm to build '", 0
s_xo_nasm2 db "', install NASM or give the object file instead", 0
s_xo_nasm3 db "nasm could not build '", 0
s_xo_arm   db "' cannot be built here because NASM has no ARM64, give the object file from clang or as instead", 0
s_xo_big   db "' is too large", 0
%ifdef OS_WINDOWS
s_xo_obj   db ".obj", 0
%else
s_xo_obj   db ".o", 0
%endif
CODE_AFTER_RODATA

BSS
g_xo     resq 1                 ; daftar berkas
g_nxo    resd 1
xt_code  resd 1                 ; byte yang nempel di kode
xt_data  resd 1                 ; byte yang di belakang variabel
xt_cva   resd 1                 ; alamat bagian yang nempel di kode
xt_dva   resd 1                 ; alamat yang di belakang variabel (awalnya jaraknya dulu)
xt_init  resd 1                 ; isi awal bagian yang bisa berubah: di mana di bagian kode, panjangnya
xt_ninit resd 1
xt_tok   resd 1                 ; berkas yang lagi dikerjain, buat pesan error
CODE

%macro XOP 2            ; %1 = alamat berkas nomor %2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 6
    add %1, [g_xo]
%endmacro

; ---- pesan error. semuanya nunjuk ke nama berkasnya

xo_quote:
    lea rcx, [s_quote]
    call msg_addz
; nama berkasnya tanpa kutip
xo_name:
    mov ecx, [xt_tok]
    call tok_text
    lea rcx, [rax + 1]
    sub edx, 2
    jmp msg_add
; "'berkas' ..." terus teks rsi
xo_fail:
    call msg_reset
    call xo_quote
xo_fail_tail:
    mov rcx, rsi
    call msg_addz
xo_fail_end:
    lea rcx, [s_xo_err]
    mov edx, [xt_tok]
    call diag_error_tok
; "teks rsi" berkas' "teks rdi"
xo_fail_mid:
    call msg_reset
    mov rcx, rsi
    call msg_addz
    call xo_name
    mov rsi, rdi
    jmp xo_fail_tail
xo_wrong:
    lea rsi, [s_xo_kind1]
    jmp xo_fail

; ---- nama berkas

; nama berkas di token [xt_tok] -> rax = alamatnya dari folder tempat programnya, berakhiran nol
FUNC xo_path
    mov ecx, [xt_tok]
    call tok_text
    lea rsi, [rax + 1]
    lea edi, [rdx - 2]
    ; folder programnya
    mov rcx, [g_file]
    call zlen
    mov rbx, rax
    test edi, edi
    jz .own
    mov al, [rsi]
    cmp al, '/'
    je .abs
%ifdef OS_WINDOWS
    cmp al, 92
    je .abs
    cmp edi, 2
    jb .dir
    cmp byte [rsi + 1], ':'
    je .abs
%endif
.dir:
    test rbx, rbx
    jz .own
    mov rdx, [g_file]
    mov al, [rdx + rbx - 1]
    cmp al, '/'
    je .own
%ifdef OS_WINDOWS
    cmp al, 92
    je .own
    cmp al, ':'
    je .own
%endif
    dec rbx
    jmp .dir
.abs:
    xor ebx, ebx
.own:
    lea rcx, [rbx + rdi + 16]
    call mem_alloc
    mov r12, rax
    mov rcx, rax
    mov rdx, [g_file]
    mov r8, rbx
    call mem_copy
    mov rcx, rax
    mov rdx, rsi
    mov r8d, edi
    call mem_copy
    mov byte [rax], 0
    mov rax, r12
    ENDF

; akhiran nama rcx itu rdx? eax = 1 kalo iya
FUNC xo_ext
    mov rsi, rcx
    mov rdi, rdx
    call zlen
    mov rbx, rax
    mov rcx, rdi
    call zlen
    sub rbx, rax
    jb .no
    lea rcx, [rsi + rbx]
    mov rdx, rdi
    call streq
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; berkas .asm di rcx dirakit -> rax = nama hasilnya
FUNC xo_build, 16
    mov rsi, rcx
%ifdef CPU_ARM64
    lea rsi, [s_xo_arm]
    jmp xo_fail
%else
    ; ga ada berkasnya? bilang sendiri, jangan nunggu nasm yang ngomel
    call read_file
    or rax, rdx
    test rax, rax
    jnz .there
    lea rsi, [s_xo_read]
    lea rdi, [s_quote]
    jmp xo_fail_mid
.there:
    mov rcx, rsi
    call zlen
    lea rdi, [rsi + rax]
    ; nama dasarnya: sesudah garis miring terakhir
.base:
    cmp rdi, rsi
    jbe .based
    mov al, [rdi - 1]
    cmp al, '/'
    je .based
%ifdef OS_WINDOWS
    cmp al, 92
    je .based
    cmp al, ':'
    je .based
%endif
    dec rdi
    jmp .base
.based:
    lea rcx, [s_ender_dir]
    call make_dir
    mov rcx, rdi
    call zlen
    mov rcx, rdi
    mov rdx, rax
    lea r8, [s_ender_pre]
    lea r9, [s_xo_obj]
    mov r12, rdi
    call join_stem
    mov rbx, rax
    ; foldernya, buat %include di dalamnya
    sub r12, rsi
    lea rcx, [r12 + 16]
    call mem_alloc
    mov r13, rax
    mov word [rax], './'
    mov rcx, rax
    mov rdx, rsi
    mov r8, r12
    call mem_copy
    test r12, r12
    jz .dir
    mov byte [rax - 1], '/'
.dir:
    mov rcx, rsi
    mov rdx, rbx
    mov r8, r13
    call run_nasm
    test eax, eax
    jz .ok
    lea rsi, [s_xo_nasm1]
    lea rdi, [s_xo_nasm2]
    cmp eax, -1
    je xo_fail_mid
    lea rsi, [s_xo_nasm3]
    lea rdi, [s_quote]
    jmp xo_fail_mid
.ok:
    mov rax, rbx
%endif
    ENDF

; berkas di token ecx dibuka, sekali aja -> eax = nomornya
FUNC xo_open
    mov [xt_tok], ecx
    call tok_text
    mov r12, rax
    mov r13d, edx
    xor esi, esi
.have:
    cmp esi, [g_nxo]
    jae .new
    XOP rbx, esi
    mov ecx, [rbx + XO_TOK]
    call tok_text
    cmp edx, r13d
    jne .have_n
    xor ecx, ecx
.cmp:
    cmp ecx, r13d
    jae .got
    mov dl, [rax + rcx]
    cmp dl, [r12 + rcx]
    jne .have_n
    inc ecx
    jmp .cmp
.have_n:
    inc esi
    jmp .have
.new:
    inc dword [g_nxo]
    XOP rbx, esi
    mov eax, [xt_tok]
    mov [rbx + XO_TOK], eax
    call xo_path
    mov rdi, rax
    mov rcx, rdi
    lea rdx, [s_xo_asm]
    call xo_ext
    test eax, eax
    jz .ready
    mov rcx, rdi
    call xo_build
    mov rdi, rax
.ready:
    mov rcx, rdi
    lea rdx, [s_xo_bin]
    call xo_ext
    mov [rbx + XO_FLAT], eax
    mov rcx, rdi
    call read_file
    test rax, rax
    jnz .read
    lea rsi, [s_xo_big]
    test rdx, rdx
    jnz xo_fail
    lea rsi, [s_xo_read]
    lea rdi, [s_quote]
    jmp xo_fail_mid
.read:
    mov [rbx + XO_PTR], rax
    mov [rbx + XO_LEN], edx
    cmp dword [rbx + XO_FLAT], 0
    je .object
    ; kode mentah: satu bagian doang
    mov ecx, XS_SIZE
    call mem_alloc
    mov [rbx + XO_SEC], rax
    mov dword [rbx + XO_NSEC], 1
    mov ecx, [rbx + XO_LEN]
    mov [rax + XS_LEN], ecx
    mov dword [rax + XS_WHERE], 1
    mov dword [rax + XS_INIT], 1
    mov dword [rax + XS_ALIGN], 16
    jmp .got
.object:
    mov rcx, rbx
    call xo_parse
.got:
    mov eax, esi
    ENDF
RODATA
s_xo_asm db ".asm", 0
s_xo_bin db ".bin", 0
CODE_AFTER_RODATA

; ecx..ecx + edx harus ada di dalam berkas rbx
xo_in:
    mov eax, [rbx + XO_LEN]
    cmp ecx, eax
    ja xo_wrong
    sub eax, ecx
    cmp edx, eax
    ja xo_wrong
    ret

; bagian nomor ecx punya berkas rbx -> rax
xo_sec:
    mov eax, ecx
    shl rax, 5
    add rax, [rbx + XO_SEC]
    ret

%ifdef OS_WINDOWS
; ---- coff
%ifdef CPU_X64
%define XO_CPU 0x8664
%elifdef CPU_ARM64
%define XO_CPU 0xAA64
%else
%define XO_CPU 0x14C
%endif
%define XY_SIZE 18              ; satu nama

; kepala sama daftar bagian berkas rbx
FUNC xo_parse
    mov rbx, rcx
    xor ecx, ecx
    mov edx, 20
    call xo_in
    mov rsi, [rbx + XO_PTR]
    movzx eax, word [rsi]
    cmp eax, XO_CPU
    jne xo_wrong
    movzx eax, word [rsi + 16]
    test eax, eax
    jnz xo_wrong
    movzx r12d, word [rsi + 2]
    mov [rbx + XO_NSEC], r12d
    imul edx, r12d, 40
    mov ecx, 20
    call xo_in
    ; nama-namanya, terus tulisannya persis di belakangnya
    mov ecx, [rsi + 8]
    mov [rbx + XO_SYM], ecx
    mov edx, [rsi + 12]
    mov [rbx + XO_NSYM], edx
    cmp edx, 0x1000000
    ja xo_wrong
    imul edx, edx, XY_SIZE
    call xo_in
    add ecx, edx
    mov [rbx + XO_STR], ecx
    mov eax, [rbx + XO_LEN]
    sub eax, ecx
    mov [rbx + XO_STRN], eax
    lea ecx, [r12 + 1]
    shl ecx, 5
    call mem_alloc
    mov [rbx + XO_SEC], rax
    mov rdi, rax
    add rsi, 20
.l:
    test r12d, r12d
    jz .r
    mov edx, [rsi + 16]
    mov [rdi + XS_LEN], edx
    mov eax, [rsi + 36]
    ; keterangan buat linker sama buat debugger dilewat
    test eax, 0x02000A00
    jnz .n
    cmp byte [rsi], '.'
    jne .kind
    mov ecx, [rsi + 1]
    and ecx, 0xFFFFFF
    cmp ecx, 'pda'                  ; .pdata, .xdata: buat exception
    je .n
    cmp ecx, 'xda'
    je .n
.kind:
    mov ecx, 1
    test eax, 0x80000000
    jz .where
    mov ecx, 2
.where:
    mov [rdi + XS_WHERE], ecx
    mov ecx, eax
    shr ecx, 20
    and ecx, 15
    mov eax, 16
    jz_ ecx, .align
    dec ecx
    cmp ecx, 6
    jbe .shift
    mov ecx, 6
.shift:
    mov eax, 1
    shl eax, cl
.align:
    mov [rdi + XS_ALIGN], eax
    mov eax, [rsi + 36]
    test eax, 0x80
    jnz .n
    mov ecx, [rsi + 20]
    mov [rdi + XS_SRC], ecx
    call xo_in
    mov dword [rdi + XS_INIT], 1
    mov ecx, [rsi + 24]
    mov [rdi + XS_REL], ecx
    movzx eax, word [rsi + 32]
    mov [rdi + XS_NREL], eax
    imul edx, eax, 10
    call xo_in
.n:
    add rsi, 40
    add rdi, XS_SIZE
    dec r12d
    jmp .l
.r:
    ENDF

; nama nomor ecx berkas rbx -> rax = tulisannya, edx = panjangnya, r8d = bagiannya (0 = di luar, -1 = angka
; biasa), r9d = nilainya. r10 = catatannya
FUNC xo_sym
    cmp ecx, [rbx + XO_NSYM]
    jae xo_wrong
    imul ecx, ecx, XY_SIZE
    add ecx, [rbx + XO_SYM]
    mov rsi, rcx
    add rsi, [rbx + XO_PTR]
    movzx r8d, word [rsi + 12]
    cmp r8d, 0x8000
    jb .sec
    mov r8d, -1
.sec:
    mov r9d, [rsi + 8]
    mov r10, rsi
    cmp dword [rsi], 0
    jne .short
    ; namanya panjang: ada di daftar tulisan
    mov ecx, [rsi + 4]
    cmp ecx, [rbx + XO_STRN]
    jae xo_wrong
    mov edi, [rbx + XO_STRN]
    sub edi, ecx
    add ecx, [rbx + XO_STR]
    mov rsi, rcx
    add rsi, [rbx + XO_PTR]
    jmp .len
.short:
    mov edi, 8
.len:
    xor edx, edx
.c:
    cmp edx, edi
    jae .r
    cmp byte [rsi + rdx], 0
    je .r
    inc edx
    jmp .c
.r:
    mov rax, rsi
    ENDF

; sesudah nama r10 ada berapa catatan tambahan yang harus dilewat -> eax
xo_skip:
    movzx eax, byte [r10 + 17]
    ret
%else
; ---- elf
%ifdef CPU_X64
%define XO_CPU 62
%define XO_RELA
%elifdef CPU_ARM64
%define XO_CPU 183
%else
%define XO_CPU 3
%endif
%ifdef CPU_X86
%define EH_SIZE 52
%define EH_SHOFF 32
%define EH_SHNUM 48
%define SH_SIZE 40
%define SH_FLAGS 8
%define SH_OFF  16
%define SH_LEN  20
%define SH_LINK 24
%define SH_INFO 28
%define SH_ALIGN 32
%define XY_SIZE 16
%define ER_SIZE 8
%else
%define EH_SIZE 64
%define EH_SHOFF 40
%define EH_SHNUM 60
%define SH_SIZE 64
%define SH_FLAGS 8
%define SH_OFF  24
%define SH_LEN  32
%define SH_LINK 40
%define SH_INFO 44
%define SH_ALIGN 48
%define XY_SIZE 24
%define ER_SIZE 24
%endif

FUNC xo_parse
    mov rbx, rcx
    xor ecx, ecx
    mov edx, EH_SIZE
    call xo_in
    mov rsi, [rbx + XO_PTR]
    cmp dword [rsi], 0x464C457F
    jne xo_wrong
    movzx eax, word [rsi + 18]
    cmp eax, XO_CPU
    jne xo_wrong
    movzx eax, word [rsi + 16]
    cmp eax, 1                      ; belum di-link
    jne xo_wrong
    movzx r12d, word [rsi + EH_SHNUM]
    mov [rbx + XO_NSEC], r12d
    mov ecx, [rsi + EH_SHOFF]
    imul edx, r12d, SH_SIZE
    call xo_in
    add rsi, rcx
    mov r13, rsi
    lea ecx, [r12 + 1]
    shl ecx, 5
    call mem_alloc
    mov [rbx + XO_SEC], rax
    mov rdi, rax
.l:
    test r12d, r12d
    jz .r
    mov eax, [rsi + 4]
    mov ecx, [rsi + SH_OFF]
    mov edx, [rsi + SH_LEN]
    cmp eax, 2
    je .names
    cmp eax, 4
    je .fix
    cmp eax, 9
    je .fix
    mov r8d, [rsi + SH_FLAGS]
    test r8d, 2                     ; ikut dimuat?
    jz .n
    cmp eax, 8
    je .zero
    cmp eax, 1
    je .bytes
    cmp eax, 14                     ; daftar fungsi pembuka
    jb .n
    cmp eax, 16
    ja .n
.bytes:
    call xo_in
    mov [rdi + XS_SRC], ecx
    mov dword [rdi + XS_INIT], 1
.zero:
    mov [rdi + XS_LEN], edx
    mov eax, 1
    test r8d, 1
    jz .where
    inc eax
.where:
    mov [rdi + XS_WHERE], eax
    mov eax, [rsi + SH_ALIGN]
    cmp eax, 64
    jbe .align
    mov eax, 64
.align:
    test eax, eax
    jnz .aligned
    inc eax
.aligned:
    mov [rdi + XS_ALIGN], eax
    jmp .n
.names:
    call xo_in
    mov [rbx + XO_SYM], ecx
    mov eax, edx
    xor edx, edx
    mov ecx, XY_SIZE
    div ecx
    mov [rbx + XO_NSYM], eax
    ; tulisannya
    mov ecx, [rsi + SH_LINK]
    cmp ecx, [rbx + XO_NSEC]
    jae xo_wrong
    imul ecx, ecx, SH_SIZE
    add rcx, r13
    mov edx, [rcx + SH_LEN]
    mov ecx, [rcx + SH_OFF]
    call xo_in
    mov [rbx + XO_STR], ecx
    mov [rbx + XO_STRN], edx
    jmp .n
    ; alamat yang harus diisi, buat bagian lain
.fix:
    call xo_in
    push rcx
    push rdx
    mov ecx, [rsi + SH_INFO]
    cmp ecx, [rbx + XO_NSEC]
    jae xo_wrong
    call xo_sec
    mov r8, rax
    pop rax
    xor edx, edx
    mov ecx, ER_SIZE
    div ecx
    mov [r8 + XS_NREL], eax
    pop rcx
    mov [r8 + XS_REL], ecx
.n:
    add rsi, SH_SIZE
    add rdi, XS_SIZE
    dec r12d
    jmp .l
.r:
    ENDF

FUNC xo_sym
    cmp ecx, [rbx + XO_NSYM]
    jae xo_wrong
    imul ecx, ecx, XY_SIZE
    add ecx, [rbx + XO_SYM]
    mov rsi, rcx
    add rsi, [rbx + XO_PTR]
%ifdef CPU_X86
    movzx r8d, word [rsi + 14]
    mov r9d, [rsi + 4]
%else
    movzx r8d, word [rsi + 6]
    mov r9d, [rsi + 8]
%endif
    cmp r8d, 0xFFF1
    jne .sec
    mov r8d, -1
.sec:
    mov ecx, [rsi]
    cmp ecx, [rbx + XO_STRN]
    jae xo_wrong
    mov edi, [rbx + XO_STRN]
    sub edi, ecx
    add ecx, [rbx + XO_STR]
    mov rsi, rcx
    add rsi, [rbx + XO_PTR]
    xor edx, edx
.c:
    cmp edx, edi
    jae .r
    cmp byte [rsi + rdx], 0
    je .r
    inc edx
    jmp .c
.r:
    mov rax, rsi
    ENDF

xo_skip:
    xor eax, eax
    ret
%endif

; fungsi bernama token edx di berkas ecx -> eax = bagiannya + 1, edx = di byte ke berapa
FUNC xo_find, 16
    XOP rbx, ecx
    mov eax, [rbx + XO_TOK]
    mov [xt_tok], eax
    mov r13d, edx
    mov eax, 1
    xor edx, edx
    cmp dword [rbx + XO_FLAT], 0
    jne .r
    mov ecx, r13d
    call tok_text
    mov r12, rax
    mov [L(0)], edx
    xor esi, esi
.l:
    cmp esi, [rbx + XO_NSYM]
    jae .none
    mov ecx, esi
    call xo_sym
    mov rdi, rax
    call xo_skip
    lea esi, [rsi + rax + 1]
    cmp r8d, 1
    jl .l
    cmp edx, [L(0)]
    je .same
    ; compiler c di x86 nambahin garis bawah di depannya
    dec edx
    cmp edx, [L(0)]
    jne .l
    cmp byte [rdi], '_'
    jne .l
    inc rdi
.same:
.c:
    dec edx
    js .got
    mov al, [rdi + rdx]
    cmp al, [r12 + rdx]
    je .c
    jmp .l
.got:
    mov ecx, r8d
%ifdef OS_WINDOWS
    dec ecx                         ; coff ngitung bagiannya dari satu
%endif
    cmp ecx, [rbx + XO_NSEC]
    jae .l
    mov edi, ecx
    call xo_sec
    cmp dword [rax + XS_WHERE], 0
    je .l
    lea eax, [rdi + 1]
    mov edx, r9d
.r:
    ENDF
.none:
    call msg_reset
    call xo_quote
    lea rcx, [s_xo_none]
    call msg_addz
    mov ecx, r13d
    call msg_tok
    lea rsi, [s_quote]
    jmp xo_fail_tail

; semua kode luar yang kepake dibaca. abis ini xt_code sama xt_data udah ketauan
FUNC ext_load
    cmp dword [g_nxt], 0
    je .r
    mov ecx, [g_nxt]
    inc ecx
    shl ecx, 6
    call mem_alloc
    mov [g_xo], rax
    xor esi, esi
.f:
    cmp esi, dword [g_nfn]
    jae .place
    FNP rbx, esi
    inc esi
    mov eax, [rbx + FN_FLAG]
    and eax, FF_REAL | FF_USED
    cmp eax, FF_REAL | FF_USED
    jne .f
    mov eax, [rbx + FN_EXT]
    test eax, eax
    jz .f
    dec eax
    XTP rdi, eax
    mov ecx, [rdi + XT_FILE]
    call xa_kind
    cmp eax, TK_IDENT
    jne .file
    ; fungsi bawaan: tempatnya di cetakan runtime
    call bi_find
    shl eax, 4
    lea rcx, [bi_tab]
    mov eax, [rcx + rax + 8]
    mov [rdi + XT_VAL], eax
    jmp .f
.file:
    call xo_open
    mov [rdi + XT_OBJ], eax
    mov ecx, eax
    mov edx, [rdi + XT_NAME]
    call xo_find
    mov [rdi + XT_SEC], eax
    mov [rdi + XT_VAL], edx
    jmp .f
    ; tiap bagian dikasih tempat: yang ada isinya dulu, biar yang nol semua ga makan berkas
.place:
    mov edi, 1
.pass:
    xor esi, esi
.o:
    cmp esi, [g_nxo]
    jae .pass_n
    XOP rbx, esi
    inc esi
    mov eax, [rbx + XO_TOK]
    mov [xt_tok], eax
    xor r12d, r12d
.s:
    cmp r12d, [rbx + XO_NSEC]
    jae .o
    mov ecx, r12d
    inc r12d
    call xo_sec
    mov r13, rax
    mov eax, [r13 + XS_WHERE]
    test eax, eax
    jz .s
    ; yang nol semua selalu di belakang variabel
    cmp dword [r13 + XS_INIT], 0
    jne .has
    mov eax, 3
.has:
    cmp eax, edi
    jne .s
    lea rdx, [xt_code]
    cmp edi, 1
    je .grow
    lea rdx, [xt_data]
    mov dword [r13 + XS_WHERE], 2
.grow:
    mov eax, [rdx]
    mov ecx, [r13 + XS_ALIGN]
    dec ecx
    add eax, ecx
    not ecx
    and eax, ecx
    mov [r13 + XS_AT], eax
    mov ecx, [r13 + XS_LEN]
    cmp ecx, 0x20000000
    ja .big
    add eax, ecx
    cmp eax, 0x20000000
    ja .big
    mov [rdx], eax
    jmp .s
.pass_n:
    cmp edi, 2
    jne .next
    mov eax, [xt_data]
    mov [xt_ninit], eax
.next:
    inc edi
    cmp edi, 4
    jb .pass
    ; isi awal yang bisa berubah ikut nempel di belakang kodenya
    mov eax, [xt_code]
    add eax, 15
    and eax, -16
    mov [xt_init], eax
    mov ecx, [xt_ninit]
    add eax, ecx
    add eax, 63
    and eax, -64
    mov [xt_code], eax
.r:
    ENDF
.big:
    lea rsi, [s_xo_big]
    jmp xo_fail

; semua bagian disalin ke image di rcx, terus alamat-alamatnya diisi. xt_cva sama xt_dva udah pasti
FUNC ext_copy
    mov r14, rcx
    xor esi, esi
.o:
    cmp esi, [g_nxo]
    jae .r
    XOP rbx, esi
    inc esi
    mov eax, [rbx + XO_TOK]
    mov [xt_tok], eax
    xor r12d, r12d
.s:
    cmp r12d, [rbx + XO_NSEC]
    jae .o
    mov ecx, r12d
    inc r12d
    call xo_sec
    mov r13, rax
    cmp dword [r13 + XS_WHERE], 0
    je .s
    cmp dword [r13 + XS_INIT], 0
    je .s
    mov edi, [r13 + XS_AT]
    cmp dword [r13 + XS_WHERE], 1
    je .to
    add edi, [xt_init]
.to:
    add rdi, r14
    mov rcx, rdi
    mov edx, [r13 + XS_SRC]
    add rdx, [rbx + XO_PTR]
    mov r8d, [r13 + XS_LEN]
    call mem_copy
    mov rcx, r13
    mov rdx, rdi
    call ext_fix
    jmp .s
.r:
    ENDF

; alamat bagian nomor ecx berkas rbx -> eax
xs_va:
    call xo_sec
    mov ecx, [rax + XS_WHERE]
    cmp ecx, 1
    mov ecx, [rax + XS_AT]
    mov eax, [xt_cva]
    je .r
    mov eax, [xt_dva]
.r:
    add eax, ecx
    ret

; alamat di bagian rcx (salinannya di rdx) berkas rbx diisi semua
FUNC ext_fix, 32
    mov r13, rcx
    mov r14, rdx
    mov r12d, [r13 + XS_NREL]
    mov esi, [r13 + XS_REL]
    add rsi, [rbx + XO_PTR]
    ; alamat bagian ini
    mov eax, [xt_cva]
    cmp dword [r13 + XS_WHERE], 1
    je .base
    mov eax, [xt_dva]
.base:
    add eax, [r13 + XS_AT]
    mov [L(0)], eax
.l:
    dec r12d
    js .r
    ; tempatnya, jenisnya, nama yang ditunjuk, tambahannya
    mov dword [L(12)], 0
%ifdef OS_WINDOWS
    mov eax, [rsi]
    mov [L(4)], eax
    movzx eax, word [rsi + 8]
    mov [L(8)], eax
    mov ecx, [rsi + 4]
    add rsi, 10
%elifdef CPU_X86
    mov eax, [rsi]
    mov [L(4)], eax
    movzx eax, byte [rsi + 4]
    mov [L(8)], eax
    mov ecx, [rsi + 4]
    shr ecx, 8
    add rsi, 8
%else
    mov eax, [rsi]
    mov [L(4)], eax
    mov eax, [rsi + 8]
    mov [L(8)], eax
    mov eax, [rsi + 16]
    mov [L(12)], eax
    mov ecx, [rsi + 12]
    add rsi, 24
%endif
    mov [L(16)], ecx
    ; jenisnya dikenal?
    mov ecx, [L(8)]
    call ext_kind
    test eax, eax
    jz .l
    mov [L(20)], eax
    cmp eax, XR_BAD
    je .bad_kind
    mov eax, [L(4)]
    lea edx, [rax + 4]
    cmp edx, [r13 + XS_LEN]
    ja xo_wrong
    lea rdi, [r14 + rax]
    ; yang ditunjuk
    mov ecx, [L(16)]
    call xo_sym
    cmp r8d, 0
    je .missing
    cmp r8d, -1
    je .plain
    mov ecx, r8d
%ifdef OS_WINDOWS
    dec ecx
%endif
    cmp ecx, [rbx + XO_NSEC]
    jae .missing
    push rcx
    push rcx
    call xo_sec
    pop rcx
    pop rcx
    cmp dword [rax + XS_WHERE], 0
    je xo_wrong
    call xs_va
    add r9d, eax
.plain:
    ; r9d = alamatnya, rdi = tempat ngisinya, r8d = alamat tempat itu
    add r9d, [L(12)]
    mov r8d, [L(0)]
    add r8d, [L(4)]
    mov eax, [L(20)]
    call ext_put
    test eax, eax
    jnz .l
.bad_kind:
    call msg_reset
    call xo_quote
    lea rcx, [s_xo_rel1]
    call msg_addz
    mov ecx, [L(8)]
    call msg_addu
    lea rsi, [s_xo_rel2]
    jmp xo_fail_tail
.missing:
    mov rdi, rax
    mov esi, edx
    call msg_reset
    call xo_quote
    lea rcx, [s_xo_need1]
    call msg_addz
    mov rcx, rdi
    mov edx, esi
    call msg_add
    lea rsi, [s_xo_need2]
    jmp xo_fail_tail
.r:
    ENDF

; jenis pengisian di berkasnya (ecx) -> eax = XR_*
RODATA
xr_kinds:                           ; jenis di berkas, jenis kita
%ifdef OS_WINDOWS
%ifdef CPU_X64
    dw 0, XR_NONE, 1, XR_A64, 2, XR_A32, 3, XR_RVA, 4, XR_REL
    dw 5, XR_REL + 0x10, 6, XR_REL + 0x20, 7, XR_REL + 0x30, 8, XR_REL + 0x40, 9, XR_REL + 0x50
%elifdef CPU_X86
    dw 0, XR_NONE, 6, XR_A32, 7, XR_RVA, 0x14, XR_REL
%else
    dw 0, XR_NONE, 2, XR_RVA, 3, XR_B26, 4, XR_ADRP, 5, XR_ADR, 6, XR_LO12, 7, XR_LD12
    dw 0x0F, XR_B19, 0x10, XR_B14, 0x11, XR_REL
%endif
%else
%ifdef CPU_X64
    dw 0, XR_NONE, 1, XR_A64, 2, XR_REL, 4, XR_REL, 10, XR_A32, 11, XR_A32, 24, XR_REL64, 41, XR_GOT, 42, XR_GOT
%elifdef CPU_X86
    dw 0, XR_NONE, 1, XR_A32, 2, XR_REL, 4, XR_REL
%else
    dw 0, XR_NONE, 257, XR_A64, 258, XR_A32, 260, XR_REL64, 261, XR_REL, 274, XR_ADR, 275, XR_ADRP, 276, XR_ADRP
    dw 277, XR_LO12, 278, XR_LD12, 279, XR_B14, 280, XR_B19, 282, XR_B26, 283, XR_B26, 284, XR_LD12
    dw 285, XR_LD12, 286, XR_LD12, 299, XR_LD12, 311, XR_ADRP, 312, XR_GOT
%endif
%endif
    dw 0xFFFF
CODE_AFTER_RODATA
ext_kind:
    lea rdx, [xr_kinds]
.l:
    movzx eax, word [rdx]
    cmp eax, ecx
    je .got
    add rdx, 4
    cmp eax, 0xFFFF
    jne .l
    mov eax, XR_BAD
    ret
.got:
    movzx eax, word [rdx + 2]
    ret

; isi tempat rdi (alamatnya r8d) supaya nunjuk ke r9d, caranya eax -> eax = 0 kalo ga bisa
ext_put:
%ifndef CPU_ARM64
%ifdef XO_RELA
    cmp eax, XR_GOT
    jne .no_got
    ; mov reg, [tabel] jadi lea reg, [yang dituju]
    cmp byte [rdi - 2], 0x8B
    jne .no
    mov byte [rdi - 2], 0x8D
    mov eax, XR_REL
.no_got:
%endif
    mov ecx, eax
    and ecx, 15
    cmp ecx, XR_REL
    je .rel
    cmp ecx, XR_REL64
    je .rel64
    cmp ecx, XR_RVA
    jne .abs
    sub r9d, P_BASE
.abs:
%ifdef CPU_X64
    cmp ecx, XR_A64
    jne .low
    movsxd rax, r9d
%ifdef OS_WINDOWS
    add [rdi], rax
%else
    mov [rdi], rax
%endif
    jmp .ok
.low:
%endif
    ; elf x64 nyimpen tambahannya di daftar, yang lain di tempatnya
%ifdef XO_RELA
    mov [rdi], r9d
%else
    add [rdi], r9d
%endif
.ok:
    mov eax, 1
    ret
.rel:
    shr eax, 4
    sub r9d, r8d
    sub r9d, eax
%ifdef OS_WINDOWS
    sub r9d, 4
%endif
%ifdef XO_RELA
    mov [rdi], r9d
%else
    add [rdi], r9d
%endif
    jmp .ok
.rel64:
    sub r9d, r8d
%ifdef CPU_X64
    movsxd rax, r9d
    mov [rdi], rax
%endif
    jmp .ok
%ifdef XO_RELA
.no:
    xor eax, eax
    ret
%endif
%else
    ; alamat arm64 dihitung dari awal image
    mov ecx, [rdi]
    cmp eax, XR_REL
    je .rel
    cmp eax, XR_B26
    je .b26
    cmp eax, XR_B19
    je .b19
    cmp eax, XR_B14
    je .b14
    cmp eax, XR_ADR
    je .adr
    cmp eax, XR_ADRP
    je .adrp
    cmp eax, XR_LO12
    je .lo12
    cmp eax, XR_LD12
    je .ld12
%ifdef OS_WINDOWS
    cmp eax, XR_RVA
    jne .no
    add r9d, ecx
    mov [rdi], r9d
    jmp .ok
%else
    cmp eax, XR_REL64
    je .rel64
    cmp eax, XR_GOT
    je .got
    cmp eax, XR_RVA
    je .no
    add r9d, P_BASE
    mov [rdi], r9d
    cmp eax, XR_A64
    jne .ok
    mov dword [rdi + 4], 0
    jmp .ok
.rel64:
    sub r9d, r8d
    movsxd rax, r9d
    mov [rdi], rax
    jmp .ok
%endif
.no:
    xor eax, eax
    ret
.rel:
    sub r9d, r8d
%ifdef OS_WINDOWS
    lea r9d, [r9 + rcx - 4]
%endif
    mov [rdi], r9d
.ok:
    mov eax, 1
    ret
.b26:
    sub r9d, r8d
    sar r9d, 2
%ifdef OS_WINDOWS
    add r9d, ecx
%endif
    and r9d, 0x3FFFFFF
    and ecx, 0xFC000000
    or ecx, r9d
    jmp .put
.b19:
    sub r9d, r8d
    sar r9d, 2
    and r9d, 0x7FFFF
    shl r9d, 5
    and ecx, 0xFF00001F
    or ecx, r9d
    jmp .put
.b14:
    sub r9d, r8d
    sar r9d, 2
    and r9d, 0x3FFF
    shl r9d, 5
    and ecx, 0xFFF8001F
    or ecx, r9d
    jmp .put
.adrp:
%ifdef OS_WINDOWS
    call .in_place
    add r9d, eax
%endif
    shr r9d, 12
    shr r8d, 12
    sub r9d, r8d
    jmp .adr_put
.adr:
%ifdef OS_WINDOWS
    call .in_place
    add r9d, eax
%endif
    sub r9d, r8d
.adr_put:
    mov eax, r9d
    and eax, 3
    shl eax, 29
    sar r9d, 2
    and r9d, 0x7FFFF
    shl r9d, 5
    and ecx, 0x9F00001F
    or ecx, eax
    or ecx, r9d
    jmp .put
    ; angka yang udah ada di instruksi adr / adrp ecx -> eax
.in_place:
    mov eax, ecx
    shl eax, 8
    sar eax, 11
    and eax, -4
    mov edx, ecx
    shr edx, 29
    and edx, 3
    or eax, edx
    ret
%ifdef OS_LINUX
    ; ldr x, [x, tabel] jadi add x, x, yang dituju
.got:
    and ecx, 0x3FF
    or ecx, 0x91000000
%endif
.lo12:
    xor edx, edx
    jmp .lo_go
.ld12:
    ; ukurannya ada di instruksinya: 2 bit teratas, kecuali yang 16 byte
    mov edx, ecx
    shr edx, 30
    mov eax, ecx
    and eax, 0xFF800000
    cmp eax, 0x3D800000
    jne .lo_go
    mov edx, 4
.lo_go:
%ifdef OS_WINDOWS
    mov eax, ecx
    shr eax, 10
    and eax, 4095
    push rcx
    mov ecx, edx
    shl eax, cl
    pop rcx
    add r9d, eax
%endif
    and r9d, 4095
    push rcx
    mov ecx, edx
    shr r9d, cl
    pop rcx
    shl r9d, 10
    and ecx, 0xFFC003FF
    or ecx, r9d
.put:
    mov [rdi], ecx
    jmp .ok
%endif

; alamat fungsi sambungan rcx -> eax
xt_va:
    push rbx
    push rsi
    mov rsi, rcx
    XOP rbx, [rsi + XT_OBJ]
    mov ecx, [rsi + XT_SEC]
    dec ecx
    call xs_va
    add eax, [rsi + XT_VAL]
    pop rsi
    pop rbx
    ret

%ifdef OS_WINDOWS
; program yang make rt/net.asm: daftar importnya yang di sana
FUNC net_finish
    cmp dword [g_net], 0
    je .r
    mov rbx, [g_image]
    ; sebelum nunggu input lewat fl_rest dulu
    mov eax, fl_rest - p_refill
%ifdef CPU_ARM64
    sub eax, P_CALL
    sar eax, 2
    or eax, 0x94000000
    HPUT p_refill + P_CALL, eax
%else
    sub eax, P_CALL + 5
    HPUT p_refill + P_CALL + 1, eax
%endif
    test dword [g_net], 1
    jnz .net
    ; cuma file
    mov eax, PRVA(fl_imp)
    HPUT tp_imports, eax
    mov eax, fl_imp_end - fl_imp
    HPUT tp_imports + 4, eax
    mov eax, fl_iat_end - p_iat
    HPUT tp_iat + 4, eax
    jmp .r
.net:
    mov eax, PRVA(nw_dir)
    HPUT tp_imports, eax
    mov eax, nw_dir_end - nw_dir
    HPUT tp_imports + 4, eax
    mov eax, nw_iat_end - p_iat
    HPUT tp_iat + 4, eax
    test dword [g_net], 2
    jnz .r
    ; ga ada socketnya: ws2_32 ga usah ikut dimuat
    mov rcx, rbx
    add rcx, nw_dir_w - tp_start
    mov edx, 20
    call mem_zero
.r:
    ENDF
%endif

; tempat buat kode luar di belakang variabel program
ext_room:
    cmp dword [g_nxo], 0
    je .r
    mov eax, [data_len]
    add eax, 63
    and eax, -64
    mov [xt_dva], eax
    add eax, [xt_data]
    add eax, 63
    and eax, -64
    mov [data_len], eax
.r:
    ret
