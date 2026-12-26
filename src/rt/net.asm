; socket, waktu, sama tidur: badan fungsi bawaan udp() tcp() accept() connect() recv() send() sender() close()
; time() sleep(). cuma ikut di program yang make, dan kalo ikut semua bagian runtime di depannya ikut juga,
; jadi alamatnya ga pernah geser. dipanggil lewat c_ext (emit/): modalnya udah ada di nw_arg, tiap modal 8
; byte, teks makan dua (alamat, panjang). hasilnya eax. kalo hasilnya teks: isinya di p_buf, eax = panjangnya
; atau minus kalo null. semua register boleh rusak.
;
; semua socketnya ga pernah macet sendiri, nunggunya selalu lewat nw_wait

%ifdef CPU_X86
%define PN 4
%else
%define PN 8
%endif
%define PNS(x) PST(S_NET + (x))
nw_arg   equ PNS(0)
nw_s     equ PNS(64)            ; socket yang lagi dikerjain
nw_kind  equ PNS(72)            ; 1 = tcp, 2 = udp
nw_t0    equ PNS(80)
nw_val   equ PNS(88)
nw_len   equ PNS(96)
nw_ms    equ PNS(104)
nw_w     equ PNS(112)
nw_sa    equ PNS(120)           ; alamat yang lagi dipake (16 byte)
nw_from  equ PNS(136)           ; alamat pengirim terakhir
nw_tv    equ PNS(152)
nw_fd    equ PNS(168)
nw_fe    equ PNS(184)
nw_sap   equ PNS(200)
nw_sal   equ PNS(208)

%ifdef OS_WINDOWS
%define SO_LEVEL 0xFFFF
%define SO_RBUF  0x1002
%define SO_WBUF  0x1001
%define SO_ERR   0x1007
%else
%define SO_LEVEL 1
%define SO_REUSE 2
%define SO_RBUF  8
%define SO_WBUF  7
%define SO_ERR   4
%ifdef CPU_X64
%define NR_socket 41
%define NR_connect 42
%define NR_sendto 44
%define NR_recvfrom 45
%define NR_bind 49
%define NR_listen 50
%define NR_setsockopt 54
%define NR_getsockopt 55
%define NR_ppoll 271
%define NR_accept4 288
%define NR_nanosleep 35
%define NR_clock_gettime 228
%elifdef CPU_ARM64
%define NR_socket 198
%define NR_connect 203
%define NR_sendto 206
%define NR_recvfrom 207
%define NR_bind 200
%define NR_listen 201
%define NR_setsockopt 208
%define NR_getsockopt 209
%define NR_ppoll 73
%define NR_accept4 242
%define NR_nanosleep 101
%define NR_clock_gettime 113
%else
%define NR_socket 359
%define NR_connect 362
%define NR_sendto 369
%define NR_recvfrom 371
%define NR_bind 361
%define NR_listen 363
%define NR_setsockopt 366
%define NR_getsockopt 365
%define NR_ppoll 309
%define NR_accept4 364
%define NR_nanosleep 162
%define NR_clock_gettime 265
%endif
%endif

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
    PN_CALLS Sleep, timeBeginPeriod, timeGetTime, WSAStartup, WSAGetLastError, WSAIoctl, socket, bind, listen, accept, connect, recvfrom, sendto, select, ioctlsocket, setsockopt, getsockopt, closesocket
%endif

%macro PNF 1                    ; stacknya jadi rata 16, sama ada tempat buat modal os-nya
%1:
    sub rsp, 88
%endmacro
%macro PNR 0
    add rsp, 88
    ret
%endmacro

; awal program: jamnya mulai dari nol
PNF nw_start
%ifdef OS_WINDOWS
    WIN timeBeginPeriod, 1          ; biar nunggunya pas, bukan kelipatan 16 milidetik
%endif
    call nw_clock
    mov [nw_t0], eax
    PNR
%ifdef OS_WINDOWS
; awal program yang make socket
PNF nw_up
    WIN WSAStartup, 0x202, &[p_buf]
    PNR
%endif

; milidetik sejak kapan tau -> eax
PNF nw_clock
%ifdef OS_WINDOWS
    WIN timeGetTime
%else
    SYS clock_gettime, 1, &[nw_tv]
    mov eax, [nw_tv + PN]
    mov ecx, 1000000
    xor edx, edx
    div ecx
    mov ecx, [nw_tv]
    imul ecx, ecx, 1000
    add eax, ecx
%endif
    PNR

PNF nw_time
    call nw_clock
    sub eax, [nw_t0]
    PNR

PNF nw_sleep
    call p_flush
    mov eax, [nw_arg]
    cmp eax, 0
    jge .go
    xor eax, eax
.go:
%ifdef OS_WINDOWS
    mov rbx, rax
    WIN Sleep, rbx
%else
    call nw_span
    SYS nanosleep, &[nw_tv], 0
%endif
    xor eax, eax
    PNR

; eax milidetik -> nw_tv
nw_span:
    xor edx, edx
    mov ecx, 1000
    div ecx
%ifdef OS_WINDOWS
    imul edx, edx, 1000
    mov [nw_tv], eax
    mov [nw_tv + 4], edx
%else
    imul edx, edx, 1000000
    mov [nw_tv], rax
    mov [nw_tv + PN], rdx
%endif
    ret

; nunggu socket nw_s paling lama ecx milidetik (minus = selamanya) sampai bisa dibaca (edx = 0) atau ditulis
; (edx = 1) -> eax = 0 kalo waktunya abis
PNF nw_wait
    mov [nw_ms], ecx
    mov [nw_w], edx
    call p_flush
    xor ebx, ebx
    mov eax, [nw_ms]
    cmp eax, 0
    jl .go
    call nw_span
    lea rbx, [nw_tv]
.go:
%ifdef OS_WINDOWS
    mov eax, 1
    mov [nw_fd], eax
    mov [nw_fe], eax
    mov rax, [nw_s]
    mov [nw_fd + PN], rax
    mov [nw_fe + PN], rax
    cmp dword [nw_w], 0
    jne .write
    WIN select, 0, &[nw_fd], 0, 0, rbx
    PNR
.write:
    WIN select, 0, 0, &[nw_fd], &[nw_fe], rbx
%else
    mov eax, [nw_s]
    mov [nw_fd], eax
    mov eax, 1
    cmp dword [nw_w], 0
    je .ev
    mov eax, 4
.ev:
    mov [nw_fd + 4], eax
    SYS ppoll, &[nw_fd], 1, rbx, 0, 8
    cmp eax, -4                     ; keganggu sinyal
    je .go
%endif
    PNR

%ifdef OS_WINDOWS
; kenapa barusan gagal? z = belum ada apa-apa
nw_again:
    sub rsp, 88
    WIN WSAGetLastError
    add rsp, 88
    cmp eax, 10035
    ret
%endif

; socket baru jenis nw_kind -> nw_s, eax = 0 kalo gagal
PNF nw_new
%ifdef OS_WINDOWS
    mov ebx, [nw_kind]
    WIN socket, 2, rbx, 0
    cmp eax, -1
    je .no
    mov [nw_s], rax
    call nw_loose
%else
    mov ebx, [nw_kind]
    or ebx, 0x80800                 ; ga ikut ke program lain, ga pernah macet
    SYS socket, 2, rbx, 0
    cmp eax, 0
    jl .no
    mov [nw_s], rax
%endif
    cmp dword [nw_kind], 2
    jne .yes
    ; paketnya bisa dateng barengan banyak: antriannya digedein
    mov ebx, SO_RBUF
    mov ecx, 0x400000
    call nw_opt
    mov ebx, SO_WBUF
    mov ecx, 0x100000
    call nw_opt
%ifdef OS_WINDOWS
    ; tujuan yang udah ga ada jangan bikin recv berikutnya gagal
    mov dword [nw_val], 0
    mov rbx, [nw_s]
    WIN WSAIoctl, rbx, 0x9800000C, &[nw_val], 4, 0, 0, &[nw_len], 0, 0
%endif
.yes:
    mov eax, 1
    PNR
.no:
    xor eax, eax
    PNR
%ifdef OS_WINDOWS
; nw_s ga pernah macet
PNF nw_loose
    mov dword [nw_val], 1
    mov rbx, [nw_s]
    WIN ioctlsocket, rbx, 0x8004667E, &[nw_val]
    PNR
%endif
; setelan socket ebx diisi ecx
PNF nw_opt
    mov [nw_val], ecx
    mov esi, ebx
    mov ebx, SO_LEVEL
; ebx = golongannya
.set:
%ifdef OS_WINDOWS
    mov rdi, [nw_s]
    WIN setsockopt, rdi, rbx, rsi, &[nw_val], 4
%else
    mov ecx, esi
    SYS setsockopt, [nw_s], rbx, rcx, &[nw_val], 4
%endif
    PNR
; kiriman tcp yang kecil jangan ditahan dulu
PNF nw_quick
    mov dword [nw_val], 1
    mov esi, 1
    mov ebx, 6
    jmp nw_opt.set

PNF nw_drop
%ifdef OS_WINDOWS
    mov rbx, [nw_s]
    WIN closesocket, rbx
%else
    SYS close, [nw_s]
%endif
    xor eax, eax
    PNR
PNF nw_close
    mov eax, [nw_arg]
    mov [nw_s], rax
    call nw_drop
    PNR

; udp(port), tcp(port) -> eax = socketnya, 0 kalo gagal
nw_udp:
    mov dword [nw_kind], 2
    jmp nw_open
nw_tcp:
    mov dword [nw_kind], 1
PNF nw_open
    mov eax, [nw_arg]
    cmp eax, 65535
    ja .no
    call nw_new
    test eax, eax
    jz .no
%ifdef OS_LINUX
    cmp dword [nw_kind], 1
    jne .bind
    mov ebx, SO_REUSE               ; biar bisa langsung dijalanin lagi
    mov ecx, 1
    call nw_opt
.bind:
%endif
    mov eax, [nw_arg]
    xor edx, edx
    call nw_fill
%ifdef OS_WINDOWS
    mov rbx, [nw_s]
    WIN bind, rbx, &[nw_sa], 16
%else
    SYS bind, [nw_s], &[nw_sa], 16
%endif
    test eax, eax
    jnz .bad
    cmp dword [nw_kind], 1
    jne .yes
%ifdef OS_WINDOWS
    mov rbx, [nw_s]
    WIN listen, rbx, 128
%else
    SYS listen, [nw_s], 128
%endif
    test eax, eax
    jnz .bad
.yes:
    mov eax, [nw_s]
    PNR
.bad:
    call nw_drop
.no:
    xor eax, eax
    PNR

; port eax, ip edx (urutan byte jaringan) -> nw_sa
nw_fill:
    mov ecx, eax
    shr ecx, 8
    and eax, 255
    shl eax, 8
    or eax, ecx
    shl eax, 16
    or eax, 2
    mov [nw_sa], eax
    mov [nw_sa + 4], edx
    xor eax, eax
    mov [nw_sa + 8], eax
    mov [nw_sa + 12], eax
    ret

; teks rsi sepanjang ecx, isinya "ip:port" -> nw_sa. eax = 0 kalo bukan
nw_parse:
    xor ebx, ebx                    ; ip-nya
    xor edi, edi                    ; titiknya udah berapa
    cmp ecx, 10
    jb .part
    cmp dword [rsi], 'loca'
    jne .part
    cmp dword [rsi + 4], 'lhos'
    jne .part
    cmp byte [rsi + 8], 't'
    jne .part
    add rsi, 9
    sub ecx, 9
    mov ebx, 0x0100007F
    mov edi, 3
    jmp .colon
.part:
    call .num
    test eax, eax
    jz .no
    cmp edx, 255
    ja .no
    shr ebx, 8
    shl edx, 24
    or ebx, edx
    cmp edi, 3
    je .colon
    inc edi
    dec ecx
    js .no
    mov al, [rsi]
    inc rsi
    cmp al, '.'
    je .part
    jmp .no
.colon:
    dec ecx
    js .no
    mov al, [rsi]
    inc rsi
    cmp al, ':'
    jne .no
    call .num
    test eax, eax
    jz .no
    test ecx, ecx
    jnz .no
    cmp edx, 65535
    ja .no
    mov eax, edx
    mov edx, ebx
    call nw_fill
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret
; angka paling banyak 5 digit di rsi -> edx, eax = banyak digitnya, 0 kalo ga ada
.num:
    push rbx
    xor edx, edx
    xor ebx, ebx
.digit:
    test ecx, ecx
    jz .end
    movzx eax, byte [rsi]
    sub eax, '0'
    cmp eax, 9
    ja .end
    cmp ebx, 5
    jae .end
    lea edx, [rdx + rdx * 4]
    lea edx, [rax + rdx * 2]
    inc rsi
    dec ecx
    inc ebx
    jmp .digit
.end:
    mov eax, ebx
    pop rbx
    ret

; alamat di nw_sa dicatet jadi pengirim terakhir, kalo ada
nw_note:
    mov ecx, [nw_sa]
    movzx edx, cx
    cmp edx, 2
    jne .r
    mov [nw_from], ecx
    mov ecx, [nw_sa + 4]
    mov [nw_from + 4], ecx
.r:
    ret

; sender() -> teks "ip:port"
PNF nw_sender
    mov eax, -1
    cmp dword [nw_from], 0
    je .r
    lea rdi, [p_buf]
    mov esi, [nw_from + 4]
    mov ebx, 4
.ip:
    mov eax, esi
    and eax, 255
    call .put
    shr esi, 8
    mov byte [rdi], '.'
    inc rdi
    dec ebx
    jnz .ip
    mov byte [rdi - 1], ':'
    mov eax, [nw_from]
    mov ecx, eax
    shr ecx, 24
    shr eax, 8
    and eax, 0xFF00
    or eax, ecx
    call .put
    lea rax, [p_buf]
    sub rdi, rax
    mov eax, edi
.r:
    PNR
; eax jadi teks di rdi
.put:
    push rbx
    push rsi
    lea rsi, [nw_val + 8]
    xor ebx, ebx
.d:
    xor edx, edx
    mov ecx, 10
    div ecx
    add edx, '0'
    dec rsi
    mov [rsi], dl
    inc ebx
    test eax, eax
    jnz .d
.c:
    mov al, [rsi]
    mov [rdi], al
    inc rsi
    inc rdi
    dec ebx
    jnz .c
    pop rsi
    pop rbx
    ret

; belum ada apa-apa: nunggu sesuai modal kedua -> eax = 0 kalo udah ga usah nunggu lagi
PNF nw_later
    mov ecx, [nw_arg + 8]
    xor eax, eax
    test ecx, ecx
    jz .r
    xor edx, edx
    call nw_wait
    cmp dword [nw_arg + 8], 0
    jl .again
    mov dword [nw_arg + 8], 0       ; nunggunya sekali aja
    jmp .r
.again:
    mov eax, 1
.r:
    PNR

; accept(socket, ms) -> eax = socket barunya, 0 kalo ga ada
PNF nw_accept
.l:
    mov eax, [nw_arg]
    mov [nw_s], rax
    mov dword [nw_len], 16
%ifdef OS_WINDOWS
    mov rbx, [nw_s]
    WIN accept, rbx, &[nw_sa], &[nw_len]
    cmp eax, -1
    jne .got
    call nw_again
    je .wait
    cmp eax, 10054
    je .l
%else
    lea rbx, [nw_sa]
    lea rcx, [nw_len]
    SYS accept4, [nw_s], rbx, rcx, 0x80800
    cmp eax, 0
    jge .got
    cmp eax, -11
    je .wait
    cmp eax, -4
    je .l
    cmp eax, -103
    je .l
%endif
.no:
    xor eax, eax
    PNR
.wait:
    call nw_later
    test eax, eax
    jnz .l
    jmp .no
.got:
    mov [nw_s], rax
    call nw_note
%ifdef OS_WINDOWS
    call nw_loose
%endif
    call nw_quick
    mov eax, [nw_s]
    PNR

; connect(alamat, ms) -> eax = socketnya, 0 kalo ga nyambung
PNF nw_connect
    mov rsi, [nw_arg]
    mov ecx, [nw_arg + 8]
    call nw_parse
    test eax, eax
    jz .no
    mov dword [nw_kind], 1
    call nw_new
    test eax, eax
    jz .no
%ifdef OS_WINDOWS
    mov rbx, [nw_s]
    WIN connect, rbx, &[nw_sa], 16
    test eax, eax
    jz .yes
    call nw_again
    jne .bad
%else
    SYS connect, [nw_s], &[nw_sa], 16
    test eax, eax
    jz .yes
    cmp eax, -115
    jne .bad
%endif
    mov ecx, [nw_arg + 16]
    mov edx, 1
    call nw_wait
    test eax, eax
    jz .bad
    ; beneran nyambung?
    mov dword [nw_val], 0
    mov dword [nw_len], 4
%ifdef OS_WINDOWS
    mov rbx, [nw_s]
    WIN getsockopt, rbx, SO_LEVEL, SO_ERR, &[nw_val], &[nw_len]
%else
    lea rcx, [nw_len]
    lea rbx, [nw_val]
    SYS getsockopt, [nw_s], SO_LEVEL, SO_ERR, rbx, rcx
%endif
    mov eax, [nw_val]
    test eax, eax
    jnz .bad
.yes:
    call nw_quick
    mov eax, [nw_s]
    PNR
.bad:
    call nw_drop
.no:
    xor eax, eax
    PNR

; recv(socket, ms) -> isinya di p_buf. null = belum ada, kosong = sambungannya udah ditutup
PNF nw_recv
.l:
    mov eax, [nw_arg]
    mov [nw_s], rax
    xor eax, eax
    mov [nw_sa], eax
    mov dword [nw_len], 16
%ifdef OS_WINDOWS
    mov rbx, [nw_s]
    WIN recvfrom, rbx, &[p_buf], 65535, 0, &[nw_sa], &[nw_len]
    cmp eax, -1
    jne .got
    call nw_again
    je .wait
%else
    lea rbx, [nw_sa]
    lea rcx, [nw_len]
    SYS recvfrom, [nw_s], &[p_buf], 65535, 0x40, rbx, rcx
    cmp eax, 0
    jge .got
    cmp eax, -11
    je .wait
    cmp eax, -4
    je .l
%endif
    xor eax, eax
    PNR
.wait:
    call nw_later
    test eax, eax
    jnz .l
    mov eax, -1
    PNR
.got:
    call nw_note
    PNR

; send(socket, isi, tujuan) -> eax = 1 kalo kekirim semua
PNF nw_send
    mov eax, [nw_arg]
    mov [nw_s], rax
    xor eax, eax
    mov [nw_sap], rax
    mov [nw_sal], rax
    mov rsi, [nw_arg + 24]
    test rsi, rsi
    jz .no_to
    mov ecx, [nw_arg + 32]
    call nw_parse
    test eax, eax
    jz .no
    lea rax, [nw_sa]
    mov [nw_sap], rax
    mov eax, 16
    mov [nw_sal], rax
    jmp .l
.no_to:
    cmp dword [nw_arg + 16], 0      ; ga ada isinya
    je .yes
.l:
%ifdef OS_WINDOWS
    mov rbx, [nw_s]
    mov rsi, [nw_arg + 8]
    mov edi, [nw_arg + 16]
    WIN sendto, rbx, rsi, rdi, 0, [nw_sap], [nw_sal]
    cmp eax, -1
    jne .sent
    call nw_again
    jne .no
%else
    SYS sendto, [nw_s], [nw_arg + 8], [nw_arg + 16], 0x4040, [nw_sap], [nw_sal]
    cmp eax, 0
    jge .sent
    cmp eax, -4
    je .l
    cmp eax, -11
    jne .no
%endif
    ; antriannya penuh: yang di sana kelamaan ngambilnya
    mov ecx, 5000
    mov edx, 1
    call nw_wait
    test eax, eax
    jnz .l
.no:
    xor eax, eax
    PNR
.sent:
    mov ecx, [nw_arg + 16]
    sub ecx, eax
    jz .yes
    mov [nw_arg + 16], ecx
    mov rcx, [nw_arg + 8]
    add rcx, rax
    mov [nw_arg + 8], rcx
    jmp .l
.yes:
    mov eax, 1
    PNR

%ifdef OS_WINDOWS
; import tambahannya: tabelnya sendiri, daftar dllnya sekalian yang di program.asm. dua tempat terakhir buat
; punya par.asm (par_finish). yang ga make socket ws2_32-nya dihapus (net_finish)
%macro PN_K32 1
    %1 Sleep
%endmacro
%macro PN_MM 1
    %1 timeBeginPeriod, timeGetTime
%endmacro
%macro PN_WS 1
    %1 WSAStartup, WSAGetLastError, WSAIoctl, socket, bind, listen, accept, connect, recvfrom, sendto, select, ioctlsocket, setsockopt, getsockopt, closesocket
%endmacro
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
    align 8, db 0
nw_iat_k:
    PN_K32 PN_IAT
nw_iat_m:
    PN_MM PN_IAT
nw_iat_w:
    PN_WS PN_IAT
nw_iat_end:
nw_ilt_k:
    PN_K32 PN_ILT
nw_ilt_m:
    PN_MM PN_ILT
nw_ilt_w:
    PN_WS PN_ILT
nw_dir:
    dd PRVA(p_ilt), 0, 0, PRVA(p_dll), PRVA(p_iat)
    dd PRVA(nw_ilt_k), 0, 0, PRVA(p_dll), PRVA(nw_iat_k)
    dd PRVA(nw_ilt_m), 0, 0, PRVA(nw_dll_m), PRVA(nw_iat_m)
nw_dir_w:
    dd PRVA(nw_ilt_w), 0, 0, PRVA(nw_dll_w), PRVA(nw_iat_w)
    dd 0, 0, 0, 0, 0
    dd 0, 0, 0, 0, 0
nw_dir_end:
nw_dll_m db "winmm.dll", 0
nw_dll_w db "ws2_32.dll", 0
%macro PN_NAME 1-*
%rep %0
    align 2, db 0
p_imp_%1: dw 0
    db %str(%1), 0
%rotate 1
%endrep
%endmacro
    PN_K32 PN_NAME
    PN_MM PN_NAME
    PN_WS PN_NAME
%endif
