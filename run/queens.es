// queens on a chessboard: three stacked conditions around a recursive call
// チェス盤のクイーン問題: 3 重の条件の中で自分自身を呼び出す
// ratu di papan catur: tiga syarat bertumpuk, isinya manggil diri sendiri
kol.int[40] = 0
d1.int[40] = 0
d2.int[40] = 0
def ratu(b, n):
  if b > n:
    return 1
  jml.int = 0
  for k in range(n):
    if kol[k] is 0:
      if d1[b + k] is 0:
        if d2[b - k + n] is 0:
          kol[k] = 1
          d1[b + k] = 1
          d2[b - k + n] = 1
          jml = jml + ratu(b + 1, n)
          kol[k] = 0
          d1[b + k] = 0
          d2[b - k + n] = 0
  return jml

n.int = 0
for n in range(9):
  print>>{n}" "{ratu(1, n)}
