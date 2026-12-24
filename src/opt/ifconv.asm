; if yang isinya cuma hitungan pendek ga perlu lompat: dua cabangnya dihitung semua,
; hasilnya dipilih pakai cmov. cabang yang susah ditebak cpu jadi ga ada harganya.

%define IFC_MAX 10
%define IFJ_MAX 5
%define IFJ_BODY 4

BSS
ifc_cost resd 1
ifj_all  resd 1         ; 1 = loopnya (bakal) simd, isi if gabungan boleh mahal
ifc_n    resd 1         ; simpanan ke array di dalam if-nya
ifc_both resd 1         ; 1 = satu di tiap cabang, elemennya sama
ifc_st   resb 4 * 24    ; node, cabang (1 = else), nilai lama, jangkauan
CODE

; ongkos kondisi ecx (node program) kalo dihitung terus, kepake apa ga. yang mahal: 100
FUNC if_cheap
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_ELEM
    je .elem
    cmp eax, VK_AND
    je .and
    cmp eax, VK_OR
    je .two
    cmp eax, VK_CMP
    je .two
    cmp eax, VK_EXPR
    je .expr
    cmp eax, VK_STR
    je .no
    cmp eax, VK_CALL
    je .no
    xor eax, eax
    cmp byte [rbx + V_KIND], VK_VAR
    jne .r
    mov ecx, [rbx + V_DATA]
    VARP rcx, ecx
    cmp word [rcx + VR_TYPE], TY_STR
    je .no
    jmp .r
.and:
    ; udah gabungan: yang kanan udah lolos sendiri
    cmp byte [rbx + V_NEG], 0
    je .two
    mov ecx, [rbx + V_DATA]
    call if_cheap
    jmp .r
.elem:
    mov ecx, [rbx + V_DATA]
    VARP rcx, ecx
    cmp word [rcx + VR_TYPE], TY_STR
    je .no
    mov ecx, [rbx + V_DATA + 4]
    call if_cheap
    add eax, 2
    jmp .r
.expr:
    movzx eax, byte [rbx + V_NEG]
    cmp eax, OP_ADD
    je .two
    cmp eax, OP_SUB
    jne .no
.two:
    mov ecx, [rbx + V_DATA]
    call if_cheap
    mov esi, eax
    mov ecx, [rbx + V_DATA + 4]
    call if_cheap
    lea eax, [rax + rsi + 1]
    jmp .r
.no:
    mov eax, 100
.r:
    ENDF

; kondisi ecx kayaknya jarang bener? eax = 1 kalo iya: 'is' sama selain 0 / 1, atau sisa bagi 'is' apa pun
FUNC if_rare
    PART rbx, ecx
    movzx eax, byte [rbx + V_KIND]
    cmp eax, VK_AND
    je .two
    cmp eax, VK_OR
    je .two
    cmp eax, VK_CMP
    jne .no
    cmp byte [rbx + V_NEG], CMP_IS
    jne .no
    mov ecx, [rbx + V_DATA + 4]
    PART rcx, ecx
    mov eax, [rcx + V_DATA]
    cmp byte [rcx + V_KIND], VK_BOOL
    je .side
    cmp byte [rcx + V_KIND], VK_INT
    jne .yes
    cmp eax, 1
    ja .yes
.side:
    mov ecx, [rbx + V_DATA]
    PART rcx, ecx
    cmp byte [rcx + V_KIND], VK_EXPR
    jne .no
    cmp byte [rcx + V_NEG], OP_MOD
    jne .no
.yes:
    mov eax, 1
    jmp .r
.two:
    mov ecx, [rbx + V_DATA]
    call if_rare
    test eax, eax
    jnz .r
    mov ecx, [rbx + V_DATA + 4]
    call if_rare
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF

; if yang isinya cuma if lagi (dua-duanya tanpa else) = satu if pakai and, asal kondisi dalemnya murah.
; kalo kondisi luarnya jarang bener, yang di dalem mending tetep dilompatin.
; if dalemnya tetep ada, kondisinya jadi true. baris if dalem dititipin ke node and-nya buat pesan error
FUNC if_join
    ; tiap if paling banyak nambah dua node
    mov edx, dword [g_nparts]
    mov eax, dword [g_nstmt]
    lea r8d, [rdx + rax * 2 + 1]
    shl r8, 4
    shl rdx, 4
    lea rcx, [g_parts]
    call rc_grow
    mov ebx, dword [g_nstmt]
.l:
    ; dari bawah: yang paling dalem duluan
    dec ebx
    js .r
    STMT rsi, ebx
    cmp dword [rsi + S_KIND], SK_IF
    jne .l                          ; punya while (mode-nya 1) jangan disentuh
    lea ecx, [rbx + 1]
    mov r12d, [rsi + S_PIECES]
    cmp ecx, r12d
    jae .l
    STMT rdi, ecx
    cmp word [rdi + S_KIND], SK_IF
    jne .l
    cmp [rdi + S_PIECES], r12d
    jne .l
    call calls_in
    test eax, eax
    jnz .l
    mov ecx, ebx
    call calls_in
    test eax, eax
    jnz .l
    cmp r12d, dword [g_nstmt]
    jae .join
    STMT rax, r12d
    cmp word [rax + S_KIND], SK_ELSE
    jne .join
    cmp [rax + S_VAR], ebx
    je .l
.join:
    mov rdx, [g_roots]
    mov ecx, [rsi + S_PARTS]
    mov ecx, [rdx + rcx * 4]
    call if_rare
    test eax, eax
    jnz .l
    mov rdx, [g_roots]
    mov ecx, [rdi + S_PARTS]
    mov ecx, [rdx + rcx * 4]
    call if_cheap
    cmp eax, IFJ_MAX
    ja .l
    mov r8d, dword [g_nparts]
    add dword [g_nparts], 2
    PART rax, r8d
    mov ecx, [rdi + S_TOK]
    mov byte [rax + V_KIND], VK_AND
    mov byte [rax + V_NEG], 1
    mov byte [rax + V_TYPE], TY_BOOL
    mov byte [rax + V_BAD], 0
    mov [rax + V_TOK], ecx
    mov byte [rax + V_SIZE + V_KIND], VK_BOOL
    mov byte [rax + V_SIZE + V_NEG], 0
    mov byte [rax + V_SIZE + V_TYPE], TY_BOOL
    mov byte [rax + V_SIZE + V_BAD], 0
    mov [rax + V_SIZE + V_TOK], ecx
    mov dword [rax + V_SIZE + V_DATA], 1
    mov dword [rax + V_SIZE + V_DATA + 4], 0
    mov rdx, [g_roots]
    mov ecx, [rsi + S_PARTS]
    mov r9d, [rdx + rcx * 4]
    mov [rax + V_DATA], r9d
    mov [rdx + rcx * 4], r8d
    mov ecx, [rdi + S_PARTS]
    mov r9d, [rdx + rcx * 4]
    mov [rax + V_DATA + 4], r9d
    inc r8d
    mov [rdx + rcx * 4], r8d
    jmp .l
.r:
    ENDF

; and dari if_join (rbx): mulai dari sini barisnya baris if dalemnya
if_line:
    cmp byte [rbx + V_NEG], 0
    je .r
    mov eax, [rbx + V_TOK]
    shl rax, 4
    add rax, [g_tokens]
    mov eax, [rax + T_LINE]
    mov [bl_line], eax
.r:
    ret

; buang node rcx dari daftar
nd_unlink:
    mov eax, [rcx + N_PREV]
    mov edx, [rcx + N_NEXT]
    add rax, [ir]
    mov [rax + N_NEXT], edx
    mov edx, [rcx + N_PREV]
    mov eax, [rcx + N_NEXT]
    add rax, [ir]
    mov [rax + N_PREV], edx
    ret

; node eax pecahan? z kalo iya
flt_node:
    ND rcx, eax
    IS_FLT rcx
    ret

; ongkos node rbx. eax >= 100 kalo ga boleh dihitung di luar cabangnya
node_cost:
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ARG
    je .zero
    cmp eax, O_ELSE
    je .zero
    cmp eax, O_PI
    je .zero
    cmp eax, O_STORE
    je .store
    cmp eax, O_PUREEND
    ja .no
    cmp eax, O_FCONST
    jae .float
    cmp eax, O_MUL
    je .mul
    cmp eax, O_DIV
    je .div
    cmp eax, O_MOD
    je .div
    cmp eax, O_LOAD
    je .load
    cmp eax, O_PHI
    je .no
    cmp eax, O_GCD
    je .no
    mov eax, 1
    ret
.zero:
    xor eax, eax
    ret
.float:
    cmp eax, O_FDIV
    je .no
.mul:
    mov eax, 2
    ret
.store:
    ; milih pecahan tanpa lompat belum ada
    mov eax, [rbx + N_B]
    call flt_node
    je .no
    mov eax, 2
    ret
.div:
    mov eax, [rbx + N_B]
    add rax, [ir]
    cmp byte [rax + N_OP], O_CONST
    jne .no
    cmp dword [rax + N_LO], 0
    je .no
    mov eax, 5
    ret
.load:
    ; indexnya harus udah pasti aman tanpa ngandelin kondisi cabangnya
    mov eax, [rbx + N_C]
    shl rax, 5
    add rax, [g_vars]
    mov edx, [rax + VR_ALEN]
    mov eax, [rbx + N_A]
    test eax, eax
    jz .load_ok
    push rdx
    call strip
    pop rdx
    mov eax, [rcx + N_RG]
    add rax, [ir]
    cmp byte [rax + RG_OPEN], 0
    je .no
    mov eax, [rcx + N_LO]
    add eax, [rbx + N_D]
    jo .no
    cmp eax, 1
    jl .no
    mov eax, [rcx + N_HI]
    add eax, [rbx + N_D]
    jo .no
    cmp eax, edx
    jg .no
.load_ok:
    mov eax, 2
    ret
.no:
    mov eax, 100
    ret

; if (marker ecx, endif edx) yang isinya nyimpen ke array: boleh jadi simpan tanpa syarat kalo
; elemennya sama di dua cabang, atau nilai lamanya emang udah kebaca. eax = 0 kalo ga bisa
FUNC if_stores, 8
    mov r12d, ecx
    mov r13d, edx
    mov dword [ifc_n], 0
    mov dword [ifc_both], 0
    xor r14d, r14d                  ; 1 = lagi di else
    mov ebx, ecx
.l:
    add rbx, [ir]
    mov ebx, [rbx + N_NEXT]
    cmp ebx, r13d
    je .listed
    mov esi, ebx
    add rsi, [ir]
    movzx eax, byte [rsi + N_OP]
    cmp eax, O_ELSE
    je .else
    cmp eax, O_LOAD
    je .load
    cmp eax, O_STORE
    jne .l
    mov eax, [ifc_n]
    cmp eax, 4
    jae .no
    inc dword [ifc_n]
    imul eax, eax, 24
    lea rdx, [ifc_st]
    add rdx, rax
    mov [rdx], ebx
    mov [rdx + 4], r14d
    mov dword [rdx + 8], 0
    jmp .l
.else:
    mov r14d, 1
    jmp .l
.load:
    ; baca array yang barusan diisi di cabang yang sama: urutannya penting
    mov ecx, [ifc_n]
    lea rdx, [ifc_st]
.load_l:
    test ecx, ecx
    jz .l
    cmp [rdx + 4], r14d
    jne .load_n
    mov eax, [rdx]
    add rax, [ir]
    mov eax, [rax + N_C]
    cmp eax, [rsi + N_C]
    je .no
.load_n:
    add rdx, 24
    dec ecx
    jmp .load_l
.listed:
    mov r15d, [ifc_n]
    test r15d, r15d
    jz .yes
    ; dua cabang ngisi semua?
    lea rdi, [ifc_st]
    mov eax, r15d
    dec eax
    imul eax, eax, 24
    mov eax, [rdi + rax + 4]
    cmp eax, [rdi + 4]
    je .one_arm
    cmp r15d, 2
    jne .no
    mov esi, [rdi]
    add rsi, [ir]
    mov ebx, [rdi + 24]
    add rbx, [ir]
    call .same_el
    jne .no
    mov dword [ifc_both], 1
    mov eax, [rbx + N_B]
    mov [rdi + 8], eax
    mov ecx, [rsi + N_B]
    call .union
    jmp .yes
.one_arm:
    mov esi, [rdi]
    add rsi, [ir]
    ; tumpukan huruf: yang di atas isinya boleh apa aja, jadi selalu ditulis
    mov eax, [g_nv0]
    cmp [rsi + N_C], eax
    jb .old
    mov eax, [rsi + N_B]
    jmp .b_found
.old:
    ; cari yang baca elemen itu, mundur dari endif
    mov ebx, r13d
    mov dword [L(0)], 100
    xor r14d, r14d                  ; 1 = udah di luar if
.back:
    dec dword [L(0)]
    jz .no
    add rbx, [ir]
    mov ebx, [rbx + N_PREV]
    cmp ebx, r12d
    jne .b1
    mov r14d, 1
.b1:
    add rbx, [ir]
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_LOAD
    je .b_load
    cmp eax, O_LOOP
    je .no
    cmp eax, O_FILL
    je .no
    cmp eax, O_INPUT                ; fungsi yang dipanggil bisa ngisi juga
    je .no
    cmp eax, O_END
    je .no
    cmp eax, O_STORE
    jne .b_next
    test r14d, r14d
    jz .b_next
    mov eax, [rbx + N_C]
    cmp eax, [rsi + N_C]
    jne .b_next
    ; elemen yang sama persis: isinya ya yang disimpan itu. index sama beda angka: ga ngaruh
    call .same_idx
    jne .no
    mov eax, [rsi + N_D]
    cmp eax, [rbx + N_D]
    jne .b_next
    mov eax, [rbx + N_RG]
    add rax, [ir]
    cmp byte [rax + RG_OPEN], 0
    je .no
    mov eax, [rbx + N_B]
    jmp .b_found
.b_next:
    sub rbx, [ir]
    cmp ebx, H_FIRST
    je .no
    jmp .back
.b_load:
    test r14d, r14d
    jz .b_same
    mov eax, [rbx + N_RG]
    add rax, [ir]
    cmp byte [rax + RG_OPEN], 0
    je .b_next
.b_same:
    call .same_el
    jne .b_next
    mov rax, rbx
    sub rax, [ir]
.b_found:
    mov [rdi + 8], eax
    mov ecx, [rsi + N_B]
    call .union
    add rdi, 24
    dec r15d
    jnz .one_arm
.yes:
    mov eax, 1
    jmp .r
.no:
    xor eax, eax
.r:
    ENDF
; rsi, rbx = dua akses array. z kalo elemennya sama persis
.same_el:
    mov eax, [rsi + N_C]
    cmp eax, [rbx + N_C]
    jne .se_r
    mov eax, [rsi + N_D]
    cmp eax, [rbx + N_D]
    jne .se_r
.same_idx:
    mov eax, [rbx + N_A]
    test eax, eax
    jz .se_a
    call strip
.se_a:
    mov edx, eax
    mov eax, [rsi + N_A]
    test eax, eax
    jz .se_b
    push rdx
    call strip
    pop rdx
.se_b:
    cmp eax, edx
.se_r:
    ret
; jangkauan gabungan node eax sama ecx -> catatan rdi
.union:
    add rax, [ir]
    add rcx, [ir]
    mov edx, [rax + N_LO]
    cmp edx, [rcx + N_LO]
    jle .u1
    mov edx, [rcx + N_LO]
.u1:
    mov [rdi + 12], edx
    mov edx, [rax + N_HI]
    cmp edx, [rcx + N_HI]
    jge .u2
    mov edx, [rcx + N_HI]
.u2:
    mov [rdi + 16], edx
    ret

; simpanan yang tadi dicatat dipasang lagi tanpa syarat. ecx = kondisi if-nya
FUNC put_stores
    mov r12d, ecx
    lea rdi, [ifc_st]
    mov r13d, [ifc_n]
    cmp dword [ifc_both], 0
    je .l
    mov r13d, 1
.l:
    test r13d, r13d
    jz .r
    mov ebx, [rdi]
    add rbx, [ir]
    mov eax, [rdi + 12]
    mov [mk_lo], eax
    mov eax, [rdi + 16]
    mov [mk_hi], eax
    mov r8d, [rbx + N_B]
    mov r9d, [rdi + 8]
    cmp dword [rdi + 4], 0
    je .sel
    mov r8d, [rdi + 8]
    mov r9d, [rbx + N_B]
.sel:
    mov ecx, O_SEL
    mov edx, r12d
    call mk_r
    mov ecx, [rbx + N_A]
    mov edx, eax
    mov r8d, [rbx + N_C]
    mov r9d, [rbx + N_D]
    call store_new
    add rdi, 24
    dec r13d
    jmp .l
.r:
    ENDF

; if yang baru ditutup (frame rbx, endif esi) dilebur kalo murah. balik eax = 1 kalo jadi,
; framenya sekalian dibuang
FUNC if_flat, 16
    mov r14d, esi
    mov eax, [rbx + CF_EDGE]
    test eax, eax
    jz .no
    ND r12, eax                     ; nilai dari cabang benar
    mov eax, [r12 + EG_NEXT]
    test eax, eax
    jz .no
    ND r13, eax                     ; dari cabang salah
    cmp dword [r13 + EG_NEXT], 0
    jne .no
    mov eax, [rbx + CF_MARK]
    ND rdi, eax
    mov [L(0)], rbx
    mov [L(8)], eax
    mov dword [ifc_cost], 0
    ; gabungan if: syarat luarnya bisa aja jarang bener
    mov r15d, IFC_MAX
    cmp word [rdi + N_AUX], 0
    je .limit
    cmp dword [ifj_all], 0
    jne .limit
    mov r15d, IFJ_BODY
.limit:
    mov ebx, [rdi + N_NEXT]
.cost:
    cmp ebx, r14d
    je .cost_ok
    add rbx, [ir]
    call node_cost
    add eax, [ifc_cost]
    mov [ifc_cost], eax
    cmp eax, r15d
    ja .no_frame
    mov ebx, [rbx + N_NEXT]
    jmp .cost
.cost_ok:
    ; hasilnya ada yang pecahan?
    mov rbx, [L(0)]
    xor esi, esi
.kind:
    cmp esi, [rbx + CF_N]
    jae .kind_ok
    mov eax, [r12 + rsi * 4 + EG_VALS]
    mov ecx, [r13 + rsi * 4 + EG_VALS]
    inc esi
    test eax, eax
    jz .kind
    cmp eax, ecx
    je .kind
    call flt_node
    jne .kind
    jmp .no_frame
.kind_ok:
    mov ecx, [L(8)]
    mov edx, r14d
    call if_stores
    test eax, eax
    jz .no_frame
    ; jangkauan hasil tiap variabel dicatat dulu, soalnya sebentar lagi fakta kondisinya ilang
    mov rbx, [L(0)]
    mov ecx, [rbx + CF_N]
    lea ecx, [ecx * 8 + 8]
    call ir_bytes
    mov rdi, rax
    xor esi, esi
.rng:
    cmp esi, [rbx + CF_N]
    jae .rng_ok
    mov ecx, [r12 + rsi * 4 + EG_VALS]
    mov edx, [r13 + rsi * 4 + EG_VALS]
    add rcx, [ir]
    add rdx, [ir]
    mov eax, [rcx + N_LO]
    cmp eax, [rdx + N_LO]
    jle .r1
    mov eax, [rdx + N_LO]
.r1:
    mov [rdi + rsi * 8], eax
    mov eax, [rcx + N_HI]
    cmp eax, [rdx + N_HI]
    jge .r2
    mov eax, [rdx + N_HI]
.r2:
    mov [rdi + rsi * 8 + 4], eax
    inc esi
    jmp .rng
.rng_ok:
    push rdi
    push rdi
    ; pindahin isinya ke region luar
    mov ecx, [L(8) + 16]
    add rcx, [ir]
    mov ebx, [rcx + N_NEXT]
    call nd_unlink
.move:
    cmp ebx, r14d
    je .moved
    add rbx, [ir]
    movzx eax, byte [rbx + N_OP]
    cmp eax, O_ARG
    je .drop
    cmp eax, O_ELSE
    je .drop
    cmp eax, O_STORE
    je .drop
    mov ecx, [rg_cur]
    mov [rbx + N_RG], ecx
    call nd_rerange
    jmp .move_n
.drop:
    mov rcx, rbx
    call nd_unlink
.move_n:
    mov ebx, [rbx + N_NEXT]
    jmp .move
.moved:
    ND rcx, r14d
    mov ebx, [rcx + N_NEXT]
    call nd_unlink
    ; yang dibikin edge_keep adanya sesudah ENDIF: faktanya juga cuma berlaku di cabangnya
.late:
    cmp ebx, [ins_at]
    je .late_ok
    add rbx, [ir]
    mov ecx, [rg_cur]
    mov [rbx + N_RG], ecx
    call nd_rerange
    mov ebx, [rbx + N_NEXT]
    jmp .late
.late_ok:
    pop rdi
    pop rdi
    mov rbx, [L(0)]
    xor esi, esi
.sel:
    cmp esi, [rbx + CF_N]
    jae .done
    mov ecx, [r12 + rsi * 4 + EG_VALS]
    mov edx, [r13 + rsi * 4 + EG_VALS]
    test ecx, ecx
    jz .sel_n
    cmp ecx, edx
    je .put
    mov eax, [rdi + rsi * 8]
    mov [mk_lo], eax
    mov eax, [rdi + rsi * 8 + 4]
    mov [mk_hi], eax
    mov r8d, ecx
    mov r9d, edx
    mov ecx, [L(8)]
    add rcx, [ir]
    mov edx, [rcx + N_A]
    mov ecx, O_SEL
    call mk_r
    mov ecx, eax
.put:
    mov edx, [rbx + CF_SLOT]
    add rdx, [ir]
    mov edx, [rdx + rsi * 4]
    mov rax, [cur]
    mov [rax + rdx * 4], ecx
.sel_n:
    inc esi
    jmp .sel
.done:
    mov ecx, [L(8)]
    add rcx, [ir]
    mov ecx, [rcx + N_A]
    call put_stores
    sub qword [cf_top], CF_SIZE
    mov eax, 1
    jmp .r
.no_frame:
.no:
    xor eax, eax
.r:
    ENDF

; jangkauan node rbx dihitung ulang dari operandnya (fakta dari kondisi ga berlaku lagi)
FUNC nd_rerange
    movzx r12d, byte [rbx + N_OP]
    mov r13, rbx
    mov esi, [rbx + N_A]
    add rsi, [ir]
    cmp r12d, O_PI
    jne .calc
    mov word [rbx + N_AUX], 0
    mov eax, [rsi + N_LO]
    mov [rbx + N_LO], eax
    mov [rbx + N_C], eax
    mov eax, [rsi + N_HI]
    mov [rbx + N_HI], eax
    mov [rbx + N_D], eax
    jmp .r
.calc:
    mov edi, [rbx + N_B]
    cmp r12d, O_LOAD
    jne .b
    xor edi, edi
.b:
    add rdi, [ir]
    mov r15d, [rbx + N_C]
    movzx ebx, word [rbx + N_AUX]
    call range_of
    mov eax, [rl]
    mov [r13 + N_LO], eax
    mov eax, [rh]
    mov [r13 + N_HI], eax
.r:
    ENDF
