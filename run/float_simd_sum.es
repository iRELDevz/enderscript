declare.i = int
declare.j = int
declare.x = float
declare.y = float
s.float = 0
t.float = 0

// jumlahnya harus urut, biar sama persis sampai angka terakhir
for i in range(50):
  x = i
  for j in range(12):
    x = (x + i / x) * 0.5
  s = s + x
print>>s
print>>x

for i in range(21):
  x = i / 3.0 / 7.0 / 11.0
  y = (x + 1) / 13.0 / 17.0
  t = t - x + y
print>>t
print>>y
