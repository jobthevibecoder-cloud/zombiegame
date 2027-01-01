"""Generate original, seamless surface maps for Kijani Ward."""
import math
import random
import struct
import zlib
from pathlib import Path

SIZE = 256
OUT = Path(__file__).resolve().parents[1] / "assets" / "materials"


def noise_layer(cells, seed):
    rng = random.Random(seed)
    grid = [[rng.random() for _ in range(cells)] for _ in range(cells)]
    values = []
    for y in range(SIZE):
        gy = y * cells / SIZE
        iy, fy = int(gy), gy % 1
        fy = fy * fy * (3 - 2 * fy)
        for x in range(SIZE):
            gx = x * cells / SIZE
            ix, fx = int(gx), gx % 1
            fx = fx * fx * (3 - 2 * fx)
            a = grid[iy % cells][ix % cells] * (1 - fx) + grid[iy % cells][(ix + 1) % cells] * fx
            b = grid[(iy + 1) % cells][ix % cells] * (1 - fx) + grid[(iy + 1) % cells][(ix + 1) % cells] * fx
            values.append(a * (1 - fy) + b * fy)
    return values


def write_png(path, pixels):
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff)
    rows = b"".join(b"\x00" + bytes(pixels[y * SIZE * 3:(y + 1) * SIZE * 3]) for y in range(SIZE))
    header = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))


def generate(name, asphalt):
    broad = noise_layer(4, 17 if asphalt else 31)
    medium = noise_layer(24, 23)
    fine = noise_layer(96, 41)
    rng = random.Random(82 if asphalt else 91)
    height, color = [], []
    for i in range(SIZE * SIZE):
        grain = rng.random()
        if asphalt:
            h = 0.12 * broad[i] + 0.18 * medium[i] + 0.38 * fine[i] + 0.32 * grain
            value = 0.73 + 0.23 * h + (0.08 if grain > 0.97 else 0.0)
        else:
            h = 0.45 * broad[i] + 0.25 * medium[i] + 0.20 * fine[i] + 0.10 * grain
            value = 0.73 + 0.25 * h - (0.12 if grain < 0.025 else 0.0)
        height.append(h)
        c = max(0, min(255, round(value * 255)))
        color.extend((c, c, c))
    normal = []
    for y in range(SIZE):
        for x in range(SIZE):
            dx = (height[y * SIZE + (x + 1) % SIZE] - height[y * SIZE + (x - 1) % SIZE]) * 1.8
            dy = (height[((y + 1) % SIZE) * SIZE + x] - height[((y - 1) % SIZE) * SIZE + x]) * 1.8
            length = math.sqrt(dx * dx + dy * dy + 1)
            normal.extend(round((v / length * 0.5 + 0.5) * 255) for v in (-dx, dy, 1))
    write_png(OUT / (name + "_color.png"), color)
    write_png(OUT / (name + "_normal.png"), normal)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    generate("concrete", False)
    generate("asphalt", True)
