// calls at the end of a function: must not grow the stack, and the order stays the same
// 関数末尾の呼び出し: スタックを増やさず、順序も保つ
// panggilan di ujung fungsi: ga boleh nambah stack, urutannya tetep
def jumlah(n, hasil):
  if n is 0:
    return hasil
  return jumlah(n - 1, hasil + n)

print>>jumlah(3000000, 0)

def fpb(a, b):
  if b is 0:
    return a
  return fpb(b, a % b)

print>>{fpb(1071, 462)}" "{fpb(17, 5)}" "{fpb(0, 9)}

// modalnya ditukar
def tukar(n, a, b):
  if n is 1:
    print>>{a}" "{b}
    return
  tukar(n - 1, b + n, a)

tukar(6, -2, 6)
tukar(3, 1, 2)
tukar(1, 7, 8)

// genap dan ganjil saling manggil
def genap.bool(n.int):
  if n is 0:
    return true
  return ganjil(n - 1)

def ganjil.bool(n.int):
  if n is 0:
    return false
  return genap(n - 1)

print>>{genap(1000000)}" "{ganjil(1000000)}" "{genap(7)}

// turun terus lewat dua langkah
def lompat(n):
  if n is 0 or n is 1:
    return n
  return lompat(n - 2)

print>>{lompat(1000000)}" "{lompat(999999)}

// teks ikut dibawa
def ulang.str(n.int, kata.str):
  if n < 1:
    return kata
  print>>{n}" "{kata}
  return ulang(n - 1, "lagi")

print>>ulang(3, "awal")
