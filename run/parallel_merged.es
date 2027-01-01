// loops that are merged, then split across cores: notes about one region must not be used for another
// 結合してから複数コアに分割するループ: ある領域の記録を別の領域で使ってはいけない
// loop yang digabung, terus dibagi ke beberapa inti: catatan daerah yang satu ga boleh kepake di daerah lain
pz.int = 0
print>>"p0"
pz = pz + 1
if pz < 8:
  pz = pz + 1
else:
  print>>pz
a.int[400001] = 0
for wa in range(400001):
  a[wa] = (wa * 987654321 + 7) % 2147483647 - 0
b.int[400001] = 0
for wb in range(400001):
  b[wb] = (wb * 987654321 + 7) % 2147483647 - 0
c.int[400001] = 0
for wc in range(400001):
  c[wc] = (wc * 37 + 11) % 101 - 0
def f0(x, n, k):
  i.int = 0
  m.int = 0
  for i in range(n):
    if x[i] > m:
      m = x[i]
  return m
n0.int = 400000
k0.int = 3
g0.int = 100
s0.int = 1
s1.int = 1
t0.int = 0
c0.int = 0
i.int = 1
j.int = 0
k.int = 0
di.int = 0
m0.int = 1
x0.float = 0.0
x1.float = 0.0
y0.float = 0.0
df.float = 0.0
for i in range(400000):
  if a[i] <= k0:
    s1 = s1 + 100
  t0 = t0 + c[i]
  if c[i] > 0:
    c0 += 1
for j in range(400000):
  a[j] = 65537
print>>s0
for i in range(400000):
  if c[i] < s0:
    s0 = c[i]
  t0 = t0 + b[i + 1]
for i in range(400000):
  c[i] = c[i]
for k in range(3, 6):
  c0 += 0
  for i in range(n0):
    a[i] = b[i] - a[i]
    di = a[i] + b[i]
    a[i] = a[i] - di
    a[i] = k + b[i]
  s0 = s0 + c[k % 100 + 1] * c[1]
c0 = c0 + f0(c, n0, k0) + f0(b, n0, 40) + f0(b, n0, 40)
print>>s0
print>>s1
print>>t0
print>>c0
print>>i
print>>j
print>>k
print>>di
print>>x0
print>>x1
print>>y0
print>>df
va.int = 0
for za in range(400001):
  va = va * 31 + a[za]
print>>va
vb.int = 0
for zb in range(400001):
  vb = vb * 31 + b[zb]
print>>vb
vc.int = 0
for zc in range(400001):
  vc = vc * 31 + c[zc]
print>>vc
