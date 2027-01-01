// float conditions in a function that calls itself, including nan: "not x > y" is not the same as "x <= y"
// 再帰関数内の浮動小数点の条件、nan を含む: "not x > y" と "x <= y" は別物
// kondisi pecahan di fungsi yang manggil dirinya, termasuk nan: "not x > y" beda sama "x <= y"
declare.k = int
def f(x.float, n):
  if x > 0.5:
    k += 1
    if n > 0:
      f(x * 0.9, n - 1)
      f(x * 0.8, n - 1)
  return 0
def g(x.float, n):
  if not x > 0.5:
    return n
  k += 1
  return g(x * 0.9, n + 1) + g(x * 0.8, n + 1)
def h(x.float, n):
  if x <= 0.5 or n > 12:
    return 1
  if x isnot x:
    return 7
  return h(x * 0.75, n + 1) + 2
b.float = 1.0e300
b = b * b
b = b - b
print>>{b}
f(b, 5)
print>>k
f(1.0, 8)
print>>k
k = 0
print>>g(b, 3)
print>>k
print>>g(3.0, 0)
print>>k
print>>h(b, 0)
print>>h(9.0, 0)
