#!/usr/bin/env python3
"""Synthesize the game's original music (no third-party samples).

Tanpura-style drone, a soft bamboo-flute melody and, for the morning
theme, birdsong. Pure standard library; output is deterministic.
    python3 tools/generate_music.py
"""
import array
import math
import pathlib
import random
import wave

RATE = 22050
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets/audio/music"
SA = 261.63  # C4


def note(semitones):
    return SA * 2 ** (semitones / 12)


def add(buf, start, samples):
    n = len(buf)
    offset = int(start * RATE)
    for i, value in enumerate(samples):
        buf[(offset + i) % n] += value  # wraps, so the loop is seamless


def pluck(freq, length, gain):
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        env = min(t / 0.02, 1.0) * math.exp(-t * 1.1) * min((length - t) / 0.1, 1.0)
        tone = sum(math.sin(2 * math.pi * freq * h * t) / h ** 1.3 *
                   (1 + 0.3 * math.sin(2 * math.pi * (0.7 + h * 0.13) * t))
                   for h in range(1, 8))
        out.append(gain * env * tone)
    return out


def flute(freq, length, gain, rng, glide_from=None):
    out = []
    phase = 0.0
    breath = 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        current = freq
        if glide_from and t < 0.14:
            current = glide_from + (freq - glide_from) * (t / 0.14)
        vibrato = 1 + 0.006 * math.sin(2 * math.pi * 5.2 * t) * min(t / 0.5, 1.0)
        phase += 2 * math.pi * current * vibrato / RATE
        breath = breath * 0.6 + rng.uniform(-1, 1) * 0.4
        env = min(t / 0.09, 1.0) * min((length - t) / 0.25, 1.0)
        out.append(gain * env * (math.sin(phase) + 0.22 * math.sin(2 * phase) +
                                 0.06 * math.sin(3 * phase) + 0.05 * breath))
    return out


def chirp(rng, gain):
    out = []
    base = rng.uniform(2400, 3800)
    phase = 0.0
    for _ in range(rng.randint(2, 4)):
        length = rng.uniform(0.05, 0.11)
        sweep = rng.uniform(-900, 1400)
        for i in range(int(length * RATE)):
            x = i / (length * RATE)
            phase += 2 * math.pi * (base + sweep * x) / RATE
            out.append(gain * math.sin(math.pi * x) * math.sin(phase))
        out.extend([0.0] * int(0.04 * RATE))
    return out


def render(name, seconds, phrases, beat, birds, flute_gain):
    rng = random.Random(name)
    buf = [0.0] * int(seconds * RATE)
    # Tanpura cycle: Pa, Sa', Sa', Sa.
    cycle = [note(-5), note(0), note(0), note(-12)]
    t, i = 0.0, 0
    while t < seconds - 0.01:
        add(buf, t, pluck(cycle[i % 4], 3.0, 0.055))
        t += 1.0
        i += 1
    for start, phrase in phrases:
        t, previous = start, None
        for semitones, beats in phrase:
            add(buf, t, flute(note(semitones), beats * beat * 1.04, flute_gain, rng, previous))
            previous = note(semitones)
            t += beats * beat
    for _ in range(birds):
        add(buf, rng.uniform(0, seconds), chirp(rng, rng.uniform(0.012, 0.035)))
    peak = max(abs(v) for v in buf)
    pcm = array.array("h", (int(v / peak * 0.8 * 32767) for v in buf))
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(pcm.tobytes())


# Morning theme, pentatonic (raga Bhupali: S R G P D).
render("dhaka_morning", 32, [
    (1.5, [(4, 1), (7, 1), (9, 2), (7, 1), (4, 1), (2, 1), (4, 3)]),
    (10.0, [(7, 1), (9, 1), (12, 3), (9, 1), (7, 1), (9, 1), (7, 2)]),
    (19.0, [(12, 1), (14, 1), (16, 2), (14, 1), (12, 1), (9, 2), (7, 1),
            (4, 1), (2, 1), (0, 4)]),
], beat=0.66, birds=22, flute_gain=0.2)

# Camp theme, slow and low (komal Re, Ga, Dha of raga Bhairavi).
render("camp_1971", 32, [
    (2.0, [(0, 2), (3, 1), (5, 1), (7, 3), (8, 1), (7, 2)]),
    (13.0, [(5, 1), (7, 1), (8, 2), (7, 1), (5, 1), (3, 3)]),
    (22.0, [(3, 1), (5, 1), (3, 1), (1, 2), (0, 4)]),
], beat=0.82, birds=4, flute_gain=0.17)

# Election theme, 1970: brighter and more rhythmic (mixed Khamaj / Kafi),
# a city queuing and counting rather than a camp at dusk.
render("election_1970", 32, [
    (1.0, [(7, 1), (9, 1), (11, 1), (12, 2), (11, 1), (9, 2)]),
    (9.5, [(9, 1), (7, 1), (5, 1), (7, 2), (9, 1), (11, 3)]),
    (18.5, [(12, 1), (11, 1), (9, 1), (7, 2), (9, 1), (7, 1), (4, 3)]),
], beat=0.6, birds=8, flute_gain=0.19)

# Tension theme, used while the heat is high: fast, low and percussive
# (Bhairavi-flavoured, no birds).
render("chase_theme", 24, [
    (0.5, [(0, 1), (0, 1), (3, 1), (0, 1), (5, 2), (3, 1), (0, 1)]),
    (8.5, [(7, 1), (5, 1), (3, 1), (5, 2), (3, 1), (1, 1), (0, 2)]),
    (16.5, [(0, 1), (1, 1), (3, 1), (5, 1), (3, 1), (1, 1), (0, 3)]),
], beat=0.42, birds=0, flute_gain=0.16)

# 2024 city theme: bright, quick and modern-sounding, pentatonic over a
# busier tanpura cycle.
render("city_2024", 32, [
    (1.0, [(7, 1), (9, 1), (12, 1), (14, 2), (12, 1), (9, 1), (7, 2)]),
    (10.5, [(9, 1), (12, 1), (14, 1), (16, 2), (14, 1), (12, 1), (9, 2)]),
    (20.0, [(12, 1), (9, 1), (7, 1), (4, 2), (7, 1), (9, 1), (7, 3)]),
], beat=0.5, birds=12, flute_gain=0.2)
