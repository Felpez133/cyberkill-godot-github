#!/usr/bin/env python3
"""Gera as trilhas PROVISÓRIAS do Cyberkill (sintetizadas por código, 100% originais).

Cria três loops em OGG: sounds/tutorial/tutorial.ogg, sounds/intro/intro.ogg, sounds/boss/boss.ogg.
Não é usado pelo jogo (só para recriar/ajustar). Precisa de Python 3, numpy e ffmpeg.
Para trocar por músicas de verdade, basta substituir os .ogg (mesmo nome) ou apontar novos
arquivos em music_manager.gd (TRACKS). Rode na raiz do projeto: python3 tools/generate_music.py
"""
import subprocess, wave, os, sys
import numpy as np

SR = 32000
rng = np.random.default_rng(20261129)


def hz(n):
    return 440.0 * 2 ** ((n - 69) / 12.0)


def osc(kind, f, n):
    t = np.arange(n) / SR
    ph = (t * f) % 1.0
    if kind == "saw":
        return 2 * ph - 1
    if kind == "square":
        return np.where(ph < 0.5, 1.0, -1.0)
    if kind == "tri":
        return 4 * np.abs(ph - 0.5) - 1
    return np.sin(2 * np.pi * ph)


def lowpass(x, cutoff):
    a = 1 - np.exp(-2 * np.pi * cutoff / SR)
    try:
        from scipy.signal import lfilter
        return lfilter([a], [1, -(1 - a)], x)
    except ImportError:
        y = np.empty_like(x)
        acc = 0.0
        for i in range(len(x)):  # filtro de um polo
            acc += a * (x[i] - acc)
            y[i] = acc
        return y


def adsr(n, a, d, s, r):
    e = np.ones(n)
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = min(na, n)
    if na > 0:
        e[:na] = np.linspace(0, 1, na)
    if nd > 0 and na + nd <= n:
        e[na:na + nd] = np.linspace(1, s, nd)
        e[na + nd:] = s
    nr = min(nr, n)
    if nr > 0:
        e[-nr:] *= np.linspace(1, 0, nr)
    return e


def note(kind, midi, dur, vol, a=0.01, d=0.1, s=0.6, r=0.1, cutoff=None, detune=0.0):
    n = int(dur * SR)
    f = hz(midi)
    x = osc(kind, f, n)
    if detune:
        x = 0.5 * (x + osc(kind, f * (1 + detune), n))
    if cutoff:
        x = lowpass(x, cutoff)
    return x * adsr(n, a, d, s, r) * vol


class Track:
    def __init__(self, seconds, tail=2.0):
        self.n = int(seconds * SR)
        self.buf = np.zeros(self.n + int(tail * SR))

    def add(self, t, x):
        i = int(t * SR)
        end = min(i + len(x), len(self.buf))
        if i < len(self.buf):
            self.buf[i:end] += x[:end - i]

    def render(self):
        out = self.buf[:self.n].copy()
        tail = self.buf[self.n:]
        out[:len(tail)] += tail  # a cauda volta ao começo: o loop fica sem emenda
        return out


def kick(vol=0.9):
    n = int(0.28 * SR)
    t = np.arange(n) / SR
    f = 50 + 110 * np.exp(-t * 28)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9) * vol


def snare(vol=0.5):
    n = int(0.2 * SR)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    return (noise * 0.7 + np.sin(2 * np.pi * 190 * t) * 0.4) * np.exp(-t * 22) * vol


def hat(vol=0.18, open_=False):
    n = int((0.16 if open_ else 0.05) * SR)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    noise = noise - np.concatenate([[0], noise[:-1]])  # passa-alta simples
    return noise * np.exp(-t * (18 if open_ else 70)) * vol


def delay(x, seconds, fb=0.35, taps=3):
    d = int(seconds * SR)
    out = np.zeros(len(x) + d * taps)
    out[:len(x)] = x
    for k in range(1, taps + 1):
        out[d * k:d * k + len(x)] += x * (fb ** k)
    return out


def finish(track, name, peak=0.85):
    x = track.render()
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    pcm = (x * 32767).astype(np.int16)
    folder = os.path.join("sounds", name)
    os.makedirs(folder, exist_ok=True)
    wav = os.path.join(folder, name + ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    ogg = os.path.join(folder, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", ogg], check=True)
    os.remove(wav)
    print("ok", ogg, "%.1fs" % (len(x) / SR))


# ------------------------------------------------------------------ INTRO (expectativa, atmosfera)
def intro():
    bpm = 72
    beat = 60 / bpm
    bar = 4 * beat
    chords = [(45, [57, 60, 64]), (41, [53, 57, 60]), (48, [55, 60, 64]), (43, [55, 59, 62]),
              (38, [57, 62, 65]), (40, [56, 59, 64])]  # Am F C G Dm E
    bars_per = 2
    total = len(chords) * bars_per * bar
    tr = Track(total, tail=4.0)
    scale = [57, 60, 62, 64, 67, 69, 72, 76]
    for ci, (root, tones) in enumerate(chords):
        t0 = ci * bars_per * bar
        dur = bars_per * bar + 1.5
        for tone in tones:
            tr.add(t0, note("saw", tone, dur, 0.09, a=1.4, d=0.5, s=0.8, r=1.8, cutoff=900, detune=0.004))
        tr.add(t0, note("sine", root, dur, 0.34, a=0.5, d=0.5, s=0.9, r=1.2))
        # pulso grave e arpejo esparso, com eco
        for b in range(bars_per * 4):
            tb = t0 + b * beat
            if b % 2 == 0:
                tr.add(tb, kick(0.35))
            if b % 2 == 1:
                tr.add(tb + beat * 0.5, hat(0.05))
            if rng.random() < 0.55:
                midi = int(rng.choice(scale)) + (12 if rng.random() < 0.2 else 0)
                tr.add(tb + beat * 0.5, delay(note("tri", midi, 0.9, 0.12, a=0.01, d=0.3, s=0.2, r=0.4, cutoff=2600), beat * 0.75, fb=0.4, taps=3))
    finish(tr, "intro")


# ------------------------------------------------------------------ TUTORIAL (calma, não atrapalha a leitura)
def tutorial():
    bpm = 96
    beat = 60 / bpm
    bar = 4 * beat
    prog = [(45, [57, 60, 64]), (45, [57, 60, 64]), (41, [53, 57, 60]), (41, [53, 57, 60]),
            (48, [55, 60, 64]), (48, [55, 60, 64]), (43, [55, 59, 62]), (43, [55, 59, 62])] * 2
    total = len(prog) * bar
    tr = Track(total, tail=2.5)
    penta = [57, 60, 62, 64, 67, 69]
    for bi, (root, tones) in enumerate(prog):
        t0 = bi * bar
        for tone in tones:
            tr.add(t0, note("tri", tone, bar + 0.6, 0.07, a=0.6, d=0.4, s=0.7, r=1.0, cutoff=1500, detune=0.003))
        tr.add(t0, note("sine", root, bar, 0.28, a=0.05, d=0.3, s=0.7, r=0.3))
        for k in range(8):
            tb = t0 + k * beat / 2
            midi = tones[k % 3] + (12 if k % 4 == 3 else 0)
            if k % 2 == 0 or rng.random() < 0.5:
                tr.add(tb, delay(note("square", midi, 0.28, 0.07, a=0.005, d=0.12, s=0.1, r=0.1, cutoff=1800), beat * 0.75, fb=0.3, taps=2))
            tr.add(tb, hat(0.04))
        tr.add(t0, kick(0.45))
        tr.add(t0 + 2 * beat, kick(0.35))
        tr.add(t0 + 3 * beat, snare(0.12))
    finish(tr, "tutorial")


# ------------------------------------------------------------------ BOSS (intensa)
def boss():
    bpm = 148
    beat = 60 / bpm
    bar = 4 * beat
    prog = [(40, [52, 55, 59]), (40, [52, 55, 59]), (36, [48, 52, 55]), (38, [50, 54, 57])] * 4  # Em Em C D
    total = len(prog) * bar
    tr = Track(total, tail=1.5)
    minor = [52, 55, 57, 59, 62, 64, 67, 71, 76]
    for bi, (root, tones) in enumerate(prog):
        t0 = bi * bar
        for k in range(8):  # baixo em colcheias
            tb = t0 + k * beat / 2
            tr.add(tb, note("saw", root + (12 if k % 4 == 3 else 0), beat / 2 * 0.9, 0.36, a=0.005, d=0.08, s=0.7, r=0.05, cutoff=700))
        for k in range(16):  # arpejo rápido
            tb = t0 + k * beat / 4
            midi = tones[k % 3] + 12 * (1 + (k // 6 % 2))
            tr.add(tb, delay(note("square", midi, 0.18, 0.1, a=0.004, d=0.07, s=0.2, r=0.05, cutoff=3200), beat * 0.375, fb=0.28, taps=2))
            tr.add(tb, hat(0.09, open_=(k % 8 == 6)))
        for b in range(4):  # bumbo em 4 tempos + caixa em 2 e 4
            tr.add(t0 + b * beat, kick(0.95))
            if b % 2 == 1:
                tr.add(t0 + b * beat, snare(0.55))
        if bi % 4 == 3:  # virada de frase
            for k in range(4):
                tr.add(t0 + 3 * beat + k * beat / 4, snare(0.45))
        if bi % 2 == 0:  # acorde curto "stab"
            for tone in tones:
                tr.add(t0, note("saw", tone + 12, beat * 0.9, 0.09, a=0.003, d=0.15, s=0.2, r=0.1, cutoff=2400))
    finish(tr, "boss")


if __name__ == "__main__":
    which = sys.argv[1:] or ["intro", "tutorial", "boss"]
    for w in which:
        globals()[w]()
