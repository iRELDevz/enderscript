// the next loop uses the same number, but that register already holds something else
// 次のループも同じ数を使うが、前のレジスタにはすでに別の値が入っている
// loop berikutnya pake angka yang sama, tapi register yang tadi udah diisi yang lain
a.int = 0
b.int = 0
c.int = 0
i.int = 0
x.int[70000] =
y.int[4096] =
z.int[300] =
a = input
b = input
for k in range(70000):
  x[k] = (k * 7 + a) % 100
for k in range(1000):
  y[k] = (k * 7 + c) % 250
for k in range(300):
  z[k] = (k * 1103 + c) % 60000
i = 1
for k in range(b % 60 + 1):
  y[a % 4096 + 1] = z[i]
  if i > 300:
    i = 1
for k in range(4096):
  c = c * 31 + y[k]
print>>c
for k in range(300):
  c = c * 31 + z[k]
print>>c
for k in range(70000):
  c = c * 31 + x[k]
print>>c
