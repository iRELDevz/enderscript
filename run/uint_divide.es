// uint division and remainder: fixed divisors, changing ones, and ones guarded by an if
// uint の除算と剰余: 固定の除数、変化する除数、if で保護された除数
// bagi dan sisa uint: pembagi tetap, berubah, sama yang dijaga if
x.uint[24] = 0, 1, 2, 9, 10, 59, 60, 999, 1000, 65535, 65536, 2147483646, 2147483647, 2147483648, 2147483649, 2999999999, 3000000000, 4000000000, 4294966999, 4294967000, 4294967236, 4294967286, 4294967294, 4294967295
h.uint = 0
j.int = 0
def tetap.uint(a.uint):
  t.uint = 0
  t = t * 31 + a / 1
  t = t * 31 + a % 1
  t = t * 31 + a / 2
  t = t * 31 + a % 2
  t = t * 31 + a / 3
  t = t * 31 + a % 3
  t = t * 31 + a / 5
  t = t * 31 + a % 5
  t = t * 31 + a / 6
  t = t * 31 + a % 6
  t = t * 31 + a / 7
  t = t * 31 + a % 7
  t = t * 31 + a / 9
  t = t * 31 + a % 9
  t = t * 31 + a / 10
  t = t * 31 + a % 10
  t = t * 31 + a / 11
  t = t * 31 + a % 11
  t = t * 31 + a / 14
  t = t * 31 + a % 14
  t = t * 31 + a / 60
  t = t * 31 + a % 60
  t = t * 31 + a / 97
  t = t * 31 + a % 97
  t = t * 31 + a / 100
  t = t * 31 + a % 100
  t = t * 31 + a / 641
  t = t * 31 + a % 641
  t = t * 31 + a / 1000
  t = t * 31 + a % 1000
  t = t * 31 + a / 1009
  t = t * 31 + a % 1009
  t = t * 31 + a / 3600
  t = t * 31 + a % 3600
  t = t * 31 + a / 65535
  t = t * 31 + a % 65535
  t = t * 31 + a / 65536
  t = t * 31 + a % 65536
  t = t * 31 + a / 65537
  t = t * 31 + a % 65537
  t = t * 31 + a / 86400
  t = t * 31 + a % 86400
  t = t * 31 + a / 1000000
  t = t * 31 + a % 1000000
  t = t * 31 + a / 1073741824
  t = t * 31 + a % 1073741824
  t = t * 31 + a / 2147483646
  t = t * 31 + a % 2147483646
  t = t * 31 + a / 2147483647
  t = t * 31 + a % 2147483647
  t = t * 31 + a / 2147483648
  t = t * 31 + a % 2147483648
  t = t * 31 + a / 2147483649
  t = t * 31 + a % 2147483649
  t = t * 31 + a / 3000000000
  t = t * 31 + a % 3000000000
  t = t * 31 + a / 4294967294
  t = t * 31 + a % 4294967294
  t = t * 31 + a / 4294967295
  t = t * 31 + a % 4294967295
  return t
for i in range(24):
  print>>tetap(x[i])
d.uint[10] = 0, 3, 0, 4000000000, 1, 7, 2147483648, 0, 1000, 4294967295
for i in range(24):
  for j in range(10):
    if d[j] > 0:
      h = h * 31 + x[i] / d[j] + x[i] % d[j]
    if d[j] isnot 0 and x[i] % d[j] is 1:
      h += j
print>>h
// pembaginya sama di semua putaran, bisa nol
k.uint = 0
s.uint = 0
loops(4):
  for i in range(24):
    if k is 0:
      s += 1
    else:
      s = s * 7 + (x[i] / k ^ x[i] % k)
  k = k * 1000 + 3000000000 * (k & 1) + 7
  print>>{k}" "{s}
// sisanya langsung jadi index
a.int[1000] = 0.all
b.int[97] = 0.all
h = 2166136261
for i in range(100000):
  h = (h ^ i) * 16777619
  a[h % 1000 + 1] += 1
  b[int(h % 97) + 1] += 1
  a[h / 4294968 + 1] += 1
print>>{a[1]}" "{a[500]}" "{a[1000]}" "{b[1]}" "{b[97]}
// satu array penuh
c.uint[500] = 0.all
g.uint[500] = 0.all
n.uint = 4
for i in range(500):
  h = h * 1664525 + 1013904223
  c[i] = h
loops(5):
  n = n * 3 + 1000000007
  for i in range(500):
    g[i] = c[i] / n ^ c[i] % n
  s = 0
  for i in range(500):
    s = s * 3 + g[i]
  for i in range(500):
    g[i] = c[i] / 60 ^ c[i] % 1009 ^ c[i] % 86400
  for i in range(500):
    s = s * 3 + g[i]
  print>>s
