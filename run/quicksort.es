// a for whose variable is unused, and which stops based on the array contents
// 変数を使わず、配列の中身によって止まる for
// for yang variabelnya ga kepake, berentinya dari isi arraynya
a.int[2000] = 0
s.int = 7
i.int = 0
for i in range(2000):
  s = (s * 1021 + 401) % 65536
  a[i] = s - 30000

def urut(kiri, kanan):
  if kiri >= kanan:
    return
  p.int = a[(kiri + kanan) / 2]
  i.int = kiri
  j.int = kanan
  t.int = 0
  k.int = 0
  x.int = 0
  for k in range(4000000):
    for x in range(4000000):
      if a[i] >= p:
        break
      i = i + 1
    for x in range(4000000):
      if a[j] <= p:
        break
      j = j - 1
    if i <= j:
      t = a[i]
      a[i] = a[j]
      a[j] = t
      i = i + 1
      j = j - 1
    if i > j:
      break
  urut(kiri, j)
  urut(i, kanan)

urut(1, 2000)
n.int = 0
for i in range(1999):
  if a[i] > a[i + 1]:
    n = n + 1
print>>{n}" "{a[1]}" "{a[1000]}" "{a[2000]}
