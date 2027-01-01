// the divisor reaches zero before a match is found: still an error, even though the match comes later
// 見つかる前に除数が 0 になる: 探す値がその先にあってもエラーのまま
// pembaginya nyampe nol sebelum ketemu: tetep error, padahal yang dicari ada di belakangnya
def cari(x):
  j.int = 20
  while j > 0 - 20:
    if x % j is 1:
      return j
    j -= 1
  return 0
print>>{cari(21)}
print>>{cari(1)}
print>>{cari(0)}
print>>"ga nyampe"
