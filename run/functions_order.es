// evaluation is always left to right, and changes made by a function are visible right away
// 評価は常に左から右。関数による変更はすぐに反映される
// urutan hitungnya selalu dari kiri, sama yang diubah fungsinya langsung kebaca
g.int = 1
def f(n.int):
  g = g + 10
  if n > 0:
    f(n - 1)
  return n
g = g - f(1)
print>>g
g = (g * 2) - f(1)
print>>g
g = f(1) - g
print>>g
if g < f(1):
  print>>"a "{g}
if f(1) < g and f(0) is 0:
  print>>"b "{g}
if f(0) > 5 or f(1) is 1:
  print>>"c "{g}
if f(0) > 5 and f(1) is 1:
  print>>"salah"
print>>g

// kondisi if ngubah variabel yang mau diisi if itu
def ubah(n):
  if n <= 0:
    return 1
  s.int = ubah(n - 1)
  g = 24
  if 2 > ubah(n - 1):
    g = s
  print>>g
  return 24
ubah(3)
print>>g

// teks dibandingin sama hasil fungsi
def teks(n):
  print>>"teks "{n}
  if n > 2:
    return "gede"
  return "kecil"
if teks(1) is "kecil":
  print>>"ok 1"
if "gede" is teks(3):
  print>>"ok 2"
if teks(5) isnot teks(0):
  print>>"ok 3"

// return di akhir, terus langsung if
def balik(p.int):
  return p
if g > 0:
  balik(g + 1)
  print>>"ok 4"

// semua nilai di satu baris dihitung dulu, baru dicetak
def cerewet(n):
  print>>"di dalam "{n}
  return n * n
print>>{g}" "{cerewet(3)}" "{cerewet(4)}" "{g}

// fungsi di dalam loop, sama loop yang batasnya dari fungsi
def tiga():
  g = g + 1
  return 3
n.int = 0
for i in range(tiga()):
  n = n + tiga() * i
print>>{n}" "{g}
for i in range(10):
  if tiga() + i > 6:
    break
print>>{i}" "{g}

// loop di dalem fungsi ga ngubah variabel luar yang namanya sama
i = 77
def muter():
  for i in range(3):
    g = g + i
muter()
print>>{i}" "{g}

b.int[5] = 1, 2, 3, 4, 5
def geser(k):
  b[k] = b[k] * 2
  return k
for i in range(5):
  b[geser(i)] = b[i] + 1
print>>{b[1]}" "{b[2]}" "{b[3]}" "{b[4]}" "{b[5]}
b[1] = b[1] + geser(1) * 0 + b[1]
print>>b[1]
