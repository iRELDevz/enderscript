// loops that check a guard every round (i <= m, j > hi, ..) whose result rarely changes
// 結果がめったに変わらないガード条件 (i <= m, j > hi, ..) を毎周調べるループ
// loop yang tiap putarannya ngecek penjaga (i <= m, j > hi, ..) yang jawabannya jarang ganti
a.int[600] = 0
t.int[600] = 0
w.int[600] = 0
f.float[600] = 0.0
g.float[600] = 0.0

def isi(a, w, f, c):
  x.int = c
  for i in range(a.len):
    x = x * 1103515245 + 12345
    a[i] = x / 65536
    if c is 0:
      a[i] = i
    if c is 1:
      a[i] = 600 - i
    if c is 2:
      a[i] = i % 3
    w[i] = x / 3
    f[i] = float(a[i]) / 8.0

def jumlah(a):
  s.int = 0
  for i in range(a.len):
    s = s * 31 + a[i]
  print>>s

def gabung(a, t, lo, m, hi):
  i.int = lo
  j.int = m + 1
  for k in range(lo, hi):
    if j > hi:
      t[k] = a[i]
      i += 1
    else:
      if i <= m and a[i] <= a[j]:
        t[k] = a[i]
        i += 1
      else:
        t[k] = a[j]
        j += 1
  for k in range(lo, hi):
    a[k] = t[k]

//isinya 32 bit, penjaganya < sama kebalik
def lebar(a, t, lo, m, hi):
  i.int = lo
  j.int = m
  for k in range(lo, hi - 1):
    if j >= hi or m > i and a[i] > a[j]:
      t[k] = a[i]
      i = i + 1
    else:
      t[k] = a[j]
      j = j + 1
  for k in range(lo, hi - 1):
    a[k] = t[k]

def pecahan(f, g, lo, m, hi):
  i.int = lo
  j.int = m + 1
  for k in range(lo, hi):
    if j > hi or m >= i and f[i] < f[j]:
      g[k] = f[i]
      i += 1
    else:
      g[k] = f[j]
      j += 1
  for k in range(lo, hi):
    f[k] = g[k]

def urut(a, t, lo, hi):
  if lo >= hi:
    return
  m.int = (lo + hi) / 2
  urut(a, t, lo, m)
  urut(a, t, m + 1, hi)
  gabung(a, t, lo, m, hi)

def urut_lebar(a, t, lo, hi):
  if lo + 1 >= hi:
    return
  m.int = (lo + hi) / 2
  urut_lebar(a, t, lo, m)
  urut_lebar(a, t, m, hi)
  lebar(a, t, lo, m, hi)

def urut_pecahan(f, g, lo, hi):
  if lo >= hi:
    return
  m.int = (lo + hi) / 2
  urut_pecahan(f, g, lo, m)
  urut_pecahan(f, g, m + 1, hi)
  pecahan(f, g, lo, m, hi)

//satu penjaga doang, naiknya dua-dua, sama satu yang naiknya ga dijaga
def lompat(a, m, n):
  i.int = 1
  j.int = 1
  s.int = 0
  for k in range(n):
    if i <= m and a[i] % 2 is 0:
      s = s + a[i]
      i += 2
    else:
      s = s - 1
      if i <= m:
        i += 1
      if j <= m and a[j] > k:
        j += 1
  print>>{s} "," {i} "," {j}

def bebas(a, m, n):
  i.int = 1
  s.int = 0
  for k in range(n):
    if i <= m and a[i] > 3:
      s = s + a[i]
      i += 1
    else:
      s = s + 1
      i += 1
  print>>{s} "," {i}

//batasnya aneh-aneh: isinya tetep harus sama kayak satu-satu
def batas(a, lo, m, hi, n):
  i.int = lo
  j.int = lo
  s.int = 0
  for k in range(n):
    if i > m:
      s = s + 1
      if j <= hi:
        j += 1
    else:
      if j <= hi and a[j] >= a[i]:
        s = s + a[j]
        j += 1
      else:
        s = s * 3 + a[i]
        i += 1
  print>>{s} "," {i} "," {j}

for c in range(5):
  isi(a, w, f, c - 1)
  urut(a, t, 1, a.len)
  jumlah(a)
  urut_lebar(w, t, 1, w.len + 1)
  jumlah(w)
  urut_pecahan(f, g, 1, 600)
  print>>{f[1]} " " {f[2]} " " {f[300]} " " {f[599]} " " {f[600]}
  lompat(a, 599, 1000)
  lompat(w, 17, 40)
  bebas(a, 600, 700)
  bebas(a, 5, 100000)
  batas(a, 1, 600, 600, 1300)
  batas(w, 5, 40, 300, 430)
  batas(a, 1, -2147483648, 600, 9)
  batas(a, 600, 0 - 5, 2147483647, 5)
