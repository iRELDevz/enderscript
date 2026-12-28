def ulang.str(a.str, n.int):
  declare.h = str
  h = ""
  for i in range(1, n):
    h += a
  return h
def sama.str(a.str, b.str):
  if a is b:
    return "sama"
  return "BEDA"
// teks panjang: bikin, baca, potong, cari, berkas
declare.t = str
t = ulang("ab", 100000)
print>>{t.len} " " {t.size}
t += "héy"
print>>{t.len} " " {t.size}
print>>{cut(t, 199999, 5)}
print>>{t[200002]} " " {t[199999]}
print>>{find(t, "hé")} " " {findbyte(t, "y")} " " {find(t, "zz")}
declare.b = str
b = ""
for i in range(1, 300000):
  b += char(i % 251)
print>>{b.size}
h.uint = 0
for i in range(1, b.size):
  h = h * 31 + byte(b, i)
print>>h
print>>{byte(b, 70000)} " " {byte(b, 299997, 4)}
print>>{writefile(".ender/teks panjang.bin", b)} " " {filesize(".ender/teks panjang.bin")}
c.str = readfile(".ender/teks panjang.bin")
print>>{c.size} " " {sama(c, b)}
c = readfile(".ender/teks panjang.bin", 100001, 65535)
print>>{c.size} " " {sama(c, cutbyte(b, 100001, 65535))}
c = readfile(".ender/teks panjang.bin", 100001, 65536)
print>>{c.size} " " {sama(c, cutbyte(b, 100001, 65536))}
c = readfile(".ender/teks panjang.bin", 100001, 150000)
print>>{c.size} " " {sama(c, cutbyte(b, 100001, 150000))}
c = readfile(".ender/teks panjang.bin", 250001, 150000)
print>>{c.size} " " {sama(c, cutbyte(b, 250001, 50000))}
print>>{writefile(".ender/teks panjang.bin", ulang("x", 65535))}
c = readfile(".ender/teks panjang.bin")
print>>{c.size} " " {sama(c, ulang("x", 65535))}
print>>{writefile(".ender/teks panjang.bin", ulang("x", 65536))}
c = readfile(".ender/teks panjang.bin")
print>>{c.size} " " {sama(c, ulang("x", 65536))}
// kata yang dicari panjang
d.str = cutbyte(b, 150000, 70000)
print>>{findbyte(b, d)} " " {findbyte(b, d, 1000)} " " {d.size}
e.str = d + "!"
print>>{findbyte(b, e)}
b += e
print>>{findbyte(b, e)} " " {b.size}
print>>{deletefile(".ender/teks panjang.bin")}
// huruf satu-satu
n.int = 0
for i in range(1, t.len):
  if t[i] is "b":
    n += 1
print>>n
// angka di depan
f.str = "12.5" + ulang(" ", 100000)
print>>{float(f)} " " {int(f)}
m.str = ulang("a", 16000000)
print>>{m.size}
m = cut(m, 1, 15999990) + "0123456789"
print>>{find(m, "0123")} " " {m.len}
print>>{cutbyte(m, 15999988)}
// kegedean satu huruf: ga muat di satu teks
print>>{writefile(".ender/teks panjang.bin", m)} " " {addfile(".ender/teks panjang.bin", "z")} " " {filesize(".ender/teks panjang.bin")}
c = readfile(".ender/teks panjang.bin")
if c is null:
  print>>"ga muat"
c = readfile(".ender/teks panjang.bin", 2)
print>>{c.size} " " {cutbyte(c, 15999997)}
print>>{deletefile(".ender/teks panjang.bin")}
