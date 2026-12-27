# 16-ekstrak-kandidat.ps1
# Ekstrak entry kandidat gambar dari LINKDATA.BIN (via IDX) + laporan TIM2 & nama file berkunci.
param(
  [string]$BinPath = ".\hasil-03\LINKDATA.BIN",
  [string]$IdxPath = ".\hasil-03\LINKDATA.IDX",
  [string]$OutDir  = ".\hasil-16"
)
$ErrorActionPreference = 'Stop'
foreach ($p in @($BinPath,$IdxPath)) { if (-not (Test-Path -LiteralPath $p)) { throw "Tidak ada: $p" } }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$idx = [System.IO.File]::ReadAllBytes($IdxPath)
if ([System.Text.Encoding]::ASCII.GetString($idx,0,4) -ne 'SM4L') { throw "LINKDATA.IDX tidak valid" }
$latin1 = [System.Text.Encoding]::GetEncoding(28591)
$cands = @(19,20,21,22,25,26,30,1010,1015,1023,1024,1025,1030,1437,1440,1442,1449,1458)
$kw = 'title|logo|menu|musou|select|brief|front|fe_|_fe|mark|watermark|staff|credit|opening'
$report = New-Object System.Collections.Generic.List[string]
$fs = [System.IO.File]::OpenRead($BinPath)
try {
  foreach ($num in $cands) {
    $off = 16 + $num*16
    $start = [int64][BitConverter]::ToUInt32($idx,$off) * 2048
    $flen  = [BitConverter]::ToUInt32($idx,$off+8)
    $data = New-Object byte[] $flen
    $fs.Seek($start,[System.IO.SeekOrigin]::Begin) | Out-Null
    $read = 0
    while ($read -lt $flen) { $n = $fs.Read($data,$read,$flen-$read); if ($n -le 0) { break }; $read += $n }
    $ename = "entry_{0:D4}" -f $num
    [System.IO.File]::WriteAllBytes((Join-Path $OutDir ($ename + ".bin")), $data)
    $text = $latin1.GetString($data)
    $tim = @(); $pos = 0
    while ($tim.Count -lt 10) {
      $f = $text.IndexOf('TIM2',$pos,[System.StringComparison]::Ordinal)
      if ($f -lt 0) { break }
      $tim += $f; $pos = $f + 1
    }
    $keys = [regex]::Matches($text, '[\x20-\x7E]{4,}') | ForEach-Object { $_.Value } | Where-Object { $_ -match $kw } | Select-Object -Unique -First 25
    $report.Add("=== $ename (FieldC $flen) TIM2: $($tim -join ', ')")
    foreach ($k in $keys) { $report.Add("  STR: $k") }
    Write-Host "${ename}: FieldC $flen, TIM2 pertama: $($tim[0]), kata-kunci: $($keys.Count)"
  }
} finally { $fs.Close() }
$report | Set-Content -LiteralPath (Join-Path $OutDir "laporan-kandidat.txt") -Encoding utf8
Write-Host ""
Write-Host "SELESAI. File di $OutDir ; laporan: laporan-kandidat.txt"
