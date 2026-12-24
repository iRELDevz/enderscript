n.int[3] = 7, 8, 9
b.int = 2
for i in range(3):
  b -= 1
  n[i] /= b
  print>>n[i]
