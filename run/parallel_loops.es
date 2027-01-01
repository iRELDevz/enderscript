// heavy outer loops: rounds do not affect each other, so several cores may share the work. the result must stay the same
// 重い外側ループ: 各周回は互いに独立なので複数コアで分担できる。結果は変わらないこと
// loop luar yang berat: tiap putaran ga saling nyenggol, jadi boleh dikerjain beberapa inti. hasilnya harus tetep sama
t.int[40000] =
u.int[40000] =
v.float[300] = 0.0
i.int = 0
j.int = 0
k.int = 0
n.int = 0
s.int = 0
s2.int = 0
x.int = 0
c.int = 0
last.int = 0
best.int = 0
where.int = 0
low.int = 1000000
lowat.int = 0
f.float = 0.0
// yang paling lama, kalo sama yang duluan. sekalian jumlah sama isi putaran terakhir
for i in range(60000):
  x = i
  c = 0
  while x > 1:
    if x % 2 is 0:
      x = x / 2
    else:
      x = x * 3 + 1
    c = c + 1
  s = s + c
  if c > best:
    best = c
    where = i
  if c < low:
    low = c
    lowat = i
  last = c * 7 - i
print>>{s}" "{best}" "{where}" "{low}" "{lowat}" "{last}" "{c}" "{x}" "{i}
// satu baris satu putaran
for i in range(200):
  for j in range(200):
    x = i * j
    for k in range(40):
      x = (x * 17 + k) % 10007
    t[(i - 1) * 200 + j] = x
s = 0
for i in range(40000):
  s = s * 31 + t[i]
print>>{s}" "{t[1]}" "{t[200]}" "{t[201]}" "{t[40000]}" "{x}" "{j}" "{k}
// baris berikutnya butuh baris sebelumnya: ga boleh dibagi
for i in range(199):
  for j in range(200):
    t[i * 200 + j] = (t[(i - 1) * 200 + j] * 3 + t[i * 200 + j]) % 100003
s = 0
for i in range(40000):
  s = s * 31 + t[i]
print>>s
// dua tempat yang jaraknya baru ketauan pas jalan, yang ditulis terakhir yang kepake
def shifted(t, n, p, q):
  i.int = 0
  k.int = 0
  x.int = 0
  for i in range(n):
    x = i
    for k in range(60):
      x = (x * 5 + k) % 9973
    t[i + p] = x
    t[i + q] = x + i
  return t[n] + t[n / 2 + p] * 3
print>>{shifted(t, 30000, t[1] % 7 + 3, 5)}" "{shifted(t, 20000, 9, 9)}
s = 0
for i in range(40000):
  s = s * 31 + t[i]
print>>s
def rows(t, u, n, m):
  i.int = 0
  j.int = 0
  k.int = 0
  s.int = 0
  got.int = 0
  top.int = -1
  at.int = 0
  for i in range(n):
    s = 0
    for k in range(6):
      for j in range(m):
        s = s + t[(i - 1) * m + j] * k
    u[i] = s
    got = got + s % 1000
    if s > top:
      top = s
      at = i
  return got + top + at + s + i
// dipanggil berkali-kali, kadang kosong, kadang cuma satu putaran
s = 0
s2 = 0
for n in range(150):
  s = s * 7 + rows(t, u, n + 49, 200)
  s = s * 7 + rows(t, u, n % 3, 100)
  s2 = s2 + u[n % 49 + 1]
print>>{s}" "{s2}
// pecahan: jumlahnya di dalam putaran, urutannya tetep
for i in range(300):
  f = 0.0
  for k in range(3000):
    f = f + float(t[k]) * 0.001 / float(i + k)
  v[i] = f
f = 0.0
for i in range(300):
  f = f + v[i]
print>>f
print>>{v[1]}" "{v[300]}
