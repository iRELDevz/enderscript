// bitwise operations: & | ^ ~ << >>
// ビット演算: & | ^ ~ << >>
// operasi per bit: & | ^ ~ << >>
a.int = 0xF0
b.int = 0b1100
print>>a & 0x3C
print>>a | b
print>>a ^ 0xff
print>>~a
print>>1 << 10
print>>-256 >> 4
// urutannya: ~ dulu, terus * / %, + -, << >>, &, ^, baru |
print>>1 | 2 ^ 3 & 6 << 1
print>>a >> 2 + 1
print>>~a & 255
print>>(a | b) * 2
print>>0xFFFFFFFF
print>>-0x10
print>>0x80000000
// geserannya cuma dipake 5 bit terbawah
n.int = 0
for i in range(0, 34, 11):
  n = i
  print>>{1 << n} " " {-1000000 >> n} " " {b << n}
print>>1 << 32
print>>a << -1
if a & b is 0:
  print>>"ga ada yang sama"
if a & 0x10 isnot 0 and b & 4 isnot 0:
  print>>"nyala"
a |= 0x0F
print>>a
a &= ~3
print>>a
a ^= 5
print>>a
a <<= 3
print>>a
a >>= 1
print>>a
c.int[4] = 1, 2, 3, 4
c[2] <<= 4
c[3] |= 8
c[4] ^= c[2] & c[3] | 1
print>>{c[1]} " " {c[2]} " " {c[3]} " " {c[4]}
def ganjil.bool(n.int):
  if n & 1 is 1:
    return true
  return false
def popcount.int(n.int):
  s.int = 0
  while n isnot 0:
    s += n & 1
    n = n >> 1 & 0x7FFFFFFF
  return s
print>>ganjil(7)
print>>ganjil(-8)
print>>popcount(-1)
print>>popcount(0x55555555)
