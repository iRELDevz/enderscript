declare.i = int
declare.t = float
declare.k = int
a.float[19] = 0
b.float[19] = 0
c.float[19] = 0

// int di loop pecahan: tandanya jangan sampai hilang
for i in range(19):
  a[i] = (0 - i) % 2
for i in range(19):
  b[i] = (5 - i) / 3 + 0.5
for i in range(19):
  c[i] = (i * i - 40) % 7 * 0.25
for i in range(4, 18):
  t = i
  k = i * 3 % 5
for i in range(19):
  print>>{a[i]}" "{b[i]}" "{c[i]}
print>>t
print>>k
for i in range(19):
  t = a[i] + 2
print>>t
