i.int = 0
j.int = 0
k.int = 0
r.int = 0
a.int = 0
b.int = 0
t.int = 0
x.int = 0
y.int = 0
u.int = 0
v.int = 0
c.int = 0
s.int = 0
z.int[200] =
for i in range(200):
  z[i] = (i * 4699 + 69) % 3000
// gcd: tiap lajur kelarnya beda-beda
for i in range(150):
  a = i * 7
  b = z[i]
  loops(40):
    if b is 0:
      break
    t = a % b
    a = b
    b = t
  s = s + a
print>>{s}" "{a}" "{b}" "{t}
// collatz
s = 0
for i in range(300):
  a = i
  c = 0
  loops(400):
    if a is 1:
      break
    if a % 2 is 0:
      a = a / 2
    else:
      a = a * 3 + 1
    c = c + 1
  if c > 100:
    s = s + c
  else:
    s = s - 1
print>>{s}" "{a}" "{c}
// mandelbrot kecil
s = 0
for i in range(24):
  for j in range(70):
    x = 0
    y = 0
    c = 0
    loops(50):
      u = x * x / 1024
      v = y * y / 1024
      if u + v > 4096:
        break
      y = 2 * x * y / 1024 + i * 80 - 1000
      x = u - v + j * 40 - 2000
      c = c + 1
    s = s + c
print>>{s}" "{c}" "{x}" "{y}
// jumlah angka, sama loop dalam yang bisa ga jalan sama sekali
s = 0
for i in range(200):
  a = z[i]
  for j in range(20):
    if a is 0:
      break
    s = s + a % 10
    a = a / 10
  for k in range(a):
    s = s + 1000
print>>{s}" "{j}" "{k}" "{a}
// t dari putaran sebelumnya masih kepake
s = 0
t = 5
for i in range(100):
  a = i % 6
  loops(9):
    if a < 3:
      break
    t = a * 2
    a = a - 1
  s = s + t
print>>{s}" "{t}
// continue di dalam
s = 0
for i in range(100):
  a = i
  for j in range(12):
    if a > 50:
      break
    a = a + j
    if a % 3 is 1:
      continue
    s = s + a
print>>{s}" "{a}
// loop dalamnya langsung berenti, sisanya tetep dipake sesudah loop
for i in range(100):
  loops(8):
    break
  t = 1000 + i
  s = s + 5
print>>{s}" "{t}
