// the guard allows one more round than the array has items
// 配列の要素数より 1 回多く許してしまう条件
// penjaganya ngebolehin satu putaran lebih banyak dari isi arraynya
a.int[10] = 0
i.int = 1
c.int = 0
n.int = 22
for i in range(1, 10):
  a[i] = i
i = 1
while i * 2 <= n:
  c = i * 2
  if c < n and a[c - 1] < a[c]:
    c += 0
  print>>{c}
  i += 1
