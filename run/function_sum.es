// a return that adds to, subtracts from, or multiplies a call to itself
// 自分自身の呼び出しに加算、減算、乗算をする return
// return yang ditambah, dikurang, atau dikali sama panggilannya sendiri
def tambah(n):
  if n < 1:
    return 0
  return n + tambah(n - 1)

def belakang(n):
  if n < 1:
    return 0
  return belakang(n - 1) + n

def kurang(n):
  if n < 1:
    return 0
  return n - kurang(n - 1)

def kali(n):
  if n < 2:
    return 1
  return n * kali(n - 1)

def campur(n):
  if n is 0:
    return 1
  if n % 3 is 0:
    return 2 * campur(n - 1)
  if n % 3 is 1:
    return campur(n - 1) - 5
  return 7 - campur(n - 1)

def negatif(n):
  if n < 1:
    return 3
  return -negatif(n - 1)

print>>{tambah(2000000)}" "{belakang(2000000)}
print>>{kurang(9)}" "{kurang(10)}" "{kali(10)}" "{kali(1)}
for x in range(8):
  print>>{campur(x)}" "{negatif(x)}

// isi variabel, terus dipake atau ga dipake di return
def dipakai(n, a):
  if n < 3:
    return a
  hasil.int = dipakai(n - 3, 7)
  return dipakai(n - 2, hasil + 1)

def cuma_dipanggil(n):
  if n is 0:
    print>>"nol"
    return 1
  buang.int = cuma_dipanggil(n - 1)
  return cuma_dipanggil(n - 1)

print>>{dipakai(1, 5)}" "{dipakai(3, 1)}" "{dipakai(9, 1)}
print>>cuma_dipanggil(2)
