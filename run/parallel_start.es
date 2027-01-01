// sums in a split loop: each core starts from the original value. it used to start from zero, so "c < 40", which should never be true, ran anyway
// 分割したループ内の合計: 各コアは元の値から始める。以前は 0 から始めていたため、成り立たないはずの "c < 40" が実行されていた
// jumlahan di loop yang dibagi: tiap inti mulai dari isi aslinya. dulu mulai dari nol, jadi "c < 40" yang harusnya ga pernah kejadian malah jalan
def tambah(m):
  for z in range(3):
    m = m + z % 2
  return m
def naik(c):
  for y in range(3000000):
    while tambah(c) < 40 and c > -5:
      c = c + 5
  return c
n.int = 0
for j in range(300):
  n += j % 2
print>>naik(n * 3 + j)
total.int = 1000
for i in range(3000000):
  if total < 500:
    total = total + 7
  total += i % 5
print>>total
