t0.str = "b|a|bbccb|a|accc|baccacccb|cb|cb|"
t1.str = "é"
t2.str = "|, = ,,=|;| =| == |  ,=  ;, ;=;"
n0.int = -2
p.str[3] = "éトト", "ス", "ト"
def ambil.str(a.str, b.str):
  i.int = find(a, b)
  if i is 0:
    return ""
  return cut(a, i + b.len)
def buka.str(a.str, x.int, y.int):
  return cut(a, x, y)
def nilai.str(teks.str, kunci.str):
  p.int = find(teks, kunci)
  if p is 0:
    return "-"
  p += kunci.len
  u.int = find(teks, "|", p)
  if u is 0:
    return cut(teks, p)
  return cut(teks, p, u - p)
def balik.str(teks.str):
  return teks
def hitung.int(teks.str, kunci.str):
  n.int = 0
  i.int = find(teks, kunci)
  while i > 0:
    n += 1
    i = find(teks, kunci, i + 1)
  return n
h30.int = 0
for i in range(-2, 4):
  if cut(t1, i, 1) isnot "é":
    h30 = h30 * 3 + i
print>>h30
t2 = cutbyte(t0, n0 + 2, n0 + 37) + "-" + cut(t2, n0 + 34, n0 + 2)
h36.int = 0
for i in range(t0.len):
  if cut(t0, i, 3) is "|a|":
    h36 += i
print>>h36
h41.int = 0
for i in range(t0.len):
  if cut(t0, i, 3) is "|a|":
    h41 += i
print>>h41
if cut(t1, 3, n0 + 5) is "a":
  print>>"sama"
else:
  print>>"beda"
print>>"[" {cut(("b" + t2), 1, n0 + 4)} "]"
print>>nilai(t1, "a")
p[2] = cutbyte(p[3], n0 + 3, n0 + 1)
print>>findbyte(t0, "", n0 + 2)
i54.int = 1
j54.int = 0
h54.int = 0
b54.str = ""
while i54 <= t1.len:
  j54 = find(t1, " ", i54)
  if j54 is 0:
    j54 = t1.len + 1
  b54 = cut(t1, i54, j54 - i54)
  h54 = h54 * 31 + b54.size
  i54 = j54 + 1
print>>h54
print>>b54
print>>find(("bbbaa" + "aaストス"), "a", n0 + 3)
print>>hitung(t1, "é")
t0 = t0 + "é" + nilai(t0, "ab")
print>>nilai(balik(t0), "ス")
t2 = t2 + "é" + nilai(t2, "b")
print>>"<" {t0} ">"
print>>"<" {t1} ">"
print>>"<" {t2} ">"
