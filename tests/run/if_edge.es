p.int = 0
c.int = 0
d.int = 0
n.int = 0
z.int[8] =
// yang ketauan dari kondisi cuma berlaku di cabangnya sendiri
for a in range(1):
  p = a + 20
  loops(58):
    if p > 19:
      p = p - (a)
    else:
      c = c + 2
print>>{c}" "{p}
for i in range(8):
  z[i] = i * 5 % 7
for i in range(8):
  p = z[i]
  if p > 3:
    p = p - 1
  if p > 3:
    p = p - 1
  if p > 3:
    d = d + 1
  c = c * 3 + p
print>>{c}" "{d}" "{p}
n = 9
loops(20):
  if n < 5:
    n = n + 3
  else:
    d = d + n
    n = n - 2
print>>{n}" "{d}
