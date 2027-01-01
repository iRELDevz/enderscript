// calls itself endlessly, even after being turned into a loop
// ループに変換されても終わらない無限の呼び出し
// manggil terus tanpa berenti, biarpun udah jadi loop
def terus(n):
  if n is 0:
    return n
  return terus(n - 1)

print>>terus(5)
print>>terus(-1)
