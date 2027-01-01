// byte(teks, n), char(n) and teks.size
// byte(teks, n)、char(n)、teks.size の動作
// byte(teks, n), char(n), sama teks.size
t.str = "Aé" + char(0) + char(200) + "z"
print>>t.size
print>>t.len
for i in range(1, t.size):
  print>>byte(t, i)
s.str = ""
for i in range(300):
  s = s + char(i * 7)
print>>s.size
h.int = 17
for i in range(s.size):
  h = (h << 5) - h + byte(s, i) & 0xFFFFFF
print>>h
print>>char(72) + char(105)
if char(65) is "A":
  print>>"sama"
// angka 32 bit di dalem paket, byte terkecil duluan
def put32.str(n.int):
  return char(n) + char(n >> 8) + char(n >> 16) + char(n >> 24)
def get32.int(p.str, o.int):
  return byte(p, o) | byte(p, o + 1) << 8 | byte(p, o + 2) << 16 | byte(p, o + 3) << 24
p.str = put32(-123456789) + put32(0x7FFFFFFF)
print>>p.size
print>>get32(p, 1)
print>>get32(p, 5)
k.str[2] = "abc", "xyz"
n.int = 2
print>>byte(k[n], n)
print>>k[n].size
print>>byte("halo", n)
print>>byte(put32(n), 1)
e.str = ""
print>>e.size
for i in range(3):
  t = t + char(byte(t, i) + 1)
print>>byte(t, t.size)
print>>str(12345).size
