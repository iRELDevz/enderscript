// an index counting down runs out of bounds in the middle of an or condition: must be an error, not a crash
// 減っていく index が or 条件の途中で範囲外になる: クラッシュではなくエラーにする
// index mundur kelewatan di tengah kondisi or: harus jadi error, bukan crash
a.int[257] =
b.int[257] =
z.int = 0
n.int = 0
for i in range(257):
  a[i] = i * 37 % 1000 - 1
  z = (z + a[i]) % 1
n = 256 + z
t.int = 0
for k in range(n):
  if b[257 - k] * b[k + z] isnot a[256 - k] or b[k + z] * 16 isnot 16 - a[253 - k]:
    t = t + 1
print>>t
