// ENet written in EnderScript: server and client in one program, also over a bad network
// EnderScript で書いた ENet: 1 つのプログラムでサーバーとクライアントを動かし、品質の悪いネットワークでも確認する
// ENet yang ditulis pake EnderScript: server sama client di satu program, juga di jaringan jelek
use>>"use/enet.es"
// server sama client di satu program, nyambung ke diri sendiri
declare.port = int
declare.jalur = int
declare.p = int
declare.q = int
declare.k = int
declare.urut = int
declare.kirim = int
declare.salah = int
declare.hilang = int
declare.mulai = int
declare.tahan = str
declare.d = str
declare.catat = str

def cari.int():
  n.int = 0
  while true:
    n = random(20000, 45000)
    if enet_open(n, 5, 3):
      return n

// nunggu kejadian jenis ini, yang lain dicatet
def tunggu.bool(jenis.int):
  mulai = time()
  while time() - mulai < 20000:
    k = enet_service(50)
    if k is jenis:
      return true
    if k > 0:
      catat += str(k)
  return false

def isi.str(n.int, panjang.int):
  s.str = str(n) + ":"
  x.uint = n * 40503 + 1
  while s.size < panjang:
    x = x * 1664525 + 1013904223
    s += char(97 + int(x >> 28))
  return s

def ukuran.int(n.int):
  if n % 25 is 0:
    return 60000
  if n % 7 is 0:
    return 5000
  return n % 40 + 5

// perantara: ada yang ilang, dobel, sama kebalik urutannya
def terus():
  d.str = ""
  tuju.str = "127.0.0.1:" + str(port)
  while true:
    d = recv(jalur, 0)
    if d is null:
      return
    if random(1, 100) <= hilang:
      continue
    if random(1, 100) <= 15 and tahan.size is 0:
      tahan = d
      continue
    send(jalur, d, tuju)
    if random(1, 100) <= 10:
      send(jalur, d, tuju)
    if tahan.size > 0:
      send(jalur, tahan, tuju)
      tahan = ""

port = cari()

// crc32 sama kompresi
print>>{~e_crc_more(0xFFFFFFFF, "123456789")}
d = ""
for i in range(1, 60):
  d += "action|input" + char(10) + "|text|halo " + str(i % 7)
print>>{d.size} " jadi " {enet_pack(d).size}
if enet_unpack(enet_pack(d), 4096) is d:
  print>>"balik lagi"
print>>{enet_pack("abc").size} " " {enet_unpack("ngawur", 4096).size}

// nyambung, tiga cara kirim, pesan panjang, putus
p = enet_connect("127.0.0.1:" + str(port), 2, 77)
print>>{tunggu(1)} " " {enet.peer} " " {enet.value}
print>>{tunggu(1)} " " {enet.peer} " " {enet.value}
q = enet.peer
print>>{enet_send(p, 0, "pasti nyampe", 1)} " " {enet_send(p, 1, "boleh ilang", 0)} " " {enet_send(p, 1, "ga urut", 2)} " " {enet_send(p, 2, "ga ada kanalnya", 1)}
loops(3):
  tunggu(3)
  print>>{enet.peer} " " {enet.channel} " " {enet.data}
enet_send(q, 1, isi(1, 100000), 1)
enet_send(q, 0, isi(2, 9000), 8)
loops(2):
  tunggu(3)
  print>>{enet.peer} " " {enet.channel} " " {enet.data.size}
  if enet.data is isi(2 - enet.channel, enet.data.size):
    print>>"utuh"
enet_broadcast(0, "buat semua", 1)
loops(2):
  tunggu(3)
  print>>{enet.data}
enet_send(p, 0, "terakhir", 1)
enet_disconnect_later(p, 5)
print>>{tunggu(3)} " " {enet.data}
print>>{tunggu(2)} " " {enet.peer} " " {enet.value}
print>>{tunggu(2)} " " {enet.peer} " " {enet.value}

// jaringan jelek, pake checksum sama kompresi
enet_checksum(true)
enet_compress(true)
jalur = udp(0)
d = "x"
send(jalur, d, "127.0.0.1:" + str(port))
recv(e_host.sock, 1000)
d = sender()
hilang = 10
p = enet_connect(d, 2, 9)
// 10% ilang: enam kali gagal berturut-turut itu kadang kejadian, jangan sampai diputus gara-gara itu
enet_timeout(p, 1048576, 60000, 60000)
mulai = time()
while urut < 40 and time() - mulai < 60000:
  terus()
  k = enet_service(1)
  if k is 1:
    enet_timeout(enet.peer, 1048576, 60000, 60000)
  if k is 2:
    print>>"putus"
    break
  if k is 3 and enet.channel is 0:
    urut += 1
    if enet.data isnot isi(urut, ukuran(urut)):
      salah += 1
  if kirim < 40 and enet_connected(p):
    kirim += 1
    enet_send(p, 0, isi(kirim, ukuran(kirim)), 1)
    enet_send(p, 1, isi(kirim, 30), 0)
print>>"urut " {urut} " salah " {salah}

// yang di sana ilang: putus sendiri
enet_timeout(p, 2, 100, 300)
enet_send(p, 0, "ga bakal nyampe", 1)
while enet_service(50) isnot 2:
  if time() - mulai > 90000:
    break
print>>"ilang " {enet.kind}

// paket ngawur ga boleh bikin berhenti
enet_checksum(false)
enet_compress(false)
def acak.str():
  a.int = random(1, 5)
  if a is 1:
    return char(random(0, 3), 4)
  if a is 2:
    return char(random(-2000000000, 2000000000), 4)
  if a is 3:
    return char(-1, 4)
  if a is 4:
    return char(random(0, 3), 2) + char(random(0, 3), 2)
  return char(random(500, 70000), 4)
for i in range(1, 5000):
  d = char(random(0, 6) | (random(0, 3) << 12) | 32768, 2) + char(random(0, 65535), 2)
  if i % 20 is 0:
    d = char(0x8FFF, 2) + char(1, 2)
  loops(random(1, 3)):
    k = random(1, 13)
    d += char(k | (random(0, 3) << 6)) + char(random(0, 3)) + char(random(0, 5), 2)
    if k is 2 and i % 2 is 0:
      d += char(random(0, 9), 2) + char(0xFFFF, 2) + char(1392, 4) + char(65536, 4) + char(2, 4)
    loops(random(0, 11)):
      d += acak()
  send(jalur, d, "127.0.0.1:" + str(port))
  e_handle(d, "127.0.0.1:" + str(port))
  while enet_service(0) isnot 0:
    k = 0
enet_close()
print>>{e_pool.outused} " " {e_pool.inused}
print>>{enet_open(port, 2, 2)}
p = enet_connect("localhost:" + str(port), 2, 1)
print>>{tunggu(1)} " " {tunggu(1)}

// yang boleh ilang ga kesusul yang pasti nyampe, walau dikirim barengan
enet_throttle(p, 5000, 2, 0)
urut = 0
for i in range(1, 30):
  enet_send(p, 0, "pasti", 1)
  enet_send(p, 0, "boleh ilang", 0)
while urut < 60 and tunggu(3):
  urut += 1
print>>{urut}

// yang udah di-reset ga dapet kejadian lagi
loops(3):
  enet_send(p, 0, "antri", 1)
print>>{tunggu(3)} " " {enet.data}
enet_reset(enet.peer)
print>>{enet_service(50)}
