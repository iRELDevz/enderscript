// loops that run many rounds at once: 8, 16 and 32 bit lanes, plus the leftover rounds
// 多数の周回をまとめて実行するループ: 8、16、32 ビットのレーンと、余りの周回
// loop yang dijalanin banyak putaran sekaligus: lajur 8, 16, 32 bit, plus sisa putarannya
a.int[1000] =
b.int[1000] =
c.int[1000] =
d.int[1000] =
s.int = 0
t.int = 0
u.int = 0
n.int = 0
k.int = 0
j.int = 0
last.int = 0
for i in range(1000):
  a[i] = i * 7 % 256
  b[i] = i * 5 % 256 - 128
  c[i] = i * 331 % 65536 - 32768
  d[i] = i * 1103515245 + 12345
// putaran pas, kurang satu, lebih satu
for n in range(40):
  s = 0
  t = 0
  u = 0
  for k in range(n + 60):
    s = s + a[k]
    t = t - b[k]
    u = u + c[k]
  print>>{n}" "{s}" "{t}" "{u}
// pilih, banding, topeng dibalik
s = 0
t = 0
u = 0
for k in range(997):
  if a[k] > 100:
    s = s + 1
  if b[k] isnot 0 and b[k] <= 60:
    t = t + b[k] * 3
  if d[k] < 0 or c[k] >= 1000:
    u = u + 1
  else :
    u = u - 2
print>>{s}" "{t}" "{u}
// isi array dari array lain, lebar lajurnya beda-beda
for k in range(1000):
  a[k] = a[k] / 2 + 1
  c[k] = b[k] * 2 - a[k]
  d[k] = d[k] / 16 + c[k]
  last = d[k]
s = 0
for k in range(1000):
  s = s + a[k] + c[k] * 2 - d[k]
print>>{s}" "{last}" "{k}" "{a[1]}" "{c[500]}" "{d[1000]}
// counter sendiri, nilainya dipake sesudah loop
j = 10
for k in range(500):
  j = j + 1
  d[j] = k
print>>{j}" "{d[11]}" "{d[510]}" "{d[511]}
// yang ditambahin sama terus
s = 7
for k in range(77):
  s = s - 300
  t = t + 200
print>>{s}" "{t}
