s.str = "ab"
t.str = ""
i.int = 0
for i in range(14):
    s = s + s
for i in range(s.len):
    t = t + s[i]
print>>t.len
for i in range(s.len):
    if i is 32767:
        print>>"hampir"
    t = t + s[i]
print>>t.len
