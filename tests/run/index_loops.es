i.int = 0
j.int = 0
k.int = 0
n.int = 0
s.int = 0
t.int = 0
a.int[500] =
b.int[500] =
n = input
for i in range(500):
  a[i] = i * 7919 % 10007
// naik, turun, dua ujung
i = 1
loops(n):
  b[i] = a[i] + 5
  i = i + 1
print>>{i}" "{b[1]}" "{b[n]}" "{b[n + 1]}
j = n
for i in range(n):
  b[i] = b[i] + a[j]
  j = j - 1
print>>{i}" "{j}" "{b[1]}" "{b[n]}
i = 1
j = n
loops(500):
  if i >= j:
    break
  t = a[i]
  a[i] = a[j]
  a[j] = t
  i = i + 1
  j = j - 1
print>>{i}" "{j}" "{a[1]}" "{a[2]}" "{a[n]}
// jumlah putarannya dari kondisinya
i = 3
s = 0
loops(1000):
  if i > n:
    break
  s = s * 31 + a[i]
  i = i + 1
print>>{i}" "{s}
i = 1
loops(1000):
  if i * 2 <= n:
    b[i] = a[i * 2]
    i = i + 1
print>>{i}" "{b[1]}" "{b[i - 1]}
i = 2147483640
s = 0
loops(100):
  if i < 0:
    break
  s = s + 1
  i = i + 1
print>>{i}" "{s}
for i in range(n):
  if i is 77:
    break
  b[i] = i
print>>{i}" "{b[76]}" "{b[77]}
for i in range(n):
  if i > n:
    break
  b[i] = i * 3
print>>{i}" "{b[n]}
i = 5
loops(n):
  if i < 5:
    break
  s = s + b[i]
  i = i + 1
  if i is 200:
    break
print>>{i}" "{s}
// geser, cari, palindrom
j = n
loops(500):
  if j < 2:
    break
  a[j] = a[j - 1]
  j = j - 1
a[1] = 4242
print>>{j}" "{a[1]}" "{a[2]}" "{a[n]}
i = 1
loops(500):
  if a[i] is 5831:
    break
  i = i + 1
print>>{i}
for i in range(500):
  b[i] = 7
b[133] = 8
i = 1
j = 500
loops(250):
  if b[i] isnot b[j]:
    break
  i = i + 1
  j = j - 1
print>>{i}" "{j}
b[368] = 8
i = 1
j = 500
loops(250):
  if b[i] isnot b[j]:
    break
  i = i + 1
  j = j - 1
print>>{i}" "{j}
// yang naiknya ga tentu
i = 1
s = 0
loops(400):
  if i > n:
    break
  if a[i] % 2 is 0:
    i = i + 1
  s = s + a[i]
  i = i + 1
print>>{i}" "{s}
