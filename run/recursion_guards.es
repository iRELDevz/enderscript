// several 'if ..: return ..' in a row at the start of a function that calls itself, with local variables above them
// 再帰関数の先頭に連続する 'if ..: return ..' と、その上にあるローカル変数
// beberapa 'if ..: return ..' berurutan di depan fungsi yang manggil dirinya, di atasnya ada variabel lokal
g.int[64] = 0.all
jejak.int = 0
i.int = 0
def pagar():
  for i in range(64):
    g[i] = 0
    if i <= 8 or i > 56 or i % 8 is 0 or i % 8 is 1:
      g[i] = 1
def jalan(p, sisa):
  t.int = 0
  awal.int = 5
  if p is 37:
    return 1
  if g[p] is 1:
    return 0
  if sisa / 3 is 0:
    return awal - 5
  jejak += 1
  g[p] = 1
  t = jalan(p + 1, sisa - 1)
  t += jalan(p + 8, sisa - 1)
  t += jalan(p - 1, sisa - 1)
  t += jalan(p - 8, sisa - 1)
  g[p] = 0
  return t
def pecah(n, d):
  hasil.float = 0.25
  if n <= 0:
    return hasil
  if n % d is 2:
    return 1.5
  hasil = pecah(n - 1, d) + pecah(n - 3, d)
  return hasil
def isi(k):
  ada.bool = false
  if k > 60:
    return
  if g[k] is 1:
    return
  if g[k] is 2:
    ada = true
  if ada:
    return
  g[k] = 2
  isi(k + 1)
  isi(k + 8)
  isi(k - 1)
def cari(x, l, r):
  m.int = 0
  if l > r:
    return 0 - l
  m = (l + r) / 2
  if m * 3 is x:
    return m
  if m * 3 < x:
    return cari(x, m + 1, r)
  return cari(x, l, m - 1)
pagar()
print>>jalan(10, 9)
print>>jejak
print>>jalan(10, 20)
print>>jejak
print>>jalan(1, 20)
print>>jalan(37, 0)
print>>pecah(17, 5)
print>>pecah(2, 5)
isi(29)
for i in range(64):
  if g[i] is 2:
    print>>i
for i in range(6):
  print>>cari(i * 29, 1, 50)
