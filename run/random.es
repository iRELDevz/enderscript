declare.a = int
declare.jelek = int
kena.int[6] = 0
for i in range(60000):
  a = random(1, 6)
  if a < 1 or a > 6:
    jelek += 1
  kena[a] += 1
for i in range(6):
  if kena[i] < 9000 or kena[i] > 11000:
    jelek += 1
print>>jelek
print>>random(5, 5)
print>>random(-3, -3)
for i in range(2000):
  a = random(3, -3)
  if a < -3 or a > 3:
    jelek += 1
print>>jelek
declare.atas = int
declare.bawah = int
for i in range(2000):
  a = random(-2147483648, 2147483647)
  if a > 0:
    atas += 1
  else:
    bawah += 1
if atas > 800 and bawah > 800:
  print>>"rata"
lo.int = 10
hi.int = 20
for i in range(2000):
  a = random(lo, hi) + random(hi, lo)
  if a < 20 or a > 40:
    jelek += 1
print>>jelek
kena[random(2, 2)] = 7
print>>kena[2]
if random(4, 4) is 4:
  print>>"empat"
random.int = 3
print>>random + random(1, 1)
