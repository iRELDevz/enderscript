// reading a text byte by byte in a loop: numbers in text, words, two texts at once, text that grows
// ループでテキストを1バイトずつ読む: テキスト内の数値、単語、2つのテキスト、伸びていくテキスト
// baca teks per byte di loop: angka di teks, kata, dua teks sekaligus, teks yang nambah panjang
i.int = 0
j.int = 0
c.int = 0
n.int = 0
s.int = 0
m.int = 0
kata.int = 0
dalam.bool = false
t.str = ""
u.str = ""
kosong.str = ""
for i in range(1, 3000):
  t += str(i * 7919 % 100000) + ","
  u += char(97 + i * 31 % 26, 1)
// numbers separated by commas
for i in range(1, t.size):
  c = byte(t, i)
  if c >= 48 and c <= 57:
    n = n * 10 + c - 48
  else:
    s += n
    n = 0
print>>{s}" "{n}
// the same check written the other way round
n = 0
m = 0
for i in range(1, t.size):
  c = byte(t, i)
  if c < 48 or c > 57:
    m ^= n
    n = 0
  else:
    n = n * 10 + (c - 48)
print>>{m}" "{n}
// words
t = "  satu dua  tiga, empat 5 "
for j in range(1, 3):
  dalam = false
  for i in range(1, t.size):
    c = byte(t, i)
    if c is 32:
      dalam = false
    elif not dalam:
      dalam = true
      kata += 1
print>>{kata}" "{dalam}
// two texts, one index each way
n = 0
for i in range(1, u.size - 1):
  if byte(u, i) is byte(u, u.size - i):
    n += 1
print>>{n}
// the text changes in the outer loop
t = "a"
s = 0
for j in range(1, 40):
  for i in range(1, t.size):
    s = s * 31 + byte(t, i)
  t += char(j + 60, 1)
print>>{s}" "{t.size}
// nothing to read
n = 0
for i in range(1, kosong.size):
  n += byte(kosong, i)
print>>{n}
def jumlah(x.str, dari.int):
  k.int = 0
  h.int = 0
  for k in range(dari, x.size):
    h = h * 16777619 ^ byte(x, k)
  return h
print>>jumlah(u, 1)
print>>jumlah(u, 2990)
print>>jumlah("", 1)
