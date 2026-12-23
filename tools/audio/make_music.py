#!/usr/bin/env python3
"""Compõe e sintetiza a trilha do jogo: título, três corridas e a chegada.

Uso: python3 tools/audio/make_music.py [música...]   (numpy e ffmpeg)
Saída: game/assets/audio/music/*.ogg, 44100 Hz, estéreo.

Tudo é original e sai deste arquivo. O timbre imita a síntese FM dos consoles
de 16 bits: baixo estalado, metais, piano elétrico, guitarra e bateria.

Cada música é uma lista de seções. A melodia usa "nota/duração", em
semicolcheias ("-" é pausa), e cada compasso soma 16. Os acompanhamentos são
desenhos de 16 posições que seguem o acorde do compasso (ver PATTERNS).
"""
import multiprocessing
import os
import subprocess
import sys

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "audio", "music")
TAU = 2 * np.pi
NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
SHAPES = {"": (0, 4, 7), "m": (0, 3, 7)}
TARGET_RMS = 0.13  # Mesmo volume médio em todas as músicas.


def pitch_class(name):
    return (NOTES[name[0]] + {"#": 1, "b": -1}.get(name[1:2], 0)) % 12


def midi(note):
    return 12 * (int(note[-1]) + 1) + NOTES[note[0]] + {"#": 1, "b": -1}.get(note[1], 0)


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def chord_notes(chord):
    """Nome do acorde ("F#m") -> classe da fundamental e intervalos."""
    minor = chord.endswith("m")
    return pitch_class(chord), SHAPES["m" if minor else ""]


def voicing(chord, low):
    """As três notas do acorde na posição mais próxima acima de [low]."""
    root, shape = chord_notes(chord)
    return sorted(low + (root + s - low) % 12 for s in shape)


# --- Instrumentos -----------------------------------------------------------

def axis(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def gate(t, length, attack, release):
    """Sobe em [attack], segura até [length] e some em [release]."""
    return np.clip(t / attack, 0, 1) * np.clip((length + release - t) / release, 0, 1)


def bass(m, length):
    t = axis(length + 0.04)
    ph = TAU * hz(m) * t
    snap = np.sin(ph * 3) * 1.6 * np.exp(-t * 38)
    growl = np.sin(ph) * (0.5 + 1.5 * np.exp(-t * 9))
    s = np.sin(ph + growl + snap) + 0.35 * np.sin(ph * 2 + growl * 0.5) * np.exp(-t * 5)
    return s * np.exp(-t * 1.6) * gate(t, length, 0.003, 0.035)


def lead(m, length):
    """Metal sintético: abre no ataque e ganha vibrato só na nota longa."""
    t = axis(length + 0.09)
    vib = 0.0045 * np.sin(TAU * 5.2 * t) * np.clip((t - 0.28) / 0.3, 0, 1)
    out = 0.0
    for detune in (0.9975, 1.0025):
        ph = TAU * np.cumsum(hz(m) * detune * (1 + vib)) / RATE
        index = 1.1 + 1.1 * np.exp(-t * 7)
        mod = np.sin(ph + 0.6 * np.sin(ph))
        out = out + np.sin(ph + index * mod)
    level = 0.72 + 0.28 * np.exp(-t * 6)
    return 0.5 * out * level * gate(t, length, 0.012, 0.08)


def keys(m, length):
    """Piano elétrico: sino curto por cima de uma senoide macia."""
    t = axis(length + 0.25)
    ph = TAU * hz(m) * t
    tine = np.sin(ph * 7) * 0.45 * np.exp(-t * 16)
    s = np.sin(ph + tine + 0.55 * np.sin(ph) * np.exp(-t * 3))
    return s * np.exp(-t * 2.2) * gate(t, length, 0.004, 0.24)


def pad(m, length):
    t = axis(length + 0.35)
    out = 0.0
    for detune in (0.996, 1.0, 1.004):
        ph = TAU * hz(m) * detune * t + detune * 900
        out = out + np.sin(ph + 0.6 * np.sin(ph + 0.4 * np.sin(TAU * 0.4 * t)))
    return out / 3 * gate(t, length, 0.18, 0.35)


def brass(m, length):
    t = axis(length + 0.07)
    ph = TAU * hz(m) * t
    index = 1.7 * np.clip(t / 0.02, 0, 1) * np.exp(-t * 9) + 0.5
    s = np.sin(ph + index * np.sin(ph)) + 0.5 * np.sin(ph * 1.004 + index * np.sin(ph * 1.004))
    return 0.7 * s * np.exp(-t * 3) * gate(t, length, 0.008, 0.06)


def smooth(x, cutoff):
    """Passa-baixa suave (corte em Hz) no domínio da frequência."""
    size = len(x) + RATE // 20
    spectrum = np.fft.rfft(x, size, axis=0)
    f = np.fft.rfftfreq(size, 1 / RATE)
    curve = 1 / (1 + (f / cutoff) ** 4)
    return np.fft.irfft(spectrum * (curve if x.ndim == 1 else curve[:, None]), size, axis=0)[: len(x)]


def guitar(m, length, muted):
    """Quinta distorcida; abafada com a palma quando [muted]."""
    t = axis(length + 0.05)
    raw = 0.0
    for interval, detune in ((0, 0.999), (7, 1.0), (12, 1.002)):
        ph = hz(m + interval) * detune * t
        raw = raw + 2 * (ph % 1.0) - 1
    s = smooth(np.tanh(raw * 1.5), 1500 if muted else 2800)
    return s * np.exp(-t * (15 if muted else 1.3)) * gate(t, length, 0.004, 0.045)


def drum_kit(rng):
    def noise(seconds):
        return rng.uniform(-1, 1, int(seconds * RATE))

    def bright(x, cutoff):
        return x - smooth(x, cutoff)

    kit = {}
    t = axis(0.28)
    ph = TAU * np.cumsum(48 + 130 * np.exp(-t * 38)) / RATE
    kit["kick"] = np.sin(ph) * np.exp(-t * 13) + bright(noise(0.28), 1500) * np.exp(-t * 300) * 0.25
    t = axis(0.26)
    body = np.sin(TAU * np.cumsum(175 + 90 * np.exp(-t * 50)) / RATE) * np.exp(-t * 24)
    kit["snare"] = body * 0.7 + smooth(bright(noise(0.26), 900), 7500) * np.exp(-t * 17) * 0.75
    t = axis(0.06)
    kit["hat"] = smooth(bright(noise(0.06), 6000), 11000) * np.exp(-t * 75)
    t = axis(0.3)
    kit["open"] = smooth(bright(noise(0.3), 5500), 11000) * np.exp(-t * 12)
    t = axis(1.8)
    kit["crash"] = smooth(bright(noise(1.8), 3000), 9500) * np.exp(-t * 2.6)
    t = axis(0.32)
    for name, f in (("tom1", 165), ("tom2", 125), ("tom3", 92)):
        kit[name] = np.sin(TAU * np.cumsum(f * (1 + 0.5 * np.exp(-t * 30))) / RATE) * np.exp(-t * 11)
    t = axis(0.2)
    claps = sum(np.where(t >= d, np.exp(-(t - d) * k), 0) for d, k in ((0, 160), (0.011, 160), (0.022, 24)))
    kit["clap"] = smooth(bright(noise(0.2), 900), 5000) * claps * 0.6
    return kit


# --- Desenhos de acompanhamento ---------------------------------------------
# Baixo: r fundamental, o oitava, f quinta, s sétima, n chega ao próximo acorde.
# Acordes, guitarra e bateria: X forte, x normal, g fraco; na guitarra, x é
# abafado. Arpejo: 0-5 sobem pelo acorde. "." sustenta e "-" é pausa.
PATTERNS = {
    "bass": {
        "drive": "r.r.r.o.r.r.o.n.",
        "gallop": "r.-rr.o.r.-rf.o.",
        "funk": "r..r-.o.-.r.f.sn",
        "push": "r.....r...o...n.",
        "night": "--r.--r.--r.--o.",
        "roll": "r.oor.o.r.oof.o.",
        "hold": "r...............",
    },
    "comp": {
        "hold": "X...............",
        "push": "X..x..-.--x...-.",
        "off": "--x.--x.--x.--x.",
        "hits": "X.----x.--x.----",
        "funk": "--x.-x.---x.-.x.",
        "two": "X.....x.........",
    },
    "guitar": {
        "chug": "X.x.x.X.x.x.X.x.",
        "open": "X.....X.........",
        "gallop": "X.xxx.xxX.xxx.X.",
        "riff": "X.x.X..xx.X.x.x.",
    },
    "arp": {
        "wave": "0.2.3.2.1.2.4.2.",
        "run": "0.1.2.3.4.3.2.1.",
        "pulse": "0.-.3.-.2.-.4.-.",
        "skip": "0..2..4.0..2..3.",
    },
    "drums": {
        "rock": {"kick": "X.....x.X.x.....", "snare": "----X-----g-X---", "hat": "X-g-x-g-X-g-x-g-"},
        "drive": {"kick": "X---x---X-x-x---", "snare": "----X-------X---", "hat": "x-X-x-X-x-X-x-X-"},
        "funk": {"kick": "X--x------X--x--", "snare": "----X--g-g--X--g", "hat": "X-gxX-g-X-gxX-g-"},
        "club": {"kick": "X---X---X---X---", "clap": "----X-------X---", "hat": "g-g-g-gxg-g-g-gx",
                 "open": "--x---x---x---x-"},
        "half": {"kick": "X-----x---------", "snare": "--------X-------", "hat": "x---g---x---g---"},
        "pulse": {"kick": "X-------X-------", "hat": "x-g-x-g-x-g-x-g-"},
        "hats": {"hat": "x-g-x-g-x-g-x-g-"},
        "fill": {"kick": "X-----x---------", "snare": "----X---X-xX----", "tom1": "------------X---",
                 "tom2": "-------------X--", "tom3": "--------------X-", "hat": "x-g-x-g---------"},
    },
}
ACCENT = {"X": 1.0, "x": 0.72, "g": 0.34}
STEREO = {"hat": 0.25, "open": 0.25, "crash": -0.3, "tom1": 0.35, "tom3": -0.35, "clap": -0.1}
DRUM_LEVEL = {"kick": 1.0, "snare": 0.95, "hat": 0.62, "open": 0.5, "crash": 0.6,
              "tom1": 0.7, "tom2": 0.7, "tom3": 0.75, "clap": 1.1}


def held(pattern):
    """Desenho -> [(posição, símbolo, duração em semicolcheias)]."""
    out = []
    for i, symbol in enumerate(pattern):
        if symbol not in ".-":
            end = i + 1
            while end < len(pattern) and pattern[end] == ".":
                end += 1
            out.append((i, symbol, end - i))
    return out


class Song:
    """Mesa de som: cada instrumento soma em estéreo, com envio para o eco."""

    def __init__(self, bpm, bars, loop, seed):
        self.step = 60.0 / bpm / 4
        self.loop = loop
        self.length = round(bars * 16 * self.step * RATE)
        self.total = self.length + (0 if loop else int(1.6 * RATE))
        self.dry = np.zeros((self.total, 2))
        self.echo = np.zeros((self.total, 2))
        self.room = np.zeros((self.total, 2))
        self.kit = drum_kit(np.random.default_rng(seed))
        self.cache = {}

    def add(self, position, sound, gain, pan=0.0, echo=0.0, room=0.0):
        """Soma [sound] na semicolcheia [position]. Em laço, o que passa do
        fim continua no começo, e a emenda não se ouve."""
        sides = np.sqrt([(1 - pan) / 2, (1 + pan) / 2]) * gain
        stereo = sound[:, None] * sides
        start = round(position * self.step * RATE)
        while len(stereo):
            count = min(len(stereo), self.total - start)
            for bus, amount in ((self.dry, 1.0), (self.echo, echo), (self.room, room)):
                if amount:
                    bus[start:start + count] += stereo[:count] * amount
            stereo = stereo[count:] if self.loop else stereo[:0]
            start = 0

    def note(self, voice, m, steps, position, gain, *extra, **mix):
        key = (voice, m, steps, extra)
        if key not in self.cache:
            self.cache[key] = voice(m, steps * self.step, *extra)
        self.add(position, self.cache[key], gain, **mix)

    def master(self):
        # Eco de colcheia pontuada, alternando os lados.
        wet = np.zeros_like(self.dry)
        tap = self.echo
        delay = round(3 * self.step * RATE)
        for k in range(1, 5):
            tap = tap[:, ::-1] * 0.45
            wet += self.shift(tap, delay * k)
        # Sala: ruído que decai em cerca de 1 s.
        t = axis(1.1)
        rng = np.random.default_rng(7)
        impulse = smooth(rng.normal(size=(len(t), 2)) * np.exp(-t * 6)[:, None], 4500)
        impulse /= np.sqrt((impulse ** 2).sum(0))
        size = self.total if self.loop else self.total + len(t)
        spectrum = np.fft.rfft(self.room + wet * 0.3, size, axis=0) * np.fft.rfft(impulse, size, axis=0)
        mix = self.dry + wet + np.fft.irfft(spectrum, size, axis=0)[: self.total]
        # Tira o grave inaudível e contém os picos sem estourar.
        f = np.fft.rfftfreq(self.total, 1 / RATE)
        cut = (f / 32) ** 2 / (1 + (f / 32) ** 2) / (1 + (f / 13000) ** 4)
        mix = np.fft.irfft(np.fft.rfft(mix, axis=0) * cut[:, None], self.total, axis=0)
        for _ in range(3):
            mix *= TARGET_RMS / np.sqrt((mix ** 2).mean())
            mix = np.tanh(mix * 1.15) / 1.15
        if not self.loop:
            mix *= np.clip((self.total / RATE - axis(self.total / RATE + 1)[: self.total]) / 0.8, 0, 1)[:, None]
        return mix

    def shift(self, x, samples):
        if self.loop:
            return np.roll(x, samples, axis=0)
        out = np.zeros_like(x)
        out[samples:] = x[:-samples]
        return out


def play_section(song, bar0, section, following):
    """Escreve uma seção na mesa. [following] é o acorde da seção seguinte."""
    chords = section["chords"].split()
    pattern = {k: PATTERNS[k][section[k]] if k in section else None for k in ("bass", "comp", "guitar", "arp", "drums")}
    level = section.get("level", 1.0)
    for i, chord in enumerate(chords):
        at = (bar0 + i) * 16
        root, _ = chord_notes(chord)
        upcoming = chords[i + 1] if i + 1 < len(chords) else following
        low = 28 + (root - 28) % 12  # Do mi grave para cima.
        if pattern["bass"]:
            step_in = 28 + (chord_notes(upcoming)[0] - 28) % 12 - 1
            tones = {"r": low, "o": low + 12, "f": low + 7, "s": low + 10, "n": step_in + 12 * (step_in < 30)}
            for pos, symbol, steps in held(pattern["bass"]):
                soft = 0.85 if symbol in "sn" else 1.0
                song.note(bass, tones[symbol], steps, at + pos, 0.2 * soft)
        if pattern["comp"]:
            voice = {"keys": keys, "brass": brass, "pad": pad}[section.get("voice", "pad")]
            gain = {"keys": 0.15, "brass": 0.13, "pad": 0.1}[section.get("voice", "pad")]
            for pos, symbol, steps in held(pattern["comp"]):
                for k, m in enumerate(voicing(chord, 55)):
                    song.note(voice, m, steps, at + pos, gain * ACCENT[symbol], pan=(k - 1) * 0.5, room=0.35)
        if section.get("pad"):
            for k, m in enumerate(voicing(chord, 55)):
                song.note(pad, m, 16, at, 0.065, pan=(1 - k) * 0.7, room=0.4)
        if pattern["guitar"]:
            for pos, symbol, steps in held(pattern["guitar"]):
                m = low + 12 if low < 35 else low
                song.note(guitar, m, steps, at + pos, 0.15 * ACCENT[symbol], symbol == "x", pan=-0.35, room=0.1)
                song.note(guitar, m, steps, at + pos + 0.12, 0.12 * ACCENT[symbol], symbol == "x", pan=0.45, room=0.1)
        if pattern["arp"]:
            tones = voicing(chord, 60)
            tones = tones + [m + 12 for m in tones]
            for pos, symbol, steps in held(pattern["arp"]):
                song.note(keys, tones[int(symbol)], steps, at + pos, 0.085, pan=0.5 if pos % 8 < 4 else -0.5,
                          echo=0.3, room=0.2)
        if pattern["drums"]:
            last = i == len(chords) - 1 and section.get("fill", True) and section["drums"] not in ("hats", "pulse")
            for name, line in (PATTERNS["drums"]["fill"] if last else pattern["drums"]).items():
                for pos, symbol, _ in held(line):
                    song.add(at + pos, song.kit[name], 0.5 * DRUM_LEVEL[name] * ACCENT[symbol] * level,
                             pan=STEREO.get(name, 0.0), room=0.0 if name == "kick" else 0.12)
    if section.get("crash"):
        song.add(bar0 * 16, song.kit["crash"], 0.5 * DRUM_LEVEL["crash"], pan=STEREO["crash"], room=0.2)
    play_melody(song, bar0, section, chords)


def play_melody(song, bar0, section, chords):
    bars = [b for b in section.get("melody", "").split("|") if b.strip()]
    if not bars:
        return
    assert len(bars) == len(chords), f"{len(bars)} compassos de melodia para {len(chords)} acordes"
    voice, gain = {"lead": (lead, 0.27), "keys": (keys, 0.3)}[section.get("solo", "lead")]
    for i, bar in enumerate(bars):
        pos = 0
        for token in bar.split():
            name, steps = token.split("/")
            steps = int(steps)
            if name != "-":
                m = midi(name)
                at = (bar0 + i) * 16 + pos
                # Notas longas respiram antes da próxima.
                sung = steps - 0.4 if steps > 2 else steps - 0.25
                song.note(voice, m, sung, at, gain, pan=0.05, echo=0.28, room=0.22)
                if section.get("harmony"):
                    root, shape = chord_notes(chords[i])
                    under = next(m - d for d in range(3, 12) if (m - d - root) % 12 in shape)
                    song.note(voice, under, sung, at, gain * 0.5, pan=-0.45, echo=0.15, room=0.25)
            pos += steps
        assert pos == 16, f"compasso com {pos} semicolcheias: {bar}"


# --- Composições ------------------------------------------------------------

def title():
    """Título e menus: si menor, 124 bpm. Noite no paddock, sem pressa."""
    verse = "Bm Bm G Em Bm D A A"
    theme = """B4/6 D5/6 C#5/4 | B4/3 A4/3 F#4/10 | G4/6 B4/6 A4/4 | G4/3 F#4/3 E4/6 -/4 |
               B4/6 D5/6 E5/4 | F#5/3 E5/3 D5/10 | C#5/6 A4/6 B4/4 | C#5/12 -/4"""
    return 124, [
        dict(chords="Bm Bm G Em", bass="push", arp="wave", pad=True, drums="hats"),
        dict(chords=verse, bass="push", arp="wave", pad=True, drums="half", melody=theme, solo="keys"),
        dict(chords=verse, bass="drive", arp="pulse", pad=True, drums="rock", melody=theme, crash=True),
        dict(chords="G A F#m Bm G A D F#", bass="drive", pad=True, arp="skip", drums="rock",
             harmony=True, crash=True,
             melody="""D5/8 B4/8 | C#5/6 E5/6 A4/4 | A4/6 C#5/6 F#4/4 | B4/12 -/4 |
                       D5/6 E5/6 G5/4 | E5/6 C#5/6 A4/4 | F#5/12 E5/4 | C#5/8 A#4/8"""),
        dict(chords="Em Em Bm Bm G G A F#", bass="hold", pad=True, arp="run", drums="pulse",
             melody="""-/16 | -/8 G4/4 B4/4 | F#4/16 | -/16 | -/8 B4/4 D5/4 | B4/12 -/4 | C#5/8 E5/8 | C#5/12 -/4""",
             solo="keys"),
    ]


def race1():
    """Corrida 1: mi menor, 150 bpm. Rock de estrada, com guitarra e metais."""
    verse = "Em Em C D Em G C D"
    theme = """E4/3 G4/3 B4/6 A4/2 G4/2 | A4/3 G4/3 E4/10 | E4/3 G4/3 C5/6 B4/2 A4/2 | A4/3 F#4/3 D4/6 -/4 |
               E4/3 G4/3 B4/6 D5/2 E5/2 | D5/3 B4/3 G4/10 | C5/3 B4/3 A4/2 G4/4 A4/4 | F#4/6 A4/6 D5/4"""
    chorus = dict(chords="C D Bm Em C D B B", bass="drive", guitar="open", pad=True, arp="skip", drums="drive",
                  harmony=True, crash=True,
                  melody="""E5/6 D5/2 C5/8 | D5/6 E5/2 F#5/8 | F#5/6 E5/2 D5/8 | B4/12 -/4 |
                            G4/6 C5/2 E5/8 | F#5/6 E5/2 D5/8 | D#5/6 F#5/6 B4/4 | D#5/12 -/4""")
    return 150, [
        dict(chords="Em Em C D", bass="gallop", guitar="riff", drums="rock", crash=True),
        dict(chords=verse, bass="gallop", guitar="chug", drums="rock", melody=theme),
        dict(chords=verse, bass="drive", guitar="chug", pad=True, drums="rock", melody=theme,
             harmony=True, crash=True),
        chorus,
        dict(chords="Am Am Em Em F F B B", bass="hold", arp="wave", pad=True, drums="half", solo="keys",
             melody="""C5/8 A4/8 | E4/8 A4/8 | B4/12 G4/4 | E4/12 -/4 |
                       A4/8 C5/8 | F5/12 E5/4 | D#5/8 B4/8 | F#4/12 -/4"""),
        dict(chords=verse, bass="gallop", guitar="riff", drums="rock", crash=True),
        dict(chords=verse, bass="roll", guitar="chug", pad=True, drums="drive", crash=True,
             melody="""E5/2 D5/2 B4/2 A4/2 B4/4 G4/4 | E4/2 G4/2 A4/2 B4/2 D5/2 B4/2 A4/2 G4/2 |
                       C5/2 E5/2 G5/2 E5/2 C5/4 G4/4 | A4/2 D5/2 F#5/2 A5/2 F#5/8 |
                       G5/3 F#5/3 E5/2 B4/8 | D5/3 B4/3 G4/2 B4/2 D5/2 G5/4 |
                       E5/3 G5/3 E5/2 C5/4 D5/4 | F#5/6 D5/6 A4/4"""),
        chorus,
    ]


def race2():
    """Corrida 2: lá maior, 138 bpm. Ensolarada, com baixo de funk."""
    verse = "A G D A F#m E D E"
    theme = """C#5/3 B4/3 A4/4 E4/6 | D5/3 C5/3 B4/4 G4/6 | A4/3 B4/3 D5/4 F#5/6 | E5/12 -/4 |
               C#5/3 B4/3 A4/4 F#4/6 | B4/3 C#5/3 E5/4 G#4/6 | A4/4 F#4/4 A4/4 D5/4 | B4/12 -/4"""
    chorus = dict(chords="D E C#m F#m Bm E A A", bass="drive", guitar="open", pad=True, arp="run",
                  drums="rock", harmony=True, crash=True,
                  melody="""F#5/6 E5/6 D5/4 | E5/6 D5/6 B4/4 | C#5/6 B4/6 G#4/4 | A4/12 -/4 |
                            B4/6 D5/6 F#5/4 | E5/3 D5/3 B4/4 G#4/6 | A4/12 B4/4 | C#5/12 -/4""")
    return 138, [
        dict(chords="A G D A", bass="funk", comp="funk", voice="keys", drums="funk", crash=True),
        dict(chords=verse, bass="funk", comp="funk", voice="keys", drums="funk", melody=theme),
        chorus,
        dict(chords=verse, bass="funk", comp="hits", voice="brass", drums="funk", arp="pulse", crash=True),
        dict(chords="F G A A F G E E", bass="hold", arp="wave", pad=True, drums="half", solo="keys",
             melody="""C5/8 A4/8 | B4/8 D5/8 | C#5/16 | -/16 | C5/6 F5/6 C5/4 | D5/6 B4/6 G4/4 | E4/8 G#4/8 | B4/16"""),
        dict(chords=verse, bass="funk", comp="hits", voice="brass", pad=True, drums="funk", crash=True,
             melody="""E5/2 C#5/2 A4/2 B4/2 C#5/4 E5/4 | D5/2 B4/2 G4/2 B4/2 D5/8 | F#5/3 E5/3 D5/2 A4/4 D5/4 |
                       C#5/2 D5/2 E5/2 C#5/2 A4/8 | A4/2 C#5/2 F#5/2 E5/2 C#5/8 | B4/2 E5/2 G#5/2 F#5/2 E5/8 |
                       F#5/3 D5/3 A4/2 F#4/4 A4/4 | G#4/4 B4/4 E5/8"""),
        dict(chords=verse, bass="funk", comp="funk", voice="keys", pad=True, drums="funk", melody=theme, harmony=True),
        chorus,
    ]


def race3():
    """Corrida 3: fá menor, 132 bpm. Eletrônica e noturna, bumbo reto."""
    verse = "Fm Fm Db Eb Fm Ab Bbm C"
    theme = """C5/10 Ab4/2 Bb4/4 | C5/6 Bb4/6 F4/4 | Ab4/10 F4/2 Ab4/4 | Bb4/6 G4/6 Eb4/4 |
               C5/10 Eb5/2 F5/4 | Eb5/6 C5/6 Ab4/4 | Db5/6 F5/6 Db5/4 | E5/6 C5/6 G4/4"""
    chorus = dict(chords="Db Eb Cm Fm Db Eb C C", bass="roll", pad=True, comp="push", voice="brass", drums="club",
                  harmony=True, crash=True,
                  melody="""F5/6 Eb5/2 Db5/8 | Eb5/6 Db5/2 Bb4/8 | C5/6 Eb5/2 G4/8 | Ab4/12 -/4 |
                            Ab4/6 Db5/2 F5/8 | G5/6 F5/2 Eb5/8 | E5/6 F5/2 G5/8 | E5/12 -/4""")
    return 132, [
        dict(chords="Fm Fm Db Eb", bass="hold", arp="run", drums="pulse"),
        dict(chords="Fm Fm Db Eb", bass="night", arp="run", pad=True, drums="club", crash=True),
        dict(chords=verse, bass="night", arp="pulse", pad=True, drums="club", melody=theme),
        chorus,
        dict(chords=verse, bass="roll", comp="off", voice="keys", arp="skip", drums="club", crash=True),
        dict(chords="Bbm Bbm Fm Fm Db Db C C", bass="hold", arp="wave", pad=True, drums="half", solo="keys",
             melody="""Db5/12 Bb4/4 | F4/12 -/4 | Ab4/12 C5/4 | F4/12 -/4 |
                       F5/8 Db5/8 | Ab4/12 -/4 | G4/8 C5/8 | E5/12 -/4"""),
        dict(chords=verse, bass="roll", guitar="gallop", arp="pulse", pad=True, drums="club", melody=theme,
             harmony=True, crash=True),
        chorus,
    ]


def finish():
    """Vinheta de chegada: ré maior, 132 bpm, quatro compassos."""
    return 132, [
        dict(chords="D G Bb", bass="drive", guitar="open", pad=True, drums="rock", harmony=True, crash=True,
             melody="A4/3 D5/3 F#5/4 A5/6 | G5/3 D5/3 B4/4 D5/6 | F5/3 D5/3 Bb4/4 F5/6"),
        dict(chords="D", bass="hold", guitar="open", pad=True, harmony=True, crash=True, melody="F#5/16"),
    ]


SONGS = {"title": title, "race1": race1, "race2": race2, "race3": race3, "finish": finish}


def render(name):
    bpm, sections = SONGS[name]()
    counts = [len(s["chords"].split()) for s in sections]
    song = Song(bpm, sum(counts), loop=name != "finish", seed=len(name) + ord(name[-1]))
    bar = 0
    for i, section in enumerate(sections):
        following = sections[(i + 1) % len(sections)]["chords"].split()[0]
        play_section(song, bar, section, following)
        bar += counts[i]
    pcm = (np.clip(song.master(), -1, 1) * 32767).astype("<i2")
    path = os.path.join(OUT, name + ".ogg")
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "2", "-i", "-",
         "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", path],
        input=pcm.tobytes(), check=True)
    peak = np.abs(pcm).max() / 32767
    return f"{name}.ogg: {len(pcm) / RATE:.1f} s, {bar} compassos, pico {peak:.2f}, {os.path.getsize(path) // 1024} KB"


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    chosen = sys.argv[1:] or list(SONGS)
    with multiprocessing.Pool(min(4, len(chosen))) as pool:
        for line in pool.imap(render, chosen):
            print(line)
