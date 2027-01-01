// program variables set to a known number before the first function call, and ones that turn out to change later
// 最初の関数呼び出しより前に定数が入るプログラム変数と、実は後で変更される変数
// variabel program yang diisi angka pasti sebelum fungsi pertama dipanggil, dan yang ternyata masih diganti
declare.batas = int
declare.kali = float
declare.siap = bool
ganti.int = 4
lewat.int = 9
hitung.int = 0
naik.int = 1
minus.int = -3
batas = 5
batas = 12
kali = 1.5
siap = true
print>>batas
def luas(a):
  hasil.int = 0
  for i in range(batas):
    if i is a:
      return hasil
    hasil += i * batas
  return hasil
def bobot(a):
  if siap:
    return a * kali
  return 0.0
def campur(a):
  if a > ganti:
    return a - lewat
  return a * naik + minus
def turun(n):
  if n <= 0 or n > batas:
    return batas
  hitung += 1
  return turun(n - 1) + turun(n - 2)
def tampil():
  print>>"batas " {batas} " siap " {siap} " ganti " {ganti}
if luas(3) > 10:
  lewat = 2
print>>luas(3)
print>>luas(40)
print>>bobot(4)
print>>campur(7)
ganti = 8
print>>campur(7)
for naik in range(3):
  print>>campur(2)
print>>campur(2)
print>>turun(9)
print>>hitung
print>>turun(13)
tampil()
batasan.int = batas + 1
print>>batasan
