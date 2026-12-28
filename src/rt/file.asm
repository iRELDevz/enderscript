; baca sama tulis file: badan fungsi bawaan readfile() writefile() addfile() filesize() deletefile() renamefile()
; makefolder(). cara dipanggilnya sama kayak rt/net.asm: modalnya di nw_arg, tiap modal 8 byte, teks makan dua
; (alamat, panjang), hasilnya eax. semua register boleh rusak.
;
; berkas yang barusan dibuka dibiarin kebuka, jadi nambah atau baca sedikit-sedikit di loop ga buka tutup terus.
; umurnya paling lama FL_KEEP milidetik sejak dibuka, biar ketauan kalo program lain ngeganti berkasnya

%ifdef CPU_X86
%define PN 4
%else
%define PN 8
%endif
%define PNS(x) PST(S_NET + (x))
nw_arg   equ PNS(0)
%define FL_KEEP 100
%define FL_NAME 512             ; nama yang lebih panjang ga dibiarin kebuka
%define FL_PATH 8000
fl_h     equ PNS(0x100)
fl_mode  equ PNS(0x108)         ; lagi kebuka buat apa: 0 = ga ada, 1 = baca, 2 = nambah, 3 = nulis di tengah,
fl_want  equ PNS(0x10C)         ; 4 = nulis dari awal
fl_now   equ PNS(0x110)
fl_at    equ PNS(0x114)         ; dibukanya kapan
fl_nlen  equ PNS(0x118)
fl_n     equ PNS(0x120)
fl_left  equ PNS(0x128)
fl_off   equ PNS(0x130)
fl_src   equ PNS(0x138)
fl_ov    equ PNS(0x140)
fl_ts    equ PNS(0x160)
fl_more  equ PNS(0x170)         ; sisa yang belum kebagian di p_buf, -1 = bacanya udah pindah ke fl_big
%define S_BIG S_NET + 0x178         ; tempat isi berkas yang panjang, 0 = belum dibikin
fl_big   equ PST(S_BIG)
fl_name  equ PNS(0x180)

%ifdef OS_WINDOWS
%macro PN_CALLS 1-*
%rep %0
%ifdef CPU_X86
iatp_%1 equ PVA(pr_%1)
%else
%define iatp_%1 pr_%1
%endif
%rotate 1
%endrep
%endmacro
%macro FL_K32 1
    %1 MultiByteToWideChar, CreateFileW, CloseHandle, GetFileSizeEx, GetLastError, DeleteFileW, MoveFileExW, CreateDirectoryW, GetFileAttributesW, GetTickCount
%endmacro
    FL_K32 PN_CALLS
%else
%ifdef CPU_X64
%define NR_pread64 17
%define NR_pwrite64 18
%define NR_renameat 264
%define FL_LARGE 0
%elifdef CPU_ARM64
%define NR_pread64 67
%define NR_pwrite64 68
%define NR_renameat 38
%define FL_LARGE 0
%else
%define NR_pread64 180
%define NR_pwrite64 181
%define NR_renameat 302
%define FL_LARGE 0x8000
%endif
%ifdef CPU_X64
%define NR_clock_gettime 228
%elifdef CPU_ARM64
%define NR_clock_gettime 113
%else
%define NR_clock_gettime 265
%endif
%endif

%macro PNF 1                    ; stacknya jadi rata 16, sama ada tempat buat modal os-nya
%1:
    sub rsp, 88
%endmacro
%macro PNR 0
    add rsp, 88
    ret
%endmacro

; nama berkas rsi sepanjang ecx -> nama buat OS di rdi. eax = 0 kalo ga bisa dipake
PNF fl_path
    test rsi, rsi
    jz .no
    test ecx, ecx
    jz .no
    cmp ecx, FL_PATH
    ja .no
    mov ebx, ecx
%ifdef OS_WINDOWS
    ; nol di tengahnya bikin namanya kepotong
    xor edx, edx
.z:
    movzx eax, byte [rsi + rdx]
    test eax, eax
    jz .no
    inc edx
    cmp edx, ebx
    jb .z
    WIN MultiByteToWideChar, 65001, 8, rsi, rbx, rdi, FL_PATH
    test eax, eax
    jz .no
    lea rdi, [rdi + rax * 2]
    xor eax, eax
    mov [rdi], ax
%else
.c:
    mov al, [rsi]
    mov [rdi], al
    movzx eax, al
    test eax, eax
    jz .no
    inc rsi
    inc rdi
    dec ebx
    jnz .c
    mov byte [rdi], 0
%endif
    mov eax, 1
    PNR
.no:
    xor eax, eax
    PNR

; nama di modal pertama -> p_buf
fl_first:
    mov rsi, [nw_arg]
    mov ecx, [nw_arg + 8]
    lea rdi, [p_buf]
    jmp fl_path

PNF fl_shut
    cmp dword [fl_mode], 0
    je .r
    mov dword [fl_mode], 0
%ifdef OS_WINDOWS
    WIN CloseHandle, [fl_h]
%else
    SYS close, [fl_h]
%endif
.r:
    PNR

%ifdef OS_WINDOWS
; dipanggil gantinya p_flush sebelum nunggu input (net_finish). di windows berkas yang kebuka bisa bikin program
; lain ga boleh ngebuka, jadi jangan ditahan selama nunggu
fl_rest:
    cmp dword [fl_mode], 0
    je p_flush
    OS_SAVE
    call fl_shut
    OS_LOAD
    jmp p_flush
%endif

; berkas di modal pertama dibuka buat ecx (lihat fl_mode) -> eax = 0 kalo gagal
PNF fl_open
    mov [fl_want], ecx
%ifdef OS_WINDOWS
    WIN GetTickCount
%else
    SYS clock_gettime, 6, &[fl_ts]  ; kira-kira milidetik, cukup
    mov eax, [fl_ts + PN]
    shr eax, 20
    mov ecx, [fl_ts]
    shl ecx, 10
    add eax, ecx
%endif
    mov [fl_now], eax
    mov ecx, [fl_mode]
    cmp ecx, [fl_want]
    jne .new
    sub eax, [fl_at]
    cmp eax, FL_KEEP
    ja .new
    mov ecx, [nw_arg + 8]
    cmp ecx, [fl_nlen]
    jne .new
    mov rsi, [nw_arg]
    lea rdi, [fl_name]
.same:
    movzx eax, byte [rsi]
    movzx edx, byte [rdi]
    cmp eax, edx
    jne .new
    inc rsi
    inc rdi
    dec ecx
    jnz .same
    mov eax, 1
    PNR
.new:
    call fl_shut
    call fl_first
    test eax, eax
    jz .no
%ifdef OS_WINDOWS
    ; FILE_APPEND_DATA doang: nulisnya selalu di ujung
    mov eax, [fl_want]
    mov ebx, 0x80000000
    mov esi, 3
    cmp eax, 1
    je .go
    mov esi, 4
    mov ebx, 0x100004
    cmp eax, 2
    je .go
    mov ebx, 0x40000000
    cmp eax, 3
    je .go
    mov esi, 2
.go:
    WIN CreateFileW, &[p_buf], rbx, 7, 0, rsi, 0x80, 0
    cmp rax, -1
    je .no
%else
    mov eax, [fl_want]
    mov ebx, 0x80000 | FL_LARGE
    cmp eax, 1
    je .go
    mov ebx, 0x80441 | FL_LARGE
    cmp eax, 2
    je .go
    mov ebx, 0x80041 | FL_LARGE
    cmp eax, 3
    je .go
    mov ebx, 0x80241 | FL_LARGE
.go:
    SYS openat, -100, &[p_buf], rbx, 0x1B6
    cmp eax, 0
    jl .no
%endif
    mov [fl_h], rax
    mov eax, [fl_want]
    mov [fl_mode], eax
    mov eax, [fl_now]
    mov [fl_at], eax
    mov dword [fl_nlen], 0
    mov ecx, [nw_arg + 8]
    cmp ecx, FL_NAME
    ja .yes
    mov [fl_nlen], ecx
    mov rsi, [nw_arg]
    lea rdi, [fl_name]
.keep:
    mov al, [rsi]
    mov [rdi], al
    inc rsi
    inc rdi
    dec ecx
    jnz .keep
.yes:
    mov eax, 1
    PNR
.no:
    xor eax, eax
    PNR

; eax byte barusan kelar
fl_step:
    mov ecx, [fl_off]
    add ecx, eax
    mov [fl_off], ecx
    mov ecx, [fl_left]
    sub ecx, eax
    mov [fl_left], ecx
    mov ecx, eax
    add rcx, [fl_src]
    mov [fl_src], rcx
    ret

; tempatnya fl_off -> fl_ov
%ifdef OS_WINDOWS
fl_place:
    mov eax, [fl_off]
    mov [fl_ov + 2 * PN], eax
    xor eax, eax
    mov [fl_ov + 2 * PN + 4], eax
    mov [fl_n], eax
    ret
%endif

; readfile(name, start, size) -> isinya di p_buf. null = ga bisa dibaca. tanpa size dibaca sampai habis, dan kalo
; ga muat di satu teks hasilnya null juga, biar ga ada yang ngira isinya cuma segitu
PNF fl_read
    mov ecx, 1
    call fl_open
    test eax, eax
    jz .null
    mov eax, [nw_arg + 16]
    cmp eax, 1
    jl .null
    dec eax
    mov [fl_off], eax
    mov edx, [nw_arg + 24]
    cmp edx, 0
    jl .all
    cmp edx, TX_MAX
    jle .size
    mov edx, TX_MAX
    jmp .size
.all:
    mov edx, TX_MAX + 1
.size:
    lea rax, [p_buf]
    mov [fl_src], rax
    mov eax, edx
    cmp edx, 65535
    jbe .first
    mov edx, 65535
.first:
    mov [fl_left], edx
    sub eax, edx
    mov [fl_more], eax
.l:
    cmp dword [fl_left], 0
    jne .go
    mov eax, [fl_more]
    cmp eax, 0
    jle .done
    mov [fl_left], eax
    mov dword [fl_more], -1
    call fl_wide
    test eax, eax
    jz .null
.go:
%ifdef OS_WINDOWS
    call fl_place
    WIN ReadFile, [fl_h], [fl_src], [fl_left], &[fl_n], &[fl_ov]
    test eax, eax
    jnz .got
    WIN GetLastError
    cmp eax, 38                     ; udah di ujung
    jne .null
.got:
    mov eax, [fl_n]
%else
    SYS pread64, [fl_h], [fl_src], [fl_left], [fl_off], 0
    cmp eax, 0
    jl .null
%endif
    test eax, eax
    jz .done
    call fl_step
    jmp .l
.done:
    mov rax, [fl_src]
    lea rcx, [p_buf]
    cmp dword [fl_more], 0
    jge .near
    mov rcx, [fl_big]
.near:
    sub rax, rcx
    cmp eax, TX_MAX
    ja .null
    PNR
.null:
    mov eax, -1
    PNR

; 65535 byte pertamanya disalin dari p_buf ke fl_big, lanjutannya langsung ke situ. eax = 0 kalo memorinya abis
PNF fl_wide
    mov rax, [fl_big]
    test rax, rax
    jnz .has
%ifdef OS_WINDOWS
    WIN VirtualAlloc, 0, TX_MAX + 64, 0x3000, 4
    test rax, rax
    jz .no
%else
    SYS mmap, 0, TX_MAX + 64, 3, 0x22, -1, 0
    cmp rax, -4096
    ja .no
%endif
    mov [fl_big], rax
.has:
    mov rdx, rax
    add rax, 65535
    mov [fl_src], rax
    lea rcx, [p_buf]
    mov eax, 65536 / 64
.c:
    COPY64 rdx, rcx
    add rdx, 64
    add rcx, 64
    dec eax
    jnz .c
    mov eax, 1
    PNR
.no:
    xor eax, eax
    PNR

; isi di modal kedua ditulis semua -> eax = 0 kalo gagal
PNF fl_put
    mov rax, [nw_arg + 16]
    mov [fl_src], rax
    mov eax, [nw_arg + 24]
    mov [fl_left], eax
.l:
    cmp dword [fl_left], 0
    je .yes
%ifdef OS_WINDOWS
    call fl_place
    xor ebx, ebx
    cmp dword [fl_mode], 3
    jne .w
    lea rbx, [fl_ov]
.w:
    WIN WriteFile, [fl_h], [fl_src], [fl_left], &[fl_n], rbx
    test eax, eax
    jz .no
    mov eax, [fl_n]
%else
    cmp dword [fl_mode], 3
    je .at
    SYS write, [fl_h], [fl_src], [fl_left]
    jmp .sent
.at:
    SYS pwrite64, [fl_h], [fl_src], [fl_left], [fl_off], 0
.sent:
    cmp eax, -4
    je .l
%endif
    cmp eax, 1
    jl .no
    call fl_step
    jmp .l
.yes:
    mov eax, 1
    PNR
.no:
    xor eax, eax
    PNR

; writefile(name, data, start)
PNF fl_write
    mov ecx, 4
    mov eax, [nw_arg + 32]
    cmp eax, -1
    je .open
    mov ecx, 3
    cmp eax, 1
    jl .no
.open:
    call fl_open
    test eax, eax
    jz .no
    mov eax, [nw_arg + 32]
    dec eax
    mov [fl_off], eax
    call fl_put
    cmp dword [fl_mode], 4
    jne .r
    mov [fl_n], eax
    call fl_shut
    mov eax, [fl_n]
.r:
    PNR
.no:
    xor eax, eax
    PNR

; addfile(name, data)
PNF fl_add
    mov ecx, 2
    call fl_open
    test eax, eax
    jz .r
    call fl_put
.r:
    PNR

; filesize(name) -> eax = -1 kalo ga bisa dibuka
PNF fl_size
    mov ecx, 1
    call fl_open
    test eax, eax
    jz .no
%ifdef OS_WINDOWS
    WIN GetFileSizeEx, [fl_h], &[fl_ts]
    test eax, eax
    jz .no
    cmp dword [fl_ts + 4], 0
    jne .big
    mov eax, [fl_ts]
    cmp eax, 0
    jl .big
%else
    SYS pread64, [fl_h], [nw_arg], 0, 0, 0
    cmp eax, 0                      ; folder juga bisa dibuka, tapi ga bisa dibaca
    jl .no
    SYS lseek, [fl_h], 0, 2
%ifdef CPU_X86
    cmp eax, -75                    ; ga muat di 32 bit
    je .big
%endif
    cmp rax, 0
    jl .no
    mov rcx, rax
    shr rcx, 31
    test rcx, rcx
    jnz .big
%endif
    PNR
.big:
    mov eax, 0x7FFFFFFF
    PNR
.no:
    mov eax, -1
    PNR

; deletefile(name)
PNF fl_del
    call fl_shut
    call fl_first
    test eax, eax
    jz .r
%ifdef OS_WINDOWS
    WIN DeleteFileW, &[p_buf]
    test eax, eax
    jz .r
%else
    SYS unlinkat, -100, &[p_buf], 0
    test eax, eax
    jnz fl_no
%endif
    mov eax, 1
.r:
    PNR
fl_no:
    xor eax, eax
    PNR

; renamefile(name, new). yang udah ada di nama barunya ketimpa
PNF fl_ren
    call fl_shut
    call fl_first
    test eax, eax
    jz .r
    mov rsi, [nw_arg + 16]
    mov ecx, [nw_arg + 24]
    lea rdi, [p_buf + 0x8000]
    call fl_path
    test eax, eax
    jz .r
%ifdef OS_WINDOWS
    WIN MoveFileExW, &[p_buf], &[p_buf + 0x8000], 3
    test eax, eax
    jz .r
%else
    ; di x64 modal kedua masuk ke rsi duluan, jadi nama barunya jangan ditaruh di situ
    lea rsi, [p_buf]
    lea rbx, [p_buf + 0x8000]
    SYS renameat, -100, rsi, -100, rbx
    test eax, eax
    jnz fl_no
%endif
    mov eax, 1
.r:
    PNR

; makefolder(name) -> folder yang udah ada juga boleh
PNF fl_dir
    call fl_first
    test eax, eax
    jz .r
%ifdef OS_WINDOWS
    WIN CreateDirectoryW, &[p_buf], 0
    test eax, eax
    jnz .yes
    WIN GetFileAttributesW, &[p_buf]
    cmp eax, -1
    je fl_no
    and eax, 0x10
    jz fl_no
%else
    ; ujung namanya di rdi
    mov eax, '/.'
    mov [rdi], eax
    mov byte [rdi], 0
    mov [fl_src], rdi
    SYS mkdirat, -100, &[p_buf], 0x1FF
    test eax, eax
    jz .yes
    mov rdi, [fl_src]
    mov byte [rdi], '/'
    SYS faccessat, -100, &[p_buf], 0
    test eax, eax
    jnz fl_no
%endif
.yes:
    mov eax, 1
.r:
    PNR

%ifdef OS_WINDOWS
; import tambahannya: tabelnya sendiri, daftar dllnya sekalian yang di program.asm. dua tempat terakhir buat
; punya par.asm (par_finish)
%macro PN_WORD 1
%ifdef CPU_X86
    dd %1
%else
    dq %1
%endif
%endmacro
%macro PN_ILT 1-*
%rep %0
    PN_WORD PRVA(p_imp_%1)
%rotate 1
%endrep
    PN_WORD 0
%endmacro
%macro PN_IAT 1-*
%rep %0
pr_%1:
    PN_WORD PRVA(p_imp_%1)
%rotate 1
%endrep
    PN_WORD 0
%endmacro
%macro PN_NAME 1-*
%rep %0
    align 2, db 0
p_imp_%1: dw 0
    db %str(%1), 0
%rotate 1
%endrep
%endmacro
    align 8, db 0
fl_iat:
    FL_K32 PN_IAT
fl_iat_end:
fl_ilt:
    FL_K32 PN_ILT
fl_imp:
    dd PRVA(p_ilt), 0, 0, PRVA(p_dll), PRVA(p_iat)
    dd PRVA(fl_ilt), 0, 0, PRVA(p_dll), PRVA(fl_iat)
fl_imp_par:
    dd 0, 0, 0, 0, 0
    dd 0, 0, 0, 0, 0
fl_imp_end:
    FL_K32 PN_NAME
%endif
