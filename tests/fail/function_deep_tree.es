def cabang(n):
  if n is 0:
    return 1
  return cabang(n - 2) + cabang(n - 1)

print>>cabang(3)
