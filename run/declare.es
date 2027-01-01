// declare.nama = type, after that the bare name is enough
// declare.nama = 型、その後は名前だけで使える
// declare.nama = tipe, abis itu cukup namanya doang
declare.nama = str
declare.umur = int
declare.aktif = bool
print>>{nama}" "{umur}" "{aktif}
nama = "Ender"
umur = 17
aktif = true
print>>{nama}" "{umur}" "{aktif}

// dicampur sama cara lama, spasinya bebas
kota.str = "Bandung"
declare.kode=int   // komentar
declare . buka = bool
kode = umur + 1
print>>{kota}" "{kode}" "{buka}

// dari input, sama dipake di if dan loop
declare.siapa = str
declare.angka = int
siapa = input>>"siapa? "
angka = input
print>>{siapa}" "{angka}
declare.total = int
for i in range(4):
  total = total + i * angka
if total > 100 and siapa is "Budi":
  umur = 0
print>>{total}" "{umur}

// Declare sama variabel bukan kata kunci, jadi boleh jadi nama
declare.Declare = int
declare.variabel = int
Declare = 3
variabel = Declare + 1
print>>{Declare}" "{variabel}
