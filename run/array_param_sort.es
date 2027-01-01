data.int[10] = 5, 3, 9, 1, 7, 2, 8, 6, 4, 3
pecahan.float[6] = 2.5, -1.0, 9.75, 0.0, 2.25, -8.5

def tukar(a, i, j):
  t.int = a[i]
  a[i] = a[j]
  a[j] = t

def cepat(a, lo, hi):
  if lo >= hi:
    return
  p.int = a[hi]
  k.int = lo
  for i in range(lo, hi - 1):
    if a[i] < p:
      tukar(a, i, k)
      k += 1
  tukar(a, k, hi)
  cepat(a, lo, k - 1)
  cepat(a, k + 1, hi)

def gabung(a, t, lo, m, hi):
  i.int = lo
  j.int = m + 1
  for k in range(lo, hi):
    if j > hi:
      t[k] = a[i]
      i += 1
    else:
      if i <= m and a[i] <= a[j]:
        t[k] = a[i]
        i += 1
      else:
        t[k] = a[j]
        j += 1
  for k in range(lo, hi):
    a[k] = t[k]

def urut(a, lo, hi):
  bantu.float[6] = 0.0
  jejak.int[2] = 0
  m.int = (lo + hi) / 2
  if lo < hi:
    jejak[1] = lo
    jejak[2] = hi
    urut(a, lo, m)
    urut(a, m + 1, hi)
    if jejak[1] isnot lo or jejak[2] isnot hi:
      print>>"rusak"
    gabung(a, bantu, lo, m, hi)

def cetak(a):
  for i in range(a.len):
    show>>{a[i]} " "
  print>>""

cepat(data, 1, data.len)
cetak(data)
urut(pecahan, 1, pecahan.len)
cetak(pecahan)

def ganjil(a, n):
  if n is 0:
    return a[2]
  a[2] += n
  return genap(a, n - 1)

def genap(a, n):
  if n is 0:
    return a[1]
  a[1] += n
  return ganjil(a, n - 1)

print>>genap(data, 5)
print>>ganjil(data, 4)
cetak(data)
