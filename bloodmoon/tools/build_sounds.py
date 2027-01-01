#!/usr/bin/env python3
"""Makes every sound in the game out of nothing: no recordings, so nobody's licence.

    python3 tools/build_sounds.py [part of a name ...]

Needs numpy, scipy and ffmpeg. Short sounds become .wav, loops and music .ogg, all in
assets/sounds. A number at the end of a name (step_wood_2) is one of several takes, and the
game picks between them.
"""
import subprocess
import sys
import wave
import zlib
from pathlib import Path

import numpy as np
from scipy import signal

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"
rng = np.random.default_rng(1)


# ------------------------------------------------------------------ building blocks

def t(length):
    return np.arange(int(length * RATE)) / RATE


def noise(length):
    return rng.standard_normal(int(length * RATE))


def band(x, low, high, order=2):
    """Keeps what lies between two pitches. Leave one out (None) to keep everything beyond."""
    if low is None:
        sos = signal.butter(order, min(high, RATE * 0.49), "low", fs=RATE, output="sos")
    elif high is None:
        sos = signal.butter(order, low, "high", fs=RATE, output="sos")
    else:
        sos = signal.butter(order, [low, min(high, RATE * 0.49)], "band", fs=RATE, output="sos")
    return signal.sosfilt(sos, x)


def decay(length, half, attack=0.002):
    """Comes up in `attack` seconds, then halves every `half` seconds."""
    x = t(length)
    return np.minimum(x / attack, 1.0) * 0.5 ** (np.maximum(x - attack, 0) / half)


def swell(length, up, down):
    x = t(length)
    return np.clip(x / up, 0, 1) * np.clip((length - x) / down, 0, 1)


def curve(length, points):
    """A line through (when, how much) points."""
    return np.interp(t(length), [p[0] for p in points], [p[1] for p in points])


def tone(pitch, length=None):
    """A sine that follows a pitch, or a line of pitches."""
    if np.isscalar(pitch):
        return np.sin(2 * np.pi * pitch * t(length))
    return np.sin(2 * np.pi * np.cumsum(pitch) / RATE)


def bell(length, parts):
    """Something solid that was struck: (pitch, loudness, half-life) of each way it rings."""
    return sum(a * np.sin(2 * np.pi * f * t(length) + rng.uniform(0, 6)) * decay(length, h, 0.0008) for f, a, h in parts)


def thump(length, high, low, half):
    return tone(low + (high - low) * 0.5 ** (t(length) / (half * 0.5))) * decay(length, half, 0.003)


def crackle(length, per_second, low, high, grain=0.004, shape=None):
    """Many tiny separate knocks."""
    x = np.zeros(int(length * RATE))
    size = int(grain * 6 * RATE)
    for _ in range(rng.poisson(per_second * length)):
        at = rng.uniform(0, length)
        if shape is not None and rng.uniform() > shape(at / length):
            continue
        i = int(at * RATE)
        piece = rng.standard_normal(size) * 0.5 ** (np.arange(size) / (grain * RATE)) * rng.uniform(0.2, 1.0) ** 2
        n = min(size, len(x) - i)
        x[i:i + n] += piece[:n]
    return band(x, low, high)


def mix(*parts):
    """Adds sounds that start at different times: (when, how loud, sound)."""
    length = max(int(at * RATE) + len(x) for at, _, x in parts)
    out = np.zeros(length)
    for at, level, x in parts:
        i = int(at * RATE)
        out[i:i + len(x)] += level * x
    return out


def hard(x, drive):
    return np.tanh(x * drive) / np.tanh(drive)


def room(x, size, wet, dark=3500.0):
    """The place it is heard in. Size is how long it hangs in the air, in seconds."""
    n = int(size * 1.4 * RATE)
    tail = rng.standard_normal(n) * 10 ** (-3 * np.arange(n) / (size * RATE))
    tail = band(tail, 120, dark, 1)
    tail[:int(0.004 * RATE)] = 0
    tail /= np.sqrt(np.sum(tail ** 2))
    return np.concatenate([x, np.zeros(n)]) + wet * np.concatenate([signal.fftconvolve(x, tail), [0.0]])


def throat(pitch, rough=0.3, breath=0.2, shape=((320, 1.0, 90), (720, 0.7, 120), (1250, 0.35, 180), (2600, 0.18, 300)), size=1.0):
    """A voice: something flapping at `pitch`, heard through a mouth.

    `rough` lets it catch on itself, `breath` is air getting past, `size` over one is a
    bigger animal than a man.
    """
    n = len(pitch)
    wander = band(rng.standard_normal(n + 4000), None, 18, 1)[4000:]
    wander /= np.std(wander) + 1e-9
    phase = np.cumsum(pitch * (1 + 0.02 * wander + 0.06 * rough * wander)) / RATE
    saw = 2 * (phase % 1) - 1
    under = 2 * ((phase * 0.5) % 1) - 1
    flap = 0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(23 + 9 * wander) / RATE)
    source = (1 - rough * 0.5) * saw + rough * under * 0.9
    source = source * (1 - rough * 0.75 * flap)
    air = rng.standard_normal(n) * (0.4 + 0.6 * (saw > 0))
    source = band(source, None, 2600, 1) + breath * air
    out = np.zeros(n)
    for centre, level, width in shape:
        centre, width = centre / size, width / size * 1.6
        b, a = signal.iirpeak(centre, centre / width, fs=RATE)
        out += level * signal.lfilter(b, a, source)
    return out + 0.12 * band(source, 60, 3500, 1)


def loop(x, over):
    """Lays the end over the beginning, so that it goes round without a seam."""
    n = int(over * RATE)
    fade = np.sqrt(np.linspace(0, 1, n))
    if x.ndim == 2:
        fade = fade[:, None]
    head = x[:n] * fade + x[-n:] * fade[::-1]
    return np.concatenate([head, x[n:-n]])


def wide(make, length, over):
    """Two takes of the same thing, one for each ear."""
    return loop(np.stack([make(length + over), make(length + over)], axis=1), over)


def slow(length, every, low, high):
    """Drifts up and down between two values, about every so many seconds."""
    knots = int(length / every) + 3
    points = rng.uniform(low, high, knots)
    x = np.linspace(0, knots - 1.001, int(length * RATE))
    i = x.astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    return points[i] * (1 - f) + points[i + 1] * f


# ------------------------------------------------------------------ writing them out

SOUNDS = {}


def sound(name, takes=1, peak=0.8, music=False):
    def keep(make):
        SOUNDS[name] = (make, takes, peak, music)
        return make
    return keep


def write(name, x, peak, ogg):
    x = x - np.mean(x, axis=0)
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    if not ogg:  # quiet ends are only weight
        loud = np.nonzero(np.abs(x) > 0.0015)[0]
        x = x[:loud[-1] + 1]
        n = min(len(x), int(0.004 * RATE))
        x[-n:] *= np.linspace(1, 0, n)
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    path = OUT / (name + ".wav")
    with wave.open(str(path), "wb") as f:
        f.setnchannels(1 if x.ndim == 1 else 2)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data.tobytes())
    if ogg:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(path), "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(path.with_suffix(".ogg"))], check=True)
        path.unlink()


# ------------------------------------------------------------------ feet

def step(low, half, texture):
    body = thump(0.16, low * 1.7, low, half)
    return mix((0, 0.8, body), (0.004, 1.0, texture))


@sound("step_stone", 5, 0.5)
def step_stone(i):
    heel = band(noise(0.09), 1400, 5200) * decay(0.09, 0.009)
    toe = band(noise(0.09), 900, 3600) * decay(0.09, 0.013) * 0.6
    return step(74 + 6 * i, 0.022, mix((0, 0.7, heel), (0.055 + 0.01 * rng.uniform(), 0.7, toe), (0.02, 0.5, crackle(0.12, 160, 2500, 8000, 0.0015))))


@sound("step_wood", 5, 0.55)
def step_wood(i):
    f = 118 + 11 * i
    board = bell(0.3, [(f, 1.0, 0.045), (f * 2.3, 0.6, 0.03), (f * 3.9, 0.3, 0.02), (f * 6.1, 0.15, 0.012)])
    creak = band(noise(0.25), 500, 1100) * swell(0.25, 0.1, 0.1) * 0.05
    return mix((0, 1.0, board), (0, 1.4, band(noise(0.05), 800, 4500) * decay(0.05, 0.008)), (0.05, 1.0, creak if i % 2 else creak * 0))


@sound("step_earth", 5, 0.5)
def step_earth(i):
    leaves = crackle(0.26, 420, 1200, 7500, 0.0022, lambda x: 1 - x) * 1.6
    return step(58 + 4 * i, 0.03, mix((0, 0.8, band(noise(0.12), 180, 900) * decay(0.12, 0.022)), (0.01, 0.9, leaves)))


@sound("step_gravel", 4, 0.5)
def step_gravel(i):
    stones = crackle(0.28, 700, 900, 5200, 0.0035, lambda x: np.exp(-3 * x)) * 1.8
    return step(64 + 5 * i, 0.028, stones)


@sound("step_water", 5, 0.6)
def step_water(i):
    x = t(0.5)
    splash = band(noise(0.5), 500, 6500) * decay(0.5, 0.055, 0.012)
    drops = sum(tone(rng.uniform(500, 900) + rng.uniform(1500, 6000) * np.maximum(x - at, 0)) * np.where(x > at, 0.5 ** ((x - at) / 0.014), 0) * rng.uniform(0.1, 0.35) for at in rng.uniform(0.04, 0.34, 9))
    return mix((0, 0.7, splash), (0, 0.8, drops), (0, 0.6, thump(0.2, 130, 60, 0.04)))


@sound("land", 3, 0.7)
def land(i):
    return mix((0, 1.0, thump(0.35, 110, 42 + 4 * i, 0.06)), (0, 0.5, band(noise(0.2), 200, 1600) * decay(0.2, 0.025)), (0.03, 0.4, crackle(0.25, 260, 900, 5000)))


@sound("cloth", 4, 0.3)
def cloth(i):
    return band(noise(0.3), 700 + 150 * i, 5200) * swell(0.3, 0.07, 0.2) * slow(0.3, 0.05, 0.3, 1.0)


# ------------------------------------------------------------------ blows

@sound("swing", 4, 0.45)
def swing(i):
    length = 0.26
    n = noise(length)
    sweep = np.zeros(len(n))
    for k in range(6):
        centre = 380 * 1.45 ** k * (1 + 0.08 * i)
        sweep += band(n, centre * 0.8, centre * 1.25) * np.exp(-((t(length) - 0.05 - 0.022 * abs(3 - k)) / 0.04) ** 2) * (1.0 if k < 4 else 0.5)
    return sweep


@sound("claw", 4, 0.6)
def claw(i):
    rips = [(0.035 * k + rng.uniform(0, 0.01), 0.7, band(noise(0.18), 1500 + 300 * k, 9000) * decay(0.18, 0.022, 0.012) * (0.6 + 0.4 * np.sign(tone(95 + 22 * k, 0.18)))) for k in range(4)]
    return mix((0, 0.8, swing(i)), *rips)


@sound("hit", 5, 0.8)
def hit(i):
    slap = band(noise(0.08), 700, 3800) * decay(0.08, 0.01)
    meat = band(noise(0.18), 90, 650) * decay(0.18, 0.03)
    return hard(mix((0, 1.1, thump(0.3, 170, 55 + 6 * i, 0.045)), (0, 0.6, slap), (0.004, 1.4, meat), (0.02, 0.5, crackle(0.12, 130, 500, 2600, 0.004))), 1.6)


@sound("hit_heavy", 3, 0.9)
def hit_heavy(i):
    return hard(mix((0, 1.4, thump(0.5, 140, 36 + 4 * i, 0.09)), (0, 1.0, hit(i)), (0.03, 0.8, bone(i))), 1.8)


@sound("hurt", 4, 0.55)
def hurt(i):
    length = 0.32
    p = curve(length, [(0, 150 + 9 * i), (0.06, 185 + 12 * i), (length, 105)])
    return throat(p, 0.45, 0.5, ((560, 1.0, 110), (1050, 0.7, 140), (2500, 0.25, 250))) * swell(length, 0.012, 0.2)


@sound("bone", 6, 0.75)
def bone(i=0):
    cracks = []
    at = 0.0
    for k in range(rng.integers(3, 7)):
        f = rng.uniform(420, 1500)
        cracks.append((at, rng.uniform(0.4, 1.0), bell(0.09, [(f, 1.0, 0.006), (f * 1.7, 0.7, 0.004), (f * 2.9, 0.5, 0.003)]) + band(noise(0.09), 1200, 7000) * decay(0.09, 0.0035)))
        at += rng.uniform(0.012, 0.07)
    wet = band(noise(0.25), 250, 1100) * swell(0.25, 0.05, 0.15) * slow(0.25, 0.02, 0, 1) * 0.25
    return mix((0, 0.5, thump(0.2, 200, 80, 0.03)), (0.01, 1.0, wet), *cracks)


@sound("flesh", 4, 0.6)
def flesh(i):
    """What a body sounds like while it is being pulled into another shape."""
    length = 0.9
    pulls = band(noise(length), 180, 1300) * slow(length, 0.035, 0, 1) ** 2 * swell(length, 0.2, 0.4)
    gulps = sum(tone(curve(length, [(0, 90), (at, 90), (at + 0.12, 260 + 60 * i), (length, 260)])) * np.exp(-((t(length) - at - 0.05) / 0.035) ** 2) for at in rng.uniform(0.05, 0.7, 5))
    return mix((0, 1.0, pulls), (0, 0.35, gulps))


@sound("tear", 4, 0.6)
def tear(i):
    length = 0.55
    rate = curve(length, [(0, 45), (length * 0.7, 170 + 25 * i), (length, 90)])
    teeth = np.maximum(signal.sawtooth(2 * np.pi * np.cumsum(rate) / RATE, 0.1), 0) ** 3
    return band(noise(length), 900, 7500) * (0.15 + teeth) * swell(length, 0.03, 0.12)


@sound("body_fall", 3, 0.8)
def body_fall(i):
    return mix((0, 0.8, thump(0.4, 120, 45, 0.06)), (0.11 + 0.02 * i, 1.0, thump(0.4, 100, 38, 0.08)), (0.1, 0.5, band(noise(0.3), 150, 1500) * decay(0.3, 0.04)), (0.2, 0.3, cloth(i)))


@sound("break_wood", 3, 0.9)
def break_wood(i):
    snaps = [(at, rng.uniform(0.5, 1), bell(0.2, [(f, 1, 0.02), (f * 2.1, 0.6, 0.012), (f * 3.4, 0.4, 0.008)]) + band(noise(0.2), 700, 6000) * decay(0.2, 0.012)) for at, f in zip(np.sort(rng.uniform(0, 0.35, 8)), rng.uniform(160, 620, 8))]
    return hard(mix((0, 1.0, thump(0.4, 130, 50, 0.07)), *snaps, (0.1, 0.6, crackle(0.7, 60, 500, 4500, 0.006, lambda x: 1 - x))), 1.5)


@sound("break_glass", 2, 0.7)
def break_glass(i):
    bits = [(at, rng.uniform(0.15, 0.8), bell(0.35, [(f, 1, 0.03), (f * 1.51, 0.6, 0.02), (f * 2.37, 0.4, 0.015)])) for at, f in zip(rng.uniform(0, 0.6, 34) ** 1.5, rng.uniform(1900, 6500, 34))]
    return mix((0, 0.8, band(noise(0.15), 2500, 12000) * decay(0.15, 0.018)), *bits)


def shot(low, crack, tail, seed):
    boom = thump(0.6, 210, low, 0.07)
    snap = band(noise(0.4), crack, None) * decay(0.4, 0.012, 0.0004)
    body = band(noise(0.6), 120, 2400) * decay(0.6, 0.04, 0.0006)
    return room(hard(mix((0, 1.6, boom), (0, 1.2, snap), (0, 1.8, body)), 3.0), tail, 0.5, 2600)


@sound("revolver", 2, 0.95)
def revolver(i):
    return shot(62, 1800, 1.1, i)


@sound("shotgun", 2, 1.0)
def shotgun(i):
    return shot(40, 1100, 1.6, i)


@sound("rifle", 2, 0.95)
def rifle(i):
    return shot(70, 2600, 1.9, i)


@sound("empty", 1, 0.4)
def empty(i):
    return mix((0, 1.0, bell(0.08, [(2300, 1, 0.006), (3900, 0.7, 0.004), (6100, 0.3, 0.003)])), (0.045, 0.5, bell(0.08, [(1700, 1, 0.006), (3100, 0.6, 0.004)])))


@sound("reload", 1, 0.45)
def reload(i):
    click = lambda f: bell(0.1, [(f, 1, 0.008), (f * 1.7, 0.7, 0.005), (f * 2.6, 0.4, 0.004)])
    return mix((0, 0.8, click(1500)), (0.16, 0.4, click(2700)), (0.29, 0.4, click(2900)), (0.41, 0.4, click(2600)), (0.62, 1.0, click(1250)))


@sound("trap", 1, 0.9)
def trap(i):
    ring = bell(0.9, [(640, 1, 0.07), (1130, 0.9, 0.1), (1910, 0.6, 0.08), (2870, 0.5, 0.05), (4300, 0.3, 0.03)])
    return hard(mix((0, 1.0, ring), (0, 1.0, band(noise(0.08), 1000, 8000) * decay(0.08, 0.008)), (0.035, 0.9, thump(0.25, 160, 70, 0.04))), 1.8)


@sound("salt", 2, 0.55)
def salt(i):
    return mix((0, 0.5, swing(i)), (0.05, 1.3, crackle(0.5, 900, 3500, 11000, 0.0012, lambda x: np.exp(-4 * x))))


@sound("sizzle", 2, 0.5)
def sizzle(i):
    return band(noise(1.1), 2800, 9500) * decay(1.1, 0.22, 0.02) * slow(1.1, 0.012, 0.2, 1.0)


# ------------------------------------------------------------------ the beast

BEAST = ((230, 1.0, 80), (560, 0.9, 110), (980, 0.5, 160), (2100, 0.25, 320))


@sound("growl", 5, 0.6)
def growl(i):
    length = 1.1 + 0.15 * i
    p = curve(length, [(0, 52 + 4 * i), (length * 0.4, 66 + 5 * i), (length, 46)])
    return hard(throat(p, 0.95, 0.7, BEAST, 1.05), 1.4) * swell(length, 0.18, 0.4)


@sound("snarl", 5, 0.75)
def snarl(i):
    length = 0.55 + 0.05 * i
    p = curve(length, [(0, 85 + 6 * i), (0.12, 150 + 13 * i), (length, 72)])
    wide_open = ((420, 1.0, 120), (930, 1.0, 170), (1700, 0.6, 260), (3000, 0.35, 420))
    return hard(throat(p, 0.8, 1.0, wide_open), 2.6) * swell(length, 0.025, 0.25)


@sound("yelp", 3, 0.6)
def yelp(i):
    length = 0.34
    p = curve(length, [(0, 420), (0.05, 900 + 80 * i), (0.16, 640), (length, 330)])
    return throat(p, 0.25, 0.35, ((900, 1.0, 220), (1900, 0.6, 300), (3100, 0.2, 400))) * swell(length, 0.01, 0.22)


@sound("roar", 2, 0.95)
def roar(i):
    length = 2.1
    p = curve(length, [(0, 70), (0.25, 128 + 10 * i), (1.0, 116), (length, 52)])
    open_wide = ((360, 1.0, 110), (780, 1.0, 160), (1420, 0.7, 240), (2700, 0.4, 420))
    x = throat(p, 0.9, 1.1, open_wide, 1.15) + 0.7 * throat(p * 0.5, 0.9, 0.5, BEAST, 1.3)
    return room(hard(x, 3.0) * swell(length, 0.09, 0.8), 1.8, 0.4, 2400)


def howling(base, length, seed):
    rise = length * 0.22
    shape = curve(length, [(0, base * 0.52), (rise * 0.6, base * 0.8), (rise, base), (length * 0.62, base * (0.97 + 0.02 * seed)), (length * 0.85, base * 0.8), (length, base * 0.55)])
    shake = 1 + 0.012 * np.sin(2 * np.pi * 5.1 * t(length)) * curve(length, [(0, 0), (length * 0.35, 0.2), (length * 0.6, 1), (length, 1)]) + 0.006 * slow(length, 0.12, -1, 1)
    p = shape * shake
    x = sum(a * tone(p * k) for k, a in ((1, 1.0), (2, 0.42), (3, 0.2), (4, 0.07), (5, 0.04)))
    x += 0.16 * band(noise(length), base * 0.9, base * 3.4)
    return x * swell(length, 0.3, length * 0.3)


@sound("howl", 2, 0.85)
def howl(i):
    return room(howling(430 + 45 * i, 4.4, i), 3.2, 0.7, 2600)


@sound("howl_far", 3, 0.5)
def howl_far(i):
    lead = howling(390 + 60 * i, 4.6, i)
    answer = howling(520 - 40 * i, 3.6, i + 1)
    return band(room(mix((0, 0.8, lead), (2.6, 0.45, answer)), 5.0, 2.2, 1500), 200, 1500)


@sound("breath", 4, 0.35)
def breath(i):
    into = band(noise(0.7), 700, 2800) * swell(0.7, 0.4, 0.15) * 0.6
    out = band(noise(0.9), 260, 1500) * swell(0.9, 0.12, 0.6)
    return mix((0, 0.8, into), (0.75, 1.0, out + 0.35 * throat(np.full(len(out), 48.0 + 4 * i), 0.9, 0.4, BEAST) * swell(0.9, 0.2, 0.5)))


@sound("change", 1, 0.95)
def change(i):
    """The whole of it: the bones go, the voice goes, and something else is using them."""
    length = 3.0
    p = curve(length, [(0, 150), (0.5, 230), (1.1, 190), (1.7, 120), (2.2, 78), (length, 50)])
    voice = throat(p, 0.6, 0.6, ((600, 1.0, 120), (1080, 0.8, 160), (2500, 0.3, 280)), 1.0) * curve(length, [(0, 0), (0.15, 0.6), (1.0, 1), (1.7, 0.5), (length, 0)])
    under = hard(throat(p * 0.5, 0.95, 0.6, BEAST, 1.3), 2.0) * curve(length, [(0, 0), (0.9, 0.2), (1.9, 1), (2.6, 0.8), (length, 0)])
    drum = sum(np.roll(np.pad(thump(0.4, 70, 38, 0.08), (0, int(length * RATE) - int(0.4 * RATE))), int(at * RATE)) for at in (0.05, 0.25, 0.62, 0.8, 1.12, 1.28, 1.52, 1.66))
    cracks = [(at, rng.uniform(0.5, 0.9), bone()) for at in (0.18, 0.42, 0.6, 0.86, 1.02, 1.2, 1.36, 1.6, 1.9)]
    return room(hard(mix((0, 0.8, voice), (0, 1.1, under), (0, 0.9, drum), (0.3, 0.6, flesh(1)), (1.0, 0.7, flesh(2)), (1.7, 0.5, flesh(3)), *cracks), 1.6), 0.7, 0.25)


@sound("change_back", 1, 0.8)
def change_back(i):
    length = 2.2
    p = curve(length, [(0, 60), (0.7, 95), (1.3, 150), (length, 118)])
    voice = throat(p, 0.6, 0.9, ((480, 1.0, 120), (960, 0.8, 160), (2300, 0.3, 280))) * curve(length, [(0, 0), (0.2, 0.7), (1.2, 0.9), (length, 0)])
    return mix((0, 0.9, voice), (0.1, 0.6, flesh(1)), (0.8, 0.6, flesh(2)), (0.25, 0.6, bone()), (0.55, 0.7, bone()), (0.95, 0.6, bone()), (1.5, 0.8, breath(2)))


@sound("heart", 1, 0.8)
def heart(i):
    return mix((0, 1.0, thump(0.25, 80, 44, 0.05)), (0.17, 0.7, thump(0.25, 95, 52, 0.04)))


# ------------------------------------------------------------------ the dead and the other things

@sound("wail", 3, 0.6)
def wail(i):
    length = 2.6
    p = curve(length, [(0, 520), (0.5, 760 + 60 * i), (1.2, 690), (length, 380)]) * (1 + 0.02 * tone(6.3, length))
    x = throat(p, 0.05, 0.9, ((850, 1.0, 160), (1250, 0.8, 200), (2900, 0.5, 300))) * swell(length, 0.5, 1.2)
    return room(x + 0.5 * x[::-1], 3.5, 1.2, 4200)


@sound("cold", 2, 0.45)
def cold(i):
    length = 2.4
    glass = sum(tone(f, length) * slow(length, 0.3, 0, 1) for f in rng.uniform(1400, 4200, 9)) * 0.08
    return room(glass * swell(length, 0.8, 1.2) + band(noise(length), 400, 1800) * swell(length, 1.0, 1.0) * 0.4, 2.0, 0.8)


@sound("skin", 3, 0.6)
def skin(i):
    length = 0.8
    p = curve(length, [(0, 130), (0.3, 210 + 20 * i), (length, 95)])
    return mix((0, 0.8, flesh(i)), (0.05, 0.7, throat(p, 0.8, 0.9, ((700, 1.0, 90), (1150, 1.0, 100), (2400, 0.6, 200)), 0.8) * swell(length, 0.05, 0.4)))


@sound("hiss", 3, 0.6)
def hiss(i):
    """Something that has no use for breath, letting some go."""
    length = 0.75 + 0.08 * i
    air = band(noise(length), 2200, 9000) * curve(length, [(0, 0.2), (0.08, 1.0), (length, 0.25)])
    p = curve(length, [(0, 190 + 20 * i), (0.1, 300 + 30 * i), (length, 120)])
    return hard(air * 0.8 + throat(p, 0.95, 1.4, ((600, 1.0, 120), (1700, 0.9, 200), (3400, 0.8, 300)), 0.9), 1.6) * swell(length, 0.02, 0.4)


@sound("hex", 2, 0.6)
def hex(i):
    """A word said backwards, and then it arrives."""
    length = 0.7
    word = throat(curve(length, [(0, 260), (0.3, 210 + 20 * i), (length, 330)]), 0.1, 1.6, ((500, 1.0, 90), (1900, 0.9, 160), (2900, 0.5, 250))) * swell(length, 0.25, 0.3)
    return room(mix((0, 1.0, word[::-1]), (0.42, 0.9, bell(0.9, [(830, 1, 0.09), (1170, 0.8, 0.12), (1990, 0.6, 0.07)])), (0.42, 0.8, band(noise(0.5), 300, 2500) * decay(0.5, 0.06))), 1.8, 0.7)


@sound("whisper", 2, 0.4)
def whisper(i):
    length = 1.6
    talk = (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(3.4 + 1.5 * slow(length, 0.2, -1, 1)) / RATE)) ** 2
    return room(band(noise(length), 1500, 7000) * talk * swell(length, 0.2, 0.5) + 0.4 * band(noise(length), 500, 1100) * talk[::-1] * swell(length, 0.2, 0.5), 1.2, 0.6)


@sound("deep", 3, 0.8)
def deep(i):
    """Two voices, one of them under the floor."""
    length = 1.3 + 0.15 * i
    p = curve(length, [(0, 48 + 3 * i), (length * 0.35, 61 + 4 * i), (length, 39)])
    x = throat(p, 0.6, 0.5, ((260, 1.0, 70), (610, 0.8, 110), (1050, 0.5, 150)), 1.5) + 0.7 * throat(p * 1.498, 0.5, 0.4, ((420, 1.0, 90), (900, 0.7, 140)), 1.3)
    return room(hard(x, 2.2) * swell(length, 0.12, 0.5) + 0.3 * crackle(length, 90, 700, 5000, 0.003), 1.6, 0.5, 1800)


# ------------------------------------------------------------------ the weather

@sound("thunder", 3, 0.95)
def thunder(i):
    """Close: the crack, and then the rest of the sky."""
    length = 6.0
    crack = band(noise(0.9), 300, 7000) * sum(np.roll(decay(0.9, 0.03), int(at * RATE)) * (np.arange(int(0.9 * RATE)) >= int(at * RATE)) for at in (0.0, 0.05 + 0.02 * i, 0.16, 0.31))
    roll = band(noise(length), None, 150) * 7 * slow(length, 0.35, 0.1, 1.0) * curve(length, [(0, 0), (0.08, 1.0), (1.2, 0.8), (length, 0)])
    return room(hard(mix((0, 1.0, crack), (0.02, 1.0, roll), (0, 1.2, thump(1.5, 70, 26, 0.3))), 1.5), 2.5, 0.5, 900)


@sound("thunder_far", 3, 0.6)
def thunder_far(i):
    length = 7.0 + i
    return room(band(noise(length), None, 95) * 7 * slow(length, 0.6, 0.05, 1.0) * swell(length, 0.9 + 0.4 * i, 4.0), 2.0, 0.4, 400)


# ------------------------------------------------------------------ things that get used

@sound("punch_clock", 1, 0.6)
def punch_clock(i):
    return room(mix((0, 0.5, bell(0.1, [(1900, 1, 0.006), (3300, 0.6, 0.004)])), (0.12, 1.0, thump(0.2, 260, 120, 0.03)), (0.12, 0.7, band(noise(0.08), 900, 6000) * decay(0.08, 0.01)), (0.2, 0.55, bell(1.6, [(1046, 1, 0.3), (2093, 0.5, 0.2), (3140, 0.2, 0.1)]))), 1.0, 0.4)


@sound("door_open", 2, 0.55)
def door_open(i):
    length = 0.9
    rate = curve(length, [(0, 40), (0.4, 95 + 20 * i), (length, 55)])
    squeal = band(signal.sawtooth(2 * np.pi * np.cumsum(rate * (1 + 0.08 * slow(length, 0.04, -1, 1))) / RATE), 420, 2400) * swell(length, 0.2, 0.4)
    return mix((0, 0.8, bell(0.12, [(1300, 1, 0.01), (2100, 0.7, 0.006), (420, 0.8, 0.02)])), (0.1, 0.35, squeal))


@sound("door_shut", 2, 0.7)
def door_shut(i):
    return mix((0, 1.0, thump(0.35, 140, 62 + 7 * i, 0.05)), (0, 0.6, bell(0.25, [(210, 1, 0.03), (470, 0.6, 0.02), (820, 0.4, 0.012)])), (0.03, 0.5, bell(0.1, [(1500, 1, 0.008), (2500, 0.6, 0.005)])))


@sound("car_door", 1, 0.7)
def car_door(i):
    return mix((0, 1.0, thump(0.3, 120, 52, 0.05)), (0, 0.6, bell(0.3, [(330, 1, 0.03), (780, 0.6, 0.02), (1650, 0.4, 0.012)])), (0.05, 0.4, band(noise(0.1), 800, 4000) * decay(0.1, 0.01)))


@sound("ignition", 1, 0.7)
def ignition(i):
    length = 1.0
    crank = band(signal.sawtooth(2 * np.pi * np.cumsum(np.full(int(length * RATE), 88.0)) / RATE), 150, 2200) * (0.55 + 0.45 * tone(8.5, length)) * swell(length, 0.03, 0.1)
    catch = band(noise(0.7), 60, 700) * decay(0.7, 0.15, 0.05) + 0.9 * thump(0.7, 90, 40, 0.15)
    return mix((0, 0.5, crank), (0.95, 1.0, catch))


@sound("crash", 2, 0.9)
def crash(i):
    metal = bell(0.9, [(f, rng.uniform(0.3, 1), rng.uniform(0.02, 0.09)) for f in rng.uniform(180, 3400, 16)]) * 0.4
    return hard(mix((0, 1.3, thump(0.5, 130, 38, 0.08)), (0, 1.0, metal), (0, 0.8, band(noise(0.3), 300, 5000) * decay(0.3, 0.03))), 1.8)


@sound("pick_up", 2, 0.4)
def pick_up(i):
    return mix((0, 1.0, cloth(i)), (0.08, 0.5, bell(0.1, [(1900 + 300 * i, 1, 0.01), (3400, 0.5, 0.006)])))


@sound("page", 3, 0.4)
def page(i):
    return band(noise(0.32), 1300 + 200 * i, 8500) * (swell(0.32, 0.12, 0.05) ** 2 * 0.6 + np.exp(-((t(0.32) - 0.27) / 0.012) ** 2)) * slow(0.32, 0.015, 0.4, 1)


@sound("camera", 1, 0.55)
def camera(i):
    whine = tone(curve(0.9, [(0, 2600), (0.9, 6800)])) * swell(0.9, 0.1, 0.5) * 0.07
    return mix((0, 1.0, bell(0.05, [(2100, 1, 0.005), (4700, 0.6, 0.003)])), (0.05, 0.7, band(noise(0.06), 1500, 9000) * decay(0.06, 0.008)), (0.09, 0.8, bell(0.05, [(1600, 1, 0.005), (3900, 0.6, 0.003)])), (0.2, 1.0, whine))


@sound("bandage", 1, 0.45)
def bandage(i):
    return mix((0, 0.8, tear(0)), (0.5, 0.7, cloth(1)), (0.8, 0.8, cloth(2)))


@sound("bottle", 1, 0.45)
def bottle(i):
    gulp = lambda f: tone(curve(0.14, [(0, f), (0.14, f * 1.9)])) * swell(0.14, 0.03, 0.08)
    return mix((0, 0.5, bell(0.3, [(2400, 1, 0.03), (3900, 0.5, 0.02)])), (0.3, 0.8, gulp(190)), (0.56, 0.8, gulp(210)), (0.82, 0.8, gulp(180)))


@sound("light", 1, 0.35)
def light(i):
    return mix((0, 1.0, bell(0.05, [(2700, 1, 0.004), (4600, 0.6, 0.003)])), (0.028, 0.7, bell(0.05, [(1900, 1, 0.004), (3700, 0.6, 0.003)])))


@sound("ring", 1, 0.55)
def ring(i):
    """An old bell in a payphone: two seconds of it, four of nothing."""
    out = np.zeros(int(6.0 * RATE))
    for k in range(40):
        i = int(k * 0.05 * RATE)
        strike = bell(0.5, [(1180 if k % 2 else 1470, 1, 0.09), (2790 if k % 2 else 3420, 0.5, 0.05), (5100, 0.2, 0.02)])
        out[i:i + len(strike)] += strike * 0.5
    return out


@sound("flip_ring", 1, 0.4)
def flip_ring(i):
    """What a phone played in 2006."""
    out = []
    for f in (988, 1319, 1175, 988, 1319, 1175, 1568, 0, 988, 1319, 1175, 988, 880, 784, 0, 0):
        out.append(band(np.sign(tone(max(f, 1), 0.13)) * (f > 0), 300, 6000) * swell(0.13, 0.004, 0.03))
    return np.concatenate(out + [np.zeros(int(1.6 * RATE))])


# ------------------------------------------------------------------ the screen

@sound("tick", 1, 0.2)
def tick(i):
    return bell(0.05, [(1250, 1, 0.004), (2600, 0.4, 0.003)])


@sound("choose", 1, 0.32)
def choose(i):
    return mix((0, 1.0, bell(0.12, [(620, 1, 0.012), (1240, 0.5, 0.008), (2500, 0.2, 0.004)])), (0, 0.5, thump(0.1, 140, 80, 0.02)))


@sound("clue", 1, 0.5)
def clue(i):
    low = sum(tone(f, 2.6) * decay(2.6, 0.5, 0.01) * a for f, a in ((220, 0.8), (329.6, 0.5), (440, 0.35), (659.3, 0.25), (987.8, 0.12)))
    before = band(noise(0.7), 900, 4000) * np.linspace(0, 1, int(0.7 * RATE)) ** 3 * 0.25
    return room(mix((0, 1.0, before), (0.7, 1.0, low)), 2.6, 0.7)


@sound("closed_case", 1, 0.6)
def closed_case(i):
    notes = [(k * 0.42, 0.8, sum(tone(f * h, 3.0) * a for h, a in ((1, 1), (2, 0.4), (3, 0.15))) * decay(3.0, 0.7, 0.008)) for k, f in enumerate((146.8, 220.0, 261.6, 349.2))]
    return room(mix(*notes), 3.0, 0.8)


@sound("learned", 1, 0.5)
def learned(i):
    return room(mix((0, 1.0, heart(0)), (0.1, 0.5, growl(2) * 0.6), (0.0, 0.5, sum(tone(f, 1.8) for f in (110, 164.8, 220)) * decay(1.8, 0.4, 0.05) * 0.4)), 1.4, 0.5)


@sound("noticed", 1, 0.6)
def noticed(i):
    """They have seen you."""
    length = 1.8
    strings = sum(band(signal.sawtooth(2 * np.pi * f * t(length) + rng.uniform(0, 6)), 200, 3800) for f in (207.7, 220.0, 233.1, 311.1, 329.6)) * 0.2
    return room(strings * decay(length, 0.28, 0.012) * (0.8 + 0.2 * tone(11, length)) + thump(length, 90, 40, 0.15), 1.6, 0.6)


@sound("down", 1, 0.7)
def down(i):
    length = 3.4
    x = sum(tone(curve(length, [(0, f), (length, f * 0.72)])) * a for f, a in ((110, 1), (116.5, 0.8), (55, 1.0), (164.8, 0.4)))
    return room(x * swell(length, 0.05, 2.6) + mix((0, 1.4, heart(0)), (1.0, 1.0, heart(0)), (2.2, 0.6, heart(0)), (0, 0, x))[:len(x)], 2.5, 0.7)


@sound("sleep", 1, 0.45)
def sleep(i):
    length = 3.0
    return room(sum(tone(curve(length, [(0, f), (length, f * 0.94)])) * a for f, a in ((130.8, 1), (196, 0.6), (311.1, 0.3))) * swell(length, 0.8, 2.0), 2.5, 0.8)


# ------------------------------------------------------------------ places, going round and round

def air(low, high, every, quiet):
    return lambda length: sum(band(noise(length), low * 1.6 ** k, high * 1.6 ** k) * slow(length, every, quiet, 1.0) ** 2 / 1.5 ** k for k in range(4))


@sound("wind", 1, 0.5, True)
def wind(i):
    return wide(air(90, 260, 3.5, 0.15), 24, 4)


@sound("forest", 1, 0.5, True)
def forest(i):
    def one(length):
        leaves = band(noise(length), 1800, 7000) * slow(length, 2.6, 0.0, 1.0) ** 3 * 0.35
        return air(70, 210, 4.0, 0.1)(length) + leaves
    return wide(one, 26, 4)


@sound("crickets", 1, 0.3, True)
def crickets(i):
    def one(length):
        x = np.zeros(int(length * RATE))
        for k in range(9):
            f, every, level = rng.uniform(3700, 5200), rng.uniform(0.55, 1.3), rng.uniform(0.15, 1.0)
            chirp = tone(f, 0.2) * np.maximum(np.sin(2 * np.pi * 34 * t(0.2)), 0) * swell(0.2, 0.05, 0.06)
            at = rng.uniform(0, every)
            while at < length - 0.3:
                i = int(at * RATE)
                x[i:i + len(chirp)] += chirp * level
                at += every * rng.uniform(0.94, 1.06) + (rng.uniform(1, 4) if rng.uniform() < 0.06 else 0)
        return x
    return wide(one, 18, 1.5)


@sound("rain", 1, 0.5, True)
def rain(i):
    def one(length):
        return band(noise(length), 900, 9000, 1) * 0.35 + crackle(length, 260, 1200, 8000, 0.002) * 0.9 + band(noise(length), 120, 500) * 0.25
    return wide(one, 12, 2)


@sound("creek", 1, 0.45, True)
def creek(i):
    def one(length):
        x = band(noise(length), 300, 2600) * slow(length, 0.35, 0.35, 1.0)
        when = t(length)
        for at in rng.uniform(0, length - 0.1, int(length * 16)):
            i, n = int(at * RATE), int(0.07 * RATE)
            f = rng.uniform(350, 1300)
            x[i:i + n] += tone(f + f * 6 * when[:n]) * 0.5 ** (when[:n] / 0.015) * rng.uniform(0.2, 1.1)
        return x
    return wide(one, 12, 2)


@sound("drips", 1, 0.55, True)
def drips(i):
    """Under the mill: water a long way off, and drops close by."""
    def one(length):
        x = np.zeros(int(length * RATE))
        for at in rng.uniform(0, length - 1, int(length * 1.3)):
            i, n = int(at * RATE), int(0.12 * RATE)
            f = rng.uniform(700, 1900)
            x[i:i + n] += tone(np.linspace(f, f * 1.8, n)) * 0.5 ** (np.arange(n) / RATE / 0.02) * rng.uniform(0.1, 1.0)
        return room(x, 2.6, 1.0, 3000)[:len(x)] + 0.16 * band(noise(length), 60, 340) * slow(length, 3, 0.5, 1)
    return wide(one, 20, 3)


@sound("indoors", 1, 0.25, True)
def indoors(i):
    def one(length):
        hum = sum(tone(60 * k, length) * a for k, a in ((1, 0.5), (2, 1.0), (3, 0.2), (5, 0.1)))
        return hum * 0.12 + band(noise(length), 60, 420) * slow(length, 3, 0.4, 1.0) * 0.8
    return wide(one, 14, 2)


@sound("machines", 1, 0.4, True)
def machines(i):
    def one(length):
        fan = band(noise(length), 150, 900) * (0.8 + 0.2 * tone(7.0, length))
        return fan * 0.6 + sum(tone(f, length) * a for f, a in ((60, 0.5), (120, 0.6), (180, 0.25), (438, 0.05)))
    return wide(one, 12, 2)


@sound("fire", 1, 0.4, True)
def fire(i):
    return loop(crackle(13, 24, 700, 6500, 0.004) * 1.6 + band(noise(13), 80, 500) * slow(13, 0.5, 0.4, 1) * 0.5, 1)


@sound("neon", 1, 0.3, True)
def neon(i):
    length = 9
    x = band(signal.sawtooth(2 * np.pi * 120 * t(length)), 240, 3400) * slow(length, 0.4, 0.6, 1.0)
    return loop(x + band(noise(length), 2500, 6000) * 0.1 * slow(length, 0.1, 0, 1) ** 3, 1)


@sound("static", 1, 0.4, True)
def static(i):
    length = 11
    whistle = tone(900 + 500 * slow(length, 1.5, -1, 1)) * slow(length, 0.8, 0, 1) ** 4 * 0.2
    return loop(band(noise(length), 500, 4200) * slow(length, 0.3, 0.5, 1.0) + crackle(length, 14, 800, 4000, 0.003) + whistle, 1)


def murmur(pitch, size, seed):
    """Somebody talking in the next room. No words in it: those are on the screen."""
    length = 9.0
    n = int(length * RATE)
    out = np.zeros(n)
    at = 0.15
    while at < length - 0.7:
        for _ in range(rng.integers(4, 10)):  # a phrase
            long = rng.uniform(0.09, 0.2)
            if at + long > length - 0.4:
                break
            first, second = rng.uniform(330, 760), rng.uniform(900, 2100)
            p = np.linspace(pitch * rng.uniform(0.95, 1.2), pitch * rng.uniform(0.85, 1.05), int(long * RATE))
            piece = throat(p, 0.06, 0.12, ((first, 1.0, 90), (second, 0.6, 130), (2700, 0.2, 260)), size) * swell(long, 0.02, 0.05)
            if rng.uniform() < 0.4:
                piece = mix((0, 1.0, piece), (0, 0.25, band(noise(0.05), 2500, 6000) * swell(0.05, 0.01, 0.03)))
            i = int(at * RATE)
            piece = piece[:n - i]
            out[i:i + len(piece)] += piece
            at += long * rng.uniform(0.85, 1.15)
        at += rng.uniform(0.25, 0.6)
    return band(out, 260, 3600) + 0.004 * band(noise(length), 600, 4500)


@sound("murmur_low", 1, 0.5, True)
def murmur_low(i):
    return murmur(108, 1.0, 1)


@sound("murmur_high", 1, 0.5, True)
def murmur_high(i):
    return murmur(196, 0.86, 2)


@sound("dial", 1, 0.25, True)
def dial(i):
    return tone(350, 2.0) + tone(440, 2.0)


@sound("clock", 1, 0.35, True)
def clock(i):
    beat = lambda f: bell(0.08, [(f, 1, 0.008), (f * 1.9, 0.6, 0.005), (f * 3.1, 0.3, 0.003)])
    return mix((0.0, 1.0, beat(1450)), (0.5, 0.8, beat(1180)), (0.9999, 0, np.zeros(4)))[:RATE]


@sound("engine", 1, 0.6, True)
def engine(i):
    """Eight cylinders turning over lazily. The car plays it faster as it speeds up."""
    turn, length = 11.0, 2.0  # turns a second; a whole number of them, so that it goes round
    x = np.zeros(int(length * RATE))
    when = t(length)
    for k, (level, off) in enumerate(zip((1, 0.8, 0.95, 0.7, 1.0, 0.75, 0.9, 0.85), (0, 0.02, -0.015, 0.01, 0, 0.03, -0.02, 0.01))):
        beat = ((when * turn * 0.5 - (k + off) / 8) % 1) / (turn * 0.5)
        x += level * np.sin(2 * np.pi * 74 * beat) * np.exp(-beat * 42)
        x += level * 0.5 * np.sin(2 * np.pi * 158 * beat) * np.exp(-beat * 70)
    rattle = np.fft.irfft(np.fft.rfft(rng.standard_normal(len(x))) * (np.abs(np.fft.rfftfreq(len(x), 1 / RATE) - 900) < 600), len(x))
    return hard(x + 0.09 * rattle * (0.5 + 0.5 * np.abs(x)), 1.3)


@sound("tyres", 1, 0.4, True)
def tyres(i):
    return loop(band(noise(7), 120, 1100) * slow(7, 0.12, 0.6, 1.0) + 0.4 * crackle(7, 120, 900, 5000, 0.002), 1)


@sound("skid", 1, 0.5, True)
def skid(i):
    length = 3.0
    p = 640 + 40 * slow(length, 0.07, -1, 1)
    return loop(band(signal.sawtooth(2 * np.pi * np.cumsum(p) / RATE), 500, 3200) * 0.6 + band(noise(length), 600, 3500) * 0.4, 0.4)


@sound("drone", 1, 0.45, True)
def drone(i):
    """Something is not right here."""
    def one(length):
        x = sum(tone(f * (1 + 0.002 * slow(length, 5, -1, 1)[0]), length) * slow(length, 4, 0.1, 1.0) * a for f, a in ((55, 1), (58.3, 0.7), (82.4, 0.5), (110.4, 0.4), (155.6, 0.2), (311, 0.06)))
        return x + band(noise(length), 200, 700) * slow(length, 3, 0, 1) ** 2 * 0.4
    return wide(one, 30, 6)


def main():
    from score import SCORE  # the music has a file of its own
    SOUNDS.update(SCORE)
    OUT.mkdir(parents=True, exist_ok=True)
    wanted = sys.argv[1:]
    for name, (make, takes, peak, ogg) in SOUNDS.items():
        if wanted and not any(part in name for part in wanted):
            continue
        for i in range(takes):
            global rng
            rng = np.random.default_rng(zlib.crc32(name.encode()) + i)
            write(name if takes == 1 else "%s_%d" % (name, i + 1), make(i), peak, ogg)
        print(name, takes, flush=True)


if __name__ == "__main__":
    main()
