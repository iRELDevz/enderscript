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
print>>filesize(".ender/acak b.txt")
for i5 in range(5):
  o = addfile(".ender/acak b.txt", str(i5) + "aea1cd2 cffbb2e21dddbbd2132bbdfbb31b2be12bf2a 332dd31 c aaa1af be231a1bce2ba1f 3aa1caadb1b 1bcdedbcc")
print>>o
p = 1
n = 0
while p <= filesize(".ender/acak b.txt"):
  t = readfile(".ender/acak b.txt", p, 1)
  n = (n << 3) - n + byte(t, 1) + t.size
  p += t.size
print>>n
print>>p
n = 0
print>>writefile(".ender/acak b.txt", "")
p = 1
n = 0
while p <= filesize(".ender/acak a.txt"):
  t = readfile(".ender/acak a.txt", p, 99999)
  n = (n << 3) - n + byte(t, 1) + t.size
  p += t.size
print>>n
print>>p
n = 0
t = "qab"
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
print>>addfile(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t", t)
for i43 in range(20):
  o = addfile(".ender/acak a.txt", str(i43) + "ad3")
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
  t = readfile(".ender/acak a.txt", p, 7)
  n = (n << 3) - n + byte(t, 1) + t.size
  p += t.size
print>>n
print>>p
n = 0
print>>writefile(".ender/acak a.txt", "33 bebf13aa1c1 2b aba cae3ec2bba2 2bc1d23ff1dd13 3 2d bd3eff d22fdefdcfce21ee1db13beecae3  223  b12f", 2)
print>>deletefile(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t")
print>>deletefile(".ender/acak a.txt")
for i67 in range(30):
  o = addfile(".ender/acak b.txt", str(i67) + "3effbeccf a13b2 dd3a")
print>>o
print>>writefile(".ender/acak a.txt", "abaaf11e 2bd2f2d3a3c")
for i71 in range(3):
  o = addfile(".ender/acak b.txt", str(i71) + "a22")
print>>o
print>>writefile(".ender/acak a.txt", "1db211  31bfcb1de2fe", 1)
print>>writefile(".ender/acak a.txt", "daa", -5)
p = 1
n = 0
while p <= filesize(".ender/acak a.txt"):
  t = readfile(".ender/acak a.txt", p, 65535)
  n = (n << 3) - n + byte(t, 1) + t.size
  p += t.size
print>>n
print>>p
n = 0
for i85 in range(1):
  o = addfile(".ender/acak b.txt", str(i85) + "c1bf32d    adda3d  bb2c23f3232cce1cb2bba e ec2d1a 1  efabdea23beeb1 d fbae feeaeefbda121bf a3 ed2c3d")
print>>o
print>>writefile(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t", "f3ebaa2d 2ead f12f 2")
t = readfile(".ender/acak a.txt")
print>>t.size
if t is null:
  print>>"kosong"
for i89 in range(1, t.size, 7):
  n = (n << 3) - n + byte(t, i89)
print>>n
n = 0
print>>writefile(".ender/acak a.txt", "")
print>>writefile(".ender/acak a.txt", " b21d3de12 fb2a2cccc")
t = readfile(".ender/acak a.txt")
print>>t.size
if t is null:
  print>>"kosong"
for i99 in range(1, t.size, 7):
  n = (n << 3) - n + byte(t, i99)
print>>n
n = 0
print>>deletefile(".ender/acak b.txt")
print>>writefile(".ender/acak ü テ.txt", "")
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
print>>addfile(".ender/acak ü テ.txt", t)
p = 1
n = 0
while p <= filesize(".ender/acak a.txt"):
  t = readfile(".ender/acak a.txt", p, 1)
  n = (n << 3) - n + byte(t, 1) + t.size
  p += t.size
print>>n
print>>p
n = 0
print>>writefile(".ender/acak a.txt", "")
print>>writefile(".ender/acak ü テ.txt", "c ecbe1be12ca1 2bd1b")
t = readfile(".ender/acak a.txt")
print>>t.size
if t is null:
  print>>"kosong"
for i134 in range(1, t.size, 7):
  n = (n << 3) - n + byte(t, i134)
print>>n
n = 0
print>>writefile(".ender/acak a.txt", "1c1", 5)
print>>renamefile(".ender/acak a.txt", ".ender/acak a.txt")
for i144 in range(6):
  o = addfile(".ender/acak a.txt", str(i144) + "d3d 323b1caccafd1  f")
print>>o
print>>renamefile(".ender/acak a.txt", ".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t")
print>>writefile(".ender/acak a.txt", "fa312ee2fd1 bad db2 adcae1cb 2b ac3efbff 2c3ffa 31be be2e22bfbda2bda1 22e11 be1f3decedbcc3 bf 1d2 c2")
for i149 in range(20):
  o = addfile(".ender/acak a.txt", str(i149) + "b3f")
print>>o
print>>writefile(".ender/acak ü テ.txt", "")
for i153 in range(23):
  o = addfile(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t", str(i153) + "b")
print>>o
p = 1
n = 0
while p <= filesize(".ender/acak a.txt"):
  t = readfile(".ender/acak a.txt", p, 100)
  n = (n << 3) - n + byte(t, 1) + t.size
  p += t.size
print>>n
print>>p
n = 0
deletefile(".ender/acak a.txt")
deletefile(".ender/acak b.txt")
deletefile(".ender/acak ü テ.txt")
deletefile(".ender/acak xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.t")
