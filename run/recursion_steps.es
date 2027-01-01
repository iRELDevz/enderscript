// recursive functions with their lower levels unrolled: counting down, counting up, steps of two, base cases written in various ways
// 下位の段を展開した再帰関数: 減少、増加、2 つ飛ばし、さまざまな書き方の基底条件
// fungsi rekursif yang tangga bawahnya dibuka: turun, naik, lompat dua, dasar yang ditulis macem-macem
declare.catat = int
papan.int[9] = 0.all
def tulis(x):
  catat = (catat * 31 + x) % 1000003
def hanoi(n, a, b, c):
  if n is 0:
    return
  hanoi(n - 1, a, c, b)
  tulis(n * 100 + a * 10 + b)
  hanoi(n - 1, c, b, a)
def naik(n, batas):
  if n >= 11:
    tulis(n + batas)
    return 1
  return naik(n + 1, batas + 1) + naik(n + 1, batas - 1)
def lompat(n, x):
  if n <= 1:
    tulis(x)
    return x + n
  return lompat(n - 2, x + 1) - lompat(n - 2, x * 3 % 101)
def ratu(n, sisa, kiri, kanan):
  jumlah.int = 0
  bisa.int = 0
  j.int = 0
  if n is 0:
    tulis(sisa)
    return 1
  for i in range(7):
    bisa = 1
    for j in range(7):
      if papan[j] is i:
        bisa = 0
    if bisa is 1:
      papan[n] = i
      jumlah += ratu(n - 1, sisa + i, kiri, kanan)
      papan[n] = 0
  return jumlah
def tumpuk(n, a, b):
  if n < 1:
    tulis(a * 2 + b)
    return a - b
  return tumpuk(n - 1, a + 1, b) + tumpuk(n - 1, a, b + 1) + n
hanoi(10, 1, 2, 3)
print>>catat
hanoi(0, 1, 2, 3)
hanoi(1, 1, 2, 3)
hanoi(3, 3, 2, 1)
print>>catat
for i in range(14):
  print>>naik(i, i * 2)
print>>catat
for i in range(12):
  print>>lompat(i, 5)
print>>catat
print>>lompat(-7, 4)
print>>ratu(5, 0, 1, 2)
print>>ratu(2, 9, 1, 2)
print>>catat
for i in range(-3, 9):
  print>>tumpuk(i, 1, i)
print>>catat
