#Requires -Version 5.1
# Langkah 03 - Pindai LINKDATA.BIN secara LOKAL. Tidak ada biner yang diunggah.
# Format LINKDATA.IDX PS2 DW6 (terverifikasi dari heksdump):
#   Header 16 byte: "SM4L", jumlah entri (1463), total sektor (160052), 0
#   Per entri 16 byte LE: StartSector, SectorCount, FieldC (ukuran asli?), 0
#   ByteOffset = StartSector * 2048. Entri berjajar rapat tanpa celah.
# Output: hasil-03\laporan-linkdata.csv, hasil-03\kandidat-teks.txt, hasil-03\ringkasan.txt

$ErrorActionPreference = 'Stop'
$baseDir = if ($PSScriptRoot) { Split-Path -Parent $PSScriptRoot } else { (Get-Location).Path }

function Find-7z {
    $cands = @("$env:ProgramFiles\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe", "$env:LOCALAPPDATA\Programs\7-Zip\7z.exe")
    $found = $cands | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
    if (-not $found) {
        $cmd = Get-Command 7z.exe -ErrorAction SilentlyContinue
        if ($cmd) { $found = $cmd.Source }
    }
    return $found
}

$outDir = Join-Path $baseDir "hasil-03"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

# --- 1) LINKDATA.BIN + LINKDATA.IDX di PC ini (ekstrak dari ISO bila belum ada) ---
$binPath = Join-Path $outDir "LINKDATA.BIN"
$idxPath = Join-Path $outDir "LINKDATA.IDX"
$isoPath = Join-Path $baseDir "Dynasty Warriors 6 (USA).iso"
if ((-not (Test-Path -LiteralPath $binPath)) -or (-not (Test-Path -LiteralPath $idxPath))) {
    if (-not (Test-Path -LiteralPath $isoPath)) {
        # coba lokasi hasil-02 / path bala bantuan
        $isoPath = "D:\PROJECT-TRANSLATE\Dynasty Warriors 6 (USA).iso"
    }
    if (-not (Test-Path -LiteralPath $isoPath)) { throw "ISO tidak ditemukan: $isoPath" }
    $sz = Find-7z
    if (-not $sz) { throw "7z.exe tidak ditemukan." }
    Write-Host "Mengekstrak LINKDATA.BIN (328 MB, hanya di PC ini) dan LINKDATA.IDX dari ISO..."
    & $sz e -o"$outDir" -- $isoPath "LINKDATA.BIN" "LINKDATA.IDX"
    if ($LASTEXITCODE -ne 0) { throw "Ekstraksi ISO gagal (exit $LASTEXITCODE)." }
}

$latin1 = [System.Text.Encoding]::GetEncoding(28591)

function Get-AsciiStrings {
    param([byte[]]$Bytes, [int]$MinLen)
    if ($Bytes.Length -eq 0) { return }
    $text = $latin1.GetString($Bytes)
    $pattern = '[\x20-\x7E]{' + $MinLen + ',}'
    foreach ($m in [regex]::Matches($text, $pattern)) {
        [PSCustomObject]@{ Offset = $m.Index; Text = $m.Value }
    }
}

function Test-LikelyEnglish {
    param([string]$Text)
    $t = $Text.Trim()
    if ($t.Length -lt 4 -or $t.Length -gt 200) { return $false }
    $letters = ([regex]::Matches($t, '[A-Za-z]')).Count
    if ($letters -lt 3) { return $false }
    if (($letters / $t.Length) -lt 0.5) { return $false }
    $spaces = ([regex]::Matches($t, ' ')).Count
    if ($spaces -ge 2) { return $true }
    if ($t -cmatch '^[A-Z0-9 _\-\.]{3,40}$') { return $true }
    if ($t -match '^[A-Z][A-Za-z]+( [A-Z][A-Za-z]+){0,2}$') { return $true }
    if ($t -match '\b(the|and|you|your|press|start|select|options|option|save|load|attack|enemy|ally|morale|musou|battle|game|continue|quit)\b') { return $true }
    return $false
}

function Test-ZlibHeader {
    param([byte[]]$Bytes, [int]$Pos)
    if ($Pos + 1 -ge $Bytes.Length) { return $false }
    if ($Bytes[$Pos] -ne 0x78) { return $false }
    $be = (([int]$Bytes[$Pos] -shl 8) -bor [int]$Bytes[$Pos + 1])
    return (($be % 31) -eq 0)
}

# --- 2) Baca IDX dan validasi header SM4L ---
$idx = [System.IO.File]::ReadAllBytes($idxPath)
if ($idx.Length -lt 16) { throw "LINKDATA.IDX terlalu kecil." }
$magic = $latin1.GetString($idx, 0, 4)
$count = [BitConverter]::ToUInt32($idx, 4)
$totalSectors = [BitConverter]::ToUInt32($idx, 8)
Write-Host "IDX magic=$magic entries=$count totalSectors=$totalSectors"
if ($magic -ne 'SM4L') { throw "Magic IDX bukan SM4L (dapat: $magic). Berhenti agar tidak salah tafsir." }
if ((16 + $count * 16) -ne $idx.Length) { throw "Ukuran IDX tidak cocok dengan jumlah entri di header." }

$binLen = (Get-Item -LiteralPath $binPath).Length
Write-Host "LINKDATA.BIN bytes=$binLen (harapan sektor: $($totalSectors * 2048))"

# --- 3) Pindai per entri: header, strings mentah, strings hasil dekompresi zlib bila ada ---
$fs = New-Object System.IO.FileStream($binPath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read)
$report = New-Object System.Collections.Generic.List[object]
$candidateLines = New-Object System.Collections.Generic.List[string]
$summary = New-Object System.Collections.Generic.List[string]
$summary.Add("Magic=$magic Entries=$count TotalSectors=$totalSectors BinBytes=$binLen")

try {
    for ($n = 0; $n -lt $count; $n++) {
        $o = 16 + $n * 16
        $startSector = [BitConverter]::ToUInt32($idx, $o)
        $sectorCount = [BitConverter]::ToUInt32($idx, $o + 4)
        $fieldC = [BitConverter]::ToUInt32($idx, $o + 8)
        $startByte = [int64]$startSector * 2048
        $storedLen = [int64]$sectorCount * 2048

        $stored = New-Object byte[] $storedLen
        $fs.Position = $startByte
        $read = 0
        while ($read -lt $storedLen) {
            $r = $fs.Read($stored, $read, [int]($storedLen - $read))
            if ($r -le 0) { break }
            $read += $r
        }

        $headLen = [Math]::Min(16, $read)
        $headHex = (($stored[0..($headLen - 1)] | ForEach-Object { $_.ToString('X2') }) -join ' ')
        $headAscii4 = ''
        if ($read -ge 4) { $headAscii4 = $latin1.GetString($stored, 0, 4) }
        $headAscii4 = $headAscii4 -replace '[^\x20-\x7E]', '.'

        # c = dugaan ukuran asli; pindai mentah dibatasi ke situ bila masuk akal.
        $rawLen = $read
        if ($fieldC -gt 0 -and $fieldC -lt $read) { $rawLen = $fieldC }
        $rawBytes = $stored[0..($rawLen - 1)]

        $rawStrings = @(Get-AsciiStrings -Bytes $rawBytes -MinLen 5)
        $rawEnglish = @($rawStrings | Where-Object { Test-LikelyEnglish -Text $_.Text })

        # Upaya dekompresi zlib pada offset 0 dan 12 (format PC memakai header 12 byte sebelum stream).
        $decompLen = 0
        $decompMethod = ''
        $decompEnglish = @()
        $decompSamples = @()
        foreach ($zStart in @(0, 12)) {
            if (-not (Test-ZlibHeader -Bytes $stored -Pos $zStart)) { continue }
            $ok = $false
            $data = $null
            try {
                $inStream = New-Object System.IO.MemoryStream
                $inStream.Write($stored, $zStart + 2, $stored.Length - ($zStart + 2))
                $inStream.Position = 0
                $def = New-Object System.IO.Compression.DeflateStream($inStream, [System.IO.Compression.CompressionMode]::Decompress)
                $outStream = New-Object System.IO.MemoryStream
                $def.CopyTo($outStream)
                $data = $outStream.ToArray()
                $def.Dispose(); $inStream.Dispose(); $outStream.Dispose()
                $ok = $true
            } catch {
                $ok = $false
            }
            if ($ok -and $data) {
                $decompLen = $data.Length
                $decompMethod = "zlib@$zStart"
                $dStrings = @(Get-AsciiStrings -Bytes $data -MinLen 5)
                $decompEnglish = @($dStrings | Where-Object { Test-LikelyEnglish -Text $_.Text })
                $decompSamples = @($decompEnglish | Select-Object -First 3 | ForEach-Object { $_.Text.Trim() })
                break
            }
        }

        $samples = @($rawEnglish | Select-Object -First 3 | ForEach-Object { $_.Text.Trim() })
        if ($samples.Count -eq 0) { $samples = @('', '', '') }
        while ($samples.Count -lt 3) { $samples += '' }

        $report.Add([PSCustomObject]@{
            Index = $n
            StartSector = $startSector
            StartByte = $startByte
            SectorCount = $sectorCount
            StoredBytes = $storedLen
            FieldC = $fieldC
            HeadAscii4 = $headAscii4
            HeadHex16 = $headHex
            RawEnglishCount = $rawEnglish.Count
            DecompMethod = $decompMethod
            DecompBytes = $decompLen
            DecompMatchesFieldC = ($decompLen -eq $fieldC)
            DecompEnglishCount = $decompEnglish.Count
            Sample1 = $samples[0]
            Sample2 = $samples[1]
            Sample3 = $samples[2]
            DecompSample1 = $(if ($decompSamples.Count -gt 0) { $decompSamples[0] } else { '' })
        })

        $bestCount = $rawEnglish.Count
        $bestList = $rawEnglish
        $bestKind = 'raw'
        if ($decompEnglish.Count -gt $bestCount) { $bestCount = $decompEnglish.Count; $bestList = $decompEnglish; $bestKind = 'decomp' }
        if ($bestCount -ge 10) {
            $candidateLines.Add("=== ENTRY $n startByte=$startByte fieldC=$fieldC kind=$bestKind english=$bestCount head=$headHex ===")
            foreach ($s in ($bestList | Select-Object -First 80)) {
                $candidateLines.Add(("{0:X8}`t{1}" -f $s.Offset, $s.Text.Trim()))
            }
            $candidateLines.Add('')
        }

        if (($n + 1) % 200 -eq 0) { Write-Host "  ...entri $($n + 1)/$count" }
    }
} finally {
    $fs.Dispose()
}

$csvFile = Join-Path $outDir "laporan-linkdata.csv"
$report | Export-Csv -LiteralPath $csvFile -NoTypeInformation -Encoding utf8
$candFile = Join-Path $outDir "kandidat-teks.txt"
$candidateLines | Out-File -LiteralPath $candFile -Encoding utf8

$withRaw = @($report | Where-Object { $_.RawEnglishCount -ge 10 }).Count
$withDecomp = @($report | Where-Object { $_.DecompEnglishCount -ge 10 }).Count
$decompOk = @($report | Where-Object { $_.DecompMethod -ne '' }).Count
$summary.Add("Entri dengan English mentah >=10: $withRaw")
$summary.Add("Entri berhasil dekompresi zlib (offset 0/12): $decompOk ; dengan English hasil dekompresi >=10: $withDecomp")
$summary.Add("CSV -> $csvFile")
$summary.Add("Kandidat teks -> $candFile")
$sumFile = Join-Path $outDir "ringkasan.txt"
$summary | Out-File -LiteralPath $sumFile -Encoding utf8

Write-Host ""
Write-Host "SELESAI. Unggah dari hasil-03:"
Write-Host "  ringkasan.txt, laporan-linkdata.csv, kandidat-teks.txt"
Write-Host "JANGAN unggah LINKDATA.BIN."
