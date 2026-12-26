// yang di link.asm versi arm64, dibangun pake as (linux) atau clang (windows)
    .text
    .globl kali, tambah, jumlah, dobel, salam, besar, hitung, kosong
    .p2align 2

// def kali.int(a.int, b.int)
kali:
    mul w0, w0, w1
    ret

// def tambah.float(a.float, b.float)
tambah:
    fadd d0, d0, d1
    ret

// def jumlah.int(a.int[]): alamat elemen pertama, terus banyaknya
jumlah:
    mov w9, #0
1:  ldr w10, [x0], #4
    add w9, w9, w10
    subs w1, w1, #1
    b.ne 1b
    mov w0, w9
    ret

// def dobel(a.float[])
dobel:
    ldr d0, [x0]
    fadd d0, d0, d0
    str d0, [x0], #8
    subs w1, w1, #1
    b.ne dobel
    ret

// def salam.str(n.str): alamat teks, panjangnya, tempat nulis hasilnya -> panjang hasilnya
salam:
    adrp x9, prefix
    add x9, x9, :lo12:prefix
    ldr w10, [x9]
    str w10, [x2], #4
    add w11, w1, #4
2:  subs w1, w1, #1
    b.lt 3f
    ldrb w10, [x0, w1, uxtw]
    strb w10, [x2, w1, uxtw]
    b 2b
3:  mov w0, w11
    ret

// def besar.bool(n.int)
besar:
    cmp w0, #100
    cset w0, gt
    ret

// def hitung.int(): variabel di dalem berkasnya tetep kesimpen
hitung:
    adrp x9, count
    ldr w0, [x9, :lo12:count]
    add w0, w0, #1
    str w0, [x9, :lo12:count]
    adrp x9, empty
    add x9, x9, :lo12:empty
    ldr w10, [x9]
    add w0, w0, w10
    ret

// def kosong.str(n.int): panjangnya minus = null
kosong:
    ret

    .data
    .p2align 2
prefix:
    .ascii "hai "
count:
    .word 40

    .bss
    .p2align 2
empty:
    .space 400
