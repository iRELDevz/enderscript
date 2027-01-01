nilai.int[3] = 1, 2, 3
def ambil(a, i):
  a[1] = a[1] + 1
  return a[i]
print>>ambil(nilai, 3)
print>>ambil(nilai, 1)
print>>ambil(nilai, 4)
