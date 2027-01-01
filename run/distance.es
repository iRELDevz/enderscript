// two accesses to the same array whose distance is only known at run time. if they are too close, simd is not allowed
// 同じ配列への 2 つのアクセスで、間隔は実行時に初めて分かる。近すぎる場合は simd 禁止
// dua akses ke array yang sama, jaraknya baru ketauan pas jalan. yang kedeketan ga boleh simd
i.int = 0
d.int = 0
e.int = 0
s.int = 0
t.int = 0
a.int[400] =
b.int[400] =
for d in range(41):
  e = 20 - d
  for i in range(400):
    a[i] = i * 37 % 1009
    b[i] = i * 11 % 250
  // baca di belakang, simpan di depan (atau sebaliknya kalo e negatif)
  for i in range(300):
    a[i + 50 + e] = a[i + 50] + i
  for i in range(300):
    b[i + 50] = (b[i + 50] + b[i + 50 + e]) % 250
  // turun
  for i in range(300):
    a[371 - i + e] = a[371 - i] * 3 + b[i]
  // simpan dulu baru baca
  s = 0
  for i in range(300):
    b[i + 40 + e] = i % 200
    s = s + b[i + 40]
  t = 0
  for i in range(400):
    t = t * 31 + a[i] + b[i]
  print>>{e}" "{s}" "{t}
