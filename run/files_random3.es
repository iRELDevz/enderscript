// random order, expected results computed with python
// ランダムな順序。期待結果は python で計算
// urutan acak, jawabannya dihitung pake python
deletefile(".ender/acak a.txt")
deletefile(".ender/acak b.txt")
deletefile(".ender/acak ü テ.txt")
deletefile(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t")
deletefile(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t")
t.str = ""
n.int = 0
p.int = 0
o.bool = false
print>>renamefile(".ender/acak a.txt", ".ender/acak a.txt")
p = 1
n = 0
while p <= filesize(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t"):
  t = readfile(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t", p, 100)
  n = (n << 3) - n + byte(t, 1) + t.size
  p += t.size
print>>n
print>>p
n = 0
t = readfile(".ender/acak ü テ.txt")
print>>t.size
if t is null:
  print>>"kosong"
for i14 in range(1, t.size, 7):
  n = (n << 3) - n + byte(t, i14)
print>>n
n = 0
for i22 in range(12):
  o = addfile(".ender/acak ü テ.txt", str(i22) + "d")
print>>o
t = readfile(".ender/acak a.txt", 3, 2)
print>>t.size
if t is null:
  print>>"kosong"
for i26 in range(19):
  o = addfile(".ender/acak a.txt", str(i26) + "ebb321 32bc3ae ed2c31 efadff2d3ae eabadddf2b31 fadc33bdbcbbbedebc 1c21bc3d2bc2bfb2bfbead2f faeebf ca")
print>>o
print>>deletefile(".ender/acak a.txt")
for i30 in range(29):
  o = addfile(".ender/acak a.txt", str(i30) + "dc2 1bbedc3a321da2 c")
print>>o
p = 1
n = 0
while p <= filesize(".ender/acak a.txt"):
  t = readfile(".ender/acak a.txt", p, 1)
  n = (n << 3) - n + byte(t, 1) + t.size
  p += t.size
print>>n
print>>p
n = 0
print>>renamefile(".ender/acak a.txt", ".ender/acak a.txt")
print>>writefile(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t", "acce23dbefe2cf31c 2a")
t = "eab"
t = t + t
t = t + t
t = t + t
t = t + t
t = t + t
t = t + t
t = t + t
t = t + t
t = t + t
t = t + t
t = t + t
t = t + t
t = t + t
t = t + t
print>>addfile(".ender/acak a.txt", t)
p = 1
n = 0
while p <= filesize(".ender/acak ü テ.txt"):
  t = readfile(".ender/acak ü テ.txt", p, 99999)
  n = (n << 3) - n + byte(t, 1) + t.size
  p += t.size
print>>n
print>>p
n = 0
p = 1
n = 0
while p <= filesize(".ender/acak a.txt"):
  t = readfile(".ender/acak a.txt", p, 65535)
  n = (n << 3) - n + byte(t, 1) + t.size
  p += t.size
print>>n
print>>p
n = 0
for i78 in range(3):
  o = addfile(".ender/acak a.txt", str(i78) + "1ae")
print>>o
for i81 in range(3):
  o = addfile(".ender/acak a.txt", str(i81) + "")
print>>o
print>>writefile(".ender/acak a.txt", "3ca3d2f bebcbc11bd 3")
for i85 in range(7):
  o = addfile(".ender/acak a.txt", str(i85) + "")
print>>o
print>>writefile(".ender/acak ü テ.txt", "ebcc33e3caeb1b  1c21")
t = readfile(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t", -1, 50)
print>>t.size
if t is null:
  print>>"kosong"
print>>writefile(".ender/acak b.txt", "c1ca ef cca22deefdcfe121e cddaefaa 2babab bb2beee ec3cecc2  3f2adaa22e331aeba32d 1aca1e2debbfabd2d 3")
t = readfile(".ender/acak a.txt")
print>>t.size
if t is null:
  print>>"kosong"
for i91 in range(1, t.size, 7):
  n = (n << 3) - n + byte(t, i91)
print>>n
n = 0
print>>writefile(".ender/acak a.txt", "", 2)
deletefile(".ender/acak a.txt")
deletefile(".ender/acak b.txt")
deletefile(".ender/acak ü テ.txt")
deletefile(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t")
