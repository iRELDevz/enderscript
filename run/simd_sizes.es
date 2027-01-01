n.int = 0
n = input
i.int = 0
s.int = 0
u.int = 0
v.int = 0
hi.int = 0
lo.int = 0
a.int[200] =
b.int[200] =
c.int[200] =
f.bool[200] =
for i in range(200):
  a[i] = (i * 7919 + 13) % 2001 - 1000
  b[i] = (i * 104729) % 257 - 128
  if a[i] > b[i]:
    f[i] = true
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(1):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(1):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(1):
  c[i] = a[2 - i] + i * 3
for i in range(1):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(2):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(2):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(2):
  c[i] = a[3 - i] + i * 3
for i in range(2):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(3):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(3):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(3):
  c[i] = a[4 - i] + i * 3
for i in range(3):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(7):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(7):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(7):
  c[i] = a[8 - i] + i * 3
for i in range(7):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(8):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(8):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(8):
  c[i] = a[9 - i] + i * 3
for i in range(8):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(9):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(9):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(9):
  c[i] = a[10 - i] + i * 3
for i in range(9):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(15):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(15):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(15):
  c[i] = a[16 - i] + i * 3
for i in range(15):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(16):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(16):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(16):
  c[i] = a[17 - i] + i * 3
for i in range(16):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(17):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(17):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(17):
  c[i] = a[18 - i] + i * 3
for i in range(17):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(31):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(31):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(31):
  c[i] = a[32 - i] + i * 3
for i in range(31):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(32):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(32):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(32):
  c[i] = a[33 - i] + i * 3
for i in range(32):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(33):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(33):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(33):
  c[i] = a[34 - i] + i * 3
for i in range(33):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(63):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(63):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(63):
  c[i] = a[64 - i] + i * 3
for i in range(63):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(64):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(64):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(64):
  c[i] = a[65 - i] + i * 3
for i in range(64):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(65):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(65):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(65):
  c[i] = a[66 - i] + i * 3
for i in range(65):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(127):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(127):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(127):
  c[i] = a[128 - i] + i * 3
for i in range(127):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
s = 0
u = 5
v = 0
hi = -2147483648
lo = 2147483647
for i in range(130):
  s = s + a[i] * b[i]
  if a[i] > hi:
    hi = a[i]
  if a[i] < lo:
    lo = a[i]
for i in range(130):
  if f[i] is true:
    v = v + 1
  u = u - b[i]
for i in range(130):
  c[i] = a[131 - i] + i * 3
for i in range(130):
  v = v * 5 + c[i]
print>>{s}" "{u}" "{v}" "{hi}" "{lo}
for i in range(n):
  s = s + a[i + 3] * a[i]
print>>s
for i in range(n):
  c[i + 1] = c[i] + a[i]
print>>c[n + 1]
for i in range(n):
  c[i] = c[i + 5] - b[i]
for i in range(n):
  if b[i] < 0:
    c[i] = 0 - b[i]
for i in range(200):
  s = s * 31 + c[i]
print>>s
