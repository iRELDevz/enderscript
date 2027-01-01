// x / d and x % d with the same d: one division is enough. x % m for x < 2m: one subtraction is enough
// 同じ d による x / d と x % d: 除算は 1 回で済む。x < 2m のときの x % m: 減算 1 回で済む
// x / d sama x % d dengan d yang sama: baginya cukup sekali. x % m buat x < 2m: cukup dikurangin sekali
i.int = 0
c.int = 0
x.int = 0
d.int = 0
s.int = 0
u.int = 0
a.int[300] =
b.int[300] =
for i in range(300):
  a[i] = i * 7919 % 100003 - 50000
  b[i] = i * 13 % 1000
for i in range(300):
  d = i * 2 - 1
  x = a[i] * 10 + c
  a[i] = x % d
  c = x / d * i % 100000
print>>c
for i in range(300):
  d = 0 - i
  s = s + a[i] * 1000 / d
  u = u + a[i] * 1000 % d
print>>{s}" "{u}
for i in range(300):
  b[i] = (b[i] + i) % 1000
for i in range(299):
  b[i + 1] = (b[i + 1] + b[i]) % 1000
s = 0
for i in range(300):
  s = s * 31 + b[i]
print>>s
x = -2147483647 - 1
d = -1
for i in range(3):
  print>>{x / d}" "{x % d}
  d = d - 1
