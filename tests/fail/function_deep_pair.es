def genap(n):
  if n is 0:
    return 1
  return ganjil(n - 1)
def ganjil(n):
  if n is 0:
    return 0
  return genap(n - 1)

print>>genap(3000)
print>>ganjil(3000)
print>>genap(0 - 1)
