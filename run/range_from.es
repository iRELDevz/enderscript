// range(a, b): from a to b
// range(a, b): a から b まで
// range(a, b): dari a sampai b
declare.i = int
for i in range(3, 6):
  print>>{i}
print>>"terakhir "{i}
for i in range(-2, 2):
  print>>{i}
for i in range(7, 7):
  print>>"sekali "{i}
// kosong: ga jalan, i ga berubah
for i in range(6, 3):
  print>>"ga boleh keluar"
print>>{i}

// range(a, b, lompat)
for i in range(1, 9, 2):
  print>>{i}
for i in range(1, 10, 4):
  print>>{i}
for i in range(10, 1, -3):
  print>>{i}
for i in range(5, 1, 2):
  print>>"ga boleh keluar"
print>>{i}

// batasnya boleh hitungan, dan cuma dihitung sekali di awal
declare.a = int
declare.b = int
declare.c = int
a = 2
b = 11
c = 3
for i in range(a, b, c):
  a += 100
  b = 0
  c = 1
  print>>{i}
print>>{a}" "{b}" "{c}

// break, continue, sama ngubah i di dalam
for i in range(10, 20):
  if i is 12:
    continue
  if i is 15:
    break
  print>>{i}
for i in range(1, 9, 4):
  i = i * 10
  print>>{i}

// bersarang
declare.j = int
declare.s = int
for i in range(1, 30):
  for j in range(i, 30):
    if j % i is 0:
      s += 1
print>>{s}

// di ujung int
for i in range(2147483645, 2147483647):
  print>>{i}
for i in range(-2147483647, 2147483647, 2147483647):
  print>>{i}

// array
isi.int[100] = 0
for i in range(1, 100, 3):
  isi[i] = i
for i in range(99, 1, -1):
  isi[i] += isi[i + 1]
print>>{isi[1]}" "{isi[50]}" "{isi[98]}
s = 0
for i in range(20, 90):
  s += isi[i]
print>>{s}
def jumlah(dari, sampai):
  k.int = 0
  t.int = 0
  for k in range(dari, sampai):
    t += k * k
  return t
print>>{jumlah(5, 5)}" "{jumlah(-3, 100)}" "{jumlah(9, 2)}
