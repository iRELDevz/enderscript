// multiply then add or subtract, several arrays at once, and selections inside the loop
// 乗算に続く加算や減算、複数配列の同時処理、ループ内の選択
// kali terus ditambah atau dikurang, beberapa array sekaligus, sama pilihan di dalam loop
a.int[500] = 0.all
b.int[500] = 0.all
c.int[500] = 0.all
f.float[500] = 0.0.all
g.float[500] = 0.0.all
i.int = 0
r.int = 0
s.int = 0
t.int = 0
u.int = 0
x.int = 0
y.int = 1
z.float = 0.0
for i in range(500):
  a[i] = i * 7919 - 1000000
  b[i] = 2000003 - i * 104729
  f[i] = (i) * 0.25
for i in range(500):
  c[i] = a[i] * b[i] + i
for i in range(500):
  s += a[i] * c[i]
  t -= b[i] * c[i]
print>>{s}" "{t}
// bahannya sama kayak penampungnya
for i in range(500):
  c[i] = c[i] - a[i] * c[i]
  b[i] = b[i] * b[i] + b[i]
for i in range(500):
  u = u * 31 + c[i]
  u = b[i] - u * a[i]
print>>{u}
// tetangganya ikut dibaca
for i in range(2, 499):
  g[i] = f[i - 1] + f[i] * 2.0 + f[i + 1]
for i in range(500):
  z += g[i]
print>>{z}
// pilihan
for r in range(5):
  for i in range(500):
    if a[i] % 2 == 0:
      a[i] = a[i] / 2
    else:
      a[i] = 3 * a[i] + 1
s = 0
for i in range(500):
  s += a[i]
print>>{s}
// sisa bagi beruntun
for i in range(100000):
  x = (x * 7 + i) % 1000003
  y = (y + x / 7 + 3) % 65521
print>>{x}" "{y}
// pengali 2^k - 1, 2^k, 2^k + 1
s = 0
for i in range(1000):
  s = s * 7 + i
  s = s - i * 8
  s = i + s * 9
  s = s * 15 - i * 17
print>>{s}
// pilihan di loop yang jalan bareng beberapa angka
k.int = 0
i = 1
while i <= 3000:
  x = i
  while x != 1:
    if x % 2 == 0:
      x = x / 2
    else:
      x = 3 * x + 1
    k += 1
  i += 1
print>>{k}
