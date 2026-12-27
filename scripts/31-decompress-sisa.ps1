# 31-decompress-sisa.ps1 (sisa entry untuk label PREPARATION dll)
# Dekompresi entry LZP2 dari LINKDATA.BIN ke hasil-19\entry_NNNN_dec.bin + laporan TIM2/kata-kunci.
# Algoritma port dari DW5Tools lzp2Extract.py (synch12).
param(
  [string]$BinPath = ".\hasil-03\LINKDATA.BIN",
  [string]$IdxPath = ".\hasil-03\LINKDATA.IDX",
  [string]$OutDir  = ".\hasil-19",
  [int[]]$Entries = @(1439,1440,1442,1443,1446,1448,1449)
)
$ErrorActionPreference = 'Stop'
foreach ($p in @($BinPath,$IdxPath)) { if (-not (Test-Path -LiteralPath $p)) { throw "Tidak ada: $p" } }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$idx = [System.IO.File]::ReadAllBytes($IdxPath)
if ([System.Text.Encoding]::ASCII.GetString($idx,0,4) -ne 'SM4L') { throw "LINKDATA.IDX tidak valid" }
$latin1 = [System.Text.Encoding]::GetEncoding(28591)
$magic = [byte[]](0x4C,0x5A,0x50,0x32,0xAE,0x47,0x81,0x3F)
$kw = 'title|logo|menu|musou|select|brief|front|fe_|_fe|mark|staff|credit|opening'
$report = New-Object System.Collections.Generic.List[string]
$fs = [System.IO.File]::OpenRead($BinPath)
try {
  foreach ($num in $Entries) {
    $off = 16 + $num*16
    $start = [int64][BitConverter]::ToUInt32($idx,$off) * 2048
    $flen  = [BitConverter]::ToUInt32($idx,$off+8)
    $data = New-Object byte[] $flen
    $fs.Seek($start,[System.IO.SeekOrigin]::Begin) | Out-Null
    $read = 0
    while ($read -lt $flen) { $n = $fs.Read($data,$read,$flen-$read); if ($n -le 0) { break }; $read += $n }
    $ok = $true
    for ($j=0; $j -lt 8; $j++) { if ($data[$j] -ne $magic[$j]) { $ok = $false; break } }
    if (-not $ok) { Write-Host "Entry$num bukan LZP2, dilewati"; continue }
    $expected = [BitConverter]::ToUInt32($data,8)
    $length = [BitConverter]::ToUInt32($data,12)
    $buffer = New-Object System.Collections.Generic.List[byte]
    $iterator = 0x10; $gap = 0
    while (($length + 0x10) -gt $iterator) {
      if ($gap -eq 0) {
        $flag = $data[$iterator] -band 0xC0
        if ($flag -eq 0) { $gap = [int]$data[$iterator] } else { $gap = 0 }
        if ($gap -gt 0) { $iterator++ }
      }
      for ($i=0; $i -lt $gap; $i++) { $buffer.Add($data[$iterator]); $iterator++ }
      $gap = 0
      if ($data[$iterator] -band 0x80) {
        $cur = $data[$iterator]
        $flag = 3
        if ($cur -band 8) { $flag++ }
        if ($cur -band 0x10) { $flag += 2 }
        if ($cur -band 0x20) { $flag += 4 }
        if ($cur -band 0x40) { $flag += 8 }
        $iterator++
        $boff = [int]$data[$iterator] + ((($cur -band 7)) -shl 8) + 1
        if ($boff -eq 1) {
          $b = $buffer[$buffer.Count-1]
          for ($i=0; $i -lt $flag; $i++) { $buffer.Add($b) }
        } else {
          for ($i=0; $i -lt $flag; $i++) { $buffer.Add($buffer[$buffer.Count-$boff]) }
        }
      } elseif ($data[$iterator] -band 0x40) {
        $iterator++
        $temp = [int]$data[$iterator-1] -band 0x3F
        $amount = [int]$data[$iterator] + 3 + ($temp -shl 8)
        $iterator++
        $val = $data[$iterator]
        for ($i=0; $i -lt ($amount+1); $i++) { $buffer.Add($val) }
      } else {
        $gap = [int]$data[$iterator]
      }
      $iterator++
    }
    $ename = "entry_{0:D4}" -f $num
    [System.IO.File]::WriteAllBytes((Join-Path $OutDir ($ename + "_dec.bin")), $buffer.ToArray())
    $text = $latin1.GetString($buffer.ToArray())
    $timCount = 0; $timFirst = @(); $pos = 0
    while ($true) {
      $f = $text.IndexOf('TIM2',$pos,[System.StringComparison]::Ordinal)
      if ($f -lt 0) { break }
      $timCount++
      if ($timFirst.Count -lt 10) { $timFirst += $f }
      $pos = $f + 1
    }
    $keys = [regex]::Matches($text, '[\x20-\x7E]{4,}') | ForEach-Object { $_.Value } | Where-Object { $_ -match $kw } | Select-Object -Unique -First 15
    $report.Add("=== ${ename} decomp $($buffer.Count) (expected $expected) TIM2count $timCount first: $($timFirst -join ', ')")
    foreach ($k in $keys) { $report.Add("  STR: $k") }
    Write-Host "${ename}: decomp $($buffer.Count) (exp $expected) TIM2 $timCount kata-kunci $($keys.Count)"
  }
} finally { $fs.Close() }
$report | Set-Content -LiteralPath (Join-Path $OutDir "laporan.txt") -Encoding utf8
Write-Host ""
Write-Host "SELESAI. Laporan: $(Join-Path $OutDir 'laporan.txt')"
