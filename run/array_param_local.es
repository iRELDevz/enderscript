a.int[3] = 100, 200, 300
b.int[2] = 7, 8

def total(a):
  h.int = 0
  for i in range(a.len):
    h += a[i]
  return h

def tambah(b, x):
  b[1] += x
  return total(b)

def kerja(b, x):
  a.int[4] = 1, 2, x
  c.float[4] = 0.5, 1.5, 2.5
  print>>total(a)
  print>>tambah(a, 10)
  print>>total(b)
  print>>a[4]
  print>>c[4]
  c[4] = 9.5
  a[4] = 50
  return tambah(b, a[1])

print>>kerja(a, 5)
print>>kerja(b, 6)
print>>kerja(a, 7)
print>>total(a)
print>>total(b)
