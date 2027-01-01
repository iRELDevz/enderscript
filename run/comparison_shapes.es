// comparison forms the compiler rewrites: quotients, shifts, two sides that both change, and / or chains
// コンパイラが書き換える比較の形: 商、シフト、両辺とも変化する比較、and / or の連鎖
// bentuk perbandingan yang ditulis ulang compiler: hasil bagi, geser, dua sisi yang sama-sama berubah, rantai and / or
a.int[40] = 0.all
i.int = 0
j.int = 0
s.int = 0
u.int = 0
batas.int = 2147483640
for i in range(40):
  a[i] = i * 37 % 41 - 20
def bagi(n):
  if n / 7 is 0:
    return 1
  if n / 100 < 3:
    return 2
  if n / 2 is 0:
    return 3
  return 4
def rantai(x, y, z):
  if x > y and y > z and x - z < 9:
    return 1
  if x is y or y is z or x is z:
    return 2
  if x * 2 < y and z isnot 3 and y - x > 4 and z > 0 - 20:
    return 3
  return 4
for i in range(9):
  print>>bagi(i * 50 - 250)
for i in range(16):
  s = s * 5 % 1000003 + bagi(i - 8)
print>>s
for i in range(40):
  for j in range(40):
    if a[j] - i is j - a[i] or a[j] + i is a[i] + j:
      s += i
    if i + a[j] is batas + j:
      s += 1000
    u += rantai(a[i], a[j], i - j)
print>>s
print>>u
for i in range(5):
  if batas + i * 3 is 0 - batas + j - 40 - 1:
    s += 7
  print>>batas + i * 3
print>>s
