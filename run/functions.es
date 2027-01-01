// the simplest case: setting a variable outside the function
// 最も単純な例: 関数の外の変数に代入する
// yang paling sederhana: ngisi variabel di luar fungsi
declare.akujawa = str

def irel():
  akujawa = "iii"
  print>>akujawa

irel()
print>>"di luar: "{akujawa}

// dipanggil sebelum def-nya, modal sama hasilnya ditebak
print>>kali(6, 7)
print>>"3 + 4 = "{tambah(3, 4)}", "{tambah(1, tambah(2, 3))}

def tambah(a, b):
  return a + b

def kali(a.int, b.int):
  hasil.int = a * b
  return hasil

// nilai bawaan
def cekumur(umur.int = 0):
  if umur >= 17:
    return "dewasa"
  elif umur > 0:
    return "anak"
  return "belum lahir"

print>>cekumur()
print>>cekumur(5)
print>>cekumur(17)
status.str = cekumur(20)
print>>status

// jenis hasil ditulis, bool, teks
def genap.bool(n.int):
  if n % 2 is 0:
    return true
  return false

if genap(4) is true and genap(5) is false:
  print>>"genap beres"
ya.bool = genap(10)
print>>ya

def sapa(nama, tanda = "!"):
  print>>"halo "{nama}{tanda}

sapa("Ender")
sapa(status, "?")
sapa(null)

// return doang, sama variabel dalam yang namanya sama kayak di luar
x.int = 100
def cek(n):
  x.int = n * 2
  if x > 10:
    print>>"besar "{x}
    return
  print>>"kecil "{x}

cek(3)
cek(30)
print>>x

// array punya fungsi selalu mulai dari awal lagi
def jumlah(a, b, c):
  isi.int[4] = a, b, c
  isi[4] = isi[4] + 1
  total.int = 0
  for i in range(isi.len):
    total = total + isi[i]
  return total

print>>jumlah(1, 2, 3)
print>>jumlah(10, 20, 30)

// declare, loops, takedata di dalam fungsi
def bertahap(n):
  declare.k = int
  i.int = 0
  loops(2):
    for i in range(n):
      k = k + i
      if k > 12:
        break
  print>>"bertahap "{k}

bertahap(3)
bertahap(5)

def susun(n):
  loops(adv,
  start.adv
  2(
  n = n + adv.takedata
  print>>n
  )
  3(
  if n > 20:
    break.adv
  n = n * 2
  )
  stop.adv
  )
  return n

print>>"susun "{susun(1)}
print>>"susun "{susun(30)}

// hasilnya ga dipake, fungsinya tetep jalan
hitung.int = 0
def naik():
  hitung = hitung + 1
  return hitung

naik()
naik()
hitung = hitung * 10 + naik()
print>>hitung
nilai.int[3] = 0
nilai[2] = naik()
nilai[1] = nilai[2] + naik()
print>>{nilai[1]}" "{nilai[2]}" "{nilai[3]}
show>>"selesai"{naik()}
print>>""
