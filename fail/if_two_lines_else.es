a.int[20] = 0
t.int[8] = 0
//simpanan yang sama di dua cabang: barisnya tetap yang beneran jalan
def pilih(a, t, n):
  i.int = 1
  j.int = 11
  for k in range(n):
    if i <= 10 and a[i] <= a[j]:
      t[k] = a[i]
      i += 1
    else:
      t[k] = a[j]
      j += 1
  return i * 100 + j
for q in range(20):
  a[q] = -q
print>>pilih(a, t, 8)
print>>t[8]
print>>pilih(a, t, 9)
print>>"ga sampai sini"
