i.int = 0
j.int = 0
n.int = 0
s.float = 0
t.float = 1
x.float = 2
y.float = 0
// jumlah biasa
for i in range(10):
  s += 0.1
print>>s
// deret buat pi
s = 0
t = 1
for i in range(100000):
  s += t / (2 * i - 1)
  t = -t
print>>s * 4
// akar dua, cara newton
x = 2
y = 0
while x isnot y:
  y = x
  x = (x + 2 / x) / 2
  n += 1
  if n > 50:
    break
print>>x
// mundur, lompat, continue
s = 0
for i in range(10, 1, -3):
  if i is 7:
    continue
  s += i * 0.5
print>>s
// loop di dalam loop
s = 0
for i in range(50):
  t = i * 0.25
  for j in range(20):
    s += t * j
    if s > 5000:
      s -= 4999.5
print>>s
// yang paling gede sama paling kecil
x = -1000
y = 1000
for i in range(100):
  t = (i * 37 % 101) * 0.125 - 3
  if t > x:
    x = t
  if t < y:
    y = t
print>>{x}" "{y}
// berhenti dari pecahan
s = 1
n = 0
while s > 0.001:
  s = s / 2
  n += 1
print>>{n}" "{s}
// variabel yang ga kepake lagi abis loop
if n < 100:
  while s isnot 4.5 and i < 103:
    i += 1
    s = 1.5
print>>i
