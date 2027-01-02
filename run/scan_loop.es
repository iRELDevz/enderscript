// loops where each round needs the result of the round before it
// 各回が前の回の結果を必要とするループ
// loop yang tiap putarannya butuh hasil putaran sebelumnya
i.int = 0
j.int = 0
k.int = 0
n.int = 100
a.int[101] = 0
b.int[101] = 0
c.int[102] = 0
p.int[102] = 0
t.str = ""
u.str = ""
g.int = 0
h.int = 0
m.int = 0
s.int = 0
x.int = 0
z.int = 0
for i in range(1, 101):
  a[i] = i * 7919 % 26
  b[i] = i * i % 29
for i in range(1, 100):
  t += char(97 + i * 7919 % 7, 1)
  u += char(97 + i * i % 7, 1)

// longest common subsequence
for i in range(1, 100):
  g = 0
  for j in range(1, 100):
    h = p[j + 1]
    if a[i] is b[j]:
      p[j + 1] = g + 1
    elif p[j] > h:
      p[j + 1] = p[j]
    g = h
print>>{p[101]}

// edit distance, and every row is checked
for j in range(1, 101):
  p[j] = j - 1
for i in range(1, 100):
  g = p[1]
  p[1] = i
  for j in range(1, 100):
    h = p[j + 1]
    m = g
    if byte(t, i) isnot byte(u, j):
      m = g + 1
      if h + 1 < m:
        m = h + 1
      if p[j] + 1 < m:
        m = p[j] + 1
    p[j + 1] = m
    g = h
  z = z * 31 + p[i + 1]
print>>{p[101]}" "{z}

// a reset that does not win: the value carried along was bigger
for k in range(1, 4):
  x = 50 * k
  for j in range(1, 100):
    if a[j] is k:
      x = 3
    elif x < b[j]:
      x = b[j]
    c[j] = x
  for j in range(1, 100):
    z = z * 31 + c[j]
  x = 0
  for j in range(1, 100):
    h = x - 1
    if b[j] > h:
      h = b[j]
    if a[j] > 20:
      h = k
    x = h
    c[j] = x
  for j in range(1, 100):
    z = z * 31 + c[j]
print>>{x}" "{z}

// close to the smallest and the biggest int
for k in range(1, 3):
  for j in range(1, 101):
    p[j] = 2147483647 - b[j] * (k - 1)
  x = 2147483640
  for j in range(1, 100):
    h = p[j + 1]
    if x + 2 < h:
      h = x + 2
    x = h
    c[j] = x
  for j in range(1, 100):
    z = z * 31 + c[j]
  for j in range(1, 101):
    p[j] = b[j] * (k - 1) - 2147483647
  x = 0 - 2147483640
  for j in range(1, 100):
    h = p[j + 1]
    if x - 3 > h:
      h = x - 3
    x = h
    c[j] = x
  for j in range(1, 100):
    z = z * 31 + c[j]
print>>{x}" "{z}

// running sums, with and without a mask, and a running xor
for n in range(97, 100):
  s = 7
  x = 0
  m = 5
  for j in range(1, n):
    s += a[j]
    c[j] = s
  for j in range(1, n):
    x = (x - b[j]) & 1023
    p[j] = x
  for j in range(1, n):
    m = m ^ a[j] * 77
    b[j] = (b[j] + m) & 63
  for j in range(1, n):
    z = z * 31 + c[j] * 3 + p[j] * 5 + b[j]
  print>>{s}" "{x}" "{m}" "{z}

// the value from the round before, while the array itself is being changed
for n in range(1, 100):
  g = 9
  for j in range(1, n):
    h = a[j]
    a[j] = h - g
    g = h
  s = 0
  for j in range(1, n):
    s = s * 31 + a[j]
    a[j] = a[j] & 255
  z = z * 31 + s + g
print>>{g}" "{h}" "{z}
