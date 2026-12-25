kecil.int[5400] = 0
lebar.int[5400] = 0
ujung.int[5400] = 0
hasil.int[5400] = 0
for u in range(5400):
  kecil[u] = u * 7 % 200 - 100
  lebar[u] = u * 1103515245
  ujung[u] = u * 32771 % 65536 - 32768

def cek(m):
  v.int = 0
  for u in range(m.len):
    v = v * 31 + m[u]
  print>>v

// perkalian matriks yang y-nya dibungkus dulu: lebar angka campur, ujung 16 bit, k ganjil, sisa kolom
def kali(x, y, z, a, b, n):
  j.int = 0
  k.int = 0
  h.int = 0
  for i in range(a):
    for j in range(b):
      h = 0
      for k in range(n):
        h += x[(i - 1) * n + k] * y[(k - 1) * b + j]
      z[(i - 1) * b + j] = h

kali(kecil, ujung, hasil, 9, 72, 64)
cek(hasil)
kali(lebar, kecil, hasil, 9, 41, 65)
cek(hasil)
kali(ujung, lebar, hasil, 12, 40, 33)
cek(hasil)
kali(ujung, ujung, hasil, 17, 67, 40)
cek(hasil)
// hasilnya nimpa y yang lagi dibaca
kali(kecil, ujung, ujung, 9, 40, 48)
cek(ujung)

// dua loop kolom di satu baris, x-nya berubah di tengah
def dua(x, y, z):
  j.int = 0
  k.int = 0
  h.int = 0
  for i in range(8):
    for j in range(32):
      h = 5
      for k in range(40):
        h += x[(i - 1) * 40 + k] * y[(k - 1) * 32 + j]
      z[(i - 1) * 32 + j] = h
    x[(i - 1) * 40 + 3] = 99999
    for j in range(32):
      h = 0
      for k in range(40):
        h += x[(i - 1) * 40 + k] * y[(k - 1) * 32 + j]
      z[(i - 1) * 32 + j] = z[(i - 1) * 32 + j] + h
dua(lebar, kecil, hasil)
cek(hasil)

// y-nya berubah tiap baris
def geser(x, y, z):
  j.int = 0
  k.int = 0
  h.int = 0
  for i in range(16):
    y[i * 3] = i * 9
    for j in range(65):
      h = 0
      for k in range(7):
        h += x[(i - 1) * 7 + k] * y[j + k]
      z[(i - 1) * 65 + j] = h
geser(ujung, kecil, hasil)
cek(hasil)

// y-nya gede: loop baris sama kolom ditukar. dua loop kolom, baris x-nya beda
besar.int[23000] = 0
lebar2.int[23000] = 0
satu.int[1700] = 0
lain.int[1700] = 0
for u in range(23000):
  besar[u] = u * 40503 % 65536 - 32768
  lebar2[u] = u * 1103515245
def silang(x, y, z, w):
  j.int = 0
  k.int = 0
  h.int = 0
  for i in range(16):
    for j in range(104):
      h = 0
      for k in range(220):
        h += x[(i - 1) * 220 + k] * y[(k - 1) * 104 + j]
      z[(i - 1) * 104 + j] = h
    for j in range(104):
      h = i
      for k in range(220):
        h += x[i * 220 + k] * y[(k - 1) * 104 + j]
      w[(i - 1) * 104 + j] = h
silang(lebar, besar, satu, lain)
cek(satu)
cek(lain)
silang(besar, lebar2, satu, lain)
cek(satu)
cek(lain)

p.float[5400] = 0.0
q.float[5400] = 0.0
r.float[5400] = 0.0
for u in range(5400):
  p[u] = float(u * 37 % 1000) / 7.0
  q[u] = float(u * 11 % 997) / 3.0 - 50.0

def cekf(m):
  v.float = 0.0
  for u in range(m.len):
    v = v + m[u] * float(u % 7 + 1)
  print>>v

// pecahan: loop baris sama kolomnya ditukar
def kalif(x, y, z, a, b, n):
  j.int = 0
  k.int = 0
  h.float = 0.0
  for i in range(a):
    for j in range(b):
      h = 0.0
      for k in range(n):
        h += x[(i - 1) * n + k] * y[(k - 1) * b + j]
      z[(i - 1) * b + j] = h

// jarak kuadrat paling kecil
def jarak(x, y, z, a, b, n):
  j.int = 0
  k.int = 0
  h.float = 0.0
  d.float = 0.0
  for i in range(a):
    for j in range(b):
      h = 1000000000.0
      for k in range(n):
        d = x[(i - 1) * n + k] - y[(k - 1) * b + j]
        if d * d < h:
          h = d * d
      z[(i - 1) * b + j] = h

kalif(p, q, r, 20, 75, 70)
cekf(r)
jarak(q, p, r, 17, 72, 72)
cekf(r)
// barisnya saling nimpa, jadi urutannya ga boleh ditukar
def tumpuk(x, y, z):
  j.int = 0
  k.int = 0
  h.float = 0.0
  for i in range(20):
    for j in range(72):
      h = 0.0
      for k in range(72):
        h += x[(i - 1) * 72 + k] * y[(k - 1) * 72 + j]
      z[(i - 1) * 8 + j] = h
tumpuk(p, q, r)
cekf(r)
kalif(p, r, r, 18, 73, 72)
cekf(r)
