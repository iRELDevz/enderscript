// narrow arrays against limits that can be far outside the range of their elements
// 要素の範囲を大きく外れうる境界値と、幅の狭い配列との比較
// array sempit lawan batas yang bisa jauh di luar jangkauan isinya
p.int[1000] = 0
q.int[1000] = 0
z.int[1000] = 0
batas.int[16] = -2147483648, -40000, -32769, -32768, -32767, -101, -100, -99, 0, 899, 900, 32766, 32767, 32768, 200000, 2147483647

def isi(p, q, z, benih):
  x.int = benih
  for i in range(p.len):
    x = x * 1103515245 + 12345
    p[i] = x / 65536
    q[i] = i * 7919 % 1000 - 100
    z[i] = i % 256
  p[7] = -32768
  p[500] = 32767
  p[1000] = -32768

def lebih(p, b):
  n.int = 0
  for i in range(p.len):
    if p[i] > b:
      n += 1
  return n

def kurang(p, b):
  n.int = 0
  for i in range(p.len):
    if p[i] <= b:
      n += 1
  return n

def balik(p, b):
  n.int = 0
  for i in range(p.len):
    if b >= p[i]:
      n += 1
    if b < p[i]:
      n += 3
  return n

def sama(p, b):
  n.int = 0
  for i in range(p.len):
    if p[i] is b:
      n += 1
    else:
      n += 2
  return n

def antara(p, b, c):
  n.int = 0
  for i in range(p.len):
    if p[i] >= b and p[i] < c:
      n += 1
  return n

def tandai(p, z, b):
  s.int = 0
  for i in range(p.len):
    if p[i] < b:
      z[i] = 1
    else:
      z[i] = 0
  for i in range(p.len):
    s = s * 31 + z[i]
  return s

b.int = 0
isi(p, q, z, 7)
for k in range(16):
  b = batas[k]
  print>>{lebih(p, b)} "," {lebih(q, b)} "," {lebih(z, b)}
  print>>{kurang(p, b)} "," {kurang(q, b)} "," {kurang(z, b)}
  print>>{balik(p, b)} "," {balik(q, b)} "," {sama(p, b)} "," {sama(q, b)}
  print>>{antara(p, b, batas[17 - k])} "," {antara(q, b, batas[17 - k])}
for k in range(16):
  print>>{tandai(p, z, batas[k])} "," {tandai(q, z, batas[k])}
