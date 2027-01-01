// partitioning from both ends: the swaps, i and j must be exactly as if done one by one
// 両端からの分割: 交換結果、i、j は 1 つずつ処理した場合と完全に一致すること
// partisi dari dua ujung: hasil tukar, i, sama j-nya harus persis kayak dikerjain satu-satu
a.int[6000] = 0
s.int[6000] = 0
b.int[900] = 0
f.float[3000] = 0.0
declare.x = int
declare.h = int
x = 7
h = 0

def isi(n, m, w):
  for k in range(n):
    x = x * 1103515245 + 12345
    a[k] = x / 65536 % m + k * w

// yang biasa: i sama j maju abis ditukar
def biasa(lo, hi, p):
  i.int = lo
  j.int = hi
  t.int = 0
  while i <= j:
    while a[i] < p:
      i += 1
    while a[j] > p:
      j -= 1
    if i <= j:
      t = a[i]
      a[i] = a[j]
      a[j] = t
      i += 1
      j -= 1
  h = h * 31 + i * 7 + j

// maju dulu baru nyari, keluarnya di tengah
def dulu(lo, hi, p):
  i.int = lo - 1
  j.int = hi + 1
  t.int = 0
  while true:
    i += 1
    while a[i] < p:
      i += 1
    j -= 1
    while a[j] > p:
      j -= 1
    if i >= j:
      break
    t = a[i]
    a[i] = a[j]
    a[j] = t
  h = h * 31 + i * 7 + j

// pencariannya dijaga, ga pernah keluar dari lo..hi
def dijaga(lo, hi, p):
  i.int = lo
  j.int = hi
  t.int = 0
  while i < j:
    while i < j and a[i] <= p:
      i += 1
    while i < j and a[j] > p:
      j -= 1
    if i < j:
      t = a[i]
      a[i] = a[j]
      a[j] = t
  h = h * 31 + i * 7 + j

// batesnya tetap, abis ditukar diem di tempat
def batas(lo, hi):
  p.int = a[lo]
  i.int = lo
  j.int = hi
  t.int = 0
  while i < j:
    while a[i] <= p and i <= hi - 1:
      i += 1
    while a[j] > p and j >= lo + 1:
      j -= 1
    if i < j:
      t = a[i]
      a[i] = a[j]
      a[j] = t
  h = h * 31 + i * 7 + j

// elemennya muat dua byte
def kecil(lo, hi, p):
  i.int = lo
  j.int = hi
  t.int = 0
  while i <= j:
    while b[i] > p:
      i += 1
    while b[j] < p:
      j -= 1
    if i <= j:
      t = b[i]
      b[i] = b[j]
      b[j] = t
      i += 1
      j -= 1
  h = h * 31 + i * 7 + j

def urut(lo, hi):
  if lo >= hi:
    return
  p.int = s[(lo + hi) / 2]
  i.int = lo
  j.int = hi
  t.int = 0
  while i <= j:
    while s[i] < p:
      i += 1
    while s[j] > p:
      j -= 1
    if i <= j:
      t = s[i]
      s[i] = s[j]
      s[j] = t
      i += 1
      j -= 1
  urut(lo, j)
  urut(i, hi)

def pecahan(lo, hi):
  if lo >= hi:
    return
  p.float = f[(lo + hi) / 2]
  i.int = lo
  j.int = hi
  t.float = 0.0
  while i <= j:
    while f[i] < p:
      i += 1
    while f[j] > p:
      j -= 1
    if i <= j:
      t = f[i]
      f[i] = f[j]
      f[j] = t
      i += 1
      j -= 1
  pecahan(lo, j)
  pecahan(i, hi)

def cap(n):
  for k in range(n):
    h = h * 31 + a[k]
  print>>h

for n in range(1, 140):
  isi(n, 1000, 0)
  biasa(1, n, a[(n + 1) / 2])
  dulu(1, n, a[(n + 1) / 2])
  dijaga(1, n, 500)
  batas(1, n)
cap(140)
for n in range(1, 140):
  isi(n, 3, 0)
  biasa(1, n, a[n])
  dulu(1, n, a[1])
  dijaga(1, n, 1)
  batas(1, n)
cap(140)
// naik, terus tiba-tiba acak
for n in range(1, 90):
  isi(n, 1, n)
  biasa(1, n, a[(n + 1) / 2])
  dulu(1, n, a[(n + 1) / 2])
cap(90)
isi(6000, 30000, 0)
biasa(1, 6000, a[3000])
cap(6000)
dijaga(1, 6000, 9000)
cap(6000)
for k in range(900):
  x = x * 1103515245 + 12345
  b[k] = x / 65536 % 500
for k in range(40):
  kecil(k, 901 - k * 3, b[k * 7])
for k in range(900):
  h = h * 31 + b[k]
print>>h
for r in range(3):
  for k in range(6000):
    x = x * 1103515245 + 12345
    s[k] = x / 7
    if r is 2:
      s[k] = x / 65536 % 9
  urut(1, 6000)
  for k in range(6000):
    h = h * 31 + s[k]
  urut(1, 6000)
  for k in range(6000):
    h = h * 31 + s[k]
  print>>h
for k in range(3000):
  x = x * 1103515245 + 12345
  f[k] = (x / 65536 % 700) * 0.25
pecahan(1, 3000)
declare.y = float
y = 0.0
for k in range(2, 3000):
  if f[k - 1] > f[k]:
    print>>"ga urut"
  y = y + f[k] * k
print>>y
