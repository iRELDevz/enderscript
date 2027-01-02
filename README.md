# EnderScript 1.4.1

English · Bahasa Indonesia · 日本語 · 简体中文

<details open>
<summary><b>English</b></summary>

This repository is the original and first repository of the EnderScript project. Other repositories are supporting repositories only and cannot be claimed as the original EnderScript project repository.

EnderScript compiles straight to machine code, with no interpreter, VM, garbage collector, or large runtime. The compiler itself is written entirely in assembly and writes the exe file on its own, so building a program needs no assembler, linker, or other toolchain.

> **Note:** `range(n)` runs from **1 to n inclusive**, unlike Python. `for i in range(3):` gives `i` = 1, 2, 3. Arrays are numbered from 1 too.

## Why EnderScript

### Fast

The compiler applies optimizations aimed at loops and arithmetic. All of them come from one shared source, so every target gets the same ones:

- Loops run up to 32 iterations at a time with SIMD, including outer loops such as in matrix multiplication. On x64 and x86 the program carries both an AVX2 and an SSE2 version and picks one when it starts. ARM64 uses NEON.
- Loops over decimal arrays use SIMD too, and the result stays exactly the same down to the last digit.
- A loop that keeps a value from the round before, as in counting words or changes, can use SIMD as well: the first round runs on its own, and after that the old value is read from the array again.
- Heavy loops whose iterations don't depend on each other are split across several CPU cores. The result stays the same, and extra cores join in only when the loop runs long enough to gain from it.
- An array that gets fully reversed on every pass of a loop isn't moved back and forth. Two reversals cancel out, so the compiler only keeps track of the direction and reverses the array at most once, after the loop.
- Loops made only of adds and multiplies become a formula, and an inner loop that always gives the same result runs once. An outer loop that only adds to the same array elements every round becomes a single pass over the array.
- A function call inside a loop, such as `while i < hitung(n)`, runs only once when its answer can't change while the loop runs.
- An array item that stays the same in an inner loop, such as `v[i] += ...` inside `for j`, is kept in a register and written once at the end.
- A loop whose rounds build on each other can still use SIMD when it only looks for a maximum or minimum, or keeps a running total, as in edit distance or longest common subsequence. The compiler guesses how the rounds connect and checks the guess every time. If it is ever wrong, the normal loop takes over from there. This needs AVX2.
- A function that calls itself is rewritten so that few real calls remain. When the answer depends only on the values passed in, an answer that was already worked out is reused. A call at the very end becomes a loop, and short functions are copied into themselves a few levels deep.
- Loops are unrolled to match the pattern of `i % m`, so most of the `if`s in the body disappear.
- Value ranges are tracked through loops and conditions. Array index checks, sign handling, and branches that can never happen are dropped. When the index moves steadily, the check happens once before the loop.
- Arrays whose values fit are stored in 1 or 2 bytes per element.
- A loop that reads a text with `byte(teks, i)` reads it straight from memory like an array, and the position is checked once before the loop. A range such as `c >= 48 and c <= 57`, or a pair such as `c is 65 or c is 97`, needs one comparison, and `(x >> 7) | (x << 25)` on a `uint` is a single rotate instruction.
- Division and `%` by a constant never use a divide instruction. Chains of `%` are merged, and "divisible by" is tested without computing the remainder.
- Variables and loop counters live in registers, and short `if`s become branchless code.
- Small functions are placed right where they are called, so the call itself costs nothing.

Benchmark results on Windows 32-bit (ms, fastest run, every language produces exactly the same output):

| Benchmark | EnderScript | C | C++ | Zig |
|---|---|---|---|---|
| hello | 10.8 | 12.0 | 12.2 | 11.0 |
| lcg | 52.0 | 153.0 | 152.0 | 233.8 |
| fizz | 52.3 | 322.2 | 319.2 | 322.9 |
| modchain | 242.5 | 381.8 | 378.0 | 380.1 |
| sieve | 33.2 | 63.6 | 63.0 | 66.0 |
| print | 29.3 | 104.9 | 113.4 | 34.5 |
| pipe | 39.5 | 252.1 | 1482.6 | 41.1 |

Benchmark results on Windows x64 (ms, fastest run, every language produces exactly the same output):

| Benchmark | EnderScript | C | C++ | Rust | Zig | Python |
|---|---|---|---|---|---|---|
| hello | 8.4 | 9.6 | 9.8 | 10.4 | 8.7 | 29.5 |
| lcg | 38.5 | 186.3 | 187.0 | 188.9 | 188.4 | 33673.0 |
| fizz | 46.0 | 277.7 | 277.4 | 275.5 | 274.3 | 17619.9 |
| modchain | 212.0 | 409.6 | 407.4 | 406.4 | 386.7 | 12134.1 |
| sieve | 29.9 | 61.4 | 60.9 | 60.9 | 61.3 | 2638.0 |
| print | 26.1 | 88.0 | 103.0 | 40.9 | 29.9 | 627.2 |
| pipe | 34.8 | 193.4 | 1125.3 | 53.1 | 37.1 | 407.4 |

C and C++ are built with clang (`zig cc -O2`), Rust with `rustc -C opt-level=3`, and Zig with `-O ReleaseFast`. `zig` builds for the CPU it runs on, so C, C++, and Zig use AVX2 here as well, while the Rust flags produce code for every x64 CPU. An EnderScript program runs on every CPU of its type and picks AVX2 by itself. The source of every benchmark, the exact flags, and a script to rerun them are in [enderscript-bench](https://github.com/iRELDevz/enderscript-bench). ARM64 benchmarks are not available yet.

### Small

- The compiler is a single file: 380 KB for Windows x64, 526 KB for x86, and 485 KB for ARM64.
- The program `print>>"halo"` becomes a 4 KB exe.

### Easy to remember

- The type is attached to the name: `umur.int = 17`.
- Readable words: `is`, `isnot`, `and`, `or`, `not`, `elif`. `==` and `!=` also work.
- Short form: `if a or b is 3:` means `a is 3 or b is 3`.
- `print>>` and `show>>` for output, with values inserted through `{ }`.
- `loops(n):` repeats n times without a variable, and staged loops run several blocks in order.
- No `main` and no semicolons.

### Safe and clear

- Types are checked before the program runs.
- Error messages give the file, line, and column.
- Int overflow always wraps, and division by zero is reported with its line number.
- Source files saved with a UTF-8 BOM (Notepad, PowerShell 5.1) are accepted.
- `input` has no total size limit. Each line can be up to 65535 bytes.

### Not available yet

Looking up host names (DNS).

## Target

| CPU | Windows | Linux |
|---|---|---|
| x64 | PE32+ | ELF64 |
| x86 (32-bit) | PE32 | ELF32 |
| ARM64 | PE32+ ARM64 | ELF64 |

All six targets are built from the same source in `src`, with the same version, features, and optimizations. The full test suite runs for each of them on real Windows and Linux machines, x64 and ARM64 alike (GitHub Actions).

## Download

Get the file for your machine from the [releases](https://github.com/iRELDevz/enderscript/releases) page: Windows or Linux, x64, x86, or ARM64. Nothing to install, extract it and run `ender.exe` (`ender` on Linux).

## Build it yourself

The only requirement is [NASM](https://www.nasm.us). No C compiler, linker, or SDK.

```
.\build.ps1
.\build.ps1 -Arch x86
.\build.ps1 -Os linux -Arch arm64
```

Without parameters it builds for the machine it runs on. Any target can be built from any machine. The result is at `build\<os>-<arch>\ender.exe`, or `ender` for Linux. On Linux, run it with `pwsh ./build.ps1`.

## Usage

```
ender <file.es>
ender examine <file.es>
ender run <file.es>
ender --version
ender --help
```

`ender <file.es>` builds the program into the `.ender` folder and runs it. `examine` checks syntax, semantics, and types and runs code generation without writing a file. `run` runs the program built earlier in `.ender` without building it again.

## Example program

Save as `main.es`:

```
nama.str = "Ender"
umur.int = 17
aktif.bool = true

print>>"halo "{nama}", umur "{umur}

if umur >= 17 and aktif is true:
  print>>"dewasa"
elif umur > 12:
  print>>"remaja"
else :
  print>>"anak"

jumlah.int = 0
for i in range(5):
  jumlah = jumlah + i
print>>"jumlah "{jumlah}
```

Run it with `ender main.es`. Output:

```
halo Ender, umur 17
dewasa
jumlah 15
```

## Syntax

### Variables

A variable is declared with `name.type = value`. There are five types:

| Type | Contents | Default when empty |
|---|---|---|
| `int` | Signed 32-bit integer, -2147483648 to 2147483647 | `0` |
| `uint` | 32-bit integer without a minus sign, 0 to 4294967295 | `0` |
| `float` | Decimal number, 64-bit, about 15 digits | `0.0` |
| `str` | Text up to 16000000 bytes | `null` |
| `bool` | `true` or `false` | `false` |

```
a.str = "DATA"
a2.str = 'DATA'
a3.str = `DATA`
b.int = 12
c.int = -7
d.bool = true
z.int =
```

An existing variable is reassigned without writing its type:

```
b = 30
b =
k.int = b
```

`b =` resets `b` to its default value. `k.int = b` copies the value of another variable of the same type. Declaring a variable again with the same type only gives a warning, and the last declaration wins. Declaring it again with a different type is an error.

Variables can also be declared first with `declare.name = type`. After that only the name is needed:

```
declare.nama = str
declare.umur = int
declare.aktif = bool

nama = "Ender"
umur = 17
aktif = true
```

`declare.umur = int` does the same as `umur.int =`, so both ways can be mixed. Until it gets a value, the variable holds the default of its type. Arrays are still declared with `name.type[N] =`.

A variable name starts with a letter or `_`, followed by letters, digits, or `_`, up to 64 characters. Keywords cannot be used as names.

### Printing

| Command | Newline at the end |
|---|---|
| `print>>` | Yes |
| `print.s>>` | Yes, same as `print>>` |
| `show>>` | No |

```
print>>"Hello World"
print.s>>'Hello World'
show>>`Hello World`
print>>10
print>>true
print>>b
print>>"umur : "{b}" tahun"
print>>""
```

- Strings can be written with `"..."`, `'...'`, or `` `...` ``. All three are the same and support the escapes `\n \t \r \0 \\ \" \' \``.
- To combine text and values, write the parts in order and wrap values in `{ }`. `print>>"a" b` is an error; the correct form is `print>>"a"{b}`.
- An empty `str` prints as `null`. An empty line is printed with `print>>""`.

### Arithmetic

```
a.int = 1 + 2 * 3
b.int = (a - 4) * -2
a = a + 1
c.int = a / 2 % 3
print>>"hasil : "{a * b}
a += 10
a -= 1
a *= 2
a /= 2
a %= 5
```

- Operators `+ - * / %`, unary minus, and parentheses. `* / %` are evaluated before `+ -`.
- Operands are `int` or `float`, and `+` also joins two texts (both are explained below). `int` results beyond the 32-bit range wrap around.
- `a += 10` is short for `a = a + 10`. `-=`, `*=`, `/=`, and `%=` work the same way. They also change array elements, such as `nilai[2] += 5`.
- With `int`, `/` and `%` truncate toward zero: `-10 / 3` is `-3` and `-10 % 3` is `-1`.
- Division by zero found at compile time is an error. If it happens while the program runs, the program prints `runtime error: division by zero on line N` and exits with code 1.

### Bits and bytes

```
warna.int = 0xFF8000
merah.int = warna >> 16 & 0xFF
print>>merah
saklar.int = 0b0101
saklar |= 0b1000
saklar &= ~1
print>>saklar

paket.str = char(4) + "halo"
print>>paket.size
for i in range(1, paket.size):
  print>>byte(paket, i)
```

- `&` keeps the bits that are on in both numbers, `|` the bits that are on in either one, and `^` the bits that differ. `~a` flips every bit.
- `a << 3` shifts the bits to the left and `a >> 3` to the right. `>>` keeps the sign. Only the lowest 5 bits of the second number are used, so `a << 32` is the same as `a << 0`.
- They need `int` on both sides and are evaluated after `+ -`, in the order `<< >>`, `&`, `^`, `|`. `&=`, `|=`, `^=`, `<<=`, and `>>=` also work.
- `0xFF` is a hexadecimal number and `0b1010` a binary one. They can use all 32 bits, so `0xFFFFFFFF` is `-1`.
- `char(65)` makes a text of one byte. `byte(teks, 1)` reads the first byte as a number from 0 to 255, and `teks.size` is the number of bytes. `teks.len` counts characters instead, so `"é"` has `.len` 1 and `.size` 2.
- A text can hold any bytes, including 0, so it can also be used for binary data such as network packets.

Numbers larger than 255 take several bytes:

```
paket.str = char(1392, 4) + char(17091, 2)
print>>paket.size
print>>byte(paket, 1, 4)
print>>byte(paket, 5, 2)
```

This prints `6`, `1392`, and `17091`.

- `char(number, 4)` makes a text of 4 bytes from a number, and `byte(text, 5, 2)` reads 2 bytes as one number, starting at byte 5. The count is written as 1 to 4.
- The largest part comes first, which is the order used in network packets. With a minus, such as `char(1392, -4)` and `byte(paket, 1, -4)`, the smallest part comes first, as in most files made on a PC.
- 4 bytes use all 32 bits, so the result can be negative. Store it in a `uint` if it should not be.

### Decimal numbers

```
declare.harga = float
harga = 2.5
jumlah.int = 3

print>>{harga * jumlah}
print>>{10 / 4}
print>>{10 / 4.0}
harga += 0.25
print>>harga
```

This prints `7.5`, `2`, `2.5`, and `2.75`.

- A number with a decimal point or an exponent is a `float`: `2.5`, `0.1`, `1.5e10`. The point needs a digit on both sides, so write `0.5` instead of `.5`.
- `+ - * /` and comparisons work with `float`. When an `int` meets a `float`, the `int` becomes a `float` first. That is why `10 / 4` is `2` but `10 / 4.0` is `2.5`.
- A `float` variable accepts an `int`, so `harga = 5` stores `5.0`. The other way around is an error, because the part after the point would be lost. Use `int(harga)` when that is what you want.
- `%`, `range(...)`, `loops(n)`, and array indexes only accept `int`.
- Values are stored in 64 bits as in most languages, so some of them are not exact: `0.1 + 0.2` prints `0.30000000000000004`. Compare with `<` or `>` rather than `==`.
- Division by zero stops the program with the same error as for `int`.
- A function parameter without a written type becomes `float` if one of its calls passes a `float`.

### Numbers without a minus

```
def crc32.uint(teks.str):
  h.uint = 0xFFFFFFFF
  for i in range(teks.size):
    h ^= byte(teks, i)
    loops(8):
      if h & 1 is 1:
        h = h >> 1 ^ 0xEDB88320
      else:
        h = h >> 1
  return ~h

print>>crc32("123456789")
```

This prints `3421780262`.

- A `uint` holds 0 to 4294967295. It is made for checksums, hashes, and counters in network packets, where all 32 bits are part of the number.
- `+ - *` wrap around as with `int`: 0 minus 1 is 4294967295. `/`, `%`, `>>`, and comparisons treat all 32 bits as a number without a minus.
- When an `int` meets a `uint`, the `int` becomes a `uint` first, so an `int` of -1 counts as 4294967295 there. Turn the `uint` into an `int` with `int(x)` when the minus matters.
- `uint(x)` works like `int(x)`. A `uint` can be stored in an `int` variable and the other way around. The 32 bits stay the same.

### Joining text

```
nama.str = "budi"
nama = "halo " + nama
nama += "!"
print>>nama
```

This prints `halo budi!`.

- `+` between two `str` values joins them into one text. `nama += "!"` is short for `nama = nama + "!"`.
- Both sides must be `str`. A number is turned into text with `str(x)` first: `nama + str(17)`. When it only has to be printed, `{ }` is enough: `print>>"umur : "{umur}`.
- `null` counts as empty text when joined.
- `nama.len` is the number of characters in the text, so `"budi"` gives 4 and `"é"` gives 1. Empty text and `null` give 0. It also works on array elements and function results: `kota[2].len`, `sapa("budi").len`.
- The result can be up to 16000000 bytes. If it gets longer while the program runs, the program prints `runtime error: text is longer than 16000000 bytes on line N` and exits with code 1.

### Taking one letter

```
declare.nama = str
declare.balik = str
nama = "budi"

print>>nama[1]
print>>nama[nama.len]

for i in range(nama.len, 1, -1):
  balik = balik + nama[i]
print>>balik
```

This prints `b`, `i`, and `idub`.

- `nama[1]` is the first letter and `nama[nama.len]` the last one. The number must be an `int`, and it can be a variable or a calculation, such as `nama[i + 1]`.
- The result is a `str` with one letter. It can be compared, joined, stored, and passed to a function: `if nama[1] is "b":`.
- Letters are counted, not bytes, so `"é"` and `"日"` are one letter each.
- It also works on array elements and function results: `kota[2][1]`, `sapa("budi")[1]`.
- Letters can only be read. To change a text, build a new one in a loop as above.
- A number outside the text stops the program with `runtime error: text index out of range on line N` and exit code 1.

### Cutting and finding text

```
declare.pesan = str
declare.mulai = int
pesan = "requestedName|budi;tankIDName|agus;protocol|209"

print>>cut("Selamat pagi", 1, 7)
print>>cut("Selamat pagi", 9)
print>>find("Selamat pagi", "pagi")

def nilai(teks, kunci):
  mulai = find(teks, kunci)
  if mulai is 0:
    return ""
  mulai += kunci.len
  return cut(teks, mulai, find(teks + ";", ";", mulai) - mulai)

print>>nilai(pesan, "tankIDName|")
print>>int(nilai(pesan, "protocol|")) + 1
```

This prints `Selamat`, `pagi`, `9`, `agus`, and `210`.

- `cut(text, start, count)` is the part of a text that begins at letter `start` and is `count` letters long. Without `count`, or with a negative one, it goes on to the end.
- `cut` never stops the program. Whatever lies outside the text is left out, so `cut("budi", 3, 100)` is `"di"` and `cut("budi", 9)` is `""`.
- `find(text, word)` is the number of the letter where `word` first begins, or 0 if it is not there. `find(text, word, start)` begins looking at letter `start`.
- The numbers count letters, just like `nama[1]` and `.len`. `cutbyte` and `findbyte` do the same with bytes, for binary data such as network packets. They fit together with `byte` and `.size`.
- On text with only one-byte letters both kinds are almost equally fast. On long text with other letters, such as Japanese, `cutbyte` and `findbyte` are faster because no letters have to be counted.
- To check how a text begins, compare the piece directly: `if cut(pesan, 1, 5) is "token":`. Nothing is copied for that.
- `cut` on `null` gives `null`, and `find` on `null` gives 0. A `start` of 0 written as a number is a compile error, because the first letter is number 1.
- A function of your own named `cut` or `find` is used instead of the built-in one.

### Converting types

```
declare.teks = str
teks = "25"

print>>int(2.7)
print>>int(teks) + 1
print>>float(5) / 2
print>>float("1.5")
teks = "umur " + str(17)
print>>teks
```

This prints `2`, `26`, `2.5`, `1.5`, and `umur 17`.

- `int(x)` turns a `float` or a text into an `int`. The part after the point is dropped, not rounded: `int(2.7)` is `2` and `int(-2.7)` is `-2`.
- `float(x)` turns an `int` or a text into a `float`.
- `str(x)` turns an `int`, a `float`, or a `bool` into a text, written the same way as `print>>` writes it: `str(17)` is `"17"` and `str(true)` is `"true"`.
- A text is read the same way as `input`: the number at the start counts, and a text without a number gives 0. So `int("12 kg")` is `12` and `int("abc")` is `0`.
- A `float` that does not fit in an `int` becomes the closest `int`: `int(1e10)` is `2147483647`.
- A `bool` can only be converted with `str(x)`. `null` cannot be converted.

### Random numbers

```
declare.rahasia = int
declare.tebak = int
rahasia = random(1, 10)

while tebak isnot rahasia:
  tebak = input>>"Tebak 1 sampai 10: "
print>>"Benar!"
```

- `random(1, 10)` gives a random `int` from 1 to 10. Both ends are included, and every number is equally likely.
- The numbers are different each time the program runs.
- Both values must be `int`. They can be variables, and their order does not matter.
- `random` is not a keyword, so a variable or a function of your own may still use that name.
- Do not use it for passwords or other secrets, because its numbers can be predicted.

### if, elif, else

```
if a is "ka":
  print>>"satu"
elif a == "kb" or a == "kc":
  print>>"dua"
else :
  print>>"lain"

if x > 3 and y <= 10:
  print>>"masuk"

if a or b is "Hellowin":
  print>>"salah satu"

menang.bool = true
if menang:
  print>>"hore"
if not menang:
  print>>"coba lagi"

if (x < 3 or x > 10) and menang:
  print>>"boleh"
```

| Operator | Meaning | Types |
|---|---|---|
| `is`, `==` | equal | int, str, bool |
| `isnot`, `!=` | not equal | int, str, bool |
| `<`, `>`, `<=`, `>=` | comparison | int |
| `and` | both sides are true | conditions |
| `or` | one or both sides are true | conditions |
| `not` | reverses the condition after it | conditions |

- A `bool` can stand on its own: `if menang:` is the same as `if menang is true:`. This also works for array elements and function results.
- `not` binds tightest: `not a is 3 and b` means `(not (a is 3)) and b`.
- `and` binds tighter than `or`. Evaluation stops as soon as the result is known.
- Parentheses group conditions: in `(x < 3 or x > 10) and menang`, the `or` is worked out first. `not (a is 1 or b is 1)` reverses everything inside. Each value is compared inside the parentheses, so `(a or b) is 1` is an error.
- One condition can hold up to 8000 comparisons.
- Short form: `x or y is Z` means `x is Z or y is Z`, and `x and y is Z` means `x is Z and y is Z`.
- Strings are compared by content and can be compared with `null`.
- `if`, `elif`, and `else` lines end with `:`. The block body is indented deeper. Any number of spaces works as long as it is the same within one block, and tabs cannot be mixed with spaces.
- `elif` and `else` are written at the same indentation as their `if`, right after the previous block.
- Inside a block, `int` and `bool` variables can only be reassigned if they were declared before the block. Declaring a new `str` inside a block is not allowed.

### Loops

```
for i in range(10):
  print>>i

for i in range(3, 6):
  print>>i

for i in range(1, 9, 2):
  print>>i

loops(3):
  print>>"ulang"

declare.air = int
air = 0
while air < 100:
  air += 30
  print>>"isi gelas : "{air}
```

- `for v in range(n):` runs the block with `v` = 1, 2, up to n. When the loop finishes, `v` holds n. At the top level, `v` is created as an `int` automatically.
- `range(3, 6)` counts from the first number to the last: 3, 4, 5, 6.
- `range(1, 9, 2)` counts in steps of 2: 1, 3, 5, 7, 9. A negative step counts down: `range(5, 1, -1)` gives 5, 4, 3, 2, 1. If the step does not land exactly on the last number, the loop stops before it. A step of 0 is an error.
- `loops(n):` runs the block n times without a variable.
- `while condition:` repeats the block for as long as the condition is true. The condition is written like the one in `if` and is checked before every round, so the block may never run. `while true:` repeats until `break`.
- The values in `range(...)` and `loops(n)` are evaluated once at the start. If there is nothing to count, such as `range(0)` or `range(6, 3)`, the block does not run and `v` does not change.
- Loops and `if` can be nested.

### Staged loops

```
loops(adv,
start.adv
100(
print>>"halo"
)
200(
print>>"hello"
)
stop.adv
)
```

- `loops(name,` opens a staged loop, followed by `start.name`. The loop is closed with `stop.name` and then `)`. `name` is only a label.
- Between `start` and `stop` only `N(` to `)` blocks are allowed. Each block runs N times, in order from the top. The example above prints `halo` 100 times and then `hello` 200 times.
- Block bodies are delimited by parentheses, so indentation is not required.

### break and continue

```
for i in range(100):
  if i is 5:
    break
  print>>i

for j in range(10):
  if j % 2 is 0:
    continue
  print>>j
```

- `break` stops the innermost loop, and `continue` jumps straight to the next iteration. Both work in `for`, `loops`, `while`, and `N(` blocks.
- After `break` in a `for` loop, the loop variable holds the value it had when the loop stopped.
- In a staged loop, `break` only stops the running `N(` block. `break.name` stops the whole staged loop `name`.

### takedata

```
loops(adv,
start.adv
3(
print>>adv.takedata
)
2(
print>>"b"{adv.takedata}
break.adv
)
stop.adv
)
```

- `name.takedata` holds the N of the `N(` block that is running in the staged loop `name`. The example above prints `3` three times, then `b2` once before `break.adv`.
- Outside a block, its value is 0.

### Input

```
nama.str = input>>"Siapa namamu? "
umur.int = input>>"Umur: "
print>>"Halo "{nama}", tahun depan umurmu "{umur + 1}
```

- `x.str = input>>"text"` prints the text without a newline, then reads one line from the keyboard or stdin. `x = input>>"text"` reassigns an existing variable, and `x.str = input` reads without a prompt.
- The prompt is written like `show>>`, so it can contain values in `{ }`.
- For an `int` variable, the number is read from the start of the line (spaces and a `-` or `+` sign are allowed). If there is no number, the result is 0. A `float` variable also reads the part after the point and an exponent, such as `2.5` or `1e3`.
- An empty line gives `""`. When the input has ended, a `str` gets `null` and a number gets 0.
- A `bool` variable cannot be read from input.

### Arrays

```
nilai.int[5] = 10, 20, 30
nama.str[3] = "Andi", "Budi"
aktif.bool[4] = true.all
print>>nilai[1]
print>>"jumlah elemen: "{nilai.len}
nilai[4] = 40
total.int = 0
for i in range(nilai.len):
  total = total + nilai[i]
print>>"total "{total}
nama[3] = input>>"Nama ketiga? "
print>>nama[3]
```

- `name.type[N] = values` declares an array with N elements. N is a whole number from 1 to 1048576 and must be written, so `a.int[] =` is an error.
- Elements are numbered from 1: `nilai[1]` is the first element and `nilai[nilai.len]` is the last.
- Values are separated by commas and fill the array from the first element. Elements without a value get the default of the type (`0`, `0.0`, `null`, or `false`). More values than elements is an error.
- A single value followed by `.all`, such as `true.all`, goes into every element. `aktif.bool[4] = true` only sets the first element.
- `name[index] = value` changes one element, and `name[index] =` resets it to the default. `name[index] = input>>"..."` reads one element of type `int`, `float`, or `str`.
- An element can be used anywhere a value of its type is allowed: in arithmetic, in conditions, inside `{ }` in `print>>`, and as the value of another variable.
- `name.len` on an array is the number of elements. It is known at compile time.
- An index written as a number is checked by the compiler, for example `index 6 is outside 1..5 of array 'nilai'`. An index computed while the program runs is checked at run time. If it is out of range, the program prints `runtime error: array index out of range on line N` to stderr and exits with code 1.
- Arrays are declared at the top level or directly in the body of a function, not inside `if` or a loop. Declaring the same array again with the same type and size gives a warning and resets every element.
- Inside a `for` loop, an index such as `i` that the compiler can prove is in range is used without the run-time check.

### Grouped data

Like a form with several columns, copied as many times as needed:

```
type pemain[100]:
  nama.str = "tamu"
  gems.int = 100
  posisi.int

pemain[1].nama = "budi"
pemain[1].gems += 50
print>>{pemain[1].nama}" punya "{pemain[1].gems}
print>>{pemain[2].nama}" punya "{pemain[2].gems}

def cari(nama):
  for i in range(pemain.len):
    if pemain[i].nama is nama:
      return i
  return 0

print>>cari("budi")
```

This prints `budi punya 150`, `tamu punya 100`, and `1`.

- `type pemain[100]:` makes 100 players, numbered 1 to 100. Each line below it is one column, written as `name.type = value`. The value is what every player starts with. Without `= value` it is the default of the type.
- `pemain[i].nama` is used like any other variable. `pemain.len` is the number of players.
- Without a number there is only one, and it needs no index:

```
type server:
  nama.str = "GTPS"
  port.int = 17091

print>>server.nama
```

- A column holds one value, so a column cannot be an array.
- A column is stored as an array of its own. `pemain.gems` can be passed to a function that takes an array, and loops over a column are as fast as loops over an array.
- `type` stands outside of functions, loops, and `if`.

### Functions

```
declare.akujawa = str

def irel():
  akujawa = "iii"
  print>>akujawa

irel()

def tambah(a, b):
  return a + b

def cekumur(umur.int = 0):
  if umur >= 17:
    return "dewasa"
  return "anak"

print>>tambah(3, 4)
print>>"umur 20: "{cekumur(20)}
x.int = tambah(1, 2) * 10
```

- `def name(parameters):` creates a function, with its body indented. `name(values)` runs it. The call may come before the `def` line. Functions are created at the top level, not inside `if` or a loop.
- A parameter is a variable that is filled by the call: in `tambah(3, 4)`, `a` is 3 and `b` is 4. Its type is guessed from the calls, or it can be written, as in `def tambah(a.int, b.int):`. A parameter such as `umur.int = 0` uses that value when the call leaves it out.
- `return value` ends the function and sends the value back to the caller. `return` alone only ends it. The type of the result is guessed too, or it can be written, as in `def tambah.int(a, b):`. If such a function reaches its last line without `return`, the result is the default of the type.
- A function can read and change variables created outside it. Variables created inside it, including parameters and the variable of its `for` loops, exist only there and start over at every call.
- A function may call itself. Each call has its own variables. A call that is the last thing a function does uses no extra memory. If the calls never stop, the program prints `runtime error: function calls nested too deep on line N` to stderr and exits with code 1.
- Values are computed from left to right. When a `print>>` line calls functions, all its values are computed first and then printed.

An array can be given to a function by writing its name without an index:

```
nilai.int[5] = 80, 95, 70, 60, 100
suhu.float[3] = 36.5, 38.2, 37.1

def terbesar(a):
  m.int = 1
  for i in range(a.len):
    if a[i] > a[m]:
      m = i
  return a[m]

def tukar(a, i, j):
  t.int = a[i]
  a[i] = a[j]
  a[j] = t

print>>terbesar(nilai)
print>>terbesar(suhu)
tukar(nilai, 1, 5)
print>>nilai[1]
```

- The function works on the array itself, not on a copy, so `tukar(nilai, 1, 5)` changes `nilai`. `a.len` is the number of elements of the array that was given.
- One function can be used for arrays of different sizes and types, as long as its body fits the type: `terbesar` above works for `int` and `float`. The type can also be fixed with empty brackets, as in `def tukar(a.int[], i, j):`.
- The compiler makes a separate version of the function for every array it is given, so using `a[i]` is exactly as fast as using `nilai[i]` directly.
- An array created inside a function can be given to other functions too. `return` cannot send back a whole array. Let the function fill an array that it receives instead.

### Using another file

```
// hitung.es
pajak.int = 11

def total(harga):
  return harga + harga * pajak / 100
```

```
// main.es
use>>"hitung.es"

print>>total(2000)
print>>pajak
```

This prints `2220` and `11`.

- `use>>"hitung.es"` makes everything in that file available here. The result is still one program, so nothing else has to be shipped with it. `import>>` and `include>>` do exactly the same.
- The name starts from the folder of the file that uses it, so `use>>"lib/hitung.es"` is inside the folder `lib`.
- Lines outside of functions in that file run at the place where it is used. A file that is used by several files is included once, the first time.
- Using the same file twice in one file is an error, and so are two functions with the same name in different files.
- `use` stands outside of functions, loops, and `if`. Errors show the name of the file they are in.

### Files

```
skor.int = 0
if filesize("skor.txt") > 0:
  skor = int(readfile("skor.txt"))
skor += 1
writefile("skor.txt", str(skor))
print>>"dibuka "{skor}" kali"

declare.nama = str
nama = input>>"Nama kamu: "
addfile("tamu.txt", nama + char(10))
print>>readfile("tamu.txt")
```

| Function | Result |
|---|---|
| `readfile("data.txt")` | everything in the file as a `str`, `null` if it cannot be read or does not fit in one text (16000000 bytes) |
| `readfile("data.txt", start, size)` | at most `size` bytes from byte number `start`, `""` after the end of the file |
| `writefile("data.txt", data)` | makes the file, or replaces everything in it |
| `writefile("data.txt", data, start)` | writes over the bytes from number `start` and keeps the rest |
| `addfile("data.txt", data)` | adds to the end of the file, and makes it if needed |
| `filesize("data.txt")` | the number of bytes, -1 if the file does not exist |
| `deletefile("data.txt")` | deletes the file |
| `renamefile("data.txt", "new.txt")` | gives the file a new name. A file that already has that name is replaced |
| `makefolder("data")` | makes a folder, and is also fine if it already exists |

- Functions without another result give `true` if it worked and `false` if it did not. A program never stops because of a file.
- Names start from the folder where the program is run. `"data/skor.txt"` is inside the folder `data`, which has to exist.
- The content is read and written exactly as it is, so any file works, not only text. A new line is `char(10)`, and files made on Windows often use `char(13) + char(10)`.
- A larger file is read in parts:

```
p.int = 1
bagian.str = ""
while p <= filesize("besar.bin"):
  bagian = readfile("besar.bin", p, 1000000)
  p += bagian.size
```

- Many small reads or `addfile` calls in a loop stay fast, because the file is kept open for a moment (at most 0.1 seconds).
- Do not use a name typed by someone else as a file name without checking it. A name with `../` in it can reach other folders.
- These names are not keywords. A function of your own with the same name is used instead.

### Network

A UDP server that answers every message:

```
server.int = udp(17091)
if server is 0:
  print>>"port 17091 sudah dipakai"

declare.pesan = str
while server isnot 0:
  pesan = recv(server)
  print>>{sender()}" : "{pesan}
  send(server, "kamu bilang " + pesan, sender())
```

A small web server over TCP, open `http://localhost:8080` to see it:

```
web.int = tcp(8080)
isi.str = "halo dari EnderScript"
baris.str = char(13) + char(10)
declare.tamu = int
declare.minta = str
while web isnot 0:
  tamu = accept(web)
  minta = recv(tamu, 5000)
  if minta isnot null:
    send(tamu, "HTTP/1.1 200 OK" + baris + "Content-Length: " + str(isi.size) + baris + baris + isi)
  close(tamu)
```

| Function | Result |
|---|---|
| `udp(port)` | opens a UDP socket. `udp(0)` lets the system choose the port, which is enough for a client |
| `tcp(port)` | opens a TCP port and listens for connections |
| `accept(socket, ms)` | the socket of the next visitor, 0 if nobody came in time |
| `connect("127.0.0.1:8080", ms)` | connects to a TCP server, 0 if it fails. The time is 10000 when it is left out |
| `recv(socket, ms)` | the data that arrived as a `str`, `null` if nothing came in time, `""` if a TCP connection was closed |
| `send(socket, data, address)` | `true` if everything was sent. The address is only for UDP |
| `sender()` | the address of the last packet or visitor, like `"127.0.0.1:52148"` |
| `close(socket)` | closes the socket |
| `time()` | milliseconds since the program started |
| `sleep(ms)` | waits |

- A socket is an `int`, and 0 means that it could not be opened, for example because the port is already used.
- `ms` is how long to wait, in milliseconds. Without it `accept` and `recv` wait until something arrives, and 0 does not wait at all. That way one loop can serve many sockets: `recv(server, 0)`, `accept(web, 0)`, then `sleep(1)`.
- UDP keeps every packet whole. TCP is a stream, so one `recv` can return only a part of what was sent, or two messages joined together. One `recv` returns at most 65535 bytes.
- An address is an IPv4 address or `localhost`, followed by the port. Names such as `example.com` are not looked up.
- These names are not keywords. A function of your own with the same name is used instead.

### Connecting assembly

```
; tambah.asm
global tambah
section .text
tambah:
    lea eax, [rcx + rdx]
    ret
```

```
def tambah.int(a.int, b.int):
  asm>>"tambah.asm"

print>>tambah(3, 4)
```

- A function whose only line is `asm>>"file"` runs code from that file. The function in the file has the same name. The path starts from the folder of the program.
- `.asm` is built with [NASM](https://www.nasm.us), which has to be installed. `.obj` and `.o` are object files from any compiler, such as `gcc -c`. Any other extension, such as `.bin`, is raw machine code that is run from its first byte.
- Every parameter needs a type, and the values are passed the way C does it. The example above is for 64-bit Windows (`rcx`, `rdx`, `r8`, `r9`). 64-bit Linux uses `rdi`, `rsi`, `rdx`, `rcx`, `r8`, `r9`, x86 uses the stack, and ARM64 uses `x0` to `x7`.
- `int` is 32 bits and `float` is a C `double`. A `str` becomes two values: the address and the number of bytes. An array also becomes two: the address of its first element and the number of elements.
- For a `str` result, one more value comes last: the address where the text must be written, with room for 65535 bytes. The function returns how many bytes it wrote.
- At most 8 values can be passed. The file has to be complete by itself, so it cannot call `printf` or other libraries.
- NASM has no ARM64, so give an object file there.

### General rules

- One statement per line. Empty lines are ignored.
- Comments start with `//` and run to the end of the line.
- The program runs from the first line to the last, without a `main` function.
- Keywords: `print show int float str bool true false null if elif else is isnot and or not for in range loops break continue input declare variable def return while`.
- `uint`, `type`, `use`, `import`, and `include` are not keywords, so they may still be used as names.

### Error messages

The compiler stops at the first error with the format `file:line:col: kind error: message`. Example:

```
main.es:2:1: semantic error: variable 'a' is already declared as an int variable
```

Warnings do not stop the build and use the format `file:line:col: warning: message`.

## Contributing

Read `CONTRIBUTOR.md` before sending a PR.

## License

Apache License 2.0. See `LICENSE`.

Copyright 2026 iRELDevz

</details>

<details>
<summary><b>Bahasa Indonesia</b></summary>

ini repo asli dan pertama dari project EnderScript. repo lain cuma pendukung, ga bisa ngaku-ngaku jadi repo utama EnderScript.

EnderScript itu bahasa yang langsung di-compile jadi machine code. ga ada interpreter, ga ada VM, ga ada garbage collector, ga ada runtime gede. compilernya sendiri ditulis full pake assembly, terus nulis file exe-nya sendiri juga, jadi pas build program lo ga butuh assembler, linker, atau toolchain lain.

> **catatan:** `range(n)` jalan dari **1 sampe n**, beda sama python. `for i in range(3):` ngasih `i` = 1, 2, 3. array juga mulai dari 1.

## kenapa EnderScript

### kenceng

compilernya punya optimasi yang ngincer loop sama hitung-hitungan. semuanya dari satu sumber yang dipake bareng, jadi tiap target dapet yang sama:

- loop jalan sampe 32 putaran sekaligus pake SIMD, loop luar kayak di perkalian matriks juga bisa. di x64 sama x86 programnya bawa versi AVX2 sama SSE2, dipilih sendiri pas mulai jalan. arm64 pake NEON.
- loop yang ngolah array pecahan juga pake SIMD, hasilnya tetep sama persis sampe angka terakhir.
- loop yang nyimpen nilai dari putaran sebelumnya, kayak ngitung kata atau ngitung perubahan, bisa pake SIMD juga: putaran pertama dikerjain sendiri, sesudahnya nilai lamanya tinggal dibaca lagi dari array.
- loop berat yang putarannya ga saling nunggu dibagi ke beberapa inti CPU. hasilnya tetep sama, dan inti lain baru ikut kerja kalo loopnya cukup lama buat ada untungnya.
- array yang dibalik utuh di tiap putaran loop ga dibolak-balik beneran. dibalik dua kali kan jadi kayak semula, jadi cukup dicatet arahnya, terus dibaliknya paling banyak sekali, abis loopnya.
- loop yang isinya cuma tambah sama kali jadi rumus, loop dalam yang hasilnya selalu sama cukup jalan sekali. loop luar yang tiap putaran cuma nambahin ke elemen array yang itu-itu juga cukup ngelewatin array-nya sekali.
- panggilan fungsi di dalam loop, kayak `while i < hitung(n)`, cukup jalan sekali kalo jawabannya ga mungkin berubah selama loopnya jalan.
- elemen array yang itu-itu lagi di loop dalam, kayak `v[i] += ...` di dalam `for j`, dipegang di register terus ditulis sekali di akhir.
- loop yang tiap putarannya nerusin hasil putaran sebelumnya tetep bisa pake SIMD, asal cuma nyari yang paling gede, paling kecil, atau jumlah berjalan, kayak di jarak edit sama urutan huruf yang sama (LCS). compilernya nebak sambungan antar putarannya, terus dicek tiap kali jalan. kalo meleset, sisanya dilanjutin loop biasa. butuh AVX2.
- fungsi yang manggil dirinya sendiri ditulis ulang biar panggilan benerannya tinggal sedikit. kalo jawabannya cuma tergantung nilai yang dikirim, jawaban yang udah pernah dihitung dipake lagi. panggilan yang ada di paling akhir jadi loop, dan fungsi yang pendek ditempel ke dirinya sendiri beberapa lapis.
- loop dibuka ngikutin pola `i % m`, jadi kebanyakan `if` di badannya ilang.
- jangkauan nilai dilacak lewat loop sama kondisi. cek index array, urusan tanda, sama cabang yang ga mungkin kejadian dibuang. kalo index-nya jalan teratur, ceknya cukup sekali sebelum loop.
- array yang isinya muat disimpen 1 atau 2 byte per elemen.
- loop yang baca teks pake `byte(teks, i)` bacanya langsung dari memori kayak array, posisinya cukup dicek sekali sebelum loop. rentang kayak `c >= 48 and c <= 57`, atau pasangan kayak `c is 65 or c is 97`, cukup satu perbandingan, dan `(x >> 7) | (x << 25)` di `uint` jadi satu instruksi putar bit.
- bagi sama `%` angka tetap ga pernah pake instruksi bagi. rantai `%` digabung, cek "habis dibagi" ga perlu ngitung sisanya.
- variabel sama counter loop tinggal di register, `if` pendek jadi kode tanpa cabang.
- fungsi kecil ditempel langsung di tempat manggilnya, jadi manggilnya gratis.

hasil bench di windows 32-bit (ms, ambil yang paling cepet, output semua bahasa sama persis):

| bench | EnderScript | C | C++ | Zig |
|---|---|---|---|---|
| hello | 10.8 | 12.0 | 12.2 | 11.0 |
| lcg | 52.0 | 153.0 | 152.0 | 233.8 |
| fizz | 52.3 | 322.2 | 319.2 | 322.9 |
| modchain | 242.5 | 381.8 | 378.0 | 380.1 |
| sieve | 33.2 | 63.6 | 63.0 | 66.0 |
| print | 29.3 | 104.9 | 113.4 | 34.5 |
| pipe | 39.5 | 252.1 | 1482.6 | 41.1 |

hasil bench di windows x64 (ms, ambil yang paling cepet, output semua bahasa sama persis):

| bench | EnderScript | C | C++ | Rust | Zig | Python |
|---|---|---|---|---|---|---|
| hello | 8.4 | 9.6 | 9.8 | 10.4 | 8.7 | 29.5 |
| lcg | 38.5 | 186.3 | 187.0 | 188.9 | 188.4 | 33673.0 |
| fizz | 46.0 | 277.7 | 277.4 | 275.5 | 274.3 | 17619.9 |
| modchain | 212.0 | 409.6 | 407.4 | 406.4 | 386.7 | 12134.1 |
| sieve | 29.9 | 61.4 | 60.9 | 60.9 | 61.3 | 2638.0 |
| print | 26.1 | 88.0 | 103.0 | 40.9 | 29.9 | 627.2 |
| pipe | 34.8 | 193.4 | 1125.3 | 53.1 | 37.1 | 407.4 |

C sama C++ di-build pake clang (`zig cc -O2`), Rust pake `rustc -C opt-level=3`, Zig pake `-O ReleaseFast`. `zig` nge-build buat cpu yang lagi dipake, jadi C, C++, sama Zig di sini juga pake AVX2, sedangkan flag Rust bikin kode buat semua cpu x64. program EnderScript jalan di semua cpu sejenis dan milih AVX2 sendiri. source tiap bench, flag lengkap, sama script buat ngulang bench-nya ada di [enderscript-bench](https://github.com/iRELDevz/enderscript-bench). bench arm64 belom ada.

### kecil

- compilernya cuma satu file: 380 KB buat windows x64, 526 KB buat x86, 485 KB buat arm64.
- program `print>>"halo"` jadinya exe 4 KB.

### gampang diinget

- tipe nempel di nama: `umur.int = 17`.
- pake kata yang kebaca: `is`, `isnot`, `and`, `or`, `not`, `elif`. `==` sama `!=` juga bisa.
- bentuk singkat: `if a or b is 3:` artinya `a is 3 or b is 3`.
- `print>>` sama `show>>` buat output, nilai disisipin pake `{ }`.
- `loops(n):` ngulang n kali tanpa variabel, loop bertahap jalanin beberapa blok berurutan.
- ga ada `main` atau titik koma.

### aman dan jelas

- tipe dicek sebelum program jalan.
- pesan error ngasih tau file, baris, sama kolomnya.
- int yang overflow selalu wrap, bagi nol dilaporin lengkap sama nomor barisnya.
- file yang disimpen pake BOM UTF-8 (notepad, powershell 5.1) bisa dibaca.
- `input` ga ada batas total ukurannya. satu baris maksimal 65535 byte.

### yang belom ada

nyari alamat dari nama host (DNS).

## target

| cpu | windows | linux |
|---|---|---|
| x64 | PE32+ | ELF64 |
| x86 (32-bit) | PE32 | ELF32 |
| arm64 | PE32+ arm64 | ELF64 |

enam target ini dibangun dari sumber yang sama di `src`, versinya sama, fiturnya sama, optimasinya sama. semua test dijalanin buat tiap target di mesin windows sama linux beneran, x64 maupun arm64 (GitHub Actions).

## download

ambil file yang sesuai mesin lo dari halaman [releases](https://github.com/iRELDevz/enderscript/releases): windows atau linux, x64, x86, atau arm64. ga perlu install apa-apa, tinggal ekstrak terus jalanin `ender.exe` (`ender` di linux).

## build sendiri

cuma butuh [NASM](https://www.nasm.us). ga perlu compiler C, linker, atau SDK.

```
.\build.ps1
.\build.ps1 -Arch x86
.\build.ps1 -Os linux -Arch arm64
```

tanpa parameter dia build buat mesin yang lagi dipake. target mana aja bisa di-build dari mesin mana aja. hasilnya di `build\<os>-<arch>\ender.exe`, atau `ender` kalo linux. di linux jalaninnya `pwsh ./build.ps1`.

## cara pake

```
ender <file.es>
ender examine <file.es>
ender run <file.es>
ender --version
ender --help
```

`ender <file.es>` nge-build program ke folder `.ender` terus langsung jalanin. `examine` ngecek sintaks, semantik, tipe, sama ngejalanin code generation tanpa nulis file. `run` jalanin program yang udah di-build sebelumnya di `.ender` tanpa build ulang.

## contoh program

simpen jadi `main.es`:

```
nama.str = "Ender"
umur.int = 17
aktif.bool = true

print>>"halo "{nama}", umur "{umur}

if umur >= 17 and aktif is true:
  print>>"dewasa"
elif umur > 12:
  print>>"remaja"
else :
  print>>"anak"

jumlah.int = 0
for i in range(5):
  jumlah = jumlah + i
print>>"jumlah "{jumlah}
```

jalanin pake `ender main.es`, outputnya:

```
halo Ender, umur 17
dewasa
jumlah 15
```

## Sintaks

### Variabel

Variabel dideklarasikan dengan `nama.tipe = nilai`. Ada lima tipe:

| Tipe | Isi | Default kalau kosong |
|---|---|---|
| `int` | Integer 32-bit bertanda, -2147483648 sampai 2147483647 | `0` |
| `uint` | Integer 32-bit tanpa minus, 0 sampai 4294967295 | `0` |
| `float` | Bilangan pecahan 64-bit, sekitar 15 angka | `0.0` |
| `str` | Teks sampai 16000000 byte | `null` |
| `bool` | `true` atau `false` | `false` |

```
a.str = "DATA"
a2.str = 'DATA'
a3.str = `DATA`
b.int = 12
c.int = -7
d.bool = true
z.int =
```

Variabel yang sudah ada diisi ulang tanpa menulis tipenya:

```
b = 30
b =
k.int = b
```

`b =` mengembalikan `b` ke nilai default. `k.int = b` menyalin nilai dari variabel lain yang tipenya sama. Deklarasi ulang dengan tipe yang sama hanya memberi warning, dan deklarasi terakhir yang dipakai. Deklarasi ulang dengan tipe berbeda adalah error.

Variabel juga bisa dideklarasikan dulu dengan `declare.nama = tipe`. Sesudah itu cukup tulis namanya:

```
declare.nama = str
declare.umur = int
declare.aktif = bool

nama = "Ender"
umur = 17
aktif = true
```

`declare.umur = int` sama dengan `umur.int =`, jadi kedua cara boleh dicampur. Sebelum diisi, variabelnya memakai nilai default dari tipenya. Array tetap dideklarasikan dengan `nama.tipe[N] =`.

Nama variabel diawali huruf atau `_`, lalu boleh diikuti huruf, angka, atau `_`, maksimal 64 karakter. Keyword tidak bisa dipakai sebagai nama.

### Menampilkan teks

| Perintah | Baris baru di akhir |
|---|---|
| `print>>` | Ya |
| `print.s>>` | Ya, sama dengan `print>>` |
| `show>>` | Tidak |

```
print>>"Hello World"
print.s>>'Hello World'
show>>`Hello World`
print>>10
print>>true
print>>b
print>>"umur : "{b}" tahun"
print>>""
```

- String boleh ditulis dengan `"..."`, `'...'`, atau `` `...` ``. Ketiganya sama dan mendukung escape `\n \t \r \0 \\ \" \' \``.
- Untuk menggabungkan teks dan nilai, tulis bagian-bagiannya berurutan dan bungkus nilai dengan `{ }`. `print>>"a" b` adalah error, yang benar `print>>"a"{b}`.
- `str` yang kosong dicetak sebagai `null`. Baris kosong dicetak dengan `print>>""`.

### Aritmetika

```
a.int = 1 + 2 * 3
b.int = (a - 4) * -2
a = a + 1
c.int = a / 2 % 3
print>>"hasil : "{a * b}
a += 10
a -= 1
a *= 2
a /= 2
a %= 5
```

- Operator `+ - * / %`, minus unary, dan kurung. `* / %` dihitung lebih dulu daripada `+ -`.
- Operand boleh `int` atau `float`, dan `+` juga bisa menyambung dua teks (keduanya dijelaskan di bawah). Hasil `int` yang melewati batas 32-bit akan wrap.
- `a += 10` itu singkatan dari `a = a + 10`. `-=`, `*=`, `/=`, dan `%=` juga sama. Elemen array juga bisa, misalnya `nilai[2] += 5`.
- Pada `int`, `/` dan `%` memotong ke arah nol: `-10 / 3` adalah `-3` dan `-10 % 3` adalah `-1`.
- Pembagian dengan nol yang ketahuan saat compile adalah error. Kalau terjadi saat program jalan, program mencetak `runtime error: division by zero on line N` lalu keluar dengan exit code 1.

### Bit dan byte

```
warna.int = 0xFF8000
merah.int = warna >> 16 & 0xFF
print>>merah
saklar.int = 0b0101
saklar |= 0b1000
saklar &= ~1
print>>saklar

paket.str = char(4) + "halo"
print>>paket.size
for i in range(1, paket.size):
  print>>byte(paket, i)
```

- `&` menyisakan bit yang menyala di kedua angka, `|` bit yang menyala di salah satunya, dan `^` bit yang berbeda. `~a` membalik semua bit.
- `a << 3` menggeser bit ke kiri dan `a >> 3` ke kanan. `>>` mempertahankan tanda minus. Yang dipakai hanya 5 bit terbawah dari angka kedua, jadi `a << 32` sama dengan `a << 0`.
- Kedua sisinya harus `int`, dan dihitung sesudah `+ -` dengan urutan `<< >>`, `&`, `^`, `|`. `&=`, `|=`, `^=`, `<<=`, dan `>>=` juga bisa.
- `0xFF` adalah angka heksadesimal dan `0b1010` angka biner. Keduanya boleh memakai semua 32 bit, jadi `0xFFFFFFFF` adalah `-1`.
- `char(65)` membuat teks berisi satu byte. `byte(teks, 1)` membaca byte pertama sebagai angka 0 sampai 255, dan `teks.size` adalah jumlah byte-nya. `teks.len` menghitung huruf, jadi `"é"` punya `.len` 1 dan `.size` 2.
- Teks boleh berisi byte apa saja, termasuk 0, jadi bisa juga dipakai untuk data biner seperti paket jaringan.

Angka yang lebih besar dari 255 butuh beberapa byte:

```
paket.str = char(1392, 4) + char(17091, 2)
print>>paket.size
print>>byte(paket, 1, 4)
print>>byte(paket, 5, 2)
```

Hasilnya `6`, `1392`, dan `17091`.

- `char(angka, 4)` membuat teks 4 byte dari sebuah angka, dan `byte(teks, 5, 2)` membaca 2 byte sebagai satu angka, mulai dari byte ke-5. Banyaknya byte ditulis 1 sampai 4.
- Bagian terbesar ditulis paling depan, sama seperti urutan di paket jaringan. Dengan minus, misalnya `char(1392, -4)` dan `byte(paket, 1, -4)`, bagian terkecil yang di depan, seperti kebanyakan file buatan PC.
- 4 byte memakai semua 32 bit, jadi hasilnya bisa negatif. Simpan di `uint` kalau tidak boleh negatif.

### Bilangan pecahan

```
declare.harga = float
harga = 2.5
jumlah.int = 3

print>>{harga * jumlah}
print>>{10 / 4}
print>>{10 / 4.0}
harga += 0.25
print>>harga
```

Hasilnya `7.5`, `2`, `2.5`, dan `2.75`.

- Angka yang memakai titik atau eksponen adalah `float`: `2.5`, `0.1`, `1.5e10`. Di kiri dan kanan titik harus ada angka, jadi tulis `0.5`, bukan `.5`.
- `+ - * /` dan perbandingan bisa dipakai untuk `float`. Kalau `int` bertemu `float`, `int`-nya diubah dulu menjadi `float`. Karena itu `10 / 4` adalah `2`, tapi `10 / 4.0` adalah `2.5`.
- Variabel `float` boleh diisi `int`, jadi `harga = 5` menyimpan `5.0`. Sebaliknya adalah error, karena angka di belakang titiknya akan hilang. Kalau memang itu yang dimau, pakai `int(harga)`.
- `%`, `range(...)`, `loops(n)`, dan index array hanya menerima `int`.
- Nilainya disimpan dalam 64 bit seperti di kebanyakan bahasa, jadi ada yang tidak tepat: `0.1 + 0.2` mencetak `0.30000000000000004`. Bandingkan dengan `<` atau `>`, bukan `==`.
- Pembagian dengan nol menghentikan program dengan error yang sama seperti `int`.
- Modal fungsi yang tipenya tidak ditulis menjadi `float` kalau salah satu pemanggilnya memberi `float`.

### Angka tanpa minus

```
def crc32.uint(teks.str):
  h.uint = 0xFFFFFFFF
  for i in range(teks.size):
    h ^= byte(teks, i)
    loops(8):
      if h & 1 is 1:
        h = h >> 1 ^ 0xEDB88320
      else:
        h = h >> 1
  return ~h

print>>crc32("123456789")
```

Hasilnya `3421780262`.

- `uint` menyimpan 0 sampai 4294967295. Gunanya untuk checksum, hash, dan penghitung di paket jaringan, karena di sana semua 32 bit adalah bagian dari angkanya.
- `+ - *` berputar seperti pada `int`: 0 dikurangi 1 adalah 4294967295. `/`, `%`, `>>`, dan perbandingan membaca semua 32 bit sebagai angka tanpa minus.
- Kalau `int` bertemu `uint`, `int`-nya diubah dulu menjadi `uint`, jadi `int` -1 di sana dihitung 4294967295. Kalau minusnya penting, ubah `uint`-nya menjadi `int` dengan `int(x)`.
- `uint(x)` bekerja seperti `int(x)`. `uint` boleh disimpan di variabel `int` dan sebaliknya. Isi 32 bitnya tetap sama.

### Menggabungkan teks

```
nama.str = "budi"
nama = "halo " + nama
nama += "!"
print>>nama
```

Hasilnya `halo budi!`.

- `+` di antara dua `str` menyambungnya menjadi satu teks. `nama += "!"` itu singkatan dari `nama = nama + "!"`.
- Kedua sisinya harus `str`. Angka diubah dulu menjadi teks dengan `str(x)`: `nama + str(17)`. Kalau cuma mau dicetak, cukup pakai `{ }`: `print>>"umur : "{umur}`.
- `null` dianggap teks kosong saat disambung.
- `nama.len` adalah jumlah huruf di teksnya, jadi `"budi"` menghasilkan 4 dan `"é"` menghasilkan 1. Teks kosong dan `null` menghasilkan 0. Elemen array dan hasil fungsi juga bisa: `kota[2].len`, `sapa("budi").len`.
- Hasilnya maksimal 16000000 byte. Kalau lebih panjang dari itu saat program jalan, program mencetak `runtime error: text is longer than 16000000 bytes on line N` lalu keluar dengan exit code 1.

### Mengambil satu huruf

```
declare.nama = str
declare.balik = str
nama = "budi"

print>>nama[1]
print>>nama[nama.len]

for i in range(nama.len, 1, -1):
  balik = balik + nama[i]
print>>balik
```

Hasilnya `b`, `i`, dan `idub`.

- `nama[1]` adalah huruf pertama dan `nama[nama.len]` huruf terakhir. Nomornya harus `int`, boleh variabel atau hitungan, misalnya `nama[i + 1]`.
- Hasilnya `str` berisi satu huruf. Bisa dibandingkan, disambung, disimpan, dan jadi parameter fungsi: `if nama[1] is "b":`.
- Yang dihitung adalah huruf, bukan byte, jadi `"é"` dan `"日"` masing-masing satu huruf.
- Elemen array dan hasil fungsi juga bisa: `kota[2][1]`, `sapa("budi")[1]`.
- Huruf hanya bisa dibaca. Untuk mengubah teks, susun teks baru di dalam loop seperti di atas.
- Nomor di luar teks menghentikan program dengan `runtime error: text index out of range on line N` dan exit code 1.

### Memotong dan mencari teks

```
declare.pesan = str
declare.mulai = int
pesan = "requestedName|budi;tankIDName|agus;protocol|209"

print>>cut("Selamat pagi", 1, 7)
print>>cut("Selamat pagi", 9)
print>>find("Selamat pagi", "pagi")

def nilai(teks, kunci):
  mulai = find(teks, kunci)
  if mulai is 0:
    return ""
  mulai += kunci.len
  return cut(teks, mulai, find(teks + ";", ";", mulai) - mulai)

print>>nilai(pesan, "tankIDName|")
print>>int(nilai(pesan, "protocol|")) + 1
```

Hasilnya `Selamat`, `pagi`, `9`, `agus`, dan `210`.

- `cut(teks, mulai, banyak)` adalah potongan teks yang dimulai dari huruf nomor `mulai` sepanjang `banyak` huruf. Tanpa `banyak`, atau kalau nilainya negatif, potongannya sampai ujung teks.
- `cut` tidak pernah menghentikan program. Bagian yang berada di luar teks tidak ikut, jadi `cut("budi", 3, 100)` adalah `"di"` dan `cut("budi", 9)` adalah `""`.
- `find(teks, kata)` adalah nomor huruf tempat `kata` pertama kali muncul, atau 0 kalau tidak ada. `find(teks, kata, mulai)` mencari mulai dari huruf nomor `mulai`.
- Nomornya menghitung huruf, sama seperti `nama[1]` dan `.len`. `cutbyte` dan `findbyte` sama, tetapi menghitung byte, untuk data biner seperti paket jaringan. Keduanya cocok dengan `byte` dan `.size`.
- Pada teks yang semua hurufnya satu byte, kecepatan keduanya hampir sama. Pada teks panjang dengan huruf lain, misalnya Jepang, `cutbyte` dan `findbyte` lebih cepat karena hurufnya tidak perlu dihitung.
- Untuk mengecek awal teks, bandingkan potongannya langsung: `if cut(pesan, 1, 5) is "token":`. Tidak ada yang disalin untuk itu.
- `cut` pada `null` menghasilkan `null`, dan `find` pada `null` menghasilkan 0. Angka `mulai` yang ditulis 0 adalah error saat compile, karena huruf pertama nomornya 1.
- Fungsi buatan sendiri yang bernama `cut` atau `find` dipakai menggantikan fungsi bawaan.

### Mengubah tipe

```
declare.teks = str
teks = "25"

print>>int(2.7)
print>>int(teks) + 1
print>>float(5) / 2
print>>float("1.5")
teks = "umur " + str(17)
print>>teks
```

Hasilnya `2`, `26`, `2.5`, `1.5`, dan `umur 17`.

- `int(x)` mengubah `float` atau teks menjadi `int`. Angka di belakang titik dibuang, bukan dibulatkan: `int(2.7)` adalah `2` dan `int(-2.7)` adalah `-2`.
- `float(x)` mengubah `int` atau teks menjadi `float`.
- `str(x)` mengubah `int`, `float`, atau `bool` menjadi teks, dengan tulisan yang sama seperti di `print>>`: `str(17)` adalah `"17"` dan `str(true)` adalah `"true"`.
- Teks dibaca dengan cara yang sama seperti `input`: yang dihitung adalah angka di awalnya, dan teks tanpa angka menghasilkan 0. Jadi `int("12 kg")` adalah `12` dan `int("abc")` adalah `0`.
- `float` yang tidak muat di `int` menjadi `int` yang paling dekat: `int(1e10)` adalah `2147483647`.
- `bool` hanya bisa diubah dengan `str(x)`. `null` tidak bisa diubah.

### Angka acak

```
declare.rahasia = int
declare.tebak = int
rahasia = random(1, 10)

while tebak isnot rahasia:
  tebak = input>>"Tebak 1 sampai 10: "
print>>"Benar!"
```

- `random(1, 10)` menghasilkan `int` acak dari 1 sampai 10. Kedua ujungnya ikut, dan peluang semua angka sama.
- Angkanya berbeda setiap kali program dijalankan.
- Kedua nilainya harus `int`. Isinya boleh variabel, dan urutannya bebas.
- `random` bukan keyword, jadi variabel atau fungsi buatanmu tetap boleh memakai nama itu.
- Jangan dipakai untuk password atau rahasia lain, karena angkanya bisa ditebak.

### if, elif, else

```
if a is "ka":
  print>>"satu"
elif a == "kb" or a == "kc":
  print>>"dua"
else :
  print>>"lain"

if x > 3 and y <= 10:
  print>>"masuk"

if a or b is "Hellowin":
  print>>"salah satu"

menang.bool = true
if menang:
  print>>"hore"
if not menang:
  print>>"coba lagi"

if (x < 3 or x > 10) and menang:
  print>>"boleh"
```

| Operator | Arti | Tipe |
|---|---|---|
| `is`, `==` | sama | int, str, bool |
| `isnot`, `!=` | tidak sama | int, str, bool |
| `<`, `>`, `<=`, `>=` | perbandingan | int |
| `and` | kedua sisi benar | kondisi |
| `or` | salah satu atau kedua sisi benar | kondisi |
| `not` | kebalikan dari kondisi sesudahnya | kondisi |

- `bool` boleh berdiri sendiri: `if menang:` sama dengan `if menang is true:`. Elemen array dan hasil fungsi juga bisa.
- `not` paling kuat: `not a is 3 and b` artinya `(not (a is 3)) and b`.
- `and` lebih kuat dari `or`. Pengecekan berhenti begitu hasilnya sudah pasti.
- Tanda kurung mengelompokkan kondisi: di `(x < 3 or x > 10) and menang`, `or`-nya dihitung lebih dulu. `not (a is 1 or b is 1)` membalik semua yang ada di dalamnya. Perbandingannya ditulis di dalam kurung, jadi `(a or b) is 1` itu error.
- Satu kondisi bisa berisi sampai 8000 perbandingan.
- Bentuk singkat: `x or y is Z` artinya `x is Z or y is Z`, dan `x and y is Z` artinya `x is Z and y is Z`.
- Str dibandingkan isinya, dan boleh dibandingkan dengan `null`.
- Baris `if`, `elif`, dan `else` diakhiri `:`. Isi blok ditulis menjorok lebih dalam. Jumlah spasinya bebas asal sama dalam satu blok, dan tab tidak boleh dicampur dengan spasi.
- `elif` dan `else` ditulis sejajar dengan `if` pasangannya, tepat setelah blok sebelumnya.
- Di dalam blok, variabel `int` dan `bool` hanya boleh diisi ulang kalau sudah dideklarasikan sebelum blok. Deklarasi `str` baru di dalam blok tidak boleh.

### Loop

```
for i in range(10):
  print>>i

for i in range(3, 6):
  print>>i

for i in range(1, 9, 2):
  print>>i

loops(3):
  print>>"ulang"

declare.air = int
air = 0
while air < 100:
  air += 30
  print>>"isi gelas : "{air}
```

- `for v in range(n):` menjalankan blok dengan `v` = 1, 2, sampai n. Setelah loop selesai, `v` berisi n. Di tingkat atas, `v` otomatis dibuat sebagai `int`.
- `range(3, 6)` menghitung dari angka pertama sampai angka terakhir: 3, 4, 5, 6.
- `range(1, 9, 2)` menghitung dengan lompatan 2: 1, 3, 5, 7, 9. Lompatan negatif menghitung mundur: `range(5, 1, -1)` menghasilkan 5, 4, 3, 2, 1. Kalau lompatannya tidak pas di angka terakhir, loop berhenti sebelum melewatinya. Lompatan 0 adalah error.
- `loops(n):` menjalankan blok n kali tanpa variabel.
- `while kondisi:` mengulang blok selama kondisinya benar. Kondisinya ditulis seperti di `if` dan dicek sebelum setiap putaran, jadi bloknya bisa saja tidak pernah jalan. `while true:` mengulang sampai ketemu `break`.
- Nilai di `range(...)` dan `loops(n)` dihitung sekali di awal. Kalau tidak ada yang dihitung, misalnya `range(0)` atau `range(6, 3)`, blok tidak dijalankan dan `v` tidak berubah.
- Loop dan `if` boleh bersarang.

### Loop bertahap

```
loops(adv,
start.adv
100(
print>>"halo"
)
200(
print>>"hello"
)
stop.adv
)
```

- `loops(nama,` membuka loop bertahap, lalu diikuti `start.nama`. Loop ditutup dengan `stop.nama` lalu `)`. `nama` hanya label.
- Di antara `start` dan `stop` hanya boleh ada blok `N(` sampai `)`. Setiap blok dijalankan N kali, berurutan dari atas. Contoh di atas mencetak `halo` 100 kali lalu `hello` 200 kali.
- Isi blok dibatasi kurung, jadi tidak wajib menjorok.

### break dan continue

```
for i in range(100):
  if i is 5:
    break
  print>>i

for j in range(10):
  if j % 2 is 0:
    continue
  print>>j
```

- `break` menghentikan loop terdalam, sedangkan `continue` langsung lompat ke putaran berikutnya. Keduanya berlaku untuk `for`, `loops`, `while`, dan blok `N(`.
- Setelah `break` di `for`, variabel loop berisi nilai saat loop dihentikan.
- Di loop bertahap, `break` hanya menghentikan blok `N(` yang sedang jalan. `break.nama` menghentikan seluruh loop bertahap `nama`.

### takedata

```
loops(adv,
start.adv
3(
print>>adv.takedata
)
2(
print>>"b"{adv.takedata}
break.adv
)
stop.adv
)
```

- `nama.takedata` berisi N dari blok `N(` yang sedang jalan di loop bertahap `nama`. Contoh di atas mencetak `3` tiga kali, lalu `b2` sekali sebelum `break.adv`.
- Di luar blok, nilainya 0.

### Input

```
nama.str = input>>"Siapa namamu? "
umur.int = input>>"Umur: "
print>>"Halo "{nama}", tahun depan umurmu "{umur + 1}
```

- `x.str = input>>"teks"` mencetak teks tanpa baris baru, lalu membaca satu baris dari keyboard atau stdin. `x = input>>"teks"` mengisi ulang variabel yang sudah ada, dan `x.str = input` membaca tanpa teks.
- Teks pertanyaan ditulis seperti `show>>`, jadi boleh berisi nilai dalam `{ }`.
- Untuk variabel `int`, angka dibaca dari awal baris (spasi dan tanda `-` atau `+` boleh). Kalau tidak ada angka, hasilnya 0. Variabel `float` juga membaca angka di belakang titik dan eksponen, misalnya `2.5` atau `1e3`.
- Baris kosong menghasilkan `""`. Kalau input sudah habis, `str` berisi `null` dan angka berisi 0.
- Variabel `bool` tidak bisa diisi dari input.

### Array

```
nilai.int[5] = 10, 20, 30
nama.str[3] = "Andi", "Budi"
aktif.bool[4] = true.all
print>>nilai[1]
print>>"jumlah elemen: "{nilai.len}
nilai[4] = 40
total.int = 0
for i in range(nilai.len):
  total = total + nilai[i]
print>>"total "{total}
nama[3] = input>>"Nama ketiga? "
print>>nama[3]
```

- `nama.tipe[N] = nilai` membuat array berisi N elemen. N adalah bilangan bulat 1 sampai 1048576 dan wajib ditulis, jadi `a.int[] =` adalah error.
- Elemen dinomori mulai dari 1: `nilai[1]` adalah elemen pertama dan `nilai[nilai.len]` elemen terakhir.
- Nilai dipisah koma dan mengisi array mulai dari elemen pertama. Elemen yang tidak diberi nilai berisi default tipenya (`0`, `0.0`, `null`, atau `false`). Nilai yang lebih banyak dari jumlah elemen adalah error.
- Satu nilai yang diikuti `.all`, misalnya `true.all`, mengisi semua elemen. `aktif.bool[4] = true` hanya mengisi elemen pertama.
- `nama[index] = nilai` mengubah satu elemen, dan `nama[index] =` mengembalikannya ke default. `nama[index] = input>>"..."` membaca satu elemen bertipe `int`, `float`, atau `str`.
- Elemen boleh dipakai di mana pun nilai bertipe sama boleh dipakai: di aritmetika, di kondisi, di dalam `{ }` pada `print>>`, dan sebagai isi variabel lain.
- `nama.len` pada array adalah jumlah elemen. Nilainya sudah diketahui saat compile.
- Index yang ditulis sebagai angka dicek oleh compiler, misalnya `index 6 is outside 1..5 of array 'nilai'`. Index yang dihitung saat program jalan dicek saat program jalan. Kalau di luar batas, program mencetak `runtime error: array index out of range on line N` ke stderr lalu keluar dengan exit code 1.
- Array dideklarasikan di tingkat atas atau langsung di badan fungsi, tidak di dalam `if` atau loop. Deklarasi ulang array yang sama dengan tipe dan ukuran sama memberi warning dan mengosongkan semua elemen.
- Di dalam loop `for`, index seperti `i` yang bisa dibuktikan compiler masih dalam batas dipakai tanpa pengecekan saat program jalan.

### Data kelompok

Seperti formulir dengan beberapa kolom, yang dicetak sebanyak yang diperlukan:

```
type pemain[100]:
  nama.str = "tamu"
  gems.int = 100
  posisi.int

pemain[1].nama = "budi"
pemain[1].gems += 50
print>>{pemain[1].nama}" punya "{pemain[1].gems}
print>>{pemain[2].nama}" punya "{pemain[2].gems}

def cari(nama):
  for i in range(pemain.len):
    if pemain[i].nama is nama:
      return i
  return 0

print>>cari("budi")
```

Hasilnya `budi punya 150`, `tamu punya 100`, dan `1`.

- `type pemain[100]:` membuat 100 pemain, bernomor 1 sampai 100. Setiap baris di bawahnya adalah satu kolom, ditulis `nama.tipe = nilai`. Nilainya adalah isi awal untuk semua pemain. Tanpa `= nilai`, isinya default dari tipenya.
- `pemain[i].nama` dipakai seperti variabel biasa. `pemain.len` adalah banyaknya pemain.
- Tanpa angka, isinya hanya satu dan tidak perlu index:

```
type server:
  nama.str = "GTPS"
  port.int = 17091

print>>server.nama
```

- Satu kolom berisi satu nilai, jadi kolom tidak bisa berupa array.
- Setiap kolom disimpan sebagai array sendiri. `pemain.gems` bisa diberikan ke fungsi yang menerima array, dan loop pada satu kolom secepat loop pada array.
- `type` ditulis di luar fungsi, loop, dan `if`.

### Fungsi

```
declare.akujawa = str

def irel():
  akujawa = "iii"
  print>>akujawa

irel()

def tambah(a, b):
  return a + b

def cekumur(umur.int = 0):
  if umur >= 17:
    return "dewasa"
  return "anak"

print>>tambah(3, 4)
print>>"umur 20: "{cekumur(20)}
x.int = tambah(1, 2) * 10
```

- `def nama(modal):` membuat fungsi, badannya menjorok ke dalam. `nama(nilai)` menjalankannya. Fungsi boleh dipanggil sebelum baris `def`-nya. Fungsi dibuat di tingkat atas, tidak di dalam `if` atau loop.
- Modal adalah variabel yang diisi oleh pemanggilnya: di `tambah(3, 4)`, `a` berisi 3 dan `b` berisi 4. Tipenya ditebak dari cara memanggilnya, atau ditulis sendiri seperti `def tambah(a.int, b.int):`. Modal seperti `umur.int = 0` memakai nilai itu kalau pemanggilnya tidak memberi nilai.
- `return nilai` mengakhiri fungsi dan mengirim nilainya ke pemanggil. `return` saja hanya mengakhiri fungsi. Tipe hasilnya juga ditebak, atau ditulis seperti `def tambah.int(a, b):`. Kalau fungsi seperti itu sampai ke baris terakhir tanpa `return`, hasilnya default tipenya.
- Fungsi boleh membaca dan mengubah variabel yang dibuat di luar fungsi. Variabel yang dibuat di dalam fungsi, termasuk modal dan variabel loop `for`-nya, hanya ada di situ dan mulai dari awal lagi di setiap panggilan.
- Fungsi boleh memanggil dirinya sendiri. Tiap panggilan punya variabelnya sendiri. Panggilan yang jadi langkah terakhir fungsi tidak menambah memori. Kalau panggilannya tidak berhenti-berhenti, program mencetak `runtime error: function calls nested too deep on line N` ke stderr lalu keluar dengan exit code 1.
- Nilai dihitung dari kiri ke kanan. Kalau satu baris `print>>` memanggil fungsi, semua nilainya dihitung dulu, baru dicetak.

Array bisa diberikan ke fungsi dengan menulis namanya tanpa index:

```
nilai.int[5] = 80, 95, 70, 60, 100
suhu.float[3] = 36.5, 38.2, 37.1

def terbesar(a):
  m.int = 1
  for i in range(a.len):
    if a[i] > a[m]:
      m = i
  return a[m]

def tukar(a, i, j):
  t.int = a[i]
  a[i] = a[j]
  a[j] = t

print>>terbesar(nilai)
print>>terbesar(suhu)
tukar(nilai, 1, 5)
print>>nilai[1]
```

- Fungsi memakai array aslinya, bukan salinan, jadi `tukar(nilai, 1, 5)` mengubah `nilai`. `a.len` adalah jumlah elemen array yang diberikan.
- Satu fungsi bisa dipakai untuk array dengan ukuran dan tipe berbeda, asal isi fungsinya cocok dengan tipenya: `terbesar` di atas bisa untuk `int` dan `float`. Tipenya juga bisa ditentukan dengan kurung siku kosong, misalnya `def tukar(a.int[], i, j):`.
- Compiler membuat versi khusus fungsi itu untuk setiap array yang diberikan, jadi `a[i]` sama persis cepatnya dengan memakai `nilai[i]` langsung.
- Array yang dibuat di dalam fungsi juga bisa diberikan ke fungsi lain. `return` tidak bisa mengembalikan satu array utuh. Sebagai gantinya, biarkan fungsi mengisi array yang diterimanya.

### Memakai file lain

```
// hitung.es
pajak.int = 11

def total(harga):
  return harga + harga * pajak / 100
```

```
// main.es
use>>"hitung.es"

print>>total(2000)
print>>pajak
```

Hasilnya `2220` dan `11`.

- `use>>"hitung.es"` membuat semua isi file itu bisa dipakai di sini. Hasilnya tetap satu program, jadi tidak ada file lain yang perlu dibawa. `import>>` dan `include>>` sama persis fungsinya.
- Namanya dimulai dari folder file yang memakainya, jadi `use>>"lib/hitung.es"` berarti di dalam folder `lib`.
- Baris di luar fungsi pada file itu dijalankan di tempat file itu dipakai. File yang dipakai oleh beberapa file hanya dimasukkan satu kali, yaitu yang pertama.
- Memakai file yang sama dua kali di satu file adalah error, begitu juga dua fungsi dengan nama sama di file yang berbeda.
- `use` ditulis di luar fungsi, loop, dan `if`. Pesan error menampilkan nama file tempat kesalahannya.

### File

```
skor.int = 0
if filesize("skor.txt") > 0:
  skor = int(readfile("skor.txt"))
skor += 1
writefile("skor.txt", str(skor))
print>>"dibuka "{skor}" kali"

declare.nama = str
nama = input>>"Nama kamu: "
addfile("tamu.txt", nama + char(10))
print>>readfile("tamu.txt")
```

| Fungsi | Hasil |
|---|---|
| `readfile("data.txt")` | seluruh isi file sebagai `str`, `null` kalau tidak bisa dibaca atau tidak muat di satu teks (16000000 byte) |
| `readfile("data.txt", mulai, jumlah)` | paling banyak `jumlah` byte dari byte nomor `mulai`, `""` kalau sudah lewat ujung file |
| `writefile("data.txt", isi)` | membuat file, atau mengganti seluruh isinya |
| `writefile("data.txt", isi, mulai)` | menimpa byte mulai dari nomor `mulai`, sisanya tetap |
| `addfile("data.txt", isi)` | menambah di ujung file, dan membuatnya kalau belum ada |
| `filesize("data.txt")` | jumlah byte, -1 kalau file tidak ada |
| `deletefile("data.txt")` | menghapus file |
| `renamefile("data.txt", "baru.txt")` | mengganti nama file. File lain yang sudah bernama itu akan ditimpa |
| `makefolder("data")` | membuat folder, dan tetap berhasil kalau foldernya sudah ada |

- Fungsi yang tidak punya hasil lain menghasilkan `true` kalau berhasil dan `false` kalau gagal. Program tidak pernah berhenti gara-gara file.
- Nama file dihitung dari folder tempat program dijalankan. `"data/skor.txt"` ada di dalam folder `data`, dan folder itu harus sudah ada.
- Isinya dibaca dan ditulis persis apa adanya, jadi bisa untuk file apa saja, bukan hanya teks. Baris baru adalah `char(10)`, dan file buatan Windows sering memakai `char(13) + char(10)`.
- File yang lebih besar dibaca per bagian:

```
p.int = 1
bagian.str = ""
while p <= filesize("besar.bin"):
  bagian = readfile("besar.bin", p, 1000000)
  p += bagian.size
```

- Membaca sedikit-sedikit atau memanggil `addfile` berkali-kali di dalam loop tetap cepat, karena file dibiarkan terbuka sebentar (paling lama 0,1 detik).
- Jangan langsung memakai nama yang diketik orang lain sebagai nama file tanpa diperiksa. Nama yang berisi `../` bisa menjangkau folder lain.
- Nama-nama ini bukan keyword. Kalau kamu membuat fungsi dengan nama yang sama, fungsimu yang dipakai.

### Jaringan

Server UDP yang membalas setiap pesan:

```
server.int = udp(17091)
if server is 0:
  print>>"port 17091 sudah dipakai"

declare.pesan = str
while server isnot 0:
  pesan = recv(server)
  print>>{sender()}" : "{pesan}
  send(server, "kamu bilang " + pesan, sender())
```

Server web kecil lewat TCP, buka `http://localhost:8080` untuk melihatnya:

```
web.int = tcp(8080)
isi.str = "halo dari EnderScript"
baris.str = char(13) + char(10)
declare.tamu = int
declare.minta = str
while web isnot 0:
  tamu = accept(web)
  minta = recv(tamu, 5000)
  if minta isnot null:
    send(tamu, "HTTP/1.1 200 OK" + baris + "Content-Length: " + str(isi.size) + baris + baris + isi)
  close(tamu)
```

| Fungsi | Hasil |
|---|---|
| `udp(port)` | membuka socket UDP. `udp(0)` membiarkan sistem memilih port, cukup untuk client |
| `tcp(port)` | membuka port TCP dan menunggu sambungan |
| `accept(socket, ms)` | socket tamu berikutnya, 0 kalau tidak ada yang datang |
| `connect("127.0.0.1:8080", ms)` | menyambung ke server TCP, 0 kalau gagal. Waktunya 10000 kalau tidak ditulis |
| `recv(socket, ms)` | data yang datang sebagai `str`, `null` kalau tidak ada yang datang, `""` kalau sambungan TCP ditutup |
| `send(socket, data, alamat)` | `true` kalau semuanya terkirim. Alamat hanya untuk UDP |
| `sender()` | alamat paket atau tamu terakhir, misalnya `"127.0.0.1:52148"` |
| `close(socket)` | menutup socket |
| `time()` | milidetik sejak program mulai |
| `sleep(ms)` | menunggu |

- Socket adalah `int`, dan 0 artinya gagal dibuka, misalnya karena port-nya sudah dipakai.
- `ms` adalah lama menunggu dalam milidetik. Kalau tidak ditulis, `accept` dan `recv` menunggu sampai ada yang datang, sedangkan 0 tidak menunggu sama sekali. Dengan begitu satu loop bisa melayani banyak socket: `recv(server, 0)`, `accept(web, 0)`, lalu `sleep(1)`.
- UDP menjaga setiap paket tetap utuh. TCP berupa aliran data, jadi satu `recv` bisa berisi sebagian kiriman saja, atau dua pesan yang menyambung. Satu `recv` menghasilkan paling banyak 65535 byte.
- Alamat ditulis sebagai alamat IPv4 atau `localhost`, diikuti port. Nama seperti `example.com` belum bisa dicari alamatnya.
- Nama-nama ini bukan keyword. Kalau kamu membuat fungsi dengan nama yang sama, fungsimu yang dipakai.

### Menyambung ke assembly

```
; tambah.asm
global tambah
section .text
tambah:
    lea eax, [rcx + rdx]
    ret
```

```
def tambah.int(a.int, b.int):
  asm>>"tambah.asm"

print>>tambah(3, 4)
```

- Fungsi yang isinya hanya `asm>>"berkas"` menjalankan kode dari berkas itu. Nama fungsi di dalam berkasnya harus sama. Letak berkas dihitung dari folder programnya.
- `.asm` dibangun dengan [NASM](https://www.nasm.us), jadi NASM harus terpasang. `.obj` dan `.o` adalah object file dari compiler apa pun, misalnya `gcc -c`. Akhiran lain, misalnya `.bin`, dianggap kode mesin mentah yang dijalankan dari byte pertamanya.
- Setiap modal harus ditulis tipenya, dan nilainya dikirim dengan cara yang sama seperti C. Contoh di atas untuk Windows 64-bit (`rcx`, `rdx`, `r8`, `r9`). Linux 64-bit memakai `rdi`, `rsi`, `rdx`, `rcx`, `r8`, `r9`, x86 memakai stack, dan ARM64 memakai `x0` sampai `x7`.
- `int` berukuran 32 bit dan `float` sama dengan `double` di C. `str` menjadi dua nilai: alamat dan jumlah byte. Array juga menjadi dua: alamat elemen pertama dan jumlah elemennya.
- Untuk hasil `str`, ada satu nilai lagi di urutan terakhir: alamat tempat menulis teksnya, cukup untuk 65535 byte. Fungsinya mengembalikan jumlah byte yang ditulis.
- Paling banyak 8 nilai yang bisa dikirim. Berkasnya harus lengkap sendiri, jadi tidak bisa memanggil `printf` atau library lain.
- NASM tidak mendukung ARM64, jadi di sana berikan object file.

### Aturan umum

- Satu statement per baris. Baris kosong diabaikan.
- Komentar diawali `//` sampai akhir baris.
- Program berjalan dari baris pertama sampai terakhir, tanpa fungsi `main`.
- Keyword: `print show int float str bool true false null if elif else is isnot and or not for in range loops break continue input declare variable def return while`.
- `uint`, `type`, `use`, `import`, dan `include` bukan keyword, jadi masih boleh dipakai sebagai nama.

### Pesan error

Compiler berhenti di error pertama dengan format `file:line:col: jenis error: pesan`. Contoh:

```
main.es:2:1: semantic error: variable 'a' is already declared as an int variable
```

Warning tidak menghentikan build dan ditulis dengan format `file:line:col: warning: pesan`.

## kontribusi

baca `CONTRIBUTOR.md` dulu sebelum ngirim PR.

## lisensi

Apache License 2.0. liat `LICENSE`.

Copyright 2026 iRELDevz

</details>

<details>
<summary><b>日本語</b></summary>

このリポジトリは EnderScript プロジェクトのオリジナルかつ最初のリポジトリです。他のリポジトリはサポート用のリポジトリにすぎず、EnderScript プロジェクトのオリジナルリポジトリであると主張することはできません。

EnderScript はインタプリタ、VM、ガベージコレクタ、大きなランタイムなしで、直接機械語にコンパイルされます。コンパイラ自体はすべてアセンブリで書かれており、exe ファイルも自分で書き出すため、プログラムのビルドにアセンブラ、リンカ、その他のツールチェーンは不要です。

> **注意:** `range(n)` は Python と違い **1 から n まで** (n を含む) 進みます。`for i in range(3):` では `i` は 1、2、3 になります。配列も 1 から始まります。

## なぜ EnderScript か

### 速い

コンパイラはループと算術に的を絞った最適化を行います。すべて共通の 1 つのソースから来るため、どのターゲットでも同じ最適化が使われます:

- SIMD でループを最大 32 反復までまとめて実行します。行列の積のような外側のループにも対応します。x64 と x86 のプログラムは AVX2 版と SSE2 版の両方を持ち、起動時に選びます。ARM64 では NEON を使います。
- 小数の配列を処理するループにも SIMD を使い、結果は最後の桁まで完全に同じです。
- 単語数や変化の回数を数えるときのように、前の周の値を持ち越すループでも SIMD を使えます。最初の 1 周だけを別に実行し、その後は前の値を配列から読み直します。
- 反復どうしが依存しない重いループは、複数の CPU コアに分けて実行します。結果は変わらず、ほかのコアを使うのは、効果が出るほどループが長いときだけです。
- ループの各反復で配列全体を反転しても、要素を何度も動かすことはありません。2 回反転すると元に戻るので、向きだけを記録し、実際の反転はループの後に多くても 1 回だけ行います。
- 加算と乗算だけのループは式に置き換えます。毎回同じ結果になる内側のループは 1 回だけ実行します。毎回同じ配列要素に加算するだけの外側のループは、配列を 1 回通るだけになります。
- `while i < hitung(n)` のようなループ内の関数呼び出しは、ループの間に答えが変わらない場合、1 回だけ実行します。
- `for j` の中の `v[i] += ...` のように、内側のループでずっと同じ配列要素はレジスタに保持し、最後に 1 回だけ書き込みます。
- 前の反復の結果を使い続けるループでも、最大値や最小値、累計を求めるだけなら SIMD を使えます。編集距離や最長共通部分列がその例です。反復どうしのつながりを予測し、そのつど確かめます。外れたときは、そこから通常のループが引き継ぎます。AVX2 が必要です。
- 自分自身を呼び出す関数は、実際の呼び出しがわずかで済むように書き換えます。答えが渡した値だけで決まる場合は、計算済みの答えを使い回します。関数の最後にある呼び出しはループに変わり、短い関数は自分の中に数段分展開されます。
- `i % m` のパターンに合わせてループを展開し、本体の `if` のほとんどを取り除きます。
- 値の範囲をループと条件を通して追跡し、配列インデックスのチェック、符号の処理、起こり得ない分岐を省きます。インデックスが規則的に進む場合、チェックはループの前の 1 回だけです。
- 値が収まる配列は 1 要素あたり 1 または 2 バイトで格納します。
- `byte(teks, i)` でテキストを読むループは、配列と同じようにメモリから直接読み、位置のチェックはループの前の 1 回だけです。`c >= 48 and c <= 57` のような範囲や `c is 65 or c is 97` のような組は 1 回の比較で済み、`uint` の `(x >> 7) | (x << 25)` は 1 つの回転命令になります。
- 定数による除算と `%` に除算命令を使いません。`%` の連鎖はまとめられ、「割り切れるか」は余りを計算せずに判定します。
- 変数とループカウンタはレジスタに置かれ、短い `if` は分岐のないコードになります。
- 小さい関数は呼び出した場所に直接展開されるので、呼び出し自体のコストはありません。

Windows 32-bit でのベンチマーク結果 (ms、最速の実行、すべての言語で出力は完全に同じ):

| ベンチマーク | EnderScript | C | C++ | Zig |
|---|---|---|---|---|
| hello | 10.8 | 12.0 | 12.2 | 11.0 |
| lcg | 52.0 | 153.0 | 152.0 | 233.8 |
| fizz | 52.3 | 322.2 | 319.2 | 322.9 |
| modchain | 242.5 | 381.8 | 378.0 | 380.1 |
| sieve | 33.2 | 63.6 | 63.0 | 66.0 |
| print | 29.3 | 104.9 | 113.4 | 34.5 |
| pipe | 39.5 | 252.1 | 1482.6 | 41.1 |

Windows x64 でのベンチマーク結果 (ms、最速の実行、すべての言語で出力は完全に同じ):

| ベンチマーク | EnderScript | C | C++ | Rust | Zig | Python |
|---|---|---|---|---|---|---|
| hello | 8.4 | 9.6 | 9.8 | 10.4 | 8.7 | 29.5 |
| lcg | 38.5 | 186.3 | 187.0 | 188.9 | 188.4 | 33673.0 |
| fizz | 46.0 | 277.7 | 277.4 | 275.5 | 274.3 | 17619.9 |
| modchain | 212.0 | 409.6 | 407.4 | 406.4 | 386.7 | 12134.1 |
| sieve | 29.9 | 61.4 | 60.9 | 60.9 | 61.3 | 2638.0 |
| print | 26.1 | 88.0 | 103.0 | 40.9 | 29.9 | 627.2 |
| pipe | 34.8 | 193.4 | 1125.3 | 53.1 | 37.1 | 407.4 |

C と C++ は clang (`zig cc -O2`)、Rust は `rustc -C opt-level=3`、Zig は `-O ReleaseFast` でビルドしています。`zig` は実行中の CPU 向けにビルドするので、ここでは C、C++、Zig も AVX2 を使います。Rust のフラグはすべての x64 CPU で動くコードを作ります。EnderScript のプログラムは同じ種類のすべての CPU で動き、AVX2 を自動で選びます。各ベンチマークのソース、正確なフラグ、再実行用のスクリプトは [enderscript-bench](https://github.com/iRELDevz/enderscript-bench) にあります。ARM64 のベンチマークはまだありません。

### 小さい

- コンパイラは 1 ファイルだけです: Windows x64 版 380 KB、x86 版 526 KB、ARM64 版 485 KB。
- `print>>"halo"` のプログラムは 4 KB の exe になります。

### 覚えやすい構文

- 型は名前に付けて書きます: `umur.int = 17`。
- 読みやすい単語: `is`、`isnot`、`and`、`or`、`not`、`elif`。`==` と `!=` も使えます。
- 省略形: `if a or b is 3:` は `a is 3 or b is 3` を意味します。
- 出力は `print>>` と `show>>` で、値は `{ }` で埋め込みます。
- `loops(n):` は変数なしで n 回繰り返し、段階ループは複数のブロックを順番に実行します。
- `main` もセミコロンも不要です。

### 安全でわかりやすい

- 型はプログラムの実行前にチェックされます。
- エラーメッセージはファイル、行、列を示します。
- int のオーバーフローは常にラップし、ゼロ除算は行番号付きで報告されます。
- UTF-8 BOM 付きで保存されたファイル (メモ帳、PowerShell 5.1) も読み込めます。
- `input` に合計サイズの上限はありません。1 行は最大 65535 バイトです。

### まだないもの

ホスト名の解決 (DNS)。

## ターゲット

| CPU | Windows | Linux |
|---|---|---|
| x64 | PE32+ | ELF64 |
| x86 (32-bit) | PE32 | ELF32 |
| ARM64 | PE32+ ARM64 | ELF64 |

6 つのターゲットはすべて `src` の同じソースからビルドされ、バージョン、機能、最適化も同じです。全テストをターゲットごとに、実機の Windows と Linux (x64 と ARM64、GitHub Actions) で実行しています。

## ダウンロード

[releases](https://github.com/iRELDevz/enderscript/releases) ページから、お使いのマシンに合ったファイルを入手してください: Windows または Linux の x64、x86、ARM64。インストールは不要です。展開して `ender.exe` (Linux では `ender`) を実行します。

## 自分でビルドする

必要なのは [NASM](https://www.nasm.us) だけです。C コンパイラ、リンカ、SDK は不要です。

```
.\build.ps1
.\build.ps1 -Arch x86
.\build.ps1 -Os linux -Arch arm64
```

パラメータなしの場合は実行中のマシン向けにビルドします。どのマシンからでもすべてのターゲットをビルドできます。結果は `build\<os>-<arch>\ender.exe` (Linux は `ender`) に生成されます。Linux では `pwsh ./build.ps1` で実行します。

## 使い方

```
ender <file.es>
ender examine <file.es>
ender run <file.es>
ender --version
ender --help
```

`ender <file.es>` はプログラムを `.ender` フォルダにビルドしてから実行します。`examine` は構文、意味、型をチェックし、ファイルを書かずにコード生成まで行います。`run` は `.ender` にビルド済みのプログラムを再ビルドせずに実行します。

## サンプルプログラム

`main.es` として保存します:

```
nama.str = "Ender"
umur.int = 17
aktif.bool = true

print>>"halo "{nama}", umur "{umur}

if umur >= 17 and aktif is true:
  print>>"dewasa"
elif umur > 12:
  print>>"remaja"
else :
  print>>"anak"

jumlah.int = 0
for i in range(5):
  jumlah = jumlah + i
print>>"jumlah "{jumlah}
```

`ender main.es` で実行します。出力:

```
halo Ender, umur 17
dewasa
jumlah 15
```

## 構文

### 変数

変数は `名前.型 = 値` で宣言します。型は 4 種類あります:

| 型 | 内容 | 空のときのデフォルト |
|---|---|---|
| `int` | 符号付き 32 ビット整数、-2147483648 から 2147483647 | `0` |
| `uint` | 符号なし 32 ビット整数、0 から 4294967295 | `0` |
| `float` | 64 ビットの小数、約 15 桁 | `0.0` |
| `str` | 最大 16000000 バイトのテキスト | `null` |
| `bool` | `true` または `false` | `false` |

```
a.str = "DATA"
a2.str = 'DATA'
a3.str = `DATA`
b.int = 12
c.int = -7
d.bool = true
z.int =
```

既存の変数は型を書かずに再代入できます:

```
b = 30
b =
k.int = b
```

`b =` は `b` をデフォルト値に戻します。`k.int = b` は同じ型の別の変数の値をコピーします。同じ型で再宣言すると警告のみで、最後の宣言が使われます。異なる型で再宣言するとエラーになります。

`declare.名前 = 型` で先に宣言することもできます。その後は名前だけで代入できます:

```
declare.nama = str
declare.umur = int
declare.aktif = bool

nama = "Ender"
umur = 17
aktif = true
```

`declare.umur = int` は `umur.int =` と同じなので、両方の書き方を混ぜて使えます。値を入れるまでは、型のデフォルト値になります。配列は今までどおり `名前.型[N] =` で宣言します。

変数名は英字または `_` で始まり、その後に英字、数字、`_` を続けられます。最大 64 文字です。キーワードは名前に使えません。

### テキストの表示

| コマンド | 末尾の改行 |
|---|---|
| `print>>` | あり |
| `print.s>>` | あり、`print>>` と同じ |
| `show>>` | なし |

```
print>>"Hello World"
print.s>>'Hello World'
show>>`Hello World`
print>>10
print>>true
print>>b
print>>"umur : "{b}" tahun"
print>>""
```

- 文字列は `"..."`、`'...'`、`` `...` `` のいずれかで書けます。3 つとも同じで、エスケープ `\n \t \r \0 \\ \" \' \`` に対応しています。
- テキストと値を組み合わせるには、各部分を順番に書き、値を `{ }` で囲みます。`print>>"a" b` はエラーで、正しくは `print>>"a"{b}` です。
- 空の `str` は `null` と表示されます。空行は `print>>""` で表示します。

### 算術

```
a.int = 1 + 2 * 3
b.int = (a - 4) * -2
a = a + 1
c.int = a / 2 % 3
print>>"hasil : "{a * b}
a += 10
a -= 1
a *= 2
a /= 2
a %= 5
```

- 演算子 `+ - * / %`、単項マイナス、括弧が使えます。`* / %` は `+ -` より先に計算されます。
- オペランドは `int` か `float` です。`+` は 2 つの文字列の連結にも使えます (どちらも下で説明します)。32 ビットの範囲を超えた `int` の結果はラップアラウンドします。
- `a += 10` は `a = a + 10` の短い書き方です。`-=`、`*=`、`/=`、`%=` も同じです。`nilai[2] += 5` のように配列の要素にも使えます。
- `int` では `/` と `%` はゼロ方向に切り捨てます: `-10 / 3` は `-3`、`-10 % 3` は `-1` です。
- コンパイル時に判明したゼロ除算はエラーです。実行中に発生した場合、プログラムは `runtime error: division by zero on line N` を表示して終了コード 1 で終了します。

### ビットとバイト

```
warna.int = 0xFF8000
merah.int = warna >> 16 & 0xFF
print>>merah
saklar.int = 0b0101
saklar |= 0b1000
saklar &= ~1
print>>saklar

paket.str = char(4) + "halo"
print>>paket.size
for i in range(1, paket.size):
  print>>byte(paket, i)
```

- `&` は両方の数で立っているビット、`|` はどちらかで立っているビット、`^` は異なるビットを残します。`~a` はすべてのビットを反転します。
- `a << 3` はビットを左に、`a >> 3` は右にずらします。`>>` は符号を保ちます。2 つ目の数は下位 5 ビットだけが使われるので、`a << 32` は `a << 0` と同じです。
- 両側とも `int` でなければなりません。`+ -` の後に、`<< >>`、`&`、`^`、`|` の順で計算されます。`&=`、`|=`、`^=`、`<<=`、`>>=` も使えます。
- `0xFF` は 16 進数、`0b1010` は 2 進数です。32 ビットすべてを使えるので、`0xFFFFFFFF` は `-1` です。
- `char(65)` は 1 バイトの文字列を作ります。`byte(teks, 1)` は最初のバイトを 0 から 255 の数として読み、`teks.size` はバイト数です。`teks.len` は文字数なので、`"é"` の `.len` は 1、`.size` は 2 です。
- 文字列には 0 を含むどんなバイトも入れられるので、ネットワークのパケットのようなバイナリデータにも使えます。

255 より大きい数には複数のバイトが必要です:

```
paket.str = char(1392, 4) + char(17091, 2)
print>>paket.size
print>>byte(paket, 1, 4)
print>>byte(paket, 5, 2)
```

`6`、`1392`、`17091` と表示されます。

- `char(数, 4)` は数から 4 バイトの文字列を作り、`byte(文字列, 5, 2)` は 5 バイト目から 2 バイトを 1 つの数として読みます。バイト数は 1 から 4 で書きます。
- 大きい桁が先に来ます。ネットワークのパケットで使われる順序です。`char(1392, -4)` や `byte(paket, 1, -4)` のようにマイナスを付けると、小さい桁が先になります。PC で作られる多くのファイルと同じ順序です。
- 4 バイトでは 32 ビットすべてを使うので、結果が負になることがあります。負にしたくない場合は `uint` に入れます。

### 小数

```
declare.harga = float
harga = 2.5
jumlah.int = 3

print>>{harga * jumlah}
print>>{10 / 4}
print>>{10 / 4.0}
harga += 0.25
print>>harga
```

`7.5`、`2`、`2.5`、`2.75` と表示されます。

- 小数点または指数の付いた数は `float` です: `2.5`、`0.1`、`1.5e10`。小数点の両側に数字が必要なので、`.5` ではなく `0.5` と書きます。
- `+ - * /` と比較は `float` でも使えます。`int` と `float` を組み合わせると、`int` が先に `float` になります。そのため `10 / 4` は `2` ですが、`10 / 4.0` は `2.5` です。
- `float` 変数には `int` を代入できるので、`harga = 5` は `5.0` になります。逆は小数点以下が失われるためエラーです。それで構わない場合は `int(harga)` を使います。
- `%`、`range(...)`、`loops(n)`、配列のインデックスに使えるのは `int` だけです。
- 値はほとんどの言語と同じく 64 ビットで保存されるため、正確に表せないものもあります: `0.1 + 0.2` は `0.30000000000000004` と表示されます。`==` ではなく `<` や `>` で比較してください。
- ゼロ除算は `int` と同じエラーでプログラムを終了します。
- 型を書いていない関数の引数は、どれかの呼び出しが `float` を渡すと `float` になります。

### 符号なしの数

```
def crc32.uint(teks.str):
  h.uint = 0xFFFFFFFF
  for i in range(teks.size):
    h ^= byte(teks, i)
    loops(8):
      if h & 1 is 1:
        h = h >> 1 ^ 0xEDB88320
      else:
        h = h >> 1
  return ~h

print>>crc32("123456789")
```

`3421780262` と表示されます。

- `uint` には 0 から 4294967295 までが入ります。チェックサム、ハッシュ、ネットワークのパケットにあるカウンターなど、32 ビットすべてが数の一部であるものに使います。
- `+ - *` は `int` と同じくラップアラウンドします。0 から 1 を引くと 4294967295 です。`/`、`%`、`>>`、比較は、32 ビットすべてを符号なしの数として扱います。
- `int` と `uint` を一緒に使うと、`int` が先に `uint` になります。そのため `int` の -1 は 4294967295 とみなされます。符号が必要な場合は `int(x)` で `uint` を `int` に変換します。
- `uint(x)` は `int(x)` と同じように使います。`uint` を `int` の変数に入れることも、その逆もできます。32 ビットの中身は変わりません。

### 文字列の連結

```
nama.str = "budi"
nama = "halo " + nama
nama += "!"
print>>nama
```

結果は `halo budi!` です。

- 2 つの `str` の間の `+` は、それらを 1 つの文字列につなげます。`nama += "!"` は `nama = nama + "!"` の短い書き方です。
- 両辺とも `str` でなければなりません。数値は先に `str(x)` で文字列にします: `nama + str(17)`。表示するだけなら `{ }` で十分です: `print>>"umur : "{umur}`。
- 連結するとき、`null` は空の文字列として扱われます。
- `nama.len` は文字数です。`"budi"` は 4、`"é"` は 1 になります。空の文字列と `null` は 0 です。配列の要素や関数の結果にも使えます: `kota[2].len`、`sapa("budi").len`。
- 結果は最大 16000000 バイトです。実行中にそれより長くなると、プログラムは `runtime error: text is longer than 16000000 bytes on line N` を表示して終了コード 1 で終了します。

### 1 文字を取り出す

```
declare.nama = str
declare.balik = str
nama = "budi"

print>>nama[1]
print>>nama[nama.len]

for i in range(nama.len, 1, -1):
  balik = balik + nama[i]
print>>balik
```

`b`、`i`、`idub` と表示されます。

- `nama[1]` は最初の文字、`nama[nama.len]` は最後の文字です。番号は `int` で、変数や計算式も使えます (例: `nama[i + 1]`)。
- 結果は 1 文字の `str` です。比較、連結、保存ができ、関数にも渡せます: `if nama[1] is "b":`。
- バイトではなく文字で数えます。`"é"` も `"日"` も 1 文字です。
- 配列の要素や関数の結果にも使えます: `kota[2][1]`、`sapa("budi")[1]`。
- 文字は読み取り専用です。文字列を変えるには、上のようにループで新しい文字列を作ります。
- 文字列の範囲外の番号を使うと、プログラムは `runtime error: text index out of range on line N` を表示して終了コード 1 で終了します。

### 文字列の切り出しと検索

```
declare.pesan = str
declare.mulai = int
pesan = "requestedName|budi;tankIDName|agus;protocol|209"

print>>cut("Selamat pagi", 1, 7)
print>>cut("Selamat pagi", 9)
print>>find("Selamat pagi", "pagi")

def nilai(teks, kunci):
  mulai = find(teks, kunci)
  if mulai is 0:
    return ""
  mulai += kunci.len
  return cut(teks, mulai, find(teks + ";", ";", mulai) - mulai)

print>>nilai(pesan, "tankIDName|")
print>>int(nilai(pesan, "protocol|")) + 1
```

`Selamat`、`pagi`、`9`、`agus`、`210` と表示されます。

- `cut(文字列, 開始, 個数)` は、`開始` 番目の文字から `個数` 文字分を取り出します。`個数` を省略するか負の数にすると、最後まで取り出します。
- `cut` でプログラムが止まることはありません。範囲外の部分は含まれないだけなので、`cut("budi", 3, 100)` は `"di"`、`cut("budi", 9)` は `""` です。
- `find(文字列, 語)` は `語` が最初に現れる文字の番号です。見つからなければ 0 です。`find(文字列, 語, 開始)` は `開始` 番目の文字から探します。
- 番号は `nama[1]` や `.len` と同じく文字で数えます。`cutbyte` と `findbyte` はバイトで数えるもので、ネットワークのパケットなどのバイナリデータに使います。`byte` や `.size` と組み合わせられます。
- すべて 1 バイト文字の文字列では、どちらもほぼ同じ速さです。日本語などを含む長い文字列では、文字を数えなくてよい `cutbyte` と `findbyte` のほうが速くなります。
- 文字列の先頭を調べるには、切り出した部分をそのまま比較します: `if cut(pesan, 1, 5) is "token":`。このときコピーは行われません。
- `null` に対する `cut` は `null`、`find` は 0 です。`開始` に数字の 0 を直接書くとコンパイルエラーになります。最初の文字は 1 番だからです。
- `cut` や `find` という名前の関数を自分で作ると、組み込みの関数の代わりに使われます。

### 型の変換

```
declare.teks = str
teks = "25"

print>>int(2.7)
print>>int(teks) + 1
print>>float(5) / 2
print>>float("1.5")
teks = "umur " + str(17)
print>>teks
```

`2`、`26`、`2.5`、`1.5`、`umur 17` と表示されます。

- `int(x)` は `float` または文字列を `int` に変換します。小数点以下は四捨五入ではなく切り捨てられます: `int(2.7)` は `2`、`int(-2.7)` は `-2` です。
- `float(x)` は `int` または文字列を `float` に変換します。
- `str(x)` は `int`、`float`、`bool` を文字列に変換します。`print>>` での表示と同じ形になります: `str(17)` は `"17"`、`str(true)` は `"true"` です。
- 文字列は `input` と同じ方法で読み取ります。先頭の数値が使われ、数値がなければ 0 になります。`int("12 kg")` は `12`、`int("abc")` は `0` です。
- `int` に収まらない `float` は、最も近い `int` になります: `int(1e10)` は `2147483647` です。
- `bool` は `str(x)` でのみ変換できます。`null` は変換できません。

### 乱数

```
declare.rahasia = int
declare.tebak = int
rahasia = random(1, 10)

while tebak isnot rahasia:
  tebak = input>>"Tebak 1 sampai 10: "
print>>"Benar!"
```

- `random(1, 10)` は 1 から 10 までのランダムな `int` を返します。両端を含み、どの数も同じ確率で出ます。
- 数値はプログラムを実行するたびに変わります。
- 2 つの値はどちらも `int` でなければなりません。変数も使え、順序は問いません。
- `random` はキーワードではないため、自分の変数や関数にこの名前を使うこともできます。
- 数値は予測できるため、パスワードなどの秘密には使わないでください。

### if、elif、else

```
if a is "ka":
  print>>"satu"
elif a == "kb" or a == "kc":
  print>>"dua"
else :
  print>>"lain"

if x > 3 and y <= 10:
  print>>"masuk"

if a or b is "Hellowin":
  print>>"salah satu"

menang.bool = true
if menang:
  print>>"hore"
if not menang:
  print>>"coba lagi"

if (x < 3 or x > 10) and menang:
  print>>"boleh"
```

| 演算子 | 意味 | 型 |
|---|---|---|
| `is`、`==` | 等しい | int、str、bool |
| `isnot`、`!=` | 等しくない | int、str、bool |
| `<`、`>`、`<=`、`>=` | 比較 | int |
| `and` | 両辺が真 | 条件 |
| `or` | どちらか一方または両方が真 | 条件 |
| `not` | 後ろの条件を反転 | 条件 |

- `bool` は単独で条件にできます: `if menang:` は `if menang is true:` と同じです。配列の要素や関数の結果にも使えます。
- `not` が最も優先されます: `not a is 3 and b` は `(not (a is 3)) and b` を意味します。
- `and` は `or` より優先されます。結果が確定した時点で評価を止めます。
- かっこで条件をまとめられます: `(x < 3 or x > 10) and menang` では `or` が先に評価されます。`not (a is 1 or b is 1)` はかっこの中全体を反転します。比較はかっこの中に書くので、`(a or b) is 1` はエラーです。
- 1 つの条件に書ける比較は 8000 個までです。
- 省略形: `x or y is Z` は `x is Z or y is Z`、`x and y is Z` は `x is Z and y is Z` を意味します。
- 文字列は内容で比較され、`null` と比較することもできます。
- `if`、`elif`、`else` の行は `:` で終わります。ブロックの中身はより深くインデントします。スペースの数は自由ですが、1 つのブロック内では同じにする必要があり、タブとスペースを混在させることはできません。
- `elif` と `else` は対応する `if` と同じインデントで、直前のブロックのすぐ後に書きます。
- ブロック内では、`int` と `bool` の変数はブロックより前に宣言されている場合のみ再代入できます。ブロック内で新しい `str` を宣言することはできません。

### ループ

```
for i in range(10):
  print>>i

for i in range(3, 6):
  print>>i

for i in range(1, 9, 2):
  print>>i

loops(3):
  print>>"ulang"

declare.air = int
air = 0
while air < 100:
  air += 30
  print>>"isi gelas : "{air}
```

- `for v in range(n):` は `v` = 1、2、…、n でブロックを実行します。ループが終わると `v` は n になります。トップレベルでは `v` は自動的に `int` として作成されます。
- `range(3, 6)` は最初の数から最後の数まで数えます: 3、4、5、6。
- `range(1, 9, 2)` は 2 ずつ数えます: 1、3、5、7、9。負の増分は逆順に数えます: `range(5, 1, -1)` は 5、4、3、2、1 です。増分が最後の数にちょうど届かない場合、ループはその手前で終わります。増分 0 はエラーです。
- `loops(n):` は変数なしでブロックを n 回実行します。
- `while 条件:` は条件が真である間、ブロックを繰り返します。条件の書き方は `if` と同じで、毎回の実行前に評価されるため、ブロックが 1 回も実行されないこともあります。`while true:` は `break` まで繰り返します。
- `range(...)` と `loops(n)` の値は最初に 1 回だけ評価されます。`range(0)` や `range(6, 3)` のように数えるものがない場合、ブロックは実行されず、`v` も変わりません。
- ループと `if` は入れ子にできます。

### 段階ループ

```
loops(adv,
start.adv
100(
print>>"halo"
)
200(
print>>"hello"
)
stop.adv
)
```

- `loops(名前,` で段階ループを開始し、続けて `start.名前` を書きます。ループは `stop.名前` の後に `)` を書いて閉じます。`名前` はラベルにすぎません。
- `start` と `stop` の間には `N(` から `)` までのブロックのみ書けます。各ブロックは上から順に N 回実行されます。上の例は `halo` を 100 回、次に `hello` を 200 回表示します。
- ブロックの中身は括弧で区切られるため、インデントは必須ではありません。

### break と continue

```
for i in range(100):
  if i is 5:
    break
  print>>i

for j in range(10):
  if j % 2 is 0:
    continue
  print>>j
```

- `break` は最も内側のループを終了し、`continue` はすぐに次の繰り返しへ進みます。どちらも `for`、`loops`、`while`、`N(` ブロックで使えます。
- `for` で `break` した後、ループ変数は終了した時点の値を保持します。
- 段階ループでは、`break` は実行中の `N(` ブロックだけを終了します。`break.名前` は段階ループ `名前` 全体を終了します。

### takedata

```
loops(adv,
start.adv
3(
print>>adv.takedata
)
2(
print>>"b"{adv.takedata}
break.adv
)
stop.adv
)
```

- `名前.takedata` は段階ループ `名前` で実行中の `N(` ブロックの N を持ちます。上の例は `3` を 3 回表示し、`break.adv` の前に `b2` を 1 回表示します。
- ブロックの外では値は 0 です。

### 入力

```
nama.str = input>>"Siapa namamu? "
umur.int = input>>"Umur: "
print>>"Halo "{nama}", tahun depan umurmu "{umur + 1}
```

- `x.str = input>>"テキスト"` はテキストを改行なしで表示し、キーボードまたは stdin から 1 行読み込みます。`x = input>>"テキスト"` は既存の変数に再代入し、`x.str = input` はプロンプトなしで読み込みます。
- プロンプトは `show>>` と同じ書き方なので、`{ }` で値を含められます。
- `int` 変数では、行の先頭から数値を読み取ります (空白と `-` または `+` の符号は使えます)。数値がなければ結果は 0 です。`float` 変数では `2.5` や `1e3` のように、小数点以下と指数も読み取ります。
- 空行は `""` になります。入力が終わっている場合、`str` は `null`、数値は 0 になります。
- `bool` 変数は入力から読み込めません。

### 配列

```
nilai.int[5] = 10, 20, 30
nama.str[3] = "Andi", "Budi"
aktif.bool[4] = true.all
print>>nilai[1]
print>>"jumlah elemen: "{nilai.len}
nilai[4] = 40
total.int = 0
for i in range(nilai.len):
  total = total + nilai[i]
print>>"total "{total}
nama[3] = input>>"Nama ketiga? "
print>>nama[3]
```

- `名前.型[N] = 値` は N 個の要素を持つ配列を宣言します。N は 1 から 1048576 までの整数で、必ず書きます。`a.int[] =` はエラーです。
- 要素の番号は 1 から始まります。`nilai[1]` が最初の要素、`nilai[nilai.len]` が最後の要素です。
- 値はカンマで区切り、最初の要素から順に入ります。値のない要素は型のデフォルト (`0`、`0.0`、`null`、`false`) になります。要素数より多い値はエラーです。
- 1 つの値の後に `.all` を付けると (例: `true.all`)、すべての要素にその値が入ります。`aktif.bool[4] = true` は最初の要素だけを設定します。
- `名前[index] = 値` は 1 つの要素を変更し、`名前[index] =` はデフォルトに戻します。`名前[index] = input>>"..."` は `int`、`float`、`str` のいずれかの要素を 1 つ読み込みます。
- 要素は同じ型の値が使える場所ならどこでも使えます。算術、条件、`print>>` の `{ }` の中、別の変数の値などです。
- 配列の `名前.len` は要素数です。コンパイル時に決まります。
- 数値で書いた index はコンパイラが検査します。例: `index 6 is outside 1..5 of array 'nilai'`。実行中に計算される index は実行時に検査され、範囲外なら `runtime error: array index out of range on line N` を stderr に出して終了コード 1 で終了します。
- 配列はトップレベルか、関数本体の直下で宣言します。`if` やループの中では宣言できません。同じ型と同じサイズで同じ配列を再宣言すると warning が出て、すべての要素がリセットされます。
- `for` ループの中で `i` のように範囲内だとコンパイラが証明できる index は、実行時の検査なしで使われます。

### まとめたデータ

項目のある用紙を、必要な枚数だけ用意するようなものです:

```
type pemain[100]:
  nama.str = "tamu"
  gems.int = 100
  posisi.int

pemain[1].nama = "budi"
pemain[1].gems += 50
print>>{pemain[1].nama}" punya "{pemain[1].gems}
print>>{pemain[2].nama}" punya "{pemain[2].gems}

def cari(nama):
  for i in range(pemain.len):
    if pemain[i].nama is nama:
      return i
  return 0

print>>cari("budi")
```

`budi punya 150`、`tamu punya 100`、`1` と表示されます。

- `type pemain[100]:` は 1 番から 100 番までのプレイヤーを 100 人分作ります。その下の各行が 1 つの項目で、`名前.型 = 値` と書きます。値は全員の最初の値です。`= 値` を省略すると、その型のデフォルト値になります。
- `pemain[i].nama` は普通の変数と同じように使えます。`pemain.len` はプレイヤーの数です。
- 数を書かなければ 1 つだけになり、添字は不要です:

```
type server:
  nama.str = "GTPS"
  port.int = 17091

print>>server.nama
```

- 1 つの項目に入る値は 1 つなので、項目を配列にすることはできません。
- 各項目はそれぞれ 1 つの配列として保存されます。`pemain.gems` は配列を受け取る関数に渡すことができ、1 つの項目に対するループは配列のループと同じ速さです。
- `type` は関数、ループ、`if` の外に書きます。

### 関数

```
declare.akujawa = str

def irel():
  akujawa = "iii"
  print>>akujawa

irel()

def tambah(a, b):
  return a + b

def cekumur(umur.int = 0):
  if umur >= 17:
    return "dewasa"
  return "anak"

print>>tambah(3, 4)
print>>"umur 20: "{cekumur(20)}
x.int = tambah(1, 2) * 10
```

- `def 名前(引数):` は関数を作り、本体は字下げします。`名前(値)` で実行します。`def` の行より前で呼び出すこともできます。関数はトップレベルで作り、`if` やループの中では作れません。
- 引数は呼び出し側が値を入れる変数です。`tambah(3, 4)` では `a` が 3、`b` が 4 になります。型は呼び出し方から推測されます。`def tambah(a.int, b.int):` のように書くこともできます。`umur.int = 0` のような引数は、呼び出しで省略するとその値になります。
- `return 値` は関数を終了し、値を呼び出し元に返します。`return` だけなら終了するだけです。結果の型も推測されますが、`def tambah.int(a, b):` のように書くこともできます。そのような関数が `return` なしで最後の行まで進むと、結果は型のデフォルトになります。
- 関数は、外で作られた変数を読み書きできます。中で作られた変数は、引数や `for` ループの変数も含めて関数の中だけにあり、呼び出すたびに最初からになります。
- 関数は自分自身を呼び出せます。呼び出しごとに自分の変数を持ちます。関数の最後の処理としての呼び出しは、メモリを追加で使いません。呼び出しが止まらない場合は、`runtime error: function calls nested too deep on line N` を stderr に出して終了コード 1 で終了します。
- 値は左から右の順に計算されます。`print>>` の行で関数を呼び出すと、すべての値を計算してから表示します。

配列は、index を付けずに名前だけを書くと関数に渡せます:

```
nilai.int[5] = 80, 95, 70, 60, 100
suhu.float[3] = 36.5, 38.2, 37.1

def terbesar(a):
  m.int = 1
  for i in range(a.len):
    if a[i] > a[m]:
      m = i
  return a[m]

def tukar(a, i, j):
  t.int = a[i]
  a[i] = a[j]
  a[j] = t

print>>terbesar(nilai)
print>>terbesar(suhu)
tukar(nilai, 1, 5)
print>>nilai[1]
```

- 関数はコピーではなく配列そのものを使います。そのため `tukar(nilai, 1, 5)` は `nilai` を変更します。`a.len` は渡された配列の要素数です。
- 本体が型に合っていれば、1 つの関数をサイズや型の違う配列に使えます。上の `terbesar` は `int` と `float` の両方で動きます。`def tukar(a.int[], i, j):` のように、空の角括弧で型を決めることもできます。
- コンパイラは渡された配列ごとに専用の関数を作るので、`a[i]` は `nilai[i]` を直接使うのとまったく同じ速さです。
- 関数の中で作った配列も別の関数に渡せます。`return` で配列全体を返すことはできません。代わりに、受け取った配列に関数が値を入れるようにします。

### ほかのファイルを使う

```
// hitung.es
pajak.int = 11

def total(harga):
  return harga + harga * pajak / 100
```

```
// main.es
use>>"hitung.es"

print>>total(2000)
print>>pajak
```

`2220` と `11` が表示されます。

- `use>>"hitung.es"` と書くと、そのファイルの中身をすべてここで使えます。できあがるのは 1 つのプログラムなので、ほかのファイルを一緒に配布する必要はありません。`import>>` と `include>>` もまったく同じ働きです。
- 名前は、使う側のファイルがあるフォルダーから始まります。`use>>"lib/hitung.es"` はフォルダー `lib` の中を指します。
- そのファイルの関数の外にある行は、使われた場所で実行されます。複数のファイルから使われるファイルは、最初の 1 回だけ取り込まれます。
- 1 つのファイルの中で同じファイルを 2 回使うとエラーです。別々のファイルに同じ名前の関数がある場合もエラーです。
- `use` は関数、ループ、`if` の外に書きます。エラーには、問題のあるファイルの名前が表示されます。

### ファイル

```
skor.int = 0
if filesize("skor.txt") > 0:
  skor = int(readfile("skor.txt"))
skor += 1
writefile("skor.txt", str(skor))
print>>"dibuka "{skor}" kali"

declare.nama = str
nama = input>>"Nama kamu: "
addfile("tamu.txt", nama + char(10))
print>>readfile("tamu.txt")
```

| 関数 | 結果 |
|---|---|
| `readfile("data.txt")` | ファイルの内容全体を `str` で返します。読めない場合、または 1 つの文字列に収まらない場合 (16000000 バイト超) は `null` |
| `readfile("data.txt", start, size)` | `start` 番目のバイトから最大 `size` バイト。ファイルの終わりを過ぎると `""` |
| `writefile("data.txt", data)` | ファイルを作るか、内容をすべて置き換えます |
| `writefile("data.txt", data, start)` | `start` 番目のバイトから上書きし、残りはそのままです |
| `addfile("data.txt", data)` | ファイルの末尾に追加します。なければ作ります |
| `filesize("data.txt")` | バイト数。ファイルがなければ -1 |
| `deletefile("data.txt")` | ファイルを削除します |
| `renamefile("data.txt", "new.txt")` | ファイル名を変えます。同じ名前のファイルがあれば置き換えます |
| `makefolder("data")` | フォルダーを作ります。すでにあっても成功になります |

- ほかの結果がない関数は、成功すると `true`、失敗すると `false` を返します。ファイルが原因でプログラムが止まることはありません。
- 名前はプログラムを実行したフォルダーが基準です。`"data/skor.txt"` は `data` フォルダーの中のファイルで、このフォルダーは先に必要です。
- 内容はそのまま読み書きされるので、テキスト以外のファイルにも使えます。改行は `char(10)` です。Windows で作ったファイルでは `char(13) + char(10)` のことがよくあります。
- 大きいファイルは分けて読みます:

```
p.int = 1
bagian.str = ""
while p <= filesize("besar.bin"):
  bagian = readfile("besar.bin", p, 1000000)
  p += bagian.size
```

- ループの中で少しずつ読んだり `addfile` を何度も呼んだりしても速く動きます。ファイルを少しの間 (最大 0.1 秒) 開いたままにするためです。
- ほかの人が入力した名前を、確認せずにファイル名として使わないでください。`../` を含む名前は別のフォルダーに届きます。
- これらの名前はキーワードではありません。同じ名前の関数を自分で作ると、そちらが使われます。

### ネットワーク

すべてのメッセージに返事をする UDP サーバー:

```
server.int = udp(17091)
if server is 0:
  print>>"port 17091 sudah dipakai"

declare.pesan = str
while server isnot 0:
  pesan = recv(server)
  print>>{sender()}" : "{pesan}
  send(server, "kamu bilang " + pesan, sender())
```

TCP の小さな Web サーバー。`http://localhost:8080` を開くと表示されます:

```
web.int = tcp(8080)
isi.str = "halo dari EnderScript"
baris.str = char(13) + char(10)
declare.tamu = int
declare.minta = str
while web isnot 0:
  tamu = accept(web)
  minta = recv(tamu, 5000)
  if minta isnot null:
    send(tamu, "HTTP/1.1 200 OK" + baris + "Content-Length: " + str(isi.size) + baris + baris + isi)
  close(tamu)
```

| 関数 | 結果 |
|---|---|
| `udp(port)` | UDP ソケットを開きます。`udp(0)` はポートをシステムに任せます。クライアントにはこれで十分です |
| `tcp(port)` | TCP ポートを開いて接続を待ち受けます |
| `accept(socket, ms)` | 次の接続のソケット。時間内に来なければ 0 |
| `connect("127.0.0.1:8080", ms)` | TCP サーバーに接続します。失敗すると 0。時間を省略すると 10000 です |
| `recv(socket, ms)` | 届いたデータを `str` で返します。時間内に何も来なければ `null`、TCP 接続が閉じられたら `""` |
| `send(socket, data, address)` | すべて送れたら `true`。アドレスは UDP だけで使います |
| `sender()` | 最後のパケットまたは接続のアドレス。例: `"127.0.0.1:52148"` |
| `close(socket)` | ソケットを閉じます |
| `time()` | プログラム開始からのミリ秒 |
| `sleep(ms)` | 待ちます |

- ソケットは `int` です。0 は開けなかったことを意味します。たとえばポートがすでに使われている場合です。
- `ms` は待つ時間 (ミリ秒) です。省略すると `accept` と `recv` は何か届くまで待ち、0 ならまったく待ちません。そのため、1 つのループで多くのソケットを扱えます: `recv(server, 0)`、`accept(web, 0)`、そして `sleep(1)`。
- UDP では各パケットがそのまま届きます。TCP はデータの流れなので、1 回の `recv` で送信内容の一部だけが届いたり、2 つのメッセージがつながって届いたりします。1 回の `recv` は最大 65535 バイトです。
- アドレスは IPv4 アドレスまたは `localhost` の後にポートを書きます。`example.com` のような名前は解決できません。
- これらの名前はキーワードではありません。同じ名前の関数を自分で作ると、そちらが使われます。

### アセンブリとの接続

```
; tambah.asm
global tambah
section .text
tambah:
    lea eax, [rcx + rdx]
    ret
```

```
def tambah.int(a.int, b.int):
  asm>>"tambah.asm"

print>>tambah(3, 4)
```

- 本体が `asm>>"ファイル"` の 1 行だけの関数は、そのファイルのコードを実行します。ファイルの中の関数も同じ名前にします。パスはプログラムのフォルダーが基準です。
- `.asm` は [NASM](https://www.nasm.us) でビルドされるので、NASM のインストールが必要です。`.obj` と `.o` は `gcc -c` など、どのコンパイラのオブジェクトファイルでも使えます。`.bin` などその他の拡張子は、先頭のバイトから実行される生の機械語として扱われます。
- すべての引数に型が必要で、値は C と同じ方法で渡されます。上の例は 64 ビット Windows 用です (`rcx`、`rdx`、`r8`、`r9`)。64 ビット Linux は `rdi`、`rsi`、`rdx`、`rcx`、`r8`、`r9`、x86 はスタック、ARM64 は `x0` から `x7` を使います。
- `int` は 32 ビット、`float` は C の `double` です。`str` はアドレスとバイト数の 2 つの値になります。配列も最初の要素のアドレスと要素数の 2 つになります。
- 結果が `str` の場合は、最後にもう 1 つ値が渡されます。文字列を書き込むアドレスで、65535 バイト分の場所があります。関数は書き込んだバイト数を返します。
- 渡せる値は最大 8 個です。ファイルはそれだけで完結している必要があるため、`printf` などのライブラリは呼び出せません。
- NASM は ARM64 に対応していないので、ARM64 ではオブジェクトファイルを使ってください。

### 一般的なルール

- 1 行に 1 文です。空行は無視されます。
- コメントは `//` から行末までです。
- プログラムは `main` 関数なしで、最初の行から最後の行まで実行されます。
- キーワード: `print show int float str bool true false null if elif else is isnot and or not for in range loops break continue input declare variable def return while`。
- `uint`、`type`、`use`、`import`、`include` はキーワードではないので、名前として使えます。

### エラーメッセージ

コンパイラは最初のエラーで停止し、`file:line:col: 種類 error: メッセージ` の形式で表示します。例:

```
main.es:2:1: semantic error: variable 'a' is already declared as an int variable
```

警告はビルドを止めず、`file:line:col: warning: メッセージ` の形式で表示されます。

## コントリビュート

PR を送る前に `CONTRIBUTOR.md` を読んでください。

## ライセンス

Apache License 2.0。`LICENSE` を参照してください。

Copyright 2026 iRELDevz

</details>

<details>
<summary><b>简体中文</b></summary>

本仓库是 EnderScript 项目的原始和最初的仓库。其他仓库仅为辅助仓库，不能被声称为 EnderScript 项目的原始仓库。

EnderScript 直接编译为机器码，没有解释器、虚拟机、垃圾回收器或庞大的运行时。编译器本身完全用汇编语言编写，并且自己写出 exe 文件，因此构建程序不需要汇编器、链接器或其他工具链。

> **注意:** 与 Python 不同，`range(n)` 从 **1 到 n** (包含 n)。`for i in range(3):` 中 `i` 依次为 1、2、3。数组也从 1 开始编号。

## 为什么选择 EnderScript

### 快

编译器的优化主要针对循环和算术。所有优化都来自同一份共用源码，因此每个目标平台得到的优化完全相同:

- 用 SIMD 一次最多执行 32 次迭代，矩阵乘法那样的外层循环也可以。x64 和 x86 的程序同时带有 AVX2 和 SSE2 两个版本，启动时自动选择。ARM64 使用 NEON。
- 处理小数数组的循环也使用 SIMD，结果到最后一位都完全相同。
- 像统计单词数或变化次数那样保留上一轮数值的循环也能使用 SIMD: 第一轮单独执行，之后从数组中重新读取上一轮的值。
- 各次迭代互不依赖的繁重循环会分配到多个 CPU 核心上执行。结果保持不变，只有循环足够长、确实能加快时才会启用其他核心。
- 循环的每次迭代都反转整个数组时，元素不会被来回搬动。反转两次就恢复原样，所以只记录方向，真正的反转最多只在循环之后做一次。
- 只有加法和乘法的循环会变成公式，结果始终相同的内层循环只执行一次。每轮只对相同数组元素做加法的外层循环，只需遍历数组一次。
- 循环中的函数调用，例如 `while i < hitung(n)`，如果结果在循环期间不会改变，就只执行一次。
- 在内层循环中始终相同的数组元素，例如 `for j` 里的 `v[i] += ...`，会保存在寄存器中，最后只写入一次。
- 每一轮都接着上一轮结果的循环，只要只是求最大值、最小值或累计和，也能使用 SIMD，例如编辑距离和最长公共子序列。编译器会猜测各轮之间的关系，并在每次执行时检查。一旦猜错，就从那里改用普通循环继续。需要 AVX2。
- 调用自身的函数会被改写，使真正的调用所剩无几。如果结果只取决于传入的值，已经算过的结果会直接重用。位于函数末尾的调用会变成循环，较短的函数会在自身内部展开几层。
- 按 `i % m` 的规律展开循环，循环体中的大部分 `if` 会消失。
- 沿着循环和条件跟踪数值范围，去掉数组下标检查、符号处理和不可能发生的分支。下标有规律地变化时，只在循环前检查一次。
- 值放得下的数组每个元素只用 1 或 2 字节存储。
- 用 `byte(teks, i)` 读取文本的循环像数组一样直接从内存读取，位置只在循环前检查一次。像 `c >= 48 and c <= 57` 这样的范围，或 `c is 65 or c is 97` 这样的一对，只需一次比较，`uint` 的 `(x >> 7) | (x << 25)` 则变成一条循环移位指令。
- 除以常量和对常量取 `%` 从不使用除法指令。连续的 `%` 会合并，判断"能否整除"无需计算余数。
- 变量和循环计数器放在寄存器中，短的 `if` 变成无分支代码。
- 小函数直接展开在调用的位置，所以调用本身没有开销。

Windows 32-bit 上的基准测试结果 (ms，取最快一次，所有语言的输出完全相同):

| 基准测试 | EnderScript | C | C++ | Zig |
|---|---|---|---|---|
| hello | 10.8 | 12.0 | 12.2 | 11.0 |
| lcg | 52.0 | 153.0 | 152.0 | 233.8 |
| fizz | 52.3 | 322.2 | 319.2 | 322.9 |
| modchain | 242.5 | 381.8 | 378.0 | 380.1 |
| sieve | 33.2 | 63.6 | 63.0 | 66.0 |
| print | 29.3 | 104.9 | 113.4 | 34.5 |
| pipe | 39.5 | 252.1 | 1482.6 | 41.1 |

Windows x64 上的基准测试结果 (ms，取最快一次，所有语言的输出完全相同):

| 基准测试 | EnderScript | C | C++ | Rust | Zig | Python |
|---|---|---|---|---|---|---|
| hello | 8.4 | 9.6 | 9.8 | 10.4 | 8.7 | 29.5 |
| lcg | 38.5 | 186.3 | 187.0 | 188.9 | 188.4 | 33673.0 |
| fizz | 46.0 | 277.7 | 277.4 | 275.5 | 274.3 | 17619.9 |
| modchain | 212.0 | 409.6 | 407.4 | 406.4 | 386.7 | 12134.1 |
| sieve | 29.9 | 61.4 | 60.9 | 60.9 | 61.3 | 2638.0 |
| print | 26.1 | 88.0 | 103.0 | 40.9 | 29.9 | 627.2 |
| pipe | 34.8 | 193.4 | 1125.3 | 53.1 | 37.1 | 407.4 |

C 和 C++ 使用 clang (`zig cc -O2`) 构建，Rust 使用 `rustc -C opt-level=3`，Zig 使用 `-O ReleaseFast`。`zig` 会针对当前 CPU 构建，所以这里的 C、C++ 和 Zig 也使用 AVX2，而 Rust 的选项生成的代码能在所有 x64 CPU 上运行。EnderScript 程序能在所有同类 CPU 上运行，并自动选择 AVX2。每个基准测试的源代码、完整编译参数和重新运行的脚本都在 [enderscript-bench](https://github.com/iRELDevz/enderscript-bench)。ARM64 的基准测试暂未提供。

### 小

- 编译器只有一个文件: Windows x64 版 380 KB，x86 版 526 KB，ARM64 版 485 KB。
- 程序 `print>>"halo"` 生成的 exe 只有 4 KB。

### 语法好记

- 类型直接写在名称后面: `umur.int = 17`。
- 易读的单词: `is`、`isnot`、`and`、`or`、`not`、`elif`。也可以用 `==` 和 `!=`。
- 简写形式: `if a or b is 3:` 表示 `a is 3 or b is 3`。
- 用 `print>>` 和 `show>>` 输出，用 `{ }` 插入值。
- `loops(n):` 不用变量即可重复 n 次，分段循环可以按顺序运行多个代码块。
- 不需要 `main`，也不需要分号。

### 安全清晰

- 程序运行前先检查类型。
- 错误信息会给出文件、行和列。
- int 溢出总是回绕，除以零会连同行号一起报告。
- 支持带 UTF-8 BOM 保存的文件 (记事本、PowerShell 5.1)。
- `input` 没有总大小限制，每行最多 65535 字节。

### 尚未支持

解析主机名 (DNS)。

## 目标平台

| CPU | Windows | Linux |
|---|---|---|
| x64 | PE32+ | ELF64 |
| x86 (32-bit) | PE32 | ELF32 |
| ARM64 | PE32+ ARM64 | ELF64 |

六个目标都由 `src` 中的同一份源码构建，版本、功能和优化完全一致。每个目标的完整测试都在真实的 Windows 和 Linux 机器上运行，x64 和 ARM64 都有 (GitHub Actions)。

## 下载

从 [releases](https://github.com/iRELDevz/enderscript/releases) 页面下载适合你机器的文件: Windows 或 Linux 的 x64、x86、ARM64。无需安装，解压后运行 `ender.exe` (Linux 上是 `ender`)。

## 自行构建

只需要 [NASM](https://www.nasm.us)，不需要 C 编译器、链接器或 SDK。

```
.\build.ps1
.\build.ps1 -Arch x86
.\build.ps1 -Os linux -Arch arm64
```

不带参数时为当前机器构建，任何机器都可以构建任何目标。生成的文件位于 `build\<os>-<arch>\ender.exe`，Linux 下是 `ender`。在 Linux 上运行 `pwsh ./build.ps1`。

## 用法

```
ender <file.es>
ender examine <file.es>
ender run <file.es>
ender --version
ender --help
```

`ender <file.es>` 将程序构建到 `.ender` 文件夹后运行。`examine` 检查语法、语义和类型，并在不写入文件的情况下完成代码生成。`run` 运行之前在 `.ender` 中构建好的程序，不会重新构建。

## 示例程序

保存为 `main.es`:

```
nama.str = "Ender"
umur.int = 17
aktif.bool = true

print>>"halo "{nama}", umur "{umur}

if umur >= 17 and aktif is true:
  print>>"dewasa"
elif umur > 12:
  print>>"remaja"
else :
  print>>"anak"

jumlah.int = 0
for i in range(5):
  jumlah = jumlah + i
print>>"jumlah "{jumlah}
```

用 `ender main.es` 运行。输出:

```
halo Ender, umur 17
dewasa
jumlah 15
```

## 语法

### 变量

变量用 `名称.类型 = 值` 声明。共有四种类型:

| 类型 | 内容 | 为空时的默认值 |
|---|---|---|
| `int` | 有符号 32 位整数，-2147483648 到 2147483647 | `0` |
| `uint` | 无符号 32 位整数，0 到 4294967295 | `0` |
| `float` | 64 位小数，约 15 位数字 | `0.0` |
| `str` | 最多 16000000 字节的文本 | `null` |
| `bool` | `true` 或 `false` | `false` |

```
a.str = "DATA"
a2.str = 'DATA'
a3.str = `DATA`
b.int = 12
c.int = -7
d.bool = true
z.int =
```

已有的变量可以不写类型直接重新赋值:

```
b = 30
b =
k.int = b
```

`b =` 将 `b` 恢复为默认值。`k.int = b` 复制另一个同类型变量的值。用相同类型重复声明只会产生警告，并使用最后一次声明。用不同类型重复声明是错误。

也可以先用 `declare.名称 = 类型` 声明变量，之后只写名称即可:

```
declare.nama = str
declare.umur = int
declare.aktif = bool

nama = "Ender"
umur = 17
aktif = true
```

`declare.umur = int` 与 `umur.int =` 作用相同，两种写法可以混用。赋值之前，变量的值是该类型的默认值。数组仍然用 `名称.类型[N] =` 声明。

变量名以字母或 `_` 开头，后面可以跟字母、数字或 `_`，最长 64 个字符。关键字不能用作名称。

### 输出文本

| 命令 | 末尾换行 |
|---|---|
| `print>>` | 是 |
| `print.s>>` | 是，与 `print>>` 相同 |
| `show>>` | 否 |

```
print>>"Hello World"
print.s>>'Hello World'
show>>`Hello World`
print>>10
print>>true
print>>b
print>>"umur : "{b}" tahun"
print>>""
```

- 字符串可以用 `"..."`、`'...'` 或 `` `...` `` 书写。三者完全相同，并支持转义 `\n \t \r \0 \\ \" \' \``。
- 要组合文本和值，按顺序写出各部分，并用 `{ }` 包裹值。`print>>"a" b` 是错误的，正确写法是 `print>>"a"{b}`。
- 空的 `str` 输出为 `null`。用 `print>>""` 输出空行。

### 算术

```
a.int = 1 + 2 * 3
b.int = (a - 4) * -2
a = a + 1
c.int = a / 2 % 3
print>>"hasil : "{a * b}
a += 10
a -= 1
a *= 2
a /= 2
a %= 5
```

- 运算符 `+ - * / %`、一元负号和括号。`* / %` 先于 `+ -` 计算。
- 操作数是 `int` 或 `float`，`+` 也可以拼接两段文本 (两者见下文)。超出 32 位范围的 `int` 结果会回绕。
- `a += 10` 是 `a = a + 10` 的简写，`-=`、`*=`、`/=` 和 `%=` 同理。也可用于数组元素，例如 `nilai[2] += 5`。
- 对于 `int`，`/` 和 `%` 向零截断: `-10 / 3` 为 `-3`，`-10 % 3` 为 `-1`。
- 编译时发现的除以零是错误。如果在程序运行时发生，程序会输出 `runtime error: division by zero on line N` 并以退出码 1 结束。

### 位与字节

```
warna.int = 0xFF8000
merah.int = warna >> 16 & 0xFF
print>>merah
saklar.int = 0b0101
saklar |= 0b1000
saklar &= ~1
print>>saklar

paket.str = char(4) + "halo"
print>>paket.size
for i in range(1, paket.size):
  print>>byte(paket, i)
```

- `&` 保留两个数都为 1 的位，`|` 保留任意一个为 1 的位，`^` 保留不同的位。`~a` 反转所有位。
- `a << 3` 把位向左移，`a >> 3` 向右移。`>>` 会保留符号。第二个数只使用最低 5 位，所以 `a << 32` 与 `a << 0` 相同。
- 两边都必须是 `int`，在 `+ -` 之后按 `<< >>`、`&`、`^`、`|` 的顺序计算。也可以用 `&=`、`|=`、`^=`、`<<=` 和 `>>=`。
- `0xFF` 是十六进制数，`0b1010` 是二进制数。它们可以使用全部 32 位，所以 `0xFFFFFFFF` 是 `-1`。
- `char(65)` 生成一个字节的文本。`byte(teks, 1)` 把第一个字节读成 0 到 255 的数字，`teks.size` 是字节数。`teks.len` 计算的是字符数，所以 `"é"` 的 `.len` 是 1，`.size` 是 2。
- 文本可以包含任何字节，包括 0，因此也可以用来存放网络数据包等二进制数据。

大于 255 的数需要多个字节:

```
paket.str = char(1392, 4) + char(17091, 2)
print>>paket.size
print>>byte(paket, 1, 4)
print>>byte(paket, 5, 2)
```

输出 `6`、`1392` 和 `17091`。

- `char(数字, 4)` 用一个数生成 4 字节的文本，`byte(文本, 5, 2)` 从第 5 个字节开始把 2 个字节读成一个数。字节数写 1 到 4。
- 高位在前，这是网络数据包使用的顺序。加上负号，例如 `char(1392, -4)` 和 `byte(paket, 1, -4)`，则低位在前，与 PC 上生成的大多数文件相同。
- 4 个字节会用到全部 32 位，所以结果可能是负数。如果不想要负数，就存入 `uint`。

### 小数

```
declare.harga = float
harga = 2.5
jumlah.int = 3

print>>{harga * jumlah}
print>>{10 / 4}
print>>{10 / 4.0}
harga += 0.25
print>>harga
```

依次输出 `7.5`、`2`、`2.5` 和 `2.75`。

- 带小数点或指数的数字是 `float`: `2.5`、`0.1`、`1.5e10`。小数点两边都要有数字，所以要写 `0.5`，不能写 `.5`。
- `+ - * /` 和比较都可以用于 `float`。`int` 遇到 `float` 时，`int` 会先变成 `float`。所以 `10 / 4` 是 `2`，而 `10 / 4.0` 是 `2.5`。
- `float` 变量可以接收 `int`，所以 `harga = 5` 保存为 `5.0`。反过来是错误，因为小数部分会丢失。如果这正是你想要的，请用 `int(harga)`。
- `%`、`range(...)`、`loops(n)` 和数组下标只接受 `int`。
- 与大多数语言一样，值用 64 位保存，所以有些值并不精确: `0.1 + 0.2` 输出 `0.30000000000000004`。比较时请用 `<` 或 `>`，不要用 `==`。
- 除以零会让程序停止，错误信息与 `int` 相同。
- 没有写类型的函数参数，只要有一次调用传入 `float`，就会成为 `float`。

### 无符号数

```
def crc32.uint(teks.str):
  h.uint = 0xFFFFFFFF
  for i in range(teks.size):
    h ^= byte(teks, i)
    loops(8):
      if h & 1 is 1:
        h = h >> 1 ^ 0xEDB88320
      else:
        h = h >> 1
  return ~h

print>>crc32("123456789")
```

输出 `3421780262`。

- `uint` 保存 0 到 4294967295。它适合校验和、哈希以及网络数据包里的计数器，因为这些地方 32 位全部属于数值。
- `+ - *` 和 `int` 一样会回绕: 0 减 1 是 4294967295。`/`、`%`、`>>` 和比较把全部 32 位当作无符号数处理。
- `int` 遇到 `uint` 时会先变成 `uint`，所以值为 -1 的 `int` 在那里算作 4294967295。如果需要负号，用 `int(x)` 把 `uint` 转成 `int`。
- `uint(x)` 的用法与 `int(x)` 相同。`uint` 可以存入 `int` 变量，反过来也可以，32 位内容保持不变。

### 拼接文本

```
nama.str = "budi"
nama = "halo " + nama
nama += "!"
print>>nama
```

结果是 `halo budi!`。

- 两个 `str` 之间的 `+` 会把它们拼接成一段文本。`nama += "!"` 是 `nama = nama + "!"` 的简写。
- 两边都必须是 `str`。数字要先用 `str(x)` 转换成文本: `nama + str(17)`。如果只是输出，用 `{ }` 就够了: `print>>"umur : "{umur}`。
- 拼接时，`null` 视为空文本。
- `nama.len` 是文本的字符数，所以 `"budi"` 是 4，`"é"` 是 1。空文本和 `null` 是 0。也可用于数组元素和函数结果: `kota[2].len`、`sapa("budi").len`。
- 结果最长 16000000 字节。如果在程序运行时超过这个长度，程序会输出 `runtime error: text is longer than 16000000 bytes on line N` 并以退出码 1 结束。

### 取出单个字符

```
declare.nama = str
declare.balik = str
nama = "budi"

print>>nama[1]
print>>nama[nama.len]

for i in range(nama.len, 1, -1):
  balik = balik + nama[i]
print>>balik
```

依次输出 `b`、`i` 和 `idub`。

- `nama[1]` 是第一个字符，`nama[nama.len]` 是最后一个字符。序号必须是 `int`，可以是变量或算式，例如 `nama[i + 1]`。
- 结果是只有一个字符的 `str`，可以比较、拼接、保存，也可以传给函数: `if nama[1] is "b":`。
- 按字符计数，而不是按字节，所以 `"é"` 和 `"日"` 都是一个字符。
- 也可用于数组元素和函数结果: `kota[2][1]`、`sapa("budi")[1]`。
- 字符只能读取。要修改文本，请像上面那样在循环中生成新的文本。
- 序号超出文本范围时，程序会输出 `runtime error: text index out of range on line N` 并以退出码 1 结束。

### 截取和查找文本

```
declare.pesan = str
declare.mulai = int
pesan = "requestedName|budi;tankIDName|agus;protocol|209"

print>>cut("Selamat pagi", 1, 7)
print>>cut("Selamat pagi", 9)
print>>find("Selamat pagi", "pagi")

def nilai(teks, kunci):
  mulai = find(teks, kunci)
  if mulai is 0:
    return ""
  mulai += kunci.len
  return cut(teks, mulai, find(teks + ";", ";", mulai) - mulai)

print>>nilai(pesan, "tankIDName|")
print>>int(nilai(pesan, "protocol|")) + 1
```

依次输出 `Selamat`、`pagi`、`9`、`agus` 和 `210`。

- `cut(文本, 起始, 个数)` 从第 `起始` 个字符开始截取 `个数` 个字符。省略 `个数` 或写成负数时，一直截取到末尾。
- `cut` 不会让程序停止。超出文本的部分会被忽略，所以 `cut("budi", 3, 100)` 是 `"di"`，`cut("budi", 9)` 是 `""`。
- `find(文本, 词)` 是 `词` 第一次出现时的字符序号，找不到则为 0。`find(文本, 词, 起始)` 从第 `起始` 个字符开始查找。
- 序号按字符计数，与 `nama[1]` 和 `.len` 相同。`cutbyte` 和 `findbyte` 按字节计数，用于网络数据包等二进制数据，可与 `byte` 和 `.size` 配合使用。
- 如果文本全是单字节字符，两者速度几乎相同。对于包含日文等字符的长文本，`cutbyte` 和 `findbyte` 更快，因为不需要数字符。
- 要检查文本的开头，直接比较截取的部分即可: `if cut(pesan, 1, 5) is "token":`。这时不会复制任何内容。
- 对 `null` 使用 `cut` 得到 `null`，使用 `find` 得到 0。`起始` 直接写成数字 0 是编译错误，因为第一个字符的序号是 1。
- 如果自己定义了名为 `cut` 或 `find` 的函数，就会使用自己的函数，而不是内置函数。

### 转换类型

```
declare.teks = str
teks = "25"

print>>int(2.7)
print>>int(teks) + 1
print>>float(5) / 2
print>>float("1.5")
teks = "umur " + str(17)
print>>teks
```

依次输出 `2`、`26`、`2.5`、`1.5` 和 `umur 17`。

- `int(x)` 把 `float` 或文本转换成 `int`。小数部分直接舍去，不会四舍五入: `int(2.7)` 是 `2`，`int(-2.7)` 是 `-2`。
- `float(x)` 把 `int` 或文本转换成 `float`。
- `str(x)` 把 `int`、`float` 或 `bool` 转换成文本，写法与 `print>>` 的输出相同: `str(17)` 是 `"17"`，`str(true)` 是 `"true"`。
- 文本的读取方式与 `input` 相同: 使用开头的数字，没有数字则为 0。所以 `int("12 kg")` 是 `12`，`int("abc")` 是 `0`。
- 超出 `int` 范围的 `float` 会变成最接近的 `int`: `int(1e10)` 是 `2147483647`。
- `bool` 只能用 `str(x)` 转换。`null` 不能转换。

### 随机数

```
declare.rahasia = int
declare.tebak = int
rahasia = random(1, 10)

while tebak isnot rahasia:
  tebak = input>>"Tebak 1 sampai 10: "
print>>"Benar!"
```

- `random(1, 10)` 返回 1 到 10 之间的随机 `int`。两端都包含在内，每个数字的概率相同。
- 每次运行程序，得到的数字都不同。
- 两个值都必须是 `int`，可以是变量，顺序不限。
- `random` 不是关键字，所以你自己的变量或函数仍然可以使用这个名称。
- 不要用它生成密码或其他机密内容，因为它的数字可以被预测。

### if、elif、else

```
if a is "ka":
  print>>"satu"
elif a == "kb" or a == "kc":
  print>>"dua"
else :
  print>>"lain"

if x > 3 and y <= 10:
  print>>"masuk"

if a or b is "Hellowin":
  print>>"salah satu"

menang.bool = true
if menang:
  print>>"hore"
if not menang:
  print>>"coba lagi"

if (x < 3 or x > 10) and menang:
  print>>"boleh"
```

| 运算符 | 含义 | 类型 |
|---|---|---|
| `is`、`==` | 等于 | int、str、bool |
| `isnot`、`!=` | 不等于 | int、str、bool |
| `<`、`>`、`<=`、`>=` | 比较 | int |
| `and` | 两边都为真 | 条件 |
| `or` | 一边或两边为真 | 条件 |
| `not` | 将后面的条件取反 | 条件 |

- `bool` 可以单独作为条件: `if menang:` 等同于 `if menang is true:`。数组元素和函数结果也可以。
- `not` 的优先级最高: `not a is 3 and b` 表示 `(not (a is 3)) and b`。
- `and` 的优先级高于 `or`。结果一旦确定就停止求值。
- 可以用括号给条件分组: 在 `(x < 3 or x > 10) and menang` 中，先计算 `or`。`not (a is 1 or b is 1)` 会将括号内的全部内容取反。比较要写在括号里面，所以 `(a or b) is 1` 是错误的。
- 一个条件最多可以有 8000 个比较。
- 简写形式: `x or y is Z` 表示 `x is Z or y is Z`，`x and y is Z` 表示 `x is Z and y is Z`。
- 字符串按内容比较，也可以与 `null` 比较。
- `if`、`elif` 和 `else` 行以 `:` 结尾。代码块内容需要更深的缩进。空格数量不限，但同一代码块内必须一致，且不能混用制表符和空格。
- `elif` 和 `else` 与对应的 `if` 对齐，紧接在前一个代码块之后。
- 在代码块内，`int` 和 `bool` 变量只有在代码块之前已声明时才能重新赋值。不能在代码块内声明新的 `str`。

### 循环

```
for i in range(10):
  print>>i

for i in range(3, 6):
  print>>i

for i in range(1, 9, 2):
  print>>i

loops(3):
  print>>"ulang"

declare.air = int
air = 0
while air < 100:
  air += 30
  print>>"isi gelas : "{air}
```

- `for v in range(n):` 以 `v` = 1、2、…、n 运行代码块。循环结束后，`v` 的值为 n。在顶层，`v` 会自动创建为 `int`。
- `range(3, 6)` 从第一个数数到最后一个数: 3、4、5、6。
- `range(1, 9, 2)` 每次加 2: 1、3、5、7、9。负的步长表示倒数: `range(5, 1, -1)` 依次为 5、4、3、2、1。如果步长不能正好落在最后一个数上，循环会在超过它之前停止。步长为 0 是错误。
- `loops(n):` 不使用变量，运行代码块 n 次。
- `while 条件:` 在条件为真时重复运行代码块。条件的写法与 `if` 相同，每次运行前都会检查，因此代码块可能一次也不运行。`while true:` 会一直重复，直到 `break`。
- `range(...)` 和 `loops(n)` 中的值只在开始时计算一次。如果没有可数的内容，例如 `range(0)` 或 `range(6, 3)`，代码块不会运行，`v` 也不会改变。
- 循环和 `if` 可以嵌套。

### 分段循环

```
loops(adv,
start.adv
100(
print>>"halo"
)
200(
print>>"hello"
)
stop.adv
)
```

- `loops(名称,` 开启分段循环，后面接 `start.名称`。循环用 `stop.名称` 加 `)` 关闭。`名称` 只是一个标签。
- `start` 和 `stop` 之间只能有 `N(` 到 `)` 的代码块。每个代码块从上到下依次运行 N 次。上面的例子先输出 `halo` 100 次，再输出 `hello` 200 次。
- 代码块内容由括号界定，因此不要求缩进。

### break 和 continue

```
for i in range(100):
  if i is 5:
    break
  print>>i

for j in range(10):
  if j % 2 is 0:
    continue
  print>>j
```

- `break` 结束最内层的循环，`continue` 直接跳到下一次迭代。两者都可用于 `for`、`loops`、`while` 和 `N(` 代码块。
- 在 `for` 中 `break` 之后，循环变量保留循环结束时的值。
- 在分段循环中，`break` 只结束正在运行的 `N(` 代码块。`break.名称` 结束整个分段循环 `名称`。

### takedata

```
loops(adv,
start.adv
3(
print>>adv.takedata
)
2(
print>>"b"{adv.takedata}
break.adv
)
stop.adv
)
```

- `名称.takedata` 是分段循环 `名称` 中正在运行的 `N(` 代码块的 N。上面的例子先输出 `3` 三次，然后在 `break.adv` 之前输出一次 `b2`。
- 在代码块之外，它的值为 0。

### 输入

```
nama.str = input>>"Siapa namamu? "
umur.int = input>>"Umur: "
print>>"Halo "{nama}", tahun depan umurmu "{umur + 1}
```

- `x.str = input>>"文本"` 输出文本 (不换行)，然后从键盘或 stdin 读取一行。`x = input>>"文本"` 给已有变量重新赋值，`x.str = input` 不带提示直接读取。
- 提示的写法与 `show>>` 相同，因此可以用 `{ }` 包含值。
- 对于 `int` 变量，从行首读取数字 (允许空格和 `-` 或 `+` 符号)。如果没有数字，结果为 0。`float` 变量还会读取小数部分和指数，例如 `2.5` 或 `1e3`。
- 空行得到 `""`。输入结束后，`str` 得到 `null`，数字得到 0。
- `bool` 变量不能从输入读取。

### 数组

```
nilai.int[5] = 10, 20, 30
nama.str[3] = "Andi", "Budi"
aktif.bool[4] = true.all
print>>nilai[1]
print>>"jumlah elemen: "{nilai.len}
nilai[4] = 40
total.int = 0
for i in range(nilai.len):
  total = total + nilai[i]
print>>"total "{total}
nama[3] = input>>"Nama ketiga? "
print>>nama[3]
```

- `名称.类型[N] = 值` 声明一个有 N 个元素的数组。N 是 1 到 1048576 的整数，必须写出，所以 `a.int[] =` 是错误。
- 元素从 1 开始编号: `nilai[1]` 是第一个元素，`nilai[nilai.len]` 是最后一个。
- 值用逗号分隔，从第一个元素开始依次填入。没有给值的元素是该类型的默认值 (`0`、`0.0`、`null` 或 `false`)。值比元素多是错误。
- 单个值后面加 `.all` (例如 `true.all`) 会填入所有元素。`aktif.bool[4] = true` 只设置第一个元素。
- `名称[index] = 值` 修改一个元素，`名称[index] =` 把它恢复为默认值。`名称[index] = input>>"..."` 读取一个 `int`、`float` 或 `str` 元素。
- 元素可以用在任何允许同类型值的地方: 算术、条件、`print>>` 的 `{ }` 中，以及作为另一个变量的值。
- 数组的 `名称.len` 是元素个数，在编译时就已确定。
- 写成数字的 index 由编译器检查，例如 `index 6 is outside 1..5 of array 'nilai'`。运行时计算的 index 在运行时检查，越界时程序向 stderr 输出 `runtime error: array index out of range on line N` 并以退出码 1 结束。
- 数组在顶层或直接在函数体内声明，不能在 `if` 或循环内声明。用相同类型和大小再次声明同一个数组会给出 warning，并重置所有元素。
- 在 `for` 循环中，编译器能证明在范围内的 index (例如 `i`) 不做运行时检查。

### 分组数据

就像一张有几个栏目的表格，需要多少份就印多少份:

```
type pemain[100]:
  nama.str = "tamu"
  gems.int = 100
  posisi.int

pemain[1].nama = "budi"
pemain[1].gems += 50
print>>{pemain[1].nama}" punya "{pemain[1].gems}
print>>{pemain[2].nama}" punya "{pemain[2].gems}

def cari(nama):
  for i in range(pemain.len):
    if pemain[i].nama is nama:
      return i
  return 0

print>>cari("budi")
```

输出 `budi punya 150`、`tamu punya 100` 和 `1`。

- `type pemain[100]:` 创建 100 个玩家，编号 1 到 100。下面每一行是一个栏目，写作 `名字.类型 = 值`。这个值是所有玩家的初始值。省略 `= 值` 时使用该类型的默认值。
- `pemain[i].nama` 的用法和普通变量一样。`pemain.len` 是玩家的数量。
- 不写数字时只有一份，也不需要下标:

```
type server:
  nama.str = "GTPS"
  port.int = 17091

print>>server.nama
```

- 一个栏目只存一个值，所以栏目不能是数组。
- 每个栏目单独存成一个数组。`pemain.gems` 可以传给接收数组的函数，对一个栏目的循环与对数组的循环一样快。
- `type` 要写在函数、循环和 `if` 之外。

### 函数

```
declare.akujawa = str

def irel():
  akujawa = "iii"
  print>>akujawa

irel()

def tambah(a, b):
  return a + b

def cekumur(umur.int = 0):
  if umur >= 17:
    return "dewasa"
  return "anak"

print>>tambah(3, 4)
print>>"umur 20: "{cekumur(20)}
x.int = tambah(1, 2) * 10
```

- `def 名称(参数):` 创建一个函数，函数体需要缩进。`名称(值)` 运行它。调用可以写在 `def` 行之前。函数在顶层创建，不能在 `if` 或循环内创建。
- 参数是由调用填入的变量: 在 `tambah(3, 4)` 中，`a` 是 3，`b` 是 4。类型根据调用推断，也可以写出来，例如 `def tambah(a.int, b.int):`。像 `umur.int = 0` 这样的参数在调用时省略就使用该值。
- `return 值` 结束函数并把值交给调用者。单独的 `return` 只结束函数。结果的类型同样会推断，也可以写成 `def tambah.int(a, b):`。如果这样的函数没有 `return` 就运行到最后一行，结果是该类型的默认值。
- 函数可以读取和修改在外面创建的变量。在函数内创建的变量，包括参数和 `for` 循环的变量，只存在于函数内，每次调用都重新开始。
- 函数可以调用自己，每次调用都有自己的变量。作为函数最后一步的调用不会占用额外内存。如果调用一直不停，程序向 stderr 输出 `runtime error: function calls nested too deep on line N` 并以退出码 1 结束。
- 值从左到右计算。如果一行 `print>>` 调用了函数，会先算出所有的值，再输出。

写数组名而不加 index，就可以把数组传给函数:

```
nilai.int[5] = 80, 95, 70, 60, 100
suhu.float[3] = 36.5, 38.2, 37.1

def terbesar(a):
  m.int = 1
  for i in range(a.len):
    if a[i] > a[m]:
      m = i
  return a[m]

def tukar(a, i, j):
  t.int = a[i]
  a[i] = a[j]
  a[j] = t

print>>terbesar(nilai)
print>>terbesar(suhu)
tukar(nilai, 1, 5)
print>>nilai[1]
```

- 函数使用的是数组本身，而不是副本，所以 `tukar(nilai, 1, 5)` 会改变 `nilai`。`a.len` 是传入数组的元素个数。
- 只要函数体适合该类型，同一个函数可以用于不同大小和类型的数组: 上面的 `terbesar` 可以用于 `int` 和 `float`。也可以用空方括号固定类型，例如 `def tukar(a.int[], i, j):`。
- 编译器会为每个传入的数组生成专用版本的函数，所以使用 `a[i]` 与直接使用 `nilai[i]` 完全一样快。
- 在函数内创建的数组也可以传给其他函数。`return` 不能返回整个数组。可以改为让函数填写它收到的数组。

### 使用其他文件

```
// hitung.es
pajak.int = 11

def total(harga):
  return harga + harga * pajak / 100
```

```
// main.es
use>>"hitung.es"

print>>total(2000)
print>>pajak
```

输出 `2220` 和 `11`。

- `use>>"hitung.es"` 让该文件里的所有内容都能在这里使用。结果仍然是一个程序，不需要附带其他文件。`import>>` 和 `include>>` 的作用完全相同。
- 名字从使用它的文件所在的文件夹开始，所以 `use>>"lib/hitung.es"` 指的是文件夹 `lib` 里面。
- 该文件中函数之外的行，会在使用它的位置运行。被多个文件使用的文件只会在第一次时包含一次。
- 在一个文件里两次使用同一个文件是错误，不同文件里有同名函数也是错误。
- `use` 要写在函数、循环和 `if` 之外。错误信息会显示出错的文件名。

### 文件

```
skor.int = 0
if filesize("skor.txt") > 0:
  skor = int(readfile("skor.txt"))
skor += 1
writefile("skor.txt", str(skor))
print>>"dibuka "{skor}" kali"

declare.nama = str
nama = input>>"Nama kamu: "
addfile("tamu.txt", nama + char(10))
print>>readfile("tamu.txt")
```

| 函数 | 结果 |
|---|---|
| `readfile("data.txt")` | 以 `str` 返回文件的全部内容，无法读取或一段文本放不下 (超过 16000000 字节) 时为 `null` |
| `readfile("data.txt", start, size)` | 从第 `start` 个字节开始最多读取 `size` 个字节，超过文件末尾则为 `""` |
| `writefile("data.txt", data)` | 创建文件，或替换其全部内容 |
| `writefile("data.txt", data, start)` | 从第 `start` 个字节开始覆盖，其余保持不变 |
| `addfile("data.txt", data)` | 添加到文件末尾，文件不存在时会创建 |
| `filesize("data.txt")` | 字节数，文件不存在则为 -1 |
| `deletefile("data.txt")` | 删除文件 |
| `renamefile("data.txt", "new.txt")` | 重命名文件，已有同名文件会被替换 |
| `makefolder("data")` | 创建文件夹，已经存在也算成功 |

- 没有其他结果的函数在成功时返回 `true`，失败时返回 `false`。程序不会因为文件而停止。
- 名称从运行程序时所在的文件夹开始计算。`"data/skor.txt"` 位于文件夹 `data` 中，该文件夹必须已经存在。
- 内容会原样读写，所以不仅是文本，任何文件都可以使用。换行是 `char(10)`，在 Windows 上创建的文件常常使用 `char(13) + char(10)`。
- 较大的文件要分段读取:

```
p.int = 1
bagian.str = ""
while p <= filesize("besar.bin"):
  bagian = readfile("besar.bin", p, 1000000)
  p += bagian.size
```

- 在循环中多次少量读取或调用 `addfile` 仍然很快，因为文件会保持打开一小段时间 (最多 0.1 秒)。
- 不要未经检查就把别人输入的名称用作文件名。包含 `../` 的名称可以访问其他文件夹。
- 这些名称不是关键字。如果你定义了同名函数，就会使用你的函数。

### 网络

回复每条消息的 UDP 服务器:

```
server.int = udp(17091)
if server is 0:
  print>>"port 17091 sudah dipakai"

declare.pesan = str
while server isnot 0:
  pesan = recv(server)
  print>>{sender()}" : "{pesan}
  send(server, "kamu bilang " + pesan, sender())
```

基于 TCP 的小型网页服务器，打开 `http://localhost:8080` 即可查看:

```
web.int = tcp(8080)
isi.str = "halo dari EnderScript"
baris.str = char(13) + char(10)
declare.tamu = int
declare.minta = str
while web isnot 0:
  tamu = accept(web)
  minta = recv(tamu, 5000)
  if minta isnot null:
    send(tamu, "HTTP/1.1 200 OK" + baris + "Content-Length: " + str(isi.size) + baris + baris + isi)
  close(tamu)
```

| 函数 | 结果 |
|---|---|
| `udp(port)` | 打开 UDP 套接字。`udp(0)` 由系统选择端口，对客户端来说足够了 |
| `tcp(port)` | 打开 TCP 端口并等待连接 |
| `accept(socket, ms)` | 下一位访客的套接字，如果没有人来则为 0 |
| `connect("127.0.0.1:8080", ms)` | 连接 TCP 服务器，失败则为 0。省略时间时为 10000 |
| `recv(socket, ms)` | 以 `str` 返回收到的数据，没有收到则为 `null`，TCP 连接已关闭则为 `""` |
| `send(socket, data, address)` | 全部发送成功则为 `true`。地址只用于 UDP |
| `sender()` | 最后一个数据包或访客的地址，例如 `"127.0.0.1:52148"` |
| `close(socket)` | 关闭套接字 |
| `time()` | 程序启动以来的毫秒数 |
| `sleep(ms)` | 等待 |

- 套接字是 `int`，0 表示无法打开，例如端口已被占用。
- `ms` 是等待的毫秒数。省略时 `accept` 和 `recv` 会一直等到有数据，0 则完全不等待。这样一个循环就能处理多个套接字: `recv(server, 0)`、`accept(web, 0)`，然后 `sleep(1)`。
- UDP 会保持每个数据包完整。TCP 是数据流，所以一次 `recv` 可能只收到一部分内容，也可能收到连在一起的两条消息。一次 `recv` 最多返回 65535 字节。
- 地址由 IPv4 地址或 `localhost` 加上端口组成。无法解析 `example.com` 这样的名称。
- 这些名称不是关键字。如果你定义了同名函数，就会使用你的函数。

### 连接汇编

```
; tambah.asm
global tambah
section .text
tambah:
    lea eax, [rcx + rdx]
    ret
```

```
def tambah.int(a.int, b.int):
  asm>>"tambah.asm"

print>>tambah(3, 4)
```

- 只有一行 `asm>>"文件"` 的函数会运行该文件中的代码。文件中的函数必须同名。路径从程序所在的文件夹开始计算。
- `.asm` 使用 [NASM](https://www.nasm.us) 构建，因此需要先安装 NASM。`.obj` 和 `.o` 是任意编译器生成的目标文件，例如 `gcc -c`。其他扩展名 (例如 `.bin`) 会被当作原始机器码，从第一个字节开始运行。
- 每个参数都必须写类型，值的传递方式与 C 相同。上面的示例适用于 64 位 Windows (`rcx`、`rdx`、`r8`、`r9`)。64 位 Linux 使用 `rdi`、`rsi`、`rdx`、`rcx`、`r8`、`r9`，x86 使用栈，ARM64 使用 `x0` 到 `x7`。
- `int` 是 32 位，`float` 就是 C 的 `double`。`str` 会变成两个值: 地址和字节数。数组也会变成两个值: 第一个元素的地址和元素个数。
- 如果结果是 `str`，最后还会多一个值: 写入文本的地址，可容纳 65535 字节。函数返回写入的字节数。
- 最多可以传递 8 个值。文件必须是完整独立的，因此不能调用 `printf` 或其他库。
- NASM 不支持 ARM64，在那里请提供目标文件。

### 通用规则

- 每行一条语句。空行会被忽略。
- 注释以 `//` 开头，直到行尾。
- 程序从第一行运行到最后一行，不需要 `main` 函数。
- 关键字: `print show int float str bool true false null if elif else is isnot and or not for in range loops break continue input declare variable def return while`。
- `uint`、`type`、`use`、`import` 和 `include` 不是关键字，仍然可以用作名字。

### 错误信息

编译器在遇到第一个错误时停止，格式为 `file:line:col: 类别 error: 信息`。例如:

```
main.es:2:1: semantic error: variable 'a' is already declared as an int variable
```

警告不会中止构建，格式为 `file:line:col: warning: 信息`。

## 贡献

提交 PR 之前请先阅读 `CONTRIBUTOR.md`。

## 许可证

Apache License 2.0。参见 `LICENSE`。

Copyright 2026 iRELDevz

</details>
