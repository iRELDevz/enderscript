n.int = input
g.int = 0
def genap(n):
  if n is 0:
    return 1
  return ganjil(n - 1)
def ganjil(n):
  if n is 0:
    return 0
  return genap(n - 1)
def satu(n, k):
  if n < 1:
    return k
  return dua(n - 1, k + 2)
def dua(n, k):
  if n < 1:
    return 0 - k
  return tiga(n - 2, k)
def tiga(n, k):
  if n < 1:
    return k * 100
  if k is 90:
    return n
  return satu(n - 1, k + 1)
def temu(a, b):
  if a is b:
    return a
  if a < 0:
    return 0 - b
  return temu(a - 1, b + 2)
def jumlah(n):
  if n is 0:
    return 0
  if n is 7:
    return 100
  return n + jumlah(n - 1)
for i in range(3000):
  g = g * 3 + genap(i % 2000) + ganjil(i) * 2
print>>g
print>>{genap(n)}" "{ganjil(n)}" "{genap(1000000)}" "{ganjil(1000001)}
for i in range(12):
  print>>{satu(n + i, 0)}" "{satu(i, i)}" "{temu(n + i, 1)}" "{jumlah(i)}
print>>jumlah(n)
