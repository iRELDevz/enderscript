v1.float = 1.5
v2.float = 2.5
v3.float = 3.5
v4.float = 4.5
v5.float = 5.5
v6.float = 6.5
v7.float = 7.5
v8.float = 8.5
v9.float = 9.5
v10.float = 10.5
v11.float = 11.5
v12.float = 12.5
v13.float = 13.5
v14.float = 14.5
v15.float = 15.5
v16.float = 16.5
v17.float = 17.5
v18.float = 18.5
v19.float = 19.5
v20.float = 20.5
v21.float = 21.5
v22.float = 22.5
v23.float = 23.5
v24.float = 24.5
v25.float = 25.5
v26.float = 26.5
v27.float = 27.5
v28.float = 28.5
v29.float = 29.5
v30.float = 30.5
i.int = 0
s.float = 0
for i in range(200):
  v1 = v1 * 0.5 + v2 * 0.25 + i
  v2 = v2 * 0.5 + v3 * 0.25 + i
  v3 += v4 * 0.125 - v10 * 0.0625
  if v3 > 1000:
    v3 -= 999.5
  v4 = v4 * 0.5 + v5 * 0.25 + i
  v5 = v5 * 0.5 + v6 * 0.25 + i
  v6 += v7 * 0.125 - v13 * 0.0625
  if v6 > 1000:
    v6 -= 999.5
  v7 = v7 * 0.5 + v8 * 0.25 + i
  v8 = v8 * 0.5 + v9 * 0.25 + i
  v9 += v10 * 0.125 - v16 * 0.0625
  if v9 > 1000:
    v9 -= 999.5
  v10 = v10 * 0.5 + v11 * 0.25 + i
  v11 = v11 * 0.5 + v12 * 0.25 + i
  v12 += v13 * 0.125 - v19 * 0.0625
  if v12 > 1000:
    v12 -= 999.5
  v13 = v13 * 0.5 + v14 * 0.25 + i
  v14 = v14 * 0.5 + v15 * 0.25 + i
  v15 += v16 * 0.125 - v22 * 0.0625
  if v15 > 1000:
    v15 -= 999.5
  v16 = v16 * 0.5 + v17 * 0.25 + i
  v17 = v17 * 0.5 + v18 * 0.25 + i
  v18 += v19 * 0.125 - v25 * 0.0625
  if v18 > 1000:
    v18 -= 999.5
  v19 = v19 * 0.5 + v20 * 0.25 + i
  v20 = v20 * 0.5 + v21 * 0.25 + i
  v21 += v22 * 0.125 - v28 * 0.0625
  if v21 > 1000:
    v21 -= 999.5
  v22 = v22 * 0.5 + v23 * 0.25 + i
  v23 = v23 * 0.5 + v24 * 0.25 + i
  v24 += v25 * 0.125 - v1 * 0.0625
  if v24 > 1000:
    v24 -= 999.5
  v25 = v25 * 0.5 + v26 * 0.25 + i
  v26 = v26 * 0.5 + v27 * 0.25 + i
  v27 += v28 * 0.125 - v4 * 0.0625
  if v27 > 1000:
    v27 -= 999.5
  v28 = v28 * 0.5 + v29 * 0.25 + i
  v29 = v29 * 0.5 + v30 * 0.25 + i
  v30 += v1 * 0.125 - v7 * 0.0625
  if v30 > 1000:
    v30 -= 999.5
  s += v1 + v2 + v3 + v4 + v5 + v6 + v7 + v8 + v9 + v10 + v11 + v12 + v13 + v14 + v15 + v16 + v17 + v18 + v19 + v20 + v21 + v22 + v23 + v24 + v25 + v26 + v27 + v28 + v29 + v30
print>>v1
print>>v2
print>>v3
print>>v4
print>>v5
print>>v6
print>>v7
print>>v8
print>>v9
print>>v10
print>>v11
print>>v12
print>>v13
print>>v14
print>>v15
print>>v16
print>>v17
print>>v18
print>>v19
print>>v20
print>>v21
print>>v22
print>>v23
print>>v24
print>>v25
print>>v26
print>>v27
print>>v28
print>>v29
print>>v30
print>>s
