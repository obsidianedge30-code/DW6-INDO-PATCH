# 14b-patch-massal.ps1 (lanjut dari hasil-batch *_id.bin bila ada)
# Patch banyak entry LINKDATA sekaligus dari 1 CSV gabungan (kolom Entry), lalu sambung ke DW6-ID.iso.
# Tiap entry dibaca dari hasil-04\entri\entry_NNNN.bin, hasil ditulis ke hasil-batch\entry_NNNN_id.bin.
param(
  [Parameter(Mandatory=$true)][string]$TranslationCsv,
  [string]$IsoPath   = ".\DW6-ID.iso",
  [string]$IdxPath   = ".\hasil-03\LINKDATA.IDX",
  [string]$EntriesDir = ".\hasil-04\entri",
  [string]$WorkDir   = ".\hasil-batch"
)
$ErrorActionPreference = 'Stop'
foreach ($p in @($IsoPath,$IdxPath,$TranslationCsv)) {
  if (-not (Test-Path -LiteralPath $p)) { throw "Tidak ada: $p" }
}
if (-not (Test-Path -LiteralPath $EntriesDir)) { throw "Tidak ada folder: $EntriesDir" }
New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null

$latin1 = [System.Text.Encoding]::GetEncoding(28591)
$idx = [System.IO.File]::ReadAllBytes($IdxPath)
if ([System.Text.Encoding]::ASCII.GetString($idx,0,4) -ne 'SM4L') { throw "LINKDATA.IDX tidak valid" }

# Cari LBA LINKDATA.BIN;1 dari PVD root ISO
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
$pos = 0; $linkLba = $null
while ($pos -lt $root.Length) {
  $recLen = [int]$root[$pos]
  if ($recLen -eq 0) { break }
  $lba  = [BitConverter]::ToUInt32($root,$pos+2)
  $nlen = [int]$root[$pos+32]
  $name = [System.Text.Encoding]::ASCII.GetString($root,$pos+33,$nlen)
  if ($name -eq 'LINKDATA.BIN;1') { $linkLba = $lba; break }
  $pos += $recLen
}
if ($null -eq $linkLba) { throw "LINKDATA.BIN;1 tidak ditemukan di root ISO" }

$rows = @(Import-Csv -LiteralPath $TranslationCsv -Encoding utf8)
$groups = $rows | Group-Object { [int]$_.Entry }
$fsOut = [System.IO.File]::Open($IsoPath,[System.IO.FileMode]::Open,[System.IO.FileAccess]::ReadWrite)
try {
  foreach ($g in $groups) {
    $num = [int]$g.Name
    $ename = "entry_{0:D4}" -f $num
    $binPath = Join-Path $EntriesDir ($ename + ".bin")
    $workPath = Join-Path $WorkDir ($ename + "_id.bin")
    if (Test-Path -LiteralPath $workPath) { $binPath = $workPath }
    if (-not (Test-Path -LiteralPath $binPath)) { throw "Tidak ada: $binPath" }
    $eoff = 16 + $num*16
    $estart = [uint64][BitConverter]::ToUInt32($idx,$eoff) * 2048
    $efield = [BitConverter]::ToUInt32($idx,$eoff+8)
    $bytes = [System.IO.File]::ReadAllBytes($binPath)
    if ($bytes.Length -ne $efield) { throw "Ukuran $ename ($($bytes.Length)) != FieldC ($efield) - ABORT" }
    $patched = 0; $skipped = 0
    $alasanSkip = @{}
    foreach ($row in $g.Group) {
      $offset = [Convert]::ToInt32($row.OffsetHex, 16)
      if ($offset -lt 0 -or $offset -ge $bytes.Length) { $skipped++; $alasanSkip['offset-di-luar-bin'] = 1 + $alasanSkip['offset-di-luar-bin']; continue }
      if ([string]::IsNullOrWhiteSpace($row.Translation)) { $skipped++; $alasanSkip['terjemahan-kosong'] = 1 + $alasanSkip['terjemahan-kosong']; continue }
      $origTrim = $row.Original.TrimEnd()
      $origBytes = $latin1.GetBytes($origTrim)
      if ($offset + $origBytes.Length -gt $bytes.Length) { $skipped++; $alasanSkip['lewati-akhir-bin'] = 1 + $alasanSkip['lewati-akhir-bin']; continue }
      $actual = $latin1.GetString($bytes, $offset, $origBytes.Length)
      if ($actual -cne $origTrim) { $skipped++; $alasanSkip['teks-asli-tidak-cocok'] = 1 + $alasanSkip['teks-asli-tidak-cocok']; continue }
      if ($row.Translation -match '[^\x00-\x7F]') { $skipped++; $alasanSkip['bukan-ascii'] = 1 + $alasanSkip['bukan-ascii']; continue }
      $idBytes = [System.Text.Encoding]::ASCII.GetBytes($row.Translation)
      if ($idBytes.Length -gt $origBytes.Length) { $skipped++; $alasanSkip['lebih-panjang-dari-asli'] = 1 + $alasanSkip['lebih-panjang-dari-asli']; continue }
      for ($i = 0; $i -lt $idBytes.Length; $i++) { $bytes[$offset + $i] = $idBytes[$i] }
      for ($i = $offset + $idBytes.Length; $i -lt $offset + $origBytes.Length; $i++) { $bytes[$i] = 32 }
      $patched++
    }
    $outBin = Join-Path $WorkDir ($ename + "_id.bin")
    [System.IO.File]::WriteAllBytes($outBin, $bytes)
    $absOff = [int64]$linkLba * 2048 + [int64]$estart
    $fsOut.Seek($absOff,[System.IO.SeekOrigin]::Begin) | Out-Null
    $fsOut.Write($bytes,0,$bytes.Length)
    $rincian = if ($alasanSkip.Count -gt 0) { ($alasanSkip.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ', ' } else { '-' }
    Write-Host "Entry$num ($ename): Ditambal $patched, dilewati $skipped  -> $outBin (sudah masuk ISO)"
    if ($skipped -gt 0) { Write-Host "  alasan lewati: $rincian" -ForegroundColor Yellow }
  }
  $fsOut.Flush()
} finally { $fsOut.Close() }
Write-Host ""
Write-Host "SELESAI massal. Semua entry di CSV sudah terpatch dan masuk $IsoPath"
