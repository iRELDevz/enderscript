def f0.int(a.uint, b.int):


  return uint(4294967294)
def f1.int(a.uint, b.int):


  return ((a * ((b) << (11))) - 0)
declare.s = uint
s = 2147483649
x.int = -100
y.uint = 256
n.int = 255
g.float = 0
p.int[37] = 0.all
q.uint[37] = 0.all
for i in range(1, 37):
  q[i] = i * 2654435761 ^ i >> 0
  p[i] = q[i] << 0 | i
y = 2147483649
while y > 0:
  s = s * 31 + y % 1000
  y /= 1000
print>>n
if uint((s % (s | 1))) >= y:
  x /= 16
else:
  if 0 >= 3000000000.0:
    n = n ^ f0(((x % 10) + ((n) << (5))), (((n / y)) >> (17)))
  if x >= ((x % 1000) | (y % 5)):
    s = s ^ f1(y, y)
    x = x ^ f0(((s % 10) - int(n + 0)), ((n | 0xdeadbeef) + uint(3000000000)))
  else:
    s = s ^ f1(s, ((-(4294967295)) - 4000000000))
    x += ((uint((n * 16))) << (((y | x) + (-7))))
x <<= 10
if n <= ~((-(16))):
  s ^= ~(((uint(2) * y) / 1))
  x <<= 19
else:
  if ((-(uint(1000))) % 4) <= y:
    g = ((((uint(7)) >> (29)) & (n ^ n)) * 65535)
    x >>= 22
    x = x ^ f1(~(((-7) ^ 65535)), (((x) << (30)) & ~(y)))
  else:
    x += ((~(65535) % ((n * 5) | 1)) & ((s ^ uint(0)) ^ uint(2147483648)))
    n = n ^ f0((((4033526066 | 10)) >> (7)), (((0xffffffff / 3000000000)) << (23)))
    n = n ^ f1(((n % 8) * (y ^ y)), ((s % (y | 1)) | uint(n)))
  n += (uint(s) + uint((-(y))))
print>>{"<" + str(s) + ">"}
print>>y
print>>n
print>>s
print>>x
print>>y
print>>n
h.uint = 7
for i in range(1, 37):
  h = h * 31 + p[i] ^ q[i]
print>>h
print>>{q[37]} " " {p[37]}
if g is 0.0:
  print>>"nol"
print>>{int(g / 65536)} " " {uint(g)}
