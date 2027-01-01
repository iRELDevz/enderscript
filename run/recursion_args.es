// range and values of function parameters: negatives, passing through five parameters, mutual calls, floats that are always the same or sometimes differ
// 関数の引数の範囲と値: 負数、5 つの引数の受け渡し、相互呼び出し、常に同じまたは時々変わる浮動小数点数
// jangkauan dan isi modal fungsi: minus, lewat lima modal, saling panggil, pecahan yang selalu sama atau kadang beda
declare.k = int
papan.int[8] = 0.all
def pangkat(x.float, n):
  if n is 0:
    return 1.0
  y.float = pangkat(x, n / 2)
  if n % 2 is 0:
    return y * y
  return y * y * x
def beda(x.float, n):
  if n is 0:
    return 1.0
  y.float = beda(x, n / 2)
  if n % 2 is 0:
    return y * y + 0.5
  return y * y * x
def belah(n, a, b, c, d, e):
  if n > 6:
    k += 1
    return a / 2 + b % 2 + c / 4 + d % 8 + e / 2
  return belah(n + 1, b, a - 3, c + 1, d - 5, e) + belah(n + 1, a / 2, b, d, c, e - 1)
def genap(n):
  if n is 0:
    return 1
  k += n % 2
  papan[n % 8 + 1] = n
  return ganjil(n - 1)
def ganjil(n):
  if n is 0:
    return 0
  k += n / 2
  return genap(n - 1)
def minus(n):
  if n >= 0:
    return n
  return minus(n + 3) + n % 2 + n / 2 + minus(n + 4) % 4
jumlah.float = 0.0
for i in range(200):
  jumlah += pangkat(1.0000003, i)
print>>{jumlah}
print>>{pangkat(1.0000003, 1000000)}
print>>{beda(0.5, 9)}
print>>{beda(0.75, 9)}
print>>{beda(0.5, 100)}
print>>belah(1, 9, -9, 100, -100, 7)
print>>belah(3, -1, -2, -3, -4, -5)
print>>k
print>>genap(1001)
print>>genap(1000)
print>>ganjil(77)
print>>k
for i in range(8):
  print>>papan[i]
print>>minus(-40)
print>>minus(5)
