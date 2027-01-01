i.int = 0
j.int = 0
a.int = 0
b.int = 0
t.int = 0
s.int = 0
c.int = 0
for i in range(120):
  for j in range(120):
    a = i
    b = j
    loops(64):
      if b isnot 0:
        t = a % b
        a = b
        b = t
    s = s + a
print>>s
for i in range(500):
  a = i
  c = 0
  loops(300):
    if a isnot 1:
      if a % 2 is 0:
        a = a / 2
      else:
        a = 3 * a + 1
      c = c + 1
  s = s + c * i
print>>s
for i in range(60):
  a = i
  loops(20):
    if a > 40:
      a = a - 7
    elif a < 10:
      a = a + 3
  s = s * 3 + a
print>>s
for i in range(60):
  a = i
  loops(20):
    if a > 40:
      a = a - 7
    elif a < 10:
      a = a + 3
    else:
      a = a + 1
  s = s * 3 + a
print>>s
a = 1000
loops(10):
  if a > 0:
    a = a - 3
print>>a
a = input
loops(1000):
  if a > 100:
    a = a / 3
    s = s + 1
print>>{a}" "{s}
