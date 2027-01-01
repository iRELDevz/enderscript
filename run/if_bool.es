// a bool can be used directly as a condition, and not is its opposite
// bool はそのまま条件にでき、not はその否定
// bool boleh langsung jadi kondisi, not itu kebalikannya
declare.menang = bool
declare.n = int
menang = true
if menang:
  print>>"menang"
if not menang:
  print>>"ga boleh keluar"
menang = false
if menang:
  print>>"ga boleh keluar"
elif not menang:
  print>>"belum"
if not not menang:
  print>>"ga boleh keluar"
else:
  print>>"dua kali not"

// digabung sama and, or, dan perbandingan
n = 3
menang = true
if menang and n is 3:
  print>>"1"
if n is 3 and menang:
  print>>"2"
if not menang or n > 2:
  print>>"3"
if not n is 4:
  print>>"4"
if not n > 2 or not menang:
  print>>"ga boleh keluar"
// cara lama tetep sama artinya
declare.m = int
if m or n is 3:
  print>>"5"
if menang is true:
  print>>"6"
if menang isnot false and true:
  print>>"7"

// elemen array sama hasil fungsi
kotak.bool[4] = true, false, true, false
declare.i = int
declare.s = int
for i in range(4):
  if kotak[i]:
    s += i
  if not kotak[i]:
    s += 100
print>>{s}
def genap(x):
  if x % 2 is 0:
    return true
  return false
def dua(x):
  if not genap(x):
    return "ganjil"
  return "genap"
for i in range(3):
  if genap(i) and not kotak[i]:
    print>>{i}" "{dua(i)}

// while
declare.jalan = bool
declare.k = int
jalan = true
while jalan:
  k += 1
  if k is 5:
    jalan = false
print>>{k}
while not jalan:
  k -= 1
  if k < 2:
    jalan = true
print>>{k}
