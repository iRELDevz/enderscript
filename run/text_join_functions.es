// text passed through functions, including ones that call themselves
// 関数を介したテキストの受け渡し。自分自身を呼ぶ関数も含む
// teks lewat fungsi, juga yang manggil dirinya sendiri
def sapa(n):
  return "hai " + n + "!"
def ulang(t, n):
  if n is 0:
    return ""
  return t + ulang(t, n - 1)
def balik(n):
  a.str = "<" + "k"
  b.str = null
  if n > 0:
    b = balik(n - 1)
    a = a + b + ">"
    b = a + "."
  return a
def biner(n):
  if n < 2:
    return "" + digit(n)
  return biner(n / 2) + digit(n % 2)
def digit(n):
  if n is 0:
    return "0"
  return "1"
def hanoi(n, dari, ke, lewat):
  if n is 0:
    return ""
  return hanoi(n - 1, dari, lewat, ke) + dari + ke + " " + hanoi(n - 1, lewat, ke, dari)
declare.catat = str
def tulis(x):
  catat += x + ","
  return x
declare.nama = str
declare.i = int
nama = input
print>>{sapa(nama)}
nama = sapa("a" + sapa(nama) + "b")
print>>nama
print>>{ulang("xy", 5)}{ulang("", 3)}"|"
print>>{balik(4)}
for i in range(5):
  print>>{biner(i * i)}
print>>{hanoi(4, "A", "C", "B")}
nama = tulis("1") + tulis("2" + tulis("3")) + catat
print>>nama
print>>catat
nama = catat + tulis("4") + catat
print>>nama
// baris input juga boleh ditambahin
nama = input
nama += nama
print>>{nama}
nama = input
print>>{nama}
nama += "x"
print>>{nama}
