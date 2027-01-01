// inner loops that strip a number digit by digit, with varying lengths: via recursion, while, and a divisor of two
// 数を 1 桁ずつ削る、長さの変わる内側ループ: 再帰、while、除数が 2 の場合
// loop dalam yang motong angka digit demi digit, panjangnya beda-beda: lewat rekursi, while, sama yang pembaginya dua
declare.n = int
declare.r = int
declare.t = int
declare.s = int
declare.i = int
def jd(n):
  if n < 10:
    return n
  return n % 10 + jd(n / 10)
def kali(n):
  if n / 10 is 0:
    return n
  return (n % 10 + 1) * kali(n / 10) % 10007
for i in range(70000):
  s += jd(i * 13)
print>>s
print>>jd(0 - 125)
s = 0
for i in range(70000):
  s += kali(i * 7)
print>>s
print>>kali(0 - 9)
print>>kali(0 - 98)
s = 0
for i in range(70000):
  n = i
  r = 0
  while n > 0:
    r = r * 10 + n % 10
    n = n / 10
  if r is i:
    s += 1
print>>s
s = 0
for i in range(70000):
  n = i * 30011
  t = 0
  while n > 0:
    t += (n % 10) * (n % 10)
    n = n / 10
  s += t % 89
print>>s
s = 0
for i in range(40000):
  n = i - 20000
  t = 0
  while n isnot 0:
    t = t * 3 % 1009 + n % 7
    n = n / 7
  s += t
print>>s
s = 0
for i in range(20000):
  n = i
  t = 0
  while n > 1:
    if n % 3 is 0:
      n = n / 3
    else:
      n = n - 1
    t += 1
  s += t
print>>s
for i in range(300):
  n = i * 77
  if n < 1000:
    r = n / 10
    if r < 100:
      t += r
    if r > 99:
      t += 1000000
    if n / 100 > 9:
      t += 5000000
print>>t
