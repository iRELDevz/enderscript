type pemain[100]:
  nama.str = "tamu"
  gems.int = 0
  level.int = 1
  kaya.bool = false
  uang.float = 1.5

type server:
  nama.str = "GTPS"
  port.int = 17091
  ramai.int

print>>pemain[1].nama
pemain[1].nama = "budi"
pemain[1].gems += 50
pemain[2].level = pemain[1].gems * 2
print>>{pemain[1].nama}" punya "{pemain[1].gems}
print>>{pemain[2].nama}" "{pemain[2].level}" "{pemain[3].level}
print>>pemain.len
print>>pemain[1].nama.len
print>>server.nama
print>>server.port
server.ramai += 3
print>>server.ramai
def naik(n.int):
  pemain[n].level += 1
  if pemain[n].level > 1:
    pemain[n].kaya = true
  server.ramai += 1
naik(3)
naik(pemain[3].level + 2)
print>>pemain[3].level
print>>{pemain[pemain[3].level * 2].kaya}{pemain[5].kaya}
print>>server.ramai
print>>pemain[100].uang + 1.0
jumlah.int = 0
for i in range(100):
  jumlah += pemain[i].level
print>>jumlah
use.int = 3
type.int = 5
print>>use + type
def ganda.int(a.int[]):
  return a[1] + a[2]
print>>ganda(pemain.gems)
type tas[2]:
  len.str = "abc"
  // yang di sini cuma catatan

  isi.int = 2 // dua
print>>{tas.len.len}{tas[2].len}{tas[2].len.len}{tas[1].isi}
