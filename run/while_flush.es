// printed output is shown before a long loop starts. the simd values must not get corrupted
// 長いループの前に、出力済みの内容を表示する。simd の値を壊してはいけない
// yang udah dicetak ditampilin dulu sebelum loop panjang. nilai simd-nya ga boleh ikut rusak
p.int = input
r.int = 1
declare.i = int
a.int[200] = 0
for i in range(200):
  a[i] = i % 3
print>>"mulai"
while r >= 0:
  r -= 1
  i = p
  while i <= 200:
    a[i] = a[i] * 2 + i
    i += 1
for i in range(200):
  print>>{i}" "{a[i]}
// pembagian yang konstantanya kebanyakan buat register
declare.t = int
declare.u = int
c.int[300] = 0
for q in range(2):
  for i in range(p + 66):
    t = 3 + c[i]
    t = 270485971
    u = u + t / (i * 2 - 1)
print>>{u}
u = 0
for q in range(2):
  for i in range(p - 30):
    t = 3 + c[i]
    t = 270485971
    u = u + t / (i * 2 - 1)
print>>{u}
