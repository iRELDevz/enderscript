// array-nya kelewat di putaran pertama. loop luarnya ga boleh digabung sampe errornya ilang
declare.i = int
a.int[100] = 0
n.int = 101
loops(0):
  for i in range(n):
    a[i] += 1
print>>{a[100]}
loops(5):
  for i in range(n):
    a[i] += 1
print>>"ga nyampe"
