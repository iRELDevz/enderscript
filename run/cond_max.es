// max / min under a condition: each lane keeps its own, and lanes that do not match get a value that can never win
// 条件付きの max / min: レーンごとに値を持ち、条件に合わないレーンには決して選ばれない値を入れる
// max / min di bawah kondisi: tiap lajur punya sendiri, yang ga kena diisi nilai yang ga mungkin menang
i.int = 0
j.int = 0
m.int = 0
n.int = 0
k.int = 0
x.int = 7
a.int[300] =
b.int[300] =
c.int[300] =
for i in range(300):
  x = (x * 1103 + 12345) % 100003
  a[i] = x % 1000 - 500
  b[i] = x
  c[i] = i * 7 % 13
for j in range(41):
  m = 0
  n = 2147483647
  k = 60 - j
  for i in range(j):
    if c[i] < 5:
      if a[i] > m:
        m = a[i]
    if b[i] > a[i] and b[i] <= n:
      n = b[i]
    if k < a[i] and c[i] isnot 3:
      k = a[i]
  print>>{m}" "{n}" "{k}
m = -2147483647 - 1
for i in range(300):
  if c[i] is 12:
    if m < b[i]:
      m = b[i]
print>>m
m = -5
n = 5
for i in range(300):
  if c[i] is 77:
    if a[i] > m:
      m = a[i]
  if a[i] < n:
    if c[i] is 0:
      n = a[i]
print>>{m}" "{n}
