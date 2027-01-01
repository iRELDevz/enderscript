// a step of three: the first index out of bounds is 52
// 増分は 3: 最初に範囲外になる index は 52
// langkahnya tiga: yang pertama kali kelewat itu index 52
a.int[50] = 0
declare.i = int
declare.n = int
n = 50
loops(2):
  i = 1
  while i <= n:
    a[i] += n
    i += 3
  print>>{i}" "{a[49]}
  n += 10
print>>"ga nyampe"
