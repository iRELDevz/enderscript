// "i < n and a[i + 1] > a[i]": the first half keeps the index in range
// 「i < n and a[i + 1] > a[i]」: 前半が添字を範囲内に保つ
// "i < n and a[i + 1] > a[i]": separo pertamanya yang jaga index biar ga kelewatan
i.int = 0
j.int = 0
n.int = 200
x.int = 3
z.int = 0
a.int[200] = 0
b.float[200] = 0
def turun(r.int, n.int):
  i.int = r
  c.int = 0
  t.int = a[r]
  while i * 2 <= n:
    c = i * 2
    if c < n and a[c + 1] > a[c]:
      c += 1
    if a[c] <= t:
      break
    a[i] = a[c]
    i = c
  a[i] = t
  return i
for j in range(1, 200):
  x = (x * 1103515245 + 12345) & 0x7FFFFFFF
  a[j] = x % 1000
for j in range(100, 1, -1):
  z = z * 31 + turun(j, 200)
for j in range(200, 2, -1):
  x = a[1]
  a[1] = a[j]
  a[j] = x
  z = z * 31 + turun(1, j - 1)
for j in range(2, 200):
  if a[j - 1] > a[j]:
    print>>"wrong order at "{j}
print>>{a[1]}" "{a[100]}" "{a[200]}" "{z}

// the step picks between two items that were already read, sometimes after one of them changed
for j in range(1, 200):
  b[j] = a[j] * 7 % 101 * 0.5
  a[j] = a[j] * 13 % 17
for n in range(1, 200, 9):
  i = 1
  while i < n:
    if a[i + 1] > a[i]:
      i += 1
    z = z * 31 + a[i]
    i += 1
  i = 1
  while i <= n:
    j = i
    if j < n and b[j + 1] < b[j]:
      j = j + 1
    if b[j] > 20.0:
      z += j
    i += 1
  i = 1
  while i <= n - 1:
    if a[i + 1] >= a[i]:
      a[i + 1] = a[i] + 1
      i += 1
    z = z * 31 + a[i]
    i += 1
  print>>{i}" "{j}" "{z}
