; satu berkas buat windows sama linux, 64 sama 32 bit.
; A0..A3 = nilai ke-1 sampai ke-4. di x86 semua nilai lewat stack
%ifidn __OUTPUT_FORMAT__, win64
    default rel
    %define SYM(x) x
    %define A0 rcx
    %define A1 rdx
    %define A2 r8
    %define A0d ecx
    %define A1d edx
    %define A2d r8d
    %define X64
%elifidn __OUTPUT_FORMAT__, elf64
    default rel
    %define SYM(x) x
    %define A0 rdi
    %define A1 rsi
    %define A2 rdx
    %define A0d edi
    %define A1d esi
    %define A2d edx
    %define X64
%elifidn __OUTPUT_FORMAT__, win32
    %define SYM(x) _ %+ x
%else
    %define SYM(x) x
%endif

section .text
global SYM(kali), SYM(tambah), SYM(jumlah), SYM(dobel), SYM(salam), SYM(besar), SYM(hitung), SYM(kosong)

%ifdef X64
; def kali.int(a.int, b.int)
SYM(kali):
    mov eax, A0d
    imul eax, A1d
    ret

; def tambah.float(a.float, b.float)
SYM(tambah):
    addsd xmm0, xmm1
    ret

; def jumlah.int(a.int[]): alamat elemen pertama, terus banyaknya
SYM(jumlah):
    xor eax, eax
.next:
    add eax, [A0]
    add A0, 4
    dec A1d
    jnz .next
    ret

; def dobel(a.float[])
SYM(dobel):
    movsd xmm0, [A0]
    addsd xmm0, xmm0
    movsd [A0], xmm0
    add A0, 8
    dec A1d
    jnz SYM(dobel)
    ret

; def salam.str(n.str): alamat teks, panjangnya, tempat nulis hasilnya -> panjang hasilnya
SYM(salam):
    mov dword [A2], "hai "
    lea eax, [A1 + 4]
.copy:
    dec A1d
    js .done
    mov r10b, [A0 + A1]
    mov [A2 + A1 + 4], r10b
    jmp .copy
.done:
    ret

; def besar.bool(n.int)
SYM(besar):
    cmp A0d, 100
    setg al
    ret

; def hitung.int(): variabel di dalem berkasnya tetep kesimpen
SYM(hitung):
    lea rax, [count]
    inc dword [rax]
    mov eax, [rax]
    add eax, [empty]
    ret

; def kosong.str(n.int): panjangnya minus = null
SYM(kosong):
    mov eax, A0d
    ret
%else
SYM(kali):
    mov eax, [esp + 4]
    imul eax, [esp + 8]
    ret

SYM(tambah):
    fld qword [esp + 4]
    fadd qword [esp + 12]
    ret

SYM(jumlah):
    mov ecx, [esp + 4]
    mov edx, [esp + 8]
    xor eax, eax
.next:
    add eax, [ecx]
    add ecx, 4
    dec edx
    jnz .next
    ret

SYM(dobel):
    mov ecx, [esp + 4]
    mov edx, [esp + 8]
.next:
    fld qword [ecx]
    fadd st0, st0
    fstp qword [ecx]
    add ecx, 8
    dec edx
    jnz .next
    ret

SYM(salam):
    push ebx
    mov ecx, [esp + 8]
    mov edx, [esp + 12]
    mov ebx, [esp + 16]
    mov dword [ebx], "hai "
    lea eax, [edx + 4]
    push eax
.copy:
    dec edx
    js .done
    mov al, [ecx + edx]
    mov [ebx + edx + 4], al
    jmp .copy
.done:
    pop eax
    pop ebx
    ret

SYM(besar):
    cmp dword [esp + 4], 100
    setg al
    ret

SYM(hitung):
    inc dword [count]
    mov eax, [count]
    add eax, [empty]
    ret

SYM(kosong):
    mov eax, [esp + 4]
    ret
%endif

section .data
count: dd 40

section .bss
empty: resd 100
