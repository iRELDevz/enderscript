a.int[500] = 1.all
b.int[400] = 2.all
i.int = 0
k.int = 0
for k in range(3):
  for i in range(400):
    a[i] = a[i] + b[i]
  for i in range(400):
    b[i] = b[i] + a[i]
  print>>a[400] + b[400]
for i in range(500):
  a[i] = a[i] * 2
for i in range(500):
  b[i] = b[i] + a[i]
print>>"no"
