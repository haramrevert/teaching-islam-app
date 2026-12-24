#!/usr/bin/env python3
"""Makes every sound of lib/features/feedback/ from scratch.

No recordings or samples are used: each sound is calculated here, so it falls under the
app's own licence. Needs numpy and ffmpeg (with libvorbis).

    python3 tool/make_sounds.py             # writes assets/sounds/<set>/<moment>_<n>.ogg

Each moment has three variations, and its main hit falls at the time in HIT, which the Dart
side (Moment.hitAt) repeats.
"""

import pathlib
import subprocess
import sys

import numpy as np

SR = 44100
OUT = pathlib.Path(__file__).parent.parent / 'assets' / 'sounds'

# Seconds from the start to the main hit, and the length of the sound.
HIT = {
    'topic_passed': 0.15,
    'topic_rooted': 0.15,
    'goal_reached': 0.15,
    'branch_passed': 0.15,
    'level_gained': 2.4,
    'tree_finished': 2.4,
}
LENGTH = {
    'topic_passed': 2.1,
    'topic_rooted': 1.6,
    'goal_reached': 1.9,
    'branch_passed': 2.8,
    'level_gained': 3.8,
    'tree_finished': 5.0,
}


# --- building blocks ---------------------------------------------------------------------


def env(n, attack, decay):
    """A quick smooth start and an even dying away: the shape of a struck object."""
    t = np.arange(n) / SR
    rise = np.sin(np.clip(t / attack, 0, 1) * np.pi / 2) ** 2
    return rise * np.exp(-np.maximum(t - attack, 0) / decay)


def band(noise, lo, hi, soft=0.35):
    """Keeps the part of a noise between lo and hi Hz, with soft edges."""
    f = np.maximum(np.fft.rfftfreq(len(noise), 1 / SR), 1)
    gain = np.exp(-0.5 * (np.minimum(np.log2(f / lo), 0) / soft) ** 2)
    gain *= np.exp(-0.5 * (np.maximum(np.log2(f / hi), 0) / soft) ** 2)
    out = np.fft.irfft(np.fft.rfft(noise) * gain, len(noise))
    return out / (np.abs(out).max() + 1e-9)


def modes(freq, partials, length, attack=0.003):
    """A struck object: a few vibrations, (ratio, strength, decay in seconds) each."""
    n = int(length * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for ratio, level, decay in partials:
        if freq * ratio < SR / 2.5:
            out += level * np.sin(2 * np.pi * freq * ratio * t) * env(n, attack, decay)
    return out


class Take:
    """One sound being put together on a timeline."""

    def __init__(self, length, rng):
        self.x = np.zeros(int(length * SR))
        self.rng = rng

    def add(self, at, sound, level=1.0):
        i = max(int(at * SR), 0)
        n = min(len(sound), len(self.x) - i)
        if n > 0:
            self.x[i : i + n] += level * sound[:n]

    def noise(self, length, lo, hi):
        return band(self.rng.standard_normal(int(length * SR)), lo, hi)


def room(x, rng, amount, size=0.5):
    """A small, soft room around the sound."""
    n = int(size * 2.2 * SR)
    tail = band(rng.standard_normal(n), 250, 3200) * np.exp(-np.arange(n) / SR / size * 3)
    tail[: int(0.008 * SR)] = 0
    m = len(x) + n
    wet = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(tail, m), m)[: len(x)]
    return x + amount * wet * np.abs(x).max() / (np.abs(wet).max() + 1e-9)


# --- the materials -----------------------------------------------------------------------
# Each has: touch (the press-in and small steps), hit (the main sound), grow (a texture that
# runs while the branch grows) and deep (a low, calm version of the hit).
# `step` counts up as the tree grows; `big` is 0 to 1.


class Pen:
    """A reed pen on paper, and a page laid down."""

    natural = True
    wet = 0.10

    def stroke(self, k, length, level=1.0):
        n = int(length * SR)
        t = np.linspace(0, 1, n)
        grain = k.noise(length, 1400, 5200)
        # The nib catches the paper's fibres a little irregularly.
        catch = 0.55 + 0.45 * band(k.rng.standard_normal(n), 18, 70)
        return level * grain * catch * np.sin(np.pi * t) ** 0.6 * (0.6 + 0.4 * t)

    def page(self, k, big):
        length = 0.34 + 0.2 * big
        n = int(length * SR)
        t = np.linspace(0, 1, n)
        air = k.noise(length, 500, 2600) * t**2 * (1 - t) * 5
        crackle = k.noise(length, 2200, 6500) * (k.rng.random(n) > 0.9965)
        crackle = np.convolve(crackle, np.exp(-np.arange(200) / 40), 'same') * t
        return 0.5 * air + 0.5 * crackle

    def touch(self, k, at, step, level):
        k.add(at, self.stroke(k, 0.09), 0.5 * level)

    def hit(self, k, at, big):
        page = self.page(k, big)
        k.add(at - len(page) / SR, page, 0.55)
        thump = modes(150 - 18 * big, [(1, 0.6, 0.06), (2.1, 0.45, 0.04), (3.3, 0.3, 0.025)], 0.5)
        k.add(at, thump, 0.6)
        k.add(at, k.noise(0.16, 380, 2000) * env(int(0.16 * SR), 0.002, 0.03), 1.0)

    def deep(self, k, at):
        k.add(at, modes(130, [(1, 0.6, 0.1), (1.9, 0.5, 0.06), (3.2, 0.3, 0.04)], 0.6, 0.006), 0.6)
        k.add(at, k.noise(0.25, 280, 1100) * env(int(0.25 * SR), 0.004, 0.05), 0.9)
        k.add(at + 0.22, self.stroke(k, 0.45), 0.28)

    def grow(self, k, start, end, level):
        t = start
        while t < end - 0.1:
            length = k.rng.uniform(0.13, 0.3)
            k.add(t, self.stroke(k, min(length, end - t)), level * 0.42)
            t += length + k.rng.uniform(0.03, 0.09)


class Tile:
    """Small glazed tiles set into place on stone."""

    natural = True
    wet = 0.16

    def clack(self, k, freq, body=0.4):
        # The ratios of a small free plate: clearly an object, not a musical note.
        parts = [(1, 1, 0.022), (1.51, 0.7, 0.017), (2.33, 0.5, 0.012), (3.61, 0.25, 0.007)]
        out = modes(freq, parts, 0.25, 0.0008)
        out += body * modes(freq * 0.23, [(1, 1, 0.035)], 0.25, 0.002)
        n = len(out)
        return out + 0.3 * k.noise(0.25, 1500, 7000) * env(n, 0.0005, 0.004)

    def touch(self, k, at, step, level):
        k.add(at, self.clack(k, 1150 * k.rng.uniform(0.93, 1.07), 0.2), 0.42 * level)

    def hit(self, k, at, big):
        k.add(at - 0.055, self.clack(k, 1240, 0.3), 0.35)
        k.add(at, self.clack(k, 860 - 120 * big, 1.0), 1.0)
        k.add(at, modes(190 - 25 * big, [(1, 0.6, 0.06), (2.2, 0.5, 0.04)], 0.4), 0.6)

    def deep(self, k, at):
        k.add(at, self.clack(k, 520, 1.0), 1.0)
        k.add(at, modes(170, [(1, 0.6, 0.1), (2.3, 0.5, 0.07)], 0.5, 0.004), 0.7)

    def grow(self, k, start, end, level):
        steps = max(int((end - start) / 0.17), 2)
        for i in range(steps):
            at = start + (end - start) * i / steps + k.rng.uniform(-0.012, 0.012)
            freq = 1000 * k.rng.uniform(0.9, 1.12)
            k.add(at, self.clack(k, freq, 0.25), level * (0.26 + 0.14 * i / steps))


class Water:
    """Drops falling into a still basin."""

    natural = True
    wet = 0.30

    def drop(self, freq, decay=0.055, rise=0.35):
        # A drop's bubble rings, and rises in pitch as it nears the surface.
        n = int(0.5 * SR)
        t = np.arange(n) / SR
        f = freq * (1 + rise * (1 - np.exp(-t / 0.045)))
        return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(n, 0.004, decay)

    def touch(self, k, at, step, level):
        k.add(at, self.drop(780 * k.rng.uniform(0.85, 1.2), 0.03), 0.4 * level)

    def hit(self, k, at, big):
        k.add(at, self.drop(430 - 90 * big, 0.10 + 0.04 * big, 0.5), 1.0)
        k.add(at + 0.075, self.drop(690, 0.05), 0.4)
        k.add(at, k.noise(0.3, 700, 2600) * env(int(0.3 * SR), 0.01, 0.05), 0.12 + 0.12 * big)

    def deep(self, k, at):
        k.add(at, self.drop(235, 0.17, 0.35), 1.0)
        k.add(at + 0.26, self.drop(380, 0.06), 0.22)

    def grow(self, k, start, end, level):
        t = start
        while t < end:
            part = (t - start) / (end - start)
            freq = (560 + 420 * part) * k.rng.uniform(0.85, 1.18)
            k.add(t, self.drop(freq, 0.032), level * k.rng.uniform(0.16, 0.34))
            t += k.rng.uniform(0.07, 0.19)


# The tone-like sets share these notes: a five-note scale without tense steps, in just
# (simple whole-number) tuning, rising as things grow.
SCALE = [1, 9 / 8, 5 / 4, 3 / 2, 5 / 3]


def note(root, i):
    return root * SCALE[i % 5] * 2 ** (i // 5)


class Tones:
    natural = False
    wet = 0.2
    root = 392.0

    def tone(self, k, freq, level=1.0, long=1.0):
        raise NotImplementedError

    def touch(self, k, at, step, level):
        k.add(at, self.tone(k, note(self.root, step), long=0.5), 0.4 * level)

    def hit(self, k, at, big):
        # Root, third and fifth almost together, like fingers rolling over a chord.
        chord = [0, 2, 3, 5] if big < 0.5 else [-5, 0, 2, 3, 5, 7]
        for j, i in enumerate(chord):
            k.add(at + 0.028 * j, self.tone(k, note(self.root, i), long=1 + big), 0.62)

    def deep(self, k, at):
        k.add(at, self.tone(k, note(self.root, -2), long=1.6), 0.9)
        k.add(at + 0.16, self.tone(k, note(self.root, 0), long=1.6), 0.6)

    def grow(self, k, start, end, level):
        steps = max(int((end - start) / 0.21), 2)
        climb = [0, 1, 2, 3, 5, 6, 7, 8, 10]
        for i in range(steps):
            at = start + (end - start) * i / steps
            wander = k.rng.choice([0, 0, 1])
            pick = climb[min(i + wander, len(climb) - 1)]
            k.add(at, self.tone(k, note(self.root, pick), long=0.7), level * 0.34)


class Wood(Tones):
    """Wooden bars struck with a soft mallet."""

    wet = 0.16
    root = 349.23

    def tone(self, k, freq, long=1.0):
        d = 0.24 * long * (349 / freq) ** 0.5
        out = modes(freq, [(1, 1, d), (3.98, 0.16, d * 0.25), (9.2, 0.05, d * 0.08)], 1.6)
        knock = k.noise(0.05, 250, 1300) * env(int(0.05 * SR), 0.001, 0.008)
        out[: len(knock)] += 0.18 * knock
        return out


class String(Tones):
    """A plucked gut string."""

    wet = 0.14
    root = 293.66

    def tone(self, k, freq, long=1.0):
        parts = []
        pluck = k.rng.uniform(0.22, 0.28)
        for h in range(1, 14):
            level = np.sin(np.pi * h * pluck) / h**1.35
            parts.append((h * (1 + 0.00012 * h * h) ** 0.5, level, 0.55 * long / h**0.75))
        return modes(freq, parts, 1.8, 0.0025) * 0.95


class Glass(Tones):
    """The rim of a small glass, touched lightly."""

    wet = 0.28
    root = 440.0

    def tone(self, k, freq, long=1.0):
        d = 0.42 * long
        slow = 1 + 0.6 / freq  # two almost equal tones: a slow, gentle shimmer
        return modes(
            freq,
            [(1, 0.7, d), (slow, 0.5, d), (2, 0.16, d * 0.5), (3.01, 0.05, d * 0.25)],
            1.9,
            0.012,
        )


SETS = {
    'pen': Pen(),
    'tile': Tile(),
    'water': Water(),
    'wood': Wood(),
    'string': String(),
    'glass': Glass(),
}


# --- the moments -------------------------------------------------------------------------


def make(name, moment, n):
    s = SETS[name]
    rng = np.random.default_rng([list(SETS).index(name), list(HIT).index(moment), n])
    k = Take(LENGTH[moment], rng)
    if moment == 'topic_passed':
        s.touch(k, 0.0, 0, 0.6)
        s.hit(k, 0.15, 0.1)
        s.grow(k, 0.38, 1.3, 0.75)
        s.touch(k, 1.4, 5 + n % 2 * 2, 1.0)
    elif moment == 'topic_rooted':
        s.deep(k, 0.15)
    elif moment == 'goal_reached':
        s.hit(k, 0.15, 0.3)
        s.touch(k, 0.48, 5, 0.8)
        s.touch(k, 0.66 + 0.03 * n, 7, 0.9)
    elif moment == 'branch_passed':
        s.hit(k, 0.15, 0.8)
        s.grow(k, 0.45, 1.75, 0.8)
        s.touch(k, 1.9, 7, 1.0)
    elif moment == 'level_gained':
        s.grow(k, 0.1, 2.15, 0.8)
        s.hit(k, 2.4, 1.0)
    else:
        s.grow(k, 0.1, 2.15, 0.8)
        s.hit(k, 2.4, 1.0)
        s.grow(k, 2.75, 3.7, 0.9)
        s.hit(k, 3.85, 0.6)
    x = room(k.x, rng, s.wet)
    # No rumble that small speakers turn into rattle, and nothing shrill.
    f = np.fft.rfftfreq(len(x), 1 / SR)
    x = np.fft.irfft(np.fft.rfft(x) * (f / (f + 45)) / (1 + (f / 7500) ** 4), len(x))
    fade = int(0.25 * SR)
    x[-fade:] *= np.cos(np.linspace(0, np.pi / 2, fade)) ** 2
    return x


def loudness(x):
    """Level of the loudest 100 ms as a phone plays it: its speaker is weak below 500 Hz."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    y = np.fft.irfft(np.fft.rfft(x) / (1 + (500 / np.maximum(f, 1)) ** 4) ** 0.5, len(x)) ** 2
    w = int(0.1 * SR)
    c = np.cumsum(np.insert(y, 0, 0))
    return np.sqrt((c[w:] - c[:-w]).max() / w)


def main():
    for name in sys.argv[1:] or SETS:
        folder = OUT / name
        folder.mkdir(parents=True, exist_ok=True)
        for moment in HIT:
            for n in range(1, 4):
                x = make(name, moment, n)
                x *= (0.06 if moment == 'topic_rooted' else 0.09) / loudness(x)
                peak = np.abs(x).max()
                if peak > 0.85:
                    x *= 0.85 / peak
                subprocess.run(
                    ['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1',
                     '-i', '-', '-c:a', 'libvorbis', '-q:a', '2', '-map_metadata', '-1',
                     '-fflags', '+bitexact', '-flags:a', '+bitexact',
                     str(folder / f'{moment}_{n}.ogg')],
                    input=x.astype('<f4').tobytes(), check=True)
        print(name, sum(p.stat().st_size for p in folder.iterdir()) // 1024, 'KB')


if __name__ == '__main__':
    main()
