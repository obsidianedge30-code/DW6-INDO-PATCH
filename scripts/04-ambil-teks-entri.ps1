#Requires -Version 5.1
# Langkah 04 - Ambil teks penuh dari entri LINKDATA yang terbukti berisi teks (mentah, belum LZP2).
# Sumber lokal: hasil-03\LINKDATA.BIN + LINKDATA.IDX (format SM4L: header 16, entri 16 byte).
# Output lokal: hasil-04\entri\entry_XXXX.bin (JANGAN diunggah), teks-entri.txt, heks-entri-kecil.txt, ringkasan.txt
# Yang diunggah ke chat hanya file .txt.

param(
    [int[]]$EntryIndices = @(
        10, 35, 36,
        65,66,67,68,69,70,71,72,73,74,75,76,77,78,79,80,81,82,83,84,85,86,87,88,89,90,
        91,92,93,94,95,96,97,98,99,100,101,102,103,104,105,106,107,108,109,110,111,112,
        113,114,115,116,117,118,119,120,121,122,123,124,125,126,127,
        1450, 1459, 1460, 1461, 1462
    )
)

$ErrorActionPreference = 'Stop'
$baseDir = if ($PSScriptRoot) { Split-Path -Parent $PSScriptRoot } else { (Get-Location).Path }
$srcBin = Join-Path $baseDir "hasil-03\LINKDATA.BIN"
$srcIdx = Join-Path $baseDir "hasil-03\LINKDATA.IDX"
if (-not (Test-Path -LiteralPath $srcBin)) { throw "Tidak ada: $srcBin (jalankan langkah 03 dulu)" }
if (-not (Test-Path -LiteralPath $srcIdx)) { throw "Tidak ada: $srcIdx" }

$outDir = Join-Path $baseDir "hasil-04"
$entDir = Join-Path $outDir "entri"
New-Item -ItemType Directory -Force -Path $entDir | Out-Null

$latin1 = [System.Text.Encoding]::GetEncoding(28591)
$idx = [System.IO.File]::ReadAllBytes($srcIdx)
if ($latin1.GetString($idx, 0, 4) -ne 'SM4L') { throw "Magic IDX bukan SM4L" }
$count = [BitConverter]::ToUInt32($idx, 4)

function Get-AsciiStrings {
    param([byte[]]$Bytes, [int]$MinLen)
    if ($Bytes.Length -eq 0) { return }
    $text = $latin1.GetString($Bytes)
    $pattern = '[\x20-\x7E]{' + $MinLen + ',}'
    foreach ($m in [regex]::Matches($text, $pattern)) {
        [PSCustomObject]@{ Offset = $m.Index; Text = $m.Value }
    }
}

function Format-Hexdump {
    param([byte[]]$Bytes, [int]$MaxBytes)
    $lim = [Math]::Min($Bytes.Length, $MaxBytes)
    for ($i = 0; $i -lt $lim; $i += 16) {
        $end = [Math]::Min($i + 16, $lim)
        $hexPart = (($Bytes[$i..($end - 1)] | ForEach-Object { $_.ToString('X2') }) -join ' ')
        $asciiPart = -join ($Bytes[$i..($end - 1)] | ForEach-Object { if ($_ -ge 32 -and $_ -le 126) { [char]$_ } else { '.' } })
        "{0:X8}  {1,-47}  {2}" -f $i, $hexPart, $asciiPart
    }
}

$fs = New-Object System.IO.FileStream($srcBin, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read)
$textLines = New-Object System.Collections.Generic.List[string]
$hexLines = New-Object System.Collections.Generic.List[string]
$summary = New-Object System.Collections.Generic.List[string]

try {
    foreach ($n in $EntryIndices) {
        if ($n -lt 0 -or $n -ge $count) { $summary.Add("LEWATI index di luar jangkauan: $n"); continue }
        $o = 16 + $n * 16
        $startSector = [BitConverter]::ToUInt32($idx, $o)
        $sectorCount = [BitConverter]::ToUInt32($idx, $o + 4)
        $fieldC = [BitConverter]::ToUInt32($idx, $o + 8)
        $startByte = [int64]$startSector * 2048
        $storedLen = [int64]$sectorCount * 2048
        $takeLen = [Math]::Min([int64]$fieldC, $storedLen)
        if ($takeLen -le 0) { $summary.Add("LEWATI entry $n FieldC tidak valid: $fieldC"); continue }

        $bytes = New-Object byte[] $takeLen
        $fs.Position = $startByte
        $read = 0
        while ($read -lt $takeLen) {
            $r = $fs.Read($bytes, $read, [int]($takeLen - $read))
            if ($r -le 0) { break }
            $read += $r
        }
        if ($read -ne $takeLen) { throw "Entry ${n}: terbaca $read dari $takeLen byte" }

        $sliceName = "entry_" + $n.ToString('D4') + ".bin"
        [System.IO.File]::WriteAllBytes((Join-Path $entDir $sliceName), $bytes)

        $strings = @(Get-AsciiStrings -Bytes $bytes -MinLen 3)
        $textLines.Add("=== ENTRY $n startByte=$startByte fieldC=$fieldC strings=$($strings.Count) ===")
        foreach ($s in $strings) {
            $textLines.Add(("{0:X8}`t{1}" -f $s.Offset, $s.Text))
        }
        $textLines.Add('')
        $summary.Add("Entry $n : $fieldC byte, strings>=3 = $($strings.Count), slice=$sliceName")

        # Heks lengkap hanya untuk entri kecil; sisanya 1024 byte pertama (header tabel string).
        if ($fieldC -le 6000) {
            $hexLines.Add("=== ENTRY $n HEKS LENGKAP ($fieldC byte) ===")
            $hexLines.AddRange([string[]](Format-Hexdump -Bytes $bytes -MaxBytes $fieldC))
        } else {
            $hexLines.Add("=== ENTRY $n HEKS 1024 BYTE PERTAMA ===")
            $hexLines.AddRange([string[]](Format-Hexdump -Bytes $bytes -MaxBytes 1024))
        }
        $hexLines.Add('')
    }
} finally {
    $fs.Dispose()
}

$textFile = Join-Path $outDir "teks-entri.txt"
$textLines | Out-File -LiteralPath $textFile -Encoding utf8
$hexFile = Join-Path $outDir "heks-entri.txt"
$hexLines | Out-File -LiteralPath $hexFile -Encoding utf8
$sumFile = Join-Path $outDir "ringkasan.txt"
$summary | Out-File -LiteralPath $sumFile -Encoding utf8

Write-Host ""
Write-Host "SELESAI. Unggah ke chat (hanya .txt):"
Write-Host "  hasil-04\teks-entri.txt"
Write-Host "  hasil-04\heks-entri.txt"
Write-Host "  hasil-04\ringkasan.txt"
Write-Host "JANGAN unggah folder hasil-04\entri (file .bin)."
