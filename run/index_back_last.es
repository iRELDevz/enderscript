// an index that runs backwards, with its value still used after the loop
// 逆向きに進む index で、ループ後もその値を使う
// index yang jalan mundur, nilainya masih dipake sesudah loopnya
a.int[1000] = 0
b.int[1000] = 0
declare.i = int
declare.j = int
declare.k = int
declare.s = int
declare.n = int
n = input
for j in range(1000):
  b[j] = j * 43 % 1000 + 1
for j in range(996):
  k = 1000 - j
  a[k] = a[k] + b[k]
print>>{k}" "{j}
for i in range(999, 4, -1):
  a[i - 1] += b[i]
print>>{i}
for i in range(n, 3, -1):
  a[i] += a[i]
  s += b[i]
print>>{i}" "{s}
// yang barusan ditulis langsung dibaca lagi
for i in range(999, 1, -1):
  a[i] = a[i] + a[i + 1]
print>>{a[1]}" "{a[500]}" "{i}
for i in range(n - 1, 2, -1):
  a[i] = a[i + 1] * 3 - b[i]
print>>{a[2]}" "{a[3]}" "{i}
for i in range(n - 1, 1, -2):
  a[i] = a[i + 2 - 1] + a[i]
print>>{a[1]}" "{a[2]}" "{i}
// dijumlahin, lompat-lompat atau lewat array lain
s = 0
for i in range(1, 999, 2):
  s += a[i]
print>>{s}" "{i}
for i in range(1000, 1, -3):
  s += a[b[i]]
print>>{s}" "{i}
for i in range(1, n, 7):
  s += a[i]
  s += b[i]
print>>{s}" "{i}
