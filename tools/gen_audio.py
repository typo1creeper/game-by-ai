#!/usr/bin/env python3
"""Generate all game audio (music loop + SFX) as WAV files using only the stdlib.

Run:  python3 tools/gen_audio.py
Output: assets/audio/*.wav
"""
import math
import os
import random
import struct
import wave

SR = 44100
TAU = math.tau
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")

random.seed(1337)


def clamp16(x):
    x = max(-1.0, min(1.0, x))
    return int(x * 32767)


def write_wav(path, samples, stereo=False):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(2 if stereo else 1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = bytearray()
        if stereo:
            for l, r in samples:
                frames += struct.pack("<hh", clamp16(l), clamp16(r))
        else:
            for s in samples:
                frames += struct.pack("<h", clamp16(s))
        w.writeframes(bytes(frames))
    print("wrote", os.path.relpath(path), f"{len(samples)/SR:.2f}s")


# ---------------------------------------------------------------- helpers

def noise():
    return random.uniform(-1.0, 1.0)


def sine(f, t):
    return math.sin(TAU * f * t)


def square(f, t):
    return 1.0 if (f * t) % 1.0 < 0.5 else -1.0


def saw(f, t):
    return 2.0 * ((f * t) % 1.0) - 1.0


def tri(f, t):
    return 4.0 * abs(((f * t) % 1.0) - 0.5) - 1.0


class LP:
    """One-pole lowpass with fixed cutoff."""

    def __init__(self, cutoff):
        self.a = math.exp(-TAU * cutoff / SR)
        self.y = 0.0

    def tick(self, x):
        self.y = x * (1.0 - self.a) + self.a * self.y
        return self.y


def env(t, attack, decay):
    a = min(t / max(attack, 1e-6), 1.0)
    d = math.exp(-t / max(decay, 1e-6))
    return a * d


def render_sfxs():
    def burst(dur, fn, amp=0.5):
        n = int(dur * SR)
        return [fn(i / SR) * amp for i in range(n)]

    def sweep_osc(kind, f0, f1, dur, expo=3.0):
        """Oscillator whose frequency glides f0 -> f1."""
        n = int(dur * SR)
        out = []
        phase = 0.0
        for i in range(n):
            t = i / SR
            k = t / dur
            f = f1 + (f0 - f1) * math.exp(-expo * k)
            phase += TAU * f / SR
            if kind == "square":
                s = 1.0 if phase % TAU < math.pi else -1.0
            elif kind == "tri":
                s = 4.0 * abs((phase % TAU) / TAU - 0.5) - 1.0
            else:
                s = math.sin(phase)
            out.append(s)
        return out

    # --- shoot: short square blip ---
    def shoot():
        dur = 0.09
        base = sweep_osc("square", 820, 240, dur, 4.0)
        out = []
        lp = LP(2600)
        for i, s in enumerate(base):
            t = i / SR
            out.append(lp.tick(s) * env(t, 0.001, 0.03) * 0.30)
        return out

    # --- enemy_hit ---
    def enemy_hit():
        dur = 0.09
        out = []
        lp = LP(1800)
        for i in range(int(dur * SR)):
            t = i / SR
            s = tri(520 - 340 * (t / dur), t) + noise() * 0.6
            out.append(lp.tick(s) * env(t, 0.001, 0.025) * 0.34)
        return out

    # --- explosion ---
    def explosion(big=False):
        dur = 0.85 if big else 0.42
        n = int(dur * SR)
        out = []
        y = 0.0
        sub_phase = 0.0
        for i in range(n):
            t = i / SR
            k = t / dur
            cutoff = 3600.0 * math.exp(-4.0 * k) + 120.0
            a = math.exp(-TAU * cutoff / SR)
            x = noise() * 0.9
            y = x * (1.0 - a) + y * a
            sub_phase += TAU * (120.0 * math.exp(-t * 6.0) + 36.0) / SR
            s = y * 0.85 + math.sin(sub_phase) * 0.5 * math.exp(-t * 5.0)
            out.append(s * env(t, 0.002, dur * 0.45) * (0.9 if big else 0.75))
        return out

    # --- pickup: two rising blips ---
    def pickup():
        n = int(0.16 * SR)
        out = [0.0] * n
        for start, f0, f1 in [(0.0, 480, 950), (0.075, 720, 1400)]:
            for i in range(int(0.06 * SR)):
                idx = int((start + i / SR) * SR)
                if idx >= n:
                    break
                t = i / SR
                f = f1 + (f0 - f1) * math.exp(-3.0 * t / 0.06)
                out[idx] += sine(f, t) * env(t, 0.001, 0.03) * 0.30
        return out

    # --- levelup: little arpeggio ---
    def levelup():
        notes = [523.25, 659.25, 783.99, 1046.5]
        out = []
        for ni, f in enumerate(notes):
            dur = 0.09
            for i in range(int(dur * SR)):
                t = i / SR
                s = sine(f, t) + 0.35 * square(f, t)
                out.append(s * env(t, 0.002, 0.05) * 0.30)
        return out

    # --- player_hit ---
    def player_hit():
        dur = 0.30
        base = sweep_osc("square", 420, 60, dur, 5.0)
        out = []
        lp = LP(900)
        for i, s in enumerate(base):
            t = i / SR
            out.append((lp.tick(s) * 0.7 + noise() * 0.4 * math.exp(-t * 30)) * env(t, 0.001, 0.08) * 0.6)
        return out

    # --- dash: whoosh ---
    def dash():
        dur = 0.17
        n = int(dur * SR)
        out = []
        lp = LP(400)
        y = 0.0
        for i in range(n):
            t = i / SR
            k = t / dur
            a = math.exp(-TAU * (300.0 + 2600.0 * k) / SR)
            x = noise()
            y = x * (1.0 - a) + y * a
            hp = x - y  # highpass-ish
            sweep = sine(200.0 + 900.0 * k, t) * 0.18
            out.append((hp * 0.8 + sweep) * env(t, 0.01, 0.06) * 0.5)
        return out

    # --- boss_warn: two low horns ---
    def boss_warn():
        out = []
        for f in [72.0, 108.0]:
            dur = 0.42
            lp = LP(520)
            for i in range(int(dur * SR)):
                t = i / SR
                trem = 0.7 + 0.3 * math.sin(TAU * 9.0 * t)
                s = lp.tick(saw(f, t) * 0.8 + square(f * 2.0, t) * 0.2)
                out.append(s * trem * env(t, 0.04, 0.3) * 0.5)
        return out

    # --- wave_clear: chime ---
    def wave_clear():
        out = []
        for f, dur in [(392.0, 0.14), (523.25, 0.28)]:
            for i in range(int(dur * SR)):
                t = i / SR
                s = sine(f, t) + 0.4 * sine(f * 2.0, t)
                out.append(s * env(t, 0.002, dur * 0.5) * 0.32)
        return out

    # --- ui_click ---
    def ui_click():
        dur = 0.05
        return [sine(1150, i / SR) * env(i / SR, 0.001, 0.015) * 0.28 for i in range(int(dur * SR))]

    # --- upgrade ---
    def upgrade():
        n = int(0.28 * SR)
        out = [0.0] * n
        dur = 0.14
        for i in range(int(dur * SR)):
            t = i / SR
            f = 980.0 + (320.0 - 980.0) * math.exp(-3.0 * t / dur)
            out[i] += sine(f, t) * env(t, 0.002, 0.05) * 0.30
        for start, f in [(0.10, 1318.5), (0.16, 1568.0)]:
            for i in range(int(0.08 * SR)):
                idx = int((start + i / SR) * SR)
                if idx < n:
                    t = i / SR
                    out[idx] += sine(f, t) * env(t, 0.001, 0.03) * 0.18
        return out

    for name, fn in [
        ("shoot", shoot),
        ("enemy_hit", enemy_hit),
        ("explosion", lambda: explosion(False)),
        ("big_explosion", lambda: explosion(True)),
        ("pickup", pickup),
        ("levelup", levelup),
        ("player_hit", player_hit),
        ("dash", dash),
        ("boss_warn", boss_warn),
        ("wave_clear", wave_clear),
        ("ui_click", ui_click),
        ("upgrade", upgrade),
    ]:
        write_wav(os.path.join(OUT, f"{name}.wav"), fn())


# ---------------------------------------------------------------- music

def render_music():
    BPM = 122.0
    beat = 60.0 / BPM
    bar = beat * 4.0
    bars = 4
    n = int(bar * bars * SR)
    L = [0.0] * n
    R = [0.0] * n

    # Chord progression: Am, F, C, G (root, [chord tones])
    chords = [
        (110.0, [110.0, 130.81, 164.81, 220.0]),    # A2 C3 E3 A3
        (87.31, [87.31, 110.0, 130.81, 174.61]),    # F2 A2 C3 F3
        (130.81, [130.81, 164.81, 196.0, 261.63]),  # C3 E3 G3 C4
        (98.0, [98.0, 123.47, 146.83, 196.0]),      # G2 B2 D3 G3
    ]

    def add(start_idx, dur, l, r, amp):
        end = min(n, start_idx + int(dur * SR))
        for i in range(start_idx, end):
            L[i] += l * amp
            R[i] += r * amp

    for bar_i, (root, tones) in enumerate(chords):
        t0 = bar_i * bar

        # --- kick on every beat ---
        for b in range(4):
            tb = t0 + b * beat
            s0 = int(tb * SR)
            phase = 0.0
            for i in range(int(0.16 * SR)):
                t = i / SR
                phase += TAU * (140.0 * math.exp(-t * 26.0) + 42.0) / SR
                k = math.sin(phase) * math.exp(-t * 24.0)
                add(s0 + i, 0.0, k, k, 0.85)

        # --- snare on 2 and 4 ---
        for b in [1, 3]:
            tb = t0 + b * beat
            s0 = int(tb * SR)
            for i in range(int(0.11 * SR)):
                t = i / SR
                sn = noise() * math.exp(-t * 38.0) * 0.55 + sine(190, t) * math.exp(-t * 55.0) * 0.22
                add(s0 + i, 0.0, sn, sn, 0.5)

        # --- hats on 8ths ---
        for e in range(8):
            tb = t0 + e * beat * 0.5
            s0 = int(tb * SR)
            for i in range(int(0.035 * SR)):
                t = i / SR
                h = noise() * math.exp(-t * 160.0)
                amp = 0.10 if e % 2 == 0 else 0.07
                add(s0 + i, 0.0, h, h, amp)

        # --- bass: 8th-note saw arp (root, root, 5th, root...) with sidechain duck ---
        pattern = [1.0, 1.0, 1.5, 1.0, 1.0, 1.5, 2.0, 1.5]
        lp = LP(460)
        lp.y = 0.0
        for e in range(8):
            tb = t0 + e * beat * 0.5
            f = root * pattern[e]
            s0 = int(tb * SR)
            t_in_beat = (e * beat * 0.5) % beat
            duck = min(1.0, (t_in_beat + 0.06) * 4.0)  # pump on the beat
            for i in range(int(0.42 * SR)):
                t = i / SR
                idx = s0 + i
                if idx >= n:
                    break
                s = lp.tick(saw(f, t)) * env(t, 0.002, 0.2)
                L[idx] += s * 0.24 * duck
                R[idx] += s * 0.24 * duck

        # --- pad: detuned saws, slow attack/release ---
        for f in tones:
            for det in (-0.004, 0.004):
                f2 = f * (1.0 + det)
                lp2 = LP(1300)
                for i in range(int(bar * SR)):
                    t = i / SR
                    a = min(t / 0.35, 1.0) * min((bar - t) / 0.5, 1.0)
                    s = lp2.tick(saw(f2, t)) * a * 0.045
                    idx = int((t0 + i / SR) * SR)
                    if idx < n:
                        L[idx] += s
                        R[idx] += s

        # --- lead: sparse square plucks on the last bar ---
        if bar_i == 3:
            for e in range(8):
                tb = t0 + e * beat * 0.5
                if e % 2 == 0:
                    continue
                f = tones[(e // 2) % len(tones)] * 2.0
                s0 = int(tb * SR)
                lp3 = LP(2400)
                for i in range(int(0.16 * SR)):
                    t = i / SR
                    idx = s0 + i
                    if idx >= n:
                        break
                    s = lp3.tick(square(f, t)) * env(t, 0.004, 0.05) * 0.10
                    L[idx] += s * 0.8
                    R[idx] += s * 0.8

    # normalize
    peak = max(max(abs(x) for x in L), max(abs(x) for x in R))
    scale = 0.92 / max(peak, 1e-6)
    out = [(L[i] * scale, R[i] * scale) for i in range(n)]
    write_wav(os.path.join(OUT, "bgm_loop.wav"), out, stereo=True)


if __name__ == "__main__":
    render_sfxs()
    render_music()
    print("done.")
