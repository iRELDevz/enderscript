declare.i = int
a.float[37] = 0
b.float[37] = 1.5.all
c.float[37] = 0

for i in range(37):
  a[i] = i * 0.25 - 1
for i in range(37):
  b[i] = b[i] * 0.5 + a[i]
for i in range(37):
  a[i] = -(b[i] - a[i] / 3.0)
for i in range(2, 36):
  c[i] = (a[i - 1] + a[i + 1] + a[i] * 2) * 0.25
// yang ini butuh hasil putaran sebelumnya
for i in range(4, 34):
  c[i] = c[i - 1] * 0.5 + 1

for i in range(1, 37, 4):
  print>>a[i]
for i in range(1, 37, 4):
  print>>b[i]
for i in range(1, 37, 4):
  print>>c[i]
