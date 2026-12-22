param(
    [ValidateSet('', 'x64', 'x86', 'arm64')]
    [string]$Arch = '',
    [ValidateSet('', 'windows', 'linux')]
    [string]$Os = ''
)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

# default: os sama cpu mesin yang lagi jalan. target lain juga bisa dari mana aja, cukup nasm
$diWindows = $env:OS -eq 'Windows_NT'
if ($Os -eq '') { if ($diWindows) { $Os = 'windows' } else { $Os = 'linux' } }
if ($Arch -eq '') {
    if ($diWindows) { $Arch = @{ AMD64 = 'x64'; ARM64 = 'arm64'; x86 = 'x86' }[$env:PROCESSOR_ARCHITECTURE] }
    else { $Arch = @{ x86_64 = 'x64'; aarch64 = 'arm64'; i686 = 'x86'; i386 = 'x86' }[(& uname -m).Trim()] }
}

$out = Join-Path 'build' ($Os + '-' + $Arch)
New-Item -ItemType Directory -Force -Path $out | Out-Null
$exe = Join-Path $out 'ender.exe'
if ($Os -eq 'linux') { $exe = Join-Path $out 'ender' }

function Stop-Build {
    Write-Output ('nasm failed (exit ' + $LASTEXITCODE + ')')
    exit 1
}

$opsi = @('-w-label-redef-late', '-I', 'src/', ('-DCPU_' + $Arch.ToUpper()), ('-DOS_' + $Os.ToUpper()))
$src = Join-Path 'src' 'ender.asm'
if ($Arch -eq 'x86') {
    # makronya x86 berat, dibuka sekali aja biar nasm ga ngulang tiap putaran (10x lebih cepat)
    $satu = Join-Path $out 'ender.i'
    & nasm -E @opsi -o $satu $src
    if ($LASTEXITCODE -ne 0) { Stop-Build }
    & nasm -f bin -w-label-redef-late -o $exe $satu
    if ($LASTEXITCODE -ne 0) { Stop-Build }
    Remove-Item -LiteralPath $satu
} else {
    & nasm -f bin @opsi -o $exe $src
    if ($LASTEXITCODE -ne 0) { Stop-Build }
}
if (-not $diWindows) { & chmod +x $exe }

Write-Output ('built ' + $exe)
exit 0
