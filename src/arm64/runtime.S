#include "defs.inc"

    RODATA
    .p2align 4
    .globl rt_start, rt_size, rt_offsets, rt_consts
rt_start:

rt_write:
    stp x29, x30, [sp, #-32]!
    stp x19, x20, [sp, #16]
    mov x19, x0
    mov x20, x1
1:  cbz x20, 9f
    ldr w9, [x28, #RT_OUT_LEN]
    mov w10, #RT_BUF_SIZE
    subs w11, w10, w9
    b.ne 2f
    bl rt_flush
    b 1b
2:  cmp x11, x20
    csel x11, x11, x20, ls
    ldr x12, [x28, #RT_BUFPTR]
    add x12, x12, x9
    sub x20, x20, x11
    add w9, w9, w11
    str w9, [x28, #RT_OUT_LEN]
3:  ldrb w13, [x19], #1
    strb w13, [x12], #1
    subs x11, x11, #1
    b.ne 3b
    b 1b
9:  ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

rt_write_int:
    stp x29, x30, [sp, #-48]!
    sxtw x9, w0
    add x10, sp, #48
    mov x11, x10
    mov w12, #0
    cmp x9, #0
    b.ge 1f
    neg x9, x9
    mov w12, #1
1:  mov x13, #10
2:  udiv x14, x9, x13
    msub x15, x14, x13, x9
    add w15, w15, #'0'
    strb w15, [x11, #-1]!
    mov x9, x14
    cbnz x9, 2b
    cbz w12, 3f
    mov w15, #'-'
    strb w15, [x11, #-1]!
3:  mov x0, x11
    sub x1, x10, x11
    bl rt_write
    ldp x29, x30, [sp], #48
    ret

rt_write_bool:
    ldr x9, [x28, #RT_CONST]
    cbz w0, 1f
    mov x0, x9
    mov x1, #4
    b rt_write
1:  add x0, x9, #RC_FALSE
    mov x1, #5
    b rt_write

rt_write_str:
    ldr x9, [x0]
    cbz x9, 1f
    ldrh w1, [x0, #8]
    mov x0, x9
    b rt_write
1:  ldr x0, [x28, #RT_CONST]
    add x0, x0, #RC_NULL
    mov x1, #4
    b rt_write

rt_flush:
#if defined(TARGET_WINDOWS)
    stp x29, x30, [sp, #-16]!
    ldr w2, [x28, #RT_OUT_LEN]
    cbz w2, 1f
    ldr x0, [x28, #RT_STDOUT]
    ldr x1, [x28, #RT_BUFPTR]
    add x3, x28, #RT_WRITTEN
    mov x4, #0
    ldr x16, [x28, #RT_WRITEFILE]
    blr x16
    str wzr, [x28, #RT_OUT_LEN]
1:  ldp x29, x30, [sp], #16
    ret
#else
    ldr w2, [x28, #RT_OUT_LEN]
    cbz w2, 3f
    ldr x1, [x28, #RT_BUFPTR]
1:  mov x0, #1
    mov x8, #64
    svc #0
    cmp x0, #0
    b.le 2f
    add x1, x1, x0
    subs x2, x2, x0
    b.ne 1b
2:  str wzr, [x28, #RT_OUT_LEN]
3:  ret
#endif

rt_str_eq:
    cbz x0, 3f
    cbz x2, 2f
    cmp x1, x3
    b.ne 2f
1:  cbz x1, 4f
    ldrb w9, [x0], #1
    ldrb w10, [x2], #1
    cmp w9, w10
    b.ne 2f
    sub x1, x1, #1
    b 1b
3:  cbnz x2, 2f
4:  mov w0, #1
    ret
2:  mov w0, #0
    ret

rt_index:
    adr x9, rt_s_index
    mov x10, #(rt_s_index_end - rt_s_index)
    b rt_fail

rt_div_zero:
    adr x9, rt_s_divz
    mov x10, #(rt_s_divz_end - rt_s_divz)
rt_fail:
    mov w19, w0
    mov x22, x9
    mov x23, x10
    bl rt_flush
    sub sp, sp, #96
    add x21, sp, #96
#if defined(TARGET_WINDOWS)
    mov w9, #0x0A0D
    strh w9, [x21, #-2]
    sub x20, x21, #2
#else
    mov w9, #10
    strb w9, [x21, #-1]
    sub x20, x21, #1
#endif
    mov w10, #10
1:  udiv w11, w19, w10
    msub w12, w11, w10, w19
    add w12, w12, #'0'
    strb w12, [x20, #-1]!
    mov w19, w11
    cbnz w19, 1b
    mov x9, x22
    mov x10, x23
    sub x20, x20, x10
    mov x11, #0
2:  ldrb w12, [x9, x11]
    strb w12, [x20, x11]
    add x11, x11, #1
    cmp x11, x10
    b.lo 2b
#if defined(TARGET_WINDOWS)
    mov w0, #-12
    ldr x16, [x28, #RT_GETSTD]
    blr x16
    mov x1, x20
    sub x2, x21, x20
    add x3, x28, #RT_WRITTEN
    mov x4, #0
    ldr x16, [x28, #RT_WRITEFILE]
    blr x16
    mov w0, #1
    ldr x16, [x28, #RT_EXIT]
    blr x16
#else
    mov x0, #2
    mov x1, x20
    sub x2, x21, x20
    mov x8, #64
    svc #0
    mov x0, #1
    mov x8, #94
    svc #0
#endif

rt_read_line:
    stp x29, x30, [sp, #-64]!
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    str w0, [sp, #48]
    ldr w9, [x28, #RT_INLEFT]
    mov w10, #65536
    cmp w9, w10
    b.hs 3f
#if defined(TARGET_WINDOWS)
    mov x0, #0
    mov x1, #IN_SIZE
    mov x2, #0x3000
    mov x3, #4
    ldr x16, [x28, #RT_VALLOC]
    blr x16
#else
    mov x0, #0
    mov x1, #IN_SIZE
    mov x2, #3
    mov x3, #0x22
    mov x4, #-1
    mov x5, #0
    mov x8, #222
    svc #0
    cmn x0, #4096
    b.hi .Lrl_full
#endif
    cbz x0, .Lrl_full
    str x0, [x28, #RT_INPOS]
    mov w9, #IN_SIZE
    str w9, [x28, #RT_INLEFT]
3:  ldr x19, [x28, #RT_INPOS]
    ldr x22, [x28, #RT_RDBUF]
    mov x20, #0
    mov w21, #0
.Lrl_scan:
    ldp w9, w10, [x22]
    cmp w9, w10
    b.hs .Lrl_refill
    mov w21, #1
    add x11, x22, #16
    mov w14, #65535
    movi v2.16b, #10
    // 16 byte sekali jalan selama masih muat di dua sisi
1:  add w12, w9, #16
    add w13, w20, #16
    cmp w12, w10
    ccmp w13, w14, #2, ls
    b.hi 2f
    ldr q0, [x11, x9]
    cmeq v1.16b, v0.16b, v2.16b
    str q0, [x19, x20]
    shrn v1.8b, v1.8h, #4
    fmov x15, d1
    cbnz x15, 4f
    mov w9, w12
    mov w20, w13
    b 1b
4:  rbit x15, x15
    clz x15, x15
    add w20, w20, w15, lsr #2
    add w9, w9, w15, lsr #2
    add w9, w9, #1
    b .Lrl_nl
2:  cmp w9, w10
    b.hs 6f
    ldrb w12, [x11, x9]
    add w9, w9, #1
    cmp w12, #10
    b.eq .Lrl_nl
    cmp w20, w14
    b.hs 2b
    strb w12, [x19, x20]
    add w20, w20, #1
    b 2b
6:  str w9, [x22]
.Lrl_refill:
    bl rt_flush
#if defined(TARGET_WINDOWS)
    ldr x0, [x28, #RT_STDIN]
    add x1, x22, #16
    mov w2, #RD_SIZE
    add x3, sp, #52
    str wzr, [sp, #52]
    mov x4, #0
    ldr x16, [x28, #RT_READFILE]
    blr x16
    cbz w0, .Lrl_eof
    ldr w0, [sp, #52]
    cbz w0, .Lrl_eof
#else
    mov x0, #0
    add x1, x22, #16
    mov x2, #RD_SIZE
    mov x8, #63
    svc #0
    cmp x0, #0
    b.le .Lrl_eof
#endif
    // bacaan pertama: BOM utf-8 bukan bagian dari input, lewatin
    mov w9, #0
    ldr w10, [x22, #8]
    cbnz w10, 5f
    mov w10, #1
    str w10, [x22, #8]
    cmp w0, #3
    b.lo 5f
    ldr w10, [x22, #16]
    and w10, w10, #0xFFFFFF
    MOV32 w11, 0xBFBBEF
    cmp w10, w11
    b.ne 5f
    mov w9, #3
5:  stp w9, w0, [x22]
    b .Lrl_scan
.Lrl_nl:
    str w9, [x22]
    b .Lrl_done
.Lrl_eof:
    cbnz w21, .Lrl_done
    mov x0, #0
    mov x1, #0
    b .Lrl_ret
.Lrl_done:
    cbz x20, 2f
    sub x9, x20, #1
    ldrb w10, [x19, x9]
    cmp w10, #13
    b.ne 2f
    mov x20, x9
2:  mov x0, x19
    mov x1, x20
.Lrl_ret:
    ldp x19, x20, [sp, #16]
    ldp x21, x22, [sp, #32]
    ldp x29, x30, [sp], #64
    ret

.Lrl_full:
    ldr w0, [sp, #48]
    adr x9, rt_s_inbig
    mov x10, #(rt_s_inbig_end - rt_s_inbig)
    b rt_fail

rt_input_str:
    stp x29, x30, [sp, #-32]!
    str x19, [sp, #16]
    mov x19, x0
    mov w0, w1
    bl rt_read_line
    str x0, [x19]
    strh w1, [x19, #8]
    cbz x0, 1f
    ldr x9, [x28, #RT_INPOS]
    add x9, x9, x1
    str x9, [x28, #RT_INPOS]
    ldr w9, [x28, #RT_INLEFT]
    sub w9, w9, w1
    str w9, [x28, #RT_INLEFT]
1:  ldr x19, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

rt_input_int:
    stp x29, x30, [sp, #-16]!
    bl rt_read_line
    mov w2, #0
    cbz x0, 9f
    add x1, x0, x1
1:  cmp x0, x1
    b.hs 9f
    ldrb w9, [x0]
    cmp w9, #' '
    b.eq 2f
    cmp w9, #9
    b.ne 3f
2:  add x0, x0, #1
    b 1b
3:  mov w3, #0
    cmp w9, #'-'
    b.ne 4f
    mov w3, #1
    add x0, x0, #1
    b 5f
4:  cmp w9, #'+'
    b.ne 5f
    add x0, x0, #1
5:  cmp x0, x1
    b.hs 6f
    ldrb w9, [x0]
    sub w9, w9, #'0'
    cmp w9, #9
    b.hi 6f
    mov w10, #10
    madd w2, w2, w10, w9
    add x0, x0, #1
    b 5b
6:  cbz w3, 9f
    neg w2, w2
9:  mov w0, w2
    ldp x29, x30, [sp], #16
    ret

rt_s_inbig:
    .ascii "runtime error: too much input on line "
rt_s_inbig_end:
rt_s_divz:
    .ascii "runtime error: division by zero on line "
rt_s_divz_end:
rt_s_index:
    .ascii "runtime error: array index out of range on line "
rt_s_index_end:
    .p2align 2

rt_end:

    .p2align 2
rt_size:
    .word rt_end - rt_start
rt_offsets:
    .word rt_write - rt_start
    .word rt_write_int - rt_start
    .word rt_write_bool - rt_start
    .word rt_write_str - rt_start
    .word rt_flush - rt_start
    .word rt_div_zero - rt_start
    .word rt_str_eq - rt_start
    .word rt_input_str - rt_start
    .word rt_input_int - rt_start
    .word rt_index - rt_start
rt_consts:
    .ascii "truefalsenull"
    .byte 0, 0, 0
