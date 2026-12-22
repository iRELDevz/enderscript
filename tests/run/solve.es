i.int = 0
j.int = 0
k.int = 0
a.int = 0
b.int = 0
n.int = 0
c.int = 0
s.int = 0
t.int = 0
// segitiga siku-siku
for i in range(120):
  for j in range(120):
    for k in range(120):
      if i * i + j * j is k * k:
        c = c + 1
print>>c
// yang dicari di pinggir: putaran pertama, terakhir, sama kelewat satu
a = input
for i in range(4):
  c = 0
  for k in range(900):
    if k * k is a:
      c = c + 1
  print>>{a}" "{c}
  a = input
// paling gede yang belum luber
c = 0
for k in range(46340):
  if k * k is a:
    c = c + k
print>>{a}" "{c}
// kelipatan, dibalik, ditambah angka
s = 0
t = 0
for i in range(60):
  for k in range(50):
    if k * 7 + 3 is i:
      s = s + 1
    if 0 - k is i - 40:
      t = t + i
print>>{s}" "{t}
// ga sama, sama yang punya else
s = 0
t = 0
for k in range(300):
  if k * k isnot 144:
    s = s + 2
  if k is 299:
    t = t + 5
  else:
    t = t - 1
print>>{s}" "{t}
// k-nya ikut dijumlah, atau yang nambah dipake lagi: ga boleh dihitung langsung
s = 1
t = 0
for k in range(100):
  if k * k is 81:
    s = s + k
  t = t + s
print>>{s}" "{t}
// panjangnya baru ketauan pas jalan
n = input
s = 0
t = 7
for i in range(100):
  for k in range(n):
    if k is i:
      s = s + i
    if k * 3 is i:
      t = t * 2
print>>{s}" "{t}
