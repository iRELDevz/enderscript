; dari IR ke kode mesin, bagian yang sama buat semua cpu: urutan blok, lompatan, salinan phi.
; tiap unit ditulis dua kali: putaran pertama ngukur jarak, putaran kedua pakai lompatan pendek.

BSS
fl_node resd 1          ; kondisi yang hasilnya masih ada di flag cpu, 0 = ga ada
fl_val  resd 1          ; x86: node yang tanda sama nol-nya masih ada di flag cpu
fl_lab  resd 1          ; arm64: tempat label terakhir
fl_cc   resd 1          ; benar kalo flagnya begini
o_ptr    resq 1         ; tempat nulis berikutnya
o_lim    resq 1
o_base   resq 1         ; awal kode di buffer image
lab_tab  resq 1         ; per label: posisi (putaran 1: posisi terjauh yang mungkin)
lab_new  resd 1         ; nomor label berikutnya
o_pass   resd 1
o_slack  resd 1         ; perataan yang mungkin nambah
fix_tab  resq 1         ; lompatan yang tujuannya belum ketauan: posisi, label | jenis
fix_n    resd 1
jmp_tab  resq 1         ; posisi tiap lompatan di putaran 1
jmp_n    resd 1
stub_tab resq 1         ; pesan error: label, jenis | baris
stub_n   resd 1
chr_n    resd 1
chr_tab  resq 1         ; huruf teks yang jalur cepatnya ga bisa: label, label baliknya, node
xst_tab  resq 1         ; jalur keluar loop: label, node salinan pertama, label tujuan. atau cabang else yang hampir ga
                        ; pernah kejalan: label, node pertamanya, label endif-nya, endif-nya
xst_n    resd 1
stub_any resd 1
mv_tab   resq 1         ; salinan bersamaan: tujuan, asal
mv_n     resd 1
tl_fall  resd 1         ; ujung loop yang barusan ditulis masih nyambung ke kode sesudahnya
e_line   resd 1
; konstanta gede sama alamat array yang dipake di dalem loop disimpen di register yang nganggur
; sepanjang loopnya
%define KR_RECS 128
%define KR_MAX  64
%define KR_ON   1               ; lagi berlaku
%define KR_ADDR 2               ; alamat (relatif ke awal image), bukan angka
%define KR_PTR  4               ; registernya doang, diisi alamat elemen di dalem loopnya
kr_rec   resd KR_RECS * 4       ; catatan: angka, loop, berapa kali, jenisnya
kr_nrec  resd 1
kr_tab   resd KR_MAX * 4        ; yang dapet tempat: angka, register, loop, KR_ON | jenisnya
kr_kind  resd 1                 ; jenis yang lagi menang
kr_what  resd 1                 ; yang lagi dicari: 0 = angka, KR_ADDR, KR_PTR
kr_seen  resd 1                 ; yang barusan dicatet udah berapa kali
kr_n     resd 1
kr_use   resd 1                 ; 0 = lagi nyatet, 1 = dipake
kr_loop  resd 1                 ; loop yang lagi ditulis
kr_seg   resd 1
kr_sum   resd 1
CODE

; ecx = jenis error -> rcx = alamat cetakan fungsinya
fail_of:
    lea rax, [p_div_zero]
    test ecx, ecx
    jz .r
    lea rax, [p_index]
    cmp ecx, 2
    jb .r
    lea rax, [p_step]
    je .r
    lea rax, [p_long]
.r:
    mov rcx, rax
    ret
; node cek nol rbx -> ecx = jenis errornya
chk_kind:
    mov ecx, [rbx + N_C]
    test ecx, ecx
    jz .r
    inc ecx
.r:
    ret

; ecx = variabel array -> eax = byte per elemen
el_size:
    mov rax, [av_sz]
    mov eax, [rax + rcx * 4]
    ret

BSS
at_no   resd 1                  ; label SQ_AT: beda
at_go   resd 1
CODE

; node rbx mau ngisi teks yang punya catatan di rt/cut.asm (atau ngambil isinya)? nz kalo iya
tc_forget:
    cmp dword [g_cut], 0
    je .no
    movzx eax, byte [rbx + N_OP]
    mov ecx, [rbx + N_C]
    cmp eax, O_STRSET
    je .check
    cmp eax, O_INSTR
    je .check
    cmp eax, O_STRREP
    je .check
    cmp eax, O_STRCPY
    je .copy
    cmp eax, O_STRADD
    jne .no
    ; satu huruf di belakang: yang di depannya masih sama
    cmp word [rbx + N_AUX], SA_CHAR
    jne .check
.no:
    xor eax, eax
.r:
    test eax, eax
    ret
.copy:
    cmp word [rbx + N_AUX], 1
    jne .check
    push rcx
    mov ecx, [rbx + N_D]
    call .check
    pop rcx
    jnz .r
.check:
    xor eax, eax
    cmp ecx, dword [g_nvars]
    jae .r
    ; yang cuma minjem isinya ga berubah
    mov rax, [tb_par]
    cmp byte [rax + rcx], 0
    jne .no
    mov rax, [tc_var]
    movzx eax, byte [rax + rcx]
    jmp .r

; al = satu byte
o1:
    mov rdx, [o_ptr]
    mov [rdx], al
    inc rdx
    mov [o_ptr], rdx
    ret
; eax = empat byte
o4:
    mov rdx, [o_ptr]
    mov [rdx], eax
    add rdx, 4
    mov [o_ptr], rdx
    ret

; perbandingan rbx cuma ngebalik nilai 0/1 yang udah ada di register? nz kalo iya
cmp_flip:
    cmp word [rbx + N_AUX], C_EQ
    jne .no
    ND rax, [rbx + N_B]
    cmp byte [rax + N_OP], O_CONST
    jne .no
    cmp dword [rax + N_LO], 0
    jne .no
    ND rax, [rbx + N_A]
    test byte [rax + N_FL], FL_FUSE
    jnz .no
    cmp dword [rax + N_LO], 0
    jne .no
    cmp dword [rax + N_HI], 1
    jne .no
    mov eax, 1
    test eax, eax
    ret
.no:
    xor eax, eax
    test eax, eax
    ret

; posisi sekarang (relatif ke awal kode) -> eax
o_pos:
    mov rax, [o_ptr]
    sub rax, [o_base]
    ret

; label baru -> eax
new_label:
    mov eax, [lab_new]
    inc dword [lab_new]
    ret

; pasang label ecx di sini
put_label:
    mov dword [fl_node], 0
    push rcx
    call o_pos
    mov [fl_lab], eax
    mov dword [fl_val], 0
    pop rcx
    mov rdx, [lab_tab]
    mov r8d, [o_pass]
    lea rdx, [rdx + rcx * 8]
    mov [rdx + r8 * 4], eax
    test r8d, r8d
    jnz .r
    add eax, [o_slack]
    mov [rdx], eax
.r:
    ret

; lompatan ke label ecx mau ditulis di sini. eax = jarak terjauh yang mungkin (dari posisi ini)
jump_dist:
    push rbx
    push rcx
    call o_pos
    pop rcx
    mov ebx, eax
    mov rdx, [jmp_tab]
    mov r8d, [jmp_n]
    inc dword [jmp_n]
    cmp dword [o_pass], 0
    jne .second
    add eax, [o_slack]
    mov [rdx + r8 * 4], eax
    mov eax, 0x7FFFFFFF
    pop rbx
    ret
.second:
    mov r9, [lab_tab]
    lea r9, [r9 + rcx * 8]
    mov eax, [r9 + 4]
    cmp eax, -1
    jne .back
    mov eax, [r9]
    sub eax, [rdx + r8 * 4]
    pop rbx
    ret
.back:
    ; udah kepasang di belakang: jaraknya pasti
    sub eax, ebx
    pop rbx
    ret

; catat tempat jarak yang harus diisi: ecx = label, edx = jenis (tergantung cpu)
add_fix:
    push rbx
    mov ebx, edx
    push rcx
    call o_pos
    pop rcx
    mov rdx, [fix_tab]
    mov r8d, [fix_n]
    inc dword [fix_n]
    lea rdx, [rdx + r8 * 8]
    mov [rdx], eax
    shl ecx, 4
    or ecx, ebx
    mov [rdx + 4], ecx
    pop rbx
    ret

; label buat pesan error: ecx = jenis (urutan fail_tab), edx = baris -> eax
stub_label:
    push rbx
    lea ebx, [rcx + rdx * 4]
    mov rdx, [stub_tab]
    mov ecx, [stub_n]
    ; yang barisnya sama kayak sebelumnya dipake bareng
    test ecx, ecx
    jz .new
    cmp [rdx + rcx * 8 - 4], ebx
    jne .new
    mov eax, [rdx + rcx * 8 - 8]
    pop rbx
    ret
.new:
    lea rdx, [rdx + rcx * 8]
    inc dword [stub_n]
    mov [rdx + 4], ebx
    push rdx
    call new_label
    pop rdx
    mov [rdx], eax
    pop rbx
    ret

; label buat jalur lambat node rbx (nyari huruf, atau nempel huruf) -> eax = labelnya, r13d = label baliknya
chr_label:
    call new_label
    mov r13d, eax
    call new_label
    mov ecx, [chr_n]
    inc dword [chr_n]
    shl ecx, 4
    add rcx, [chr_tab]
    mov [rcx], eax
    mov [rcx + 4], r13d
    mov rdx, rbx
    sub rdx, [ir]
    mov [rcx + 8], edx
    ret

; label buat cek index rbx -> eax. yang barisnya ada dua milih dulu di jalur lambatnya
chk_label:
    cmp word [rbx + N_AUX], 0
    jne .two
    mov ecx, 1
    mov edx, [rbx + N_D]
    jmp stub_label
.two:
    call chr_label
    push rax
    push rcx
    mov ecx, 1
    mov edx, [rbx + N_HI]
    call stub_label
    pop rcx
    mov [rcx + 4], eax
    pop rax
    ret

; ---- konstanta di register

; edx = angka -> eax = register yang isinya angka itu, -1 kalo ga ada
kr_find:
    mov dword [kr_what], 0
    jmp kr_look
; sama, tapi edx = alamat (relatif ke awal image)
kr_addr:
    mov dword [kr_what], KR_ADDR
    jmp kr_look
; register buat alamat elemen yang pangkalnya edx
kr_ptr:
    mov dword [kr_what], KR_PTR
kr_look:
    mov eax, -1
    cmp dword [kr_loop], 0
    je .r
    cmp dword [kr_use], 0
    je .note
    lea r8, [kr_tab]
    mov r9d, [kr_n]
.l:
    test r9d, r9d
    jz .r
    mov eax, [r8 + 12]
    sub eax, [kr_what]
    cmp eax, KR_ON
    mov eax, -1
    jne .n
    cmp [r8], edx
    je .hit
.n:
    add r8, 16
    dec r9d
    jmp .l
.hit:
    mov eax, [r8 + 4]
.r:
    ret
.note:
    push rcx
    mov ecx, [kr_loop]
    lea r8, [kr_rec]
    mov r9d, [kr_nrec]
.nl:
    test r9d, r9d
    jz .new
    cmp [r8], edx
    jne .nn
    mov eax, [r8 + 12]
    cmp eax, [kr_what]
    jne .nn
    cmp [r8 + 4], ecx
    je .old
.nn:
    add r8, 16
    dec r9d
    jmp .nl
.new:
    cmp dword [kr_nrec], KR_RECS
    jae .full
    inc dword [kr_nrec]
    mov [r8], edx
    mov [r8 + 4], ecx
    mov dword [r8 + 8], 0
    mov eax, [kr_what]
    mov [r8 + 12], eax
.old:
    inc dword [r8 + 8]
    mov eax, [r8 + 8]
    mov [kr_seen], eax
.full:
    mov eax, -1
    pop rcx
    ret

; loop rbx mau ditulis: angka yang jatahnya di sini diisi
FUNC kr_open
    sub rbx, [ir]
    mov [kr_loop], ebx
    cmp dword [kr_use], 0
    je .r
    lea rsi, [kr_tab]
    mov edi, [kr_n]
.l:
    test edi, edi
    jz .r
    cmp [rsi + 8], ebx
    jne .n
    or dword [rsi + 12], KR_ON
    test dword [rsi + 12], KR_PTR
    jnz .n
    mov ecx, [rsi + 4]
    mov edx, [rsi]
%ifdef CPU_ARM64
    test dword [rsi + 12], KR_ADDR
    jz .num
    call adr_to
    jmp .n
.num:
%endif
    call mov_ri
.n:
    add rsi, 16
    dec edi
    jmp .l
.r:
    ENDF

; loop ecx udah lewat
kr_close:
    lea r8, [kr_tab]
    mov r9d, [kr_n]
.l:
    test r9d, r9d
    jz .up
    cmp [r8 + 8], ecx
    jne .n
    and dword [r8 + 12], ~KR_ON
.n:
    add r8, 16
    dec r9d
    jmp .l
.up:
    ; balik ke loop luarnya
    add rcx, [ir]
    mov ecx, [rcx + N_RG]
.reg:
    xor eax, eax
    test ecx, ecx
    jz .set
    add rcx, [ir]
    mov eax, [rcx + RG_LOOP]
    mov ecx, [rcx + RG_PAR]
    test eax, eax
    jz .reg
.set:
    mov [kr_loop], eax
    ret

; node eax: hasil atau operandnya ada yang di memori? eax = 1 kalo ada
kr_mem:
    push rbx
    push rsi
    ND rbx, eax
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ARG
    jae .ops
    call .loc
    jnz .yes
.ops:
    movzx eax, byte [rbx + N_OP]
    call op_uses
    mov esi, eax
    test esi, 1
    jz .b
    mov eax, [rbx + N_A]
    call .one
    jnz .yes
.b:
    test esi, 2
    jz .c
    mov eax, [rbx + N_B]
    call .one
    jnz .yes
.c:
    test esi, 4
    jz .no
    mov eax, [rbx + N_C]
    call .one
    jnz .yes
.no:
    xor eax, eax
    jmp .r
.yes:
    mov eax, 1
.r:
    pop rsi
    pop rbx
    ret
; satu operand, yang nempel ke pemakainya dilihat isinya juga
.one:
    test eax, eax
    jz .o_r
    push rbx
    ND rbx, eax
    test byte [rbx + N_FL], FL_FUSE
    jz .o_loc
    call kr_mem
    jmp .o_t
.o_loc:
    call .loc
.o_t:
    pop rbx
    test eax, eax
.o_r:
    ret
; tempat node rbx -> eax = 1 kalo di memori
.loc:
    xor eax, eax
    test byte [rbx + N_FL], FL_FUSE
    jnz .l_t
    cmp byte [rbx + N_OP], O_CONST
    je .l_t
    cmp dword [rbx + N_LOC], LOC_STACK
    jb .l_t
    cmp dword [rbx + N_LOC], LOC_NONE
    je .l_t
    inc eax
.l_t:
    test eax, eax
    ret

; dari catatan putaran pertama: tiap loop, mulai dari yang paling luar, ngasih register nganggur ke
; angka yang paling sering dipake di dalemnya. yang udah kebagian di loop luarnya ga usah lagi
FUNC kr_pick
    mov ecx, N_SIZE + SG_SIZE
    call ir_bytes
    sub rax, [ir]
    mov ebx, eax                    ; node bohongan yang hidupnya sepanjang loop
    add rbx, [ir]
    add eax, N_SIZE
    mov [rbx + N_SEG], eax
    mov [kr_seg], eax
    mov esi, H_FIRST
.node:
    ND rdi, esi
    mov esi, [rdi + N_NEXT]
    cmp esi, H_LAST
    je .done
    ND rdi, esi
    cmp byte [rdi + N_OP], O_LOOP
    jne .node
    mov r12d, [rdi + N_POS]
    ND rax, [rdi + N_B]
    mov r13d, [rax + N_POS]
    ND rax, [kr_seg]
    lea ecx, [r12 * 4]
    mov [rax + SG_START], ecx
    lea ecx, [r13 * 4 + 3]
    mov [rax + SG_END], ecx
    mov dword [rax + SG_PREV], 0
.more:
    cmp dword [kr_n], KR_MAX
    jae .done
    ; angka yang bobotnya paling gede: r14d = bobot, r15d = angkanya
    xor r14d, r14d
    xor edi, edi
.cand:
    cmp edi, [kr_nrec]
    jae .best
    mov ecx, edi
    call .inside
    jz .cand_n
    mov edx, eax
    mov eax, [r8 + 12]
    mov [kr_what], eax
    call .weigh
    cmp eax, r14d
    jbe .cand_n
    mov r14d, eax
    mov r15d, edx
    mov eax, [kr_what]
    mov [kr_kind], eax
.cand_n:
    inc edi
    jmp .cand
.best:
    test r14d, r14d
    jz .node
    ; register yang ga kepake sama sekali di loop ini
    lea rdi, [reg_order]
.reg:
    movzx ecx, byte [rdi]
    cmp ecx, 0xFF
    je .node
    inc rdi
    cmp ecx, SCRATCH
    jne .try
    cmp dword [ra_tight], 0
    je .try
    ; register bantu boleh juga asal di loop ini ga ada nilai yang tempatnya di memori
    call .in_mem
    jnz .reg
    mov ecx, SCRATCH
.try:
    push rcx
    push rcx
    call ra_fits
    pop rcx
    pop rcx
    test eax, eax
    jz .reg
    mov eax, [kr_n]
    inc dword [kr_n]
    shl eax, 4
    lea rdx, [kr_tab]
    add rdx, rax
    mov [rdx], r15d
    mov [rdx + 4], ecx
    mov [rdx + 8], esi
    mov eax, [kr_kind]
    mov [rdx + 12], eax
    call ra_take
    jmp .more
.done:
    ENDF
; ada node di loop esi yang nyentuh nilai di memori? nz kalo ada
.in_mem:
    push rbx
    push rsi
    mov eax, esi
.im_l:
    ND rbx, eax
    mov esi, [rbx + N_NEXT]
    ND rbx, esi
    cmp [rbx + N_POS], r13d
    jae .im_no
    mov eax, esi
    call kr_mem
    test eax, eax
    mov eax, esi
    jz .im_l
    mov eax, 1
    jmp .im_r
.im_no:
    xor eax, eax
.im_r:
    pop rsi
    pop rbx
    test eax, eax
    ret
; catatan ecx ada di dalem loop r12d..r13d dan belum kebagian? nz kalo iya, eax = angkanya
.inside:
    shl ecx, 4
    lea r8, [kr_rec]
    add r8, rcx
    mov ecx, [r8 + 4]
    add rcx, [ir]
    mov ecx, [rcx + N_POS]
    cmp ecx, r12d
    jb .in_no
    cmp ecx, r13d
    jae .in_no
    lea r9, [kr_tab]
    mov eax, [kr_n]
.in_l:
    test eax, eax
    jz .in_yes
    mov edx, [r9]
    cmp edx, [r8]
    jne .in_n
    mov edx, [r9 + 12]
    cmp edx, [r8 + 12]
    jne .in_n
    ; loop pemiliknya ngelilingin loop catatan ini?
    mov edx, [r9 + 8]
    add rdx, [ir]
    cmp ecx, [rdx + N_POS]
    jb .in_n
    mov edx, [rdx + N_B]
    add rdx, [ir]
    cmp ecx, [rdx + N_POS]
    jb .in_no
.in_n:
    add r9, 16
    dec eax
    jmp .in_l
.in_yes:
    mov eax, [r8]
    mov ecx, 1
    test ecx, ecx
    ret
.in_no:
    xor ecx, ecx
    test ecx, ecx
    ret
; edx = angka -> eax = jumlah pemakaiannya di loop ini, loop yang lebih dalem dihitung 8x per tingkat
.weigh:
    push rbx
    push rdi
    push rdx
    mov ebx, edx
    mov dword [kr_sum], 0
    xor edi, edi
.we_l:
    cmp edi, [kr_nrec]
    jae .we_done
    mov ecx, edi
    shl ecx, 4
    lea r8, [kr_rec]
    add r8, rcx
    cmp [r8], ebx
    jne .we_n
    mov ecx, [r8 + 12]
    cmp ecx, [kr_what]
    jne .we_n
    mov ecx, edi
    call .inside
    jz .we_n
    mov ecx, [r8 + 4]
    call .depth
    mov edx, eax
    mov ecx, esi
    call .depth
    sub edx, eax
    cmp edx, 6
    jbe .we_ok
    mov edx, 6
.we_ok:
    lea ecx, [rdx + rdx * 2]
    mov eax, [r8 + 8]
    shl eax, cl
    add [kr_sum], eax
.we_n:
    inc edi
    jmp .we_l
.we_done:
    mov eax, [kr_sum]
    pop rdx
    pop rdi
    pop rbx
    ret
.depth:
    add rcx, [ir]
    mov ecx, [rcx + N_RG]
    add rcx, [ir]
    mov eax, [rcx + RG_DEP]
    ret

; tulis kode satu unit
FUNC emit_unit, 16
    mov eax, [ra_npos]
    mov [L(0)], eax
    lea ecx, [rax * 8 + 64]
    shl ecx, 2
    call ir_bytes
    mov [lab_tab], rax
    mov ecx, [L(0)]
    lea ecx, [rcx * 8 + 64]
    shl ecx, 1
    call ir_bytes
    mov [fix_tab], rax
    mov ecx, [L(0)]
    lea ecx, [rcx * 8 + 64]
    call ir_bytes
    mov [jmp_tab], rax
    mov ecx, [L(0)]
    lea ecx, [rcx * 8 + 64]
    call ir_bytes
    mov [stub_tab], rax
    mov ecx, [L(0)]
    lea ecx, [rcx * 8 + 64]
    shl ecx, 1
    call ir_bytes
    mov [xst_tab], rax
    mov ecx, [L(0)]
    lea ecx, [rcx * 8 + 64]
    shl ecx, 1
    call ir_bytes
    mov [chr_tab], rax
    mov ecx, [L(0)]
    lea ecx, [rcx * 8 + 64]
    call ir_bytes
    mov [mv_tab], rax
    mov rax, [o_ptr]
    mov [L(8)], rax
    mov dword [o_pass], 0
    mov dword [kr_use], 0
    mov dword [kr_nrec], 0
    mov dword [kr_n], 0
    cmp dword [u_calls], 0
    je .pass
    mov ecx, FPAR_MAX * N_SIZE
    call ir_bytes
    sub rax, [ir]
    mov [fa_node], eax
.pass:
    mov dword [kr_loop], 0
%ifdef CPU_ARM64
    call o_pos
    mov [fl_lab], eax
    mov dword [ea_n], 0
%endif
    mov dword [fl_node], 0
    mov dword [fl_val], 0
    mov dword [lab_new], 0
    mov dword [o_slack], 0
    mov dword [fix_n], 0
    mov dword [jmp_n], 0
    mov dword [stub_n], 0
    mov dword [chr_n], 0
    mov dword [xst_n], 0
    cmp dword [fu_id], 0
    je .open
    call fn_frame
    call c_enter
.open:
    mov esi, H_FIRST
.node:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .stubs
    mov rax, [o_ptr]
    cmp rax, [o_lim]
    jae too_large
    mov ecx, esi
    call emit_node
    mov esi, eax
    jmp .node
.stubs:
    mov eax, [stub_n]
    add eax, [chr_n]
    add eax, [xst_n]
    ; (fungsi udah balik ke pemanggilnya, ga bakal nyampe ke pesan errornya)
    cmp dword [fu_id], 0
    je .unit
    xor eax, eax
.unit:
    mov [stub_any], eax
    mov ecx, 1
    call c_end_unit
    ; jalur keluar loop yang jarang kena
    xor ebx, ebx
.xs:
    cmp ebx, [xst_n]
    jae .xs_done
    mov eax, ebx
    shl rax, 4
    add rax, [xst_tab]
    mov rsi, rax
    inc ebx
    mov ecx, [rsi]
    call put_label
    mov ecx, [rsi + 4]
    cmp dword [rsi + 12], 0
    jne .xs_node
    call gather
    call do_moves
    jmp .xs_jmp
.xs_node:
    cmp ecx, [rsi + 12]
    je .xs_jmp
    call emit_node
    ND rcx, eax
    mov ecx, [rcx + N_NEXT]
    jmp .xs_node
.xs_jmp:
    mov ecx, [rsi + 8]
    call c_jmp
    jmp .xs
.xs_done:
    ; huruf teks yang harus dicari
    xor edi, edi
.cs:
    cmp edi, [chr_n]
    jae .cs_done
    mov eax, edi
    shl eax, 4
    add rax, [chr_tab]
    mov rsi, rax
    inc edi
    mov ecx, [rsi]
    call put_label
    ND rbx, [rsi + 8]
    cmp byte [rbx + N_OP], O_STRADD
    je .cs_add
    cmp byte [rbx + N_OP], O_CHECK
    je .cs_check
    call c_chr_slow
    jmp .cs_back
.cs_check:
    ; barisnya tergantung cabang yang mana
    mov ecx, 1
    mov edx, [rbx + N_D]
    call stub_label
    mov r13d, eax
    mov ecx, [rbx + N_B]
    call c_cond
    mov ecx, r13d
    call c_jcc
    jmp .cs_back
.cs_add:
    call c_effect.add_slow
.cs_back:
    mov ecx, [rsi + 4]
    call c_jmp
    jmp .cs
.cs_done:
    ; pesan error di belakang unit
    xor ebx, ebx
.st:
    cmp ebx, [stub_n]
    jae .st_done
    mov rdx, [stub_tab]
    mov ecx, [rdx + rbx * 8]
    call put_label
    mov rdx, [stub_tab]
    mov ecx, [rdx + rbx * 8 + 4]
    mov edx, ecx
    shr edx, 2
    and ecx, 3
    call c_fail
    inc ebx
    jmp .st
.st_done:
    cmp dword [stub_any], 0
    je .no_stub
    mov ecx, 0
    call c_end_unit
.no_stub:
    cmp dword [o_pass], 0
    jne .fix
    cmp dword [kr_use], 0
    jne .sized
    mov dword [kr_use], 1
    cmp dword [kr_nrec], 0
    je .sized
    call kr_pick
    cmp dword [kr_n], 0
    je .sized
    ; ada yang pindah ke register: ukurannya berubah, ngukur sekali lagi
    mov rax, [L(8)]
    mov [o_ptr], rax
    jmp .pass
.sized:
    mov dword [o_pass], 1
    mov rax, [L(8)]
    mov [o_ptr], rax
    ; label putaran 2 belum ada yang kepasang
    mov rdx, [lab_tab]
    mov ecx, [lab_new]
.neg:
    test ecx, ecx
    jz .pass
    mov dword [rdx + 4], -1
    add rdx, 8
    dec ecx
    jmp .neg
.fix:
    xor ebx, ebx
.f:
    cmp ebx, [fix_n]
    jae .done
    mov rdx, [fix_tab]
    lea rdx, [rdx + rbx * 8]
    mov ecx, [rdx]
    mov edx, [rdx + 4]
    mov eax, edx
    and edx, 15
    shr eax, 4
    mov r8, [lab_tab]
    mov eax, [r8 + rax * 8 + 4]
    call c_patch
    inc ebx
    jmp .f
.done:
    ENDF

; ---- salinan phi

; kumpulin arg mulai node ecx -> mv_tab. balik eax = node pertama yang bukan arg
FUNC gather
    mov dword [mv_n], 0
    mov esi, ecx
.l:
    mov ebx, esi
    add rbx, [ir]
    cmp byte [rbx + N_OP], O_ARG
    jne .done
    mov edi, [rbx + N_A]
    mov edx, [rbx + N_B]
    ; phi yang nilainya udah di tempat yang sama ga usah disalin
    mov eax, edi
    add rax, [ir]
    mov ecx, edx
    add rcx, [ir]
    call same_place
    jz .next
    mov r8, [mv_tab]
    mov r9d, [mv_n]
    lea r8, [r8 + r9 * 8]
    mov [r8], edx
    mov [r8 + 4], edi
    inc dword [mv_n]
.next:
    mov esi, [rbx + N_NEXT]
    jmp .l
.done:
    mov eax, esi
    ENDF

; node rax sama rcx tempatnya sama? z kalo iya
same_place:
    cmp byte [rax + N_OP], O_CONST
    je .no
    mov r8d, [rax + N_LOC]
    cmp r8d, [rcx + N_LOC]
    jne .r
    cmp r8d, LOC_STACK
    je .stack
    ja .home
    cmp r8d, r8d
.r:
    ret
.home:
    test byte [rax + N_FL], FL_VEC
    jnz .same                       ; kotak simd yang sama
    mov r8d, [rax + N_C]
    cmp r8d, [rcx + N_C]
    ret
.same:
    cmp r8d, r8d
    ret
.stack:
    mov r8d, [rax + N_W]
    cmp r8d, [rcx + N_W]
    ret
.no:
    cmp rax, 0
    ret

; jalanin semua salinan di mv_tab seolah barengan
FUNC do_moves
.again:
    mov r12d, [mv_n]
    test r12d, r12d
    jz .r
    ; cari yang tujuannya ga dipake jadi asal salinan lain
    xor esi, esi
.pick:
    cmp esi, r12d
    jae .cycle
    mov rdi, [mv_tab]
    mov ebx, [rdi + rsi * 8]
    add rbx, [ir]
    xor r13d, r13d
.scan:
    cmp r13d, r12d
    jae .free
    cmp r13d, esi
    je .scan_n
    mov eax, [rdi + r13 * 8 + 4]
    add rax, [ir]
    mov rcx, rbx
    call same_place
    jz .busy
.scan_n:
    inc r13d
    jmp .scan
.busy:
    inc esi
    jmp .pick
.free:
    mov ecx, [rdi + rsi * 8]
    mov edx, [rdi + rsi * 8 + 4]
    call c_move
    jmp .drop
.cycle:
    ; semua saling nunggu: tuker isi tujuan pertama sama asalnya
    mov rdi, [mv_tab]
    mov ecx, [rdi]
    mov edx, [rdi + 4]
    call c_swap
    ; yang tadinya baca tujuan pertama sekarang isinya ada di asalnya, dan sebaliknya
    mov r14d, [rdi]
    mov r15d, [rdi + 4]
    mov esi, 1
.fix:
    cmp esi, r12d
    jae .fixed
    mov eax, [rdi + rsi * 8 + 4]
    mov ebx, eax
    add rax, [ir]
    mov ecx, r14d
    add rcx, [ir]
    call same_place
    jnz .fix_b
    mov [rdi + rsi * 8 + 4], r15d
    jmp .fix_n
.fix_b:
    mov eax, ebx
    add rax, [ir]
    mov ecx, r15d
    add rcx, [ir]
    call same_place
    jnz .fix_n
    mov [rdi + rsi * 8 + 4], r14d
.fix_n:
    ; kalo sekarang udah di tempatnya, ilangin nanti lewat pengecekan di bawah
    inc esi
    jmp .fix
.fixed:
    xor esi, esi
.drop:
    ; buang salinan ke-esi, sekalian yang udah beres sendiri
    dec dword [mv_n]
    mov r12d, [mv_n]
    mov rdi, [mv_tab]
    mov eax, [rdi + r12 * 8]
    mov [rdi + rsi * 8], eax
    mov eax, [rdi + r12 * 8 + 4]
    mov [rdi + rsi * 8 + 4], eax
    xor esi, esi
.clean:
    cmp esi, r12d
    jae .again
    mov eax, [rdi + rsi * 8 + 4]
    add rax, [ir]
    mov ecx, [rdi + rsi * 8]
    add rcx, [ir]
    call same_place
    jz .drop
    inc esi
    jmp .clean
.r:
    ENDF

; ---- alur

; sesudah node ecx (endif) tinggal ujung loop yang pendek? kalo iya ujungnya ditulis langsung di sini, jadi
; cabang yang ini ga usah lompat dulu, sama tebakan lompatannya kepisah per cabang. eax = 1 kalo jadi
FUNC tail_copy, 8
    mov [L(0)], ecx
    xor r12d, r12d
    mov esi, ecx
.look:
    ND rbx, esi
    mov esi, [rbx + N_NEXT]
.look_at:
    ND rbx, esi
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_PHI
    je .look
    cmp eax, O_PI
    je .look
    cmp eax, O_CONST
    je .look
    cmp eax, O_ENDIF
    je .look
    cmp eax, O_ELSE
    je .skip
    cmp eax, O_ARG
    je .count
    cmp eax, O_IF
    je .if
    cmp eax, O_ENDLOOP
    je .end
    cmp eax, O_SAR
    jbe .plain
    cmp eax, O_CMP
    jne .no
.plain:
    test byte [rbx + N_FL], FL_VEC
    jnz .no
    test byte [rbx + N_FL], FL_FUSE
    jnz .look
.count:
    inc r12d
    cmp r12d, 5
    jbe .look
.no:
    xor eax, eax
    jmp .r
.skip:
    mov esi, [rbx + N_B]
    jmp .look
.end:
    cmp word [rbx + N_AUX], 0
    jne .no
    jmp .go
    ; "if c: [salinan] keluar", [salinan], endloop
.if:
    cmp dword [rbx + N_A], 0
    je .no
    mov edi, [rbx + N_B]
    mov ecx, [rbx + N_NEXT]
    call .args
    cmp eax, O_BR
    jne .no
    mov r14d, [rcx + N_B]
    cmp [rcx + N_NEXT], edi
    jne .no
    ND rcx, edi
    ND rcx, [rcx + N_NEXT]
    cmp byte [rcx + N_OP], O_ENDIF
    jne .no
    mov ecx, [rcx + N_NEXT]
    call .args
    cmp eax, O_ENDLOOP
    jne .no
    cmp [rcx + N_B], r14d
    jne .no
.go:
    mov edi, esi                    ; if / endloop-nya
    mov esi, [L(0)]
.w:
    ND rbx, esi
    mov esi, [rbx + N_NEXT]
    ND rbx, esi
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ENDIF
    je .w
    cmp eax, O_ELSE
    jne .w_go
    mov esi, [rbx + N_B]
    jmp .w
.w_go:
    mov dword [tl_fall], 0
    mov ecx, esi
    call emit_node
    cmp esi, edi
    mov esi, eax
    jne .w
    cmp dword [tl_fall], 0
    je .yes
    ND rcx, r14d
    mov ecx, [rcx + N_W]
    call c_jmp
.yes:
    mov eax, 1
.r:
    ENDF
; lewatin salinan mulai node ecx -> rcx = node sesudahnya, eax = op-nya
.args:
    ND rcx, ecx
    movzx eax, byte [rcx + N_OP]
    cmp eax, O_ARG
    jne .a_r
    mov ecx, [rcx + N_NEXT]
    jmp .args
.a_r:
    ret

; node ecx ditulis -> eax = node terakhir yang udah ditulis (lanjutannya sesudah itu)
FUNC emit_node, 32
    mov esi, ecx
    mov ebx, ecx
    add rbx, [ir]
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ARG
    jb .value
    je .arg
    cmp eax, O_IF
    je .if
    cmp eax, O_ELSE
    je .else
    cmp eax, O_ENDIF
    je .endif
    cmp eax, O_LOOP
    je .loop
    cmp eax, O_ENDLOOP
    je .endloop
    cmp eax, O_EXIT
    je .exit
    cmp eax, O_BLOCK
    je .block
    cmp eax, O_ENDBLK
    je .endblk
    cmp eax, O_BR
    je .br
    mov rsi, rbx
    call c_effect
    jmp .self
.value:
    test byte [rbx + N_FL], FL_FUSE
    jnz .self
    cmp eax, O_PHI
    je .self
    mov rsi, rbx
    call c_value
.self:
    mov eax, ebx
    sub rbx, [ir]
    mov eax, ebx
    jmp .ret

.arg:
    ; salinan sebelum lompatan / label
    mov ecx, esi
    call gather
    mov esi, eax
    call do_moves
    mov eax, esi
    add rax, [ir]
    mov eax, [rax + N_PREV]
    jmp .ret

.br:
    ; ujung frame tujuannya: labelnya disimpen di marker penutup
    ; kalo tujuannya emang persis di belakang sini ga usah lompat
    mov eax, [rbx + N_B]
    add rax, [ir]
    mov edx, [rax + N_B]
    cmp dword [rbx + N_C], 0
    je .br_look
    ; langsung ke cabang if di belakang block-nya
    cmp dword [rbx + N_C], 2
    je .br_far
    mov ecx, edx
    add rcx, [ir]
    cmp dword [rcx + N_C], 2
    je .br_far
.br_look:
    mov ecx, [rbx + N_NEXT]
.br_near:
    cmp ecx, edx
    je .self
    add rcx, [ir]
    movzx eax, byte [rcx + N_OP]
    movzx r8d, word [rcx + N_AUX]
    mov ecx, [rcx + N_NEXT]
    cmp eax, O_ENDBLK
    je .br_near
    cmp eax, O_ENDIF
    je .br_near
    cmp eax, O_ENDLOOP
    jne .br_far
    ; loop yang ga pernah muter balik: ujungnya ga ada isinya
    test r8d, r8d
    jnz .br_near
.br_far:
    mov rcx, rbx
    call .br_target
    call c_jmp
    jmp .self
; rcx = br -> ecx = label
.br_target:
    mov edx, [rcx + N_C]
    mov ecx, [rcx + N_B]
    add rcx, [ir]
    cmp edx, 2
    jne .br_end
    mov ecx, [rcx + N_C]
    add rcx, [ir]
    mov ecx, [rcx + N_HI]
    ret
.br_end:
    mov ecx, [rcx + N_W]
    ret

.block:
    call new_label
    mov [rbx + N_W], eax
    cmp dword [rbx + N_C], 0
    je .self
    ; label cabang salah if-nya disiapin dari sini
    call new_label
    mov ecx, [rbx + N_C]
    add rcx, [ir]
    mov [rcx + N_HI], eax
    jmp .self
.endblk:
    cmp dword [rbx + N_C], 2
    jne .label_c
    mov ecx, [rbx + N_B]
    add rcx, [ir]
    mov ecx, [rcx + N_C]
    add rcx, [ir]
    mov ecx, [rcx + N_HI]
    call c_jmp
    jmp .label_c
.exit:
    mov ecx, [rbx + N_B]
    call kr_close
.label_c:
    ; penutup: labelnya ada di pembukanya
    mov ecx, [rbx + N_B]
    add rcx, [ir]
    mov ecx, [rcx + N_W]
    call put_label
    jmp .self

.loop:
    call kr_open
    call new_label
    mov [rbx + N_W], eax            ; label keluar
    call new_label
    mov [rbx + N_LO], eax           ; label atas
    call .latch
    mov [rbx + N_HI], eax
    test eax, eax
    jnz .loop_top
    ; ga pernah muter balik: ga usah diratain
    mov eax, [rbx + N_B]
    add rax, [ir]
    mov eax, [rax + N_PREV]
    add rax, [ir]
    cmp byte [rax + N_OP], O_ENDLOOP
    jne .loop_go
    cmp word [rax + N_AUX], 0
    jne .loop_put
.loop_go:
    mov ecx, esi
    call c_align
.loop_put:
    mov ecx, [rbx + N_LO]
    call put_label
    jmp .self
.loop_top:
    ; salinan ujung putaran ditaruh di atas dan dilewatin pas masuk pertama, jadi tiap putaran
    ; cukup satu lompatan
    call new_label
    mov edi, eax
    mov ecx, eax
    call c_jmp
    mov ecx, esi
    call c_align
    mov ecx, [rbx + N_LO]
    call put_label
    call do_moves
    mov ecx, edi
    call put_label
    jmp .self

; loop rbx (nomor esi) ujungnya "if c: keluar" terus ada salinan? eax = 1, salinannya di mv_tab
.latch:
    mov edx, [rbx + N_B]            ; exit, endloop-nya persis sebelum itu
    add rdx, [ir]
    mov edx, [rdx + N_PREV]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_ENDLOOP
    jne .l_no
    cmp word [rdx + N_AUX], 0
    jne .l_no
    mov ecx, [rdx + N_PREV]
.l_arg:
    mov eax, ecx
    add rcx, [ir]
    mov r8d, [rcx + N_PREV]
    cmp byte [rcx + N_OP], O_ARG
    jne .l_end
    mov ecx, r8d
    jmp .l_arg
.l_end:
    cmp byte [rcx + N_OP], O_ENDIF
    jne .l_no
    mov eax, [rcx + N_NEXT]         ; salinan pertama
    mov ecx, r8d
    add rcx, [ir]
    cmp byte [rcx + N_OP], O_ELSE
    jne .l_no
    mov edx, [rcx + N_PREV]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_BR
    jne .l_no
    cmp [rdx + N_B], esi
    jne .l_no
.l_if:
    mov edx, [rdx + N_PREV]
    add rdx, [ir]
    cmp byte [rdx + N_OP], O_ARG
    je .l_if
    cmp byte [rdx + N_OP], O_IF
    jne .l_no
    cmp dword [rdx + N_A], 0
    je .l_no
    cmp [rdx + N_B], r8d
    jne .l_no
    mov ecx, eax
    call gather
    xor eax, eax
    cmp dword [mv_n], 0
    je .l_r
    inc eax
    ret
.l_no:
    xor eax, eax
.l_r:
    ret
.endloop:
    cmp word [rbx + N_AUX], 0
    jne .self
    mov ecx, [rbx + N_B]
    add rcx, [ir]
    mov ecx, [rcx + N_LO]
    call c_jmp
    jmp .self

.if_open:
    ND rax, [rbx + N_B]
    mov dword [rax + N_LO], 0
    ; yang nyampe sini pasti cabang benar, yang lain udah lompat duluan (ra_thread)
    mov eax, [rbx + N_HI]
    mov [rbx + N_W], eax
    call new_label
    mov [rbx + N_LO], eax
    jmp .if_in
.if:
    cmp dword [rbx + N_A], 0
    je .if_open
    ; pola: if c: [salinan] keluar. langsung lompat bersyarat
    mov ecx, [rbx + N_NEXT]
    call gather
    mov r12d, eax                   ; node sesudah salinan
    mov r13d, eax
    add r13, [ir]
    cmp byte [r13 + N_OP], O_BR
    jne .if_plain
    mov edi, [rbx + N_B]
    cmp [r13 + N_NEXT], edi
    jne .if_plain
    mov r14d, edi                   ; else harus kosong juga
    add r14, [ir]
    mov r14d, [r14 + N_NEXT]
    mov r15d, r14d
    add r15, [ir]
    cmp byte [r15 + N_OP], O_ENDIF
    jne .if_plain
    ; r13 = br, r14d = endif
    mov rcx, r13
    call .br_target
    mov [L(0)], ecx                 ; label tujuan
    ; buntut loop? endif langsung disusul [salinan] endloop
    mov ecx, [r15 + N_NEXT]
    mov edi, ecx
.tail_find:
    mov eax, edi
    add rax, [ir]
    cmp byte [rax + N_OP], O_ARG
    jne .tail_found
    mov edi, [rax + N_NEXT]
    jmp .tail_find
.tail_found:
    cmp byte [rax + N_OP], O_ENDLOOP
    jne .exit_plain
    mov edx, [rax + N_B]
    cmp edx, [r13 + N_B]
    jne .exit_plain
    mov [L(4)], ecx
    ; kondisinya dihitung duluan, salinan ga ngerusak flag
    mov eax, [mv_n]
    mov [L(12)], eax
    mov ecx, [L(4)]
    call gather
    mov ecx, [rbx + N_B]            ; else
    mov edx, [r13 + N_B]
    add rdx, [ir]
    mov edx, [rdx + N_LO]
    mov [L(16)], edx                ; label atas
    mov eax, [r13 + N_B]
    add rax, [ir]
    cmp dword [rax + N_HI], 0
    jne .tail_top                   ; salinannya udah di atas
    cmp dword [mv_n], 0
    jne .tail_moves
.tail_top:
    mov ecx, edx
    xor r8d, r8d
    call .branch
    jmp .tail_exit
.tail_moves:
    ; jcc keluar; salinan; jmp atas; keluar:
    cmp dword [L(12)], 0
    jne .tail_both
    mov ecx, [L(0)]
    mov r8d, 1
    call .branch
    call do_moves
    mov ecx, [L(16)]
    call c_jmp
    jmp .tail_done
.tail_both:
    call new_label
    mov [L(20)], eax
    mov ecx, eax
    mov r8d, 1
    call .branch
    call do_moves
    mov ecx, [L(16)]
    call c_jmp
    mov ecx, [L(20)]
    call put_label
.tail_exit:
    mov dword [tl_fall], 1
    mov ecx, [rbx + N_NEXT]
    call gather
    call do_moves
    ; label keluar pasti persis di belakang sini
.tail_done:
    mov eax, edi
    jmp .ret
.exit_plain:
    cmp dword [mv_n], 0
    jne .exit_moves
    mov ecx, [L(0)]
    mov r8d, 1
    call .branch
    mov eax, r14d
    jmp .ret
.exit_moves:
    ; di dalem loop: salinannya ditaruh jauh, badan loopnya jadi lurus
    mov ecx, [rbx + N_RG]
    add rcx, [ir]
    cmp dword [rcx + RG_DEP], 0
    je .exit_near
    call new_label
    mov ecx, eax
    mov eax, [xst_n]
    inc dword [xst_n]
    shl rax, 4
    add rax, [xst_tab]
    mov [rax], ecx
    mov edx, [rbx + N_NEXT]
    mov [rax + 4], edx
    mov edx, [L(0)]
    mov [rax + 8], edx
    mov dword [rax + 12], 0
    mov r8d, 1
    call .branch
    mov eax, r14d
    jmp .ret
.exit_near:
    call new_label
    mov [L(20)], eax
    mov ecx, eax
    xor r8d, r8d
    call .branch
    call do_moves
    mov ecx, [L(0)]
    call c_jmp
    mov ecx, [L(20)]
    call put_label
    mov eax, r14d
    jmp .ret

.if_plain:
    call new_label
    mov [rbx + N_W], eax            ; label else
    call new_label
    mov [rbx + N_LO], eax           ; label endif
    ; cabang benar kosong total: langsung lompat ke ujung
    cmp r12d, [rbx + N_B]
    jne .if_then
    cmp dword [mv_n], 0
    jne .if_then
    mov ecx, [rbx + N_LO]
    mov r8d, 1
    call .branch
    mov ecx, [rbx + N_W]
    call put_label
    mov eax, [rbx + N_B]
    ; tandain else ga butuh lompatan
    add rax, [ir]
    mov dword [rax + N_W], 0
    mov ecx, [rax + N_B]
    add rcx, [ir]
    mov edx, [rbx + N_LO]
    mov [rcx + N_W], edx
    mov eax, [rbx + N_B]
    jmp .ret
.if_then:
    mov ecx, [rbx + N_W]
    xor r8d, r8d
    call .branch
    call .far_else
.if_in:
    ; else sama endif perlu tau labelnya
    mov eax, [rbx + N_B]
    add rax, [ir]
    mov ecx, [rbx + N_W]
    inc ecx
    mov [rax + N_W], ecx
    mov ecx, [rax + N_B]
    add rcx, [ir]
    mov edx, [rbx + N_LO]
    mov [rcx + N_W], edx
    mov eax, esi
    jmp .ret

.else:
    cmp dword [rbx + N_W], 0
    je .self
    cmp dword [rbx + N_LO], 0
    je .else_here
    ; ditulis belakangan, di luar loopnya
    mov eax, [xst_n]
    inc dword [xst_n]
    shl rax, 4
    add rax, [xst_tab]
    mov ecx, [rbx + N_W]
    dec ecx
    mov [rax], ecx
    mov ecx, [rbx + N_NEXT]
    mov [rax + 4], ecx
    mov ecx, [rbx + N_B]
    mov [rax + 12], ecx
    ND rcx, ecx
    mov edx, [rcx + N_W]
    mov [rax + 8], edx
    mov eax, [rcx + N_PREV]
    jmp .ret
.else_here:
    ; cabang else kosong (ga ada salinan)? ga usah lompat
    mov ecx, [rbx + N_NEXT]
    call gather
    cmp eax, [rbx + N_B]
    jne .else_jump
    cmp dword [mv_n], 0
    je .else_label
.else_jump:
    ; cabang benar yang udah keluar sendiri ga nyampe sini
    mov eax, [rbx + N_PREV]
    add rax, [ir]
    cmp byte [rax + N_OP], O_BR
    je .else_label
    mov ecx, [rbx + N_B]
    call tail_copy
    test eax, eax
    jnz .else_label
    mov ecx, [rbx + N_B]
    call jump_end
    mov ecx, eax
    call c_jmp
.else_label:
    mov ecx, [rbx + N_W]
    dec ecx
    call put_label
    jmp .self
.endif:
    mov ecx, [rbx + N_W]
    call put_label
    jmp .self
.ret:
    ENDF
; cabang salah if rbx hampir ga pernah kejalan, isinya cuma beberapa hitungan, dan lagi di dalam loop? ditandain di else-nya
; (N_LO), biar badan loopnya lurus
.far_else:
    ND rdx, [rbx + N_B]
    mov dword [rdx + N_LO], 0
    cmp word [rbx + N_AUX], IFH_YES
    jne .fe_r
    ND rcx, [rbx + N_RG]
    cmp dword [rcx + RG_DEP], 0
    je .fe_r
    ND rcx, [rdx + N_PREV]
    cmp byte [rcx + N_OP], O_BR
    je .fe_r
    mov r8d, 8
    mov ecx, [rdx + N_NEXT]
.fe_l:
    cmp ecx, [rdx + N_B]
    je .fe_yes
    ND rcx, ecx
    movzx eax, byte [rcx + N_OP]
    mov ecx, [rcx + N_NEXT]
    cmp eax, O_ARG
    je .fe_n
    cmp eax, O_LOAD
    ja .fe_r
    cmp eax, O_DIV
    je .fe_r
    cmp eax, O_MOD
    je .fe_r
.fe_n:
    dec r8d
    jnz .fe_l
.fe_r:
    ret
.fe_yes:
    mov dword [rdx + N_LO], 1
    ret
; lompat ke label ecx kalo kondisi if rbx benar (r8d = 1) / salah (0)
.branch:
    mov edx, [rbx + N_A]
    jmp c_branch

; lompatan ke endif ecx -> eax = label. kalo di sana cuma ada lompatan lagi, langsung ke tujuan akhirnya
FUNC jump_end
    mov ebx, ecx
.l:
    add rbx, [ir]
    mov edi, [rbx + N_W]
.next:
    mov ecx, [rbx + N_NEXT]
    call gather
    cmp dword [mv_n], 0
    jne .r
    mov ebx, eax
    add rbx, [ir]
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ENDIF
    je .next
    cmp eax, O_ELSE
    jne .r
    mov ebx, [rbx + N_B]
    jmp .l
.r:
    mov eax, edi
    ENDF

; lompat ke label ecx kalo kondisi edx benar (r8d = 1) / salah (0)
FUNC c_branch
    mov esi, ecx
    mov edi, edx
    mov r12d, r8d
    mov ebx, edi
.look:
    add rbx, [ir]
    movzx r13d, byte [rbx + N_OP]
    test byte [rbx + N_FL], FL_FUSE
    jz .plain
    cmp r13d, O_CMP
    je .cmp
    cmp r13d, O_AND
    je .gate
    cmp r13d, O_OR
    jne .plain
.gate:
    cmp word [rbx + N_AUX], CH_MARK
    jne .plain
    ; and: satu aja salah udah pasti salah. or: satu aja benar udah pasti benar
    sub r13d, O_AND
    cmp r12d, r13d
    jne .all
    mov r14d, esi
    call .first
    call .last
    jmp .r
    ; harus sampai yang terakhir. yang gagal di tengah nyambung ke instruksi sesudahnya
.all:
    call new_label
    mov r14d, eax
    call .first
    call .last
    mov ecx, r14d
    call put_label
    jmp .r
.first:
    mov ecx, r14d
    mov edx, [rbx + N_A]
    mov r8d, r13d
    jmp c_branch
.last:
    mov ecx, esi
    mov edx, [rbx + N_B]
    mov r8d, r12d
    jmp c_branch
.cmp:
    ; (rantai) == 0
    cmp word [rbx + N_AUX], C_NE
    ja .plain
    mov ecx, [rbx + N_A]
    add rcx, [ir]
    cmp word [rcx + N_AUX], CH_MARK
    jne .plain
    test byte [rcx + N_FL], FL_FUSE
    jz .plain
    cmp byte [rcx + N_OP], O_AND
    je .under
    cmp byte [rcx + N_OP], O_OR
    jne .plain
.under:
    movzx eax, word [rbx + N_AUX]
    xor eax, 1
    xor r12d, eax
    mov ebx, [rbx + N_A]
    mov edi, ebx
    jmp .look
.plain:
    mov ecx, edi
    call c_cond
    xor eax, 1
    xor eax, r12d
    mov ecx, esi
    call c_jcc
.r:
    ENDF

; ---- bagi

; angka ajaib buat bagi edi (bertanda): eax = pengali, edx = geseran
FUNC magic, 16
    mov eax, edi
    test eax, eax
    jns .abs
    neg eax
.abs:
    mov r12d, eax                   ; |d|
    mov eax, edi
    shr eax, 31
    add eax, 0x80000000
    mov ebx, eax                    ; t
    xor edx, edx
    div r12d
    mov eax, ebx
    dec eax
    sub eax, edx
    mov r13d, eax                   ; anc
    mov esi, 31
    mov eax, 0x80000000
    xor edx, edx
    div r13d
    mov r14d, eax                   ; q1
    mov r15d, edx                   ; r1
    mov eax, 0x80000000
    xor edx, edx
    div r12d
    mov ebx, eax                    ; q2
    mov ecx, edx                    ; r2
.l:
    inc esi
    shl r14d, 1
    shl r15d, 1
    cmp r15d, r13d
    jb .1
    inc r14d
    sub r15d, r13d
.1:
    shl ebx, 1
    shl ecx, 1
    cmp ecx, r12d
    jb .2
    inc ebx
    sub ecx, r12d
.2:
    mov eax, r12d
    sub eax, ecx
    cmp r14d, eax
    jb .l
    jne .out
    test r15d, r15d
    jz .l
.out:
    lea eax, [rbx + 1]
    test edi, edi
    jns .pos
    neg eax
.pos:
    lea edx, [rsi - 32]
    ENDF
