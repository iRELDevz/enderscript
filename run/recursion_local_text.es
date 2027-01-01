// text inside a function that calls itself: each call has its own contents
// 再帰関数内のテキスト: 呼び出しごとに別々の内容を持つ
// teks di dalam fungsi yang manggil dirinya: tiap panggilan punya isinya sendiri
declare.k = int
declare.total = int
def f(n):
  if n is 0:
    return 0
  s.str = str(n)
  k += f(n - 1)
  print>>{s}" "{k}
  return 1
def g(n):
  s.str = ""
  if n is 0:
    return 0
  s = str(n * 3)
  g(n - 1)
  print>>{s}
  return n
def h(n):
  s.str = ""
  a.int = 0
  if n < 2:
    return n
  s = str(n * 7)
  a = h(n - 1) + h(n - 2)
  return (a + int(s)) % 10007
def p(n):
  s.str = ""
  if n < 2:
    return n
  s = str(n)
  return p(n - 1) * 3 % 1001 + int(s) + p(n - 2) % 7
def q(n):
  if n < 2:
    return n
  s.str = str(n)
  a.int = 0
  a = q(n - 1)
  total += s.len
  a = a + q(n - 2) * 2
  total += int(s)
  return a % 1000
def w(n):
  t.str[2] = "", ""
  if n < 2:
    return n
  t[1] = str(n)
  t[2] = str(n * 2)
  a.int = 0
  a = w(n - 1) + w(n - 2)
  return (a + int(t[1]) * int(t[2])) % 9973
f(7)
g(7)
print>>h(12)
print>>h(300)
print>>p(9)
print>>q(12)
print>>total
print>>w(14)
