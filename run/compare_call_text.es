// the text on the left is read first, even if the function on the right changes it
// 右側の関数が内容を変えても、左側のテキストを先に読む
// teks di kiri dibaca duluan, biarpun fungsi di kanan ngubah isinya
nama.str = "awal"
isi.str = "a"
n.int = 0

def ganti():
  nama = "baru"
  n += 1
  return "baru"

if nama == ganti():
  print>>"salah"
else:
  print>>"bener " {nama}
if nama == ganti():
  print>>"bener " {n}
else:
  print>>"salah"

nama = "awal"
if nama != ganti():
  print>>"bener " {nama}
else:
  print>>"salah"

def tambah():
  isi = isi + "a"
  return isi

for i in range(3):
  if isi == tambah():
    print>>"salah " {i}
  else:
    print>>"bener " {isi}

nama = "awal"
if ganti() == nama:
  print>>"bener " {nama}
else:
  print>>"salah"
print>>n
