// small loops inside a long one: five bodies and a 3 x 3 matrix
// 長いループの中の小さなループ: 5 つの物体と 3 x 3 の行列
// loop kecil-kecil di dalam loop panjang: lima benda sama matriks 3 x 3
i.int = 0
j.int = 0
k.int = 0
dx.float = 0.0
dy.float = 0.0
g.float = 0.0
x.float[5] = 0.0
y.float[5] = 0.0
vx.float[5] = 0.0
vy.float[5] = 0.0
m.float[5] = 0.0
a.int[9] = 0
b.int[9] = 0
c.int[9] = 0
for i in range(1, 5):
  x[i] = i * 1.5
  y[i] = i * i * 0.5
  m[i] = 1.0 + i * 0.1
for s in range(1, 1000):
  for i in range(1, 5):
    for j in range(i + 1, 5):
      dx = x[i] - x[j]
      dy = y[i] - y[j]
      g = 0.001 / (dx * dx + dy * dy + 0.01)
      vx[i] -= dx * m[j] * g
      vy[i] -= dy * m[j] * g
      vx[j] += dx * m[i] * g
      vy[j] += dy * m[i] * g
  for i in range(1, 5):
    x[i] += 0.001 * vx[i]
    y[i] += 0.001 * vy[i]
print>>{x[1]}" "{y[1]}
print>>{x[3]}" "{y[5]}
for i in range(1, 9):
  a[i] = i % 4
  b[i] = i % 3 + 1
for s in range(1, 50):
  for i in range(0, 2):
    for j in range(0, 2):
      c[i * 3 + j + 1] = 0
      for k in range(0, 2):
        c[i * 3 + j + 1] += a[i * 3 + k + 1] * b[k * 3 + j + 1]
  for i in range(1, 9):
    a[i] = c[i] % 11
print>>{c[1]}" "{c[2]}" "{c[3]}" "{c[4]}" "{c[5]}" "{c[6]}" "{c[7]}" "{c[8]}" "{c[9]}
