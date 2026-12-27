#Requires -Version 5.1
# Langkah 02 - Ekstrak HANYA file kecil dari ISO. ISO asli tidak diubah.
# TIDAK mengambil LINKDATA.BIN / LINKMOV*.BIN / LINKBGM.BIN / LINKVOI.BIN (ratusan MB - GB).
# Hasil: hasil-02\hasil-02.zip (sekitar 3,4 MB) untuk diunggah ke chat.

param(
    [string]$IsoPath = "D:\PROJECT-TRANSLATE\Dynasty Warriors 6 (USA).iso"
)

$ErrorActionPreference = 'Stop'

$candidates = @(
    "$env:ProgramFiles\7-Zip\7z.exe",
    "${env:ProgramFiles(x86)}\7-Zip\7z.exe",
    "$env:LOCALAPPDATA\Programs\7-Zip\7z.exe"
)
$sevenZip = $candidates | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
if (-not $sevenZip) {
    $cmd = Get-Command 7z.exe -ErrorAction SilentlyContinue
    if ($cmd) { $sevenZip = $cmd.Source }
}
if (-not $sevenZip) { throw "7z.exe tidak ditemukan. Pasang 7-Zip dulu dari https://www.7-zip.org" }
if (-not (Test-Path -LiteralPath $IsoPath)) { throw "ISO tidak ditemukan: $IsoPath" }

$baseDir = if ($PSScriptRoot) { Split-Path -Parent $PSScriptRoot } else { (Get-Location).Path }
$outDir = Join-Path $baseDir "hasil-02"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

# File kecil: executable utama, semua indeks arsip, dan overlay. Total ~3,4 MB.
$files = @(
    "SYSTEM.CNF",
    "SLUS_217.74",
    "LINKDATA.IDX",
    "LINKSE.IDX",
    "LINKBGM.IDX",
    "LINKVOI.IDX",
    "LINKMOV0.IDX",
    "LINKMOV1.IDX",
    "OVL_00.BIN",
    "OVL_01.BIN"
)

# 'e' = flat extract ke folder tujuan, tanpa mengubah ISO sumber.
& $sevenZip e -o"$outDir" -- $IsoPath @files
if ($LASTEXITCODE -ne 0) { throw "Ekstraksi gagal (exit code $LASTEXITCODE)." }

$zip = Join-Path $outDir "hasil-02.zip"
if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
$payload = $files | ForEach-Object { Join-Path $outDir $_ }
& $sevenZip a -tzip -- $zip @payload | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Pembuatan ZIP gagal (exit code $LASTEXITCODE)." }

Write-Host ""
Write-Host "SELESAI. Unggah file ini ke chat:"
Write-Host "  $zip"
