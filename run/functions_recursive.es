// functions that call themselves: each call has its own parameters, variables, texts and arrays
// 自分自身を呼ぶ関数: 呼び出しごとに引数、変数、テキスト、配列を別々に持つ
// fungsi yang manggil dirinya sendiri: tiap panggilan punya modal, variabel, teks, sama arraynya sendiri
def fib(n):
  if n < 2:
    return n
  return fib(n - 1) + fib(n - 2)
print>>fib(25)

def fak(n.int):
  if n <= 1:
    return 1
  return n * fak(n - 1)
print>>fak(10)

def genap(n):
  if n is 0:
    return true
  return ganjil(n - 1)
def ganjil(n):
  if n is 0:
    return false
  return genap(n - 1)
print>>{genap(10)}" "{genap(7)}" "{ganjil(7)}

def ack(m, n):
  if m is 0:
    return n + 1
  if n is 0:
    return ack(m - 1, 1)
  return ack(m - 1, ack(m, n - 1))
print>>ack(2, 9)

// variabel di luar fungsi diubah di tengah rekursi
total.int = 0
nyala.bool = false
nama.str = "awal"
def jumlah(n.int):
  total = total + n
  if n > 2:
    nyala = true
  else:
    nyala = false
  if n is 0:
    return 0
  return n + jumlah(n - 1)
print>>{jumlah(5)}" "{total}" "{nyala}
x.int = 0
for i in range(4):
  total = i
  x = x + jumlah(i)
  print>>{i}" "{x}" "{total}

// teks
def cerita(n.int, s.str):
  t.str = s
  if n > 0:
    cerita(n - 1, "dalam")
  if n is 1:
    nama = t
  print>>{n}" "{s}" "{t}
cerita(2, "luar")
print>>nama
def pilih(n):
  if n <= 0:
    return "habis"
  s.str = pilih(n - 1)
  if s is "habis":
    return "satu"
  return s
print>>{pilih(0)}" "{pilih(1)}" "{pilih(5)}

// modal lebih banyak dari register
def putar(a, b, c, d, e):
  if a is 0:
    return b + c * 10 + d * 100 + e * 1000
  return putar(a - 1, c, b, e, d)
print>>putar(3, 1, 2, 3, 4)

// array kecil, array gede, sama loop di dalamnya
def kecil(n):
  buf.int[4] = n, n * 2
  if n > 0:
    kecil(n - 1)
  print>>{buf[1]}" "{buf[2]}" "{buf[3]}
kecil(2)
def gede(n):
  b.int[3000] = 0
  j.int = 0
  for q in range(3000):
    b[q] = q * n
  if n > 1:
    j = gede(n - 1)
  s.int = 0
  for q in range(3000):
    s = s + b[q]
  return s + j
print>>gede(6)

// array di luar fungsi
a.int[12] = 5, 3, 9, 1, 12, 7, 2, 8, 11, 4, 10, 6
def urut(kiri, kanan):
  if kiri >= kanan:
    return
  p.int = a[kanan]
  k.int = kiri
  t.int = 0
  i.int = 0
  for i in range(a.len):
    if i < kiri or i >= kanan:
      continue
    if a[i] < p:
      t = a[i]
      a[i] = a[k]
      a[k] = t
      k = k + 1
  a[kanan] = a[k]
  a[k] = p
  urut(kiri, k - 1)
  urut(k + 1, kanan)
urut(1, a.len)
for i in range(a.len):
  show>>{a[i]}" "
print>>""

langkah.int = 0
def hanoi(n, dari, ke, lewat):
  if n is 0:
    return
  hanoi(n - 1, dari, lewat, ke)
  langkah = langkah + 1
  if n is 4:
    print>>{dari}" ke "{ke}
  hanoi(n - 1, lewat, ke, dari)
hanoi(10, 1, 3, 2)
print>>langkah

// dalemnya 100 ribu masih muat
def dalam(n):
  if n is 0:
    return 0
  return dalam(n - 1) + 1
print>>dalam(100000)
