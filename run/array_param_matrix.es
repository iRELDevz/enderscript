a.int[289] = 0
b.int[289] = 0
c.int[289] = 0
d.int[289] = 0
p.float[289] = 0.0
q.float[289] = 0.0

def kali(x, y, z, n):
  j.int = 0
  k.int = 0
  h.int = 0
  for i in range(n):
    for j in range(n):
      h = 0
      for k in range(n):
        h += x[(i - 1) * n + k] * y[(k - 1) * n + j]
      z[(i - 1) * n + j] = h

def kalif(x, y, z, n):
  j.int = 0
  k.int = 0
  h.float = 0.0
  for i in range(n):
    for j in range(n):
      h = 0.0
      for k in range(n):
        h = h + x[(i - 1) * n + k] * y[(k - 1) * n + j]
      z[(i - 1) * n + j] = h

def cek(m):
  h.int = 0
  for i in range(m.len):
    h = h * 31 + m[i]
  return h

for i in range(a.len):
  a[i] = i * 7 % 100 - 20
  b[i] = i * 31 % 70000
  p[i] = a[i] * 0.25
kali(a, b, c, 17)
kali(c, a, d, 17)
print>>cek(c)
print>>cek(d)
kalif(p, p, q, 17)
print>>q[1]
print>>q[145]
print>>q[289]
