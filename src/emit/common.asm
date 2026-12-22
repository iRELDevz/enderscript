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
xst_tab  resq 1         ; jalur keluar loop: label, node salinan pertama, label tujuan
xst_n    resd 1
stub_any resd 1
mv_tab   resq 1         ; salinan bersamaan: tujuan, asal
mv_n     resd 1
tl_fall  resd 1         ; ujung loop yang barusan ditulis masih nyambung ke kode sesudahnya
e_line   resd 1
CODE

; ecx = variabel array -> eax = byte per elemen
el_size:
    mov rax, [av_sz]
    mov eax, [rax + rcx * 4]
    ret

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

; label buat pesan error: ecx = jenis (0 bagi nol, 1 index), edx = baris -> eax
stub_label:
    push rbx
    lea ebx, [rcx + rdx * 2]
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
    call ir_bytes
    mov [mv_tab], rax
    mov rax, [o_ptr]
    mov [L(8)], rax
    mov dword [o_pass], 0
.pass:
    mov dword [fl_node], 0
    mov dword [fl_val], 0
    mov dword [lab_new], 0
    mov dword [o_slack], 0
    mov dword [fix_n], 0
    mov dword [jmp_n], 0
    mov dword [stub_n], 0
    mov dword [xst_n], 0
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
    add eax, [xst_n]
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
    call gather
    call do_moves
    mov ecx, [rsi + 8]
    call c_jmp
    jmp .xs
.xs_done:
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
    shr edx, 1
    and ecx, 1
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
    mov r8d, [rax + N_C]
    cmp r8d, [rcx + N_C]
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
    je .label_c
    cmp eax, O_BLOCK
    je .block
    cmp eax, O_ENDBLK
    je .label_c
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
    mov ecx, [rbx + N_NEXT]
.br_near:
    cmp ecx, edx
    je .self
    add rcx, [ir]
    movzx eax, byte [rcx + N_OP]
    mov ecx, [rcx + N_NEXT]
    cmp eax, O_ENDBLK
    je .br_near
    cmp eax, O_ENDIF
    je .br_near
    call .br_target
    call c_jmp
    jmp .self
; rbx = br -> ecx = label
.br_target:
    mov ecx, [rbx + N_B]
    add rcx, [ir]
    mov ecx, [rcx + N_W]
    ret

.block:
    call new_label
    mov [rbx + N_W], eax
    jmp .self
.label_c:
    ; penutup: labelnya ada di pembukanya
    mov ecx, [rbx + N_B]
    add rcx, [ir]
    mov ecx, [rcx + N_W]
    call put_label
    jmp .self

.loop:
    call new_label
    mov [rbx + N_W], eax            ; label keluar
    call new_label
    mov [rbx + N_LO], eax           ; label atas
    call .latch
    mov [rbx + N_HI], eax
    test eax, eax
    jnz .loop_top
    mov ecx, esi
    call c_align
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

.if:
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
    mov ecx, [r13 + N_B]
    add rcx, [ir]
    mov ecx, [rcx + N_W]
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
    mov ecx, [rbx + N_A]
    call c_cond
    mov [L(8)], eax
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
    mov eax, [L(8)]
    xor eax, 1
    call c_jcc
    jmp .tail_exit
.tail_moves:
    ; jcc keluar; salinan; jmp atas; keluar:
    cmp dword [L(12)], 0
    jne .tail_both
    mov ecx, [L(0)]
    mov eax, [L(8)]
    call c_jcc
    call do_moves
    mov ecx, [L(16)]
    call c_jmp
    jmp .tail_done
.tail_both:
    call new_label
    mov [L(20)], eax
    mov ecx, eax
    mov eax, [L(8)]
    call c_jcc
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
    mov ecx, [rbx + N_A]
    call c_cond
    mov ecx, [L(0)]
    cmp dword [mv_n], 0
    jne .exit_moves
    call c_jcc
    mov eax, r14d
    jmp .ret
.exit_moves:
    ; di dalem loop: salinannya ditaruh jauh, badan loopnya jadi lurus
    mov ecx, [rbx + N_RG]
    add rcx, [ir]
    cmp dword [rcx + RG_DEP], 0
    je .exit_near
    mov edi, eax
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
    mov eax, edi
    call c_jcc
    mov eax, r14d
    jmp .ret
.exit_near:
    xor eax, 1
    mov edi, eax
    call new_label
    mov [L(20)], eax
    mov ecx, eax
    mov eax, edi
    call c_jcc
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
    mov ecx, [rbx + N_A]
    call c_cond
    cmp r12d, [rbx + N_B]
    jne .if_then
    cmp dword [mv_n], 0
    jne .if_then
    mov ecx, [rbx + N_LO]
    call c_jcc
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
    xor eax, 1
    mov ecx, [rbx + N_W]
    call c_jcc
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
    add rcx, [ir]
    mov ecx, [rcx + N_W]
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
