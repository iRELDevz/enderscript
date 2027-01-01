// two float comparisons in one if, and uint turned into float
// 1つの if にある2つの小数比較と、uint から float への変換
// dua perbandingan pecahan di satu if, sama uint yang jadi pecahan
i.int = 0
r.int = 0
n.int = 0
x.uint = 1
a.float = 0.0
b.float = 0.0
s.float = 0.0
px.float[200] = 0.0
vx.float[200] = 0.0
hp.int[200] = 100
for i in range(1, 200):
  px[i] = i * 0.5
  vx[i] = i % 7 - 3.0
for r in range(1, 300):
  for i in range(1, 200):
    px[i] += vx[i] * 0.25
    if px[i] < 0.0 or px[i] > 100.0:
      vx[i] = 0.0 - vx[i]
      hp[i] -= 1
    if px[i] >= 20.0 and px[i] <= 30.0:
      n += 1
for i in range(1, 200):
  s += px[i] * vx[i]
  n = n * 3 + hp[i]
print>>{s}" "{n}
n = 0
for i in range(1, 2000):
  x ^= x << 13
  x ^= x >> 17
  x ^= x << 5
  a = (x & 0xFFFF) / 65536.0
  b = (x >> 16) / 65536.0
  if a * a + b * b <= 1.0:
    n += 1
  s += x / 1024.0
print>>{n}" "{s}
x = 4000000000
a = x
print>>{a}
