// a loop inside a function that is called from inside another loop
// 別のループの中から呼ばれる関数内のループ
// loop di dalam fungsi yang dipanggil dari dalam loop lain
def habis(m):
  loops(2147483647):
    if m <= 0:
      break
    m = m - 1
  print>>m

q.int = 0
q = input
loops(5):
  if q < 1:
    break
  habis(q - 1)
  q = q - 1

def luar(n):
  loops(2147483647):
    if n < 1:
      break
    dalam(n - 1)
    n = n - 1
def dalam(n):
  if n is 0 or n is 1:
    return
  dalam(n - 1)

for x in range(7):
  luar(x)
print>>"beres"
