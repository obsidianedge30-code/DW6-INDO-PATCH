#Requires -Version 5.1
# Langkah 06 - Patcher umum IN-PLACE per slot untuk satu slice entri + satu CSV terjemahan.
# File sumber tidak diubah. Output: -OutputBin (default hasil-batch\<nama>_id.bin) + laporan-patch.txt
# Pakai: -EntryBin <slice.bin> -TranslationCsv <file.csv> [-OutputBin <path>]
# Baris yang terjemahannya lebih panjang dari slot asli DILEWATI dan dicatat (untuk rebuild pool nanti).

param(
    [string]$EntryBin = "",
    [string]$TranslationCsv = "",
    [string]$OutputBin = ""
)

$ErrorActionPreference = 'Stop'
$baseDir = if ($PSScriptRoot) { Split-Path -Parent $PSScriptRoot } else { (Get-Location).Path }
if (-not $EntryBin) { throw "Wajib pass -EntryBin <path slice entri .bin>" }
if (-not $TranslationCsv) { $TranslationCsv = Join-Path $baseDir "entry36-id.csv" }
if (-not (Test-Path -LiteralPath $EntryBin)) { throw "Tidak ada: $EntryBin" }
if (-not (Test-Path -LiteralPath $TranslationCsv)) { throw "Tidak ada: $TranslationCsv" }

if (-not $OutputBin) {
    $stem = [System.IO.Path]::GetFileNameWithoutExtension($EntryBin)
    $OutputBin = Join-Path $baseDir ("hasil-batch\" + $stem + "_id.bin")
}
$outDir = Split-Path -Parent $OutputBin
if ($outDir) { New-Item -ItemType Directory -Force -Path $outDir | Out-Null }
$outBin = $OutputBin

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

    $origTrim = $row.Original.TrimEnd()
    $origBytes = $latin1.GetBytes($origTrim)
    if ($offset + $origBytes.Length -gt $bytes.Length) {
        $skipped.Add("$label DILEWATI: offset di luar file ($($row.OffsetHex))")
        continue
    }
    $actual = $latin1.GetString($bytes, $offset, $origBytes.Length)
    if ($actual -cne $origTrim) {
        $skipped.Add("$label DILEWATI: awalan teks asli tidak cocok dengan CSV")
        continue
    }

    $translation = $row.Translation
    if ($translation -match '[^\x00-\x7F]') {
        $skipped.Add("$label DILEWATI: terjemahan mengandung karakter non-ASCII")
        continue
    }
    $idBytes = [System.Text.Encoding]::ASCII.GetBytes($translation)
    if ($idBytes.Length -gt $origBytes.Length) {
        $skipped.Add("$label DILEWATI: terjemahan $($idBytes.Length) byte > panjang asli $($origBytes.Length) byte")
        continue
    }

    for ($i = 0; $i -lt $idBytes.Length; $i++) { $bytes[$offset + $i] = $idBytes[$i] }
    for ($i = $offset + $idBytes.Length; $i -lt $offset + $origBytes.Length; $i++) { $bytes[$i] = 32 }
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
