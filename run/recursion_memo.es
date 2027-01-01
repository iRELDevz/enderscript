// memoized results of recursive functions: must not go stale when a variable the function reads has changed
// メモ化した再帰関数の結果: 関数が読む変数が変わったら、古い結果を使ってはいけない
// hasil fungsi rekursif yang dicatat: ga boleh basi kalo variabel yang dibaca fungsinya udah ganti
declare.geser = int
declare.hitung = int
declare.jumlah = int
isi.int[5] = 3, 1, 4, 1, 5
def ack(m, n):
  if m is 0:
    return n + 1
  if n is 0:
    return ack(m - 1, 1)
  return ack(m - 1, ack(m, n - 1))
def fib(n):
  if n < 2:
    return n + geser
  return fib(n - 1) + fib(n - 2)
def pecah(x.float, n):
  if n <= 0:
    return x + 0.5
  return pecah(x * 0.5, n - 1) + pecah(x + 1.0, n - 2) * 0.25
def tanda(x.float, n):
  if n is 0:
    return 1.0 / (x + 0.25) + x * 1.0e300
  return tanda(x * 1.0, n - 1) - tanda(x * 1.0, n - 1) * 0.5
def daun(n):
  hitung += 1
  if n < 3:
    jumlah += n
    return n
  return daun(n - 1) + daun(n - 2) + daun(n - 3)
def pilih(n, sisa):
  if sisa < 0:
    return 0
  if n is 0:
    if sisa is 0:
      return 1
    return 0
  return pilih(n - 1, sisa) + pilih(n, sisa - isi[n])
def bisa(n, sisa):
  if sisa is 0:
    return true
  if n is 0 or sisa < 0:
    return false
  if bisa(n - 1, sisa):
    return true
  return bisa(n - 1, sisa - isi[n])
def campur(a, b, c, d, e):
  if a <= 0:
    return b * 3 + c * 5 + d * 7 + e
  return (campur(a - 1, c, b, d, e) + campur(a - 1, b, d, c, e) * 3 + campur(a - 2, e, b, c, d)) % 1000003
print>>ack(2, 9)
print>>ack(3, 5)
print>>fib(25)
geser = 1
print>>fib(25)
geser = -3
print>>fib(25)
print>>fib(24)
print>>{pecah(1.0, 18)}
print>>{pecah(0.0, 18)}
print>>{pecah(1.0, 18)}
print>>{tanda(0.0, 14)}
print>>{tanda(-0.0, 14)}
print>>{tanda(1.0, 14)}
print>>daun(17)
print>>hitung
print>>jumlah
print>>daun(17)
print>>hitung
print>>jumlah
for i in range(4):
  print>>pilih(5, 30 + i)
  isi[i] = isi[i] + 1
print>>pilih(5, 30)
for i in range(3):
  if bisa(5, 13 + i):
    print>>"bisa"
  else:
    print>>"ga bisa"
  isi[i] = 20
if bisa(5, 13):
  print>>"bisa"
print>>campur(14, 1, 2, 3, 4)
print>>campur(14, 4, 3, 2, 1)
print>>campur(15, -1, 2000000000, 3, -2000000000)
