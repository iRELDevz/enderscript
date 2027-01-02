; tebak jangkauan nilai phi loop, buktiin pas loopnya kelar dibangun. kalo tebakannya salah,
; tebakannya dilebarin terus unitnya dibangun ulang. sama fakta dari kondisi if.

%define PT_STMT 0
%define PT_VAR  4
%define PT_PATH 8
%define PT_LO   12
%define PT_HI   16
%define PT_CNT  20
%define PT_NEXT 24
%define PT_SAFE 28              ; 1 = cek batas arraynya dipindah ke sebelum loop, 2 = counternya dibuang
                                ; variabel: ganjil = naik / turun rata tiap putaran (iv_dec), 2 = kirain gitu, ternyata bukan
%define PT_SIZE 32
%define MAX_PT  8192
%define MAX_RF  16384
%define MAX_KC  256
%define PT_HASH 1024
%define NW_MAX  256
%define WD_MAX  24
%define SQ_MAX  46340           ; yang lebih gede dari ini dikuadratin udah ga muat

BSS
pt_tab   resq 1
pt_n     resd 1         ; entri kepake (nomor 0 = ga ada)
pt_head  resd PT_HASH
pl_again resd 1         ; 1 = ada tebakan salah, bangun ulang
pl_try   resd 1
pl_no    resd 1         ; nomor bangunan
pl_want  resd 1         ; 1 = ada loop yang bisa dibikin lebih kenceng kalo tebakannya udah bener semua
pl_good  resd 1         ; 1 = bangunan sebelumnya semua tebakannya bener
bl_path  resd 1         ; pembeda salinan loop yang sama
rf_tab   resq 1         ; tumpukan variabel yang lagi dipersempit: nomor, nilai lama, nilai baru
rf_top   resd 1
; kondisi if yang udah pasti di sini: nodenya, benar / salahnya
kc_tab   resd MAX_KC * 2
kc_top   resd 1
dl_lo    resd 1
dl_hi    resd 1
dl_fuel  resd 1
pl_hold  resd 1         ; 1 = bangunan ini cuma buat ngerapetin tebakan, keputusan loop nanti dulu
pl_chg   resd 1         ; 1 = barusan ada yang dirapetin, coba sekali lagi
pl_round resd 1
wd_n     resd 1         ; angka dari kondisi-kondisi di loop yang lagi dicek: tempat berenti pas ngelebarin tebakan
wd_tab   resd WD_MAX
wd_slot  resq 1         ; variabel yang berubah di loopnya
wd_sn    resd 1
wd_if    resd 1         ; kondisi if-nya ikut dicatet (while), bukan cuma sisa bagi
nw_n     resd 1
nw_tab   resd NW_MAX * 4        ; entri tebakan, bawah, atas
CODE

; mulai unit baru: semua tebakan dilupain
pt_reset:
    mov dword [pt_n], 0
    mov dword [pl_try], 0
    mov dword [pl_chg], 0
    mov dword [pl_round], 0
    mov dword [kp_any], 0
    lea rax, [pt_head]
    mov ecx, PT_HASH
.l:
    mov dword [rax], 0
    add rax, 4
    dec ecx
    jnz .l
    ret

; ecx = statement loop, edx = variabel -> rax = entri tebakannya, 0 kalo tabelnya penuh
pt_get:
    push rbx
    push rsi
    push rdi
    mov esi, ecx
    mov edi, edx
    mov ebx, [bl_path]
    imul ecx, ecx, 0x9E3779B1
    add ecx, edx
    imul ecx, ecx, 0x85EBCA6B
    add ecx, ebx
    imul ecx, ecx, 0xC2B2AE35
    shr ecx, 22
    lea r8, [pt_head]
    lea r8, [r8 + rcx * 4]
    mov eax, [r8]
.find:
    test eax, eax
    jz .new
    shl rax, 5
    add rax, [pt_tab]
    cmp [rax + PT_STMT], esi
    jne .next
    cmp [rax + PT_VAR], edi
    jne .next
    cmp [rax + PT_PATH], ebx
    je .r
.next:
    mov eax, [rax + PT_NEXT]
    jmp .find
.full:
    mov dword [rax + PT_LO], INT_MIN
    mov dword [rax + PT_HI], INT_MAX
    jmp .out
.new:
    mov eax, [pt_n]
    inc eax
    cmp eax, MAX_PT
    jb .room
    xor eax, eax
    jmp .r
.room:
    mov [pt_n], eax
    mov ecx, [r8]
    mov [r8], eax
    shl rax, 5
    add rax, [pt_tab]
    mov [rax + PT_NEXT], ecx
    mov [rax + PT_STMT], esi
    mov [rax + PT_VAR], edi
    mov [rax + PT_PATH], ebx
    mov dword [rax + PT_LO], INT_MAX
    mov dword [rax + PT_HI], INT_MIN
    mov dword [rax + PT_CNT], 0
    mov dword [rax + PT_SAFE], 0
.r:
    ; udah kelamaan nebak: nyerah, anggap bisa apa aja
    test rax, rax
    jz .out
    cmp edi, -1
    je .out
    cmp dword [pl_try], 25
    ja .full
.out:
    pop rdi
    pop rsi
    pop rbx
    ret

; mau ngebangun: ada tebakan yang udah kelewat lebar? bangunan ini buat ngerapetin dulu
nar_start:
    mov dword [nw_n], 0
    mov eax, [pl_chg]
    mov [pl_hold], eax
    mov rcx, [pt_tab]
    mov edx, [pt_n]
.l:
    test edx, edx
    jz .r
    dec edx
    add rcx, PT_SIZE
    call .wide
    jnz .l
    mov dword [pl_hold], 1
    mov dword [pl_round], 0
.r:
    ret
; z kalo entri rcx tebakannya dilompatin ke batas dan belum pernah dirapetin
.wide:
    cmp dword [rcx + PT_VAR], -1
    je .no
    cmp dword [rcx + PT_CNT], 3
    jbe .no
    cmp dword [rcx + PT_CNT], 64
    jae .no
    xor eax, eax
    test eax, eax
    ret
.no:
    mov eax, 1
    test eax, eax
    ret

; tebakan entri rcx muat: yang beneran masuk cuma node awal edx sama node ujung loop r8d
nar_note:
    cmp dword [pl_hold], 0
    je .r
    mov eax, [rcx + PT_CNT]
    cmp eax, 4
    jb .r
    cmp eax, 128
    jae .r
    push rbx
    push rsi
    mov eax, edx
    add rax, [ir]
    mov edx, [rax + N_LO]
    mov esi, [rax + N_HI]
    mov eax, r8d
    add rax, [ir]
    cmp edx, [rax + N_LO]
    jle .lo
    mov edx, [rax + N_LO]
.lo:
    cmp esi, [rax + N_HI]
    jge .hi
    mov esi, [rax + N_HI]
.hi:
    sub rcx, [pt_tab]
    lea rax, [nw_tab]
    mov ebx, [nw_n]
.find:
    test ebx, ebx
    jz .new
    cmp [rax], ecx
    je .old
    add rax, 16
    dec ebx
    jmp .find
.new:
    cmp dword [nw_n], NW_MAX
    jae .out
    inc dword [nw_n]
    mov [rax], ecx
    mov [rax + 4], edx
    mov [rax + 8], esi
    jmp .out
.old:
    cmp edx, [rax + 4]
    jge .old_hi
    mov [rax + 4], edx
.old_hi:
    cmp esi, [rax + 8]
    jle .out
    mov [rax + 8], esi
.out:
    pop rsi
    pop rbx
.r:
    ret

; semua tebakan bangunan tadi bener: dirapetin ke yang kecatat, terus dibuktiin lagi di bangunan berikutnya
nar_apply:
    push rbx
    push rsi
    mov dword [pl_chg], 0
    lea rcx, [nw_tab]
    mov ebx, [nw_n]
.l:
    test ebx, ebx
    jz .marks
    dec ebx
    mov eax, [rcx]
    add rax, [pt_tab]
    mov edx, [rcx + 4]
    mov esi, [rcx + 8]
    add rcx, 16
    cmp edx, [rax + PT_LO]
    jle .hi
    mov [rax + PT_LO], edx
    mov dword [pl_chg], 1
.hi:
    cmp esi, [rax + PT_HI]
    jge .l
    mov [rax + PT_HI], esi
    mov dword [pl_chg], 1
    jmp .l
.marks:
    mov rcx, [pt_tab]
    mov ebx, [pt_n]
.m:
    test ebx, ebx
    jz .done
    dec ebx
    add rcx, PT_SIZE
    call nar_start.wide
    jnz .m
    mov dword [rcx + PT_CNT], 64
    jmp .m
.done:
    inc dword [pl_round]
    cmp dword [pl_round], 3
    jb .r
    mov dword [pl_chg], 0
.r:
    mov dword [pl_again], 1
    mov dword [pl_try], 0
    pop rsi
    pop rbx
    ret

; rcx = entri, edx = bawah, r8d = atas: dilebarin biar nutup jangkauan itu
pt_union:
    cmp edx, [rcx + PT_LO]
    jge .1
    mov [rcx + PT_LO], edx
.1:
    cmp r8d, [rcx + PT_HI]
    jle .2
    mov [rcx + PT_HI], r8d
.2:
    ret

; tebakan phi edx dicek sama nilai yang balik dari ujung loop.
; ecx = nilainya, r8 = entri (0 = ga ditebak), r9d = putaran paling banyak
FUNC phi_check, 16
    mov esi, ecx
    mov edi, edx
    mov r12, r8
    mov r13d, r9d
    test r12, r12
    jz .r
    ND rbx, edi
    ND rcx, esi
    mov eax, [rcx + N_LO]
    cmp eax, [rbx + N_LO]
    jl .delta
    mov eax, [rcx + N_HI]
    cmp eax, [rbx + N_HI]
    jg .delta
    cmp byte [rbx + N_OP], O_PHI
    jne .r
    mov eax, [rbx + N_A]
    add rax, [ir]
    mov edx, [rax + N_A]
    mov rcx, r12
    mov r8d, esi
    call nar_note
    jmp .r
.delta:
    cmp byte [rbx + N_OP], O_PHI
    jne .widen
    test r13d, r13d                 ; while: ga ada batesnya
    jz .widen
    ; paling banyak nambah segini tiap putaran?
    mov dword [dl_fuel], 400
    mov ecx, esi
    mov edx, edi
    call delta_of
    test eax, eax
    jz .times
    mov eax, [rbx + N_A]
    ND rcx, eax
    mov eax, [rcx + N_A]
    ND rcx, eax
    mov r14d, [rcx + N_LO]
    mov r15d, [rcx + N_HI]
    lea r8d, [r13d - 1]
    mov eax, [dl_lo]
    test eax, eax
    jns .d_hi
    IMULO eax, r8d, .widen
    add r14d, eax
    jo .widen
.d_hi:
    mov eax, [dl_hi]
    test eax, eax
    jle .d_ok
    IMULO eax, r8d, .widen
    add r15d, eax
    jo .widen
.d_ok:
    cmp r14d, [rbx + N_LO]
    jl .d_set
    cmp r15d, [rbx + N_HI]
    jle .r
    jmp .d_set
.times:
    ; x = x * k yang putarannya dikit: paling gede awal * k * k ..
    mov eax, esi
    call strip
    mov eax, [rcx + N_A]
    cmp byte [rcx + N_OP], O_SHL
    je .t_shl
    cmp byte [rcx + N_OP], O_MUL
    jne .widen
    ND r8, [rcx + N_B]
    cmp byte [r8 + N_OP], O_CONST
    jne .widen
    mov r8d, [r8 + N_LO]
    jmp .t_k
.t_shl:
    mov ecx, [rcx + N_C]
    mov r8d, 1
    shl r8d, cl
.t_k:
    cmp r8d, 1
    jle .widen
    call strip
    cmp eax, edi
    jne .widen
    ND rcx, [rbx + N_A]
    ND rcx, [rcx + N_A]
    mov r14d, [rcx + N_LO]
    mov r15d, [rcx + N_HI]
    test r14d, r14d
    js .widen
.t_l:
    dec r13d
    jle .d_ok
    IMULO r15d, r8d, .widen
    test r15d, r15d
    jnz .t_l
    jmp .d_ok
.d_set:
    mov dword [pl_again], 1
    mov edx, r14d
    mov r8d, r15d
    ; while: siapa tau udah ketahan kondisinya duluan
    cmp dword [wd_if], 0
    je .d_put
    cmp dword [r12 + PT_CNT], 8
    ja .d_put
    inc dword [r12 + PT_CNT]
    ND rcx, esi
    mov r9d, [rcx + N_LO]
    call wd_down
    ND rcx, esi
    mov r9d, [rcx + N_HI]
    call wd_up
.d_put:
    mov rcx, r12
    call pt_union
    jmp .r
.widen:
    mov dword [pl_again], 1
    ND rcx, esi
    mov edx, [rcx + N_LO]
    mov r8d, [rcx + N_HI]
    mov rcx, r12
    inc dword [rcx + PT_CNT]
    cmp dword [rcx + PT_CNT], 3
    jbe .union
    cmp dword [rcx + PT_CNT], 64
    jb .w_far
    mov dword [rcx + PT_CNT], 128   ; dirapetin malah salah: jangan lagi
.w_far:
    ; kelamaan, langsung lompat ke batas yang gampang
    cmp edx, [rcx + PT_LO]
    jge .w_hi
    test edx, edx
    mov r9d, edx
    mov edx, 0
    jns .w_hi
    mov edx, INT_MIN
    cmp dword [rcx + PT_CNT], 9
    ja .w_hi
    call wd_down
.w_hi:
    cmp r8d, [rcx + PT_HI]
    jle .union
    mov r9d, r8d
    mov r8d, INT_MAX
    cmp dword [rcx + PT_CNT], 9
    ja .union
    call wd_up
.union:
    call pt_union
.r:
    ENDF

; angka kondisi yang paling deket dari r9d: ke bawah (di atas edx) -> edx, ke atas (di bawah r8d) -> r8d
wd_down:
    mov r10d, [wd_n]
    lea r11, [wd_tab]
.l:
    dec r10d
    js wd_up.r
    mov eax, [r11 + r10 * 4]
    cmp eax, r9d
    jg .l
    cmp eax, edx
    jle .l
    mov edx, eax
    jmp .l
wd_up:
    mov r10d, [wd_n]
    lea r11, [wd_tab]
.l:
    dec r10d
    js .r
    mov eax, [r11 + r10 * 4]
    cmp eax, r9d
    jl .l
    cmp eax, r8d
    jge .l
    mov r8d, eax
    jmp .l
.r:
    ret

; akar ecx (>= 0) dibuletin ke bawah -> edx, satu bit satu bit dari atas
isqrt:
    xor edx, edx
    mov r8d, 32768
.l:
    lea r9d, [edx + r8d]
    mov eax, r9d
    imul eax, r9d
    test eax, eax
    js .n
    cmp eax, ecx
    jg .n
    mov edx, r9d
.n:
    shr r8d, 1
    test r8d, r8d
    jnz .l
    ret

; angka di perbandingan-perbandingan if di statement ecx..edx dicatet di wd_tab. r8 = frame loopnya,
; r9d = 0: cuma dari x = .. % m
FUNC wd_scan
    mov ebx, ecx
    mov r12d, edx
    mov eax, [r8 + CF_SLOT]
    add rax, [ir]
    mov [wd_slot], rax
    mov eax, [r8 + CF_N]
    mov [wd_sn], eax
    mov dword [wd_n], 0
    mov [wd_if], r9d
.l:
    cmp ebx, r12d
    jae .r
    STMT rcx, ebx
    inc ebx
    movzx edx, word [rcx + S_KIND]
    mov eax, [rcx + S_PARTS]
    mov rcx, [g_roots]
    cmp edx, SK_IF
    je .if
    cmp edx, SK_ASSIGN
    jne .l
    ; x = .. % m: ga mungkin lewat m - 1
    PART rcx, [rcx + rax * 4]
    cmp byte [rcx + V_KIND], VK_EXPR
    jne .l
    cmp byte [rcx + V_NEG], OP_MOD
    jne .l
    PART rcx, [rcx + V_DATA + 4]
    cmp byte [rcx + V_KIND], VK_INT
    jne .l
    mov ecx, [rcx + V_DATA]
    mov eax, [wd_n]
    cmp eax, WD_MAX - 2
    jae .l
    dec ecx
    inc dword [wd_n]
    lea rdx, [wd_tab]
    mov [rdx + rax * 4], ecx
    jmp .l
.if:
    cmp dword [wd_if], 0
    je .l
    mov ecx, [rcx + rax * 4]
    call wd_cond
    jmp .l
.r:
    ENDF

FUNC wd_cond
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_CMP
    je .cmp
    cmp eax, VK_AND
    je .two
    cmp eax, VK_OR
    jne .r
.two:
    mov ecx, [rbx + V_DATA]
    call wd_cond
    mov ecx, [rbx + V_DATA + 4]
    call wd_cond
    jmp .r
.cmp:
    mov ecx, [rbx + V_DATA]
    mov edx, [rbx + V_DATA + 4]
    call .square
    call .side
    mov ecx, [rbx + V_DATA + 4]
    mov edx, [rbx + V_DATA]
    call .square
    call .side
.r:
    ENDF
; node edx itu x * x? r12d = 1 kalo iya. ecx tetep
.square:
    xor r12d, r12d
    PART rdx, edx
    cmp byte [rdx + V_KIND], VK_EXPR
    jne .q_r
    cmp byte [rdx + V_NEG], OP_MUL
    jne .q_r
    mov eax, [rdx + V_DATA]
    mov edx, [rdx + V_DATA + 4]
    PART rax, eax
    PART rdx, edx
    cmp byte [rax + V_KIND], VK_VAR
    jne .q_r
    cmp byte [rdx + V_KIND], VK_VAR
    jne .q_r
    mov eax, [rax + V_DATA]
    cmp eax, [rdx + V_DATA]
    jne .q_r
    inc r12d
.q_r:
    ret
.side:
    PART rcx, ecx
    movzx eax, byte [rcx + V_KIND]
    mov ecx, [rcx + V_DATA]
    cmp eax, VK_INT
    je .put
    cmp eax, VK_VAR
    jne .s_r
    VARP rax, ecx
    cmp word [rax + VR_TYPE], TY_INT
    jne .s_r
    mov edx, [wd_sn]
    mov r8, [wd_slot]
.s_l:
    dec edx
    js .s_same
    cmp [r8 + rdx * 4], ecx
    je .s_r
    jmp .s_l
.s_same:
    mov rax, [cur]
    mov eax, [rax + rcx * 4]
    test eax, eax
    jz .s_r
    ND rax, eax
    mov ecx, [rax + N_LO]
    mov edx, [rax + N_HI]
    cmp ecx, edx
    je .put
    push rdx
    call .put
    pop rcx
    ; angkanya sendiri sama tetangganya: i != k berenti di k - 1
.put:
    mov eax, [wd_n]
    cmp eax, WD_MAX - 2
    jae .s_r
    test r12d, r12d
    jz .put_go
    test ecx, ecx
    js .put_go
    ; x * x <= n: x-nya berenti di sekitar akarnya. langkahnya mungkin lebih dari satu, jadi dilebihin
    push rcx
    call isqrt
    add edx, 8
    mov ecx, [wd_n]
    lea rax, [wd_tab]
    lea rax, [rax + rcx * 4]
    mov [rax], edx
    neg edx
    mov [rax + 4], edx
    add ecx, 2
    mov [wd_n], ecx
    pop rcx
    mov eax, [wd_n]
    cmp eax, WD_MAX - 2
    jae .s_r
.put_go:
    lea rdx, [wd_tab]
    lea rdx, [rdx + rax * 4]
    add eax, 3
    mov [wd_n], eax
    mov [rdx], ecx
    dec ecx
    mov [rdx + 4], ecx
    add ecx, 2
    mov [rdx + 8], ecx
.s_r:
    ret

; nilai ecx = phi edx + berapa? eax = 1 kalo ketauan, jangkauannya di dl_lo..dl_hi
FUNC delta_of, 32
    mov edi, edx
    dec dword [dl_fuel]
    js .no
    mov eax, ecx
    call strip
    mov esi, eax
    mov rbx, rcx
    cmp esi, edi
    jne .op
    mov dword [dl_lo], 0
    mov dword [dl_hi], 0
    jmp .yes
.op:
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ADD
    je .add
    cmp eax, O_SUB
    je .sub
    cmp eax, O_PHI
    je .phi
    cmp eax, O_SEL
    je .sel
    jmp .no
.add:
    mov r12d, [rbx + N_B]
    mov ecx, [rbx + N_A]
    mov edx, edi
    call delta_of
    test eax, eax
    jnz .add_rng
    mov r12d, [rbx + N_A]
    mov ecx, [rbx + N_B]
    mov edx, edi
    call delta_of
    test eax, eax
    jz .no
.add_rng:
    ND rcx, r12d
    mov eax, [rcx + N_LO]
    add [dl_lo], eax
    jo .no
    mov eax, [rcx + N_HI]
    add [dl_hi], eax
    jo .no
    jmp .yes
.sub:
    mov ecx, [rbx + N_A]
    mov edx, edi
    call delta_of
    test eax, eax
    jz .no
    mov eax, [rbx + N_B]
    ND rcx, eax
    mov eax, [dl_lo]
    sub eax, [rcx + N_HI]
    jo .no
    mov [dl_lo], eax
    mov eax, [dl_hi]
    sub eax, [rcx + N_LO]
    jo .no
    mov [dl_hi], eax
    jmp .yes
.sel:
    mov ecx, [rbx + N_B]
    mov edx, edi
    call delta_of
    test eax, eax
    jz .no
    mov eax, [dl_lo]
    mov [L(0)], eax
    mov eax, [dl_hi]
    mov [L(4)], eax
    mov ecx, [rbx + N_C]
    mov edx, edi
    call delta_of
    test eax, eax
    jz .no
    call .union
    jmp .out
.phi:
    mov eax, [rbx + N_B]
    ND r12, eax
    ND rcx, edi
    cmp eax, [rcx + N_B]
    je .no
    mov eax, [rbx + N_A]
    test eax, eax
    jz .no
    ND r13, eax
    cmp byte [r12 + N_OP], O_LOOP
    je .loop
    mov dword [L(0)], INT_MAX
    mov dword [L(4)], INT_MIN
.arg:
    mov ecx, [r13 + N_A]
    mov edx, edi
    call delta_of
    test eax, eax
    jz .no
    call .union
    mov eax, [r13 + N_C]
    test eax, eax
    jz .out
    ND r13, eax
    jmp .arg
.loop:
    ; phi loop di dalam: awalnya + tambahan tiap putaran * putarannya
    mov ecx, [r13 + N_A]
    mov edx, edi
    call delta_of
    test eax, eax
    jz .no
    mov eax, [r13 + N_C]
    test eax, eax
    jz .yes
    ND r13, eax
    mov eax, [dl_lo]
    mov [L(0)], eax
    mov eax, [dl_hi]
    mov [L(4)], eax
    mov ecx, [r13 + N_A]
    mov edx, esi
    call delta_of
    test eax, eax
    jz .no
    test word [r12 + N_AUX], 2
    jz .l_count
    ; putarannya ga ada batesnya: cuma boleh kalo ga nambah apa-apa
    mov eax, [dl_lo]
    or eax, [dl_hi]
    test eax, eax
    jnz .no
    jmp .out
.l_count:
    mov eax, [r12 + N_A]
    ND rcx, eax
    mov r8d, [rcx + N_HI]
    dec r8d
    mov eax, [dl_lo]
    test eax, eax
    jns .l_hi
    IMULO eax, r8d, .no
    add [L(0)], eax
    jo .no
.l_hi:
    mov eax, [dl_hi]
    test eax, eax
    jle .out
    IMULO eax, r8d, .no
    add [L(4)], eax
    jo .no
.out:
    mov eax, [L(0)]
    mov [dl_lo], eax
    mov eax, [L(4)]
    mov [dl_hi], eax
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
.union:
    mov eax, [dl_lo]
    cmp eax, [L(0) + 8]
    jge .u1
    mov [L(0) + 8], eax
.u1:
    mov eax, [dl_hi]
    cmp eax, [L(4) + 8]
    jle .u2
    mov [L(4) + 8], eax
.u2:
    ret

; ---- fakta dari kondisi

; kondisi ecx pasti bernilai edx (0/1) dari sini sampai region ini ditutup
FUNC refine
    mov r13d, edx
    mov eax, ecx
    call strip
    mov rbx, rcx
    mov ecx, [kc_top]
    cmp ecx, MAX_KC
    jae .noted
    inc dword [kc_top]
    lea rdx, [kc_tab]
    mov [rdx + rcx * 8], eax
    mov [rdx + rcx * 8 + 4], r13d
.noted:
    movzx eax, byte [rbx + N_OP]
    mov esi, [rbx + N_A]
    mov edi, [rbx + N_B]
    cmp eax, O_AND
    je .and
    cmp eax, O_OR
    je .or
    cmp eax, O_CMP
    jne .r
    movzx r12d, word [rbx + N_AUX]
    test r13d, r13d
    jnz .cmp
    xor r12d, 1
.cmp:
    ; bool == 0 / != 0
    cmp r12d, C_NE
    ja .vals
    ND rcx, edi
    cmp byte [rcx + N_OP], O_CONST
    jne .vals
    cmp dword [rcx + N_LO], 0
    jne .vals
    mov eax, esi
    call strip
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_AND
    je .mask
.not_mask:
    cmp eax, O_CMP
    je .bool
    cmp eax, O_AND
    je .bool
    cmp eax, O_OR
    jne .vals
.bool:
    cmp dword [rcx + N_LO], 0
    jne .vals
    cmp dword [rcx + N_HI], 1
    jne .vals
    mov ecx, esi
    mov edx, r12d
    call refine
    jmp .r
.mask:
    ; x & (2^k - 1) == 0: x kelipatan 2^k
    cmp r12d, C_EQ
    jne .not_mask
    mov edx, [rcx + N_B]
    ND rdx, edx
    cmp byte [rdx + N_OP], O_CONST
    jne .not_mask
    mov edx, [rdx + N_LO]
    lea r8d, [edx + 1]
    test r8d, edx
    jnz .not_mask
    push rcx
    push rcx
    mov ecx, r8d
    call bit_no
    pop rcx
    pop rcx
    mov edx, eax
    mov ecx, [rcx + N_A]
    call refine_tz
.vals:
    mov ecx, esi
    mov edx, r12d
    mov r8d, edi
    call refine_val
    mov ecx, r12d
    call cond_swap
    mov ecx, edi
    mov edx, eax
    mov r8d, esi
    call refine_val
    jmp .r
.and:
    test r13d, r13d
    jz .r
    jmp .both
.or:
    test r13d, r13d
    jnz .r
.both:
    ND rcx, esi
    call .is_bool
    jne .r
    ND rcx, edi
    call .is_bool
    jne .r
    mov ecx, esi
    mov edx, r13d
    call refine
    mov ecx, edi
    mov edx, r13d
    call refine
.r:
    ENDF
.is_bool:
    cmp dword [rcx + N_LO], 0
    jne .ib_r
    cmp dword [rcx + N_HI], 1
.ib_r:
    ret

; kondisi ecx udah pasti gara-gara if di luarnya? -> eax = node 0 / 1. kalo ga: ecx lagi
FUNC cond_known
    mov ebx, ecx
    ND rsi, ecx
    cmp byte [rsi + N_OP], O_CONST
    je .no
    ; (x >> k) & m: sama kayak x & (m << k), sama-sama nol atau sama-sama bukan
    cmp byte [rsi + N_OP], O_AND
    jne .look
    call bit_at
    jz .look
    mov edi, edx
    mov ecx, eax
    call mk_const
    MK O_AND, edi, eax, 0
    mov edi, eax
    xor ecx, ecx
    call mk_const
    MK O_CMP, edi, eax, 0, C_NE
    mov ebx, eax
    ND rsi, eax
.look:
    mov edi, [kc_top]
.l:
    dec edi
    js .no
    lea rax, [kc_tab]
    mov ecx, [rax + rdi * 8]
    mov r12d, [rax + rdi * 8 + 4]
    cmp ecx, ebx
    je .hit
    ; kebalikannya juga ketauan
    cmp byte [rsi + N_OP], O_CMP
    jne .l
    ND rdx, ecx
    cmp byte [rdx + N_OP], O_CMP
    jne .l
    movzx eax, word [rdx + N_AUX]
    movzx ecx, word [rsi + N_AUX]
    xor eax, 1
    cmp eax, ecx
    jne .l
    mov eax, [rdx + N_A]
    cmp eax, [rsi + N_A]
    jne .l
    mov eax, [rdx + N_B]
    cmp eax, [rsi + N_B]
    jne .l
    xor r12d, 1
.hit:
    mov ecx, r12d
    call mk_const
    jmp .r
.no:
    mov eax, ebx
.r:
    ENDF

; ecx = node a, edx = kondisi, r8d = node b: a kondisi b pasti benar
refine_val:
    push rbx
    push rsi
    ND rbx, ecx
    ND rsi, r8d
    mov r9d, [rbx + N_LO]           ; jangkauan baru
    mov eax, [rbx + N_HI]
    cmp edx, C_EQ
    je .eq
    cmp edx, C_NE
    je .ne
    cmp edx, C_LT
    je .lt
    cmp edx, C_LE
    je .le
    cmp edx, C_GE
    je .ge
    cmp edx, C_GT
    je .gt
    cmp edx, C_ULT
    je .ult
    cmp edx, C_ULE
    jne .r
    cmp dword [rsi + N_LO], 0
    jl .r
    call .pos
    jmp .le
.ult:
    cmp dword [rsi + N_LO], 0
    jl .r
    call .pos
.lt:
    mov edx, [rsi + N_HI]
    cmp edx, INT_MIN
    je .r
    dec edx
    jmp .max
.le:
    mov edx, [rsi + N_HI]
.max:
    cmp edx, eax
    jge .go
    mov eax, edx
    jmp .go
.gt:
    mov edx, [rsi + N_LO]
    cmp edx, INT_MAX
    je .r
    inc edx
    jmp .min
.ge:
    mov edx, [rsi + N_LO]
.min:
    cmp edx, r9d
    jle .go
    mov r9d, edx
    jmp .go
.eq:
    mov edx, [rsi + N_LO]
    cmp edx, r9d
    jle .eq1
    mov r9d, edx
.eq1:
    jmp .le
.ne:
    mov edx, [rsi + N_LO]
    cmp edx, [rsi + N_HI]
    jne .r
    cmp edx, r9d
    jne .ne1
    inc r9d
.ne1:
    cmp edx, eax
    jne .go
    dec eax
.go:
    mov edx, r9d
    mov r8d, eax
    pop rsi
    pop rbx
    jmp refine_rng
.pos:
    test r9d, r9d
    jns .pos_r
    xor r9d, r9d
.pos_r:
    ret
.r:
    pop rsi
    pop rbx
    ret

; variabel yang barusan diisi node ecx: ada kondisi yang udah pasti soal hitungan itu (while i * 2 <= n: c = i * 2)?
; jangkauannya ikut
FUNC refine_old
    mov eax, ecx
    call strip
    mov esi, eax
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_ADD
    jb .r
    cmp eax, O_SAR
    ja .r
    mov edi, [kc_top]
    mov r13d, 16                    ; yang terakhir-terakhir aja
.l:
    dec edi
    js .r
    dec r13d
    js .r
    lea rax, [kc_tab]
    mov ecx, [rax + rdi * 8]
    mov r14d, [rax + rdi * 8 + 4]
    ND rbx, ecx
    cmp byte [rbx + N_OP], O_CMP
    jne .l
    movzx r12d, word [rbx + N_AUX]
    test r14d, r14d
    jnz .sure
    xor r12d, 1
.sure:
    mov eax, [rbx + N_A]
    call strip
    mov edx, r12d
    mov r8d, [rbx + N_B]
    cmp eax, esi
    je .go
    mov eax, [rbx + N_B]
    call strip
    cmp eax, esi
    jne .l
    mov ecx, r12d
    call cond_swap
    mov edx, eax
    mov r8d, [rbx + N_A]
.go:
    mov ecx, esi
    call refine_val
    jmp .l
.r:
    ENDF

; node ecx pasti ada di [edx, r8d]: semua variabel yang isinya node itu ikut dipersempit
FUNC refine_rng
    mov r12d, edx
    mov r13d, r8d
    cmp r12d, r13d
    jg .r
    mov eax, ecx
    call strip
    mov esi, eax
    mov rbx, rcx
    cmp byte [rbx + N_OP], O_CONST
    je .r
    ; ada yang baru?
    cmp r12d, [rbx + N_LO]
    jg .new
    cmp r13d, [rbx + N_HI]
    jge .r
.new:
    xor edi, edi
.v:
    cmp edi, [n_touch]
    jae .sum
    mov rax, [v_touch]
    mov r14d, [rax + rdi * 4]
    inc edi
    mov rax, [cur]
    mov eax, [rax + r14 * 4]
    test eax, eax
    jz .v
    mov r15d, eax
    call strip
    mov edx, r12d
    mov r8d, r13d
    cmp eax, esi
    je .same
    ; variabel yang isinya x + k ikut ketauan juga, asal ga muter
    cmp byte [rcx + N_OP], O_ADD
    jne .quot
    ND rax, [rcx + N_B]
    cmp byte [rax + N_OP], O_CONST
    jne .v
    mov r9d, [rax + N_LO]
    add edx, r9d
    jo .v
    add r8d, r9d
    jo .v
    mov eax, [rcx + N_A]
    call strip
    cmp eax, esi
    jne .v
.same:
    mov eax, [rf_top]
    cmp eax, MAX_RF - 1
    jae .r
    mov ecx, r15d
    call mk_pi_range
    mov ecx, r14d
    mov edx, r15d
    call rf_push
    jmp .v
.quot:
    ; x / d juga: kalo x di bawah 100, x / 10 di bawah 10
    push rsi
    push rsi
    mov rsi, rcx
    call quot_at
    pop rsi
    pop rsi
    jz .v
    mov r9d, eax
    mov eax, edx
    call strip
    cmp eax, esi
    jne .v
    mov ecx, r9d
    mov eax, r12d
    cdq
    idiv ecx
    test edx, edx
    jns .q_lo
    dec eax                         ; geseran buletinnya ke bawah
.q_lo:
    mov r9d, eax
    mov eax, r13d
    cdq
    idiv ecx
    mov r8d, eax
    mov edx, r9d
    ND rax, r15d
    cmp edx, [rax + N_LO]
    jg .same
    cmp r8d, [rax + N_HI]
    jl .same
    jmp .v
.sum:
    ; x * x yang ga muter: x-nya ga lebih dari akarnya
    cmp byte [rbx + N_OP], O_MUL
    je .square
    ; x + k yang ga muter: x-nya ikut ketauan
    cmp byte [rbx + N_OP], O_ADD
    jne .r
    mov eax, [rbx + N_B]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .r
    mov edx, [rcx + N_LO]
    mov ecx, [rbx + N_A]
    ND rax, ecx
    mov r8d, [rax + N_LO]
    add r8d, edx
    jo .r
    mov r8d, [rax + N_HI]
    add r8d, edx
    jo .r
    mov r8d, r13d
    sub r8d, edx
    jo .r
    mov eax, r12d
    sub eax, edx
    jo .r
    mov edx, eax
    call refine_rng
.r:
    ENDF
.square:
    test r13d, r13d
    js .r
    mov eax, [rbx + N_A]
    call strip
    mov edi, eax
    mov eax, [rbx + N_B]
    call strip
    cmp eax, edi
    jne .r
    ND rax, [rbx + N_A]
    cmp dword [rax + N_LO], -SQ_MAX
    jl .r
    cmp dword [rax + N_HI], SQ_MAX
    jg .r
    mov ecx, r13d
    call isqrt
    mov r8d, edx
    neg edx
    mov ecx, edi
    call refine_rng
    jmp .r

; variabel ecx (nilai lamanya edx) sekarang isinya node eax
rf_push:
    mov r8d, [rf_top]
    inc dword [rf_top]
    shl r8, 4
    add r8, [rf_tab]
    mov [r8], ecx
    mov [r8 + 4], edx
    mov [r8 + 8], eax
    mov rdx, [cur]
    mov [rdx + rcx * 4], eax
    ret

; node ecx pasti kelipatan 2^edx
FUNC refine_tz
    mov r13d, edx
    mov eax, ecx
    call strip
    mov esi, eax
    xor edi, edi
.v:
    cmp edi, [n_touch]
    jae .r
    mov rax, [v_touch]
    mov r14d, [rax + rdi * 4]
    inc edi
    mov rax, [cur]
    mov eax, [rax + r14 * 4]
    test eax, eax
    jz .v
    mov r15d, eax
    call strip
    cmp eax, esi
    jne .v
    cmp byte [rcx + N_OP], O_CONST
    je .r
    mov eax, [rf_top]
    cmp eax, MAX_RF - 1
    jae .r
    mov ecx, O_PI
    call nd_new
    mov ebx, edx
    mov [rax + N_A], esi
    mov [rax + N_AUX], r13w
    ND rcx, r15d
    mov edx, [rcx + N_LO]
    mov [rax + N_LO], edx
    mov [rax + N_C], edx
    mov edx, [rcx + N_HI]
    mov [rax + N_HI], edx
    mov [rax + N_D], edx
    mov eax, ebx
    mov ecx, r14d
    mov edx, r15d
    call rf_push
    jmp .v
.r:
    ENDF

; nilai yang keluar lewat lompatan (daftar rax punya frame rbx): kalo fakta kondisi bikin
; variabelnya jadi angka pasti, tetep pakai nilai aslinya yang udah ada di register
FUNC edge_keep
    mov rdi, rax
    cmp dword [rf_top], 0
    je .r
    xor esi, esi
.l:
    cmp esi, [rbx + CF_N]
    jae .r
    mov r12d, [rdi + rsi * 4]
    test r12d, r12d
    jz .n
    ND rax, r12d
    cmp byte [rax + N_OP], O_CONST
    jne .n
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov r13d, [rax + rsi * 4]
    mov ecx, [rf_top]
.f:
    dec ecx
    js .n
    mov eax, ecx
    shl rax, 4
    add rax, [rf_tab]
    cmp [rax], r13d
    jne .f
    cmp [rax + 8], r12d
    jne .n
    mov r14d, [rax + 4]
    mov ecx, O_PI
    call nd_new
    mov [rdi + rsi * 4], edx
    push rax
    mov eax, r14d
    call strip
    pop rcx
    mov [rcx + N_A], eax
    ND rax, r12d
    mov eax, [rax + N_LO]
    mov [rcx + N_LO], eax
    mov [rcx + N_HI], eax
    mov [rcx + N_C], eax
    mov [rcx + N_D], eax
.n:
    inc esi
    jmp .l
.r:
    ENDF

; balikin variabel yang dipersempit sejak frame rcx dibuka
rf_restore:
    mov eax, [rcx + CF_KC]
    mov [kc_top], eax
    mov edx, [rcx + CF_RF]
.l:
    mov eax, [rf_top]
    cmp eax, edx
    jbe .r
    dec eax
    mov [rf_top], eax
    shl rax, 4
    add rax, [rf_tab]
    mov ecx, [rax]
    mov r8d, [rax + 4]
    mov rax, [cur]
    mov [rax + rcx * 4], r8d
    jmp .l
.r:
    ret
