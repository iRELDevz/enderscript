// an out-of-bounds access is still reported at the right round and line, even while the array is only marked as reversed
// 配列が反転済みと記録されているだけの間も、範囲外アクセスを正しい周回と行で検出する
// yang di luar array tetep ketauan di putaran sama baris yang bener, biarpun arraynya lagi dicatet kebalik
a.int[300] = 0
i.int = 0
k.int = 0
t.int = 0
s.int = 0
for i in range(300):
  a[i] = i * 3
for k in range(100):
  for i in range(150):
    t = a[i]
    a[i] = a[301 - i]
    a[301 - i] = t
  s = s + a[k + 1]
  print>>{k} " " {s}
  a[k * 100] = s
print>>s
