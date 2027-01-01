// an error inside the repeated call comes after what was printed before it
// 繰り返す呼び出しの中のエラーは、その前の出力より後に出る
// error di dalam panggilan yang berulang munculnya sesudah yang dicetak duluan
s.int = 0
i.int = 0
a.int[20] = 1
def lewat(m.int):
  k.int = 0
  h.int = 0
  for k in range(1, m):
    h += a[k]
  return h
loops(2):
  s += lewat(20)
  i += 1
print>>{s}" "{i}
loops(2):
  print>>"sebelum"
  s += lewat(25)
print>>"ga sampai sini"
