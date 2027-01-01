// both if branches write the same array: the stores in else must not be swapped with those in the true branch
// if の両方の分岐が同じ配列に書き込む: else 側の書き込みを真の側と取り違えてはいけない
// dua cabang if ngisi array yang sama: yang di else ga boleh ketuker sama yang di cabang benar
a.int[200] = 0
b.int[200] = 0
t.int[202] = 0
f.float[200] = 0.0

// panjang urutan bersama paling panjang, satu baris doang
def lcs(a, b, t):
  u.int = 0
  v.int = 0
  for j in range(202):
    t[j] = 0
  for i in range(200):
    u = 0
    for j in range(200):
      v = t[j + 1]
      if a[i] is b[j]:
        t[j + 1] = u + 1
      else:
        if t[j] > v:
          t[j + 1] = t[j]
      u = v
  return t[201]

// ongkos ngedit: tiga pilihan, isinya dipake lagi di putaran berikutnya
def edit(a, b, t):
  u.int = 0
  v.int = 0
  for j in range(201):
    t[j] = j - 1
  for i in range(200):
    u = t[1]
    t[1] = i
    for j in range(200):
      v = t[j + 1]
      if a[i] is b[j]:
        t[j + 1] = u
      else:
        if u <= v and u <= t[j]:
          t[j + 1] = u + 1
        else:
          if v < t[j]:
            t[j + 1] = v + 1
          else:
            t[j + 1] = t[j] + 1
      u = v
  return t[201]

// if yang mahal ga dilebur. isinya bisa berubah di cabang benar, jadi yang kebaca di atas udah basi
def basi(a, b):
  y.int = 0
  for k in range(200):
    y = y + a[k]
    if b[k] % 3 is 1:
      a[k] = y / 3 + b[k]
      b[k] = y * 7
    else:
      y = y * 5 + b[k] / 7
      y = y * 3 + b[k] / 9
    if b[k] > 50:
      a[k] = 77
  return y

// else baca elemen yang barusan disimpan sebelum if, cabang benar nimpa elemen yang sama
def timpa(a, b):
  s.int = 0
  for k in range(2, 199):
    a[k] = b[k] + k
    if b[k - 1] % 2 is 0:
      a[k] = b[k + 1] * 3
      s = s + a[k]
    else:
      s = s * 3 + a[k] - a[k - 1]
      a[k + 1] = a[k]
    s = s + a[k] * 5 + a[k + 1]
  return s

// index lain yang bisa aja sama
def nabrak(a, b, h):
  s.int = 0
  for k in range(200):
    a[h] = k
    if b[k] > 40:
      a[k] = s
    else:
      a[k] = a[h] + 1
      s = s + a[h]
    s = s * 7 + a[h]
  return s

def pecahan(f, a):
  x.float = 0.0
  for k in range(2, 200):
    if a[k] > 3:
      f[k] = f[k - 1] * 0.5 + 1.0
    else:
      if f[k - 1] > x:
        f[k] = f[k - 1] - 0.25
        x = f[k]
      else:
        f[k] = x + 0.125
    x = x * 0.5 + f[k]
  return x

def isi(a, b, c, m):
  x.int = c
  for i in range(200):
    x = x * 1103515245 + 12345
    a[i] = x / 65536 % m
    x = x * 1103515245 + 12345
    b[i] = x / 65536 % m

def jumlah(a):
  s.int = 0
  for i in range(a.len):
    s = s * 31 + a[i]
  return s

for c in range(6):
  isi(a, b, c * 77, c * c * 2 + 1)
  print>>{lcs(a, b, t)} "," {jumlah(t)}
  print>>{edit(a, b, t)} "," {jumlah(t)}
  print>>{pecahan(f, a)}
  print>>{basi(a, b)} "," {jumlah(a)} "," {jumlah(b)}
  isi(a, b, c * 78, c * 40)
  print>>{timpa(a, b)} "," {jumlah(a)}
  print>>{nabrak(a, b, c * 30)} "," {jumlah(a)}
