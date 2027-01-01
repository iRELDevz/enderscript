a.int[100] =
s.int = 0
j.int = 0
i.int = 0
for i in range(100):
  a[i] = i * 3
n.int = a[27] - 1
for i in range(n):
  a[i] = i * 3
j = n
for i in range(n):
  s = s * 3 + a[j]
  j = j - 1
print>>{s}" "{j}
for k in range(5):
  for i in range(n - k):
    a[i + k] = a[i] + a[i + k] * k
for i in range(n):
  s = s * 3 + a[i]
print>>s
for i in range(n):
  a[i + n / 2] = i
