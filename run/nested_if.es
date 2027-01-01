// if inside if: the inner condition is only checked when the outer one is true
// if の中の if: 外側が真のときだけ内側の条件を調べる
// if di dalem if: syarat dalemnya baru dicek kalo yang luar bener
a.int[10] = 0
b.int[10] = 0
i.int = 0
n.int = 0
for i in range(10):
  a[i] = i % 4
  b[i] = 10 - i

// index 0 sama 11 ga pernah kebaca
for i in range(12):
  if i > 1:
    if i < 12:
      if a[i - 1] isnot 2:
        n = n + b[i - 1]
print>>n

n = 0
for i in range(10):
  if a[i] < 3:
    if b[i] > a[i]:
      if a[b[i]] isnot 1:
        n = n + 1
        a[i] = a[i] + 1
      else:
        n = n + 100
    print>>{i}" "{a[i]}" "{n}

// pembaginya nol kalo syarat luarnya salah
for i in range(5):
  if i isnot 3:
    if 12 / (i - 3) > 0:
      print>>{i}" "{12 / (i - 3)}

// else punya yang luar, isinya if lagi
for i in range(4):
  if a[i] > 1:
    if b[i] > 7:
      print>>{i}" dua"
  else:
    print>>{i}" else"
