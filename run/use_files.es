// using other files: use, import and include are all the same
// 他のファイルの利用: use、import、include はどれも同じ
// berkas lain dipake: use, import, sama include itu sama aja
use>>"use/../use//./satu.es"
print>>"mulai"
print>>tambah(3, 4)
print>>versi
import>>'use/dua.es'  // udah kebawa satu.es, ga dimuat dua kali
include>>"use/kosong.es"
print>>kali(3, 4)
versi = 2
print>>ambil(versi)
use.int = 1
import.int = 2
include.int = 3
print>>use + import + include
print>>balik(5)
