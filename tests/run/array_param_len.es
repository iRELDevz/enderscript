kecil.int[2] = 1, 2
besar.int[5] = 1, 2, 3, 4, 5

def kelima(a):
  if a.len >= 5:
    return a[5]
  return -1

def dari_ujung(a):
  if a.len > 3:
    return a[a.len - 3]
  return -1

def bagi(a):
  if a.len isnot 2:
    return 30 / (a.len - 2)
  return -1

print>>kelima(kecil)
print>>kelima(besar)
print>>dari_ujung(kecil)
print>>dari_ujung(besar)
print>>bagi(kecil)
print>>bagi(besar)
