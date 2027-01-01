t0.str = "éトéトトaéaトééaéaトa"
t1.str = "トスaス😀ス😀😀スト😀ト😀aトaト😀😀aaaトトトスト😀aスス😀トトス😀トストス😀ス😀ス😀😀aaトトa😀😀スaトスス😀😀a😀aトaa😀トaa😀スaス😀aスaa😀😀トa😀トスストトaトa😀トa😀ト😀aa😀トaストススaa😀スス😀トト😀ト😀トaスaストaaスス😀ト"
t2.str = "abbabaaaaabababaabbaabbbaaabbbabb"
t3.str = "a|"
n0.int = 35
p.str[1] = "スéスストスaトトaééスススaススaé"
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
print>>find(t2, "b")
v32.str = cutbyte(t1, 357, n0 - 33)
w5.str = "bba"
print>>find(t2, w5)
if cut(t2, 1, n0 - 33) is "ab":
  print>>"sama"
else:
  print>>"beda"
v39.str = cut(t2, n0 - 32, n0 - 5) + "-" + cut(w5, n0 - 34, n0 - 34)
print>>findbyte(t3, "5", n0 - 33)
v32 = cutbyte("babaabbbababbbabbaba", n0 - 16) + "-" + cut(v39, n0 - 35, n0 - 34)
h42.int = 0
for i in range(-2, 19):
  if cut(t0, i, 2) isnot "トb":
    h42 = h42 * 3 + i
print>>h42
print>>findbyte((t2 + v32), t2, n0 - 2) * 3 + 1
print>>"[" {cutbyte(w5, n0 - 34)} "]"
v39 = v39 + "é" + nilai(v39, "a")
t3 = balik(v32)
print>>nilai(v32, "b")
print>>hitung(t3, "a")
print>>"<" {t0} ">"
print>>"<" {t1} ">"
print>>"<" {t2} ">"
print>>"<" {t3} ">"
print>>"<" {v32} ">"
print>>"<" {w5} ">"
