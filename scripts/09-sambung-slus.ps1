# 09-sambung-slus.ps1
# Menimpa SLUS_217.74 di dalam DW6-ID.iso (salinan kerja) dengan versi terpatch.
# Ukuran identik, struktur ISO utuh. ISO asli tidak disentuh.
param(
  [string]$IsoPath  = ".\DW6-ID.iso",
  [string]$SlusBin  = ".\hasil-slus\SLUS_217.74_id.bin"
)
$ErrorActionPreference = 'Stop'
foreach ($p in @($IsoPath,$SlusBin)) {
  if (-not (Test-Path -LiteralPath $p)) { throw "Tidak ada: $p" }
}
$slusLen = (Get-Item -LiteralPath $SlusBin).Length

$fsIso = [System.IO.File]::OpenRead($IsoPath)
try {
  $pvd = New-Object byte[] 2048
  $fsIso.Seek(32768,[System.IO.SeekOrigin]::Begin) | Out-Null
  $fsIso.Read($pvd,0,2048) | Out-Null
  if ([System.Text.Encoding]::ASCII.GetString($pvd,1,5) -ne 'CD001') { throw "Bukan ISO9660 (CD001 tidak ditemukan)" }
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
  if ($name -eq 'SLUS_217.74;1') { $found = @{ Lba=$lba; Len=$len }; break }
  $pos += $recLen
}
if (-not $found) { throw "SLUS_217.74;1 tidak ditemukan di root ISO" }
if ($found.Len -ne $slusLen) { throw "Ukuran SLUS di ISO ($($found.Len)) != file patch ($slusLen) - ABORT" }
$isoOff = [int64]$found.Lba * 2048
Write-Host "SLUS_217.74 di ISO: LBA $($found.Lba), offset $isoOff, ukuran $($found.Len)"
Write-Host "PERINGATAN: file ISO ini akan ditimpa isinya (salinan kerja DW6-ID.iso). ISO asli aman."

$fsNew = [System.IO.File]::OpenRead($SlusBin)
$fsOut = [System.IO.File]::Open($IsoPath,[System.IO.FileMode]::Open,[System.IO.FileAccess]::ReadWrite)
try {
  $fsOut.Seek($isoOff,[System.IO.SeekOrigin]::Begin) | Out-Null
  $buf = New-Object byte[] 1048576
  $left = $slusLen
  while ($left -gt 0) {
    $n = $fsNew.Read($buf,0,[Math]::Min($buf.Length,$left))
    if ($n -le 0) { throw "SLUS patch terpotong saat dibaca" }
    $fsOut.Write($buf,0,$n); $left -= $n
  }
  $fsOut.Flush()
} finally { $fsNew.Close(); $fsOut.Close() }

$want = [System.Text.Encoding]::ASCII.GetBytes("TEKAN START")
$fsV = [System.IO.File]::OpenRead($IsoPath)
try {
  $fsV.Seek($isoOff + 0x2BCA70,[System.IO.SeekOrigin]::Begin) | Out-Null
  $got = New-Object byte[] $want.Length
  $fsV.Read($got,0,$want.Length) | Out-Null
} finally { $fsV.Close() }
for ($i=0; $i -lt $want.Length; $i++) {
  if ($got[$i] -ne $want[$i]) { throw "Verifikasi TEKAN START di ISO gagal pada byte $i" }
}
Write-Host ""
Write-Host "SELESAI. SLUS menu Indonesia sudah di dalam $IsoPath"
Write-Host "Uji lagi DW6-ID.iso di PCSX2 (layar judul harus tampil TEKAN START)."
