// while: repeats as long as the condition is true
// while: 条件が真の間繰り返す
// while: diulang selama kondisinya bener
declare.air = int
air = 0
while air < 100:
   air = air + 30
   print>>"isi gelas : " {air}

// dari awal udah salah: ga jalan sama sekali
while air < 100:
  print>>"ga boleh keluar"

// break sama continue
declare.i = int
declare.total = int
while i < 20:
  i += 1
  if i % 3 == 0:
    continue
  if i > 16:
    break
  total += i
print>>{i}" "{total}

// while true berentinya pakai break
declare.x = int
x = 27
declare.langkah = int
while true:
  if x == 1:
    break
  if x % 2 == 0:
    x = x / 2
  else:
    x = x * 3 + 1
  langkah += 1
print>>{langkah}

// di ujung badannya
i = 0
while true:
  i += 7
  if i >= 50:
    break
print>>{i}
while i < 60:
  i += 1
print>>{i}

// bersarang, yang dalam sering ga jalan
declare.j = int
declare.n = int
i = 0
while i < 6:
  j = 0
  while j < i and n < 9:
    n += 1
    if n == 7:
      break
    j += 1
  print>>{i}" "{j}" "{n}
  i += 1

// kondisi teks sama bool
nama.str = "a"
jalan.bool = true
while jalan is true:
  if nama is "b":
    jalan = false
  nama = "b"
  print>>{nama}" "{jalan}
nama = "x"
while nama isnot "y":
  nama = "y"
print>>{nama}

// and, or, sama yang panjang
i = 0
j = 40
while i < 30 and j > 3 or i is 12:
  i += 4
  j -= 9
print>>{i}" "{j}
i = 1
while i isnot 3 and i isnot 5 and i isnot 8 and i isnot 13 and i < 100:
  i = i * 2 + 5
print>>{i}

// di dalam for sama loops, terus sebaliknya
total = 0
for b in range(5):
  i = b
  while i < 10:
    i += b
    total += i
  loops(2):
    total += 1
print>>{total}
i = 0
while i < 4:
  i += 1
  for b in range(i):
    if b is 3:
      break
    total += b
print>>{i}" "{total}
