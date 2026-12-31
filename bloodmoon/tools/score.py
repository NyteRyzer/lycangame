"""The music, written out as notes and played by the instruments below. build_sounds.py
calls it. Notes are numbered as on a MIDI keyboard: 60 is middle C.
"""
from functools import lru_cache

import numpy as np
from scipy import signal

import build_sounds as b

RATE = b.RATE
rng = np.random.default_rng(7)


def hertz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


class Song:
    """Bars that go round: whatever rings past the end is heard again at the beginning."""

    def __init__(self, beats, bpm):
        self.beat = 60.0 / bpm
        self.tape = np.zeros((int(beats * self.beat * RATE), 2))

    def add(self, beat, sound, level=1.0, pan=0.0):
        at = int((beat * self.beat + rng.uniform(-0.004, 0.004)) * RATE)
        n = len(self.tape)
        where = (at + np.arange(len(sound))) % n
        left, right = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        np.add.at(self.tape, (where, 0), sound * level * left)
        np.add.at(self.tape, (where, 1), sound * level * right)

    def echoed(self, size, wet, dark=3000):
        """The whole song in a room, tails going round too."""
        out = self.tape.copy()
        for ear in range(2):
            wetted = b.room(self.tape[:, ear], size, 1.0, dark) - np.pad(self.tape[:, ear], (0, int(size * 1.4 * RATE)))
            n = len(self.tape)
            for i in range(0, len(wetted), n):
                piece = wetted[i:i + n]
                out[:len(piece), ear] += wet * piece
        return out


# ------------------------------------------------------------------ instruments

@lru_cache(maxsize=None)
def string(note, length, bright=0.5, hold=0.996, take=0):
    """A plucked string: a burst of noise going round and round, a little duller each time."""
    local = np.random.default_rng(note * 100 + take)
    period = RATE / hertz(note) - 0.5
    whole = int(period)
    part = period - whole
    n = int(length * RATE)
    burst = np.zeros(n)
    pick = local.standard_normal(whole)
    pick = b.band(np.tile(pick, 3), None, 900 + 7000 * bright, 1)[whole:2 * whole]
    pick -= np.roll(pick, int(whole * 0.17)) * 0.7  # plucked near the bridge
    burst[:whole] = pick
    a = np.zeros(whole + 3)
    a[0] = 1
    a[whole:whole + 3] -= hold * np.convolve([0.5, 0.5], [1 - part, part])
    x = signal.lfilter([1.0], a, burst)
    x[-int(0.05 * RATE):] *= np.linspace(1, 0, int(0.05 * RATE))
    return x / (np.max(np.abs(x)) + 1e-9)


def shaken(x, rate, depth):
    return x * (1 - depth * 0.5 * (1 + np.sin(2 * np.pi * rate * np.arange(len(x)) / RATE)))


def power(note, length, drive=9.0, muted=False):
    """Two strings and an octave, through an amplifier turned too far up."""
    hold = 0.965 if muted else 0.9975
    x = sum(string(n, length, 0.7, hold, k) * a for k, (n, a) in enumerate(((note, 1.0), (note + 7, 0.8), (note + 12, 0.5))))
    if muted:
        x = x * b.decay(length, 0.07)
    x = np.tanh(b.band(x, 70, None, 1) * drive)
    return b.band(b.band(x, 85, 4300, 2), None, 3600, 1) * 0.5


def bass(note, length):
    x = string(note, length, 0.18, 0.997) * 0.8 + b.tone(hertz(note), length)[:int(length * RATE)] * b.decay(length, length * 0.4, 0.006) * 0.7
    return np.tanh(x * 1.5) * np.minimum(1, (length - b.t(length)) / 0.04)


def bowed(note, length, bite=1800, rise=0.8):
    """A few strings that never quite agree."""
    x = sum(signal.sawtooth(2 * np.pi * hertz(note + d) * b.t(length) * 1.0 + 1.3 * k + 0.7 * np.sin(2 * np.pi * (4.6 + 0.3 * k) * b.t(length) + k)) for k, d in enumerate((-0.07, 0.0, 0.06, 0.11)))
    return b.band(x, 120, bite, 2) * b.swell(length, rise, rise * 1.2) * 0.22


def slide(points, length, vibrato=0.25):
    """A lead line that slides from note to note: (when in seconds, note)."""
    when = b.t(length)
    line = np.interp(when, [p[0] for p in points], [p[1] for p in points])
    smooth = signal.lfilter([0.0009], [1, -0.9991], line - line[0]) + line[0]
    smooth += vibrato * np.sin(2 * np.pi * 5.2 * when) * np.clip(when / 0.8 - 0.4, 0, 1)
    pitch = hertz(smooth)
    x = signal.sawtooth(2 * np.pi * np.cumsum(pitch) / RATE) * 0.5 + b.tone(pitch) * 0.7
    return b.band(np.tanh(x * 1.6), 200, 2600, 1) * b.swell(length, 0.05, 0.35)


def kick():
    return b.mix((0, 1.0, b.thump(0.35, 150, 48, 0.055)), (0, 0.15, b.band(b.noise(0.02), 1500, 6000) * b.decay(0.02, 0.003)))


def snare(tight=1.0):
    return b.mix((0, 0.8, b.band(b.noise(0.28), 900, 8500) * b.decay(0.28, 0.035 / tight)), (0, 0.7, b.bell(0.2, [(188, 1, 0.03), (331, 0.6, 0.02)])))


def hat(open_=False):
    length = 0.35 if open_ else 0.06
    return b.band(b.noise(length), 7000, 15000) * b.decay(length, 0.07 if open_ else 0.011)


def tom(low):
    return b.mix((0, 1.0, b.thump(0.55, low * 1.8, low, 0.09)), (0, 0.2, b.band(b.noise(0.05), 300, 2500) * b.decay(0.05, 0.008)))


def cymbal(length=2.0):
    return b.band(b.noise(length), 3500, 14000) * b.decay(length, length * 0.18, 0.004)


# ------------------------------------------------------------------ songs

def menu(_i):
    """Blood Moon. A guitar with the tremolo on, four in the morning, A minor."""
    song = Song(64, 72)
    chords = [(45, 52, 57, 60, 64), (41, 48, 53, 57, 60), (48, 52, 55, 60, 64), (43, 50, 55, 59, 62),
              (45, 52, 57, 60, 64), (41, 48, 53, 57, 65), (38, 50, 53, 57, 62), (40, 47, 52, 56, 59)]
    for bar in range(16):
        c = chords[bar % 8]
        for step, which in enumerate((0, 2, 3, 4, 3, 2, 3, 1)):
            song.add(bar * 4 + step * 0.5, shaken(string(c[which] + (12 if which == 0 and step else 0), 3.2, 0.35, 0.9975, step % 3), 5.6, 0.55), 0.34 if step else 0.44, -0.25)
        song.add(bar * 4, bass(c[0] - 12, 3.0), 0.42)
        for n, pan in ((c[2], -0.5), (c[3], 0.5), (c[4], 0.1)):
            song.add(bar * 4 - 0.4, bowed(n, 4.4, 1100, 1.4), 0.32 if bar < 8 else 0.45, pan)
        if bar % 4 == 3:
            song.add(bar * 4 + 2, tom(52), 0.4, 0.3)
            song.add(bar * 4 + 3, tom(46), 0.5, 0.3)
        if bar % 2 == 0:
            song.add(bar * 4, b.thump(0.9, 62, 36, 0.16), 0.55)
    beat = song.beat
    for at, line, beats in ((32, ((0, 69), (1.5, 72), (3, 76)), 6.5), (39, ((0, 74), (1, 72)), 4.5), (44, ((0, 67), (1.4, 69), (2.5, 72)), 4), (48, ((0, 76), (2, 77), (3, 76)), 6),
                            (54.5, ((0, 74), (1, 69)), 3.5), (58, ((0, 72), (1, 71), (3, 68)), 5.6)):
        song.add(at, slide([(w * beat, n) for w, n in line], beats * beat), 0.26, 0.3)
    return song.echoed(3.2, 0.55, 2600)


def night(_i):
    """What plays when nothing does. Hardly a tune at all."""
    song = Song(64, 60)
    for at, n, beats in ((0, 38, 18), (15, 36, 18), (31, 34, 18), (47, 33, 19)):
        song.add(at, bowed(n, beats, 500, 5), 0.9)
        song.add(at, bowed(n + 12, beats, 900, 6), 0.35, 0.4)
    for at, n in ((3, 62), (5.5, 65), (6, 69), (13, 60), (19, 62), (22.5, 57), (23, 64), (30, 58), (36, 65), (37.5, 62), (45, 57), (50, 61), (52, 64), (53.5, 57), (60, 57)):
        song.add(at, shaken(string(n, 5.0, 0.22, 0.9985), 4.2, 0.4), 0.4, rng.uniform(-0.6, 0.6))
    for at, n in ((10, 81), (27, 77), (42, 76), (57, 73)):
        song.add(at, bowed(n, 6, 3000, 2.5), 0.13, -0.5)
    return song.echoed(5.0, 1.0, 2200)


def watched(_i):
    """Somebody is looking for you."""
    song = Song(32, 96)
    for bar in range(8):
        for step in (0, 0.5, 2, 2.5):
            song.add(bar * 4 + step, b.thump(0.4, 75, 42, 0.07), 0.8 if step in (0, 2) else 0.5)
        for step in range(8):
            song.add(bar * 4 + step * 0.5, b.band(string(38 + (1 if bar % 4 == 3 else 0), 0.35, 0.3, 0.98), 60, 900), 0.4 if step % 2 == 0 else 0.25, -0.2)
        song.add(bar * 4, bowed((62, 63, 62, 61)[bar % 4], 3.2, 2400, 1.0), 0.28, 0.4)
        song.add(bar * 4 + 2, bowed((56, 57, 56, 55)[bar % 4], 3.2, 2000, 1.0), 0.24, -0.5)
        song.add(bar * 4 + 3.5, hat(), 0.12, 0.5)
    return song.echoed(2.0, 0.4)


def fight(_i):
    """Drop D and no patience."""
    song = Song(64, 148)
    riff = [(0, 38, 0.5, 1), (0.5, 38, 0.5, 1), (1, 41, 0.75, 0), (1.75, 38, 0.25, 1), (2, 38, 0.5, 1), (2.5, 44, 0.5, 0), (3, 43, 0.5, 0), (3.5, 41, 0.5, 0)]
    turn = [(0, 38, 0.5, 1), (0.5, 38, 0.5, 1), (1, 36, 1, 0), (2, 34, 1, 0), (3, 33, 0.5, 0), (3.5, 36, 0.5, 0)]
    wide_ = [(0, 38, 4), (4, 34, 4), (8, 41, 4), (12, 36, 2), (14, 33, 2)]
    for bar in range(16):
        at = bar * 4
        if bar % 16 < 8:
            for step, n, beats, muted in (turn if bar % 4 == 3 else riff):
                for pan in (-0.8, 0.8):
                    song.add(at + step, power(n, beats * song.beat + 0.06, 9 if pan < 0 else 11, bool(muted)), 0.5, pan)
                song.add(at + step, bass(n - 12, beats * song.beat + 0.05), 0.5)
        elif bar % 4 == 0 and bar < 16:
            for step, n, beats in wide_:
                for pan in (-0.8, 0.8):
                    song.add(at + step, power(n, beats * song.beat + 0.1, 9 if pan < 0 else 12), 0.42, pan)
                for e in range(beats * 2):
                    song.add(at + step + e * 0.5, bass(n - 12, 0.5 * song.beat + 0.04), 0.5)
        for step in (0, 0.5, 1.75, 2.5) if bar % 2 == 0 else (0, 1.5, 1.75, 2.5, 3.5):
            song.add(at + step, kick(), 1.0)
        for step in (1, 3):
            song.add(at + step, snare(), 0.75)
        for step in range(8):
            song.add(at + step * 0.5, hat(step == 7), 0.24 if step % 2 == 0 else 0.15, 0.35)
        if bar % 4 == 0:
            song.add(at, cymbal(), 0.35, -0.3)
        if bar % 8 == 7:
            for k in range(8):
                song.add(at + 2 + k * 0.25, tom(92 - 6 * k), 0.8, -0.5 + k * 0.14)
    for at, line, beats in ((32, ((0, 69), (3, 70)), 4), (36, ((0, 65), (3, 62)), 4), (40, ((0, 69), (2, 72)), 4), (44, ((0, 74), (1.5, 73)), 4), (48, ((0, 74),), 4), (52, ((0, 77), (2, 74)), 4), (56, ((0, 72), (2, 69)), 4), (60, ((0, 68), (2, 69)), 3.8)):
        song.add(at, slide([(w * song.beat, n) for w, n in line], beats * song.beat + 0.1), 0.22, 0.1)
    return np.tanh(song.echoed(0.9, 0.18, 4000) * 0.55)


def on_air(x):
    """What is left of a record after a county transmitter and a six-inch speaker."""
    one = b.band(np.mean(x, axis=1), 170, 4200, 2)
    one = np.tanh(one / (np.std(one) * 3.2)) + 0.012 * b.band(b.noise(len(one) / RATE), 800, 5000)[:len(one)]
    return one


def radio_rock(_i):
    """Exit 9, by nobody you've heard of. E minor, windows down."""
    song = Song(80, 126)
    verse, chorus = [40, 40, 43, 45], [48, 43, 38, 40]
    for bar in range(20):
        at = bar * 4
        loud = 8 <= bar < 16
        n = (chorus if loud else verse)[bar % 4]
        for step in range(8):
            accent = step in (0, 3, 6)
            song.add(at + step * 0.5, power(n, song.beat * (0.95 if loud else 0.5), 5 if not loud else 8, not loud and not accent), 0.4 if loud else 0.3, -0.5)
            song.add(at + step * 0.5, bass(n - 12, song.beat * 0.5), 0.55)
            song.add(at + step * 0.5, hat(loud and step % 2 == 1), 0.2, 0.3)
        for step in (0, 2, 2.5):
            song.add(at + step, kick(), 0.9)
        for step in (1, 3):
            song.add(at + step, snare(), 0.75)
        if not loud:
            for step, up in ((0, 24), (0.75, 27), (1.5, 31), (2.25, 27), (3, 29)):
                song.add(at + step, string(40 + up, 1.2, 0.6, 0.996), 0.35, 0.5)
        if bar in (0, 8, 16):
            song.add(at, cymbal(), 0.5)
    for at, line, beats in ((32, ((0, 76), (1, 74), (2, 71)), 3.6), (36, ((0, 74), (2, 71)), 3.6), (40, ((0, 69), (1, 71), (2, 74)), 3.6), (44, ((0, 71),), 3.4), (48, ((0, 76), (1, 79), (2, 78)), 3.6), (52, ((0, 74), (2, 71)), 3.6), (56, ((0, 69), (1, 66), (2, 69)), 3.6), (60, ((0, 64),), 4)):
        song.add(at, slide([(w * song.beat, n) for w, n in line], beats * song.beat), 0.4)
    return on_air(song.echoed(0.8, 0.2))


def radio_country(_i):
    """Left the Porch Light On. G, and in no hurry."""
    song = Song(64, 88)
    chords = {"G": (43, 50, 55, 59, 62), "C": (48, 52, 55, 60, 64), "D": (38, 50, 54, 57, 62), "e": (40, 52, 55, 59, 64)}
    for bar, name in enumerate("GGCGGeDDGGCGeCDG"):
        c = chords[name]
        at = bar * 4
        for step, n in ((0, c[0]), (2, c[0] + 7 if name != "D" else 45)):
            song.add(at + step, bass(n - 12 if n > 45 else n, 1.1), 0.6)
        for step in (1, 3):
            for k, n in enumerate(c[1:]):
                song.add(at + step + k * 0.02, string(n + 12 if n < 50 else n, 0.7, 0.55, 0.991, k), 0.3, 0.3)
            song.add(at + step, hat(), 0.25)
        for k, n in enumerate((c[2], c[4], c[3], c[4])):
            song.add(at + k + 0.5, string(n + 12, 1.0, 0.7, 0.994, k), 0.24, -0.4)
    for at, line, beats in ((0, ((0, 71), (1, 74)), 3.5), (4, ((0, 74), (2, 71)), 3.5), (8, ((0, 72), (1.5, 76)), 3.6), (12, ((0, 74),), 3.4), (16, ((0, 71), (1, 74), (2, 79)), 3.6), (20, ((0, 78), (1.5, 76)), 3.4), (24, ((0, 74), (2, 69)), 6),
                            (32, ((0, 71), (1, 74)), 3.5), (36, ((0, 79), (2, 74)), 3.5), (40, ((0, 76), (1.5, 72)), 3.6), (44, ((0, 71), (1, 69), (2, 67)), 3.6), (48, ((0, 71), (2, 76)), 3.6), (52, ((0, 76), (2, 72)), 3.6), (56, ((0, 69), (2, 66)), 3.6), (60, ((0, 67),), 3.8)):
        song.add(at, slide([(w * song.beat, n) for w, n in line], beats * song.beat, 0.35), 0.34, 0.1)
    return on_air(song.echoed(1.0, 0.25))


def morning(_i):
    """After. The same guitar, and this time it goes home."""
    song = Song(64, 66)
    chords = [(38, 50, 57, 62, 66), (37, 49, 57, 61, 64), (35, 47, 54, 59, 62), (43, 50, 55, 59, 62), (38, 50, 57, 62, 66), (45, 52, 57, 61, 64), (43, 50, 55, 59, 67), (45, 50, 57, 62, 64)]
    for bar in range(16):
        c = chords[bar % 8]
        for step, which in enumerate((0, 1, 2, 3, 4, 3, 2, 3)):
            song.add(bar * 4 + step * 0.5, string(c[which] + (0 if which else 12), 3.6, 0.42, 0.998, step % 3), 0.4 if step else 0.5, -0.2)
        for n, pan in ((c[1], -0.5), (c[2], 0.5), (c[4], 0.0)):
            song.add(bar * 4 - 0.5, bowed(n + (12 if bar >= 8 and n == c[4] else 0), 4.8, 1500, 1.6), 0.18 if bar < 4 else 0.36, pan)
        song.add(bar * 4, bass(c[0] - (12 if c[0] > 40 else 0), 3.4), 0.36)
    for at, n, beats in ((34, 74, 3), (37, 73, 3), (40, 71, 3.5), (44, 69, 3.5), (48, 74, 3), (51, 76, 4), (56, 78, 3.5), (60, 76, 3.8)):
        song.add(at, bowed(n, beats * song.beat, 2600, 0.7), 0.3, 0.3)
    return song.echoed(3.0, 0.5, 3200)


SCORE = {name: (make, 1, peak, True) for name, make, peak in (
    ("music_menu", menu, 0.8), ("music_night", night, 0.7), ("music_watched", watched, 0.8), ("music_fight", fight, 0.85),
    ("music_morning", morning, 0.8), ("radio_rock", radio_rock, 0.7), ("radio_country", radio_country, 0.7))}
