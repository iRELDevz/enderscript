def terus(n):
  if n is 0:
    return 0
  return n + terus(n - 2)

print>>terus(8)
print>>terus(7)
