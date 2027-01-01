// large numbers in a loop go into idle registers: array bounds, adds, compares, up to having too many variables
// ループ内の大きな数を空きレジスタに置く: 配列の境界、加算、比較、変数が多すぎる場合まで
// angka gede di dalem loop nempatin register yang nganggur: batas array, tambah, banding, sampe variabelnya kebanyakan
i.int = 0
j.int = 0
k.int = 0
p.int = 0
a.int = 0
b.int = 0
c.int = 0
d.int = 0
e.int = 0
f.int = 0
g.int = 0
h.int = 0
m.int[5000] =
w.int[70000] =
v.int[4096] =
u.int[300] =
a = input
b = input
c = input
for i in range(5000):
  m[i] = i * 7 % 250
for i in range(70000):
  w[i] = i * 1103 % 1000003
for i in range(300):
  u[i] = i * 1103 % 60000
// dua array yang batasnya beda, loncatnya ga ketebak
for i in range(a):
  j = i
  loops(b):
    m[j] = m[j] + 1
    w[j * 13] = w[j * 13] + 100003
    j = j + c
  if j > 70001:
    print>>"far"
print>>{j}" "{m[4]}" "{w[52]}
// semua variabel kepake, jadi ada yang ditaruh di memori
d = 1
e = 2
f = 3
g = 4
h = 5
for i in range(a):
  j = i + c
  p = 1
  for k in range(b):
    d = d + m[j] * e + 1000003
    e = e + v[p] - f + 65537
    f = f + w[j] * 3 - 100000
    g = g + d - h * 1000003
    h = h + e + f - k
    if g > 1500000000:
      g = g - 1234567
    v[p] = d + i
    j = j + c
    p = p + 3
    if p > 4096:
      p = p - 4095
    if h is 123456789:
      break
  a = a + p - p
print>>{d}" "{e}" "{f}
print>>{g}" "{h}" "{j}
print>>{a}" "{b}" "{c}
// habis loop dalem, registernya dipake lagi sama yang lain
i = 1
for k in range(b % 60 + 1):
  v[a % 4096 + 1] = u[i]
  if i > 300:
    i = 1
print>>{v[a % 4096 + 1]}" "{i}
i = 1
for k in range(b % 60 + 1):
  for p in range(h % 2 + 1):
    d = u[f % 64 + 64]
    for j in range(h % 5 + 1):
      break
  e = d * f - (b - g) + (k * g - h)
  if g > 65537:
    j = 1
  u[i] = b
for k in range(20):
  u[c % 129 + 1] = d + u[i]
  i = i + 1
print>>{d}" "{e}" "{u[1]}" "{u[8]}" "{i}
i = 2
for k in range(60):
  d = u[i]
  i = i + 7
  if i > 150:
    break
print>>{d}" "{i}
// putaran terakhir pas di batas, sekali lagi lewat
p = 4000
loops(1001):
  m[p] = p
  p = p + 1
print>>{m[5000]}" "{p}
p = 0
for i in range(5000):
  p = p * 31 + m[i]
print>>p
