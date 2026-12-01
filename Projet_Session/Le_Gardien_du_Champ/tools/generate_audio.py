#!/usr/bin/env python3
"""Génère les sons et musiques ajoutés au jeu (synthèse numpy, aucune banque de sons externe).

Tous les fichiers produits sont des créations originales, placées dans le domaine public (CC0) :
ils peuvent être utilisés librement, sans attribution ni redevance.

Usage : python3 tools/generate_audio.py src/assets
"""
import sys, wave
import numpy as np

SR = 22050
rng = np.random.default_rng(42)

def t_axis(dur): return np.arange(int(SR * dur)) / SR
def midi(n): return 440.0 * 2 ** ((n - 69) / 12.0)

def env_adsr(n, a=0.01, d=0.08, s=0.6, r=0.1):
    e = np.ones(n)
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = max(na, 1); nr = max(min(nr, n // 2), 1)
    e[:na] = np.linspace(0, 1, na)
    nd = min(nd, max(n - na - nr, 1))
    e[na:na + nd] = np.linspace(1, s, nd)
    e[na + nd:n - nr] = s
    e[n - nr:] = np.linspace(s, 0, nr)
    return e

def osc(freq, dur, kind="sine", detune=0.0):
    t = t_axis(dur)
    f = freq * (1 + detune)
    ph = 2 * np.pi * f * t if np.isscalar(f) else 2 * np.pi * np.cumsum(f) / SR
    if kind == "sine": return np.sin(ph)
    if kind == "square": return np.sign(np.sin(ph)) * 0.6
    if kind == "saw": return 2 * ((ph / (2 * np.pi)) % 1) - 1
    if kind == "tri": return 2 * np.abs(2 * ((ph / (2 * np.pi)) % 1) - 1) - 1
    raise ValueError(kind)

def lowpass(x, cutoff):
    """Filtre passe-bas simple (moyenne exponentielle)."""
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x); acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y

def pluck(freq, dur, vol=0.5):
    n = int(SR * dur)
    x = osc(freq, dur, "tri") * 0.7 + osc(freq * 2, dur, "sine") * 0.25
    e = np.exp(-np.linspace(0, 1, n) * 5.5)
    e[:int(0.004 * SR)] *= np.linspace(0, 1, int(0.004 * SR))
    return x * e * vol

def pad(freq, dur, vol=0.18):
    n = int(SR * dur)
    x = osc(freq, dur, "saw", 0.003) + osc(freq, dur, "saw", -0.003) + osc(freq / 2, dur, "sine")
    x = lowpass(x, 900)
    return x * env_adsr(n, 0.25, 0.2, 0.8, 0.4) * vol

def bass(freq, dur, vol=0.4):
    n = int(SR * dur)
    x = osc(freq, dur, "sine") + 0.4 * osc(freq * 2, dur, "tri")
    return x * env_adsr(n, 0.01, 0.1, 0.5, 0.08) * vol

def kick(vol=0.7):
    n = int(SR * 0.22); t = np.arange(n) / SR
    f = 120 * np.exp(-t * 22) + 45
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 14) * vol

def hat(vol=0.18):
    n = int(SR * 0.05)
    noise = rng.standard_normal(n)
    noise = noise - lowpass(noise, 4000)
    return noise * np.exp(-np.arange(n) / SR * 90) * vol

def mix_into(buf, sig, start):
    i = int(start * SR)
    if i >= len(buf):
        return
    end = min(i + len(sig), len(buf))
    buf[i:end] += sig[:end - i]

def loop_fold(buf, loop_len):
    """Replie la queue du rendu sur le début pour une boucle sans coupure."""
    out = buf[:loop_len].copy()
    tail = buf[loop_len:]
    out[:len(tail)] += tail[:loop_len]
    return out

def save(name, x, outdir, peak=0.85):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x))
    if m > 0: x = x / m * peak
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(f"{outdir}/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(f"{name}.wav  {len(x)/SR:.2f} s")

# ------------------------------------------------------------------ effets sonores
def melody(notes, step, kind="square", vol=0.5, tail=0.35):
    """notes : liste de (midi, durée en pas). Retourne un signal."""
    total = sum(d for _, d in notes) * step + tail
    buf = np.zeros(int(SR * total))
    t0 = 0.0
    for n, d in notes:
        if n is not None:
            dur = d * step + 0.12
            x = osc(midi(n), dur, kind) * env_adsr(int(SR * dur), 0.008, 0.06, 0.65, 0.12)
            x += 0.25 * osc(midi(n) * 2, dur, "sine") * env_adsr(int(SR * dur), 0.008, 0.05, 0.4, 0.1)
            mix_into(buf, x * vol, t0)
        t0 += d * step
    return buf

def sfx_victory():   # fanfare ascendante
    return melody([(60, 1), (64, 1), (67, 1), (72, 2), (67, 1), (72, 1), (76, 3)], 0.16, "square", 0.45, 0.8)

def sfx_defeat():    # descente en mineur
    return melody([(67, 2), (63, 2), (60, 2), (55, 4)], 0.24, "tri", 0.8, 0.9)

def sfx_level_complete():  # arpège brillant
    return melody([(60, 1), (64, 1), (67, 1), (72, 1), (76, 2)], 0.11, "tri", 0.7, 0.6)

def sfx_combo():     # petit « ding » montant
    return melody([(84, 1), (91, 2)], 0.055, "sine", 0.8, 0.15)

def sfx_wave():      # cor court de début de vague
    n = int(SR * 0.55)
    f = np.concatenate([np.full(n // 2, 196.0), np.full(n - n // 2, 261.6)])
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.5 * np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * 0.4
    return lowpass(x, 1800) * env_adsr(n, 0.03, 0.1, 0.8, 0.15)

def sfx_dive():      # souffle + sifflement descendant
    n = int(SR * 0.55); t = np.arange(n) / SR
    noise = lowpass(rng.standard_normal(n), 2400) - lowpass(rng.standard_normal(n), 300)
    sweep = np.sin(2 * np.pi * np.cumsum(1400 * np.exp(-t * 3.2) + 180) / SR) * 0.35
    e = np.sin(np.pi * np.clip(t / 0.55, 0, 1)) ** 1.5
    return (noise * 0.9 + sweep) * e

def sfx_crop_hit():  # choc sourd + craquement
    n = int(SR * 0.32); t = np.arange(n) / SR
    thud = np.sin(2 * np.pi * np.cumsum(110 * np.exp(-t * 9) + 50) / SR) * np.exp(-t * 11)
    crunch = (rng.standard_normal(n) - lowpass(rng.standard_normal(n), 1200)) * np.exp(-t * 20) * 0.35
    return thud + crunch

# ------------------------------------------------------------------ musiques
def music_menu():
    """Pastoral calme, sol majeur, 78 bpm, 8 mesures."""
    bpm = 78; beat = 60 / bpm; bars = 8; L = bars * 4 * beat
    buf = np.zeros(int(SR * (L + 3)))
    chords = [(55, [67, 71, 74]), (52, [64, 67, 71]), (48, [60, 64, 67]), (50, [62, 66, 69])] * 2   # G, Em, C, D
    arps = [0, 1, 2, 1, 2, 1, 0, 1]
    for b, (root, tones) in enumerate(chords):
        start = b * 4 * beat
        mix_into(buf, pad(midi(root + 12), 4 * beat + 0.4), start)
        mix_into(buf, bass(midi(root - 12), 1.8 * beat), start)
        mix_into(buf, bass(midi(root - 12 + 7), 1.6 * beat, 0.3), start + 2 * beat)
        for k in range(8):
            note = tones[arps[k] % 3] + (12 if k in (3, 5) else 0)
            mix_into(buf, pluck(midi(note), 1.0 * beat * 1.4, 0.34), start + k * beat / 2)
    # petite mélodie : 32 temps = 8 mesures
    mel = [(79, 1.5), (None, .5), (78, 1), (76, 1), (74, 3), (None, 1),
           (76, 1.5), (None, .5), (74, 1), (72, 1), (71, 3), (None, 1),
           (72, 1.5), (None, .5), (74, 1), (76, 1), (79, 3), (None, 1),
           (78, 1), (76, 1), (74, 2), (71, 2), (67, 2)]
    t0 = 0.0
    for n, d in mel:
        if n is not None:
            mix_into(buf, pluck(midi(n), d * beat * 1.6, 0.4), t0 * beat)
        t0 += d
    assert t0 <= 32.0, t0
    return loop_fold(buf, int(SR * L))

def music_level2():
    """Jungle tendue, la mineur, 132 bpm, 8 mesures, percussions."""
    bpm = 132; beat = 60 / bpm; bars = 8; L = bars * 4 * beat
    buf = np.zeros(int(SR * (L + 2)))
    roots = [57, 53, 55, 52] * 2     # Am, F, G, E
    thirds = [60, 57, 59, 56]
    for b in range(bars):
        start = b * 4 * beat
        r = roots[b]
        for k in range(8):   # basse en croches
            mix_into(buf, bass(midi(r - 24), beat * 0.45, 0.42), start + k * beat / 2)
        mix_into(buf, pad(midi(r), 4 * beat + 0.3, 0.14), start)
        mix_into(buf, pad(midi(thirds[b % 4 if b < 4 else (b - 4)]), 4 * beat + 0.3, 0.1), start)
        for k in range(4):
            mix_into(buf, kick(0.75), start + k * beat)
        for k in range(8):
            mix_into(buf, hat(0.16 if k % 2 else 0.1), start + k * beat / 2)
        # motif de lead (flûte stridente)
        pattern = [0, 3, 7, 3, 12, 7, 3, 0] if b % 2 == 0 else [0, 5, 8, 5, 12, 8, 5, 0]
        for k, off in enumerate(pattern):
            note = r + 12 + off
            mix_into(buf, pluck(midi(note), beat * 0.7, 0.3), start + k * beat / 2)
    return loop_fold(buf, int(SR * L))

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    save("victory", sfx_victory(), out)
    save("defeat", sfx_defeat(), out)
    save("level_complete", sfx_level_complete(), out)
    save("combo", sfx_combo(), out, 0.7)
    save("wave", sfx_wave(), out, 0.7)
    save("dive", sfx_dive(), out, 0.8)
    save("crop_hit", sfx_crop_hit(), out, 0.85)
    save("music_menu", music_menu(), out, 0.3)
    save("music_level2", music_level2(), out, 0.34)
