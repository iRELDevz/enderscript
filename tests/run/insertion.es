i.int = 0
j.int = 0
k.int = 0
v.int = 0
n.int = 0
s.int = 0
a.int[300] =
b.int[300] =
c.int[300] =
n = input
// insertion sort: nyari sambil geser
for i in range(300):
  a[i] = i * 7919 % 1009
for i in range(299):
  v = a[i + 1]
  j = i
  loops(300):
    if j < 1:
      break
    if a[j] <= v:
      break
    a[j + 1] = a[j]
    j = j - 1
  a[j + 1] = v
for i in range(300):
  s = s * 31 + a[i]
print>>{s}" "{a[1]}" "{a[150]}" "{a[300]}
// yang isinya muat satu byte, jumlahnya dari input, urutannya dibalik
for i in range(300):
  b[i] = i * 37 % 101
for i in range(n - 1):
  v = b[i + 1]
  j = i
  loops(300):
    if j < 1:
      break
    if b[j] >= v:
      break
    b[j + 1] = b[j]
    j = j - 1
  b[j + 1] = v
s = 0
for i in range(300):
  s = s * 31 + b[i]
print>>{s}" "{b[1]}" "{b[n]}" "{b[300]}
// nyalin sampai ketemu, berentinya di mana-mana
for k in range(70):
  for i in range(300):
    c[i] = 0
  a[k * 4] = 5000 + k
  for i in range(300):
    if a[i] is 5000 + k:
      break
    c[i] = a[i] + k
    b[i] = i
  s = s * 31 + i
  for j in range(300):
    s = s * 7 + c[j]
print>>{s}" "{i}" "{b[279]}" "{b[280]}
// sisip di depan
for k in range(40):
  j = 200
  loops(300):
    if j < k:
      break
    a[j + 1] = a[j]
    j = j - 1
    if j is 0:
      break
  a[j + 1] = k
  s = s * 31 + a[200] + j
print>>{s}" "{a[1]}" "{a[40]}" "{a[201]}
