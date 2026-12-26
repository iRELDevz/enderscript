def kali.int(a.int, b.int):
  asm>>"link.asm"
def tambah.float(a.float, b.float):
  asm>>"link.asm"
def jumlah.int(a.int[]):
  asm>>"link.asm"
def dobel(a.float[]):
  asm>>"link.asm"
def salam.str(n.str):
  asm>>"link.asm"
def besar.bool(n.int):
  asm>>"link.asm"
def hitung.int():
  asm>>"link.asm"

print>>kali(6, 7)
print>>tambah(1.5, 2.25)
x.int[5] = 1, 2, 3, 4, 5
print>>jumlah(x)
y.float[3] = 0.5, 1.25, -3
dobel(y)
print>>{y[1]} " " {y[2]} " " {y[3]}
nama.str = salam("budi")
print>>nama
nama = salam(nama) + salam("")
print>>nama
if besar(101) and not besar(100):
  print>>"besar"
print>>hitung()
print>>hitung()
n.int = 0
for i in range(1000):
  n += kali(i, 3)
print>>n
// hasil teksnya null
def kosong.str(n.int):
  asm>>"link.asm"
nama = kosong(-1)
print>>nama
nama = kosong(0)
print>>nama.size
