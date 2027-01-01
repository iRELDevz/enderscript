declare.t = str
declare.n = int
declare.f = float
declare.b = bool
n = 17
t = "umur " + str(n)
print>>t
print>>str(n)
print>>str(-2147483647 - 1)
print>>str(n * 2) + "/" + str(n - 20)
f = 2.5
print>>str(f) + " " + str(f * 2) + " " + str(0.1)
b = true
print>>str(b) + str(false)
print>>str("tetap") + str(t)
n = str(12345).len
print>>n
t = ""
i.int = 0
for i in range(12):
    t = t + str(i) + ","
print>>t
t = str(n) + t
print>>t
def nomor(x.int, isi.str):
    return "[" + str(x) + isi + "]"
print>>nomor(7, str(8) + "!")
ta.str[2] = "a", "b"
ta[2] = str(n) + ta[1]
print>>ta[2]
if str(n) is "5":
    print>>"sama"
print>>int(str(n) + "0") + 1
