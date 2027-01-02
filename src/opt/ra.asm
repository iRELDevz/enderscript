; rapihin IR terakhir, terus bagi-bagi register.
; tiap node punya 4 titik waktu: +0 baca operand, +1 rusak register, +2 tulis hasil.
; register = deretan bit waktu kepake. nilai yang paling sering dipake per panjang hidupnya milih duluan.

%define SG_START 0
%define SG_END   4
%define SG_PREV  8
%define SG_ELSE  12     ; cabang else tempat potongan ini mulai (0 = potongan utama)
%define SG_SIZE  16

%define NBUCKET 1024

; yang diisi emitter tiap cpu lewat cpu_info
%define CI_EARLY 1      ; hasilnya ditulis sebelum semua operand kebaca

BSS
wk_base  resq 1         ; antrian kerja (di arena)
wk_top   resq 1
ra_bits  resq 1
ra_words resd 1         ; dword per register
ra_npos  resd 1
ra_spill resd 1         ; ada nilai yang ga kebagian register
ra_vslot resd 1         ; kotak simd yang udah kepake di unit ini
ra_vlow  resd 1         ; 1 = simd yang nilainya tetap ngalah, dapet register paling belakangan
ra_vspill resd 1        ; nilai simd ga kebagian register: unitnya diulang tanpa simd
ra_parked resd 1        ; berapa kali ra_park udah nitip nilai simd ke memori
ra_tight resd 1         ; 1 = register bantu disisihin
ra_frame resd 1         ; byte stack yang kepake unit ini
frame_max resd 1
seg_top  resd 1
seg_end  resd 1
ci_late  resd 1         ; register yang rusak di tengah instruksi
ci_first resd 1         ; register yang rusak sebelum operand kebaca
ci_flag  resd 1
ci_out   resd 1         ; register hasil bawaan instruksinya (-1 = bebas)
bucket   resd NBUCKET
CODE

; tandain semua yang kepake mulai dari node efek. N_USE = berapa kali dipake
FUNC mark_live
    mov ecx, [ir_top]
    shr ecx, 2
    add ecx, 64
    call ir_bytes
    mov [wk_base], rax
    mov [wk_top], rax
    mov esi, H_FIRST
.scan:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .done
    push rsi
    add rsi, [ir]
    movzx eax, byte [rsi + N_OP]
    cmp eax, O_INPUT
    je .root
    cmp eax, O_IF
    jae .root
    ; huruf teks: biar ga kepake, indexnya tetep harus dicek
    cmp eax, O_STREQ
    jne .next
    cmp byte [rsi + N_AUX], SQ_CHAR
    je .root
    cmp byte [rsi + N_AUX], SQ_CHARF
    je .root
    cmp byte [rsi + N_AUX], SQ_FLAT
    jne .next
.root:
    or byte [rsi + N_FL], FL_LIVE
    call .operands
.drain:
    mov rdi, [wk_top]
    cmp rdi, [wk_base]
    je .next
    sub rdi, 4
    mov [wk_top], rdi
    mov esi, [rdi]
    add rsi, [ir]
    call .operands
    jmp .drain
.next:
    pop rsi
    jmp .scan
.done:
    ENDF

; operand node rsi
.operands:
    movzx eax, byte [rsi + N_OP]
    cmp eax, O_DIV
    je .o_div
    cmp eax, O_MOD
    je .o_div
    cmp eax, O_GCD
    je .o_div
    cmp eax, O_CHECK
    jne .o_go
    ; index yang pasti >= 1 cukup dibandingin sekali
    mov eax, [rsi + N_A]
    add rax, [ir]
    cmp dword [rax + N_LO], 1
    jl .o_zero
    or byte [rsi + N_FL], FL_UNS
    jmp .o_go
.o_zero:
    ; yang bisa salah cuma nol
    cmp dword [rax + N_LO], 0
    jne .o_go
    mov ecx, [rsi + N_C]
    cmp [rax + N_HI], ecx
    jg .o_go
    or byte [rsi + N_FL], FL_M1
    jmp .o_go
.o_div:
    mov eax, [rsi + N_A]
    add rax, [ir]
    mov ecx, [rsi + N_B]
    add rcx, [ir]
    mov edx, [rax + N_LO]
    test edx, edx
    js .o_neg
    cmp dword [rcx + N_LO], 0
    jl .o_go
    or byte [rsi + N_FL], FL_UNS
    jmp .o_go
.o_neg:
    cmp edx, INT_MIN
    jne .o_go
    cmp dword [rcx + N_LO], -1
    jg .o_go
    cmp dword [rcx + N_HI], -1
    jl .o_go
    or byte [rsi + N_FL], FL_M1
.o_go:
    movzx eax, byte [rsi + N_OP]
    call op_uses
    mov ebx, eax
    test ebx, 1
    jz .o_b
    mov eax, [rsi + N_A]
    call .use
    mov [rsi + N_A], eax
.o_b:
    test ebx, 2
    jz .o_c
    mov eax, [rsi + N_B]
    call .use
    mov [rsi + N_B], eax
.o_c:
    test ebx, 4
    jz .o_phi
    mov eax, [rsi + N_C]
    call .use
    mov [rsi + N_C], eax
.o_phi:
    cmp byte [rsi + N_OP], O_PHI
    jne .o_r
    mov esi, [rsi + N_A]
.o_arg:
    test esi, esi
    jz .o_r
    add rsi, [ir]
    or byte [rsi + N_FL], FL_LIVE
    mov eax, [rsi + N_A]
    call .use
    mov [rsi + N_A], eax
    mov esi, [rsi + N_C]
    jmp .o_arg
.o_r:
    ret

; eax = node yang dipake -> eax = node aslinya
.use:
    test eax, eax
    jz .u_r
    call strip
    inc dword [rcx + N_USE]
    test byte [rcx + N_FL], FL_LIVE
    jnz .u_r
    or byte [rcx + N_FL], FL_LIVE
    mov rdi, [wk_top]
    mov [rdi], eax
    add qword [wk_top], 4
.u_r:
    ret

; eax = op -> eax = bit operand yang isinya node (1 = a, 2 = b, 4 = c)
op_uses:
    lea rcx, [use_tab]
    movzx eax, byte [rcx + rax]
    ret
RODATA
use_tab:
    db 0, 0, 0                      ; - const loadv
    db 3, 3, 3, 3, 3, 3             ; add sub mul and or xor
    db 1, 1, 1, 1                   ; neg shl shr sar
    db 3, 3, 3, 7                   ; div mod cmp sel
    db 1, 1, 0, 3, 3, 1, 3          ; load pi phi mulh vquo sqrt gcd
    db 0, 3, 3, 3, 3, 3, 1, 3, 1    ; fconst fadd fsub fmul fdiv fneg i2f fcmp f2i
    db 1, 1                         ; vsplat vsum
    db 7, 3, 1, 3, 3, 1, 7, 1, 3    ; input streq vlast vacc vmm vrot vdot vrev vmix
    db 1, 1, 0, 0, 0, 0, 0, 0, 0, 0 ; arg if else endif loop endloop exit block endblk br
    db 1, 3, 3, 1                   ; storev store check divchk
    db 0, 1, 1, 1, 1, 3, 1, 3       ; ptext pint pbool pstr strset strcpy instr fill
    db 1, 0, 0, 3, 1, 7             ; ret deep flush stradd strrep cut
    times 128 - ($ - use_tab) db 0
CODE_AFTER_RODATA

; x / k sama x % k dengan k yang sama: baginya sekali aja, sisanya x - hasil * k.
; (x / j) % k juga nyambung sama x / (j * k). pembaginya boleh variabel, asal nodenya sama
; daftarnya dibaca urut, jadi yang ketemu duluan pasti udah kehitung kalo regionnya masih seinduk
SD_MAX equ 64
BSS
sd_tab resd SD_MAX * 4          ; node bagi / sisa bagi, node hasil baginya (0 = belum ada), x sama k-nya
CODE
; x / k atau x % k di rcx -> eax = x aslinya, edx = k. (y / j) % k dianggap y sama j * k.
; k-nya bukan konstanta: edx = nodenya, x-nya ditandain + 1
sd_key:
    push rbx
    push rsi
    mov rbx, rcx
    mov eax, [rbx + N_B]
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .const
    mov esi, eax
    mov eax, [rbx + N_A]
    call strip
    inc eax
    jmp .r
.const:
    mov esi, [rcx + N_LO]
    mov eax, [rbx + N_A]
    call strip
    cmp byte [rcx + N_OP], O_DIV
    jne .r
    mov rbx, rcx
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .r
    mov edx, [rcx + N_LO]
    cmp edx, 0
    jle .r
    cmp esi, 0
    jle .r
    IMULO edx, esi, .r
    mov esi, edx
    mov eax, [rbx + N_A]
    call strip
.r:
    mov edx, esi
    pop rsi
    pop rbx
    ret

; x % k (node rbx) paling banyak cuma ngurangin k sekali? z kalo iya. k-nya di ecx
mod_once:
    ND rax, [rbx + N_B]
    cmp byte [rax + N_OP], O_CONST
    jne .r
    mov ecx, [rax + N_LO]
    cmp ecx, 0
    jle .no
    ND rax, [rbx + N_A]
    cmp dword [rax + N_LO], 0
    jl .r
    mov eax, [rax + N_HI]
    sub eax, ecx
    cmp eax, ecx
    jge .no
    cmp eax, eax
.r:
    ret
.no:
    test ecx, ecx
    jnz .r
    inc ecx
    ret

FUNC share_div, 8
    mov esi, H_FIRST
    xor edi, edi                    ; banyaknya yang udah lewat
.l:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .r
    mov ebx, esi
    add rbx, [ir]
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_DIV
    je .div
    cmp eax, O_MOD
    jne .l
.div:
    test byte [rbx + N_FL], FL_VEC
    jnz .l
    cmp eax, O_MOD
    jne .shared
    call mod_once
    jz .once
.shared:
    mov rcx, rbx
    call sd_key
    mov r12d, edx
    mov r13d, eax
    lea r14, [sd_tab]
    mov r15d, edi
    cmp r15d, SD_MAX
    jbe .find
    mov r15d, SD_MAX
.find:
    test r15d, r15d
    jz .add
    cmp [r14 + 12], r12d
    jne .next
    cmp [r14 + 8], r13d
    jne .next
    ND rcx, [r14]
    ; satu bagi, satu sisa
    movzx eax, byte [rcx + N_OP]
    cmp al, [rbx + N_OP]
    je .next
    ; region yang dulu harus induknya region sekarang
    mov edx, [rcx + N_RG]
    mov eax, [rbx + N_RG]
.up:
    cmp eax, edx
    je .hit
    add rax, [ir]
    mov eax, [rax + RG_PAR]
    test eax, eax
    jnz .up
.next:
    add r14, 16
    dec r15d
    jmp .find
.once:
    ; x < k ? x : x - k
    mov [ins_at], esi
    neg ecx
    call mk_const
    mov ecx, O_ADD
    call .copy
    mov r12d, edx
    mov ecx, O_CMP
    mov eax, [rbx + N_B]
    call .copy
    mov word [rax + N_AUX], C_LT
    mov byte [rbx + N_OP], O_SEL
    mov eax, [rbx + N_A]
    mov [rbx + N_B], eax
    mov [rbx + N_A], edx
    mov [rbx + N_C], r12d
    jmp .l
.add:
    mov eax, edi
    and eax, SD_MAX - 1
    shl eax, 4
    lea rcx, [sd_tab]
    add rcx, rax
    mov [rcx], esi
    mov dword [rcx + 4], 0
    mov [rcx + 8], r13d
    mov [rcx + 12], r12d
    inc edi
    jmp .l
.hit:
    mov eax, [r14 + 4]
    test eax, eax
    jnz .have
    mov eax, [r14]
    cmp byte [rcx + N_OP], O_DIV
    je .have
    ; sisa baginya duluan: baginya dibikin tepat sebelum dia, jangkauannya nyontek
    call .new_div
    mov ecx, [r14]
    mov [L(0)], eax
    add rcx, [ir]
    mov r8d, eax
    mov r9d, [r14]
    call .to_sub
    mov eax, [L(0)]
.have:
    mov [r14 + 4], eax
    cmp byte [rbx + N_OP], O_DIV
    jne .rem
    ; pake hasil yang udah ada
    mov byte [rbx + N_OP], O_PI
    mov [rbx + N_A], eax
    mov dword [rbx + N_B], 0
    mov word [rbx + N_AUX], 0
    jmp .l
.rem:
    mov rcx, rbx
    mov r8d, eax
    mov r9d, esi
    call .to_sub
    jmp .l
.r:
    ENDF

; node op ecx sebelum node rbx, isinya x-nya rbx sama eax -> rax / edx
.copy:
    push rax
    push rax
    call nd_raw
    pop rcx
    pop rcx
    mov [rax + N_B], ecx
    mov ecx, [rbx + N_A]
    mov [rax + N_A], ecx
    mov ecx, [rbx + N_RG]
    mov [rax + N_RG], ecx
    mov dword [rax + N_LO], INT_MIN
    mov dword [rax + N_HI], INT_MAX
    jmp nd_link

; bikin node bagi sebelum node sisa bagi rcx -> eax
.new_div:
    push rbx
    push rsi
    mov rbx, rcx
    mov rax, rcx
    sub rax, [ir]
    mov [ins_at], eax
    mov ecx, O_DIV
    call nd_raw
    mov ecx, [rbx + N_A]
    mov [rax + N_A], ecx
    mov ecx, [rbx + N_B]
    mov [rax + N_B], ecx
    mov ecx, [rbx + N_RG]
    mov [rax + N_RG], ecx
    mov dword [rax + N_LO], INT_MIN
    mov dword [rax + N_HI], INT_MAX
    mov esi, edx
    call nd_link
    ; langsung dari x, ga usah nunggu x / j
    mov rcx, rbx
    call sd_key
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .direct
    cmp edx, [rcx + N_LO]
    je .direct
    mov eax, [rbx + N_A]
    call strip
    mov eax, [rcx + N_A]
    ND rcx, esi
    mov [rcx + N_A], eax
    mov ecx, edx
    call mk_const
    ND rcx, esi
    mov [rcx + N_B], eax
.direct:
    mov eax, esi
    pop rsi
    pop rbx
    ret

; node sisa bagi rcx (nomor r9d) jadi x + hasil * -k, atau x - hasil * k. r8d = node hasil baginya
.to_sub:
    push rbx
    push rsi
    mov rbx, rcx
    mov esi, r8d
    mov [ins_at], r9d
    mov eax, [rbx + N_B]
    mov byte [rbx + N_OP], O_SUB
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .times
    mov byte [rbx + N_OP], O_ADD
    mov ecx, [rcx + N_LO]
    neg ecx
    call mk_const
.times:
    push rax
    push rax
    mov ecx, O_MUL
    call nd_raw
    pop rcx
    pop rcx
    mov [rax + N_B], ecx
    mov [rax + N_A], esi
    mov ecx, [rbx + N_RG]
    mov [rax + N_RG], ecx
    mov dword [rax + N_LO], INT_MIN
    mov dword [rax + N_HI], INT_MAX
    mov esi, edx
    call nd_link
    mov [rbx + N_B], esi
    pop rsi
    pop rbx
    ret

; beberapa sel sejajar dengan perbandingan yang sama (best = v, tempat = i): yang nimpa isi perbandingannya
; ditaruh paling belakang, biar ga butuh salinan
FUNC ra_sels
    mov esi, H_FIRST
.l:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
.again:
    cmp esi, H_LAST
    je .r
    ND rbx, esi
    cmp byte [rbx + N_OP], O_SEL
    jne .l
    mov edi, [rbx + N_PREV]
    ND r12, edi
    cmp byte [r12 + N_OP], O_SEL
    jne .l
    mov eax, [rbx + N_A]
    cmp eax, [r12 + N_A]
    jne .l
    ND rdx, eax
    cmp byte [rdx + N_OP], O_CMP
    jne .l
    mov al, [rbx + N_FL]
    or al, [r12 + N_FL]
    test al, FL_VEC
    jnz .l
    cmp [rbx + N_B], edi
    je .l
    cmp [rbx + N_C], edi
    je .l
    mov rcx, r12
    call .hits
    jnz .l
    mov rcx, rbx
    call .hits
    jz .l
    ; tuker tempat
    mov eax, [r12 + N_PREV]
    mov ecx, [rbx + N_NEXT]
    mov [rbx + N_PREV], eax
    mov [rbx + N_NEXT], edi
    mov [r12 + N_PREV], esi
    mov [r12 + N_NEXT], ecx
    ND rdx, eax
    mov [rdx + N_NEXT], esi
    ND rdx, ecx
    mov [rdx + N_PREV], edi
    mov esi, ecx
    jmp .again
.r:
    ENDF
; z kalo sel rcx makai isi perbandingan rdx. angka ga diitung
.hits:
    mov eax, [rcx + N_B]
    call .hit
    jz .h_r
    mov eax, [rcx + N_C]
.hit:
    mov r8d, eax
    add r8, [ir]
    cmp byte [r8 + N_OP], O_CONST
    je .h_no
    cmp eax, [rdx + N_A]
    je .h_r
    cmp eax, [rdx + N_B]
.h_r:
    ret
.h_no:
    mov eax, 1
    test eax, eax
    ret

; counter yang cuma dipake buat ngitung putaran dibalik jadi turun ke nol: mentoknya keliatan dari
; pengurangannya sendiri, jadi ga usah dibandingin lagi sama batasnya. kalo yang dipake selalu
; counter + k yang sama (langkah = langkah + 1), counternya digeser sekalian
FUNC ra_down, 8
    xor r15d, r15d
    mov esi, H_FIRST
.l:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .done
    ND rdi, esi
    cmp byte [rdi + N_OP], O_LOOP
    jne .l
    mov ecx, [rdi + N_C]
    test ecx, ecx
    jz .l
    ND rbx, ecx
    cmp byte [rbx + N_OP], O_PHI
    jne .l
    test byte [rbx + N_FL], FL_LIVE
    jz .l
    test byte [rbx + N_FL], FL_VEC
    jnz .l
    mov dword [L(0)], 0
    cmp dword [rbx + N_USE], 1
    je .alone
    cmp dword [rbx + N_USE], 2
    jne .l
    mov dword [L(0)], 1
.alone:
    ND r12, [rbx + N_A]             ; ARG nilai awal
    mov eax, [r12 + N_C]
    test eax, eax
    jz .l
    ND rdx, eax
    cmp dword [rdx + N_C], 0
    jne .l
    mov r14d, [rdx + N_A]
    ND r13, r14d                    ; counter + langkah
    cmp byte [r13 + N_OP], O_ADD
    jne .l
    cmp dword [r13 + N_USE], 2
    jne .l
    cmp [r13 + N_A], ecx
    jne .l
    ND rax, [r13 + N_B]
    cmp byte [rax + N_OP], O_CONST
    jne .l
    ; yang satunya lagi harus perbandingan sama batasnya
    mov rbx, r13
    mov ecx, 40
.find:
    dec ecx
    jz .l
    mov eax, [rbx + N_NEXT]
    cmp eax, H_LAST
    je .l
    ND rbx, eax
    cmp byte [rbx + N_OP], O_CMP
    jne .find
    cmp [rbx + N_A], r14d
    jne .find
    ; yang udah mati masih nyangkut di daftar, itu bukan batas loopnya
    test byte [rbx + N_FL], FL_LIVE
    jz .find
    cmp word [rbx + N_AUX], C_NE
    ja .l
    ; batasnya dari luar loop?
    ND rdx, [rbx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    je .limit
    mov eax, [rdi + N_RG]
.up:
    cmp eax, [rdx + N_RG]
    je .limit
    ND rcx, eax
    mov eax, [rcx + RG_PAR]
    test eax, eax
    jnz .up
    jmp .l
.limit:
    cmp dword [L(0)], 0
    jne .shift
    ; mulai dari batas - awal
    mov eax, [r12 + N_A]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .l
    mov ecx, [rcx + N_LO]
    neg ecx
    cmp byte [rdx + N_OP], O_CONST
    jne .var
    add ecx, [rdx + N_LO]
    call mk_const
    jmp .have
.var:
    mov r14d, [rbx + N_B]
    cmp byte [rdx + N_OP], O_ADD
    jne .add
    ND rax, [rdx + N_B]
    cmp byte [rax + N_OP], O_CONST
    jne .add
    add ecx, [rax + N_LO]
    mov r14d, [rdx + N_A]
.add:
    mov eax, r14d
    test ecx, ecx
    jz .have
    call mk_const
    mov r8d, eax
    mov eax, [rdi + N_RG]
    mov [rg_cur], eax
    ; sebelum semua nilai awal loopnya disalin
    mov eax, esi
.front:
    mov [ins_at], eax
    ND rcx, eax
    mov eax, [rcx + N_PREV]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_ARG
    je .front
    mov [r12 + N_LO], r8d
    mov ecx, O_ADD
    call nd_new
    mov [rax + N_A], r14d
    mov ecx, [r12 + N_LO]
    mov [rax + N_B], ecx
    mov dword [r12 + N_LO], INT_MIN
    mov dword [rax + N_LO], INT_MIN
    mov dword [rax + N_HI], INT_MAX
    mov eax, edx
.have:
    mov [r12 + N_A], eax
    ND rcx, [rdi + N_C]
    mov dword [rcx + N_LO], INT_MIN
    mov dword [rcx + N_HI], INT_MAX
    mov dword [r13 + N_LO], INT_MIN
    mov dword [r13 + N_HI], INT_MAX
    ND rcx, [r13 + N_B]
    mov ecx, [rcx + N_LO]
    neg ecx
    call mk_const
    mov [r13 + N_B], eax
    xor ecx, ecx
    call mk_const
    mov [rbx + N_B], eax
    inc r15d
    mov ecx, esi
    call ra_twin
    jmp .l
.shift:
    ; semuanya harus angka
    cmp byte [rdx + N_OP], O_CONST
    jne .l
    ND rax, [r12 + N_A]
    cmp byte [rax + N_OP], O_CONST
    jne .l
    mov r8d, [rdi + N_C]
    mov ecx, esi
    mov r9d, 400
.sh_l:
    dec r9d
    jz .l
    ND rcx, ecx
    mov ecx, [rcx + N_NEXT]
    cmp ecx, H_LAST
    je .l
    cmp ecx, r14d
    je .sh_l
    ND rax, ecx
    test byte [rax + N_FL], FL_LIVE
    jz .sh_l
    cmp byte [rax + N_OP], O_ADD
    jne .sh_l
    cmp [rax + N_A], r8d
    jne .sh_l
    ND rdx, [rax + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .l
    mov r14d, [rdx + N_LO]
    ; node itu jadi counternya sendiri
    mov byte [rax + N_OP], O_PI
    mov dword [rax + N_B], 0
    mov ecx, [rax + N_LO]
    mov edx, [rax + N_HI]
    ND rax, r8d
    mov [rax + N_LO], ecx
    mov [rax + N_HI], edx
    mov dword [r13 + N_LO], INT_MIN
    mov dword [r13 + N_HI], INT_MAX
    ND rcx, [r12 + N_A]
    mov ecx, [rcx + N_LO]
    add ecx, r14d
    call mk_const
    mov [r12 + N_A], eax
    ND rcx, [rbx + N_B]
    mov ecx, [rcx + N_LO]
    add ecx, r14d
    call mk_const
    mov [rbx + N_B], eax
    inc r15d
    jmp .l
.done:
    test r15d, r15d
    jz .r
    call ra_recount
.r:
    ENDF

; hitung ulang siapa dipake siapa
ra_recount:
    mov eax, H_FIRST
.reset:
    add rax, [ir]
    mov dword [rax + N_USE], 0
    and byte [rax + N_FL], ~FL_LIVE & 0xFF
    mov eax, [rax + N_NEXT]
    cmp eax, H_LAST
    jne .reset
    jmp mark_live

; s + x1 + x2 + .. + xn di satu putaran jadi s + (x1 + x2 + .. + xn): yang nunggu putaran sebelumnya
; tinggal satu tambah, jadi cpu bisa ngerjain beberapa putaran barengan
FUNC ra_sums, 8
    xor r15d, r15d
    mov esi, H_FIRST
.l:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .done
    ND rdi, esi
    cmp byte [rdi + N_OP], O_PHI
    jne .l
    test byte [rdi + N_FL], FL_LIVE
    jz .l
    test byte [rdi + N_FL], FL_VEC
    jnz .l
    ND rax, [rdi + N_A]
    mov eax, [rax + N_C]
    test eax, eax
    jz .l
    ND rax, eax
    cmp dword [rax + N_C], 0
    jne .l
    mov r12d, [rax + N_A]           ; nilai buat putaran depan
    ; ditelusuri dari ujungnya sampai ketemu s
    mov ebx, r12d
    ND r14, r12d
    mov r14d, [r14 + N_RG]
    xor r13d, r13d
.walk:
    ND rax, ebx
    cmp byte [rax + N_OP], O_ADD
    jne .l
    test byte [rax + N_FL], FL_VEC
    jnz .l
    cmp [rax + N_RG], r14d
    jne .l
    cmp ebx, r12d
    je .last
    cmp dword [rax + N_USE], 1
    jne .l
.last:
    inc r13d
    mov ebx, [rax + N_A]
    cmp ebx, esi
    jne .walk
    cmp r13d, 4
    jb .l
    ; rax = s + x1. pemakainya tinggal x1
    mov [L(0)], rax
    mov ecx, [rax + N_B]
    ND rdx, ecx
    cmp byte [rdx + N_OP], O_CONST  ; angka ga bisa di kiri
    je .l
    ND rbx, r12d
.find:
    ND rdx, [rbx + N_A]
    cmp rdx, [L(0)]
    je .found
    mov dword [rdx + N_LO], INT_MIN
    mov dword [rdx + N_HI], INT_MAX
    mov rbx, rdx
    jmp .find
.found:
    mov [rbx + N_A], ecx
    ; yang paling ujung dipecah: jumlahnya dulu, baru ditambah ke s
    mov [ins_at], r12d
    mov [rg_cur], r14d
    mov ecx, O_ADD
    call nd_new
    mov dword [rax + N_LO], INT_MIN
    mov dword [rax + N_HI], INT_MAX
    ND rbx, r12d
    mov ecx, [rbx + N_A]
    mov [rax + N_A], ecx
    mov ecx, [rbx + N_B]
    mov [rax + N_B], ecx
    mov [rbx + N_A], esi
    mov [rbx + N_B], edx
    inc r15d
    jmp .l
.done:
    test r15d, r15d
    jz .r
    call ra_recount
.r:
    ENDF

; counter loop ecx barusan jadi turun ke nol. ada penghitung lain yang turunnya bareng dan cuma dipake
; buat alamat? numpang counternya aja, bedanya masuk ke angka alamatnya
FUNC ra_twin, 24
    mov esi, ecx
    ND rdi, ecx
    mov r12d, [rdi + N_C]
    ND rax, r12d
    call .start
    mov [L(0)], eax
    mov [L(4)], edx
    mov r13d, 60
.l:
    dec r13d
    jz .r
    mov ecx, [rdi + N_NEXT]
    cmp ecx, H_LAST
    je .r
    ND rdi, ecx
    cmp byte [rdi + N_OP], O_PHI
    jne .l
    cmp [rdi + N_B], esi
    jne .l
    cmp ecx, r12d
    je .l
    test byte [rdi + N_FL], FL_VEC
    jnz .l
    mov r14d, ecx
    ; langkahnya sama?
    ND rax, r12d
    call .step
    jnz .l
    mov r15d, edx
    mov rax, rdi
    call .step
    jnz .l
    cmp edx, r15d
    jne .l
    mov rax, rdi
    call .start
    cmp eax, [L(0)]
    jne .l
    sub edx, [L(4)]
    mov r15d, edx                   ; bedanya
    ; semua pemakainya alamat, angkanya ga kegedean
    mov dword [L(8)], 1
    mov ebx, esi
    mov edx, 600
.u:
    call .access
    jz .u_done
    inc dword [L(8)]
    mov eax, [rcx + N_D]
    add eax, r15d
    jo .l
    add eax, FOLD_MAX
    cmp eax, FOLD_MAX * 2
    ja .l
    jmp .u
.u_done:
    mov eax, [L(8)]
    cmp eax, [rdi + N_USE]
    jne .l
    mov ebx, esi
    mov edx, 600
.set:
    call .access
    jz .l
    mov [rcx + N_A], r12d
    add [rcx + N_D], r15d
    jmp .set
.r:
    ENDF
; akses berikutnya sesudah ebx yang alamatnya r14d -> rcx. z kalo abis
.access:
    dec edx
    jz .a_r
    ND rcx, ebx
    mov ebx, [rcx + N_NEXT]
    cmp ebx, H_LAST
    je .a_r
    ND rcx, ebx
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_LOAD
    je .a_go
    cmp eax, O_STORE
    jne .access
.a_go:
    cmp [rcx + N_A], r14d
    jne .access
    test ebx, ebx
.a_r:
    ret
; nilai awal phi rax = node eax (0 = ga ada) + angka edx
.start:
    ND rax, [rax + N_A]
    mov eax, [rax + N_A]
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .s_num
    cmp byte [rcx + N_OP], O_ADD
    jne .s_node
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .s_node
    mov eax, [rcx + N_A]
    push rdx
    push rdx
    call strip
    pop rdx
    pop rdx
    mov edx, [rdx + N_LO]
    ret
.s_node:
    xor edx, edx
    ret
.s_num:
    mov edx, [rcx + N_LO]
    xor eax, eax
    ret
; phi rax tiap putaran ditambah angka edx doang? z kalo iya
.step:
    mov r8, rax
    ND rax, [rax + N_A]
    mov eax, [rax + N_C]
    test eax, eax
    jz .st_no
    ND rax, eax
    cmp dword [rax + N_C], 0
    jne .st_r
    ND rax, [rax + N_A]
    cmp byte [rax + N_OP], O_ADD
    jne .st_r
    ND rcx, [rax + N_A]
    cmp rcx, r8
    jne .st_r
    ND rcx, [rax + N_B]
    mov edx, [rcx + N_LO]
    cmp byte [rcx + N_OP], O_CONST
.st_r:
    ret
.st_no:
    inc eax
    ret

; kondisi ecx hampir selalu edx (0 / 1). kalo itu artinya semua bagiannya juga selalu sama, dites satu-satu aja:
; cpu-nya ga bakal salah tebak, dan ga usah dikumpulin dulu di register. eax = 1 kalo jadi
FUNC ra_chain
    mov esi, edx
    ND rbx, ecx
    test byte [rbx + N_FL], FL_VEC
    jnz .no
    cmp dword [rbx + N_USE], 1
    jne .no
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_CMP
    je .cmp
    ; 'and' yang benar atau 'or' yang salah
    mov ecx, O_OR
    sub ecx, esi
    cmp eax, ecx
    jne .no
    mov eax, [rbx + N_A]
    call .bool
    jnz .no
    mov eax, [rbx + N_B]
    call .bool
    jnz .no
    or byte [rbx + N_FL], FL_FUSE
    mov word [rbx + N_AUX], CH_MARK
    mov edi, [rbx + N_A]
    call .leaf
    mov edi, [rbx + N_B]
    call .leaf
    jmp .yes
    ; dibanding nol
.cmp:
    movzx eax, word [rbx + N_AUX]
    cmp eax, C_NE
    ja .no
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .no
    cmp dword [rcx + N_LO], 0
    jne .no
    mov edx, eax
    xor edx, 1
    xor edx, esi
    mov ecx, [rbx + N_A]
    call ra_chain
    test eax, eax
    jz .no
    or byte [rbx + N_FL], FL_FUSE
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; node eax isinya cuma 0 / 1? z kalo iya
.bool:
    ND rcx, eax
    mov eax, [rcx + N_LO]
    cmp byte [rcx + N_OP], O_FCMP
    je .b_r
    cmp byte [rcx + N_OP], O_CONST
    je .b_no
    test byte [rcx + N_FL], FL_VEC
    jnz .b_r
    or eax, [rcx + N_HI]
    cmp eax, 1
.b_r:
    ret
.b_no:
    test rcx, rcx
    ret
.leaf:
    mov ecx, edi
    mov edx, esi
    call ra_chain
    test eax, eax
    jnz .l_r
    ND rcx, edi
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_FCMP
    je .l_cmp
    cmp eax, O_CMP
    jne .l_r
.l_cmp:
    inc dword [rcx + N_MAP]
    mov eax, [rcx + N_MAP]
    cmp eax, [rcx + N_USE]
    jne .l_r
    or byte [rcx + N_FL], FL_FUSE
.l_r:
    ret

%ifdef CPU_ARM64
; kondisi ecx = a or b or .. / a and b and ..? cmp yang pertama, sisanya ccmp, jadi lompatannya cuma satu dan ga
; ada yang dikumpulin di register. eax = 1 kalo jadi
FUNC ra_flags
    test ecx, ecx
    jz .no
    mov esi, ecx
    xor edx, edx
    xor r13d, r13d                  ; perbandingan keberapa
    mov r12d, -1                    ; jenisnya: 1 = or
    call .gate
    jz .no
    cmp r12d, -1
    je .no
    mov ecx, esi
    call .walk
    jnz .no
    cmp r13d, 6
    ja .no
    xor r13d, r13d
    mov ecx, esi
    call .mark
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; node ecx (edx = 1: dibalik) and / or yang jenisnya sama? nz kalo iya: rcx = nodenya, edx = dibalik apa ga
.gate:
    add rcx, [ir]
    cmp dword [rcx + N_USE], 1
    jne .g_no
    test byte [rcx + N_FL], FL_VEC | FL_FUSE
    jnz .g_no
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_CMP
    jne .g_op
    ; (rantai) == 0
    movzx eax, word [rcx + N_AUX]
    cmp eax, C_NE
    ja .g_no
    xor eax, 1
    xor edx, eax
    ND r8, [rcx + N_B]
    cmp byte [r8 + N_OP], O_CONST
    jne .g_no
    cmp dword [r8 + N_LO], 0
    jne .g_no
    mov ecx, [rcx + N_A]
    jmp .gate
.g_op:
    sub eax, O_AND
    cmp eax, 1
    ja .g_no
    xor eax, edx
    cmp r12d, -1
    je .g_new
    cmp eax, r12d
    jne .g_no
.g_new:
    mov r8, rcx
    mov r9d, eax
    mov eax, [r8 + N_A]
    call .bool
    jnz .g_bad
    mov eax, [r8 + N_B]
    call .bool
    jnz .g_bad
    mov r12d, r9d
    mov rcx, r8
    test rcx, rcx
    ret
.g_bad:
    mov rcx, r8
.g_no:
    xor eax, eax
    test eax, eax
    ret
.bool:
    ND rcx, eax
    mov eax, [rcx + N_LO]
    cmp byte [rcx + N_OP], O_FCMP
    je .b_r
    cmp byte [rcx + N_OP], O_CONST
    je .b_no
    test byte [rcx + N_FL], FL_VEC
    jnz .b_r
    or eax, [rcx + N_HI]
    cmp eax, 1
.b_r:
    ret
.b_no:
    test rcx, rcx
    ret
; semua ujung rantai ecx bisa? z kalo iya
.walk:
    push rcx
    push rdx
    call .gate
    jz .w_leaf
    pop rax
    pop rax
    push rcx
    push rdx
    mov ecx, [rcx + N_A]
    call .walk
    pop rdx
    pop rcx
    jnz .w_r
    mov ecx, [rcx + N_B]
    jmp .walk
.w_leaf:
    pop rdx
    pop rcx
    inc r13d
    add rcx, [ir]
    cmp byte [rcx + N_OP], O_FCMP
    jne .w_yes
    cmp r13d, 1                     ; pecahan cuma boleh yang paling depan
    ret
.w_yes:
    cmp eax, eax
.w_r:
    ret
.mark:
    push rcx
    push rdx
    call .gate
    jz .m_leaf
    pop rax
    pop rax
    ; pembungkus (rantai) == 0 ikut ditandain
.m_wrap:
    add rax, [ir]
    or byte [rax + N_FL], FL_FUSE
    cmp rax, rcx
    je .m_gate
    mov eax, [rax + N_A]
    jmp .m_wrap
.m_gate:
    mov word [rcx + N_AUX], CH_FLAG
    push rcx
    push rdx
    mov ecx, [rcx + N_A]
    call .mark
    pop rdx
    pop rcx
    mov ecx, [rcx + N_B]
    jmp .mark
.m_leaf:
    pop rdx
    pop rcx
    inc r13d
    add rcx, [ir]
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_FCMP
    je .m_cmp
    cmp eax, O_CMP
    jne .m_r
.m_cmp:
    cmp r13d, 1
    je .m_first
    mov dword [rcx + N_C], 1        ; ccmp ga bisa ngetes bit
.m_first:
    inc dword [rcx + N_MAP]
    mov eax, [rcx + N_MAP]
    cmp eax, [rcx + N_USE]
    jne .m_r
    or byte [rcx + N_FL], FL_FUSE
.m_r:
    ret
%endif

; hasil block (fungsi yang ditempel) selalu angka pasti, terus cuma dipake if persis di belakangnya: yang keluar
; dari block langsung lompat ke cabang yang bener, ga usah dititipin ke register terus dites lagi.
; block c = if-nya, br sama endblk c = 1 (cabang benar) / 2 (cabang salah), kondisi if-nya jadi 0
FUNC ra_thread, 8
    mov esi, H_FIRST
.l:
    ND rbx, esi
    mov esi, [rbx + N_NEXT]
    cmp esi, H_LAST
    je .r
    ND rbx, esi
    cmp byte [rbx + N_OP], O_ENDBLK
    jne .l
    mov edi, [rbx + N_NEXT]
    ND r12, edi
    cmp byte [r12 + N_OP], O_PHI
    jne .l
    cmp dword [r12 + N_USE], 1
    jne .l
    xor r13d, r13d
    mov eax, [r12 + N_NEXT]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CMP
    jne .if
    ; if hasilnya <banding> angka
    cmp [rcx + N_A], edi
    jne .l
    cmp dword [rcx + N_USE], 1
    jne .l
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .l
    mov r13, rcx
    mov edi, eax
    mov eax, [rcx + N_NEXT]
    ND rcx, eax
.if:
    cmp byte [rcx + N_OP], O_IF
    jne .l
    cmp [rcx + N_A], edi
    jne .l
    mov r14d, eax
    ; semua yang nyampe sini bawa angka?
    xor r15d, r15d
    mov edi, [r12 + N_A]
.arg:
    test edi, edi
    jz .args
    ND rdx, edi
    mov edi, [rdx + N_C]
    mov eax, [rdx + N_A]
    call strip
    cmp byte [rcx + N_OP], O_CONST
    jne .l
    call .jump
    cmp rdx, rbx
    je .arg
    cmp byte [rdx + N_OP], O_BR
    jne .l
    mov eax, [rbx + N_B]
    cmp [rdx + N_B], eax
    jne .l
    inc r15d
    jmp .arg
.args:
    mov edi, [rbx + N_B]
    mov eax, edi
.br:
    ND rcx, eax
    mov eax, [rcx + N_NEXT]
    cmp eax, esi
    je .brs
    ND rcx, eax
    cmp byte [rcx + N_OP], O_BR
    jne .br
    cmp [rcx + N_B], edi
    jne .br
    dec r15d
    jmp .br
.brs:
    test r15d, r15d
    jnz .l
    mov edi, [r12 + N_A]
.set:
    test edi, edi
    jz .sets
    ND rdx, edi
    mov eax, [rdx + N_A]
    call strip
    mov eax, [rcx + N_LO]
    test r13, r13
    jz .bool
    push rbx
    push rsi
    push rdi
    push r12
    mov rsi, rcx
    ND rdi, [r13 + N_B]
    movzx ebx, word [r13 + N_AUX]
    mov r12d, O_CMP
    call fold_const
    pop r12
    pop rdi
    pop rsi
    pop rbx
.bool:
    mov r8d, 1
    test eax, eax
    jnz .side
    inc r8d
.side:
    ND rdx, edi
    mov rcx, rdx
    mov edi, [rdx + N_C]
    call .jump
    mov [rdx + N_C], r8d
    call nd_unlink
    jmp .set
.sets:
    mov rcx, r12
    call nd_unlink
    test r13, r13
    jz .cond
    mov rcx, r13
    call nd_unlink
.cond:
    ND rcx, r14d
    xor eax, eax
    mov [rcx + N_A], eax
    mov [rcx + N_AUX], ax
    ND rcx, [rbx + N_B]
    mov [rcx + N_C], r14d
    jmp .l
.r:
    ENDF
; salinan rdx punya siapa -> rdx = br / marker penutupnya
.jump:
    ND rdx, [rdx + N_NEXT]
    cmp byte [rdx + N_OP], O_ARG
    je .jump
    ret

; buang yang ga kepake dari daftar, gabung perbandingan ke pemakainya, kasih nomor posisi
FUNC ra_clean
    mov esi, H_FIRST
.l:
    mov ebx, esi
    add rbx, [ir]
    mov esi, [rbx + N_NEXT]
    cmp esi, H_LAST
    je .fuse
    mov ebx, esi
    add rbx, [ir]
    test byte [rbx + N_FL], FL_LIVE
    jz .drop
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_CONST
    je .drop
    cmp eax, O_PI
    je .drop
    mov dword [rbx + N_MAP], 0
    jmp .l
.drop:
    mov eax, [rbx + N_PREV]
    mov ecx, [rbx + N_NEXT]
    mov edx, eax
    add rdx, [ir]
    mov [rdx + N_NEXT], ecx
    add rcx, [ir]
    mov [rcx + N_PREV], eax
    mov esi, eax
    jmp .l
.fuse:
    call ra_thread
%ifndef CPU_ARM64
    ; a[i] = a[i] + x: langsung di memorinya
    mov esi, H_FIRST
.m1:
    call .step
    jz .m_done
    cmp byte [rbx + N_OP], O_STORE
    jne .m1
    test byte [rbx + N_FL], FL_VEC
    jnz .m1
    mov ecx, [rbx + N_C]
    call el_size
    cmp eax, 4
    jne .m1
    mov ecx, [rbx + N_B]
    call .single
    jne .m1
    mov r13, rcx
    mov r12d, 1
    movzx eax, byte [r13 + N_OP]
    cmp eax, O_ADD
    je .m_add
    cmp eax, O_SUB
    jne .m1
    inc r12d
.m_add:
    mov ecx, [r13 + N_A]
    mov r14d, [r13 + N_B]
    call .m_load
    je .m_go
    cmp r12d, 1
    jne .m1
    mov ecx, [r13 + N_B]
    mov r14d, [r13 + N_A]
    call .m_load
    jne .m1
.m_go:
    ; dari dibaca sampai disimpen ga boleh ada yang ngisi array itu
    mov edx, ecx
    mov ecx, [rbx + N_PREV]
.m_back:
    cmp ecx, edx
    je .m_do
    ND r8, ecx
    mov ecx, [r8 + N_PREV]
    movzx eax, byte [r8 + N_OP]
    cmp eax, O_PUREEND
    jbe .m_back
    cmp eax, O_CHECK
    je .m_back
    cmp eax, O_DIVCHK
    je .m_back
    cmp eax, O_STORE
    jne .m1
    mov eax, [r8 + N_C]
    cmp eax, [rbx + N_C]
    jne .m_back
    jmp .m1
.m_do:
    mov [rbx + N_AUX], r12w
    mov [rbx + N_B], r14d
    ND rcx, edx
    call nd_unlink
    mov rcx, r13
    call nd_unlink
    mov eax, [rbx + N_A]
    test eax, eax
    jz .m1
    ND rcx, eax
    dec dword [rcx + N_USE]
    jmp .m1
.m_done:
    ; elemen array yang cuma buat disebar: dibaca sama disebar sekali jalan
    mov esi, H_FIRST
.v1:
    call .step
    jz .v_done
    cmp byte [rbx + N_OP], O_VSPLAT
    jne .v1
    cmp word [rbx + N_AUX], 0
    jne .v1
    mov ecx, [rbx + N_A]
    mov r14d, ecx
    call .single
    jne .v1
    cmp byte [rcx + N_OP], O_LOAD
    jne .v1
    mov r13, rcx
    movzx eax, byte [rbx + N_FL]
    and eax, FL_L16 | FL_L8
    mov r12d, 4
    jz_ eax, .v_size
    cmp eax, FL_L16 | FL_L8
    jne .v1
    mov r12d, 8
.v_size:
    mov ecx, [r13 + N_C]
    call el_size
    cmp eax, r12d
    jne .v1
    mov ecx, [rbx + N_PREV]
.v_back:
    cmp ecx, r14d
    je .v_do
    ND r8, ecx
    mov ecx, [r8 + N_PREV]
    movzx eax, byte [r8 + N_OP]
    cmp eax, O_VMIX
    jbe .v_back
    cmp eax, O_CHECK
    je .v_back
    cmp eax, O_DIVCHK
    je .v_back
    cmp eax, O_STORE
    jne .v1
    mov eax, [r8 + N_C]
    cmp eax, [r13 + N_C]
    jne .v_back
    jmp .v1
.v_do:
    mov byte [rbx + N_OP], O_LOAD
    mov word [rbx + N_AUX], 1
    mov eax, [r13 + N_A]
    mov [rbx + N_A], eax
    mov eax, [r13 + N_B]
    mov [rbx + N_B], eax
    mov eax, [r13 + N_C]
    mov [rbx + N_C], eax
    mov eax, [r13 + N_D]
    mov [rbx + N_D], eax
    mov rcx, r13
    call nd_unlink
    jmp .v1
.v_done:
%endif
    ; perbandingan yang semua pemakainya if / sel dihitung di tempat
    mov esi, H_FIRST
.c1:
    call .step
    jz .c2_start
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_IF
    je .c_if
    cmp eax, O_DIVCHK
    je .c_chk
    cmp eax, O_SEL
    jne .c1
%ifdef CPU_ARM64
    mov ecx, [rbx + N_A]
    call ra_flags
    test eax, eax
    jnz .c1
%endif
    jmp .c_use
.c_if:
    movzx edx, word [rbx + N_AUX]
    cmp edx, IFH_NO
    jae .c_sure
    ; keluar dari loop: cuma sekali, jadi anggep aja selalu salah
    mov edx, IFH_NO
    mov ecx, [rbx + N_NEXT]
.c_br:
    ND rcx, ecx
    cmp byte [rcx + N_OP], O_BR
    je .c_exit
    cmp byte [rcx + N_OP], O_ARG
    jne .c_any
    mov ecx, [rcx + N_NEXT]
    jmp .c_br
.c_exit:
    ND rcx, [rcx + N_B]
    cmp byte [rcx + N_OP], O_LOOP
    je .c_sure
    ; return di dalem loop: keluarnya ke ujung block yang ada di luar loopnya
    mov eax, [rbx + N_RG]
.c_up:
    cmp eax, [rcx + N_RG]
    je .c_any
    ND r8, eax
    mov eax, [r8 + RG_PAR]
    test eax, eax
    jz .c_any
    cmp dword [r8 + RG_LOOP], 0
    je .c_up
    jmp .c_sure
.c_any:
%ifdef CPU_ARM64
    mov ecx, [rbx + N_A]
    call ra_flags
    test eax, eax
    jnz .c1
%else
    ; dua perbandingan pecahan: ngumpulin hasilnya di register kemahalan, mending dites satu-satu
    ND rcx, [rbx + N_A]
    xor edx, edx
    cmp byte [rcx + N_OP], O_OR
    je .c_flt
    inc edx
    cmp byte [rcx + N_OP], O_AND
    jne .c_use
.c_flt:
    ND rax, [rcx + N_A]
    cmp byte [rax + N_OP], O_FCMP
    jne .c_use
    ND rax, [rcx + N_B]
    cmp byte [rax + N_OP], O_FCMP
    jne .c_use
    mov ecx, [rbx + N_A]
    call ra_chain
    test eax, eax
    jnz .c1
%endif
    jmp .c_use
.c_sure:
    and edx, 1
    mov ecx, [rbx + N_A]
    call ra_chain
    test eax, eax
    jnz .c1
.c_use:
    mov ecx, [rbx + N_A]
    add rcx, [ir]
    test byte [rcx + N_FL], FL_VEC
    jnz .c1
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_FCMP
    je .c_count
    cmp eax, O_CMP
    je .c_count
    cmp eax, O_AND
    je .c_count
    jmp .c1
.c_chk:
    ND rcx, [rbx + N_A]
    cmp byte [rcx + N_OP], O_FCMP
    jne .c1
.c_count:
    inc dword [rcx + N_MAP]
    mov eax, [rcx + N_MAP]
    cmp eax, [rcx + N_USE]
    jne .c1
    or byte [rcx + N_FL], FL_FUSE
    ; max / min: pas sama besar ngambil yang mana aja boleh, jadi pake kondisi yang ga usah liat nol
    cmp eax, 1
    jne .c1
    cmp byte [rcx + N_OP], O_CMP
    jne .c1
    cmp byte [rbx + N_OP], O_SEL
    jne .c1
    movzx edx, word [rcx + N_AUX]
    cmp edx, C_LE
    jb .c1
    test edx, 2
    jnz .c1
    mov eax, [rcx + N_A]
    mov r8d, [rcx + N_B]
    cmp eax, [rbx + N_B]
    je .c_ab
    cmp eax, [rbx + N_C]
    jne .c1
    cmp r8d, [rbx + N_B]
    jne .c1
    jmp .c_loose
.c_ab:
    cmp r8d, [rbx + N_C]
    jne .c1
.c_loose:
    sub edx, 2
    mov [rcx + N_AUX], dx
    jmp .c1
.c2_start:
    ; c ? x : x + 1 = (x + 1) - c, dan c ? x : x - 1 = (x - 1) + c, asal c-nya emang udah jadi angka 0 / 1.
    ; x-nya jadi ga usah nunggu lompatan atau dites lagi
    mov esi, H_FIRST
.s1:
    call .step
    jz .s_done
    cmp byte [rbx + N_OP], O_SEL
    jne .s1
    test byte [rbx + N_FL], FL_VEC
    jnz .s1
    ND rdx, [rbx + N_A]
    test byte [rdx + N_FL], FL_FUSE | FL_VEC
    jnz .s1
    movzx eax, byte [rdx + N_OP]
    cmp eax, O_CMP
    je .s_bool
    cmp eax, O_FCMP
    jne .s1
.s_bool:
    ND rcx, [rbx + N_C]
    cmp byte [rcx + N_OP], O_ADD
    jne .s1
    mov eax, [rbx + N_B]
    cmp [rcx + N_A], eax
    jne .s1
    ND r8, eax
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .s1
    mov edx, [rdx + N_LO]
    mov eax, O_SUB
    cmp edx, 1
    je .s_go
    mov eax, O_ADD
    cmp edx, -1
    jne .s1
.s_go:
    dec dword [r8 + N_USE]
    mov [rbx + N_OP], al
    mov eax, [rbx + N_A]
    mov ecx, [rbx + N_C]
    mov [rbx + N_A], ecx
    mov [rbx + N_B], eax
    xor eax, eax
    mov [rbx + N_C], eax
    jmp .s1
.s_done:
    ; tambah yang bisa nyatu jadi satu instruksi
    mov esi, H_FIRST
.c3:
    call .step
    jz .c3_done
%ifdef CPU_ARM64
    ; a + b * c, a - b * c: cukup satu instruksi, simd juga
    test byte [rbx + N_FL], FL_FUSE
    jnz .c3
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_SUB
    je .c3_mb
    cmp eax, O_ADD
    jne .c3
.c3_mb:
    mov ecx, [rbx + N_B]
    call .mul1
    je .c3
    cmp byte [rbx + N_OP], O_ADD
    jne .c3_ma
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    je .c3_ma
    mov ecx, [rbx + N_A]
    call .mul1
    je .c3
.c3_ma:
%endif
    test byte [rbx + N_FL], FL_VEC
    jnz .c3
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ADD
    je .c3_add
%ifdef CPU_ARM64
    cmp eax, O_SUB
    jne .c3
    mov ecx, [rbx + N_B]
    call .shift1
%endif
    jmp .c3
.c3_add:
    mov ecx, [rbx + N_B]
    add rcx, [ir]
    cmp byte [rcx + N_OP], O_CONST
%ifdef CPU_ARM64
    je .c3
%else
    jne .c3_var
    ; x + angka: x-nya boleh y + z, y * 2^k, atau y * 3 5 9
    mov ecx, [rbx + N_A]
    call .single
    jne .c3
    cmp byte [rcx + N_OP], O_ADD
    je .c3_fuse
    cmp byte [rcx + N_OP], O_MUL
    je .c3_mul
    mov ecx, [rbx + N_A]
    call .shift1
    jmp .c3
.c3_mul:
    mov eax, [rcx + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .c3
    mov eax, [rax + N_LO]
    cmp eax, 3
    je .c3_fuse
    cmp eax, 5
    je .c3_fuse
    cmp eax, 9
    jne .c3
.c3_fuse:
    or byte [rcx + N_FL], FL_FUSE | FL_NEAR
    jmp .c3
.c3_var:
%endif
    mov ecx, [rbx + N_B]
    call .shift1
    je .c3
    mov ecx, [rbx + N_A]
    call .shift1
    jmp .c3
.c3_done:
    ; (x & y) dibanding 0: jadi satu instruksi test
    mov esi, H_FIRST
.c2:
    call .step
    jz .number
    test byte [rbx + N_FL], FL_FUSE
    jz .c2
    cmp byte [rbx + N_OP], O_CMP
    jne .c2
    cmp word [rbx + N_AUX], C_NE
    ja .c2
    cmp dword [rbx + N_C], 0        ; bagian rantai ccmp
    jne .c2
    mov ecx, [rbx + N_B]
    add rcx, [ir]
    cmp byte [rcx + N_OP], O_CONST
    jne .c2
    cmp dword [rcx + N_LO], 0
    jne .c2
    mov ecx, [rbx + N_A]
    add rcx, [ir]
    cmp byte [rcx + N_OP], O_AND
    jne .c2
    cmp dword [rcx + N_USE], 1
    jne .c2
    or byte [rcx + N_FL], FL_FUSE
    jmp .c2

    ; hitungan enteng diturunin sampai tepat sebelum pemakai pertamanya: registernya kepake
    ; lebih sebentar. bahannya boleh satu yang jadi hidup lebih lama, itu cuma tukeran
.number:
    mov esi, H_FIRST
    mov edi, 1
.k1:
    call .step
    jz .k2
    mov [rbx + N_POS], edi
    add edi, 64                     ; dikasih jarak biar masih bisa disisipin
    cmp byte [rbx + N_OP], O_PUREEND
    ja .k1
    mov dword [rbx + N_SEG], 0      ; pemakai pertama
    mov dword [rbx + N_W], 0        ; posisi pemakai terakhir
    jmp .k1
.k2:
    mov esi, H_LAST
    ND rbx, esi
    mov esi, [rbx + N_PREV]
.k:
    cmp esi, H_FIRST
    je .renum
    ND rbx, esi
    mov r15d, [rbx + N_PREV]
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ADD
    jb .k_use
    cmp eax, O_SAR
    jbe .k_ok
    cmp eax, O_CMP
    je .k_ok
    cmp eax, O_SEL
    jne .k_use
.k_ok:
    test byte [rbx + N_FL], FL_VEC | FL_FUSE
    jnz .k_use
    mov r12d, [rbx + N_SEG]
    test r12d, r12d
    jz .k_use
    cmp r12d, [rbx + N_NEXT]
    je .k_use
    ND r13, r12d
    mov eax, [r13 + N_RG]
    cmp eax, [rbx + N_RG]
    jne .k_use
    movzx eax, byte [r13 + N_OP]
    cmp eax, O_ARG
    jb .k_go
    cmp eax, O_IF
    je .k_go
    cmp eax, O_STORE
    je .k_go
    cmp eax, O_CHECK
    jne .k_use
.k_go:
    movzx eax, byte [rbx + N_OP]
    call op_uses
    mov r14d, eax
    xor edi, edi
    mov eax, [rbx + N_A]
    call .lives
    test r14d, 2
    jz .k_move
    mov eax, [rbx + N_B]
    call .lives
    test r14d, 4
    jz .k_move
    mov eax, [rbx + N_C]
    call .lives
.k_move:
    cmp edi, 1
    ja .k_use
    ; nomor posisi di antara pemakainya sama node sebelumnya
    ND rcx, [r13 + N_PREV]
    mov ecx, [rcx + N_POS]
    mov eax, [r13 + N_POS]
    sub eax, ecx
    shr eax, 1
    jz_ eax, .k_use
    add eax, ecx
    mov [rbx + N_POS], eax
    mov eax, [rbx + N_PREV]
    mov ecx, [rbx + N_NEXT]
    ND rdx, eax
    mov [rdx + N_NEXT], ecx
    ND rdx, ecx
    mov [rdx + N_PREV], eax
    mov [ins_at], r12d
    mov rax, rbx
    mov edx, esi
    call nd_link
.k_use:
    ; catat bahannya
    movzx eax, byte [rbx + N_OP]
    call op_uses
    mov r14d, eax
    test r14d, 1
    jz .k_b
    mov eax, [rbx + N_A]
    call .used
.k_b:
    test r14d, 2
    jz .k_c
    mov eax, [rbx + N_B]
    call .used
.k_c:
    test r14d, 4
    jz .k_n
    mov eax, [rbx + N_C]
    call .used
.k_n:
    mov esi, r15d
    jmp .k
.renum:
    mov esi, H_FIRST
    mov edi, 1
.n:
    call .step
    jz .done
    mov [rbx + N_POS], edi
    mov dword [rbx + N_MAP], 0
    inc edi
    cmp byte [rbx + N_OP], O_STREQ
    jne .n
    cmp byte [rbx + N_AUX], 3
    jae .n
    ; panjang teksnya pindah, N_W dipake buat bobot
    mov eax, [rbx + N_W]
    mov [rbx + N_HI], eax
    jmp .n
.done:
    mov ebx, H_LAST
    add rbx, [ir]
    mov [rbx + N_POS], edi
    inc edi
    mov [ra_npos], edi
    ENDF
; node eax kepake di node rbx (nomor esi)
.used:
    test eax, eax
    jz .us_r
    ND rcx, eax
    cmp byte [rcx + N_OP], O_PUREEND
    ja .us_r
    mov eax, [rcx + N_SEG]
    test eax, eax
    jz .us_first
    ND rdx, eax
    mov eax, [rdx + N_POS]
    cmp eax, [rbx + N_POS]
    jb .us_last
.us_first:
    mov [rcx + N_SEG], esi
.us_last:
    mov eax, [rbx + N_POS]
    cmp eax, [rcx + N_W]
    jbe .us_r
    mov [rcx + N_W], eax
.us_r:
    ret
; edi + 1 kalo node eax udah ga hidup lagi di pemakai pertama rbx (r13)
.lives:
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    je .li_r
    cmp byte [rcx + N_OP], O_PUREEND
    ja .li_no
    mov eax, [r13 + N_POS]
    cmp [rcx + N_W], eax
    jae .li_r
    ; dari luar loop: hidup terus sepanjang loop
    ND rcx, [rcx + N_RG]
    ND rdx, [rbx + N_RG]
    mov ecx, [rcx + RG_DEP]
    cmp ecx, [rdx + RG_DEP]
    jb .li_r
.li_no:
    inc edi
.li_r:
    ret
%ifndef CPU_ARM64
; node ecx itu elemen yang mau diisi store rbx? z kalo iya. ecx tetep
.m_load:
    push rcx
    call .single
    mov rdx, rcx
    pop rcx
    jne .ml_r
    cmp byte [rdx + N_OP], O_LOAD
    jne .ml_r
    mov eax, [rdx + N_C]
    cmp eax, [rbx + N_C]
    jne .ml_r
    mov eax, [rdx + N_A]
    cmp eax, [rbx + N_A]
    jne .ml_r
    mov eax, [rdx + N_D]
    cmp eax, [rbx + N_D]
.ml_r:
    ret
%endif
; node ecx cuma dipake sekali, di region yang sama kayak rbx, dan belum digabung? z kalo iya. rcx = alamatnya
.single:
    add rcx, [ir]
    cmp dword [rcx + N_USE], 1
    jne .sg_r
    mov eax, [rcx + N_RG]
    cmp eax, [rbx + N_RG]
    jne .sg_r
    test byte [rcx + N_FL], FL_FUSE
.sg_r:
    ret
%ifdef CPU_ARM64
; node ecx perkalian yang bisa nyatu sama penjumlahan rbx? z kalo iya (sekalian ditandain)
.mul1:
    call .single
    jne .m1_r
    cmp byte [rcx + N_OP], O_MUL
    jne .m1_r
    movzx eax, byte [rcx + N_FL]
    movzx edx, byte [rbx + N_FL]
    xor eax, edx
    test eax, FL_VEC | FL_L16 | FL_L8
    jnz .m1_r
    ; kali angka tertentu lebih enteng jadi geser + tambah
    ND rdx, [rcx + N_B]
    cmp byte [rdx + N_OP], O_CONST
    jne .m1_ok
    mov eax, [rdx + N_LO]
    lea edx, [rax - 1]
    test eax, edx
    jz .m1_no
    lea eax, [rdx - 1]
    test eax, edx
    jz .m1_no
.m1_ok:
    or byte [rcx + N_FL], FL_FUSE
    cmp eax, eax
.m1_r:
    ret
.m1_no:
    cmp esi, 0
    ret
%endif
; node ecx geseran kiri yang bisa nempel di penjumlahan rbx? z kalo iya (sekalian ditandain)
.shift1:
    call .single
    jne .sh_r
    cmp byte [rcx + N_OP], O_SHL
    jne .sh_r
    cmp word [rcx + N_AUX], 0
    jne .sh_r
%ifndef CPU_ARM64
    cmp dword [rcx + N_C], 3
    ja .sh_r
%endif
    or byte [rcx + N_FL], FL_FUSE | FL_NEAR
    cmp eax, eax
.sh_r:
    ret
; maju ke node berikutnya: esi = nomor, rbx = alamat. z kalo udah abis
.step:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
    mov ebx, esi
    add rbx, [ir]
    cmp esi, H_LAST
    ret

; node eax dipake di posisi node rsi. panjangin hidupnya
; (dipanggil urut dari depan, jadi potongannya selalu nambah di belakang)
FUNC ra_use, 80
    mov ebx, eax
    add rbx, [ir]
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_CONST
    je .r
    test byte [rbx + N_FL], FL_FUSE
    jnz .fused
    mov r12d, [rbx + N_RG]          ; region tempat dia dibikin
    mov edi, [rsi + N_RG]           ; region pemakainya
    mov r13d, [rsi + N_POS]
    shl r13d, 2                     ; titik pemakaian
    mov ecx, edi
    call ra_weigh
    ; loop yang ga berisi definisinya: harus hidup sampai loopnya abis
    mov edx, edi
.loops:
    cmp edx, r12d
    je .loops_done
    test edx, edx
    jz .loops_done
    add rdx, [ir]
    mov eax, [rdx + RG_LOOP]
    mov edx, [rdx + RG_PAR]
    test eax, eax
    jz .loops
    ; marker loop -> marker exitnya
    add rax, [ir]
    mov eax, [rax + N_B]
    add rax, [ir]
    mov r13d, [rax + N_POS]
    shl r13d, 2
    dec r13d
    mov edi, edx
    jmp .loops
.loops_done:
    ; edi = region pemakaian yang udah dikeluarin dari loop.
    ; kumpulin cabang else di jalan ke definisi
    xor r14d, r14d
    mov ecx, edi
.elses:
    cmp ecx, r12d
    je .elses_done
    test ecx, ecx
    jz .elses_done
    mov eax, ecx
    add rax, [ir]
    cmp dword [rax + RG_ELSE], 0
    je .up
    cmp r14d, 16
    jae .up
    lea rdx, [L(0)]
    mov [rdx + r14 * 4], ecx
    inc r14d
.up:
    mov ecx, [rax + RG_PAR]
    jmp .elses
.elses_done:
    ; potongan yang mulai di cabang else yang udah lewat digabung balik
.fold:
    mov edi, [rbx + N_SEG]
    add rdi, [ir]
    mov eax, [rdi + SG_ELSE]
    test eax, eax
    jz .open
    xor ecx, ecx
    lea rdx, [L(0)]
.f_find:
    cmp ecx, r14d
    jae .f_merge
    cmp [rdx + rcx * 4], eax
    je .open
    inc ecx
    jmp .f_find
.f_merge:
    mov ecx, [rdi + SG_PREV]
    mov eax, [rdi + SG_END]
    mov [rbx + N_SEG], ecx
    add rcx, [ir]
    mov [rcx + SG_END], eax
    jmp .fold
    ; dari else paling luar ke dalam: yang belum pernah dimasukin bikin potongan baru
.open:
    test r14d, r14d
    jz .extend
    dec r14d
    lea rdx, [L(0)]
    mov r15d, [rdx + r14 * 4]
    mov ecx, r15d
    add rcx, [ir]
    mov edx, [rcx + RG_ELSE]
    add rdx, [ir]
    mov edx, [rdx + N_POS]
    lea r12d, [rdx * 4 + 3]         ; mulai lagi sesudah else
    mov edx, [rcx + RG_IF]
    add rdx, [ir]
    mov edx, [rdx + N_POS]
    lea eax, [rdx * 4 + 2]          ; hidup sampai if-nya
    mov edi, [rbx + N_SEG]
    add rdi, [ir]
    cmp [rdi + SG_END], r12d
    jae .open
    cmp [rdi + SG_END], eax
    jae .o_new
    mov [rdi + SG_END], eax
.o_new:
    mov edx, r12d
    call ra_seg
    mov [rax + SG_ELSE], r15d
    jmp .open
.extend:
    mov edi, [rbx + N_SEG]
    add rdi, [ir]
    cmp [rdi + SG_END], r13d
    jae .r
    mov [rdi + SG_END], r13d
    jmp .r
.fused:
    ; operandnya yang kepake di sini
    movzx eax, byte [rbx + N_OP]
    call op_uses
    mov edi, eax
    test edi, 1
    jz .fb
    mov eax, [rbx + N_A]
    test eax, eax
    jz .fb
    call ra_use
.fb:
    test edi, 2
    jz .r
    mov eax, [rbx + N_B]
    test eax, eax
    jz .r
    call ra_use
.r:
    ENDF

; potongan hidup baru buat node rbx, mulai di titik edx -> rax
ra_seg:
    push rsi
    push rdi
    mov edi, edx
    mov esi, [seg_top]
    cmp esi, [seg_end]
    jb .have
    mov ecx, 1024
    call ir_bytes
    mov rsi, rax
    sub rsi, [ir]
    lea eax, [esi + 1024]
    mov [seg_end], eax
.have:
    lea eax, [esi + SG_SIZE]
    mov [seg_top], eax
    mov eax, esi
    add rax, [ir]
    mov [rax + SG_START], edi
    mov [rax + SG_END], edi
    mov dword [rax + SG_ELSE], 0
    mov ecx, [rbx + N_SEG]
    mov [rax + SG_PREV], ecx
    mov [rbx + N_SEG], esi
    pop rdi
    pop rsi
    ret

; satu pemakaian node rbx di region ecx
ra_weigh:
    add rcx, [ir]
    mov ecx, [rcx + RG_DEP]
    cmp ecx, 8
    jbe .ok
    mov ecx, 8
.ok:
    lea ecx, [rcx + rcx * 2]
    mov eax, 1
    shl eax, cl
    add eax, [rbx + N_W]
    jnc .set
    mov eax, -1
.set:
    mov [rbx + N_W], eax
    ret

; ecx = angka > 0 -> eax = log2 dengan 3 bit pecahan
ilog:
    xor eax, eax
    mov edx, ecx
.l:
    cmp edx, 16
    jb .r
    shr edx, 1
    add eax, 8
    jmp .l
.r:
    cmp edx, 8
    jae .hi
    ; di bawah 8: geser naik dulu
.up:
    test edx, edx
    jz .r2
    cmp edx, 8
    jae .hi2
    shl edx, 1
    sub eax, 8
    jmp .up
.hi2:
.hi:
    lea eax, [eax + edx + 16]
.r2:
    ret

; bagi register buat seluruh unit
FUNC ra_run, 32
    call mark_live
    call ra_sums
    call ra_down
    call ra_sels
    call ra_clean
    mov dword [ra_tight], 0
    mov dword [ra_vlow], 0
    mov dword [ra_parked], 0
.again:
    mov dword [ra_vslot], 0
    mov dword [seg_top], 0
    mov dword [seg_end], 0
    mov dword [ra_spill], 0
    mov dword [ra_vspill], 0
    mov dword [ra_frame], 0
    mov ecx, [ra_npos]
    lea ecx, [ecx * 4 + 31]
    shr ecx, 5
    mov [ra_words], ecx
    imul ecx, ecx, 4 * NREGS
    call ir_bytes
    mov [ra_bits], rax
    ; reset isian register
    mov esi, H_FIRST
.reset:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .walk
    mov eax, esi
    add rax, [ir]
    mov dword [rax + N_LOC], LOC_NONE
    mov dword [rax + N_SEG], 0
    mov dword [rax + N_MAP], 0
    mov dword [rax + N_USE], 0
    test byte [rax + N_FL], FL_VEC
    jnz .no_byte                    ; FL_BYTE di situ artinya pecahan
    and byte [rax + N_FL], ~FL_BYTE & 0xFF
.no_byte:
    and byte [rax + N_FL], ~FL_GROUP & 0xFF
%ifndef CPU_ARM64
    ; ada yang di stack: lea ga bisa baca memori, gabungannya dilepas
    cmp dword [ra_tight], 0
    je .keep_f
    cmp byte [rax + N_OP], O_LOADV
    je .keep_f
    test byte [rax + N_FL], FL_VEC
    jnz .keep_f
    test byte [rax + N_FL], FL_NEAR
    jz .keep_f
    and byte [rax + N_FL], ~(FL_NEAR | FL_FUSE) & 0xFF
.keep_f:
%endif
    cmp byte [rax + N_OP], O_ARG
    jae .keep_w
    mov dword [rax + N_W], 0
.keep_w:
    jmp .reset

    ; hidupnya tiap nilai
.walk:
    mov esi, H_FIRST
.w:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .weights
    mov [L(0)], esi
    mov ebx, esi
    add rbx, [ir]
    mov rsi, rbx
    test byte [rbx + N_FL], FL_FUSE
    jnz .w_next
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_ARG
    jne .w_not_arg
    ; dibaca pas lompatannya
.w_mark:
    mov esi, [rsi + N_NEXT]
    add rsi, [ir]
    cmp byte [rsi + N_OP], O_ARG
    je .w_mark
    mov eax, [rbx + N_A]
    mov ecx, eax
    add rcx, [ir]
    mov edx, [rbx + N_B]
    mov [rcx + N_MAP], edx
    call ra_use
    jmp .w_next
.w_not_arg:
    cmp r12d, O_RET
    je .w_hint
    cmp r12d, O_INPUT
    jne .w_ops
    cmp byte [rbx + N_AUX], 2
    jne .w_ops
.w_hint:
    call fn_hint
.w_ops:
    mov eax, r12d
    call op_uses
    mov r13d, eax
    test r13d, 1
    jz .w_b
    mov eax, [rbx + N_A]
    test eax, eax
    jz .w_b
    mov ecx, eax
    add rcx, [ir]
    cmp dword [rcx + N_MAP], 0
    jne .w_a
    mov edx, [L(0)]
    mov [rcx + N_MAP], edx
.w_a:
    call ra_use
.w_b:
    test r13d, 2
    jz .w_c
    mov eax, [rbx + N_B]
    test eax, eax
    jz .w_c
    call ra_use
.w_c:
    test r13d, 4
    jz .w_def
    mov eax, [rbx + N_C]
    test eax, eax
    jz .w_def
    call ra_use
.w_def:
%ifndef CPU_ARM64
    ; cmov nulisnya di tempat: hasilnya enaknya di register salah satu lengannya
    cmp r12d, O_SEL
    jne .w_info
    test byte [rbx + N_FL], FL_VEC
    jnz .w_info
    mov edx, [L(0)]
    ND rcx, [rbx + N_B]
    cmp dword [rcx + N_MAP], 0
    jne .w_arm
    mov [rcx + N_MAP], edx
.w_arm:
    ND rcx, [rbx + N_C]
    cmp dword [rcx + N_MAP], 0
    jne .w_info
    mov [rcx + N_MAP], edx
.w_info:
%endif
    mov rsi, rbx
    call cpu_info
    ; register yang rusak
    mov eax, [ci_first]
    mov ecx, [rbx + N_POS]
    shl ecx, 2
    call ra_clobber
    mov eax, [ci_first]
    or eax, [ci_late]
    mov ecx, [rbx + N_POS]
    lea ecx, [rcx * 4 + 1]
    call ra_clobber
%ifdef CPU_ARM64
    ; panggilan fungsi: register simd ikut rusak semua
    cmp r12d, O_INPUT
    jne .w_vec
    cmp byte [rbx + N_AUX], 2
    jne .w_vec
    mov eax, [ra_words]
    shl eax, 5 + 2
    add [ra_bits], rax
    push rax
    mov eax, -1
    mov ecx, [rbx + N_POS]
    lea ecx, [rcx * 4 + 1]
    call ra_clobber
    pop rax
    sub [ra_bits], rax
.w_vec:
%endif
    cmp r12d, O_ARG
    jae .w_next
    ; nilai baru
    mov ecx, [rbx + N_POS]
    cmp r12d, O_PHI
    jne .w_pos
    mov ecx, [rbx + N_B]
    add rcx, [ir]
    mov ecx, [rcx + N_POS]
.w_pos:
    lea edx, [rcx * 4 + 2]
    test dword [ci_flag], CI_EARLY
    jz .w_seg
    sub edx, 2
.w_seg:
    call ra_seg
    mov ecx, [rbx + N_RG]
    call ra_weigh
%ifdef CPU_X86
    mov ecx, 5
    call reg_ok
    test eax, eax
    jnz .w_any
    or byte [rbx + N_FL], FL_BYTE
.w_any:
%endif
    ; hasil yang keluar di register tertentu
    mov eax, [ci_out]
    cmp eax, -1
    je .w_next
    cmp dword [rbx + N_MAP], 0
    jne .w_next
    inc eax
    mov [rbx + N_MAP], eax
.w_next:
    mov esi, [L(0)]
    jmp .w

    ; urutin: pemakaian per panjang hidup, paling padat duluan
.weights:
    call ra_join
    lea rax, [bucket]
    mov ecx, NBUCKET
.bz:
    mov dword [rax], 0
    add rax, 4
    dec ecx
    jnz .bz
    mov esi, H_LAST
.b:
    add rsi, [ir]
    mov esi, [rsi + N_PREV]
    cmp esi, H_FIRST
    je .assign
    mov ebx, esi
    add rbx, [ir]
    test byte [rbx + N_FL], FL_FUSE
    jnz .b
    cmp byte [rbx + N_OP], O_ARG
    jae .b
    cmp dword [rbx + N_USE], 0
    jne .b
    xor r8d, r8d
    mov edi, [rbx + N_SEG]
.len:
    test edi, edi
    jz .len_done
    add rdi, [ir]
    add r8d, [rdi + SG_END]
    sub r8d, [rdi + SG_START]
    inc r8d
    mov edi, [rdi + SG_PREV]
    jmp .len
.len_done:
    mov ecx, r8d
    call ilog
    mov edi, eax
    mov ecx, [rbx + N_W]
    call ilog
    sub eax, edi
    add eax, NBUCKET / 2
    cmp dword [ra_vlow], 0
    je .put
    cmp byte [rbx + N_OP], O_VSPLAT
    jne .put
    test byte [rbx + N_FL], FL_GROUP
    jnz .put
    xor eax, eax
.put:
    lea rcx, [bucket]
    mov edx, [rcx + rax * 4]
    mov [rbx + N_LOC], edx
    mov [rcx + rax * 4], esi
    jmp .b

.assign:
    mov r12d, NBUCKET
.bk:
    dec r12d
    js .finish
    lea rcx, [bucket]
    mov esi, [rcx + r12 * 4]
.bk_l:
    test esi, esi
    jz .bk
    mov ebx, esi
    add rbx, [ir]
    mov esi, [rbx + N_LOC]
    mov dword [rbx + N_LOC], LOC_NONE
    call ra_pick
    jmp .bk_l
.finish:
%ifndef CPU_ARM64
    cmp dword [ra_vspill], 0
    je .v_ok
    cmp dword [ra_vlow], 0
    jne .v_park
    mov dword [ra_vlow], 1
    jmp .again
.v_park:
    call ra_park
    test eax, eax
    jnz .again
.v_ok:
%endif
    cmp dword [ra_spill], 0
    je .ok
    cmp dword [ra_tight], 0
    jne .ok
    mov dword [ra_tight], 1
    jmp .again
.ok:
    ; anggota grup ikut tempat induknya
    mov esi, H_FIRST
.grp:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .grp_done
    mov ebx, esi
    add rbx, [ir]
    cmp byte [rbx + N_OP], O_ARG
    jae .grp
    cmp dword [rbx + N_USE], 0
    je .grp
    mov eax, esi
    call ra_root
    mov ecx, [rax + N_LOC]
    mov [rbx + N_LOC], ecx
    cmp ecx, LOC_STACK
    jne .grp
    mov ecx, [rax + N_W]
    mov [rbx + N_W], ecx
    jmp .grp
.grp_done:
%ifdef PAR
    ; kotak simdnya di frame: tiap inti punya sendiri-sendiri
    cmp dword [u_par], 0
    je .shared
    mov eax, [ra_frame]
    add eax, 15
    and eax, -16
    mov [par_box], eax
    mov ecx, [ra_vslot]
    shl ecx, 5
    add eax, ecx
    mov [ra_frame], eax
.shared:
%endif
    mov eax, [ra_frame]
    cmp eax, [frame_max]
    jbe .ret
    mov [frame_max], eax
.ret:
    ENDF

; register di topeng eax ga bisa dipake di titik ecx
ra_clobber:
    test eax, eax
    jz .r
    push rbx
    push rsi
    mov esi, eax
    mov r8d, ecx
    shr r8d, 5
    and ecx, 31
    mov ebx, 1
    shl ebx, cl
    mov rdx, [ra_bits]
    lea rdx, [rdx + r8 * 4]
    mov r8d, [ra_words]
.l:
    test esi, 1
    jz .n
    or [rdx], ebx
.n:
    lea rdx, [rdx + r8 * 4]
    shr esi, 1
    test esi, esi
    jnz .l
    pop rsi
    pop rbx
.r:
    ret

; topeng dword pertama / terakhir potongan rdi: r8d = dword awal, r9d = dword akhir, eax / edx = topengnya
%macro SEG_MASKS 0
    mov ecx, [rdi + SG_START]
    mov r8d, ecx
    shr r8d, 5
    and ecx, 31
    mov eax, -1
    shl eax, cl
    mov ecx, [rdi + SG_END]
    mov r9d, ecx
    shr r9d, 5
    and ecx, 31
    xor ecx, 31
    mov edx, -1
    shr edx, cl
%endmacro

; ecx = register: muat buat node rbx? eax = 1 kalo muat
FUNC ra_fits
    mov eax, [ra_words]
    imul eax, ecx
    shl rax, 2
    add rax, [ra_bits]
    mov rsi, rax
    mov edi, [rbx + N_SEG]
.seg:
    test edi, edi
    jz .yes
    add rdi, [ir]
    SEG_MASKS
    cmp r8d, r9d
    jne .multi
    and eax, edx
    test [rsi + r8 * 4], eax
    jnz .no
    jmp .next
.multi:
    test [rsi + r8 * 4], eax
    jnz .no
    test [rsi + r9 * 4], edx
    jnz .no
    lea rcx, [rsi + r9 * 4]
    lea rdx, [rsi + r8 * 4 + 4]
.mid:
    cmp rdx, rcx
    jae .next
    cmp dword [rdx], 0
    jne .no
    add rdx, 4
    jmp .mid
.next:
    mov edi, [rdi + SG_PREV]
    jmp .seg
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; ecx = register: pake buat node rbx
FUNC ra_take
    mov [rbx + N_LOC], ecx
    mov eax, [ra_words]
    imul eax, ecx
    shl rax, 2
    add rax, [ra_bits]
    mov rsi, rax
    mov edi, [rbx + N_SEG]
.seg:
    test edi, edi
    jz .r
    add rdi, [ir]
    SEG_MASKS
    cmp r8d, r9d
    jne .multi
    and eax, edx
    or [rsi + r8 * 4], eax
    jmp .next
.multi:
    or [rsi + r8 * 4], eax
    or [rsi + r9 * 4], edx
    lea rcx, [rsi + r9 * 4]
    lea rdx, [rsi + r8 * 4 + 4]
.mid:
    cmp rdx, rcx
    jae .next
    mov dword [rdx], -1
    add rdx, 4
    jmp .mid
.next:
    mov edi, [rdi + SG_PREV]
    jmp .seg
.r:
    ENDF

; eax = node -> rax = alamat induk grupnya
ra_root:
    mov eax, eax
    add rax, [ir]
    ; angka ga punya tempat, N_USE-nya masih banyaknya pemakai
    cmp byte [rax + N_OP], O_CONST
    je .const
    mov ecx, [rax + N_USE]
    test ecx, ecx
    jz .r
    mov eax, ecx
    jmp ra_root
.const:
    mov dword [rax + N_LOC], LOC_NONE
.r:
    ret

; phi sama nilai yang disalin ke dia dijadiin satu grup kalo hidupnya ga tabrakan,
; jadi salinannya ilang. loop paling dalam duluan
FUNC ra_join
    mov r12d, 8
.depth:
    mov esi, H_FIRST
.l:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .shallower
    mov ebx, esi
    add rbx, [ir]
    cmp byte [rbx + N_OP], O_PHI
    jne .l
    mov ecx, [rbx + N_RG]
    add rcx, [ir]
    mov eax, [rcx + RG_DEP]
    cmp eax, 8
    jbe .dep
    mov eax, 8
.dep:
    cmp eax, r12d
    jne .l
    ; nilai dari ujung loop duluan, nilai awal belakangan
    mov edi, [rbx + N_A]
    test edi, edi
    jz .l
    add rdi, [ir]
    mov r13, rdi
    ; keluar loop: yang lewat break duluan, biar break-nya langsung lompat tanpa nyalin
    mov eax, [rbx + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_LOOP
    je .args
    mov edx, [r13 + N_A]
    mov ecx, esi
    call ra_union
.args:
    mov edi, [rdi + N_C]
    test edi, edi
    jz .first
    add rdi, [ir]
    mov edx, [rdi + N_A]
    mov ecx, esi
    call ra_union
    jmp .args
.first:
    mov edx, [r13 + N_A]
    mov ecx, esi
    call ra_union
    jmp .l
.shallower:
    dec r12d
    jns .depth
%ifdef CPU_ARM64
    ; mla / mls nambahnya di tempat: hasilnya enaknya di register penampungnya
    mov esi, H_FIRST
.t:
    ND rbx, esi
    mov esi, [rbx + N_NEXT]
    cmp esi, H_LAST
    je .r
    ND rbx, esi
    test byte [rbx + N_FL], FL_VEC
    jz .t
    movzx eax, byte [rbx + N_OP]
    mov edx, [rbx + N_A]
    ND rcx, [rbx + N_B]
    cmp eax, O_SUB
    je .t_fused
    cmp eax, O_ADD
    jne .t
    test byte [rcx + N_FL], FL_FUSE
    jnz .t_go
    mov edx, [rbx + N_B]
    ND rcx, [rbx + N_A]
.t_fused:
    test byte [rcx + N_FL], FL_FUSE
    jz .t
.t_go:
    mov ecx, esi
    call ra_union
    jmp .t
.r:
%endif
    ENDF

; gabung grup node ecx sama grup node edx kalo bisa
FUNC ra_union, 16
    mov eax, edx
    add rax, [ir]
    movzx eax, byte [rax + N_OP]
    cmp eax, O_CONST
    je .r
    cmp eax, O_FCONST
    je .r
    mov eax, edx
    add rax, [ir]
    test byte [rax + N_FL], FL_FUSE
    jnz .r
    mov r12d, edx
    mov eax, ecx
    call ra_root
    mov rbx, rax
    mov eax, r12d
    call ra_root
    cmp rax, rbx
    je .r
    mov rsi, rax
    ; golongan register harus sama
    movzx eax, byte [rsi + N_FL]
    xor al, [rbx + N_FL]
    and eax, FL_VEC
    test eax, eax
    jnz .r
    ; tabrakan?
    mov r14d, 2000
    mov edi, [rbx + N_SEG]
.s1:
    test edi, edi
    jz .free
    add rdi, [ir]
    mov ecx, [rdi + SG_START]
    mov edx, [rdi + SG_END]
    mov r13d, [rsi + N_SEG]
.s2:
    test r13d, r13d
    jz .s1_n
    mov eax, r13d
    add rax, [ir]
    mov r13d, [rax + SG_PREV]
    dec r14d
    js .r
    cmp edx, [rax + SG_START]
    jb .s2
    cmp ecx, [rax + SG_END]
    ja .s2
    jmp .r
.s1_n:
    mov edi, [rdi + SG_PREV]
    jmp .s1
.free:
    ; rsi masuk ke grup rbx
    mov rax, rbx
    sub rax, [ir]
    mov [rsi + N_USE], eax
    lea rdi, [rsi + N_SEG]
.tail:
    mov eax, [rdi]
    test eax, eax
    jz .tail_ok
    add rax, [ir]
    lea rdi, [rax + SG_PREV]
    jmp .tail
.tail_ok:
    mov eax, [rbx + N_SEG]
    mov [rdi], eax
    mov eax, [rsi + N_SEG]
    mov [rbx + N_SEG], eax
    mov eax, [rsi + N_W]
    add [rbx + N_W], eax
    jnc .w_ok
    mov dword [rbx + N_W], -1
.w_ok:
    movzx eax, byte [rsi + N_FL]
    and eax, FL_BYTE
    or eax, FL_GROUP
    or [rbx + N_FL], al
    ; register bawaan instruksi lebih penting daripada tujuan salinan
    mov eax, [rsi + N_MAP]
    test eax, eax
    jz .r
    cmp eax, 32
    ja .r
    mov ecx, [rbx + N_MAP]
    cmp ecx, 32
    ja .hint
    test ecx, ecx
    jnz .r
.hint:
    mov [rbx + N_MAP], eax
.r:
    ENDF

%ifndef CPU_ARM64
; semua anggota grup rbx boleh ditaruh di memori? z kalo iya
FUNC ra_boxes
    mov esi, H_FIRST
.l:
    ND rsi, esi
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .yes
    ND rdi, esi
    cmp byte [rdi + N_OP], O_ARG
    jae .l
    test byte [rdi + N_FL], FL_VEC
    jz .l
    mov eax, esi
    call ra_root
    cmp rax, rbx
    jne .l
    mov rax, rdi
    call ra_box
    jz .l
    mov eax, 1
    test eax, eax
    jmp .r
.yes:
    xor eax, eax
    test eax, eax
.r:
    ENDF
; node simd rax bisa langsung dari / ke memori? z kalo iya
ra_box:
    cmp byte [rax + N_OP], O_PHI
    je .r
    cmp byte [rax + N_OP], O_VSPLAT
    jne .r
    cmp word [rax + N_AUX], 0
    je .r
    cmp word [rax + N_AUX], VS_PUT
.r:
    ret

; register simd abis: yang ga kebagian dititip di memori. yang ngitungnya tetep di register sebentar, terus
; disimpen. biasanya itu nilai loop luar yang nunggu loop dalamnya kelar. eax = berapa yang diubah
FUNC ra_park, 16
    xor eax, eax
    mov [L(0)], eax
    cmp [u_calls], eax
    jne .r
    cmp dword [vec_off], 4
    jb .r
    cmp dword [ra_parked], 6
    jae .r
    inc dword [ra_parked]
    ; pemakai yang ga bisa baca memori ngambil dulu
    mov esi, H_FIRST
.u:
    ND rbx, esi
    mov esi, [rbx + N_NEXT]
    cmp esi, H_LAST
    je .defs
    ND rbx, esi
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_ARG
    je .u
    mov eax, r12d
    call op_uses
    mov r13d, eax
    mov r14d, 1
    lea rdi, [rbx + N_A]
    call .use
    mov r14d, 2
    lea rdi, [rbx + N_B]
    call .use
    mov r14d, 4
    lea rdi, [rbx + N_C]
    call .use
    jmp .u
.defs:
    mov esi, H_FIRST
.d:
    ND rbx, esi
    mov esi, [rbx + N_NEXT]
    cmp esi, H_LAST
    je .number
    ND rbx, esi
    cmp byte [rbx + N_OP], O_ARG
    jae .d
    mov eax, esi
    call .lost
    jnz .d
    mov rax, rbx
    call ra_box
    je .d
    ; hitungannya pindah ke node baru persis sebelumnya, yang ini tinggal nyimpen
    movzx ecx, byte [rbx + N_OP]
    call .twin
    mov ecx, [rbx + N_A]
    mov [rax + N_A], ecx
    mov ecx, [rbx + N_B]
    mov [rax + N_B], ecx
    mov ecx, [rbx + N_C]
    mov [rax + N_C], ecx
    mov ecx, [rbx + N_D]
    mov [rax + N_D], ecx
    movzx ecx, word [rbx + N_AUX]
    mov [rax + N_AUX], cx
    mov byte [rbx + N_OP], O_VSPLAT
    mov word [rbx + N_AUX], VS_PUT
    mov [rbx + N_A], edx
    xor eax, eax
    mov [rbx + N_B], eax
    mov [rbx + N_C], eax
    mov [rbx + N_D], eax
    jmp .d
.number:
    mov esi, H_FIRST
    mov edi, 1
.n:
    ND rbx, esi
    mov esi, [rbx + N_NEXT]
    ND rbx, esi
    mov [rbx + N_POS], edi
    inc edi
    cmp esi, H_LAST
    jne .n
    mov [ra_npos], edi
    mov eax, 1
.r:
    ENDF
; node eax itu simd yang ga kebagian register? z kalo iya
.lost:
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    je .l_no
    test byte [rcx + N_FL], FL_VEC
    jz .l_no
    test byte [rcx + N_FL], FL_BYTE
    jnz .l_no
    call ra_root
    cmp dword [rax + N_LOC], LOC_STACK
    ret
.l_no:
    mov eax, 1
    test eax, eax
    ret
; node baru (op ecx) persis sebelum node esi (rbx) -> rax = alamat, edx = nomor
.twin:
    mov [ins_at], esi
    call nd_raw
    mov ecx, [rbx + N_RG]
    mov [rax + N_RG], ecx
    mov ecx, [rbx + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, [rbx + N_HI]
    mov [rax + N_HI], ecx
    movzx ecx, byte [rbx + N_FL]
    mov [rax + N_FL], cl
    push rax
    push rdx
    call nd_link
    pop rdx
    pop rax
    ret
; operand r14d (alamatnya rdi) node esi
.use:
    test r13d, r14d
    jz .us_r
    mov eax, [rdi]
    test eax, eax
    jz .us_r
    call .lost
    jnz .us_r
    ; yang emang bisa baca memori
    cmp r12d, O_VSPLAT
    je .us_r
    cmp r12d, O_VMM
    je .us_r
    mov eax, r14d
    cmp r12d, O_STORE
    je .us_not_a
    cmp r12d, O_SEL
    je .us_not_a
    cmp r12d, O_CMP
    je .us_r
    cmp r12d, O_ADD
    jb .us_get
    cmp r12d, O_XOR
    jbe .us_r
    jmp .us_get
.us_not_a:
    cmp eax, 1
    jne .us_r
.us_get:
    mov ecx, O_VSPLAT
    call .twin
    mov word [rax + N_AUX], VS_GET
    mov ecx, [rdi]
    mov [rax + N_A], ecx
    ND rcx, ecx
    movzx r8d, byte [rcx + N_FL]
    mov [rax + N_FL], r8b
    mov r8d, [rcx + N_LO]
    mov [rax + N_LO], r8d
    mov r8d, [rcx + N_HI]
    mov [rax + N_HI], r8d
    mov [rdi], edx
.us_r:
    ret
%endif

; pilih register buat node rbx
FUNC ra_pick
%ifndef CPU_ARM64
    ; konstanta pecahan yang ga kepake di dalam loop: dibaca langsung dari memori
    cmp byte [rbx + N_OP], O_FCONST
    jne .want
    cmp dword [rbx + N_W], 8
    jb .const
.want:
%endif
    ; ikut tujuan salinannya
    mov eax, [rbx + N_MAP]
    test eax, eax
    jz .phi
    cmp eax, 32
    ja .partner
    lea ecx, [rax - 1]
    call .try
    test eax, eax
    jnz .r
    jmp .phi
.partner:
    call ra_root
    mov ecx, [rax + N_LOC]
    call .try
    test eax, eax
    jnz .r
.phi:
    cmp byte [rbx + N_OP], O_PHI
    jne .operand
    mov esi, [rbx + N_A]
.p_l:
    test esi, esi
    jz .any
    add rsi, [ir]
    mov eax, [rsi + N_A]
    call ra_root
    mov ecx, [rax + N_LOC]
    call .try
    test eax, eax
    jnz .r
    mov esi, [rsi + N_C]
    jmp .p_l
.operand:
%ifndef CPU_ARM64
    cmp byte [rbx + N_OP], O_SEL
    jne .left
    test byte [rbx + N_FL], FL_VEC
    jnz .left
    mov eax, [rbx + N_B]
    call ra_root
    mov ecx, [rax + N_LOC]
    call .try
    test eax, eax
    jnz .r
    mov eax, [rbx + N_C]
    call ra_root
    mov ecx, [rax + N_LOC]
    call .try
    test eax, eax
    jnz .r
    jmp .any
.left:
%endif
    movzx eax, byte [rbx + N_OP]
    call op_uses
    test eax, 1
    jz .any
    mov eax, [rbx + N_A]
    test eax, eax
    jz .any
    call ra_root
    mov ecx, [rax + N_LOC]
    call .try
    test eax, eax
    jnz .r
    cmp byte [rbx + N_OP], O_XOR
    ja .any
    mov eax, [rbx + N_B]
    call ra_root
    mov ecx, [rax + N_LOC]
    call .try
    test eax, eax
    jnz .r
.any:
    lea rsi, [reg_order]
    test byte [rbx + N_FL], FL_VEC
    jz .list
    lea rsi, [vec_order]
.list:
    movzx ecx, byte [rsi]
    cmp ecx, 0xFF
    je .spill
    inc rsi
    call .try
    test eax, eax
    jnz .r
    jmp .list
.spill:
    IS_FLT rbx
    je .flt
    cmp byte [rbx + N_OP], O_LOADV
    jne .stack
    test byte [rbx + N_FL], FL_NEAR | FL_GROUP
    jnz .stack
    mov dword [rbx + N_LOC], LOC_HOME
    jmp .spilled
    ; pecahan: 8 byte, ga butuh register bantu
.flt:
%ifndef CPU_ARM64
    cmp byte [rbx + N_OP], O_FCONST
    je .const
%endif
    cmp byte [rbx + N_OP], O_LOADV
    jne .flt_slot
    test byte [rbx + N_FL], FL_NEAR | FL_GROUP
    jnz .flt_slot
.const:
    mov dword [rbx + N_LOC], LOC_HOME
    jmp .r
.flt_slot:
    mov dword [rbx + N_LOC], LOC_STACK
    mov eax, [ra_frame]
    add eax, 7
    and eax, -8
    mov [rbx + N_W], eax
    add eax, 8
    mov [ra_frame], eax
    jmp .r
.stack:
%ifndef CPU_ARM64
    ; (kotaknya dipake bareng semua unit, jadi ga boleh kalo ada panggilan di tengahnya)
    cmp dword [u_calls], 0
    jne .st_go
    cmp dword [ra_parked], 0
    je .st_one
    test byte [rbx + N_FL], FL_VEC
    jz .st_go
    call ra_boxes
    jnz .st_go
    jmp .st_box
.st_one:
    ; nilai simd yang disebar: taruh di memori aja, instruksinya bisa baca langsung dari situ
    cmp byte [rbx + N_OP], O_VSPLAT
    jne .st_go
    cmp word [rbx + N_AUX], 0
    jne .st_go
    test byte [rbx + N_FL], FL_GROUP
    jnz .st_go
.st_box:
    mov eax, [ra_vslot]
    cmp eax, VS_MAX
    jae .st_go
    lea ecx, [eax + LOC_VMEM]
    mov [rbx + N_LOC], ecx
    inc eax
    mov [ra_vslot], eax
    jmp .r
.st_go:
%endif
    mov dword [rbx + N_LOC], LOC_STACK
    mov ecx, 4
%ifdef CPU_X64
    cmp byte [rbx + N_OP], O_SQRT
    jne .st_4
    mov ecx, 8                      ; pengali 64-bit
.st_4:
%endif
    test byte [rbx + N_FL], FL_VEC
    jz .size
    mov dword [ra_vspill], 1
    mov ecx, 16
    mov eax, [ra_frame]
    add eax, 15
    and eax, -16
    mov [ra_frame], eax
.size:
    mov eax, [ra_frame]
    mov [rbx + N_W], eax
    add [ra_frame], ecx
.spilled:
    mov dword [ra_spill], 1
.r:
    ENDF
; coba register ecx. eax = 1 kalo dapet
.try:
    cmp ecx, NREGS
    jae .t_r
    cmp dword [ra_tight], 0
    je .t_class
    cmp ecx, SCRATCH
    je .t_r
.t_class:
    ; kelas register harus sama
    xor eax, eax
    cmp ecx, VEC0
    jb .t_c
    inc eax
.t_c:
    test byte [rbx + N_FL], FL_VEC
    jz .t_int
    xor eax, 1
.t_int:
    test eax, eax
    jnz .t_r
%ifdef CPU_X86
    mov al, [rbx + N_FL]
    and al, FL_BYTE | FL_VEC
    cmp al, FL_BYTE                 ; dua-duanya nyala artinya pecahan
    jne .t_byte
    cmp ecx, 4
    jae .t_r
.t_byte:
%endif
    push rcx
    call reg_ok
    pop rcx
    test eax, eax
    jz .t_r
    push rcx
    call ra_fits
    pop rcx
    test eax, eax
    jz .t_r
    call ra_take
    mov eax, 1
    ret
.t_r:
    xor eax, eax
    ret
