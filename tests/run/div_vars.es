i.int = 0
n.int = 0
d.int = 0
x.int = 7
s.int = 0
h.int = 0
a.int[70] =
b.int[70] =
c.int[70] =
e.int[70] =
for i in range(70):
  x = x * 1103515245 + 12345
  a[i] = x
a[1] = 2147483647
a[2] = -2147483647 - 1
a[3] = 0
a[4] = -1
a[5] = 16777216
a[6] = -16777217
for i in range(70):
  b[i] = i * i % 13 + 1
b[2] = 1
for i in range(70):
  c[i] = a[i] / b[i]
for i in range(70):
  e[i] = a[i] % b[i]
print>>{c[1]}" "{c[2]}" "{c[3]}" "{c[4]}" "{c[5]}" "{c[6]}" "{c[70]}
print>>{e[1]}" "{e[2]}" "{e[3]}" "{e[4]}" "{e[5]}" "{e[6]}" "{e[70]}
for i in range(70):
  s = s * 31 + c[i] + e[i]
print>>s
for i in range(70):
  h = h + 1000000007 / i - 2147483647 % i
print>>h
for i in range(70):
  h = h + (a[i] % 1000) / i * 3 + (a[i] % 1000) % i
print>>h
for i in range(70):
  h = h + a[i] / (b[i] + 2147480000) + a[i] % (b[i] + 1000000000)
print>>h
s = 0
for n in range(300):
  h = 0
  for d in range(n / 2):
    if n % d is 0:
      h = h + d
  if h is n:
    s = s + n
print>>s
s = 0
for n in range(120):
  for d in range(n):
    if n % d is 0:
      s = s + n / d
print>>s
n = 1000000
s = 0
for d in range(1000):
  if n % d is 0:
    s = s + d + n / d
print>>s
