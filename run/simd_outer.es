// matrix multiplication: the outer loop runs in 4 lanes, sharing the inner loop
// 行列積: 外側ループを 4 レーンで実行し、内側ループを一緒に進める
// kali matriks: loop luarnya yang dijalanin 4 lajur, loop dalamnya bareng
a.int[1600] =
b.int[1600] =
c.int[1600] =
s.int = 0
i.int = 0
j.int = 0
k.int = 0
for i in range(1600):
  a[i] = i * 37 % 211 - 100
  b[i] = i * 53 % 197
for i in range(40):
  for j in range(40):
    s = 0
    for k in range(40):
      s = s + a[(i - 1) * 40 + k] * b[(k - 1) * 40 + j]
    c[(i - 1) * 40 + j] = s
s = 0
for i in range(1600):
  s = s * 31 + c[i]
print>>{s}" "{c[1]}" "{c[777]}" "{c[1600]}
// loop dalam dengan jumlah putaran dari loop luar yang lain
for i in range(35):
  for j in range(37):
    s = j
    for k in range(i):
      s = s + a[k] * b[(k - 1) * 40 + j]
    c[(i - 1) * 40 + j] = s
s = 0
for i in range(1600):
  s = s * 31 + c[i]
print>>{s}" "{c[37]}" "{c[38]}
