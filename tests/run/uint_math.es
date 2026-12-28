crc.uint = 0xFFFFFFFF
print>>crc
print>>{crc / 2} " " {crc % 10} " " {crc >> 28} " " {crc << 4}
print>>{crc + 2} " " {crc * 3} " " {crc - 5} " " {-crc}
x.int = 5
if crc > x:
    print>>"lebih besar"
if crc < 10:
    print>>"salah"
if crc >= 4294967295:
    print>>"sama"
f.float = crc
print>>f
print>>{crc * 0.5}
print>>{"teks " + str(crc) + "!"}
declare.a = uint
a = 3000000000
print>>a
a += 1294967296
print>>a
a -= 1
print>>a
a /= 7
print>>a
b.uint[4] = 1, 2, 4000000000, 4294967295
for i in range(1, 4):
    print>>{b[i]} " " {b[i] / 3} " " {b[i] % 1000}
def kali(p, q):
    return p * q
print>>{kali(crc, 1)}
def geser(p.uint, n):
    return p >> n
print>>{geser(4000000000, 3)}
def hash(teks):
    h.uint = 5381
    for i in range(1, teks.len):
        h = h * 33 + byte(teks, i)
    return h
print>>{hash("growtopia halo")}
print>>{int(crc)}
print>>{uint(-1)} " " {uint("4000000000")} " " {uint(3000000000.7)} " " {uint(2.9)}
s.str = str(b[3]) + "," + str(b[4])
print>>s
print>>4000000000
type pemain[3]:
    gems.uint = 4000000000
pemain[2].gems += 5
print>>{pemain[1].gems} " " {pemain[2].gems}
if crc is 0xFFFFFFFF:
    print>>"pas"
uint.int = 5
uint += 2
print>>uint
a = input
print>>a
a = input
print>>a
def fak.uint(n.uint):
  if n <= 1:
    return 1
  return n * fak(n - 1)
print>>fak(12) * 13
s = char(4000000000, 4)
print>>{s.size} " " {uint(byte(s, 1, 4))}
