n.int = 9
print>>"line 0"
for v1 in range(2):
  print>>v1 + n
if n < 4:
  print>>n
else:
  print>>{n}" more"
print>>{n}" at "{n}
print>>"line 4"
for v5 in range(3):
  print>>v5 + n
if n < 12:
  print>>n
else:
  print>>{n}" more"
print>>{n}" at "{n}
print>>"line 8"
for v9 in range(1):
  print>>v9 + n
if n < 20:
  print>>n
else:
  print>>{n}" more"
print>>{n}" at "{n}
print>>"line 12"
for v13 in range(2):
  print>>v13 + n
if n < 28:
  print>>n
else:
  print>>{n}" more"
print>>{n}" at "{n}
print>>"line 16"
for v17 in range(3):
  print>>v17 + n
if n < 36:
  print>>n
else:
  print>>{n}" more"
print>>{n}" at "{n}
print>>"line 20"
for v21 in range(1):
  print>>v21 + n
if n < 44:
  print>>n
else:
  print>>{n}" more"
print>>{n}" at "{n}
print>>"line 24"
for v25 in range(2):
  print>>v25 + n
if n < 52:
  print>>n
else:
  print>>{n}" more"
print>>{n}" at "{n}
print>>"line 28"
for v29 in range(3):
  print>>v29 + n
if n < 60:
  print>>n
else:
  print>>{n}" more"
print>>{n}" at "{n}
def count(m):
  z.int = 0
  for z in range(3):
    m = m + z % 2
  return m
def climb(c):
  y.int = 0
  if c < 9:
    y = 1
  while count(c) < 40:
    c = c + 5
    if c > 30:
      break
  return c + y
a.int[300] = 0
b.int[300] = 0
i.int = 0
s.int = 0
t.int = 0
for i in range(300):
  a[i] = i * 37 % 101
for i in range(300):
  b[i] = a[i] + i
t = climb(4)
for i in range(300):
  s = s + b[i]
t = t * 100 + climb(s % 50)
for i in range(300):
  s = s + a[i] * 2
print>>s
print>>t
print>>n
