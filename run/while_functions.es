// while conditions that call a function: called again every round, including the last check
// 関数を呼ぶ while 条件: 最後の判定も含め、毎周呼び直す
// kondisi while yang manggil fungsi: dipanggil lagi tiap putaran, juga yang terakhir
declare.kali = int
def sisa(x):
  kali += 1
  return 10 - x
declare.i = int
while sisa(i) > 0:
  i += 3
print>>{i}" "{kali}
while sisa(i) < 0 and sisa(i) isnot 7:
  i -= 1
print>>{i}" "{kali}
// while di dalam fungsi: return keluar dari semua loop
def cari(target):
  baris.int = 1
  kolom.int = 0
  while baris <= 12:
    kolom = 1
    while kolom <= 12:
      if baris * kolom is target:
        return baris * 100 + kolom
      kolom += 1
    baris += 1
  return 0 - 1
print>>{cari(35)}" "{cari(121)}" "{cari(13)}
def fpb(a, b):
  t.int = 0
  while b isnot 0:
    t = a % b
    a = b
    b = t
  return a
print>>{fpb(1071, 462)}" "{fpb(17, 0)}" "{fpb(0 - 12, 18)}
def digit(n):
  c.int = 1
  while n >= 10:
    n = n / 10
    c += 1
  return c
declare.t = int
for x in range(2000):
  t += digit(x * 7919)
print>>{digit(0)}" "{digit(2147483647)}" "{t}
def pangkat(b, e):
  h.int = 1
  while e > 0:
    if e % 2 == 1:
      h *= b
    b *= b
    e = e / 2
  return h
print>>{pangkat(3, 13)}" "{pangkat(7, 40)}
// rekursi di dalam while
def pohon(n):
  c.int = 1
  while n > 1:
    n -= 2
    c += pohon(n)
  return c
print>>{pohon(12)}
def selamanya(n):
  while true:
    n = n * 5 + 1
    if n % 1024 is 0:
      return n
print>>{selamanya(3)}
