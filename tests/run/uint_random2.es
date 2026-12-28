def f0.uint(a.uint):

  if ((a / 1) - a) isnot 2147483648.0:
    return (((0xedb88320 ^ a) & a) & (~(3000000000) + (a + 16)))
  return ((((a * 0x80000000) & (a + a))) << (17))
def f1.int(a.int):

  return (a / 2147483647)
declare.s = uint
s = 4000000000
x.int = 31
declare.y = uint
y = 10
declare.n = int
n = -7
g.float = 0
p.int[16] = 0.all
q.uint[16] = 0.all
for i in range(1, 16):
  q[i] = i * 2654435761 ^ i >> 1
  p[i] = q[i] << 1 | i
for i in range(1, 16):
  q[i] = ((y % 1048576) / (i | uint(p[i])))
  s %= 4000000000
  s = s ^ f0(((s ^ n) | (x + y)))
print>>s
print>>x
print>>y
print>>{"<" + str(n) + ">"}
if y < ~((n / y)):
  if ~(n) is 0.5:
    n = n ^ f0((((4000000000 % (3000000000 | 1))) >> (32)))
    x = x ^ f0(((uint(4294967294) | 0x80000000) / 3000000000))
    s = s * 31 + ((((2147483648 / 7) - int(3000000000 + 0)) / 1000))
else:
  if 1 >= int((s * y) + 0):
    s = s * 31 + (((~((-7)) % ((-100) - s)) % (((s + 5)) << (3))))
    s *= (-(x))
  else:
    n ^= ((((y % 641) * int(n + 0))) >> (18))
print>>x
print>>{s} "," {y}
for i in range(1, 16):
  y = y ^ f1(((n / i) % s))
print>>{"<" + str(s) + ">"}
for i in range(1, 16):
  q[i] = ((i) << (3))
  p[i] = (4000000000 + 0)
print>>{int((~(3512449039) & (x * 100)) + 0)} "," {s}
print>>{x} "," {y}
print>>{"<" + str(n) + ">"}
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
