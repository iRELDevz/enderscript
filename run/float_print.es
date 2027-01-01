a.float[24] = 0
i.int = 0
x.float = 0
def isi(n, v.float):
  a[n] = v
isi(1, 0.1)
isi(2, 100)
isi(3, 123456789.125)
isi(4, 1e15)
isi(5, 1e16)
isi(6, 1e17)
isi(7, 123456789012345680.0)
isi(8, 0.0001)
isi(9, 0.00001)
isi(10, 1.5e-7)
isi(11, 1e300)
isi(12, 5e-324)
isi(13, 1.7976931348623157e308)
isi(14, 2.2250738585072014e-308)
isi(15, 0.1 + 0.2)
isi(16, 1 / 3.0)
isi(17, 2.0 / 3)
isi(18, 9007199254740993.0)
isi(19, 4503599627370497.5)
isi(20, -0.0)
isi(21, 1e23)
isi(22, 9.5367431640625e-7)
isi(23, 1e308 * 10)
isi(24, 1e308 * 10 - 1e308 * 10)
for i in range(24):
  print>>a[i]
x = a[23]
print>>-x
if a[24] is a[24]:
  print>>"salah"
if a[24] isnot a[24]:
  print>>"nan beda sama dirinya"
if a[24] < 1 or a[24] >= 1:
  print>>"salah"
if not a[24] < 1:
  print>>"bukan kurang"
if a[20] is 0:
  print>>"nol"
