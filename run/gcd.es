def gcd(a, b):
  if b is 0:
    return a
  return gcd(b, a % b)
def gcd_loop(a, b):
  t.int = 0
  loops(100):
    if b is 0:
      break
    t = a % b
    a = b
    b = t
  return a + b
def gcd_return(a, b):
  t.int = 0
  loops(100):
    if b is 0:
      return a
    t = a % b
    a = b
    b = t
  return 0 - 1
def gcd_last(a, b):
  t.int = 0
  loops(100):
    t = a % b
    a = b
    b = t
    if b is 0:
      break
  return a
def gcd_short(a, b):
  t.int = 0
  loops(4):
    if b isnot 0:
      t = a % b
      a = b
      b = t
  return a * 100 + b
def steps(a, b):
  t.int = 0
  n.int = 0
  loops(100):
    if b is 0:
      break
    t = a % b
    a = b
    b = t
    n = n + 1
  return n
x.int = 0
y.int = 0
g.int = 0
h.int = 0
s.int = 1
a.int[24] = 12, 18, 0, 5, 0, (-12), 12, (-12), 1, (-1), 7, (-7), 2147483647, (-2147483647), (-2147483647 - 1), (-2147483647 - 1), (-2147483647 - 1), 1836311903, 1073741824, 1000000007, 6, 65536, (-2147483647 - 1), 3
b.int[24] = 18, 12, 0, 0, 5, 18, (-18), (-18), (-1), (-1), 0, 0, 2147483646, 2147483647, (-1), 1, (-2147483647 - 1), 1134903170, 1536, 3, 1000000007, (-2147483647 - 1), 0, (-2147483647 - 1)
z.int[60] = 0
for x in range(24):
  print>>gcd(a[x], b[x])
  print>>gcd_loop(a[x], b[x])
  print>>gcd_return(b[x], a[x])
  print>>steps(a[x], b[x])
  if b[x] isnot 0:
    print>>gcd_last(a[x], b[x])
for x in range(20):
  print>>gcd_short(x * 21, x + 13)
for x in range(120):
  for y in range(120):
    g = g + gcd(x, y)
    if gcd_loop(x - 60, y) is 1:
      h = h + 1
print>>g
print>>h
for x in range(60):
  for y in range(60):
    z[y] = z[y] * 3 + gcd(x * 6, y * 4)
for y in range(60):
  print>>z[y]
g = 360
for x in range(3000):
  s = s * 1103515245 + 12345
  g = g % 100000 + gcd(s, g * 7 + x)
  h = h * 31 + gcd(s / 65536, 5040)
print>>g
print>>h
print>>gcd(1071, 462)
print>>gcd(-1071, 462)
print>>gcd(1071, -462)
print>>gcd(5, -1)
