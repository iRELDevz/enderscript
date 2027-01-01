declare.i = int
declare.j = int
declare.k = int
declare.s = float
a.float[81] = 0
b.float[81] = 0
c.float[81] = 0

for i in range(81):
  a[i] = i * 0.1
  b[i] = 3 - i * 0.05
for i in range(9):
  for j in range(9):
    s = 0
    for k in range(9):
      s += a[(i - 1) * 9 + k] * b[(k - 1) * 9 + j]
    c[(i - 1) * 9 + j] = s
for i in range(1, 81, 10):
  print>>c[i]
