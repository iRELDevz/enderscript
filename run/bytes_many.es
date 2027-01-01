declare.p = str
declare.k = int
p = "halo" + char(1392, 4)
print>>byte(p, 5, 4)
print>>p.size
for i in range(p.size):
  show>>{byte(p, i)}" "
print>>""
print>>byte(p, 5, -4)
print>>byte(p, 7, 2)
print>>byte(p, 7, -2)
print>>byte(p, 6, 3)
print>>byte(p, 6, -3)
print>>byte(p, 8, 1)
print>>byte(p, 8, -1)
k = -123456789
p = char(k, 4) + char(k, -4) + char(k, 3) + char(k, -3) + char(k, 2) + char(k, -2) + char(k, 1) + char(k, -1)
print>>p.size
for i in range(p.size):
  show>>{byte(p, i)}" "
print>>""
print>>byte(p, 1, 4)
print>>byte(p, 5, -4)
print>>byte(p, 9, 3)
print>>byte(p, 12, -3)
print>>byte(p, 15, 2)
print>>byte(p, 17, -2)
p = char(k, 2)
print>>byte(p, 1, 2)
if char(1392, 2) is char(5) + char(112):
  print>>"sama"
k = 1819043176
print>>char(k, -4)
print>>{char(k, 4)}"|"
for i in range(2):
  k = i * 2 - 1
  print>>byte("abcdefgh", k + 2, 4)
def baca.int(t.str, i.int):
  return byte(t, i, 4)
print>>baca("abcdefgh", 5)
