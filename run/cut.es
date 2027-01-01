// cutting and searching text. cut and find count characters, cutbyte and findbyte count bytes
// テキストの切り出しと検索。cut と find は文字単位、cutbyte と findbyte はバイト単位
// potong teks sama cari teks. cut dan find ngitung huruf, cutbyte dan findbyte ngitung byte
pesan.str = "requestedName|budi" + char(10) + "protocol|209" + char(10) + "tankIDName|agus" + char(10) + "tankIDPass|rahasia1"

def nilai.str(teks.str, kunci.str):
  p.int = find(teks, kunci)
  if p is 0:
    return "-"
  p += kunci.len
  u.int = find(teks, char(10), p)
  if u is 0:
    return cut(teks, p)
  return cut(teks, p, u - p)

print>>nilai(pesan, "tankIDName|")
print>>nilai(pesan, "protocol|")
print>>nilai(pesan, "tankIDPass|")
print>>nilai(pesan, "ga ada|")
print>>int(nilai(pesan, "protocol|")) + 1

// ujung-ujungnya
t.str = "abcdef"
print>>"[" {cut(t, 1)} "] [" {cut(t, 3)} "] [" {cut(t, 6)} "] [" {cut(t, 7)} "]"
print>>"[" {cut(t, 2, 3)} "] [" {cut(t, 2, 0)} "] [" {cut(t, 5, 9)} "] [" {cut(t, 9, 2)} "]"
n.int = 0
print>>"[" {cut(t, n)} "] [" {cut(t, n - 5, 9)} "] [" {cut(t, 4, n - 1)} "] [" {cut("", 1, 3)} "]"
print>>{find(t, "a")} " " {find(t, "ef")} " " {find(t, "x")} " " {find(t, "abcdefg")} " " {find(t, "")}
print>>{find(t, "a", 2)} " " {find(t, "c", 3)} " " {find(t, "", 7)} " " {find(t, "", 8)} " " {find(t, "a", n)}
print>>{find("", "a")} " " {find("", "")} " " {find("aaaa", "aa", 2)} " " {find("abab" + t, "abc")}

// teks kosong (null)
k.str = null
print>>cut(k, 1, 2)
print>>{find(k, "a")} " " {find(t, k)} " " {find(k, k)}
k = cut(k, 2)
if k is null:
  print>>"kosong"

// satu huruf ga selalu satu byte
j.str = "日本語 héllo 😀!"
print>>"[" {cut(j, 1, 3)} "] [" {cut(j, 6, 1)} "] [" {cut(j, 11)} "] [" {cut(j, 13)} "]"
print>>{find(j, "語")} " " {find(j, "héllo")} " " {find(j, "!")} " " {find(j, "o", 9)} " " {find(j, "o", 10)}
print>>{findbyte(j, "語")} " " {findbyte(j, "héllo")} " " {findbyte(j, "!")} " " {findbyte(j, "!", 22)}
print>>"[" {cutbyte(j, 1, 9)} "] [" {cutbyte(j, 4, 3)} "] [" {cutbyte(j, 22)} "]"
b.str = cutbyte(j, 2, 1)
print>>{b.size} " " {byte(b, 1)}

// diisi dari potongannya sendiri
t = cut(t, 2)
print>>t
t = cut(t, 2, 3) + cut(t, 1, 1) + t
print>>t
w.str = cutbyte(t, 1, 1)
u.str = w + t
print>>u
for i in range(4):
  t = cut(t, 2) + cut(t, 1, 1)
  print>>{t} " " {find(t, "f")}

// elemen array, sama angka dari potongan
a.str[3] = "x=10", "yy=-25", "zzz=1000"
jumlah.int = 0
for i in range(3):
  jumlah += int(cut(a[i], find(a[i], "=") + 1))
  a[i] = cut(a[i], 1, find(a[i], "=") - 1)
print>>{jumlah} " " {a[1]} {a[2]} {a[3]}
print>>float(cut("suhu 36.5 C", 6, 4)) * 2

// kata demi kata
kata.str = "satu dua  tiga"
i = 1
s.int = 0
while i <= kata.len:
  s = find(kata, " ", i)
  if s is 0:
    s = kata.len + 1
  print>>"<" {cut(kata, i, s - i)} ">"
  i = s + 1

// dibandingin langsung
if cut(pesan, 1, 9) is "requested":
  print>>"minta"
if cut(pesan, 1, 9) isnot "requestee":
  print>>"beda"
if cut(kata, 13, 2) is "ga" and cut(kata, 14, 2) isnot "ga" and cut(kata, 11, 4) is "tiga":
  print>>"ujung"
if cut(j, 5, 3) is "hél" and cut(j, 1, 2) is "日本" and cut(j, 12, 1) is "!":
  print>>"pas"

// kode huruf 0 juga huruf
z.str = "a" + char(0) + "b"
y.str = cut(z, 2)
print>>{find(z, char(0))} " " {find(z, "b")} " " {y.len} " " {cut(z, 3)}
