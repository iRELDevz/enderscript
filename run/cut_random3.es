t0.str = " = "
t1.str = "ススaéトスススé"
n0.int = 4
p.str[4] = "b", "abb", "5", "é"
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
i29.int = 1
j29.int = 0
h29.int = 0
b29.str = ""
while i29 <= t0.size:
  j29 = findbyte(t0, "a", i29)
  if j29 is 0:
    j29 = t0.size + 1
  if cutbyte(t0, i29, j29 - i29) is "a":
    h29 += 7
  print>>cutbyte(t0, i29, j29 - i29)
  i29 = j29 + 1
print>>h29
print>>b29
t0 = cutbyte(t1, n0 - 5, n0 - 11) + "-" + cut(t0, n0 - 2, 2)
print>>ambil(t0, "é")
print>>hitung(t1, "ab")
t0 = balik(t1)
t0 = nilai(t0, "ス") + "|" + t0
print>>"[" {cut(t0, 17, n0 - 4)} "]"
t0 = cut(t0, n0 - 2, 3)
if cut(t0, 5) is "":
  print>>"sama"
else:
  print>>"beda"
i54.int = 1
j54.int = 0
h54.int = 0
b54.str = ""
while i54 <= t1.size:
  j54 = findbyte(t1, "a", i54)
  if j54 is 0:
    j54 = t1.size + 1
  b54 = b54 + "<" + cutbyte(t1, i54, j54 - i54) + ">"
  i54 = j54 + 1
print>>h54
print>>b54
print>>find(t1, "c||")
print>>nilai(t0, "ス")
print>>nilai(balik(t1), "|")
print>>hitung(t1, "|")
print>>nilai(t1, "é")
print>>findbyte(t0, t1)
print>>find(p[1], "b", 2) * 3 + 1
if cutbyte(t1, 4, 20) isnot "スaéトスススé":
  print>>"ya"
else:
  print>>"tidak"
h77.int = 0
for i in range(t1.len):
  if cut(t1, i, 1) is "ス":
    h77 += i
print>>h77
print>>"<" {t0} ">"
print>>"<" {t1} ">"
