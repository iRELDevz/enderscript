// swapping items where the second place depends on the first item (RC4 and small boxes)
// 2番目の位置が1番目の値で決まる要素の交換 (RC4 と小さな箱)
// tuker elemen yang tempat keduanya tergantung isi yang pertama (RC4 sama kotak kecil)
i.int = 0
j.int = 0
k.int = 0
t.int = 0
h.int = 0
s.int[256] = 0
kecil.int[4] = 0
besar.int[9] = 0
for k in range(0, 255):
  s[k + 1] = k
j = 0
for k in range(0, 255):
  j = (j + s[k + 1] + k * 7) & 255
  t = s[k + 1]
  s[k + 1] = s[j + 1]
  s[j + 1] = t
j = 0
for k in range(1, 5000):
  i = (i + 1) & 255
  j = (j + s[i + 1]) & 255
  t = s[i + 1]
  s[i + 1] = s[j + 1]
  s[j + 1] = t
  h = h * 31 + s[((s[i + 1] + t) & 255) + 1]
print>>{h}" "{i}" "{j}
// four items, so both places are often the same
for k in range(0, 3):
  kecil[k + 1] = k * 3 & 3
i = 0
j = 0
h = 0
for k in range(1, 1000):
  i = (i + 1) & 3
  j = (j + kecil[i + 1] + k) & 3
  t = kecil[i + 1]
  kecil[i + 1] = kecil[j + 1]
  kecil[j + 1] = t
  h = h * 31 + kecil[((kecil[i + 1] + t) & 3) + 1]
print>>{h}" "{kecil[1]}{kecil[2]}{kecil[3]}{kecil[4]}
// the value that is written changes too, one place apart
for k in range(1, 9):
  besar[k] = k * k & 7
i = 3
j = 1
h = 0
for k in range(1, 700):
  i = (i * 5 + 1) & 7
  j = (j ^ besar[i + 1]) & 7
  besar[j + 2] = besar[i + 1] + 1 & 7
  h = h * 7 + besar[j + 1]
print>>{h}" "{i}" "{j}
// one round only
i = 0
j = 2
for k in range(1, 1):
  i = (i + 1) & 3
  j = (j + kecil[i + 1]) & 3
  t = kecil[i + 1]
  kecil[i + 1] = kecil[j + 1]
  kecil[j + 1] = t
print>>{kecil[1]}{kecil[2]}{kecil[3]}{kecil[4]}" "{i}" "{j}
