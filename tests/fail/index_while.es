i.int = 0
s.int = 0
a.int[500] =
for i in range(500):
  a[i] = i
i = 300
loops(1000):
  if i > 500:
    break
  s = s + a[i]
  i = i + 1
print>>{s}
i = 496
loops(1000):
  a[i] = i * 2
  i = i + 1
print>>{s}
