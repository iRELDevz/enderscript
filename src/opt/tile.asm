; perkalian gaya matriks: for i: for j: h = 0, for k: h = h + x[i, k] * y[k, j], loop j-nya udah jadi simd.
; yang mahal di situ dua: y dibaca loncat-loncat tiap baris i, padahal isinya itu-itu juga, dan kali 32 bit simd itu
; lambat. jadi di sini:
; - sebelum loop i, semua y yang bakal dibaca ditulis urut sekali ke satu tempat titipan (urutannya persis urutan
;   bacanya), udah dipasang-pasangin dua-dua per k. selama loop i isinya ga berubah, jadi tinggal dibaca maju.
; - x[k] * y[k] + x[k + 1] * y[k + 1] jadi satu vpmaddwd. itu cuma bisa 16 bit, jadi angka yang lebih lebar dibelah:
;   y = atas * 65536 + bawah (bawahnya bertanda), jumlahnya dipisah, terus L + (H << 16) di ujung loop k. sama
;   persis modulo 2^32, urutan nambahnya ga ngaruh.
; - pasangan x-nya juga dihitung sekali per baris i, dipake lagi buat semua kolom. kalo x-nya urut di memori,
;   ngitungnya simd juga, atau malah langsung kebaca berpasangan (array 16 bit).
; loop yang ngisi titipan itu loop baru yang isinya cuma yang perlu, makanya semua yang dibaca harus ga tergantung i
; dan putarannya udah ketauan. ga cocok satu aja: ga diapa-apain.
; arm64 punya kali-tambah 32 bit yang cepet, jadi pasang-pasangan 16 bit-nya ga ada di sana. yang dipake cuma tukar
; urutan loop + titipan per jalur (pk_turn).

%ifndef CPU_ARM64
%define PK_PAIRS
%endif

%define PK_ACCS  12
%define PK_TERMS 8
%define PK_QS    (PK_ACCS * PK_TERMS)
%define PK_MAPS  400
%define PK_CAP   0x1000000      ; titipannya paling gede segini
%define PK_LOADS 32
%define PK_NESTS 8
%define PK_STORS 64
%define PK_WIDE  40000          ; byte: y yang lebih kecil dari ini masih muat di cache l1, ga usah diapa-apain
%define PK_PMADD 2              ; aux O_VDOT: c + d itu jarak (byte) ke titipan
%define PX_HERE  0              ; dihitung di loop k langsung
%define PX_ROW   1              ; sebelum loop j, satu-satu
%define PX_AS_IS 2              ; arraynya emang udah 16 bit: disebar langsung dari situ
%define PX_WORDS 3              ; array 8 bit dilebarin dulu, simd
%define PX_SPLIT 4              ; array 32 bit dibelah dulu, simd

BSS
pk_va   resd 1                  ; alamat titipan di program hasil
pk_need resd 1                  ; byte yang kepake, paling banyak
pk_use  resd 1                  ; yang udah kepake di unit ini
pk_off  resd 1                  ; 1 = registernya ga cukup, ga usah
pk_on   resd 1                  ; 1 = ada yang diubah di unit ini
pk_i    resd 1                  ; marker loop luar, tengah, dalem
pk_j    resd 1
pk_k    resd 1
pk_ri   resd 1                  ; region badannya
pk_rj   resd 1
pk_rk   resd 1
pk_ti   resd 1                  ; berapa putaran
pk_tj   resd 1
pk_tk   resd 1
pk_cj   resd 4                  ; mulai, langkah, batas
pk_ck   resd 4
pk_t    resd 4                  ; hasil pk_trip: mulai, langkah, batas
pk_br   resd 1                  ; hasil pk_tail: lompatan keluarnya
pk_if   resd 1
pk_fl   resd 1                  ; bendera simd penjumlahnya
pk_pf   resd 1                  ; bendera node yang lagi dibikin pk_op
pk_na   resd 1                  ; banyak penjumlah
pk_acc  resd PK_ACCS * 4        ; phi, nilai buat putaran depan, banyak suku, 1 = butuh jumlah atas
pk_trm  resd PK_ACCS * PK_TERMS * 2 ; x (angka biasa), y (simd)
pk_xm   resd 1                  ; pasangan x: PX_*
pk_xc   resd 1                  ; x urut: arraynya, indexnya, tambahan index paling kecil
pk_xa   resd 1
pk_xd   resd 1
pk_xi   resd 1                  ; bagian indexnya yang tetap selama loop k
pk_key  resd 10                 ; ciri titipan x yang mau dibikin
pk_old  resd 11                 ; ciri yang terakhir dibikin, sama mulainya
pk_sw   resd 1                  ; pk_try: 0 = biasa, 1 = nanya doang enaknya ditukar ga, 2 = loopnya udah ditukar
pk_own  resd 1                  ; loop i asli yang lagi ditukar
pk_nq   resd 1
pk_q    resd PK_QS * 4          ; x1, x2, 1 = separo atas, node simd-nya
pk_nm   resd 1
pk_mp   resd PK_MAPS * 2        ; node asli, salinannya
pk_in   resd 1                  ; 0 = tetap selama loop i, 1 = selama loop j
pk_left resd 1
pk_atk  resd 1                  ; tempat naruh salinan per region
pk_rgk  resd 1
pk_atj  resd 1
pk_rgj  resd 1
pk_ati  resd 1                  ; 0 = yang di badan loop i dipake langsung
pk_rgi  resd 1
pk_n    resd 5                  ; loop baru: arg awal, marker, counter, counter + langkah, region
pk_top  resd 1                  ; node dari sini ke atas bikinan pass ini
pk_ci   resd 4                  ; mulai, langkah, batas loop i, sama putarannya
pk_nj   resd 1
pk_js   resd PK_NESTS * 8       ; loop j di dalem loop i: marker, mulai, langkah, batas, putaran, counter
pk_li   resd 1                  ; hasil pk_lin: index = li * i + lj * j + lk * k + l0
pk_lj   resd 1
pk_lk   resd 1
pk_l0   resd 1
pk_pi   resd 1                  ; counternya
pk_pj   resd 1
pk_pk   resd 1
pk_ns   resd 1
pk_st   resd PK_STORS * 4       ; yang ditulis: array, li, index paling kecil sama paling gede pas i = 0
pk_nl   resd 1
pk_ld   resd PK_LOADS * 2       ; baca simd yang mau dititip: nodenya, elemen keberapa di titipan
CODE

; titipannya dianggep array int nomor g_nvars + 1 (yang + 2: isinya 16 bit, + 3: double), biar baca tulisnya lewat jalur biasa
pk_open:
    mov dword [pk_need], 0
    call pk_arr
    mov rax, [av_sz]
    mov dword [rax + rcx * 4], 4
    mov dword [rax + rcx * 4 + 4], 2
    mov dword [rax + rcx * 4 + 8], 8
    ret
; tempatnya sesudah teks sementara, yang paling banyak satu per potongan ekspresi. ga kepake: ga ikut dihitung di
; ukuran program
pk_place:
    mov eax, dword [g_nparts]
    shl eax, 5
    add eax, [tmp_va]
    add eax, 0x4000 + 63
    and eax, -64
    mov [pk_va], eax
    call pk_arr
    VARP rdx, ecx
    mov eax, [pk_va]
    sub eax, [data_va]
    mov [rdx + VR_OFF], eax
    mov [rdx + VR_SIZE + VR_OFF], eax
    mov [rdx + VR_SIZE * 2 + VR_OFF], eax
    ret

; semua loop di unit ini, sebelum bagi-bagi register
FUNC pk_run
    xor eax, eax
    mov [pk_use], eax
    mov [pk_on], eax
    mov [pk_old], eax
    cmp [pk_off], eax
    jne .r
    ; yang mending ditukar urutannya dulu
    mov eax, [ir_top]
    mov [pk_top], eax
    xor r12d, r12d                  ; 1 = udah ditandain mana yang kepake
    mov esi, H_FIRST
.t:
    ND rsi, esi
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .rest
    cmp esi, [pk_top]
    jae .t
    ND rbx, esi
%ifdef PAR
    call pk_shared
%endif
    cmp byte [rbx + N_OP], O_LOOP
    jne .t
    mov ecx, esi
    mov edx, r12d
    call pk_turn
    or r12d, edx
    test eax, eax
    jz .t
    ; loopnya ilang, lanjut dari sesudahnya
    mov esi, eax
    jmp .t
.rest:
%ifdef PK_PAIRS
    mov esi, H_FIRST
.l:
    ND rsi, esi
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .done
    ND rbx, esi
%ifdef PAR
    call pk_shared
%endif
    cmp byte [rbx + N_OP], O_LOOP
    jne .l
    mov ecx, esi
    xor edx, edx
    call pk_try
    jmp .l
.done:
%endif
    test r12d, r12d
    jz .r
    ; mark_live nanti dipanggil lagi, ngitungnya harus dari nol
    mov esi, H_FIRST
.clean:
    ND rsi, esi
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .r
    ND rbx, esi
    and byte [rbx + N_FL], ~FL_LIVE
    mov dword [rbx + N_USE], 0
    jmp .clean
.r:
    ENDF

%ifdef PAR
; node rbx (nomor esi) awal potongan yang dikerjain banyak inti (par.asm)? langsung ke ujung loopnya: titipannya
; cuma satu, kalo diisi bareng-bareng isinya jadi campur aduk
pk_shared:
    cmp byte [rbx + N_OP], O_INPUT
    jne .r
    cmp word [rbx + N_AUX], IN_PAR + PO_CLAIM * 256
    jne .r
    ND rcx, [rbx + N_RG]
    ND rcx, [rcx + RG_LOOP]
    mov esi, [rcx + N_B]
    ND rbx, esi
.r:
    ret
%endif

%ifdef PK_PAIRS
; loop ecx itu loop k-nya?
; edx = pk_sw. eax = 1: jadi / iya, 2: pas ditanya, bisanya cuma yang biasa
FUNC pk_try, 32
    mov [pk_k], ecx
    mov [pk_sw], edx
    ND rbx, ecx
    mov eax, [rbx + N_C]
    test eax, eax
    jz .r
    ND rcx, eax
    mov eax, [rcx + N_RG]
    mov [pk_rk], eax
    mov eax, [rbx + N_RG]
    mov [pk_rj], eax
    call .up
    jz .r
    mov [pk_j], eax
    cmp dword [pk_sw], 0
    jne .mine
    cmp eax, [pk_top]
    jae .r
.mine:
    mov eax, edx
    mov [pk_ri], eax
    call .up
    jz .r
    mov [pk_i], eax
    call pk_accs
    test eax, eax
    jz .r
    mov ecx, [pk_i]
    call pk_trip
    mov [pk_ti], eax
    test eax, eax
    jle .r
    cmp dword [pk_sw], 2
    je .rows
    cmp eax, 4
    jl .r
.rows:
    mov ecx, [pk_j]
    call pk_trip
    mov [pk_tj], eax
    lea rdx, [pk_cj]
    call .keep
    jle .r
    mov ecx, [pk_k]
    call pk_trip
    mov [pk_tk], eax
    lea rdx, [pk_ck]
    call .keep
    jle .r
    call pk_calm
    test eax, eax
    jz .r
    ; y-nya semua tetap selama loop i? (kalo ditukar, i itu yang dalem)
    mov eax, [pk_sw]
    shr eax, 1
    mov [pk_in], eax
    xor esi, esi
.inv:
    mov ecx, esi
    mov edx, 1
    call pk_every
    test eax, eax
    jz .r
    inc esi
    cmp esi, [pk_na]
    jb .inv
    call pk_kinds
    test eax, eax
    jz .r
    mov [L(0)], edx                 ; banyak vektor titipan tiap putaran k
    ; x-nya tetap selama loop j?
    mov dword [pk_xm], PX_HERE
    mov eax, [pk_sw]
    shr eax, 1
    xor eax, 1
    mov [pk_in], eax
    xor esi, esi
.xinv:
    mov ecx, esi
    xor edx, edx
    call pk_every
    test eax, eax
    jz .x_no
    inc esi
    cmp esi, [pk_na]
    jb .xinv
    call pk_row
    mov [pk_xm], eax
    test eax, eax
    jnz .x_ok
    cmp dword [pk_sw], 0
    jne .x_no
    cmp dword [pk_tj], 2
    jb .x_no
    mov dword [pk_xm], PX_ROW
.x_no:
    mov eax, 2
    cmp dword [pk_sw], 0
    jne .out
    ; satu baris harus cukup lebar biar nyiapin pasangan x-nya satu-satu balik modal
    mov eax, [pk_na]
    imul eax, [pk_tj]
    cmp eax, 4
    jb .r
.x_ok:
    mov eax, [L(0)]
    call .bytes
    imul eax, [pk_tk]
    cmp dword [pk_sw], 2
    je .strip
    imul eax, [pk_tj]
    cmp dword [pk_sw], 0
    je .strip
    ; y sebaris penuh masih muat di l1: ga usah ditukar
    cmp eax, PK_WIDE
    setge cl
    movzx ecx, cl
    mov eax, 2
    sub eax, ecx
    jmp .out
.strip:
    mov ecx, eax
    call pk_room
    test eax, eax
    js .r
    mov [L(8)], eax                 ; titipan y mulai dari sini
    mov ecx, [L(0)]
    mov edx, eax
    call pk_fill
    mov ecx, [L(0)]
    mov edx, [L(8)]
    call pk_main
    mov dword [pk_on], 1
    mov eax, 1
    jmp .out
.r:
    xor eax, eax
.out:
    ENDF
; region eax badan loop? nz kalo iya: eax = marker loopnya, edx = region tempat loop itu
.up:
    ND rcx, eax
    mov eax, [rcx + RG_LOOP]
    test eax, eax
    jz .up_r
    ND rcx, eax
    mov edx, [rcx + N_RG]
.up_r:
    ret
.keep:
    mov ecx, [pk_t]
    mov [rdx], ecx
    mov ecx, [pk_t + 4]
    mov [rdx + 4], ecx
    mov r8d, [pk_t + 8]
    mov [rdx + 8], r8d
    test eax, eax
    jz .k_r
    ; yang mundur ga usah
    cmp ecx, 0
.k_r:
    ret
; eax vektor -> eax byte
.bytes:
    shl eax, 4
    test dword [pk_fl], FL_Y
    jz .b_r
    add eax, eax
.b_r:
    ret
%endif

; ecx byte di titipan -> eax = mulainya, -1 = ga muat
pk_room:
    mov eax, [pk_use]
    test ecx, ecx
    jle .no
    cmp ecx, PK_CAP
    ja .no
    lea edx, [rax + rcx + 63]
    and edx, -64
    cmp edx, PK_CAP
    ja .no
    mov [pk_use], edx
    cmp edx, [pk_need]
    jbe .r
    mov [pk_need], edx
.r:
    ret
.no:
    mov eax, -1
    ret

; buntut loop ecx harus: if c: [salinan] keluar, [salinan], endloop. eax = endloop (0 = bukan), pk_br, pk_if
pk_tail:
    push rbx
    push rsi
    mov esi, ecx
    ND rcx, ecx
    cmp word [rcx + N_AUX], 0
    jne .no
    ND rcx, [rcx + N_B]
    mov eax, [rcx + N_PREV]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_ENDLOOP
    jne .no
    cmp word [rcx + N_AUX], 0
    jne .no
    push rax
.arg:
    mov eax, [rcx + N_PREV]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_ARG
    je .arg
    pop rbx
    cmp byte [rcx + N_OP], O_ENDIF
    jne .no
    mov edx, [rcx + N_PREV]
    ND rcx, edx
    cmp byte [rcx + N_OP], O_ELSE
    jne .no
    mov eax, [rcx + N_PREV]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_BR
    jne .no
    cmp [rcx + N_B], esi
    jne .no
    mov [pk_br], eax
.arg_2:
    mov eax, [rcx + N_PREV]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_ARG
    je .arg_2
    cmp byte [rcx + N_OP], O_IF
    jne .no
    cmp [rcx + N_B], edx
    jne .no
    mov [pk_if], eax
    mov eax, ebx
    jmp .r
.no:
    xor eax, eax
.r:
    pop rsi
    pop rbx
    ret

; putaran loop ecx -> eax (0 = ga ketauan pas compile), pk_t = mulai, langkah, batas counternya
FUNC pk_trip
    mov esi, ecx
    ND rbx, ecx
    call pk_tail
    test eax, eax
    jz .no
    ; ga ada jalan keluar lain
    mov edi, [rbx + N_NEXT]
.br:
    cmp edi, [pk_br]
    je .one
    ND rcx, edi
    mov edi, [rcx + N_NEXT]
    cmp byte [rcx + N_OP], O_BR
    jne .br
    cmp [rcx + N_B], esi
    jne .br
    jmp .no
.one:
    mov eax, [rbx + N_C]
    test eax, eax
    jz .no
    mov r12d, eax                   ; counter
    ND rcx, eax
    cmp byte [rcx + N_OP], O_PHI
    jne .no
    ND rcx, [rcx + N_A]
    ND rdx, [rcx + N_A]
    cmp byte [rdx + N_OP], O_CONST
    jne .no
    mov eax, [rdx + N_LO]
    mov [pk_t], eax
    mov eax, [rcx + N_C]
    test eax, eax
    jz .no
    ND rcx, eax
    cmp dword [rcx + N_C], 0
    jne .no
    mov eax, [rcx + N_A]
    call strip
    mov r13d, eax                   ; counter + langkah
    cmp byte [rcx + N_OP], O_ADD
    jne .no
    cmp [rcx + N_A], r12d
    jne .no
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .no
    mov eax, [rdx + N_LO]
    mov [pk_t + 4], eax
    ND rcx, [pk_if]
    ND rcx, [rcx + N_A]
    cmp byte [rcx + N_OP], O_CMP
    jne .no
    cmp word [rcx + N_AUX], C_EQ
    jne .no
    mov eax, [rcx + N_A]
    cmp eax, r13d
    jne .no
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .no
    mov eax, [rdx + N_LO]
    mov [pk_t + 8], eax
    ; harus pas, kalo ga dia muter terus
    sub eax, [pk_t]
    jo .no
    mov ecx, [pk_t + 4]
    test ecx, ecx
    jz .no
    cdq
    idiv ecx
    test edx, edx
    jnz .no
    test eax, eax
    jg .r
.no:
    xor eax, eax
.r:
    ENDF

%ifdef PK_PAIRS
; berapa kali node ecx dipake di loop k
FUNC pk_count
    mov r12d, ecx
    xor r13d, r13d
    ND rsi, [pk_k]
    mov edi, [rsi + N_B]
    mov esi, [rsi + N_NEXT]
.l:
    cmp esi, edi
    je .done
    ND rbx, esi
    mov esi, [rbx + N_NEXT]
    movzx eax, byte [rbx + N_OP]
    call op_uses
    mov edx, eax
    test edx, 1
    jz .b
    mov eax, [rbx + N_A]
    call .one
.b:
    test edx, 2
    jz .c
    mov eax, [rbx + N_B]
    call .one
.c:
    test edx, 4
    jz .l
    mov eax, [rbx + N_C]
    call .one
    jmp .l
.done:
    mov eax, r13d
    ENDF
.one:
    test eax, eax
    jz .o_r
    call strip
    cmp eax, r12d
    jne .o_r
    inc r13d
.o_r:
    ret

; kumpulin penjumlah simd loop k: h = h + x1 * y1 + x2 * y2 .. -> eax = banyaknya (0 = ada yang ga cocok)
FUNC pk_accs, 16
    mov dword [pk_na], 0
    mov dword [pk_fl], 0
    ND rbx, [pk_k]
.phi:
    mov esi, [rbx + N_NEXT]
    ND rbx, esi
    cmp byte [rbx + N_OP], O_PHI
    jne .done
    movzx eax, byte [rbx + N_FL]
    test eax, FL_VEC
    jz .phi
    ; cuma lajur 32 bit
    test eax, FL_L16 | FL_L8 | FL_BYTE
    jnz .no
    and eax, FL_VEC | FL_Y
    mov ecx, [pk_fl]
    mov [pk_fl], eax
    test ecx, ecx
    jz .same
    cmp ecx, eax
    jne .no
.same:
    mov r12d, [pk_na]
    cmp r12d, PK_ACCS
    jae .no
    mov ecx, esi
    call pk_count
    cmp eax, 1
    jne .no
    ND rcx, [rbx + N_A]
    mov eax, [rcx + N_C]
    test eax, eax
    jz .no
    ND rcx, eax
    cmp dword [rcx + N_C], 0
    jne .no
    mov eax, [rcx + N_A]
    call strip
    mov edi, eax
    mov eax, r12d
    shl eax, 4
    lea r13, [pk_acc]
    add r13, rax
    mov [r13], esi
    mov [r13 + 4], edi
    xor r14d, r14d                  ; banyak suku
    ; dari ujung mundur ke h
.walk:
    cmp edi, esi
    je .whole
    cmp r14d, PK_TERMS
    jae .no
    mov ecx, edi
    call pk_count
    mov ecx, 1
    cmp r14d, 0
    jne .mid
    inc ecx                         ; ujungnya dipake di keluar loop juga
.mid:
    cmp eax, ecx
    ja .no
    ND rcx, edi
    cmp byte [rcx + N_OP], O_ADD
    jne .no
    mov eax, [rcx + N_RG]
    cmp eax, [pk_rk]
    jne .no
    mov eax, [rcx + N_A]
    mov edx, [rcx + N_B]
    mov [L(0)], eax
    mov [L(4)], edx
    mov eax, edx
    call .term
    mov edi, [L(0)]
    jz .next
    mov eax, [L(0)]
    call .term
    mov edi, [L(4)]
    jnz .no
.next:
    mov eax, edi
    call strip
    mov edi, eax
    inc r14d
    jmp .walk
.whole:
    test r14d, r14d
    jz .no
    mov [r13 + 8], r14d
    inc dword [pk_na]
    ; tadi dari belakang, dibalik biar pasangannya x[k], x[k + 1]
    mov eax, r12d
    shl eax, 3 + 3
    lea rcx, [pk_trm]
    add rcx, rax
    mov eax, r14d
    lea rdx, [rcx + rax * 8 - 8]
.turn:
    cmp rcx, rdx
    jae .phi
    mov eax, [rcx]
    mov r8d, [rdx]
    mov [rcx], r8d
    mov [rdx], eax
    mov eax, [rcx + 4]
    mov r8d, [rdx + 4]
    mov [rcx + 4], r8d
    mov [rdx + 4], eax
    add rcx, 8
    sub rdx, 8
    jmp .turn
.no:
    xor eax, eax
    jmp .r
.done:
    mov eax, [pk_na]
.r:
    ENDF
; node eax itu x (disebar) * y? z kalo iya, dicatat jadi suku ke r14d penjumlah r12d
.term:
    call strip
    cmp byte [rcx + N_OP], O_MUL
    jne .t_r
    mov edx, [rcx + N_RG]
    cmp edx, [pk_rk]
    jne .t_r
    mov edx, [rcx + N_B]
    mov [pk_t + 4], edx
    mov eax, [rcx + N_A]
    mov [pk_t], eax
    call .spread
    je .t_have
    mov eax, [pk_t + 4]
    mov edx, [pk_t]
    mov [pk_t + 4], edx
    call .spread
    jne .t_r
.t_have:
    mov eax, [pk_t + 4]
    call strip
    mov edx, r12d
    shl edx, 3
    add edx, r14d
    lea rcx, [pk_trm]
    mov [rcx + rdx * 8], r8d
    mov [rcx + rdx * 8 + 4], eax
    cmp eax, eax
.t_r:
    ret
; node eax angka yang disebar ke semua lajur? z kalo iya, r8d = angkanya
.spread:
    call strip
    cmp byte [rcx + N_OP], O_VSPLAT
    jne .s_r
    cmp word [rcx + N_AUX], 0
    jne .s_r
    mov eax, [rcx + N_A]
    call strip
    mov r8d, eax
    cmp eax, eax
.s_r:
    ret

; semua x (edx = 0) atau y (edx = 1) penjumlah ecx tetap? eax = 1 kalo iya
FUNC pk_every
    mov eax, ecx
    shl eax, 4
    lea rbx, [pk_acc]
    mov r12d, [rbx + rax + 8]
    shl ecx, 3 + 3
    lea rbx, [pk_trm]
    add rbx, rcx
    shl edx, 2
    add rbx, rdx
.l:
    mov dword [pk_left], 300
    mov ecx, [rbx]
    call pk_inv
    test eax, eax
    jz .r
    add rbx, 8
    dec r12d
    jnz .l
.r:
    ENDF

; nilai node ecx (dipake di loop k) sama terus selama loop i (pk_in 0) / loop j (pk_in 1)? eax = 1 kalo iya
FUNC pk_inv, 8
    dec dword [pk_left]
    js .no
    mov eax, ecx
    call strip
    mov esi, eax
    mov rbx, rcx
    movzx edi, byte [rbx + N_OP]
    cmp edi, O_CONST
    je .yes
    cmp edi, O_FCONST
    je .yes
    mov eax, [rbx + N_RG]
    cmp eax, [pk_rk]
    je .in
    cmp eax, [pk_rj]
    je .in
    cmp eax, [pk_ri]
    jne .yes
    cmp dword [pk_in], 0
    jne .yes
.in:
    cmp edi, O_PHI
    je .phi
    cmp edi, O_LOADV
    je .no
    cmp edi, O_LOAD
    je .load
    cmp edi, O_PUREEND
    jbe .plain
    cmp edi, O_VSPLAT
    je .plain
    cmp edi, O_VREV
    je .plain
    cmp edi, O_VROT
    je .plain
    cmp edi, O_VMM
    je .plain
    jmp .no
    ; yang boleh cuma counter loopnya sendiri
.phi:
    mov eax, [rbx + N_B]
    cmp eax, [pk_k]
    je .count
    cmp eax, [pk_j]
    jne .no
    cmp dword [pk_in], 0
    jne .no
.count:
    ND rcx, eax
    cmp [rcx + N_C], esi
    jne .no
    jmp .yes
    ; arraynya ga diisi di loop itu
.load:
    mov eax, [pk_i]
    cmp dword [pk_in], 0
    je .from
    mov eax, [pk_j]
.from:
    ND rcx, eax
    mov edx, [rcx + N_B]
    mov eax, [rcx + N_NEXT]
.st:
    cmp eax, edx
    je .plain
    ND rcx, eax
    mov eax, [rcx + N_NEXT]
    cmp byte [rcx + N_OP], O_STORE
    jne .st
    mov r8d, [rcx + N_C]
    cmp r8d, [rbx + N_C]
    jne .st
    jmp .no
.plain:
    mov eax, edi
    call op_uses
    mov r12d, eax
    test r12d, 1
    jz .b
    mov ecx, [rbx + N_A]
    call .part
    jz .no
.b:
    test r12d, 2
    jz .c
    mov ecx, [rbx + N_B]
    call .part
    jz .no
.c:
    test r12d, 4
    jz .yes
    mov ecx, [rbx + N_C]
    call .part
    jz .no
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
.part:
    mov eax, 1
    test ecx, ecx
    jz .p_go
    push rcx
    call pk_inv
    pop rcx
.p_go:
    test eax, eax
    ret
%endif

; loop i isinya cuma hitungan sama ngisi array? eax = 1 kalo iya
pk_calm:
    ND rcx, [pk_i]
    mov edx, [rcx + N_B]
    mov eax, [rcx + N_NEXT]
.l:
    cmp eax, edx
    je .yes
    ND rcx, eax
    mov eax, [rcx + N_NEXT]
    movzx r8d, byte [rcx + N_OP]
    cmp r8d, O_PUREEND
    jbe .l
    cmp r8d, O_INPUT
    je .no
    cmp r8d, O_STREQ
    je .no
    cmp r8d, O_STOREV
    jb .l
    cmp r8d, O_STORE
    je .l
.no:
    xor eax, eax
    ret
.yes:
    mov eax, 1
    ret

%ifdef PK_PAIRS
; pasangan ke edx penjumlah ecx: suku 2 * edx sama sesudahnya. eax = 1: x-nya butuh separo atas, 2: y-nya,
; 0: ga ada, 3: dua-duanya (rugi). r8 = alamat suku pertamanya, r9d = 1 kalo ada suku keduanya
pk_kind:
    mov eax, ecx
    shl eax, 4
    lea r8, [pk_acc]
    mov r9d, [r8 + rax + 8]
    shl ecx, 3 + 3
    lea r8, [pk_trm]
    add r8, rcx
    mov ecx, edx
    shl ecx, 4
    add r8, rcx
    lea ecx, [edx + edx + 1]
    cmp ecx, r9d
    mov r9d, 0
    jae .one
    inc r9d
.one:
    xor edx, edx
    mov ecx, [r8]
    call .wide
    mov ecx, [r8 + 4]
    call .wide_y
    test r9d, r9d
    jz .r
    mov ecx, [r8 + 8]
    call .wide
    mov ecx, [r8 + 12]
    call .wide_y
.r:
    mov eax, edx
    ret
.wide:
    call .fits
    jz .w_r
    or edx, 1
.w_r:
    ret
.wide_y:
    call .fits
    jz .y_r
    or edx, 2
.y_r:
    ret
; node ecx muat 16 bit bertanda? z kalo iya
.fits:
    mov eax, ecx
    call strip
    cmp byte [rcx + N_OP], O_VSPLAT
    jne .f_go
    ND rcx, [rcx + N_A]
.f_go:
    mov eax, [rcx + N_LO]
    add eax, 0x8000
    jo .f_no
    js .f_no
    mov eax, [rcx + N_HI]
    sub eax, 0x7FFF
    jo .f_no
    dec eax
    jns .f_no
    xor eax, eax
    ret
.f_no:
    mov eax, 1
    test eax, eax
    ret

; semua pasangan bisa? eax = 1, edx = banyak vektor yang harus dititip tiap putaran k. pasangan x yang dibutuhin
; dicatat di pk_q
FUNC pk_kinds
    xor esi, esi
    xor r12d, r12d
    mov [pk_nq], esi
.acc:
    mov eax, esi
    shl eax, 4
    lea rbx, [pk_acc]
    add rbx, rax
    mov dword [rbx + 12], 0
    xor edi, edi
.pair:
    mov ecx, esi
    mov edx, edi
    call pk_kind
    cmp eax, 3
    je .no
    mov r13d, eax
    call pk_x
    xor r8d, r8d
    call pk_want
    test r13d, r13d
    jz .low
    mov dword [rbx + 12], 1
    test r13d, 1
    jz .low
    mov r8d, 1
    call pk_want
.low:
    mov eax, r13d
    shr eax, 1
    add r12d, eax
    inc r12d
    inc edi
    lea eax, [edi + edi]
    cmp eax, [rbx + 8]
    jb .pair
    inc esi
    cmp esi, [pk_na]
    jb .acc
    mov edx, r12d
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; x pasangan suku di r8 -> ecx, edx (0 = ga ada, r9d)
pk_x:
    mov ecx, [r8]
    xor edx, edx
    test r9d, r9d
    jz .r
    mov edx, [r8 + 8]
.r:
    ret

; semua x-nya elemen satu array yang dibaca urut selama loop k? -> eax = PX_* (0 = bukan)
FUNC pk_row
    lea rbx, [pk_q]
    mov esi, [pk_nq]
    ND rcx, [rbx]
    cmp byte [rcx + N_OP], O_LOAD
    jne .no
    mov r12d, [rcx + N_C]
    mov r13d, [rcx + N_A]
    mov edi, [rcx + N_D]
    ; index = counter k + yang tetap
    test r13d, r13d
    jz .no
    ND rdx, [pk_k]
    mov edx, [rdx + N_C]
    mov eax, r13d
    call strip
    mov r13d, eax
    mov dword [pk_xi], 0
    cmp eax, edx
    je .line
    cmp byte [rcx + N_OP], O_ADD
    jne .no
    mov r8d, [rcx + N_A]
    mov r9d, [rcx + N_B]
    cmp r8d, edx
    je .other
    cmp r9d, edx
    jne .no
    mov r9d, r8d
.other:
    mov [pk_xi], r9d
    ND rcx, r9d
    mov eax, [rcx + N_RG]
    cmp eax, [pk_rk]
    je .no
.line:
.l:
    mov eax, [rbx + 4]
    test eax, eax
    jz .no
    ND rcx, [rbx]
    call .elem
    jne .no
    mov r14d, [rcx + N_D]
    cmp r14d, edi
    jge .low
    mov edi, r14d
.low:
    ND rcx, [rbx + 4]
    call .elem
    jne .no
    inc r14d
    cmp r14d, [rcx + N_D]
    jne .no
    add rbx, 16
    dec esi
    jnz .l
    mov [pk_xc], r12d
    mov [pk_xa], r13d
    mov [pk_xd], edi
    ; satu putaran k makan pas segitu elemen, tanpa bolong
    lea rbx, [pk_q]
    mov esi, [pk_nq]
    test dword [pk_ck + 4], 1
    jnz .no
.fit:
    ND rcx, [rbx]
    mov eax, [rcx + N_D]
    sub eax, edi
    test eax, 1
    jnz .no
    cmp eax, [pk_ck + 4]
    jge .no
    add rbx, 16
    dec esi
    jnz .fit
    mov ecx, r12d
    call el_size
    mov ecx, eax
    mov eax, PX_WORDS
    cmp ecx, 1
    je .r
    mov eax, PX_SPLIT
    cmp ecx, 4
    je .r
    ; 16 bit tanpa tanda yang penuh masih butuh separo atas
    lea rbx, [pk_q]
    mov esi, [pk_nq]
.half:
    cmp dword [rbx + 8], 0
    jne .no
    add rbx, 16
    dec esi
    jnz .half
    mov eax, PX_AS_IS
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; node rcx elemen biasa array r12d, index r13d? z kalo iya
.elem:
    cmp byte [rcx + N_OP], O_LOAD
    jne .e_r
    cmp word [rcx + N_AUX], 0
    jne .e_r
    cmp [rcx + N_C], r12d
    jne .e_r
    push rcx
    mov eax, [rcx + N_A]
    call strip
    pop rcx
    cmp eax, r13d
.e_r:
    ret
%endif

; ---- bikin node

; node ecx op, a edx, b r8d, bendera pk_pf -> eax. geseran: r8d-nya angka
pk_op:
    cmp dword [pk_pf], 0
    jne .new
    ; emitter cuma mau konstanta di operan kedua. dua-duanya konstanta: dihitung di sini aja
    ND r9, edx
    cmp byte [r9 + N_OP], O_CONST
    jne .new
    mov eax, [r9 + N_LO]
    cmp ecx, O_SHL
    je .f_shl
    cmp ecx, O_SHR
    je .f_shr
    ND r9, r8d
    cmp byte [r9 + N_OP], O_CONST
    jne .turn
    mov r9d, [r9 + N_LO]
    cmp ecx, O_AND
    je .f_and
    cmp ecx, O_OR
    je .f_or
    cmp ecx, O_ADD
    jne .new
    add eax, r9d
    jmp .f_ok
.f_and:
    and eax, r9d
    jmp .f_ok
.f_or:
    or eax, r9d
    jmp .f_ok
.f_shl:
    mov ecx, r8d
    shl eax, cl
    jmp .f_ok
.f_shr:
    mov ecx, r8d
    shr eax, cl
.f_ok:
    mov ecx, eax
    jmp mk_const
.turn:
    cmp ecx, O_OR
    jne .new
    xchg edx, r8d
.new:
    push rbx
    push rsi
    mov ebx, edx
    mov esi, r8d
    call nd_new
    mov [rax + N_A], ebx
    movzx ecx, byte [rax + N_OP]
    cmp ecx, O_SHL
    je .by
    cmp ecx, O_SHR
    je .by
    mov [rax + N_B], esi
    jmp .fl
.by:
    mov [rax + N_C], esi
.fl:
    mov ecx, [pk_pf]
    mov [rax + N_FL], cl
    mov eax, edx
    pop rsi
    pop rbx
    ret

%ifdef PK_PAIRS
; angka ecx, disebar kalo lagi bikin simd. sebarannya ditaruh di luar loop baru
pk_num:
    call mk_const
    cmp dword [pk_pf], 0
    je .r
    push rax
    mov ecx, eax
    call pk_seen
    pop rcx
    jz .r
    push rbx
    push qword [ins_at]
    push qword [rg_cur]
    mov ebx, ecx
    mov eax, [pk_ati]
    mov [ins_at], eax
    mov eax, [pk_rgi]
    mov [rg_cur], eax
    mov ecx, O_VSPLAT
    mov edx, ebx
    xor r8d, r8d
    call pk_op
    mov ecx, ebx
    mov edx, eax
    call pk_note
    pop rcx
    mov [rg_cur], ecx
    pop rcx
    mov [ins_at], ecx
    mov eax, edx
    pop rbx
.r:
    ret
%endif

; salinan node ecx udah ada? z kalo iya, eax = salinannya
pk_seen:
    lea rdx, [pk_mp]
    mov eax, [pk_nm]
.l:
    dec eax
    js .no
    cmp [rdx + rax * 8], ecx
    jne .l
    mov eax, [rdx + rax * 8 + 4]
    cmp eax, eax
    ret
.no:
    test eax, eax
    ret
; salinan node ecx itu edx (tetep)
pk_note:
    mov eax, [pk_nm]
    cmp eax, PK_MAPS
    jae .r                          ; ga kecatet: paling cuma kesalin dua kali
    inc dword [pk_nm]
    lea r8, [pk_mp]
    mov [r8 + rax * 8], ecx
    mov [r8 + rax * 8 + 4], edx
.r:
    ret

; salinan node ecx sama semua bahannya buat loop baru -> eax. yang asalnya dari luar dipake langsung
FUNC pk_get, 24
    mov eax, ecx
    call strip
    mov esi, eax
    mov rbx, rcx
    movzx edi, byte [rbx + N_OP]
    cmp edi, O_CONST
    je .same
    cmp edi, O_FCONST
    je .same
    mov eax, [rbx + N_RG]
    mov r12d, [pk_atk]
    mov r13d, [pk_rgk]
    cmp eax, [pk_rk]
    je .copy
    mov r12d, [pk_atj]
    mov r13d, [pk_rgj]
    cmp eax, [pk_rj]
    je .copy
    mov r12d, [pk_ati]
    mov r13d, [pk_rgi]
    cmp eax, [pk_ri]
    jne .same
    cmp dword [pk_in], 0
    je .copy
.same:
    mov eax, esi
    jmp .r
.copy:
    mov ecx, esi
    call pk_seen
    jz .r
    mov eax, edi
    call op_uses
    mov r14d, eax
    mov ecx, [rbx + N_A]
    test r14d, 1
    jz .a
    call .part
.a:
    mov [L(0)], ecx
    mov ecx, [rbx + N_B]
    test r14d, 2
    jz .b
    call .part
.b:
    mov [L(4)], ecx
    mov ecx, [rbx + N_C]
    test r14d, 4
    jz .c
    call .part
.c:
    mov [L(8)], ecx
    mov [ins_at], r12d
    mov [rg_cur], r13d
    mov ecx, edi
    call nd_new
    mov cl, [rbx + N_FL]
    mov [rax + N_FL], cl
    mov cx, [rbx + N_AUX]
    mov [rax + N_AUX], cx
    mov ecx, [L(0)]
    mov [rax + N_A], ecx
    mov ecx, [L(4)]
    mov [rax + N_B], ecx
    mov ecx, [L(8)]
    mov [rax + N_C], ecx
    mov ecx, [rbx + N_D]
    mov [rax + N_D], ecx
    mov ecx, [rbx + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, [rbx + N_HI]
    mov [rax + N_HI], ecx
    mov ecx, esi
    call pk_note
    mov eax, edx
.r:
    ENDF
.part:
    test ecx, ecx
    jz .p_r
    push rcx
    call pk_get
    pop rcx
    mov ecx, eax
.p_r:
    ret

%ifdef PK_PAIRS
; dua angka 32 bit jadi satu lajur: bawah = separo ecx, atas = separo edx (0 = ga ada). r8d = 1: separo atasnya,
; udah dibenerin soalnya separo bawah itu bertanda -> eax
FUNC pk_pair
    mov esi, ecx
    mov edi, edx
    test r8d, r8d
    jnz .high
    ND rcx, esi
    mov eax, [rcx + N_LO]
    test eax, eax
    js .cut
    cmp dword [rcx + N_HI], 0xFFFF
    jle .cut_ok
.cut:
    mov ecx, 0xFFFF
    call pk_num
    mov r8d, eax
    mov ecx, O_AND
    mov edx, esi
    call pk_op
    mov esi, eax
.cut_ok:
    test edi, edi
    jz .r
    mov ecx, O_SHL
    mov edx, edi
    mov r8d, 16
    call pk_op
    jmp .join
.high:
    mov ecx, esi
    call .round
    mov ecx, O_SHR
    mov edx, eax
    mov r8d, 16
    call pk_op
    mov esi, eax
    test edi, edi
    jz .r
    mov ecx, edi
    call .round
    mov edi, eax
    mov ecx, 0xFFFF0000
    call pk_num
    mov r8d, eax
    mov ecx, O_AND
    mov edx, edi
    call pk_op
.join:
    mov r8d, eax
    mov ecx, O_OR
    mov edx, esi
    call pk_op
    mov esi, eax
.r:
    mov eax, esi
    ENDF
.round:
    push rcx
    mov ecx, 0x8000
    call pk_num
    pop rdx
    mov r8d, eax
    mov ecx, O_ADD
    jmp pk_op
%endif

; tempat nyisipin sebelum loop ecx, sebelum nilai awalnya disalin -> eax
pk_head:
    mov eax, ecx
.l:
    ND rcx, eax
    mov edx, [rcx + N_PREV]
    ND rcx, edx
    cmp byte [rcx + N_OP], O_ARG
    jne .r
    mov eax, edx
    jmp .l
.r:
    ret

; loop kosong baru di sini: mulai ecx, langkah edx, keluar pas counternya r8d. isinya ke pk_n
FUNC pk_new
    mov esi, edx
    mov edi, r8d
    call mk_const
    mov ebx, eax
    mov ecx, O_ARG
    call nd_new
    mov [rax + N_A], ebx
    mov [pk_n], edx
    mov ecx, O_LOOP
    call nd_new
    mov [pk_n + 4], edx
    mov [rax + N_D], esi
    mov dword [rax + N_HI], 0
    mov ecx, edi
    sub ecx, esi
    push rdx
    push rdx
    call mk_const
    pop rcx
    pop rcx
    ND rdx, ecx
    mov [rdx + N_A], eax
    call rg_open
    mov [pk_n + 16], eax
    mov ecx, O_PHI
    call nd_new
    mov [pk_n + 8], edx
    ND rcx, ebx
    mov ecx, [rcx + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, edi
    sub ecx, esi
    mov [rax + N_HI], ecx
    mov ecx, [pk_n]
    mov [rax + N_A], ecx
    ND rcx, ecx
    mov [rcx + N_B], edx
    mov ecx, [pk_n + 4]
    mov [rax + N_B], ecx
    mov dword [rax + N_D], -1
    ND rcx, ecx
    mov [rcx + N_C], edx
    mov ecx, esi
    call mk_const
    mov r8d, eax
    mov dword [pk_pf], 0
    mov ecx, O_ADD
    mov edx, [pk_n + 8]
    call pk_op
    mov [pk_n + 12], eax
    mov ebx, eax
    mov ecx, edi
    call mk_const
    mov r8d, eax
    mov ecx, O_CMP                  ; aux 0 = C_EQ
    mov edx, ebx
    call pk_op
    ND rcx, eax
    mov dword [rcx + N_LO], 0
    mov dword [rcx + N_HI], 1
    mov esi, eax
    mov ecx, O_IF
    call nd_new
    mov [rax + N_A], esi
    mov esi, edx
    xor ecx, ecx
    call rg_open
    mov ecx, O_BR
    call nd_new
    mov ecx, [pk_n + 4]
    mov [rax + N_B], ecx
    mov ecx, O_ELSE
    call nd_new
    mov edi, edx
    ND rcx, esi
    mov [rcx + N_B], edi
    call rg_close
    mov ecx, esi
    mov edx, edi
    call rg_open_else
    mov ecx, O_ENDIF
    call nd_new
    ND rcx, edi
    mov [rcx + N_B], edx
    call rg_close
    mov ecx, O_ENDLOOP
    call nd_new
    mov ecx, [pk_n + 4]
    mov [rax + N_B], ecx
    mov r8d, edx
    mov ecx, ebx
    mov edx, [pk_n + 8]
    call arg_new
    call rg_close
    mov ecx, O_EXIT
    call nd_new
    mov ecx, [pk_n + 4]
    mov [rax + N_B], ecx
    ND rcx, ecx
    mov [rcx + N_B], edx
    ENDF

; phi baru di loop ecx, nilai awalnya edx, bendera pk_pf -> eax. nilai putaran depannya nyusul (pk_next)
FUNC pk_phi
    mov esi, ecx
    mov edi, edx
    ND rcx, esi
    mov eax, [rcx + N_NEXT]
    mov r12d, [ins_at]
    mov r13d, [rg_cur]
    mov [ins_at], eax
    ND rdx, [rcx + N_C]
    mov eax, [rdx + N_RG]
    mov [rg_cur], eax
    mov ecx, O_PHI
    call nd_new
    mov ebx, edx
    mov [rax + N_B], esi
    mov ecx, [pk_pf]
    mov [rax + N_FL], cl
    mov ecx, edi
    mov edx, ebx
    mov r8d, esi
    call arg_new
    mov [ins_at], r12d
    mov [rg_cur], r13d
    mov eax, ebx
    ENDF
; putaran depannya phi ecx itu edx
pk_next:
    ND rax, ecx
    ND r8, [rax + N_B]
    ND r8, [r8 + N_B]
    mov r8d, [r8 + N_PREV]
    xchg ecx, edx
    jmp arg_new
%ifdef PK_PAIRS
; nilai edx pas keluar dari loop ecx (cuma satu jalan keluarnya) -> eax
FUNC pk_out
    mov esi, ecx
    mov edi, edx
    call pk_tail
    ND rcx, esi
    mov ebx, [rcx + N_B]
    ND rcx, ebx
    mov eax, [rcx + N_NEXT]
    mov edx, [rcx + N_RG]
    mov r12d, [ins_at]
    mov r13d, [rg_cur]
    mov [ins_at], eax
    mov [rg_cur], edx
    mov ecx, O_PHI
    call nd_new
    mov [rax + N_B], ebx
    ND rcx, edi
    mov cl, [rcx + N_FL]
    mov [rax + N_FL], cl
    mov ebx, edx
    mov ecx, edi
    mov r8d, [pk_br]
    call arg_new
    mov [ins_at], r12d
    mov [rg_cur], r13d
    mov eax, ebx
    ENDF

; index ke titipan yang jalan terus: loop edx di dalem loop ecx, tiap putaran dalemnya maju r8d elemen. nambahnya
; disisipin sebelum node r9d di region pk_t[3] -> eax = index di loop dalemnya, edx = node nambahnya
FUNC pk_walk
    mov esi, ecx
    mov edi, edx
    mov r14d, r8d
    mov r15d, r9d
    mov dword [pk_pf], 0
    xor ecx, ecx
    call mk_const
    mov ecx, esi
    mov edx, eax
    call pk_phi
    mov r12d, eax
    mov ecx, edi
    mov edx, eax
    call pk_phi
    mov r13d, eax
    mov ecx, r14d
    call mk_const
    push qword [ins_at]
    push qword [rg_cur]
    mov [ins_at], r15d
    mov ecx, [pk_t + 12]
    mov [rg_cur], ecx
    mov r8d, eax
    mov ecx, O_ADD
    mov edx, r13d
    call pk_op
    pop rcx
    mov [rg_cur], ecx
    pop rcx
    mov [ins_at], ecx
    mov ebx, eax
    mov ecx, r13d
    mov edx, eax
    call pk_next
    mov ecx, edi
    mov edx, ebx
    call pk_out
    mov ecx, r12d
    mov edx, eax
    call pk_next
    mov edx, ebx
    mov eax, r13d
    ENDF

; baca pasangan nomor esi di pk_q, langsung disebar: array ecx, index edx, tambahan r8d -> eax
pk_wide:
    push rbx
    push rsi
    push rdi
    push rdi
    mov ebx, ecx
    mov esi, edx
    mov edi, r8d
    mov ecx, O_LOAD
    call nd_new
    mov [rax + N_A], esi
    mov [rax + N_C], ebx
    mov [rax + N_D], edi
    mov word [rax + N_AUX], 1
    mov ecx, [pk_fl]
    mov [rax + N_FL], cl
    mov eax, edx
    pop rdi
    pop rdi
    pop rsi
    pop rbx
    ret
%endif

; simpen edx ke titipan: index ecx, elemen r8d, bendera pk_pf
pk_put:
    push rbx
    push rsi
    push rdi
    push rdi
    mov ebx, ecx
    mov esi, edx
    mov edi, r8d
    mov ecx, O_STORE
    call nd_new
    mov [rax + N_A], ebx
    mov [rax + N_B], esi
    call pk_arr
    mov [rax + N_C], ecx
    mov [rax + N_D], edi
    mov ecx, [pk_pf]
    mov [rax + N_FL], cl
    pop rdi
    pop rdi
    pop rsi
    pop rbx
    ret
; ecx = nomor variabel titipannya
pk_arr:
    mov ecx, dword [g_nvars]
    inc ecx
    ret

; loop baru sebelum loop j, di badan loop i: tempat nyisipinnya
pk_front:
    mov dword [pk_in], 1
    mov ecx, [pk_j]
    call pk_head
    mov [ins_at], eax
    mov eax, [pk_ri]
    mov [rg_cur], eax
    mov [pk_rgj], eax
    mov [pk_rgi], eax
    ret
%ifdef PK_PAIRS
; loop j baru sebelum loop i
pk_outer:
    mov dword [pk_in], 0
    mov ecx, [pk_i]
    call pk_head
    mov [ins_at], eax
    ND rcx, [pk_i]
    mov eax, [rcx + N_RG]
    mov [rg_cur], eax
    mov [pk_rgi], eax
    mov ecx, [pk_cj]
    mov edx, [pk_cj + 4]
    mov r8d, [pk_cj + 8]
    call pk_new
    mov eax, [pk_n]
    mov [pk_ati], eax
    ND rcx, [pk_j]
    mov ecx, [rcx + N_C]
    mov edx, [pk_n + 8]
    jmp pk_note
%endif

; index yang mulai nol, tiap putaran loop ecx maju r9d. nambahnya disisipin sebelum node edx di region r8d
; -> eax = index, edx = node nambahnya
FUNC pk_step
    mov edi, ecx
    mov esi, edx
    mov r12d, r8d
    mov r13d, r9d
    mov dword [pk_pf], 0
    xor ecx, ecx
    call mk_const
    mov edx, eax
    mov ecx, edi
    call pk_phi
    mov ebx, eax
    mov [ins_at], esi
    mov [rg_cur], r12d
    mov ecx, r13d
    call mk_const
    mov r8d, eax
    mov ecx, O_ADD
    mov edx, ebx
    call pk_op
    mov edi, eax
    mov ecx, ebx
    mov edx, eax
    call pk_next
    mov eax, ebx
    mov edx, edi
    ENDF

%ifdef PK_PAIRS
; loop baru sebelum loop i yang nitip semua pasangan y. ecx = vektor tiap putaran k, edx = mulainya
FUNC pk_fill, 16
    mov [L(0)], ecx
    mov eax, edx
    shr eax, 2
    inc eax
    mov [L(4)], eax                 ; elemen berikutnya (index array mulai dari 1)
    mov dword [pk_nm], 0
    cmp dword [pk_sw], 0
    je .full
    ; udah ditukar: cukup sejalur, sebelum loop j yang sekarang
    call pk_front
    call pk_newk
    mov [pk_atj], eax
    mov [pk_ati], eax
    mov eax, [pk_n + 16]
    mov [pk_rgk], eax
    call .step
    mov r9d, eax
    mov ecx, [pk_n + 4]
    mov edx, [pk_n + 12]
    mov r8d, [pk_rgk]
    call pk_step
    jmp .index
.full:
    call pk_outer
    mov eax, [pk_n + 4]
    mov [L(8)], eax
    mov eax, [pk_n + 16]
    mov [pk_rgj], eax
    mov [rg_cur], eax
    mov eax, [pk_n + 12]
    mov [ins_at], eax
    call pk_newk
    mov [pk_atj], eax
    mov eax, [pk_n + 4]
    mov [L(12)], eax
    mov eax, [pk_n + 16]
    mov [pk_rgk], eax
    mov [pk_t + 12], eax
    mov eax, [pk_n + 12]
    mov [pk_atk], eax
    mov r9d, eax
    mov ecx, [L(8)]
    mov edx, [L(12)]
    call .step
    mov r8d, eax
    call pk_walk
.index:
    mov r14d, eax                   ; index titipannya
    mov [pk_atk], edx
    xor esi, esi
.acc:
    xor edi, edi
.pair:
    mov ecx, esi
    mov edx, edi
    call pk_kind
    mov r12d, eax
    mov ecx, [r8 + 4]
    mov eax, [r8 + 12]
    test r9d, r9d
    jnz .two
    xor eax, eax
.two:
    mov [L(8)], eax
    call pk_get
    mov [L(12)], eax
    mov ecx, [L(8)]
    test ecx, ecx
    jz .one
    call pk_get
    mov [L(8)], eax
.one:
    mov eax, [pk_atk]
    mov [ins_at], eax
    mov eax, [pk_rgk]
    mov [rg_cur], eax
    mov eax, [pk_fl]
    mov [pk_pf], eax
    xor r8d, r8d
    call .store
    test r12d, 2
    jz .done
    mov r8d, 1
    call .store
.done:
    inc edi
    lea eax, [edi + edi]
    mov ecx, esi
    shl ecx, 4
    lea rdx, [pk_acc]
    cmp eax, [rdx + rcx + 8]
    jb .pair
    inc esi
    cmp esi, [pk_na]
    jb .acc
    mov dword [pk_pf], 0
    ENDF
.store:
    mov ecx, [L(12) + 8]
    mov edx, [L(8) + 8]
    push rcx
    call pk_pair
    pop rcx
    mov ecx, r14d
    mov edx, eax
    mov r8d, [L(4) + 8]
    push rcx
    call pk_put
    pop rcx
    call pk_lanes
    add [L(4) + 8], eax
    ret
.step:
    push rcx
    call pk_lanes
    pop rcx
    imul eax, [L(0) + 8]
    ret
; lajur 32 bit per vektor -> eax
pk_lanes:
    mov eax, 4
    test dword [pk_fl], FL_Y
    jz .r
    add eax, eax
.r:
    ret
%endif

; loop k baru di sini -> eax = arg awalnya
pk_newk:
    mov ecx, [pk_ck]
    mov edx, [pk_ck + 4]
    mov r8d, [pk_ck + 8]
    call pk_new
    ND rcx, [pk_k]
    mov ecx, [rcx + N_C]
    mov edx, [pk_n + 8]
    call pk_note
    mov eax, [pk_n]
    ret

%ifdef PK_PAIRS
; pasangan x (ecx, edx), r8d = 1: separo atas -> eax = nomornya di pk_q, dicatat kalo belum ada
pk_want:
    lea r9, [pk_q]
    xor eax, eax
.l:
    cmp eax, [pk_nq]
    jae .new
    cmp [r9], ecx
    jne .n
    cmp [r9 + 4], edx
    jne .n
    cmp [r9 + 8], r8d
    je .r
.n:
    add r9, 16
    inc eax
    jmp .l
.new:
    inc dword [pk_nq]
    mov [r9], ecx
    mov [r9 + 4], edx
    mov [r9 + 8], r8d
.r:
    ret

; penjumlah ecx + pasangan x nomor edx * titipan elemen r8d (index r9d) -> eax
pk_dot:
    push rbx
    push rsi
    push rdi
    push r9
    mov ebx, ecx
    mov esi, edx
    mov edi, r8d
    mov ecx, O_VDOT
    call nd_new
    mov [rax + N_A], ebx
    shl esi, 4
    lea rcx, [pk_q]
    mov ecx, [rcx + rsi + 12]
    mov [rax + N_B], ecx
    pop rcx
    mov [rax + N_C], ecx
    mov [rax + N_D], edi
    mov word [rax + N_AUX], PK_PMADD
    mov ecx, [pk_fl]
    mov [rax + N_FL], cl
    mov eax, edx
    pop rdi
    pop rsi
    pop rbx
    ret

; loop aslinya: ngitungnya dari titipan. ecx = vektor tiap putaran k, edx = mulainya
FUNC pk_main, 56
    mov [L(0)], ecx
    mov [L(4)], edx
    ; hitungannya ditaruh di ujung badan loop k
    mov ecx, [pk_k]
    call pk_tail
    ND rcx, [pk_if]
    mov r9d, [pk_if]
    mov eax, [rcx + N_A]
    cmp eax, [rcx + N_PREV]
    jne .at
    mov r9d, eax
.at:
    mov eax, [pk_rk]
    mov [pk_t + 12], eax
    call pk_lanes
    imul eax, [L(0)]
    shl eax, 2
    cmp dword [pk_sw], 0
    je .full
    mov ecx, [pk_k]
    mov edx, r9d
    mov r9d, eax
    mov r8d, [pk_rk]
    call pk_step
    jmp .index
.full:
    mov r8d, eax
    mov ecx, [pk_j]
    mov edx, [pk_k]
    call pk_walk
.index:
    mov r14d, eax                   ; index titipan y
    mov [L(12)], edx                ; semuanya disisipin sebelum ini
    mov eax, [pk_xm]
    cmp eax, PX_ROW
    jb .here
    je .row
    cmp eax, PX_AS_IS
    je .here
    call .strip
    jmp .here
.row:
    call .rows
.here:
    ; pasangan x di semua lajur
    xor esi, esi
.x_l:
    call .spot
    mov dword [pk_pf], 0
    mov eax, esi
    shl eax, 4
    lea rbx, [pk_q]
    add rbx, rax
    mov eax, [pk_xm]
    test eax, eax
    jnz .x_read
    mov ecx, [rbx]
    mov edx, [rbx + 4]
    mov r8d, [rbx + 8]
    call pk_pair
    jmp .x_put
.x_read:
    ND rcx, [rbx]
    cmp eax, PX_AS_IS
    jne .x_kept
    mov r8d, [rcx + N_D]
    mov edx, [pk_xa]
    mov ecx, [pk_xc]
    jmp .x_load
.x_kept:
    mov r8d, esi
    cmp eax, PX_ROW
    je .x_at
    mov r8d, [rcx + N_D]
    sub r8d, [pk_xd]
    add r8d, [rbx + 8]
.x_at:
    add r8d, [L(20)]
    mov edx, [L(24)]
    call pk_arr
    cmp eax, PX_WORDS
    jne .x_load
    inc ecx
.x_load:
    call pk_wide
    jmp .x_done
.x_put:
    mov edx, eax
    mov eax, [pk_fl]
    mov [pk_pf], eax
    mov ecx, O_VSPLAT
    xor r8d, r8d
    call pk_op
.x_done:
    mov [rbx + 12], eax
    inc esi
    cmp esi, [pk_nq]
    jb .x_l
    ; nol buat jumlah atasnya
    mov eax, [pk_fl]
    mov [pk_pf], eax
    mov ecx, [pk_k]
    call pk_head
    mov [ins_at], eax
    mov eax, [pk_rj]
    mov [rg_cur], eax
    xor ecx, ecx
    call mk_const
    mov ecx, O_VSPLAT
    mov edx, eax
    xor r8d, r8d
    call pk_op
    mov [L(28)], eax
    ; penjumlahnya satu-satu
    xor esi, esi
.acc:
    mov eax, esi
    shl eax, 4
    lea rbx, [pk_acc]
    add rbx, rax
    ND rcx, [rbx]
    ND rcx, [rcx + N_A]
    mov edx, [rcx + N_A]
    mov ecx, [pk_k]
    call pk_phi
    mov [L(32)], eax
    mov r12d, eax
    xor r13d, r13d
    cmp dword [rbx + 12], 0
    je .no_h
    mov ecx, [pk_k]
    mov edx, [L(28)]
    call pk_phi
    mov r13d, eax
.no_h:
    mov [L(36)], r13d
    call .spot
    xor edi, edi
.pair:
    call .kind
    mov r15d, eax
    call pk_x
    xor r8d, r8d
    call pk_want
    mov [L(40)], eax                ; separo bawah x
    mov ecx, r12d
    call .dot
    mov r12d, eax
    test r15d, 1
    jz .no_xh
    call .kind
    call pk_x
    mov r8d, 1
    call pk_want
    mov ecx, r13d
    call .dot
    mov r13d, eax
.no_xh:
    call .step
    test r15d, 2
    jz .no_yh
    mov eax, [L(40)]
    mov ecx, r13d
    call .dot
    mov r13d, eax
    call .step
.no_yh:
    call .more
    jb .pair
    mov ecx, [L(32)]
    mov edx, r12d
    call pk_next
    mov ecx, [pk_k]
    mov edx, r12d
    call pk_out
    mov r12d, eax
    test r13d, r13d
    jz .sum
    mov ecx, [L(36)]
    mov edx, r13d
    call pk_next
    mov ecx, [pk_k]
    mov edx, r13d
    call pk_out
    mov r13d, eax
.sum:
    ; di luar loop k: L + (H << 16)
    ND rcx, [pk_k]
    mov eax, [rcx + N_B]
    mov [L(44)], eax
.after:
    ND rcx, eax
    mov eax, [rcx + N_NEXT]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_PHI
    je .after
    mov [ins_at], eax
    mov [L(48)], eax
    mov eax, [pk_rj]
    mov [rg_cur], eax
    test r13d, r13d
    jz .swap
    mov ecx, O_SHL
    mov edx, r13d
    mov r8d, 16
    call pk_op
    mov ecx, O_ADD
    mov edx, r12d
    mov r8d, eax
    call pk_op
    mov r12d, eax
    ; yang tadinya baca hasil lama sekarang baca itu
.swap:
    ND rdi, [L(44)]
.old:
    mov eax, [rdi + N_NEXT]
    ND rdi, eax
    cmp byte [rdi + N_OP], O_PHI
    jne .next
    cmp eax, r12d
    je .old
    mov r13d, eax
    ND rcx, [rdi + N_A]
    mov eax, [rcx + N_A]
    call strip
    cmp eax, [rbx + 4]
    jne .old
    mov ecx, r13d
    mov edx, r12d
    mov r8d, [L(48)]
    call pk_swap
    jmp .old
.next:
    inc esi
    cmp esi, [pk_na]
    jb .acc
    mov dword [pk_pf], 0
    ENDF
.kind:
    mov ecx, esi
    mov edx, edi
    jmp pk_kind
; vektor titipan berikutnya
.step:
    call pk_lanes
    shl eax, 2
    add [L(4) + 8], eax
    ret
; pasangan berikutnya (edi) masih ada? b kalo iya
.more:
    inc edi
    mov ecx, esi
    shl ecx, 4
    lea rdx, [pk_acc]
    lea eax, [edi + edi]
    cmp eax, [rdx + rcx + 8]
    ret
.spot:
    mov eax, [L(12) + 8]
    mov [ins_at], eax
    mov eax, [pk_rk]
    mov [rg_cur], eax
    ret
; penjumlah ecx + pasangan nomor eax * titipan
.dot:
    mov edx, eax
    mov r8d, [L(4) + 8]
    mov r9d, r14d
    jmp pk_dot
; pasangan x satu baris dihitung sekali sebelum loop j
.rows:
    ; tiap putaran k tempatnya langkah k << geseran elemen
    xor r12d, r12d
.r_wide:
    mov eax, [pk_ck + 4]
    mov ecx, r12d
    shl eax, cl
    cmp eax, [pk_nq]
    jge .r_have
    inc r12d
    jmp .r_wide
.r_have:
    shl eax, 2
    imul eax, [pk_tk]
    mov ecx, eax
    call pk_room
    test eax, eax
    js .r_none
    shr eax, 2
    inc eax
    mov edx, [pk_ck]
    mov ecx, r12d
    shl edx, cl
    sub eax, edx
    mov [L(20) + 8], eax            ; elemen pasangan ke-0, sebelum ditambah index
    mov dword [pk_nm], 0
    mov dword [pk_in], 1
    mov dword [pk_pf], 0
    mov ecx, [pk_j]
    call pk_head
    mov [ins_at], eax
    mov eax, [pk_ri]
    mov [rg_cur], eax
    mov [pk_rgj], eax
    call pk_newk
    mov [pk_atj], eax
    mov eax, [pk_n + 12]
    mov [pk_atk], eax
    mov eax, [pk_n + 16]
    mov [pk_rgk], eax
    mov edx, [pk_n + 8]
    call .r_index
    mov r13d, eax
    xor esi, esi
.r_l:
    mov eax, esi
    shl eax, 4
    lea rbx, [pk_q]
    add rbx, rax
    mov ecx, [rbx]
    call pk_get
    mov edi, eax
    mov ecx, [rbx + 4]
    test ecx, ecx
    jz .r_one
    call pk_get
    mov ecx, eax
.r_one:
    mov edx, ecx
    mov ecx, edi
    mov r8d, [rbx + 8]
    call .r_spot
    call pk_pair
    mov ecx, r13d
    mov edx, eax
    mov r8d, [L(20) + 8]
    add r8d, esi
    call pk_put
    inc esi
    cmp esi, [pk_nq]
    jb .r_l
    ; di loop aslinya indexnya dari counter k juga
    mov eax, [L(12) + 8]
    mov [pk_atk], eax
    mov eax, [pk_rk]
    mov [pk_rgk], eax
    ND rcx, [pk_k]
    mov edx, [rcx + N_C]
    call .r_index
    mov [L(24) + 8], eax
    ret
.r_none:
    mov dword [pk_xm], PX_HERE
    ret
; sama, tapi x-nya urut di memori: satu vektor sekaligus. ujungnya kebaca (dan ketulis) kelebihan dikit, ga dipake
.strip:
    mov r12d, 1                     ; log2 byte per elemen titipan
    cmp dword [pk_xm], PX_WORDS
    je .s_size
    inc r12d
.s_size:
    call pk_lanes
    shl eax, 2
    mov ecx, r12d
    shr eax, cl
    mov r13d, eax                   ; elemen per vektor
    mov eax, [pk_tk]
    imul eax, [pk_ck + 4]
    add eax, r13d
    dec eax
    xor edx, edx
    div r13d
    imul eax, r13d
    mov r15d, eax                   ; elemen satu baris, dibuletin
    ; loop j sebelumnya (badan utama, ini sisanya) udah nyiapin yang sama persis?
    call .s_have
    jz .s_index
    mov eax, r15d
    cmp dword [pk_sw], 0
    je .s_one
    imul eax, [pk_tj]
.s_one:
    mov ecx, r12d
    shl eax, cl
    mov ecx, eax
    call pk_room
    test eax, eax
    js .r_none
    mov ecx, r12d
    shr eax, cl
    inc eax
    sub eax, [pk_ck]
    mov [L(20) + 8], eax
    mov [pk_old + 40], eax
    lea rdx, [pk_key]
    lea r8, [pk_old]
    mov ecx, 9
.s_keep:
    mov eax, [rdx + rcx * 4]
    mov [r8 + rcx * 4], eax
    dec ecx
    jns .s_keep
    mov dword [pk_nm], 0
    xor ebx, ebx                  ; index awal barisnya
    cmp dword [pk_sw], 0
    jne .s_nest
    call pk_front
    jmp .s_loop
    ; udah ditukar: semua baris sekalian, sebelum loop luarnya
.s_nest:
    call pk_outer
    mov eax, [pk_n + 16]
    mov [pk_rgj], eax
    mov ecx, [pk_n + 4]
    mov edx, [pk_n + 12]
    mov r8d, eax
    mov r9d, r15d
    call pk_step
    mov ebx, eax
    mov [ins_at], edx
    mov eax, [pk_rgj]
    mov [rg_cur], eax
.s_loop:
    mov ecx, [pk_ck]
    mov edx, r13d
    mov r8d, ecx
    add r8d, r15d
    call pk_new
    mov eax, [pk_n]
    mov [pk_atj], eax
    cmp dword [pk_sw], 0
    jne .s_at
    mov [pk_ati], eax
.s_at:
    mov eax, [pk_n + 12]
    mov [pk_atk], eax
    mov eax, [pk_n + 16]
    mov [pk_rgk], eax
    ND rcx, [pk_k]
    mov ecx, [rcx + N_C]
    mov edx, [pk_n + 8]
    call pk_note
    mov ecx, [pk_xa]
    call pk_get
    mov esi, eax
    call .r_spot
    mov ecx, O_LOAD
    call nd_new
    mov [rax + N_A], esi
    mov ecx, [pk_xc]
    mov [rax + N_C], ecx
    mov ecx, [pk_xd]
    mov [rax + N_D], ecx
    mov ecx, [pk_fl]
    mov esi, edx
    mov [pk_pf], ecx
    cmp r12d, 1
    jne .s_split
    or ecx, FL_L16
    mov [rax + N_FL], cl
    jmp .s_put
    ; lajur genap: separo bawah x1 sama x2. lajur ganjil: separo atasnya
.s_split:
    mov [rax + N_FL], cl
    mov ecx, O_VROT
    mov edx, esi
    xor r8d, r8d
    call pk_op
    ND rcx, eax
    mov word [rcx + N_AUX], 4
    mov edi, eax                    ; x2 x1 x4 x3 ..
    mov ecx, esi
    mov edx, edi
    xor r8d, r8d
    call pk_pair
    push rax
    push rax
    mov ecx, edi
    mov edx, esi
    mov r8d, 1
    call pk_pair
    mov edi, eax
    call pk_odd
    mov edx, eax
    mov ecx, O_SEL
    mov r8d, edi
    call pk_op
    pop rcx
    pop rcx
    mov esi, eax
    ND rax, esi
    mov [rax + N_C], ecx
.s_put:
    mov ecx, [pk_n + 8]
    test ebx, ebx
    jz .s_here
    mov eax, [pk_pf]
    push rax
    mov dword [pk_pf], 0
    mov edx, ecx
    mov r8d, ebx
    mov ecx, O_ADD
    call pk_op
    pop rcx
    mov [pk_pf], ecx
    mov ecx, eax
.s_here:
    mov edx, esi
    mov r8d, [L(20) + 8]
    call pk_put
    cmp r12d, 1
    jne .s_index
    ; array yang 16 bit
    ND rcx, [pk_atk]
    ND rcx, [rcx + N_PREV]
    inc dword [rcx + N_C]
    or byte [rcx + N_FL], FL_L16
    ; di loop aslinya: counter k, tambah awal barisnya kalo udah ditukar
.s_index:
    ND rcx, [pk_k]
    mov eax, [rcx + N_C]
    mov [L(24) + 8], eax
    cmp dword [pk_sw], 0
    je .s_r
    mov ecx, [pk_j]
    call pk_tail
    mov ecx, [pk_j]
    mov edx, [pk_if]
    mov r8d, [pk_rj]
    mov r9d, r15d
    call pk_step
    mov r8d, eax
    mov eax, [L(12) + 8]
    mov [ins_at], eax
    mov eax, [pk_rk]
    mov [rg_cur], eax
    mov ecx, O_ADD
    mov edx, [L(24) + 8]
    call pk_op
    mov [L(24) + 8], eax
.s_r:
    ret
; ciri titipan x yang dibutuhin -> pk_key. z kalo yang terakhir dibikin persis sama, mulainya ke L(20)
.s_have:
    lea rdi, [pk_key]
    mov eax, [pk_i]
    mov [rdi], eax
    mov eax, [pk_xm]
    mov [rdi + 4], eax
    mov eax, [pk_xc]
    mov [rdi + 8], eax
    mov eax, [pk_xi]
    mov [rdi + 12], eax
    mov eax, [pk_xd]
    mov [rdi + 16], eax
    mov eax, [pk_ck]
    mov [rdi + 20], eax
    mov eax, [pk_ck + 4]
    mov [rdi + 24], eax
    mov eax, [pk_ck + 8]
    mov [rdi + 28], eax
    mov eax, [pk_fl]
    mov [rdi + 32], eax
    mov dword [rdi + 36], 0
    cmp dword [pk_sw], 0
    je .h_same
    ; loop hasil tukarannya beda-beda, jadi yang dibandingin rumus indexnya. arraynya pasti ga ketulis
    mov eax, [pk_own]
    mov [rdi], eax
    ND rcx, [pk_k]
    mov eax, [rcx + N_C]
    mov [pk_pk], eax
    mov ecx, [pk_q]
    call pk_index
    test eax, eax
    jz .h_no
    mov eax, [pk_li]
    mov [rdi + 12], eax
    ND rcx, [pk_q]
    mov eax, [pk_l0]
    sub eax, [rcx + N_D]
    mov [rdi + 36], eax
.h_same:
    lea r8, [pk_old]
    mov ecx, 9
.h_l:
    mov eax, [rdi + rcx * 4]
    cmp eax, [r8 + rcx * 4]
    jne .h_r
    dec ecx
    jns .h_l
    mov eax, [pk_old + 40]
    mov [L(20) + 16], eax
    cmp dword [pk_sw], 0
    jne .h_yes
    ; asal arraynya ga ketulis di antaranya
    ND rcx, [pk_i]
    mov edx, [rcx + N_B]
.h_find:
    mov eax, [rcx + N_NEXT]
    cmp eax, edx
    je .h_r
    ND rcx, eax
    cmp byte [rcx + N_OP], O_STORE
    jne .h_find
    mov eax, [rcx + N_C]
    cmp eax, [pk_xc]
    jne .h_find
.h_no:
    mov dword [rdi], -1
    test rdi, rdi
.h_r:
    ret
.h_yes:
    cmp eax, eax
    ret
.r_spot:
    mov eax, [pk_atk]
    mov [ins_at], eax
    mov eax, [pk_rgk]
    mov [rg_cur], eax
    ret
; counter edx << r12d -> eax
.r_index:
    mov eax, edx
    test r12d, r12d
    jz .i_r
    call .r_spot
    mov ecx, O_SHL
    mov r8d, r12d
    jmp pk_op
.i_r:
    ret

; topeng simd yang nyala di lajur ganjil, ditaruh di luar loop baru -> eax
pk_odd:
    push qword [ins_at]
    push qword [rg_cur]
    mov eax, [pk_ati]
    mov [ins_at], eax
    mov eax, [pk_rgi]
    mov [rg_cur], eax
    xor ecx, ecx
    call mk_const
    mov edx, eax
    mov ecx, O_VSPLAT
    xor r8d, r8d
    call pk_op
    ND rcx, eax
    mov word [rcx + N_AUX], 1       ; 0 1 2 3 ..
    push rax
    mov ecx, 1
    call pk_num
    pop rdx
    push rax
    mov r8d, eax
    mov ecx, O_AND
    call pk_op
    mov edx, eax
    pop r8
    mov ecx, O_CMP
    call pk_op
    pop rcx
    mov [rg_cur], ecx
    pop rcx
    mov [ins_at], ecx
    ret

; mulai node r8d: yang baca node ecx jadi baca edx
FUNC pk_swap
    mov r12d, ecx
    mov r13d, edx
    mov esi, r8d
.l:
    cmp esi, H_LAST
    je .r
    ND rbx, esi
    mov esi, [rbx + N_NEXT]
    movzx eax, byte [rbx + N_OP]
    call op_uses
    test eax, 1
    jz .b
    cmp [rbx + N_A], r12d
    jne .b
    mov [rbx + N_A], r13d
.b:
    test eax, 2
    jz .c
    cmp [rbx + N_B], r12d
    jne .c
    mov [rbx + N_B], r13d
.c:
    test eax, 4
    jz .l
    cmp [rbx + N_C], r12d
    jne .l
    mov [rbx + N_C], r13d
    jmp .l
.r:
    ENDF
%endif

; ---- tuker urutan loop i sama j
; for i: for j: isi -> for j: for i: isi. abis ditukar, y yang dibaca satu putaran j cuma sejalur sempit: ditulis urut
; sekali ke titipan, muat di cache l1, terus dipake semua baris i. aslinya tiap baris i nyapu seluruh y, loncat-loncat.
; hasilnya sama persis kalo: ga ada nilai yang kebawa dari putaran i / j sebelumnya, yang ditulis ga dibaca di situ
; juga, dan tiap baris i nulisnya di tempat yang beda. urutan hitungan di dalem isinya ga disentuh, jadi pecahan juga
; aman.

; jumlahin node eax * edx ke pk_li .. pk_l0. eax = 0 kalo ada yang bukan counter / angka
FUNC pk_lin
    mov r12d, edx
    call strip
    mov rbx, rcx
    lea rdx, [pk_li]
    cmp eax, [pk_pi]
    je .add
    add rdx, 4
    cmp eax, [pk_pj]
    je .add
    add rdx, 4
    cmp eax, [pk_pk]
    je .add
    add rdx, 4
    movzx edi, byte [rbx + N_OP]
    cmp edi, O_CONST
    jne .op
    imul r12d, [rbx + N_LO]
.add:
    add [rdx], r12d
.yes:
    mov eax, 1
    jmp .r
.op:
    cmp edi, O_ADD
    je .two
    cmp edi, O_SUB
    je .two
    cmp edi, O_NEG
    je .neg
    cmp edi, O_SHL
    je .shl
    cmp edi, O_MUL
    jne .no
    mov eax, [rbx + N_B]
    call strip
    mov edx, [rbx + N_A]
    cmp byte [rcx + N_OP], O_CONST
    je .mul
    mov eax, [rbx + N_A]
    call strip
    mov edx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .no
.mul:
    imul r12d, [rcx + N_LO]
    mov eax, edx
    mov edx, r12d
    call pk_lin
    jmp .r
.shl:
    mov ecx, [rbx + N_C]
    mov edx, r12d
    shl edx, cl
    mov eax, [rbx + N_A]
    call pk_lin
    jmp .r
.neg:
    mov edx, r12d
    neg edx
    mov eax, [rbx + N_A]
    call pk_lin
    jmp .r
.two:
    mov eax, [rbx + N_A]
    mov edx, r12d
    call pk_lin
    test eax, eax
    jz .r
    mov eax, [rbx + N_B]
    mov edx, r12d
    cmp edi, O_ADD
    je .b
    neg edx
.b:
    call pk_lin
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; index node ecx (baca / nulis array) jadi pk_li .. pk_l0. eax = 0 kalo ga bisa
pk_index:
    ND rcx, ecx
    xor eax, eax
    mov [pk_li], eax
    mov [pk_lj], eax
    mov [pk_lk], eax
    mov eax, [rcx + N_D]
    mov [pk_l0], eax
    mov eax, [rcx + N_A]
    mov edx, 1
    test eax, eax
    jnz pk_lin
    mov eax, edx
    ret

; elemen yang disentuh node rcx sekaligus -> eax
pk_span:
    movzx edx, byte [rcx + N_FL]
    test edx, FL_VEC
    jz .one
    mov eax, edx
    and eax, FL_PD | FL_BYTE
    cmp eax, FL_FLT
    je .one
    mov ecx, edx
    shr ecx, 2
    and ecx, 3
    mov eax, 4
    cmp ecx, 3
    je .pd
    shl eax, cl
    jmp .y
.pd:
    mov eax, 2
.y:
    test edx, FL_Y
    jz .r
    add eax, eax
.r:
    ret
.one:
    mov eax, 1
    ret

; index * langkah * putaran (eax, edx, ecx) -> eax = jarak ujung ke ujung, bertanda. c kalo kelewatan 2^30.
; ecx rusak
pk_reach:
    IMULO eax, edx, .big
    IMULO eax, ecx, .big
    cmp eax, 0x40000000
    jg .big
    cmp eax, -0x40000000
    jl .big
    xor ecx, ecx
    add ecx, ecx
    ret
.big:
    mov ecx, -1
    add ecx, 1
    ret

; ada phi yang kepake selain counternya (edx), dari node ecx? nz kalo ada. eax = node sesudah phi-phinya
pk_carry:
.l:
    ND r8, ecx
    mov eax, ecx
    cmp byte [r8 + N_OP], O_PHI
    jne .none
    mov ecx, [r8 + N_NEXT]
    cmp eax, edx
    je .l
    test byte [r8 + N_FL], FL_LIVE
    jz .l
    ret
.none:
    cmp eax, eax
    ret

; loop i di ecx: kalo bisa dan ada gunanya, ditukar sama loop j di dalemnya. edx = 1: yang kepake udah ditandain
; -> eax = node sebelum lanjutannya (0 = ga jadi), edx = 1 kalo barusan / udah ditandain
FUNC pk_turn, 40
    mov [L(0)], edx
    mov [pk_i], ecx
    ND rbx, ecx
    mov eax, [rbx + N_C]
    test eax, eax
    jz .no
    mov [pk_pi], eax
    ND rcx, eax
    mov eax, [rcx + N_RG]
    mov [pk_ri], eax
    mov ecx, [pk_i]
    call pk_trip
    cmp eax, 16
    jl .no
    mov [pk_ci + 12], eax
    mov ecx, [pk_t]
    mov [pk_ci], ecx
    mov ecx, [pk_t + 4]
    mov [pk_ci + 4], ecx
    mov ecx, [pk_t + 8]
    mov [pk_ci + 8], ecx
    mov eax, [pk_if]
    mov [L(4)], eax
    call pk_calm
    test eax, eax
    jz .no
    ; isinya langsung cuma loop sama hitungan
    mov dword [pk_nj], 0
    mov esi, [rbx + N_NEXT]
.in:
    cmp esi, [rbx + N_B]
    je .in_done
    ND rcx, esi
    mov edi, esi
    mov esi, [rcx + N_NEXT]
    mov eax, [rcx + N_RG]
    cmp eax, [pk_ri]
    jne .in
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_ARG
    jbe .in
    cmp eax, O_ENDLOOP
    je .in
    cmp eax, O_EXIT
    je .in
    cmp eax, O_LOOP
    je .in_loop
    cmp eax, O_IF
    jne .no
    cmp edi, [L(4)]
    jne .no
    jmp .in
.in_loop:
    cmp dword [pk_nj], PK_NESTS
    jae .no
    mov ecx, edi
    call pk_trip
    test eax, eax
    jle .no
    mov ecx, [pk_nj]
    inc dword [pk_nj]
    shl ecx, 5
    lea rdx, [pk_js]
    add rdx, rcx
    mov [rdx], edi
    mov [rdx + 16], eax
    mov eax, [pk_t]
    mov [rdx + 4], eax
    mov eax, [pk_t + 4]
    mov [rdx + 8], eax
    mov eax, [pk_t + 8]
    mov [rdx + 12], eax
    ND rcx, edi
    mov eax, [rcx + N_C]
    mov [rdx + 20], eax
    jmp .in
.in_done:
    cmp dword [pk_nj], 0
    je .no
    call .worth
    test eax, eax
    jz .no
    call .apart
    test eax, eax
    jz .no
    ; ga ada yang kebawa antar putaran, atau dipake sesudahnya
    cmp dword [L(0)], 0
    jne .marked
    call mark_live
    mov dword [L(0)], 1
.marked:
    ND rbx, [pk_i]
    mov ecx, [rbx + N_NEXT]
    mov edx, [pk_pi]
    call pk_carry
    jnz .no
    ND rcx, [rbx + N_B]
    mov ecx, [rcx + N_NEXT]
    xor edx, edx
    call pk_carry
    jnz .no
    mov [L(8)], eax                 ; node sesudah loop i
    mov esi, [pk_nj]
    lea rdi, [pk_js]
.carry:
    ND rbx, [rdi]
    mov ecx, [rbx + N_NEXT]
    mov edx, [rdi + 20]
    call pk_carry
    jnz .no
    ND rcx, [rbx + N_B]
    mov ecx, [rcx + N_NEXT]
    xor edx, edx
    call pk_carry
    jnz .no
    add rdi, 32
    dec esi
    jnz .carry
    ; jadi
    mov ecx, [pk_i]
    mov [pk_own], ecx
    call pk_head
    mov [L(12)], eax
    xor esi, esi
.each:
    push qword [pk_i]
    push qword [pk_pi]
    push qword [pk_ri]
    push rsi
    mov ecx, esi
    mov edx, [L(12) + 32]
    call pk_flip
    pop rsi
    mov ecx, esi
    shl ecx, 5
    lea rdx, [pk_js]
    add rdx, rcx
    mov ecx, [rdx + 8]
    mov edx, [rdx + 16]
    push rsi
    call pk_panel
    pop rsi
    pop rcx
    mov [pk_ri], ecx
    pop rcx
    mov [pk_pi], ecx
    pop rcx
    mov [pk_i], ecx
    inc esi
    cmp esi, [pk_nj]
    jb .each
    ; loop i yang lama tinggal kerangka
    ND rcx, [L(12)]
    mov eax, [rcx + N_PREV]
    mov edx, [L(8)]
    ND rcx, eax
    mov [rcx + N_NEXT], edx
    ND rcx, edx
    mov [rcx + N_PREV], eax
    mov dword [pk_on], 1
    jmp .r
.no:
    xor eax, eax
.r:
    mov edx, [L(0)]
    ENDF

; ada y yang nyebar lebih gede dari cache, dibaca berulang tiap putaran i? eax = 1 kalo ada
.worth:
    xor esi, esi
.w_j:
    mov ecx, esi
    shl ecx, 5
    lea rdi, [pk_js]
    add rdi, rcx
    mov eax, [rdi + 20]
    mov [pk_pj], eax
    ND rcx, eax
    mov eax, [rcx + N_RG]
    mov [pk_rj], eax
    ND rbx, [rdi]
    mov r12d, [rbx + N_NEXT]
.w_k:
    cmp r12d, [rbx + N_B]
    je .w_next
    ND rcx, r12d
    mov r13d, r12d
    mov r12d, [rcx + N_NEXT]
    cmp byte [rcx + N_OP], O_LOOP
    jne .w_k
    mov eax, [rcx + N_RG]
    cmp eax, [pk_rj]
    jne .w_k
%ifdef PK_PAIRS
    ; yang bisa dipasang-pasangin 16 bit punya hitungan sendiri
    mov ecx, r13d
    mov edx, 1
    call pk_try
    cmp eax, 2
    je .w_no
    test eax, eax
    jnz .w_r
%endif
    mov ecx, r13d
    mov edx, [rdi + 8]
    mov r8d, [rdi + 16]
    call pk_loads
    test eax, eax
    jz .w_k
.w_r:
    ret
.w_next:
    inc esi
    cmp esi, [pk_nj]
    jb .w_j
.w_no:
    xor eax, eax
    ret

; yang ditulis: tiap baris i di tempatnya sendiri, dan ga dibaca di dalem situ. eax = 1 kalo iya
.apart:
    mov dword [pk_ns], 0
    mov dword [pk_pk], 0
    xor esi, esi
.a_j:
    mov ecx, esi
    shl ecx, 5
    lea rdi, [pk_js]
    add rdi, rcx
    mov eax, [rdi + 20]
    mov [pk_pj], eax
    ND rbx, [rdi]
    mov r12d, [rbx + N_NEXT]
.a_n:
    cmp r12d, [rbx + N_B]
    je .a_next
    ND rcx, r12d
    mov r13d, r12d
    mov r12d, [rcx + N_NEXT]
    cmp byte [rcx + N_OP], O_STORE
    jne .a_n
    mov ecx, r13d
    call pk_index
    test eax, eax
    jz .a_no
    ; dari mulai sampe mulai + langkah * (putaran - 1)
    mov eax, [pk_lj]
    mov ecx, [rdi + 4]
    imul ecx, eax
    add [pk_l0], ecx
    mov edx, [rdi + 8]
    mov ecx, [rdi + 16]
    dec ecx
    call pk_reach
    jc .a_no
    mov r14d, [pk_l0]
    mov r15d, r14d
    test eax, eax
    js .a_down
    add r15d, eax
    jmp .a_wide
.a_down:
    add r14d, eax
.a_wide:
    ND rcx, r13d
    call pk_span
    add r15d, eax
    dec r15d
    mov eax, [pk_ns]
    cmp eax, PK_STORS
    jae .a_no
    inc dword [pk_ns]
    shl eax, 4
    lea rdx, [pk_st]
    add rdx, rax
    ND rcx, r13d
    mov eax, [rcx + N_C]
    mov [rdx], eax
    mov eax, [pk_li]
    mov [rdx + 4], eax
    mov [rdx + 8], r14d
    mov [rdx + 12], r15d
    jmp .a_n
.a_next:
    inc esi
    cmp esi, [pk_nj]
    jb .a_j
    ; yang arraynya sama: gabungan lebarnya kurang dari jarak antar baris
    xor esi, esi
.a_s:
    cmp esi, [pk_ns]
    jae .a_read
    mov eax, esi
    inc esi
    shl eax, 4
    lea rdi, [pk_st]
    add rdi, rax
    mov r14d, [rdi + 8]
    mov r15d, [rdi + 12]
    lea rcx, [pk_st]
    mov edx, [pk_ns]
.a_o:
    mov eax, [rcx]
    cmp eax, [rdi]
    jne .a_o_n
    mov eax, [rcx + 4]
    cmp eax, [rdi + 4]
    jne .a_no
    cmp r14d, [rcx + 8]
    jle .a_lo
    mov r14d, [rcx + 8]
.a_lo:
    cmp r15d, [rcx + 12]
    jge .a_o_n
    mov r15d, [rcx + 12]
.a_o_n:
    add rcx, 16
    dec edx
    jnz .a_o
    sub r15d, r14d
    jo .a_no
    ; muternya index juga ga boleh nyampe ketemu lagi
    mov eax, [rdi + 4]
    mov edx, [pk_ci + 4]
    mov ecx, [pk_ci + 12]
    call pk_reach
    jc .a_no
    mov eax, [rdi + 4]
    imul eax, [pk_ci + 4]
    test eax, eax
    jns .a_abs
    neg eax
.a_abs:
    cmp eax, r15d
    jle .a_no
    jmp .a_s
.a_read:
    cmp dword [pk_ns], 0
    je .a_no
    ND rcx, [pk_i]
    mov edx, [rcx + N_B]
    mov eax, [rcx + N_NEXT]
.a_r:
    cmp eax, edx
    je .a_yes
    ND rcx, eax
    mov eax, [rcx + N_NEXT]
    cmp byte [rcx + N_OP], O_LOAD
    jne .a_r
    mov r8d, [rcx + N_C]
    lea rdi, [pk_st]
    mov ecx, [pk_ns]
.a_c:
    cmp r8d, [rdi]
    je .a_no
    add rdi, 16
    dec ecx
    jnz .a_c
    jmp .a_r
.a_yes:
    mov eax, 1
    ret
.a_no:
    xor eax, eax
    ret

; baca simd di loop k (ecx) yang isinya ga tergantung i, loncat-loncat tiap k, dan nyebar lebar kalo j jalan (langkah
; edx, r8d putaran). dicatat di pk_ld -> eax = berapa
FUNC pk_loads, 16
    mov [pk_k], ecx
    mov [L(0)], edx
    mov [L(4)], r8d
    mov dword [pk_nl], 0
    ND rbx, ecx
    mov eax, [rbx + N_C]
    test eax, eax
    jz .no
    mov [pk_pk], eax
    ND rcx, eax
    mov eax, [rcx + N_RG]
    mov [pk_rk], eax
    mov ecx, [pk_k]
    call pk_trip
    cmp eax, 8
    jl .no
    mov [pk_tk], eax
    mov esi, [rbx + N_NEXT]
.l:
    cmp esi, [rbx + N_B]
    je .done
    ND rcx, esi
    mov edi, esi
    mov esi, [rcx + N_NEXT]
    cmp byte [rcx + N_OP], O_LOAD
    jne .l
    cmp word [rcx + N_AUX], 0
    jne .l
    mov eax, [rcx + N_RG]
    cmp eax, [pk_rk]
    jne .l
    ; lajur double, atau 32 bit
    movzx eax, byte [rcx + N_FL]
    and eax, FL_PD | FL_BYTE
    cmp eax, FL_PD
    je .kind
    cmp eax, FL_VEC
    jne .l
.kind:
    mov ecx, edi
    call pk_index
    test eax, eax
    jz .l
    cmp dword [pk_li], 0
    jne .l
    ND rcx, edi
    mov ecx, [rcx + N_C]
    call el_size
    mov r12d, eax
    mov eax, [pk_lk]
    mov edx, [pk_t + 4]
    mov ecx, r12d
    call pk_reach
    jc .l
    call .abs
    cmp eax, 128
    jl .l
    mov ecx, [pk_tk]
    mov edx, 1
    call pk_reach
    jc .l
    mov r13d, eax
    mov eax, [pk_lj]
    imul eax, r12d
    mov edx, [L(0)]
    mov ecx, [L(4)]
    call pk_reach
    jc .l
    call .abs
    add eax, r13d
    cmp eax, PK_WIDE
    jl .l
    mov eax, [pk_nl]
    cmp eax, PK_LOADS
    jae .no
    inc dword [pk_nl]
    lea rdx, [pk_ld]
    mov [rdx + rax * 8], edi
    jmp .l
.no:
    mov dword [pk_nl], 0
.done:
    mov eax, [pk_nl]
    ENDF
.abs:
    test eax, eax
    jns .a_r
    neg eax
.a_r:
    ret

; loop j ke-ecx dipindah ke sepasang loop baru di depan node edx: j di luar, i di dalem
FUNC pk_flip, 40
    shl ecx, 5
    lea rbx, [pk_js]
    add rbx, rcx
    mov eax, [rbx]
    mov [pk_j], eax
    mov eax, [rbx + 20]
    mov [pk_pj], eax
    ND rcx, eax
    mov eax, [rcx + N_RG]
    mov [pk_rj], eax
    mov [ins_at], edx
    ND rcx, [pk_i]
    mov eax, [rcx + N_RG]
    mov [rg_cur], eax
    mov ecx, [rbx + 4]
    mov edx, [rbx + 8]
    mov r8d, [rbx + 12]
    call pk_new
    mov eax, [pk_n + 4]
    mov [L(0)], eax                 ; marker, counter, region loop luarnya
    mov eax, [pk_n + 8]
    mov [L(4)], eax
    mov eax, [pk_n + 16]
    mov [L(8)], eax
    mov [rg_cur], eax
    mov eax, [pk_n + 12]
    mov [ins_at], eax
    mov ecx, [pk_ci]
    mov edx, [pk_ci + 4]
    mov r8d, [pk_ci + 8]
    call pk_new
    ; isi loop j dipotong dari sesudah phi sampe sebelum lompatan ujungnya, ditempel ke dalem
    mov ecx, [pk_j]
    call pk_tail
    ND rcx, [pk_j]
.phi:
    mov esi, [rcx + N_NEXT]
    ND rcx, esi
    cmp byte [rcx + N_OP], O_PHI
    je .phi
    mov edi, [pk_if]
    ND rdx, edi
    mov r12d, [rdx + N_PREV]        ; potongannya: esi .. r12d
    mov eax, [rcx + N_PREV]
    mov [rdx + N_PREV], eax
    ND rcx, eax
    mov [rcx + N_NEXT], edi
    mov r13d, [pk_n + 12]
    ND rdx, r13d
    mov eax, [rdx + N_PREV]
    mov [rdx + N_PREV], r12d
    ND rcx, r12d
    mov [rcx + N_NEXT], r13d
    ND rcx, eax
    mov [rcx + N_NEXT], esi
    ND rcx, esi
    mov [rcx + N_PREV], eax
    mov [L(12)], eax                ; node sebelum potongannya
    ; yang ga kepake dibuang
.dead:
    cmp esi, r13d
    je .remap
    ND rcx, esi
    mov esi, [rcx + N_NEXT]
    movzx eax, byte [rcx + N_OP]
    mov rdx, rcx
    cmp eax, O_ARG
    ja .dead
    jne .plain
    ND rdx, [rcx + N_B]
.plain:
    test byte [rdx + N_FL], FL_LIVE
    jnz .dead
    call nd_unlink
    jmp .dead
    ; counternya yang baru. hitungan yang tadinya di badan loop i disalin ke depannya
.remap:
    ND rcx, [L(12)]
    mov esi, [rcx + N_NEXT]
    mov dword [pk_nm], 0
    mov dword [pk_in], 0
    mov dword [pk_rk], -1
    mov eax, [pk_rj]
    mov [L(16)], eax
    mov dword [pk_rj], -1
    mov [pk_ati], esi
    mov eax, [pk_n + 16]
    mov [pk_rgi], eax
    mov ecx, [pk_pi]
    mov edx, [pk_n + 8]
    call pk_note
.node:
    cmp esi, r13d
    je .done
    ND rbx, esi
    mov esi, [rbx + N_NEXT]
    mov eax, [rbx + N_RG]
    mov ecx, [pk_n + 16]
    cmp eax, [L(16)]
    jne .deep
    mov [rbx + N_RG], ecx
    jmp .args
.deep:
    ND rdx, eax
    mov eax, [rdx + RG_PAR]
    cmp eax, [L(16)]
    jne .args
    mov [rdx + RG_PAR], ecx
.args:
    movzx eax, byte [rbx + N_OP]
    call op_uses
    mov edi, eax
    test edi, 1
    jz .b
    mov ecx, [rbx + N_A]
    call .new
    mov [rbx + N_A], ecx
.b:
    test edi, 2
    jz .c
    mov ecx, [rbx + N_B]
    call .new
    mov [rbx + N_B], ecx
.c:
    test edi, 4
    jz .node
    mov ecx, [rbx + N_C]
    call .new
    mov [rbx + N_C], ecx
    jmp .node
.done:
    ; sekarang yang di luar j: y-nya bisa dititip per jalur
    mov eax, [L(0)]
    mov [pk_i], eax
    mov eax, [L(4)]
    mov [pk_pj], eax
    mov eax, [L(8)]
    mov [pk_ri], eax
    mov eax, [pk_n + 4]
    mov [pk_j], eax
    mov eax, [pk_n + 16]
    mov [pk_rj], eax
    mov eax, [pk_n + 8]
    mov [pk_pi], eax
    ENDF
.new:
    test ecx, ecx
    jz .n_r
    cmp ecx, [pk_pj]
    je .n_j
    ND rdx, ecx
    mov eax, [rdx + N_RG]
    cmp eax, [pk_ri]
    jne .n_r
    call pk_get
    mov ecx, eax
.n_r:
    ret
.n_j:
    mov ecx, [L(4) + 8]
    ret

; tiap loop k di badan loop i yang baru (pk_j): y-nya ditulis urut dulu ke titipan sebelum loop itu, terus dibaca dari
; situ. ecx, edx = langkah sama putaran loop j (sekarang di luar)
FUNC pk_panel, 40
    mov [L(0)], ecx
    mov [L(4)], edx
    ND rbx, [pk_j]
    mov esi, [rbx + N_NEXT]
.l:
    ND rbx, [pk_j]
    cmp esi, [rbx + N_B]
    je .r
    ND rcx, esi
    mov edi, esi
    mov esi, [rcx + N_NEXT]
    cmp byte [rcx + N_OP], O_LOOP
    jne .l
    mov eax, [rcx + N_RG]
    cmp eax, [pk_rj]
    jne .l
%ifdef PK_PAIRS
    mov ecx, edi
    mov edx, 2
    call pk_try
    cmp eax, 1
    je .l
%endif
    mov ecx, edi
    mov edx, [L(0)]
    mov r8d, [L(4)]
    call pk_loads
    test eax, eax
    jz .l
    mov eax, [pk_t]
    mov [pk_ck], eax
    mov eax, [pk_t + 4]
    mov [pk_ck + 4], eax
    mov eax, [pk_t + 8]
    mov [pk_ck + 8], eax
    ; satu macem lajur aja
    ND rcx, [pk_ld]
    movzx eax, byte [rcx + N_FL]
    and eax, ~FL_LIVE
    mov [L(8)], eax
    call pk_span
    mov [L(12)], eax                ; elemen per vektor
    xor r12d, r12d
    xor r13d, r13d
    lea rdi, [pk_ld]
.same:
    mov edx, [rdi + r12 * 8]
    ND rcx, edx
    movzx eax, byte [rcx + N_FL]
    and eax, ~FL_LIVE
    cmp eax, [L(8)]
    jne .other
    mov [rdi + r13 * 8], edx
    inc r13d
.other:
    inc r12d
    cmp r12d, [pk_nl]
    jb .same
    mov [pk_nl], r13d
    call pk_arr
    mov r12d, 2                     ; log2 byte per elemen
    mov eax, [L(8)]
    and eax, FL_PD
    cmp eax, FL_PD
    jne .ints
    inc r12d
    add ecx, 2
.ints:
    mov [L(16)], ecx                ; array titipannya
    mov eax, r13d
    imul eax, [L(12)]
    mov [L(20)], eax                ; elemen tiap putaran k
    imul eax, [pk_tk]
    mov ecx, r12d
    shl eax, cl
    mov ecx, eax
    call pk_room
    test eax, eax
    js .l
    mov ecx, r12d
    shr eax, cl
    inc eax
    mov [L(24)], eax                ; index array mulai dari 1
    ; yang nulis
    mov dword [pk_nm], 0
    call pk_front
    call pk_newk
    mov [pk_atj], eax
    mov [pk_ati], eax
    mov eax, [pk_n + 16]
    mov [pk_rgk], eax
    mov ecx, [pk_n + 4]
    mov edx, [pk_n + 12]
    mov r8d, eax
    mov r9d, [L(20)]
    call pk_step
    mov r14d, eax
    mov [pk_atk], edx
    xor r12d, r12d
.put:
    lea rdi, [pk_ld]
    mov ecx, [rdi + r12 * 8]
    call pk_get
    mov edx, eax
    mov eax, [pk_atk]
    mov [ins_at], eax
    mov eax, [pk_rgk]
    mov [rg_cur], eax
    mov eax, [L(8)]
    mov [pk_pf], eax
    mov r8d, r12d
    imul r8d, [L(12)]
    add r8d, [L(24)]
    mov ecx, r14d
    call pk_put
    ND rcx, [pk_atk]
    ND rcx, [rcx + N_PREV]
    mov eax, [L(16)]
    mov [rcx + N_C], eax
    inc r12d
    cmp r12d, [pk_nl]
    jb .put
    ; yang baca
    mov ecx, [pk_k]
    call pk_tail
    mov ecx, [pk_k]
    mov edx, [pk_if]
    mov r8d, [pk_rk]
    mov r9d, [L(20)]
    call pk_step
    xor r12d, r12d
.get:
    lea rdi, [pk_ld]
    ND rcx, [rdi + r12 * 8]
    mov [rcx + N_A], eax
    mov dword [rcx + N_B], 0
    mov edx, [L(16)]
    mov [rcx + N_C], edx
    mov edx, r12d
    imul edx, [L(12)]
    add edx, [L(24)]
    mov [rcx + N_D], edx
    inc r12d
    cmp r12d, [pk_nl]
    jb .get
    jmp .l
.r:
    ENDF
