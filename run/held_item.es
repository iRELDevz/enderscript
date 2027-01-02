// an array item that stays the same while the inner loop runs
// 内側のループの間ずっと同じ配列の要素
// elemen array yang itu-itu lagi selama loop dalam jalan
i.int = 0
j.int = 0
k.int = 0
n.int = 40
m.int = 0
d.int[43] = 0
e.int[43] = 0
v.float[43] = 0.0
x.float[43] = 0.0
c.int[10] = 0
for i in range(1, 43):
  e[i] = i * 7 % 13
  x[i] = i * 0.5
// a mask on every step, and loops with no rounds at the end
for i in range(1, 43):
  for j in range(i + 1, n):
    d[i] = (d[i] + 2) & 65535
print>>{d[1]}" "{d[2]}" "{d[10]}" "{d[39]}" "{d[40]}" "{d[43]}
// every pair once: both items change, and j never meets i
for k in range(1, 3):
  for i in range(1, 43):
    for j in range(i + 1, 43):
      v[i] += x[j] - x[i]
      v[j] -= (x[j] - x[i]) * 0.5
print>>{v[1]}" "{v[20]}" "{v[43]}
// here j does meet i
for i in range(1, 43):
  for j in range(1, 43):
    d[i] += d[j] % 7 + 1
    d[j] += 1
print>>{d[1]}" "{d[17]}" "{d[43]}
// two items that may be the same one
k = 5
m = 5
for i in range(1, 4):
  for j in range(1, 10):
    c[k] += j
    c[m] = c[m] * 2 % 1000
  m += 1
print>>{c[5]}" "{c[6]}" "{c[7]}
// only on some rounds, and a break
for i in range(1, 10):
  for j in range(1, 43):
    if e[j] > i:
      c[i] += e[j]
    if c[i] > 200:
      break
print>>{c[1]}" "{c[5]}" "{c[10]}" "{j}
