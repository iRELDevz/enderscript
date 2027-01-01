i.int = 0
x.int = 7
s.int = 0
h.int = 0
a.int[70] =
b.int[70] =
c.int[70] =
for i in range(70):
  x = x * 1103515245 + 12345
  a[i] = x
a[1] = 2147483647
a[2] = -2147483647 - 1
a[3] = 0
a[4] = -1
a[5] = 1000
a[6] = -1000
a[7] = 999
a[8] = -999
for i in range(70):
  b[i] = a[i] % 1000
for i in range(70):
  c[i] = a[i] / 1000
for i in range(70):
  s = s * 31 + b[i] + c[i]
print>>{b[1]}" "{b[2]}" "{b[3]}" "{b[4]}" "{b[5]}" "{b[6]}" "{b[7]}" "{b[8]}
print>>{c[1]}" "{c[2]}" "{c[3]}" "{c[4]}" "{c[5]}" "{c[6]}" "{c[7]}" "{c[8]}
print>>s
for i in range(70):
  b[i] = a[i] % 64
for i in range(70):
  c[i] = a[i] / 65536
for i in range(70):
  s = s * 31 + b[i] + c[i]
print>>{b[1]}" "{b[2]}" "{b[4]}" "{c[1]}" "{c[2]}" "{c[4]}" "{s}
for i in range(70):
  b[i] = a[i] % 2147483647
for i in range(70):
  c[i] = a[i] / 1073741825
for i in range(70):
  s = s * 31 + b[i] + c[i]
print>>{b[1]}" "{b[2]}" "{c[1]}" "{c[2]}" "{s}
for i in range(70):
  s = s + a[i] % 7
for i in range(70):
  h = h + a[i] / 3 - a[i] % 10007 * 3
print>>{s}" "{h}
for i in range(70):
  a[i] = a[i] % 32768
for i in range(70):
  b[i] = a[i] % 100
for i in range(70):
  c[i] = a[i] / 12
for i in range(70):
  s = s * 31 + b[i] * 7 + c[i]
print>>s
