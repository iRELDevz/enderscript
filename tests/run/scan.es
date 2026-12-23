q.int = 0
z.int[70] =
b.int[70] =
u.int[70] =
w.int[70] =
f.bool[70] =
i.int = 0
j.int = 0
k.int = 0
x.int = 0
m.int = 0
n.int = 0
for i in range(70):
  z[i] = i * i * i * 5 % 71 * 400
  b[i] = i * i * i * 5 % 71 - 35
  u[i] = i * i * i * 5 % 71 * 3
  w[i] = (i * i * i * 5 % 71 - 35) * 50000000
  f[i] = false
  if i % 23 is 0:
    f[i] = true
n = input
m = input
// maju, sama kena di elemen terakhir
z[70] = 30000
b[70] = 100
u[70] = 250
w[70] = 2147483647
f[70] = true
z[1] = 0 - 30000
b[1] = 0 - 100
u[1] = 1
w[1] = 0 - 2147483647
f[1] = true
// elemen 2 byte
for k in range(8):
  i = k * 8 + n
  j = 71 - k * 8 + n
  for x in range(1000):
    if z[i] >= m:
      break
    i = i + 1
  for x in range(1000):
    if z[j] <= 28000 - m:
      break
    j = j - 1
  print>>{i}" "{j}
// 1 byte bertanda
for k in range(8):
  i = k * 8 + n
  j = 71 - k * 8 + n
  for x in range(1000):
    if b[i] > 27:
      break
    i = i + 1
  for x in range(1000):
    if 0 - 27 > b[j]:
      break
    j = j - 1
  print>>{i}" "{j}
// 1 byte tanpa tanda
for k in range(8):
  i = k * 8 + n
  j = 71 - k * 8 + n
  for x in range(1000):
    if u[i] >= 192:
      break
    i = i + 1
  for x in range(1000):
    if u[j] < 21:
      break
    j = j - 1
  print>>{i}" "{j}
  i = k * 8 + n
  j = 71 - k * 8 + n
  for x in range(1000):
    if u[i] > 192:
      break
    i = i + 1
  for x in range(1000):
    if u[j] <= 21:
      break
    j = j - 1
  print>>{i}" "{j}
// 4 byte
for k in range(8):
  i = k * 8 + n
  j = 71 - k * 8 + n
  for x in range(1000):
    if w[i] > 1400000000:
      break
    i = i + 1
  for x in range(1000):
    if w[j] < 0 - 1400000000:
      break
    j = j - 1
  print>>{i}" "{j}
// sama / beda, index yang digeser
for k in range(8):
  i = k * 8 + n
  j = 71 - k * 8 + n
  for x in range(1000):
    if f[i] is true:
      break
    i = i + 1
  for x in range(1000):
    if f[j] isnot false:
      break
    j = j - 1
  print>>{i}" "{j}
  i = k * 8 + n - 1
  j = 71 - k * 8 + n
  for x in range(1000):
    if z[i + 1] is 30000:
      break
    i = i + 1
  for x in range(1000):
    if z[j - 0] is 0 - 30000:
      break
    j = j - 1
  print>>{i}" "{j}
