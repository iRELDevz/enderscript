// rotated bits, masks, bit choice, and sets of numbers
// ビット回転、マスク、ビット選択、数値の集合
// bit yang diputer, topeng, milih bit, sama kumpulan angka
i.int = 0
x.uint = 2463534242
y.uint = 7
a.uint = 0
b.uint = 0
c.uint = 0
p.int = -5
q.int = 0
n.int = 0
m.int = 0
k.int[1000] = 0
for i in range(1, 1000):
  x ^= x << 13
  x ^= x >> 17
  x ^= x << 5
  a += (x >> 7) | (x << 25)
  b ^= (x << 31) + (x >> 1)
  c += (x >> 9) | (x << 22)
  y = (x & y) ^ (~x & a)
  a = (b & c) | (~b & y)
print>>{a}" "{b}" "{c}" "{y}
// int keeps the sign, so this is not a rotation
for i in range(1, 50):
  p = p * 31 + i
  q += (p >> 7) | (p << 25)
print>>{p}" "{q}
// only the low bits are needed
n = 0
for i in range(1, 1000):
  n = (n * 5 + i * 77) & 0xFFFF
  k[i] = n
  m = (m + k[i]) & 255
print>>{n}" "{m}
n = 0
for i in range(1, 1000):
  n = (n + k[i]) & 4095
  m = m * 3 + n
print>>{n}" "{m}
// sets of numbers
n = 0
m = 0
for i in range(1, 1000):
  q = k[i] & 127
  if q is 97 or q is 101 or q is 105 or q is 111 or q is 117:
    n += 1
  if q isnot 65 and q isnot 97:
    m += 1
  if q is 3 or q is 4:
    m += 1000
print>>{n}" "{m}
// small multipliers
n = 1
for i in range(1, 30):
  n = n * 10 + i - 48
  m = n * 6 + n * 12 + n * 20 + n * 24 + n * 40 + n * 72 + n * 15 + n * 25 + n * 81
  p ^= m
print>>{n}" "{m}" "{p}
