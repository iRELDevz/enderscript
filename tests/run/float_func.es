i.int = 0
hasil.float = 0
nama.str = "kali"
def luas(r):
  return r * r * 3.14
def bagi(a, b):
  if b is 0:
    return 0
  return a / (b + 0.0)
def pangkat(x.float, n.int):
  if n is 0:
    return 1.0
  return x * pangkat(x, n - 1)
def harga(dasar.float, pajak = 0.1):
  dasar = dasar + dasar * pajak
  return dasar
def akar(x.float):
  t.float = x
  k.int = 0
  for k in range(30):
    t = (t + x / t) / 2
  return t
def turun(n):
  if n < 1:
    return n
  return turun(n - 0.5) + n
def tulis(x.float, teks.str):
  print>>{teks}": "{x}
def f.float():
  return 3
def bulat(x.float):
  if x > 2:
    return 1
  return 0
print>>luas(2)
print>>luas(2.5)
print>>bagi(5, 0)
print>>bagi(5, 4)
print>>pangkat(1.5, 10)
print>>harga(100)
print>>harga(100, 0.25)
print>>akar(2)
print>>akar(144)
print>>turun(3)
tulis(7, nama)
tulis(hasil - 1.5, "min")
print>>f()
print>>bulat(2.5) + bulat(1.5)
hasil = 0
for i in range(20):
  hasil += akar(i) * luas(0.5) - harga(i)
print>>hasil
