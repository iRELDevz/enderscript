// hasil yang jenisnya ditulis, modalnya array
def jumlah.int(a.int[]):
  s.int = 0
  for i in range(a.len):
    s += a[i]
  return s
def gabung.str(a.str[]):
  s.str = ""
  for i in range(a.len):
    s = s + a[i]
  return s
x.int[3] = 1, 2, 3
y.int[5] = 1, 2, 3, 4, 5
z.str[2] = "a", "b"
print>>jumlah(x)
print>>jumlah(y)
print>>gabung(z)
