i.int = 0
k.int = 0
r.int = 0
n.int = 0
s.int = 0
y.int = 0
last.int = 0
found.int = 0
p.bool = false
z.int[300] =
for i in range(300):
  z[i] = (i * 4699 + 69) % 3000
// ketemu di tengah
for i in range(300):
  if z[i] > 2990:
    break
print>>{i}" "{z[i]}
// ga ketemu
for i in range(300):
  if z[i] > 3000:
    break
print>>i
// di putaran pertama, sama pas di ujung
for i in range(300):
  if z[i] > 0:
    break
print>>i
for i in range(300):
  if i is 300:
    break
print>>i
// panjangnya baru ketauan pas jalan
n = input
for i in range(n):
  if z[i] % 1000 is 7:
    break
print>>{n}" "{i}
n = input
for i in range(n):
  if z[i] < 0:
    break
print>>{n}" "{i}
// yang dijumlah ga boleh kelewat
s = 0
for i in range(300):
  if i * i % 1009 is 5:
    break
  s = s + i % 6
print>>{i}" "{s}
// yang terakhir dicatat ikut putaran sebelumnya
last = 0 - 1
for i in range(300):
  if z[i] is 1500:
    break
  if z[i] % 7 is 0:
    last = i
print>>{i}" "{last}
// diisi dulu baru berenti
for i in range(300):
  y = z[i] - 16 / 1000
  if y >= 2900:
    found = i
    break
print>>{i}" "{y}" "{found}
// isinya ga dipake sama sekali
for r in range(3):
  for i in range(100):
    y = z[i] - 16 / 1000
    if y >= 1:
      break
// bilangan prima
s = 0
for i in range(2000):
  if i > 1:
    p = true
    for k in range(i):
      if k > 1:
        if k * k > i:
          break
        if i % k is 0:
          p = false
          break
    if p is true:
      s = s + 1
print>>s
