x.int[4] = 1, 2, 3, 4
for i in range(3):
  x[i + 2147483647] = i
print>>{x[1]}
