; dari statement ke IR. variabel int/bool jadi nilai ssa, teks sama array tetep di memori

BSS
cf_stack resq 1
cf_top   resq 1         ; frame paling atas
cur      resq 1         ; per variabel: nilai sekarang (0 = belum dibaca di unit ini)
v_lo     resq 1         ; per variabel: jangkauan pas unit mulai
v_hi     resq 1
v_mark   resq 1
v_touch  resq 1         ; daftar variabel yang dibaca / diisi unit ini
n_touch  resd 1
stamp    resd 1
bl_line  resd 1
bl_stmt  resd 1         ; nomor statement loop yang lagi dibangun
av_range resq 1
tmp_str  resd 1         ; tempat teks sementara yang lagi kepake
tmp_max  resd 1
bs_part  resd 1                 ; teksnya baru sepotong dari sambungan, sisanya masih mau dibaca
bj_slots resd 1         ; yang diisi fungsi di kondisi if yang lagi dibangun
bj_n     resd 1
CODE

; ---- lompatan dan penggabungan nilai

; rcx = frame, edx = marker lompatannya -> rax = tempat nilai tiap slot
edge_new:
    push rbx
    push rsi
    push rdi
    mov rbx, rcx
    mov esi, edx
    mov ecx, [rbx + CF_N]
    lea ecx, [ecx * 4 + EG_VALS]
    call ir_bytes
    mov [rax + EG_JUMP], esi
    mov rdi, rax
    sub rdi, [ir]
    mov ecx, [rbx + CF_ETAIL]
    test ecx, ecx
    jz .first
    add rcx, [ir]
    mov [rcx + EG_NEXT], edi
    jmp .set
.first:
    mov [rbx + CF_EDGE], edi
.set:
    mov [rbx + CF_ETAIL], edi
    add rax, EG_VALS
    pop rdi
    pop rsi
    pop rbx
    ret

; ecx = nilai, edx = phi, r8d = marker lompatan. nambah satu arg ke phi
arg_new:
    push rbx
    push rsi
    push rdi
    push qword [ins_at]
    mov ebx, ecx
    mov esi, edx
    mov [ins_at], r8d
    mov edi, r8d
    mov ecx, O_ARG
    call nd_raw
    mov ecx, edi
    add rcx, [ir]
    mov ecx, [rcx + N_RG]
    mov [rax + N_RG], ecx
    mov [rax + N_A], ebx
    mov [rax + N_B], esi
    call nd_link
    ; sambung ke ujung daftar arg
    add rsi, [ir]
    lea rsi, [rsi + N_A]
.l:
    mov ecx, [rsi]
    test ecx, ecx
    jz .end
    add rcx, [ir]
    lea rsi, [rcx + N_C]
    jmp .l
.end:
    mov [rsi], edx
    pop rcx
    mov [ins_at], ecx
    pop rdi
    pop rsi
    pop rbx
    ret

; eax = nilai. nz kalo masih kelihatan dari region sekarang
visible:
    mov ecx, eax
    add rcx, [ir]
    mov ecx, [rcx + N_RG]
    add rcx, [ir]
    cmp byte [rcx + RG_OPEN], 0
    ret

; ecx = node -> ecx = FL_FLT kalo isinya pecahan (yang udah jadi simd juga), 0 kalo int. rax tetep
flt_flag:
    push rax
    add rcx, [ir]
    movzx eax, byte [rcx + N_FL]
    xor ecx, ecx
    and eax, FL_FLT | FL_PD
    cmp eax, FL_PD
    je .yes
    and eax, FL_FLT
    cmp eax, FL_FLT
    jne .r
.yes:
    mov ecx, FL_FLT
.r:
    pop rax
    ret

; rcx = frame, edx = marker penutup. gabungin semua lompatan -> rax = daftar nilai per slot
FUNC cf_merge, 16
    mov rbx, rcx
    mov r14d, edx
    mov dword [dead], 0
    cmp dword [rbx + CF_EDGE], 0
    jne .alive
    mov dword [dead], 1
.alive:
    mov ecx, [rbx + CF_N]
    lea ecx, [ecx * 4 + 4]
    call ir_bytes
    mov [L(0)], rax
    xor r12d, r12d
.slot:
    cmp r12d, [rbx + CF_N]
    jae .done
    mov esi, [rbx + CF_EDGE]
    test esi, esi
    jz .done
    add rsi, [ir]
    mov r13d, [rsi + r12 * 4 + EG_VALS]
    test r13d, r13d
    jz .put
    mov eax, r13d
    call strip
    mov edi, eax
    xor r15d, r15d
.same:
    mov esi, [rsi + EG_NEXT]
    test esi, esi
    jz .same_end
    add rsi, [ir]
    mov eax, [rsi + r12 * 4 + EG_VALS]
    cmp eax, r13d
    je .same
    mov r15d, 1
    call strip
    cmp eax, edi
    je .same
    jmp .phi
.same_end:
    test r15d, r15d
    jnz .base
    mov eax, r13d
    call visible
    jnz .put
.base:
    mov r13d, edi
    mov eax, edi
    call visible
    jnz .put
.phi:
    mov ecx, O_PHI
    call nd_new
    mov r13d, edx
    mov [rax + N_B], r14d
    mov [rax + N_D], r12d
    mov ecx, edi
    call flt_flag
    mov [rax + N_FL], cl
    mov dword [rax + N_LO], INT_MAX
    mov dword [rax + N_HI], INT_MIN
    mov esi, [rbx + CF_EDGE]
.arg:
    add rsi, [ir]
    mov ecx, [rsi + r12 * 4 + EG_VALS]
    mov edi, ecx
    mov edx, r13d
    mov r8d, [rsi + EG_JUMP]
    call arg_new
    add rdi, [ir]
    mov ecx, r13d
    add rcx, [ir]
    mov eax, [rdi + N_LO]
    cmp eax, [rcx + N_LO]
    jge .a1
    mov [rcx + N_LO], eax
.a1:
    mov eax, [rdi + N_HI]
    cmp eax, [rcx + N_HI]
    jle .a2
    mov [rcx + N_HI], eax
.a2:
    mov esi, [rsi + EG_NEXT]
    test esi, esi
    jnz .arg
.put:
    mov rax, [L(0)]
    mov [rax + r12 * 4], r13d
    inc r12d
    jmp .slot
.done:
    ; keluar loop abis 'h = a': isinya sama kayak a, jadi phi-nya dianggep punya a
    cmp dword [rbx + CF_EDGE], 0
    je .r
    ND rax, r14d
    cmp byte [rax + N_OP], O_EXIT
    jne .r
    mov eax, [rax + N_B]
    mov [L(8)], eax
.twin:
    test r12d, r12d
    jz .r
    dec r12d
    mov ecx, r12d
    call .own_phi
    jne .twin
    cmp [rcx + N_D], r12d
    jne .twin
    mov ecx, r12d
    call .only
    test edi, edi
    jz .twin
    ND rcx, edi
    cmp byte [rcx + N_OP], O_PHI
    jne .twin
    mov eax, [L(8)]
    cmp [rcx + N_B], eax
    jne .twin
    mov r13d, [rcx + N_D]           ; slotnya a
    cmp r13d, r12d
    je .twin
    cmp r13d, [rbx + CF_N]
    jae .twin
    mov [L(12)], edi
    ; a sendiri udah punya?
    xor r15d, r15d
.tw_l:
    mov ecx, r15d
    call .own_phi
    jne .tw_n
    cmp [rcx + N_D], r13d
    je .tw_have
.tw_n:
    inc r15d
    cmp r15d, [rbx + CF_N]
    jb .tw_l
    mov rax, [L(0)]
    cmp dword [rax + r13 * 4], 0
    jne .twin
    mov ecx, [rax + r12 * 4]
    ND rcx, ecx
    mov [rcx + N_D], r13d
    jmp .twin
.tw_have:
    mov ecx, r15d
    call .only
    cmp edi, [L(12)]
    jne .twin
    mov rax, [L(0)]
    mov ecx, [rax + r15 * 4]
    mov [rax + r12 * 4], ecx
    jmp .twin
.r:
    mov rax, [L(0)]
    ENDF
; hasil slot ecx itu phi yang baru dibikin di sini? z kalo iya, rcx = phi-nya
.own_phi:
    mov rax, [L(0) + 8]
    ND rcx, [rax + rcx * 4]
    cmp byte [rcx + N_OP], O_PHI
    jne .own_r
    cmp [rcx + N_B], r14d
.own_r:
    ret
; slot ecx isinya cuma satu nilai dari semua lompatan? edi = nilainya, 0 = bukan
.only:
    xor edi, edi
    ND rsi, [rbx + CF_EDGE]
    mov r8d, ecx
.on_l:
    mov eax, [rsi + r8 * 4 + EG_VALS]
    test eax, eax
    jz .on_no
    push r8
    call strip
    pop r8
    test edi, edi
    jz .on_first
    cmp eax, edi
    jne .on_no
.on_first:
    mov edi, eax
    mov esi, [rsi + EG_NEXT]
    test esi, esi
    jz .on_r
    add rsi, [ir]
    jmp .on_l
.on_no:
    xor edi, edi
.on_r:
    ret

; frame baru. ecx = jenis, edx = banyak slot, r8d = daftar slot -> rax = frame (nol semua)
cf_push:
    mov rax, [cf_top]
    add rax, CF_SIZE
    mov r9, [cf_stack]
    add r9, MAX_CF * CF_SIZE - CF_SIZE
    cmp rax, r9
    jae too_large
    mov [cf_top], rax
    ZERO8 rax
    ZERO8 rax + 8
    ZERO8 rax + 16
    ZERO8 rax + 24
    ZERO8 rax + 32
    ZERO8 rax + 40
    ZERO8 rax + 48
    mov [rax + CF_KIND], ecx
    mov [rax + CF_N], edx
    mov [rax + CF_SLOT], r8d
    mov ecx, [rf_top]
    mov [rax + CF_RF], ecx
    mov ecx, [kc_top]
    mov [rax + CF_KC], ecx
    ret

; ---- isi variabel

; ecx = variabel -> eax = nilainya sekarang
var_read:
    mov rax, [cur]
    mov eax, [rax + rcx * 4]
    test eax, eax
    jz .load
    ret
.load:
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    jne .mem
    push rbx
    push rsi
    mov ebx, ecx
    call var_touch
    mov rax, [v_lo]
    mov ecx, [rax + rbx * 4]
    mov rax, [v_hi]
    cmp ecx, [rax + rbx * 4]
    jne .node
    call mk_const
    mov ecx, ebx
    call fit_var
    jmp .set
.node:
    mov ecx, O_LOADV
    call nd_raw
    mov [rax + N_C], ebx
    VARP rcx, ebx
    cmp word [rcx + VR_TYPE], TY_FLOAT
    jne .int
    mov byte [rax + N_FL], FL_FLT
.int:
    mov rcx, [v_lo]
    mov ecx, [rcx + rbx * 4]
    mov [rax + N_LO], ecx
    mov rcx, [v_hi]
    mov ecx, [rcx + rbx * 4]
    mov [rax + N_HI], ecx
    mov esi, edx
    call nd_first
    mov eax, esi
.set:
    mov rcx, [cur]
    mov [rcx + rbx * 4], eax
    pop rsi
    pop rbx
    ret
    ; disentuh fungsi yang dipanggil beneran: isinya di memori
.mem:
    push rcx
    push rcx
    mov ecx, 1
    call mk_const
    pop rcx
    pop rcx
    push rcx
    push rcx
    MK O_LOAD, eax, 0, ecx
    pop rcx
    pop rcx
    VARP rcx, ecx
    cmp word [rcx + VR_TYPE], TY_BOOL
    jne .mem_r
    mov ecx, eax
    xor edx, edx
    mov r8d, 1
    jmp mk_pi_range
.mem_r:
    ret

; variabel ecx kepake di unit ini
var_touch:
    mov rax, [v_touch]
    mov edx, [n_touch]
    mov [rax + rdx * 4], ecx
    inc dword [n_touch]
    ret

; variabel ecx = nilai edx
var_write:
    push rcx
    push rdx
    mov rax, [cur]
    cmp dword [rax + rcx * 4], 0
    jne .set
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    jne .mem
    call var_touch
.set:
    pop rdx
    pop rcx
    mov rax, [cur]
    mov [rax + rcx * 4], edx
    ret
.mem:
    mov ecx, 1
    call mk_const
    mov ecx, eax
    pop rdx
    pop r8
    jmp mk_store

; variabel apa aja yang diisi statement ecx..edx. r8d = variabel tambahan (-1 = ga ada)
; balik eax = daftar slot, edx = banyaknya
FUNC scan_mod, 16
    mov r12d, ecx
    mov r13d, edx
    mov r14d, r8d
    inc dword [stamp]
    mov ecx, r13d
    sub ecx, r12d
    add ecx, [fb_nbit]
    lea ecx, [ecx * 8 + 8]
    call ir_bytes
    mov rdi, rax
    xor ebx, ebx
    cmp r14d, -1
    je .loop
    mov ecx, r14d
    call .add
.loop:
    cmp r12d, r13d
    jae .done
    STMT rsi, r12d
    mov ecx, r12d
    inc r12d
    call calls_in
    test eax, eax
    jnz .calls
.kind:
    movzx eax, word [rsi + S_KIND]
    cmp eax, SK_FOR
    je .for
    cmp eax, SK_LOOPS
    je .loops
    cmp eax, SK_GROUP
    je .group
    cmp eax, SK_DECL
    je .var
    cmp eax, SK_ASSIGN
    je .var
    cmp eax, SK_ASET
    je .elem
    cmp eax, SK_INPUT
    je .var
    jmp .loop
.elem:
    mov ecx, [hd_n]
    test ecx, ecx
    jz .var
.held:
    call hd_slot
    cmp ecx, -1
    je .var
    mov r14d, edx
    call .add
    mov ecx, r14d
    jmp .held
.group:
    test word [rsi + S_MODE], 1
    jz .loop
.var:
    mov ecx, [rsi + S_VAR]
    call .add
    jmp .loop
.for:
    mov ecx, [rsi + S_VAR]
    call .add
.loops:
    mov eax, [rsi + S_MODETOK]
    test eax, eax
    jz .loop
    dec eax
    STMT rax, eax
    test word [rax + S_MODE], 1
    jz .loop
    mov ecx, [rax + S_VAR]
    call .add
    jmp .loop
    ; yang diisi fungsi yang dipanggil
.calls:
    dec eax
    shl rax, 4
    add rax, [g_calls]
    mov r14d, [rax + 8]
    mov ecx, [rax + 4]
    call fb_of
    mov [L(0)], rdx
    xor r15d, r15d
.w:
    mov rcx, [L(0)]
    mov edx, r15d
    call fb_next
    cmp eax, -1
    je .w_end
    mov r15d, edx
    mov ecx, eax
    call .add
    jmp .w
.w_end:
    mov eax, r14d
    test eax, eax
    jnz .calls
    jmp .kind
.add:
    VARP rax, ecx
    cmp word [rax + VR_TYPE], TY_STR
    jne .int
    ; lagi ditumpuk: yang berubah isi tumpukannya
    call pile_find
    test eax, eax
    jz .r
    lea ecx, [rax + 1]
.int:
    mov rax, [v_mark]
    mov edx, [stamp]
    cmp [rax + rcx * 4], edx
    je .r
    mov [rax + rcx * 4], edx
    mov [rdi + rbx * 4], ecx
    inc ebx
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    jne .r
    call var_read
.r:
    ret
.done:
    mov rax, rdi
    sub rax, [ir]
    mov edx, ebx
    ENDF

; rcx = frame, edx = marker lompatan: catat nilai semua slot sekarang
b_edge:
    push rbx
    push rsi
    mov rbx, rcx
    call edge_new
    mov ecx, [rbx + CF_N]
    mov esi, [rbx + CF_SLOT]
    add rsi, [ir]
    push rax
    push rax
    call b_snap
    pop rax
    pop rax
    call edge_keep
    pop rsi
    pop rbx
    ret

; salin nilai variabel di daftar rsi (ecx biji) ke rax
b_snap:
    mov r8, [cur]
.l:
    test ecx, ecx
    jz .r
    mov edx, [rsi]
    mov edx, [r8 + rdx * 4]
    mov [rax], edx
    add rax, 4
    add rsi, 4
    dec ecx
    jmp .l
.r:
    ret

; rcx = frame, rdx = nilai per slot: jadi isi variabel sekarang. array dianggap berubah
b_apply:
    push rbx
    push rsi
    push rdi
    push r12
    mov rbx, rcx
    mov rdi, rdx
    mov esi, [rbx + CF_SLOT]
    add rsi, [ir]
    mov r12d, [rbx + CF_N]
.l:
    test r12d, r12d
    jz .r
    mov ecx, [rsi]
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    je .var
    call mem_bump
    jmp .next
.var:
    mov edx, [rdi]
    mov rax, [cur]
    mov [rax + rcx * 4], edx
.next:
    add rsi, 4
    add rdi, 4
    dec r12d
    jmp .l
.r:
    pop r12
    pop rdi
    pop rsi
    pop rbx
    ret

; versi array di slot frame rcx: edx = 0 dicatet pas mau masuk if, 1 dibalikin pas masuk else. di situ isinya
; masih sama persis kayak sebelum if, jadi yang udah kebaca / kesimpan ga usah dibaca lagi
b_vers:
    push rbx
    push rsi
    push rdi
    mov esi, [rcx + CF_SLOT]
    add rsi, [ir]
    mov edi, [rcx + CF_SAVE]
    add rdi, [ir]
    mov ebx, [rcx + CF_N]
    mov r8, [av_ver]
.l:
    test ebx, ebx
    jz .r
    mov ecx, [rsi]
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    je .next
    test edx, edx
    jnz .back
    mov eax, [r8 + rcx * 4]
    mov [rdi], eax
    jmp .next
.back:
    mov eax, [rdi]
    mov [r8 + rcx * 4], eax
.next:
    add rsi, 4
    add rdi, 4
    dec ebx
    jmp .l
.r:
    pop rdi
    pop rsi
    pop rbx
    ret

; ---- if / block / loop

; ecx = kondisi, edx = banyak slot, r8d = slot. masuk ke cabang benar -> rax = frame
FUNC b_if
    mov esi, ecx
    mov ecx, 1
    call cf_push
    mov rbx, rax
    mov ecx, [rbx + CF_N]
    lea ecx, [ecx * 4 + 4]
    call ir_bytes
    mov rcx, rax
    sub rcx, [ir]
    mov [rbx + CF_SAVE], ecx
    push rsi
    push rsi
    mov ecx, [rbx + CF_N]
    mov esi, [rbx + CF_SLOT]
    add rsi, [ir]
    call b_snap
    mov rcx, rbx
    xor edx, edx
    call b_vers
    pop rsi
    pop rsi
    mov ecx, O_IF
    call nd_new
    mov [rax + N_A], esi
    mov [rbx + CF_MARK], edx
    xor ecx, ecx
    xor edx, edx
    call rg_open
    mov ecx, esi
    mov edx, 1
    call refine
    mov rax, rbx
    ENDF

; pindah ke cabang salah
FUNC b_else
    mov rbx, [cf_top]
    mov ecx, O_ELSE
    call nd_new
    mov esi, edx
    mov [rbx + CF_MID], esi
    mov ecx, [rbx + CF_MARK]
    add rcx, [ir]
    mov [rcx + N_B], esi
    cmp dword [dead], 0
    jne .dead
    mov rcx, rbx
    mov edx, esi
    call b_edge
.dead:
    mov dword [dead], 0
    mov rcx, rbx
    call rf_restore
    call rg_close
    mov ecx, [rbx + CF_MARK]
    mov edx, esi
    call rg_open_else
    mov edx, [rbx + CF_SAVE]
    add rdx, [ir]
    mov rcx, rbx
    call b_apply
    mov rcx, rbx
    mov edx, 1
    call b_vers
    mov ecx, [rbx + CF_MARK]
    add rcx, [ir]
    mov ecx, [rcx + N_A]
    xor edx, edx
    call refine
    ENDF

; tutup if, nilai kedua cabang digabung
FUNC b_endif
    mov rbx, [cf_top]
    mov ecx, O_ENDIF
    call nd_new
    mov esi, edx
    mov ecx, [rbx + CF_MID]
    add rcx, [ir]
    mov [rcx + N_B], esi
    cmp dword [dead], 0
    jne .dead
    mov rcx, rbx
    mov edx, esi
    call b_edge
.dead:
    mov rcx, rbx
    call rf_restore
    call rg_close
    call if_flat
    test eax, eax
    jnz .r
    call b_pop
    ; kalo cuma satu cabang yang nyampe sini, kondisinya tetep ketauan
    mov eax, [rbx + CF_EDGE]
    test eax, eax
    jz .r
    ND rcx, eax
    cmp dword [rcx + EG_NEXT], 0
    jne .r
    xor edx, edx
    mov eax, [rcx + EG_JUMP]
    cmp eax, [rbx + CF_MID]
    jne .known
    inc edx
.known:
    mov ecx, [rbx + CF_MARK]
    add rcx, [ir]
    mov ecx, [rcx + N_A]
    call refine
.r:
    ENDF

; gabungin lompatan frame teratas (marker penutup esi), terus buang framenya
b_pop:
    mov rcx, rbx
    mov edx, esi
    call cf_merge
    mov rdx, rax
    mov rcx, rbx
    cmp dword [dead], 0
    jne .skip
    call b_apply
.skip:
    sub qword [cf_top], CF_SIZE
    ret

; edx = banyak slot, r8d = slot -> rax = frame block
FUNC b_block
    mov ecx, 3
    call cf_push
    mov rbx, rax
    mov ecx, O_BLOCK
    call nd_new
    mov [rbx + CF_MARK], edx
    xor ecx, ecx
    xor edx, edx
    call rg_open
    mov rax, rbx
    ENDF

FUNC b_endblock
    mov rbx, [cf_top]
    mov ecx, O_ENDBLK
    call nd_new
    mov esi, edx
    mov ecx, [rbx + CF_MARK]
    mov [rax + N_B], ecx
    add rcx, [ir]
    mov [rcx + N_B], esi
    cmp dword [dead], 0
    jne .dead
    mov rcx, rbx
    mov edx, esi
    call b_edge
.dead:
    mov rcx, rbx
    call rf_restore
    call rg_close
    call b_pop
    ENDF

; lompat keluar dari frame rcx
b_br:
    push rbx
    mov rbx, rcx
    mov ecx, O_BR
    call nd_new
    mov ecx, [rbx + CF_MARK]
    mov [rax + N_B], ecx
    mov rcx, rbx
    call b_edge
    mov dword [dead], 1
    pop rbx
    ret

; ecx = kondisi, rdx = frame: lompat kalo benar
b_br_if:
    push rbx
    push rbx
    mov rbx, rdx
    mov eax, ecx
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .cond
    cmp dword [rax + N_LO], 0
    je .r
    mov rcx, rbx
    call b_br
    jmp .r
.cond:
    xor edx, edx
    xor r8d, r8d
    call b_if
    mov rcx, rbx
    call b_br
    call b_else
    call b_endif
.r:
    pop rbx
    pop rbx
    ret

; ---- ekspresi

; sama, tapi hasilnya pasti pecahan
b_flt:
    call b_expr
    jmp to_flt

; ecx = nomor node ekspresi (int / float / bool) -> eax = nilai
FUNC b_expr, 16
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_EXPR
    je .op
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_NULL
    je .zero
    cmp eax, VK_CALL
    je .call
    mov ecx, [rbx + V_DATA]
    cmp eax, VK_FLT
    je .flt
    call mk_const
    jmp .r
.flt:
    mov edx, [rbx + V_DATA + 4]
    call mk_fconst
    jmp .r
.call:
    ; udah dihitung sebelum loopnya?
    mov esi, ecx
    call ko_find
    test eax, eax
    jnz .r
    mov ecx, esi
    call b_call
    jmp .r
.fop:
    mov ecx, [rbx + V_DATA]
    call b_flt
    mov esi, eax
    movzx r12d, byte [rbx + V_NEG]
    cmp r12d, OP_NEG
    je .fneg
    mov ecx, [rbx + V_DATA + 4]
    call b_flt
    mov edi, eax
    cmp r12d, OP_DIV
    je .fdiv
    lea ecx, [r12d + O_FADD - OP_ADD]
    mov edx, esi
    mov r8d, edi
    xor r9d, r9d
    call mk
    jmp .r
.fneg:
    MK O_FNEG, esi, 0, 0
    jmp .r
.fdiv:
    mov ecx, edi
    mov edx, 6
    call fl_pos
    cmp eax, 2
    je .fdiv_ok
    ; pembagi nol dicek lewat perbandingannya, jadi semua urusan cek int kepake juga
    xor ecx, ecx
    xor edx, edx
    call mk_fconst
    MK O_FCMP, edi, eax, 0, FC_EQ + 1
    mov ecx, eax
    mov edx, [bl_line]
    call mk_divchk
.fdiv_ok:
    MK O_FDIV, esi, edi, 0
    jmp .r
.zero:
    xor ecx, ecx
    call mk_const
    jmp .r
.var:
    mov ecx, [rbx + V_DATA]
    call var_read
    jmp .r
.elem:
    mov ecx, [rbx + V_DATA]
    mov edx, [rbx + V_DATA + 4]
    call b_index
    cmp dword [sweep], 0
    je .e_go
    mov ecx, [rbx + V_DATA]
    call av_read
.e_go:
    MK O_LOAD, eax, 0, [rbx + V_DATA]
    jmp .r
.op:
    movzx r12d, byte [rbx + V_NEG]
    cmp r12d, OP_TOINT
    jae .conv
    cmp byte [rbx + V_TYPE], TY_FLOAT
    je .fop
    mov ecx, [rbx + V_DATA]
    call b_expr
    mov esi, eax
    movzx r12d, byte [rbx + V_NEG]
    cmp r12d, OP_NEG
    je .neg
    cmp r12d, OP_RANGE
    je .range
    mov ecx, [rbx + V_DATA + 4]
    call b_expr
    mov edi, eax
    cmp r12d, OP_DIV
    jb .plain
    mov ecx, edi
    mov edx, [bl_line]
    call mk_divchk
    mov edi, eax
    cmp r12d, OP_DIV
    jne .mod
    MK O_DIV, esi, edi, 0
    jmp .r
.mod:
    MK O_MOD, esi, edi, 0
    jmp .r
.plain:
    lea ecx, [r12d + O_ADD - OP_ADD]
    mov edx, esi
    mov r8d, edi
    xor r9d, r9d
    call mk
    jmp .r
.neg:
    MK O_NEG, esi, 0, 0
    jmp .r
    ; bagi sama sisa uint
.udiv:
    mov ecx, [rbx + V_DATA]
    call b_expr
    mov esi, eax
    mov ecx, [rbx + V_DATA + 4]
    call b_expr
    mov ecx, eax
    mov edx, [bl_line]
    call mk_divchk
    mov ecx, esi
    mov edx, eax
    lea r8d, [r12d - OP_UDIV]
    call b_udiv
    jmp .r
    ; & | ^ << >>
.bits:
    mov ecx, [rbx + V_DATA]
    call b_expr
    mov esi, eax
    mov ecx, [rbx + V_DATA + 4]
    call b_expr
    mov edi, eax
    cmp r12d, OP_BSHL
    jae .shift
    lea ecx, [r12d + O_AND - OP_BAND]
    mov edx, esi
    mov r8d, edi
    xor r9d, r9d
    call mk
    jmp .r
.shift:
    cmp r12d, OP_BSHR
    je .shift_r
    ja .shift_u
    MK O_GCD, esi, edi, 0, SH_L
    jmp .r
.shift_r:
    MK O_GCD, esi, edi, 0, SH_R
    jmp .r
.shift_u:
    MK O_GCD, esi, edi, 0, SH_U
    jmp .r
    ; int(x), float(x), teks.len, teks.size, byte(teks, n), random(a, b)
.conv:
    cmp r12d, OP_BAND
    jae .bits
    cmp r12d, OP_UDIV
    jae .udiv
    mov esi, [rbx + V_DATA]
    cmp r12d, OP_RAND
    je .rand
    cmp r12d, OP_BYTE
    je .byte
    cmp r12d, OP_NUM
    je .byte
    cmp r12d, OP_FIND
    jae .find
    PART rax, esi
    cmp byte [rax + V_TYPE], TY_STR
    je .text
    mov ecx, esi
    call b_expr
    cmp r12d, OP_TOINT
    je .to_int
    cmp r12d, OP_TOUNS
    je .to_uns
    call to_flt
    jmp .r
.to_uns:
    mov ecx, eax
    call b_f2u
    jmp .r
.to_int:
    MK O_F2I, eax, 0, 0
    jmp .r
.text:
    PART rax, esi
    cmp word [rax + V_KIND], VK_EXPR | OP_CHAR << 8
    jne .text_go
    cmp r12d, OP_SIZE
    je .text_go
    ; satu huruf: angkanya langsung dari kodenya
    mov ecx, esi
    call b_char
    cmp r12d, OP_SLEN
    jne .digit
    mov ecx, 1
    call mk_const
    jmp .r
.digit:
    mov esi, eax
    mov ecx, '0'
    call mk_const
    MK O_XOR, esi, eax, 0
    mov esi, eax
    mov ecx, 10
    call mk_const
    ND rcx, esi
    mov r13d, C_ULT
    cmp dword [rcx + N_LO], 0
    jl .digit_cmp
    mov r13d, C_LT
.digit_cmp:
    mov edi, eax
    mov ecx, r13d
    shl ecx, 8
    or ecx, O_CMP
    mov edx, esi
    mov r8d, edi
    xor r9d, r9d
    call mk
    mov edi, eax
    xor ecx, ecx
    call mk_const
    MK O_SEL, edi, esi, eax
    cmp r12d, OP_TOINT
    je .r
    call to_flt
    jmp .r
.text_go:
    cmp byte [rax + V_KIND], VK_STR
    jne .text_mem
    cmp r12d, OP_SLEN
    je .lit_len
    cmp r12d, OP_SIZE
    jne .text_mem
    mov ecx, [rax + V_DATA + 4]
    call mk_const
    jmp .r
.lit_len:
    mov edx, [rax + V_DATA + 4]
    mov eax, [rax + V_DATA]
    add rax, [g_pool]
    xor ecx, ecx
.lit_l:
    dec edx
    js .lit_put
    movzx r8d, byte [rax + rdx]
    and r8d, 0xC0
    cmp r8d, 0x80
    je .lit_l
    inc ecx
    jmp .lit_l
.lit_put:
    call mk_const
    jmp .r
.text_mem:
    mov r15d, [tmp_str]
    mov ecx, esi
    call b_str
    mov r13d, eax
    mov r14d, edx
    test r8d, r8d
    jz .in_mem
    ; teks konstan: ditaruh dulu di tempat sementara
    call tmp_new
    mov r14d, eax
    xor r13d, r13d
    xor ecx, ecx
    mov edx, eax
    mov r8d, esi
    call b_strset
.in_mem:
    mov [tmp_str], r15d
    ; teksnya ga berubah di dalam loop: bacanya cukup sekali, sebelum loopnya
    xor eax, eax
    test r13d, r13d
    jnz .read
    mov ecx, r14d
    call tx_home
.read:
    mov ecx, eax
    lea edx, [r12d + SQ_INT - OP_TOINT]
    cmp r12d, OP_SIZE
    jne .kind
    mov edx, SQ_BLEN
.kind:
    mov r8d, r13d
    mov r9d, r14d
    call tx_read
    jmp .r
.got:
    mov eax, edx
    jmp .r
.byte:
    mov rcx, rbx
    sub rcx, [g_parts]
    shr ecx, 4
    call b_byte
    jmp .r
.find:
    mov rcx, rbx
    sub rcx, [g_parts]
    shr ecx, 4
    call b_find
    jmp .r
.rand:
    mov ecx, esi
    call b_expr
    mov esi, eax
    mov ecx, [rbx + V_DATA + 4]
    call b_expr
    mov edi, eax
    mov ecx, O_INPUT
    call nd_new
    mov word [rax + N_AUX], 3
    mov [rax + N_A], esi
    mov [rax + N_B], edi
    ; hasilnya selalu di antara dua-duanya
    ND rsi, esi
    ND rdi, edi
    mov ecx, [rsi + N_LO]
    mov r8d, [rdi + N_LO]
    cmp ecx, r8d
    jle .lo
    mov ecx, r8d
.lo:
    mov [rax + N_LO], ecx
    mov ecx, [rsi + N_HI]
    mov r8d, [rdi + N_HI]
    cmp ecx, r8d
    jge .hi
    mov ecx, r8d
.hi:
    mov [rax + N_HI], ecx
    jmp .got
.range:
    PART rcx, [rbx + V_DATA + 4]
    mov edx, [rcx + V_DATA + 4]
    mov ecx, [rcx + V_DATA]
    call b_rounds
.r:
    ENDF

; range(a, b, c): esi = nilai a, node ecx = b, edx = c -> eax = banyak putarannya
FUNC b_rounds
    mov r12d, esi
    mov ebx, edx
    call b_expr
    mov r13d, eax
    mov ecx, ebx
    call b_expr
    mov ecx, eax
    mov edx, [bl_line]
    mov r9d, GD_STEP
    call mk_nonzero
    mov r14d, eax
    ; selalu dihitung naik dari r12 ke r13 pakai langkah r14
    ND rcx, eax
    cmp dword [rcx + N_LO], 0
    jg .up
    cmp dword [rcx + N_HI], 0
    jl .down
    xor ecx, ecx
    call mk_const
    MK O_CMP, r14d, eax, 0, C_GT
    mov ebx, eax
    MK O_SEL, ebx, r12d, r13d
    mov esi, eax
    MK O_SEL, ebx, r13d, r12d
    mov r13d, eax
    mov r12d, esi
    MK O_NEG, r14d, 0, 0
    mov esi, eax
    MK O_SEL, ebx, r14d, esi
    mov r14d, eax
    jmp .up
.down:
    xchg r12d, r13d
    MK O_NEG, r14d, 0, 0
    mov r14d, eax
.up:
    ND rcx, r12d
    ND rdx, r13d
    ; jaraknya muat?
    mov eax, [rdx + N_HI]
    sub eax, [rcx + N_LO]
    jo .far
    cmp eax, INT_MAX
    je .far
    mov eax, [rdx + N_LO]
    sub eax, [rcx + N_HI]
    jo .far
    MK O_SUB, r13d, r12d, 0
    mov esi, eax
    ND rcx, eax
    ND rdx, r14d
    cmp dword [rdx + N_HI], 1
    je .plus
    cmp dword [rcx + N_LO], 0
    jge .divide
    mov eax, [rcx + N_HI]
    add eax, [rdx + N_HI]
    jo .pick
    ; (jarak + c) / c: jarak minus hasilnya nol atau kurang
    MK O_ADD, esi, r14d, 0
    mov esi, eax
    MK O_DIV, esi, r14d, 0
    jmp .r
.divide:
    MK O_DIV, esi, r14d, 0
    mov esi, eax
.plus:
    mov ecx, 1
    call mk_const
    MK O_ADD, esi, eax, 0
    jmp .r
.pick:
    call .empty
    MK O_DIV, esi, r14d, 0
    mov esi, eax
    jmp .count
    ; jaraknya bisa lewat 31 bit: dianggap angka tanpa tanda
.far:
    call .empty
    MK O_SUB, r13d, r12d, 0
    mov esi, eax
    ND rdx, r14d
    cmp dword [rdx + N_HI], 1
    je .count
    ; bagi tanpa tanda: separonya dulu, sisanya dibenerin
    MK O_SHR, esi, 0, 1
    mov edi, eax
    MK O_DIV, edi, r14d, 0
    mov edi, eax
    MK O_ADD, edi, edi, 0
    mov edi, eax
    MK O_MUL, edi, r14d, 0
    mov r8d, eax
    MK O_SUB, esi, r8d, 0
    MK O_CMP, eax, r14d, 0, C_UGE
    mov r8d, eax
    MK O_ADD, edi, r8d, 0
    mov esi, eax
.count:
    mov ecx, 1
    call mk_const
    MK O_ADD, esi, eax, 0
    mov esi, eax
    ND rdx, r14d
    cmp dword [rdx + N_LO], 3
    jge .sel
    xor ecx, ecx
    call mk_const
    MK O_CMP, esi, eax, 0, C_GT
    mov edi, eax
    MK O_OR, ebx, edi, 0
    mov ecx, eax
    mov edx, [bl_line]
    mov r9d, GD_LONG
    call mk_nonzero
.sel:
    xor ecx, ecx
    call mk_const
    mov edi, eax
    MK O_SEL, ebx, edi, esi
.r:
    ENDF
; ebx = kosong?
.empty:
    MK O_CMP, r12d, r13d, 0, C_GT
    mov ebx, eax
    ret

; eax = isi variabel for yang diisi statement r12, for-nya persis di atasnya (rcx).
; ga pernah lewat dari a sama b
FUNC b_within
    mov ebx, eax
    mov eax, [rcx + S_PARTS]
    mov rdx, [g_roots]
    PART rcx, [rdx + rax * 4]
    cmp byte [rcx + V_KIND], VK_EXPR
    jne .same
    PART rdx, [rcx + V_DATA + 4]
    mov edi, [rdx + V_DATA]
    mov esi, [rdx + V_DATA + 4]
    mov ecx, [rcx + V_DATA]
    call b_expr
    mov r12d, eax
    mov ecx, edi
    call b_expr
    mov r13d, eax
    mov ecx, esi
    call b_expr
    ND rsi, r12d
    ND rdi, r13d
    ND rcx, eax
    cmp dword [rcx + N_LO], 0
    jge .have
    xchg rsi, rdi
    cmp dword [rcx + N_HI], 0
    jg .same
.have:
    mov edx, [rsi + N_LO]
    mov r8d, [rdi + N_HI]
    cmp edx, r8d
    jg .same
    mov ecx, ebx
    call mk_pi_range
    jmp .r
.same:
    mov eax, ebx
.r:
    ENDF

; ecx = variabel array, edx = node index -> eax = index yang udah dicek
b_index:
    push rcx
    mov ecx, edx
    call b_expr
    pop rdx
    mov ecx, eax
    mov r8d, [bl_line]
    push rax
    push rdx
    call mk_check
    pop rdx
    pop rcx
    cmp eax, ecx
    je .r
    ; lolos cek: variabel yang isinya index itu juga ketauan jangkauannya
    push rax
    push rax
    VARP rax, edx
    mov r8d, [rax + VR_ALEN]
    mov edx, 1
    call refine_rng
    pop rax
    pop rax
.r:
    ret

; ---- teks

BSS
tx_if    resd 1         ; if yang lagi milih versi loop (.two di loop.asm)
tx_probe resd 1         ; 1 = b_char cuma nyoba: 0 kalo hurufnya ga bisa diambil tanpa cek
CODE

; teks (r8d = index, r9d = variabel) dibaca jadi angka, edx = SQ_*. ecx = marker loop: bacanya sebelum
; loop itu (0 = di sini aja) -> eax
FUNC tx_read
    mov r12d, edx
    mov r13d, r8d
    mov r14d, r9d
    mov edi, [ins_at]
    mov r15d, [rg_cur]
    test ecx, ecx
    jz .new
    mov esi, ecx
    ; loopnya lagi dibikin dua versi: bacanya sebelum versinya dipilih
    mov ebx, [tx_if]
    test ebx, ebx
    jz .own_loop
    ND rcx, ebx
    mov eax, [rcx + N_RG]
    ND rdx, esi
    mov edx, [rdx + N_RG]
    cmp edx, eax
    je .own_loop
    ; yang ada di dalam loop lain nggak: di loop itu teksnya bisa aja berubah
.up:
    ND rdx, edx
    cmp dword [rdx + RG_LOOP], 0
    jne .own_loop
    mov edx, [rdx + RG_PAR]
    test edx, edx
    jz .own_loop
    cmp edx, eax
    jne .up
    mov [rg_cur], eax
    mov eax, ebx
    jmp .look
.own_loop:
    mov ecx, esi
    call before_loop
    ND rcx, esi
    mov ecx, [rcx + N_RG]
    mov [rg_cur], ecx
.look:
    mov [ins_at], eax
    ; udah pernah dibaca di situ?
    mov esi, 64
.old:
    dec esi
    jz .new
    ND rbx, eax
    mov eax, [rbx + N_PREV]
    test eax, eax
    jz .new
    ND rbx, eax
    movzx ecx, byte [rbx + N_OP]
    cmp ecx, O_IF
    jae .new
    cmp ecx, O_INPUT
    je .new
    cmp ecx, O_STREQ
    jne .old
    cmp [rbx + N_AUX], r12w
    jne .old
    cmp [rbx + N_C], r14d
    jne .old
    cmp [rbx + N_A], r13d
    jne .old
    jmp .r
.new:
    mov ecx, O_STREQ
    call nd_new
    mov [rax + N_A], r13d
    mov [rax + N_C], r14d
    mov [rax + N_AUX], r12w
    cmp r12d, SQ_FLT
    jne .int
    mov byte [rax + N_FL], FL_FLT
.int:
    cmp r12d, SQ_LEN
    jb .got
    mov dword [rax + N_LO], 0
    mov dword [rax + N_HI], TX_MAX
    cmp r12d, SQ_BLEN
    je .window
    cmp r12d, SQ_FLAT
    jne .got
    mov dword [rax + N_HI], TX_FLAT
    ; array salinannya jadi keisi ulang
    mov esi, edx
    mov rcx, [flat_of]
    mov ecx, [rcx + r14 * 4]
    mov [rax + N_D], ecx
    call mem_bump
    mov edx, esi
    jmp .got
    ; jendelanya jadi ngeliatin isi yang sekarang
.window:
    test r13d, r13d
    jnz .got
    mov esi, edx
    mov ecx, r14d
    call win_get
    test eax, eax
    jz .win_no
    mov ecx, eax
    call mem_bump
.win_no:
    mov edx, esi
.got:
    mov eax, edx
.r:
    mov [ins_at], edi
    mov [rg_cur], r15d
    ENDF

; node teks[n] ecx -> eax = kode hurufnya
FUNC b_char, 16
    PART rbx, ecx
    PART rax, [rbx + V_DATA]
    cmp byte [rax + V_KIND], VK_NULL
    jne .letter
    ; char(n)
    cmp dword [tx_probe], 0
    mov dword [tx_probe], 0
    jne .fail
    mov ecx, [rbx + V_DATA + 4]
    call b_expr
    mov esi, eax
    mov ecx, 255
    call mk_const
    MK O_AND, esi, eax, 0
    jmp .r
.letter:
    mov eax, [tmp_str]
    mov [L(0)], eax
    mov eax, [tx_probe]
    mov [L(8)], eax
    mov dword [tx_probe], 0
    mov ecx, [rbx + V_DATA]
    test eax, eax
    jz .src
    PART rax, ecx
    cmp byte [rax + V_KIND], VK_VAR
    jne .fail
.src:
    call b_str
    mov esi, eax
    mov edi, edx
    test r8d, r8d
    jz .in_mem
    ; konstan: ditaruh dulu di tempat sementara
    call tmp_new
    mov edi, eax
    xor esi, esi
    xor ecx, ecx
    mov edx, eax
    mov r8d, [rbx + V_DATA]
    call b_strset
    jmp .index
.in_mem:
    ; hasil fungsi: ngitung nomor hurufnya bisa manggil fungsi itu lagi
    PART rcx, [rbx + V_DATA]
    cmp byte [rcx + V_KIND], VK_CALL
    jne .index
    PART rcx, [rbx + V_DATA + 4]
    call has_call
    jz .index
    mov ecx, esi
    mov edx, edi
    call b_keep
    xor esi, esi
    mov edi, eax
.index:
    mov ecx, [rbx + V_DATA + 4]
    call b_expr
    mov r12d, eax
    mov eax, [L(0)]
    mov [tmp_str], eax
    mov r13d, SQ_CHAR
    test esi, esi
    jnz .new
    mov ecx, edi
    call tx_home
    test eax, eax
    jz .new
    ; teksnya ga berubah di dalam loop: dicek duluan hurufnya satu byte semua apa ga
    mov ecx, eax
    mov rax, [flat_of]
    mov eax, [rax + rdi * 4]
    mov [L(12)], eax
    mov edx, SQ_ONE
    test eax, eax
    jz .one
    mov edx, SQ_FLAT
.one:
    xor r8d, r8d
    mov r9d, edi
    call tx_read
    mov esi, eax
    ; loop versi tanpa cek: nomornya udah dicek sebelum loopnya mulai, tinggal baca array
    cmp dword [L(12)], 0
    je .checked
    cmp dword [fc_phi], 0
    je .checked
    mov ecx, r12d
    mov edx, esi
    neg edx
    call fc_try
    test eax, eax
    jz .checked
    mov ecx, r12d
    mov edx, 1
    mov r8d, TX_FLAT
    call mk_pi_range
    MK O_LOAD, eax, 0, [L(12)]
    jmp .r
.fail:
    xor eax, eax
    jmp .r
.checked:
    cmp dword [L(8)], 0
    jne .fail
    mov r13d, SQ_CHARF
    ; huruf yang sama barusan diambil?
    mov eax, r12d
    call strip
    mov r14d, eax
    mov dword [L(4)], 48
    mov eax, [ins_at]
.old:
    dec dword [L(4)]
    jz .new
    ND rcx, eax
    mov eax, [rcx + N_PREV]
    ND rcx, eax
    movzx edx, byte [rcx + N_OP]
    cmp edx, O_LOOP
    je .new
    test edx, edx
    jz .new
    cmp edx, O_STREQ
    jne .old
    cmp word [rcx + N_AUX], SQ_CHARF
    jne .old
    cmp [rcx + N_A], esi
    jne .old
    mov edx, eax
    push rax
    push rax
    mov eax, [rcx + N_B]
    call strip
    mov edx, eax
    pop rax
    pop rax
    cmp edx, r14d
    jne .old
    push rax
    push rax
    call visible
    pop rax
    pop rax
    jz .old
    jmp .r
.new:
    cmp dword [L(8)], 0
    jne .fail
    mov ecx, O_STREQ
    call nd_new
    mov [rax + N_A], esi
    mov [rax + N_B], r12d
    mov [rax + N_C], edi
    mov [rax + N_AUX], r13w
    mov ecx, [bl_line]
    mov [rax + N_D], ecx
    mov eax, edx
.r:
    ENDF

; node byte(teks, n) ecx -> eax = isinya. sama kayak SQ_CHARF, tapi yang di N_A banyak bytenya: di luar itu
; langsung error
FUNC b_byte, 16
    PART rbx, ecx
    mov eax, [tx_probe]
    mov [L(8)], eax
    mov dword [tx_probe], 0
    test eax, eax
    jz .real
    ; dari cond_cost: cuma nyoba, 0 kalo ga bisa dibaca tanpa cek
    cmp byte [rbx + V_NEG], OP_BYTE
    jne .fail
    PART rax, [rbx + V_DATA]
    cmp byte [rax + V_KIND], VK_VAR
    jne .fail
.real:
    mov eax, [tmp_str]
    mov [L(0)], eax
    mov ecx, [rbx + V_DATA]
    call b_str
    mov edi, edx
    test r8d, r8d
    jz .in_mem
    call tmp_new
    mov edi, eax
    xor ecx, ecx
    mov edx, eax
    mov r8d, [rbx + V_DATA]
    call b_strset
    jmp .index
.in_mem:
    test eax, eax
    jnz .keep
    ; hasil fungsi: ngitung nomornya bisa manggil fungsi itu lagi
    PART rcx, [rbx + V_DATA]
    cmp byte [rcx + V_KIND], VK_CALL
    jne .index
    PART rcx, [rbx + V_DATA + 4]
    call has_call
    jz .index
    xor eax, eax
.keep:
    mov ecx, eax
    mov edx, edi
    call b_keep
    mov edi, eax
.index:
    mov ecx, [rbx + V_DATA + 4]
    xor r13d, r13d
    cmp byte [rbx + V_NEG], OP_NUM
    jne .index_go
    PART rax, ecx
    mov ecx, [rax + V_DATA]
    PART rax, [rax + V_DATA + 4]
    mov r13d, [rax + V_DATA]
.index_go:
    call b_expr
    mov r12d, eax
    mov eax, [L(0)]
    mov [tmp_str], eax
    ; beberapa byte: yang dicek yang terakhir. nomor di bawah satu dibikin jauh di luar
    test r13d, r13d
    jz .where
    jns .count
    neg r13d
    or r13d, NB_REV
.count:
    mov r14d, r13d
    and r14d, NB_N
    dec r14d
    jnz .last
    xor r13d, r13d
    jmp .where
.last:
    ND rcx, r12d
    cmp dword [rcx + N_LO], 1
    jge .last_go
    mov ecx, 1
    call mk_const
    MK O_CMP, r12d, eax, 0, C_LT
    mov esi, eax
    mov ecx, INT_MIN
    call mk_const
    MK O_SEL, esi, eax, r12d
    mov r12d, eax
.last_go:
    mov ecx, r14d
    call mk_const
    MK O_ADD, r12d, eax, 0
    mov r12d, eax
.where:
    mov ecx, edi
    call tx_home
    mov [L(4)], eax
    mov ecx, eax
    mov edx, SQ_BLEN
    xor r8d, r8d
    mov r9d, edi
    call tx_read
    mov esi, eax
    ; loop versi tanpa cek, teksnya ga berubah di dalemnya: nomornya udah dicek sebelum loopnya mulai
    cmp dword [fc_phi], 0
    je .checked
    cmp dword [L(4)], 0
    je .checked
    test r13d, r13d
    jnz .checked
    mov ecx, edi
    call win_get
    test eax, eax
    jz .checked
    mov r14d, eax
    mov ecx, r12d
    mov edx, esi
    neg edx
    call fc_try
    test eax, eax
    jz .checked
    mov ecx, r12d
    mov edx, 1
    mov r8d, TX_MAX
    call mk_pi_range
    MK O_LOAD, eax, 0, r14d
    jmp .r
.fail:
    xor eax, eax
    jmp .r
.checked:
    cmp dword [L(8)], 0
    jne .fail
    mov ecx, O_STREQ
    call nd_new
    mov [rax + N_A], esi
    mov [rax + N_B], r12d
    mov [rax + N_C], edi
    mov dword [rax + N_LO], 0
    mov dword [rax + N_HI], 255
    test r13d, r13d
    jz .one
    mov dword [rax + N_HI], 0xFFFF
    cmp r14d, 2
    jb .one
    mov dword [rax + N_HI], 0xFFFFFF
    je .one
    mov dword [rax + N_LO], INT_MIN
    mov dword [rax + N_HI], INT_MAX
.one:
    mov ecx, r13d
    shl ecx, 8
    or ecx, SQ_CHARF
    mov [rax + N_AUX], cx
    mov ecx, [bl_line]
    mov [rax + N_D], ecx
    mov eax, edx
.r:
    ENDF

BSS
vw_max  resd 1                  ; banyak tempat potongan teks. dipake muter: yang masih kepake pasti yang barusan
vw_next resd 1
vw_va   resd 1
CODE
; tempat potongan teks -> eax = nomor variabelnya
vw_new:
    mov eax, [vw_next]
    lea ecx, [rax + 1]
    cmp ecx, [vw_max]
    jb .r
    xor ecx, ecx
.r:
    mov [vw_next], ecx
    add eax, dword [g_nvars]
    add eax, VW_BASE
    ret

; node teks ecx mau dibaca di tempat -> eax = variabelnya (bukan elemen). node edx dihitung sesudahnya, isi
; teksnya harus tetep yang sekarang
FUNC b_view
    PART rbx, ecx
    mov r12d, ecx
    mov r13d, edx
    call b_str
    mov esi, eax
    mov edi, edx
    test r8d, r8d
    jnz .const
    cmp byte [rbx + V_KIND], VK_VAR
    je .r
    PART rcx, r13d
    call has_call
    jnz .keep
    test esi, esi
    jz .r
    ; elemen: alamat isinya aja yang disalin
    call vw_new
    mov ebx, eax
    mov ecx, O_STRCPY
    call nd_new
    mov [rax + N_B], esi
    mov [rax + N_C], ebx
    mov [rax + N_D], edi
    mov edi, ebx
    jmp .r
.keep:
    mov ecx, esi
    mov edx, edi
    call b_keep
    mov edi, eax
    jmp .r
.const:
    mov ebx, r8d
    call vw_new
    mov r12d, eax
    mov ecx, O_STRSET
    call nd_new
    mov [rax + N_C], r12d
    dec ebx
    mov [rax + N_AUX], bx
    mov [rax + N_D], esi
    mov [rax + N_W], edi
    mov edi, r12d
.r:
    mov eax, edi
    ENDF

; teks ecx punya catatan di rt/cut.asm? nz kalo iya
tc_marked:
    xor eax, eax
    cmp ecx, dword [g_nvars]
    jae .r
    mov rax, [tc_var]
    movzx eax, byte [rax + rcx]
.r:
    test eax, eax
    ret

; SQ_ONE teks ecx kalo isinya ga berubah di dalam loop -> eax, 0 = berubah
b_one:
    push rcx
    push rcx
    call tx_home
    pop r9
    pop r9
    test eax, eax
    jz .r
    mov ecx, eax
    mov edx, SQ_ONE
    xor r8d, r8d
    call tx_read
.r:
    ret

; node cut ecx -> edx = variabel potongannya
FUNC b_cut
    PART rbx, ecx
    mov eax, [tmp_str]
    mov r15d, eax
    mov ecx, [rbx + V_DATA]
    mov edx, [rbx + V_DATA + 4]
    call b_view
    mov edi, eax
    PART rsi, [rbx + V_DATA + 4]
    mov ecx, [rsi + V_DATA]
    call b_expr
    mov r12d, eax
    mov ecx, [rsi + V_DATA + 4]
    call b_expr
    mov r13d, eax
    mov [tmp_str], r15d
    xor esi, esi
    xor r14d, r14d
    cmp byte [rbx + V_NEG], OP_CUTB
    je .make
    inc r14d
    mov ecx, edi
    call tc_marked
    jz .make
    mov r14d, 3
    mov ecx, edi
    call b_one
    mov esi, eax
    test eax, eax
    jz .make
    dec r14d
.make:
    call vw_new
    mov ebx, eax
    mov ecx, O_CUT
    call nd_new
    mov [rax + N_A], r12d
    mov [rax + N_B], r13d
    mov [rax + N_C], esi
    mov [rax + N_D], edi
    mov [rax + N_W], ebx
    mov [rax + N_AUX], r14w
    mov edx, ebx
    ENDF

; cut(teks, a, n) is "kata" yang katanya n huruf: ga usah dipotong dulu. ecx = node cut, edx = node katanya
; -> eax = node 0/1, 0 = ga bisa
FUNC b_at
    PART rbx, ecx
    PART rsi, edx
    cmp byte [rbx + V_KIND], VK_EXPR
    jne .no
    movzx r14d, byte [rbx + V_NEG]
    sub r14d, OP_CUT
    cmp r14d, 1
    ja .no
    cmp byte [rsi + V_KIND], VK_STR
    jne .no
    mov r15d, [rsi + V_DATA]
    mov r12d, [rsi + V_DATA + 4]
    lea eax, [r12d - 1]
    cmp eax, 16
    jae .no
    PART rdi, [rbx + V_DATA + 4]
    PART rax, [rdi + V_DATA + 4]
    cmp word [rax + V_KIND], VK_INT
    jne .no
    cmp [rax + V_DATA], r12d
    jne .no
    PART rcx, [rbx + V_DATA]
    cmp byte [rcx + V_KIND], VK_VAR
    jne .no
    mov r13d, [rcx + V_DATA]
    PART rcx, [rdi + V_DATA]
    call has_call
    jnz .no
    test r14d, r14d
    jnz .make
    mov ecx, r13d
    call tc_marked
    jz .no
    mov rdx, [g_pool]
    add rdx, r15
    mov ecx, r12d
.ascii:
    dec ecx
    js .make
    cmp byte [rdx + rcx], 0x80
    jb .ascii
.no:
    xor eax, eax
    jmp .r
.make:
    mov ecx, [rdi + V_DATA]
    call b_expr
    mov esi, eax
    xor edi, edi
    test r14d, r14d
    jnz .node
    mov ecx, r13d
    call b_one
    mov edi, eax
    mov r14d, AT_NEAR
    test eax, eax
    jz .node
    mov r14d, AT_HOME
.node:
    mov ecx, 8
    call ir_bytes
    mov [rax], r15d
    mov [rax + 4], r12d
    sub rax, [ir]
    mov r12d, eax
    shl r14d, 8
    or r14d, SQ_AT
    mov ecx, O_STREQ
    call nd_new
    mov [rax + N_A], esi
    mov [rax + N_B], edi
    mov [rax + N_C], r13d
    mov [rax + N_D], r12d
    mov [rax + N_AUX], r14w
    mov dword [rax + N_LO], 0
    mov dword [rax + N_HI], 1
    mov eax, edx
.r:
    ENDF

; node find ecx -> eax = letaknya
FUNC b_find
    PART rbx, ecx
    mov eax, [tmp_str]
    mov r15d, eax
    mov ecx, [rbx + V_DATA]
    mov edx, [rbx + V_DATA + 4]
    call b_view
    mov edi, eax
    PART rsi, [rbx + V_DATA + 4]
    mov r14d, SQ_FIND | SF_LIT << 8
    mov r12d, [rsi + V_DATA]
    PART rax, r12d
    cmp byte [rax + V_KIND], VK_STR
    jne .word
    mov r12d, [rax + V_DATA]
    mov r13d, [rax + V_DATA + 4]
    mov ecx, 8
    call ir_bytes
    mov [rax], r12d
    mov [rax + 4], r13d
    sub rax, [ir]
    mov r12d, eax
    jmp .from
.word:
    mov r14d, SQ_FIND
    mov ecx, r12d
    mov edx, [rsi + V_DATA + 4]
    call b_view
    mov r12d, eax
.from:
    mov ecx, [rsi + V_DATA + 4]
    call b_expr
    mov r13d, eax
    mov [tmp_str], r15d
    cmp byte [rbx + V_NEG], OP_FINDB
    jne .letters
    or r14d, SF_BYTE << 8
    jmp .make
.letters:
    mov ecx, edi
    call tc_marked
    jz .make
    or r14d, SF_NEAR << 8
.make:
    mov ecx, O_STREQ
    call nd_new
    mov [rax + N_A], r13d
    mov [rax + N_C], edi
    mov [rax + N_D], r12d
    mov [rax + N_AUX], r14w
    mov dword [rax + N_LO], 0
    mov dword [rax + N_HI], TX_MAX + 1
    mov eax, edx
    ENDF

; node ecx teks konstan satu huruf -> eax = kodenya, -1 kalo ga pas satu huruf
char_code:
    push rbx
    PART rbx, ecx
    mov edx, [rbx + V_DATA + 4]
    mov ebx, [rbx + V_DATA]
    add rbx, [g_pool]
    lea ecx, [rdx - 1]
    cmp ecx, 4
    jae .no
    movzx eax, byte [rbx]
    mov ecx, eax
    and ecx, 0xC0
    cmp ecx, 0x80
    je .no
    xor ecx, ecx
.l:
    inc rbx
    dec edx
    jz .r
    add ecx, 8
    push rdx
    movzx edx, byte [rbx]
    push rdx
    and edx, 0xC0
    cmp edx, 0x80
    pop rdx
    jne .no_pop
    shl edx, cl
    or eax, edx
    pop rdx
    jmp .l
.no_pop:
    pop rdx
.no:
    mov eax, -1
.r:
    pop rbx
    ret

; node str(x) atau teks[n] r8d ditulis di teks (ecx = index, edx = variabel). r9d = SA_SET: isi lamanya
; dibuang, 0: ditempel di belakangnya
FUNC b_txnum
    mov esi, ecx
    mov edi, edx
    mov r12d, r9d
    PART rbx, r8d
    cmp byte [rbx + V_NEG], OP_CHAR
    je .char
    cmp byte [rbx + V_NEG], OP_PACK
    je .pack
    mov ecx, [rbx + V_DATA]
    PART rax, ecx
    movzx eax, byte [rax + V_TYPE]
    add r12d, SA_INT
    cmp eax, TY_INT
    je .expr
    inc r12d
    cmp eax, TY_BOOL
    je .expr
    inc r12d
.expr:
    cmp byte [rbx + V_NEG], OP_UTOS
    jne .expr_go
    or r12d, SA_UNS
.expr_go:
    call b_expr
    jmp .put
.pack:
    PART rax, [rbx + V_DATA + 4]
    mov eax, [rax + V_DATA]
    test eax, eax
    jns .pack_n
    neg eax
    or eax, NB_REV
.pack_n:
    shl eax, 8
    lea r12d, [r12 + rax + SA_CHAR]
    mov ecx, [rbx + V_DATA]
    jmp .expr
.char:
    add r12d, SA_CHAR
    mov ecx, r8d
    call b_char
.put:
    mov r13d, eax
    mov ecx, O_STRADD
    call nd_new
    mov [rax + N_A], esi
    mov [rax + N_B], r13d
    mov [rax + N_C], edi
    mov [rax + N_AUX], r12w
    mov ecx, [bl_line]
    mov [rax + N_HI], ecx
    ENDF

; ecx = node bernilai teks. r8d = jenis: 0 = di memori (eax = index, edx = variabel),
; 1 = konstanta (eax = posisi pool, edx = panjang), 2 = null
b_str:
    push rbx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_CALL
    je .call
    cmp eax, VK_EXPR
    je .join
    cmp eax, VK_STR
    jne .null
    mov eax, [rbx + V_DATA]
    mov edx, [rbx + V_DATA + 4]
    mov r8d, 1
    pop rbx
    ret
    ; sambungan, str(x), teks[n]: disusun di tempat sementara
.join:
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_CUT
    jae .cut
    mov ebx, ecx
    push rax
    push rax
    call tmp_new
    pop rcx
    pop rcx
    mov edx, eax
    mov r8d, ebx
    mov ebx, eax
    cmp ecx, OP_JOIN
    mov ecx, 0
    je .joined
    mov r9d, SA_SET
    call b_txnum
    jmp .made
.cut:
    call b_cut
    xor eax, eax
    xor r8d, r8d
    pop rbx
    ret
.joined:
    call b_join
.made:
    xor eax, eax
    mov edx, ebx
    xor r8d, r8d
    pop rbx
    ret
.call:
    call b_call
    FNP rdx, [rbx + V_DATA]
    mov edx, [rdx + FN_OUT]
    xor eax, eax
    xor r8d, r8d
    pop rbx
    ret
.null:
    xor eax, eax
    xor edx, edx
    mov r8d, 2
    pop rbx
    ret
.var:
    xor eax, eax
    mov edx, [rbx + V_DATA]
    xor r8d, r8d
    pop rbx
    ret
.elem:
    mov ecx, [rbx + V_DATA]
    mov edx, [rbx + V_DATA + 4]
    call b_index
    mov edx, [rbx + V_DATA]
    xor r8d, r8d
    pop rbx
    ret

; teks di memori (ecx = index, edx = variabel) disalin ke tempat sementara -> eax = variabelnya
b_keep:
    push rbx
    push rsi
    mov ebx, ecx
    mov esi, edx
    mov ecx, O_STRCPY
    call nd_new
    mov [rax + N_B], ebx
    mov [rax + N_D], esi
    mov rbx, rax
    call tmp_new
    mov [rbx + N_C], eax
    pop rsi
    pop rbx
    ret

; tempat sementara buat satu teks -> eax = nomor variabelnya
tmp_new:
    mov ecx, [tmp_str]
    lea eax, [rcx + 1]
    mov [tmp_str], eax
    cmp eax, [tmp_max]
    jbe .r
    mov [tmp_max], eax
.r:
    mov eax, dword [g_nvars]
    add eax, ecx
    ret

; node ecx sambungan teks? z kalo iya. rax = alamatnya
is_join:
    PART rax, ecx
    cmp word [rax + V_KIND], VK_EXPR | OP_JOIN << 8
    ret

; node ecx str(x), teks[n], atau char(n)? z kalo iya. rax = alamatnya
is_num_text:
    PART rax, ecx
    cmp word [rax + V_KIND], VK_EXPR | OP_TOSTR << 8
    je .r
    cmp word [rax + V_KIND], VK_EXPR | OP_UTOS << 8
    je .r
    cmp word [rax + V_KIND], VK_EXPR | OP_PACK << 8
    je .r
    cmp word [rax + V_KIND], VK_EXPR | OP_CHAR << 8
.r:
    ret

BSS
tw_head resq 1                  ; per variabel teks: pengisi terakhirnya (1 + statement). -1 = diisi dari fungsi juga
tw_next resq 1                  ; per statement: pengisi sebelumnya
tb_par  resq 1                  ; per variabel: 1 = modal teks yang cuma minjem isi yang dikirim ke sana
tc_var  resq 1                  ; per variabel: 1 = teksnya dipotong / dicari per huruf, jadi rt/cut.asm boleh
                                ; nyatet letaknya. tiap diisi catatannya dikosongin (tc_forget)
CODE

; catet statement mana aja yang ngisi tiap variabel teks
FUNC tx_scan
    mov ecx, dword [g_nvars]
    lea ecx, [rcx * 4 + 16]
    call mem_alloc
    mov [tw_head], rax
    mov ecx, dword [g_nstmt]
    lea ecx, [rcx * 4 + 16]
    call mem_alloc
    mov [tw_next], rax
    xor esi, esi
    xor edi, edi                    ; lagi di badan fungsi: 1 + nomor statement def-nya
    xor r12d, r12d                  ; sampai sini
.l:
    cmp esi, dword [g_nstmt]
    jae .r
    cmp esi, r12d
    jb .in
    xor edi, edi
.in:
    STMT rbx, esi
    movzx eax, word [rbx + S_KIND]
    cmp eax, SK_DEF
    je .def
    cmp eax, SK_DECL
    je .w
    cmp eax, SK_ASSIGN
    je .w
    cmp eax, SK_INPUT
    jne .n
.w:
    mov ecx, [rbx + S_VAR]
    cmp ecx, dword [g_nvars]
    jae .n
    VARP rdx, ecx
    cmp word [rdx + VR_TYPE], TY_STR
    jne .n
    mov rax, [tw_head]
    lea rax, [rax + rcx * 4]
    cmp dword [rdx + VR_FN], 0
    jne .own
    test edi, edi
    jnz .far
.own:
    mov ecx, [rax]
    cmp ecx, -1
    je .n
    mov rdx, [tw_next]
    mov [rdx + rsi * 4], ecx
    lea ecx, [rsi + 1]
    mov [rax], ecx
    jmp .n
.far:
    mov dword [rax], -1
.n:
    inc esi
    jmp .l
.def:
    mov edi, 1
    mov r12d, [rbx + S_PIECES]
    jmp .n
.r:
    ENDF

; modal teks yang isinya ga usah disalin: ga pernah diisi di fungsinya, terus yang dikirim ke sana selalu teks
; konstan atau variabel yang ga mungkin berubah selama fungsinya jalan
FUNC tx_borrow
    mov ecx, dword [g_nvars]
    add ecx, 16
    call mem_alloc
    mov [tb_par], rax
    mov r12, rax
    xor esi, esi
.fn:
    cmp esi, dword [g_nfn]
    jae .calls
    FNP rbx, esi
    inc esi
    test dword [rbx + FN_FLAG], FF_REC
    jnz .fn
    mov edi, [rbx + FN_NPAR]
    mov edx, [rbx + FN_PAR]
    shl rdx, 4
    add rdx, [g_pars]
.p:
    dec edi
    js .fn
    mov eax, [rdx + PR_VAR]
    mov ecx, [rdx + PR_TYPE]
    add rdx, PR_SIZE
    cmp ecx, TY_STR
    jne .p
    mov r8, [tw_head]
    cmp dword [r8 + rax * 4], 0
    jne .p
    mov byte [r12 + rax], 1
    jmp .p
.calls:
    xor esi, esi
.n:
    cmp esi, dword [g_nparts]
    jae .r
    PART rbx, esi
    inc esi
    cmp byte [rbx + V_KIND], VK_CALL
    jne .n
    FNP rdi, [rbx + V_DATA]
    mov r13d, [rdi + FN_PAR]
    shl r13, 4
    add r13, [g_pars]
    mov r14d, [rdi + FN_NPAR]
    mov r15d, [rbx + V_DATA + 4]
.arg:
    dec r14d
    js .n
    mov eax, [r13 + PR_DEF]
    cmp r15d, NO_EXPR
    je .have
    PART rcx, r15d
    mov eax, [rcx + V_DATA]
    mov r15d, [rcx + V_DATA + 4]
.have:
    mov edi, [r13 + PR_VAR]
    mov ecx, [r13 + PR_TYPE]
    add r13, PR_SIZE
    cmp ecx, TY_STR
    jne .arg
    cmp eax, NO_EXPR
    je .no
    PART rdx, eax
    movzx ecx, byte [rdx + V_KIND]
    cmp ecx, VK_VAR
    jb .arg
    ja .no
    mov eax, [rdx + V_DATA]
    mov r8, [tw_head]
    cmp dword [r8 + rax * 4], -1
    jne .arg
.no:
    mov byte [r12 + rdi], 0
    jmp .arg
.r:
    ENDF

; fungsi ditempel: modal yang cuma minjem itu sama aja kayak yang dikirim, jadi selama badannya dibangun semua
; node yang nyebut modalnya dituker jadi yang dikirim. ga ada yang disalin, yang konstan ketauan isinya
BSS
tb_use  resq 1                  ; per modal: node pertama yang nyebut dia + 1
tb_next resq 1                  ; per node: node berikutnya + 1, terus V_DATA + 4 aslinya
tb_bad  resq 1                  ; per modal: 1 = ga bisa dituker, 2 = ga bisa dituker sama yang konstan
in_stk  resq 1                  ; fungsi yang lagi ditempel, dari yang paling luar
in_n    resd 1
CODE
FUNC tx_uses
    mov ecx, dword [g_nvars]
    lea ecx, [rcx + rcx * 4 + 16]
    call mem_alloc
    mov [tb_use], rax
    mov r12, rax
    mov ecx, dword [g_nvars]
    lea r13, [rax + rcx * 4]
    mov [tb_bad], r13
    mov ecx, dword [g_nparts]
    lea ecx, [rcx * 8 + 16]
    call mem_alloc
    mov [tb_next], rax
    mov r14, rax
    mov ecx, dword [g_nfn]
    lea ecx, [rcx * 4 + 16]
    call mem_alloc
    mov [in_stk], rax
    mov r15, [tb_par]
    xor esi, esi
.n:
    cmp esi, dword [g_nparts]
    jae .pieces
    PART rbx, esi
    inc esi
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_EXPR
    je .base
    cmp eax, VK_VAR
    jne .n
    mov eax, [rbx + V_DATA]
    cmp byte [r15 + rax], 0
    je .n
    mov ecx, [r12 + rax * 4]
    mov [r14 + rsi * 8 - 8], ecx
    mov ecx, [rbx + V_DATA + 4]
    mov [r14 + rsi * 8 - 4], ecx
    mov [r12 + rax * 4], esi
    jmp .n
    ; diambil hurufnya, dipotong, dicari isinya, dijadiin angka: yang konstan malah harus ditaruh dulu tiap kali
.base:
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_TOINT
    jb .n
    cmp eax, OP_NUM
    ja .n
    cmp eax, OP_SLEN
    je .n
    cmp eax, OP_SIZE
    je .n
    PART rcx, [rbx + V_DATA]
    cmp byte [rcx + V_KIND], VK_VAR
    jne .n
    mov eax, [rcx + V_DATA]
    or byte [r13 + rax], 2
    jmp .n
.pieces:
    xor esi, esi
.p:
    cmp esi, dword [g_npieces]
    jae .r
    mov ebx, esi
    shl rbx, 4
    add rbx, [g_pieces]
    inc esi
    cmp dword [rbx + P_KIND], PK_STR
    jne .p
    mov eax, [rbx + P_A]
    or byte [r13 + rax], 1
    jmp .p
.r:
    ENDF

; modal ecx dituker sama node edx. nz kalo bisa
FUNC tb_alias
    mov esi, ecx
    PART rbx, edx
    mov rax, [tb_par]
    cmp byte [rax + rsi], 0
    je .no
    mov rax, [tb_bad]
    movzx edx, byte [rax + rsi]
    test edx, 1
    jnz .no
    ; yang punya salinan huruf (flat_vars) tetep pake punyanya sendiri
    mov rax, [flat_of]
    test rax, rax
    jz .kind
    cmp dword [rax + rsi * 4], 0
    jne .no
.kind:
    movzx edi, byte [rbx + V_KIND]
    cmp edi, VK_VAR
    je .go
    cmp edi, VK_STR
    jne .no
    test edx, edx
    jnz .no
.go:
    mov r12d, [rbx + V_DATA]
    mov r13d, [rbx + V_DATA + 4]
    mov rax, [tb_use]
    mov ecx, [rax + rsi * 4]
    mov r8, [tb_next]
.l:
    test ecx, ecx
    jz .yes
    dec ecx
    PART rax, ecx
    mov edx, edi
    mov [rax + V_KIND], dl
    mov [rax + V_DATA], r12d
    mov [rax + V_DATA + 4], r13d
    mov ecx, [r8 + rcx * 8]
    jmp .l
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    test eax, eax
    ENDF

; dibalikin lagi
FUNC tb_back
    mov esi, ecx
    mov rax, [tb_use]
    mov ecx, [rax + rsi * 4]
    mov r8, [tb_next]
.l:
    test ecx, ecx
    jz .r
    dec ecx
    PART rax, ecx
    mov byte [rax + V_KIND], VK_VAR
    mov [rax + V_DATA], esi
    mov edx, [r8 + rcx * 8 + 4]
    mov [rax + V_DATA + 4], edx
    mov ecx, [r8 + rcx * 8]
    jmp .l
.r:
    ENDF

; isi tc_var. teks yang dipinjem modal yang ditandain ikut ditandain: isinya sama
FUNC tx_marks
    mov ecx, dword [g_nvars]
    add ecx, 16
    call mem_alloc
    mov [tc_var], rax
    cmp dword [g_cut], 0
    je .r
    mov r12, rax
    xor esi, esi
.n:
    cmp esi, dword [g_nparts]
    jae .more
    PART rbx, esi
    inc esi
    cmp byte [rbx + V_KIND], VK_EXPR
    jne .n
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_CUT
    je .op
    cmp eax, OP_FIND
    jne .n
.op:
    PART rcx, [rbx + V_DATA]
    cmp byte [rcx + V_KIND], VK_VAR
    jne .n
    mov eax, [rcx + V_DATA]
    mov byte [r12 + rax], 1
    jmp .n
.more:
    xor esi, esi
    xor r13d, r13d
.c:
    cmp esi, dword [g_nparts]
    jae .round
    PART rbx, esi
    inc esi
    cmp byte [rbx + V_KIND], VK_CALL
    jne .c
    FNP rdi, [rbx + V_DATA]
    mov r14d, [rdi + FN_PAR]
    shl r14, 4
    add r14, [g_pars]
    mov r15d, [rbx + V_DATA + 4]
.arg:
    cmp r15d, NO_EXPR
    je .c
    PART rcx, r15d
    mov r15d, [rcx + V_DATA + 4]
    PART rdx, [rcx + V_DATA]
    mov eax, [r14 + PR_VAR]
    add r14, PR_SIZE
    cmp byte [rdx + V_KIND], VK_VAR
    jne .arg
    mov rcx, [tb_par]
    cmp byte [rcx + rax], 0
    je .arg
    cmp byte [r12 + rax], 0
    je .arg
    mov eax, [rdx + V_DATA]
    cmp byte [r12 + rax], 0
    jne .arg
    mov byte [r12 + rax], 1
    inc r13d
    jmp .arg
.round:
    test r13d, r13d
    jnz .more
.r:
    ENDF

; teks ecx dibaca di sini: marker loop paling luar yang ga ngubah isinya -> eax, 0 = ga ada
FUNC tx_home
    xor r12d, r12d
    cmp ecx, dword [g_nvars]
    jae .r
    VARP rbx, ecx
    mov rax, [tw_head]
    mov r13d, [rax + rcx * 4]
    cmp r13d, -1
    je .r
    mov r14d, 200
    mov esi, [rg_cur]
.up:
    ND rdi, esi
    cmp dword [rdi + RG_LOOP], 0
    je .par
    mov ecx, [rdi + RG_S0]
    mov edx, [rdi + RG_S1]
    ; punya fungsi: loop yang di luar fungsinya ga keitung
    mov eax, [rbx + VR_FN]
    test eax, eax
    jz .list
    dec eax
    mov r9d, eax
    FNP rax, eax
    mov eax, [rax + FN_STMT]
    cmp ecx, eax
    jbe .out
    STMT rax, eax
    cmp ecx, [rax + S_PIECES]
    jb .list
    ; kecuali loop punya fungsi yang lagi ditempel di dalemnya (tb_alias)
.out:
    mov r8d, [in_n]
.in:
    dec r8d
    js .r
    mov rax, [in_stk]
    mov eax, [rax + r8 * 4]
    cmp eax, r9d
    je .r
    FNP rax, eax
    mov eax, [rax + FN_STMT]
    cmp ecx, eax
    jbe .in
    STMT rax, eax
    cmp ecx, [rax + S_PIECES]
    jae .in
.list:
    mov eax, r13d
.w:
    test eax, eax
    jz .free
    dec eax
    cmp eax, ecx
    jb .free
    cmp eax, edx
    jb .r
    dec r14d
    js .r
    mov r8, [tw_next]
    mov eax, [r8 + rax * 4]
    jmp .w
.free:
    mov r12d, [rdi + RG_LOOP]
.par:
    mov esi, [rdi + RG_PAR]
    test esi, esi
    jnz .up
.r:
    mov eax, r12d
    ENDF

; sambungan node r8d disusun langsung di teks (ecx = index, edx = variabel)
FUNC b_join, 8
    mov esi, ecx
    mov edi, edx
    PART rbx, r8d
    ; yang paling kiri jadi isinya dulu
    mov ecx, [rbx + V_DATA]
    call is_join
    jne .first
    mov r8d, ecx
    mov ecx, esi
    mov edx, edi
    call b_join
    jmp .rest
.first:
    ; udah di situ dari tadi?
    mov r12d, ecx
    cmp [rax + V_DATA], edi
    jne .set
    cmp byte [rax + V_KIND], VK_VAR
    je .rest
    cmp byte [rax + V_KIND], VK_ELEM
    jne .set
    mov ecx, edi
    mov edx, [rax + V_DATA + 4]
    call b_index
    cmp eax, esi
    je .rest
.set:
    mov ecx, esi
    mov edx, edi
    mov r8d, r12d
    mov dword [bs_part], 1
    call b_strset
.rest:
    mov ecx, [rbx + V_DATA + 4]
    call .tail
    ENDF
; node ecx ditempel di belakangnya
.tail:
    call is_join
    jne .leaf
    push rcx
    push rcx
    mov ecx, [rax + V_DATA]
    call .tail
    pop rcx
    pop rcx
    PART rax, ecx
    mov ecx, [rax + V_DATA + 4]
    jmp .tail
.leaf:
    call is_num_text
    jne .leaf_str
    mov r8d, ecx
    mov ecx, esi
    mov edx, edi
    xor r9d, r9d
    jmp b_txnum
.leaf_str:
    call b_str
    mov r12d, eax
    mov r13d, edx
    mov r14d, r8d
    mov ecx, O_STRADD
    call nd_new
    mov [rax + N_A], esi
    mov [rax + N_C], edi
    mov [rax + N_D], r12d
    mov [rax + N_W], r13d
    mov [rax + N_AUX], r14w
    mov ecx, [bl_line]
    mov [rax + N_HI], ecx
    test r14d, r14d
    jnz .l_r
    mov [rax + N_B], r12d
    mov [rax + N_D], r13d
.l_r:
    ret

; sambungan node ecx bisa langsung disusun di variabel edx? eax = 1 kalo iya: yang manggil fungsi cuma
; yang paling kiri, terus selain itu ga ada yang baca variabelnya
FUNC join_safe
    mov edi, edx
    PART rbx, ecx
.l:
    mov ecx, [rbx + V_DATA]
    call is_join
    mov rsi, rax
    jne .first
    call .right
    mov rbx, rsi
    jnz .l
    jmp .no
.first:
    cmp byte [rsi + V_KIND], VK_CALL
    je .second
    mov rcx, rsi
    call has_call
    jnz .no
    ; s + s: yang kanan dibaca sebelum ada yang berubah
    cmp byte [rsi + V_KIND], VK_VAR
    jne .second
    cmp [rsi + V_DATA], edi
    jne .second
    PART rcx, [rbx + V_DATA + 4]
    cmp byte [rcx + V_KIND], VK_VAR
    jne .second
    cmp [rcx + V_DATA], edi
    je .yes
.second:
    call .right
    jz .no
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; yang kanan dari rbx ga manggil fungsi, ga baca variabel edi? nz kalo iya
.right:
    PART rcx, [rbx + V_DATA + 4]
    call has_call
    jnz .calls
    mov ecx, [rbx + V_DATA + 4]
    jmp .reads
.calls:
    xor eax, eax
    test eax, eax
    ret
; node ecx ga baca variabel edi? nz kalo iya
.reads:
    PART rax, ecx
    movzx edx, byte [rax + V_KIND]
    cmp edx, VK_EXPR
    je .both
    cmp edx, VK_ELEM
    je .elem
    cmp edx, VK_VAR
    jne .free
    cmp [rax + V_DATA], edi
    ret
    ; indexnya bisa baca teks juga: t[s.len]
.elem:
    cmp [rax + V_DATA], edi
    je .rd_r
    mov ecx, [rax + V_DATA + 4]
    jmp .reads
.both:
    cmp byte [rax + V_NEG], OP_NEG
    je .one
    push rcx
    push rcx
    mov ecx, [rax + V_DATA]
    call .reads
    pop rcx
    pop rcx
    jz .rd_r
    PART rax, ecx
    mov ecx, [rax + V_DATA + 4]
    jmp .reads
.one:
    mov ecx, [rax + V_DATA]
    jmp .reads
.rd_r:
    ret
.free:
    mov eax, 1
    test eax, eax
    ret

; isi teks: ecx = index tujuan (0 = variabel biasa), edx = variabel tujuan, r8d = node nilai (-1 = null)
FUNC b_strset, 16
    mov esi, ecx
    mov edi, edx
    mov eax, [tmp_str]
    mov [L(0)], eax
    mov eax, [bs_part]
    mov [L(4)], eax
    xor eax, eax
    mov [bs_part], eax
    xor edx, edx
    cmp r8d, -1
    je .null
    mov ebx, r8d
    mov ecx, r8d
    call is_join
    jne .value
    mov edx, edi
    call join_safe
    test eax, eax
    jz .value
    mov ecx, esi
    mov edx, edi
    mov r8d, ebx
    call b_join
    jmp .r
.value:
    mov ecx, ebx
    call is_num_text
    jne .text
    mov ecx, esi
    mov edx, edi
    mov r8d, ebx
    mov r9d, SA_SET
    call b_txnum
    jmp .r
.text:
    mov ecx, ebx
    call b_str
    cmp r8d, 1
    je .lit
    ja .null
    mov r12d, eax
    mov r13d, edx
    ; udah di situ
    cmp edx, edi
    jne .copy
    cmp eax, esi
    je .r
.copy:
    mov ecx, O_STRCPY
    call nd_new
    mov [rax + N_B], r12d
    mov [rax + N_D], r13d
    ; hasil sambungan, hasil fungsi, sama variabel fungsi yang di-return ga dibaca lagi abis ini:
    ; tukeran aja
    ; (potongan teks itu bukan salinan)
    PART rcx, ebx
    cmp byte [rcx + V_KIND], VK_EXPR
    je .move_expr
    cmp byte [rcx + V_KIND], VK_CALL
    je .move
    cmp byte [rcx + V_KIND], VK_VAR
    jne .dst
    cmp dword [L(4)], 0
    jne .dst
    mov ecx, [b_fn]
    test ecx, ecx
    jz .dst
    VARP rdx, r13d
    cmp [rdx + VR_FN], ecx
    jne .dst
    mov rdx, [tb_par]
    cmp byte [rdx + r13], 0
    jne .dst
    dec ecx
    FNP rcx, ecx
    cmp [rcx + FN_RVAR], edi
    jne .dst
.move_expr:
    cmp byte [rcx + V_NEG], OP_CUT
    jae .dst
.move:
    mov word [rax + N_AUX], 1
    jmp .dst
.null:
    mov ecx, O_STRSET
    call nd_new
    mov word [rax + N_AUX], 1
    jmp .dst
.lit:
    mov r12d, eax
    mov r13d, edx
    mov ecx, O_STRSET
    call nd_new
    mov [rax + N_D], r12d
    mov [rax + N_W], r13d
.dst:
    mov [rax + N_A], esi
    mov [rax + N_C], edi
.r:
    mov eax, [L(0)]
    mov [tmp_str], eax
    ENDF

; ---- kondisi

; ecx = node perbandingan -> eax = nilai 0/1
FUNC b_leaf, 32
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_CMP
    je .cmp
    call b_expr
    jmp .r
.cmp:
    mov edx, [tr_known]
.known:
    test edx, edx
    jz .unknown
    ND rdx, edx
    cmp [rdx + TR_LEAF], ecx
    mov ecx, [rdx + TR_INV]
    je .fixed
    mov edx, [rdx + TR_NEXT]
    mov rcx, rbx
    sub rcx, [g_parts]
    shr ecx, 4
    jmp .known
.fixed:
    call mk_const
    jmp .r
.unknown:
    mov esi, [rbx + V_DATA]
    mov edi, [rbx + V_DATA + 4]
    movzx r12d, byte [rbx + V_NEG]
    mov ecx, esi
    call is_str
    test eax, eax
    jnz .str
    mov ecx, edi
    call is_str
    test eax, eax
    jnz .str
    cmp byte [rbx + V_TYPE], TY_FLOAT
    je .float
    mov ecx, esi
    call b_expr
    mov esi, eax
    mov ecx, edi
    call b_expr
    mov r8d, eax
    lea eax, [r12d - 1]
    lea rcx, [cmp_conds]
    movzx ecx, byte [rcx + rax]
    shl ecx, 8
    or ecx, O_CMP
    mov edx, esi
    xor r9d, r9d
    call mk
    jmp .r
.float:
    mov ecx, esi
    call b_flt
    mov esi, eax
    mov ecx, edi
    call b_flt
    mov edi, eax
    ; bekas 'not' (CMP_FLIP): yang dibandingin aslinya kebalikannya, soalnya nan bikin
    ; "bukan <" ga sama kayak ">="
    mov eax, r12d
    and eax, 7
    test r12d, CMP_FLIP
    jz .f_op
    neg eax
    add eax, 9
    cmp eax, 7
    jb .f_op
    sub eax, 6
.f_op:
    dec eax
    lea rcx, [fcmp_conds]
    movzx ecx, byte [rcx + rax]
    ; > sama >= dibalik operandnya
    test ecx, 8
    jz .f_go
    xchg esi, edi
    and ecx, 7
.f_go:
    shr r12d, 3
    xor ecx, r12d
    shl ecx, 8
    or ecx, O_FCMP
    mov edx, esi
    mov r8d, edi
    xor r9d, r9d
    call mk
    jmp .r
.str:
    ; huruf teks lawan huruf lagi atau konstanta: cukup kodenya yang dibandingin
    mov ecx, esi
    call .is_char
    je .char
    mov ecx, edi
    call .is_char
    jne .plain
    ; yang kiri selain konstanta (hasil fungsi misalnya) tetep dihitung duluan
    PART rax, esi
    cmp byte [rax + V_KIND], VK_STR
    je .turn
    cmp byte [rax + V_KIND], VK_NULL
    jne .plain
.turn:
    xchg esi, edi
.char:
    PART rax, edi
    movzx r13d, byte [rax + V_KIND]
    cmp r13d, VK_STR
    je .char_go
    cmp r13d, VK_NULL
    je .char_go
    mov ecx, edi
    call .is_char
    jne .plain
.char_go:
    mov ecx, esi
    call b_char
    mov esi, eax
    cmp r13d, VK_EXPR
    je .two_char
    mov eax, -1
    cmp r13d, VK_NULL
    je .char_c
    mov ecx, edi
    call char_code
.char_c:
    mov ecx, eax
    cmp eax, -1
    je .char_no
    call mk_const
    jmp .char_cmp
    ; bukan satu huruf: pasti beda
.char_no:
    xor ecx, ecx
    call mk_const
    jmp .sense
.two_char:
    mov ecx, edi
    call b_char
.char_cmp:
    MK O_CMP, esi, eax, 0, C_EQ
    jmp .sense
.is_char:
    PART rax, ecx
    cmp word [rax + V_KIND], VK_EXPR | OP_CHAR << 8
    ret
.plain:
    cmp dword [g_cut], 0
    je .plain_go
    mov ecx, esi
    mov edx, edi
    call b_at
    test eax, eax
    jnz .sense
.plain_go:
    ; yang di memori ditaruh di kiri
    mov eax, [tmp_str]
    mov [L(12)], eax
    mov ecx, esi
    call b_str
    mov [L(0)], eax
    mov [L(4)], edx
    mov [L(8)], r8d
    or r8d, [g_ncalls]
    test r8d, r8d
    jnz .str_left
.str_right:
    mov ecx, edi
    call b_str
    mov ecx, [L(12)]
    mov [tmp_str], ecx
    cmp dword [L(8)], 0
    je .left_mem
    test r8d, r8d
    jnz .two_const
    mov ecx, [L(0)]
    mov [L(0)], eax
    mov eax, ecx
    mov ecx, [L(4)]
    mov [L(4)], edx
    mov edx, ecx
    mov r8d, [L(8)]
.left_mem:
    mov esi, eax
    mov edi, edx
    mov r13d, r8d
    mov ecx, O_STREQ
    call nd_new
    mov [rax + N_AUX], r13w
    mov ecx, [L(0)]
    mov [rax + N_A], ecx
    mov ecx, [L(4)]
    mov [rax + N_C], ecx
    mov dword [rax + N_LO], 0
    mov dword [rax + N_HI], 1
    cmp r13d, 1
    je .right_lit
    mov [rax + N_B], esi
    mov [rax + N_D], edi
    jmp .eq_done
.right_lit:
    mov [rax + N_D], esi
    mov [rax + N_W], edi
.eq_done:
    mov eax, edx
.sense:
    cmp r12d, CMP_IS
    je .r
    mov esi, eax
    xor ecx, ecx
    call mk_const
    MK O_CMP, esi, eax, 0, C_EQ
    jmp .r
.two_const:
    ; dua-duanya konstanta: sama kalo jenis, posisi, sama panjangnya sama (pool udah unik)
    xor ecx, ecx
    cmp r8d, [L(8)]
    jne .tc
    cmp eax, [L(0)]
    jne .tc
    cmp edx, [L(4)]
    jne .tc
    mov ecx, 1
.tc:
    call mk_const
    jmp .sense
.str_left:
    ; yang kanan manggil fungsi: yang kiri bisa keburu berubah
    cmp dword [L(8)], 0
    jne .str_right
    PART rcx, edi
    call has_call
    jz .str_right
    mov ecx, [L(0)]
    mov edx, [L(4)]
    call b_keep
    mov dword [L(0)], 0
    mov [L(4)], eax
    jmp .str_right
.r:
    ENDF

RODATA
cmp_conds db C_EQ, C_NE, C_LT, C_GT, C_LE, C_GE
fcmp_conds db FC_EQ, FC_EQ + 1, FC_LT, FC_LT + 8, FC_LE, FC_LE + 8
CODE_AFTER_RODATA

; node ecx teks?
is_str:
    PART rax, ecx
    movzx edx, byte [rax + V_KIND]
    cmp edx, VK_STR
    je .yes
    cmp edx, VK_NULL
    je .yes
    cmp edx, VK_VAR
    je .var
    cmp edx, VK_CALL
    je .call
    cmp edx, VK_EXPR
    je .expr
    cmp edx, VK_ELEM
    jne .no
.var:
    mov eax, [rax + V_DATA]
    VARP rax, eax
    cmp word [rax + VR_TYPE], TY_STR
    je .yes
.no:
    xor eax, eax
    ret
.expr:
    movzx edx, byte [rax + V_NEG]
    cmp edx, OP_JOIN
    je .yes
    cmp edx, OP_TOSTR
    je .yes
    cmp edx, OP_UTOS
    je .yes
    cmp edx, OP_PACK
    je .yes
    cmp edx, OP_CHAR
    je .yes
    cmp edx, OP_CUT
    je .yes
    cmp edx, OP_CUTB
    je .yes
    jmp .no
.call:
    FNP rax, [rax + V_DATA]
    cmp dword [rax + FN_TYPE], TY_STR
    jne .no
.yes:
    mov eax, 1
    ret

BSS
cc_call resd 1                  ; 1 = kondisi di kirinya manggil fungsi, isi variabel bisa udah beda
cc_mod  resd 1                  ; kondisinya bakal dihitung lagi di ujung putaran: cap di v_mark punya variabel yang
                                ; diisi loopnya. index yang ikut berubah di situ belum tentu masih di dalam array
CODE

; index di node ecx ikut berubah selama loop (cc_mod)? eax = 0 kalo engga
cc_moves:
    push rbx
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_INT
    je .no
    cmp eax, VK_VAR
    je .var
    cmp eax, VK_EXPR
    jne .r
    cmp byte [rbx + V_NEG], OP_NEG
    ja .r
    je .one
    mov ecx, [rbx + V_DATA + 4]
    call cc_moves
    test eax, eax
    jnz .r
.one:
    mov ecx, [rbx + V_DATA]
    pop rbx
    jmp cc_moves
.var:
    mov ecx, [rbx + V_DATA]
    mov rax, [v_mark]
    mov eax, [rax + rcx * 4]
    cmp eax, [cc_mod]
    je .r
.no:
    xor eax, eax
.r:
    pop rbx
    ret

; ecx = node kondisi, edx = 1 kalo pasti dievaluasi. eax = ongkosnya, >= 100 kalo ga boleh
; dihitung duluan (bisa error, atau kemahalan)
FUNC cond_cost, 16
    PART rbx, ecx
    mov esi, edx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_AND
    je .pair
    cmp eax, VK_OR
    je .pair
    cmp eax, VK_CMP
    je .cmp
    cmp eax, VK_EXPR
    je .expr
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_CALL
    je .call
    xor eax, eax
    cmp byte [rbx + V_KIND], VK_VAR
    jne .r
    mov ecx, [rbx + V_DATA]
    VARP rcx, ecx
    cmp word [rcx + VR_TYPE], TY_STR
    je .bad
    jmp .r
.pair:
    mov ecx, [rbx + V_DATA]
    mov edx, esi
    call cond_cost
    cmp eax, 12
    ja .r
    mov edi, eax
    mov r12d, [cc_call]
    test esi, esi
    jz .right
    PART rcx, [rbx + V_DATA]
    call has_call
    test eax, eax
    jz .right
    mov dword [cc_call], 1
.right:
    mov ecx, [rbx + V_DATA + 4]
    xor edx, edx
    call cond_cost
    mov [cc_call], r12d
    lea eax, [rax + rdi + 1]
    jmp .r
.elem:
    ; elemen array boleh dibaca duluan kalo indexnya udah pasti di dalam
    test esi, esi
    jnz .free
    cmp dword [cc_call], 0
    je .el_go
    PART rax, [rbx + V_DATA + 4]
    cmp byte [rax + V_KIND], VK_INT
    jne .bad
.el_go:
    mov ecx, [rbx + V_DATA]
    VARP rax, ecx
    cmp word [rax + VR_TYPE], TY_STR
    je .bad
    mov r12d, [rax + VR_ALEN]
    cmp dword [cc_mod], 0
    je .el_cost
    mov ecx, [rbx + V_DATA + 4]
    call cc_moves
    test eax, eax
    jnz .bad
.el_cost:
    mov ecx, [rbx + V_DATA + 4]
    xor edx, edx
    call cond_cost
    cmp eax, 12
    ja .bad
    mov edi, eax
    mov ecx, [rbx + V_DATA + 4]
    call b_expr
    mov ecx, eax
    add rax, [ir]
    cmp dword [rax + N_LO], 1
    jl .check
    cmp [rax + N_HI], r12d
    jle .inside
.check:
    ; loop versi tanpa cek: indexnya udah dicek sebelum loopnya mulai
    cmp dword [fc_phi], 0
    je .bad
    mov edx, r12d
    call fc_try
    test eax, eax
    jz .bad
.inside:
    lea eax, [rdi + 2]
    jmp .r
.cmp:
    test esi, esi
    jnz .free
    ; teks cuma boleh huruf lawan huruf atau konstanta
    mov ecx, [rbx + V_DATA]
    call .text_kind
    mov edi, eax
    mov ecx, [rbx + V_DATA + 4]
    call .text_kind
    cmp eax, 3
    je .bad
    cmp edi, 3
    je .bad
    cmp eax, 1
    je .cmp_ok
    cmp edi, 1
    je .cmp_ok
    mov ecx, [rbx + V_DATA]
    call is_str
    test eax, eax
    jnz .bad
    mov ecx, [rbx + V_DATA + 4]
    call is_str
    test eax, eax
    jnz .bad
.cmp_ok:
    mov ecx, [rbx + V_DATA]
    xor edx, edx
    call cond_cost
    mov edi, eax
    mov ecx, [rbx + V_DATA + 4]
    xor edx, edx
    call cond_cost
    lea eax, [rax + rdi + 1]
    jmp .r
.expr:
    test esi, esi
    jnz .free
    mov edi, 1
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_DIV
    je .div
    cmp eax, OP_MOD
    je .div
    cmp eax, OP_UDIV
    je .div
    cmp eax, OP_UMOD
    je .div
    cmp eax, OP_NEG
    je .one
    cmp eax, OP_CHAR
    je .char
    cmp eax, OP_BYTE
    je .char
    cmp eax, OP_BAND
    jae .two
    cmp eax, OP_RAND
    jae .bad
    jmp .two
    ; huruf teks cuma bisa di loop versi tanpa cek
.char:
    cmp dword [fc_phi], 0
    je .bad
    mov eax, [cc_call]
    or eax, [cc_mod]
    test eax, eax
    jnz .bad
    mov ecx, [rbx + V_DATA + 4]
    xor edx, edx
    call cond_cost
    cmp eax, 12
    ja .bad
    mov edi, eax
    mov dword [tx_probe], 1
    mov rcx, rbx
    sub rcx, [g_parts]
    shr ecx, 4
    cmp byte [rbx + V_NEG], OP_BYTE
    jne .ch_go
    call b_byte
    jmp .ch_got
.ch_go:
    call b_char
.ch_got:
    test eax, eax
    jz .bad
    jmp .inside
; teks di node ecx: eax = 0 bukan teks, 1 huruf, 2 konstanta, 3 lainnya
.text_kind:
    PART rax, ecx
    cmp word [rax + V_KIND], VK_EXPR | OP_CHAR << 8
    je .tk_char
    cmp byte [rax + V_KIND], VK_STR
    je .tk_const
    cmp byte [rax + V_KIND], VK_NULL
    je .tk_const
    call is_str
    neg eax
    and eax, 3
    ret
.tk_char:
    mov eax, 1
    ret
.tk_const:
    mov eax, 2
    ret
.div:
    PART rcx, [rbx + V_DATA + 4]
    cmp byte [rcx + V_KIND], VK_INT
    jne .bad
    mov edi, 5
.two:
    mov ecx, [rbx + V_DATA + 4]
    xor edx, edx
    call cond_cost
    add edi, eax
.one:
    mov ecx, [rbx + V_DATA]
    xor edx, edx
    call cond_cost
    add eax, edi
    jmp .r
.call:
    test esi, esi
    jz .bad
.free:
    xor eax, eax
    jmp .r
.bad:
    mov eax, 100
.r:
    cmp eax, 100
    jbe .cap
    mov eax, 100
.cap:
    ENDF

; ecx = node kondisi yang boleh dihitung penuh -> eax = nilai 0/1
FUNC b_cond
    PART rbx, ecx
    movzx esi, byte [rbx + V_KIND]
    cmp esi, VK_AND
    je .pair
    cmp esi, VK_OR
    je .pair
    call b_leaf
    jmp .r
.pair:
    mov ecx, [rbx + V_DATA]
    call b_cond
    mov edi, eax
    call if_line
    mov ecx, [rbx + V_DATA + 4]
    call b_cond
    mov r8d, eax
    mov ecx, O_AND
    cmp esi, VK_AND
    je .mk
    mov ecx, O_OR
.mk:
    mov edx, edi
    xor r9d, r9d
    call mk
.r:
    ENDF

; lompat ke ujung frame r8 kalo kondisi ecx == edx, selain itu lanjut
FUNC b_jump_if
    PART rbx, ecx
    mov r12d, ecx
    mov esi, edx
    mov rdi, r8
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_AND
    je .and
    cmp eax, VK_OR
    je .or
.value:
    mov ecx, r12d
    call b_cond
    mov ecx, eax
    call cond_known
    test esi, esi
    jnz .go
    mov ebx, eax
    xor ecx, ecx
    call mk_const
    MK O_CMP, ebx, eax, 0, C_EQ
.go:
    mov ecx, eax
    mov rdx, rdi
    call b_br_if
    jmp .r
.and:
    xor r13d, r13d
    jmp .pair
.or:
    mov r13d, 1
.pair:
    cmp word [rbx + V_KIND], VK_AND | AND_JUMP << 8
    je .each
    mov ecx, r12d
    mov edx, 1
    call cond_cost
    cmp eax, 12
    jbe .value
.each:
    cmp esi, r13d
    jne .split
    mov ecx, [rbx + V_DATA]
    mov edx, esi
    mov r8, rdi
    call b_jump_if
    cmp dword [dead], 0
    jne .r
    call if_line
    mov ecx, [rbx + V_DATA + 4]
    mov edx, esi
    mov r8, rdi
    call b_jump_if
    jmp .r
.split:
    mov edx, [bj_n]
    mov r8d, [bj_slots]
    call b_block
    mov r8, rax
    mov ecx, [rbx + V_DATA]
    mov edx, r13d
    call b_jump_if
    cmp dword [dead], 0
    jne .joined
    call if_line
    mov ecx, [rbx + V_DATA + 4]
    mov edx, esi
    mov r8, rdi
    call b_jump_if
.joined:
    call b_endblock
.r:
    ENDF

; ---- statement

; if di statement ebx. balik eax = statement sesudah semuanya
FUNC b_ifstmt, 32
    mov r13d, ecx
    STMT r12, ecx
    mov r14d, [r12 + S_PIECES]      ; ujung cabang benar
    mov r15d, r14d                  ; ujung semuanya
    mov dword [L(0)], 0
    mov dword [L(24)], 0
    mov eax, r14d
    cmp rax, [g_nstmt]
    jae .no_else
    STMT rax, r14d
    cmp word [rax + S_KIND], SK_ELSE
    jne .no_else
    cmp [rax + S_VAR], r13d
    jne .no_else
    mov dword [L(0)], 1
    mov r15d, [rax + S_PIECES]
.no_else:
    mov eax, [r12 + S_PARTS]
    mov rcx, [g_roots]
    mov ebx, [rcx + rax * 4]
    cmp word [r12 + S_MODE], 0
    je .normal
    ; ditandain wh_mark, atau punya while: kondisinya salah = keluar dari loopnya
    mov ecx, r13d
    call calls_in
    test eax, eax
    jz .f_top
    call .call_slots
.f_top:
    mov r8, [cf_top]
.f_loop:
    cmp dword [r8 + CF_KIND], 2
    je .f_go
    sub r8, CF_SIZE
    jmp .f_loop
.f_go:
    mov ecx, ebx
    xor edx, edx
    call b_jump_if
    cmp dword [L(24)], 0
    je .f_body
    mov eax, [L(16)]
    mov [bj_n], eax
    mov eax, [L(20)]
    mov [bj_slots], eax
.f_body:
    lea ecx, [r13d + 1]
    mov edx, r14d
    call b_range
    jmp .r
.normal:
    PART rax, ebx
    lea ecx, [r13d + 1]
    cmp word [rax + V_KIND], VK_AND | AND_JUMP << 8
    je .jumps_go
    mov ecx, ebx
    call ip_guard
    test eax, eax
    jz .whole
    mov ecx, r13d
    mov edx, r14d
    mov r8d, r15d
    call ip_try
    test eax, eax
    jnz .r
.whole:
    mov ecx, ebx
    mov edx, 1
    call cond_cost
    cmp eax, 12
    ja .jumps
    mov ecx, ebx
    call b_cond
    mov ecx, eax
    call cond_known
    mov ebx, eax
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .branch
    ; udah pasti: cuma satu cabang yang jadi kode
    cmp dword [rax + N_LO], 0
    je .const_else
    lea ecx, [r13d + 1]
    mov edx, r14d
    call b_range
    jmp .r
.const_else:
    cmp dword [L(0)], 0
    je .r
    lea ecx, [r14d + 1]
    mov edx, r15d
    call b_range
    jmp .r
.branch:
    call pile_next
    lea ecx, [r13d + 1]
    mov edx, r15d
    mov r8d, -1
    call scan_mod
    mov ecx, ebx
    mov r8d, eax
    call b_if
    ; dari if_join: ditandain
    mov ecx, [r12 + S_PARTS]
    mov rdx, [g_roots]
    mov ecx, [rdx + rcx * 4]
    PART rcx, ecx
    cmp byte [rcx + V_KIND], VK_AND
    jne .single
    movzx ecx, byte [rcx + V_NEG]
    mov eax, [rax + CF_MARK]
    add rax, [ir]
    mov [rax + N_AUX], cx
.single:
    lea ecx, [r13d + 1]
    mov edx, r14d
    call b_range
    call b_else
    cmp dword [L(0)], 0
    je .end
    lea ecx, [r14d + 1]
    mov edx, r15d
    call b_range
.end:
    call b_endif
    jmp .r
.jumps:
    ; isinya cuma beberapa simpanan: dibangun bertingkat
    mov ecx, r13d
    mov edx, r14d
    mov r8d, r15d
    call ip_try
    test eax, eax
    jnz .r
    ; and/or panjang atau yang urutannya penting: pakai lompatan
    mov ecx, r13d
    call calls_in
    test eax, eax
    jnz .call_jumps
    inc ecx
.jumps_go:
    mov edx, r15d
    mov r8d, -1
    call scan_mod
    mov r8d, eax
    call b_block
    mov rsi, rax
    ; nilai sebelum cabang benar disimpen, else mulai dari situ lagi
    mov ecx, [rsi + CF_N]
    lea ecx, [ecx * 4 + 4]
    call ir_bytes
    mov [L(8)], rax
    push rsi
    push rsi
    mov ecx, [rsi + CF_N]
    mov esi, [rsi + CF_SLOT]
    add rsi, [ir]
    call b_snap
    pop rsi
    pop rsi
    xor edx, edx
    xor r8d, r8d
    cmp dword [L(24)], 0
    je .cond
    mov edx, [rsi + CF_N]
    mov r8d, [rsi + CF_SLOT]
.cond:
    call b_block
    mov r8, rax
    mov ecx, ebx
    xor edx, edx
    call b_jump_if
    cmp dword [L(24)], 0
    je .then
    mov eax, [L(16)]
    mov [bj_n], eax
    mov eax, [L(20)]
    mov [bj_slots], eax
.then:
    cmp dword [dead], 0
    jne .then_dead
    lea ecx, [r13d + 1]
    mov edx, r14d
    call b_range
    cmp dword [dead], 0
    jne .then_dead
    mov rcx, rsi
    call b_br
.then_dead:
    call b_endblock
    cmp dword [L(24)], 0
    jne .else
    mov rcx, rsi
    mov rdx, [L(8)]
    call b_apply
.else:
    cmp dword [dead], 0
    jne .jend
    cmp dword [L(0)], 0
    je .jend
    lea ecx, [r14d + 1]
    mov edx, r15d
    call b_range
.jend:
    call b_endblock
.r:
    mov eax, r15d
    ENDF
.call_jumps:
    call .call_slots
    mov ecx, r13d
    jmp .jumps_go
; kondisi statement ecx manggil fungsi: yang diisi fungsi itu ikut digabung di tiap lompatan
.call_slots:
    mov eax, [bj_n]
    mov [L(16) + 8], eax
    mov eax, [bj_slots]
    mov [L(20) + 8], eax
    lea edx, [ecx + 1]
    mov r8d, -1
    call scan_mod
    mov [bj_slots], eax
    mov [bj_n], edx
    mov dword [L(24) + 8], 1
    ret

; jalanin statement ecx..edx
FUNC b_range, 32
    mov ebx, ecx
    mov r15d, edx
    mov eax, [b_top]
    mov [L(0)], eax                 ; 1 = statement paling luar
    mov dword [b_top], 0
.next:
    cmp ebx, r15d
    jae .ret
    cmp dword [dead], 0
    jne .ret
    cmp dword [L(0)], 0
    je .inner
    mov [b_stmt], ebx
.inner:
    STMT r12, ebx
    mov eax, [r12 + S_TOK]
    shl rax, 4
    add rax, [g_tokens]
    mov eax, [rax + T_LINE]
    mov [bl_line], eax
    movzx eax, word [r12 + S_KIND]
    cmp eax, SK_IF
    je .if
    cmp eax, SK_FOR
    je .loop
    cmp eax, SK_LOOPS
    je .loop
    cmp eax, SK_GROUP
    je .group
    cmp eax, SK_BREAK
    je .break
    cmp eax, SK_CONTINUE
    je .continue
    cmp eax, SK_DEF
    je .def
    inc ebx
    cmp eax, SK_CALL
    je .call
    cmp eax, SK_OUT
    je .out
    cmp eax, SK_INPUT
    je .input
    cmp eax, SK_ASET
    je .aset
    cmp eax, SK_ADECL
    je .adecl
    cmp eax, SK_DEEP
    je .deep
    test eax, eax                   ; kosong (asm>>)
    jz .next
    ; deklarasi / isi variabel
    mov esi, [r12 + S_VAR]
    mov edi, -1
    cmp dword [r12 + S_NPARTS], 0
    je .have
    mov ecx, 0
    call .root
    mov edi, eax
.have:
    VARP rax, esi
    cmp word [rax + VR_TYPE], TY_STR
    jne .scalar
    mov ecx, esi
    call pile_find
    test eax, eax
    jz .str
    mov ecx, edi
    mov edx, eax
    call pile_put
    jmp .next
.str:
    xor ecx, ecx
    mov edx, esi
    mov r8d, edi
    call b_strset
    jmp .next
.scalar:
    cmp edi, -1
    je .zero
    mov ecx, edi
    call b_expr
    cmp dword [r12 + S_NPARTS], 3
    je .pinned
    lea rcx, [r12 - S_SIZE]
    cmp rcx, [g_stmts]
    jb .put
    mov edx, [rcx + S_KIND]
    and edx, 0xFFFF | FOR_FROM << 16
    cmp edx, SK_FROM
    jne .put
    call b_within
    jmp .put
    ; dari pj_pin: jangkauannya udah dicek sebelum loopnya
.pinned:
    mov edi, eax
    mov ecx, 1
    call .root
    PART rax, eax
    mov r13d, [rax + V_DATA]
    mov ecx, 2
    call .root
    PART rax, eax
    mov r8d, [rax + V_DATA]
    mov edx, r13d
    mov ecx, edi
    call mk_pi_range
    jmp .put
.zero:
    xor ecx, ecx
    call mk_const
.put:
    mov ecx, esi
    call fit_var
    mov ecx, esi
    mov edx, eax
    mov edi, eax
    call var_write
    mov ecx, edi
    call refine_old
    jmp .next
; akar ke-ecx punya statement r12 -> eax = nomor node
.root:
    add ecx, [r12 + S_PARTS]
    mov rax, [g_roots]
    mov eax, [rax + rcx * 4]
    ret

.def:
    mov ebx, [r12 + S_PIECES]
    jmp .next
.call:
    xor ecx, ecx
    call .root
    mov ecx, eax
    call b_call
    jmp .next

.deep:
    mov ecx, O_DEEP
    call nd_new
    mov ecx, [bl_line]
    mov [rax + N_D], ecx
    jmp .next

.if:
    mov ecx, ebx
    call b_ifstmt
    mov ebx, eax
    jmp .next

.loop:
%ifndef CPU_ARM64
    mov ecx, ebx
    call pq_try
    mov ecx, ebx
    call pq_one
    mov [L(8)], eax                 ; 1 = loopnya di dalam else
%endif
    xor ecx, ecx
    call .root
    mov ecx, eax
    call b_expr
    mov r8d, eax
    mov [bl_stmt], ebx
    ND rax, eax
    mov ecx, -1
    cmp byte [rax + N_OP], O_CONST
    jne .count
    mov ecx, [rax + N_LO]
.count:
    mov [L(4)], ecx
    lea ecx, [ebx + 1]
    mov ebx, [r12 + S_PIECES]
    mov edx, ebx
    call .repeat
    movzx eax, word [r12 + S_MODE]
    and eax, FOR_FLAT
    mov [pj_flat], eax
    call b_loop
    mov dword [pj_flat], 0
%ifndef CPU_ARM64
    cmp dword [L(8)], 0
    je .looped
    call b_endif
.looped:
%endif
    mov eax, [L(0)]
    and eax, [sweep]
    jz .next
    mov ecx, [b_stmt]
    mov edx, [L(4)]
    call arr_full
    jmp .next

; loop r12 yang isinya (ecx sampai edx) cuma nempelin teks yang sama terus: ditempel sekaligus, terus
; isinya jadi kosong. r8d = berapa putaran
.repeat:
    cmp dword [r12 + S_KIND], SK_FOR
    jne .rp_r
    lea eax, [rcx + 1]
    cmp eax, edx
    jne .rp_r
    STMT rsi, ecx
    cmp word [rsi + S_KIND], SK_ASSIGN
    jne .rp_r
    cmp dword [rsi + S_NPARTS], 1
    jne .rp_r
    mov r13d, ecx
    mov ecx, [rsi + S_PARTS]
    mov rax, [g_roots]
    mov ecx, [rax + rcx * 4]
    call is_join
    mov ecx, r13d
    jne .rp_r
    mov rdi, rax
    PART rax, [rdi + V_DATA]
    cmp byte [rax + V_KIND], VK_VAR
    jne .rp_r
    mov r9d, [rax + V_DATA]
    cmp r9d, [rsi + S_VAR]
    jne .rp_r
    PART rdi, [rdi + V_DATA + 4]
    cmp byte [rdi + V_KIND], VK_STR
    je .rp_do
    cmp byte [rdi + V_KIND], VK_VAR
    jne .rp_r
    cmp r9d, [rdi + V_DATA]
    je .rp_r
.rp_do:
    mov r13d, edx
    push r8
    push r8
    mov ecx, O_STRREP
    call nd_new
    pop r8
    pop r8
    mov [rax + N_A], r8d
    mov ecx, [rsi + S_VAR]
    mov [rax + N_C], ecx
    mov ecx, [rdi + V_DATA]
    mov [rax + N_D], ecx
    mov ecx, [rdi + V_DATA + 4]
    mov [rax + N_W], ecx
    mov ecx, [rsi + S_TOK]
    shl rcx, 4
    add rcx, [g_tokens]
    mov ecx, [rcx + T_LINE]
    mov [rax + N_HI], ecx
    xor ecx, ecx
    cmp byte [rdi + V_KIND], VK_STR
    jne .rp_var
    inc ecx
.rp_var:
    mov [rax + N_AUX], cx
    mov ecx, r13d
    mov edx, r13d
.rp_r:
    ret

.group:
    lea r13d, [ebx + 1]
    mov r14d, [r12 + S_PIECES]
    test word [r12 + S_MODE], 2
    jz .group_flat
    mov r8d, -1
    test word [r12 + S_MODE], 1
    jz .group_scan
    mov r8d, [r12 + S_VAR]
.group_scan:
    mov ecx, r13d
    mov edx, r14d
    call scan_mod
    mov r8d, eax
    call b_block
    mov [rax + CF_STMT], ebx
    inc dword [rax + CF_STMT]
    mov ecx, r13d
    mov edx, r14d
    call b_range
    call b_endblock
    jmp .group_end
.group_flat:
    mov ecx, r13d
    mov edx, r14d
    call b_range
.group_end:
    mov ebx, r14d
    cmp dword [dead], 0
    jne .next
    test word [r12 + S_MODE], 1
    jz .next
    xor ecx, ecx
    call mk_const
    mov ecx, [r12 + S_VAR]
    mov edx, eax
    call var_write
    jmp .next

.break:
    mov rcx, [cf_top]
    cmp word [r12 + S_MODE], 0
    jne .break_group
.b_find:
    cmp dword [rcx + CF_KIND], 2
    je .b_go
    sub rcx, CF_SIZE
    jmp .b_find
.break_group:
    mov eax, [r12 + S_VAR]
    inc eax
.b_find2:
    cmp [rcx + CF_STMT], eax
    je .b_go
    sub rcx, CF_SIZE
    jmp .b_find2
.b_go:
    call b_br
    jmp .ret
.continue:
    ; block badan loop terdalam
    mov rcx, [cf_top]
.c_find:
    cmp dword [rcx + CF_KIND], 4
    je .b_go
    sub rcx, CF_SIZE
    jmp .c_find

.out:
    call b_out
    jmp .next
.input:
    call b_out
    mov esi, [r12 + S_VAR]
    VARP rax, esi
    movzx edi, word [rax + VR_TYPE]
    xor r13d, r13d
    cmp byte [rax + VR_UNS], 0
    je .in_kind
    mov edi, TY_FLOAT
    inc r13d
.in_kind:
    cmp edi, TY_INT
    je .in_int
    cmp edi, TY_FLOAT
    je .in_int
    cmp dword [r12 + S_MODETOK], NO_TOKEN
    je .in_str
    mov ecx, esi
    mov edx, [r12 + S_MODETOK]
    call b_index
    mov r13d, eax
.in_str:
    mov ecx, O_INSTR
    call nd_new
    mov [rax + N_A], r13d
    mov [rax + N_C], esi
    mov ecx, [bl_line]
    mov [rax + N_D], ecx
    jmp .next
.in_int:
    mov ecx, O_INPUT
    call nd_new
    mov ecx, [bl_line]
    mov [rax + N_D], ecx
    cmp edi, TY_FLOAT
    jne .in_got
    mov word [rax + N_AUX], 4
    mov byte [rax + N_FL], FL_FLT
.in_got:
    mov edi, edx
    test r13d, r13d
    jz .in_put
    mov ecx, edi
    call b_f2u
    mov edi, eax
.in_put:
    mov edx, edi
    cmp dword [r12 + S_MODETOK], NO_TOKEN
    jne .in_elem
    mov ecx, esi
    call var_write
    jmp .next
.in_elem:
    mov ecx, esi
    mov edx, [r12 + S_MODETOK]
    call b_index
    mov ecx, eax
    mov edx, edi
    mov r8d, esi
    call mk_store
    jmp .next

.aset:
    mov esi, [r12 + S_VAR]
    xor ecx, ecx
    call .root
    mov ecx, esi
    mov edx, eax
    call b_index
    mov r13d, eax
    mov edi, -1
    cmp dword [r12 + S_NPARTS], 2
    jb .aset_v
    mov ecx, 1
    call .root
    mov edi, eax
.aset_v:
    mov ecx, r13d
    mov edx, esi
    mov r8d, edi
    call b_setelem
    jmp .next

.adecl:
    call b_adecl
    jmp .next
.ret:
    ENDF

; elemen ecx dari array edx = node r8d (-1 = nilai awal)
b_setelem:
    VARP rax, edx
    cmp word [rax + VR_TYPE], TY_STR
    je b_strset
    push rbx
    push rsi
    mov ebx, ecx
    mov esi, edx
    mov ecx, r8d
    cmp ecx, -1
    je .zero
    call b_expr
    jmp .put
.zero:
    xor ecx, ecx
    call mk_const
.put:
    mov ecx, esi
    call fit_var
    mov ecx, ebx
    mov edx, eax
    mov r8d, esi
    pop rsi
    pop rbx
    jmp mk_store

; simpan: ecx = index, edx = nilai, r8d = array
FUNC mk_store, 16
    mov r13d, ecx
    mov ebx, edx
    mov r15d, r8d
    cmp dword [hd_n], 0
    je .free
    call hd_store
    test eax, eax
    jnz .held
.free:
    mov dword [L(0)], 0
    call index_fold
    mov ecx, r13d
    mov edx, ebx
    mov r8d, r15d
    mov r9d, [L(0)]
    call store_new
.held:
    ENDF

; node simpan: ecx = index (0 = ga ada), edx = nilai, r8d = array, r9d = angka tambahan index
FUNC store_new
    mov ebx, ecx
    mov esi, edx
    mov edi, r8d
    mov r12d, r9d
    ; pas ngitung jangkauan isi array semua simpanan harus kecatat
    cmp dword [sweep], 0
    jne .new
    call .shadow
.new:
    mov ecx, O_STORE
    call nd_new
    mov [rax + N_A], ebx
    mov [rax + N_B], esi
    mov [rax + N_C], edi
    mov [rax + N_D], r12d
    mov ecx, edi
    call mem_bump
    ; yang baca elemen ini sesudahnya langsung dapet nilainya. catatan yang lama disimpen satu: di else
    ; yang berlaku masih yang sebelum if-nya
    mov rcx, rdi
    shl rcx, 4
    add rcx, [fw_old]
    mov rdx, [fw_ver]
    mov eax, [rdx + rdi * 4]
    mov [rcx], eax
    mov eax, [ver_no]
    mov [rdx + rdi * 4], eax
    mov rdx, [fw_idx]
    mov eax, [rdx + rdi * 4]
    mov [rcx + 4], eax
    mov rdx, [fw_d]
    mov eax, [rdx + rdi * 4]
    mov [rcx + 8], eax
    mov rdx, [fw_val]
    mov eax, [rdx + rdi * 4]
    mov [rcx + 12], eax
    mov rdx, [fw_val]
    mov [rdx + rdi * 4], esi
    mov rdx, [fw_d]
    mov [rdx + rdi * 4], r12d
    mov eax, ebx
    test eax, eax
    jz .idx
    call strip
.idx:
    mov rdx, [fw_idx]
    mov [rdx + rdi * 4], eax
    ENDF
; simpanan sebelumnya ke elemen yang sama dibuang kalo di antaranya ga ada yang baca atau lompat
.shadow:
    xor eax, eax
    test ebx, ebx
    jz .sh_go
    mov eax, ebx
    call strip
.sh_go:
    mov r13d, eax
    mov r14d, 32
    cmp dword [bu_hot], 0
    je .sh_far
    mov r14d, FW_FAR
.sh_far:
    ND rdx, [ins_at]
.sh:
    dec r14d
    jz .sh_r
    mov r8d, [rdx + N_PREV]
    ND rdx, r8d
    movzx eax, byte [rdx + N_OP]
    cmp eax, O_CHECK
    je .sh
    cmp eax, O_DIVCHK
    je .sh
    cmp eax, O_LOAD
    je .sh_mem
    cmp eax, O_STORE
    je .sh_mem
    cmp eax, O_INPUT
    jae .sh_r
    test eax, eax
    jnz .sh
.sh_r:
    ret
.sh_mem:
    cmp [rdx + N_C], edi
    jne .sh
    mov eax, [rdx + N_A]
    test eax, eax
    jz .sh_idx
    call strip
.sh_idx:
    cmp eax, r13d
    jne .sh_r
    cmp [rdx + N_D], r12d
    jne .sh
    cmp byte [rdx + N_OP], O_STORE
    jne .sh_r
    mov rcx, rdx
    jmp nd_unlink

; print / show / teks sebelum input: potongan statement r12
FUNC b_out, 32
    mov esi, [r12 + S_PIECES]
    mov edi, [r12 + S_NPIECES]
    add edi, esi
    mov qword [L(0)], 0
    cmp dword [g_ncalls], 0
    jne .calls
.next:
    cmp esi, edi
    jae .r
    mov ebx, esi
    shl rbx, 4
    add rbx, [g_pieces]
    inc esi
    cmp dword [rbx + P_KIND], PK_TEXT
    je .text
    mov rax, [L(0)]
    test rax, rax
    jnz .kept
    ; sambungan cuma buat dicetak: potongannya langsung dicetak, ga usah disambung dulu
    cmp dword [rbx + P_KIND], PK_CALL
    jne .single
    mov ecx, [rbx + P_A]
    call is_num_text
    jne .joined
    call .say_leaf
    jmp .next
.joined:
    call is_join
    jne .single
    call .say
    jmp .next
.single:
    call .value
.print:
    cmp r15d, TY_STR
    je .str
    cmp r15d, TY_INT
    je .int
    cmp r15d, TY_FLOAT
    je .int
    mov ecx, O_PBOOL
    call nd_new
    mov [rax + N_A], r13d
    jmp .next
.kept:
    mov ecx, esi
    sub ecx, [r12 + S_PIECES]
    lea rax, [rax + rcx * 8 - 8]
    mov r13d, [rax]
    mov r14d, [rax + 4]
    call .type
    jmp .print
.int:
    mov ecx, O_PINT
    call nd_new
    mov [rax + N_A], r13d
    ; teks pendek sesudahnya ikut sekalian
    cmp esi, edi
    jae .next
    mov ecx, esi
    shl rcx, 4
    add rcx, [g_pieces]
    cmp dword [rcx + P_KIND], PK_TEXT
    jne .next
    mov edx, [rcx + P_B]
    cmp edx, 16
    ja .next
    mov [rax + N_D], edx
    mov edx, [rcx + P_A]
    mov [rax + N_C], edx
    inc esi
    jmp .next
.str:
    mov ecx, O_PSTR
    call nd_new
    mov [rax + N_A], r13d
    mov [rax + N_C], r14d
    jmp .next
.text:
    mov r13d, [rbx + P_B]
    test r13d, r13d
    jz .next
    mov ecx, O_PTEXT
    call nd_new
    mov ecx, [rbx + P_A]
    mov [rax + N_C], ecx
    mov [rax + N_D], r13d
    jmp .next
.r:
    ENDF

; sambungan node ecx dicetak. yang null ga nyetak apa-apa
.say:
    push rcx
    push rcx
    mov ecx, [rax + V_DATA]
    call is_join
    jne .say_l
    call .say
    jmp .say_right
.say_l:
    call .say_leaf
.say_right:
    pop rcx
    pop rcx
    PART rax, ecx
    mov ecx, [rax + V_DATA + 4]
    call is_join
    je .say
.say_leaf:
    call is_num_text
    jne .say_str
    cmp byte [rax + V_NEG], OP_PACK
    je .say_str
    cmp byte [rax + V_NEG], OP_CHAR
    je .say_char
    movzx r15d, byte [rax + V_NEG]
    mov ecx, [rax + V_DATA]
    PART rax, ecx
    movzx r14d, byte [rax + V_TYPE]
    call b_expr
    mov r13d, eax
    mov ecx, O_PBOOL
    cmp r14d, TY_BOOL
    je .say_num
    mov ecx, O_PINT
.say_num:
    call nd_new
    mov [rax + N_A], r13d
    cmp r15d, OP_UTOS
    jne .t_r
    ND rcx, r13d
    cmp dword [rcx + N_LO], 0
    jge .t_r
    mov word [rax + N_AUX], 1
    ret
.say_char:
    call b_char
    mov r13d, eax
    mov ecx, O_PBOOL
    call nd_new
    mov [rax + N_A], r13d
    mov word [rax + N_AUX], 1
    ret
.say_str:
    call b_str
    mov r13d, eax
    mov r14d, edx
    test r8d, r8d
    jnz .say_lit
    mov ecx, O_PSTR
    call nd_new
    mov word [rax + N_AUX], 1
    mov [rax + N_A], r13d
    mov [rax + N_C], r14d
    ret
.say_lit:
    test r14d, r14d
    jz .t_r
    mov ecx, O_PTEXT
    call nd_new
    mov [rax + N_C], r13d
    mov [rax + N_D], r14d
    ret

; jenis potongan rbx -> r15d
.type:
    mov eax, [rbx + P_KIND]
    mov r15d, TY_BOOL
    cmp eax, PK_BOOL
    je .t_r
    mov r15d, TY_STR
    cmp eax, PK_STR
    je .t_r
    mov r15d, TY_INT
    cmp eax, PK_ELEM
    jb .t_r
    mov r15d, [rbx + P_B]
.t_r:
    ret
; potongan rbx -> r13d = nilainya, atau index kalo teks (r14d = variabelnya), r15d = jenisnya
.value:
    call .type
    mov eax, [rbx + P_KIND]
    mov ecx, [rbx + P_A]
    cmp eax, PK_ELEM
    je .v_elem
    cmp eax, PK_STR
    je .v_str
    cmp eax, PK_EXPR
    jae .v_expr
    call var_read
    mov r13d, eax
    ret
.v_expr:
    cmp r15d, TY_STR
    je .v_call
    call b_expr
    mov r13d, eax
    ret
.v_call:
    call b_str
    mov r13d, eax
    mov r14d, edx
    ret
.v_str:
    mov r14d, ecx
    xor r13d, r13d
    ret
.v_elem:
    PART rax, ecx
    mov ecx, [rax + V_DATA]
    mov edx, [rax + V_DATA + 4]
    mov r14d, ecx
    call b_index
    mov r13d, eax
    cmp r15d, TY_STR
    je .t_r
    MK O_LOAD, r13d, 0, r14d
    mov r13d, eax
    ret

; ada fungsi yang dipanggil: semua nilainya dihitung dulu, baru dicetak
.calls:
    mov rcx, r12
    sub rcx, [g_stmts]
    shr rcx, 5
    call calls_in
    test eax, eax
    jz .next
    mov eax, [tmp_str]
    mov [L(8)], eax
    mov ecx, [r12 + S_NPIECES]
    lea ecx, [ecx * 8 + 8]
    call ir_bytes
    mov [L(0)], rax
.c_next:
    cmp esi, edi
    jae .c_r
    mov ebx, esi
    shl rbx, 4
    add rbx, [g_pieces]
    inc esi
    cmp dword [rbx + P_KIND], PK_TEXT
    je .c_next
    call .value
    cmp r15d, TY_STR
    jne .c_put
    ; masih ada panggilan sesudahnya? teksnya disalin dulu
    mov r15d, esi
.c_later:
    cmp r15d, edi
    jae .c_put
    mov eax, r15d
    inc r15d
    shl rax, 4
    add rax, [g_pieces]
    cmp dword [rax + P_KIND], PK_EXPR
    jb .c_later
    PART rcx, [rax + P_A]
    call has_call
    jz .c_later
    mov ecx, r13d
    mov edx, r14d
    call b_keep
    xor r13d, r13d
    mov r14d, eax
.c_put:
    mov ecx, esi
    sub ecx, [r12 + S_PIECES]
    mov rax, [L(0)]
    lea rax, [rax + rcx * 8 - 8]
    mov [rax], r13d
    mov [rax + 4], r14d
    jmp .c_next
.c_r:
    mov eax, [L(8)]
    mov [tmp_str], eax
    mov esi, [r12 + S_PIECES]
    jmp .next

; deklarasi array (cuma di tingkat paling atas)
FUNC b_adecl, 32
    mov r14d, [r12 + S_VAR]
    VARP rax, r14d
    movzx r15d, word [rax + VR_TYPE]
    mov eax, [tmp_str]
    mov [L(8)], eax
    cmp dword [r12 + S_PIECES], 0
    jne .all
    ; nilai dihitung dulu semua, baru arraynya disentuh
    mov rcx, r12
    sub rcx, [g_stmts]
    shr rcx, 5
    call calls_in
    mov [L(12)], eax
    mov ecx, [r12 + S_NPARTS]
    lea ecx, [ecx * 4 + 4]
    call ir_bytes
    mov [L(0)], rax
    xor ebx, ebx
.eval:
    cmp ebx, [r12 + S_NPARTS]
    jae .evaled
    call .root
    mov esi, eax
    cmp r15d, TY_STR
    je .eval_str
    mov ecx, esi
    call b_expr
    mov ecx, r14d
    call fit_var
    jmp .eval_put
.eval_str:
    ; teks yang diambil dari array ini sendiri disalin dulu ke tempat sementara
    PART rax, esi
    movzx edi, byte [rax + V_KIND]
    cmp dword [L(12)], 0
    jne .eval_calls
    mov eax, -1
    cmp dword [r12 + S_NPIECES], 0
    je .eval_put
    cmp edi, VK_EXPR
    je .eval_keep
    cmp edi, VK_ELEM
    jne .eval_put
.eval_keep:
    mov ecx, esi
    call b_str
    mov ecx, eax
    call b_keep
.eval_put:
    mov rcx, [L(0)]
    mov [rcx + rbx * 4], eax
    inc ebx
    jmp .eval
.eval_calls:
    ; ada yang manggil fungsi: semua yang bisa berubah disalin
    mov eax, -1
    cmp edi, VK_VAR
    jb .eval_put
    jmp .eval_keep
.evaled:
    cmp dword [r12 + S_NPIECES], 0
    je .store
    ; deklarasi ulang: kosongin dulu
    xor ecx, ecx
    call mk_const
    cmp r15d, TY_STR
    je .zero
    mov ecx, r14d
    call fit_var
.zero:
    mov r13d, eax
    mov ecx, O_FILL
    call nd_new
    mov [rax + N_C], r14d
    mov [rax + N_A], r13d
    cmp r15d, TY_STR
    jne .cleared
    mov dword [rax + N_A], 0
    mov word [rax + N_AUX], 3
.cleared:
    mov ecx, r14d
    call mem_bump
.store:
    xor ebx, ebx
.st:
    cmp ebx, [r12 + S_NPARTS]
    jae .r
    lea ecx, [ebx + 1]
    call mk_const
    mov esi, eax
    cmp r15d, TY_STR
    je .st_str
    mov rcx, [L(0)]
    mov edx, [rcx + rbx * 4]
    ; array baru isinya udah nol
    cmp dword [r12 + S_NPIECES], 0
    jne .st_do
    mov eax, edx
    call is_blank
    je .st_next
.st_do:
    mov rcx, [L(0)]
    mov edx, [rcx + rbx * 4]
    mov ecx, esi
    mov r8d, r14d
    call mk_store
    jmp .st_next
.st_str:
    mov rcx, [L(0)]
    mov edi, [rcx + rbx * 4]
    cmp edi, -1
    jne .st_tmp
    call .root
    mov r8d, eax
    mov ecx, esi
    mov edx, r14d
    call b_strset
    jmp .st_next
.st_tmp:
    mov ecx, O_STRCPY
    call nd_new
    mov [rax + N_A], esi
    mov [rax + N_C], r14d
    mov [rax + N_D], edi
.st_next:
    inc ebx
    jmp .st
; nilai ke-ebx -> eax = nomor node
.root:
    mov ecx, [r12 + S_PARTS]
    add ecx, ebx
    mov rax, [g_roots]
    mov eax, [rax + rcx * 4]
    ret
.all:
    xor ebx, ebx
    call .root
    mov esi, eax
    cmp r15d, TY_STR
    je .all_str
    mov ecx, esi
    call b_expr
    mov ecx, r14d
    call fit_var
    mov esi, eax
    cmp dword [r12 + S_NPIECES], 0
    jne .all_do
    call is_blank
    je .r
.all_do:
    mov ecx, O_FILL
    call nd_new
    mov [rax + N_A], esi
    mov [rax + N_C], r14d
    jmp .all_bump
.all_str:
    mov ecx, esi
    call b_str
    mov esi, eax
    mov edi, edx
    mov ebx, r8d
    mov ecx, O_FILL
    call nd_new
    mov [rax + N_C], r14d
    inc ebx
    mov [rax + N_AUX], bx
    cmp ebx, 2
    je .all_lit
    mov [rax + N_B], esi
    mov [rax + N_D], edi
    jmp .all_bump
.all_lit:
    mov [rax + N_D], esi
    mov [rax + N_W], edi
.all_bump:
    mov ecx, r14d
    call mem_bump
.r:
    mov eax, [L(8)]
    mov [tmp_str], eax
    ENDF
