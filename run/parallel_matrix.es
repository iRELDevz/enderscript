// matrix multiplication inside a loop split across cores: values set aside by each core must not get mixed up
// 複数コアに分割したループ内の行列積: 各コアが一時保存した値が混ざってはいけない
// perkalian matriks di dalam loop yang dibagi ke beberapa inti: titipannya ga boleh kecampur
s.int = 0
h.int = 0
l.int = 0
j.int = 0
k.int = 0
x.int[9216] = 0
y.int[221184] = 0
z.int[221184] = 0
for i in range(9216):
  x[i] = (i * 7919) % 201 - 100
for i in range(221184):
  y[i] = (i * 104729) % 401 - 200
for r in range(4):
  for l in range(24):
    for i in range(96):
      for j in range(96):
        h = 0
        for k in range(96):
          h = h + x[(i - 1) * 96 + k] * y[(l - 1) * 9216 + (k - 1) * 96 + j]
        z[(l - 1) * 9216 + (i - 1) * 96 + j] = h
  for i in range(221184):
    s = s * 31 + z[i]
print>>s
