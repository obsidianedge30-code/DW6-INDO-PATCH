# 17-dump-tim2.ps1
# Dump struktur TIM2 entry kandidat (default 22,20,21,26): offset TIM2, hexdump 256B pertama tiap TIM2, string berkunci.
param(
  [string]$Dir16 = ".\hasil-16",
  [int[]]$Entries = @(22,20,21,26)
)
$ErrorActionPreference = 'Stop'
$latin1 = [System.Text.Encoding]::GetEncoding(28591)
$out = New-Object System.Collections.Generic.List[string]
foreach ($num in $Entries) {
  $ename = "entry_{0:D4}" -f $num
  $path = Join-Path $Dir16 ($ename + ".bin")
  if (-not (Test-Path -LiteralPath $path)) { throw "Tidak ada: $path (jalankan 16b dulu)" }
  $data = [System.IO.File]::ReadAllBytes($path)
  $text = $latin1.GetString($data)
  $out.Add("=== $ename size $($data.Length) ===")
  $kw = 'title|logo|menu|musou|select|brief|front|fe_|_fe|mark|staff|credit|opening'
  $keys = [regex]::Matches($text, '[\x20-\x7E]{4,}') | ForEach-Object { $_.Value } | Where-Object { $_ -match $kw } | Select-Object -Unique
  foreach ($k in $keys) { $out.Add("STR: $k") }
  $offs = @(); $pos = 0
  while ($true) {
    $f = $text.IndexOf('TIM2',$pos,[System.StringComparison]::Ordinal)
    if ($f -lt 0) { break }
    $offs += $f; $pos = $f + 1
  }
  $out.Add("TIM2 offsets ($($offs.Count)): $($offs -join ', ')")
  $show = @($offs | Select-Object -First 12)
  foreach ($o in $show) {
    $out.Add("-- TIM2 @ $o (next delta: $(if ($offs.IndexOf($o) -lt $offs.Count-1) { $offs[$offs.IndexOf($o)+1]-$o } else { $data.Length-$o }))")
    $n = [Math]::Min(256, $data.Length - $o)
    for ($i=0; $i -lt $n; $i += 16) {
      $hex = ($data[($o+$i)..($o+[Math]::Min(15,$n-1-$i))] | ForEach-Object { $_.ToString('X2') }) -join ' '
      $out.Add(("{0:X6}  {1}" -f ($o+$i), $hex))
    }
  }
  $out.Add("")
}
$outFile = Join-Path $Dir16 "dump-tim2.txt"
$out | Set-Content -LiteralPath $outFile -Encoding utf8
$out | Select-Object -First 90 | ForEach-Object { Write-Host $_ }
Write-Host ""
Write-Host "SELESAI. Unggah file: $outFile"
