def step(x, y, c):
  i.int = 0
  for i in range(1000):
    x[i] = x[i] + y[i] * c
x.float[1000] = 0.0
y.float[1000] = 0.0
i.int = 0
k.int = 0
for i in range(1000):
  x[i] = i * 0.5
  y[i] = 100 - i * 0.25
t.float = 0.0
for k in range(0):
  step(x, y, 0.001)
  step(y, x, -0.001)
  t = t + x[k * 13 % 1000 + 1]
print>>{t} " " {x[1]} " " {x[1000]} " " {y[500]}
for k in range(1):
  step(x, y, 0.001)
  step(y, x, -0.001)
  t = t + x[k * 13 % 1000 + 1]
print>>{t} " " {x[1]} " " {x[1000]} " " {y[500]}
for k in range(2):
  step(x, y, 0.001)
  step(y, x, -0.001)
  t = t + x[k * 13 % 1000 + 1]
print>>{t} " " {x[1]} " " {x[1000]} " " {y[500]}
for k in range(3):
  step(x, y, 0.001)
  step(y, x, -0.001)
  t = t + x[k * 13 % 1000 + 1]
print>>{t} " " {x[1]} " " {x[1000]} " " {y[500]}
for k in range(4):
  step(x, y, 0.001)
  step(y, x, -0.001)
  t = t + x[k * 13 % 1000 + 1]
print>>{t} " " {x[1]} " " {x[1000]} " " {y[500]}
for k in range(5):
  step(x, y, 0.001)
  step(y, x, -0.001)
  t = t + x[k * 13 % 1000 + 1]
print>>{t} " " {x[1]} " " {x[1000]} " " {y[500]}
for k in range(7):
  step(x, y, 0.001)
  step(y, x, -0.001)
  t = t + x[k * 13 % 1000 + 1]
print>>{t} " " {x[1]} " " {x[1000]} " " {y[500]}
for k in range(41):
  step(x, y, 0.001)
  step(y, x, -0.001)
  t = t + x[k * 13 % 1000 + 1]
print>>{t} " " {x[1]} " " {x[1000]} " " {y[500]}
a.int[1000] = 0
b.int[1000] = 0
c.int[1000] = 0
for i in range(1000):
  a[i] = i * 7919 % 10007 - 5000
def many(n, m):
  i.int = 0
  s.int = 0
  hi.int = a[1]
  lo.int = a[1]
  for i in range(n):
    b[i] = a[i] * 3 + m
  for i in range(n):
    c[i] = b[i] - a[i]
  for i in range(n):
    s = s + c[i] * m
  for i in range(n):
    if c[i] > hi:
      hi = c[i]
  for i in range(n):
    if b[i] < lo:
      lo = b[i]
  return s + hi * 3 - lo
print>>many(0, 5)
print>>many(1, 2)
print>>many(3, -7)
print>>many(8, 100000)
print>>many(33, 3)
print>>many(999, -1)
print>>many(1000, 77777)
for i in range(999):
  b[i] = a[i] + i
for i in range(2, 999):
  c[i] = b[i - 1] * 2
for i in range(1, 998):
  a[i] = i - 3
for i in range(1, 998):
  c[i] = c[i] + a[i + 1] + b[i + 2]
s.int = 0
for i in range(1000):
  s = s * 31 + c[i] + a[i] * 7 - b[i]
print>>s
s = 0
for i in range(1000):
  s = s + a[i]
for i in range(1000):
  b[i] = a[i] + s
print>>b[1] + b[1000]
def two(p, q):
  i.int = 0
  for i in range(1, 999):
    p[i] = q[i] + 1
  for i in range(1, 999):
    q[i] = p[i + 1] * 2
two(a, b)
two(c, c)
two(b, a)
s = 0
for i in range(1000):
  s = s * 31 + c[i] + a[i] * 7 - b[i]
print>>s
n.int = 700
z.int = 0
for i in range(1000):
  a[i] = i * 37 % 1009
  b[i] = i * 91 % 907
for k in range(23):
  z = z * 3 + a[k * 5 % n + 1]
  for i in range(n):
    a[i] = a[i] + b[i] * k
  for i in range(n):
    b[i] = b[i] - a[i] + z
  z = z + b[n - k]
print>>z
s = 0
for i in range(1000):
  s = s * 31 + a[i] * 7 - b[i]
print>>s
