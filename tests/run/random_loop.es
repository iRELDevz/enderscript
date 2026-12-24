declare.a = int
declare.b = int
declare.c = int
declare.d = int
declare.e = int
declare.f = int
declare.x = float
declare.n = int
declare.j = int
declare.k = int
x = 0.5
for i in range(40):
  c = i * 3
  for j in range(30):
    d += c + j
    e = random(random(-4, 9), 9)
    if e < -4 or e > 9:
      n += 1000000
    for k in range(3):
      f += random(k, k) * i + j
      x += 0.5
  a += d
  b = b * 3 + random(c, c)
print>>a
print>>b
print>>d
print>>f
print>>x
print>>n
