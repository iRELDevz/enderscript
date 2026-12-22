n.int = 0
n = input
a.int[64] =
b.int[64] =
x.int = 0
j.int = 0
i.int = 0
s.int = 0
for i in range(64):
  a[i] = i * n
for i in range(63):
  a[i + 1] = a[i] + a[i + 1]
print>>{a[2]}" "{a[64]}
for i in range(62):
  if a[i] > a[i + 1]:
    x = a[i]
    a[i] = a[i + 1]
    a[i + 1] = x
  if i % 3 is 0:
    a[i + 1] = 0 - a[i + 1]
for i in range(64):
  s = s * 17 + a[i]
print>>{s}" "{x}
for i in range(64):
  b[i] = 1
  b[i] = b[i] + i
  if a[i] < 0:
    b[i] = 0 - b[i]
  else:
    b[i] = b[i] * 2
for i in range(64):
  s = s * 17 + b[i]
print>>s
for r in range(5):
  for i in range(64):
    x = 0
    for j in range(3):
      x = x + a[j] * j
    b[i] = b[i] + x + r
for i in range(64):
  s = s * 17 + b[i]
print>>{s}" "{x}
