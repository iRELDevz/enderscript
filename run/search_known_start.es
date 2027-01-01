// two searches in a function whose parameters have a known range, with loop limits larger than the array
// 引数の範囲が分かっている関数内の 2 つの探索。ループの上限は配列の要素数より大きい
// dua pencarian di dalam fungsi yang modalnya ketauan dari mana sampai mana, batas loopnya lebih dari isi array
angka.int[3000] = 0
benih.int = 77
i.int = 0
for i in range(3000):
  benih = benih * 1103515245 + 12345
  angka[i] = benih / 65536 % 1000
def urut(kiri, kanan):
  if kiri >= kanan:
    return
  p.int = angka[(kiri + kanan) / 2]
  i.int = kiri
  j.int = kanan
  k.int = 0
  x.int = 0
  t.int = 0
  for k in range(9000):
    for x in range(9000):
      if angka[i] >= p:
        break
      i = i + 1
    for x in range(9000):
      if angka[j] <= p:
        break
      j = j - 1
    if i <= j:
      t = angka[i]
      angka[i] = angka[j]
      angka[j] = t
      i = i + 1
      j = j - 1
    if i > j:
      break
  urut(kiri, j)
  urut(i, kanan)
urut(1, 3000)
s.int = 0
for i in range(2999):
  if angka[i] > angka[i + 1]:
    s += 1
print>>s
for i in range(10):
  print>>angka[i * 300]
s = 0
for i in range(3000):
  s = (s * 31 + angka[i]) % 1000003
print>>s
