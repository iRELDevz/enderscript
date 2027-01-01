// a text parameter that is only read is not copied: it must still hold what was passed at the time of the call
// 読むだけのテキスト引数はコピーしない: それでも内容は呼び出し時に渡されたもののまま
// modal teks yang cuma dibaca ga disalin: isinya tetep harus yang dikirim waktu itu
g.str = "a|b"

def tukar.str(t.str):
  g = "ganti"
  return t + g

def dalam.str(t.str, n.int):
  if n is 0:
    return t
  return dalam(cut(t, 2), n - 1) + cut(t, 1, 1)

def luar.str(t.str):
  x.str = t
  x = x + "!"
  return x + t

def ubah.str(t.str):
  t = t + "?"
  return t

def dua.str(a.str, b.str):
  return b + a + cut(b, 2)

def banyak.int(t.str, k.str):
  n.int = 0
  i.int = find(t, k)
  while i > 0:
    n += 1
    i = find(t, k, i + 1)
  return n

def letak.int(t.str):
  n.int = 0
  for i in range(t.len):
    if cut(t, i, 1) is "a":
      n = n * 3 + i
  return n + t.len

// teksnya beda tiap dipanggil, padahal loopnya di luar
def tumbuh.int(k.int):
  x.str = "xa"
  for j in range(k):
    x = x + "ba"
  return letak(x) * 2 + banyak(x, "ab")

def panjang.int(k.str):
  return k.len * 100 + k.size * 10 + find("abcabc", k)

print>>tukar(g)
print>>g
print>>dalam("abcdef", 3)
h.str = "héllo" + char(33)
print>>luar(h)
print>>ubah(h)
print>>h
print>>dua(h, dua(h, "x|"))
print>>dua(h, luar(h))
h = dua(h, h)
print>>h
h = h + luar(h)
print>>h
print>>dua("kon", "stan")
jumlah.int = 0
for i in range(5):
  jumlah = jumlah * 7 + tumbuh(i)
  g = g + "a"
  jumlah += letak(g) + banyak(g, "a")
print>>jumlah
print>>{panjang("c")} " " {panjang("é")} " " {panjang("")} " " {panjang("bca")}
print>>banyak(luar("aXa"), "a")
print>>letak(cut(g, 2)) + letak(g)
