def fib(n):
  if n < 2:
    return random(0, 1000000)
  return fib(n - 1) + fib(n - 2)

def dua(n):
  if n < 1:
    return random(0, 1000)
  return dua(n - 1) + dua(n - 1)

def jumlah(n):
  if n < 1:
    return 0
  return random(3, 3) + jumlah(n - 1)

def dadu():
  return random(1, 6)
a.int = fib(20)
b.int = fib(20)
if a is b:
  print>>"salah"
a = dua(12)
b = dua(12)
if a is b:
  print>>"salah"
print>>jumlah(100)
declare.beda = int
for i in range(100):
  if dadu() isnot dadu():
    beda += 1
if beda > 40:
  print>>"acak"
