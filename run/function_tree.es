// calls itself two or more times
// 自分自身を 2 回以上呼び出す関数
// manggil dirinya dua kali atau lebih
def fib(n):
  if n < 2:
    return n
  return fib(n - 1) + fib(n - 2)

print>>{fib(0)}" "{fib(1)}" "{fib(30)}" "{fib(46)}" "{fib(50)}" "{fib(-5)}

// hasilnya nol semua
def kosong(n):
  if n < 1:
    return 0
  return kosong(n - 1) + kosong(n - 1)

print>>{kosong(20)}" "{kosong(22)}

// dua modal, ada yang minus sama yang gede
def jalan(a, b):
  if a is 0 or b is 0:
    return 1
  return jalan(a - 1, b) + jalan(a, b - 1)

print>>{jalan(3, 3)}" "{jalan(10, 10)}" "{jalan(0, -9)}

def tiga(a, b, c):
  if a < 1:
    return b - c
  return tiga(a - 1, c, b) + tiga(a - 2, b + 70000, c)

print>>{tiga(3, 1, 2)}" "{tiga(9, -4, 5)}

def ackermann(m, n):
  if m is 0:
    return n + 1
  if n is 0:
    return ackermann(m - 1, 1)
  return ackermann(m - 1, ackermann(m, n - 1))

print>>{ackermann(2, 9)}" "{ackermann(3, 5)}

// variabel program berubah di antaranya: hasilnya ga boleh diinget
geser.int = 1

def berubah(n):
  if n < 1:
    return geser
  return berubah(n - 1) + berubah(n - 1)

print>>berubah(5)
geser = 3
print>>berubah(5)

// cetaknya tetep keluar semua
def cabang(n):
  if n < 1:
    print>>"daun"
    return 1
  return cabang(n - 1) + cabang(n - 1)

print>>cabang(2)

def urut(n, dari, ke, lewat):
  if n is 0:
    return 0
  a.int = urut(n - 1, dari, lewat, ke)
  if n > 2:
    print>>{n}": "{dari}" ke "{ke}
  return a + 1 + urut(n - 1, lewat, ke, dari)

print>>urut(4, 1, 3, 2)
