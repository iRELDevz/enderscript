// s = (s + x) % m: several x values are summed at once
// s = (s + x) % m: 複数の x をまとめて加算する
// s = (s + x) % m: x-nya dijumlahin beberapa sekaligus
n.int = input
declare.s = int
declare.i = int
a.int[500] = 0
b.int[500] = 0
for i in range(500):
  a[i] = i * 877 % 99991
  b[i] = a[i] - 5000
for i in range(500):
  s = (s + a[i]) % 1000003
print>>{s}
loops(3):
  for i in range(n):
    s = (a[i] + s) % 303095532
  print>>{s}
loops(3):
  for i in range(n):
    s = (s + b[i]) % 7919
  print>>{s}
s = 0 - 4000
for i in range(n):
  s = (s + a[i]) % 7919
print>>{s}
s = 2147483000
for i in range(n):
  s = (s + a[i]) % 2147483647
print>>{s}
i = 1
while i <= n:
  s = (s + a[i] * 3) % 65521
  i += 7
print>>{s}" "{i}
for k in range(40):
  for i in range(k):
    s = (s + a[i]) % 1009
  print>>{s}
