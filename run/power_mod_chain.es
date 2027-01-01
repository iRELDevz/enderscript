// modular exponentiation: a remainder used directly by the next remainder, and squares that overflow int
// べき剰余: 剰余の結果をそのまま次の剰余に使う場合と、int を超える 2 乗
// pangkat modulo: hasil sisa bagi yang langsung dipakai sisa bagi berikutnya, dan kuadrat yang kelewatan int
def pk(x, n):
  h.int = 0
  if n is 0:
    return 1
  h = pk(x, n / 2)
  h = h * h % 9973
  if n % 2 is 1:
    h = h * x % 9973
  return h
def kuadrat(n):
  return (n % 70000) * (n % 70000) % 1009
def kecil(n):
  return (n % 46341) * (n % 46341) % 1009
bit.int[20] = 0.all
i.int = 0
j.int = 0
h.int = 0
s.int = 0
for i in range(20):
  bit[i] = (i * 7 + 3) % 5 % 2
for i in range(300):
  h = i
  for j in range(20):
    h = h * h % 997
    if bit[j] is 1:
      h = h * (i - 150) % 997
  s += h * i
print>>s
for i in range(8):
  print>>pk(i * 5 - 20, i * 1234567)
s = 0
for i in range(2000):
  s = s * 31 + pk(3, i)
print>>s
for i in range(7):
  print>>kuadrat(i * 69999 / 7 + i)
  print>>kecil(0 - i * 6620)
