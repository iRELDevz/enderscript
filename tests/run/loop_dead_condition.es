// syarat yang ga mungkin kejadian di dalam loop: perbandingan counter di belakangnya jangan dikira batas loopnya
arr.int[9] = 0
x.int = 0
y.int = 0
s.int = 0
def nol(a):
  return 0
for x in range(20):
  for y in range(9):
    s = s * 3 % 1009 + x
    if nol(x) isnot 0 and (y + 1) is x:
      break
print>>s
print>>y
for x in range(30):
  for y in range(9):
    arr[7] = arr[7] % 100 + 1
    if (y + 1) is x and nol(x) isnot 0:
      break
print>>arr[7]
for x in range(6):
  y = 0
  while y < 10:
    y += 2
    arr[3] = 4
    if (y + 2) is x and nol(y) isnot 0:
      break
print>>y
print>>arr[3]
