// the same float computation in both if branches: done only once, with exactly the same result
// if の両分岐にある同じ浮動小数点計算: 計算は 1 回だけで、結果は完全に同じ
// hitungan pecahan yang sama di dua cabang if: dihitung sekali aja, hasilnya tetep sama persis
declare.n0 = int
a.float = 0.0
b.float = 0.0
a = input
b = input
c.float = 0.0
hasil.float[6] = 0.all
def cabang(x.float, y.float, n):
  if n % 3 is 0:
    return x * y + 1.0
  if n % 3 is 1:
    return x * y - x
  return x / y - x * y
def dalam(x.float, y.float, n):
  z.float = 0.0
  if n > 4:
    z = (x + y) * (x - y)
    n0 += 1
  else:
    if n > 2:
      z = (x + y) * 2.0
    else:
      z = (x - y) * (x + y)
  return z
def bit(n):
  if n / 4 % 2 is 0:
    if n / 4 % 2 is 1:
      return 100
    return n / 4 % 4
  if n / 2 % 4 isnot 0:
    return n % 8 + 10
  return 5
for i in range(6):
  hasil[i] = cabang(a, b, i) + dalam(a, b, i)
for i in range(6):
  print>>{hasil[i]}
if a > b:
  c = a * b
  print>>{c + a * a}
else:
  c = a * b - 1.0
  print>>{c - a * a}
print>>{a * b}
print>>{c}
print>>n0
for i in range(-20, 20):
  n0 = (n0 * 7 + bit(i)) % 100003
print>>n0
