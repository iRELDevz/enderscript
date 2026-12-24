nilai.int[3] = 1, 2, 3
def putar(a):
  baru.int[3] = 4, 5, 6
  return putar(baru) + a[1]
print>>putar(nilai)
