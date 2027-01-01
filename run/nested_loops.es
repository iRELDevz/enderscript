// loops inside loops: several columns are worked on at once, whatever the size, the distance between the array elements that are read and written, or how the inner loop walks
// ループの中のループ: 大きさ、読み書きする配列要素の間隔、内側ループの進み方によらず、複数の列をまとめて処理する
// loop di dalem loop: beberapa kolom dikerjain sekaligus, berapa pun ukurannya, jarak elemen array yang dibaca sama ditulis, atau cara jalan loop dalamnya
a.int[1700] = 0
b.int[1700] = 0
c.int[1700] = 0
d.int[300] = 0
e.int[300] = 0
f.float[1700] = 0.0
g.float[1700] = 0.0
q.float[1700] = 0.0
def fill(a, b):
  for i in range(a.len):
    a[i] = i * 7 % 50
    b[i] = i * 13 % 97
def multiply(x, y, z, n):
  j.int = 0
  k.int = 0
  h.int = 0
  for i in range(n):
    for j in range(n):
      h = 0
      for k in range(n):
        h += x[(i - 1) * n + k] * y[(k - 1) * n + j]
      z[(i - 1) * n + j] = h
def multiplyf(x, y, z, n):
  j.int = 0
  k.int = 0
  h.float = 0.0
  for i in range(n):
    for j in range(n):
      h = 0.0
      for k in range(n):
        h += x[(i - 1) * n + k] * y[(k - 1) * n + j]
      z[(i - 1) * n + j] = h
def largest(x, z, n, m):
  k.int = 0
  p.int = 0
  h.int = 0
  for j in range(n):
    h = -1000
    p = j
    for k in range(m):
      if x[p] > h:
        h = x[p]
      if k % 2 is 0:
        h = h - 3
      p = p + 11
    z[j] = h
def walk(x, z, n, m):
  k.int = 0
  p.int = 0
  h.int = 0
  for j in range(n):
    h = 0
    p = j
    for k in range(m):
      h += x[p] * p
      p = p + 11
    z[j] = h
def close(a, b, n, m):
  k.int = 0
  h.int = 0
  for j in range(n):
    h = a[j]
    for k in range(m):
      h = (h * 3 + b[j + 40] - a[j + k]) % 100
      b[j] = h
def between(a, b, n, o, m):
  k.int = 0
  h.int = 0
  for j in range(n):
    h = b[j]
    for k in range(m):
      h += a[(k - 1) * 9 + j]
    b[j + o] = h
def total(x, n):
  h.int = 0
  for i in range(n):
    h = h * 31 + x[i]
  return h
fill(a, b)
for n in range(1, 40):
  multiply(a, b, c, n)
  print>>{n} " " {total(c, 1700)}
for i in range(1600):
  f[i] = float(i * 3 % 17) / 4.0
  g[i] = float(i * 5 % 13) / 2.0
s.float = 0.0
for n in range(1, 40, 3):
  multiplyf(f, g, q, n)
  s = 0.0
  for i in range(n * n):
    s = s * 0.5 + q[i]
  print>>s
for m in range(1, 8):
  largest(a, c, 131, m)
  print>>total(c, 131)
  walk(a, c, 131, m)
  print>>total(c, 131)
for m in range(3, 8):
  fill(d, e)
  close(d, e, 200, m)
  print>>total(e, 300)
for o in range(1, 40):
  fill(a, b)
  between(a, b, 128, o, o % 13 + 3)
  print>>total(b, 200)
