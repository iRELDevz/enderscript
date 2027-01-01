// udp to the local machine
// 自分のコンピュータへの udp 通信
// udp ke komputer sendiri
a.int = 0
port.int = 0
for i in range(50):
  port = random(20000, 32000)
  a = udp(port)
  if a > 0:
    break
b.int = udp(0)
c.int = udp(port)
if a > 0 and b > 0 and c is 0:
  print>>"buka"
tujuan.str = "127.0.0.1:" + str(port)
print>>recv(a, 0)
print>>recv(a, 5)
print>>send(b, "halo", tujuan)
t.str = recv(a, 5000)
print>>t
asal.str = sender()
print>>send(a, "balas " + t, asal)
print>>recv(b, 5000)
if sender() is tujuan:
  print>>"dari sana"
// isinya boleh apa aja, sama panjang
p.str = ""
for i in range(1200):
  p = p + char(i * 7)
print>>send(b, p, "localhost:" + str(port))
q.str = recv(a, 5000)
print>>q.size
if q is p:
  print>>"sama"
print>>send(b, "", tujuan)
q = recv(a, 5000)
if q isnot null:
  print>>q.size
// urut
for i in range(20):
  send(b, str(i), tujuan)
n.int = 0
for i in range(20):
  n += int(recv(a, 5000))
print>>n
// alamat yang salah
print>>send(b, "x", "bukan alamat")
print>>send(b, "x", "1.2.3:80")
print>>send(b, "x", "1.2.3.400:80")
print>>send(b, "x", "1.2.3.4:99999")
print>>udp(-1)
print>>udp(70000)
close(a)
close(b)
a = udp(port)
if a > 0:
  print>>"bisa lagi"
