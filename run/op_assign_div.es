a.int = 29
a /= 2
print>>a
a %= 5
print>>a
a = -7
a /= 2
print>>a
a = -7
a %= 4
print>>a
f.float = 5
f /= 2
print>>f
f /= 0.5
print>>f
n.int[3] = 100, 200, 300
i.int = 2
n[i] /= 3
n[i + 1] %= 7
n[1] /= n[1] - 99
print>>n[1]
print>>n[2]
print>>n[3]
d.float[2] = 1.5.all
d[2] /= 3
print>>d[1]
print>>d[2]
a = 1000
for k in range(3):
  a /= k + 1
print>>a
for k in range(3):
  n[k] /= 2
  n[k] %= 9
print>>n[1] + n[2] + n[3]
