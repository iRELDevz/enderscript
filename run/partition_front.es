// one-way partitioning: elements that pass are swapped to the front one by one. the final order, i and j must be exact
// 一方向の分割: 条件を満たす要素を 1 つずつ前へ交換する。最終的な並び、i、j は正確に一致すること
// partisi satu arah: yang lolos dituker ke depan satu-satu. urutan akhirnya, i sama j harus persis
a.int[5000] = 0
b.int[300] = 0
f.float[700] = 0.0
declare.x = int
declare.h = int
x = 11
h = 0

def isi(n, m, w):
  for k in range(n):
    x = x * 1103515245 + 12345
    a[k] = x / 65536 % m + k * w

// i maju dulu
def dulu(lo, hi):
  p.int = a[hi]
  i.int = lo - 1
  j.int = 0
  t.int = 0
  for j in range(lo, hi - 1):
    if a[j] < p:
      i += 1
      t = a[i]
      a[i] = a[j]
      a[j] = t
  h = h * 31 + i * 7 + j

// i maju belakangan, loopnya while, pembandingnya di kiri
def nanti(lo, hi, p):
  i.int = lo
  j.int = lo
  t.int = 0
  while j <= hi:
    if p >= a[j]:
      t = a[j]
      a[j] = a[i]
      a[i] = t
      i += 1
    j += 1
  h = h * 31 + i * 7 + j

// tempat pertamanya bukan di j: ga boleh disamain
def geser(n, p):
  i.int = 3
  j.int = 0
  t.int = 0
  for j in range(9, n):
    if a[j] > p:
      i += 1
      t = a[i]
      a[i] = a[j]
      a[j] = t
  h = h * 31 + i * 7 + j

def kecil(n, p):
  i.int = 0
  j.int = 0
  t.int = 0
  for j in range(n):
    if b[j] >= p:
      i += 1
      t = b[i]
      b[i] = b[j]
      b[j] = t
  h = h * 31 + i * 7 + j

// isi tukaran terakhirnya masih dipake
def sisa(n, p):
  i.int = 0
  j.int = 0
  t.int = 0
  for j in range(1, n):
    if a[j] < p:
      i += 1
      t = a[i]
      a[i] = a[j]
      a[j] = t
  h = h * 31 + i * 7 + t

def urut(lo, hi):
  if lo >= hi:
    return
  p.float = f[hi]
  i.int = lo - 1
  j.int = 0
  t.float = 0.0
  for j in range(lo, hi - 1):
    if f[j] < p:
      i += 1
      t = f[i]
      f[i] = f[j]
      f[j] = t
  t = f[i + 1]
  f[i + 1] = f[hi]
  f[hi] = t
  urut(lo, i)
  urut(i + 2, hi)

def cap(n):
  for k in range(n):
    h = h * 31 + a[k]
  print>>h

for n in range(1, 140):
  isi(n, 1000, 0)
  dulu(1, n)
  nanti(1, n, 100)
  dulu(n / 2 + 1, n)
  sisa(n, -200)
cap(140)
for n in range(9, 140):
  isi(n, 3, 0)
  dulu(1, n)
  geser(n, 0)
  nanti(1, n, 0)
  nanti(1, n, 5)
cap(140)
// udah urut: semuanya lolos
for n in range(1, 100):
  isi(n, 1, n)
  dulu(1, n)
  nanti(1, n, n * n)
cap(100)
isi(5000, 30000, 0)
dulu(1, 5000)
nanti(200, 4000, 700)
sisa(5000, 9)
cap(5000)
k.int = 0
for r in range(30):
  for k in range(300):
    x = x * 1103515245 + 12345
    b[k] = x / 65536 % (r * 20)
  kecil(r * 10, r)
  for k in range(300):
    h = h * 31 + b[k]
print>>h
for k in range(700):
  x = x * 1103515245 + 12345
  f[k] = (x / 65536 % 900) * 0.5
urut(1, 700)
declare.y = float
y = 0.0
for k in range(2, 700):
  if f[k - 1] > f[k]:
    print>>"ga urut"
  y = y + f[k] * k
print>>y
