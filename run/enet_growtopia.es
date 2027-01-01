// packets of a Growtopia client: 6 bytes in front, a random number, random ^ port, and a number that may not repeat
// Growtopia クライアントのパケット: 先頭に 6 バイト。乱数、乱数 ^ ポート、続けて同じ値にならない番号
// paket dari client growtopia: 6 byte di depan, isinya acak, acak ^ port, sama nomor yang ga boleh kembar
use>>"use/enet.es"
declare.port = int
declare.jalur = int
declare.p = int
declare.n = int
declare.mulai = int
declare.cara = int
declare.d = str
declare.c = uint

def hex.str(s.str):
  a.str = ""
  k.str = "0123456789abcdef"
  for i in range(1, s.len / 2):
    a += char((find(k, s[i * 2 - 1]) - 1) * 16 + find(k, s[i * 2]) - 1, 1)
  return a

// perantara yang nambahin 6 byte itu. cara 1 = bener, 2 = portnya salah, 3 = nomornya kembar terus
def terus():
  x.int = 0
  s.str = ""
  while true:
    s = recv(jalur, 0)
    if s is null:
      return
    x = random(0, port)
    if cara isnot 3:
      n = n % 60000 + 1
    if cara is 2:
      s = char(x, 2) + char(x ^ port ^ 1, 2) + char(n, 2) + s
    else:
      s = char(x, 2) + char(x ^ port, 2) + char(n, 2) + s
    send(jalur, s, "127.0.0.1:" + str(port))

def tunggu.bool(jenis.int, ms.int):
  k.int = 0
  mulai = time()
  while time() - mulai < ms:
    terus()
    k = enet_service(1)
    if k is jenis:
      return true
  return false

port = random(20000, 45000)
while not enet_open(port, 4, 2):
  port = random(20000, 45000)

// direkam dari ENet C 1.3.18 punya growtopia
enet_checksum(true)
enet_compress(true)
enet_growtopia(true)
e_handle(hex("09eee5e8b25dcfff328334c40134837b88b1fdf1df576b939eeefcbc0a3e8a642656d33b6bf1706f019c98"), "127.0.0.1:9")
print>>{e_peer[1].state} " " {e_peer[1].channels} " " {e_peer[1].mtu} " " {e_peer[1].value}
e_handle(hex("09eee5e8b25dcfff328334c40134837b88b1fdf1df576b9e9eeefcbc0a3e8a642656d33b6bf1706f019c98"), "127.0.0.1:10")
print>>{e_peer[2].state}
enet_growtopia(false)
e_handle(hex("cfff3273bad86ba6837b88b1fdf1df576b939eeefcbc0a3e8a642656d339f8225bd038e3c9a7"), "127.0.0.1:11")
print>>{e_peer[2].state} " " {e_peer[2].channels}
enet_reset(1)
enet_reset(2)

// servernya
enet_checksum(false)
enet_growtopia(true)
jalur = udp(0)
d = "x"
send(jalur, d, "127.0.0.1:" + str(port))
recv(e_host.sock, 1000)
d = sender()
cara = 1
p = enet_connect(d, 2, 7)
print>>{tunggu(1, 20000)} " " {tunggu(1, 20000)}
enet_send(p, 1, "halo", 1)
print>>{tunggu(3, 20000)} " " {enet.data} " " {enet.channel}
cara = 2
enet_send(p, 1, "portnya salah", 1)
print>>{tunggu(3, 200)}
cara = 1
print>>{tunggu(3, 20000)} " " {enet.data}
cara = 3
enet_send(p, 1, "mungkin nyampe", 1)
tunggu(3, 500)
enet_send(p, 1, "kembar", 1)
print>>{tunggu(3, 200)}
cara = 1
while tunggu(3, 20000):
  if enet.data is "kembar":
    break
print>>{enet.data}
enet_close()

// clientnya: yang dikirim dicek langsung
port = 40000
jalur = 0
while jalur is 0:
  port += 1
  jalur = udp(port)
print>>{enet_open(0, 1, 2)}
enet_checksum(true)
enet_compress(false)
p = enet_connect("127.0.0.1:" + str(port), 2, 7)
loops(2):
  d = null
  mulai = time()
  while d is null and time() - mulai < 20000:
    enet_service(1)
    d = recv(jalur, 0)
  print>>{d.size} " " {byte(d, 1, 2) ^ byte(d, 3, 2) ^ port} " " {byte(d, 5, 2) & 0x0C20} " " {byte(d, 5, 2) & 0x920D}
  if byte(d, 5, 2) isnot n:
    print>>"nomornya baru"
  n = byte(d, 5, 2)
  c = e_crc_more(0xFFFFFFFF, cutbyte(d, 1, 10) + char(0, 4) + cutbyte(d, 15))
  if ~c is uint(byte(d, 11, 4)):
    print>>"checksumnya cocok"
