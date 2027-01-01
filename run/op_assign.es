// += -= *= on variables: the whole right side is computed first
// 変数への += -= *=: 右辺全体を先に計算する
// += -= *= di variabel: yang kanan dihitung dulu semuanya
declare.uang = int
uang = 500
uang += 150
print>>{uang}
uang -= 2 * 100 + 1
print>>{uang}
uang *= 2 - 5
print>>{uang}
uang-=-7
uang*=uang
print>>{uang}
uang += uang * uang
print>>{uang}
uang = 2147483647
uang += 1
print>>{uang}
uang -= 1
print>>{uang}
uang *= 2
print>>{uang}

// di elemen array
a.int[10] = 0
declare.i = int
for i in range(10):
  a[i] += i
  a[i] *= a[i]
print>>{a[3]}" "{a[10]}
i = 4
a[i] += a[i + 1]
a[i + 1] -= a[i]
a[a[2]] += 1
a[1] -= a[1]
print>>{a[1]}" "{a[4]}" "{a[5]}
// nilainya kebaca lagi sebelum disimpen
declare.t = int
for i in range(9):
  t = a[i]
  a[i] += a[i + 1]
  a[i + 1] -= t
  a[i] += 1000000
  t += a[i]
  a[11 - i] += t
declare.s = int
for i in range(10):
  print>>{a[i]}
  s = s * 3 + a[i]
print>>{s}

// index yang manggil fungsi cuma dihitung sekali
declare.dipanggil = int
def urutan(k):
  dipanggil += 1
  print>>"urutan "{k}
  return k + 1
a[urutan(2)] += 5
a[urutan(3)] -= urutan(6)
a[urutan(4)] *= a[urutan(1)]
print>>{a[3]}" "{a[4]}" "{a[5]}" "{dipanggil}

// modal, variabel fungsi, sama variabel luar
declare.luar = int
def f(m):
  lokal.int = 3
  m += 10
  lokal *= m
  luar -= lokal
  while m > 0:
    m -= 4
    lokal += m
    if lokal > 60:
      return lokal
  return m
print>>{f(1)}" "{f(30)}" "{luar}
declare.g = int
def h(m):
  if m <= 0:
    return 0
  g += m
  return m + h(m - 1)
g += h(10)
print>>{g}

// yang nambah banyak di tempat yang sama
hitung.int[7] = 0
i = 0
while i < 1000:
  hitung[i * i % 7 + 1] += 1
  hitung[i % 7 + 1] -= 2
  i += 1
for i in range(7):
  print>>{hitung[i]}
