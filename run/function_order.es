// ordering: print and program variables must run exactly as written
// 順序: print とプログラム変数は書かれたとおりの順に実行する
// urutan: print dan variabel program harus jalan persis kayak ditulis
total.int = 0

def catat(n):
  total = total + 1
  return total * 10 + n

def hitung(n):
  if n < 1:
    return total
  return catat(n) + hitung(n - 1)

print>>hitung(4)
print>>total

def balik(n):
  if n < 1:
    return total
  return balik(n - 1) - catat(n)

print>>balik(4)
print>>total

// ga ada yang disimpen pas manggil, tapi sisanya tetep jalan tiap kali
def turun(n):
  if n < 1:
    return
  turun(n - 1)
  print>>"x"

turun(3)

def naik(n):
  if n < 1:
    return
  naik(n - 1)
  print>>n

naik(4)

def cetak(n):
  if n > 0:
    print>>n
    cetak(n - 1)
    print>>-n

cetak(3)

// variabel di dalamnya mulai dari nol lagi tiap panggilan
def bersih(n):
  declare.isi = int
  print>>isi
  isi = n * 5
  if n is 0:
    return isi
  return bersih(n - 1)

print>>bersih(2)

// loop di dalam, dan variabel loopnya punya masing-masing
def pohon(n):
  if n is 0:
    return 1
  jumlah.int = 0
  for i in range(3):
    jumlah = jumlah + pohon(n - 1) * i
  return jumlah + 1

print>>pohon(5)

// teks sementara ga boleh ketimpa panggilan di dalamnya
def nama.str(n.int):
  if n <= 0:
    return "s"
  bandingkan(n - 1)
  return "x"

def bandingkan(n):
  if n <= 0:
    return 0
  if nama(n - 2) is nama(n - 1):
    print>>n
  return 3

print>>bandingkan(4)
