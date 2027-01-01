// an if that only multiplies: the multiplier is selected, not the result
// 乗算だけを行う if: 結果ではなく乗数のほうを選択する
// if yang isinya cuma ngali: yang dipilih pengalinya, bukan hasilnya
declare.m = int
declare.i = int
declare.h = int
declare.b = int
declare.e = int
declare.s = int
declare.p = int
m = input
a.int[40] = 0
for i in range(40):
  a[i] = i * i % 11 - 3
i = 0
while i < 60:
  i += 1
  h = 1
  b = i * 37 % 1009
  e = i * 7
  while e > 0:
    if e % 2 == 1:
      h = h * b % 1009
    b = b * b % 1009
    e = e / 2
  s = (s * 5 + h) % 100003
  // yang ini belum tentu di bawah pembaginya, atau bisa minus
  h = m
  p = 0 - i
  for e in range(9):
    if e % 3 == i % 3:
      h = h * e % 50
    if e > i % 7:
      p = p * (e - 5) % 7
  s = s + h * 3 + p
  print>>{h}" "{p}" "{s}
p = 1
h = 1
for i in range(40):
  if a[i] > 0:
    p *= a[i]
  if a[i] isnot 0:
    h = a[i] * h
  else:
    h += 2
print>>{p}" "{h}
