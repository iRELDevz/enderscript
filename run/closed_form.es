n.int = 0
m.int = 0
n = input
m = input
s.int = 0
i.int = 0
j.int = 0
for i in range(n):
  s = s + i
print>>{s}" "{i}
s = 7
for i in range(n):
  s = s + i * i - 3
print>>{s}" "{i}
s = 0
for i in range(n):
  for j in range(i):
    s = s + j * 2 + i
print>>{s}" "{i}" "{j}
s = 0
for i in range(m):
  for j in range(n):
    s = s - i * j
print>>{s}" "{i}" "{j}
a.int = 0
b.int = 1
t.int = 0
loops(1000):
  t = a + b
  a = b
  b = t
print>>{a}" "{b}" "{t}
x.int = 1
loops(123456789):
  x = x * 1103515245 + 12345
print>>x
x = 1
for i in range(2000000000):
  x = x * 3 + i
print>>{x}" "{i}
s = 0
for i in range(100000):
  for j in range(100000):
    s = s + i * j + 1
print>>{s}" "{i}" "{j}
c.int = 5
loops(n):
  c = 0 - c
  s = s + c
print>>{c}" "{s}
s = 0
for i in range(1):
  s = s + i * 9
print>>{s}" "{i}
s = 0
for i in range(m - n):
  s = s + 1
print>>s
