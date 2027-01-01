// division by a number that stays fixed during the loop, with a value only known at run time
// ループ中は変わらないが、値は実行時に初めて分かる数による除算
// bagi sama angka yang tetap selama loop, isinya baru ketauan pas jalan
i.int = 0
j.int = 0
d.int = 0
s.int = 0
t.int = 0
x.int = 0
y.int = 12345
a.int[64] =
b.int[64] =
for i in range(64):
  y = y * 1664525 + 1013904223
  a[i] = y
a[1] = 2147483647
a[2] = - 2147483647
a[3] = a[2] - 1
a[4] = 0
a[5] = 1
a[6] = - 1
a[7] = 1073741824
a[8] = - 1073741824
for i in range(16):
  d = input
  s = 0
  t = 0
  for j in range(64):
    s = s * 31 + a[j] / d
    t = t * 31 + a[j] % d
  print>>{d}" "{s}" "{t}
  s = 0
  for j in range(1000):
    s = (s * 5 + j) % d
  t = 0
  for j in range(60):
    t = t + j * 1000 / d + (30 - j) % (d + i)
  print>>{s}" "{t}
// x = x * k yang putarannya dikit
x = 1
s = 0
loops(5):
  for i in range(64):
    s = s + a[i] / x % 10
  x = x * 10
print>>{s}" "{x}
x = 3
loops(25):
  x = x * 7
print>>{x}
// jalan mundur
for i in range(64):
  b[i] = i * i
for i in range(60):
  loops(64):
    if b[62 - i % 9] > i:
      break
  for j in range(i):
    t = b[65 - j]
    b[65 - j] = b[64 - j] + j
    b[i + 1 - j] = t
s = 0
for i in range(64):
  s = s * 31 + b[i]
print>>{s}
// jumlah bagian yang paling gede
s = 0
t = 0
for i in range(64):
  s = s + a[i] / 1000003
  if s < 0:
    s = 0
  if s > t:
    t = s
print>>{s}" "{t}
