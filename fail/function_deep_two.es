// two functions calling each other, with an array that has to be saved too
// 相互に呼び出す 2 つの関数。配列の退避も必要
// dua fungsi saling manggil, ada array yang ikut disimpen
def a(n):
  isi.int[5000] = n
  b(n + 1)
  print>>isi[1]

def b(n):
  a(n + 1)
  print>>n

a(1)
