b.int[17] = 5
j.int = 0
x.int = 0
g.int = 7
for x in range(9):
  g = g * 1103515245 + 12345
  if g > 0:
    j = j + 5
print>>j
for x in range(18):
  if b[j + 5] <= 3 or j > 2:
    break
  j = j + 1
print>>j
