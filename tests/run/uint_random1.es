def f0.int(a.int):

  return a
def f1.int(a.int):

  return ~((a | (-(a))))
s.uint = 7
declare.x = int
x = 2
declare.y = uint
y = 1
n.int = 2147483647
g.float = 0
p.int[16] = 0.all
q.uint[16] = 0.all
for i in range(1, 16):
  q[i] = i * 7 ^ i >> 1
  p[i] = q[i] << 1 | i
for i in range(1, 16):
  p[i] = (((y % 2147483648) % 2147483648) - ((s % 641) + (y / 16)))
print>>x
print>>{int((((n) >> (23)) ^ (x - y)) + 0)} "," {y}
for i in range(1, 16):
  s = s ^ f1((((q[i] / i)) >> (17)))
  if uint((s % (s | 1))) >= 2147483648.0:
    n &= ((((2147483648 | s)) >> ((4294967295 + 65536))) * (((y) >> (11)) + (y / 2)))
  if x < ((-((-2))) - (i % (3000000000 | 1))):
    s = s * 31 + (2493011337)
    s = s * 31 + ((((-((y ^ y)))) << (20)))
print>>n
for i in range(1, 16):
  s *= ((((65536 / (-65536))) << (27)) / 2147483647)
  if s is (((-2)) << (32)):
    if ((x / 1) | q[i]) is 4294967295:
      p[i] = (((10 | s) + y) & ((i ^ i) ^ (i ^ s)))
      n >>= 13
    n = ((((s / 3) / 1000)) >> (((p[i] & x) | i)))
    g = q[i]
  if x isnot ((q[i]) >> (11)) or s >= (((n + y)) >> (16)):
    y *= i
    if ((((s) >> (s))) >> (2)) is uint((65535 % 4)):
      x |= n
      y = y ^ f0(((((s) >> (5))) >> (19)))
    else:
      n = n ^ f1((~(n) & (y & s)))
      x = x ^ f0(((x % 7) * ((s) >> (15))))
    s >>= 29
  else:
    g = uint(((4000000000 / 3) - (n - 255)))
    n *= ((((x & (-100)) | (n % 8))) >> (6))
    s = s * 31 + (n)
print>>y
for i in range(1, 16):
  if (((y - x)) >> (26)) <= ((((y) << (19))) >> (3)) or x <= (((y) << (15)) % 65536):
    n -= (int((s - i) + 0) % 2147483647)
    x += ((~(31) + uint(p[i])) & ((q[i] - p[i]) ^ (p[i] ^ y)))
  else:
    s *= ((x) >> (25))
    n *= (y / ((10 * n) | 1))
    if (-7) > (n % 100):
      s = s * 31 + (10)
      y = y ^ f1((p[i] % (s / 255)))
print>>s
print>>x
print>>y
print>>n
h.uint = 7
for i in range(1, 16):
  h = h * 31 + p[i] ^ q[i]
print>>h
print>>{q[16]} " " {p[16]}
if g is 0.0:
  print>>"nol"
print>>{int(g / 65536)} " " {uint(g)}
