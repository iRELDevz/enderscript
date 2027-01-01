// + joins text
// + によるテキストの連結
// + nyambungin teks
declare.nama = str
nama = "budi"
nama = "halo " + nama
print>>nama
nama += "!"
print>>{nama}
nama = nama + "?" + "?" + nama
print>>nama
print>>{"a" + "b"}{"<" + nama + ">"}" "{1 + 2}
// yang null dianggep kosong
declare.k = str
print>>{k + "x" + k}
k += k
print>>"["{k}"]"
k = null
k = k + "isi"
print>>k

// yang disalin ga ikut berubah
declare.a = str
declare.b = str
a = "satu" + nama
b = a
a += " lagi"
print>>a
print>>b
b = b + b
a = a
print>>a
print>>b
a = a + (b + a) + "."
print>>a

// di kondisi
a = "ab"
if a + "c" is "abc":
  print>>"sama"
if "a" + "b" isnot a:
  print>>"ga boleh keluar"
if a + "" is null:
  print>>"ga boleh keluar"

// array teks
a = "q" + a
t.str[4] = a.all
a = "?"
declare.i = int
t[2] = t[1] + t[3]
t[1] += t[1] + "-"
for i in range(3):
  t[i + 1] += t[i]
for i in range(4):
  print>>{t[i]}

// makin panjang. tempat lamanya dipake lagi
declare.p = str
for i in range(40):
  p += "k"
  if i % 13 is 0:
    print>>{p}
p = ""
for i in range(3000):
  p = p + "0123456789"
  if i % 6 is 0:
    p = "awal"
print>>p
for i in range(11):
  p += p
b = p
p += "z"
if b + "z" is p:
  print>>"sama panjang"
if b is p:
  print>>"ga boleh keluar"
