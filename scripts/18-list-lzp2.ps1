# 18-list-lzp2.ps1
# Daftar entry LINKDATA berheader LZP2 (magic 4C5A5032AE47813F): index, ukuran dekompresi (@8), kompresi (@12), FieldC.
param(
  [string]$BinPath = ".\hasil-03\LINKDATA.BIN",
  [string]$IdxPath = ".\hasil-03\LINKDATA.IDX",
  [string]$OutDir  = ".\hasil-18"
)
$ErrorActionPreference = 'Stop'
foreach ($p in @($BinPath,$IdxPath)) { if (-not (Test-Path -LiteralPath $p)) { throw "Tidak ada: $p" } }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$idx = [System.IO.File]::ReadAllBytes($IdxPath)
if ([System.Text.Encoding]::ASCII.GetString($idx,0,4) -ne 'SM4L') { throw "LINKDATA.IDX tidak valid" }
$count = [BitConverter]::ToUInt32($idx,4)
$magic = [byte[]](0x4C,0x5A,0x50,0x32,0xAE,0x47,0x81,0x3F)
$lines = New-Object System.Collections.Generic.List[string]
$fs = [System.IO.File]::OpenRead($BinPath)
try {
  for ($i=0; $i -lt $count; $i++) {
    $off = 16 + $i*16
    $start = [int64][BitConverter]::ToUInt32($idx,$off) * 2048
    $flen  = [BitConverter]::ToUInt32($idx,$off+8)
    if ($flen -lt 16) { continue }
    $head = New-Object byte[] 16
    $fs.Seek($start,[System.IO.SeekOrigin]::Begin) | Out-Null
    if ($fs.Read($head,0,16) -ne 16) { continue }
    $ok = $true
    for ($j=0; $j -lt 8; $j++) { if ($head[$j] -ne $magic[$j]) { $ok = $false; break } }
    if ($ok) {
      $decomp = [BitConverter]::ToUInt32($head,8)
      $comp   = [BitConverter]::ToUInt32($head,12)
      $lines.Add("entry $i : decomp $decomp comp $comp FieldC $flen")
      Write-Host "entry $i : decomp $decomp comp $comp FieldC $flen"
    }
  }
} finally { $fs.Close() }
$lines | Set-Content -LiteralPath (Join-Path $OutDir "list-lzp2.txt") -Encoding utf8
Write-Host ""
Write-Host "SELESAI. Total: $($lines.Count) entry. File: $(Join-Path $OutDir 'list-lzp2.txt')"
