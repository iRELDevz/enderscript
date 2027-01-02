; loop jadi vektor: badan loopnya dibangun biasa dulu (satu putaran satu nilai), terus diubah di tempat
; jadi 4, 8, 16, atau 32 putaran sekaligus. loop luar juga bisa, asal loop dalamnya jalan bareng di semua lajur.
;
; tiap nilai di badan loop punya kelas:
;   sama   = isinya sama di semua lajur, tetep dihitung sekali di register biasa
;   urut   = lajur ke-n isinya lajur pertama + n (counter, index), yang dihitung cuma lajur pertama
;   mundur = sama, tapi lajur pertama - n
;   beda   = tiap lajur sendiri-sendiri, pindah ke register simd
;
; deret x = x * a + c (rng, atau sekedar naik tetap) juga bisa: f diulang berapa kali pun bentuknya tetep
; x * a + c. jadi lajurnya diisi x, f(x), f(f(x)), .. terus tiap putaran loncat sekaligus selebar lajurnya

%define VC_CLASS 7
%define VC_SAME  1
%define VC_LIN   2
%define VC_REV   3
%define VC_VEC   4
%define VF_LIVE  8
%define VF_IN    16             ; ada di badan loop
%define VF_EXIT  32             ; dipake sesudah loop
%define VF_EXIT2 64             ; dipake lebih dari satu variabel sesudah loop
%define VF_RED   128            ; penjumlahan yang dikumpulin per lajur
%define VF_MASK  256            ; hasil perbandingan: 0 / -1, bukan 0 / 1
%define VF_INV   512            ; topengnya kebalik
%define VF_INVB  9              ; nomor bitnya
%define VF_ALIAS 1024           ; nilainya ada di node lain
%define VF_MM    2048           ; sel yang sebenernya max
%define VF_MIN   4096           ; sel yang sebenernya min
%define VF_MMR   8192           ; max / min yang dikumpulin per lajur
%define VF_DOT   0x4000         ; kali yang langsung dijumlahin
%define VF_AFF   0x8000         ; phi x = x * a + c. a di VE_VAL, c di VE_REF
%define VF_AFTER 0x10000        ; phi itu isinya udah x yang baru, bukan yang lama
%define VF_CHAIN 0x20000        ; bagian dari hitungan x * a + c-nya
%define VF_ARG   0x40000        ; m = v ? i : m, bareng sama max / min-nya. sel-nya: VE_REF = sel max / min,
                                ; VE_VAL = 1 kalo i-nya mundur
%define VF_FSUM  0x100000       ; s = s + x pecahan: dijumlahin satu-satu sesuai urutan, soalnya hasilnya beda
                                ; kalo urutannya diganti. x-nya doang yang simd
%define VF_PREV  0x200000       ; phi yang isinya nilai t punya putaran sebelumnya. t di VE_REF (jalar.asm)
%define VF_SCAN  0x400000       ; phi yang dijalarin
%define VF_SCN   0x800000       ; nilai barunya
%define VF_HSUM  0x80000        ; s = (s + x) % m: x semua lajur dijumlahin dulu, s-nya sendiri tetep satu.
                                ; ini tambahnya. VE_REF = 1 kalo x-nya di N_B

%define VE_FL   0
%define VE_USE  4
%define VE_VAL  8               ; bentuk simd yang udah pernah dibikin
%define VE_REF  12              ; node topeng / node pengganti / nilai awal

%define VX_MAX  1500            ; badan loop lebih gede dari ini ga usah
%define VX_OUT  128

BSS
vx_mark  resd 1
vx_end   resd 1
vx_cmp   resd 1                 ; perbandingan di ujung loop
vx_frame resq 1
vx_base  resd 1
vx_lim   resd 1
vx_tab   resq 1
vx_out   resq 1                 ; nilai dari luar loop yang udah disebar: node, hasil
vx_nout  resd 1
vx_w     resd 1                 ; byte per lajur
vx_vf    resd 1
vx_size  resd 1                 ; byte per register simd loop ini
vx_fl    resd 1                 ; bendera node simd selebar vx_w
vx_fl4   resd 1                 ; sama, tapi lajurnya 32 bit
vx_flp   resd 1                 ; sama, tapi isinya double
vx_flt   resd 1                 ; loopnya ada pecahannya: lajurnya 8 byte, int-nya tetep 4 byte
vx_nsum  resd 1                 ; penjumlahan VF_FSUM
vx_cost  resd 1                 ; ongkos hitungan pecahannya
vx_errs  resd 1                 ; bit 0: ada bagi nol yang dicek per lajur, bit 1: yang bisa error lebih dari satu baris
vx_line  resd 1                 ; baris yang bisa error
vec_max  resd 1                 ; byte per register simd paling banyak: 32 buat versi avx2, 16 biasanya
vec_any  resd 1                 ; 1 = unit ini ada simdnya
vx_edge  resd 1
vx_none  resd 4
vx_past  resd 1                 ; yang lagi dibandingin letaknya sesudah simpanannya
vec_off  resd 1                 ; registernya ga cukup: 1 = konstantanya ga dibawa ke luar loop,
                                ; 2 sama 3 = salinannya dikurangin, 4 = yang irit, 5 = ga boleh pakai simd
af_phi   resd 1                 ; phi yang lagi dicek deretnya
af_fuel  resd 1
af_ok    resd 1
af_mark  resd 1                 ; bendera buat node yang dilewatin
VQ_MAX equ 16
vq_tab   resd VQ_MAX * 4        ; hasil bagi yang udah ada: x, k, hasil, region
vq_n     resd 1
vm_u     resd 1                 ; badan loopnya ada berapa salinan
vm_pin   resd 1                 ; putarannya pasti, segini kali selebar lajurnya. 0 = biasa
vm_n     resd 1
vm_all   resq 1                 ; per salinan: node asli -> salinannya (0 = sama aja)
vm_tab   resq 1
vm_nest  resd 1                 ; ada loop / if di badannya: salinannya disisipin di samping aslinya, bukan di ujung
vm_at    resd 1                 ; salinan ditaruh sebelum node ini
vm_top   resd 1                 ; node pertama sesudah phi-phinya
%ifdef AVX2
; loop yang cuma bisa jadi simd kalo tiap lajur baca dari tempat yang beda (gather). ditunda dulu, siapa tau
; loop luarnya lebih enak dijadiin simd. dicoba lagi kalo semua loop lain udah diputusin
FAR_MAX equ 32
far_ok   resd 1                 ; sekarang boleh
far_hit  resd 1                 ; loop yang barusan dicek butuh itu
far_n    resd 1
far_mk   resd FAR_MAX           ; marker loopnya
far_ent  resq FAR_MAX           ; entri rencananya
%endif
CODE

%ifdef AVX2
; loop marker edx, entri rcx: dicatat. eax = 0 cuma ganti marker kalo udah ada
far_note:
    push rbx
    push rsi
    lea rsi, [far_ent]
    lea rbx, [far_mk]
    xor r8d, r8d
.l:
    cmp r8d, [far_n]
    jae .new
    cmp [rsi + r8 * 8], rcx
    je .set
    inc r8d
    jmp .l
.new:
    test eax, eax
    jz .r
    cmp r8d, FAR_MAX
    jae .r
    mov [rsi + r8 * 8], rcx
    inc dword [far_n]
.set:
    mov [rbx + r8 * 4], edx
.r:
    pop rsi
    pop rbx
    ret

; loop vx_* udah jadi simd: yang di dalamnya ga usah lagi
far_drop:
    push rbx
    push rsi
    lea rsi, [far_ent]
    lea rbx, [far_mk]
    mov ecx, [far_n]
.l:
    dec ecx
    js .r
    mov eax, [rbx + rcx * 4]
    cmp eax, [vx_mark]
    jbe .l
    dec dword [far_n]
    mov edx, [far_n]
    mov eax, [rbx + rdx * 4]
    mov [rbx + rcx * 4], eax
    mov rax, [rsi + rdx * 8]
    mov [rsi + rcx * 8], rax
    jmp .l
.r:
    pop rsi
    pop rbx
    ret

; rencana semua loop yang dicatat diulang, sekarang boleh gather. z kalo ga ada
far_go:
    cmp dword [vec_max], 32
    jne .no
    cmp dword [far_ok], 0
    jne .no
    mov ecx, [far_n]
    cmp ecx, 0
    je .no
    mov dword [far_ok], 1
    mov dword [far_n], 0
    lea rdx, [far_ent]
.l:
    dec ecx
    js .yes
    mov rax, [rdx + rcx * 8]
    mov dword [rax + PT_LO], 0
    mov dword [rax + PT_HI], 0
    mov dword [rax + PT_CNT], 0
    jmp .l
.yes:
    mov eax, 1
    test eax, eax
    ret
.no:
    xor eax, eax
    test eax, eax
    ret
%endif

; eax = node -> rax = catatannya (yang di luar loop: catatan kosong)
vent:
    sub eax, [vx_base]
    jb .no
    shr eax, 6
    cmp eax, [vx_lim]
    jae .no
    shl rax, 4
    add rax, [vx_tab]
    ret
.no:
    lea rax, [vx_none]
    mov dword [rax], 0
    mov dword [rax + 4], 0
    mov dword [rax + 8], 0
    mov dword [rax + 12], 0
    ret

; eax = node -> eax = kelasnya (0 = belum ketauan). rcx = alamat node yang udah dikupas
vclass:
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .same
    push rcx
    call vent
    pop rcx
    mov eax, [rax]
    test eax, VF_IN
    jz .same
    and eax, VC_CLASS
    ret
.same:
    mov eax, VC_SAME
    ret

; node eax dipake: tandain sampai ke akarnya
FUNC vlive
    call strip
    mov rsi, rcx
    cmp byte [rsi + N_OP], O_CONST
    je .r
    call vent
    mov ecx, [rax]
    test ecx, VF_IN
    jz .r
    inc dword [rax + VE_USE]
    test ecx, VF_LIVE
    jnz .r
    or ecx, VF_LIVE
    mov [rax], ecx
    movzx eax, byte [rsi + N_OP]
    cmp eax, O_PHI
    je .phi
    call vlive_ops
    jmp .r
.phi:
    mov edi, [rsi + N_A]
.arg:
    test edi, edi
    jz .r
    ND rbx, edi
    mov edi, [rbx + N_C]
    mov eax, [rbx + N_A]
    call vlive
    jmp .arg
.r:
    ENDF

; semua operand node rsi
FUNC vlive_ops
    movzx eax, byte [rsi + N_OP]
    call op_uses
    mov edi, eax
    test edi, 1
    jz .b
    mov eax, [rsi + N_A]
    test eax, eax
    jz .b
    call vlive
.b:
    test edi, 2
    jz .c
    mov eax, [rsi + N_B]
    test eax, eax
    jz .c
    call vlive
.c:
    test edi, 4
    jz .r
    mov eax, [rsi + N_C]
    call vlive
.r:
    ENDF

; maju di badan loop: esi = nomor, rbx = alamat. z kalo udah nyampe ujung
vstep:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
    mov ebx, esi
    add rbx, [ir]
    cmp esi, [vx_end]
    ret

; edx = 1 kalo min, jangkauannya eax..ecx -> edx = aux O_VMM
mm_aux:
    test eax, eax
    jns .pos
    or edx, 2
.pos:
    cmp eax, -32768
    jl .r
    ; angka positif urutannya sama kayak bit float
    cmp eax, 0
    jl .small
    cmp ecx, 0x7F800000
    jg .r
    or edx, 8
.small:
    cmp ecx, 32767
    jg .r
    or edx, 4
.r:
    ret

; node ecx = sel yang isinya max / min? eax = 0 bukan, 1 max, 2 min. edx, r8d = dua nilainya
mm_kind:
    push rbx
    push rsi
    push rdi
    ND rbx, ecx
    xor edi, edi
    mov eax, [rbx + N_A]
    call strip
    cmp byte [rcx + N_OP], O_CMP
    jne .r
    movzx esi, word [rcx + N_AUX]
    cmp esi, C_LT
    jb .r
    cmp esi, C_GT
    ja .r
    and esi, 1                      ; 1 = kiri lebih gede yang diambil
    push rcx
    mov eax, [rbx + N_B]
    call strip
    mov edx, eax
    mov eax, [rbx + N_C]
    call strip
    mov r8d, eax
    pop rbx
    mov eax, [rbx + N_A]
    call strip
    cmp eax, edx
    je .same
    cmp eax, r8d
    jne .r
    xor esi, 1
    mov eax, [rbx + N_B]
    call strip
    cmp eax, edx
    je .yes
    jmp .r
.same:
    mov eax, [rbx + N_B]
    call strip
    cmp eax, r8d
    jne .r
.yes:
    mov edi, 2
    sub edi, esi
.r:
    mov eax, edi
    pop rdi
    pop rsi
    pop rbx
    ret

; jarak simpanan rcx sama akses rdx di array yang sama baru ketauan pas jalan, tapi tetap selama loopnya:
; dicek sekali sebelum loopnya mulai (dr_*). kalo ga aman, yang jalan versi biasa. eax = 1 kalo bisa
DR_MAX equ 8
BSS
dr_on   resd 1                  ; 1 = boleh, lagi dicoba, 2 = kondisinya beneran dipasang
dr_want resd 1                  ; butuh dicek
dr_if   resd 1                  ; if pembungkus loop simdnya, region isinya, kondisinya
dr_rg   resd 1
dr_cond resd 1
dr_cnt  resd 1
dr_n     resd 1                 ; node: banyak putarannya
dr_list resd DR_MAX
CODE
FUNC dep_run, 40
    mov rbx, rcx
    mov rsi, rdx
    cmp dword [dr_on], 0
    je .no
    ; dua-duanya langsung di badan loopnya
    ND rax, [vx_mark]
    mov r14d, [rax + N_C]
    ND rax, r14d
    mov r13d, [rax + N_RG]
    cmp [rbx + N_RG], r13d
    jne .no
    cmp [rsi + N_RG], r13d
    jne .no
    mov eax, [rsi + N_A]
    test eax, eax
    jz .no
    ; indexnya sama persis, bedanya cuma angkanya (a[i] sama a[i - 1]): jaraknya udah ketauan dari sekarang,
    ; dicek pas jalan juga bakal tetep ga aman
    call strip
    mov edi, eax
    mov eax, [rbx + N_A]
    test eax, eax
    jz .no
    call strip
    cmp eax, edi
    je .no
    mov eax, [fc_phi]
    mov [L(0)], eax
    mov eax, [fc_rg]
    mov [L(4)], eax
    mov eax, [fc_u]
    mov [L(8)], eax
    mov [fc_phi], r14d
    mov dword [fc_u], 0
    cmp dword [dr_on], 1
    je .in_loop
    mov r13d, [dr_rg]
.in_loop:
    mov [fc_rg], r13d
    xor r15d, r15d
    ; naiknya harus sama-sama satu, atau sama-sama turun satu
    mov eax, [rbx + N_A]
    call fc_slope
    test eax, eax
    jz .back
    mov edi, edx
    cmp edi, 1
    je .unit
    cmp edi, -1
    jne .back
.unit:
    mov eax, [rsi + N_A]
    call fc_slope
    test eax, eax
    jz .back
    mov [L(20)], edx
    cmp edx, edi
    je .want
    add edx, edi
    test edx, edx
    jnz .back
.want:
    mov r15d, 1
    mov [dr_want], r15d
    cmp dword [dr_on], 1
    je .back
    ; dihitung di depan if-nya
    xor ecx, ecx
    call fc_regions
    mov eax, [ins_at]
    mov [L(12)], eax
    mov eax, [rg_cur]
    mov [L(16)], eax
    mov eax, [dr_if]
    mov [ins_at], eax
    ND rcx, eax
    mov eax, [rcx + N_RG]
    mov [rg_cur], eax
    mov ecx, 1
    call mk_const
    mov r14d, eax
    cmp edi, [L(20)]
    jne .meet
    mov ecx, eax
    mov eax, [rbx + N_A]
    call fc_eval
    mov r12d, eax
    mov ecx, r14d
    mov eax, [rsi + N_A]
    call fc_eval
    MK O_SUB, r12d, eax, 0
    mov r12d, eax
    mov ecx, [rbx + N_D]
    sub ecx, [rsi + N_D]
    call mk_const
    MK O_ADD, r12d, eax, 0
    mov r12d, eax
    ; simpanan dikurang yang lain. dibalik kalo loopnya turun, atau yang lain itu belakangan di badannya
    xor eax, eax
    cmp edi, 0
    jg .up
    inc eax
.up:
    xor eax, [vx_past]
    test eax, eax
    jz .signed
    MK O_NEG, r12d, 0, 0
    mov r12d, eax
.signed:
    xor ecx, ecx
    call mk_const
    MK O_CMP, r12d, eax, 0, C_LE
    mov r14d, eax
    mov ecx, [rbx + N_C]
    call el_size
    mov ecx, eax
    mov eax, 32
    xor edx, edx
    div ecx
    mov ecx, eax
    call mk_const
    MK O_CMP, r12d, eax, 0, C_GE
.or:
    MK O_OR, r14d, eax, 0
    ND rcx, eax
    cmp byte [rcx + N_OP], O_CONST
    jne .find
    mov r15d, [rcx + N_LO]          ; pasti aman / pasti engga
    jmp .out
.find:
    mov ecx, [dr_cnt]
    lea rdx, [dr_list]
.f:
    test ecx, ecx
    jz .new
    cmp [rdx], eax
    je .out
    add rdx, 4
    dec ecx
    jmp .f
.new:
    cmp dword [dr_cnt], DR_MAX
    jae .many
    mov [rdx], eax
    inc dword [dr_cnt]
    mov ecx, [dr_cond]
    test ecx, ecx
    jz .set
    MK O_AND, ecx, eax, 0
.set:
    mov [dr_cond], eax
    jmp .out
.many:
    xor r15d, r15d
    jmp .out
    ; yang satu naik yang satu turun: aman kalo sampai putaran terakhir belum ketemu, atau dari awal udah saling ngejauh
.meet:
    cmp edi, 1
    je .m_up
    xchg rbx, rsi
.m_up:
    mov ecx, [dr_n]
    call .m_two
    MK O_CMP, r12d, eax, 0, C_LT
    mov [L(24)], eax
    mov ecx, r14d
    call .m_two
    MK O_CMP, r12d, eax, 0, C_GT
    mov r14d, [L(24)]
    jmp .or
; index dua-duanya pas counternya ecx -> r12d, eax
.m_two:
    push rcx
    mov rdx, rbx
    call .m_at
    mov r12d, eax
    pop rcx
    mov rdx, rsi
.m_at:
    push rdx
    mov eax, [rdx + N_A]
    call fc_eval
    pop rdx
    push rax
    mov ecx, [rdx + N_D]
    call mk_const
    pop rdx
    MK O_ADD, edx, eax, 0
    ret
.out:
    mov eax, [L(12)]
    mov [ins_at], eax
    mov eax, [L(16)]
    mov [rg_cur], eax
    mov ecx, 1
    call fc_regions
.back:
    mov eax, [L(0)]
    mov [fc_phi], eax
    mov eax, [L(4)]
    mov [fc_rg], eax
    mov eax, [L(8)]
    mov [fc_u], eax
    mov eax, r15d
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; simpanan (node rcx) sama akses lain ke array yang sama (node rdx) aman dijadiin simd?
; eax = 1 kalo iya. dihitung jaraknya: putaran keberapa yang satu nyentuh elemen yang lain
FUNC dep_ok, 16
    mov rbx, rcx
    mov rsi, rdx
    mov r12d, [rbx + N_D]
    sub r12d, [rsi + N_D]
    mov r13d, r12d                  ; jarak alamat paling kecil / paling besar
    mov eax, [rsi + N_A]
    test eax, eax
    jz .range
    ; jaraknya cuma tetap kalo dua-duanya jalan ke arah yang sama
    call vclass
    mov edi, eax
    mov eax, [rbx + N_A]
    call vclass
    cmp eax, edi
    jne .range
    mov eax, [rsi + N_A]
    call strip
    mov r15, rcx
    mov r14d, eax
    mov eax, [rbx + N_A]
    call strip
    mov rdi, rcx
    cmp eax, r14d
    je .dist
    ; yang lain = simpanan +- w
    mov r8, r15
    mov r9d, eax
    call .offset
    jz .flip
    ; simpanan = yang lain +- w
    mov r8, rdi
    mov r9d, r14d
    call .offset
    jnz .range
    jmp .add
.flip:
    neg ecx
    neg edx
    xchg ecx, edx
.add:
    ; ecx..edx = simpanan dikurang yang lain
    add r12d, ecx
    jo .range
    add r13d, edx
    jo .range
.dist:
    mov eax, [rbx + N_A]
    call vclass
    cmp eax, VC_REV
    jne .dir
    neg r12d
    neg r13d
    xchg r12d, r13d
.dir:
    ; > 0: yang lain nyentuh elemennya belakangan, jadi di badan loop juga harus belakangan.
    ; dibolak-balik kalo < 0. di loop dalam urutannya campur aduk
    mov ecx, [rbx + N_RG]
    call .depth
    jne .deep
    mov ecx, [rsi + N_RG]
    call .depth
    jne .deep
    cmp dword [vx_past], 0
    jne .past
    cmp r13d, 0
    jle .yes
    jmp .far_up
.past:
    cmp r12d, 0
    jge .yes
    jmp .far_down
.deep:
    mov eax, r12d
    or eax, r13d
    test eax, eax
    jz .yes
    mov ecx, [vec_max]              ; lajurnya ga mungkin lebih banyak dari ini
    neg ecx
    cmp r13d, ecx
    jle .yes
.far_up:
    cmp r12d, [vec_max]
    jge .yes
.far_down:
    mov ecx, [vec_max]
    neg ecx
    cmp r13d, ecx
    jle .yes
.range:
    ; elemen yang disentuh ga pernah ketemu
    mov rcx, rbx
    call .span
    mov r12d, r8d
    mov r13d, r9d
    mov rcx, rsi
    call .span
    cmp r9d, r12d
    jl .yes
    cmp r8d, r13d
    jg .yes
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF
; region ecx sedalam badan loopnya? z kalo iya
.depth:
    ND rcx, ecx
    mov eax, [rcx + RG_DEP]
    ND rcx, [vx_mark]
    ND rcx, [rcx + N_C]
    ND rcx, [rcx + N_RG]
    cmp eax, [rcx + RG_DEP]
    ret
; index node rcx -> r8d..r9d
.span:
    mov r10d, [rcx + N_D]
    xor r8d, r8d
    xor r9d, r9d
    mov eax, [rcx + N_A]
    test eax, eax
    jz .sp_go
    ND rcx, eax
    mov r8d, [rcx + N_LO]
    mov r9d, [rcx + N_HI]
.sp_go:
    ; batasnya muter = ga ketauan
    mov eax, r8d
    add eax, r10d
    jo .sp_full
    mov r8d, eax
    mov eax, r9d
    add eax, r10d
    jo .sp_full
    mov r9d, eax
    ret
.sp_full:
    mov r8d, INT_MIN
    mov r9d, INT_MAX
    ret
; node r8 = node nomor r9d + w (atau - w)? z kalo iya, w di ecx..edx
.offset:
    movzx eax, byte [r8 + N_OP]
    cmp eax, O_ADD
    je .of_go
    cmp eax, O_SUB
    jne .of_r
.of_go:
    mov eax, [r8 + N_A]
    call strip
    cmp eax, r9d
    mov eax, [r8 + N_B]
    je .of_w
    cmp byte [r8 + N_OP], O_ADD
    jne .of_r
    call strip
    cmp eax, r9d
    jne .of_r
    mov eax, [r8 + N_A]
.of_w:
    ND rax, eax
    mov ecx, [rax + N_LO]
    mov edx, [rax + N_HI]
    cmp ecx, -0x3FFFFFFF
    jl .of_no
    cmp edx, 0x3FFFFFFF
    jg .of_no
    cmp byte [r8 + N_OP], O_ADD
    je .of_yes
    neg ecx
    neg edx
    xchg ecx, edx
.of_yes:
    cmp eax, eax
.of_r:
    ret
.of_no:
    mov eax, 1
    test eax, eax
    ret

; node ecx = [af_phi] * eax + edx? af_ok jadi 0 kalo bukan
FUNC affine
    dec dword [af_fuel]
    js .no
    mov eax, ecx
    call strip
    mov rbx, rcx
    cmp eax, [af_phi]
    je .self
    movzx esi, byte [rbx + N_OP]
    cmp esi, O_CONST
    je .const
    call vent
    mov ecx, [af_mark]
    or [rax], ecx
    cmp esi, O_ADD
    je .two
    cmp esi, O_SUB
    je .two
    mov r12d, -1
    cmp esi, O_NEG
    je .scale
    cmp esi, O_SHL
    je .shl
    cmp esi, O_MUL
    jne .no
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .no
    mov r12d, [rcx + N_LO]
    jmp .scale
.no:
    mov dword [af_ok], 0
    xor eax, eax
    xor edx, edx
    jmp .r
.self:
    mov eax, 1
    xor edx, edx
    jmp .r
.const:
    xor eax, eax
    mov edx, [rbx + N_LO]
    jmp .r
.shl:
    mov ecx, [rbx + N_C]
    mov eax, 1
    shl eax, cl
    mov r12d, eax
.scale:
    mov ecx, [rbx + N_A]
    call affine
    imul eax, r12d
    imul edx, r12d
    jmp .r
.two:
    mov ecx, [rbx + N_A]
    call affine
    mov r12d, eax
    mov r13d, edx
    mov ecx, [rbx + N_B]
    call affine
    cmp esi, O_ADD
    je .sum
    neg eax
    neg edx
.sum:
    add eax, r12d
    add edx, r13d
.r:
    ENDF

; loop vx_* boleh diutak-atik? eax = 1 kalo iya, sekalian nyatet isinya yang beneran kepake
FUNC vx_scan
    mov dword [vx_nout], 0
    mov dword [vx_flt], 0
    cmp dword [vec_off], 5
    jae .no
    mov eax, [vx_mark]
    mov [vx_base], eax
    mov ecx, [ir_top]
    sub ecx, eax
    shr ecx, 6
    cmp ecx, VX_MAX
    ja .no
    mov [vx_lim], ecx
    shl ecx, 4
    call ir_bytes
    mov [vx_tab], rax
    mov ecx, VX_OUT * 8
    call ir_bytes
    mov [vx_out], rax

    ; isi loopnya boleh apa aja
    mov esi, [vx_mark]
.p1:
    call vstep
    je .p1_done
    test byte [rbx + N_FL], FL_VEC
    jnz .p1_flt
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_PHI
    jbe .p1_ok
    cmp eax, O_SQRT
    je .p1_ok
    cmp eax, O_FCMP
    je .p1_ok
    cmp eax, O_VLAST
    jne .p1_eff
    cmp word [rbx + N_AUX], 2
    je .p1_ok
.p1_eff:
    cmp eax, O_ARG
    jb .no
    cmp eax, O_BR
    jb .p1_ok
    je .p1_br
    cmp eax, O_STORE
    je .p1_store
    cmp eax, O_CHECK
    je .p1_chk
    cmp eax, O_DIVCHK
    jne .no
    jmp .p1_ok
.p1_chk:
    cmp word [rbx + N_AUX], 0
    jne .no
.p1_ok:
    mov eax, esi
    call vent
    mov dword [rax], VF_IN
    jmp .p1
.p1_store:
    mov eax, [rbx + N_B]
    call flt_node
    jne .p1_ok
    mov dword [vx_flt], 1
    jmp .p1_ok
.p1_flt:
    ; yang udah jadi simd ga usah lagi
    IS_FLT rbx
    jne .no
    mov dword [vx_flt], 1
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_PHI
    je .p1_ok
    cmp eax, O_LOAD
    je .p1_ok
    cmp eax, O_LOADV
    je .p1_ok
    cmp eax, O_FADD
    jb .no
    cmp eax, O_I2F
    ja .no
    jmp .p1_ok
.p1_br:
    ; return bisa keluar lebih jauh dari loop ini, itu ga bisa
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    je .p1_ok
    call vent
    test dword [rax], VF_IN
    jnz .p1_ok
    ; (kecuali pencarian: keluarnya diurus versi biasanya)
    cmp dword [ln_mode], 2
    je .p1_ok
    jmp .no
.p1_done:
    ; pecahan: loop yang lajurnya berenti sendiri-sendiri belum bisa
    cmp dword [vx_flt], 0
    je .p1_int
    cmp dword [ln_mode], 0
    jne .no
.p1_int:
    ; counter dipake loopnya sendiri biarpun badannya ga butuh
    ND rcx, [vx_mark]
    mov eax, [rcx + N_C]
    call vent
    or dword [rax], VF_LIVE

    ; yang beneran kepake
    mov esi, [vx_mark]
.p2:
    call vstep
    je .p2_done
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_IF
    jb .p2
    jne .p2_go
    mov eax, [rbx + N_A]
    cmp eax, [vx_cmp]
    je .p2
.p2_go:
    push rsi
    push rsi
    mov rsi, rbx
    call vlive_ops
    pop rsi
    pop rsi
    jmp .p2
.p2_done:
    mov rbx, [vx_frame]
    mov edi, [rbx + CF_EDGE]
    cmp dword [ln_mode], 2
    je .p2_find
    test edi, edi
    jz .no
    mov [vx_edge], edi
    add rdi, [ir]
    cmp dword [rdi + EG_NEXT], 0
    jne .no
    xor esi, esi
    jmp .p2x
    ; pencarian: jalan keluarnya banyak. nilainya nanti diganti nilai awal, terus versi biasanya jalan
    ; paling dikit satu putaran. jadi yang keluar cukup ditandain kepake: kalo butuh putaran
    ; sebelumnya, ketauan sama ln_check
.p2_find:
    test edi, edi
    jz .p2_up
    add rdi, [ir]
    xor esi, esi
.p2_f:
    cmp esi, [rbx + CF_N]
    jae .p2_fn
    mov eax, [rdi + rsi * 4 + EG_VALS]
    inc esi
    test eax, eax
    jz .p2_f
    call vlive
    jmp .p2_f
.p2_fn:
    mov edi, [rdi + EG_NEXT]
    jmp .p2_find
    ; yang langsung keluar dari blok di luarnya (return) juga
.p2_up:
    sub rbx, CF_SIZE
    cmp rbx, [cf_stack]
    jb .yes
    mov edi, [rbx + CF_EDGE]
.p2_ul:
    test edi, edi
    jz .p2_up
    add rdi, [ir]
    mov eax, [rdi + EG_JUMP]
    call vent
    test dword [rax], VF_IN
    jz .p2_un
    xor esi, esi
.p2_us:
    cmp esi, [rbx + CF_N]
    jae .p2_un
    mov eax, [rdi + rsi * 4 + EG_VALS]
    inc esi
    test eax, eax
    jz .p2_us
    call vlive
    jmp .p2_us
.p2_un:
    mov edi, [rdi + EG_NEXT]
    jmp .p2_ul
.p2x:
    cmp esi, [rbx + CF_N]
    jae .yes
    mov eax, [rdi + rsi * 4 + EG_VALS]
    inc esi
    test eax, eax
    jz .p2x
    mov r12d, eax
    call vlive
    mov eax, r12d
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .p2x
    call vent
    mov ecx, [rax]
    test ecx, VF_IN
    jz .p2x
    dec dword [rax + VE_USE]
    test ecx, VF_EXIT
    jz .p2x1
    or ecx, VF_EXIT2
.p2x1:
    or ecx, VF_EXIT
    mov [rax], ecx
    jmp .p2x

.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; if x < v: v = x, m = i -> m-nya ikut per lajur juga. di ujung: dari lajur yang v-nya paling kecil,
; ambil i yang paling duluan. yang kayak gitu ditandain VF_ARG, jadi v-nya tinggal max / min biasa
FUNC arg_scan, 16
    cmp dword [ln_mode], 0
    jne .r
    mov esi, [vx_mark]
.l:
    call vstep
    je .r
    cmp byte [rbx + N_OP], O_PHI
    jne .l
    ND rcx, [vx_mark]
    cmp [rcx + N_C], esi
    je .l
    mov ecx, esi
    call .latch
    jz .l
    mov r12d, eax                   ; sel-nya m
    mov ecx, eax
    call mm_kind
    test eax, eax
    jnz .l
    ND r13, r12d
    mov eax, [r13 + N_A]
    call strip
    mov r14d, eax
    cmp byte [rcx + N_OP], O_CMP
    jne .l
    mov r15, rcx
    ; m-nya di sisi mana? edi = kapan i-nya diambil
    movzx edi, word [r15 + N_AUX]
    cmp edi, C_LT
    jb .l
    cmp edi, C_GT
    ja .l
    mov eax, [r13 + N_C]
    call strip
    cmp eax, esi
    je .side
    mov eax, [r13 + N_B]
    call strip
    cmp eax, esi
    jne .l
    xor edi, 1
.side:
    ; kalo sama m-nya ga ganti
    cmp edi, C_LT
    je .strict
    cmp edi, C_GT
    jne .l
.strict:
    ; v-nya di kiri apa di kanan
    mov eax, [r15 + N_B]
    call strip
    call .is_v
    jnz .found
    mov ecx, edi
    call cond_swap
    mov edi, eax
    mov eax, [r15 + N_A]
    call strip
    call .is_v
    jz .l
.found:
    ; diambil waktu x < v: min. x > v: max
    mov ecx, 2
    cmp edi, C_LT
    je .dir
    dec ecx
.dir:
    cmp ecx, edx
    jne .l
    mov [L(0)], eax
    ; m sama sel-nya ga dipake yang lain
    mov eax, esi
    call vent
    mov ecx, [rax]
    test ecx, VF_LIVE
    jz .l
    test ecx, VF_EXIT
    jnz .l
    cmp dword [rax + VE_USE], 1
    jne .l
    mov eax, r12d
    call vent
    cmp dword [rax + VE_USE], 1
    jne .l
    test dword [rax], VF_IN
    jz .l
    mov ecx, [r13 + N_RG]
    cmp ecx, [rbx + N_RG]
    jne .l
    or dword [rax], VF_MMR | VF_ARG
    mov ecx, [L(0)]
    mov [rax + VE_REF], ecx
    mov eax, esi
    call vent
    or dword [rax], VC_VEC | VF_MMR | VF_ARG
    mov eax, r14d
    call vent
    or dword [rax], VF_ARG
    dec dword [rax + VE_USE]
    jmp .l
.r:
    ENDF
; phi loop ini node ecx: isinya buat putaran berikutnya sel? eax = sel-nya, nz kalo iya
.latch:
    ND rcx, ecx
    cmp byte [rcx + N_OP], O_PHI
    jne .none
    mov eax, [rcx + N_B]
    cmp eax, [vx_mark]
    jne .none
    ND rcx, [rcx + N_A]
    mov ecx, [rcx + N_C]
    test ecx, ecx
    jz .none
    ND rcx, ecx
    mov eax, [rcx + N_A]
    call strip
    cmp byte [rcx + N_OP], O_SEL
    jne .none
    test eax, eax
    ret
.none:
    xor eax, eax
    test eax, eax
    ret
; node eax itu phi yang isinya max / min lewat perbandingan r14d? eax = sel-nya, edx = 1 max, 2 min,
; nz kalo iya
.is_v:
    cmp eax, esi
    je .none
    mov ecx, eax
    call .latch
    jz .none
    push rax
    push rax
    mov eax, [rcx + N_A]
    call strip
    cmp eax, r14d
    pop rax
    pop rcx
    jne .none
    push rax
    push rax
    call mm_kind
    mov edx, eax
    pop rax
    pop rcx
    test edx, edx
    ret

; loop di vx_* bisa dijadiin simd? eax = byte per lajur yang dibutuhin (1, 2, 4), 0 = ga bisa
FUNC vec_analyze, 32
%ifdef AVX2
    mov dword [far_hit], 0
%endif
    call vx_scan
    test eax, eax
    jz .no
    xor eax, eax
    mov [vx_nsum], eax
    mov [vx_cost], eax
    mov [vx_errs], eax
    mov [vx_line], eax
    cmp [vx_flt], eax
    jne .scanned
    call arg_scan
.scanned:
    xor eax, eax
    mov [sc_n], eax
    mov [sc_hits], eax
    mov [sc_chk], eax
    mov [sc_at], eax
    ; phi milik loop ini: counter, yang naik satu-satu, atau penjumlahan
    mov esi, [vx_mark]
.p3_l:
    call vstep
    je .p4
    cmp byte [rbx + N_OP], O_PHI
    jne .p3_l
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    jne .p3_l
    mov eax, esi
    call vent
    mov rdi, rax
    test dword [rdi], VF_LIVE
    jz .p3_l
    test dword [rdi], VF_ARG
    jnz .p3_l
    ND rcx, [vx_mark]
    cmp [rcx + N_C], esi
    je .p3_lin
    ND rcx, [rbx + N_A]
    mov eax, [rcx + N_C]
    test eax, eax
    jz .no
    ND rcx, eax
    cmp dword [rcx + N_C], 0
    jne .no
    mov eax, [rcx + N_A]
    call strip
    cmp eax, esi
    je .p3_same
    mov r12d, eax                   ; nilai di ujung putaran
    mov r13, rcx
    cmp byte [r13 + N_OP], O_MOD
    je .p3_mod
    cmp byte [r13 + N_OP], O_ADD
    jne .p3_red
    ND rcx, [r13 + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .p3_red
    cmp dword [rcx + N_LO], 1
    jne .p3_red
    mov eax, [r13 + N_A]
    call strip
    cmp eax, esi
    jne .p3_red
.p3_lin:
    or dword [rdi], VC_LIN
    jmp .p3_l
.p3_same:
    or dword [rdi], VC_SAME
    jmp .p3_l
    ; s = (s + x) % m, ga ada yang minus dan ga mungkin kepenuhan biarpun x-nya selebar lajur
.p3_mod:
    cmp dword [vx_flt], 0
    jne .p3_flt
    ND rcx, [r13 + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .p3_red
    cmp dword [rcx + N_LO], 1
    jl .p3_red
    cmp dword [rdi + VE_USE], 1
    jne .p3_red
    test dword [rdi], VF_EXIT
    jnz .p3_red
    mov eax, [rbx + N_RG]
    cmp [r13 + N_RG], eax
    jne .p3_red
    mov eax, r12d
    call vent
    cmp dword [rax + VE_USE], 1
    jne .p3_red
    mov r14d, [r13 + N_A]
    ND r15, r14d
    cmp byte [r15 + N_OP], O_ADD
    jne .p3_red
    mov eax, [rbx + N_RG]
    cmp [r15 + N_RG], eax
    jne .p3_red
    mov eax, r14d
    call vent
    cmp dword [rax + VE_USE], 1
    jne .p3_red
    test dword [rax], VF_EXIT
    jnz .p3_red
    mov eax, [r15 + N_A]
    call strip
    mov edx, 1
    cmp eax, esi
    je .p3_x
    mov eax, [r15 + N_B]
    call strip
    xor edx, edx
    cmp eax, esi
    jne .p3_red
.p3_x:
    mov [L(12)], edx
    mov eax, [r15 + N_A]
    test edx, edx
    jz .p3_xa
    mov eax, [r15 + N_B]
.p3_xa:
    call strip
    cmp dword [rcx + N_LO], 0
    jl .p3_red
    cmp dword [rbx + N_LO], 0
    jl .p3_red
    mov eax, [rcx + N_HI]
    cmp eax, INT_MAX >> 3
    ja .p3_red
    shl eax, 3
    add eax, [rbx + N_HI]
    jo .p3_red
    or dword [rdi], VC_SAME
    mov eax, r14d
    call vent
    or dword [rax], VC_SAME | VF_HSUM
    mov ecx, [L(12)]
    mov [rax + VE_REF], ecx
    jmp .p3_l
.p3_flt:
    ; ada pecahannya: yang boleh dikumpulin cuma s = s + x
    IS_FLT rbx
    jne .no
    mov ecx, esi
    mov edx, r12d
    call fs_chain
    test eax, eax
    jz .no
    jmp .p3_l
.p3_red:
    cmp dword [vx_flt], 0
    jne .p3_flt
    mov [af_phi], esi
    mov dword [af_fuel], 24
    mov dword [af_ok], 1
    mov dword [af_mark], 0
    mov ecx, r12d
    call affine
    cmp dword [af_ok], 0
    je .p3_sum
    mov r14d, eax
    mov r15d, edx
    cmp eax, 1
    jne .p3_aff
    ; naik tetap dan cuma dipake sesudah loop: penjumlahan biasa
    cmp dword [rdi + VE_USE], 1
    jne .p3_aff
    test dword [rdi], VF_EXIT
    jnz .p3_aff
    mov eax, r12d
    call vent
    cmp dword [rax + VE_USE], 1
    jne .p3_aff
    test dword [rax], VF_EXIT2
    jz .p3_sum
.p3_aff:
    or dword [rdi], VC_VEC | VF_AFF
    mov [rdi + VE_VAL], r14d
    mov [rdi + VE_REF], r15d
    mov dword [af_mark], VF_CHAIN
    mov dword [af_fuel], 24
    mov ecx, r12d
    call affine
    jmp .p3_l
.p3_sum:
    cmp dword [sc_on], 0
    je .p3_own
    mov ecx, esi
    mov edx, r12d
    call sc_phi
    test eax, eax
    jnz .p3_l
.p3_own:
    cmp byte [r13 + N_OP], O_SEL
    je .mm
    ; phi cuma dipake di rantai penjumlahannya, rantainya cuma dipake buat putaran berikutnya
    cmp dword [rdi + VE_USE], 1
    jne .no
    test dword [rdi], VF_EXIT
    jnz .no
    or dword [rdi], VC_VEC | VF_RED
    mov eax, r12d
    call vent
    test dword [rax], VF_EXIT2
    jnz .no
.red:
    ; r12d = node rantai
    ND r13, r12d
    movzx ecx, byte [r13 + N_OP]
    cmp ecx, O_ADD
    je .red_ok
    cmp ecx, O_SUB
    jne .no
.red_ok:
    mov ecx, [r13 + N_RG]
    cmp ecx, [rbx + N_RG]
    jne .no
    mov eax, r12d
    call vent
    mov ecx, [rax]
    test ecx, VF_LIVE
    jz .no
    cmp dword [rax + VE_USE], 1
    jne .no
    or ecx, VC_VEC | VF_RED
    mov [rax], ecx
    mov eax, [r13 + N_A]
    call strip
    cmp eax, esi
    je .p3_l
    mov r14d, eax
    call .red_next
    test eax, eax
    jnz .red_go
    cmp byte [r13 + N_OP], O_ADD
    jne .no
    mov eax, [r13 + N_B]
    call strip
    cmp eax, esi
    je .p3_l
    mov r14d, eax
    call .red_next
    test eax, eax
    jz .no
.red_go:
    mov r12d, r14d
    mov eax, r12d
    call vent
    test dword [rax], VF_EXIT
    jnz .no
    jmp .red

    ; m = max(m, ..) / min: tiap lajur punya m sendiri, digabung di ujung
.mm:
    test dword [rdi], VF_EXIT
    jnz .no
    or dword [rdi], VC_VEC | VF_MMR
    mov dword [L(12)], 0
    mov eax, r12d
    call vent
    cmp dword [rax + VE_USE], 1
    jne .no
    jmp .mm_go
.mm_l:
    mov eax, r12d
    call vent
    cmp dword [rax + VE_USE], 2
    jne .no
    test dword [rax], VF_EXIT
    jnz .no
.mm_go:
    mov rdi, rax
    test dword [rdi], VF_IN
    jz .no
    ND rcx, r12d
    mov eax, [rcx + N_RG]
    cmp eax, [rbx + N_RG]
    jne .no
    mov ecx, r12d
    call mm_kind
    test eax, eax
    jz .no
    cmp dword [L(12)], 0
    je .mm_same
    cmp eax, [L(12)]
    jne .no
.mm_same:
    mov [L(12)], eax
    or dword [rdi], VF_MMR
    ; perbandingannya ga dipake yang lain
    mov r14d, edx
    mov r15d, r8d
    ND rcx, r12d
    mov eax, [rcx + N_A]
    call strip
    call vent
    cmp dword [rax + VE_USE], 1
    jne .no
    cmp r14d, esi
    je .mm_end
    cmp r15d, esi
    je .mm_end
    ; terusannya yang max / min juga, bukan m ? x : k
    mov r12d, r14d
    mov ecx, r14d
    call .mm_sel
    jnz .mm_l
    mov r12d, r15d
    mov ecx, r15d
    call .mm_sel
    jnz .mm_l
    jmp .no
.mm_sel:
    ND rax, ecx
    cmp byte [rax + N_OP], O_SEL
    jne .mm_none
    call mm_kind
    cmp eax, [L(12) + 8]
    jne .mm_none
    test eax, eax
    ret
.mm_none:
    xor eax, eax
    test eax, eax
    ret
.mm_end:
    mov eax, esi
    call vent
    cmp dword [rax + VE_USE], 2
    jne .no
    jmp .p3_l

    ; kelas sisanya, diulang sampai diem
.p4:
    mov dword [L(0)], 24
.p4_again:
    dec dword [L(0)]
    js .no
    xor r15d, r15d
    mov esi, [vx_mark]
.p4_l:
    call vstep
    je .p4_end
    movzx ecx, byte [rbx + N_OP]
    cmp ecx, O_PI
    je .p4_l
    cmp ecx, O_ARG
    jae .p4_l
    cmp ecx, O_CONST
    je .p4_l
    mov eax, esi
    call vent
    mov rdi, rax
    mov ecx, [rdi]
    test ecx, VF_LIVE
    jz .p4_l
    test ecx, VF_RED | VF_HSUM | VF_FSUM | VF_SCN
    jnz .p4_l
    cmp byte [rbx + N_OP], O_PHI
    jne .p4_go
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    je .p4_l
.p4_go:
    call .classify
    test eax, eax
    jz .p4_l
    mov ecx, [rdi]
    mov edx, ecx
    and edx, VC_CLASS
    cmp eax, edx
    je .p4_l
    ; cuma boleh naik
    test edx, edx
    jz .p4_set
    mov eax, VC_VEC
    cmp edx, VC_VEC
    je .p4_l
.p4_set:
    and ecx, ~VC_CLASS
    or ecx, eax
    mov [rdi], ecx
    mov r15d, 1
    jmp .p4_l
.p4_end:
    test r15d, r15d
    jnz .p4_again

    ; pola yang punya instruksi sendiri: max / min, sama kali terus tambah
    mov esi, [vx_mark]
.pt:
    call vstep
    je .pt_done
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_SEL
    je .pt_go
    cmp r12d, O_ADD
    je .pt_go
    cmp r12d, O_SUB
    jne .pt
.pt_go:
    mov eax, esi
    call vent
    mov rdi, rax
    mov ecx, [rdi]
    test ecx, VF_LIVE
    jz .pt
    test ecx, VF_SCN
    jnz .pt
    and ecx, VC_CLASS
    cmp ecx, VC_VEC
    jne .pt
    cmp r12d, O_SEL
    jne .pt_dot
    mov ecx, esi
    call mm_kind
    test eax, eax
    jz .pt
    mov r13d, eax
    mov eax, [rbx + N_A]
    call strip
    call vent
    cmp dword [rax + VE_USE], 1
    jne .pt
    test dword [rax], VF_ARG
    jnz .pt_arg
    and dword [rax], ~VF_LIVE
.pt_arg:
    mov eax, VF_MM
    cmp r13d, 1
    je .pt_mm
    mov eax, VF_MIN
.pt_mm:
    or [rdi], eax
    jmp .pt
.pt_dot:
    test dword [rdi], VF_RED
    jz .pt
    call .addend
    call strip
    mov r13, rcx
    cmp byte [r13 + N_OP], O_MUL
    jne .pt
    call vent
    mov rdi, rax
    mov ecx, [rdi]
    and ecx, VC_CLASS
    cmp ecx, VC_VEC
    jne .pt
    cmp dword [rdi + VE_USE], 1
    jne .pt
    test dword [rdi], VF_EXIT
    jnz .pt
    mov eax, [r13 + N_A]
    call .is_16
    jnz .pt
    mov eax, [r13 + N_B]
    call .is_16
    jnz .pt
    or dword [rdi], VF_DOT
    jmp .pt
.pt_done:

    ; dicek satu-satu, sekalian nyari lebar lajur
    mov dword [L(4)], 1             ; byte per lajur
    mov dword [L(8)], 0             ; ada gunanya?
    mov dword [L(16)], 0            ; hitungan simd, dikurangin yang bacanya loncat-loncat
    mov dword [L(20)], 0            ; banyaknya yang loncat
    mov esi, [vx_mark]
.p5:
    call vstep
    je .p5_done
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_ARG
    jae .p5_eff
    cmp r12d, O_PI
    je .p5
    cmp r12d, O_CONST
    je .p5
    mov eax, esi
    call vent
    mov ecx, [rax]
    test ecx, VF_LIVE
    jz .p5
    mov edi, ecx
    test edi, VF_HSUM
    jnz .p5_hsum
    test edi, VF_SCN | VF_SCAN | VF_PREV
    jnz .p5_scn
    and ecx, VC_CLASS
    jz .no
    cmp ecx, VC_VEC
    jne .p5
    cmp dword [vx_flt], 0
    jne .p5_flt
.p5_int:
    inc dword [L(16)]
    test edi, VF_CHAIN | VF_AFF
    jnz .p5_u                       ; deretnya doang ga usah
    mov dword [L(8)], 1
.p5_u:
    test edi, VF_ARG
    jz .p5_na
    cmp r12d, O_SEL
    jne .p5_na
    ; i-nya harus urut, biar ketauan mana yang duluan
    mov eax, [rbx + N_B]
    call vclass
    mov r14d, eax
    mov eax, [rbx + N_C]
    call vclass
    add r14d, eax
    sub r14d, VC_VEC                ; yang satunya m sendiri
    cmp r14d, VC_SAME
    jb .no
    cmp r14d, VC_REV
    ja .no
    mov eax, esi
    call vent
    xor ecx, ecx
    cmp r14d, VC_REV
    jne .p5_up
    inc ecx
.p5_up:
    mov [rax + VE_VAL], ecx
.p5_na:
    test edi, VF_RED
    jnz .p5_red
    test edi, VF_DOT
    jnz .p5_mul
    mov eax, esi
    call .fit
    test edi, VF_MM | VF_MIN
    jnz .p5_mm
    cmp r12d, O_LOAD
    je .p5_load
    cmp r12d, O_PHI
    je .p5_phi
    cmp r12d, O_CMP
    je .p5_cmp
    cmp r12d, O_MUL
    je .p5_mul
    cmp r12d, O_NEG
    jb .p5_ab
    je .p5_a
    cmp r12d, O_SAR
    jbe .p5_shift
    cmp r12d, O_MOD
    jbe .p5_div
    cmp r12d, O_SQRT
    je .p5_wide
    cmp r12d, O_SEL
    jne .no
    mov eax, [rbx + N_C]
    call .fit
    mov eax, [rbx + N_B]
    call .fit
    jmp .p5
.p5_flt:
    mov ecx, 8
    call .need
    IS_FLT rbx
    jne .p5_fi
    mov dword [L(8)], 1
    cmp r12d, O_LOAD
    jne .p5_fo
    ; yang dibaca harus elemen yang sebelahan
    mov eax, [rbx + N_A]
    test eax, eax
    jz .no
    call vclass
    cmp eax, VC_LIN
    jne .no
    jmp .p5
.p5_fo:
    ; ongkosnya, dikali banyak kalo di loop dalam
    xor edx, edx
    cmp r12d, O_PHI
    je .p5
    inc edx
    cmp r12d, O_FDIV
    jne .p5_fd
    mov edx, 6
.p5_fd:
    ND rcx, [rbx + N_RG]
    mov eax, [rcx + RG_DEP]
    ND rcx, [vx_mark]
    ND rcx, [rcx + N_C]
    ND rcx, [rcx + N_RG]
    cmp eax, [rcx + RG_DEP]
    jbe .p5_fc
    shl edx, 3
.p5_fc:
    add [vx_cost], edx
    jmp .p5
.p5_fi:
    ; int di loop pecahan: lajurnya tetep 32 bit. array int belum, yang dipake sesudah loop juga belum
    ; (lajur terakhirnya bisa bukan yang paling atas)
    cmp r12d, O_LOAD
    je .no
    mov eax, esi
    call vent
    test dword [rax], VF_EXIT
    jnz .no
    cmp r12d, O_FCMP
    jne .p5_int
    ; perbandingan pecahan cuma buat ngecek bagi nol
    mov ecx, esi
    call fz_only
    test eax, eax
    jz .no
    jmp .p5
.p5_mul:
    mov ecx, 2
    call .need
.p5_ab:
    mov eax, [rbx + N_B]
    call .fit
.p5_a:
    mov eax, [rbx + N_A]
    call .fit
    jmp .p5
.p5_div:
    ; bagi / sisa bagi angka tetap: dikali kebalikannya
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .p5_quo
    mov edi, [rcx + N_LO]
    cmp edi, 2
    jl .no
    ; polanya pendek: mending loopnya dijembrengin, baginya ilang semua
    mov ecx, [rbx + N_A]
    call cong
    cmp edx, 0
    jle .p5_dv
    mov ecx, edi
    call gcd
    mov ecx, eax
    mov eax, edi
    xor edx, edx
    div ecx
    cmp eax, 60
    ja .p5_dv
    cmp dword [ln_dirty], 0
    je .no
.p5_dv:
    mov ecx, 2
    call .need
    jmp .p5_ab
.p5_quo:
    ; pembaginya ga boleh nol
    cmp dword [rcx + N_LO], 1
    jl .no
    mov ecx, 4
    call .need
    jmp .p5_ab
.p5_shift:
    mov ecx, 2
    call .need
    cmp dword [rbx + N_C], 15
    ja .p5_wide
    cmp r12d, O_SHR
    jne .p5_a
    ND rcx, [rbx + N_A]
    cmp dword [rcx + N_LO], 0
    jge .p5_a
.p5_wide:
    mov ecx, 4
    call .need
    jmp .p5_a
.p5_phi:
    test edi, VF_AFF
    jz .p5_ph
    mov eax, esi
    call vent
    cmp dword [rax + VE_VAL], 1
    je .p5_ph
    mov ecx, 2
    call .need
.p5_ph:
    mov edi, [rbx + N_A]
.p5_arg:
    test edi, edi
    jz .p5
    ND rcx, edi
    mov edi, [rcx + N_C]
    mov eax, [rcx + N_A]
    call .fit
    jmp .p5_arg
.p5_load:
    mov eax, [rbx + N_A]
    test eax, eax
    jz .no
    call vclass
    cmp eax, VC_LIN
    jb .no
    cmp eax, VC_REV
    ja .p5_far
    mov ecx, [rbx + N_C]
    call el_size
    mov ecx, eax
    call .need
    jmp .p5
.p5_far:
    ; tiap lajur bacanya dari tempat yang beda. ga murah, jadi harus ada kerjaan simd lain yang cukup
%ifndef AVX2
    jmp .no
%else
    mov ecx, [rbx + N_C]
    call is_win
    jnz .no
    inc dword [L(20)]
    sub dword [L(16)], 6
    mov ecx, 4
    call .need
    jmp .p5
%endif
.p5_mm:
    ; tanda sama ga bertanda ga boleh nyampur
    mov edi, C_EQ
    ND rcx, [rbx + N_B]
    ND rdx, [rbx + N_C]
    jmp .p5_both
.p5_cmp:
    movzx edi, word [rbx + N_AUX]
    cmp edi, C_ULT
    jae .p5_uns
    ; dua-duanya harus muat di rentang yang sama
    ND rcx, [rbx + N_A]
    ND rdx, [rbx + N_B]
.p5_both:
    mov r8d, [rcx + N_LO]
    cmp r8d, [rdx + N_LO]
    jle .p5_c1
    mov r8d, [rdx + N_LO]
.p5_c1:
    mov r9d, [rcx + N_HI]
    cmp r9d, [rdx + N_HI]
    jge .p5_c2
    mov r9d, [rdx + N_HI]
.p5_c2:
    push r9
    push r9
    call .fit_r
    pop r9
    pop r9
    cmp edi, C_NE
    jbe .p5
    cmp r9d, 127
    jle .p5
    mov ecx, 2
    call .need
    jmp .p5
.p5_uns:
    cmp edi, C_ULE
    jb .no
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .no
    mov ecx, 4
    call .need
    jmp .p5
.p5_scn:
    inc dword [L(16)]
    mov dword [L(8)], 1
    mov ecx, 4
    call .need
    jmp .p5
.p5_hsum:
    mov rdi, rax
    call hs_x
    call vclass
    cmp eax, VC_LIN
    jb .no
    mov dword [L(8)], 1
    mov ecx, 4
    call .need
    jmp .p5
.p5_red:
    cmp r12d, O_PHI
    je .p5
    ; yang ditambahin: 0..255 buat lajur 8 bit, 16 bit bertanda buat lajur 16 bit
    call .addend
    mov edi, eax
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .p5_r1
    call vent
    test dword [rax], VF_DOT
    jnz .p5
.p5_r1:
    mov eax, edi
    call .fit
    ND rcx, edi
    cmp dword [rcx + N_LO], 0
    jge .p5
    mov ecx, 2
    call .need
    jmp .p5
.p5_eff:
    je .p5
    cmp r12d, O_IF
    jne .p5_e1
    mov eax, [rbx + N_A]
    cmp eax, [vx_cmp]
    je .p5
.p5_same:
    call vclass
    cmp eax, VC_SAME
    jne .no
    jmp .p5
.p5_chk:
    cmp dword [vx_flt], 0
    je .p5_same
    ; bagi nol dicek semua lajur sekaligus. yang salah bisa ketauan kecepetan, jadi cuma boleh kalo semua yang
    ; bisa error di loop ini pesannya sama persis
    mov edx, [rbx + N_D]
    lea edx, [rdx + rdx + 1]
    cmp r12d, O_CHECK
    jne .p5_ck1
    or edx, INT_MIN
    jmp .p5_ck2
.p5_ck1:
    cmp dword [rbx + N_C], 0
    je .p5_ck2
    or dword [vx_errs], 2
.p5_ck2:
    mov ecx, [vx_line]
    mov [vx_line], edx
    test ecx, ecx
    jz .p5_ck3
    cmp ecx, edx
    je .p5_ck3
    or dword [vx_errs], 2
.p5_ck3:
    call vclass
    cmp eax, VC_SAME
    je .p5
    cmp r12d, O_DIVCHK
    jne .no
    cmp byte [rcx + N_OP], O_FCMP
    jne .no
    or dword [vx_errs], 1
    jmp .p5
.p5_e1:
    mov eax, [rbx + N_A]
    cmp r12d, O_DIVCHK
    je .p5_chk
    cmp r12d, O_CHECK
    je .p5_chk
    cmp r12d, O_STORE
    jne .p5
    mov dword [L(8)], 1
    test eax, eax
    jz .no
    call vclass
    cmp eax, VC_LIN
    jb .no
    cmp eax, VC_REV
    ja .no
    cmp dword [vx_flt], 0
    je .p5_st
    ; di loop pecahan: array pecahan doang, dan urut naik
    cmp eax, VC_LIN
    jne .no
    push rcx
    push rcx
    mov eax, [rbx + N_B]
    call flt_node
    pop rcx
    pop rcx
    jne .no
.p5_st:
    ; indexnya ga boleh dari loop yang lebih dalam
    mov ecx, [rcx + N_RG]
    add rcx, [ir]
    mov ecx, [rcx + RG_DEP]
    ND rdx, [vx_mark]
    mov edx, [rdx + N_C]
    add rdx, [ir]
    mov edx, [rdx + N_RG]
    add rdx, [ir]
    cmp ecx, [rdx + RG_DEP]
    ja .no
    mov ecx, [rbx + N_C]
    call el_size
    mov ecx, eax
    call .need
    mov eax, [rbx + N_B]
    call .fit
    ; yang lain di array yang sama ga boleh ketuker urutannya
    push rsi
    push rbx
    mov r14, rbx
    mov r13d, esi
    mov dword [vx_past], 0
    mov esi, [vx_mark]
.p5_m:
    call vstep
    je .p5_m_ok
    cmp esi, r13d
    jne .p5_m0
    inc dword [vx_past]
    jmp .p5_m
.p5_m0:
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_STORE
    je .p5_m1
    cmp eax, O_LOAD
    jne .p5_m
    mov eax, esi
    call vent
    test dword [rax], VF_LIVE
    jz .p5_m
.p5_m1:
    mov eax, [rbx + N_C]
    cmp eax, [r14 + N_C]
    jne .p5_m
    mov rcx, r14
    mov rdx, rbx
    call dep_ok
    test eax, eax
    jnz .p5_m
    mov rcx, r14
    mov rdx, rbx
    call dep_run
    test eax, eax
    jnz .p5_m
    pop rbx
    pop rsi
    jmp .no
.p5_m_ok:
    pop rbx
    pop rsi
    jmp .p5
.p5_done:
    cmp dword [L(8)], 0
    je .no
    cmp dword [sc_on], 0
    je .p5_own
    call sc_good
    test eax, eax
    jz .no
.p5_own:
    cmp dword [vx_flt], 0
    je .p5_fine
    cmp dword [vx_errs], 3
    je .no
    ; penjumlahan satu-satu itu yang bikin lama: x-nya harus cukup berat. rantainya jalan barengan, jadi yang kedua dan
    ; seterusnya cuma nambah ongkos misahin lajurnya
    mov eax, [vx_nsum]
    test eax, eax
    jz .p5_light
    ; putarannya dikit banget: ongkos buka tutupnya lebih gede dari untungnya
    ND rcx, [vx_mark]
    ND rcx, [rcx + N_A]
    cmp dword [rcx + N_HI], 8
    jl .no
    lea eax, [eax * 4 + 8]
.p5_light:
    cmp [vx_cost], eax
    jb .no
    mov eax, 8
    jmp .r
.p5_fine:
%ifdef AVX2
    cmp dword [L(20)], 0
    je .p5_near
    cmp dword [L(16)], 0
    jl .no
    cmp dword [far_ok], 0
    jne .p5_near
    mov dword [far_hit], 1
    jmp .no
.p5_near:
%endif
    mov eax, [L(4)]
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; penjumlahan rbx: operand yang bukan penampungnya -> eax
.addend:
    mov eax, [rbx + N_B]
    call .is_red
    mov eax, [rbx + N_A]
    jnz .ad_r
    mov eax, [rbx + N_B]
.ad_r:
    ret
; node eax muat 16 bit bertanda? z kalo iya
.is_16:
    ND rcx, eax
    cmp dword [rcx + N_LO], -32768
    jl .i16_no
    cmp dword [rcx + N_HI], 32767
    jg .i16_no
    cmp eax, eax
    ret
.i16_no:
    mov eax, 1
    test eax, eax
    ret

; rantai penjumlahan lanjut ke node r14d? eax = 1 kalo iya
.red_next:
    ND rcx, r14d
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_ADD
    je .rn_ok
    cmp eax, O_SUB
    je .rn_ok
.rn_no:
    xor eax, eax
    ret
.rn_ok:
    mov eax, r14d
    call vent
    test dword [rax], VF_IN
    jz .rn_no
    mov dword [dl_fuel], 60
    mov eax, r14d
    mov edx, esi
    jmp reaches

; node eax bagian dari rantai penjumlahan? nz kalo iya
.is_red:
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .ir_no
    call vent
    test dword [rax], VF_RED
    ret
.ir_no:
    cmp eax, eax
    ret

; lajurnya paling kecil ecx byte
.need:
    cmp ecx, [L(4) + 8]
    jbe .need_r
    mov [L(4) + 8], ecx
.need_r:
    ret
; nilai node eax harus muat di lajur
.fit:
    ND rcx, eax
    mov r8d, [rcx + N_LO]
    mov r9d, [rcx + N_HI]
    mov ecx, 1
    cmp r8d, 0
    jl .fit_neg
    cmp r9d, 255
    jle .fit_go
    jmp .fit_2
.fit_neg:
    cmp r8d, -128
    jl .fit_2
    cmp r9d, 127
    jle .fit_go
.fit_2:
    mov ecx, 2
    cmp r8d, -32768
    jl .fit_4
    cmp r9d, 32767
    jle .fit_go
.fit_4:
    mov ecx, 4
.fit_go:
    cmp ecx, [L(4) + 8]
    jbe .fit_r2
    mov [L(4) + 8], ecx
.fit_r2:
    ret
; sama, jangkauannya di r8d..r9d (dipanggil dengan dua push di atasnya)
.fit_r:
    mov ecx, 1
    cmp r8d, 0
    jl .fr_neg
    cmp r9d, 255
    jle .fr_go
    jmp .fr_2
.fr_neg:
    cmp r8d, -128
    jl .fr_2
    cmp r9d, 127
    jle .fr_go
.fr_2:
    mov ecx, 2
    cmp r8d, -32768
    jl .fr_4
    cmp r9d, 32767
    jle .fr_go
.fr_4:
    mov ecx, 4
.fr_go:
    cmp ecx, [L(4) + 24]
    jbe .fr_r
    mov [L(4) + 24], ecx
.fr_r:
    ret

; kelas node rbx dari operandnya -> eax (0 = belum bisa)
.classify:
    movzx ecx, byte [rbx + N_OP]
    cmp ecx, O_PHI
    je .k_phi
    cmp ecx, O_SEL
    je .k_sel
    cmp ecx, O_LOAD
    je .k_load
    cmp ecx, O_LOADV
    je .k_same
    cmp ecx, O_VLAST
    je .k_same
    mov eax, [rbx + N_A]
    call vclass
    test eax, eax
    jz .k_r
    push rax
    movzx eax, byte [rbx + N_OP]
    call op_uses
    test eax, 2
    mov eax, VC_SAME
    jz .k_un
    mov eax, [rbx + N_B]
    call vclass
.k_un:
    pop rcx
    test eax, eax
    jz .k_r
    ; ecx = kelas a, eax = kelas b
    mov edx, ecx
    or edx, eax
    cmp edx, VC_SAME
    je .k_same
    movzx edx, byte [rbx + N_OP]
    cmp edx, O_ADD
    je .k_add
    cmp edx, O_NEG
    je .k_neg
    cmp edx, O_SUB
    jne .k_vec
    cmp ecx, VC_SAME
    je .k_flip
    jmp .k_keep
.k_neg:
    mov eax, ecx
.k_flip:
    ; sama - urut = mundur, sama - mundur = urut
    cmp eax, VC_VEC
    je .k_vec
    xor eax, VC_LIN ^ VC_REV
    ret
.k_add:
    cmp ecx, VC_SAME
    je .k_r
.k_keep:
    ; ecx + sama = ecx
    cmp eax, VC_SAME
    jne .k_vec
    mov eax, ecx
    ret
.k_vec:
    mov eax, VC_VEC
.k_r:
    ret
.k_same:
    mov eax, VC_SAME
    ret
.k_load:
    mov eax, [rbx + N_A]
    test eax, eax
    jz .k_same
    call vclass
    cmp eax, VC_LIN
    jae .k_vec
    ret
.k_sel:
    mov eax, [rbx + N_A]
    call vclass
    test eax, eax
    jz .k_r
    cmp eax, VC_SAME
    jne .k_vec
    mov eax, [rbx + N_B]
    call vclass
    test eax, eax
    jz .k_r
    push rax
    mov eax, [rbx + N_C]
    call vclass
    pop rcx
    test eax, eax
    jz .k_r
    cmp eax, ecx
    jne .k_vec
    ret
.k_phi:
    push rsi
    push rdi
    mov esi, [rbx + N_A]
    xor edi, edi
.k_arg:
    test esi, esi
    jz .k_phi_r
    ND rcx, esi
    mov esi, [rcx + N_C]
    mov eax, [rcx + N_A]
    call vclass
    test eax, eax
    jz .k_arg
    test edi, edi
    jz .k_first
    cmp eax, edi
    je .k_arg
    mov edi, VC_VEC
    jmp .k_phi_r
.k_first:
    mov edi, eax
    jmp .k_arg
.k_phi_r:
    mov eax, edi
    pop rdi
    pop rsi
    ret

%define FS_MAX 8
; phi pecahan ecx, nilai barunya edx: s = s + x + y ..? eax = 1 kalo iya, sekalian ditandain
FUNC fs_chain
    mov esi, ecx
    mov edi, edx
    ND rbx, esi
    mov eax, esi
    call vent
    cmp dword [rax + VE_USE], 1
    jne .no
    test dword [rax], VF_EXIT
    jnz .no
    or dword [rax], VC_SAME | VF_FSUM
    mov r12d, FS_MAX
.l:
    dec r12d
    js .no
    ND r13, edi
    movzx eax, byte [r13 + N_OP]
    cmp eax, O_FADD
    je .op
    cmp eax, O_FSUB
    jne .no
.op:
    mov eax, [r13 + N_RG]
    cmp eax, [rbx + N_RG]
    jne .no
    mov eax, edi
    call vent
    mov ecx, [rax]
    test ecx, VF_IN
    jz .no
    cmp dword [rax + VE_USE], 1
    jne .no
    or ecx, VC_SAME | VF_FSUM
    mov [rax], ecx
    inc dword [vx_nsum]
    mov eax, [r13 + N_A]
    cmp eax, esi
    je .yes
    cmp byte [r13 + N_OP], O_FADD
    jne .down
    cmp [r13 + N_B], esi
    je .yes
.down:
    ; yang di tengah rantai ga boleh dipake sesudah loop
    mov edi, eax
    call vent
    test dword [rax], VF_EXIT
    jz .l
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF

; perbandingan pecahan ecx cuma buat ngecek pembaginya nol? eax = 1 kalo iya
FUNC fz_only
    mov r12d, ecx
    ND rbx, ecx
    cmp word [rbx + N_AUX], FC_EQ + 1
    jne .no
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_FCONST
    jne .no
    mov eax, [rcx + N_C]
    or eax, [rcx + N_D]
    jnz_ eax, .no
    mov esi, r12d
.l:
    call vstep
    je .yes
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_DIVCHK
    je .l
    call op_uses
    mov edi, eax
    test edi, 1
    jz .b
    cmp [rbx + N_A], r12d
    je .no
.b:
    test edi, 2
    jz .c
    cmp [rbx + N_B], r12d
    je .no
.c:
    test edi, 4
    jz .l
    cmp [rbx + N_C], r12d
    jne .l
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF

; tambah rbx (catatannya rdi) dari s = (s + x) % m -> eax = x
hs_x:
    mov eax, [rbx + N_A]
    cmp dword [rdi + VE_REF], 0
    je .r
    mov eax, [rbx + N_B]
.r:
    ret

; ---- ngubahnya

; node simd baru sebelum node r8d. ecx = op, edx = a -> rax = alamat, edx = nomor
vnew:
    push rbx
    push rsi
    push rdi
    push qword [ins_at]
    mov ebx, edx
    mov [ins_at], r8d
    mov esi, r9d
    call nd_raw
    mov [rax + N_A], ebx
    mov [rax + N_RG], esi
    mov ecx, [vx_fl]
    mov [rax + N_FL], cl
    call nd_link
    pop rcx
    mov [ins_at], ecx
    pop rdi
    pop rsi
    pop rbx
    ret

; tempat persis sesudah node ecx: r8d = node berikutnya, r9d = regionnya
vafter:
    ND rdx, ecx
    mov r9d, [rdx + N_RG]
.l:
    movzx eax, byte [rdx + N_OP]
    mov r8d, [rdx + N_NEXT]
    ND rdx, r8d
    cmp eax, O_PHI
    jne .r
    cmp byte [rdx + N_OP], O_PHI
    je .l
.r:
    ret

; tempat persis sebelum loopnya
vbefore:
    push rcx
    mov ecx, [vx_mark]
    call before_loop
    mov r8d, eax
    ND rcx, [vx_mark]
    mov r9d, [rcx + N_RG]
    pop rcx
    ret

; sebar nilai edx (N_AUX-nya ecx) di luar loop, seluar mungkin biar ga diulang tiap loop luarnya muter
; -> rax = alamat, edx = nomor
FUNC vspread
    mov ebx, edx
    mov esi, ecx
    call vbefore
    cmp dword [vec_off], 0
    jne .new
    ND rcx, ebx
    mov edi, [rcx + N_RG]
    cmp byte [rcx + N_OP], O_CONST
    jne .up
    xor edi, edi                    ; angka tetap ada di mana aja
    mov eax, [rcx + N_LO]
    or eax, esi
    test eax, eax
    jz .new                         ; nol: bikinnya gratis
.up:
    mov eax, r9d
.par:
    ND rcx, eax
    mov r12d, [rcx + RG_LOOP]
    test r12d, r12d
    jnz .loop
    mov eax, [rcx + RG_PAR]
    test eax, eax
    jnz .par
    jmp .same
.loop:
    ; nilainya harus udah ada sebelum loop itu
    ND rcx, r12d
    mov eax, [rcx + N_RG]
    test edi, edi
    jz .go
.anc:
    cmp eax, edi
    je .go
    ND rcx, eax
    mov eax, [rcx + RG_PAR]
    test eax, eax
    jnz .anc
    jmp .same
.go:
    mov ecx, r12d
    call before_loop
    mov r8d, eax
    ND rcx, r12d
    mov r9d, [rcx + N_RG]
    jmp .up
.same:
    ; yang sama persis udah ada di situ?
    mov edx, r8d
.find:
    ND rcx, edx
    mov edx, [rcx + N_PREV]
    ND rcx, edx
    cmp byte [rcx + N_OP], O_VSPLAT
    jne .new
    cmp [rcx + N_A], ebx
    jne .find
    movzx eax, word [rcx + N_AUX]
    cmp eax, esi
    jne .find
    movzx eax, byte [rcx + N_FL]
    cmp al, [vx_fl]
    jne .find
    mov rax, rcx
    jmp .r
.new:
    mov ecx, O_VSPLAT
    mov edx, ebx
    call vnew
    mov ecx, esi
    mov [rax + N_AUX], cx
.r:
    ENDF

; eax = nilai -> eax = node simd yang isinya nilai itu di tiap lajur
FUNC as_vec, 8
    call strip
    mov ebx, eax
    ; pecahan punya bendera sendiri
    mov eax, [vx_fl]
    mov [L(0)], eax
    IS_FLT rcx
    jne .kind
    mov eax, [vx_flp]
    mov [vx_fl], eax
.kind:
    mov eax, ebx
    cmp byte [rcx + N_OP], O_CONST
    je .outside
    call vent
    mov rdi, rax
    mov esi, [rdi]
    test esi, VF_IN
    jz .outside
    mov eax, esi
    and eax, VC_CLASS
    cmp eax, VC_VEC
    jne .scalar
    mov eax, [rdi + VE_REF]
    test esi, VF_ALIAS
    jnz .r
    test esi, VF_MASK
    jnz .mask
    test esi, VF_PREV
    jnz .prev
    mov eax, ebx
    jmp .r
    ; nilai putaran sebelumnya: lajur terakhir simd yang lama, terus yang baru geser satu
.prev:
    call as_vec
    mov r12d, eax
    mov ecx, eax
    call vafter
    mov ecx, O_VMIX
    mov edx, ebx
    call vnew
    mov [rax + N_B], r12d
    mov word [rax + N_AUX], 1
    ND r12, ebx
    call .range
    mov [rdi + VE_REF], edx
    or esi, VF_ALIAS
    mov [rdi], esi
    mov eax, edx
    jmp .r
.mask:
    ; 0 / -1 jadi 0 / 1
    mov r12d, eax
    mov eax, [rdi + VE_VAL]
    test eax, eax
    jnz .r
    mov ecx, r12d
    test esi, VF_INV
    jnz .inv
    call vafter
    mov ecx, O_NEG
    mov edx, r12d
    call vnew
    jmp .keep
.inv:
    mov ecx, 1
    call mk_const
    call as_vec
    mov r13d, eax
    mov ecx, r12d
    call vafter
    mov ecx, O_ADD
    mov edx, r12d
    call vnew
    mov [rax + N_B], r13d
.keep:
    mov [rdi + VE_VAL], edx
    mov eax, edx
    jmp .r
.scalar:
    mov eax, [rdi + VE_VAL]
    test eax, eax
    jnz .r
    ; counter punya versi simd sendiri yang naik bareng, jadi ga usah disebar tiap putaran
    cmp dword [vec_off], 4
    jae .spread
    mov eax, esi
    and eax, VC_CLASS
    cmp eax, VC_LIN
    jb .spread
    ND r12, ebx
    movzx eax, byte [r12 + N_OP]
    cmp eax, O_PHI
    je .iv
    ; counter + a - b: diitung langsung di simd, asal ga kepanjangan
    mov r13d, ebx
    mov r14d, 3
.far:
    ND rcx, r13d
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_PHI
    je .near
    cmp eax, O_ADD
    je .far_go
    cmp eax, O_SUB
    jne .spread
.far_go:
    dec r14d
    js .spread
    mov r15, rcx
    mov eax, [r15 + N_A]
    call strip
    mov r13d, eax
    call vclass
    cmp eax, VC_LIN
    jae .far
    mov eax, [r15 + N_B]
    call strip
    mov r13d, eax
    call vclass
    cmp eax, VC_LIN
    jae .far
    jmp .spread
.near:
    mov eax, [r12 + N_A]
    call as_vec
    mov r13d, eax
    mov eax, [r12 + N_B]
    call as_vec
    mov r14d, eax
    mov ecx, ebx
    call vafter
    movzx ecx, byte [r12 + N_OP]
    mov r12d, r14d
    mov edx, r13d
    call vnew
    mov [rax + N_B], r12d
    ND r12, ebx
    call .range
    jmp .keep
.iv:
    mov eax, [r12 + N_B]
    cmp eax, [vx_mark]
    jne .spread
    ; nilai awal: awal + 0 1 2 3 ..
    ND rcx, [r12 + N_A]
    mov edx, [rcx + N_A]
    mov ecx, 1
    call vspread
    mov r13d, edx
    ND rcx, [vx_mark]
    mov r8d, [rcx + N_NEXT]
    mov r9d, [r12 + N_RG]
    mov ecx, O_PHI
    xor edx, edx
    call vnew
    mov r14d, edx
    call .range
    mov ecx, [vx_mark]
    mov [rax + N_B], ecx
    mov r8d, ecx
    mov ecx, r13d
    call arg_new
    ; naiknya sebanyak lajur
    mov ecx, [vx_vf]
    call mk_const
    call as_vec
    mov r13d, eax
    mov r8d, [vx_cmp]
    ND rcx, r8d
    mov r9d, [rcx + N_RG]
    mov ecx, O_ADD
    mov edx, r14d
    call vnew
    mov [rax + N_B], r13d
    call .range                     ; yang kelewat batas ga pernah dipake
    mov ecx, edx
    mov edx, r14d
    mov r8d, [vx_end]
    call arg_new
    mov edx, r14d
    jmp .keep
.spread:
    mov ecx, ebx
    call vafter
    mov ecx, O_VSPLAT
    mov edx, ebx
    call vnew
    and esi, VC_CLASS
    lea ecx, [rsi - 1]
    mov [rax + N_AUX], cx           ; urut: 1, mundur: 2
    jmp .keep
.outside:
    ; dari luar loop: disebar sekali aja sebelum loopnya
    mov rdi, [vx_out]
    mov ecx, [vx_nout]
.find:
    test ecx, ecx
    jz .new
    cmp [rdi], ebx
    je .found
    add rdi, 8
    dec ecx
    jmp .find
.found:
    mov eax, [rdi + 4]
    jmp .r
.new:
    xor ecx, ecx
    mov edx, ebx
    call vspread
    mov ecx, [vx_nout]
    cmp ecx, VX_OUT
    jae .full
    mov [rdi], ebx
    mov [rdi + 4], edx
    inc dword [vx_nout]
.full:
    mov eax, edx
.r:
    mov ecx, [L(0)]
    mov [vx_fl], ecx
    ENDF
; jangkauan node simd rax = punya node biasanya (r12)
.range:
    mov ecx, [r12 + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, [r12 + N_HI]
    mov [rax + N_HI], ecx
    ret

; eax = kondisi 0 / 1 -> eax = node topeng 0 / -1, edx = 1 kalo kebalik
FUNC as_mask
    mov ebx, eax
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .const
    call vent
    mov ecx, [rax]
    test ecx, VF_IN
    jz .value
    test ecx, VF_MASK
    jz .value
    mov eax, [rax + VE_REF]
    shr ecx, VF_INVB
    and ecx, 1
    mov edx, ecx
    jmp .r
.const:
    mov ecx, [rcx + N_LO]
    neg ecx
    call mk_const
    call as_vec
    xor edx, edx
    jmp .r
.value:
    mov eax, ebx
    call as_vec
    mov esi, eax
    mov ecx, eax
    call vafter
    mov ecx, O_NEG
    mov edx, esi
    call vnew
    mov eax, edx
    xor edx, edx
.r:
    ENDF

; sama, tapi ga pernah kebalik
FUNC mask_plain
    call as_mask
    test edx, edx
    jz .r
    mov ebx, eax
    mov ecx, -1
    call mk_const
    call as_vec
    mov esi, eax
    mov ecx, ebx
    call vafter
    mov ecx, O_XOR
    mov edx, ebx
    call vnew
    mov [rax + N_B], esi
    mov eax, edx
.r:
    ENDF

; semua array di loop vx_* dibaca sama ditulis mundur, terus urutan lajurnya ga ngaruh ke hasilnya?
; kalo gitu ga usah dibalik sama sekali -> [vx_flip]
BSS
vx_flip resd 1
CODE
FUNC vec_flip
    mov dword [vx_flip], 0
    xor r14d, r14d
    mov esi, [vx_mark]
.l:
    call vstep
    je .done
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_STORE
    je .store
    cmp r12d, O_ARG
    jae .l
    cmp r12d, O_PI
    je .l
    cmp r12d, O_CONST
    je .l
    mov eax, esi
    call vent
    mov edi, [rax]
    test edi, VF_LIVE
    jz .l
    mov eax, edi
    and eax, VC_CLASS
    cmp eax, VC_VEC
    jne .l
    test edi, VF_AFF | VF_AFTER | VF_CHAIN
    jnz .no
    test edi, VF_RED | VF_MMR
    jnz .sum
    test edi, VF_EXIT | VF_EXIT2
    jnz .no
    cmp r12d, O_PHI
    je .no
.sum:
    cmp r12d, O_PHI
    je .l
    cmp r12d, O_LOAD
    je .mem
    mov eax, r12d
    call op_uses
    mov r13d, eax
    test r13d, 1
    jz .b
    mov eax, [rbx + N_A]
    call .order
    je .no
.b:
    test r13d, 2
    jz .c
    mov eax, [rbx + N_B]
    call .order
    je .no
.c:
    test r13d, 4
    jz .l
    mov eax, [rbx + N_C]
    call .order
    je .no
    jmp .l
.store:
    mov eax, [rbx + N_B]
    call .order
    je .no
.mem:
    mov eax, [rbx + N_A]
    call vclass
    cmp eax, VC_REV
    je .rev
    cmp eax, VC_SAME
    je .l
    jmp .no
.rev:
    inc r14d
    jmp .l
.done:
    mov [vx_flip], r14d
.no:
    ENDF
; nilainya beda tiap lajur dari counternya sendiri? z kalo iya
.order:
    call vclass
    cmp eax, VC_LIN
    je .o_r
    cmp eax, VC_REV
.o_r:
    ret

; putaran loop vx_* yang udah jalan boleh diulang? eax = 1 kalo iya: isinya cuma ngisi array, ga ada nilai
; yang dibawa antar putaran, dan array yang diisi ga dibaca. jadi diulang berapa kali juga hasilnya sama
FUNC vec_redo
    call vx_scan
    test eax, eax
    jz .no
    mov esi, [vx_mark]
.l:
    call vstep
    je .yes
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_PHI
    je .phi
    cmp eax, O_PUREEND
    jbe .l
    cmp eax, O_ARG
    je .l
    ; jalan keluarnya cuma yang di ujung putaran
    cmp eax, O_IF
    je .if
    cmp eax, O_ELSE
    je .l
    cmp eax, O_ENDIF
    je .l
    cmp eax, O_BR
    je .l
    cmp eax, O_STORE
    jne .no
    cmp word [rbx + N_AUX], 0
    jne .no
    mov edi, [rbx + N_C]
    mov r12d, esi
    mov esi, [vx_mark]
.read:
    call vstep
    je .next
    cmp byte [rbx + N_OP], O_LOAD
    jne .read
    cmp [rbx + N_C], edi
    jne .read
    jmp .no
.next:
    mov esi, r12d
    jmp .l
.if:
    mov eax, [rbx + N_A]
    cmp eax, [vx_cmp]
    je .l
    jmp .no
.phi:
    ND rcx, [vx_mark]
    cmp [rcx + N_C], esi
    je .l
    mov eax, esi
    call vent
    test dword [rax], VF_LIVE
    jz .l
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    ENDF

; ubah loop di vx_* jadi lajur ecx byte. eax = 1 kalo jadi
FUNC vec_apply, 16
    mov [L(0)], ecx
    call vec_analyze
    test eax, eax
    jz .fail
    cmp eax, [L(0)]
    ja .fail
    mov ecx, eax
    mov eax, [L(0)]
    mov [vx_w], eax
    cmp eax, 8
    jne .w_int
    cmp ecx, eax
    jne .fail
    ; int-nya 16 byte aja: empat lajur, atau yang kepake cuma dua
    mov ecx, FL_VEC
    mov [vx_fl], ecx
    mov [vx_fl4], ecx
    mov ecx, FL_PD
    cmp dword [vx_size], 32
    jne .pd_ok
    or ecx, FL_Y
.pd_ok:
    mov [vx_flp], ecx
    jmp .fl_ok
.w_int:
    mov ecx, FL_VEC
    cmp eax, 4
    je .w_ok
    mov ecx, FL_VEC | FL_L16
    cmp eax, 2
    je .w_ok
    mov ecx, FL_VEC | FL_L8
.w_ok:
    mov edx, FL_VEC
    cmp dword [vx_size], 32
    jne .y_ok
    or ecx, FL_Y
    or edx, FL_Y
.y_ok:
    mov [vx_fl], ecx
    mov [vx_fl4], edx
.fl_ok:
    mov dword [vec_any], 1
    mov dword [vq_n], 0
    mov ecx, eax
    mov eax, [vx_size]
    xor edx, edx
    div ecx
    mov [vx_vf], eax
    ; abis ini lebar lajur cuma ngurusin int-nya
    cmp ecx, 8
    jne .w_set
    mov dword [vx_w], 4
.w_set:
    call vec_flip
    mov dword [sc_br], 0
    cmp dword [sc_on], 0
    je .flip_ok
    mov dword [vx_flip], 0
.flip_ok:

    mov esi, [vx_mark]
.after:
    call vstep
    je .conv
    cmp byte [rbx + N_OP], O_PHI
    jne .after
    mov eax, esi
    call vent
    test dword [rax], VF_AFF
    jz .after
    mov ecx, esi
    call vaff_after
    jmp .after
.conv:
    mov esi, [vx_mark]
.l:
    call vstep
    je .phis
.again:
    mov eax, esi
    sub eax, [vx_base]
    shr eax, 6
    cmp eax, [vx_lim]
    jae .l                          ; node simd yang baru disisipin
    movzx r12d, byte [rbx + N_OP]
    cmp r12d, O_STORE
    je .store
    cmp r12d, O_VLAST
    je .any
    cmp r12d, O_DIVCHK
    je .divchk
    cmp r12d, O_ARG
    jae .l
    cmp r12d, O_FCMP
    je .l
    cmp r12d, O_PI
    je .l
    cmp r12d, O_CONST
    je .l
    mov eax, esi
    call vent
    mov rdi, rax
    mov r13d, [rdi]
    test r13d, VF_LIVE
    jz .l
    test r13d, VF_ALIAS
    jnz .l
    test r13d, VF_HSUM
    jnz .hsum
    test r13d, VF_FSUM
    jnz .fsum
%ifndef CPU_ARM64
    test r13d, VF_SCN
    jnz .scan
%endif
    mov eax, r13d
    and eax, VC_CLASS
    cmp eax, VC_VEC
    jne .l
    test r13d, VF_RED
    jnz .red
    test r13d, VF_DOT
    jz .plain
    cmp dword [vx_w], 2
    je .l
.plain:
    IS_FLT rbx
    je .flt
    mov ecx, [vx_fl]
    or [rbx + N_FL], cl
    cmp r12d, O_CMP
    je .cmp
    cmp r12d, O_SEL
    je .sel
    cmp r12d, O_LOAD
    je .load
    cmp r12d, O_PHI
    je .phi
    cmp r12d, O_NEG
    je .neg
    cmp r12d, O_DIV
    je .div
    cmp r12d, O_MOD
    je .div
    cmp r12d, O_NEG
    ja .one
    cmp r12d, O_AND
    jb .two
    ; logika dua topeng tetep topeng
    mov eax, [rbx + N_A]
    call .is_mask
    jz .two
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    je .logic_k
    mov eax, [rbx + N_B]
    call .is_mask
    jz .two
    or r13d, VF_MASK
    mov [rdi + VE_REF], esi
    mov eax, [rbx + N_A]
    call as_mask
    mov [rbx + N_A], eax
    mov r14d, edx
    mov eax, [rbx + N_B]
    call as_mask
    mov [rbx + N_B], eax
    cmp r12d, O_XOR
    je .logic_x
    mov ecx, r14d
    add ecx, edx
    test ecx, ecx
    jz .logic_r
    cmp ecx, 2
    jne .logic_1
    ; !a & !b = !(a | b)
    mov ecx, O_AND ^ O_OR
    xor ecx, r12d
    mov [rbx + N_OP], cl
    jmp .logic_i
.logic_1:
    ; a & !b itu a < b (-1 = benar), a | !b itu kebalikannya b < a
    cmp r12d, O_OR
    jne .logic_o
    xor r14d, 1
.logic_o:
    test r14d, r14d
    jnz .logic_g
    mov eax, [rbx + N_A]
    mov ecx, [rbx + N_B]
    mov [rbx + N_A], ecx
    mov [rbx + N_B], eax
.logic_g:
    mov byte [rbx + N_OP], O_CMP
    mov word [rbx + N_AUX], C_GT
    cmp r12d, O_OR
    jne .logic_r
    jmp .logic_i
.logic_x:
    cmp r14d, edx
    je .logic_r
.logic_i:
    or r13d, VF_INV
.logic_r:
    mov [rdi], r13d
    jmp .l
.flt:
    mov ecx, [vx_flp]
    mov [rbx + N_FL], cl
    cmp r12d, O_LOAD
    je .l
    cmp r12d, O_PHI
    je .l
    cmp r12d, O_I2F
    je .one
%ifdef CPU_ARM64
    cmp r12d, O_FNEG
    je .one
%endif
    jmp .two_b
    ; pembagi pecahan: semua lajurnya dicek
.divchk:
    cmp dword [vx_flt], 0
    je .l
    mov eax, [rbx + N_A]
    call vclass
    cmp eax, VC_VEC
    jne .l
    mov eax, [rcx + N_A]
    call as_vec
    mov [rbx + N_A], eax
    jmp .l
%ifndef CPU_ARM64
.scan:
    mov ecx, esi
    call sc_apply
    jmp .l
%endif
.fsum:
    ; yang diubah cuma ujung rantainya
    cmp r12d, O_PHI
    je .l
    mov ecx, esi
    call fs_apply
    jmp .l
.hsum:
    call hs_x
    mov r14d, eax
    call strip
    mov r15d, [rcx + N_HI]
    imul r15d, [vx_vf]
    mov eax, r14d
    call as_vec
    mov edx, eax
    mov ecx, O_VSUM
    mov r8d, esi
    mov r9d, [rbx + N_RG]
    call vnew
    mov byte [rax + N_FL], 0
    mov dword [rax + N_LO], 0
    mov [rax + N_HI], r15d
    cmp dword [rdi + VE_REF], 0
    jne .hs_b
    mov ecx, [rbx + N_B]
    mov [rbx + N_A], ecx
.hs_b:
    mov [rbx + N_B], edx
    ; s-nya di N_A
    mov eax, [rbx + N_A]
    ND rcx, eax
    mov eax, [rcx + N_LO]
    mov [rbx + N_LO], eax
    add r15d, [rcx + N_HI]
    mov [rbx + N_HI], r15d
    jmp .l
.phi:
    ; topeng lajur yang masih jalan
    cmp word [rbx + N_AUX], 1
    jne .l
    or r13d, VF_MASK
    mov [rdi], r13d
    mov [rdi + VE_REF], esi
    jmp .l
.any:
    mov eax, [rbx + N_A]
%ifndef CPU_ARM64
    ; ada yang nyala di topeng yang kebalik = topeng aslinya ga nyala semua
    call as_mask
    test edx, edx
    jz .any_set
    ND rcx, [rbx + N_NEXT]
    cmp byte [rcx + N_OP], O_CMP
    jne .any_inv
    cmp [rcx + N_A], esi
    jne .any_inv
    ND rdx, [rcx + N_B]
    cmp dword [rdx + N_LO], 0
    jne .any_inv
    mov [rbx + N_A], eax
    mov dword [rbx + N_LO], INT_MIN
    push rcx
    mov ecx, -1
    cmp dword [vx_size], 32
    je .any_all
    mov ecx, 0xFFFF
.any_all:
    call mk_const
    pop rcx
    mov [rcx + N_B], eax
    jmp .l
.any_inv:
    mov eax, [rbx + N_A]
%endif
    call mask_plain
.any_set:
    mov [rbx + N_A], eax
    jmp .l
.logic_k:
    ; x ^ 1: topeng yang sama, artinya dibalik
    cmp r12d, O_XOR
    jne .two
    cmp dword [rcx + N_LO], 1
    jne .two
    mov eax, [rbx + N_A]
    call as_mask
    mov [rdi + VE_REF], eax
    xor edx, 1
    shl edx, VF_INVB
    or r13d, edx
    or r13d, VF_MASK
    mov [rdi], r13d
    jmp .l
.two:
    cmp r12d, O_ADD
    jne .two_b
    ; ditambah 0 / 1 = dikurangin topengnya
    mov eax, [rbx + N_B]
    call .is_mask
    jz .two_b
    mov ecx, [rax]
    test ecx, VF_INV
    jnz .two_b
    mov eax, [rax + VE_REF]
    mov [rbx + N_B], eax
    mov byte [rbx + N_OP], O_SUB
    jmp .one
.two_b:
    mov eax, [rbx + N_B]
    call as_vec
    mov [rbx + N_B], eax
.one:
    mov eax, [rbx + N_A]
    call as_vec
    mov [rbx + N_A], eax
    jmp .l
.div:
    mov ecx, esi
    call vdiv
    mov [rdi + VE_REF], eax
    or r13d, VF_ALIAS
    mov [rdi], r13d
    jmp .l
.neg:
    ; -(0 / 1) itu ya topengnya sendiri
    mov eax, [rbx + N_A]
    call .is_mask
    jz .one
    mov eax, [rbx + N_A]
    call mask_plain
    mov [rdi + VE_REF], eax
    or r13d, VF_ALIAS
    mov [rdi], r13d
    jmp .l
.load:
    ; dibaca mundur: dari elemen paling bawahnya, terus lajurnya dibalik
    mov eax, [rbx + N_A]
    call vclass
    cmp eax, VC_VEC
    je .load_far
    cmp eax, VC_REV
    jne .l
    mov eax, [vx_vf]
    dec eax
    sub [rbx + N_D], eax
    cmp dword [vx_flip], 0
    jne .l
    mov ecx, esi
    call vafter
    mov ecx, O_VREV
    mov edx, esi
    call vnew
    mov [rdi + VE_REF], edx
    or r13d, VF_ALIAS
    mov [rdi], r13d
    jmp .l
.load_far:
    mov eax, [rbx + N_A]
    call as_vec
    mov [rbx + N_A], eax
    jmp .l
.sel:
    mov ecx, O_VMM
    xor edx, edx
    test r13d, VF_MM | VF_MIN
    jz .sel_any
    test r13d, VF_MIN
    jz .sel_mm
    inc edx
.sel_mm:
    mov [rbx + N_OP], cl
    ; dua-duanya muat 16 bit? ada yang bisa negatif?
    ND rcx, [rbx + N_B]
    ND r14, [rbx + N_C]
    mov eax, [rcx + N_LO]
    cmp eax, [r14 + N_LO]
    jle .mm_lo
    mov eax, [r14 + N_LO]
.mm_lo:
    mov ecx, [rcx + N_HI]
    cmp ecx, [r14 + N_HI]
    jge .mm_hi
    mov ecx, [r14 + N_HI]
.mm_hi:
    call mm_aux
    mov [rbx + N_AUX], dx
    mov eax, [rbx + N_C]
    mov [rbx + N_A], eax
    mov dword [rbx + N_C], 0
    jmp .two
.sel_any:
    mov eax, [rbx + N_A]
    call as_mask
    mov [rbx + N_A], eax
    test edx, edx
    jz .sel_go
    mov eax, [rbx + N_B]
    mov ecx, [rbx + N_C]
    mov [rbx + N_B], ecx
    mov [rbx + N_C], eax
.sel_go:
    ; topeng ? x : 0 = topeng & x
    ND rcx, [rbx + N_C]
    cmp byte [rcx + N_OP], O_CONST
    jne .sel_two
    cmp dword [rcx + N_LO], 0
    jne .sel_two
    mov byte [rbx + N_OP], O_AND
    mov eax, [rbx + N_B]
    mov dword [rbx + N_C], 0
    call as_vec
    mov [rbx + N_B], eax
    jmp .l
.sel_two:
    mov eax, [rbx + N_C]
    call as_vec
    mov [rbx + N_C], eax
    mov eax, [rbx + N_B]
    call as_vec
    mov [rbx + N_B], eax
    jmp .l
.cmp:
    or r13d, VF_MASK
    mov [rdi + VE_REF], esi
    movzx r14d, word [rbx + N_AUX]
    mov word [rbx + N_AUX], C_GT
    cmp r14d, C_ULT
    jae .cmp_uns
    cmp r14d, C_NE
    jbe .cmp_eq
    cmp r14d, C_GT
    je .cmp_go
    cmp r14d, C_LE
    je .cmp_inv
    cmp r14d, C_LT
    je .cmp_swap
    ; x >= angka: x > angka - 1, asal masih muat di lajurnya
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .cmp_ge
    mov ecx, [rcx + N_LO]
    mov edx, -128
    cmp dword [vx_w], 1
    je .cmp_lim
    mov edx, -32768
    cmp dword [vx_w], 2
    je .cmp_lim
    mov edx, INT_MIN
.cmp_lim:
    cmp ecx, edx
    je .cmp_ge
    dec ecx
    call mk_const
    mov [rbx + N_B], eax
    jmp .cmp_go
.cmp_ge:
    or r13d, VF_INV
.cmp_swap:
    mov eax, [rbx + N_A]
    mov ecx, [rbx + N_B]
    mov [rbx + N_A], ecx
    mov [rbx + N_B], eax
    jmp .cmp_go
.cmp_eq:
    mov word [rbx + N_AUX], C_EQ
    test r14d, r14d
    jz .cmp_go
.cmp_inv:
    or r13d, VF_INV
.cmp_go:
    mov [rdi], r13d
    jmp .two
.cmp_uns:
    ; tanpa tanda: bit atas dua-duanya dibalik, sisanya kayak biasa
    cmp r14d, C_ULE
    jne .cmp_u1
    or r13d, VF_INV
.cmp_u1:
    mov [rdi], r13d
    ND rcx, [rbx + N_B]
    mov ecx, [rcx + N_LO]
    add ecx, INT_MIN
    call mk_const
    mov [rbx + N_B], eax
    mov eax, [rbx + N_A]
    call as_vec
    mov r14d, eax
    mov ecx, INT_MIN
    call mk_const
    call as_vec
    mov r15d, eax
    mov ecx, O_XOR
    mov edx, r14d
    mov r8d, esi
    mov r9d, [rbx + N_RG]
    call vnew
    mov [rax + N_B], r15d
    mov [rbx + N_A], edx
    mov eax, [rbx + N_B]
    call as_vec
    mov [rbx + N_B], eax
    jmp .l
.red:
    ; penampungnya selalu lajur 32 bit
    mov ecx, [vx_fl4]
    or [rbx + N_FL], cl
    cmp r12d, O_PHI
    je .red_phi
    mov eax, [rbx + N_B]
    call .in_red
    jz .red_b
    ; penampungnya di kanan
    mov eax, [rbx + N_A]
    mov ecx, [rbx + N_B]
    mov [rbx + N_A], ecx
    mov [rbx + N_B], eax
.red_b:
    mov eax, [rbx + N_A]
    call strip
    mov [rbx + N_A], eax
    mov eax, [rbx + N_B]
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .red_v
    mov r14, rcx
    call vent
    mov ecx, [rax]
    test ecx, VF_DOT
    jnz .red_dot
    ; ngitung yang bener: topengnya -1, jadi tinggal dibalik tandanya
    test ecx, VF_MASK
    jz .red_v
    test ecx, VF_INV
    jnz .red_v
    cmp dword [vx_w], 1
    je .red_v
    mov eax, [rax + VE_REF]
    mov [rbx + N_B], eax
    xor r12d, O_ADD ^ O_SUB
    mov ecx, r12d
    mov [rbx + N_OP], cl
    jmp .red_w
.red_dot:
    cmp dword [vx_w], 2
    jne .red_v
    mov eax, [r14 + N_A]
    call as_vec
    mov [rbx + N_B], eax
    mov eax, [r14 + N_B]
    call as_vec
    mov [rbx + N_C], eax
    mov byte [rbx + N_OP], O_VDOT
    jmp .red_sign
.red_v:
    mov eax, [rbx + N_B]
    call as_vec
    mov [rbx + N_B], eax
.red_w:
    cmp dword [vx_w], 4
    je .l
    mov byte [rbx + N_OP], O_VACC
.red_sign:
    xor ecx, ecx
    cmp r12d, O_SUB
    jne .red_acc
    inc ecx
.red_acc:
    mov [rbx + N_AUX], cx
    jmp .l
.red_phi:
    ND r14, [rbx + N_A]
    mov eax, [r14 + N_A]
    mov [rdi + VE_REF], eax
    xor ecx, ecx
    call mk_const
    call as_vec
    mov [r14 + N_A], eax
    ND r14, [r14 + N_C]
    mov eax, [r14 + N_A]
    call strip
    mov [r14 + N_A], eax
    jmp .l
.store:
    mov ecx, [rbx + N_C]
    call el_size
    mov ecx, [vx_fl]
    cmp eax, 8
    jne .st_fl
    mov ecx, [vx_flp]
.st_fl:
    or [rbx + N_FL], cl
    mov eax, [rbx + N_B]
    call as_vec
    mov [rbx + N_B], eax
    mov eax, [rbx + N_A]
    call vclass
    cmp eax, VC_REV
    jne .l
    mov eax, [vx_vf]
    dec eax
    sub [rbx + N_D], eax
    cmp dword [vx_flip], 0
    jne .l
    mov ecx, O_VREV
    mov edx, [rbx + N_B]
    mov r8d, esi
    mov r9d, [rbx + N_RG]
    call vnew
    mov [rbx + N_B], edx
    jmp .l

    ; phi dibelakangin: isinya bisa dari node yang letaknya sesudah dia
.phis:
    mov esi, [vx_mark]
.ph:
    call vstep
    je .steps
    cmp byte [rbx + N_OP], O_PHI
    jne .ph
    mov eax, esi
    call vent
    mov ecx, [rax]
    test ecx, VF_LIVE
    jz .ph
    test ecx, VF_RED
    jnz .ph
    mov edx, ecx
    and edx, VC_CLASS
    cmp edx, VC_VEC
    je .ph_vec
    ; counter dan temannya: naiknya sekarang langsung sebanyak lajur
    cmp edx, VC_LIN
    jne .ph
    mov eax, [rbx + N_B]
    cmp eax, [vx_mark]
    jne .ph
    mov ecx, [vx_vf]
    call mk_const
    mov r12d, eax
    mov ecx, O_ADD
    mov edx, esi
    mov r8d, [vx_cmp]
    ND rax, r8d
    mov r9d, [rax + N_RG]
    call vnew
    mov byte [rax + N_FL], 0
    mov [rax + N_B], r12d
    ND r13, [rbx + N_A]
    ND r13, [r13 + N_C]
    mov [r13 + N_A], edx
    ND rcx, [vx_mark]
    cmp [rcx + N_C], esi
    jne .ph
    ND rcx, [vx_cmp]
    mov [rcx + N_A], edx
    jmp .ph
.ph_vec:
    test ecx, VF_AFF
    jz .ph_v
    mov ecx, esi
    call vaff_phi
    jmp .ph
.ph_v:
    mov edi, [rbx + N_A]
.ph_arg:
    test edi, edi
    jz .ph
    ND r12, edi
    mov edi, [r12 + N_C]
    mov eax, [r12 + N_A]
    cmp word [rbx + N_AUX], 1
    je .ph_mask
    call as_vec
    mov [r12 + N_A], eax
    jmp .ph_arg
.ph_mask:
    call mask_plain
    mov [r12 + N_A], eax
    jmp .ph_arg
.steps:
    ND rcx, [vx_mark]
    mov eax, [vx_vf]
    mov [rcx + N_D], eax
    mov eax, 1
    jmp .r
.fail:
    xor eax, eax
.r:
    ENDF
; node eax topeng? nz kalo iya
.is_mask:
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .im_no
    call vent
    test dword [rax], VF_MASK
    ret
.im_no:
    cmp eax, eax
    ret
.in_red:
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .im_no
    call vent
    test dword [rax], VF_RED
    ret

; penjumlahan pecahan node ecx: kalo ini ujung rantainya, x tiap lajur ditambahin satu-satu
FUNC fs_apply, 48
    mov r12d, ecx
    ND rbx, ecx
    ; ujungnya = yang dipake phi buat putaran berikutnya
    xor edi, edi
    mov esi, ecx
.walk:
    mov [L(0) + rdi * 4], esi
    inc edi
    ND rsi, esi
    mov r13d, [rsi + N_A]
    mov eax, r13d
    call vent
    test dword [rax], VF_FSUM
    jnz .left
    mov r13d, [rsi + N_B]
.left:
    mov esi, r13d
    ND rcx, r13d
    cmp byte [rcx + N_OP], O_PHI
    jne .walk
    mov eax, r13d                   ; r13d: phi-nya, terus nanti jumlah sampai sejauh ini
    ND rcx, eax
    ND rcx, [rcx + N_A]
    ND rcx, [rcx + N_C]
    mov eax, [rcx + N_A]
    call strip
    cmp eax, r12d
    jne .r
    mov [L(32)], edi
    ; x-nya masing-masing
    mov edx, r13d
.x:
    dec edi
    js .x_done
    mov esi, [L(0) + rdi * 4]
    ND rcx, esi
    mov eax, [rcx + N_B]
    cmp [rcx + N_A], edx
    je .x_go
    mov eax, [rcx + N_A]
.x_go:
    mov edx, esi
    push rdx
    push rcx
    call strip
    mov r14d, eax
    call vclass
    cmp eax, VC_VEC
    mov eax, r14d
    jne .x_one
    call as_vec
.x_one:
    pop rcx
    pop rdx
    ; b-nya sekarang selalu x
    mov [rcx + N_B], eax
    jmp .x
.x_done:
    xor r14d, r14d                  ; lajur
.lane:
    mov edi, [L(32)]
.term:
    dec edi
    ND rsi, [L(0) + rdi * 4]
    mov r15d, [rsi + N_B]
    ND rcx, r15d
    IS_FLT rcx
    je .have
    mov ecx, O_VLAST
    mov edx, r15d
    mov r8d, r12d
    mov r9d, [rbx + N_RG]
    call vnew
    mov byte [rax + N_FL], FL_FLT
    mov [rax + N_AUX], r14w
    mov r15d, edx
.have:
    lea eax, [r14 + 1]
    cmp eax, [vx_vf]
    jb .add
    test edi, edi
    jz .last
.add:
    movzx ecx, byte [rsi + N_OP]
    mov edx, r13d
    mov r8d, r12d
    mov r9d, [rbx + N_RG]
    call vnew
    mov byte [rax + N_FL], FL_FLT
    mov [rax + N_B], r15d
    mov r13d, edx
    test edi, edi
    jnz .term
    inc r14d
    jmp .lane
.last:
    mov [rbx + N_A], r13d
    mov [rbx + N_B], r15d
.r:
    ENDF

; ---- deret x = x * a + c

; phi ecx: kalo x yang lama cuma dipake lewat x * angka, phi-nya diisi x yang baru aja. x lama = (x - c) / a,
; jadi x * k + d = xbaru * (k / a) + (d - c * k / a), dan x barunya ga usah dihitung lagi
FUNC vaff_after, 24
    mov r12d, ecx                   ; phi
    mov eax, ecx
    call vent
    mov rdi, rax
    mov eax, [rdi + VE_VAL]
    cmp eax, 1
    je .r
    test eax, 1
    jz .r                           ; genap ga punya kebalikan
    test dword [rdi], VF_EXIT
    jnz .r
    mov ecx, eax
    call inverse
    mov r15d, eax                   ; 1 / a
    mov eax, [rdi + VE_REF]
    mov [L(0)], eax                 ; c
    mov dword [L(4)], 0             ; muter pertama cuma ngecek
.pass:
    mov esi, [vx_mark]
.l:
    call vstep
    je .pass_done
    mov eax, esi
    mov ecx, r12d
    call .uses
    jz .l
    cmp byte [rbx + N_OP], O_MUL
    je .is_mul
    cmp dword [L(4)], 0
    je .r
    jmp .l                          ; x baru + angka, tadi udah dibenerin
.is_mul:
    mov eax, esi
    call vent
    test dword [rax], VF_DOT
    jnz .r
    mov r13, rax
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .r
    mov eax, [rcx + N_LO]
    imul eax, r15d
    mov [L(8)], eax                 ; k / a
    mov r14d, esi
    cmp dword [L(0)], 0
    je .mul_ok
    ; hasil kalinya sendiri ga boleh dipake selain buat ditambah angka
    test dword [r13], VF_EXIT
    jnz .r
    push rsi
    push rbx
    mov esi, [vx_mark]
.u:
    call vstep
    je .u_done
    mov eax, esi
    mov ecx, r14d
    call .uses
    jz .u
    cmp byte [rbx + N_OP], O_ADD
    jne .u_bad
    ND rcx, [rbx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .u_bad
    cmp dword [L(4) + 16], 0
    je .u
    call .fix_add
    jmp .u
.u_bad:
    pop rbx
    pop rsi
    jmp .r
.u_done:
    pop rbx
    pop rsi
.mul_ok:
    cmp dword [L(4)], 0
    je .l
    mov ecx, [L(8)]
    cmp ecx, 1
    je .mul_x
    call mk_const
    mov [rbx + N_B], eax
    mov dword [rbx + N_LO], INT_MIN
    mov dword [rbx + N_HI], INT_MAX
    jmp .l
.mul_x:
    or dword [r13], VF_ALIAS
    mov [r13 + VE_REF], r12d
    jmp .l
.pass_done:
    cmp dword [L(4)], 0
    jne .done
    inc dword [L(4)]
    jmp .pass
.done:
    or dword [rdi], VF_AFTER
    ; jangkauannya ikut
    ND rbx, r12d
    ND rcx, [rbx + N_A]
    ND rcx, [rcx + N_C]
    ND rcx, [rcx + N_A]
    mov eax, [rcx + N_LO]
    cmp eax, [rbx + N_LO]
    jge .lo_ok
    mov [rbx + N_LO], eax
.lo_ok:
    mov eax, [rcx + N_HI]
    cmp eax, [rbx + N_HI]
    jle .r
    mov [rbx + N_HI], eax
.r:
    ENDF
; hasil kali + angka di rbx (nomor esi): angkanya dibenerin
.fix_add:
    mov eax, [L(0) + 24]
    imul eax, [L(8) + 24]
    mov ecx, [rcx + N_LO]
    sub ecx, eax
    test ecx, ecx
    jz .fa_same
    call mk_const
    mov [rbx + N_B], eax
    cmp dword [L(8) + 24], 1
    jne .fa_r
    mov [rbx + N_A], r12d
.fa_r:
    ret
.fa_same:
    mov eax, esi
    call vent
    or dword [rax], VF_ALIAS
    mov ecx, r12d
    cmp dword [L(8) + 24], 1
    je .fa_ref
    mov ecx, r14d
.fa_ref:
    mov [rax + VE_REF], ecx
    ret
; node rbx (nomor eax) beneran make node ecx? nz kalo iya
.uses:
    push rsi
    push rdi
    mov esi, ecx
    movzx edi, byte [rbx + N_OP]
    cmp edi, O_PI
    je .us_no
    cmp edi, O_ARG
    jae .us_go
    call vent
    test dword [rax], VF_LIVE
    jz .us_no
.us_go:
    mov eax, edi
    call op_uses
    mov edi, eax
    test edi, 1
    jz .us_b
    mov eax, [rbx + N_A]
    call .us_is
    je .us_yes
.us_b:
    test edi, 2
    jz .us_c
    mov eax, [rbx + N_B]
    call .us_is
    je .us_yes
.us_c:
    test edi, 4
    jz .us_no
    mov eax, [rbx + N_C]
    call .us_is
    je .us_yes
.us_no:
    xor eax, eax
    jmp .us_r
.us_yes:
    mov eax, 1
.us_r:
    pop rdi
    pop rsi
    test eax, eax
    ret
.us_is:
    test eax, eax
    jz .us_none
    call strip
    cmp eax, esi
    ret
.us_none:
    cmp eax, 1
    ret

; phi ecx jadi simd: isi awalnya per lajur, terus loncatannya
FUNC vaff_phi, 16
    mov esi, ecx
    ND rbx, ecx
    mov eax, ecx
    call vent
    mov rdi, rax
    mov r12d, [rdi + VE_VAL]
    mov r13d, [rdi + VE_REF]
    ND r14, [rbx + N_A]
    mov eax, [r14 + N_A]
    call as_vec
    mov r15d, eax
    test dword [rdi], VF_AFTER
    jz .first
    mov ecx, eax
    call .step
    mov r15d, eax
.first:
    ; lajur ke-n dapet f sebanyak n kali: bit per bit nomor lajurnya
    xor ecx, ecx
    call mk_const
    mov edx, eax
    mov ecx, 1
    call vspread
    mov [L(0)], edx                 ; 0 1 2 3 ..
    mov dword [L(4)], 1
.bit:
    mov ecx, [L(4)]
    cmp ecx, [vx_vf]
    jae .bits_done
    call mk_const
    call as_vec
    mov ecx, O_AND
    mov edx, [L(0)]
    call .out
    mov [L(8)], edx
    xor ecx, ecx
    call mk_const
    call as_vec
    mov ecx, O_CMP
    mov edx, [L(8)]
    call .out
    mov word [rax + N_AUX], C_EQ
    mov [L(8)], edx
    mov ecx, r15d
    call .step
    mov [L(12)], eax
    mov ecx, O_SEL
    mov edx, [L(8)]
    mov eax, r15d
    call .out
    mov r15d, edx
    mov ecx, [L(12)]
    mov [rax + N_C], ecx
    call .twice
    mov eax, [L(4)]
    add eax, eax
    mov [L(4)], eax
    jmp .bit
.bits_done:
    mov [r14 + N_A], r15d
    mov [rdi + VE_VAL], r12d
    mov [rdi + VE_REF], r13d
    ; putaran berikutnya
    mov r15d, esi
    cmp r12d, 1
    je .no_mul
    mov ecx, r12d
    call mk_const
    call as_vec
    mov ecx, O_MUL
    call .in
.no_mul:
    test r13d, r13d
    jz .no_add
    mov ecx, r13d
    call mk_const
    call as_vec
    mov ecx, O_ADD
    call .in
.no_add:
    ND rax, [r14 + N_C]
    mov [rax + N_A], r15d
    ENDF
; f = f(f(x))
.twice:
    mov eax, r12d
    imul eax, r13d
    add r13d, eax
    mov eax, r12d
    imul eax, eax
    mov r12d, eax
    ret
; f(node simd ecx) di luar loop -> eax
.step:
    push rcx
    mov ecx, r12d
    call mk_const
    call as_vec
    pop rdx
    mov ecx, O_MUL
    call .out
    push rdx
    mov ecx, r13d
    call mk_const
    call as_vec
    pop rdx
    mov ecx, O_ADD
    call .out
    mov eax, edx
    ret
; node simd baru persis sebelum loopnya: op ecx, a edx, b eax -> edx = nomor, rax = alamat
.out:
    push rax
    push rdx
    call vbefore
    pop rdx
    call vnew
    pop rcx
    mov [rax + N_B], ecx
    ret
; di ujung badan loop, a = r15d, hasilnya balik ke r15d
.in:
    push rax
    ND rax, [vx_cmp]
    mov r9d, [rax + N_RG]
    mov r8d, [vx_cmp]
    mov edx, r15d
    call vnew
    mov r15d, edx
    pop rcx
    mov [rax + N_B], ecx
    ret

; badan loopnya bakal ada vm_u salinan: loncatan phi ecx jadi segitu kali lipat
FUNC vaff_far
    ND rbx, ecx
    mov eax, ecx
    call vent
    mov rdi, rax
    mov r12d, [rdi + VE_VAL]
    mov r13d, [rdi + VE_REF]
    mov r14d, r12d
    mov r15d, r13d
    mov esi, [vm_u]
.l:
    dec esi
    jz .set
    mov eax, r15d
    imul eax, [rdi + VE_VAL]
    add eax, [rdi + VE_REF]
    mov r15d, eax
    mov eax, r14d
    imul eax, [rdi + VE_VAL]
    mov r14d, eax
    jmp .l
.set:
    ND rcx, [rbx + N_A]
    ND rcx, [rcx + N_C]
    ND rsi, [rcx + N_A]
    cmp byte [rsi + N_OP], O_ADD
    jne .mul
    mov ecx, r15d
    call mk_const
    call as_vec
    mov [rsi + N_B], eax
    ND rsi, [rsi + N_A]
.mul:
    cmp byte [rsi + N_OP], O_MUL
    jne .r
    mov ecx, r14d
    call mk_const
    call as_vec
    mov [rsi + N_B], eax
.r:
    ENDF

; isi awal phi ecx buat salinan berikutnya, dari isi awal salinan sebelumnya (edx) -> eax
FUNC vaff_next
    mov esi, edx
    mov eax, ecx
    call vent
    mov rdi, rax
    mov ecx, [rdi + VE_VAL]
    cmp ecx, 1
    je .add
    call mk_const
    call as_vec
    mov ebx, eax
    mov ecx, O_MUL
    call .out
.add:
    mov ecx, [rdi + VE_REF]
    test ecx, ecx
    jz .r
    call mk_const
    call as_vec
    mov ebx, eax
    mov ecx, O_ADD
    call .out
.r:
    mov eax, esi
    ENDF
.out:
    call vbefore
    mov edx, esi
    call vnew
    mov [rax + N_B], ebx
    mov esi, edx
    ret

; ---- simd dobel: badannya disalin beberapa kali, penampungnya sendiri-sendiri, jadi ga saling nunggu

; node ecx (x / k atau x % k) dibikin dari operasi simd biasa -> eax = hasilnya
FUNC vdiv, 56
    mov esi, ecx
    ND rbx, ecx
    mov eax, [rbx + N_A]
    call as_vec
    mov r14d, eax                   ; x
    mov eax, [rbx + N_B]
    call strip
    mov r12d, eax
    ; sisa bagi pangkat dua ga butuh hasil baginya
    cmp byte [rcx + N_OP], O_CONST
    jne .quo
    cmp byte [rbx + N_OP], O_MOD
    jne .quo
    call mod_once
    jnz .pow2
    ; paling banyak ngurangin sekali: x - (x > k - 1 ? k : 0)
    mov r12d, ecx
    dec ecx
    call mk_const
    call as_vec
    mov ecx, O_CMP
    mov edx, r14d
    call .op
    mov word [rax + N_AUX], C_GT
    mov r15d, edx
    mov ecx, r12d
    call mk_const
    call as_vec
    mov ecx, O_AND
    mov edx, r15d
    call .op
    jmp .rest
.pow2:
    ND rcx, r12d
    mov ecx, [rcx + N_LO]
    lea eax, [ecx - 1]
    test eax, ecx
    jnz .quo
    mov r12d, ecx
    call .round
    mov r15d, edx
    mov ecx, r12d
    neg ecx
    call mk_const
    call as_vec
    mov ecx, O_AND
    mov edx, r15d
    call .op
    jmp .rest
.quo:
    call .find
    test edx, edx
    jnz .have
    push r12
    push r12
    call .divide
    pop r12
    pop r12
    ; dicatet, siapa tau x / k sama x % k dua-duanya dipake
    mov eax, [vq_n]
    cmp eax, VQ_MAX
    jae .have
    inc dword [vq_n]
    lea rcx, [vq_tab]
    shl eax, 4
    add rcx, rax
    mov [rcx], r14d
    mov [rcx + 4], r12d
    mov [rcx + 8], edx
    mov eax, [rbx + N_RG]
    mov [rcx + 12], eax
.have:
    cmp byte [rbx + N_OP], O_DIV
    je .r
    ; sisanya x - hasil * k
    mov r15d, edx
    mov eax, r12d
    call as_vec
    mov ecx, O_MUL
    mov edx, r15d
    call .op
.rest:
    mov eax, edx
    mov ecx, O_SUB
    mov edx, r14d
    call .op
.r:
    mov eax, edx
    ENDF
; hasil bagi x (r14d) sama k (r12d) yang udah pernah dihitung di region ini atau induknya -> edx, 0 = belum
.find:
    lea r8, [vq_tab]
    mov r9d, [vq_n]
.fi_l:
    test r9d, r9d
    jz .fi_no
    dec r9d
    cmp [r8], r14d
    jne .fi_n
    cmp [r8 + 4], r12d
    jne .fi_n
    mov eax, [rbx + N_RG]
.fi_up:
    cmp eax, [r8 + 12]
    je .fi_yes
    ND rcx, eax
    mov eax, [rcx + RG_PAR]
    test eax, eax
    jnz .fi_up
.fi_n:
    add r8, 16
    jmp .fi_l
.fi_yes:
    mov edx, [r8 + 8]
    ret
.fi_no:
    xor edx, edx
    ret
; x / k -> edx
.divide:
    ; |x| paling gede
    ND rax, [rbx + N_A]
    mov ecx, [rax + N_LO]
    mov [L(0) + 24], ecx
    mov r13d, [rax + N_HI]
    cmp r13d, 0
    jge .hi_ok
    xor r13d, r13d
.hi_ok:
    test ecx, ecx
    jns .abs_ok
    neg ecx
    cmp r13d, ecx
    jae .abs_ok
    mov r13d, ecx
.abs_ok:
    mov [L(4) + 24], r13d
    ND rcx, r12d
    cmp byte [rcx + N_OP], O_CONST
    je .by_const
    ; pembaginya ga tetap: bagi beneran, tapi pakai float / double. hasilnya tetep pas
    ; (jangkauannya dari yang dipersempit: lajur yang di luar itu hasilnya ga kepake)
    mov r15d, 1
    cmp r13d, 1 << 24
    ja .wide
    ND rcx, [rbx + N_B]
    cmp dword [rcx + N_LO], -(1 << 24)
    jl .wide
    cmp dword [rcx + N_HI], 1 << 24
    jle .float
.wide:
    xor r15d, r15d
.float:
    mov eax, r12d
    call as_vec
    mov ecx, O_VQUO
    mov edx, r14d
    call .op
    mov ecx, r15d
    mov [rax + N_AUX], cx
    cmp byte [rbx + N_OP], O_DIV
    je .same
    mov ecx, [L(4) + 24]
    test ecx, ecx
    js .d_r                         ; |x| = 2^31
    mov [rax + N_HI], ecx
    neg ecx
    mov [rax + N_LO], ecx
.d_r:
    ret
.same:
    mov ecx, [rbx + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, [rbx + N_HI]
    mov [rax + N_HI], ecx
    ret
.by_const:
    mov r12d, [rcx + N_LO]
    lea eax, [r12d - 1]
    test eax, r12d
    jnz .magic
    call .round
    mov ecx, O_SAR
    mov eax, r15d
    jmp .sh
.magic:
    mov [L(12) + 24], r14d          ; |x|
    mov dword [L(16) + 24], 0       ; 0 / -1, tanda x
    cmp dword [L(0) + 24], 0
    jge .plus
    mov ecx, O_SAR
    mov edx, r14d
    call .bits
    dec eax
    call .sh
    mov [L(16) + 24], edx
    mov ecx, O_XOR
    mov eax, edx
    mov edx, r14d
    call .op
    mov ecx, O_SUB
    mov eax, [L(16) + 24]
    call .op
    mov [L(12) + 24], edx
.plus:
    ; pengalinya 2^(n + s) / k dibuletin ke atas, 2^s <= k < 2^(s + 1): pas buat semua x < 2^(n - 1)
    mov ecx, r12d
    call bit_no
    mov r15d, eax                   ; s
    mov dword [L(20) + 24], 0
    cmp dword [vx_w], 2
    je .n16
    ; lajur 32 bit yang isinya muat 16 bit: cukup kali 16 bit
    cmp dword [L(4) + 24], 65535
    ja .n32
    cmp r12d, 65535
    ja .n32
    call .recip16
    ; lebihnya (k - sisa) * |x| harus masih di bawah 2^(16 + s)
    mov ecx, r12d
    sub ecx, edx
    imul ecx, [L(4) + 24]
    cmp ecx, r8d
    jae .n32
    mov dword [L(20) + 24], 1
    jmp .mul
.n16:
    call .recip16
    jmp .mul
.n32:
    ; 2^(32 + s) / k, bit per bit: div 64 bit ga ada di arm
    mov ecx, r15d
    mov edx, 1
    shl edx, cl
    xor eax, eax
    mov ecx, 32
.n32_l:
    add eax, eax
    add edx, edx
    cmp edx, r12d
    jb .n32_0
    sub edx, r12d
    inc eax
.n32_0:
    dec ecx
    jnz .n32_l
.mul:
    lea ecx, [eax + 1]
    call mk_const
    call as_vec
    mov ecx, O_MULH
    mov edx, [L(12) + 24]
    call .op
    mov ecx, [L(20) + 24]
    mov [rax + N_AUX], cx
    call .range
    test r15d, r15d
    jz .q
    mov ecx, O_SHR
    mov eax, r15d
    call .sh
    call .range
.q:
    cmp dword [L(16) + 24], 0
    je .d_r2
    mov ecx, O_XOR
    mov eax, [L(16) + 24]
    call .op
    mov ecx, O_SUB
    mov eax, [L(16) + 24]
    call .op
    mov r8, rax
    mov r9d, edx
    mov eax, [L(4) + 24]
    xor edx, edx
    div r12d
    mov edx, r9d
    mov [r8 + N_HI], eax
    neg eax
    mov [r8 + N_LO], eax
.d_r2:
    ret
; x dibuletin ke arah nol dulu: yang negatif ditambah k - 1 (k = 2^r15d) -> edx
.round:
    mov ecx, r12d
    call bit_no
    mov r15d, eax
    mov edx, r14d
    ND rax, [rbx + N_A]
    cmp dword [rax + N_LO], 0
    jge .ro_r
    mov ecx, O_SAR
    call .bits
    dec eax
    call .sh
    mov ecx, O_SHR
    call .bits
    sub eax, r15d
    call .sh
    mov eax, edx
    mov ecx, O_ADD
    mov edx, r14d
    call .op
.ro_r:
    ret
; bit per lajur -> eax
.bits:
    mov eax, [vx_w]
    shl eax, 3
    ret
; node baru persis sebelum node aslinya: op ecx, a edx, b eax -> edx = nomor, rax = alamat
.op:
    push rax
    mov r8d, esi
    mov r9d, [rbx + N_RG]
    call vnew
    pop rcx
    mov [rax + N_B], ecx
    ret
; sama, geser sebanyak eax
.sh:
    push rax
    mov r8d, esi
    mov r9d, [rbx + N_RG]
    call vnew
    pop rcx
    mov [rax + N_C], ecx
    ret
; node rax isinya 0..|x| / k (mul-nya jadi tau muat 16 bit apa ga)
.range:
    push rax
    push rdx
    mov eax, [L(4) + 48]
    xor edx, edx
    div r12d
    mov ecx, eax
    pop rdx
    pop rax
    mov dword [rax + N_LO], 0
    mov [rax + N_HI], ecx
    ret
; 2^(16 + r15d) / r12d -> eax, sisa edx. r8d = 2^(16 + r15d)
.recip16:
    lea ecx, [r15d + 16]
    mov eax, 1
    shl eax, cl
    mov r8d, eax
    xor edx, edx
    div r12d
    ret

; loop vx_* yang udah dianalisis: enaknya berapa salinan? ecx = lajur, edx = putaran paling banyak -> eax
FUNC vec_many, 16
    mov [L(0)], ecx
    mov r12d, edx
    xor r13d, r13d                  ; ongkos
    mov r14d, 2                     ; ga ada penampung: paling banyak dobel
    mov r15d, 1
    cmp dword [vec_off], 4
    jae .done
    ND rax, [vx_mark]
    ND rax, [rax + N_C]
    mov eax, [rax + N_RG]
    mov [L(4)], eax
    mov esi, [vx_mark]
.l:
    call vstep
    je .count
    cmp esi, [vx_cmp]
    je .count
    movzx edi, byte [rbx + N_OP]
    cmp edi, O_CONST
    je .l
    mov eax, [rbx + N_RG]
    cmp eax, [L(4)]
    jne .nest                       ; ada loop / if di dalamnya
    cmp edi, O_STORE
    je .one
    cmp edi, O_ARG
    jae .l
    mov eax, esi
    call vent
    mov eax, [rax]
    test eax, VF_HSUM
    jnz .done                       ; s-nya cuma satu, sesudah loop yang kebaca juga cuma salinan pertama
    test eax, VF_LIVE
    jz .l
    mov ecx, eax
    and ecx, VC_CLASS
    cmp ecx, VC_VEC
    jne .l
    cmp edi, O_PI
    je .l
    test eax, VF_RED | VF_MMR | VF_AFF
    jz .no_red
    cmp r14d, 4
    jae .no_red
    mov r14d, 4
    test eax, VF_MMR
    jz .no_red
    mov r14d, 8                     ; max / min paling lama nunggunya
.no_red:
    cmp edi, O_PHI
    je .l
.one:
    inc r13d
    jmp .l
.count:
    mov ecx, [vm_pin]
    test ecx, ecx
    jz .free
    cmp dword [vec_off], 2
    jae .free
    mov eax, ecx
    imul eax, r13d
    cmp eax, 160
    ja .free
    mov r15d, ecx
    jmp .done
.free:
    cmp r13d, 20
    ja .done
    cmp r13d, 10
    jbe .cheap
    mov r14d, 2
.cheap:
    cmp r13d, 3
    jbe .fewer
    cmp r14d, 8
    jne .fewer
    mov r14d, 4
.fewer:
    mov ecx, [vec_off]
    cmp ecx, 0
    je .off_ok
    dec ecx
.off_ok:
    mov eax, 8
    shr eax, cl
    cmp r14d, eax
    jbe .trips
    mov r14d, eax
.trips:
    mov r15d, r14d
    mov eax, [L(0)]
    imul eax, r15d
    shl eax, 2
    cmp r12d, eax
    jge .done
    shr r14d, 1
    cmp r14d, 0
    jne .trips
    mov r15d, 1
.done:
    mov eax, r15d
    ENDF
    ; loop dalamnya tetep satu, isinya yang digandain. jarak antar aksesnya udah dicek sejauh vec_max lajur
.nest:
    cmp dword [dr_want], 0
    jne .done
    mov ecx, [L(0)]
    call vec_nest
    ; isinya satu loop penuh, jadi sekali jalan pun udah untung
.nest_u:
    cmp eax, 2
    jb .done
    mov ecx, [L(0)]
    imul ecx, eax
    cmp r12d, ecx
    jge .nest_go
    shr eax, 1
    jmp .nest_u
.nest_go:
    mov r15d, eax
    jmp .done

; loop vx_* yang di dalamnya ada loop / if lagi, ecx lajur: boleh digandain? eax = 0 ga boleh, selain itu
; enaknya berapa salinan. nilai yang sama di semua lajur jadi cukup diitung sekali buat semuanya, dan
; satu baris cache kepake semua sekali jalan
%ifdef CPU_X64
%define NEST_REGS 16
%elifdef CPU_X86
%define NEST_REGS 8
%else
%define NEST_REGS 32
%endif
FUNC vec_nest, 16
    mov [L(0)], ecx
    xor r12d, r12d                  ; hitungan simd
    xor r13d, r13d                  ; phi simd: masing-masing salinan punya sendiri
    xor r14d, r14d                  ; nilai yang disebar: dipake bareng
    mov eax, [ln_on]
    or eax, [ln_mode]
    test eax, eax
    jnz .no
    mov esi, [vx_mark]
.l:
    call vstep
    je .count
    cmp esi, [vx_cmp]
    je .count
    movzx edi, byte [rbx + N_OP]
    cmp edi, O_STORE
    je .store
    cmp edi, O_DIVCHK
    je .chk
    cmp edi, O_ARG
    jae .l
    cmp edi, O_CONST
    je .l
    cmp edi, O_PI
    je .l
    mov eax, esi
    call vent
    mov ecx, [rax]
    test ecx, VF_LIVE
    jz .l
    test ecx, VF_HSUM | VF_FSUM | VF_AFF | VF_ARG | VF_CHAIN
    jnz .no
    and ecx, VC_CLASS
    cmp ecx, VC_VEC
    jne .l
    cmp edi, O_PHI
    jne .op
    inc r13d
    jmp .l
.chk:
    cmp dword [vx_flt], 0
    je .l
    jmp .no
.store:
    inc r12d
    mov eax, [rbx + N_B]
    call .same
    jmp .l
.op:
    inc r12d
    cmp edi, O_LOAD
    je .l
    mov eax, edi
    call op_uses
    mov edi, eax
    test edi, 1
    jz .b
    mov eax, [rbx + N_A]
    call .same
.b:
    test edi, 2
    jz .c
    mov eax, [rbx + N_B]
    call .same
.c:
    test edi, 4
    jz .l
    mov eax, [rbx + N_C]
    call .same
    jmp .l
.count:
    mov r15d, 4
    cmp dword [vec_off], 2
    jb .fit
    mov r15d, 2
    je .fit
    mov r15d, 1
.fit:
    cmp r15d, 1
    je .r
    ; registernya cukup? tiga buat sementara
    mov eax, r13d
    imul eax, r15d
    add eax, r14d
    add eax, 3
    cmp eax, NEST_REGS
    ja .less
    mov eax, r12d
    imul eax, r15d
    cmp eax, 48
    ja .less
    mov eax, [L(0)]
    imul eax, r15d
    cmp eax, [vec_max]
    jbe .r
.less:
    shr r15d, 1
    jmp .fit
.no:
    xor r15d, r15d
.r:
    mov eax, r15d
    ENDF
; nilai eax sama di semua lajur? diitung
.same:
    call vclass
    cmp eax, VC_SAME
    jne .s_r
    inc r14d
.s_r:
    ret

; node eax -> eax = salinannya di vm_tab
vmap:
    push rax
.l:
    mov ecx, eax
    sub ecx, [vx_base]
    jb .same
    shr ecx, 6
    cmp ecx, [vm_n]
    jae .same
    mov rdx, [vm_tab]
    mov ecx, [rdx + rcx * 4]
    test ecx, ecx
    jnz .yes
    ; pi yang letaknya di ujung loop ga ikut disalin: liat isinya
    ND rcx, eax
    cmp byte [rcx + N_OP], O_PI
    jne .same
    mov eax, [rcx + N_A]
    jmp .l
.yes:
    mov eax, ecx
    pop rcx
    ret
.same:
    pop rax
    ret

; salinan node eax di vm_tab sekarang = edx
vmap_set:
    sub eax, [vx_base]
    shr eax, 6
    mov rcx, [vm_tab]
    mov [rcx + rax * 4], edx
    ret

; vm_tab = tabel salinan ke ecx (1..)
vmap_use:
    dec ecx
    imul ecx, [vm_n]
    mov rax, [vm_all]
    lea rax, [rax + rcx * 4]
    mov [vm_tab], rax
    ret

; phi rsi: nilai putaran berikutnya -> eax, rcx = arg-nya
vlatch:
    ND rcx, [rsi + N_A]
    ND rcx, [rcx + N_C]
    mov eax, [rcx + N_A]
    ret

; loop vx_* yang udah jadi simd dibikin ecx salinan sekaligus
FUNC vec_wide, 32
    mov [vm_u], ecx
    cmp ecx, 1
    jbe .r
    call .nested
    mov [vm_nest], eax
    test eax, eax
    jz .plain
    mov ecx, [vx_vf]
    call vec_nest
    test eax, eax
    jnz .plain
    mov dword [vm_u], 1
    jmp .r
.plain:
    ; nilai yang dipake di luar loop: bentuk simdnya harus udah ada sebelum disalin
    mov rbx, [vx_frame]
    xor r12d, r12d
.slot:
    cmp r12d, [rbx + CF_N]
    jae .slots_done
    mov eax, [vx_edge]
    add rax, [ir]
    mov eax, [rax + r12 * 4 + EG_VALS]
    inc r12d
    test eax, eax
    jz .slot
    mov r13d, eax
    call strip
    cmp byte [rcx + N_OP], O_CONST
    je .slot
    call vent
    mov eax, [rax]
    test eax, VF_IN
    jz .slot
    test eax, VF_RED
    jnz .slot
    and eax, VC_CLASS
    cmp eax, VC_VEC
    jne .slot
    mov eax, r13d
    call as_vec
    jmp .slot
.slots_done:
    mov eax, [ir_top]
    sub eax, [vx_base]
    shr eax, 6
    mov [vm_n], eax
    mov ecx, [vm_u]
    dec ecx
    imul ecx, eax
    shl ecx, 2
    call ir_bytes
    mov [vm_all], rax
    ND rax, [vx_mark]
    mov eax, [rax + N_NEXT]
    mov [L(0)], eax                 ; phi pertama
    ND rax, [vx_cmp]
    mov eax, [rax + N_PREV]
    mov [L(4)], eax                 ; node terakhir yang disalin
    mov eax, [vx_cmp]
    mov [vm_at], eax
    mov eax, [L(0)]
    call .phis_end
    mov [vm_top], eax
    mov edi, [L(0)]
.far:
    ND rsi, edi
    cmp byte [rsi + N_OP], O_PHI
    jne .far_done
    mov eax, edi
    call vent
    test dword [rax], VF_AFF
    jz .far_n
    mov ecx, edi
    call vaff_far
.far_n:
    mov edi, [rsi + N_NEXT]
    jmp .far
.far_done:
    mov r15d, 1
.copy:
    ; phi: isinya nilai dari salinan sebelumnya. penampung punya phi sendiri
    mov edi, [L(0)]
.phi:
    ND rsi, edi
    cmp byte [rsi + N_OP], O_PHI
    jne .phis_done
    mov eax, edi
    call vent
    test dword [rax], VF_RED | VF_MMR | VF_AFF
    jnz .phi_red
    cmp dword [vm_nest], 0
    jne .phi_nest
    call vlatch
    cmp r15d, 1
    je .phi_first
    push rax
    push rax
    lea ecx, [r15d - 1]
    call vmap_use
    pop rax
    pop rax
    call vmap
.phi_first:
    mov ebx, eax
    jmp .phi_set
    ; dipakenya bisa di loop yang lebih dalam, jadi nunggu ujung putaran kelamaan: langsung ditambah di depan
.phi_nest:
    call .ahead
    test eax, eax
    jz .phi_n
    mov ebx, eax
    jmp .phi_set
.phi_red:
    mov ecx, O_PHI
    xor edx, edx
    mov r8d, [L(0)]
    mov r9d, [rsi + N_RG]
    call vnew
    mov ebx, edx
    mov cl, [rsi + N_FL]
    mov [rax + N_FL], cl
    mov ecx, [rsi + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, [rsi + N_HI]
    mov [rax + N_HI], ecx
    mov r8d, [vx_mark]
    mov [rax + N_B], r8d
    ND rcx, [rsi + N_A]
    mov r13d, [rcx + N_A]
    mov eax, edi
    call vent
    test dword [rax], VF_AFF
    jz .phi_own
    ; deret: lanjut dari isi awal salinan sebelumnya
    mov edx, r13d
    cmp r15d, 1
    je .phi_aff
    lea ecx, [r15d - 1]
    call vmap_use
    mov eax, edi
    call vmap
    ND rcx, eax
    ND rcx, [rcx + N_A]
    mov edx, [rcx + N_A]
.phi_aff:
    mov ecx, edi
    call vaff_next
    mov r13d, eax
.phi_own:
    mov ecx, r13d
    mov edx, ebx
    mov r8d, [vx_mark]
    call arg_new
.phi_set:
    mov ecx, r15d
    call vmap_use
    mov eax, edi
    mov edx, ebx
    call vmap_set
.phi_n:
    mov edi, [rsi + N_NEXT]
    jmp .phi
.phis_done:
    mov ecx, r15d
    call vmap_use
    mov [L(8)], edi
.node:
    ND rsi, edi
    cmp dword [vm_nest], 0
    je .node_go
    call .place
    test eax, eax
    jz .node_n
.node_go:
    call .clone
.node_n:
    cmp edi, [L(4)]
    mov edi, [rsi + N_NEXT]
    jne .node
    ; penampungnya nyambung ke dirinya sendiri
    mov edi, [L(0)]
.red:
    ND rsi, edi
    cmp byte [rsi + N_OP], O_PHI
    jne .red_done
    mov eax, edi
    call vent
    test dword [rax], VF_RED | VF_MMR | VF_AFF
    jz .red_n
    mov eax, edi
    call vmap
    mov ebx, eax
    call vlatch
    call vmap
    mov ecx, eax
    mov edx, ebx
    mov r8d, [vx_end]
    call arg_new
.red_n:
    mov edi, [rsi + N_NEXT]
    jmp .red
.red_done:
    inc r15d
    cmp r15d, [vm_u]
    jb .copy
    ; putaran berikutnya lanjut dari salinan terakhir
    mov edi, [L(0)]
.last:
    ND rsi, edi
    cmp byte [rsi + N_OP], O_PHI
    jne .last_done
    mov eax, edi
    call vent
    test dword [rax], VF_RED | VF_MMR | VF_AFF
    jnz .last_n
    call vlatch
    mov rbx, rcx
    call vmap
    mov [rbx + N_A], eax
.last_n:
    mov edi, [rsi + N_NEXT]
    jmp .last
.last_done:
    ND rsi, [vx_cmp]
    mov eax, [rsi + N_A]
    call vmap
    mov [rsi + N_A], eax
    ND rsi, [vx_mark]
    mov eax, [rsi + N_D]
    imul eax, [vm_u]
    mov [rsi + N_D], eax
%ifdef AVX2
    call .stream
%endif
.r:
    ENDF

%ifdef AVX2
; cuma baca satu array yang ga muat di cache l1 tapi masih muat di l2, hitungannya enteng: yang nentuin
; cepetnya bacaannya, jadi yang di depan diambil duluan. kalo ada yang ditulis atau yang dibaca lebih dari
; satu malah rugi, sama kayak kalo semuanya udah di l1
STREAM_MIN equ 72 << 10
STREAM_MAX equ 512 << 10
.stream:
    cmp dword [vm_nest], 0
    jne .st_r
    cmp dword [vx_size], 32
    jne .st_r
    xor r12d, r12d                  ; bacaannya
    xor r13d, r13d                  ; hitungan lainnya
    mov esi, [vx_mark]
.st_l:
    call vstep
    je .st_done
    cmp esi, [vx_cmp]
    je .st_done
    mov eax, esi
    sub eax, [vx_base]
    shr eax, 6
    cmp eax, [vm_n]
    jae .st_l                       ; salinannya
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_STORE
    je .st_r
    cmp eax, O_PHI
    je .st_l
    cmp eax, O_ARG
    jae .st_l
    test byte [rbx + N_FL], FL_VEC
    jz .st_l
    cmp eax, O_LOAD
    je .st_load
    inc r13d
    jmp .st_l
.st_load:
    test r12d, r12d
    jnz .st_r
    mov r12d, esi
    jmp .st_l
.st_done:
    test r12d, r12d
    jz .st_r
    cmp r13d, 5
    ja .st_r
    ND rbx, r12d
    mov eax, [rbx + N_A]
    call vclass
    cmp eax, VC_LIN
    jne .st_r
    mov ecx, [rbx + N_C]
    call el_size
    mov r14d, eax
    imul eax, [vx_vf]
    cmp eax, [vx_size]
    jne .st_r
    ; banyaknya putaran udah pasti
    ND rcx, [vx_mark]
    ND rcx, [rcx + N_A]
    mov eax, [rcx + N_HI]
    cmp eax, STREAM_MAX
    ja .st_r
    imul eax, r14d
    cmp eax, STREAM_MAX
    ja .st_r
    mov eax, [rcx + N_LO]
    cmp eax, 0
    jl .st_r
    imul eax, r14d
    cmp eax, STREAM_MIN
    jb .st_r
    ; sekali per baris cache
    mov word [rbx + N_AUX], LD_AHEAD
    mov r13d, 2
.st_u:
    cmp r13d, [vm_u]
    jae .st_r
    mov ecx, r13d
    call vmap_use
    mov eax, r12d
    call vmap
    ND rcx, eax
    mov word [rcx + N_AUX], LD_AHEAD
    add r13d, 2
    jmp .st_u
.st_r:
    ret
%endif

; badan loopnya bertingkat? eax = 1 kalo iya
.nested:
    mov esi, [vx_mark]
    ND rax, esi
    ND rax, [rax + N_C]
    mov edi, [rax + N_RG]
.ne_l:
    call vstep
    je .ne_no
    cmp esi, [vx_cmp]
    je .ne_no
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_CONST
    je .ne_l
    cmp [rbx + N_RG], edi
    je .ne_l
    mov eax, 1
    ret
.ne_no:
    xor eax, eax
    ret

; eax = phi -> eax = node pertama sesudah deretan phi itu
.phis_end:
    ND rcx, eax
    mov eax, [rcx + N_NEXT]
    ND rcx, eax
    cmp byte [rcx + N_OP], O_PHI
    je .phis_end
    ret

; phi edi (rsi) milik loop ini, naiknya tetap: isinya di salinan ke r15d -> eax, 0 = ga perlu
.ahead:
    push rbx
    push r12
    push r13
    push r14
    call vlatch
    call strip
    mov rbx, rcx
    cmp byte [rbx + N_OP], O_ADD
    jne .ah_no
    mov eax, [rbx + N_A]
    call strip
    cmp eax, edi
    jne .ah_no
    ND r12, [rbx + N_B]
    cmp byte [r12 + N_OP], O_CONST
    je .ah_int
    cmp byte [r12 + N_OP], O_VSPLAT
    jne .ah_no
    ND rcx, [r12 + N_A]
    cmp byte [rcx + N_OP], O_CONST
    jne .ah_no
    ; counter versi simd
    mov r13d, edi
    cmp r15d, 1
    je .ah_vec
    lea ecx, [r15d - 1]
    call vmap_use
    mov eax, edi
    call vmap
    mov r13d, eax
.ah_vec:
    mov r14d, [rbx + N_B]
    jmp .ah_new
.ah_int:
    mov ecx, [r12 + N_LO]
    imul ecx, r15d
    call mk_const
    mov r14d, eax
    mov r13d, edi
.ah_new:
    mov ecx, O_ADD
    mov edx, r13d
    mov r8d, [vm_top]
    mov r9d, [rsi + N_RG]
    call vnew
    mov cl, [rsi + N_FL]
    mov [rax + N_FL], cl
    mov [rax + N_B], r14d
    mov eax, edx
    jmp .ah_r
.ah_no:
    xor eax, eax
.ah_r:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; badan bertingkat: node edi (rsi) mau disalin ke mana? vm_at diisi, eax = 0 kalo ga usah / udah diurus di sini.
; semua salinan satu potong kode lurus ditaruh di ujung potongan itu, jadi loop sama if-nya tetep satu
.place:
    mov eax, edi
    sub eax, [vx_base]
    shr eax, 6
    cmp eax, [vm_n]
    jae .pl_no                      ; salinan yang barusan
    movzx eax, byte [rsi + N_OP]
    cmp eax, O_PHI
    je .pl_phi
    cmp eax, O_ARG
    je .pl_arg
    jb .pl_at
    cmp eax, O_BR
    jbe .pl_no
.pl_at:
    mov eax, [rsi + N_NEXT]
.pl_l:
    ND rcx, eax
    movzx edx, byte [rcx + N_OP]
    cmp edx, O_PHI
    je .pl_set
    cmp edx, O_CMP
    je .pl_cmp
    cmp edx, O_ARG
    jb .pl_n
    cmp edx, O_BR
    jbe .pl_set
.pl_n:
    mov eax, [rcx + N_NEXT]
    jmp .pl_l
.pl_cmp:
    ; perbandingannya loop / if: harus tetep nempel sama lompatannya
    test byte [rcx + N_FL], FL_VEC
    jnz .pl_n
.pl_set:
    mov [vm_at], eax
    mov eax, 1
    ret
.pl_phi:
    mov eax, edi
    call .twin
.pl_no:
    xor eax, eax
    ret
.pl_arg:
    mov eax, [rsi + N_B]
    call .twin
    test eax, eax
    jz .pl_no
    push rax
    push rax
    mov eax, [rsi + N_A]
    call vmap
    mov ecx, eax
    pop rdx
    pop rdx
    mov r8d, edi
    call arg_new
    jmp .pl_no

; phi eax di dalam badan loop -> eax = salinannya, dibikin kalo belum ada. 0 = isinya sama di semua lajur
.twin:
    push rbx
    push r12
    push r13
    push r14
    mov r12d, eax
    ND rbx, eax
    test byte [rbx + N_FL], FL_VEC
    jnz .tw_go
    call vent
    mov eax, [rax]
    and eax, VC_CLASS
    cmp eax, VC_LIN
    jb .tw_no
.tw_go:
    mov eax, r12d
    call vmap
    cmp eax, r12d
    jne .tw_r
    call .phis_end
    mov r8d, eax
    mov r9d, [rbx + N_RG]
    mov ecx, O_PHI
    xor edx, edx
    call vnew
    mov r13d, edx
    mov cl, [rbx + N_FL]
    mov [rax + N_FL], cl
    mov cx, [rbx + N_AUX]
    mov [rax + N_AUX], cx
    mov ecx, [rbx + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, [rbx + N_HI]
    mov [rax + N_HI], ecx
    mov ecx, [rbx + N_B]
    mov [rax + N_B], ecx
    mov eax, r12d
    mov edx, r13d
    call vmap_set
    mov eax, r13d
    jmp .tw_r
.tw_no:
    xor eax, eax
.tw_r:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; salin node edi (rsi) buat salinan ke r15d
.clone:
    push rsi
    push rdi
    movzx r12d, byte [rsi + N_OP]
    cmp r12d, O_CONST
    je .c_r
    cmp r12d, O_PI
    je .c_pi
    xor r13d, r13d                  ; ada yang berubah?
    mov r14d, [rsi + N_D]
    mov eax, [rsi + N_A]
    mov [L(16) + 24], eax
    mov eax, [rsi + N_B]
    mov [L(20) + 24], eax
    mov eax, [rsi + N_C]
    mov [L(24) + 24], eax
    cmp r12d, O_LOAD
    je .c_mem
    cmp r12d, O_STORE
    jne .c_ops
    mov eax, [rsi + N_B]
    call vmap
    mov [L(20) + 24], eax
.c_mem:
    ; indexnya sama, tinggal digeser
    mov eax, [rsi + N_A]
    test eax, eax
    jz .c_check
    ND rcx, eax
    test byte [rcx + N_FL], FL_VEC
    jnz .c_ops
    call vclass
    cmp eax, VC_LIN
    jb .c_check
    inc r13d
    mov ecx, [vx_vf]
    imul ecx, r15d
    cmp eax, VC_LIN
    je .c_up
    neg ecx
.c_up:
    add r14d, ecx
    jmp .c_new
.c_ops:
    mov eax, r12d
    call op_uses
    mov ebx, eax
    test ebx, 1
    jz .c_b
    mov eax, [rsi + N_A]
    call vmap
    mov [L(16) + 24], eax
    sub eax, [rsi + N_A]
    or r13d, eax
.c_b:
    test ebx, 2
    jz .c_c
    mov eax, [rsi + N_B]
    call vmap
    mov [L(20) + 24], eax
    sub eax, [rsi + N_B]
    or r13d, eax
.c_c:
    test ebx, 4
    jz .c_check
    mov eax, [rsi + N_C]
    call vmap
    mov [L(24) + 24], eax
    sub eax, [rsi + N_C]
    or r13d, eax
.c_check:
    test r13d, r13d
    jz .c_r
    ; counter + a + b jadi counter + ab
    cmp r12d, O_ADD
    jne .c_new
    test byte [rsi + N_FL], FL_VEC
    jnz .c_new
    ND rcx, [L(20) + 24]
    cmp byte [rcx + N_OP], O_CONST
    jne .c_new
    mov ebx, [rcx + N_LO]
    ND rcx, [L(16) + 24]
    cmp byte [rcx + N_OP], O_ADD
    jne .c_new
    test byte [rcx + N_FL], FL_VEC
    jnz .c_new
    mov eax, [rcx + N_A]
    ND rcx, [rcx + N_B]
    cmp byte [rcx + N_OP], O_CONST
    jne .c_new
    mov [L(16) + 24], eax
    mov ecx, [rcx + N_LO]
    add ecx, ebx
    call mk_const
    mov [L(20) + 24], eax
.c_new:
    mov ecx, r12d
    mov edx, [L(16) + 24]
    mov r8d, [vm_at]
    mov r9d, [rsi + N_RG]
    call vnew
    mov cl, [rsi + N_FL]
    mov [rax + N_FL], cl
    mov cx, [rsi + N_AUX]
    mov [rax + N_AUX], cx
    mov ecx, [L(20) + 24]
    mov [rax + N_B], ecx
    mov ecx, [L(24) + 24]
    mov [rax + N_C], ecx
    mov [rax + N_D], r14d
    mov ecx, [rsi + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, [rsi + N_HI]
    mov [rax + N_HI], ecx
.c_set:
    mov eax, edi
    call vmap_set
.c_r:
    pop rdi
    pop rsi
    ret
.c_pi:
    mov eax, [rsi + N_A]
    call vmap
    cmp eax, [rsi + N_A]
    je .c_r
    mov edx, eax
    jmp .c_set

; sesudah loopnya ditutup (frame rbx): nilai yang dipake di luar diambil dari lajur terakhir,
; penampung penjumlahan dijumlahin semua lajurnya
BSS
vx_acc resd 1                       ; yang lagi dikumpulin
CODE
FUNC vec_exit, 24
    mov dword [L(4)], 0             ; 1 = giliran yang VF_ARG
    mov dword [L(8)], 0
.again:
    xor r12d, r12d
.slot:
    cmp r12d, [rbx + CF_N]
    jae .end
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov r13d, [rax + r12 * 4]
    mov eax, [vx_edge]
    add rax, [ir]
    mov r14d, [rax + r12 * 4 + EG_VALS]
    inc r12d
    VARP rax, r13d
    cmp dword [rax + VR_ALEN], 0
    jne .slot
    test r14d, r14d
    jz .slot
    ; index mundur yang udah dikasih penghitung sendiri (down) jadi PI, tapi catatannya masih ada di situ
    mov r15d, r14d
.peel:
    mov eax, r15d
    call vent
    mov edi, [rax]
    ND rcx, r15d
    test edi, VC_CLASS
    jnz .peeled
    cmp byte [rcx + N_OP], O_PI
    jne .peeled
    mov r15d, [rcx + N_A]
    jmp .peel
.peeled:
    cmp byte [rcx + N_OP], O_CONST
    je .slot
    test edi, VF_IN
    jz .slot
    mov eax, edi
    and eax, VC_CLASS
    cmp eax, VC_LIN
    jb .one
    test edi, VF_ARG
    jnz .late
    cmp dword [L(4)], 0
    jne .slot
    jmp .now
    ; nilai biasa: s = (s + x) % m nyambung dari salinan ke salinan, jadi yang bener ada di salinan terakhir
.one:
    cmp dword [L(4)], 0
    jne .slot
    mov rcx, [cur]
    mov ecx, [rcx + r13 * 4]
    ND rsi, ecx
    cmp byte [rsi + N_OP], O_PHI
    jne .slot
    mov eax, r14d
    ND rcx, [rsi + N_A]
    cmp [rcx + N_A], eax
    jne .slot
    call .last_copy
    jmp .slot
.late:
    mov dword [L(8)], 1
    cmp dword [L(4)], 0
    je .slot
.now:
    mov rcx, [cur]
    mov ecx, [rcx + r13 * 4]
    mov [vx_acc], ecx
    ND rsi, ecx
    cmp eax, VC_REV
    jbe .lin
    test edi, VF_RED
    jnz .red
    IS_FLT rsi
    jne .now_int
    mov ecx, [vx_flp]
    mov [rsi + N_FL], cl
    mov eax, r14d
    call as_vec
    call .last_copy
    mov ecx, O_VLAST
    call nd_new
    mov byte [rax + N_FL], FL_FLT
    mov ecx, [vx_vf]
    dec ecx
    mov [rax + N_AUX], cx
    jmp .taken
.now_int:
    mov ecx, [vx_fl]
    or [rsi + N_FL], cl
    mov eax, r14d
    call as_vec
    test edi, VF_MMR
    jnz .mm
    call .last_copy
    mov ecx, O_VLAST
    call nd_new
.taken:
    mov ecx, [vx_acc]
    mov [rax + N_A], ecx
    mov ecx, [rsi + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, [rsi + N_HI]
    mov [rax + N_HI], ecx
    mov eax, edx
    jmp .set
.mm:
    ND rcx, [rsi + N_A]
    mov [rcx + N_A], eax
    test edi, VF_ARG
    jnz .arg
    mov r15d, eax
    call .mm_all
    mov eax, r15d
    call vent
    mov ecx, [vx_acc]
    mov [rax + VE_VAL], ecx
.mm_r:
    mov ecx, O_VLAST
    call nd_new
    mov word [rax + N_AUX], 1
    jmp .taken

    ; lajur yang v-nya paling kecil doang yang diitung, sisanya diisi yang pasti kalah
.arg:
    call vent
    mov ecx, [rax + VE_REF]
    mov [L(8)], ecx                 ; sel-nya v
    xor edi, edi
    cmp dword [rax + VE_VAL], 0
    jne .arg_v
    mov edi, VF_MIN
.arg_v:
    mov eax, ecx
    call vent
    mov ecx, [rax + VE_REF]
    test ecx, ecx
    jnz .arg_have
    mov ecx, [rax + VE_VAL]
    test ecx, ecx
    jnz .arg_all
    ; v-nya ga dipake sesudah loop
    push rsi
    push rdi
    push qword [vx_acc]
    push r15
    mov edi, [rax]
    mov r15d, [L(8) + 32]
    mov [vx_acc], r15d
    ND rsi, r15d
    call .mm_all
    mov ecx, [vx_acc]
    pop r15
    pop rax
    mov [vx_acc], eax
    pop rdi
    pop rsi
.arg_all:
    ; yang pasti bener cuma lajur paling bawah kalo lajurnya kecil
    cmp dword [vx_w], 4
    je .arg_save
    push rcx
    push rcx
    mov ecx, O_VLAST
    call nd_new
    pop rcx
    mov [rax + N_A], ecx
    mov word [rax + N_AUX], 1
    ND rcx, [L(8) + 8]
    mov r8d, [rcx + N_LO]
    mov [rax + N_LO], r8d
    mov r8d, [rcx + N_HI]
    mov [rax + N_HI], r8d
    pop rcx
    push rdx
    push rdx
    mov ecx, O_VSPLAT
    call nd_new
    pop rcx
    mov [rax + N_A], ecx
    mov ecx, [vx_fl]
    mov [rax + N_FL], cl
    pop rcx
    mov ecx, edx
.arg_save:
    push rcx
    push rcx
    mov eax, [L(8) + 16]
    call vent
    pop rcx
    mov [rax + VE_REF], ecx
    pop rax
.arg_have:
    mov [L(12)], ecx
    mov ecx, [rsi + N_HI]
    test edi, edi
    jnz .arg_k
    mov ecx, [rsi + N_LO]
.arg_k:
    call mk_const
    call as_vec
    mov [L(16)], eax
    mov eax, [vx_acc]
    mov edx, [L(8)]
    call .arg_pick
    mov [vx_acc], edx
    mov r14d, 1
.arg_u:
    cmp r14d, [vm_u]
    jae .arg_1
    mov ecx, r14d
    call vmap_use
    mov eax, r15d
    call vmap
    mov [L(20)], eax
    mov eax, [L(8)]
    call vmap
    mov edx, eax
    mov eax, [L(20)]
    call .arg_pick
    mov eax, edx
    call .mm_join
    inc r14d
    jmp .arg_u
.arg_1:
    call .mm_lanes
    jmp .mm_r
.end:
    cmp dword [L(4)], 0
    jne .r
    cmp dword [L(8)], 0
    je .r
    mov dword [L(4)], 1
    jmp .again
.lin:
    push rax
    push rax
    ND rcx, [rsi + N_A]
    mov eax, [rcx + N_A]
    call .last_copy
    pop rax
    pop rax
    mov ecx, [vx_vf]
    dec ecx
    cmp eax, VC_LIN
    je .lin_up
    neg ecx
.lin_up:
    push rcx
    push rcx
    call mk_const
    pop rcx
    pop rcx
    mov r8d, eax
    mov edx, [vx_acc]
    ; phi-nya sekarang isinya lajur pertama, jangkauan yang kecatet punya lajur terakhir: digeser juga
    mov eax, [rsi + N_LO]
    mov [mk_lo], eax
    mov r9d, [rsi + N_HI]
    mov [mk_hi], r9d
    sub eax, ecx
    jo .lin_any
    sub r9d, ecx
    jno .lin_rng
.lin_any:
    mov eax, INT_MIN
    mov r9d, INT_MAX
.lin_rng:
    mov [rsi + N_LO], eax
    mov [rsi + N_HI], r9d
    jmp .sum_mk
.red:
    mov ecx, [vx_fl4]
    or [rsi + N_FL], cl
    ND rcx, [rsi + N_A]
    mov [rcx + N_A], r15d
    mov r14d, 1
.red_u:
    cmp r14d, [vm_u]
    jae .red_1
    mov ecx, O_ADD
    call .vec_new
    mov ecx, [vx_fl4]
    mov [rax + N_FL], cl
    mov dword [rax + N_LO], INT_MIN
    mov dword [rax + N_HI], INT_MAX
    mov [vx_acc], edx
    push rax
    push rax
    mov ecx, r14d
    call vmap_use
    mov eax, r15d
    call vmap
    pop rcx
    pop rcx
    mov [rcx + N_B], eax
    inc r14d
    jmp .red_u
.red_1:
    mov ecx, O_VSUM
    call nd_new
    mov ecx, [vx_acc]
    mov [rax + N_A], ecx
    mov [vx_acc], edx
    ; nilai awalnya disimpen di catatan phi-nya
    mov eax, r15d
    call .red_init
    mov edx, eax
    mov r8d, [vx_acc]
.sum:
    mov eax, [rsi + N_LO]
    mov [mk_lo], eax
    mov eax, [rsi + N_HI]
    mov [mk_hi], eax
.sum_mk:
    xor r9d, r9d
    mov ecx, O_ADD
    call mk_r
.set:
    mov rcx, [cur]
    mov [rcx + r13 * 4], eax
    jmp .slot
.r:
    ENDF
; m di node eax, v-nya di node edx -> edx = m, atau yang pasti kalah kalo v-nya bukan L(12)
.arg_pick:
    push rax
    push rdx
    mov ecx, O_CMP
    call nd_new
    pop rcx
    mov [rax + N_A], ecx
    mov ecx, [L(12) + 16]
    mov [rax + N_B], ecx
    mov word [rax + N_AUX], C_EQ
    mov ecx, [vx_fl]
    mov [rax + N_FL], cl
    push rdx
    mov ecx, O_SEL
    call nd_new
    pop rcx
    mov [rax + N_A], ecx
    pop rcx
    mov [rax + N_B], ecx
    mov ecx, [L(16) + 8]
    mov [rax + N_C], ecx
    jmp .shape
; vx_acc = max / min semua lajur di semua salinan node r15d. hasilnya ada di tiap lajur
.mm_all:
    ; semua salinan digabung dulu
    mov r14d, 1
.mm_u:
    cmp r14d, [vm_u]
    jae .mm_1
    mov ecx, r14d
    call vmap_use
    mov eax, r15d
    call vmap
    call .mm_join
    inc r14d
    jmp .mm_u
.mm_1:
.mm_lanes:
    ; lajur atas digabung ke lajur bawah, separo-separo
    mov r14d, [vx_size]
    shr r14d, 1
.mm_l:
    cmp r14d, [vx_w]
    jb .mm_ret
    mov ecx, O_VROT
    call .vec_new
    mov ecx, r14d
    mov [rax + N_AUX], cx
    mov eax, edx
    call .mm_join
    shr r14d, 1
    jmp .mm_l
.mm_ret:
    ret
; yang keluar loop itu nilai eax dari salinan terakhir
.last_copy:
    cmp dword [vm_u], 1
    jbe .lc_set
    push rax
    push rax
    mov ecx, [vm_u]
    dec ecx
    call vmap_use
    pop rax
    pop rax
    call vmap
.lc_set:
    ND rcx, [rsi + N_A]
    mov [rcx + N_A], eax
    ret
; L(0) = max / min dari L(0) sama eax
.mm_join:
    push rax
    push rax
    mov ecx, O_VMM
    call nd_new
    mov ecx, [vx_acc]
    mov [rax + N_A], ecx
    mov [vx_acc], edx
    pop rcx
    mov [rax + N_B], ecx
    mov ecx, [vx_fl]
    mov [rax + N_FL], cl
    mov ecx, [rsi + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, [rsi + N_HI]
    mov [rax + N_HI], ecx
    pop rcx
    push rax
    xor edx, edx
    test edi, VF_MIN
    jz .mj_max
    inc edx
.mj_max:
    mov eax, [rsi + N_LO]
    mov ecx, [rsi + N_HI]
    call mm_aux
    pop rax
    mov [rax + N_AUX], dx
    ret
; node simd baru op ecx dari L(0), jangkauannya nyontek
.vec_new:
    call nd_new
    mov ecx, [vx_acc]
    mov [rax + N_A], ecx
.shape:
    mov ecx, [vx_fl]
    mov [rax + N_FL], cl
    mov ecx, [rsi + N_LO]
    mov [rax + N_LO], ecx
    mov ecx, [rsi + N_HI]
    mov [rax + N_HI], ecx
    ret
; telusuri rantai penjumlahan node eax sampai phi-nya -> eax = nilai awalnya
.red_init:
    ND rcx, eax
    cmp byte [rcx + N_OP], O_PHI
    je .ri_r
    mov eax, [rcx + N_A]
    jmp .red_init
.ri_r:
    call vent
    mov eax, [rax + VE_REF]
    ret
