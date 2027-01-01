// more variables than registers: large numbers in a loop must not overwrite what is being loaded from memory
// レジスタより変数が多い場合: ループ内の大きな数が、メモリから読み込み中の値を上書きしてはいけない
// variabelnya lebih banyak dari register: angka gede di dalem loop ga boleh nimpa yang lagi diambil dari memori
a.int = 0
b.int = 0
c.int = 0
d.int = 0
e.int = 0
f.int = 0
g.int = 0
h.int = 0
k.int = 0
l.int = 0
m.int = 0
n.int = 0
o.int = 0
p.int = 0
q.int = 0
r.int = 0
s.int = 0
i.int = 0
j.int = 0
t.int = 0
z.int[5000] =
b = input
d = input
e = input
g = input
m = input
n = input
// delapan yang hidup barengan: x86 udah abis
for i in range(300):
  z[i] = (i * 7 + e) % 60000
for i in range(b % 44 + 1):
  k = t + d - e - f
  h = h - a - (k - k) + (l - (a - i))
  a = a - h - h - (c * e + t)
  t = t + 7
  if t > 300:
    break
print>>{k}" "{h}" "{a}" "{t}
for i in range(300):
  s = s * 31 + z[i]
print>>s
s = 0
// dua puluh: x64 juga
for i in range(20):
  if g > -129:
    if l is b:
      if b isnot -129:
        break
      f = p
    j = 75
    for t in range(152):
      a = a + d - k
      p = p - o - 129
      l = l - m + q
      r = r - g + e
      c = c - n - -5000
      j = j + 1
      if j > 150:
        break
  o = 65537
  a = a + r - d
for i in range(h % 60 + 1):
  f = f - l + 1000003
  c = c + h - 200
print>>{a}" "{b}" "{c}" "{d}" "{e}
print>>{f}" "{g}" "{h}" "{k}" "{l}
print>>{m}" "{n}" "{o}" "{p}" "{q}
print>>{r}" "{s}" "{j}" "{t}
