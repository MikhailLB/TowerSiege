#!/usr/bin/env python3
"""Procedural SFX/BGM generator for Tower Siege.

Pure stdlib (wave + math) so it runs anywhere without numpy. Produces short,
punchy 16-bit mono WAV clips used by AudioService, plus a couple of gentle
looping music beds. The aesthetic: warm, cartoonish, "construction toy" feel
matching the painted assets.
"""
import math
import os
import struct
import wave

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sfx")
os.makedirs(OUT, exist_ok=True)


def _write(name, samples):
    path = os.path.join(OUT, name)
    # Soft-clip + normalise to avoid harsh clipping.
    peak = max(1e-9, max(abs(s) for s in samples))
    norm = 0.92 / peak if peak > 0.92 else 1.0
    with wave.open(path, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s * norm))
            frames += struct.pack("<h", int(v * 32767))
        w.writeframes(bytes(frames))
    print("wrote", name, f"{len(samples)/SR:.2f}s")


def env(i, n, attack=0.01, release=0.2):
    t = i / SR
    dur = n / SR
    a = min(1.0, t / attack) if attack > 0 else 1.0
    rt = dur - release
    r = 1.0 if t < rt else max(0.0, 1.0 - (t - rt) / release)
    return a * r


def tone(freq, dur, vol=0.5, attack=0.01, release=0.15, kind="sine", detune=0.0):
    n = int(dur * SR)
    out = []
    for i in range(n):
        t = i / SR
        f = freq * (1.0 + detune * math.sin(2 * math.pi * 5 * t))
        ph = 2 * math.pi * f * t
        if kind == "sine":
            s = math.sin(ph)
        elif kind == "tri":
            s = 2 / math.pi * math.asin(math.sin(ph))
        elif kind == "square":
            s = 1.0 if math.sin(ph) >= 0 else -1.0
        elif kind == "saw":
            s = 2 * (t * f - math.floor(0.5 + t * f))
        else:
            s = math.sin(ph)
        out.append(s * vol * env(i, n, attack, release))
    return out


def noise(dur, vol=0.5, attack=0.001, release=0.1, lp=0.0):
    import random
    n = int(dur * SR)
    out = []
    prev = 0.0
    rnd = random.Random(7)
    for i in range(n):
        x = rnd.uniform(-1, 1)
        if lp > 0:
            x = prev + (x - prev) * lp
            prev = x
        out.append(x * vol * env(i, n, attack, release))
    return out


def mix(*layers):
    n = max(len(l) for l in layers)
    out = [0.0] * n
    for l in layers:
        for i, s in enumerate(l):
            out[i] += s
    return out


def seq(*parts):
    out = []
    for p in parts:
        out += p
    return out


def silence(dur):
    return [0.0] * int(dur * SR)


# --- UI click: short, soft, woody -----------------------------------------
_write("button_click.wav", mix(
    tone(660, 0.06, vol=0.4, attack=0.002, release=0.05, kind="tri"),
    tone(990, 0.05, vol=0.2, attack=0.002, release=0.04, kind="sine"),
    noise(0.03, vol=0.12, lp=0.3),
))

# --- Block place: a satisfying wooden "tk-thunk" ---------------------------
_write("block_place.wav", mix(
    tone(180, 0.18, vol=0.6, attack=0.002, release=0.16, kind="tri"),
    tone(90, 0.22, vol=0.5, attack=0.002, release=0.2, kind="sine"),
    noise(0.08, vol=0.35, lp=0.25),
))

# --- Success ding (per successful floor): bright rising two-note -----------
_write("success.wav", mix(
    seq(tone(880, 0.09, vol=0.45, release=0.06, kind="tri"),
        tone(1320, 0.16, vol=0.45, release=0.12, kind="tri")),
    seq(silence(0.04), tone(1760, 0.14, vol=0.2, release=0.12, kind="sine")),
))

# --- Cash out: happy ascending arpeggio + shimmer --------------------------
_write("cashout.wav", seq(
    tone(523, 0.10, vol=0.42, release=0.07, kind="tri"),
    tone(659, 0.10, vol=0.42, release=0.07, kind="tri"),
    tone(784, 0.10, vol=0.42, release=0.07, kind="tri"),
    mix(tone(1047, 0.30, vol=0.5, release=0.26, kind="tri"),
        tone(1568, 0.30, vol=0.18, release=0.26, kind="sine")),
))

# --- Coin pickup: classic short two-tone bling ----------------------------
_write("coin.wav", seq(
    tone(988, 0.05, vol=0.4, release=0.03, kind="square"),
    tone(1319, 0.18, vol=0.4, release=0.15, kind="square"),
))

# --- Fail / bust: descending wobble + thud --------------------------------
_write("fail.wav", mix(
    seq(tone(440, 0.12, vol=0.45, release=0.08, kind="saw"),
        tone(330, 0.12, vol=0.45, release=0.08, kind="saw"),
        tone(220, 0.26, vol=0.5, release=0.22, kind="saw", detune=0.04)),
    seq(silence(0.18), noise(0.22, vol=0.4, lp=0.18)),
))

# --- Level up: little fanfare ---------------------------------------------
_write("level_up.wav", seq(
    tone(523, 0.10, vol=0.4, release=0.06, kind="tri"),
    tone(784, 0.10, vol=0.4, release=0.06, kind="tri"),
    tone(1047, 0.10, vol=0.4, release=0.06, kind="tri"),
    mix(tone(1319, 0.40, vol=0.5, release=0.34, kind="tri"),
        tone(1047, 0.40, vol=0.25, release=0.34, kind="sine")),
))


# --- Looping music beds ----------------------------------------------------
def pad_loop(name, root, prog, bar=1.6, bright=0.18):
    """Gentle chord pad arpeggio loop. `prog` is a list of semitone chord roots."""
    out = []
    for step in prog:
        f = root * (2 ** (step / 12.0))
        chord = mix(
            tone(f, bar, vol=0.16, attack=0.08, release=bar * 0.5, kind="sine"),
            tone(f * 1.5, bar, vol=0.10, attack=0.12, release=bar * 0.5, kind="sine"),
            tone(f * 2.0, bar, vol=bright * 0.5, attack=0.15, release=bar * 0.5, kind="tri"),
        )
        # soft arpeggio pluck on top
        pluck = seq(
            silence(bar * 0.0), tone(f * 2, bar * 0.25, vol=0.10, release=bar * 0.2, kind="tri"),
            tone(f * 3, bar * 0.25, vol=0.08, release=bar * 0.2, kind="tri"),
            tone(f * 2.5, bar * 0.25, vol=0.08, release=bar * 0.2, kind="tri"),
            tone(f * 4, bar * 0.25, vol=0.06, release=bar * 0.2, kind="tri"),
        )
        out += mix(chord, pluck[:len(chord)] + [0.0] * max(0, len(chord) - len(pluck)))
    _write(name, out)


# Calm menu bed (C major-ish: I - vi - IV - V)
pad_loop("bgm_menu.wav", 196.0, [0, -3, -7, 2], bar=1.8, bright=0.12)
# Slightly more energetic gameplay bed
pad_loop("bgm_game.wav", 220.0, [0, 5, -2, 3], bar=1.4, bright=0.22)

print("done")
