// reading and writing files. everything goes in the .ender folder to keep things tidy
// ファイルの読み書き。散らからないよう、すべて .ender フォルダに置く
// baca sama tulis file. semuanya di folder .ender biar ga berantakan
f.str = ".ender/uji file é.txt"
deletefile(f)
print>>readfile(f)
print>>filesize(f)
print>>deletefile(f)
print>>writefile(f, "halo" + char(10) + "dunia")
print>>readfile(f)
print>>filesize(f)
print>>addfile(f, "!!")
print>>addfile(f, "")
print>>readfile(f, 6)
print>>readfile(f, 2, 3)
print>>readfile(f, 100)
print>>readfile(f, 0)
print>>readfile(f, 1, 0)
print>>writefile(f, "DU", 6)
print>>writefile(f, "x", 0)
print>>readfile(f)
// di luar ujungnya: tengahnya diisi nol
print>>writefile(f, "Z", 16)
t.str = readfile(f)
print>>t.size
print>>{byte(t, 13)} " " {byte(t, 15)} " " {byte(t, 16)}
// nulis ulang yang lebih pendek
print>>writefile(f, "a")
print>>readfile(f)
print>>writefile(f, "")
t = readfile(f)
if t isnot null:
  print>>t.size
// semua byte balik sama persis
t = ""
for i in range(256):
  t = t + char(i)
writefile(f, t)
if readfile(f) is t:
  print>>"sama"
// ganti nama, yang lama ketimpa
g.str = ".ender/uji file テ.txt"
writefile(g, "lama")
print>>renamefile(f, g)
print>>filesize(f)
print>>filesize(g)
print>>renamefile(f, g)
print>>deletefile(g)
// folder
d.str = ".ender/uji folder"
print>>makefolder(d)
print>>makefolder(d)
print>>writefile(d + "/isi.txt", "di dalem")
print>>readfile(d + "/isi.txt")
print>>makefolder(d + "/isi.txt")
print>>deletefile(d + "/isi.txt")
print>>filesize(d)
print>>readfile(d)
print>>addfile(d, "x")
print>>deletefile(d)
print>>makefolder(d + "/ga ada/lagi")
print>>writefile(".ender/ga ada foldernya/x.txt", "x")
// nama yang ga bisa dipake
print>>readfile("")
print>>writefile(null, "x")
print>>writefile(".ender/a" + char(0) + "b", "x")
// yang gede: ditambah dikit-dikit, terus dibaca per bagian
deletefile(f)
for i in range(20000):
  addfile(f, "baris " + str(i) + char(10))
print>>filesize(f)
t = readfile(f)
print>>t.size
n.int = 0
p.int = 1
h.int = 0
while p <= filesize(f):
  t = readfile(f, p, 65535)
  n += 1
  for i in range(t.size):
    h = (h << 5) - h + byte(t, i)
  p += t.size
print>>n
print>>h
// tiap baris panjangnya sama: langsung loncat ke yang dicari
deletefile(f)
for i in range(1000):
  addfile(f, char(i) + char(i >> 8) + "ab")
s.int = 0
for i in range(1000):
  t = readfile(f, i * 4 - 3, 4)
  s += byte(t, 1) + (byte(t, 2) << 8) + t.size
print>>s
for i in range(1000):
  writefile(f, "Z", i * 4)
s = 0
for i in range(1000):
  if readfile(f, i * 4 - 1, 2) is "aZ":
    s += 1
print>>s
print>>filesize(f)
// dua file gantian
for i in range(50):
  addfile(f, "f")
  addfile(g, "g")
  if filesize(g) isnot i:
    print>>"salah"
print>>{filesize(f)} " " {filesize(g)}
print>>deletefile(f)
print>>deletefile(g)
