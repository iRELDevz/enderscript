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
CODE

%macro STMT 2           ; %1 = alamat statement nomor %2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 5
    add %1, [g_stmts]
%endmacro
%macro VARP 2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 5
    add %1, [g_vars]
%endmacro
%macro PART 2
    %ifnidn D_%1, %2
    mov D_%1, %2
    %endif
    shl %1, 4
    add %1, [g_parts]
%endmacro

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
    mov rax, [L(0)]
    ENDF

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
    jmp .set
.node:
    mov ecx, O_LOADV
    call nd_raw
    mov [rax + N_C], ebx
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
    call var_touch
.set:
    pop rdx
    pop rcx
    mov rax, [cur]
    mov [rax + rcx * 4], edx
    ret

; variabel apa aja yang diisi statement ecx..edx. r8d = variabel tambahan (-1 = ga ada)
; balik eax = daftar slot, edx = banyaknya
FUNC scan_mod, 16
    mov r12d, ecx
    mov r13d, edx
    mov r14d, r8d
    inc dword [stamp]
    mov ecx, r13d
    sub ecx, r12d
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
    inc r12d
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
    je .var
    cmp eax, SK_INPUT
    je .var
    jmp .loop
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
.add:
    VARP rax, ecx
    cmp word [rax + VR_TYPE], TY_STR
    je .r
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

; loop dari statement r12 (for / loops). badan = ecx..edx, r8d = jumlah putaran (node)
FUNC b_loop, 72
    mov [L(0)], ecx
    mov [L(4)], edx
    mov r15d, r8d
    ; takedata
    mov eax, [r12 + S_MODETOK]
    test eax, eax
    jz .no_take
    dec eax
    STMT rax, eax
    test word [rax + S_MODE], 1
    jz .no_take
    mov ecx, [rax + S_VAR]
    mov edx, r15d
    call var_write
.no_take:
    mov eax, r15d
    add rax, [ir]
    cmp dword [rax + N_HI], 1
    jl .ret
    mov r14d, -1
    cmp word [r12 + S_KIND], SK_FOR
    jne .no_var
    mov r14d, [r12 + S_VAR]
.no_var:
    mov ecx, [L(0)]
    mov edx, [L(4)]
    mov r8d, r14d
    call scan_mod
    mov [L(8)], eax
    mov [L(12)], edx
    mov dword [L(16)], 0
    mov eax, r15d
    add rax, [ir]
    cmp dword [rax + N_LO], 1
    jge .no_guard
    mov ecx, 1
    call mk_const
    MK O_CMP, r15d, eax, 0, C_GE
    mov ecx, eax
    mov edx, [L(12)]
    mov r8d, [L(8)]
    call b_if
    mov dword [L(16)], 1
    mov ecx, r15d
    mov edx, 1
    mov r8d, INT_MAX
    call mk_pi_range
    mov r15d, eax
.no_guard:
    mov ecx, 1
    call mk_const
    mov r13d, eax
    MK O_ADD, r15d, r13d, 0
    mov [L(20)], eax
    mov ecx, 2
    mov edx, [L(12)]
    mov r8d, [L(8)]
    call cf_push
    mov rbx, rax
    mov ecx, O_LOOP
    call nd_new
    mov [rbx + CF_MARK], edx
    mov [rax + N_A], r15d
    mov dword [rax + N_D], 1
    mov dword [rax + N_HI], 0
    mov ecx, edx
    xor edx, edx
    call rg_open
    ; phi buat tiap variabel yang berubah di dalam, sesudahnya nomor tebakan jangkauannya
    mov ecx, [rbx + CF_N]
    lea ecx, [ecx * 8 + 8]
    call ir_bytes
    mov rdi, rax
    sub rax, [ir]
    mov [rbx + CF_PHI], eax
    xor esi, esi
.phis:
    cmp esi, [rbx + CF_N]
    jae .phis_done
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov ecx, [rax + rsi * 4]
    mov [L(24)], ecx
    VARP rax, ecx
    cmp dword [rax + VR_ALEN], 0
    je .phi_var
    call mem_bump
    jmp .phi_next
.phi_var:
    movzx eax, word [rax + VR_TYPE]
    mov [L(28)], eax
    mov rax, [cur]
    mov ecx, [rax + rcx * 4]
    call phi_head
    mov [rdi + rsi * 4], eax
    cmp dword [L(28)], TY_BOOL
    jne .phi_int
    mov dword [rdx + N_LO], 0
    mov dword [rdx + N_HI], 1
    jmp .phi_set
.phi_int:
    mov ecx, [L(24)]
    cmp ecx, r14d
    je .phi_set
    mov [L(52)], rdx
    mov edx, ecx
    mov ecx, [bl_stmt]
    call pt_get
    test rax, rax
    jz .phi_none
    mov ecx, [rbx + CF_N]
    add ecx, esi
    mov rdx, rax
    sub rdx, [pt_tab]
    mov [rdi + rcx * 4], edx
    push rax
    mov rcx, rax
    mov rax, [cur]
    mov edx, [L(24) + 8]
    mov eax, [rax + rdx * 4]
    add rax, [ir]
    mov edx, [rax + N_LO]
    mov r8d, [rax + N_HI]
    call pt_union
    pop rcx
    mov rdx, [L(52)]
    mov eax, [rcx + PT_LO]
    mov [rdx + N_LO], eax
    mov r8d, [rcx + PT_HI]
    mov [rdx + N_HI], r8d
    cmp eax, r8d
    jne .phi_none
    ; ditebak konstan
    mov ecx, eax
    call mk_const
    jmp .phi_set
.phi_none:
    mov eax, [rdi + rsi * 4]
.phi_set:
    mov ecx, [L(24)]
    mov rdx, [cur]
    mov [rdx + rcx * 4], eax
.phi_next:
    inc esi
    jmp .phis
.phis_done:
    ; counter 1..n
    mov ecx, r13d
    call phi_head
    mov [L(32)], eax
    mov dword [rdx + N_LO], 1
    mov ecx, r15d
    add rcx, [ir]
    mov ecx, [rcx + N_HI]
    mov [rdx + N_HI], ecx
    mov ecx, [rbx + CF_MARK]
    add rcx, [ir]
    mov [rcx + N_C], eax
    cmp r14d, -1
    je .no_set
    mov ecx, r14d
    mov edx, eax
    call var_write
.no_set:
    mov ecx, [L(0)]
    mov edx, [L(4)]
    call has_continue
    mov [L(36)], eax
    test eax, eax
    jz .body
    mov edx, [L(12)]
    mov r8d, [L(8)]
    call b_block
.body:
    mov ecx, [L(0)]
    mov edx, [L(4)]
    call b_range
    cmp dword [L(36)], 0
    je .tail
    call b_endblock
.tail:
    cmp dword [dead], 0
    jne .never
    MK O_ADD, [L(32)], r13d, 0
    mov [L(40)], eax
    ; yang dibandingin nilai barunya, biar counter cukup satu register.
    ; dibikin langsung (ga lewat mk) soalnya mk bakal balikin ke nilai lama
    mov ecx, eax
    add rcx, [ir]
    mov edx, 1
    cmp byte [rcx + N_OP], O_CONST
    jne .test
    mov ecx, 1
    call mk_const
    jmp .tested
.test:
    mov ecx, O_CMP
    call nd_new
    mov ecx, [L(40)]
    mov [rax + N_A], ecx
    mov ecx, [L(20)]
    mov [rax + N_B], ecx
    mov dword [rax + N_LO], 0
    mov dword [rax + N_HI], 1
    mov eax, edx
.tested:
    mov [L(44)], eax
    ; variabel for yang ga diubah: pas keluar isinya pasti n
    mov dword [L(48)], 0
    cmp r14d, -1
    je .test_go
    mov eax, r14d
    mov rcx, [cur]
    mov eax, [rcx + rax * 4]
    call strip
    cmp eax, [L(32)]
    jne .test_go
    mov dword [L(48)], 1
    mov ecx, r14d
    mov rax, [cur]
    mov [rax + rcx * 4], r15d
.test_go:
    mov ecx, [L(44)]
    mov rdx, rbx
    call b_br_if
    cmp dword [L(48)], 0
    je .test_done
    mov ecx, r14d
    mov rax, [cur]
    mov edx, [L(32)]
    mov [rax + rcx * 4], edx
.test_done:
.never:
    mov ecx, O_ENDLOOP
    call nd_new
    mov edi, edx
    mov ecx, [rbx + CF_MARK]
    mov [rax + N_B], ecx
    cmp dword [dead], 0
    je .latch
    mov word [rax + N_AUX], 1
    jmp .exit
.latch:
    mov ecx, [L(40)]
    mov edx, [L(32)]
    mov r8d, edi
    call arg_new
    xor esi, esi
.latch_l:
    cmp esi, [rbx + CF_N]
    jae .exit
    mov eax, [rbx + CF_PHI]
    add rax, [ir]
    mov edx, [rax + rsi * 4]
    test edx, edx
    jz .latch_n
    mov eax, [rbx + CF_SLOT]
    add rax, [ir]
    mov ecx, [rax + rsi * 4]
    mov rax, [cur]
    mov ecx, [rax + rcx * 4]
    mov [L(24)], ecx
    mov r8d, edi
    call arg_new
    mov eax, [rbx + CF_PHI]
    add rax, [ir]
    mov edx, [rax + rsi * 4]
    mov ecx, [rbx + CF_N]
    add ecx, esi
    mov r8d, [rax + rcx * 4]
    test r8d, r8d
    jz .latch_n
    add r8, [pt_tab]
    mov eax, r15d
    add rax, [ir]
    mov r9d, [rax + N_HI]
    mov ecx, [L(24)]
    call phi_check
.latch_n:
    inc esi
    jmp .latch_l
.exit:
    mov rcx, rbx
    call rf_restore
    call rg_close
    mov ecx, O_EXIT
    call nd_new
    mov esi, edx
    mov ecx, [rbx + CF_MARK]
    mov [rax + N_B], ecx
    add rcx, [ir]
    mov [rcx + N_B], esi
    call b_pop
    cmp dword [L(16)], 0
    je .ret
    call b_else
    call b_endif
.ret:
    ENDF

; ecx = nilai awal. phi di kepala loop region sekarang -> eax = phi, rdx = alamatnya
phi_head:
    push rbx
    push rsi
    mov esi, ecx
    mov ecx, O_PHI
    call nd_new
    mov ebx, edx
    mov ecx, [rg_cur]
    add rcx, [ir]
    mov r8d, [rcx + RG_LOOP]
    mov [rax + N_B], r8d
    mov ecx, esi
    mov edx, ebx
    call arg_new
    mov eax, ebx
    mov edx, ebx
    add rdx, [ir]
    pop rsi
    pop rbx
    ret

; statement ecx..edx punya 'continue' buat loop ini (bukan loop di dalamnya)?
has_continue:
    cmp ecx, edx
    jae .no
    STMT rax, ecx
    inc ecx
    movzx r8d, word [rax + S_KIND]
    cmp r8d, SK_FOR
    je .skip
    cmp r8d, SK_LOOPS
    je .skip
    cmp r8d, SK_CONTINUE
    jne has_continue
    cmp word [rax + S_MODE], 0
    jne has_continue
    mov eax, 1
    ret
.skip:
    mov ecx, [rax + S_PIECES]
    jmp has_continue
.no:
    xor eax, eax
    ret

; ---- ekspresi

; ecx = nomor node ekspresi (int / bool) -> eax = nilai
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
    mov ecx, [rbx + V_DATA]
    call mk_const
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
    MK O_LOAD, eax, 0, [rbx + V_DATA]
    jmp .r
.op:
    mov ecx, [rbx + V_DATA]
    call b_expr
    mov esi, eax
    movzx r12d, byte [rbx + V_NEG]
    cmp r12d, OP_NEG
    je .neg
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
    jmp mk_check

; ---- teks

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
    cmp eax, VK_STR
    jne .null
    mov eax, [rbx + V_DATA]
    mov edx, [rbx + V_DATA + 4]
    mov r8d, 1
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

; isi teks: ecx = index tujuan (0 = variabel biasa), edx = variabel tujuan, r8d = node nilai (-1 = null)
FUNC b_strset, 16
    mov esi, ecx
    mov edi, edx
    xor eax, eax
    xor edx, edx
    cmp r8d, -1
    je .null
    mov ecx, r8d
    call b_str
    cmp r8d, 1
    je .lit
    ja .null
    mov r12d, eax
    mov r13d, edx
    mov ecx, O_STRCPY
    call nd_new
    mov [rax + N_B], r12d
    mov [rax + N_D], r13d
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
.str:
    ; yang di memori ditaruh di kiri
    mov ecx, esi
    call b_str
    mov [L(0)], eax
    mov [L(4)], edx
    mov [L(8)], r8d
    mov ecx, edi
    call b_str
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
.r:
    ENDF

RODATA
cmp_conds db C_EQ, C_NE, C_LT, C_GT, C_LE, C_GE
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
.yes:
    mov eax, 1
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
    je .bad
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
    cmp eax, 100
    jae .r
    mov edi, eax
    mov ecx, [rbx + V_DATA + 4]
    xor edx, edx
    call cond_cost
    lea eax, [rax + rdi + 1]
    jmp .r
.cmp:
    test esi, esi
    jnz .free
    mov ecx, [rbx + V_DATA]
    call is_str
    test eax, eax
    jnz .bad
    mov ecx, [rbx + V_DATA + 4]
    call is_str
    test eax, eax
    jnz .bad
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
    cmp eax, OP_NEG
    je .one
    jmp .two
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
    mov ecx, r12d
    mov edx, 1
    call cond_cost
    cmp eax, 12
    jbe .value
    cmp esi, r13d
    jne .split
    mov ecx, [rbx + V_DATA]
    mov edx, esi
    mov r8, rdi
    call b_jump_if
    cmp dword [dead], 0
    jne .r
    mov ecx, [rbx + V_DATA + 4]
    mov edx, esi
    mov r8, rdi
    call b_jump_if
    jmp .r
.split:
    xor edx, edx
    xor r8d, r8d
    call b_block
    mov r8, rax
    mov ecx, [rbx + V_DATA]
    mov edx, r13d
    call b_jump_if
    cmp dword [dead], 0
    jne .joined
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
    mov ecx, ebx
    mov edx, 1
    call cond_cost
    cmp eax, 12
    ja .jumps
    mov ecx, ebx
    call b_cond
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
    lea ecx, [r13d + 1]
    mov edx, r15d
    mov r8d, -1
    call scan_mod
    mov ecx, ebx
    mov r8d, eax
    call b_if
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
    ; and/or panjang atau yang urutannya penting: pakai lompatan
    lea ecx, [r13d + 1]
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
    call b_block
    mov r8, rax
    mov ecx, ebx
    xor edx, edx
    call b_jump_if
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
    mov rcx, rsi
    mov rdx, [L(8)]
    call b_apply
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

; jalanin statement ecx..edx
FUNC b_range, 32
    mov ebx, ecx
    mov r15d, edx
.next:
    cmp ebx, r15d
    jae .ret
    cmp dword [dead], 0
    jne .ret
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
    inc ebx
    cmp eax, SK_OUT
    je .out
    cmp eax, SK_INPUT
    je .input
    cmp eax, SK_ASET
    je .aset
    cmp eax, SK_ADECL
    je .adecl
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
    jmp .put
.zero:
    xor ecx, ecx
    call mk_const
.put:
    mov ecx, esi
    mov edx, eax
    call var_write
    jmp .next
; akar ke-ecx punya statement r12 -> eax = nomor node
.root:
    add ecx, [r12 + S_PARTS]
    mov rax, [g_roots]
    mov eax, [rax + rcx * 4]
    ret

.if:
    mov ecx, ebx
    call b_ifstmt
    mov ebx, eax
    jmp .next

.loop:
    xor ecx, ecx
    call .root
    mov ecx, eax
    call b_expr
    mov r8d, eax
    mov [bl_stmt], ebx
    lea ecx, [ebx + 1]
    mov ebx, [r12 + S_PIECES]
    mov edx, ebx
    call b_loop
    jmp .next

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
    ; block pertama sesudah frame loop terdalam
    mov rcx, [cf_top]
.c_find:
    cmp dword [rcx + CF_KIND], 2
    je .c_go
    sub rcx, CF_SIZE
    jmp .c_find
.c_go:
    add rcx, CF_SIZE
    jmp .b_go

.out:
    call b_out
    jmp .next
.input:
    call b_out
    mov esi, [r12 + S_VAR]
    VARP rax, esi
    movzx edi, word [rax + VR_TYPE]
    xor r13d, r13d
    cmp edi, TY_INT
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
    mov edi, edx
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
    mov dword [L(0)], 0
    call index_fold
    mov ecx, O_STORE
    call nd_new
    mov [rax + N_A], r13d
    mov [rax + N_B], ebx
    mov [rax + N_C], r15d
    mov ecx, [L(0)]
    mov [rax + N_D], ecx
    mov ecx, r15d
    call mem_bump
    ENDF

; print / show / teks sebelum input: potongan statement r12
FUNC b_out, 16
    mov esi, [r12 + S_PIECES]
    mov edi, [r12 + S_NPIECES]
    add edi, esi
.next:
    cmp esi, edi
    jae .r
    mov ebx, esi
    shl rbx, 4
    add rbx, [g_pieces]
    inc esi
    mov eax, [rbx + P_KIND]
    cmp eax, PK_TEXT
    je .text
    cmp eax, PK_STR
    je .str
    cmp eax, PK_EXPR
    je .expr
    cmp eax, PK_ELEM
    je .elem
    mov ecx, [rbx + P_A]
    call var_read
    mov r13d, eax
    mov ecx, O_PINT
    cmp dword [rbx + P_KIND], PK_BOOL
    jne .int
    mov ecx, O_PBOOL
.val:
    call nd_new
    mov [rax + N_A], r13d
    jmp .next
.expr:
    mov ecx, [rbx + P_A]
    call b_expr
    mov r13d, eax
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
.elem:
    PART rax, [rbx + P_A]
    mov ecx, [rax + V_DATA]
    mov edx, [rax + V_DATA + 4]
    mov r14d, ecx
    call b_index
    mov r13d, eax
    cmp dword [rbx + P_B], TY_STR
    je .str_elem
    MK O_LOAD, r13d, 0, r14d
    mov r13d, eax
    cmp dword [rbx + P_B], TY_INT
    je .int
    mov ecx, O_PBOOL
    jmp .val
.str:
    mov r14d, [rbx + P_A]
    xor r13d, r13d
.str_elem:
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

; deklarasi array (cuma di tingkat paling atas)
FUNC b_adecl, 32
    mov r14d, [r12 + S_VAR]
    VARP rax, r14d
    movzx r15d, word [rax + VR_TYPE]
    cmp dword [r12 + S_PIECES], 0
    jne .all
    ; nilai dihitung dulu semua, baru arraynya disentuh
    mov dword [tmp_str], 0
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
    jmp .eval_put
.eval_str:
    ; teks yang diambil dari array ini sendiri disalin dulu ke tempat sementara
    mov eax, -1
    cmp dword [r12 + S_NPIECES], 0
    je .eval_put
    PART rax, esi
    cmp byte [rax + V_KIND], VK_ELEM
    mov eax, -1
    jne .eval_put
    mov ecx, esi
    call b_str
    mov esi, eax
    mov edi, edx
    mov ecx, O_STRCPY
    call nd_new
    mov [rax + N_B], esi
    mov [rax + N_D], edi
    mov ecx, [tmp_str]
    add ecx, dword [g_nvars]
    mov [rax + N_C], ecx
    inc dword [tmp_str]
    mov eax, ecx
.eval_put:
    mov rcx, [L(0)]
    mov [rcx + rbx * 4], eax
    inc ebx
    jmp .eval
.evaled:
    mov eax, [tmp_str]
    cmp eax, [tmp_max]
    jbe .max_ok
    mov [tmp_max], eax
.max_ok:
    cmp dword [r12 + S_NPIECES], 0
    je .store
    ; deklarasi ulang: kosongin dulu
    xor ecx, ecx
    call mk_const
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
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .st_do
    cmp dword [rax + N_LO], 0
    je .st_next
.st_do:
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
    mov esi, eax
    cmp dword [r12 + S_NPIECES], 0
    jne .all_do
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .all_do
    cmp dword [rax + N_LO], 0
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
    ENDF
