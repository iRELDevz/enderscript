// the result of a small function (true / false, 0 / 1, or other numbers) used directly by an if
// 小さな関数の結果 (true / false、0 / 1、その他の数) を if で直接使う
// jawaban fungsi kecil (true / false, 0 / 1, atau angka lain) yang langsung dipakai if
declare.k = int
papan.int[12] = 3, 1, 4, 1, 5, 9, 2, 6, 5, 3, 5, 8
def prima(n):
  j.int = 0
  if n < 2:
    return false
  for j in range(2, 40):
    if j * j > n:
      return true
    if n % j is 0:
      return false
  return true
def aman(r, c):
  j.int = 0
  for j in range(r - 1):
    if papan[j] is c or papan[j] - c is r - j or c - papan[j] is r - j:
      return 0
  return 1
def jenis(n):
  if n < 0:
    return 7
  if n % 15 is 0:
    return 3
  if n % 5 is 0 or n % 7 is 0:
    return 2
  k += 1
  return 1
def ada(x):
  for i in range(12):
    if papan[i] is x:
      return 1
  return 0
def simpan(n):
  if n % 3 is 0:
    papan[n % 12 + 1] = n
    return 1
  if n % 4 is 0:
    k += 5
    return 0
  return 1
i.int = 0
j.int = 0
s.int = 0
for i in range(60):
  if prima(i):
    print>>i
for i in range(200):
  if prima(i) is false:
    s += i
  else:
    s -= i * 2
print>>s
for i in range(12):
  s = 0
  for j in range(12):
    if aman(i, j) is 1:
      s += j
  print>>s
s = 0
for i in range(-3, 50):
  if jenis(i) is 2:
    s = s * 3 % 10007 + i
  else:
    s += 1
  if jenis(i) > 2:
    s += 1000
  if jenis(i) isnot 1:
    if ada(i) is 0:
      s += 7
  if ada(i) is 1 and i > 4:
    s += k
print>>s
print>>k
for i in range(100):
  if simpan(i) is 0:
    continue
  s += i
  if ada(i - 90) is 1:
    break
print>>s
print>>i
print>>k
for i in range(12):
  print>>papan[i]
