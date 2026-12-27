# 27d-edit1435.ps1 (fix sprite13: huruf tinggi-kurus kompensasi layar melebar)
# Sunting entry1435 langsung di PC: sprite6 "PRESS START BUTTON" -> "TEKAN TOMBOL START",
# sprite13 "NEW GAME/LOAD GAME" -> "GAME BARU/MUAT GAME". Lalu kompres LZP2 (ultra),
# verifikasi roundtrip, dan sambung ke DW6-ID.iso + perbarui FieldC di IDX.
# Sumber edit: hasil-19\entry_1435_dec.bin (sudah ada dari skrip 19). ISO asli tidak disentuh.
param(
  [string]$IsoPath = ".\DW6-ID.iso",
  [string]$IdxPath = ".\hasil-03\LINKDATA.IDX",
  [string]$DecPath = ".\hasil-19\entry_1435_dec.bin",
  [string]$OutBin  = ".\entry_1435_id3.lzp2",
  [int]$EntryNum   = 1435
)
$ErrorActionPreference = 'Stop'
foreach ($p in @($IsoPath,$IdxPath,$DecPath)) {
  if (-not (Test-Path -LiteralPath $p)) { throw "Tidak ada: $p" }
}

$cs = @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;

public static class Tim2Edit {
  public static int[] FindTim2(byte[] d) {
    List<int> L = new List<int>();
    for (int i = 0; i + 3 < d.Length; i++) {
      if (d[i] == 0x54 && d[i+1] == 0x49 && d[i+2] == 0x4D && d[i+3] == 0x32) L.Add(i);
    }
    return L.ToArray();
  }
  public static void Info(byte[] d, int off, out int w, out int h, out int ds, out int clut) {
    clut = BitConverter.ToInt32(d, off + 0x14);
    ds = BitConverter.ToInt32(d, off + 0x18);
    w = BitConverter.ToUInt16(d, off + 0x24);
    h = BitConverter.ToUInt16(d, off + 0x26);
  }
  static List<int[]> RowBands(byte[] d, int off, int w, int h) {
    List<int[]> bands = new List<int[]>();
    int db = off + 64; int start = -1;
    for (int y = 0; y < h; y++) {
      bool[] seen = new bool[256]; int distinct = 0;
      for (int x = 0; x < w; x++) {
        int v = d[db + y*w + x];
        if (!seen[v]) { seen[v] = true; distinct++; if (distinct >= 2) break; }
      }
      bool ink = distinct >= 2;
      if (ink && start < 0) start = y;
      if (!ink && start >= 0) { bands.Add(new int[]{start, y-1}); start = -1; }
    }
    if (start >= 0) bands.Add(new int[]{start, h-1});
    return bands;
  }
  public static string DescribeBands(byte[] d, int off) {
    int w,h,ds,clut; Info(d, off, out w, out h, out ds, out clut);
    List<int[]> bands = RowBands(d, off, w, h);
    string s = "";
    foreach (int[] b in bands) s += b[0] + "-" + b[1] + " ";
    return s;
  }
  static float[] RenderCoverage(int w, int h, int bandY, int bandH, string text, bool tall) {
    Bitmap bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);
    Graphics g = Graphics.FromImage(bmp);
    g.Clear(Color.Black);
    string fam = "Arial Black";
    try { FontFamily ff = new FontFamily(fam); }
    catch { fam = "Arial"; }
    float px = bandH * (tall ? 1.9f : 1.25f);
    Font font = new Font(fam, px, FontStyle.Bold, GraphicsUnit.Pixel);
    SizeF sz = g.MeasureString(text, font);
    if (sz.Width > w - 6 && sz.Width > 0) {
      px = px * (w - 6) / sz.Width;
      font.Dispose();
      font = new Font(fam, px, FontStyle.Bold, GraphicsUnit.Pixel);
    }
    StringFormat sf = new StringFormat();
    sf.Alignment = StringAlignment.Center;
    sf.LineAlignment = StringAlignment.Center;
    g.DrawString(text, font, Brushes.White, new RectangleF(0, bandY, w, bandH), sf);
    float[] cov = new float[w*h];
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        Color c = bmp.GetPixel(x, y);
        float mx = Math.Max(c.R, Math.Max(c.G, c.B)) / 255f;
        cov[y*w+x] = mx;
      }
    }
    g.Dispose(); font.Dispose(); bmp.Dispose();
    return cov;
  }
  public static string ApplyTexts(byte[] d, int off, string[] texts, bool onlyFirstBand, bool tall) {
    int w,h,ds,clut; Info(d, off, out w, out h, out ds, out clut);
    if (ds != w*h) throw new Exception("Sprite bukan 8bpp (ds=" + ds + ")");
    int db = off + 64;
    int po = off + 64 + ds;
    double[] lum = new double[256];
    for (int i = 0; i < 256; i++) {
      if (po + i*4 + 3 < d.Length && clut >= (i+1)*4) {
        int B=d[po+i*4], G=d[po+i*4+1], R=d[po+i*4+2];
        lum[i] = 0.299*R + 0.587*G + 0.114*B;
      } else lum[i] = i;
    }
    List<int[]> bands = RowBands(d, off, w, h);
    int n = onlyFirstBand ? 1 : texts.Length;
    if (bands.Count < n) throw new Exception("Band teks kurang: " + bands.Count);
    int[] rowBg = new int[h];
    for (int y = 0; y < h; y++) {
      int[] f = new int[256];
      for (int x = 0; x < w; x++) f[d[db + y*w + x]]++;
      int bi = 0, bf = -1;
      for (int i = 0; i < 256; i++) if (f[i] > bf) { bf = f[i]; bi = i; }
      rowBg[y] = bi;
    }
    int[] freq = new int[256];
    for (int t = 0; t < n; t++) {
      for (int y = bands[t][0]; y <= bands[t][1]; y++) {
        for (int x = 0; x < w; x++) {
          int v = d[db + y*w + x];
          if (v != rowBg[y]) freq[v]++;
        }
      }
    }
    int core = 0, best = -1;
    for (int i = 0; i < 256; i++) if (freq[i] > best) { best = freq[i]; core = i; }
    double coreY = lum[core]; if (coreY < 1) coreY = 255;
    if (tall) { double mx = 0; for (int i = 0; i < 256; i++) if (lum[i] > mx) mx = lum[i]; if (mx >= 1) coreY = mx; }
    for (int t = 0; t < n; t++) {
      int y0 = bands[t][0], y1 = bands[t][1], bandH = y1 - y0 + 1;
      float[] cov = RenderCoverage(w, h, y0, bandH, texts[t], tall);
      if (tall) {
        float[] srcC = cov; float[] dstC = new float[w*h];
        double ccx = (w-1)/2.0, ccy = (y0+y1)/2.0;
        for (int y = y0; y <= y1; y++) for (int x = 0; x < w; x++) {
          double sx = ccx + (x-ccx)*2.2;
          double sy = ccy + (y-ccy)/1.35;
          int ix = (int)Math.Floor(sx), iy = (int)Math.Floor(sy);
          float v = 0f;
          if (ix >= 0 && ix < w && iy >= 0 && iy < h) v = srcC[iy*w+ix];
          dstC[y*w+x] = v;
        }
        cov = dstC;
      }
      for (int y = y0; y <= y1; y++) {
        double bgL = lum[rowBg[y]];
        for (int x = 0; x < w; x++) {
          float c = cov[y*w+x];
          c = (float)(Math.Round(c * 4.0) / 4.0); // kuantisasi 5 level: hemat byte kompres
          int pos = db + y*w + x;
          if (c <= 0.02f) { d[pos] = (byte)rowBg[y]; continue; }
          double target = bgL * (1.0 - c) + coreY * c;
          int bi = core; double bd = 1e9;
          for (int i = 1; i < 256; i++) {
            double dd = Math.Abs(lum[i] - target);
            if (dd < bd) { bd = dd; bi = i; }
          }
          d[pos] = (byte)bi;
        }
      }
    }
    return "core=" + core + " bands=" + bands.Count;
  }

}

public static class Lzp2Ultra {
  static int Window = 0x800;
  static int MaxMatch = 18;
  static int MinMatch = 3;
  static void FindLongestMatch(byte[] data, int pos, out int bestOff, out int bestLen) {
    bestOff = 0; bestLen = 0;
    int ws = Math.Max(0, pos - Window);
    for (int cp = ws; cp < pos; cp++) {
      int len = 0;
      int mp = Math.Min(MaxMatch, Math.Min(data.Length - pos, pos - cp));
      while (len < mp && data[cp+len] == data[pos+len]) len++;
      if (len >= MinMatch && len > bestLen) { bestLen = len; bestOff = pos - cp; }
    }
  }
  static int GetRleLength(byte[] data, int pos) {
    if (pos >= data.Length) return 0;
    byte v = data[pos]; int len = 1;
    while (pos + len < data.Length && data[pos+len] == v && len < 0x4003) len++;
    return len;
  }
  static int FindGapEnd(byte[] data, int pos) {
    int end = pos;
    while (end < data.Length) {
      int bo, bl; FindLongestMatch(data, end, out bo, out bl);
      int rle = GetRleLength(data, end);
      if (bl >= MinMatch || rle >= 4) break;
      if (end - pos >= 63) break;
      end++;
    }
    return end;
  }
  static byte[] EncRef(int offset, int length) {
    if (offset == 0) return new byte[]{(byte)length};
    int el = Math.Min(length, MaxMatch);
    int fb = 0x80; int lc = el - 3;
    if ((lc & 1) != 0) fb |= 0x08;
    if ((lc & 2) != 0) fb |= 0x10;
    if ((lc & 4) != 0) fb |= 0x20;
    if ((lc & 8) != 0) fb |= 0x40;
    fb |= ((offset - 1) >> 8) & 0x07;
    return new byte[]{(byte)fb, (byte)((offset - 1) & 0xFF)};
  }
  static byte[] EncRle(int length, byte value) {
    int store = Math.Min(length, 0x4003) - 4;
    return new byte[]{(byte)(0x40 | ((store >> 8) & 0x3F)), (byte)(store & 0xFF), value};
  }
  public static byte[] Compress(byte[] data) {
    List<byte> outp = new List<byte>();
    int i = 0;
    while (i < data.Length) {
      int mo, ml; FindLongestMatch(data, i, out mo, out ml);
      int rle = GetRleLength(data, i);
      if (rle >= 4 && rle >= ml) {
        outp.AddRange(EncRle(rle, data[i])); i += rle;
      } else if (ml >= MinMatch) {
        outp.AddRange(EncRef(mo, ml)); i += ml;
      } else {
        int ge = FindGapEnd(data, i);
        int gl = Math.Min(ge - i, 63);
        if (gl > 0) {
          outp.Add((byte)gl);
          for (int k = 0; k < gl; k++) outp.Add(data[i+k]);
          i += gl;
        } else { outp.Add(1); outp.Add(data[i]); i++; }
      }
    }
    while (outp.Count % 16 != 0) outp.Add(0);
    List<byte> file = new List<byte>();
    file.AddRange(new byte[]{0x4C,0x5A,0x50,0x32,0xAE,0x47,0x81,0x3F});
    file.AddRange(BitConverter.GetBytes(data.Length));
    file.AddRange(BitConverter.GetBytes(outp.Count));
    file.AddRange(outp);
    return file.ToArray();
  }
  public static byte[] Decompress(byte[] d) {
    int orig = BitConverter.ToInt32(d, 8);
    List<byte> buf = new List<byte>();
    int it = 0x10; int gap = 0;
    while (it < d.Length) {
      if (gap == 0) {
        if (it >= d.Length) break;
        byte cur = d[it];
        if ((cur & 0x80) != 0) {
          if (it + 1 >= d.Length) break;
          int len = ((cur >> 3) & 0x0F) + 3;
          int off = (((cur & 7) << 8) | d[it+1]) + 1;
          for (int k = 0; k < len; k++) buf.Add(buf[buf.Count - off]);
          it += 2;
        } else if ((cur & 0x40) != 0) {
          if (it + 2 >= d.Length) break;
          int cnt = (((cur & 0x3F) << 8) | d[it+1]) + 4;
          byte v = d[it+2];
          for (int k = 0; k < cnt; k++) buf.Add(v);
          it += 3;
        } else { gap = cur; it++; }
      } else {
        int cl = Math.Min(gap, d.Length - it);
        for (int k = 0; k < cl; k++) buf.Add(d[it+k]);
        it += cl; gap -= cl;
      }
    }
    byte[] r = buf.ToArray();
    if (r.Length > orig) Array.Resize(ref r, orig);
    return r;
  }
}
'@
Add-Type -TypeDefinition $cs -ReferencedAssemblies 'System.Drawing'

# 1) Sunting sprite 6 dan 13 pada dec bin
$data = [System.IO.File]::ReadAllBytes($DecPath)
$offs = [Tim2Edit]::FindTim2($data)
Write-Host "TIM2 ditemukan: $($offs.Count)"
if ($offs.Count -lt 14) { throw "Jumlah TIM2 tidak sesuai (harap 24)" }
Write-Host "Sprite6 band: $([Tim2Edit]::DescribeBands($data, [int]$offs[6]))"
Write-Host "Sprite13 band: $([Tim2Edit]::DescribeBands($data, [int]$offs[13]))"
$r1 = [Tim2Edit]::ApplyTexts($data, [int]$offs[6], [string[]]@('TEKAN TOMBOL START'), $true, $false)
Write-Host "Sprite6 selesai ($r1)"
$r2 = [Tim2Edit]::ApplyTexts($data, [int]$offs[13], [string[]]@('GAME BARU','MUAT GAME'), $false, $true)
Write-Host "Sprite13 selesai ($r2)"

# 2) Kompresi LZP2 ultra + verifikasi roundtrip
Write-Host "Mengompresi (bisa 1-2 menit)..."
$comp = [Lzp2Ultra]::Compress($data)
[System.IO.File]::WriteAllBytes($OutBin, $comp)
$back = [Lzp2Ultra]::Decompress($comp)
$ok = ($back.Length -eq $data.Length)
if ($ok) { for ($i=0; $i -lt $data.Length; $i++) { if ($back[$i] -ne $data[$i]) { $ok = $false; break } } }
if (-not $ok) { throw "Verifikasi roundtrip GAGAL - ISO tidak disentuh" }
Write-Host "Kompresi OK, roundtrip persis. Ukuran: $($comp.Length) B"

# 3) Baca record entry dari IDX eksternal, cek alokasi
$idx = [System.IO.File]::ReadAllBytes($IdxPath)
if ([System.Text.Encoding]::ASCII.GetString($idx,0,4) -ne 'SM4L') { throw "LINKDATA.IDX tidak valid" }
$eoff = 16 + $EntryNum*16
$startSector = [BitConverter]::ToUInt32($idx,$eoff)
$sectorCount = [BitConverter]::ToUInt32($idx,$eoff+4)
$oldFieldC   = [BitConverter]::ToUInt32($idx,$eoff+8)
$alloc       = [int64]$sectorCount * 2048
$estart      = [int64]$startSector * 2048
if ($comp.Length -gt $alloc) { throw "Entry baru ($($comp.Length)) melebihi alokasi ($alloc) - ABORT" }
Write-Host "Entry${EntryNum}: startSector $startSector alokasi $alloc B FieldC lama $oldFieldC -> baru $($comp.Length)"

# 4) Cari LBA LINKDATA.BIN dan LINKDATA.IDX di ISO
$fsIso = [System.IO.File]::OpenRead($IsoPath)
try {
  $pvd = New-Object byte[] 2048
  $fsIso.Seek(32768,[System.IO.SeekOrigin]::Begin) | Out-Null
  $fsIso.Read($pvd,0,2048) | Out-Null
  if ([System.Text.Encoding]::ASCII.GetString($pvd,1,5) -ne 'CD001') { throw "Bukan ISO9660" }
  $rootLba = [BitConverter]::ToUInt32($pvd,156+2)
  $rootLen = [BitConverter]::ToUInt32($pvd,156+10)
  $root = New-Object byte[] $rootLen
  $fsIso.Seek([int64]$rootLba*2048,[System.IO.SeekOrigin]::Begin) | Out-Null
  $fsIso.Read($root,0,$rootLen) | Out-Null
} finally { $fsIso.Close() }
$binLba = $null; $idxLba = $null
$pos = 0
while ($pos -lt $root.Length) {
  $recLen = [int]$root[$pos]
  if ($recLen -eq 0) { break }
  $lba  = [BitConverter]::ToUInt32($root,$pos+2)
  $nlen = [int]$root[$pos+32]
  $name = [System.Text.Encoding]::ASCII.GetString($root,$pos+33,$nlen)
  if ($name -eq 'LINKDATA.BIN;1') { $binLba = $lba }
  if ($name -eq 'LINKDATA.IDX;1') { $idxLba = $lba }
  $pos += $recLen
}
if ($null -eq $binLba -or $null -eq $idxLba) { throw "LINKDATA.BIN/IDX tidak ditemukan di root ISO" }
$absOff = [int64]$binLba * 2048 + $estart
$idxAbs = [int64]$idxLba * 2048 + $eoff + 8
Write-Host "PERINGATAN: DW6-ID.iso (salinan kerja) akan ditimpa pada entry $EntryNum. ISO asli aman."

# 5) Tulis data + nolkan sisa alokasi + perbarui FieldC (ISO dan IDX eksternal)
$fsOut = [System.IO.File]::Open($IsoPath,[System.IO.FileMode]::Open,[System.IO.FileAccess]::ReadWrite)
try {
  $fsOut.Seek($absOff,[System.IO.SeekOrigin]::Begin) | Out-Null
  $fsOut.Write($comp,0,$comp.Length)
  $left = [int]($alloc - $comp.Length)
  if ($left -gt 0) {
    $zeros = New-Object byte[] $left
    $fsOut.Write($zeros,0,$left)
  }
  $fb = [BitConverter]::GetBytes([uint32]$comp.Length)
  $fsOut.Seek($idxAbs,[System.IO.SeekOrigin]::Begin) | Out-Null
  $fsOut.Write($fb,0,4)
  $fsOut.Flush()
} finally { $fsOut.Close() }

$fsIdx = [System.IO.File]::Open($IdxPath,[System.IO.FileMode]::Open,[System.IO.FileAccess]::ReadWrite)
try {
  $fb = [BitConverter]::GetBytes([uint32]$comp.Length)
  $fsIdx.Seek($eoff+8,[System.IO.SeekOrigin]::Begin) | Out-Null
  $fsIdx.Write($fb,0,4)
  $fsIdx.Flush()
} finally { $fsIdx.Close() }

# 6) Verifikasi isi ISO
$fsV = [System.IO.File]::OpenRead($IsoPath)
try {
  $back2 = New-Object byte[] $comp.Length
  $fsV.Seek($absOff,[System.IO.SeekOrigin]::Begin) | Out-Null
  $r = $fsV.Read($back2,0,$comp.Length)
  if ($r -ne $comp.Length) { throw "Verifikasi: baca terpotong" }
  for ($i=0; $i -lt $comp.Length; $i++) { if ($back2[$i] -ne $comp[$i]) { throw "Verifikasi gagal pada byte $i" } }
  $fb2 = New-Object byte[] 4
  $fsV.Seek($idxAbs,[System.IO.SeekOrigin]::Begin) | Out-Null
  $fsV.Read($fb2,0,4) | Out-Null
  $vField = [BitConverter]::ToUInt32($fb2,0)
  if ($vField -ne $comp.Length) { throw "Verifikasi FieldC di ISO gagal" }
} finally { $fsV.Close() }
Write-Host ""
Write-Host "SELESAI. Entry${EntryNum} PRESS START / NEW GAME sudah Bahasa Indonesia di $IsoPath."
