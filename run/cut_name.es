// a user-defined function with the same name is still the one that gets used
// 同名の自作関数がある場合は、そちらを優先して使う
// fungsi buatan sendiri yang namanya sama tetep yang dipake
def cut.int(a.int, b.int):
  return a - b

def find.str(a.str):
  return "ketemu " + a

print>>cut(10, 3)
print>>find("budi")
