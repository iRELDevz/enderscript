// an item read for the next round while the biggest one is being kept
// 次の回のために先に読んだ要素と、最大値の記録
// elemen yang dibaca buat putaran berikutnya, sambil nyatet yang paling gede
b.int[4] = 0
j.int = 0
k.int = 1
n.int = 2
v.int = 0
w.int = 0
for i in range(1, 4):
  b[i] = i * 65 % 1000
  j = 1
  while n >= j:
    if j < 2 and b[j + 1] >= b[j]:
      j += 1
    w = b[j]
    b[j] = w
    if b[j] > v:
      v = b[j]
      k = j
    w = b[k]
    j += 1
print>>{j}" "{k}" "{v}" "{w}
