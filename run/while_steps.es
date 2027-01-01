// the number of rounds can be computed up front: any step up or down, with the limit from input
// 周回数を事前に計算できるループ: 増減幅は任意で、上限は入力から受け取る
// jumlah putarannya bisa dihitung duluan: naik turunnya berapa aja, batasnya dari input
declare.n = int
declare.i = int
declare.s = int
declare.p = int
a.int[60] = 0
declare.k = int
loops(8):
  n = input
  i = 0
  s = 0
  while i < n:
    s += i
    i += 3
  print>>{n}" "{s}" "{i}
  i = n
  s = 0
  while i >= 7:
    s += i * i
    i -= 5
  print>>{s}" "{i}
  i = 0 - 9
  p = 0
  while i <= n:
    p += 1
    i += 12
  print>>{p}" "{i}
  // dua-duanya jalan
  i = 0
  k = n
  while i < k:
    i += 2
    k -= 5
  print>>{i}" "{k}
  // array, sebagian putarannya aja
  i = 2
  while i <= n and i <= 60:
    a[i] += n
    a[i - 1] -= i
    i += 4
  // index mundur
  i = 60
  while i > 0:
    a[i] = a[i] * 3 + i
    i -= 7
s = 0
for i in range(60):
  s = s * 7 + a[i]
print>>{s}
