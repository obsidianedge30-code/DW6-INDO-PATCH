# 08-masuk-iso.ps1
# Menyalin ISO asli ke DW6-ID.iso, lalu menimpa isi LINKDATA.BIN di dalam salinan
# pada extent ISO9660-nya (ukuran identik, struktur ISO tidak berubah).
# ISO asli TIDAK disentuh.
param(
  [string]$IsoPath      = "",
  [string]$NewLinkdata  = ".\hasil-07\LINKDATA.BIN",
  [string]$OrigLinkdata = ".\hasil-03\LINKDATA.BIN",
  [string]$IdxPath      = ".\hasil-03\LINKDATA.IDX",
  [string]$OutputIso    = ".\DW6-ID.iso"
)
$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $NewLinkdata)) { throw "Tidak ada: $NewLinkdata" }
if (-not $IsoPath) {
  $cands = @(Get-ChildItem -File -Filter *.iso | Where-Object { $_.Name -ne 'DW6-ID.iso' })
  if ($cands.Count -ne 1) {
    throw "Isi -IsoPath secara eksplisit. ISO ditemukan: $($cands.Name -join ', ')"
  }
  $IsoPath = $cands[0].FullName
}
if (-not (Test-Path -LiteralPath $IsoPath)) { throw "Tidak ada: $IsoPath" }
if (Test-Path -LiteralPath $OutputIso) { throw "Output sudah ada: $OutputIso (hapus dulu bila ingin ulang)" }
$newLen = (Get-Item -LiteralPath $NewLinkdata).Length

# --- Parse ISO9660: PVD di sektor 16, cari LINKDATA.BIN;1 di root directory ---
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
  if ($name -eq 'LINKDATA.BIN;1') { $found = @{ Lba=$lba; Len=$len }; break }
  $pos += $recLen
}
if (-not $found) { throw "LINKDATA.BIN;1 tidak ditemukan di root ISO" }
if ($found.Len -ne $newLen) { throw "Ukuran LINKDATA.BIN di ISO ($($found.Len)) != file baru ($newLen) - ABORT" }
$isoOff = [int64]$found.Lba * 2048
Write-Host "LINKDATA.BIN di ISO: LBA $($found.Lba), offset $isoOff, ukuran $($found.Len)"

# --- Salin ISO (asli tidak disentuh) ---
Write-Host "Menyalin ISO ke $OutputIso ..."
Copy-Item -LiteralPath $IsoPath -Destination $OutputIso

# --- Timpa LINKDATA.BIN di salinan ---
$fsNew = [System.IO.File]::OpenRead($NewLinkdata)
$fsOut = [System.IO.File]::Open($OutputIso,[System.IO.FileMode]::Open,[System.IO.FileAccess]::ReadWrite)
try {
  $fsOut.Seek($isoOff,[System.IO.SeekOrigin]::Begin) | Out-Null
  $buf = New-Object byte[] 1048576
  $left = $newLen
  while ($left -gt 0) {
    $n = $fsNew.Read($buf,0,[Math]::Min($buf.Length,$left))
    if ($n -le 0) { throw "LINKDATA baru terpotong saat dibaca" }
    $fsOut.Write($buf,0,$n); $left -= $n
  }
  $fsOut.Flush()
} finally { $fsNew.Close(); $fsOut.Close() }

# --- Verifikasi: string Indonesia dari entry 35 terbaca dari dalam ISO ---
$idx = [System.IO.File]::ReadAllBytes($IdxPath)
$e35start = [uint64][BitConverter]::ToUInt32($idx,16+35*16) * 2048
$want = [System.Text.Encoding]::ASCII.GetBytes("Sebagai keturunan Confucius")
$fsV = [System.IO.File]::OpenRead($OutputIso)
try {
  $fsV.Seek($isoOff + [int64]$e35start + 0x45E8,[System.IO.SeekOrigin]::Begin) | Out-Null
  $got = New-Object byte[] $want.Length
  $fsV.Read($got,0,$want.Length) | Out-Null
} finally { $fsV.Close() }
for ($i=0; $i -lt $want.Length; $i++) {
  if ($got[$i] -ne $want[$i]) { throw "Verifikasi di ISO gagal pada byte $i" }
}
Write-Host ""
Write-Host "SELESAI. ISO hasil: $OutputIso"
Write-Host "ISO asli ($IsoPath) tidak diubah. Uji DW6-ID.iso di PCSX2."
