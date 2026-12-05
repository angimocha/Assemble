"""Compõe 4 trilhas chiptune originais para o Assemble (WAV mono 22050 Hz, em loop).

menu.wav       84 bpm  Lá menor   calmo, ambiente de terminal
preparacao.wav 100 bpm Ré menor   groove para montar o time / mapa
batalha.wav    140 bpm Mi menor   energético
chefe.wav      150 bpm Dó menor   tenso, alarme do Ransomware
"""
import math, sys, wave, pathlib
import numpy as np

SR = 22050
OUT = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path(__file__).parent
OUT.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(7)


def hz(n):
    return 440.0 * 2 ** ((n - 69) / 12)


# ------------------------------------------------------------ osciladores
def phase(f, n, vib=0.0, vib_rate=5.5):
    t = np.arange(n) / SR
    fr = f * (1 + vib * np.sin(2 * np.pi * vib_rate * t)) if vib else np.full(n, f)
    return np.cumsum(fr) / SR % 1.0


def osc(kind, f, n, duty=0.5, vib=0.0):
    p = phase(f, n, vib)
    if kind == "square":
        return np.where(p < duty, 1.0, -1.0)
    if kind == "tri":
        return 4 * np.abs(p - 0.5) - 1
    if kind == "saw":
        return 2 * p - 1
    if kind == "sine":
        return np.sin(2 * np.pi * p)
    raise ValueError(kind)


def lowpass(x, cutoff):
    a = math.exp(-2 * math.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


def env(n, a=0.005, d=0.1, s=0.6, r=0.05):
    e = np.ones(n) * s
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = min(na, n)
    e[:na] = np.linspace(0, 1, na, endpoint=False) if na else e[:na]
    end_d = min(n, na + nd)
    if end_d > na:
        e[na:end_d] = np.linspace(1, s, end_d - na, endpoint=False)
    if nr and n > nr:
        e[-nr:] *= np.linspace(1, 0, nr)
    return e


def pluck(n, decay):
    t = np.arange(n) / SR
    e = np.exp(-t / decay)
    e[: min(40, n)] *= np.linspace(0, 1, min(40, n))
    return e


# ------------------------------------------------------------ bateria
def kick(vol=1.0):
    n = int(0.28 * SR)
    t = np.arange(n) / SR
    f = 45 + 110 * np.exp(-t * 28)
    return vol * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 11)


def snare(vol=1.0):
    n = int(0.22 * SR)
    t = np.arange(n) / SR
    noise = rng.uniform(-1, 1, n)
    noise = noise - lowpass(noise, 1500)
    tone = np.sin(2 * np.pi * 185 * t) * np.exp(-t * 30)
    return vol * (0.75 * noise * np.exp(-t * 18) + 0.45 * tone)


def hat(vol=1.0, length=0.05):
    n = int(length * SR)
    t = np.arange(n) / SR
    noise = rng.uniform(-1, 1, n)
    noise = noise - lowpass(noise, 6000)
    return vol * noise * np.exp(-t / (length / 4))


def tom(note, vol=1.0):
    n = int(0.3 * SR)
    t = np.arange(n) / SR
    f = hz(note) * (1 + 0.6 * np.exp(-t * 20))
    return vol * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9)


# ------------------------------------------------------------ mixagem
class Track:
    def __init__(self, bpm, bars):
        self.beat = 60.0 / bpm
        self.length = int(round(bars * 4 * self.beat * SR))
        self.buf = np.zeros(self.length + 4 * SR)  # cauda para o loop

    def at(self, beat):
        return int(round(beat * self.beat * SR))

    def add(self, beat, sig, vol=1.0):
        i = self.at(beat)
        self.buf[i:i + len(sig)] += sig * vol

    def note(self, beat, dur, midi, kind="square", vol=0.2, duty=0.5, vib=0.0,
             a=0.005, d=0.1, s=0.6, r=0.04, cutoff=None, decay=None):
        n = max(1, int(dur * self.beat * SR))
        sig = osc(kind, hz(midi), n, duty, vib)
        sig = sig * (pluck(n, decay) if decay else env(n, a, d, s, r))
        if cutoff:
            sig = lowpass(sig, cutoff)
        self.add(beat, sig, vol)

    def echo(self, sig_track, delay_beats, feedback=0.35, mix=0.3):
        """Aplica eco num buffer separado e soma."""
        d = self.at(delay_beats)
        out = sig_track.copy()
        tap = sig_track.copy()
        for _ in range(4):
            tap = np.concatenate([np.zeros(d), tap[:-d]]) * feedback
            out += tap
        return sig_track + (out - sig_track) * mix / feedback

    def render(self, target_rms_db):
        x = self.buf.copy()
        # cauda volta para o começo: loop sem emenda
        tail = x[self.length:]
        x = x[:self.length]
        x[:len(tail)] += tail
        x = x - lowpass(x, 25.0)  # remove offset DC das ondas quadradas estreitas
        x = np.tanh(x * 1.1)
        rms = np.sqrt(np.mean(x ** 2))
        x *= 10 ** (target_rms_db / 20) / rms
        peak = np.max(np.abs(x))
        if peak > 0.89:
            x *= 0.89 / peak
        return x


def save(name, x):
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(str(OUT / name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print(name, f"{len(x) / SR:.1f}s", f"rms {20 * np.log10(np.sqrt(np.mean(x ** 2))):.1f} dB",
          f"peak {20 * np.log10(np.max(np.abs(x))):.1f} dB")


def layer(track, fn):
    """Renderiza uma camada num buffer próprio (para aplicar eco só nela)."""
    saved = track.buf
    track.buf = np.zeros_like(saved)
    fn()
    layer_buf = track.buf
    track.buf = saved
    return layer_buf


def melody(track, start_bar, phrase, **kw):
    for b, dur, m in phrase:
        track.note(start_bar * 4 + b, dur, m, **kw)


# ============================================================ MENU
def menu():
    t = Track(84, 16)
    chords = [[57, 60, 64], [53, 57, 60], [60, 64, 67], [55, 59, 62]]  # Am F C G
    for rep in range(2):
        for ci, ch in enumerate(chords):
            bar = rep * 8 + ci * 2
            for m in ch:  # pad com 2 vozes desafinadas
                for det in (-0.08, 0.08):
                    t.note(bar * 4, 8, m + det, "saw", 0.05, a=0.9, d=0.5, s=0.8, r=1.0, cutoff=900)
            t.note(bar * 4, 8, ch[0] - 12, "tri", 0.30, a=0.05, s=0.9, r=0.6)
    arp = layer(t, lambda: [
        t.note((rep * 8 + ci * 2) * 4 + k * 0.5, 0.9, chords[ci][[0, 1, 2, 1][k % 4]] + 12, "sine", 0.16, decay=0.45)
        for rep in range(2) for ci in range(4) for k in range(16)])
    t.buf += t.echo(arp, 0.75, 0.4, 0.5)
    for bar in range(16):  # pulso leve
        t.add(bar * 4, kick(0.35))
        t.add(bar * 4 + 2.5, hat(0.08))
        t.add(bar * 4 + 3.5, hat(0.06))
    lead = layer(t, lambda: melody(t, 8, [
        (0, 2, 76), (2, 2, 72), (4, 3, 69), (7, 1, 71),
        (8, 2, 72), (10, 2, 69), (12, 4, 65),
        (16, 2, 67), (18, 2, 72), (20, 3, 76), (23, 1, 74),
        (24, 2, 74), (26, 2, 71), (28, 4, 67)],
        kind="sine", vol=0.17, vib=0.006, a=0.08, d=0.2, s=0.7, r=0.4))
    t.buf += t.echo(lead, 1.5, 0.4, 0.4)
    return t.render(-15)


# ============================================================ PREPARAÇÃO
def preparacao():
    t = Track(100, 32)
    chords = [[50, 53, 57], [46, 50, 53], [53, 57, 60], [48, 52, 55]]  # Dm Bb F C
    bass_pat = [0, 0, 12, 0, 7, 0, 12, 7]
    for bar in range(32):
        ch = chords[bar % 4]
        for k, off in enumerate(bass_pat):
            t.note(bar * 4 + k * 0.5, 0.45, ch[0] - 12 + off, "square", 0.17, duty=0.25, decay=0.18, cutoff=1400)
        for m in ch:
            t.note(bar * 4, 4, m, "saw", 0.035, a=0.3, s=0.8, r=0.4, cutoff=1000)
    arp = layer(t, lambda: [
        t.note(bar * 4 + k * 0.25, 0.25, chords[bar % 4][k % 3] + 24, "square", 0.06, duty=0.125, decay=0.07)
        for bar in range(32) for k in range(16)])
    t.buf += t.echo(arp, 0.75, 0.35, 0.35)
    for bar in range(32):
        b = bar * 4
        t.add(b, kick(0.8)); t.add(b + 2, kick(0.8)); t.add(b + 2.5, kick(0.45))
        if bar >= 4:
            t.add(b + 1, snare(0.45)); t.add(b + 3, snare(0.45))
        for k in range(8):
            t.add(b + k * 0.5, hat(0.16 if k % 2 else 0.1))
    p1 = [(0, 1, 74), (1, 1, 77), (2, 1.5, 81), (3.5, 0.5, 79),
          (4, 1, 77), (5, 1, 74), (6, 2, 70),
          (8, 1, 72), (9, 1, 77), (10, 1, 81), (11, 1, 79),
          (12, 3, 76), (15, 1, 79)]
    p2 = [(0, 0.5, 81), (0.5, 0.5, 79), (1, 1, 77), (2, 2, 74),
          (4, 1, 74), (5, 1, 77), (6, 1, 82), (7, 1, 81),
          (8, 2, 77), (10, 1, 72), (11, 1, 77),
          (12, 2, 76), (14, 1, 72), (15, 1, 67)]
    lead = layer(t, lambda: [melody(t, start, p, kind="square", vol=0.09, duty=0.5, vib=0.004, d=0.15, s=0.7, r=0.08, cutoff=2500)
                             for start, p in ((16, p1), (20, p2), (24, p1), (28, p2))])
    t.buf += t.echo(lead, 0.75, 0.35, 0.35)
    return t.render(-15)


# ============================================================ BATALHA
def batalha():
    t = Track(140, 32)
    chords = [[52, 55, 59], [48, 52, 55], [50, 54, 57], [47, 51, 54]]  # Em C D B
    for bar in range(32):
        ch = chords[bar % 4]
        for k in range(16):
            off = 12 if k % 4 == 2 else 0
            t.note(bar * 4 + k * 0.25, 0.22, ch[0] - 12 + off, "saw", 0.17, decay=0.09, cutoff=1100)
    arp = layer(t, lambda: [
        t.note(bar * 4 + k * 0.25, 0.25, chords[bar % 4][[0, 1, 2, 1][k % 4]] + 24, "square", 0.05, duty=0.25, decay=0.06)
        for bar in range(32) for k in range(16)])
    t.buf += t.echo(arp, 0.75, 0.3, 0.3)
    for bar in range(32):
        b = bar * 4
        for k in range(4):
            t.add(b + k, kick(0.85))
        t.add(b + 1, snare(0.55)); t.add(b + 3, snare(0.55))
        for k in range(16):
            t.add(b + k * 0.25, hat(0.12 if k % 2 else 0.07))
        if bar % 8 == 7:  # virada
            for k, n in enumerate([50, 47, 45, 43]):
                t.add(b + 3 + k * 0.25, tom(n, 0.4))
        if bar % 8 == 0:
            t.add(b, hat(0.35, 0.6))
    p1 = [(0, 1, 76), (1, 0.5, 79), (1.5, 0.5, 78), (2, 1, 76), (3, 1, 71),
          (4, 1.5, 72), (5.5, 0.5, 76), (6, 1, 79), (7, 1, 76),
          (8, 1, 78), (9, 0.5, 81), (9.5, 0.5, 79), (10, 1, 78), (11, 1, 74),
          (12, 2, 75), (14, 1, 78), (15, 1, 71)]
    p2 = [(0, 0.5, 83), (0.5, 0.5, 81), (1, 1, 79), (2, 1, 76), (3, 1, 79),
          (4, 2, 79), (6, 1, 76), (7, 1, 72),
          (8, 1.5, 78), (9.5, 0.5, 76), (10, 1, 74), (11, 1, 78),
          (12, 1, 75), (13, 1, 78), (14, 2, 83)]
    lead = layer(t, lambda: [melody(t, start, p, kind="square", vol=0.09, duty=0.5, vib=0.005, d=0.1, s=0.75, r=0.05, cutoff=3000)
                             for start, p in ((8, p1), (12, p2), (16, p1), (20, p2), (24, p1), (28, p2))])
    t.buf += t.echo(lead, 0.75, 0.3, 0.3)
    return t.render(-14)


# ============================================================ CHEFE
def chefe():
    t = Track(150, 32)
    prog = [[48, 51, 55], [48, 51, 55], [49, 53, 56], [49, 53, 56],
            [48, 51, 55], [48, 51, 55], [43, 47, 50], [43, 47, 50]]  # Cm Cm Db Db Cm Cm G G
    for bar in range(32):
        ch = prog[bar % 8]
        for k in range(8):
            off = [0, 0, 12, 0, 0, 12, 0, 7][k]
            t.note(bar * 4 + k * 0.5, 0.45, ch[0] - 12 + off, "saw", 0.2, decay=0.16, cutoff=900)
        for pos in (0, 1.5, 3):  # acordes "stab"
            for m in ch:
                t.note(bar * 4 + pos, 0.3, m + 12, "square", 0.035, duty=0.3, decay=0.1)
    for bar in range(32):
        b = bar * 4
        for pos in (0, 0.75, 2, 2.75):
            t.add(b + pos, kick(0.85))
        t.add(b + 1, snare(0.6)); t.add(b + 3, snare(0.6))
        for k in range(8):
            t.add(b + k * 0.5, hat(0.12))
        if bar % 8 == 7:
            for k, n in enumerate([52, 50, 47, 45, 43, 41, 40, 38]):
                t.add(b + 2 + k * 0.25, tom(n, 0.45))
    siren = layer(t, lambda: [t.note(bar * 4 + h * 2, 2, [79, 80][h], "square", 0.07, duty=0.5, vib=0.01, a=0.05, s=0.8, r=0.1, cutoff=2600)
                              for bar in range(8, 16) for h in range(2)])
    t.buf += t.echo(siren, 1.0, 0.3, 0.3)
    phrase = [(0, 0.5, 72), (0.5, 0.5, 75), (1, 0.5, 79), (1.5, 0.5, 75), (2, 1, 84), (3, 1, 79),
              (4, 1, 80), (5, 1, 79), (6, 2, 75),
              (8, 1, 77), (9, 1, 80), (10, 1, 85), (11, 1, 84),
              (12, 2, 80), (14, 2, 77),
              (16, 0.5, 79), (16.5, 0.5, 80), (17, 1, 79), (18, 1, 75), (19, 1, 72),
              (20, 2, 75), (22, 2, 79),
              (24, 1, 83), (25, 1, 86), (26, 1, 83), (27, 1, 79),
              (28, 2, 74), (30, 2, 71)]
    lead = layer(t, lambda: [melody(t, start, phrase, kind="square", vol=0.085, duty=0.25, vib=0.006, d=0.1, s=0.75, r=0.05, cutoff=3200)
                             for start in (16, 24)])
    t.buf += t.echo(lead, 0.75, 0.3, 0.3)
    return t.render(-14)


for name, fn in (("menu.wav", menu), ("preparacao.wav", preparacao), ("batalha.wav", batalha), ("chefe.wav", chefe)):
    save(name, fn())
