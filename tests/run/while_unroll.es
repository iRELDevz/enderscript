n.int = 0
n = input
s.int = 0
t.int = 0
c.int = 0
k.int = 0
x.int = 0
y.int = 0
i.int = 0
b.int = 0
q.int[64] =
for i in range(n):
  x = i * 7919
  loops(12):
    if x is 0:
      break
    s = s + x % 10
    x = x / 10
    c = c + 1
print>>{s}" "{c}" "{x}
for i in range(n):
  x = i * 104729 + 3
  y = i + 1
  loops(100):
    if y is 0:
      break
    b = x % y
    x = y
    y = b
  t = t + x
print>>{t}" "{x}" "{y}
for i in range(n):
  x = 0 - i * 65537
  loops(40):
    if x is 0:
      break
    k = x % 7
    q[k + 8] = q[k + 8] + 1
    x = x / 7
  s = s + x + k
print>>{s}" "{k}" "{q[2]}" "{q[8]}" "{q[14]}
x = 2147483647
loops(40):
  if x is 0:
    break
  t = t * 3 + x % 16 + x / 16 % 5
  x = x / 16
print>>{t}" "{x}
x = 1000000
c = 0
loops(8):
  if x < 2:
    break
  x = x / 3
  c = c * 10 + x % 3
print>>{c}" "{x}
