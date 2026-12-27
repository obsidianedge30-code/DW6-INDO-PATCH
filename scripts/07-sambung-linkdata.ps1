# 07-sambung-linkdata.ps1
# Menyambung entry 35 & 36 hasil patch ke salinan LINKDATA.BIN.
# Ukuran entry TIDAK berubah (patch in-place per slot), jadi LINKDATA.IDX tetap valid.
# ISO asli tidak disentuh; output berupa LINKDATA.BIN baru di hasil-07\.
param(
  [string]$LinkdataBin = ".\hasil-03\LINKDATA.BIN",
  [string]$IdxPath     = ".\hasil-03\LINKDATA.IDX",
  [string]$Entry35Bin  = ".\hasil-batch\entry_0035_id10.bin",
  [string]$Entry36Bin  = ".\hasil-05\entry_0036_id.bin",
  [string]$OutputBin   = ".\hasil-07\LINKDATA.BIN"
)
$ErrorActionPreference = 'Stop'

foreach ($p in @($LinkdataBin,$IdxPath,$Entry35Bin,$Entry36Bin)) {
  if (-not (Test-Path -LiteralPath $p)) { throw "Tidak ada: $p" }
}

# --- Baca IDX (SM4L: header 16 byte + entri 16 byte) ---
$idx = [System.IO.File]::ReadAllBytes($IdxPath)
if ($idx.Length -lt 16 -or [System.Text.Encoding]::ASCII.GetString($idx,0,4) -ne 'SM4L') {
  throw "LINKDATA.IDX tidak valid (magic SM4L tidak ditemukan)"
}
$count = [BitConverter]::ToUInt32($idx,4)
function Get-IdcEntry([int]$i) {
  $o = 16 + $i*16
  return @{
    StartSector = [BitConverter]::ToUInt32($idx,$o)
    SectorCount = [BitConverter]::ToUInt32($idx,$o+4)
    FieldC      = [BitConverter]::ToUInt32($idx,$o+8)
  }
}
$e35 = Get-IdcEntry 35
$e36 = Get-IdcEntry 36
Write-Host "Entry 35: startByte=$([uint64]$e35.StartSector*2048) FieldC=$($e35.FieldC)"
Write-Host "Entry 36: startByte=$([uint64]$e36.StartSector*2048) FieldC=$($e36.FieldC)"

# --- Verifikasi bin patch: ukuran sama + string Indonesia ada di offsetnya ---
function Test-Spot([string]$path,[uint32]$expectSize,[uint64]$off,[string]$text) {
  $b = [System.IO.File]::ReadAllBytes($path)
  if ($b.Length -ne $expectSize) { throw "$path : ukuran $($b.Length) != FieldC $expectSize" }
  $want = [System.Text.Encoding]::ASCII.GetBytes($text)
  if ($off + $want.Length -gt $b.Length) { throw "$path : offset spot di luar file" }
  for ($i=0; $i -lt $want.Length; $i++) {
    if ($b[$off+$i] -ne $want[$i]) { throw "$path : string verifikasi tidak ditemukan di offset $off - file patch mungkin salah/belum lengkap" }
  }
  return $b
}
$b35 = Test-Spot $Entry35Bin $e35.FieldC 0x45E8 "Sebagai keturunan Confucius"
$b36 = Test-Spot $Entry36Bin $e36.FieldC 0x308  "Lihat! Itu Guru Besar Zhang Jiao sendiri!"
Write-Host "Verifikasi bin patch OK."

# --- Salin LINKDATA.BIN lalu sambung (tulis tepat FieldC byte di StartByte) ---
$outDir = Split-Path -Parent $OutputBin
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) { New-Item -ItemType Directory -Path $outDir | Out-Null }
$srcLen = (Get-Item -LiteralPath $LinkdataBin).Length
Copy-Item -LiteralPath $LinkdataBin -Destination $OutputBin -Force
$fs = [System.IO.File]::Open($OutputBin, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite)
try {
  $fs.Seek([int64]([uint64]$e35.StartSector*2048), [System.IO.SeekOrigin]::Begin) | Out-Null
  $fs.Write($b35,0,$b35.Length)
  $fs.Seek([int64]([uint64]$e36.StartSector*2048), [System.IO.SeekOrigin]::Begin) | Out-Null
  $fs.Write($b36,0,$b36.Length)
  $fs.Flush()
} finally { $fs.Close() }

# --- Verifikasi hasil: ukuran sama + spot string terbaca dari LINKDATA baru ---
if ((Get-Item -LiteralPath $OutputBin).Length -ne $srcLen) { throw "Ukuran LINKDATA baru berubah!" }
function Test-At([uint64]$absOff,[string]$text) {
  $b = [System.IO.File]::ReadAllBytes($OutputBin)
  $want = [System.Text.Encoding]::ASCII.GetBytes($text)
  for ($i=0; $i -lt $want.Length; $i++) {
    if ($b[$absOff+$i] -ne $want[$i]) { throw "Verifikasi hasil gagal di offset $absOff" }
  }
}
Test-At ([uint64]$e35.StartSector*2048 + 0x45E8) "Sebagai keturunan Confucius"
Test-At ([uint64]$e36.StartSector*2048 + 0x308)  "Lihat! Itu Guru Besar Zhang Jiao sendiri!"

Write-Host ""
Write-Host "SELESAI. LINKDATA.BIN baru: $OutputBin ($srcLen byte)"
Write-Host "LINKDATA.IDX tidak berubah (ukuran entry tetap), jadi cukup ganti LINKDATA.BIN di ISO salinan."
