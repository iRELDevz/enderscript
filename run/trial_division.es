// finding primes one by one: several divisors at once, still stopping at the first one
// 素数を 1 つずつ探す: 複数の除数をまとめて試し、止まるのは最初に割り切れた除数
// bilangan prima dicari satu-satu: beberapa pembagi sekaligus, berentinya tetep di yang pertama
n.int = input
declare.j = int
declare.p = int
declare.jumlah = int
declare.terkecil = int
for i in range(n):
  p = 1
  j = 2
  while j * j <= i:
    if i % j is 0:
      p = 0
      break
    j += 1
  if p is 1:
    jumlah += 1
  else:
    terkecil += j
print>>{jumlah}" "{terkecil}" "{j}
// yang ganjil doang
def prima(x):
  j.int = 3
  if x < 2:
    return false
  if x % 2 is 0:
    return false
  while j * j <= x:
    if x % j is 0:
      return false
    j += 2
  return true
declare.b = int
for i in range(n):
  if prima(i) is true:
    b += i
print>>{b}
// pembagi paling kecil. limitnya n / 2, nilai yang dikirim bukan penghitungnya
def kecil(x):
  j.int = 2
  while j <= x / 2:
    if x % j < 1:
      return j
    j += 1
  return x
def ada(x):
  j.int = 2
  while j <= x / 2:
    if x % j < 1:
      return x
    j += 1
  return j
for i in range(40):
  print>>{kecil(i * 13)}" "{ada(i * 7)}
print>>{kecil(65521)}" "{kecil(65533)}" "{ada(65521)}" "{prima(2147117569)}" "{prima(2146654199)}
// mundur, sama yang pembaginya ga mungkin nol tapi lewat minus
def mundur(x):
  j.int = x - 1
  while j > 1:
    if x % j is 0:
      return j
    j -= 1
  return 0
for i in range(30):
  b = b * 3 + mundur(i * 9)
print>>{b}" "{mundur(9409)}" "{mundur(9973)}
