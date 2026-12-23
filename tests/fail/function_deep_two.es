// dua fungsi saling manggil, ada array yang ikut disimpen
def a(n):
  isi.int[50] = n
  b(n + 1)
  print>>isi[1]

def b(n):
  a(n + 1)
  print>>n

a(1)
