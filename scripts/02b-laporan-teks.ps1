#Requires -Version 5.1
# Langkah 02b - Buat laporan TEKS dari file kecil hasil-02. Tidak mengunggah biner, tidak mengubah ISO.
# Output di folder hasil-02b (file .txt/.csv) untuk diunggah ke chat.

$ErrorActionPreference = 'Stop'
$baseDir = if ($PSScriptRoot) { Split-Path -Parent $PSScriptRoot } else { (Get-Location).Path }

# Sumber: folder hasil-02 bila ada, jika tidak folder skrip ini.
$srcDir = $baseDir
$sub = Join-Path $baseDir "hasil-02"
if (Test-Path -LiteralPath (Join-Path $sub "SLUS_217.74")) { $srcDir = $sub }

$outDir = Join-Path $baseDir "hasil-02b"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$latin1 = [System.Text.Encoding]::GetEncoding(28591)
$summary = New-Object System.Collections.Generic.List[string]

function Get-AsciiStrings {
    param([byte[]]$Bytes, [int]$MinLen)
    $text = $latin1.GetString($Bytes)
    $pattern = '[\x20-\x7E]{' + $MinLen + ',}'
    foreach ($m in [regex]::Matches($text, $pattern)) {
        [PSCustomObject]@{ Offset = $m.Index; Text = $m.Value }
    }
}

function Get-Utf16Strings {
    param([byte[]]$Bytes, [int]$MinLen)
    $text = [System.Text.Encoding]::Unicode.GetString($Bytes)
    $pattern = '[\x20-\x7E]{' + $MinLen + ',}'
    foreach ($m in [regex]::Matches($text, $pattern)) {
        [PSCustomObject]@{ Offset = ($m.Index * 2); Text = $m.Value }
    }
}

function Test-LikelyEnglish {
    param([string]$Text)
    $t = $Text.Trim()
    if ($t.Length -lt 4 -or $t.Length -gt 200) { return $false }
    $letters = ([regex]::Matches($t, '[A-Za-z]')).Count
    if ($letters -lt 3) { return $false }
    $ratio = $letters / $t.Length
    if ($ratio -lt 0.5) { return $false }
    $spaces = ([regex]::Matches($t, ' ')).Count
    if ($spaces -ge 2) { return $true }
    if ($t -cmatch '^[A-Z0-9 _\-\.]{3,40}$') { return $true }
    if ($t -match '^[A-Z][A-Za-z]+( [A-Z][A-Za-z]+){0,2}$') { return $true }
    if ($t -match '\b(the|and|you|your|press|start|select|option|options|save|load|attack|defense|defence|enemy|ally|morale|musou|character|mission|battle|game|continue|quit|exit|help|yes|new)\b') { return $true }
    return $false
}

# ---- 1) SYSTEM.CNF dibaca apa adanya ----
$cnfPath = Join-Path $srcDir "SYSTEM.CNF"
if (Test-Path -LiteralPath $cnfPath) {
    $summary.Add("SYSTEM.CNF:")
    $summary.Add((Get-Content -LiteralPath $cnfPath -Raw))
}

# ---- 2) Strings dari executable utama + overlay ----
$binNames = @("SLUS_217.74", "OVL_00.BIN", "OVL_01.BIN")
$englishLines = New-Object System.Collections.Generic.List[string]

foreach ($name in $binNames) {
    $path = Join-Path $srcDir $name
    if (-not (Test-Path -LiteralPath $path)) {
        $summary.Add("LEWATI (tidak ada): $name")
        continue
    }
    $bytes = [System.IO.File]::ReadAllBytes($path)

    $ascii = @(Get-AsciiStrings -Bytes $bytes -MinLen 4)
    $asciiFile = Join-Path $outDir ("strings-" + $name + "-ascii.txt")
    $ascii | ForEach-Object { "{0:X8}`t{1}" -f $_.Offset, $_.Text } | Out-File -LiteralPath $asciiFile -Encoding utf8
    $summary.Add("$name ASCII strings (>=4): $($ascii.Count) -> $asciiFile")

    $utf16 = @(Get-Utf16Strings -Bytes $bytes -MinLen 4)
    $utf16File = Join-Path $outDir ("strings-" + $name + "-utf16.txt")
    $utf16 | ForEach-Object { "{0:X8}`t{1}" -f $_.Offset, $_.Text } | Out-File -LiteralPath $utf16File -Encoding utf8
    $summary.Add("$name UTF16 strings (>=4): $($utf16.Count) -> $utf16File")

    foreach ($s in $ascii) {
        if (Test-LikelyEnglish -Text $s.Text) {
            $englishLines.Add(("{0}`t{1:X8}`t{2}" -f $name, $s.Offset, $s.Text.Trim()))
        }
    }
    foreach ($s in $utf16) {
        if (Test-LikelyEnglish -Text $s.Text) {
            $englishLines.Add(("{0} utf16`t{1:X8}`t{2}" -f $name, $s.Offset, $s.Text.Trim()))
        }
    }
}

$englishFile = Join-Path $outDir "strings-english.txt"
$englishLines | Out-File -LiteralPath $englishFile -Encoding utf8
$summary.Add("String Inggris yang mungkin (menu/dialog): $($englishLines.Count) -> $englishFile")

# ---- 3) LINKDATA.IDX: heks lengkap + tafsir uji 32-byte/entri ----
$idxPath = Join-Path $srcDir "LINKDATA.IDX"
if (Test-Path -LiteralPath $idxPath) {
    $idx = [System.IO.File]::ReadAllBytes($idxPath)
    $summary.Add("LINKDATA.IDX bytes: $($idx.Length)")

    # Hexdump 16 byte/baris - cukup untuk menafsir ulang bila tebakan 32-byte meleset.
    $hexLines = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -lt $idx.Length; $i += 16) {
        $end = [Math]::Min($i + 16, $idx.Length)
        $hexPart = (($idx[$i..($end - 1)] | ForEach-Object { $_.ToString('X2') }) -join ' ')
        $asciiPart = -join ($idx[$i..($end - 1)] | ForEach-Object { if ($_ -ge 32 -and $_ -le 126) { [char]$_ } else { '.' } })
        $hexLines.Add(("{0:X8}  {1,-47}  {2}" -f $i, $hexPart, $asciiPart))
    }
    $hexFile = Join-Path $outDir "idx-linkdata-heks.txt"
    $hexLines | Out-File -LiteralPath $hexFile -Encoding utf8
    $summary.Add("Hexdump IDX -> $hexFile")

    # Tafsir UJI (format PC DW7/8): per entri 32 byte LE = offset, uncompressed, stored, flag.
    # Belum tentu sama di PS2 - kolom sanity di ringkasan membantu menilai.
    $rows = New-Object System.Collections.Generic.List[object]
    $count = [Math]::Floor($idx.Length / 32)
    $sumStored = [uint64]0
    $monotonic = $true
    $prevOff = [uint64]0
    $flags = @{}
    for ($n = 0; $n -lt $count; $n++) {
        $o = $n * 32
        $off = [BitConverter]::ToUInt64($idx, $o)
        $unc = [BitConverter]::ToUInt64($idx, $o + 8)
        $sto = [BitConverter]::ToUInt64($idx, $o + 16)
        $flg = [BitConverter]::ToUInt64($idx, $o + 24)
        if ($n -gt 0 -and $off -lt $prevOff) { $monotonic = $false }
        $prevOff = $off
        $sumStored += $sto
        $flags[$flg] = $true
        $rows.Add([PSCustomObject]@{
            Index = $n
            Offset_dec = $off
            Offset_hex = ('0x{0:X}' -f $off)
            UncompressedSize = $unc
            StoredSize = $sto
            Flag32 = $flg
            EndOffset = $off + $sto
        })
    }
    $csvFile = Join-Path $outDir "idx-linkdata-32byte.csv"
    $rows | Export-Csv -LiteralPath $csvFile -NoTypeInformation -Encoding utf8
    $summary.Add("Tafsir 32-byte: entri=$count, offset monoton naik=$monotonic, total StoredSize=$sumStored")
    $flagList = ($flags.Keys | Sort-Object) -join ', '
    $summary.Add("Nilai Flag32 yang muncul: $flagList")
    $summary.Add("Bandingkan total StoredSize dengan ukuran LINKDATA.BIN = 327786496. Bila jauh berbeda, tafsir 32-byte SALAH untuk PS2 (pakai heksdump).")
    $summary.Add("CSV uji -> $csvFile")
} else {
    $summary.Add("LINKDATA.IDX tidak ditemukan di $srcDir")
}

# ---- 4) Ringkasan ----
$sumFile = Join-Path $outDir "ringkasan.txt"
$summary | Out-File -LiteralPath $sumFile -Encoding utf8

Write-Host ""
Write-Host "SELESAI. Unggah file .txt/.csv dari folder:"
Write-Host "  $outDir"
Write-Host "Yang paling penting: ringkasan.txt, strings-english.txt, idx-linkdata-32byte.csv, idx-linkdata-heks.txt"
