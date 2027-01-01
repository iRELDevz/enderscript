// the same function call in every round of a loop
// ループの毎回で同じ関数呼び出し
// panggilan fungsi yang sama di tiap putaran loop
i.int = 0
j.int = 0
s.int = 0
n.int = 6
g.int = 2
banyak.int = 0
f.float = 0.0
a.int[20] = 0
def jumlah(m.int):
  k.int = 0
  h.int = 0
  for k in range(1, m):
    h += a[k] * g
  return h
def pohon(q.int, d.int):
  if q is 0:
    return 0
  return a[q] * d + pohon(q / 2, d + 1) + pohon(q / 3, d + 1)
def cetak(m.int):
  k.int = 0
  for k in range(1, m):
    banyak += 1
  print>>"dipanggil "{m}
  return m
def rata(m.int):
  k.int = 0
  h.float = 0.0
  for k in range(1, m):
    h += a[k] / 2.0
  return h
for i in range(1, 20):
  a[i] = i * 7 % 11
loops(5):
  s += jumlah(10)
print>>{s}
for i in range(1, 4):
  s = s * 3 + pohon(19, 1) - jumlah(n)
print>>{s}
// the condition of a while
i = 0
while i < jumlah(3):
  i += 1
print>>{i}
// the array, the argument, or a variable it reads changes in the loop
s = 0
for i in range(1, 6):
  s += jumlah(6)
  a[3] = i
print>>{s}
s = 0
for i in range(1, 6):
  s += jumlah(n)
  n += 1
print>>{s}" "{n}
s = 0
for i in range(1, 6):
  s += jumlah(4)
  g += 1
print>>{s}" "{g}
// it prints, so it has to run every time
s = 0
loops(3):
  s += cetak(2)
print>>{s}" "{banyak}
// no rounds, no call
n = 0
for i in range(1, n):
  s += cetak(9)
print>>{s}" "{banyak}
for i in range(1, 3):
  f += rata(8)
print>>{f}
