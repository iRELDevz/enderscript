// outer loops that only add: the total is computed first, so one pass over the array is enough
// 加算だけの外側ループ: 先に合計量を計算し、配列の走査は 1 回で済ませる
// loop luar yang cuma nambahin: jumlahnya dihitung dulu, array-nya cukup dilewatin sekali
n.int = input
declare.i = int
declare.r = int
a.int[1000] = 0
b.int[1000] = 0
def cetak():
  s.int = 0
  for i in range(1000):
    s = s * 31 + a[i] + b[i] * 7
  print>>{s}" "{a[1]}" "{a[4]}" "{a[1000]}" "{b[1]}" "{b[1000]}
r = 0
while r < n:
  i = 1
  while i <= 1000:
    a[i] += r
    i += 3
  r += 1
cetak()
print>>{r}" "{i}
for r in range(n):
  for i in range(1000):
    a[i] = a[i] + r * i - 5
    b[i] -= 3
cetak()
// sama sekali ga jalan: array-nya, i, sama r tetep yang lama
while r < 0:
  i = 1
  while i <= 1000:
    a[i] += r
    i += 1
  r += 1
loops(n - 500):
  for i in range(1000):
    a[i] += 9
cetak()
print>>{r}" "{i}
// yang ini ga boleh digabung: isinya kebaca lagi, dikali, atau tergantung isi barunya
loops(9):
  for i in range(999):
    a[i] += a[i + 1]
cetak()
loops(9):
  for i in range(1000):
    a[i] = a[i] * 3 + i
cetak()
loops(9):
  for i in range(1000):
    if a[i] > 100:
      a[i] -= 77
    b[i] += a[i] % 10
cetak()
for r in range(9):
  for i in range(1000 / r):
    a[i] += r
    b[i] += 1
cetak()
for r in range(9):
  for i in range(900):
    a[i + r] += i
    b[r] += i
cetak()
declare.s = int
for r in range(50):
  for i in range(1000):
    a[i] += r
  s = s * 7 + a[r]
print>>{s}
cetak()
def isi(putaran, tambah):
  t.int = 0
  i.int = 0
  while t < putaran:
    for i in range(1000):
      a[i] += tambah
      b[i] += t
    t += 1
  return t
print>>{isi(n, 3)}" "{isi(0, 3)}" "{isi(2, 2147483647)}
cetak()
