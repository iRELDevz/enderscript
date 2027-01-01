// keisi semua dulu, tapi isinya jadi ada yang nol belakangan
i.int = 0
s.int = 0
v.int[64] =
for i in range(64):
  v[i] = i % 7 + 1
for i in range(64):
  s = s + 1000 / v[i]
print>>{s}
for i in range(64):
  v[i] = v[i] - 1
for i in range(64):
  s = s + 1000 / v[i]
print>>{s}
