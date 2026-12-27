# 13-sambung-entry.ps1
# Menimpa entry (parameter -EntryNum)  di dalam LINKDATA.BIN (di DW6-ID.iso salinan kerja) dengan versi terpatch.
# Ukuran identik (FieldC), struktur ISO utuh. ISO asli tidak disentuh.
param(
  [string]$IsoPath   = ".\DW6-ID.iso",
  [string]$IdxPath   = ".\hasil-03\LINKDATA.IDX",
  [string]$EntryBin = ".\hasil-batch\entry_1459_id.bin",
  [int]$EntryNum = 1459
)
$ErrorActionPreference = 'Stop'
foreach ($p in @($IsoPath,$IdxPath,$EntryBin)) {
  if (-not (Test-Path -LiteralPath $p)) { throw "Tidak ada: $p" }
}
$idx = [System.IO.File]::ReadAllBytes($IdxPath)
if ([System.Text.Encoding]::ASCII.GetString($idx,0,4) -ne 'SM4L') { throw "LINKDATA.IDX tidak valid" }
$eoff = 16 + $EntryNum*16
$estart = [uint64][BitConverter]::ToUInt32($idx,$eoff) * 2048
$efield = [BitConverter]::ToUInt32($idx,$eoff+8)
$elen = (Get-Item -LiteralPath $EntryBin).Length
if ($elen -ne $efield) { throw "Ukuran entry$EntryNum patch ($elen) != FieldC ($efield) - ABORT" }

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
$absOff = [int64]$found.Lba * 2048 + [int64]$estart
Write-Host "Entry$EntryNum di ISO: offset $absOff (FieldC $efield)"
Write-Host "PERINGATAN: DW6-ID.iso (salinan kerja) akan ditimpa pada entry $EntryNum. ISO asli aman."

$fsNew = [System.IO.File]::OpenRead($EntryBin)
$fsOut = [System.IO.File]::Open($IsoPath,[System.IO.FileMode]::Open,[System.IO.FileAccess]::ReadWrite)
try {
  $fsOut.Seek($absOff,[System.IO.SeekOrigin]::Begin) | Out-Null
  $buf = New-Object byte[] 1048576
  $left = $elen
  while ($left -gt 0) {
    $n = $fsNew.Read($buf,0,[Math]::Min($buf.Length,$left))
    if ($n -le 0) { throw "Entry patch terpotong" }
    $fsOut.Write($buf,0,$n); $left -= $n
  }
  $fsOut.Flush()
} finally { $fsNew.Close(); $fsOut.Close() }

# Verifikasi generik: seluruh isi entry di ISO harus sama persis dengan file patch
$fsSrc = [System.IO.File]::OpenRead($EntryBin)
$fsV = [System.IO.File]::OpenRead($IsoPath)
try {
  $fsV.Seek($absOff,[System.IO.SeekOrigin]::Begin) | Out-Null
  $bSrc = New-Object byte[] 1048576
  $bIso = New-Object byte[] 1048576
  [int64]$leftV = $elen
  while ($leftV -gt 0) {
    $nV = [int][Math]::Min(1048576,$leftV)
    $r1 = $fsSrc.Read($bSrc,0,$nV); $r2 = $fsV.Read($bIso,0,$nV)
    if ($r1 -ne $nV -or $r2 -ne $nV) { throw "Verifikasi: baca terpotong" }
    for ($i=0; $i -lt $nV; $i++) { if ($bSrc[$i] -ne $bIso[$i]) { throw "Verifikasi gagal (sisa $leftV byte)" } }
    $leftV -= $nV
  }
} finally { $fsSrc.Close(); $fsV.Close() }
Write-Host ""
Write-Host "SELESAI. Entry$EntryNum sudah terverifikasi di dalam $IsoPath"
