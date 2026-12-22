i.int = 0
x.int = 1
y.int = 3
z.int = -5
n.int = 0
s.int = 0
old.int = 0
a.int[1003] =
b.bool[300] =
for i in range(1003):
  x = x * 1103515245 + 12345
  a[i] = x / 65536 % 1000
for i in range(1003):
  s = s * 31 + a[i]
print>>{x}" "{s}
for i in range(20011):
  x = x * 1103515245 + 12345
  if x < 0 or x % 7 is 0:
    n = n + 3
print>>{n}" "{x}
for i in range(777):
  n = n + x
  x = x * 6
  a[i] = x + i
  x = x + 9
print>>{n}" "{x}" "{a[400]}
for i in range(1000):
  old = y
  y = y * 5 - 1
  s = s + (y + 18) % 7 + old % 64
print>>{s}" "{y}" "{old}
for i in range(1001):
  a[i] = z
  z = z + 7
for i in range(999):
  z = 3 - z
  s = s + z * a[i]
print>>{z}" "{s}
for i in range(300):
  x = x * 69069
  if x > 0:
    b[i] = true
for i in range(300):
  if b[i] is true:
    n = n + i
print>>{n}" "{x}
x = input
y = input
for i in range(y):
  x = x * 1664525 + 1013904223
  s = s + x % 100
print>>{x}" "{s}
