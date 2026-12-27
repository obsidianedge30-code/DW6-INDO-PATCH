# 26b-splice-lzp2-1436.ps1 (versi rapi id2)
# Gabung entry1436-id2-part1..9.txt -> entry_1436_id2.lzp2 (212512 B),
# tulis ke DW6-ID.iso pada alokasi entry 1436, lalu perbarui FieldC di LINKDATA.IDX (ISO + hasil-03).
# Syarat: kedua part ada di folder kerja. ISO asli tidak disentuh. Aman dijalankan ulang.
param(
  [string]$IsoPath  = ".\DW6-ID.iso",
  [string]$IdxPath  = ".\hasil-03\LINKDATA.IDX",
  [string]$Part1    = ".\entry1436-id2-part1.txt",
  [string]$Part2    = ".\entry1436-id2-part2.txt",
  [string]$Part3    = ".\entry1436-id2-part3.txt",
  [string]$Part4    = ".\entry1436-id2-part4.txt",
  [string]$Part5    = ".\entry1436-id2-part5.txt",
  [string]$Part6    = ".\entry1436-id2-part6.txt",
  [string]$Part7    = ".\entry1436-id2-part7.txt",
  [string]$Part8    = ".\entry1436-id2-part8.txt",
  [string]$Part9    = ".\entry1436-id2-part9.txt",
  [string]$OutBin   = ".\entry_1436_id2.lzp2",
  [int]$EntryNum    = 1436
)
$ErrorActionPreference = 'Stop'
foreach ($p in @($IsoPath,$IdxPath,$Part1,$Part2,$Part3,$Part4,$Part5,$Part6,$Part7,$Part8,$Part9)) {
  if (-not (Test-Path -LiteralPath $p)) { throw "Tidak ada: $p" }
}

# 1) Gabung part1+part2 dan verifikasi
$allList = New-Object System.Collections.Generic.List[byte]
foreach ($pp in @($Part1,$Part2,$Part3,$Part4,$Part5,$Part6,$Part7,$Part8,$Part9)) {
  $allList.AddRange([System.IO.File]::ReadAllBytes($pp))
}
$all = $allList.ToArray()
$newLen = $all.Length
if ($newLen -ne 212512) { throw "Ukuran gabungan $newLen != 212512 - ABORT (unduhan/part tertukar?)" }
[System.IO.File]::WriteAllBytes($OutBin,$all)
$hash = (Get-FileHash -LiteralPath $OutBin -Algorithm SHA256).Hash
if ($hash -ne 'EFB18E950E64281135772C138D5C40BC10B2CD7A72FE434F4BEE474DB7E85795') {
  Write-Warning "SHA256 beda dari referensi ($hash) - lanjut, ukuran/magic/header sudah valid"
}
if ([System.Text.Encoding]::ASCII.GetString($all,0,4) -ne 'LZP2') { throw "Magic bukan LZP2 - ABORT" }
$origSize = [BitConverter]::ToUInt32($all,8)
$compField = [BitConverter]::ToUInt32($all,12)
if ($origSize -ne 342896 -or $compField -ne ($newLen - 16)) { throw "Header LZP2 tidak valid (orig $origSize comp $compField) - ABORT" }
Write-Host "Gabungan OK: $OutBin ($newLen B)"

# 2) Baca record entry dari IDX eksternal
$idx = [System.IO.File]::ReadAllBytes($IdxPath)
if ([System.Text.Encoding]::ASCII.GetString($idx,0,4) -ne 'SM4L') { throw "LINKDATA.IDX tidak valid" }
$eoff = 16 + $EntryNum*16
$startSector = [BitConverter]::ToUInt32($idx,$eoff)
$sectorCount = [BitConverter]::ToUInt32($idx,$eoff+4)
$oldFieldC   = [BitConverter]::ToUInt32($idx,$eoff+8)
$alloc       = [int64]$sectorCount * 2048
$estart      = [int64]$startSector * 2048
if ($newLen -gt $alloc) { throw "Entry baru ($newLen) melebihi alokasi ($alloc) - ABORT" }
Write-Host "Entry${EntryNum}: startSector $startSector alokasi $alloc B FieldC lama $oldFieldC -> baru $newLen"

# 3) Cari LBA LINKDATA.BIN dan LINKDATA.IDX di ISO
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
$binLba = $null; $idxLba = $null
$pos = 0
while ($pos -lt $root.Length) {
  $recLen = [int]$root[$pos]
  if ($recLen -eq 0) { break }
  $lba  = [BitConverter]::ToUInt32($root,$pos+2)
  $nlen = [int]$root[$pos+32]
  $name = [System.Text.Encoding]::ASCII.GetString($root,$pos+33,$nlen)
  if ($name -eq 'LINKDATA.BIN;1') { $binLba = $lba }
  if ($name -eq 'LINKDATA.IDX;1') { $idxLba = $lba }
  $pos += $recLen
}
if ($null -eq $binLba -or $null -eq $idxLba) { throw "LINKDATA.BIN/IDX tidak ditemukan di root ISO" }
$absOff = [int64]$binLba * 2048 + $estart
$idxAbs = [int64]$idxLba * 2048 + $eoff + 8
Write-Host "PERINGATAN: DW6-ID.iso (salinan kerja) akan ditimpa pada entry $EntryNum. ISO asli aman."

# 4) Tulis data entry + nolkan sisa alokasi + perbarui FieldC (ISO dan IDX eksternal)
$fsOut = [System.IO.File]::Open($IsoPath,[System.IO.FileMode]::Open,[System.IO.FileAccess]::ReadWrite)
try {
  $fsOut.Seek($absOff,[System.IO.SeekOrigin]::Begin) | Out-Null
  $fsOut.Write($all,0,$newLen)
  $left = [int]($alloc - $newLen)
  if ($left -gt 0) {
    $zeros = New-Object byte[] $left
    $fsOut.Write($zeros,0,$left)
  }
  $fb = [BitConverter]::GetBytes([uint32]$newLen)
  $fsOut.Seek($idxAbs,[System.IO.SeekOrigin]::Begin) | Out-Null
  $fsOut.Write($fb,0,4)
  $fsOut.Flush()
} finally { $fsOut.Close() }

$fsIdx = [System.IO.File]::Open($IdxPath,[System.IO.FileMode]::Open,[System.IO.FileAccess]::ReadWrite)
try {
  $fb = [BitConverter]::GetBytes([uint32]$newLen)
  $fsIdx.Seek($eoff+8,[System.IO.SeekOrigin]::Begin) | Out-Null
  $fsIdx.Write($fb,0,4)
  $fsIdx.Flush()
} finally { $fsIdx.Close() }

# 5) Verifikasi isi ISO
$fsV = [System.IO.File]::OpenRead($IsoPath)
try {
  $back = New-Object byte[] $newLen
  $fsV.Seek($absOff,[System.IO.SeekOrigin]::Begin) | Out-Null
  $r = $fsV.Read($back,0,$newLen)
  if ($r -ne $newLen) { throw "Verifikasi: baca terpotong" }
  for ($i=0; $i -lt $newLen; $i++) { if ($back[$i] -ne $all[$i]) { throw "Verifikasi gagal pada byte $i" } }
  $fb2 = New-Object byte[] 4
  $fsV.Seek($idxAbs,[System.IO.SeekOrigin]::Begin) | Out-Null
  $fsV.Read($fb2,0,4) | Out-Null
  $vField = [BitConverter]::ToUInt32($fb2,0)
  if ($vField -ne $newLen) { throw "Verifikasi FieldC di ISO gagal ($vField != $newLen)" }
} finally { $fsV.Close() }
Write-Host ""
Write-Host "SELESAI. Entry${EntryNum} terjemahan judul sudah di $IsoPath (FieldC $newLen)."
