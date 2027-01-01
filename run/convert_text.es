print>>int("42")
print>>int("  -17 ekor")
print>>int("+8")
print>>int("budi")
print>>int("")
print>>int("3.99")
print>>float("2.5") + 1
print>>float("-.5e1x")
print>>float("nol")
t.str = "12"
print>>int(t) + 1
t = t + "3"
print>>int(t) + 1
t = "0.125"
print>>float(t) * 8
t = null
print>>int(t)
print>>float(t)
a.str[3] = "1", "20", "300"
total.int = 0
for i in range(3):
  total += int(a[i])
print>>total
f.float = 0
for i in range(3):
  f += float(a[i] + "." + a[i])
print>>f
