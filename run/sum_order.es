// long sums and xors that wait for the round before
// 前の回の結果を待つ長い足し算と XOR
// jumlah sama xor panjang yang nunggu putaran sebelumnya
i.int = 0
a.int = 1
b.int = 2
c.int = 3
d.int = 4
t.int = 0
s.int = 0
w.int[64] = 0
for i in range(1, 64):
  w[i] = i * 99991 ^ i << 7
for r in range(1, 30):
  for i in range(1, 64):
    t = d + ((a >> 6) ^ (a << 9)) + ((a & b) ^ (c & ~a)) + w[i] + r
    d = c
    c = b
    b = a
    a = t
print>>{a}" "{b}" "{c}" "{d}
for i in range(1, 64):
  t = d ^ (a << 3) ^ w[i] ^ (b >> 2) ^ i
  d = c
  c = b + 1
  b = a
  a = t
print>>{a}" "{b}" "{c}" "{d}
// steps that only add numbers, with a mask in between
for i in range(1, 10):
  s = i * 5000
  for r in range(i, 30):
    s = (s + 7) & 4095
    s = (s + 9) & 4095
  t = t * 31 + s
print>>{s}" "{t}
