#!/usr/bin/env python3
"""Synthesize crisp, bouncy 4399-arcade WAV SFX variants, 3-stage boost audio,
final-10s heartbeat, and distinct Lobby + Arena looping BGMs for Snake Arena."""
import math
import os
import random
import struct
import wave

OUT_DIR = os.path.join(os.path.dirname(__file__), "audio")
os.makedirs(OUT_DIR, exist_ok=True)
SR = 22050


def write_wav(name: str, samples: list[float]) -> None:
    path = os.path.join(OUT_DIR, name)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        raw = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s))
            raw.extend(struct.pack("<h", int(v * 32767.0)))
        wf.writeframes(bytes(raw))


def gen_eat_variants() -> None:
    # 3 crisp Q-bouncy marimba/bubble pop variants to prevent ear fatigue
    base_freqs = [660.0, 740.0, 830.0]
    for idx, f0 in enumerate(base_freqs, start=1):
        dur = 0.075
        n = int(SR * dur)
        out = []
        for i in range(n):
            t = i / SR
            env = math.sin(min(1.0, t / 0.006) * math.pi * 0.5) * math.exp(-t * 42.0)
            f = f0 + 340.0 * (t / dur)
            s = (math.sin(2 * math.pi * f * t) + 0.30 * math.sin(2 * math.pi * f * 2.0 * t)) * env * 0.48
            out.append(s)
        write_wav(f"eat_{idx}.wav", out)


def gen_eat_big() -> None:
    dur = 0.17
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        env = math.sin(min(1.0, t / 0.008) * math.pi * 0.5) * math.exp(-t * 16.0)
        f1 = 523.25 if t < 0.065 else 880.0
        sub = math.sin(2 * math.pi * 220.0 * t) * math.exp(-t * 28.0) * 0.32
        s = (math.sin(2 * math.pi * f1 * t) + 0.38 * math.sin(2 * math.pi * f1 * 1.5 * t)) * env * 0.58 + sub
        out.append(s)
    write_wav("eat_big.wav", out)


def gen_boost_3stage() -> None:
    # Stage 1: Crisp ignition whoosh
    dur = 0.15
    n = int(SR * dur)
    rng = random.Random(7)
    lp = 0.0
    out = []
    for i in range(n):
        t = i / SR
        env = math.sin(min(1.0, t / 0.02) * math.pi * 0.5) * math.exp(-t * 14.0) * 0.45
        lp = lp * 0.80 + rng.uniform(-1.0, 1.0) * 0.20
        tone = math.sin(2 * math.pi * (240.0 + 380.0 * t / dur) * t) * 0.35
        out.append((lp + tone) * env)
    write_wav("boost_start.wav", out)

    # Stage 2: Smooth seamless continuous jet hum (~0.8s loop)
    dur_l = 0.8
    nl = int(SR * dur_l)
    lp = 0.0
    out_l = []
    for i in range(nl):
        t = i / SR
        lp = lp * 0.88 + rng.uniform(-1.0, 1.0) * 0.12
        hum = math.sin(2 * math.pi * 165.0 * t) * 0.22 + math.sin(2 * math.pi * 330.0 * t) * 0.08
        mod = 0.85 + 0.15 * math.sin(2 * math.pi * 5.0 * t)
        fade = 1.0
        if i < 200:
            fade = i / 200.0
        elif i > nl - 200:
            fade = (nl - i) / 200.0
        out_l.append((lp * 0.55 + hum) * 0.26 * mod * fade)
    write_wav("boost_loop.wav", out_l)

    # Stage 3: Soft release brake whoosh
    dur_e = 0.12
    ne = int(SR * dur_e)
    lp = 0.0
    out_e = []
    for i in range(ne):
        t = i / SR
        env = math.exp(-t * 24.0) * 0.30
        lp = lp * 0.86 + rng.uniform(-1.0, 1.0) * 0.14
        tone = math.sin(2 * math.pi * (280.0 - 160.0 * t / dur_e) * t) * 0.25
        out_e.append((lp + tone) * env)
    write_wav("boost_end.wav", out_e)


def gen_countdown_tick() -> None:
    dur = 0.11
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        env = math.exp(-t * 32.0)
        s = (math.sin(2 * math.pi * 920.0 * t) * 0.45 + math.sin(2 * math.pi * 180.0 * t) * 0.40) * env
        out.append(s)
    write_wav("countdown_tick.wav", out)


def gen_powerup() -> None:
    notes = [523.25, 659.25, 783.99, 1046.5]
    dur = 0.36
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        idx = min(len(notes) - 1, int(t / 0.08))
        lt = t - idx * 0.08
        f = notes[idx]
        env = math.exp(-lt * 12.0) * math.exp(-t * 2.5)
        s = (math.sin(2 * math.pi * f * t) + 0.35 * math.sin(2 * math.pi * f * 2.0 * t)) * env * 0.55
        out.append(s)
    write_wav("powerup.wav", out)


def gen_kill() -> None:
    dur = 0.40
    n = int(SR * dur)
    rng = random.Random(19)
    out = []
    for i in range(n):
        t = i / SR
        f_sub = 148.0 * math.exp(-t * 14.0) + 44.0
        sub = math.sin(2 * math.pi * f_sub * t) * math.exp(-t * 11.0) * 0.72
        burst = rng.uniform(-1.0, 1.0) * math.exp(-t * 24.0) * 0.24
        chime_f = 880.0 if t < 0.10 else (1174.66 if t < 0.20 else 1567.98)
        chime = math.sin(2 * math.pi * chime_f * t) * math.exp(-max(0.0, t - 0.02) * 8.5) * 0.36
        out.append(sub + burst + chime)
    write_wav("kill.wav", out)


def gen_death() -> None:
    dur = 0.48
    n = int(SR * dur)
    rng = random.Random(31)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        freq = 360.0 * math.exp(-t * 4.2) + 55.0
        phase += 2 * math.pi * freq / SR
        env = math.exp(-t * 4.8)
        saw = (2.0 * ((phase / (2 * math.pi)) % 1.0) - 1.0) * 0.45
        noise = rng.uniform(-1.0, 1.0) * math.exp(-t * 9.0) * 0.28
        out.append((saw + noise) * env)
    write_wav("death.wav", out)


def gen_shop_buy() -> None:
    dur = 0.28
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        f = 783.99 if t < 0.10 else 1174.66
        env = math.exp(-(t if t < 0.10 else t - 0.10) * 14.0)
        s = (math.sin(2 * math.pi * f * t) + 0.3 * math.sin(2 * math.pi * f * 2.0 * t)) * env * 0.55
        out.append(s)
    write_wav("shop_buy.wav", out)


def gen_victory() -> None:
    chords = [(523.25, 659.25, 783.99), (587.33, 739.99, 880.0), (659.25, 783.99, 1046.5), (783.99, 1046.5, 1318.5)]
    dur = 0.72
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        idx = min(len(chords) - 1, int(t / 0.16))
        lt = t - idx * 0.16
        env = math.exp(-lt * 5.0) * (1.0 - max(0.0, (t - 0.62) / 0.10))
        s = sum(math.sin(2 * math.pi * f * t) for f in chords[idx]) / 3.0
        out.append(s * env * 0.62)
    write_wav("victory.wav", out)


def gen_bgm_lobby() -> None:
    # Breezy, playful 112 BPM 16-beat marimba/chime lounge loop (~8.57s)
    bpm = 112.0
    beat = 60.0 / bpm
    total_beats = 16
    dur = total_beats * beat
    n = int(SR * dur)
    chords = [
        (261.63, 329.63, 392.0),  # C
        (220.0, 261.63, 329.63),  # Am
        (174.61, 220.0, 261.63),  # F
        (196.0, 246.94, 293.66),  # G
    ]
    mel = [523.25, 659.25, 783.99, 659.25, 587.33, 523.25, 440.0, 523.25,
           349.23, 440.0, 523.25, 440.0, 392.0, 493.88, 587.33, 493.88]
    out = []
    for i in range(n):
        t = i / SR
        bpos = t / beat
        b_idx = int(bpos) % 16
        b_frac = bpos - math.floor(bpos)
        ch = chords[(b_idx // 4) % 4]
        pad = sum(math.sin(2 * math.pi * f * t) for f in ch) * 0.055
        mf = mel[b_idx]
        m_env = math.exp(-b_frac * 5.2)
        marimba = (math.sin(2 * math.pi * mf * t) + 0.25 * math.sin(2 * math.pi * mf * 2.0 * t)) * m_env * 0.16
        fade = 1.0
        if i < 240:
            fade = i / 240.0
        elif i > n - 240:
            fade = (n - i) / 240.0
        out.append((pad + marimba) * fade)
    write_wav("bgm_lobby.wav", out)


def gen_bgm_arena() -> None:
    # Upbeat 130 BPM 32-beat (14.7s) energetic arcade groove with variation
    bpm = 130.0
    beat = 60.0 / bpm
    total_beats = 32
    dur = total_beats * beat
    n = int(SR * dur)
    bass_prog = [110.0, 110.0, 130.81, 146.83, 98.0, 98.0, 130.81, 123.47,
                 110.0, 130.81, 146.83, 164.81, 130.81, 123.47, 98.0, 110.0]
    arp_a = [440.0, 523.25, 659.25, 523.25, 440.0, 523.25, 659.25, 783.99,
             392.0, 493.88, 587.33, 493.88, 523.25, 659.25, 783.99, 659.25]
    arp_b = [523.25, 659.25, 783.99, 880.0, 783.99, 659.25, 587.33, 659.25,
             440.0, 523.25, 659.25, 783.99, 659.25, 587.33, 493.88, 440.0]
    out = []
    for i in range(n):
        t = i / SR
        bpos = t / beat
        b_idx = int(bpos) % 32
        b_frac = bpos - math.floor(bpos)

        bf = bass_prog[(b_idx // 2) % len(bass_prog)]
        b_env = math.exp(-b_frac * 4.6)
        bass = (math.sin(2 * math.pi * bf * t) + 0.30 * math.sin(2 * math.pi * bf * 2.0 * t)) * b_env * 0.22

        k_env = math.exp(-b_frac * 18.0)
        kick = math.sin(2 * math.pi * (112.0 * math.exp(-b_frac * 12.0) + 42.0) * (b_frac * beat)) * k_env * 0.24

        seq = arp_a if b_idx < 16 else arp_b
        s16 = int(bpos * 2.0) % len(seq)
        s16_frac = (bpos * 2.0) - math.floor(bpos * 2.0)
        af = seq[s16]
        a_env = math.exp(-s16_frac * 6.8)
        arp = math.sin(2 * math.pi * af * t) * a_env * 0.13

        pad = (math.sin(2 * math.pi * bf * 2.0 * t) + math.sin(2 * math.pi * bf * 3.0 * t)) * 0.045
        fade = 1.0
        if i < 260:
            fade = i / 260.0
        elif i > n - 260:
            fade = (n - i) / 260.0
        out.append((bass + kick + arp + pad) * fade)
    write_wav("bgm_arena.wav", out)


if __name__ == "__main__":
    gen_eat_variants()
    gen_eat_big()
    gen_boost_3stage()
    gen_countdown_tick()
    gen_powerup()
    gen_kill()
    gen_death()
    gen_shop_buy()
    gen_victory()
    gen_bgm_lobby()
    gen_bgm_arena()
    print("Generated 15 layered Snake Arena WAV files cleanly.")
