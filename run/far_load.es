// each lane reads from a different place: by column, and through another array. elements are 1, 2 and 4 bytes
// レーンごとに別の場所から読む: 列方向と、別の配列経由。要素は 1、2、4 バイト
// tiap lajur baca dari tempat yang beda: per kolom, sama lewat array lain. elemennya 1, 2, 4 byte
i.int = 0
j.int = 0
k.int = 0
m.int = 0
n.int = 0
p.int = 0
s.int = 0
x.int = 7
y.int = 0
a.int[640] =
b.int[640] =
c.int[640] =
d.int[640] =
e.int[640] =
n = input
for i in range(640):
  x = (x * 1103 + 12345) % 1000003
  a[i] = x * 2003
  b[i] = x % 60000
  c[i] = x % 100 - 50
  d[i] = x % 200
  e[i] = x % 640 + 1
for j in range(20):
  m = 2000000000
  for k in range(n):
    y = a[(k - 1) * 20 + j] / 4 + b[k] * c[k] + d[j] * k
    if y < m:
      m = y
      p = k
  s = s * 31 + m + p
print>>{s}" "{m}" "{p}
for i in range(n):
  s = s + b[e[i]] * c[i] + d[i] * i + c[i] * c[i] - i
print>>s
for i in range(n):
  s = s + c[641 - e[i]] * b[i] + d[i] * i + c[i] * c[i] - i
print>>s
for i in range(n):
  s = s + d[e[i]] * b[i] + a[(n - i) * 20 + 3] * c[i] + c[i] * c[i] - i * 3 + d[i] - i * i
print>>s
for i in range(n):
  if b[e[i]] > 30000:
    s = s + b[i] * c[i] + d[i] * i + c[i] * c[i] - i
print>>s
// loop luarnya yang mending jadi simd
for i in range(20):
  for j in range(20):
    y = 0
    for k in range(20):
      y = y + b[(i - 1) * 20 + k] * d[(k - 1) * 20 + j]
    s = s * 3 + y
print>>s
