// x * x can be zero, x * x + 0.5 can't
// x * x は 0 になり得るが、x * x + 0.5 はならない
// x * x bisa nol, x * x + 0.5 engga
x.float = 3.0
s.float = 0.0
for i in range(1, 5):
  s += 1.0 / (x * x + 0.5)
  print>>{s}
  s += 1.0 / (x * x)
  x -= 1.0
