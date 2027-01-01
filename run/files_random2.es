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
p = 1
n = 0
while p <= filesize(".ender/acak a.txt"):
  t = readfile(".ender/acak a.txt", p, 1)
  n = (n << 3) - n + byte(t, 1) + t.size
  p += t.size
print>>n
print>>p
n = 0
for i13 in range(26):
  o = addfile(".ender/acak a.txt", str(i13) + "")
print>>o
p = 1
n = 0
while p <= filesize(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t"):
  t = readfile(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t", p, 7)
  n = (n << 3) - n + byte(t, 1) + t.size
  p += t.size
print>>n
print>>p
n = 0
print>>deletefile(".ender/acak a.txt")
for i26 in range(26):
  o = addfile(".ender/acak a.txt", str(i26) + "")
print>>o
p = 1
n = 0
while p <= filesize(".ender/acak a.txt"):
  t = readfile(".ender/acak a.txt", p, 99999)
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
t = readfile(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t")
print>>t.size
if t is null:
  print>>"kosong"
for i47 in range(1, t.size, 7):
  n = (n << 3) - n + byte(t, i47)
print>>n
n = 0
print>>writefile(".ender/acak b.txt", "2c1", 300)
t = readfile(".ender/acak a.txt")
print>>t.size
if t is null:
  print>>"kosong"
for i56 in range(1, t.size, 7):
  n = (n << 3) - n + byte(t, i56)
print>>n
n = 0
print>>renamefile(".ender/acak b.txt", ".ender/acak a.txt")
for i65 in range(13):
  o = addfile(".ender/acak a.txt", str(i65) + "a")
print>>o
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
print>>deletefile(".ender/acak a.txt")
p = 1
n = 0
while p <= filesize(".ender/acak a.txt"):
  t = readfile(".ender/acak a.txt", p, 99999)
  n = (n << 3) - n + byte(t, 1) + t.size
  p += t.size
print>>n
print>>p
n = 0
for i94 in range(2):
  o = addfile(".ender/acak b.txt", str(i94) + "c233bc2dc22 fc232331")
print>>o
print>>filesize(".ender/acak ü テ.txt")
p = 1
n = 0
while p <= filesize(".ender/acak b.txt"):
  t = readfile(".ender/acak b.txt", p, 100)
  n = (n << 3) - n + byte(t, 1) + t.size
  p += t.size
print>>n
print>>p
n = 0
print>>writefile(".ender/acak a.txt", "", 40)
print>>filesize(".ender/acak b.txt")
for i109 in range(20):
  o = addfile(".ender/acak b.txt", str(i109) + "f")
print>>o
print>>filesize(".ender/acak a.txt")
t = readfile(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t", 3, -1)
print>>t.size
if t is null:
  print>>"kosong"
print>>renamefile(".ender/acak ü テ.txt", ".ender/acak b.txt")
p = 1
n = 0
while p <= filesize(".ender/acak a.txt"):
  t = readfile(".ender/acak a.txt", p, 100)
  n = (n << 3) - n + byte(t, 1) + t.size
  p += t.size
print>>n
print>>p
n = 0
for i124 in range(26):
  o = addfile(".ender/acak a.txt", str(i124) + "a2 bbbd 1 de2f221bea")
print>>o
for i127 in range(14):
  o = addfile(".ender/acak a.txt", str(i127) + " ")
print>>o
deletefile(".ender/acak a.txt")
deletefile(".ender/acak b.txt")
deletefile(".ender/acak ü テ.txt")
deletefile(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t")
