#!/usr/bin/env python3
"""Deterministic CC0 pixel-art sprite & retro WAV SFX generator for Gold Miner Classic."""
import math
import os
import struct
import wave
import zlib

BASE = os.path.dirname(os.path.abspath(__file__))
SPRITES = os.path.join(BASE, "sprites")
AUDIO = os.path.join(BASE, "audio")


def write_png(path, w, h, pixels):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            raw.extend(pixels[y][x])

    def chunk(tag, data):
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    data = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )
    with open(path, "wb") as f:
        f.write(data)


def blank(w, h):
    return [[(0, 0, 0, 0) for _ in range(w)] for _ in range(h)]


def fill_rect(px, x0, y0, x1, y1, color):
    h, w = len(px), len(px[0])
    for y in range(max(0, y0), min(h, y1)):
        for x in range(max(0, x0), min(w, x1)):
            px[y][x] = color


def make_nugget(size, base_col, hi_col, lo_col, outline_col, seed_freq=3.0):
    px = blank(size, size)
    cx = (size - 1) / 2.0
    cy = (size - 1) / 2.0
    r0 = size * 0.43
    for y in range(size):
        for x in range(size):
            dx, dy = x - cx, y - cy
            ang = math.atan2(dy, dx)
            # Faceted organic nugget silhouette
            rad = r0 * (1.0 + 0.11 * math.sin(ang * seed_freq + 0.7) + 0.07 * math.cos(ang * 5.0 - 0.4))
            d = math.hypot(dx, dy)
            if d <= rad:
                if d > rad - 2.2:
                    px[y][x] = outline_col
                elif dx + dy < -r0 * 0.35:
                    px[y][x] = hi_col
                elif dx + dy > r0 * 0.42:
                    px[y][x] = lo_col
                else:
                    px[y][x] = base_col
    # Crisp glint
    gx, gy = int(size * 0.33), int(size * 0.31)
    fill_rect(px, gx, gy, gx + max(2, size // 12), gy + max(2, size // 12), (255, 255, 235, 255))
    return px


def make_diamond(size=28):
    px = blank(size, size)
    cx = (size - 1) / 2.0
    cy = (size - 1) / 2.0
    r = size * 0.44
    for y in range(size):
        for x in range(size):
            dx, dy = abs(x - cx), abs(y - cy)
            # Classic faceted gem silhouette (wider top crown, sharp bottom)
            dist = dx * 1.05 + dy * 0.95
            if y < cy - r * 0.45:
                continue
            if dist <= r:
                if dist > r - 2.0 or y < cy - r * 0.45 + 1.5:
                    px[y][x] = (32, 118, 178, 255)
                elif x < cx and y < cy:
                    px[y][x] = (230, 252, 255, 255)
                elif y < cy:
                    px[y][x] = (135, 234, 255, 255)
                elif x < cx:
                    px[y][x] = (88, 206, 245, 255)
                else:
                    px[y][x] = (54, 166, 224, 255)
    return px


def make_tnt(size=40):
    px = blank(size, size)
    fill_rect(px, 4, 4, size - 4, size - 4, (110, 26, 22, 255))
    fill_rect(px, 6, 6, size - 6, size - 6, (206, 48, 38, 255))
    # Wooden slats
    fill_rect(px, 6, 13, size - 6, 27, (242, 208, 72, 255))
    fill_rect(px, 6, 13, size - 6, 15, (110, 26, 22, 255))
    fill_rect(px, 6, 25, size - 6, 27, (110, 26, 22, 255))
    # Corner rivets
    for rx in (8, size - 11):
        for ry in (8, size - 11):
            fill_rect(px, rx, ry, rx + 3, ry + 3, (64, 52, 48, 255))
    # Pixel "TNT" letters in dark brown
    ink = (56, 18, 14, 255)
    # T
    fill_rect(px, 10, 17, 16, 19, ink)
    fill_rect(px, 12, 19, 14, 24, ink)
    # N
    fill_rect(px, 17, 17, 19, 24, ink)
    fill_rect(px, 21, 17, 23, 24, ink)
    fill_rect(px, 19, 19, 21, 21, ink)
    # T
    fill_rect(px, 24, 17, 30, 19, ink)
    fill_rect(px, 26, 19, 28, 24, ink)
    return px


def make_miner(size=48):
    px = blank(size, size)
    # Yellow miner hard hat + brim
    fill_rect(px, 12, 4, 36, 14, (244, 196, 48, 255))
    fill_rect(px, 8, 12, 40, 16, (212, 152, 28, 255))
    fill_rect(px, 21, 6, 27, 11, (255, 250, 210, 255))  # headlamp
    # Face & beard
    fill_rect(px, 14, 16, 34, 28, (242, 194, 156, 255))
    fill_rect(px, 18, 19, 21, 22, (36, 28, 24, 255))  # left eye
    fill_rect(px, 27, 19, 30, 22, (36, 28, 24, 255))  # right eye
    fill_rect(px, 14, 24, 34, 31, (198, 198, 206, 255))  # bushy beard
    fill_rect(px, 18, 28, 30, 33, (176, 176, 186, 255))
    # Red plaid shirt & blue overalls
    fill_rect(px, 10, 31, 38, 44, (196, 52, 46, 255))
    fill_rect(px, 15, 33, 33, 46, (52, 102, 172, 255))
    fill_rect(px, 16, 31, 20, 36, (52, 102, 172, 255))
    fill_rect(px, 28, 31, 32, 36, (52, 102, 172, 255))
    # Winch wheel beside miner
    fill_rect(px, 18, 38, 30, 47, (92, 96, 108, 255))
    fill_rect(px, 21, 40, 27, 45, (232, 188, 66, 255))
    return px


def make_claw(closed=False, size=32):
    px = blank(size, size)
    steel = (196, 206, 220, 255)
    dark = (74, 82, 96, 255)
    hi = (238, 244, 252, 255)
    # Top hub
    fill_rect(px, 12, 1, 20, 8, dark)
    fill_rect(px, 14, 2, 18, 7, hi)
    # Two prongs curving downward
    spread = 0.45 if closed else 0.92
    for step in range(16):
        t = step / 15.0
        y = int(7 + t * 20)
        offset = int(math.sin(t * math.pi * 0.85) * 11 * spread + 3 * (1.0 - t))
        for side in (-1, 1):
            x = int(16 + side * offset)
            fill_rect(px, x - 2, y - 1, x + 2, y + 2, dark)
            fill_rect(px, x - 1, y, x + 1, y + 1, steel)
    return px


def make_strength_icon(size=32):
    px = blank(size, size)
    # Bottle neck & cork
    fill_rect(px, 12, 3, 20, 7, (176, 124, 68, 255))
    fill_rect(px, 11, 7, 21, 11, (210, 232, 245, 255))
    # Potion flask
    for y in range(11, 29):
        for x in range(6, 26):
            d = math.hypot(x - 15.5, y - 20.5)
            if d <= 9.5:
                if d > 7.6:
                    px[y][x] = (72, 92, 112, 255)
                elif y >= 17:
                    px[y][x] = (232, 54, 72, 255)
                else:
                    px[y][x] = (210, 235, 248, 255)
    fill_rect(px, 10, 18, 13, 22, (255, 160, 170, 255))
    return px


def make_dynamite_icon(size=32):
    px = blank(size, size)
    # Red stick bundle
    fill_rect(px, 10, 10, 22, 28, (120, 24, 20, 255))
    fill_rect(px, 11, 11, 16, 27, (224, 48, 38, 255))
    fill_rect(px, 16, 11, 21, 27, (196, 38, 30, 255))
    # Tape bands
    fill_rect(px, 10, 14, 22, 17, (44, 42, 48, 255))
    fill_rect(px, 10, 22, 22, 25, (44, 42, 48, 255))
    # Fuse + bright spark
    fill_rect(px, 15, 5, 17, 10, (196, 172, 128, 255))
    fill_rect(px, 14, 2, 19, 6, (255, 216, 62, 255))
    fill_rect(px, 15, 3, 18, 5, (255, 255, 235, 255))
    return px


def write_wav(path, duration, fn, sr=22050):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    n = int(sr * duration)
    frames = bytearray()
    for i in range(n):
        t = i / sr
        env = max(0.0, 1.0 - t / duration)
        val = max(-1.0, min(1.0, fn(t, env)))
        frames.extend(struct.pack("<h", int(val * 26000)))
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(bytes(frames))


def main():
    write_png(os.path.join(SPRITES, "miner.png"), 48, 48, make_miner(48))
    write_png(os.path.join(SPRITES, "claw_open.png"), 32, 32, make_claw(False, 32))
    write_png(os.path.join(SPRITES, "claw_closed.png"), 32, 32, make_claw(True, 32))
    write_png(
        os.path.join(SPRITES, "gold_big.png"),
        56,
        56,
        make_nugget(56, (245, 194, 42, 255), (255, 232, 118, 255), (192, 134, 18, 255), (118, 76, 10, 255), 3.0),
    )
    write_png(
        os.path.join(SPRITES, "gold_med.png"),
        40,
        40,
        make_nugget(40, (245, 194, 42, 255), (255, 232, 118, 255), (192, 134, 18, 255), (118, 76, 10, 255), 4.0),
    )
    write_png(
        os.path.join(SPRITES, "gold_small.png"),
        28,
        28,
        make_nugget(28, (248, 204, 56, 255), (255, 238, 140, 255), (196, 138, 20, 255), (118, 76, 10, 255), 3.0),
    )
    write_png(
        os.path.join(SPRITES, "stone.png"),
        48,
        48,
        make_nugget(48, (124, 130, 142, 255), (164, 170, 182, 255), (84, 88, 98, 255), (46, 48, 56, 255), 5.0),
    )
    write_png(os.path.join(SPRITES, "diamond.png"), 28, 28, make_diamond(28))
    write_png(os.path.join(SPRITES, "tnt.png"), 40, 40, make_tnt(40))
    write_png(os.path.join(SPRITES, "icon_strength.png"), 32, 32, make_strength_icon(32))
    write_png(os.path.join(SPRITES, "icon_dynamite.png"), 32, 32, make_dynamite_icon(32))

    # Retro CC0 sound effects
    write_wav(
        os.path.join(AUDIO, "launch.wav"),
        0.16,
        lambda t, e: 0.45 * e * math.sin(2 * math.pi * (520 - 240 * t) * t),
    )
    write_wav(
        os.path.join(AUDIO, "grab.wav"),
        0.12,
        lambda t, e: 0.6 * e * math.sin(2 * math.pi * (160 - 60 * t) * t),
    )
    write_wav(
        os.path.join(AUDIO, "cash.wav"),
        0.28,
        lambda t, e: 0.5 * e * math.sin(2 * math.pi * (880 if t < 0.1 else 1320) * t),
    )
    write_wav(
        os.path.join(AUDIO, "boom.wav"),
        0.35,
        lambda t, e: 0.7 * (e ** 1.5) * math.sin(2 * math.pi * (95 * (1 - t)) * t + 8.0 * math.sin(913 * t)),
    )
    write_wav(
        os.path.join(AUDIO, "shop_buy.wav"),
        0.22,
        lambda t, e: 0.5 * e * math.sin(2 * math.pi * (660 if t < 0.08 else 990) * t),
    )
    print("Generated 11 CC0 sprites and 5 retro WAV SFX in examples/gold-miner/assets/.")


if __name__ == "__main__":
    main()
