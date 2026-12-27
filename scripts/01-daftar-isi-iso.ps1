#Requires -Version 5.1
# Langkah 01 - Hanya MEMBACA daftar isi ISO. Tidak mengekstrak, tidak mengubah ISO.
# Kebutuhan: 7-Zip terpasang. Jalankan dari folder skrip ini di PowerShell.

param(
    [string]$IsoPath
)

$ErrorActionPreference = 'Stop'

# 1) Cari 7z.exe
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
if (-not $sevenZip) {
    throw "7z.exe tidak ditemukan. Pasang 7-Zip dulu dari https://www.7-zip.org lalu jalankan lagi."
}

# 2) Minta path ISO bila belum diberikan
if (-not $IsoPath) {
    $IsoPath = Read-Host "Path lengkap file ISO (seret file ke jendela ini, lalu Enter)"
    $IsoPath = $IsoPath.Trim().Trim('"')
}
if (-not (Test-Path -LiteralPath $IsoPath)) {
    throw "ISO tidak ditemukan: $IsoPath"
}

# 3) Folder hasil di samping skrip (atau folder kerja bila skrip dijalankan dari download)
$baseDir = if ($PSScriptRoot) { Split-Path -Parent $PSScriptRoot } else { (Get-Location).Path }
$outDir = Join-Path $baseDir "hasil-01"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

# 4) Daftar lengkap versi detail 7-Zip
$fullList = Join-Path $outDir "daftar-lengkap.txt"
& $sevenZip l -slt -- $IsoPath | Out-File -LiteralPath $fullList -Encoding utf8
if ($LASTEXITCODE -ne 0) { throw "7-Zip gagal membaca ISO (exit code $LASTEXITCODE)." }

# 5) Ringkas jadi CSV: Path, Size. Sekaligus tandai file yang kemungkinan perlu diterjemahkan/diperiksa.
$wantedExt = @('.txt','.srt','.sub','.idx','.xml','.csv','.json','.bin','.dat','.pac','.pak','.arc','.lz4',
               '.tm2','.png','.tga','.jpg','.jpeg','.bmp','.gif','.dds','.mdx','.tmd','.db','.str','.pss','.wav','.adx') -join ','

$items = New-Object System.Collections.Generic.List[object]
$entry = @{}
foreach ($line in Get-Content -LiteralPath $fullList) {
    if ($line -match '^(Path|Size|Packed Size|Modified|Attributes)\s*=\s*(.*)$') {
        $entry[$Matches[1]] = $Matches[2].Trim()
        if ($Matches[1] -eq 'Attributes' -or ($Matches[1] -eq 'Size' -and -not ($line -match 'Packed'))) {
            # Entri diteruskan; penutup ditangani saat Path berikutnya muncul.
        }
    }
    if ($line -match '^Path\s*=\s*(.*)$' -and $entry.ContainsKey('Path') -and $entry['Path'] -ne $Matches[1]) {
        # pemicu flush sederhana di awal blok berikutnya
        $items.Add([PSCustomObject]$entry)
        $entry = @{ Path = $Matches[1].Trim() }
    }
}
if ($entry.Count -gt 0 -and $entry.ContainsKey('Path')) { $items.Add([PSCustomObject]$entry) }

# Buang baris header arsip itu sendiri bila ikut tercatat (path = nama ISO)
$isoLeaf = Split-Path -Leaf $IsoPath
$rows = $items | Where-Object { $_.Path -and $_.Path -ne $isoLeaf } | ForEach-Object {
    [PSCustomObject]@{
        Path = $_.Path
        Size = $_.Size
        Ext  = [System.IO.Path]::GetExtension($_.Path)
    }
}

$ringkas = Join-Path $outDir "daftar-ringkas.csv"
$rows | Sort-Object Path | Export-Csv -LiteralPath $ringkas -NoTypeInformation -Encoding utf8

$perlu = $rows | Where-Object { $wantedExt -contains $_.Ext }
$filter = Join-Path $outDir "daftar-perlu-diperiksa.csv"
$perlu | Sort-Object Path | Export-Csv -LiteralPath $filter -NoTypeInformation -Encoding utf8

# 6) ZIP kecil berisi keduanya untuk diunggah ke chat / GitHub Issues bila perlu
$zip = Join-Path $outDir "hasil-01.zip"
if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
& $sevenZip a -tzip -- $zip $fullList $ringkas $filter | Out-Null

Write-Host ""
Write-Host "SELESAI. File untuk diunggah ke chat:"
Write-Host "  $zip"
Write-Host "Total entri ISO: $($rows.Count)"
Write-Host "Entri perlu-diperiksa: $($perlu.Count)"
