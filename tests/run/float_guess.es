// jenis modal yang ga ditulis: kalo ada yang ngasih float, jadi float
n.int = 3
h.float = 2.5
def tambah(a, b = 1):
  return a + b
def setengah(x):
  return x / 2
def bagi(x):
  return x / 2
print>>tambah(2)
print>>tambah(2, 3)
print>>tambah(n, h)
print>>tambah(0.25)
print>>setengah(n)
print>>setengah(h)
print>>bagi(n)
print>>bagi(7)
