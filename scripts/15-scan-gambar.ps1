# 15-scan-gambar.ps1
# Pindai LINKDATA.BIN (hasil-03) mencari signature tekstur PS2 'TIM2' dan teks 'MUSOU',
# lalu petakan offset ke nomor entry (dari IDX) dan hitung per entry.
param(
  [string]$BinPath = ".\hasil-03\LINKDATA.BIN",
  [string]$IdxPath = ".\hasil-03\LINKDATA.IDX",
  [string]$OutDir  = ".\hasil-15"
)
$ErrorActionPreference = 'Stop'
foreach ($p in @($BinPath,$IdxPath)) { if (-not (Test-Path -LiteralPath $p)) { throw "Tidak ada: $p" } }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$idx = [System.IO.File]::ReadAllBytes($IdxPath)
if ([System.Text.Encoding]::ASCII.GetString($idx,0,4) -ne 'SM4L') { throw "LINKDATA.IDX tidak valid" }
$count = [BitConverter]::ToUInt32($idx,4)
$starts = New-Object System.Collections.Generic.List[long]
$fields = New-Object System.Collections.Generic.List[long]
for ($i=0; $i -lt $count; $i++) {
  $off = 16 + $i*16
  $starts.Add([long][BitConverter]::ToUInt32($idx,$off) * 2048)
  $fields.Add([long][BitConverter]::ToUInt32($idx,$off+8))
}
function Find-Entry([long]$pos) {
  $lo = 0; $hi = $starts.Count - 1; $ans = -1
  while ($lo -le $hi) {
    $mid = [int](($lo+$hi)/2)
    if ($starts[$mid] -le $pos) { $ans = $mid; $lo = $mid + 1 } else { $hi = $mid - 1 }
  }
  return $ans
}

Write-Host "Membaca $BinPath ..."
$latin1 = [System.Text.Encoding]::GetEncoding(28591)
$text = $latin1.GetString([System.IO.File]::ReadAllBytes($BinPath))
$report = New-Object System.Collections.Generic.List[string]
foreach ($pat in @('TIM2','MUSOU')) {
  $hits = @{}; $total = 0; $pos = 0
  while ($true) {
    $f = $text.IndexOf($pat, $pos, [System.StringComparison]::Ordinal)
    if ($f -lt 0) { break }
    $total++
    $e = Find-Entry $f
    if ($hits.ContainsKey($e)) { $hits[$e]++ } else { $hits[$e] = 1 }
    if ($total -eq 1) { $report.Add("$pat pertama: offset $f entry $e") }
    $pos = $f + 1
    if ($total -ge 200000) { break }
  }
  $report.Add("=== Pattern $pat : total $total hits ===")
  $sorted = $hits.GetEnumerator() | Sort-Object -Property Value -Descending | Select-Object -First 40
  foreach ($h in $sorted) {
    $n = [int]$h.Key
    $report.Add("entry $n : $($h.Value) hits (start $($starts[$n]), FieldC $($fields[$n]))")
  }
  $report.Add("")
}
$outFile = Join-Path $OutDir "scan-gambar.txt"
$report | Set-Content -LiteralPath $outFile -Encoding utf8
$report | Select-Object -First 50 | ForEach-Object { Write-Host $_ }
Write-Host ""
Write-Host "SELESAI. Laporan lengkap: $outFile"
