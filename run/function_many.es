// a very large number of recursive functions: those that do not get a slot still run the normal way
// 大量の再帰関数: 枠が割り当てられなかったものも通常どおり動く
// fungsi rekursifnya banyak banget: yang ga kebagian tempat tetep jalan kayak biasa
def f0(x, y, z):
  if x <= y:
    return z + 0
  return f0(f0(x - 1, y, z), f0(y - 1, z, x), f0(z - 1, x, y))
def f1(n):
  if n < 2:
    return n + 1
  return f1(n - 1) + f1(n - 2)
def f2(a, b):
  if a < 1 or b < 1:
    return b - 2
  return f2(a - 1, f2(a, b - 1) % 9)
def f3(n, s):
  if n is 0:
    return s
  return f3(n - 1, s * 3 + 3)
def f4(x, y, z):
  if x <= y:
    return z + 4
  return f4(f4(x - 1, y, z), f4(y - 1, z, x), f4(z - 1, x, y))
def f5(n):
  if n < 2:
    return n + 5
  return f5(n - 1) + f5(n - 2)
def f6(a, b):
  if a < 1 or b < 1:
    return b - 6
  return f6(a - 1, f6(a, b - 1) % 9)
def f7(n, s):
  if n is 0:
    return s
  return f7(n - 1, s * 3 + 7)
def f8(x, y, z):
  if x <= y:
    return z + 8
  return f8(f8(x - 1, y, z), f8(y - 1, z, x), f8(z - 1, x, y))
def f9(n):
  if n < 2:
    return n + 9
  return f9(n - 1) + f9(n - 2)
def f10(a, b):
  if a < 1 or b < 1:
    return b - 10
  return f10(a - 1, f10(a, b - 1) % 9)
def f11(n, s):
  if n is 0:
    return s
  return f11(n - 1, s * 3 + 11)
def f12(x, y, z):
  if x <= y:
    return z + 12
  return f12(f12(x - 1, y, z), f12(y - 1, z, x), f12(z - 1, x, y))
def f13(n):
  if n < 2:
    return n + 13
  return f13(n - 1) + f13(n - 2)
def f14(a, b):
  if a < 1 or b < 1:
    return b - 14
  return f14(a - 1, f14(a, b - 1) % 9)
def f15(n, s):
  if n is 0:
    return s
  return f15(n - 1, s * 3 + 15)
def f16(x, y, z):
  if x <= y:
    return z + 16
  return f16(f16(x - 1, y, z), f16(y - 1, z, x), f16(z - 1, x, y))
def f17(n):
  if n < 2:
    return n + 17
  return f17(n - 1) + f17(n - 2)
def f18(a, b):
  if a < 1 or b < 1:
    return b - 18
  return f18(a - 1, f18(a, b - 1) % 9)
def f19(n, s):
  if n is 0:
    return s
  return f19(n - 1, s * 3 + 19)
def f20(x, y, z):
  if x <= y:
    return z + 20
  return f20(f20(x - 1, y, z), f20(y - 1, z, x), f20(z - 1, x, y))
def f21(n):
  if n < 2:
    return n + 21
  return f21(n - 1) + f21(n - 2)
def f22(a, b):
  if a < 1 or b < 1:
    return b - 22
  return f22(a - 1, f22(a, b - 1) % 9)
def f23(n, s):
  if n is 0:
    return s
  return f23(n - 1, s * 3 + 23)
def f24(x, y, z):
  if x <= y:
    return z + 24
  return f24(f24(x - 1, y, z), f24(y - 1, z, x), f24(z - 1, x, y))
def f25(n):
  if n < 2:
    return n + 25
  return f25(n - 1) + f25(n - 2)
def f26(a, b):
  if a < 1 or b < 1:
    return b - 26
  return f26(a - 1, f26(a, b - 1) % 9)
def f27(n, s):
  if n is 0:
    return s
  return f27(n - 1, s * 3 + 27)
def f28(x, y, z):
  if x <= y:
    return z + 28
  return f28(f28(x - 1, y, z), f28(y - 1, z, x), f28(z - 1, x, y))
def f29(n):
  if n < 2:
    return n + 29
  return f29(n - 1) + f29(n - 2)
def f30(a, b):
  if a < 1 or b < 1:
    return b - 30
  return f30(a - 1, f30(a, b - 1) % 9)
def f31(n, s):
  if n is 0:
    return s
  return f31(n - 1, s * 3 + 31)
def f32(x, y, z):
  if x <= y:
    return z + 32
  return f32(f32(x - 1, y, z), f32(y - 1, z, x), f32(z - 1, x, y))
def f33(n):
  if n < 2:
    return n + 33
  return f33(n - 1) + f33(n - 2)
def f34(a, b):
  if a < 1 or b < 1:
    return b - 34
  return f34(a - 1, f34(a, b - 1) % 9)
def f35(n, s):
  if n is 0:
    return s
  return f35(n - 1, s * 3 + 35)
def f36(x, y, z):
  if x <= y:
    return z + 36
  return f36(f36(x - 1, y, z), f36(y - 1, z, x), f36(z - 1, x, y))
def f37(n):
  if n < 2:
    return n + 37
  return f37(n - 1) + f37(n - 2)
def f38(a, b):
  if a < 1 or b < 1:
    return b - 38
  return f38(a - 1, f38(a, b - 1) % 9)
def f39(n, s):
  if n is 0:
    return s
  return f39(n - 1, s * 3 + 39)
def f40(x, y, z):
  if x <= y:
    return z + 40
  return f40(f40(x - 1, y, z), f40(y - 1, z, x), f40(z - 1, x, y))
def f41(n):
  if n < 2:
    return n + 41
  return f41(n - 1) + f41(n - 2)
def f42(a, b):
  if a < 1 or b < 1:
    return b - 42
  return f42(a - 1, f42(a, b - 1) % 9)
def f43(n, s):
  if n is 0:
    return s
  return f43(n - 1, s * 3 + 43)
def f44(x, y, z):
  if x <= y:
    return z + 44
  return f44(f44(x - 1, y, z), f44(y - 1, z, x), f44(z - 1, x, y))
def f45(n):
  if n < 2:
    return n + 45
  return f45(n - 1) + f45(n - 2)
def f46(a, b):
  if a < 1 or b < 1:
    return b - 46
  return f46(a - 1, f46(a, b - 1) % 9)
def f47(n, s):
  if n is 0:
    return s
  return f47(n - 1, s * 3 + 47)
def f48(x, y, z):
  if x <= y:
    return z + 48
  return f48(f48(x - 1, y, z), f48(y - 1, z, x), f48(z - 1, x, y))
def f49(n):
  if n < 2:
    return n + 49
  return f49(n - 1) + f49(n - 2)
def f50(a, b):
  if a < 1 or b < 1:
    return b - 50
  return f50(a - 1, f50(a, b - 1) % 9)
def f51(n, s):
  if n is 0:
    return s
  return f51(n - 1, s * 3 + 51)
def f52(x, y, z):
  if x <= y:
    return z + 52
  return f52(f52(x - 1, y, z), f52(y - 1, z, x), f52(z - 1, x, y))
def f53(n):
  if n < 2:
    return n + 53
  return f53(n - 1) + f53(n - 2)
def f54(a, b):
  if a < 1 or b < 1:
    return b - 54
  return f54(a - 1, f54(a, b - 1) % 9)
def f55(n, s):
  if n is 0:
    return s
  return f55(n - 1, s * 3 + 55)
def f56(x, y, z):
  if x <= y:
    return z + 56
  return f56(f56(x - 1, y, z), f56(y - 1, z, x), f56(z - 1, x, y))
def f57(n):
  if n < 2:
    return n + 57
  return f57(n - 1) + f57(n - 2)
def f58(a, b):
  if a < 1 or b < 1:
    return b - 58
  return f58(a - 1, f58(a, b - 1) % 9)
def f59(n, s):
  if n is 0:
    return s
  return f59(n - 1, s * 3 + 59)
def f60(x, y, z):
  if x <= y:
    return z + 60
  return f60(f60(x - 1, y, z), f60(y - 1, z, x), f60(z - 1, x, y))
def f61(n):
  if n < 2:
    return n + 61
  return f61(n - 1) + f61(n - 2)
def f62(a, b):
  if a < 1 or b < 1:
    return b - 62
  return f62(a - 1, f62(a, b - 1) % 9)
def f63(n, s):
  if n is 0:
    return s
  return f63(n - 1, s * 3 + 63)
def f64(x, y, z):
  if x <= y:
    return z + 64
  return f64(f64(x - 1, y, z), f64(y - 1, z, x), f64(z - 1, x, y))
def f65(n):
  if n < 2:
    return n + 65
  return f65(n - 1) + f65(n - 2)
def f66(a, b):
  if a < 1 or b < 1:
    return b - 66
  return f66(a - 1, f66(a, b - 1) % 9)
def f67(n, s):
  if n is 0:
    return s
  return f67(n - 1, s * 3 + 67)
def f68(x, y, z):
  if x <= y:
    return z + 68
  return f68(f68(x - 1, y, z), f68(y - 1, z, x), f68(z - 1, x, y))
def f69(n):
  if n < 2:
    return n + 69
  return f69(n - 1) + f69(n - 2)
def f70(a, b):
  if a < 1 or b < 1:
    return b - 70
  return f70(a - 1, f70(a, b - 1) % 9)
def f71(n, s):
  if n is 0:
    return s
  return f71(n - 1, s * 3 + 71)
def f72(x, y, z):
  if x <= y:
    return z + 72
  return f72(f72(x - 1, y, z), f72(y - 1, z, x), f72(z - 1, x, y))
def f73(n):
  if n < 2:
    return n + 73
  return f73(n - 1) + f73(n - 2)
def f74(a, b):
  if a < 1 or b < 1:
    return b - 74
  return f74(a - 1, f74(a, b - 1) % 9)
def f75(n, s):
  if n is 0:
    return s
  return f75(n - 1, s * 3 + 75)
def f76(x, y, z):
  if x <= y:
    return z + 76
  return f76(f76(x - 1, y, z), f76(y - 1, z, x), f76(z - 1, x, y))
def f77(n):
  if n < 2:
    return n + 77
  return f77(n - 1) + f77(n - 2)
def f78(a, b):
  if a < 1 or b < 1:
    return b - 78
  return f78(a - 1, f78(a, b - 1) % 9)
def f79(n, s):
  if n is 0:
    return s
  return f79(n - 1, s * 3 + 79)
def f80(x, y, z):
  if x <= y:
    return z + 80
  return f80(f80(x - 1, y, z), f80(y - 1, z, x), f80(z - 1, x, y))
def f81(n):
  if n < 2:
    return n + 81
  return f81(n - 1) + f81(n - 2)
def f82(a, b):
  if a < 1 or b < 1:
    return b - 82
  return f82(a - 1, f82(a, b - 1) % 9)
def f83(n, s):
  if n is 0:
    return s
  return f83(n - 1, s * 3 + 83)
def f84(x, y, z):
  if x <= y:
    return z + 84
  return f84(f84(x - 1, y, z), f84(y - 1, z, x), f84(z - 1, x, y))
def f85(n):
  if n < 2:
    return n + 85
  return f85(n - 1) + f85(n - 2)
def f86(a, b):
  if a < 1 or b < 1:
    return b - 86
  return f86(a - 1, f86(a, b - 1) % 9)
def f87(n, s):
  if n is 0:
    return s
  return f87(n - 1, s * 3 + 87)
def f88(x, y, z):
  if x <= y:
    return z + 88
  return f88(f88(x - 1, y, z), f88(y - 1, z, x), f88(z - 1, x, y))
def f89(n):
  if n < 2:
    return n + 89
  return f89(n - 1) + f89(n - 2)
def f90(a, b):
  if a < 1 or b < 1:
    return b - 90
  return f90(a - 1, f90(a, b - 1) % 9)
def f91(n, s):
  if n is 0:
    return s
  return f91(n - 1, s * 3 + 91)
def f92(x, y, z):
  if x <= y:
    return z + 92
  return f92(f92(x - 1, y, z), f92(y - 1, z, x), f92(z - 1, x, y))
def f93(n):
  if n < 2:
    return n + 93
  return f93(n - 1) + f93(n - 2)
def f94(a, b):
  if a < 1 or b < 1:
    return b - 94
  return f94(a - 1, f94(a, b - 1) % 9)
def f95(n, s):
  if n is 0:
    return s
  return f95(n - 1, s * 3 + 95)
def f96(x, y, z):
  if x <= y:
    return z + 96
  return f96(f96(x - 1, y, z), f96(y - 1, z, x), f96(z - 1, x, y))
def f97(n):
  if n < 2:
    return n + 97
  return f97(n - 1) + f97(n - 2)
def f98(a, b):
  if a < 1 or b < 1:
    return b - 98
  return f98(a - 1, f98(a, b - 1) % 9)
def f99(n, s):
  if n is 0:
    return s
  return f99(n - 1, s * 3 + 99)
def f100(x, y, z):
  if x <= y:
    return z + 100
  return f100(f100(x - 1, y, z), f100(y - 1, z, x), f100(z - 1, x, y))
def f101(n):
  if n < 2:
    return n + 101
  return f101(n - 1) + f101(n - 2)
def f102(a, b):
  if a < 1 or b < 1:
    return b - 102
  return f102(a - 1, f102(a, b - 1) % 9)
def f103(n, s):
  if n is 0:
    return s
  return f103(n - 1, s * 3 + 103)
def f104(x, y, z):
  if x <= y:
    return z + 104
  return f104(f104(x - 1, y, z), f104(y - 1, z, x), f104(z - 1, x, y))
def f105(n):
  if n < 2:
    return n + 105
  return f105(n - 1) + f105(n - 2)
def f106(a, b):
  if a < 1 or b < 1:
    return b - 106
  return f106(a - 1, f106(a, b - 1) % 9)
def f107(n, s):
  if n is 0:
    return s
  return f107(n - 1, s * 3 + 107)
def f108(x, y, z):
  if x <= y:
    return z + 108
  return f108(f108(x - 1, y, z), f108(y - 1, z, x), f108(z - 1, x, y))
def f109(n):
  if n < 2:
    return n + 109
  return f109(n - 1) + f109(n - 2)
def f110(a, b):
  if a < 1 or b < 1:
    return b - 110
  return f110(a - 1, f110(a, b - 1) % 9)
def f111(n, s):
  if n is 0:
    return s
  return f111(n - 1, s * 3 + 111)
def f112(x, y, z):
  if x <= y:
    return z + 112
  return f112(f112(x - 1, y, z), f112(y - 1, z, x), f112(z - 1, x, y))
def f113(n):
  if n < 2:
    return n + 113
  return f113(n - 1) + f113(n - 2)
def f114(a, b):
  if a < 1 or b < 1:
    return b - 114
  return f114(a - 1, f114(a, b - 1) % 9)
def f115(n, s):
  if n is 0:
    return s
  return f115(n - 1, s * 3 + 115)
def f116(x, y, z):
  if x <= y:
    return z + 116
  return f116(f116(x - 1, y, z), f116(y - 1, z, x), f116(z - 1, x, y))
def f117(n):
  if n < 2:
    return n + 117
  return f117(n - 1) + f117(n - 2)
def f118(a, b):
  if a < 1 or b < 1:
    return b - 118
  return f118(a - 1, f118(a, b - 1) % 9)
def f119(n, s):
  if n is 0:
    return s
  return f119(n - 1, s * 3 + 119)
def f120(x, y, z):
  if x <= y:
    return z + 120
  return f120(f120(x - 1, y, z), f120(y - 1, z, x), f120(z - 1, x, y))
def f121(n):
  if n < 2:
    return n + 121
  return f121(n - 1) + f121(n - 2)
def f122(a, b):
  if a < 1 or b < 1:
    return b - 122
  return f122(a - 1, f122(a, b - 1) % 9)
def f123(n, s):
  if n is 0:
    return s
  return f123(n - 1, s * 3 + 123)
def f124(x, y, z):
  if x <= y:
    return z + 124
  return f124(f124(x - 1, y, z), f124(y - 1, z, x), f124(z - 1, x, y))
def f125(n):
  if n < 2:
    return n + 125
  return f125(n - 1) + f125(n - 2)
def f126(a, b):
  if a < 1 or b < 1:
    return b - 126
  return f126(a - 1, f126(a, b - 1) % 9)
def f127(n, s):
  if n is 0:
    return s
  return f127(n - 1, s * 3 + 127)
def f128(x, y, z):
  if x <= y:
    return z + 128
  return f128(f128(x - 1, y, z), f128(y - 1, z, x), f128(z - 1, x, y))
def f129(n):
  if n < 2:
    return n + 129
  return f129(n - 1) + f129(n - 2)
def f130(a, b):
  if a < 1 or b < 1:
    return b - 130
  return f130(a - 1, f130(a, b - 1) % 9)
def f131(n, s):
  if n is 0:
    return s
  return f131(n - 1, s * 3 + 131)
def f132(x, y, z):
  if x <= y:
    return z + 132
  return f132(f132(x - 1, y, z), f132(y - 1, z, x), f132(z - 1, x, y))
def f133(n):
  if n < 2:
    return n + 133
  return f133(n - 1) + f133(n - 2)
def f134(a, b):
  if a < 1 or b < 1:
    return b - 134
  return f134(a - 1, f134(a, b - 1) % 9)
def f135(n, s):
  if n is 0:
    return s
  return f135(n - 1, s * 3 + 135)
def f136(x, y, z):
  if x <= y:
    return z + 136
  return f136(f136(x - 1, y, z), f136(y - 1, z, x), f136(z - 1, x, y))
def f137(n):
  if n < 2:
    return n + 137
  return f137(n - 1) + f137(n - 2)
def f138(a, b):
  if a < 1 or b < 1:
    return b - 138
  return f138(a - 1, f138(a, b - 1) % 9)
def f139(n, s):
  if n is 0:
    return s
  return f139(n - 1, s * 3 + 139)
def f140(x, y, z):
  if x <= y:
    return z + 140
  return f140(f140(x - 1, y, z), f140(y - 1, z, x), f140(z - 1, x, y))
def f141(n):
  if n < 2:
    return n + 141
  return f141(n - 1) + f141(n - 2)
def f142(a, b):
  if a < 1 or b < 1:
    return b - 142
  return f142(a - 1, f142(a, b - 1) % 9)
def f143(n, s):
  if n is 0:
    return s
  return f143(n - 1, s * 3 + 143)
def f144(x, y, z):
  if x <= y:
    return z + 144
  return f144(f144(x - 1, y, z), f144(y - 1, z, x), f144(z - 1, x, y))
def f145(n):
  if n < 2:
    return n + 145
  return f145(n - 1) + f145(n - 2)
def f146(a, b):
  if a < 1 or b < 1:
    return b - 146
  return f146(a - 1, f146(a, b - 1) % 9)
def f147(n, s):
  if n is 0:
    return s
  return f147(n - 1, s * 3 + 147)
def f148(x, y, z):
  if x <= y:
    return z + 148
  return f148(f148(x - 1, y, z), f148(y - 1, z, x), f148(z - 1, x, y))
def f149(n):
  if n < 2:
    return n + 149
  return f149(n - 1) + f149(n - 2)
def f150(a, b):
  if a < 1 or b < 1:
    return b - 150
  return f150(a - 1, f150(a, b - 1) % 9)
def f151(n, s):
  if n is 0:
    return s
  return f151(n - 1, s * 3 + 151)
def f152(x, y, z):
  if x <= y:
    return z + 152
  return f152(f152(x - 1, y, z), f152(y - 1, z, x), f152(z - 1, x, y))
def f153(n):
  if n < 2:
    return n + 153
  return f153(n - 1) + f153(n - 2)
def f154(a, b):
  if a < 1 or b < 1:
    return b - 154
  return f154(a - 1, f154(a, b - 1) % 9)
def f155(n, s):
  if n is 0:
    return s
  return f155(n - 1, s * 3 + 155)
def f156(x, y, z):
  if x <= y:
    return z + 156
  return f156(f156(x - 1, y, z), f156(y - 1, z, x), f156(z - 1, x, y))
def f157(n):
  if n < 2:
    return n + 157
  return f157(n - 1) + f157(n - 2)
def f158(a, b):
  if a < 1 or b < 1:
    return b - 158
  return f158(a - 1, f158(a, b - 1) % 9)
def f159(n, s):
  if n is 0:
    return s
  return f159(n - 1, s * 3 + 159)

print>>{f0(3, 2, 1)}" "{f1(12)}" "{f2(4, 3)}" "{f3(20, 1)}
print>>{f4(3, 2, 1)}" "{f5(12)}" "{f6(4, 3)}" "{f7(20, 1)}
print>>{f8(3, 2, 1)}" "{f9(12)}" "{f10(4, 3)}" "{f11(20, 1)}
print>>{f12(3, 2, 1)}" "{f13(12)}" "{f14(4, 3)}" "{f15(20, 1)}
print>>{f16(3, 2, 1)}" "{f17(12)}" "{f18(4, 3)}" "{f19(20, 1)}
print>>{f20(3, 2, 1)}" "{f21(12)}" "{f22(4, 3)}" "{f23(20, 1)}
print>>{f24(3, 2, 1)}" "{f25(12)}" "{f26(4, 3)}" "{f27(20, 1)}
print>>{f28(3, 2, 1)}" "{f29(12)}" "{f30(4, 3)}" "{f31(20, 1)}
print>>{f32(3, 2, 1)}" "{f33(12)}" "{f34(4, 3)}" "{f35(20, 1)}
print>>{f36(3, 2, 1)}" "{f37(12)}" "{f38(4, 3)}" "{f39(20, 1)}
print>>{f40(3, 2, 1)}" "{f41(12)}" "{f42(4, 3)}" "{f43(20, 1)}
print>>{f44(3, 2, 1)}" "{f45(12)}" "{f46(4, 3)}" "{f47(20, 1)}
print>>{f48(3, 2, 1)}" "{f49(12)}" "{f50(4, 3)}" "{f51(20, 1)}
print>>{f52(3, 2, 1)}" "{f53(12)}" "{f54(4, 3)}" "{f55(20, 1)}
print>>{f56(3, 2, 1)}" "{f57(12)}" "{f58(4, 3)}" "{f59(20, 1)}
print>>{f60(3, 2, 1)}" "{f61(12)}" "{f62(4, 3)}" "{f63(20, 1)}
print>>{f64(3, 2, 1)}" "{f65(12)}" "{f66(4, 3)}" "{f67(20, 1)}
print>>{f68(3, 2, 1)}" "{f69(12)}" "{f70(4, 3)}" "{f71(20, 1)}
print>>{f72(3, 2, 1)}" "{f73(12)}" "{f74(4, 3)}" "{f75(20, 1)}
print>>{f76(3, 2, 1)}" "{f77(12)}" "{f78(4, 3)}" "{f79(20, 1)}
print>>{f80(3, 2, 1)}" "{f81(12)}" "{f82(4, 3)}" "{f83(20, 1)}
print>>{f84(3, 2, 1)}" "{f85(12)}" "{f86(4, 3)}" "{f87(20, 1)}
print>>{f88(3, 2, 1)}" "{f89(12)}" "{f90(4, 3)}" "{f91(20, 1)}
print>>{f92(3, 2, 1)}" "{f93(12)}" "{f94(4, 3)}" "{f95(20, 1)}
print>>{f96(3, 2, 1)}" "{f97(12)}" "{f98(4, 3)}" "{f99(20, 1)}
print>>{f100(3, 2, 1)}" "{f101(12)}" "{f102(4, 3)}" "{f103(20, 1)}
print>>{f104(3, 2, 1)}" "{f105(12)}" "{f106(4, 3)}" "{f107(20, 1)}
print>>{f108(3, 2, 1)}" "{f109(12)}" "{f110(4, 3)}" "{f111(20, 1)}
print>>{f112(3, 2, 1)}" "{f113(12)}" "{f114(4, 3)}" "{f115(20, 1)}
print>>{f116(3, 2, 1)}" "{f117(12)}" "{f118(4, 3)}" "{f119(20, 1)}
print>>{f120(3, 2, 1)}" "{f121(12)}" "{f122(4, 3)}" "{f123(20, 1)}
print>>{f124(3, 2, 1)}" "{f125(12)}" "{f126(4, 3)}" "{f127(20, 1)}
print>>{f128(3, 2, 1)}" "{f129(12)}" "{f130(4, 3)}" "{f131(20, 1)}
print>>{f132(3, 2, 1)}" "{f133(12)}" "{f134(4, 3)}" "{f135(20, 1)}
print>>{f136(3, 2, 1)}" "{f137(12)}" "{f138(4, 3)}" "{f139(20, 1)}
print>>{f140(3, 2, 1)}" "{f141(12)}" "{f142(4, 3)}" "{f143(20, 1)}
print>>{f144(3, 2, 1)}" "{f145(12)}" "{f146(4, 3)}" "{f147(20, 1)}
print>>{f148(3, 2, 1)}" "{f149(12)}" "{f150(4, 3)}" "{f151(20, 1)}
print>>{f152(3, 2, 1)}" "{f153(12)}" "{f154(4, 3)}" "{f155(20, 1)}
print>>{f156(3, 2, 1)}" "{f157(12)}" "{f158(4, 3)}" "{f159(20, 1)}
