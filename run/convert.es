print>>int(2.7)
print>>int(-2.7)
print>>int(0.9999999)
harga.float = 12.75
print>>int(harga)
print>>int(harga * 100)
print>>int(-harga)
besar.float = 1e10
print>>int(besar)
print>>int(-besar)
print>>int(besar * 1e300 * 1e300)
print>>int(besar * 1e300 * 1e300 - besar * 1e300 * 1e300)
print>>int(2147483647.9)
print>>int(-2147483648.9)
umur.int = 7
print>>umur / 2
print>>float(umur) / 2
print>>float(3)
print>>int(umur) + float(harga)
x.float = 0.5
total.int = 0
for i in range(1000):
  total += int(x)
  x += 0.25
print>>total
nilai.float[3] = 1.5, 2.5, -3.5
total = 0
for i in range(3):
  total += int(nilai[i] * 2)
print>>total

def bulat(a.float):
  return int(a + 0.5)
print>>bulat(2.5)
print>>bulat(2.4)
