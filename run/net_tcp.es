// tcp to the local machine
// 自分のコンピュータへの tcp 通信
// tcp ke komputer sendiri
l.int = 0
port.int = 0
for i in range(50):
  port = random(20000, 32000)
  l = tcp(port)
  if l > 0:
    break
alamat.str = "127.0.0.1:" + str(port)
print>>accept(l, 0)
c.int = connect(alamat, 5000)
s.int = accept(l, 5000)
if c > 0 and s > 0:
  print>>"nyambung"
print>>send(c, "GET / HTTP/1.1")
print>>recv(s, 5000)
print>>recv(s, 5)
print>>send(s, "HTTP/1.1 200 OK")
print>>recv(c, 5000)
// yang gede nyampenya bisa kepotong-potong
p.str = ""
for i in range(5000):
  p = p + char(i * 11)
for i in range(8):
  send(s, p)
n.int = 0
h.int = 0
j.int = 0
t.str = ""
while n < 40000:
  t = recv(c, 5000)
  if t is null:
    break
  n += t.size
  for j in range(t.size):
    h = (h << 5) - h + byte(t, j)
print>>n
print>>h
close(s)
t = recv(c, 5000)
if t is "" and t isnot null:
  print>>"ditutup"
close(c)
close(l)
print>>connect(alamat, 3000)
print>>connect("bukan alamat")
