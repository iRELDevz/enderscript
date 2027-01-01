// conditions grouped with parentheses
// 括弧でまとめた条件
// kondisi yang dikelompokin pake kurung
a.int = 1
b.int = 2
c.bool = true
salah.bool = false
f.float = 1.5
u.uint = 4294967290
s.str = "aku"
if (a is 1 or b is 3) and b is 2:
  print>>"1"
if a is 1 or (b is 3 and b is 2):
  print>>"2"
if a is 2 and b is 3 or c:
  print>>"3"
if a is 2 and (b is 3 or c):
  print>>"ga boleh"
if (a is 2 or b is 2) and (salah or c) and (s is "aku" or s is null):
  print>>"4"

// kurung hitungan tetep kurung hitungan
if (a + b) * 2 is 6 and (a + 1) * (b + 1) > 5 and (c):
  print>>"5"
if ((a + b) is 3) and ((((b - a)))) is 1:
  print>>"6"
if c or (a + 1) * 2 is 3 or (b) is 1:
  print>>"7"

// not di depan kurung ngebalik semuanya
if not (a is 1 or b is 3):
  print>>"ga boleh"
else:
  print>>"8"
if not (a is 2 or b is 3) and not (a is 1 and salah):
  print>>"9"
if not (not (a is 1)) and not not (b is 2):
  print>>"10"
if not (a > 1 or b <= 1) and not (u < 5) and not (s is "kamu"):
  print>>"11"
elif (a is 1):
  print>>"ga boleh"

// bentuk singkat, yang bool berdiri sendiri
if (a or b is 2) and (a and b isnot 3):
  print>>"12"
if not (salah or a is 2) and not (c and a or b is 7):
  print>>"13"
if a is 2 and (salah or b is 2) or (c and a or b is 1):
  print>>"14"
if c and (salah or not (a is 2 and c)):
  print>>"15"

// nan bukan lebih kecil, bukan lebih besar
w.float = 1e308
w = w * 10.0
w = w - w
if not (w < 1.0 or w > 1.0) and not (w is w):
  print>>"16"
if not (f < 1.0 or f >= 2.0) and (f is 1.5 or w >= 0.0):
  print>>"17"

// yang ga perlu dicek ga dijalanin
n.int = 0
def cek(x.int, hasil.bool):
  n = n * 10 + x
  return hasil
if (cek(1, true) or cek(2, true)) and (cek(3, false) or cek(4, true)):
  print>>"18 "{n}
n = 0
if not (cek(1, false) or cek(2, false) and cek(3, true)) and (cek(4, true)):
  print>>"19 "{n}
n = 0
if (cek(1, true) and (cek(2, false) or cek(3, false))) or cek(4, false) and (cek(5, true) or cek(6, true)):
  print>>"ga boleh"
print>>{n}

// while, sama loop yang isinya array
while (a < 10 and b < 20) or a < 5:
  a += 1
  b += 3
print>>{a}" "{b}
while not (a is 0 or b is 0):
  a -= 1
print>>{a}
x.int[1000] = 0
g.bool[1000] = false
jumlah.int = 0
banyak.int = 0
for i in range(1, 1000):
  x[i] = i * 37 % 101
  if (i % 3 is 0 or i % 5 is 0) and not (i % 2 is 0):
    g[i] = true
for i in range(1, 1000):
  if (x[i] < 20 or x[i] > 80) and x[i] isnot 90:
    jumlah += x[i]
  if g[i] and (x[i] > 50 or i < 100) or not (i < 900 or g[i]):
    banyak += 1
print>>{jumlah}" "{banyak}
for i in range(1, 1000):
  if not (x[i] isnot 77 or i < 500 and g[i]):
    print>>{i}
    break
