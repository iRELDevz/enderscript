// the result of a call becomes the argument of the next call
// 呼び出しの結果を次の呼び出しの引数にする
// hasil panggilannya jadi modal panggilan berikutnya
def tak(x, y, z):
  if x <= y:
    return z
  return tak(tak(x - 1, y, z), tak(y - 1, z, x), tak(z - 1, x, y))

print>>{tak(18, 12, 6)}" "{tak(24, 16, 8)}" "{tak(3, 7, -5)}
print>>{tak(40, 36, 30)}" "{tak(5, 2, -3)}" "{tak(-2, -6, -9)}" "{tak(7004, 7001, 6999)}

def ack(m, n):
  if m is 0:
    return n + 1
  if n is 0:
    return ack(m - 1, 1)
  return ack(m - 1, ack(m, n - 1))

print>>{ack(2, 3)}" "{ack(3, 5)}" "{ack(1, 300)}

// modalnya loncat keluar masuk angka kecil
def loncat(n, a):
  if n < 1:
    return a
  return loncat(n - 1, loncat(n - 1, a * 3 - 100) - loncat(n - 2, a + 40))

print>>{loncat(3, 50)}" "{loncat(6, 1)}" "{loncat(9, -7)}
