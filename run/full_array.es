// an array fully filled before it is read never shows its zeros. reading too early still gives zero
// 読む前に全要素が埋まる配列では、初期値の 0 は見えない。早すぎる読み出しでは 0 のまま
// array yang keisi semua sebelum dibaca ga pernah keliatan nolnya. yang bacanya kecepetan tetep dapet nol
i.int = 0
j.int = 0
s.int = 0
t.int = 0
n.int = 0
p.int[1000] =
q.int[1000] =
r.int[300] =
u.int[64] =
v.int[64] =
n = input
// gabung-gabungin grup
for i in range(1000):
  p[i] = i
for i in range(900):
  j = i * 37 % 1000 + 1
  loops(100):
    if p[j] is j:
      break
    p[j] = p[p[j]]
    j = p[j]
  if j isnot i:
    p[j] = p[i]
    s = s + 1
for i in range(1000):
  t = t * 31 + p[i]
print>>{s}" "{t}
// dibaca duluan: masih nol
s = q[n]
for i in range(1000):
  q[i] = i + 5
for i in range(1000):
  if q[i] < 5:
    s = s + 1000
  s = s + q[i]
print>>{s}
// keluar di tengah: sisanya masih nol
for i in range(300):
  if i > n * 20:
    break
  r[i] = i
t = 0
for i in range(300):
  if r[i] is 0:
    t = t + 1
print>>{t}
// dibaca di loop yang ngisi
s = 0
for i in range(64):
  s = s * 3 + u[65 - i]
  u[i] = i + 1
print>>{s}
// isinya ga pernah nol, jadi baginya aman
for i in range(64):
  v[i] = i % 7 + 1
s = 0
for i in range(64):
  s = s + 1000 / v[i] + 100 % v[i]
print>>{s}
