declare.i = int
declare.jumlah = int
declare.beda = int
data.int[3000] = 0
sisa.int[3000] = 0
hasil.int[3000] = 0

//satu loop: sisi kirinya bisa habis duluan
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

//tiga while: sisanya disalin belakangan
def gabung2(a, t, lo, m, hi):
  i.int = lo
  j.int = m + 1
  k.int = lo
  while i <= m and j <= hi:
    if a[i] <= a[j]:
      t[k] = a[i]
      i += 1
    else:
      t[k] = a[j]
      j += 1
    k += 1
  while i <= m:
    t[k] = a[i]
    i += 1
    k += 1
  while j <= hi:
    t[k] = a[j]
    j += 1
    k += 1
  for q in range(lo, hi):
    a[q] = t[q]

def urut(a, t, lo, hi, cara):
  if lo >= hi:
    return
  m.int = (lo + hi) / 2
  urut(a, t, lo, m, cara)
  urut(a, t, m + 1, hi, cara)
  if cara is 1:
    gabung(a, t, lo, m, hi)
  else:
    gabung2(a, t, lo, m, hi)

def acak(a, n, benih, batas):
  x.int = benih
  for i in range(n):
    x = x * 1103515245 + 12345
    a[i] = x / 65536 % batas

def kacau(a, n):
  c.int = 0
  for i in range(2, n):
    if a[i - 1] > a[i]:
      c += 1
  return c

for n in range(70):
  acak(data, n, n, 50)
  acak(hasil, n, n, 50)
  urut(data, sisa, 1, n, 1)
  urut(hasil, sisa, 1, n, 2)
  jumlah = jumlah + kacau(data, n) + kacau(hasil, n)
  for i in range(n):
    beda = beda * 31 + data[i]
    if data[i] isnot hasil[i]:
      jumlah += 1
print>>jumlah
print>>beda
for b in range(3):
  acak(data, 3000, b, 30000)
  urut(data, sisa, 1, 3000, 1)
  acak(hasil, 3000, b, 30000)
  urut(hasil, sisa, 1, 3000, 2)
  print>>{kacau(data, 3000)} " " {kacau(hasil, 3000)} " " {data[1]} " " {data[1500]} " " {hasil[1500]} " " {hasil[3000]}
