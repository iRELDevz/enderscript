// array elements are stored in 1 or 2 bytes when they fit. exactly at the limit, one past it, and mixed signs
// 収まる配列要素は 1 または 2 バイトで格納。上限ちょうど、1 つ超過、符号の混在
// isi array disimpen 1 atau 2 byte kalo muat. batasnya pas, lewat satu, sama campur tanda
a.int[300] =
b.int[300] =
c.int[300] =
d.int[300] =
e.int[300] =
f.int[300] =
g.int[300] =
s.int = 0
x.int = 0
for i in range(300):
  a[i] = i % 256
  b[i] = i % 257
  c[i] = i % 256 - 128
  d[i] = i % 257 - 129
  e[i] = i * 219 % 65536 - 32768
  f[i] = i * 219 % 65537 - 32769
  g[i] = 0 - i
print>>{a[255]}" "{a[256]}" "{b[256]}" "{b[257]}
print>>{c[127]}" "{c[128]}" "{c[255]}" "{c[256]}
print>>{d[256]}" "{d[257]}" "{d[1]}" "{d[300]}
print>>{e[1]}" "{e[299]}" "{e[300]}" "{f[1]}" "{f[299]}" "{f[300]}" "{g[300]}
for i in range(300):
  s = s * 7 + a[i] - b[i] + c[i] * d[i] - e[i] + f[i] * g[i]
print>>{s}
// yang diisi dari dirinya sendiri: makin gede, jadi harus tetep 32 bit
for i in range(299):
  a[i + 1] = a[i] * 3 + 1
print>>{a[2]}" "{a[20]}" "{a[300]}
// indexnya baru ketauan pas jalan
for i in range(300):
  x = (x * 17 + i) % 300
  b[x + 1] = b[x + 1] + x
  s = s + b[x + 1]
print>>{s}" "{x}
