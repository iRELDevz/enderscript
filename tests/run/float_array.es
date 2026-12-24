i.int = 0
j.int = 0
k.int = 0
s.float = 0
nilai.float[5] = 7.5
suhu.float[7] = 1.25.all
awal.float = 0.5
sama.float[9] = awal.all
a.float[16] = 0
b.float[16] = 0
c.float[16] = 0
bulat.int[5] = 3.all
for i in range(5):
  print>>{nilai[i]}" "{suhu[i]}" "{sama[i]}
nilai[2] = 3
nilai[3] = nilai[1] / 2
nilai[4] += 0.1
nilai[4] += 0.2
nilai[5] -= bulat[1]
nilai[1] *= 2
s = 0
for i in range(5):
  s += nilai[i] * bulat[i]
  print>>nilai[i]
print>>s
// kali matriks 4 x 4
for i in range(16):
  a[i] = i * 0.5
  b[i] = 10 - i * 0.25
for i in range(4):
  for j in range(4):
    s = 0
    for k in range(4):
      s += a[(i - 1) * 4 + k] * b[(k - 1) * 4 + j]
    c[(i - 1) * 4 + j] = s
for i in range(16):
  print>>c[i]
// geser isi
for i in range(6):
  suhu[i + 1] = suhu[i] + 0.5
print>>suhu[7]
