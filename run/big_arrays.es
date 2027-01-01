// arrays that do not fit the smallest cache: sum, largest, smallest and counting
// 最小のキャッシュに収まらない配列: 合計、最大、最小、個数の集計
// array yang ga muat di cache paling kecil: jumlah, paling gede, paling kecil, sama ngitung
a.int[30000] = 0
b.int[18432] = 0
c.int[18431] = 0
d.int[131072] = 0
f.float[20000] = 0.0
def fill(p, seed):
  x.int = seed
  for i in range(p.len):
    x = x * 1103515245 + 12345
    p[i] = x
def look(p):
  sum.int = 0
  top.int = p[1]
  low.int = p[1]
  n.int = 0
  for i in range(p.len):
    sum += p[i]
  for i in range(p.len):
    if p[i] > top:
      top = p[i]
  for i in range(p.len):
    if p[i] < low:
      low = p[i]
  for i in range(p.len):
    if p[i] > 1000000:
      n += 1
  print>>{sum} " " {top} " " {low} " " {n}
fill(a, 1)
fill(b, 2)
fill(c, 3)
fill(d, 4)
look(a)
look(b)
look(c)
look(d)
s.int = 0
i.int = 0
for k in range(40):
  a[k * 700] = k
  s = s * 3
  for i in range(k, 29990 + k % 10):
    s += a[i]
print>>s
for i in range(d.len, 1, -1):
  s -= d[i]
print>>s
for i in range(f.len):
  f[i] = float(i % 1000) / 8.0
t.float = 0.0
for i in range(f.len):
  t = t + f[i]
print>>t
