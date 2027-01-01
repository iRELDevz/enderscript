n.int = 0
n = input
i.int = 0
b.int = 0
c.int = 0
d.bool[500] =
for k in range(500):
  i = k
  loops(500):
    if i > 500:
      break
    if d[i] is true:
      d[i] = false
    else:
      d[i] = true
    i = i + k
  c = c + i
for k in range(500):
  if d[k] is true:
    c = c + k * 1000
print>>c
s.int = 0
p.int = 0
for k in range(300):
  p = k * n
  loops(12):
    if p is 0:
      break
    s = s * 3 + p % 10
    p = p / 10
print>>{s}" "{p}
x.int = 0
y.int = 0
t.int = 0
s = 0
for a in range(60):
  for b in range(60):
    x = a
    y = b
    loops(100):
      if y is 0:
        break
      t = x % y
      x = y
      y = t
    s = s * 7 + x
print>>{s}" "{x}" "{y}" "{t}
c = 0
p = 100
loops(10):
  if p < 0:
    break
  c = c + p
  p = p - 10
print>>{c}" "{p}
c = 0
p = 100
loops(1000):
  if p <= n:
    break
  c = c + p
  p = p - n
print>>{c}" "{p}
c = 0
p = 1
loops(5):
  if p > 100:
    break
  p = p + 1
  if p is 3:
    continue
  c = c + p
print>>{c}" "{p}
c = 0
p = 2147483000
loops(20):
  if p < 0:
    break
  c = c + 1
  p = p + 100
print>>{c}" "{p}
