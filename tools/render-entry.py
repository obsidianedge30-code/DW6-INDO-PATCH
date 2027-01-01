#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""render-entry.py — port Python dari scripts/31-decompress-sisa.ps1 +
scripts/32-render-sisa.ps1 (tanpa PowerShell / .NET / Pillow).

Kegunaan: membuka entry LINKDATA (mis. 1462 yang belum pernah terbaca) lalu
menulis sprite TIM2-nya menjadi PNG supaya bisa dilihat apakah isinya teks
gambar (label menu, logo) atau data lain.

Contoh pakai (jalankan di folder yang berisi LINKDATA.BIN/IDX):

    python tools/render-entry.py --bin LINKDATA.BIN --idx LINKDATA.IDX \
        --entry 1462 --out hasil-22

    # beberapa entry sekaligus + hanya dekompres
    python tools/render-entry.py --entry 1454 1462 --dec-only

Keluaran:
    <out>/entry_NNNN_dec.bin      data hasil dekompres (kalau LZP2)
    <out>/eNNNN-II.png            satu PNG per sprite TIM2
    <out>/entry_NNNN_sheet.png    contact sheet (sprite ditumpuk ke bawah)
    <out>/laporan.txt             ringkasan: ukuran, mode, kata-kata ASCII

Format yang dipakai (sama dengan skrip PowerShell lama):
  * IDX  : header 'SM4L', tabel 16 byte/entry: u32 LBA(@0), u32 ?, u32 ukuran(@8)
  * entry: diawali magic LZP2 4C 5A 50 32 AE 47 81 3F
           u32 panjang_asli(@8), u32 panjang_terkompres(@12), body(@16)
  * TIM2 : clut(@0x14), datasize(@0x18), w(@0x24), h(@0x26),
           piksel mulai @64, palet di @64+datasize (BGRA, 4 byte/palet)
"""

import argparse
import os
import re
import struct
import sys
import zlib

LZP2_MAGIC = bytes((0x4C, 0x5A, 0x50, 0x32, 0xAE, 0x47, 0x81, 0x3F))
KW = re.compile(r"title|logo|menu|musou|select|brief|front|fe_|_fe|mark|staff|credit|opening")


# ---------------------------------------------------------------- LZP2 ------

def lzp2_decompress(data):
    """Port apa adanya dari scripts/31-decompress-sisa.ps1."""
    if len(data) < 16 or data[:8] != LZP2_MAGIC:
        return None, None, "bukan LZP2"
    expected = struct.unpack_from("<I", data, 8)[0]
    length = struct.unpack_from("<I", data, 12)[0]
    out = bytearray()
    it = 0x10
    gap = 0
    n = len(data)
    while (length + 0x10) > it:
        if it >= n:
            break
        if gap == 0:
            if (data[it] & 0xC0) == 0:
                gap = data[it]
            if gap > 0:
                it += 1
        for _ in range(gap):
            if it >= n:
                break
            out.append(data[it])
            it += 1
        gap = 0
        if it >= n:
            break
        cur = data[it]
        if cur & 0x80:
            flag = 3
            if cur & 0x08:
                flag += 1
            if cur & 0x10:
                flag += 2
            if cur & 0x20:
                flag += 4
            if cur & 0x40:
                flag += 8
            it += 1
            if it >= n:
                break
            boff = data[it] + ((cur & 7) << 8) + 1
            if boff == 1:
                b = out[-1]
                for _ in range(flag):
                    out.append(b)
            else:
                for _ in range(flag):
                    out.append(out[-boff])
        elif cur & 0x40:
            it += 1
            if it + 1 >= n:
                break
            temp = data[it - 1] & 0x3F
            amount = data[it] + 3 + (temp << 8)
            it += 1
            val = data[it]
            for _ in range(amount + 1):
                out.append(val)
        else:
            gap = data[it]
        it += 1
    return bytes(out), expected, "lzp2"


def read_entry(bin_path, idx_path, num):
    idx = open(idx_path, "rb").read()
    if idx[:4] != b"SM4L":
        raise SystemExit("LINKDATA.IDX tidak valid (bukan SM4L)")
    off = 16 + num * 16
    if off + 16 > len(idx):
        raise SystemExit("entry %d di luar tabel IDX" % num)
    lba, _, flen = struct.unpack_from("<III", idx, off)
    start = lba * 2048
    with open(bin_path, "rb") as fh:
        fh.seek(start)
        return fh.read(flen)


# ----------------------------------------------------------------- PNG ------

def png_write(path, width, height, rgba):
    """PNG RGBA 8-bit tanpa dependensi."""
    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw += rgba[y * stride:(y + 1) * stride]

    def chunk(tag, payload):
        return (struct.pack(">I", len(payload)) + tag + payload
                + struct.pack(">I", zlib.crc32(tag + payload) & 0xFFFFFFFF))

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    with open(path, "wb") as fh:
        fh.write(b"\x89PNG\r\n\x1a\n")
        fh.write(chunk(b"IHDR", ihdr))
        fh.write(chunk(b"IDAT", zlib.compress(bytes(raw), 6)))
        fh.write(chunk(b"IEND", b""))


# ---------------------------------------------------------------- TIM2 ------

def find_tim2(data):
    return [m.start() for m in re.finditer(b"TIM2", data)]


def tim2_render(data, off):
    """Kembalikan (width, height, rgba_bytes, info) atau (None,...,alasan)."""
    if off + 64 > len(data):
        return None, None, None, "header terpotong"
    clut, ds = struct.unpack_from("<ii", data, off + 0x14)
    w, h = struct.unpack_from("<HH", data, off + 0x24)
    info = "%dx%d ds%d clut%d" % (w, h, ds, clut)
    if w <= 0 or h <= 0 or w > 2048 or h > 2048:
        return None, None, None, info
    if ds == w * h // 2:
        mode = 4
    elif ds == w * h:
        mode = 8
    elif ds == w * h * 4:
        mode = 32
    else:
        return None, None, None, info

    pal = [(0, 0, 0, 0)] * 256
    ppos = off + 64 + ds
    if 4 <= clut and ppos + clut <= len(data):
        cnt = min(256, clut // 4)
        for i in range(cnt):
            b, g, r, a = data[ppos + i * 4:ppos + i * 4 + 4]
            pal[i] = (0, 0, 0, 0) if (b == 0 and g == 0 and r == 0 and a == 0) else (r, g, b, 255)
    else:
        pal = [(i, i, i, 255) for i in range(256)]

    db = off + 64
    if db + ds > len(data):
        return None, None, None, info + " data-terpotong"
    out = bytearray(w * h * 4)
    p = 0
    if mode == 4:
        for i in range(w * h):
            byte = data[db + i // 2]
            idx = (byte >> 4) if (i % 2 == 0) else (byte & 15)
            r, g, b, a = pal[idx]
            out[p:p + 4] = bytes((r, g, b, a))
            p += 4
    elif mode == 8:
        for i in range(w * h):
            r, g, b, a = pal[data[db + i]]
            out[p:p + 4] = bytes((r, g, b, a))
            p += 4
    else:
        for i in range(w * h):
            b, g, r, a = data[db + i * 4:db + i * 4 + 4]
            out[p:p + 4] = bytes((r, g, b, a))
            p += 4
    return w, h, bytes(out), info


def sheet_write(path, sprites, bg=(40, 40, 40, 255), maxw=900):
    """Sprite ditumpuk ke bawah (seperti skrip 32), lebar maksimum maxw."""
    if not sprites:
        return None
    scale = min(1.0, maxw / max(s[0] for s in sprites))
    tiles = []
    for w, h, rgba in sprites:
        nw = max(1, int(w * scale))
        nh = max(1, int(h * scale))
        if scale != 1.0:
            buf = bytearray(nw * nh * 4)
            for y in range(nh):
                sy = min(h - 1, int(y / scale))
                for x in range(nw):
                    sx = min(w - 1, int(x / scale))
                    s = (sy * w + sx) * 4
                    d = (y * nw + x) * 4
                    buf[d:d + 4] = rgba[s:s + 4]
            tiles.append((nw, nh, bytes(buf)))
        else:
            tiles.append((w, h, rgba))
    gap = 6
    W = max(t[0] for t in tiles)
    H = sum(t[1] for t in tiles) + gap * len(tiles)
    canvas = bytearray(bytes(bg) * (W * H))
    y = 0
    for w, h, rgba in tiles:
        for row in range(h):
            src = row * w * 4
            dst = ((y + row) * W) * 4
            canvas[dst:dst + w * 4] = rgba[src:src + w * 4]
        y += h + gap
    png_write(path, W, H, bytes(canvas))
    return W, H


# ----------------------------------------------------------------- main -----

def cari_berkas(nama, maks=4000):
    """Cari nama berkas di folder sekarang dan subfolder (mis. hasil-03\\LINKDATA.BIN)."""
    if os.path.exists(nama):
        return nama
    n = 0
    for akar, _dirs, files in os.walk("."):
        n += 1
        if n > maks:
            break
        if nama in files:
            return os.path.join(akar, nama)
    return None


def main(argv=None):
    ap = argparse.ArgumentParser(description="Dekompres + render entry LINKDATA (LZP2/TIM2) ke PNG")
    ap.add_argument("--bin", default=None, help="LINKDATA.BIN (default: cari otomatis)")
    ap.add_argument("--idx", default=None, help="LINKDATA.IDX (default: cari otomatis)")
    ap.add_argument("--entry", nargs="+", type=int, default=[1462])
    ap.add_argument("--out", default="hasil-22")
    ap.add_argument("--dec-only", action="store_true", help="hanya dekompres, tanpa render TIM2")
    ap.add_argument("--from-file", metavar="BIN",
                    help="render langsung satu berkas (mis. hasil-19/entry_1462_dec.bin), tanpa IDX")
    args = ap.parse_args(argv)

    if not args.from_file:
        args.bin = args.bin or cari_berkas("LINKDATA.BIN")
        args.idx = args.idx or cari_berkas("LINKDATA.IDX")

    if not args.from_file and not (args.bin and args.idx and os.path.exists(args.bin) and os.path.exists(args.idx)):
        raise SystemExit("LINKDATA.BIN / LINKDATA.IDX tidak ditemukan.\n"
                         "Taruh berkas itu di folder ini, atau jalankan:\n"
                         "  python tools/render-entry.py --bin <path>LINKDATA.BIN --idx <path>LINKDATA.IDX --entry 1462\n"
                         "Atau render berkas hasil dekompres yang sudah ada:\n"
                         "  python tools/render-entry.py --from-file hasil-19\\entry_1462_dec.bin")
    os.makedirs(args.out, exist_ok=True)
    rep = []

    baca_entry = read_entry
    if args.from_file:
        if not os.path.exists(args.from_file):
            raise SystemExit("Tidak ada berkas: %s" % args.from_file)
        cached = open(args.from_file, "rb").read()
        args.entry = [int(re.sub(r"\D", "", os.path.basename(args.from_file)) or 0)]

        def baca_entry(_bin, _idx, _num, _raw=cached):  # type: ignore[misc]
            return _raw

    for num in args.entry:
        raw = baca_entry(args.bin, args.idx, num)
        tag = "entry_%04d" % num
        rep.append("=== %s: %d byte dibaca" % (tag, len(raw)))
        data, expected, kind = lzp2_decompress(raw)
        if data is None:
            data = raw
            rep.append("  bukan LZP2 → dipakai data mentah (%d byte)" % len(raw))
        else:
            rep.append("  LZP2 → %d byte (harap %s) %s"
                       % (len(data), expected, "COCOK" if expected == len(data) else "BEDA"))
            with open(os.path.join(args.out, tag + "_dec.bin"), "wb") as fh:
                fh.write(data)

        txt = data.decode("latin-1")
        hits = sorted(set(m.group(0) for m in re.finditer(r"[\x20-\x7E]{4,}", txt) if KW.search(m.group(0))))[:15]
        semua = [m.group(0) for m in re.finditer(r"[\x20-\x7E]{6,}", txt)][:12]
        offs = find_tim2(data)
        rep.append("  HEX: " + " ".join("%02X" % b for b in data[:64]))
        rep.append("  ASCII(>=6): %s" % (semua if semua else "tidak ada"))
        rep.append("  byte unik: %d/256, nol: %.1f%%"
                   % (len(set(data)), 100.0 * data.count(0) / max(1, len(data))))
        rep.append("  TIM2: %d header%s" % (len(offs), ("" if not offs else " @ " + ", ".join(str(o) for o in offs[:10]))))
        for h in hits:
            rep.append("  STR: %s" % h)

        if args.dec_only:
            continue

        sprites = []
        for i, off in enumerate(offs):
            w, h, rgba, info = tim2_render(data, off)
            if w is None:
                rep.append("  sprite %d @ %d: LEWAT (%s)" % (i, off, info))
                continue
            rep.append("  sprite %d @ %d: %s" % (i, off, info))
            one = os.path.join(args.out, "e%04d-%02d.png" % (num, i))
            png_write(one, w, h, rgba)
            sprites.append((w, h, rgba))
        sh = sheet_write(os.path.join(args.out, tag + "_sheet.png"), sprites)
        if sh:
            rep.append("  sheet: %dx%d (%d sprite)" % (sh[0], sh[1], len(sprites)))
        print("%s: TIM2 %d, %d PNG" % (tag, len(offs), len(sprites)))

    with open(os.path.join(args.out, "laporan.txt"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(rep) + "\n")
    print("\n".join(rep))
    print("\nSELESAI. Hasil di %s" % args.out)


if __name__ == "__main__":
    sys.exit(main())
