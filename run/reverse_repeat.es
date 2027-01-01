// an array fully reversed every round only needs a note of whether it is reversed, with one real reversal at the end
// 毎周まるごと反転する配列は、反転状態かどうかだけを記録し、実際の反転は最後に 1 回だけ行う
// array yang dibalik utuh tiap putaran cukup dicatet lagi kebalik apa engga, dibaliknya beneran sekali di akhir
a.int[300] = 0
b.int[301] = 0
f.float[256] = 0.0
c.bool[300] = false
i.int = 0
j.int = 0
k.int = 0
t.int = 0
s.int = 0
n.int = 300
tf.float = 0.0
sf.float = 0.0
tb.bool = false
def tukar(p, x, y):
  u.int = p[x]
  p[x] = p[y]
  p[y] = u
def balik(p):
  for x in range(p.len / 2):
    tukar(p, x, p.len + 1 - x)
def isi(p, m):
  for x in range(p.len):
    p[x] = x * m
def cek(p):
  h.int = 0
  for x in range(p.len):
    h = h * 31 + p[x]
  return h
isi(a, 3)
isi(b, 7)
// dua array, panjangnya genap sama ganjil. diisi sama dibaca di sela-selanya
for k in range(1001):
  balik(a)
  s = s + a[k % 300 + 1] - b[k % 77 + 1]
  balik(b)
  a[k % 299 + 1] = s % 1000
  b[151] += 1
print>>s
print>>{cek(a)} " " {cek(b)}
// ditulis langsung, variabelnya ga kebaca lagi
s = 0
for k in range(6):
  for i in range(n / 2):
    j = n + 1 - i
    t = a[j]
    a[j] = a[i]
    a[i] = t
  s = s * 3 + a[k]
print>>{s} " " {cek(a)}
// i, j, sama t masih dibaca sesudahnya: harus sisa pembalikan yang terakhir
s = 0
i = 0
j = 0
t = 0
for k in range(6):
  for i in range(150):
    j = 301 - i
    t = a[i]
    a[i] = a[j]
    a[j] = t
  a[2] = a[2] + k
  s = s + a[k]
print>>{i} " " {j} " " {t} " " {s} " " {cek(a)}
// kurang satu, kelebihan satu, sama meleset satu: bukan dibalik utuh
s = 0
for k in range(5):
  for i in range(149):
    t = a[i]
    a[i] = a[301 - i]
    a[301 - i] = t
  for i in range(151):
    t = b[i]
    b[i] = b[302 - i]
    b[302 - i] = t
  s = s + a[150] + b[151]
print>>{s} " " {cek(a)} " " {cek(b)}
for k in range(3):
  for i in range(150):
    t = b[i]
    b[i] = b[301 - i]
    b[301 - i] = t
  s = s + b[k]
print>>{s} " " {cek(b)}
// keluar di tengah, dua kali sekali putaran, di dalem while, index-nya dari array itu sendiri
isi(a, 3)
s = 0
for k in range(100):
  balik(a)
  if a[k] % 7 is 0:
    s = s + a[a[k] % 300 + 1]
    continue
  if k > 40:
    break
  a[k] = a[301 - k] + 1
print>>{s} " " {k} " " {cek(a)}
k = 0
s = 0
while k < 9:
  k += 1
  balik(b)
  s = s + b[k]
  balik(b)
  s = s * 3 + b[k]
  if k % 3 is 0:
    balik(b)
print>>{s} " " {cek(b)}
// pecahan sama bool
for i in range(256):
  f[i] = float(i) * 0.5
for i in range(300):
  if i % 3 is 0:
    c[i] = true
s = 0
for k in range(7):
  for i in range(128):
    tf = f[i]
    f[i] = f[257 - i]
    f[257 - i] = tf
  for i in range(150):
    tb = c[i]
    c[i] = c[301 - i]
    c[301 - i] = tb
  sf = sf + f[k]
  f[k] = sf
  if c[k * 2] is true:
    s = s * 10 + k
print>>{s} " " {sf}
for i in range(256):
  sf = sf * 0.5 + f[i]
print>>sf
// di dalem loop lain, terus ga pernah jalan
s = 0
for i in range(4):
  for k in range(i):
    balik(a)
    s = s + a[k * i]
  s = s * 7 + a[1]
print>>{s} " " {cek(a)}
n = 0
for k in range(n):
  balik(a)
  s = s + a[k]
print>>{s} " " {cek(a)}
