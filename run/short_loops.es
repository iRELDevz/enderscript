declare.h = int
declare.p = int
dari.int[200] = 0
ke.int[200] = 0
kecil.bool[200] = false
pecah.float[200] = 0.0
bulat.int[200] = 0

def bersih(ke, kecil, pecah, bulat):
  for i in range(200):
    ke[i] = -1
    kecil[i] = false
    pecah[i] = 0.5
    bulat[i] = 7

//n putaran, mulai dari a, disimpan geser d
def salin(dari, ke, a, n, d):
  for i in range(n):
    ke[i + d] = dari[i + a]

def isi(kecil, bulat, a, n):
  i.int = a
  while i < a + n:
    kecil[i] = true
    bulat[i] = i * 3 - 1
    i += 1
  return i

def pecahan(pecah, bulat, a, n):
  for i in range(a, a + n - 1):
    pecah[i] = float(bulat[i]) * 0.5

//yang disimpan juga dibaca: harus tetap urut satu-satu
def geser(ke, a, n):
  for i in range(a, a + n - 1):
    ke[i + 1] = ke[i] + 1

def mundur(dari, ke, a, n):
  for i in range(a + n - 1, a, -1):
    ke[i] = dari[i] - i

def hitung(ke, kecil, pecah, bulat, h):
  for i in range(200):
    h = h * 31 + ke[i]
    if kecil[i]:
      h += 5
    h = h * 7 + bulat[i] + int(pecah[i] * 4.0)
  return h

for i in range(200):
  dari[i] = i * i - 90 * i
for n in range(0, 70):
  bersih(ke, kecil, pecah, bulat)
  salin(dari, ke, n % 5, n, n % 3)
  p = p + isi(kecil, bulat, n % 7 + 1, n)
  pecahan(pecah, bulat, n % 4 + 1, n)
  h = hitung(ke, kecil, pecah, bulat, h)
  geser(ke, n % 6 + 1, n)
  h = hitung(ke, kecil, pecah, bulat, h)
  mundur(dari, ke, n % 9 + 1, n)
  h = hitung(ke, kecil, pecah, bulat, h)
  if n % 10 is 0:
    print>>{n} " " {p} " " {h}
