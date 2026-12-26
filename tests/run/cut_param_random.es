g0.str = ""
g1.str = "ba|"
def f0.int(t00.str):
  r.int = 1
  a0.str = g0
  i1.int = 0
  i2.int = 0
  i3.int = 0
  i4.int = 0
  for i1 in range(g1.len):
    for i2 in range(2):
      print>>t00
    r = r * 31 + r % 5 * 6
  for i3 in range(t00.len):
    for i4 in range(4):
      r = r * 7 + 1
      if t00.len > 1:
        r += 2
      a0 = a0
    r = r * 31 + i3 * 2
    r = r * 31 + t00.size
  g1 = a0
  return r
def f1.str(t10.str):
  r.int = 1
  a1.str = "ba|"
  r = r * 31 + int(cut(g0, 3, 2))
  if r % 5 % 3 is 1:
    r += 8
  r = r * 7 + f0(g1)
  r = r * 31 + f0(cut(g1, 1))
  return g0
def f2.int(n20.int, t21.str, t22.str):
  r.int = 1
  i5.int = 0
  i6.int = 0
  i7.int = 0
  i8.int = 0
  for i5 in range(g1.len):
    if g1[i5] is "a":
      r += i5
    for i6 in range(t21.len):
      print>>t21
    r = r * 31 + int(cut(t21, i5, 2))
    for i7 in range(3):
      print>>t21
  if t22 is "zzz":
    r += 9
  else:
    r = r * 3
  for i8 in range(2):
    r = r * 7 + f0(t21)
    print>>t22
    r = r * 31 + n20 * 9
  return r
def f3.int(t30.str, n31.int, t32.str):
  r.int = 1
  a3.str = t32
  i9.int = 0
  i10.int = 0
  i11.int = 0
  i12.int = 0
  i13.int = 0
  i14.int = 0
  r = r * 31 + f0(cut(t30, 2, 1))
  for i9 in range(g0.len):
    r = r * 31 + int(cut(t32, n31, 2))
    for i10 in range(a3.len):
      if a3[i10] is "|":
        r += i10
      r = r * 7 + f2(0, "ba|", "zzz")
    r = r * 31 + r % 5 * 5
  g1 = cut(f1(cut(g0, 3)) + "abababab", 1, 30)
  g1 = cut(f1(t32) + g1, 1, 30)
  for i11 in range(t30.len):
    if t30[i11] is "a":
      r += i11
    for i12 in range(t30.len):
      if t30[i12] is "b":
        r += i12
      print>>t30
    for i13 in range(1):
      print>>g1
      r = r * 31 + find(a3, cut(g1, 2, 0))
      print>>a3
    for i14 in range(a3.len):
      if a3[i14] is "b":
        r += i14
      r = r * 7 + f2(2, t30, t32)
      print>>t32
      g1 = cut(g1 + a3, 1, 25)
  return r
def f4.int(t40.str, n41.int, t42.str):
  r.int = 1
  a4.str = "zzz"
  r = r * 7 + f2(0, a4, cut(g0, 3))
  r = r * 31 + int(cut(g1, 1, 2))
  if cut(g1, n41, 3) is "ba|":
    r += 8
  r = r * 31 + a4.len
  g1 = f1(cut(a4, 3))
  return r
r.int = 0
i15.int = 0
i16.int = 0
i17.int = 0
i18.int = 0
i19.int = 0
r = r * 7 + f0(g0)
r = r * 31 + f4(g0, 5, "a")
r = r * 31 + g0.len
r = r * 7 + f3("ba|", r % 7, cut(g1, 2, 5))
for i15 in range(g1.len):
  if g1[i15] is "b":
    r += i15
  g0 = cut(f1(cutbyte(g1, 1, 0)) + g1, 1, 30)
  r = r * 31 + findbyte(g0, cut(g0, 2, 0), 2)
  g0 = cutbyte(g0, 1, 0)
print>>f0(g1)
print>>f1(cut(g1, 2))
print>>f2(1, cut(g1, 2, 4), g1)
print>>f3(g0, 1, g1)
print>>f4((g0 + "ab"), 3, g0)
r = r * 31 + f2(2, "é", g0)
for i16 in range(g1.len):
  r = r * 7 + f3(g1, r % 7, g0)
  g0 = f1(g1)
for i17 in range(1):
  r = r * 31 + i17
  r = r * 31 + f0("abababab")
r = r * 31 + int(cut(g1, 1, 2))
for i18 in range(3):
  for i19 in range(3):
    print>>g1
    r = r * 31 + f2(5, g1, "ス")
    r = r * 7 + f4(g1, 5, g1)
  g0 = f1(g0)
  g0 = cut(g1, 4)
print>>r
print>>g0
print>>g1
