// return in the middle of a loop: the value must be exactly the one from that round
// ループ途中の return: 値はちょうどその周回のものであること
// return di tengah loop: nilainya harus yang persis di putaran itu
a.int[300] = 0
b.int[300] = 0
n.int = input
for i in range(300):
  a[i] = i * 7919 % 10007
  b[i] = i % 5
def cari(x):
  for i in range(300):
    if a[i] is x:
      return i
  return 0 - 1
def terakhir(x):
  i.int = 300
  while i > 0:
    if a[i] is x:
      return i * 1000 + b[i]
    i -= 1
  return i
def jumlah_sampai(batas):
  s.int = 0
  for i in range(300):
    s += a[i]
    if s > batas:
      return s - a[i] + i
  return 0 - s
def dua(x):
  j.int = 0
  for i in range(17):
    for j in range(17):
      if i * j + i is x:
        return i * 100 + j
  return 0
def tiga(n, k):
  i.int = 0
  s.int = 0
  while i < n:
    i += 1
    if b[i] is 4:
      s += k
    else:
      s += 1
    if s > 50 and b[i] isnot 0:
      return s * 1000 + i
  return i
declare.t = int
for i in range(320):
  t = t * 31 + cari(i * 7919 % 10007)
print>>{t}" "{cari(1)}" "{cari(7919)}
for i in range(320):
  t = t * 31 + terakhir(i * 7919 % 10007)
print>>{t}" "{terakhir(5)}
for i in range(60):
  t = t * 31 + jumlah_sampai(i * 30011)
print>>{t}" "{jumlah_sampai(n)}" "{jumlah_sampai(2147483647)}
for i in range(310):
  t = t * 31 + dua(i)
print>>{t}" "{dua(306)}
for i in range(100):
  t = t * 31 + tiga(i, i % 9)
print>>{t}" "{tiga(300, 3)}
// fpb: loopnya muter 1000 kali di atas kertas, aslinya cuma beberapa
def fpb(a, b):
  c.int = 0
  loops(1000):
    if b is 0:
      return a
    c = a % b
    a = b
    b = c
  return a
for i in range(200):
  t = t * 31 + fpb(i * 12, n - i)
print>>{t}" "{fpb(1071, 462)}" "{fpb(0, 7)}" "{fpb(7, 0)}
