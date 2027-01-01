nilai.int[5] = 10, 20, 30, 40, 50
suhu.float[3] = 36.5, 37.25, 38.0
nama.str[4] = "budi", "ani", "caca"
hidup.bool[2] = true, false

def total(a):
  h.int = 0
  for i in range(a.len):
    h += a[i]
  return h

def terakhir(a):
  return a[a.len]

def tulis(a, awal):
  for i in range(a.len):
    print>>awal + str(i) + ". " + a[i]

def isi(a, x, sampai = 2):
  for i in range(sampai):
    a[i] = x

def jumlah(a.float[], kali.float):
  h.float = 0.0
  for i in range(a.len):
    h = h + a[i] * kali
  return h

def salin(dari, ke):
  for i in range(dari.len):
    if i <= ke.len:
      ke[i] = dari[i]

print>>total(nilai)
print>>terakhir(nilai) + terakhir(nilai)
print>>terakhir(suhu)
print>>terakhir(hidup)
tulis(nama, "- ")
isi(nilai, 7)
print>>total(nilai)
isi(nilai, 1, nilai.len)
print>>total(nilai)
isi(nama, "sama", 1)
isi(hidup, false)
print>>nama[1] + nama[2]
print>>hidup[1]
print>>jumlah(suhu, 2.0)
kecil.int[2] = 0
besar.int[7] = 0
nilai[2] = 9
salin(nilai, kecil)
salin(nilai, besar)
print>>total(kecil)
print>>total(besar)
print>>total(kecil) + total(besar) * total(nilai)
show>>{nilai[2]} " " {nilai.len}
print>>""
