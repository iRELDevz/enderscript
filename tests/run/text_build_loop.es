s.str = "abcdefghijklmnopqrstuvwxyz0123456789"
u.str = "日本x y"
t.str = "awal:"
i.int = 0
j.int = 0
for i in range(s.len):
    t = t + s[i]
print>>t
t = ""
for i in range(s.len):
    t = t + s[s.len - i + 1]
print>>t
t = "x"
for i in range(s.len):
    if s[i] is "c" or s[i] is "z":
        t = t + "<" + s[i] + ">"
    else:
        t = t + s[i]
print>>t
t = ""
for i in range(s.len):
    if i % 3 is 0:
        t = t + s[i]
print>>t
t = ""
for i in range(s.len):
    t = t + s[i] + "-"
    if i is 20:
        break
print>>t
t = ""
for i in range(u.len):
    t = t + u[i] + "."
print>>t
t = null
for i in range(s.len):
    if i > 100:
        t = t + s[i]
print>>t
for i in range(9):
    t = t + s[i]
print>>t
t = ""
for i in range(u.len):
    if u[i] is " ":
        t = t + "_"
    else:
        t = t + u[i]
print>>t
t = ""
for j in range(2):
    for i in range(3):
        t = t + s[i]
    for i in range(4):
        t = t + s[i]
    t = t + "|"
print>>t
def potong(p.str, dari.int):
    h.str = ""
    k.int = 0
    for k in range(dari, p.len):
        h = h + p[k]
    if p.len > 12:
        return h + potong(p[7] + p[7] + p[7] + p[7] + p[7] + p[7] + "ghij", 7)
    return h
print>>potong(s, 7)
u = "ab"
for i in range(14):
    u = u + u
t = ""
for i in range(u.len):
    t = t + u[i]
for i in range(u.len - 1):
    t = t + u[u.len - i + 1]
print>>t.len
print>>{t.len} " " {t[32769]} " " {t[32770]}
t = ""
for i in range(1, s.len, 2):
    t = t + s[i]
print>>t
