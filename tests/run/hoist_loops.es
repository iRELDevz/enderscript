n.int = 0
n = input
a.int[40] =
h.int = 0
s.int = 0
t.int = 0
for i in range(40):
  a[i] = (i * 37) % 41
for r in range(n):
  h = 0
  for i in range(40):
    if a[i] > h:
      h = a[i]
  t = 0
  for i in range(40):
    if a[i] > 20:
      t = t + a[i]
  s = s + h * r + t
print>>{s}" "{h}" "{t}" "{i}
for r in range(n):
  a[r] = a[r] + 100
  h = 0
  for i in range(40):
    if a[i] > h:
      h = a[i]
  s = s + h
print>>{s}" "{h}
for r in range(n - n):
  for i in range(40):
    h = h + a[i]
print>>{h}" "{i}
