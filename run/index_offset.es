// large numbers in an index: the sum is still inside the array, while the number itself is far outside
// index の中の大きな数: 合計は配列の範囲内だが、その数自体は範囲のはるか外
// angka gede di index: jumlahnya masih di dalem array, angkanya sendiri jauh di luar
a.int[5] = 11, 22, 33, 44, 55
x.int = 0
y.int = 0
w.int = 0
x = input
y = input
w = input
if x > 0:
  print>>a[x - 1000000000]
  a[x - 1000000000] = 9
if y > 0:
  print>>a[y - 600000000]
if y < 700000000 and y > 5:
  print>>{a[y - 600000001]}" "{a[y - 599999999]}
print>>{a[1]}" "{a[2]}" "{a[3]}

// index mundur yang jaraknya beda-beda, sama angka gede yang bukan index
b.int[256] =
s.int = 0
for i in range(w + 244):
  b[i] = i * 3 % 255 - 1
for i in range(w + 52):
  s = s - (2147483647 - i)
  b[i] = (b[257 - i] + b[i]) * (i % 256)
print>>{s}" "{b[1]}" "{b[64]}" "{b[65]}
for i in range(w + 200):
  if b[256 - i] > 100 or b[253 - i] * b[255 - i] > 5000:
    s = s + b[250 - i]
print>>s
