#!/usr/bin/env python3
"""
AFTERSHIFT audio generator.

Synthesises every sound effect and both music loops from scratch, so the
project ships with original, royalty-free audio and no external assets.

Usage (from the project root):
    pip install numpy scipy
    python3 tools/generate_audio.py

Output: audio/*.wav  (16-bit mono, 22.05 kHz)
"""
import os
import wave
import numpy as np
from scipy.signal import butter, lfilter

SR = 22050
rng = np.random.default_rng(7)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
os.makedirs(OUT, exist_ok=True)


# ---------------------------------------------------------------- helpers
def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def note(name):
    names = {"C": 0, "C#": 1, "Db": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "F#": 6,
             "G": 7, "G#": 8, "Ab": 8, "A": 9, "Bb": 10, "B": 11}
    pitch, octave = name[:-1], int(name[-1])
    midi = 12 * (octave + 1) + names[pitch]
    return 440.0 * 2 ** ((midi - 69) / 12)


def lowpass(x, cutoff, order=2):
    b, a = butter(order, cutoff / (SR / 2), btype="low")
    return lfilter(b, a, x)


def highpass(x, cutoff, order=2):
    b, a = butter(order, cutoff / (SR / 2), btype="high")
    return lfilter(b, a, x)


def adsr(n, a=0.01, d=0.1, s=0.6, r=0.1):
    a_n, d_n, r_n = int(a * SR), int(d * SR), int(r * SR)
    s_n = max(0, n - a_n - d_n - r_n)
    env = np.concatenate([
        np.linspace(0, 1, max(a_n, 1)),
        np.linspace(1, s, max(d_n, 1)),
        np.full(s_n, s),
        np.linspace(s, 0, max(r_n, 1)),
    ])
    return env[:n] if len(env) >= n else np.pad(env, (0, n - len(env)))


def expdecay(n, rate):
    return np.exp(-np.arange(n) / SR * rate)


def sweep(f0, f1, dur, curve="exp"):
    t = t_axis(dur)
    if curve == "exp":
        f = f0 * (f1 / f0) ** (t / dur)
    else:
        f = np.linspace(f0, f1, len(t))
    phase = 2 * np.pi * np.cumsum(f) / SR
    return phase


def sine(f, dur):
    return np.sin(2 * np.pi * f * t_axis(dur))


def saw(f, dur):
    t = t_axis(dur)
    return 2 * ((f * t) % 1.0) - 1


def square(f, dur, duty=0.5):
    t = t_axis(dur)
    return np.where(((f * t) % 1.0) < duty, 1.0, -1.0)


def noise(dur):
    return rng.uniform(-1, 1, int(SR * dur))


def fit(x, n):
    return x[:n] if len(x) >= n else np.pad(x, (0, n - len(x)))


def echo(x, delay, feedback, mix, repeats=5):
    out = x.copy()
    d = int(delay * SR)
    tap = x
    for i in range(1, repeats + 1):
        tap = np.concatenate([np.zeros(d), tap])[: len(x)] * feedback
        out += tap * mix
    return out


def normalise(x, peak=0.85):
    m = np.max(np.abs(x))
    return x if m == 0 else x * (peak / m)


def fade_edges(x, ms=4):
    n = int(SR * ms / 1000)
    x = x.copy()
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    return x


def save(name, x, peak=0.85):
    x = normalise(x, peak)
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print(f"  {name}.wav  {len(x) / SR:5.2f}s  {os.path.getsize(path) // 1024} KB")


def mix_at(buf, start_s, sig, wrap=False):
    """Add `sig` into `buf` starting at start_s. With wrap=True the tail wraps
    around the end of the buffer so music loops are seamless."""
    i = int(start_s * SR)
    n = len(sig)
    if not wrap:
        end = min(len(buf), i + n)
        buf[i:end] += sig[: end - i]
        return
    idx = (np.arange(n) + i) % len(buf)
    np.add.at(buf, idx, sig)


# ------------------------------------------------------------------- SFX
def sfx_jump():
    n = int(SR * 0.2)
    s = np.sin(sweep(260, 700, 0.2)) * 0.8 + 0.2 * np.sign(np.sin(sweep(260, 700, 0.2)))
    s = lowpass(s, 4500) * expdecay(n, 9) * adsr(n, 0.004, 0.02, 0.9, 0.05)
    save("sfx_jump", fade_edges(s), 0.6)


def sfx_land():
    n = int(SR * 0.16)
    thump = np.sin(sweep(150, 50, 0.16)) * expdecay(n, 24)
    dust = lowpass(noise(0.16), 1800) * expdecay(n, 30) * 0.7
    save("sfx_land", fade_edges(thump + dust), 0.6)


def sfx_step():
    n = int(SR * 0.06)
    s = highpass(lowpass(noise(0.06), 3000), 400) * expdecay(n, 60)
    save("sfx_step", fade_edges(s), 0.25)


def sfx_shift(to_echo):
    dur = 0.5
    n = int(SR * dur)
    if to_echo:
        a, b = 180, 1500       # rising into the strange reality
        notes = [note("A3"), note("C4"), note("E4")]
    else:
        a, b = 1500, 180       # falling back to normality
        notes = [note("A3"), note("E4"), note("A4")]
    body = np.sin(sweep(a, b, dur))
    shimmer = np.sin(sweep(a, b, dur)) * np.sin(2 * np.pi * 38 * t_axis(dur))  # ring mod
    swish = lowpass(noise(dur), 6000) * (adsr(n, 0.15, 0.1, 0.4, 0.2) if to_echo else adsr(n, 0.02, 0.1, 0.4, 0.3))
    chord = sum(np.sin(2 * np.pi * f * (1 + 0.004 * k) * t_axis(dur)) for f in notes for k in (-1, 1)) / 6
    env = adsr(n, 0.02, 0.12, 0.55, 0.3)
    s = (body * 0.5 + shimmer * 0.4 + swish * 0.3 + chord * 0.6) * env
    s = echo(s, 0.11, 0.45, 0.5, 3)
    save("sfx_shift_echo" if to_echo else "sfx_shift_zero", fade_edges(s), 0.7)


def sfx_blocked():
    dur = 0.28
    n = int(SR * dur)
    s = square(110, dur, 0.35) * 0.5 + square(117, dur, 0.5) * 0.5
    s = lowpass(s, 900) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 22 * t_axis(dur)))) * adsr(n, 0.005, 0.05, 0.8, 0.08)
    save("sfx_blocked", fade_edges(s), 0.55)


def bell(freq, dur, decay=6.0):
    t = t_axis(dur)
    n = len(t)
    s = (np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(2 * np.pi * freq * 2.76 * t) * expdecay(n, decay * 1.8)
         + 0.2 * np.sin(2 * np.pi * freq * 5.4 * t) * expdecay(n, decay * 3))
    return s * expdecay(n, decay) * adsr(n, 0.002, 0.02, 1.0, 0.02)


def sfx_shard():
    total = np.zeros(int(SR * 0.9))
    for i, nm in enumerate(["E6", "G#6", "B6"]):
        mix_at(total, i * 0.06, bell(note(nm), 0.6, 5.5) * (1 - i * 0.12))
    total = echo(total, 0.14, 0.4, 0.5, 3)
    save("sfx_shard", fade_edges(total), 0.65)


def sfx_unlock():
    total = np.zeros(int(SR * 1.6))
    for i, nm in enumerate(["A4", "C5", "E5", "A5", "C6", "E6"]):
        mix_at(total, i * 0.09, bell(note(nm), 0.9, 3.5))
    pad = sum(np.sin(2 * np.pi * f * t_axis(1.3)) for f in (note("A3"), note("E4"), note("A4"))) / 3
    pad = fit(pad, int(SR * 1.3))
    mix_at(total, 0.3, pad * adsr(len(pad), 0.3, 0.2, 0.6, 0.6) * 0.5)
    total = echo(total, 0.2, 0.45, 0.5, 4)
    save("sfx_unlock", fade_edges(total), 0.75)


def sfx_death():
    dur = 0.7
    n = int(SR * dur)
    s = np.sign(np.sin(sweep(700, 55, dur))) * 0.5 + np.sin(sweep(700, 55, dur)) * 0.5
    s = lowpass(s, 3000)
    nz = lowpass(noise(dur), 2500) * expdecay(n, 6) * 0.7
    thud = np.sin(sweep(120, 35, dur)) * expdecay(n, 7)
    out = (s * expdecay(n, 4.5) + nz + thud * 0.9) * adsr(n, 0.002, 0.05, 0.8, 0.15)
    save("sfx_death", fade_edges(out), 0.75)


def sfx_checkpoint():
    total = np.zeros(int(SR * 1.3))
    for i, nm in enumerate(["C5", "G5", "C6"]):
        mix_at(total, i * 0.13, bell(note(nm), 0.9, 4.0))
    total = echo(total, 0.18, 0.4, 0.5, 3)
    save("sfx_checkpoint", fade_edges(total), 0.65)


def sfx_stomp():
    dur = 0.22
    n = int(SR * dur)
    s = np.sin(sweep(420, 90, dur)) * expdecay(n, 14)
    s += lowpass(noise(dur), 2500) * expdecay(n, 35) * 0.5
    s += bell(note("E5"), dur, 18) * 0.25
    save("sfx_stomp", fade_edges(s), 0.65)


def sfx_start():
    dur = 1.2
    n = int(SR * dur)
    chord = sum(np.sin(2 * np.pi * f * (1 + 0.003 * k) * t_axis(dur))
                for f in (note("A2"), note("E3"), note("A3"), note("C4"), note("E4")) for k in (-1, 1)) / 10
    rise = np.sin(sweep(120, 900, dur)) * 0.25 * adsr(n, 0.5, 0.2, 0.3, 0.4)
    s = (chord + rise) * adsr(n, 0.35, 0.2, 0.7, 0.45)
    s = echo(s, 0.15, 0.4, 0.4, 3)
    save("sfx_start", fade_edges(s), 0.7)


def sfx_pause(name, a, b):
    dur = 0.16
    n = int(SR * dur)
    s = (bell(note(a), dur, 14) + bell(note(b), dur, 14) * 0.0) * 1.0
    s2 = np.zeros(int(SR * 0.22))
    mix_at(s2, 0.0, bell(note(a), 0.12, 16))
    mix_at(s2, 0.07, bell(note(b), 0.15, 16))
    save(name, fade_edges(s2), 0.5)


def sfx_win():
    total = np.zeros(int(SR * 3.2))
    melody = [("A4", 0.0), ("C5", 0.16), ("E5", 0.32), ("A5", 0.48), ("G5", 0.8), ("E5", 1.0), ("A5", 1.3), ("C6", 1.7)]
    for nm, t0 in melody:
        mix_at(total, t0, bell(note(nm), 1.4, 2.6))
    pad_dur = 2.6
    pad = sum(np.sin(2 * np.pi * f * (1 + 0.003 * k) * t_axis(pad_dur))
              for f in (note("A3"), note("C4"), note("E4"), note("A4")) for k in (-1, 1)) / 8
    mix_at(total, 0.4, pad * adsr(int(SR * pad_dur), 0.3, 0.4, 0.6, 1.4) * 0.8)
    total = echo(total, 0.24, 0.5, 0.5, 5)
    save("sfx_win", fade_edges(total), 0.8)


# ----------------------------------------------------------------- music
BPM = 96
BEAT = 60 / BPM
BARS = 8
LOOP_DUR = BARS * 4 * BEAT   # 20.0 seconds exactly


def music_buf():
    return np.zeros(int(round(LOOP_DUR * SR)))


def pad_voice(freqs, dur, bright=0.3):
    t = t_axis(dur)
    s = np.zeros_like(t)
    for f in freqs:
        for d in (-0.004, 0.0, 0.004):
            s += np.sin(2 * np.pi * f * (1 + d) * t)
            s += bright * np.sin(2 * np.pi * f * 2 * (1 + d) * t) * 0.5
    return s / (len(freqs) * 3)


def pluck(freq, dur, bright=1.0):
    t = t_axis(dur)
    n = len(t)
    s = np.sin(2 * np.pi * freq * t) + 0.4 * bright * np.sin(2 * np.pi * freq * 2 * t) * expdecay(n, 10) \
        + 0.2 * bright * np.sin(2 * np.pi * freq * 3 * t) * expdecay(n, 16)
    return s * expdecay(n, 7) * adsr(n, 0.003, 0.02, 1.0, 0.03)


def kick(strength=1.0):
    n = int(SR * 0.28)
    return np.sin(sweep(130, 38, 0.28)) * expdecay(n, 13) * strength


def hat(strength=1.0):
    n = int(SR * 0.05)
    return highpass(noise(0.05), 6000) * expdecay(n, 70) * strength


def build_music(progression, bass_notes, arp_patterns, pad_oct_shift, echo_cfg, style):
    buf = music_buf()
    bar_dur = 4 * BEAT
    for bar in range(BARS):
        chord = progression[bar % len(progression)]
        root = bass_notes[bar % len(bass_notes)]
        t0 = bar * bar_dur

        # --- pad: long, slow, overlapping so it breathes
        pad_len = bar_dur + 1.4
        pad = pad_voice([f * pad_oct_shift for f in chord], pad_len)
        pad = pad * adsr(len(pad), 1.0, 0.5, 0.8, 1.3) * 0.55
        pad = lowpass(pad, 2600 if style == "zero" else 3400)
        mix_at(buf, t0, pad, wrap=True)

        # --- sub bass: pulse on the root
        for beat in range(4):
            b0 = t0 + beat * BEAT
            if style == "zero":
                dur = BEAT * 0.95
                sub = np.sin(2 * np.pi * root * t_axis(dur)) * adsr(int(SR * dur), 0.01, 0.1, 0.7, 0.1)
                mix_at(buf, b0, sub * (0.55 if beat % 2 == 0 else 0.35), wrap=True)
            else:
                if beat in (0, 2):
                    dur = BEAT * 1.8
                    sub = np.sin(2 * np.pi * root * t_axis(dur)) * adsr(int(SR * dur), 0.03, 0.2, 0.6, 0.4)
                    mix_at(buf, b0, sub * 0.55, wrap=True)

        # --- arpeggio
        pattern = arp_patterns[bar % len(arp_patterns)]
        step = BEAT / 2
        for i, idx in enumerate(pattern):
            if idx is None:
                continue
            f = chord[idx % len(chord)] * (2 if idx >= len(chord) else 1) * (1 if style == "zero" else 2)
            vel = 0.5 if i % 2 == 0 else 0.32
            if style == "echo":
                p = pluck(f, 0.5, 1.6)
                # bit-crushed "glitch" colour for the Echo reality
                p = np.round(p * 24) / 24
                p = p * 0.8
            else:
                p = pluck(f, 0.5)
            mix_at(buf, t0 + i * step, p * vel, wrap=True)

        # --- percussion
        for beat in range(4):
            b0 = t0 + beat * BEAT
            if style == "zero":
                if beat in (0, 2):
                    mix_at(buf, b0, kick(0.7), wrap=True)
                mix_at(buf, b0 + BEAT / 2, hat(0.25), wrap=True)
            else:
                # heartbeat thump: two soft hits at the start of each bar
                if beat == 0:
                    mix_at(buf, b0, kick(0.55), wrap=True)
                    mix_at(buf, b0 + BEAT * 0.38, kick(0.35), wrap=True)
                if beat in (1, 3):
                    mix_at(buf, b0 + BEAT * 0.75, hat(0.18), wrap=True)

    # circular delay so the loop stays seamless (tails wrap round the end)
    delay, fb, wet = echo_cfg
    d = int(delay * SR)
    out = buf.copy()
    tap = buf
    for i in range(1, 6):
        tap = np.roll(tap, d) * fb
        out += tap * wet
    out = lowpass(out, 7500 if style == "zero" else 9000)
    return out


def music_zero():
    # A minor: Am - F - C - G (warm, wistful, "the real world")
    prog = [
        [note("A3"), note("C4"), note("E4")],
        [note("F3"), note("A3"), note("C4")],
        [note("C4"), note("E4"), note("G4")],
        [note("G3"), note("B3"), note("D4")],
    ]
    bass = [note("A1"), note("F1"), note("C2"), note("G1")]
    arps = [
        [0, 1, 2, 1, 2, 1, 0, 1],
        [0, 2, 1, 2, 3, 2, 1, 0],
        [0, 1, 2, 3, 2, 1, 2, 1],
        [0, 2, 1, 2, 0, 1, 2, 3],
    ]
    out = build_music(prog, bass, arps, 1.0, (BEAT * 0.75, 0.5, 0.45), "zero")
    # loop-safe gentle fade at ~0 isn't needed: tails already wrapped
    save("music_zero", out, 0.7)


def music_echo():
    # A phrygian dominant flavour: Am - Bb - Fmaj7 - E (uneasy, "the echo")
    prog = [
        [note("A3"), note("C4"), note("E4")],
        [note("Bb3"), note("D4"), note("F4")],
        [note("F3"), note("A3"), note("C4"), note("E4")],
        [note("E3"), note("G#3"), note("B3")],
    ]
    bass = [note("A1"), note("Bb1"), note("F1"), note("E1")]
    arps = [
        [0, None, 2, None, 1, None, 2, 1],
        [2, 1, None, 0, 2, None, 1, None],
        [0, 3, None, 2, None, 1, 3, None],
        [1, None, 2, 1, 0, None, 2, 0],
    ]
    out = build_music(prog, bass, arps, 1.0, (BEAT * 1.5, 0.55, 0.55), "echo")
    save("music_echo", out, 0.7)


if __name__ == "__main__":
    print("Generating AFTERSHIFT audio ->", os.path.abspath(OUT))
    sfx_jump()
    sfx_land()
    sfx_step()
    sfx_shift(True)
    sfx_shift(False)
    sfx_blocked()
    sfx_shard()
    sfx_unlock()
    sfx_death()
    sfx_checkpoint()
    sfx_stomp()
    sfx_start()
    sfx_pause("sfx_pause", "E5", "A4")
    sfx_pause("sfx_resume", "A4", "E5")
    sfx_win()
    music_zero()
    music_echo()
    print("Done.")
