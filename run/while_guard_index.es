// the while condition is tested again at the end of each round, where the index may already be past the end of the array
// while 条件は各周の終わりに再判定され、その時点で index が配列の末尾を超えていることがある
// kondisi while dites lagi di ujung tiap putaran, di situ indexnya bisa udah kelewat ujung array
a.int[5] = 0
for k in range(5):
  a[k] = 5
b.int[3] = 7
i.int = 2
j.int = 3
while i <= j and b[i] < 193:
  i += 1
print>>i
def step(n):
  i.int = 1
  s.int = 0
  while i <= n and a[i] > s:
    s += 1
    i += s
  return i * 100 + s
print>>step(5)
print>>step(3)
i = 1
s.int = 0
while i <= 5 and a[i] isnot 1:
  s = s * 3 + i
  i = i * 2
print>>i + s
def odd(n):
  i.int = n
  s.int = 0
  while i <= 5 and a[i] isnot 1:
    s = s * 3 + i
    i = i + i % 2 + 1
  return i + s
for q in range(5):
  print>>odd(q)
