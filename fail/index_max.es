x.int[4] = 1, 2, 3, 4
s.int = 0
print>>"mulai"
for i in range(2147483647):
  s = s + x[i + 1]
print>>{s}
