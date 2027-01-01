// bitwise operations in a loop: computing several at once must match doing them one by one
// ループ内のビット演算: まとめて計算しても 1 つずつの結果と一致すること
// operasi per bit di loop: yang dihitung barengan harus sama kayak satu-satu
p.int[1000] = 0.all
q.int[1000] = 0.all
r.int[1000] = 0.all
for i in range(1000):
  p[i] = i * 40503 ^ i >> 3
for i in range(1000):
  q[i] = p[i] << 5 | p[i] >> 27 & 31
for i in range(1000):
  r[i] = ~(p[i] & q[i]) ^ (p[i] | 0x0F0F0F0F)
h.int = 17
x.int = 0
o.int = 0
n.int = -1
for i in range(1000):
  h = (h << 5) - h + r[i]
  x ^= q[i]
  o |= p[i] & 0xFF00
  n &= r[i] | i
print>>h
print>>x
print>>o
print>>n
g.int = 0
for i in range(1000):
  if r[i] & 7 is 3:
    g += 1
  if p[i] >> (i & 31) & 1 is 1:
    g += 100
print>>g
// xorshift
s.int = 88675123
for i in range(100000):
  s ^= s << 13
  s ^= s >> 17 & 0x7FFF
  s ^= s << 5
print>>s
