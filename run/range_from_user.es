// bounds and step come from input
// 範囲と増分を入力から受け取る
// batas sama lompatnya dari input
declare.dari = int
declare.sampai = int
declare.lompat = int
declare.i = int
declare.n = int
declare.s = int
isi.int[1000] = 1
for n in range(6):
  dari = input
  sampai = input
  lompat = input
  s = 0
  i = -5
  for i in range(dari, sampai, lompat):
    s += i * n
  print>>{s}" "{i}
  s = 0
  for i in range(dari, sampai):
    s += i
  print>>{s}" "{i}
for i in range(1, 1000):
  isi[i] = i * 7 % 13
dari = 17
for i in range(dari, dari * 50, dari + 4):
  isi[i] -= 20
s = 0
for i in range(1000, 1, -1):
  s = s * 3 + isi[i]
print>>{s}
