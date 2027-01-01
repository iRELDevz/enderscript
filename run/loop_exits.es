n.int = input
m.int = input
low.int = input
high.int = input
a.int = 0
b.int = 0
c.int = 0
r.int = 0
s.int = 0
k.int[50] = 0
// dua jalan keluar, siapa duluan
for t in range(6):
  a = n + t * 40 - 690
  r = 0
  loops(5000):
    if a is 100:
      r = 1
      break
    if a is 150:
      r = 2
      break
    a = a - 1
  print>>{a}" "{r}
// langkah tiga sama tujuh: bisa kelompatan, bisa pas
for t in range(6):
  a = m + t
  b = 0
  r = 0
  loops(3000):
    if a is 900:
      r = 1
      break
    if b > 6000:
      r = 2
      break
    a = a + 3
    b = b + 7
  print>>{a}" "{b}" "{r}
// langkah genap: yang ganjil ga pernah kena
for t in range(4):
  a = m + t
  r = 0
  loops(4000):
    if a is 0:
      r = 1
      break
    if a < (0 - 5000):
      r = 2
      break
    a = a - 6
  print>>{a}" "{r}
// lewat ujung int
a = high
r = 0
loops(100):
  if a is low + 5:
    r = 1
    break
  if a is 7:
    r = 2
    break
  a = a + 1
print>>{a}" "{r}
a = low + 9
b = high
r = 0
loops(100):
  if a > 0:
    r = 1
    break
  if b < 0:
    r = 2
    break
  a = a - 4
  b = b + 0
print>>{a}" "{b}" "{r}
// ikut dijumlah, sama nilai putaran sebelumnya
for t in range(3):
  a = n + t
  s = 0
  c = 77
  r = 0
  loops(4000):
    if a <= 0:
      r = 1
      break
    if a is 500:
      r = 2
      break
    s = s + a
    c = a * 2
    a = a - 1
  print>>{a}" "{s}" "{c}" "{r}
// or, else, sama efek di jalan keluarnya
for t in range(2):
  a = n * t - 768
  loops(5000):
    if a is 3 or a is 20:
      print>>"kecil "{a}
      break
    elif a > 4000:
      print>>"besar "{a}
      break
    else:
      a = a + 11
  print>>a
// jalan keluarnya baca array: ga boleh dilompatin
for t in range(50):
  k[t] = t * 3 % 50
a = 1
r = 0
loops(60):
  if k[a] is 38:
    r = 1
    break
  if a is 50:
    r = 2
    break
  a = a + 1
print>>{a}" "{r}
// dari angka pasti
for i in range(100000):
  if i is n:
    r = i * 2
    break
  if i > 60000:
    break
print>>{i}" "{r}
// kebukti cuma beberapa putaran
s = 0
for t in range(200):
  a = t % 15
  b = t % 4
  loops(3000):
    if a > 13:
      r = 1
      break
    if b > 8:
      r = 2
      break
    a = a + 7
    b = b + 3
  s = s * 3 + a * 5 + b + r
print>>s
