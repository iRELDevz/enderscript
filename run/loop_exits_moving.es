// exit conditions where both sides change
// 両辺とも変化する脱出条件
// syaratnya dua-duanya gerak
i.int = 0
j.int = 0
k.int = 0
n.int = 0
q.int = 0
i = input
j = input
k = input
q = k
loops(3):
  if j < (j - k):
    break
  i = i + 1
  j = j + 1
  k = k + 1
print>>{i}" "{j}" "{k}
j = 1
k = q
for n in range(30):
  if (j * 2 - k) > (k - j + 4) or j is 25:
    break
  j = j + 1
  k = k - 1
print>>{n}" "{j}" "{k}
j = 1
k = q
loops(2000000000):
  if (k - j) is 40:
    break
  j = j - 3
  k = k - 2
print>>{j}" "{k}
j = 2147483640
k = q
loops(100):
  if j < (k - j):
    break
  j = j + 1
  k = k + 1
print>>{j}" "{k}
def f(a, b, c):
  loops(2000000000):
    if a > (b - c):
      return a - b
    if (a + c) < (0 - 90):
      return c
    a = a + 1
    b = b + 1
    c = c - 2
  return 0
print>>f(i, k, j)
print>>f(q, i, q)
