# 32-render-sisa.ps1 (render sisa entry hasil skrip 31)
# Render semua sprite TIM2 dari entry LZP2 yang sudah didekompresi (hasil-19)
# menjadi PNG contact-sheet per entry + PNG per sprite, untuk mencari label
# menu berupa GAMBAR (mis. SELECT STORY / BRIEFING).
# Hasil: hasil-22\laporan.txt, hasil-22\entry_NNNN_sheet.png, hasil-22\eNNNN-II.png
param(
  [string]$InDir  = ".\hasil-19",
  [string]$OutDir = ".\hasil-22",
  [int[]]$Entries = @(1439,1440,1442,1443,1446,1448,1449)
)
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$cs = @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
public static class Tim2Render {
  public static int[] Find(byte[] d) {
    List<int> L = new List<int>();
    for (int i = 0; i + 3 < d.Length; i++) {
      if (d[i] == 0x54 && d[i+1] == 0x49 && d[i+2] == 0x4D && d[i+3] == 0x32) L.Add(i);
    }
    return L.ToArray();
  }
  public static Bitmap Render(byte[] d, int off, out string info) {
    info = "";
    if (off + 64 > d.Length) return null;
    int clut = BitConverter.ToInt32(d, off + 0x14);
    int ds = BitConverter.ToInt32(d, off + 0x18);
    int w = BitConverter.ToUInt16(d, off + 0x24);
    int h = BitConverter.ToUInt16(d, off + 0x26);
    info = w + "x" + h + " ds" + ds + " clut" + clut;
    if (w <= 0 || h <= 0 || w > 2048 || h > 2048) return null;
    int mode = 0;
    if (ds == w * h / 2) mode = 4;
    else if (ds == w * h) mode = 8;
    else if (ds == w * h * 4) mode = 32;
    else return null;
    Color[] pal = new Color[256];
    for (int i = 0; i < 256; i++) pal[i] = Color.Black;
    int po = off + 64 + ds;
    bool hasPal = (clut >= 4 && po + clut <= d.Length);
    if (hasPal) {
      int n = Math.Min(256, clut / 4);
      for (int i = 0; i < n; i++) {
        int b = d[po + i*4], g = d[po + i*4 + 1], r = d[po + i*4 + 2], a = d[po + i*4 + 3];
        if (b == 0 && g == 0 && r == 0 && a == 0) pal[i] = Color.FromArgb(0, 0, 0, 0);
        else pal[i] = Color.FromArgb(255, r, g, b);
      }
    } else {
      for (int i = 0; i < 256; i++) pal[i] = Color.FromArgb(255, i, i, i);
    }
    Bitmap bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);
    int db = off + 64;
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        Color c;
        if (mode == 4) {
          int p = y * w + x;
          byte bt = d[db + p/2];
          int idx = (p % 2 == 0) ? (bt >> 4) : (bt & 15);
          c = pal[idx];
        } else if (mode == 8) {
          c = pal[d[db + y*w + x]];
        } else {
          int p = (y*w + x) * 4;
          c = Color.FromArgb(d[db+p+3], d[db+p+2], d[db+p+1], d[db+p]);
        }
        bmp.SetPixel(x, y, c);
      }
    }
    return bmp;
  }
}
'@
Add-Type -TypeDefinition $cs -ReferencedAssemblies 'System.Drawing'

$font = New-Object System.Drawing.Font('Arial', 10)
$brush = [System.Drawing.Brushes]::Yellow
$bg = [System.Drawing.Color]::FromArgb(255, 40, 40, 40)
$report = New-Object System.Collections.Generic.List[string]

foreach ($num in $Entries) {
  $ename = "entry_{0:D4}" -f $num
  $path = Join-Path $InDir ($ename + "_dec.bin")
  if (-not (Test-Path -LiteralPath $path)) {
    $report.Add("=== ${ename}: FILE HILANG ($path)")
    Write-Host "${ename}: file hilang, lewati"
    continue
  }
  $data = [System.IO.File]::ReadAllBytes($path)
  $offs = [Tim2Render]::Find($data)
  $report.Add("=== ${ename}: TIM2 $($offs.Count) (dec $($data.Length) B)")
  $tiles = New-Object System.Collections.Generic.List[object]
  for ($i = 0; $i -lt $offs.Count; $i++) {
    $info = ''
    $bmp = [Tim2Render]::Render($data, [int]$offs[$i], [ref]$info)
    if ($null -eq $bmp) {
      $report.Add("  sprite $i @ $($offs[$i]): LEWAT ($info)")
      continue
    }
    $report.Add("  sprite $i @ $($offs[$i]): $info")
    $one = Join-Path $OutDir ("e{0:D4}-{1:D2}.png" -f $num, $i)
    $bmp.Save($one, [System.Drawing.Imaging.ImageFormat]::Png)
    $sc = 1.0
    if ($bmp.Width -gt 700) { $sc = 700.0 / $bmp.Width }
    elseif ($bmp.Width -lt 300) { $sc = [Math]::Min(3.0, 600.0 / $bmp.Width) }
    $nw = [Math]::Max(1, [int]($bmp.Width * $sc))
    $nh = [Math]::Max(1, [int]($bmp.Height * $sc))
    $tile = New-Object System.Drawing.Bitmap ($nw + 8), ($nh + 22)
    $g = [System.Drawing.Graphics]::FromImage($tile)
    $g.Clear($bg)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.DrawString(("e{0:D4}-{1:D2} {2}" -f $num, $i, $info), $font, $brush, 4, 2)
    $g.DrawImage($bmp, 4, 20, $nw, $nh)
    $g.Dispose()
    $tiles.Add($tile)
    $bmp.Dispose()
  }
  if ($tiles.Count -gt 0) {
    $sw = [int](($tiles | ForEach-Object { $_.Width } | Measure-Object -Maximum).Maximum)
    $sh = [int](($tiles | ForEach-Object { $_.Height } | Measure-Object -Sum).Sum) + 4 * $tiles.Count
    if ($sw -lt 1) { $sw = 1 }
    if ($sh -lt 1) { $sh = 1 }
    $sheet = New-Object System.Drawing.Bitmap $sw, $sh
    $g2 = [System.Drawing.Graphics]::FromImage($sheet)
    $g2.Clear($bg)
    $yy = 0
    foreach ($t in $tiles) { $g2.DrawImage($t, 0, $yy); $yy += $t.Height + 4; $t.Dispose() }
    $g2.Dispose()
    $sheet.Save((Join-Path $OutDir ($ename + "_sheet.png")), [System.Drawing.Imaging.ImageFormat]::Png)
    $sheet.Dispose()
  }
  Write-Host "${ename}: TIM2 $($offs.Count) selesai"
}
$report | Set-Content -LiteralPath (Join-Path $OutDir "laporan.txt") -Encoding utf8
Write-Host ""
Write-Host "SELESAI. Hasil di $OutDir (laporan.txt + sheet per entry)."
