// several divisor searches in the same loop body: each one stops at its own divisor
// 同じループ本体にある複数の約数探索: それぞれ自分の約数で止まる
// beberapa pencarian pembagi di badan loop yang sama: tiap pencarian berenti di pembaginya sendiri
two.int = 0
odd.int = 0
both.int = 0
i.int = 0
d.int = 0
e.int = 0
p.bool = true
q.bool = true

for i in range(2, 30000):
  p = true
  d = 2
  while d * d <= i:
    if i % d == 0:
      p = false
      break
    d += 1
  if p:
    two += 1
  q = true
  e = 3
  while e * e <= i:
    if i % e == 0:
      q = false
      break
    e += 1
  if q:
    odd += 1
  if p == q:
    both += 1
print>>two
print>>odd
print>>both
