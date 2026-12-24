nama.str = "kota élan 日本😀!"
i.int = 6
print>>nama[1]
print>>nama[i]
print>>nama[nama.len]
print>>nama[i + 5] + nama[12] + nama[13]
ta.str[3] = "satu", "", "tiga"
print>>ta[3][2]
ta[2] = nama[3]
print>>ta[2]
def balik(t.str):
    return t + "?"
print>>balik("ok")[3]
if nama[1] is "k" and nama[6] is "é" and nama[13] isnot "日":
    print>>"cocok"
if nama[2] is nama[4]:
    print>>"salah"
else:
    print>>"beda"
t.str = "a7b"
print>>int(t[2]) + 1
print>>int(t[1])
print>>float(t[2])
print>>{t[1]} "-" {t[3]} " " {t[2].len}
t = t[3]
print>>t
t = t[1]
print>>t
