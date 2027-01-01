// the smallest / largest value together with its position
// 最小値 / 最大値とその位置を同時に求める
// yang paling kecil / paling gede sekalian tempatnya
i.int = 0
j.int = 0
k.int = 0
m.int = 0
v.int = 0
x.int = 12345
s.int = 0
n.int = 0
a.int[3000] =
b.int[3000] =
n = input
for i in range(3000):
  x = (x * 1103 + 12345) % 1000003
  a[i] = x % (i * 7 + 3) - 500
  b[i] = x % 91
for i in range(n):
  m = i * 1000
  v = 12
  for j in range(i):
    if a[j] < v:
      v = a[j]
      m = j
  s = s * 31 + m
  s = s * 31 + v
print>>{s}" "{m}" "{v}
for i in range(n):
  m = 0 - i
  v = 40
  for j in range(i):
    if b[j] > v:
      v = b[j]
      m = j * 1 + 5
  s = s * 31 + m
print>>{s}" "{m}
for i in range(n):
  m = 0 - i
  v = 40
  for j in range(i):
    if a[i - j + 1] >= v:
      k = 0
    else:
      v = a[i - j + 1]
      m = i - j + 1
  s = s * 31 + m
  s = s * 31 + v
print>>{s}" "{m}
for i in range(n):
  m = 5
  v = a[1]
  for j in range(i):
    if v < a[j] * 3:
      v = a[j] * 3
      m = i
      k = j
  s = s * 31 + m + k
  s = s * 31 + v
print>>{s}" "{m}
// isinya muat satu byte, yang sama banyak: harus dapet yang pertama
c.int[200] =
for i in range(200):
  c[i] = i * 37 % 17
for i in range(200):
  m = 0
  v = 100
  for j in range(i):
    if c[j] < v:
      v = c[j]
      m = 200 - j
  s = s * 31 + m
  m = 0
  v = 100
  for j in range(i):
    if c[j] <= v:
      v = c[j]
      m = j
  s = s * 31 + m
print>>{s}" "{m}
// selection sort, tanpa nyimpen nilainya
for i in range(2999):
  m = i
  for j in range(3000 - i):
    if a[i + j] < a[m]:
      m = i + j
  v = a[m]
  a[m] = a[i]
  a[i] = v
for i in range(3000):
  s = s * 31 + a[i]
print>>{s}" "{a[1]}" "{a[1500]}" "{a[3000]}
for i in range(199):
  m = 1
  for j in range(200 - i):
    if c[j + 1] > c[m]:
      m = j + 1
  v = c[m]
  c[m] = c[201 - i]
  c[201 - i] = v
for i in range(200):
  s = s * 31 + c[i]
print>>{s}" "{c[1]}" "{c[100]}" "{c[200]}
