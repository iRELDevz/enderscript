; isi array: seluruh program dibangun dulu tanpa ditulis, buat nyari nilai apa aja yang pernah
; disimpan ke tiap array. tebakan awalnya cuma 0, dilebarin sampai semua simpanan muat. ngelebarinnya
; loncat-loncat biar cepet, jadi terakhir dihitung sekali lagi: yang bener-bener disimpan doang yang dicatat.
; array yang isinya kecil disimpan 1 atau 2 byte per elemen, jadi lebih muat di cache.

%define NARROW_MIN 32   ; array sekecil ini ga usah dipersempit

BSS
sweep    resd 1         ; 1 = lagi ngitung doang, ga ada kode yang ditulis
av_chg   resd 1
av_pass  resd 1
av_exact resd 1         ; 1 = lagi ngitung yang terakhir
av_note  resq 1         ; dicatatnya di sini
CODE

FUNC arr_scan
    xor esi, esi
    xor edi, edi
.v:
    cmp esi, dword [g_nvars]
    jae .v_done
    mov ecx, esi
    call .int_arr
    jne .v_n
    mov rax, [av_range]
    lea rax, [rax + rsi * 8]
    mov dword [rax], 0
    mov dword [rax + 4], 0
    inc edi
.v_n:
    inc esi
    jmp .v
.v_done:
    test edi, edi
    jz .r
    mov dword [sweep], 1
    mov dword [av_exact], 0
    mov rax, [av_range]
    mov [av_note], rax
    xor ebx, ebx
.pass:
    mov dword [av_chg], 0
    mov [av_pass], ebx
    call run_units
    call .zero
    cmp dword [av_chg], 0
    je .exact
    inc ebx
    cmp ebx, 24
    jb .pass
    ; ga kelar-kelar: dianggap bisa apa aja
    xor esi, esi
.f:
    cmp esi, dword [g_nvars]
    jae .stable
    mov ecx, esi
    call .int_arr
    jne .f_n
    mov rax, [av_range]
    lea rax, [rax + rsi * 8]
    mov dword [rax], INT_MIN
    mov dword [rax + 4], INT_MAX
.f_n:
    inc esi
    jmp .f
.exact:
    cmp ebx, 2
    jb .stable
    ; isinya pasti di dalam yang barusan, jadi yang disimpan juga pasti di dalam hitungan ini
    mov dword [av_exact], 1
    mov ecx, dword [g_nvars]
    shl ecx, 3
    call mem_alloc
    mov [av_note], rax
    call run_units
    call .zero
    mov rcx, [av_range]
    mov rdx, [av_note]
    xor esi, esi
.e:
    cmp esi, dword [g_nvars]
    jae .stable
    push rcx
    push rdx
    mov ecx, esi
    call .int_arr
    pop rdx
    pop rcx
    jne .e_n
    mov eax, [rdx + rsi * 8]
    mov [rcx + rsi * 8], eax
    mov eax, [rdx + rsi * 8 + 4]
    mov [rcx + rsi * 8 + 4], eax
.e_n:
    inc esi
    jmp .e
.stable:
    mov dword [sweep], 0
    ; ukuran elemennya
    xor esi, esi
.s:
    cmp esi, dword [g_nvars]
    jae .r
    mov ecx, esi
    call .int_arr
    jne .s_n
    cmp eax, NARROW_MIN
    jb .s_n
%ifdef CPU_X86
    mov r8d, eax
%endif
    mov rax, [av_range]
    lea rax, [rax + rsi * 8]
    mov edx, [rax]
    mov ecx, [rax + 4]
%ifdef CPU_X86
    ; register yang punya bentuk 8-bit cuma empat: yang kecil 2 byte aja
    cmp r8d, 256
    jb .s_two
%endif
    mov eax, 1
    cmp edx, 0
    jl .s_neg
    cmp ecx, 255
    jle .s_set
    jmp .s_two
.s_neg:
    cmp edx, -128
    jl .s_two
    cmp ecx, 127
    jle .s_set
.s_two:
    mov eax, 2
    cmp edx, -32768
    jl .s_n
    cmp ecx, 32767
    jg .s_n
.s_set:
    mov rcx, [av_sz]
    mov [rcx + rsi * 4], eax
.s_n:
    inc esi
    jmp .s
.r:
    ENDF
; variabel ecx array angka? z kalo iya, eax = banyaknya elemen
.int_arr:
    VARP rdx, ecx
    mov eax, [rdx + VR_ALEN]
    test eax, eax
    jz .ia_no
    cmp word [rdx + VR_TYPE], TY_INT
    ret
.ia_no:
    cmp eax, 1
    ret
; isi awal semua variabel balik ke nol
.zero:
    xor ecx, ecx
    mov rax, [v_lo]
    mov rdx, [v_hi]
.z:
    cmp ecx, dword [g_nvars]
    jae .z_r
    mov dword [rax + rcx * 4], 0
    mov dword [rdx + rcx * 4], 0
    inc ecx
    jmp .z
.z_r:
    ret

; unit yang barusan dibangun: jangkauan semua yang disimpan ke array dicatat
FUNC arr_note
    mov esi, H_FIRST
.l:
    add rsi, [ir]
    mov esi, [rsi + N_NEXT]
    cmp esi, H_LAST
    je .r
    mov ebx, esi
    add rbx, [ir]
    mov eax, [rbx + N_B]
    cmp byte [rbx + N_OP], O_STORE
    je .note
    cmp byte [rbx + N_OP], O_FILL
    jne .l
    mov eax, [rbx + N_A]
.note:
    mov edi, eax
    mov ecx, [rbx + N_C]
    VARP rdx, ecx
    cmp word [rdx + VR_TYPE], TY_INT
    jne .l
    ND rdi, edi
    mov rdx, [av_note]
    lea rdx, [rdx + rcx * 8]
    mov eax, [rdi + N_LO]
    cmp dword [av_exact], 0
    jne .exact
    cmp eax, [rdx]
    jge .hi
    mov dword [av_chg], 1
    ; dilebarin langsung ke batas ukuran berikutnya
    mov ecx, -128
    cmp eax, ecx
    jge .lo_set
    mov ecx, -32768
    cmp eax, ecx
    jge .lo_set
    mov ecx, -0x3FFFFFFF
    cmp eax, ecx
    jge .lo_set
    mov ecx, INT_MIN
.lo_set:
    mov [rdx], ecx
.hi:
    mov eax, [rdi + N_HI]
    cmp eax, [rdx + 4]
    jle .l
    ; batas atas dicoba pas dulu, biar pengalian vektor tau angkanya kecil
    cmp dword [rdx + 4], 0
    je .hi_set
    mov dword [av_chg], 1
    ; terus ke 2^k - 1 terdekat. kalo masih naik juga, langsung ke batas ukuran berikutnya
    cmp dword [av_pass], 4
    jae .hi_size
    mov ecx, 1
.hi_l:
    lea ecx, [ecx + ecx + 1]
    cmp ecx, eax
    jb .hi_l
    jmp .hi_up
.hi_size:
    mov ecx, 127
    cmp eax, ecx
    jle .hi_up
    mov ecx, 255
    cmp eax, ecx
    jle .hi_up
    mov ecx, 32767
    cmp eax, ecx
    jle .hi_up
    mov ecx, 0xFFFFF
    cmp eax, ecx
    jle .hi_up
    mov ecx, 0x3FFFFFFF             ; dua yang segini dijumlahin masih muat
    cmp eax, ecx
    jle .hi_up
    mov ecx, INT_MAX
.hi_up:
    mov eax, ecx
.hi_set:
    mov dword [av_chg], 1
    mov [rdx + 4], eax
    jmp .l
.exact:
    cmp eax, [rdx]
    jge .ex_hi
    mov [rdx], eax
.ex_hi:
    mov eax, [rdi + N_HI]
    cmp eax, [rdx + 4]
    jle .l
    mov [rdx + 4], eax
    jmp .l
.r:
    ENDF
