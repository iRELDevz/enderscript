param(
    [string]$Compiler = '',
    [string]$Arch = '',
    [string]$Filter = ''
)
$ErrorActionPreference = 'Stop'
# encoding konsol yang pakai bom bikin input tesnya ketambahan bom satu lagi
try { [Console]::InputEncoding = New-Object System.Text.UTF8Encoding $false } catch { }

if ($Compiler -eq '') {
    $diWindows = $env:OS -eq 'Windows_NT'
    if ($Arch -eq '') {
        if ($diWindows) {
            $Arch = @{ AMD64 = 'x64'; ARM64 = 'arm64'; x86 = 'x86' }[$env:PROCESSOR_ARCHITECTURE]
        } else {
            $Arch = @{ x86_64 = 'x64'; aarch64 = 'arm64'; i686 = 'x86'; i386 = 'x86' }[(& uname -m).Trim()]
        }
    }
    if ($diWindows) {
        $Compiler = Join-Path (Split-Path $PSScriptRoot -Parent) ('build\windows-' + $Arch + '\ender.exe')
    } else {
        $Compiler = Join-Path (Split-Path $PSScriptRoot -Parent) ('build/linux-' + $Arch + '/ender')
    }
}
$compiler = (Resolve-Path -LiteralPath $Compiler).Path
Set-Location $PSScriptRoot

$script:passed = 0
$script:failed = 0

function Normalize-Text([string]$Text) {
    return $Text.Replace("`r`n", "`n")
}

# -eq sama -ceq ngelewatin byte nol, jadi teksnya dibandingin apa adanya
function Test-Same([string]$A, [string]$B) {
    return [string]::Equals($A, $B)
}

function Show-Text([string]$Text) {
    if ($Text -eq '') { return '<empty>' }
    return $Text
}

function Invoke-Native([string]$Exe, [string[]]$Arguments, [string]$WorkingDirectory, [byte[]]$InputBytes = $null) {
    $quoted = @()
    foreach ($a in $Arguments) {
        if ($a -eq '' -or $a -match '\s') { $quoted += ('"' + $a + '"') } else { $quoted += $a }
    }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = ($quoted -join ' ')
    $psi.WorkingDirectory = $WorkingDirectory
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = New-Object System.Text.UTF8Encoding $false
    $psi.StandardErrorEncoding = $psi.StandardOutputEncoding
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardInput = $true
    $proc = [System.Diagnostics.Process]::Start($psi)
    # programnya bisa mati sebelum inputnya abis dibaca. itu urusan tesnya, bukan alasan buat berenti semua
    try {
        if ($InputBytes) {
            $proc.StandardInput.BaseStream.Write($InputBytes, 0, $InputBytes.Length)
            $proc.StandardInput.BaseStream.Flush()
        }
        $proc.StandardInput.Close()
    } catch { }
    $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
    $stderrTask = $proc.StandardError.ReadToEndAsync()
    $proc.WaitForExit()
    $result = [pscustomobject]@{
        ExitCode = $proc.ExitCode
        Stdout   = $stdoutTask.Result
        Stderr   = $stderrTask.Result
    }
    $proc.Dispose()
    return $result
}

function Write-Result([string]$Label, [bool]$Ok, [string[]]$Details) {
    if ($Ok) {
        $script:passed++
        Write-Output ('PASS ' + $Label)
    } else {
        $script:failed++
        Write-Output ('FAIL ' + $Label)
        foreach ($d in $Details) {
            foreach ($line in ($d -split "`n")) {
                Write-Output ('    ' + $line)
            }
        }
    }
}

function Get-Cases([string]$RelDir, [string]$Pattern) {
    $dir = Join-Path $PSScriptRoot $RelDir
    if (-not (Test-Path -LiteralPath $dir)) { return @() }
    return @(Get-ChildItem -LiteralPath $dir -Filter $Pattern -File | Sort-Object Name)
}

function Test-Selected([string]$Name) {
    if ($Filter -eq '') { return $true }
    return $Name.Contains($Filter)
}

function Read-Expect([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    return [IO.File]::ReadAllText($Path)
}

foreach ($f in Get-Cases 'check\ok' '*.es') {
    $name = $f.BaseName
    if (-not (Test-Selected $name)) { continue }
    $r = Invoke-Native $compiler @('examine', $f.Name) $f.DirectoryName
    $err = (Normalize-Text $r.Stderr).Trim()
    $ok = ($r.ExitCode -eq 0 -and $err -eq '')
    Write-Result ('check\ok\' + $name) $ok @(
        ('expected: exit 0, empty stderr'),
        ('actual: exit ' + $r.ExitCode + ', stderr: ' + (Show-Text $err))
    )
}

foreach ($f in Get-Cases 'check\err' '*.es') {
    $name = $f.BaseName
    if (-not (Test-Selected $name)) { continue }
    $label = 'check\err\' + $name
    $expectText = Read-Expect (Join-Path $f.DirectoryName ($name + '.expect'))
    $r = Invoke-Native $compiler @('examine', $f.Name) $f.DirectoryName
    if ($null -eq $expectText) {
        Write-Result $label $false @('missing ' + $name + '.expect')
        continue
    }
    $expected = $expectText.Trim()
    $actualFirst = ((Normalize-Text $r.Stderr) -split "`n")[0].Trim()
    $ok = ($r.ExitCode -eq 1 -and (Test-Same $actualFirst $expected))
    Write-Result $label $ok @(
        ('expected: exit 1, first stderr line: ' + $expected),
        ('actual: exit ' + $r.ExitCode + ', first stderr line: ' + (Show-Text $actualFirst))
    )
}

foreach ($f in Get-Cases 'check\warn' '*.es') {
    $name = $f.BaseName
    if (-not (Test-Selected $name)) { continue }
    $label = 'check\warn\' + $name
    $expectText = Read-Expect (Join-Path $f.DirectoryName ($name + '.expect'))
    $r = Invoke-Native $compiler @('examine', $f.Name) $f.DirectoryName
    if ($null -eq $expectText) {
        Write-Result $label $false @('missing ' + $name + '.expect')
        continue
    }
    $expected = (Normalize-Text $expectText).Trim()
    $actual = (Normalize-Text $r.Stderr).Trim()
    $ok = ($r.ExitCode -eq 0 -and (Test-Same $actual $expected))
    Write-Result $label $ok @(
        ('expected: exit 0, stderr:' + "`n" + (Show-Text $expected)),
        ('actual: exit ' + $r.ExitCode + ', stderr:' + "`n" + (Show-Text $actual))
    )
}

$runCases = Get-Cases 'run' '*.es'
if ($runCases.Count -gt 0) {
    $buildTests = Join-Path $PSScriptRoot 'out'
    if (-not (Test-Path -LiteralPath $buildTests)) {
        New-Item -ItemType Directory -Path $buildTests | Out-Null
    }
}
foreach ($f in $runCases) {
    $name = $f.BaseName
    if (-not (Test-Selected $name)) { continue }
    $label = 'run\' + $name
    $exe = Join-Path $PSScriptRoot ('out\' + $name + '.exe')
    $b = Invoke-Native $compiler @('examine', $f.Name) $f.DirectoryName
    if ($b.ExitCode -ne 0) {
        Write-Result $label $false @(
            ('expected: build exit 0'),
            ('actual: build exit ' + $b.ExitCode + ', stderr: ' + (Show-Text (Normalize-Text $b.Stderr).Trim()))
        )
        continue
    }
    $expectedOut = Read-Expect (Join-Path $f.DirectoryName ($name + '.out'))
    if ($null -eq $expectedOut) {
        Write-Result $label $false @('missing ' + $name + '.out')
        continue
    }
    $inPath = Join-Path $f.DirectoryName ($name + '.in')
    $inBytes = $null
    if (Test-Path -LiteralPath $inPath) { $inBytes = [System.IO.File]::ReadAllBytes($inPath) }
    $r = Invoke-Native $compiler @($f.Name) $f.DirectoryName $inBytes
    $expected = Normalize-Text $expectedOut
    $actual = Normalize-Text $r.Stdout
    $ok = ($r.ExitCode -eq 0 -and (Test-Same $actual $expected))
    Write-Result $label $ok @(
        ('expected: exit 0, stdout:' + "`n" + (Show-Text $expected)),
        ('actual: exit ' + $r.ExitCode + ', stdout:' + "`n" + (Show-Text $actual))
    )
}

foreach ($f in (Get-Cases 'fail' '*.es')) {
    $name = $f.BaseName
    if (-not (Test-Selected $name)) { continue }
    $label = 'fail\' + $name
    $expectErr = Read-Expect (Join-Path $f.DirectoryName ($name + '.err'))
    if ($null -eq $expectErr) {
        Write-Result $label $false @('missing ' + $name + '.err')
        continue
    }
    $expectOut = Read-Expect (Join-Path $f.DirectoryName ($name + '.out'))
    if ($null -eq $expectOut) { $expectOut = '' }
    $r = Invoke-Native $compiler @($f.Name) $f.DirectoryName
    $expected = (Normalize-Text $expectErr).Trim()
    $actualErr = ((Normalize-Text $r.Stderr) -split "`n")[0].Trim()
    $expectedOut = Normalize-Text $expectOut
    $actualOut = Normalize-Text $r.Stdout
    $ok = ($r.ExitCode -eq 1 -and (Test-Same $actualErr $expected) -and (Test-Same $actualOut $expectedOut))
    Write-Result $label $ok @(
        ('expected: exit 1, stderr: ' + $expected + ', stdout:' + "`n" + (Show-Text $expectedOut)),
        ('actual: exit ' + $r.ExitCode + ', stderr: ' + (Show-Text $actualErr) + ', stdout:' + "`n" + (Show-Text $actualOut))
    )
}

if (Test-Selected 'input_big') {
    $dir = Join-Path $PSScriptRoot 'out'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    $n = 90000
    [IO.File]::WriteAllText((Join-Path $dir 'input_big.es'), "first.str = input`nn.int = 0`ns.str =`nloops($n):`n  s = input`n  n = n + 1`nlast.str = input`nprint>>{first}"" ""{n}"" ""{s}"" ""{last}`n")
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append("awal`n")
    for ($i = 0; $i -lt $n; $i++) { [void]$sb.Append(('baris{0:D6}' -f $i) + ('x' * 40) + "`n") }
    [void]$sb.Append("akhir`n")
    $r = Invoke-Native $compiler @('input_big.es') $dir ([Text.Encoding]::ASCII.GetBytes($sb.ToString()))
    $expected = 'awal ' + $n + ' ' + ('baris{0:D6}' -f ($n - 1)) + ('x' * 40) + ' akhir'
    $actual = (Normalize-Text $r.Stdout).Trim()
    Write-Result 'run\input_big' ($r.ExitCode -eq 0 -and (Test-Same $actual $expected)) @(
        ('expected: exit 0, stdout: ' + $expected),
        ('actual: exit ' + $r.ExitCode + ', stdout: ' + (Show-Text $actual) + ', stderr: ' + (Normalize-Text $r.Stderr).Trim())
    )
}

# yang isinya kegedean buat ditaro di repo dibikin di sini
if (Test-Selected 'cond_max') {
    $dir = Join-Path $PSScriptRoot 'out'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    foreach ($n in 8000, 8001) {
        $isi = 'x is ' + ((1..$n) -join ' or x is ')
        [IO.File]::WriteAllText((Join-Path $dir "cond_$n.es"), "x.int = 8000`nif ${isi}:`n  print>>""ok""`n")
    }
    $r = Invoke-Native $compiler @('cond_8000.es') $dir
    $actual = (Normalize-Text $r.Stdout).Trim()
    Write-Result 'run\cond_max' ($r.ExitCode -eq 0 -and (Test-Same $actual 'ok')) @(
        ('expected: exit 0, stdout: ok'),
        ('actual: exit ' + $r.ExitCode + ', stdout: ' + (Show-Text $actual) + ', stderr: ' + (Normalize-Text $r.Stderr).Trim())
    )
    $r = Invoke-Native $compiler @('run', 'cond_8000.es') $dir
    $actual = (Normalize-Text $r.Stdout).Trim()
    Write-Result 'run\run_again' ($r.ExitCode -eq 0 -and (Test-Same $actual 'ok')) @(
        ('expected: exit 0, stdout: ok'),
        ('actual: exit ' + $r.ExitCode + ', stdout: ' + (Show-Text $actual) + ', stderr: ' + (Normalize-Text $r.Stderr).Trim())
    )
    $r = Invoke-Native $compiler @('run', 'not_built.es') $dir
    $actual = (Normalize-Text $r.Stderr).Trim()
    Write-Result 'fail\run_not_built' ($r.ExitCode -eq 1 -and $actual.Contains('is not built yet')) @(
        ('expected: exit 1, stderr: ... is not built yet ...'),
        ('actual: exit ' + $r.ExitCode + ', stderr: ' + (Show-Text $actual))
    )
    $r = Invoke-Native $compiler @('cond_8001.es') $dir
    $actual = (Normalize-Text $r.Stderr).Trim()
    Write-Result 'check\err\cond_long' ($r.ExitCode -eq 1 -and $actual.EndsWith('syntax error: condition has more than 8000 comparisons')) @(
        ('expected: exit 1, stderr: ... condition has more than 8000 comparisons'),
        ('actual: exit ' + $r.ExitCode + ', stderr: ' + (Show-Text $actual))
    )
}

if (Test-Selected 'nodes_many') {
    $dir = Join-Path $PSScriptRoot 'out'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    $isi = 'if ' + ('a or ' * 63) + "a is 3:`n  n = n + 1`n"
    [IO.File]::WriteAllText((Join-Path $dir 'nodes_many.es'), "a.int = 3`nn.int = 0`n" + ($isi * 400) + "print>>n`n")
    $r = Invoke-Native $compiler @('nodes_many.es') $dir
    $actual = (Normalize-Text $r.Stdout).Trim()
    Write-Result 'run\nodes_many' ($r.ExitCode -eq 0 -and (Test-Same $actual '400')) @(
        ('expected: exit 0, stdout: 400'),
        ('actual: exit ' + $r.ExitCode + ', stdout: ' + (Show-Text $actual) + ', stderr: ' + (Normalize-Text $r.Stderr).Trim())
    )
}

# program kecil harus tetep kecil: bagian runtime yang ga kepake ga boleh ikut
if (Test-Selected 'size_small') {
    $dir = Join-Path $PSScriptRoot 'out'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    [IO.File]::WriteAllText((Join-Path $dir 'size_small.es'), "print>>""halo""`n")
    $r = Invoke-Native $compiler @('size_small.es') $dir
    $actual = (Normalize-Text $r.Stdout).Trim()
    $file = Get-ChildItem -Path (Join-Path $dir '.ender') -Force | Where-Object { $_.BaseName -eq 'size_small' }
    $max = 4096
    if ((Invoke-Native $compiler @('--version') $dir).Stdout.Contains('ARM64')) { $max = 5632 }
    Write-Result 'run\size_small' ($r.ExitCode -eq 0 -and (Test-Same $actual 'halo') -and $file.Length -le $max) @(
        ('expected: exit 0, stdout: halo, at most ' + $max + ' bytes'),
        ('actual: exit ' + $r.ExitCode + ', stdout: ' + (Show-Text $actual) + ', ' + $file.Length + ' bytes')
    )
}

# sambungan ke assembly: berkasnya dibangun sendiri sama compiler-nya. nasm ga punya arm64, jadi di sana objectnya
# dibangun duluan di sini. terus kode mesin mentah juga
if (Test-Selected 'asm_link') {
    $dir = Join-Path $PSScriptRoot 'out'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    $src = Join-Path $PSScriptRoot 'asm'
    $version = (Invoke-Native $compiler @('--version') $dir).Stdout
    $program = [IO.File]::ReadAllText((Join-Path $src 'link.es'))
    $ready = $true
    if ($version.Contains('ARM64')) {
        $tool = @('as', 'clang') | Where-Object { Get-Command $_ -CommandType Application -ErrorAction SilentlyContinue } | Select-Object -First 1
        if ($env:OS -eq 'Windows_NT') { $tool = @('clang', 'C:\Program Files\LLVM\bin\clang.exe') | Where-Object { Get-Command $_ -CommandType Application -ErrorAction SilentlyContinue } | Select-Object -First 1 }
        $object = Join-Path $dir 'asm_link.o'
        $build = @((Join-Path $src 'link_arm64.s'), '-o', $object)
        if ($env:OS -eq 'Windows_NT') { $build = @('--target=aarch64-pc-windows-msvc', '-c') + $build }
        if ($tool) {
            $r = Invoke-Native (Get-Command $tool -CommandType Application | Select-Object -First 1).Source $build $dir
            $ready = $r.ExitCode -eq 0
            if (-not $ready) { Write-Result 'run\asm_link' $false @($r.Stderr) }
        } else {
            $ready = $false
            Write-Output 'SKIP run\asm_link: no assembler for ARM64'
        }
        $program = $program.Replace('link.asm', 'asm_link.o')
    } else {
        Copy-Item -LiteralPath (Join-Path $src 'link.asm') $dir -Force
    }
    if ($ready) {
        [IO.File]::WriteAllText((Join-Path $dir 'asm_link.es'), $program)
        $r = Invoke-Native $compiler @('asm_link.es') $dir
        $expected = Normalize-Text (Read-Expect (Join-Path $src 'link.out'))
        $actual = Normalize-Text $r.Stdout
        Write-Result 'run\asm_link' ($r.ExitCode -eq 0 -and (Test-Same $actual $expected)) @(
            ('expected: exit 0, stdout:' + "`n" + $expected),
            ('actual: exit ' + $r.ExitCode + ', stdout:' + "`n" + (Show-Text $actual) + ', stderr: ' + (Normalize-Text $r.Stderr).Trim())
        )
    }

    # a * b. x86 dari stack, sisanya dari register
    $code = @(0x89, 0xF8, 0x0F, 0xAF, 0xC6, 0xC3)
    if ($version.Contains('ARM64')) { $code = @(0x00, 0x7C, 0x01, 0x1B, 0xC0, 0x03, 0x5F, 0xD6) }
    elseif ($version.Contains('x86')) { $code = @(0x8B, 0x44, 0x24, 0x04, 0x0F, 0xAF, 0x44, 0x24, 0x08, 0xC3) }
    elseif ($env:OS -eq 'Windows_NT') { $code = @(0x89, 0xC8, 0x0F, 0xAF, 0xC2, 0xC3) }
    [IO.File]::WriteAllBytes((Join-Path $dir 'kali.bin'), [byte[]]$code)
    [IO.File]::WriteAllText((Join-Path $dir 'asm_bytes.es'), "def kali.int(a.int, b.int):`n  asm>>""kali.bin""`nprint>>kali(-6, 7)`n")
    $r = Invoke-Native $compiler @('asm_bytes.es') $dir
    $actual = (Normalize-Text $r.Stdout).Trim()
    Write-Result 'run\asm_bytes' ($r.ExitCode -eq 0 -and (Test-Same $actual '-42')) @(
        ('expected: exit 0, stdout: -42'),
        ('actual: exit ' + $r.ExitCode + ', stdout: ' + (Show-Text $actual) + ', stderr: ' + (Normalize-Text $r.Stderr).Trim())
    )

    # kesalahan yang cuma bisa muncul kalo berkasnya ada
    [IO.File]::WriteAllText((Join-Path $dir 'bukan.o'), 'ini bukan object file, cuma tulisan yang kebetulan namanya begitu. isinya ga berguna sama sekali')
    [IO.File]::WriteAllText((Join-Path $dir 'asm_bad.es'), "def f.int(a.int):`n  asm>>""bukan.o""`nprint>>f(1)`n")
    $r = Invoke-Native $compiler @('asm_bad.es') $dir
    $actual = (Normalize-Text $r.Stderr).Trim()
    Write-Result 'check\err\asm_bad' ($r.ExitCode -eq 1 -and $actual.StartsWith("asm_bad.es:2:8: asm error: 'bukan.o' is not an object file for ")) @(
        ("expected: exit 1, stderr: asm_bad.es:2:8: asm error: 'bukan.o' is not an object file for ..."),
        ('actual: exit ' + $r.ExitCode + ', stderr: ' + (Show-Text $actual))
    )
}

# loop beratnya beneran dibagi ke beberapa inti? hasilnya sama aja kalo engga, jadi dicek dari import thread-nya
# (yang milih loopnya sama di semua OS, cukup diliat di windows)
if ($env:OS -eq 'Windows_NT' -and (Test-Selected 'parallel_used')) {
    $dir = Join-Path $PSScriptRoot 'out'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'run\parallel_matrix.es') (Join-Path $dir 'parallel_used.es') -Force
    $r = Invoke-Native $compiler @('parallel_used.es') $dir
    $file = Join-Path $dir '.ender\parallel_used.exe'
    $used = (Test-Path -LiteralPath $file) -and [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($file)).Contains('CreateThread')
    Write-Result 'run\parallel_used' ($r.ExitCode -eq 0 -and $used) @(
        'expected: exit 0, the program can start threads',
        ('actual: exit ' + $r.ExitCode + ', threads: ' + $used)
    )
}

# nama file di luar codepage windows. ditulis pake kode huruf soalnya powershell 5.1 salah baca kalo langsung
if (Test-Selected 'file_name') {
    $dir = Join-Path $PSScriptRoot 'out'
    $names = [ordered]@{
        japanese = -join [char[]](0x30C6, 0x30B9, 0x30C8)
        kanji    = -join [char[]](0x8868, 0x8A08, 0x7B97, 0x30BD)
        chinese  = -join [char[]](0x6D4B, 0x8BD5)
        cyrillic = -join [char[]](0x43F, 0x440, 0x438, 0x432, 0x435, 0x442)
        latin    = 'caf' + [char]0xE9
        emoji    = [char]::ConvertFromUtf32(0x1F680) + ' roket'
    }
    foreach ($k in $names.Keys) {
        $sub = Join-Path $dir $names[$k]
        if (-not (Test-Path -LiteralPath $sub)) { New-Item -ItemType Directory -Path $sub | Out-Null }
        $path = Join-Path $sub ($names[$k] + '.es')
        [IO.File]::WriteAllText($path, "print>>""ok""`n")
        $gone = 'x' + $names[$k] + '.es'
        $got = @()
        foreach ($cmd in @(@($path), @('run', $path), @('examine', $path), @($gone))) {
            $r = Invoke-Native $compiler $cmd $dir
            $got += ($r.ExitCode.ToString() + ' ' + ($r.Stdout + $r.Stderr).Trim())
        }
        $expected = @('0 ok', '0 ok', ('0 ok ' + $path), ("1 error: cannot read '" + $gone + "'")) -join "`n"
        Write-Result ('run\file_name_' + $k) (Test-Same ($got -join "`n") $expected) @(
            ('expected:' + "`n" + $expected),
            ('actual:' + "`n" + ($got -join "`n"))
        )
    }
}

# teks di luar ascii di konsol windows yang codepage-nya bukan utf-8. output yang di-redirect ga lewat jalur ini,
# jadi programnya dijalanin di konsol baru (ga keliatan) terus isi layarnya dibaca balik
if ($env:OS -eq 'Windows_NT' -and (Test-Selected 'console_text')) {
    $dir = Join-Path $PSScriptRoot 'out'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    $text = 'caf' + [char]0xE9 + ' ' + (-join [char[]](0x43F, 0x440, 0x438, 0x432, 0x435, 0x442)) + ' ' + [char]0x3A9
    [IO.File]::WriteAllText((Join-Path $dir 'console_text.es'), "print>>""$text""`n")
    $screen = Join-Path $dir 'console_text.txt'
    if (Test-Path -LiteralPath $screen) { Remove-Item -LiteralPath $screen }
    $inner = {
        param($Compiler, $Screen)
        chcp.com 437 > $null
        Clear-Host
        & $Compiler 'console_text.es'
        $ui = $Host.UI.RawUI
        $area = New-Object System.Management.Automation.Host.Rectangle 0, 0, 39, 2
        $rows = $ui.GetBufferContents($area)
        $lines = foreach ($y in 0..2) { (-join (0..39 | ForEach-Object { $rows[$y, $_].Character })).Trim() }
        [IO.File]::WriteAllText($Screen, ($lines -join "`n").Trim())
    }
    $command = "& {$inner} '" + $compiler.Replace("'", "''") + "' '" + $screen.Replace("'", "''") + "'"
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = (Get-Process -Id $PID).Path
    $psi.Arguments = '-NoProfile -NonInteractive -EncodedCommand ' + [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
    $psi.WorkingDirectory = $dir
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $proc = [System.Diagnostics.Process]::Start($psi)
    if (-not $proc.WaitForExit(60000)) { $proc.Kill() }
    $actual = Read-Expect $screen
    Write-Result 'run\console_text' ((Test-Same $actual $text)) @(
        ('expected on screen: ' + $text),
        ('actual: ' + $actual)
    )
}

Write-Output ($script:passed.ToString() + ' passed, ' + $script:failed.ToString() + ' failed')
if ($script:failed -gt 0) { exit 1 }
exit 0
