// the value searched for is not there: the error must still come from the index, not from the loop running out
// 探す値が存在しない: ループの終了ではなく、index のエラーになる
// yang dicari ga ada: errornya tetep dari index, bukan putarannya abis
a.int[6] = 4
i.int = 1
x.int = 0
print>>"cari"
for x in range(1000):
  if a[i] is 9:
    break
  i = i + 1
print>>i
