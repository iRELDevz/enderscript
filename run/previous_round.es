// a value kept from the round before: words, changes, and differences
// 前の周から持ち越す値: 単語、変化、差
// nilai yang dibawa dari putaran sebelumnya: kata, perubahan, sama selisih
i.int = 0
j.int = 0
n.int = 0
m.int = 0
c.int = 0
d.int = 0
lama.int = 0
dalam.bool = false
f.float = 0.0
g.float = 0.0
a.int[3000] = 0
b.float[3000] = 0.0
t.str = ""
for i in range(1, 3000):
  a[i] = i * 7919 % 100
  b[i] = i % 11 * 0.5
  if i * 7919 % 7 is 0:
    t += " "
  else:
    t += char(97 + i * 31 % 26, 1)
// words in a text
for j in range(1, 4):
  dalam = false
  for i in range(1, t.size):
    c = byte(t, i)
    if c is 32:
      dalam = false
    elif not dalam:
      dalam = true
      n += 1
    if c is 97 or c is 101 or c is 105:
      m += 1
print>>{n}" "{m}" "{dalam}
// how often the value changes
n = 0
lama = -1
for i in range(1, 3000):
  c = a[i] / 10
  if c isnot lama:
    n += 1
  lama = c
print>>{n}" "{lama}
// sum of differences, the first one uses the value from before the loop
n = 0
lama = 500
for i in range(5, 2990):
  n += a[i] - lama
  lama = a[i]
print>>{n}" "{lama}
// bigger than the one before
n = 0
lama = 50
for i in range(1, 3000):
  if a[i] > lama:
    n += 1
  else:
    m += 2
  lama = a[i]
print>>{n}" "{m}" "{lama}
// one round, no rounds
lama = 7
n = 0
for i in range(1, 1):
  n += lama
  lama = a[i]
print>>{n}" "{lama}
d = 0
for i in range(1, d):
  n += lama
  lama = a[i]
print>>{n}" "{lama}
// the array changes in the same loop, so it can't be read again
lama = 3
n = 0
for i in range(1, 3000):
  n += lama
  lama = a[i] & 15
  a[i] = a[i] + n % 7
print>>{n}" "{lama}" "{a[3000]}
// float
for i in range(1, 3000):
  f += b[i] * g
  g = b[i]
print>>{f}" "{g}
// two rounds back
n = 0
c = 1
d = 2
for i in range(1, 3000):
  n += a[i] * 2 - c
  c = d
  d = a[i]
print>>{n}" "{c}" "{d}
def ganti(banyak.int):
  k.int = 0
  p.int = 0
  h.int = 0
  for k in range(1, banyak):
    if a[k] % 3 is 0 and p isnot 0:
      h += 1
    p = a[k] % 3
  return h
print>>ganti(3000)
print>>ganti(1)
print>>ganti(0)
