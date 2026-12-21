BSS
g_image resq 1
g_image_size resq 1
CODE
codegen:
    call pool_compact
    ret
