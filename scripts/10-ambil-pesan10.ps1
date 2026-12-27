# 10-ambil-pesan10.ps1
# Memindai entry_0010.bin: run byte boleh berisi ASCII printable + ESC (0x1B),
# berakhiran 0x00. Token ESC ditampilkan sebagai <ESC> agar aman di file teks.
param(
  [string]$EntryBin = ".\hasil-04\entri\entry_0010.bin",
  [string]$OutDir   = ".\hasil-11"
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $EntryBin)) { throw "Tidak ada: $EntryBin" }
$b = [System.IO.File]::ReadAllBytes($EntryBin)
if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir | Out-Null }

# Header: u32 count lalu pasangan (offset,size) per section (hanya untuk label)
$secs = @()
if ($b.Length -ge 4) {
  $n = [BitConverter]::ToUInt32($b,0)
  if ($n -ge 1 -and $n -le 64 -and $b.Length -ge 4 + $n*8) {
    for ($i=0; $i -lt $n; $i++) {
      $secs += @{ Off=[BitConverter]::ToUInt32($b,4+$i*8); Size=[BitConverter]::ToUInt32($b,8+$i*8) }
    }
  }
}
function Get-Sec([uint32]$off) {
  for ($i=0; $i -lt $secs.Count; $i++) {
    if ($off -ge $secs[$i].Off -and $off -lt $secs[$i].Off + $secs[$i].Size) { return $i }
  }
  return -1
}

$lines = New-Object System.Collections.Generic.List[string]
$count = 0
$i = 0
while ($i -lt $b.Length) {
  $c = $b[$i]
  if ($c -eq 27 -or ($c -ge 32 -and $c -le 126)) {
    $start = $i
    while ($i -lt $b.Length) {
      $d = $b[$i]
      if ($d -eq 27 -or ($d -ge 32 -and $d -le 126)) { $i++ } else { break }
    }
    $len = $i - $start
    if ($len -ge 4 -and $i -lt $b.Length -and $b[$i] -eq 0) {
      $raw = [System.Text.Encoding]::ASCII.GetString($b,$start,$len)
      $disp = $raw.Replace(([char]27).ToString(),'<ESC>')
      $lines.Add(("0x{0:X}`t{1}`t{2}`t{3}" -f $start,(Get-Sec $start),$len,$disp))
      $count++
    }
  } else { $i++ }
}
$outPath = Join-Path $OutDir "pesan-entri10.txt"
[System.IO.File]::WriteAllLines($outPath, $lines, (New-Object System.Text.UTF8Encoding($false)))
$lines | Select-Object -First 5 | ForEach-Object { Write-Host $_ }
Write-Host ""
Write-Host "SELESAI. $count run -> $outPath"
