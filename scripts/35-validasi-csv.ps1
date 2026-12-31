# 35-validasi-csv.ps1
# Validasi CSV terjemahan SEBELUM dipakai oleh 14/14b-patch-massal.ps1.
# Memeriksa aturan yang sama dengan patcher + aturan token wajib, supaya tidak ada
# baris yang dilewati diam-diam (silent skip) saat penambalan.
#
# Pakai:
#   .\scripts\35-validasi-csv.ps1 -TranslationCsv .\translations\master-id-validated.csv
#   .\scripts\35-validasi-csv.ps1 -TranslationCsv .\translations\entry35-batch1-id.csv -TampilkanDetail 20
#
# Keluar dengan kode 1 bila ada pelanggaran (pelanggaran = pasti dilewati patcher).
param(
  [Parameter(Mandatory=$true)][string]$TranslationCsv,
  [int]$TampilkanDetail = 10
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $TranslationCsv)) { throw "Tidak ada: $TranslationCsv" }

$rows = @(Import-Csv -LiteralPath $TranslationCsv -Encoding utf8)
if ($rows.Count -eq 0) { throw "CSV kosong: $TranslationCsv" }

$latin1 = [System.Text.Encoding]::GetEncoding(28591)
$masalah = @{}
$contoh  = New-Object System.Collections.Generic.List[string]
$perEntry = @{}

function Catat([string]$jenis, [string]$info) {
  if ($masalah.ContainsKey($jenis)) { $masalah[$jenis] = $masalah[$jenis] + 1 } else { $masalah[$jenis] = 1 }
  if ($contoh.Count -lt $TampilkanDetail) { $contoh.Add("[$jenis] $info") }
}

foreach ($row in $rows) {
  $entry = [string]$row.Entry
  $orig  = [string]$row.Original
  $tr    = [string]$row.Translation
  $origTrim = $orig.TrimEnd()
  $label = "$entry sec=$($row.Section) idx=$($row.Index) off=$($row.OffsetHex)"

  if (-not $perEntry.ContainsKey($entry)) { $perEntry[$entry] = 0 }
  $perEntry[$entry] = $perEntry[$entry] + 1

  if ([string]::IsNullOrWhiteSpace($tr)) { Catat 'terjemahan-kosong' "$label : ''"; continue }
  if ($tr -match '[^\x00-\x7F]')        { Catat 'bukan-ascii' "$label : $tr" }
  if ($tr.Length -gt $origTrim.Length)  { Catat 'lebih-panjang-dari-asli' "$label : $($tr.Length) > $($origTrim.Length)" }

  # token wajib: <ESC>xx, %s/%d, R tunggal, tag @NNNN di akhir
  $escO = ([regex]::Matches($orig, '<ESC>[A-Z0-9]{1,2}') | ForEach-Object { $_.Value }) -join '|'
  $escT = ([regex]::Matches($tr,   '<ESC>[A-Z0-9]{1,2}') | ForEach-Object { $_.Value }) -join '|'
  if ($escO -ne $escT) { Catat 'token-ESC-berbeda' "$label : '$escO' -> '$escT'" }

  $pctO = ([regex]::Matches($orig, '%[sd]') | ForEach-Object { $_.Value }) -join '|'
  $pctT = ([regex]::Matches($tr,   '%[sd]') | ForEach-Object { $_.Value }) -join '|'
  if ($pctO -ne $pctT) { Catat 'token-persen-berbeda' "$label : '$pctO' -> '$pctT'" }

  $tagO = ''
  $mO = [regex]::Match($orig, '(@\d{3,})\s*$'); if ($mO.Success) { $tagO = $mO.Groups[1].Value }
  $tagT = ''
  $mT = [regex]::Match($tr, '(@\d{3,})\s*$');   if ($mT.Success) { $tagT = $mT.Groups[1].Value }
  if ($tagO -ne $tagT) { Catat 'tag-@NNNN-berbeda' "$label : '$tagO' -> '$tagT'" }

  if ($orig -match '(?<![A-Za-z0-9])R(?![A-Za-z0-9])' -and -not ($tr -match '(?<![A-Za-z0-9])R(?![A-Za-z0-9])')) {
    Catat 'token-R-hilang' "$label : $tr"
  }
}

$total = $rows.Count
$pelanggaran = 0
foreach ($k in $masalah.Keys) { $pelanggaran = $pelanggaran + $masalah[$k] }

Write-Host ""
Write-Host "== VALIDASI $TranslationCsv =="
Write-Host ("baris: {0}" -f $total)
Write-Host ("per entry: " + (($perEntry.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ', '))
Write-Host ""
if ($pelanggaran -eq 0) {
  Write-Host "OK - tidak ada pelanggaran. Semua baris akan ditambal oleh 14/14b." -ForegroundColor Green
  exit 0
}
Write-Host ("PELANGGARAN: {0}" -f $pelanggaran) -ForegroundColor Red
foreach ($k in ($masalah.Keys | Sort-Object)) { Write-Host ("  {0} = {1}" -f $k, $masalah[$k]) -ForegroundColor Yellow }
if ($contoh.Count -gt 0) {
  Write-Host ""
  Write-Host "contoh (maks $TampilkanDetail):"
  foreach ($c in $contoh) { Write-Host "  $c" }
}
Write-Host ""
Write-Host "Perbaiki dulu baris di atas, atau patcher akan melewatinya tanpa pesan." -ForegroundColor Yellow
exit 1
