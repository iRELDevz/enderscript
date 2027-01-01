// return from inside nested loops: leaves all loops at once
// 入れ子ループの中からの return: すべてのループを一度に抜ける
// return dari dalam loop bersarang: keluar dari semua loop sekaligus
g.int = 7
a.int[64] =
x.int = 0
for x in range(64):
  a[x] = x * 11 % 5

// loop dalemnya selalu sama tiap putaran, tapi yang dibalikin hasil panggilan di loop luar
def kali.int(n.int):
  if n > 1000:
    return kali(n - 1)
  return n * 7

def pindah.int(n.int):
  if n > 2000:
    return pindah(n - 1)
  k.int = 0
  h.int = 0
  for i in range(2):
    h = kali(n)
    for k in range(12):
      if k is n + 3:
        return h - n
  return 1

// jumlahan yang belum kelar pas keluar
def jumlah.int(p.int):
  if p > 50:
    return jumlah(p - 60)
  s.int = 0
  k.int = 0
  for i in range(2):
    for k in range(16):
      if g > i:
        return k * 100 + s
      s = s - g
  return 1

// nyari, terus isi arraynya pas ketemu
def cari.int(p.int, q.int):
  k.int = 0
  for j in range(8):
    for k in range(12):
      if j - 1 is a[k] * q:
        a[k] = p
        return j * 100 + k
  return -1

// keluarnya di loop ketiga
def tiga.int(p.int):
  j.int = 0
  k.int = 0
  s.int = 0
  for i in range(5):
    for j in range(8):
      for k in range(40):
        s = s + a[k]
        if s > p:
          return i * 10000 + j * 100 + k
  return s

for x in range(4):
  print>>{pindah(x)}" "{jumlah(x)}" "{cari(x, x - 1)}" "{tiga(x * 170)}
g = -7
print>>{jumlah(3)}" "{tiga(100000)}
