isi.int[5] = 1, 2, 3, 4, 5
def jalan(n):
  if n > 3:
    print>>"sampai "{n}
  isi[n] = isi[n] + 1
  jalan(n + 1)

jalan(1)
print>>"ga nyampe"
