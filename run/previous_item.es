// each element uses the one before it
// 各要素が1つ前の要素を使う
// tiap elemen make elemen yang sebelumnya
i.int = 0
r.int = 0
s.int = 0
a.int[5000] = 0
f.float[300] = 0.0
d.float = 0.0
for i in range(1, 5000):
  a[i] = i * 7 % 13
for r in range(1, 3):
  for i in range(2, 5000):
    a[i] = (a[i] + a[i - 1]) & 0xFFFF
for i in range(1, 5000):
  s = s * 31 + a[i]
print>>{s}
for i in range(2, 4999):
  a[i] = a[i] + a[i - 1] - a[i + 1]
for i in range(1, 5000):
  s = s * 31 + a[i]
print>>{s}
for i in range(3, 5000):
  a[i] = a[i - 2] ^ a[i]
print>>{a[4999]}" "{a[5000]}
for i in range(1, 300):
  f[i] = i % 7 * 0.25
for i in range(2, 300):
  f[i] = f[i] + f[i - 1] * 0.5
for i in range(1, 300):
  d += f[i]
print>>{d}
