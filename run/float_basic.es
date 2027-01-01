// creating float variables, three ways
// float 変数の 3 通りの作り方
// bikin variabel float, tiga cara
harga.float = 2.5
declare.diskon = float
diskon = 0.25
banyak.int = 3
kosong.float = 0
print>>harga
print>>diskon
print>>kosong
// hitungan, boleh campur sama int
print>>harga + diskon
print>>harga - banyak
print>>harga * banyak
print>>harga / banyak
print>>-harga
print>>{(harga + 1) * (banyak - diskon)}
total.float = 0
total = harga * banyak - diskon
print>>"total: "{total}" rupiah"
// int / int tetep dibagi bulat, baru hasilnya jadi float
total = 7 / 2
print>>total
total = 7 / 2.0
print>>total
total += 1
total -= 0.5
total *= 3
print>>total
total += banyak
print>>total
// perbandingan
if harga > 2:
  print>>"mahal"
if harga >= 2.5 and harga <= 2.5:
  print>>"pas"
if harga is 2.5:
  print>>"sama"
if harga isnot banyak:
  print>>"beda"
if not harga < 2.5:
  print>>"ga kurang"
if harga > 3 or diskon < 0.5:
  print>>"salah satu"
if banyak is 3.0:
  print>>"tiga"
