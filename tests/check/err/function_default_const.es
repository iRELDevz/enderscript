def f(a = g()):
  print>>a
def g():
  return 1
f()
