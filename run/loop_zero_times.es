// loops that may run zero times, then variables that go up / down with the counter are used again afterwards
// 0 回で終わりうるループと、カウンタと一緒に増減する変数のループ後の再利用
// loop yang bisa jalan nol kali, terus variabel yang naik / turun bareng counternya dipakai lagi sesudahnya
t.int[5] = 9, 0, 1, 0, 3
g.float[40] = 0.0
n.int = 0
k.int = 0
m.int = 0
w.int = 0
q.int = 0
lo.int = 0
hi.int = 0
for z in range(5):
  n = t[z]
  k = n
  m = n + 1
  for w in range(n):
    k += 1
    m = m - 1
  if k < 1:
    print>>"kosong " {k}
  else:
    print>>"isi " {k}
  if m > 1:
    print>>"lebih " {m}
  print>>k / 2
  for q in range(n, 1, -1):
    print>>q
def isi(g, lo, n):
  hi.int = lo + n - 1
  k.int = n
  for w in range(n):
    k += 1
  for q in range(hi, lo, -1):
    g[q] += 1.5
  if k is 0:
    return 0 - 1
  return k
for z in range(5):
  print>>isi(g, z + 1, t[z])
print>>isi(g, 20, 0)
for z in range(24):
  print>>g[z]
