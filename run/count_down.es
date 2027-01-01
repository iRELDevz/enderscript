// loops with an unused counter count down, plus stacks and queues whose bounds can be worked out automatically
// カウンタを使わないループは逆向きに数える。範囲を自動で導けるスタックとキューも対象
// loop yang counternya ga dipake dihitung mundur, tumpukan sama antrian yang batasnya ketauan sendiri
i.int = 0
j.int = 0
k.int = 0
n.int = 0
q.int = 0
s.int = 0
t.int = 0
h.int = 0
x.int = 12345
p.int = 0
a.int[257] =
b.int[500] =
c.int[500] =
n = input
for j in range(q):
  a[j + 1] = (-128)
for i in range(n - 3):
  for j in range(n - 3):
    s = s - (j - a[j]) * -1399599291
print>>{s}" "{i}" "{j}
s = 7
loops(n - 2):
  s = s * 1103 + 12345
loops(n):
  loops(5):
    s = s * 31 + 1
print>>s
// berapa langkah, langkah = counter - 1
for i in range(30):
  j = i
  k = 0
  loops(200):
    if j is 1:
      break
    if j % 2 is 0:
      j = j / 2
    else:
      j = j * 3 + 1
    k = k + 1
  s = s * 3 + k
print>>{s}" "{k}
// maksimum di jendela 20 angka
for i in range(500):
  x = (x * 1103 + 12345) % 1000003
  b[i] = x % 1000
h = 1
s = 0
for i in range(500):
  loops(500):
    if t < h:
      break
    if b[c[t]] > b[i]:
      break
    t = t - 1
  t = t + 1
  c[t] = i
  if c[h] <= i - 20:
    h = h + 1
  if i >= 20:
    s = s * 3 + b[c[h]]
print>>{s}" "{t}" "{h}
// nilai terbesar bareng tempatnya, ga bisa sejajar
k = 0
p = 0
for i in range(500):
  x = (x * 1103 + 12345) % 1000003
  if x > k:
    k = x
    p = i
print>>{k}" "{p}
