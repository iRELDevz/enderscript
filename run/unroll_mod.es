// loops unrolled to match an i % m pattern, merged % chains, and divisibility checks without division
// i % m の周期に合わせて展開したループ、統合した % の連鎖、除算を使わない割り切れ判定
// loop yang dibuka sesuai pola i % m, rantai % yang digabung, sama cek habis dibagi tanpa bagi
a.int = 0
b.int = 0
c.int = 0
d.int = 0
x.int = 7
n.int = 0
k.int = 0
for n in range(35):
  a = 0
  b = 0
  c = 0
  for k in range(n * 3):
    if k % 15 is 0:
      a = a + k
    elif k % 5 is 0:
      b = b + 1
    elif k % 3 is 0:
      c = c - k
    if k % 4 isnot 2:
      d = d + 1
  print>>{n}" "{a}" "{b}" "{c}" "{d}
for k in range(1001):
  x = (x * 16807 + k) % 9973
  a = (a + x) % 1000
  if x % 7 is 0:
    b = b + 1
  if x % 12 is 3:
    c = c + x
print>>{x}" "{a}" "{b}" "{c}
// break di tengah-tengah putaran yang dibuka
for k in range(1000):
  if k * k % 1009 is 5:
    break
  d = d + k % 6
print>>{k}" "{d}
// angka negatif: sisa baginya ikut tanda
for k in range(50):
  n = 20 - k
  if n % 3 is 0:
    a = a + n
  if n % 3 is 0 - 1:
    b = b + n
  c = c + n % 7 + n / 4
print>>{a}" "{b}" "{c}
