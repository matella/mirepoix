"""Generates warm Terracotta & Alabaster Linen editorial icons for Mirepoix
(Android mipmap densities + Web icons & favicon) using pure Python stdlib."""
import math
import pathlib
import struct
import zlib


def write_png(path: pathlib.Path, size: int) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    bg = (0xB8, 0x4A, 0x2E, 255)      # Terracotta
    linen = (0xFA, 0xF6, 0xF0, 255)   # Warm Alabaster Linen
    rose = (0xE9, 0xC9, 0xB8, 255)    # Soft Clay Ring

    cx = (size - 1) / 2.0
    cy = (size - 1) / 2.0
    outer_r = size * 0.34
    inner_r = size * 0.285
    mid_r = size * 0.21
    stroke = max(1.4, size * 0.032)

    rows = []
    for y in range(size):
        row = bytearray([0])  # filter type 0
        for x in range(size):
            dx = x - cx
            dy = y - cy
            d = math.hypot(dx, dy)
            px = bg

            # Outer stoneware plate ring (linen)
            if abs(d - outer_r) <= stroke * 0.65:
                px = linen
            # Inner fine plate rim (soft clay)
            elif abs(d - mid_r) <= stroke * 0.42:
                px = rose
            # Subtle botanical leaf / spoon stem in center
            elif d < inner_r:
                # Minimal geometric "M" monogram bars
                nx = dx / (size * 0.16)
                ny = dy / (size * 0.16)
                if abs(nx) <= 0.95 and abs(ny) <= 0.78:
                    left_stem = abs(nx + 0.72) <= 0.17
                    right_stem = abs(nx - 0.72) <= 0.17
                    left_diag = nx <= 0.05 and nx >= -0.78 and abs(ny - (nx * 1.15 + 0.32)) <= 0.18
                    right_diag = nx >= -0.05 and nx <= 0.78 and abs(ny - (-nx * 1.15 + 0.32)) <= 0.18
                    if left_stem or right_stem or left_diag or right_diag:
                        px = linen

            row.extend(px)
        rows.append(bytes(row))

    raw = b"".join(rows)

    def chunk(tag: bytes, data: bytes) -> bytes:
        return (
            struct.pack("!I", len(data))
            + tag
            + data
            + struct.pack("!I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    ihdr = struct.pack("!IIBBBBB", size, size, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def main() -> None:
    root = pathlib.Path(__file__).resolve().parent.parent
    targets = {
        root / "android/app/src/main/res/mipmap-mdpi/ic_launcher.png": 48,
        root / "android/app/src/main/res/mipmap-hdpi/ic_launcher.png": 72,
        root / "android/app/src/main/res/mipmap-xhdpi/ic_launcher.png": 96,
        root / "android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png": 144,
        root / "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png": 192,
        root / "web/favicon.png": 64,
        root / "web/icons/Icon-192.png": 192,
        root / "web/icons/Icon-512.png": 512,
        root / "web/icons/Icon-maskable-192.png": 192,
        root / "web/icons/Icon-maskable-512.png": 512,
    }
    for path, size in targets.items():
        write_png(path, size)
    print(f"Generated {len(targets)} Mirepoix icons.")


if __name__ == "__main__":
    main()
