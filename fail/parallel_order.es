// two rounds both fail: the earlier one must be reported, even if the later one finishes sooner
// 2 つの周回がどちらも失敗: 後の周回が先に終わっても、報告するのは先の周回
// dua putaran salah semua: yang dilaporin harus yang duluan, walaupun yang belakang kelar lebih cepet
a.int[5000] = 1
i.int = 0
k.int = 0
x.int = 0
s.int = 0
for i in range(5000):
  a[i] = i % 13 + 1
a[2900] = 0
a[3000] = 6000
a[3001] = 0
print>>"mulai"
for i in range(5000):
  x = i
  for k in range(3000 - i / 2):
    x = (x * 13 + k) % 1009
  if i > 2950:
    x = a[a[i]]
  s = s + x / a[i]
print>>s
