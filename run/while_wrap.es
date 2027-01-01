// the edge of int: numbers wrap around, and the number of rounds can exceed two billion
// int の端: 値は一周して戻り、周回数は 20 億を超えることがある
// ujung int: angkanya muter balik, jumlah putarannya bisa lewat dua miliar
declare.i = int
declare.n = int
declare.c = int
declare.s = int
n = 2147483647
i = 2147483640
while i <= n:
  i += 1
  c += 1
  if c == 20:
    break
print>>{i}" "{c}
i = 2147483000
c = 0
while i > 0:
  i += 100
  c += 1
print>>{i}" "{c}
i = 0 - 2147483000
c = 0
while i < 0:
  i -= 100
  c += 1
print>>{i}" "{c}
// lebih dari 2147483647 putaran
i = 0 - 1073741824
n = input
c = 0
while i < n:
  c = c + i % 3
  i += 1
print>>{i}" "{c}
i = 2147483000
c = 0
while true:
  i += 1
  c = c * 3 + i
  if i == 0 - 2147483000:
    break
print>>{i}" "{c}
n = input
i = n
c = 0
while i isnot 0 - 2146984296:
  i += 5
  c += 1
print>>{i}" "{c}
i = 1
c = 0
while i isnot 0:
  i *= 2
  c += 1
print>>{c}
