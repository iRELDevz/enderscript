ta.str[10] = "", "a", "ab a", "kasur rusak", "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa", "12121212121212121212121212121212", "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxz", "kasur rusakkasur rusakkasur rusakkasur rusakkasur rusakkasur rusakz1", "é日😀z z", "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa日aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
def cek(s.str):
    i.int = 0
    huruf.int = 0
    angka.int = 0
    a.int = 1
    b.int = 0
    kanan.int = 0
    kembar.int = 0
    for i in range(s.len):
        if s[i] is "a" or s[i] is "i" or s[i] is "u" or s[i] is "e" or s[i] is "o":
            huruf += 1
        angka += int(s[i])
    kanan = s.len
    while kanan >= 1 and s[kanan] isnot " ":
        kanan -= 1
    b = s.len
    while a < b and s[a] is s[b]:
        a += 1
        b -= 1
    for i in range(s.len - 1):
        if s[i] is s[i + 1]:
            kembar = i
            break
    i = 1
    while i <= s.len and s[i] isnot "z":
        i += 1
    print>>{s.len} " " {huruf} " " {angka} " " {i} " " {kanan} " " {a} " " {kembar}
j.int = 0
for j in range(10):
    cek(ta[j])
