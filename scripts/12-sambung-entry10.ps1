# 12-sambung-entry10.ps1
# Menimpa entry 10 di dalam LINKDATA.BIN (di DW6-ID.iso salinan kerja) dengan versi terpatch.
# Ukuran identik (FieldC), struktur ISO utuh. ISO asli tidak disentuh.
param(
  [string]$IsoPath   = ".\DW6-ID.iso",
  [string]$IdxPath   = ".\hasil-03\LINKDATA.IDX",
  [string]$Entry10Bin = ".\hasil-batch\entry_0010_id.bin"
)
$ErrorActionPreference = 'Stop'
foreach ($p in @($IsoPath,$IdxPath,$Entry10Bin)) {
  if (-not (Test-Path -LiteralPath $p)) { throw "Tidak ada: $p" }
}
$idx = [System.IO.File]::ReadAllBytes($IdxPath)
if ([System.Text.Encoding]::ASCII.GetString($idx,0,4) -ne 'SM4L') { throw "LINKDATA.IDX tidak valid" }
$e10off = 16 + 10*16
$e10start = [uint64][BitConverter]::ToUInt32($idx,$e10off) * 2048
$e10field = [BitConverter]::ToUInt32($idx,$e10off+8)
$e10len = (Get-Item -LiteralPath $Entry10Bin).Length
if ($e10len -ne $e10field) { throw "Ukuran entry10 patch ($e10len) != FieldC ($e10field) - ABORT" }

$fsIso = [System.IO.File]::OpenRead($IsoPath)
try {
  $pvd = New-Object byte[] 2048
  $fsIso.Seek(32768,[System.IO.SeekOrigin]::Begin) | Out-Null
  $fsIso.Read($pvd,0,2048) | Out-Null
  if ([System.Text.Encoding]::ASCII.GetString($pvd,1,5) -ne 'CD001') { throw "Bukan ISO9660" }
  $rootLba = [BitConverter]::ToUInt32($pvd,156+2)
  $rootLen = [BitConverter]::ToUInt32($pvd,156+10)
  $root = New-Object byte[] $rootLen
  $fsIso.Seek([int64]$rootLba*2048,[System.IO.SeekOrigin]::Begin) | Out-Null
  $fsIso.Read($root,0,$rootLen) | Out-Null
} finally { $fsIso.Close() }
$pos = 0; $found = $null
while ($pos -lt $root.Length) {
  $recLen = [int]$root[$pos]
  if ($recLen -eq 0) { break }
  $lba  = [BitConverter]::ToUInt32($root,$pos+2)
  $len  = [BitConverter]::ToUInt32($root,$pos+10)
  $nlen = [int]$root[$pos+32]
  $name = [System.Text.Encoding]::ASCII.GetString($root,$pos+33,$nlen)
  if ($name -eq 'LINKDATA.BIN;1') { $found = @{ Lba=$lba; Len=$len }; break }
  $pos += $recLen
}
if (-not $found) { throw "LINKDATA.BIN;1 tidak ditemukan di root ISO" }
$absOff = [int64]$found.Lba * 2048 + [int64]$e10start
Write-Host "Entry10 di ISO: offset $absOff (FieldC $e10field)"
Write-Host "PERINGATAN: DW6-ID.iso (salinan kerja) akan ditimpa pada entry 10. ISO asli aman."

$fsNew = [System.IO.File]::OpenRead($Entry10Bin)
$fsOut = [System.IO.File]::Open($IsoPath,[System.IO.FileMode]::Open,[System.IO.FileAccess]::ReadWrite)
try {
  $fsOut.Seek($absOff,[System.IO.SeekOrigin]::Begin) | Out-Null
  $buf = New-Object byte[] 1048576
  $left = $e10len
  while ($left -gt 0) {
    $n = $fsNew.Read($buf,0,[Math]::Min($buf.Length,$left))
    if ($n -le 0) { throw "Entry10 patch terpotong" }
    $fsOut.Write($buf,0,$n); $left -= $n
  }
  $fsOut.Flush()
} finally { $fsNew.Close(); $fsOut.Close() }

$want = [System.Text.Encoding]::ASCII.GetBytes("telah ditangkap oleh")
$fsV = [System.IO.File]::OpenRead($IsoPath)
try {
  $fsV.Seek($absOff + 0x10C + 10,[System.IO.SeekOrigin]::Begin) | Out-Null
  $got = New-Object byte[] $want.Length
  $fsV.Read($got,0,$want.Length) | Out-Null
} finally { $fsV.Close() }
for ($i=0; $i -lt $want.Length; $i++) {
  if ($got[$i] -ne $want[$i]) { throw "Verifikasi gagal pada byte $i" }
}
Write-Host ""
Write-Host "SELESAI. Entry10 (pesan battle batch1) sudah di dalam $IsoPath"
