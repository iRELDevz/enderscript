// an element value that the next round reads: the first one still comes from the array, even when the loop is split into threes
// 次の周回が読む要素の値: ループを 3 つずつに分割しても、最初の値は配列から読む
// isi elemen yang dibaca putaran berikutnya: yang pertama tetep dari array, biarpun loopnya dipecah per tiga
a.int[600] = 0
s.int = 0
i.int = 0
n.int = 1
for q in range(600):
  a[q] = (q * 37 + 11) % 101 - 33
n = a[3] + 13
for o in range(4):
  for i in range(n):
    a[i + 2] = i % 3
    s = s - a[i + 1]
  print>>s
n = a[590] + 50
for o in range(4):
  for i in range(n):
    a[i + 2] = i % 3
    s = s - a[i + 1]
  print>>s
print>>n
