#!/usr/bin/env python3
"""Compõe as músicas originais do Fenda Kart (melodias escritas aqui, instrumentos sintetizados) e grava
em assets/musica/*.ogg, prontas para tocar em loop. Uso: python3 tools/musica/compoe.py [nome ...]
Precisa de numpy e ffmpeg."""
import os, re, subprocess, sys
import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/musica")
rng = np.random.default_rng(7)
SEMI = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(n):
    m = re.fullmatch(r"([A-G])([#b]?)(\d)", n)
    return 12 * (int(m[3]) + 1) + SEMI[m[1]] + {"#": 1, "b": -1, "": 0}[m[2]]


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def chord(name):
    m = re.fullmatch(r"([A-G])([#b]?)(m?)(7?)", name)
    root = (SEMI[m[1]] + {"#": 1, "b": -1, "": 0}[m[2]]) % 12
    return root, [0, 3 if m[3] else 4, 7] + ([10] if m[4] else [])


def near(pc, center):
    """nota da classe pc mais perto de center"""
    return center + (pc - center + 6) % 12 - 6


# ------------------------------------------------------------------ instrumentos (todos devolvem mono)
def tt(d):
    return np.arange(int(d * SR)) / SR


def env(n, a, r):
    e = np.ones(n)
    a, r = min(int(a * SR), n), min(int(r * SR), n)
    if a: e[:a] = np.linspace(0, 1, a)
    if r: e[n - r:] *= np.linspace(1, 0, r) ** 1.5
    return e


def harm(f, t, amps, phase=0.0):
    """soma de harmônicos sem passar do limite (não gera chiado)"""
    ph = 2 * np.pi * f * t + phase
    return sum(a * np.sin((k + 1) * ph) for k, a in enumerate(amps) if (k + 1) * f < SR * 0.42)


SAW = [1 / k for k in range(1, 24)]
SQR = [1 / k if k % 2 else 0 for k in range(1, 20)]


def soft(amps, cut):
    return [a / (1 + (k / cut) ** 2) for k, a in enumerate(amps)]


def vib(f, t, depth=0.006, rate=5.6, delay=0.18):
    return f * t + f * depth * np.clip((t - delay) * 4, 0, 1) * np.sin(2 * np.pi * rate * t) / (2 * np.pi * rate)


def marimba(f, d):
    t = tt(max(d, 0.5))
    return (np.sin(2 * np.pi * f * t) * np.exp(-t * 6) + .35 * np.sin(8 * np.pi * f * t) * np.exp(-t * 18)
            + .12 * np.sin(2 * np.pi * f * 9.2 * t) * np.exp(-t * 45)) * env(len(t), .002, .05)


def steel(f, d):
    t = tt(max(d, 0.45) + .15)
    m = np.sin(2 * np.pi * f * 2 * t) * np.exp(-t * 5) * 1.3
    return (np.sin(2 * np.pi * f * t + m) + .3 * np.sin(4.01 * np.pi * f * t)) * np.exp(-t * 3.2) * env(len(t), .004, .08) * .8


def flute(f, d):
    t = tt(d + .06)
    p = vib(f, t)
    return (np.sin(2 * np.pi * p) + .25 * np.sin(4 * np.pi * p) + .08 * np.sin(6 * np.pi * p)) * env(len(t), .035, .08) * .8


def horn(f, d):
    t = tt(d + .05)
    p = vib(f, t, .004, 5.0, .3)
    bright = np.clip(t * 9, .25, 1)
    x = sum(np.sin(2 * np.pi * p * k) / k ** 1.15 * (bright ** (k * .5)) for k in range(1, 12) if k * f < SR * .4)
    return x * env(len(t), .03, .07) * .55


def lead(f, d):
    t = tt(d + .04)
    p = vib(f, t)
    x = sum(np.sin(2 * np.pi * k * p) / k / (1 + (k / 9) ** 2) for k in range(1, 18) if k * f < SR * .4)
    y = sum(np.sin(2 * np.pi * k * p * 1.006) / k / (1 + (k / 9) ** 2) for k in range(1, 18) if k * f < SR * .4)
    return (x + y) * env(len(t), .008, .05) * .42


def cravo(f, d):
    t = tt(max(d, .35) + .1)
    return sum(np.sin(2 * np.pi * f * k * t) / k ** .75 * np.exp(-t * (3 + k * .7)) for k in range(1, 16) if k * f < SR * .4) * env(len(t), .001, .06) * .5


def orgao(f, d):
    t = tt(d + .05)
    p = vib(f, t, .003, 6.2, 0)
    return sum(a * np.sin(2 * np.pi * p * k) for k, a in ((1, .8), (2, .6), (3, .35), (4, .3), (6, .15), (8, .12)) if k * f < SR * .4) * env(len(t), .012, .05) * .5


def sino(f, d):
    t = tt(max(d, .9))
    return (np.sin(2 * np.pi * f * t + 1.1 * np.exp(-t * 5) * np.sin(7 * np.pi * f * t)) * np.exp(-t * 3.5)) * env(len(t), .002, .1) * .8


def pluck(f, d):
    t = tt(max(d, .2) + .05)
    x = sum(np.sin(2 * np.pi * f * k * t) / k * np.exp(-t * (5 + 2.2 * k)) for k in range(1, 14) if k * f < SR * .4)
    return x * env(len(t), .002, .04) * .7


def guitar(f, d):
    t = tt(d + .03)
    x = harm(f, t, soft(SAW, 7)) + harm(f * 1.004, t, soft(SAW, 7), 1)
    return np.tanh(x * 1.6) * np.exp(-t * 2.2) * env(len(t), .003, .04) * .5


def pad(f, d):
    t = tt(d + .25)
    x = harm(f, t, soft(SAW, 3)) + harm(f * 1.005, t, soft(SAW, 3), 2) + harm(f * .996, t, soft(SAW, 3), 4)
    return x * env(len(t), .16, .28) * .3


def coro(f, d):
    t = tt(d + .25)
    p = vib(f, t, .005, 5.2, .1)
    x = sum(a * np.sin(2 * np.pi * p * k * q + k * q) for q in (1, 1.004, .995) for k, a in ((1, 1), (2, .55), (3, .4), (4, .12), (5, .08)) if k * f < SR * .4)
    return x * env(len(t), .12, .25) * .25


def baixo(f, d):
    t = tt(d + .02)
    return np.tanh((harm(f, t, soft(SAW, 5)) + .5 * np.sin(2 * np.pi * f * t)) * (1 + .8 * np.exp(-t * 14))) * np.exp(-t * 1.6) * env(len(t), .004, .03) * .75


def tuba(f, d):
    t = tt(d + .02)
    return harm(f, t, [1, .55, .4, .22, .12, .06]) * np.exp(-t * 2.5) * env(len(t), .008, .04) * .7


def noise(n, lo, hi):
    X = np.fft.rfft(rng.standard_normal(n))
    fr = np.fft.rfftfreq(n, 1 / SR)
    X *= 1 / (1 + (lo / np.maximum(fr, 1)) ** 4) / (1 + (fr / hi) ** 4)
    x = np.fft.irfft(X, n)
    return x / (np.abs(x).max() + 1e-9)


def kick():
    t = tt(.3)
    return (np.sin(2 * np.pi * (48 * t + 6.5 * (1 - np.exp(-t * 28)))) * np.exp(-t * 12) + .25 * noise(len(t), 1500, 6000) * np.exp(-t * 300)) * env(len(t), .001, .05)


def snare():
    t = tt(.24)
    return (.55 * np.sin(2 * np.pi * (185 * t + 1.2 * (1 - np.exp(-t * 40)))) * np.exp(-t * 22) + .75 * noise(len(t), 1200, 9000) * np.exp(-t * 19)) * env(len(t), .001, .03)


def clap():
    t = tt(.22)
    e = sum(np.where(t >= o, np.exp(-(t - o) * 90), 0) for o in (0, .011, .022)) + np.where(t >= .03, np.exp(-(t - .03) * 20), 0)
    return noise(len(t), 900, 5000) * e * .7


def hat(open_=False):
    t = tt(.22 if open_ else .06)
    return noise(len(t), 7000, 15000) * np.exp(-t * (16 if open_ else 70)) * env(len(t), .001, .01)


def shaker():
    t = tt(.09)
    return noise(len(t), 4500, 11000) * np.sin(np.pi * np.clip(t / .08, 0, 1)) ** 2


def tom(f=90):
    t = tt(.5)
    return (np.sin(2 * np.pi * (f * t + f * .03 * (1 - np.exp(-t * 20)))) * np.exp(-t * 7) + .3 * noise(len(t), 200, 1800) * np.exp(-t * 40)) * env(len(t), .001, .1)


def wood(f=820):
    t = tt(.08)
    return (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 2.7 * t)) * np.exp(-t * 55)


def crash():
    t = tt(1.6)
    return noise(len(t), 3000, 13000) * np.exp(-t * 2.8) * env(len(t), .001, .3)


# ------------------------------------------------------------------ montagem
class Song:
    def __init__(self, bpm, chords, melody):
        self.beat = 60 / bpm
        self.chords = [c.split() for c in chords.split("|")]
        self.bars = len(self.chords)
        self.n = int(round(self.bars * 4 * self.beat * SR))
        self.buf = np.zeros((self.n, 2))
        self.send = np.zeros((self.n, 2))
        bars = [b.split() for b in melody.split("|")]
        assert len(bars) == self.bars, (len(bars), self.bars)
        self.notes = []  # (tempo em batidas, midi, duração)
        for i, b in enumerate(bars):
            at = i * 4.0
            for tok in b:
                name, _, d = tok.partition(":")
                d = float(d or 1)
                if name != "R": self.notes.append((at, midi(name), d))
                at += d
            assert abs(at - (i + 1) * 4) < 1e-6, ("compasso", i + 1, at - i * 4)

    def put(self, x, beat, vol, pan=0.0, rev=0.0):
        """soma o som no tempo certo; o que passa do fim volta para o começo (loop sem emenda)"""
        i = int(round(beat * self.beat * SR)) % self.n
        idx = (i + np.arange(len(x))) % self.n
        st = np.stack([x * np.cos((pan + 1) * np.pi / 4), x * np.sin((pan + 1) * np.pi / 4)], 1) * vol
        np.add.at(self.buf, idx, st)
        if rev: np.add.at(self.send, idx, st * rev)

    def chord_at(self, beat):
        c = self.chords[int(beat // 4) % self.bars]
        return chord(c[int((beat % 4) / 4 * len(c))])

    def lead(self, ins, vol, bars=None, shift=0, pan=0.0, rev=.3, gate=.92):
        for at, m, d in self.notes:
            if bars is None or int(at // 4) in bars:
                self.put(ins(hz(m + shift), d * self.beat * gate), at, vol, pan, rev)

    def second(self, ins, vol, bars, pan=0.3, rev=.3):
        """segunda voz: a nota do acorde logo abaixo da melodia"""
        for at, m, d in self.notes:
            if int(at // 4) in bars and d >= .5:
                root, iv = self.chord_at(at)
                pcs = {(root + i) % 12 for i in iv}
                k = next(x for x in range(m - 3, m - 13, -1) if x % 12 in pcs)
                self.put(ins(hz(k), d * self.beat * .9), at, vol, pan, rev)

    def comp(self, ins, vol, hits, dur, center=62, pan=0.0, rev=.2, bars=None):
        """acordes nos tempos de `hits` (batidas dentro do compasso)"""
        for b in range(self.bars) if bars is None else bars:
            for h in hits:
                root, iv = self.chord_at(b * 4 + h)
                for j, i in enumerate(iv):
                    self.put(ins(hz(near((root + i) % 12, center + j * 3)), dur * self.beat), b * 4 + h, vol, pan + (j - 1) * .25, rev)

    def bass(self, ins, vol, pattern, dur=.45, low=40):
        """pattern: lista de (batida, grau) com grau r=tônica, q=quinta, o=oitava, t=terça"""
        for b in range(self.bars):
            for h, g in pattern:
                root, iv = self.chord_at(b * 4 + h)
                r = near(root, low)
                self.put(ins(hz(r + {"r": 0, "q": 7 if r < low else -5, "o": 12, "t": iv[1]}[g]), dur * self.beat), b * 4 + h, vol)

    def arp(self, ins, vol, order, step, center=69, pan=.4, rev=.35, bars=None):
        for b in range(self.bars) if bars is None else bars:
            for s in range(int(4 / step)):
                root, iv = self.chord_at(b * 4 + s * step)
                o = order[s % len(order)]
                if o is None: continue
                base = near(root, center)
                self.put(ins(hz(base + iv[o % 3] + 12 * (o // 3)), step * self.beat), b * 4 + s * step, vol, pan * (1 if s % 2 else -1), rev)

    def drum(self, make, vol, steps, pan=0.0, rev=0.0, bars=None):
        """steps: 16 semicolcheias, x = toca, X = forte, . = nada"""
        sound = make()
        for b in range(self.bars) if bars is None else bars:
            for i, c in enumerate(steps.replace(" ", "")):
                if c != ".": self.put(sound, b * 4 + i * .25, vol * (1.35 if c == "X" else 1), pan, rev)

    def fill(self, bars):
        for b in bars:
            for i, f in enumerate((190, 190, 150, 150, 115, 115, 90, 90)): self.put(tom(f), b * 4 + 2 + i * .25, .32 + i * .02, .5 - i * .13, .2)

    def finish(self, name, room=1.0, loud=-15.0):
        # reverberação circular: também dá a volta no loop
        L = int(room * 1.4 * SR)
        t = np.arange(L) / SR
        ir = np.stack([rng.standard_normal(L) for _ in range(2)], 1) * np.exp(-t * 5.5 / room)[:, None]
        ir[: int(.012 * SR)] = 0
        ir /= np.sqrt((ir ** 2).sum(0))
        fr = np.fft.rfftfreq(self.n, 1 / SR)
        for c in range(2):
            wet = np.fft.rfft(self.send[:, c]) * np.fft.rfft(ir[:, c], self.n) / (1 + (fr / 5000) ** 2) / (1 + (250 / np.maximum(fr, 1)) ** 2)
            self.buf[:, c] += np.fft.irfft(wet, self.n) * .8
            X = np.fft.rfft(self.buf[:, c]) / (1 + (32 / np.maximum(fr, 1)) ** 4)  # tira o grave que celular não toca
            self.buf[:, c] = np.fft.irfft(X, self.n)
        x = self.buf / np.sqrt((self.buf ** 2).mean()) * 10 ** (loud / 20)
        x = np.tanh(x * 1.05) * .93
        os.makedirs(OUT, exist_ok=True)
        dst = os.path.join(OUT, name + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-map_metadata", "-1",
                        "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "1.5", dst], input=x.astype("<f4").tobytes(), check=True)
        print("%-10s %5.1f s  %4d KB  pico %.2f  rms %.1f dB" % (name, self.n / SR, os.path.getsize(dst) // 1024, np.abs(x).max(), 20 * np.log10(np.sqrt((x ** 2).mean()))))


def R(a, b):
    return list(range(a, b))


# ------------------------------------------------------------------ as músicas
def menu():
    A = """G5 C6 E6 D6:.5 C6:.5 | D6:1.5 B5:.5 G5:2 | A5 C6:.5 E6:.5 A5 B5 | C6:1.5 A5:.5 F5:2 |
           G5 C6 G6 E6 | B5 E6:.5 D6:.5 B5:2 | A5 C6:.5 D6:.5 F6 E6 | D6:3 G5 |
           A5 C6 F6 E6 | D6:1.5 B5:.5 G5 D6 | E6 B5:.5 E6:.5 G6 E6 | C6:1.5 B5:.5 A5:2 |
           A5:.5 C6:.5 F6 A6 F6 | G6 F6:.5 D6:.5 B5 D6 | E6 D6:.5 C6:.5 G5 E5 | C6:3 R"""
    s = Song(112, "C|G|Am|F|C|Em|F|G|F|G|Em|Am|F|G|C|C", A)
    s.lead(flute, .30, R(0, 8)); s.lead(horn, .30, R(8, 16)); s.lead(flute, .13, R(8, 16), 12, .3)
    s.lead(sino, .10, R(4, 8), 12, -.3)
    s.second(horn, .13, R(4, 8)); s.second(flute, .14, R(8, 16), -.3)
    s.comp(pad, .13, [0], 3.9); s.arp(pluck, .14, [0, 1, 2, 3, 2, 1, 2, 1], .5, 64)
    s.bass(tuba, .42, [(0, "r"), (1.5, "r"), (2, "q"), (3, "o")], .8)
    s.drum(kick, .5, "x.....x.x......."); s.drum(snare, .26, "....x.......x..x", rev=.2)
    s.drum(shaker, .12, "x.x.x.x.x.x.x.x.", .4); s.drum(hat, .08, "..x...x...x...x.", -.3)
    s.drum(crash, .16, "x...............", bars=[0, 8]); s.fill([7, 15])
    s.finish("menu", 1.4)


def sol():
    A = """G5:.5 B5:.5 D6 B5:.5 G5:.5 A5 | B5:1.5 G5:.5 D5:2 | E5:.5 G5:.5 C6 B5:.5 A5:.5 G5 | F#5:.5 A5 D5:.5 F#5:.5 A5:.5 C6 |
           B5:.5 D6:.5 G6 D6:.5 B5:.5 A5 | G5:1.5 B5:.5 E5:2 | C6:.5 B5:.5 A5 D6:.5 C6:.5 A5 | G5 D5:.5 G5:.5 G5 R"""
    B = """E5:.5 G5:.5 B5 E6 D6 | C6:1.5 B5:.5 G5:2 | D5:.5 G5:.5 B5 D6 B5 | A5:1.5 F#5:.5 D5:2 |
           E5:.5 G5:.5 B5 G6 E6 | E6:1.5 D6:.5 C6:2 | A5:.5 C6:.5 E6 C6:.5 B5:.5 A5 | D6 C6:.5 A5:.5 F#5:.5 A5:.5 D6"""
    a = "G|G|C|D|G|Em|C D|G"
    s = Song(152, "|".join([a, a, "Em|C|G|D|Em|C|Am|D"]), "|".join([A, A, B]))
    s.lead(steel, .34, R(0, 16)); s.lead(flute, .22, R(8, 16), 0, .2); s.second(marimba, .22, R(8, 16), -.4)
    s.lead(horn, .27, R(16, 24)); s.lead(marimba, .2, R(16, 24), 12, .35)
    s.comp(guitar, .17, [.5, 1.5, 2.5, 3.5], .22, 64, -.2)  # contratempo de ska
    s.arp(marimba, .13, [0, None, 1, 2, None, 1, 3, None], .5, 67, bars=R(0, 16))
    s.bass(baixo, .36, [(0, "r"), (1, "q"), (2, "o"), (2.5, "t"), (3, "q")], .5)
    s.drum(kick, .5, "x...x...x...x..."); s.drum(snare, .3, "....x.......x...", rev=.15); s.drum(snare, .12, "..........x....x")
    s.drum(hat, .11, "x.x.x.x.x.x.x.x.", .3); s.drum(shaker, .1, "xxxxxxxxxxxxxxxx", -.4); s.drum(wood, .12, "x..x..x...x.x...", .5)
    s.drum(crash, .16, "x...............", bars=[0, 8, 16]); s.fill([7, 15, 23])
    s.finish("sol", .8)


def runa():
    A = """D5:.5 F5:.5 A5:.5 F5:.5 D5 C#5 | D5:.5 E5:.5 F5:.5 G5:.5 A5:2 | Bb5:.5 A5:.5 G5:.5 Bb5:.5 D6 Bb5 | A5 G5:.5 E5:.5 C#5:2 |
           D5:.5 F5:.5 A5:.5 D6:.5 F6 D6 | D6 C6:.5 Bb5:.5 F5:2 | G5:.5 Bb5:.5 D6 C#6:.5 A5:.5 E5 | D5 A4:.5 D5:.5 D5 R"""
    B = """F5 Bb5 D6:1.5 C6:.5 | A5 C6:.5 A5:.5 F5:2 | G5 Bb5:.5 D6:.5 G6 F6 | E6:.5 F6:.5 D6 A5:2 |
           F6:1.5 D6:.5 Bb5 D6 | C6:1.5 A5:.5 F5:2 | Bb5:.5 A5:.5 G5 D6 Bb5 | C#6 E6 A5 C#6"""
    a = "Dm|Dm|Gm|A|Dm|Bb|Gm A|Dm"
    s = Song(146, "|".join([a, a, "Bb|F|Gm|Dm|Bb|F|Gm|A"]), "|".join([A, A, B]))
    s.lead(cravo, .34, R(0, 16)); s.lead(orgao, .2, R(8, 16)); s.lead(sino, .13, R(8, 16), 12, .4)
    s.lead(coro, .3, R(16, 24)); s.lead(cravo, .2, R(16, 24), 0, -.3); s.second(coro, .16, R(16, 24), .3)
    s.comp(orgao, .07, [1, 3], .4, 62); s.comp(pad, .10, [0], 3.8, 60)
    s.arp(cravo, .11, [0, 1, 2, 1, 3, 2, 1, 2], .5, 62)
    s.bass(baixo, .38, [(0, "r"), (1, "o"), (2, "q"), (3, "o"), (3.5, "r")], .45, 38)
    s.drum(kick, .52, "x.....x.x......."); s.drum(snare, .28, "....x.......x...", rev=.4); s.drum(wood, .15, "x.xx..x.x.xx..x.", .45, .2)
    s.drum(hat, .1, "x.x.x.x.x.x.x.xx", -.3); s.drum(crash, .15, "x...............", bars=[0, 8, 16]); s.fill([7, 15, 23])
    s.finish("runa", 1.6)


def tribo():
    A = """E5 E5:.5 G5:.5 A5:.5 G5:.5 E5 | B5:1.5 A5:.5 G5 E5 | F#5:.5 G5:.5 A5 F#5 D5 | E5:2 R:.5 B4:.5 D5:.5 E5:.5 |
           G5 B5:.5 D6:.5 B5 G5 | A5:1.5 F#5:.5 D5 F#5 | G5:.5 A5:.5 G5:.5 E5:.5 C5 E5 | D#5 F#5 B5:2"""
    B = """E5 G5 C6:1.5 B5:.5 | A5 F#5:.5 A5:.5 D6:2 | E6:1.5 D6:.5 B5 G5 | A5:.5 B5:.5 G5:.5 F#5:.5 E5:2 |
           C6 B5:.5 G5:.5 E5 G5 | A5 D6:.5 C6:.5 A5 F#5 | G5:.5 B5:.5 D6 G6 D6 | F#6 D#6 B5:2"""
    a = "Em|Em|D|Em|G|D|C|B"
    s = Song(140, "|".join([a, a, "C|D|Em|Em|C|D|G|B"]), "|".join([A, A, B]))
    s.lead(horn, .36, R(0, 16)); s.lead(flute, .2, R(8, 16), 12, .3); s.second(horn, .18, R(8, 16), -.3)
    s.lead(coro, .26, R(16, 24)); s.lead(horn, .25, R(16, 24)); s.second(coro, .16, R(16, 24))
    s.comp(guitar, .08, [0, .75, 1.5, 2.5, 3], .3, 58); s.comp(coro, .08, [0], 3.8, 57)
    s.arp(marimba, .13, [0, 2, 3, 2, 1, 2, 3, None], .5, 64)
    s.bass(baixo, .36, [(0, "r"), (.75, "r"), (1.5, "r"), (2.5, "q"), (3, "o")], .5)
    s.drum(kick, .5, "X..x..x...x.x..."); s.drum(lambda: tom(75), .32, "x..x..x...x.x...", rev=.2); s.drum(lambda: tom(120), .26, "....x..x....x.xx", .4, .2)
    s.drum(snare, .24, "....x.......x...", rev=.2); s.drum(shaker, .13, "x.xxx.xxx.xxx.xx", -.4); s.drum(lambda: wood(620), .12, "x.x..x.x..x.x..x", .5)
    s.drum(crash, .15, "x...............", bars=[0, 8, 16]); s.fill([7, 15, 23])
    s.finish("tribo", 1.2)


def cosmo():
    A = """A5:.75 C6:.75 E6:.5 D6 C6 | A5:1.5 G5:.5 F5 A5 | G5:.75 C6:.75 E6:.5 G6 E6 | D6:2 B5 G5 |
           A5:.75 C6:.75 E6:.5 A6 G6 | F6:1.5 E6:.5 C6 A5 | D6:.75 F6:.75 A6:.5 F6 D6 | E6 D6:.5 B5:.5 G#5:2"""
    B = """C6:2 A5 F5 | D6:2 B5 G5 | E6:1.5 D6:.5 C6 B5 | A5:3 B5:.5 C6:.5 |
           C6 F6 E6 C6 | B5 D6 G6 D6 | E6:2 G6 E6 | E6 B5 G#5 B5"""
    a = "Am|F|C|G|Am|F|Dm|E"
    s = Song(150, "|".join([a, a, "F|G|Am|Am|F|G|C|E"]), "|".join([A, A, B]))
    s.lead(lead, .28, R(0, 16)); s.lead(sino, .13, R(8, 16), 12, .3); s.second(lead, .13, R(8, 16), -.35)
    s.lead(coro, .24, R(16, 24)); s.lead(lead, .2, R(16, 24)); s.second(pluck, .16, R(16, 24), .4)
    s.comp(pad, .13, [0], 3.9, 60); s.comp(guitar, .05, [1.5, 3.5], .3, 62)
    s.arp(pluck, .13, [0, 1, 2, 3, 2, 1, 4, 2], .25, 69)
    s.bass(baixo, .36, [(i * .5, "o" if i % 2 else "r") for i in range(8)], .4, 38)
    s.drum(kick, .56, "x...x...x...x..."); s.drum(clap, .32, "....x.......x...", rev=.35); s.drum(hat, .13, "..x...x...x...x.", .2)
    s.drum(shaker, .08, "xxxxxxxxxxxxxxxx", -.35); s.drum(crash, .15, "x...............", bars=[0, 8, 16]); s.fill([7, 15, 23])
    s.finish("cosmo", 1.2)


def batalha():
    A = """C5:.5 C5:.5 Eb5:.5 C5:.5 G5 F5:.5 Eb5:.5 | D5:.5 Eb5:.5 C5 G4:2 | Ab5:.5 Ab5:.5 C6:.5 Ab5:.5 Eb5 Ab5 | G5:.5 F5:.5 D5 B4:2 |
           C5:.5 Eb5:.5 G5:.5 C6:.5 Eb6 C6 | Bb5 G5:.5 Eb5:.5 Bb5:2 | Ab5:.5 G5:.5 F5:.5 Ab5:.5 C6 Ab5 | G5 B5 D6:2"""
    B = """C6:1.5 Eb6:.5 C6 Ab5 | D6:1.5 F6:.5 D6 Bb5 | Eb6 D6:.5 C6:.5 G5 C6 | Eb6:.5 D6:.5 C6:.5 B5:.5 C6:2 |
           Ab5 C6 Eb6 C6 | F6 D6 Bb5 D6 | C6:.5 Ab5:.5 F5 Ab5:.5 C6:.5 F6 | D6 B5 G5:2"""
    a = "Cm|Cm|Ab|G|Cm|Eb|Fm|G"
    s = Song(160, "|".join([a, a, "Ab|Bb|Cm|Cm|Ab|Bb|Fm|G"]), "|".join([A, A, B]))
    s.lead(horn, .33, R(0, 16)); s.lead(lead, .2, R(8, 16), 0, .2); s.second(horn, .16, R(8, 16), -.3)
    s.lead(lead, .27, R(16, 24)); s.lead(horn, .2, R(16, 24)); s.second(lead, .12, R(16, 24))
    s.comp(guitar, .12, [0, .5, 1.5, 2, 3, 3.5], .28, 58); s.comp(coro, .07, [0], 3.8, 60)
    s.bass(baixo, .38, [(i * .5, "rrqrrroq"[i]) for i in range(8)], .4, 38)
    s.drum(kick, .54, "x..x..x.x..x..x."); s.drum(snare, .34, "....x.......x...", rev=.15); s.drum(snare, .13, "..x....x..x....x")
    s.drum(hat, .12, "x.x.x.x.x.x.x.x.", .3); s.drum(crash, .16, "x...............", bars=[0, 4, 8, 12, 16, 20]); s.fill([7, 15, 23])
    s.finish("batalha", .9)


def podio():
    A = """C5:.5 F5:.5 A5 C6 A5 | D6:1.5 C6:.5 Bb5:2 | G5:.5 C6:.5 E6 D6 C6 | A5:1.5 C6:.5 F5:2 |
           F5:.5 A5:.5 D6 F6 D6 | D6 C6:.5 Bb5:.5 F5 Bb5 | C6:.5 D6:.5 E6 G6 E6 | F6:2 C6 R"""
    a = "F|Bb|C|F|Dm|Bb|C|F"
    s = Song(126, a + "|" + a, A + "|" + A)
    s.lead(horn, .36); s.second(horn, .2, R(0, 16), -.3); s.lead(flute, .2, R(8, 16), 12, .3); s.lead(sino, .12, R(8, 16), 12, -.4)
    s.comp(pad, .12, [0], 3.9, 62); s.comp(guitar, .08, [1, 3], .4, 64); s.arp(marimba, .13, [0, 1, 2, 3, 2, 3, 4, 3], .5, 65)
    s.bass(tuba, .44, [(0, "r"), (1, "q"), (2, "r"), (3, "q"), (3.5, "t")], .7)
    s.drum(kick, .5, "x...x...x...x..."); s.drum(snare, .24, "....x.xx....x.xx", rev=.2); s.drum(hat, .1, "x.x.x.x.x.x.x.x.", .3)
    s.drum(clap, .2, "....x.......x...", -.2, .2); s.drum(crash, .18, "x...............", bars=[0, 4, 8, 12]); s.fill([7, 15])
    s.finish("podio", 1.3)


if __name__ == "__main__":
    ALL = {f.__name__: f for f in (menu, sol, runa, tribo, cosmo, batalha, podio)}
    for k in sys.argv[1:] or ALL:
        ALL[k]()
