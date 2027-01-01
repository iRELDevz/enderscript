def gcd(a, b):
  t.int = 0
  loops(100):
    t = a % b
    a = b
    b = t
    if b is 0:
      break
  return a
x.int = 0
g.int = 0
a.int[6] = 12, (-12), 0, 7, 9, 5
b.int[6] = 18, 18, 5, (-7), 0, 5
for x in range(6):
  g = g * 10 + gcd(a[x], b[x])
  print>>g
