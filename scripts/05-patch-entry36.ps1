#Requires -Version 5.1
# Langkah 05 - Terapkan terjemahan entry36-id.csv ke salinan entry_0036.bin (IN-PLACE per slot).
# File sumber tidak diubah. Output: hasil-05\entry_0036_id.bin + laporan-patch.txt
# Baris yang terjemahannya lebih panjang dari slot asli DILEWATI dan dicatat (untuk rebuild pool nanti).

param(
    [string]$EntryBin = "",
    [string]$TranslationCsv = ""
)

$ErrorActionPreference = 'Stop'
$baseDir = if ($PSScriptRoot) { Split-Path -Parent $PSScriptRoot } else { (Get-Location).Path }
if (-not $EntryBin) { $EntryBin = Join-Path $baseDir "hasil-04\entri\entry_0036.bin" }
if (-not $TranslationCsv) { $TranslationCsv = Join-Path $baseDir "entry36-id.csv" }
if (-not (Test-Path -LiteralPath $EntryBin)) { throw "Tidak ada: $EntryBin" }
if (-not (Test-Path -LiteralPath $TranslationCsv)) { throw "Tidak ada: $TranslationCsv" }

$outDir = Join-Path $baseDir "hasil-05"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$outBin = Join-Path $outDir "entry_0036_id.bin"

$latin1 = [System.Text.Encoding]::GetEncoding(28591)
$bytes = [System.IO.File]::ReadAllBytes($EntryBin)
$rows = @(Import-Csv -LiteralPath $TranslationCsv -Encoding utf8)

$patched = 0
$skipped = New-Object System.Collections.Generic.List[string]

foreach ($row in $rows) {
    $label = "sec$($row.Section) idx$($row.Index)"
    $offset = [Convert]::ToInt32($row.OffsetHex, 16)
    if ($offset -lt 0 -or $offset -ge $bytes.Length) {
        $skipped.Add("$label DILEWATI: offset di luar file ($($row.OffsetHex))")
        continue
    }

    $end = $offset
    while ($end -lt $bytes.Length -and $bytes[$end] -ne 0) { $end++ }
    $actual = $latin1.GetString($bytes, $offset, $end - $offset)
    if ($actual.TrimEnd() -cne $row.Original.TrimEnd()) {
        $skipped.Add("$label DILEWATI: teks asli di file tidak cocok dengan CSV")
        continue
    }

    $translation = $row.Translation
    if ($translation -match '[^\x00-\x7F]') {
        $skipped.Add("$label DILEWATI: terjemahan mengandung karakter non-ASCII")
        continue
    }
    $idBytes = [System.Text.Encoding]::ASCII.GetBytes($translation)
    $origLen = $end - $offset
    if ($idBytes.Length -gt $origLen) {
        $skipped.Add("$label DILEWATI: terjemahan $($idBytes.Length) byte > slot asli $origLen byte")
        continue
    }

    for ($i = 0; $i -lt $idBytes.Length; $i++) { $bytes[$offset + $i] = $idBytes[$i] }
    for ($i = $offset + $idBytes.Length; $i -le $end; $i++) { $bytes[$i] = 0 }
    $patched++
}

[System.IO.File]::WriteAllBytes($outBin, $bytes)

$report = New-Object System.Collections.Generic.List[string]
$report.Add("Sumber (tidak diubah): $EntryBin")
$report.Add("CSV: $TranslationCsv")
$report.Add("Output: $outBin")
$report.Add("Berhasil ditambal: $patched")
$report.Add("Dilewati: $($skipped.Count)")
foreach ($s in $skipped) { $report.Add($s) }
$reportFile = Join-Path $outDir "laporan-patch.txt"
$report | Out-File -LiteralPath $reportFile -Encoding utf8

Write-Host ""
Write-Host "SELESAI. Ditambal: $patched, dilewati: $($skipped.Count)"
Write-Host "Output: $outBin"
Write-Host "Laporan: $reportFile"
