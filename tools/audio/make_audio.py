#!/usr/bin/env python3
"""Gera a trilha e os efeitos sonoros do Shift Max (tudo original, sintetizado).

Uso: python3 tools/audio/make_audio.py   (precisa de numpy)
Saída: game/assets/audio/{music,sfx}/*.wav, 22050 Hz, mono, 16 bits.

As músicas são escritas aqui mesmo, em notação de texto: cada compasso tem
8 colcheias; "." sustenta a nota anterior e "-" é pausa.
"""
import math
import os
import wave

import numpy as np

RATE = 22050
ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "audio")
NOTES = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6,
         "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}
RNG = np.random.default_rng(20261212)


def freq(note):
    name, octave = note[:-1], int(note[-1])
    midi = 12 * (octave + 1) + NOTES[name]
    return 440.0 * 2 ** ((midi - 69) / 12)


# --- Osciladores e envelopes -------------------------------------------------

def t_axis(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def square(f, seconds, duty=0.5):
    ph = (t_axis(seconds) * f) % 1.0
    return np.where(ph < duty, 1.0, -1.0)


def triangle(f, seconds):
    ph = (t_axis(seconds) * f) % 1.0
    return 4.0 * np.abs(ph - 0.5) - 1.0


def saw(f, seconds):
    ph = (t_axis(seconds) * f) % 1.0
    return 2.0 * ph - 1.0


def noise(seconds):
    return RNG.uniform(-1.0, 1.0, int(seconds * RATE))


def env(n, attack=0.005, decay=0.08, sustain=0.6, release=0.05):
    out = np.full(n, sustain)
    a = min(n, int(attack * RATE))
    d = min(n - a, int(decay * RATE))
    r = min(n, int(release * RATE))
    if a:
        out[:a] = np.linspace(0, 1, a)
    if d:
        out[a:a + d] = np.linspace(1, sustain, d)
    if r:
        out[n - r:] *= np.linspace(1, 0, r)
    return out


def lowpass(x, alpha):
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc)
        y[i] = acc
    return y


def write(path, data, gain=0.9):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    peak = np.max(np.abs(data)) or 1.0
    pcm = (data / peak * gain * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    print(f"{os.path.relpath(path, ROOT)}: {len(pcm) / RATE:.1f} s")


# --- Sequenciador ------------------------------------------------------------

def place(buf, start, sound):
    end = min(len(buf), start + len(sound))
    buf[start:end] += sound[: end - start]


def render_line(bars, step_s, total, voice):
    """bars: lista de strings com 8 colcheias por compasso."""
    buf = np.zeros(total)
    tokens = " ".join(bars).split()
    i = 0
    while i < len(tokens):
        tok = tokens[i]
        if tok in (".", "-"):
            i += 1
            continue
        length = 1
        while i + length < len(tokens) and tokens[i + length] == ".":
            length += 1
        place(buf, int(i * step_s * RATE), voice(freq(tok), length * step_s))
        i += length
    return buf


def lead_voice(duty):
    def v(f, d):
        s = square(f, d, duty) * 0.6 + square(f * 1.004, d, duty) * 0.4
        vib = 1.0 + 0.004 * np.sin(2 * math.pi * 5.5 * t_axis(d))
        s = square(f, d, duty) if d < 0.25 else np.sign(np.sin(2 * math.pi * np.cumsum(f * vib) / RATE))
        return s * env(len(s), 0.004, 0.1, 0.55, 0.04) * 0.9
    return v


def bass_voice(f, d):
    s = triangle(f, d) * 0.8 + square(f, d, 0.5) * 0.15
    return s * env(len(s), 0.003, 0.05, 0.8, 0.02)


def arp_voice(f, d):
    s = square(f, d, 0.125)
    return s * env(len(s), 0.002, 0.04, 0.25, 0.02) * 0.6


def kick():
    d = 0.18
    t = t_axis(d)
    f = 120 * np.exp(-t * 25) + 45
    s = np.sin(2 * math.pi * np.cumsum(f) / RATE)
    return s * np.exp(-t * 14) * 1.2


def snare():
    d = 0.16
    t = t_axis(d)
    return (noise(d) * 0.8 + np.sin(2 * math.pi * 190 * t) * 0.4) * np.exp(-t * 20)


def hat():
    d = 0.04
    n = noise(d)
    n = n - lowpass(n, 0.5)
    return n * np.exp(-t_axis(d) * 90) * 0.5


def drums(pattern, bars, step16, total):
    """pattern: dict com strings de 16 posições por compasso (x = toca)."""
    buf = np.zeros(total)
    sounds = {"kick": kick(), "snare": snare(), "hat": hat()}
    for bar in range(bars):
        for name, pat in pattern.items():
            for i, c in enumerate(pat):
                if c == "x":
                    place(buf, int((bar * 16 + i) * step16 * RATE), sounds[name])
    return buf


CHORDS = {
    "Am": ["A", "C", "E"], "F": ["F", "A", "C"], "C": ["C", "E", "G"], "G": ["G", "B", "D"],
    "Em": ["E", "G", "B"], "D": ["D", "F#", "A"], "Bm": ["B", "D", "F#"], "A": ["A", "C#", "E"],
    "Cm": ["C", "Eb", "G"], "Ab": ["Ab", "C", "Eb"], "Eb": ["Eb", "G", "Bb"], "Bb": ["Bb", "D", "F"],
    "Dm": ["D", "F", "A"], "Fm": ["F", "Ab", "C"], "Gm": ["G", "Bb", "D"],
}


def bass_bars(chords, octave=2):
    out = []
    for ch in chords:
        r = CHORDS[ch][0]
        f = CHORDS[ch][2]
        out.append(f"{r}{octave} {r}{octave} {r}{octave + 1} {r}{octave} {f}{octave} {r}{octave} {r}{octave + 1} {f}{octave}")
    return out


def arp_bars(chords, octave=4):
    out = []
    for ch in chords:
        n = CHORDS[ch]
        seq = [n[0], n[1], n[2], n[1]] * 2
        out.append(" ".join(f"{x}{octave}" for x in seq))
    return out


def song(name, bpm, chords, lead, pattern, loop=True, lead_duty=0.25):
    step_s = 60.0 / bpm / 2  # colcheia
    bars = len(chords)
    total = int(bars * 8 * step_s * RATE) + (0 if loop else int(1.0 * RATE))
    mix = (
        render_line(lead, step_s, total, lead_voice(lead_duty)) * 0.32
        + render_line(bass_bars(chords), step_s, total, bass_voice) * 0.38
        + render_line(arp_bars(chords), step_s / 2 * 2, total, arp_voice) * 0.12
        + drums(pattern, bars, step_s / 2, total) * 0.35
    )
    if loop:
        # Rabo de notas que passam do fim volta para o começo (loop sem clique).
        mix = mix[:total]
    write(os.path.join(ROOT, "music", name + ".wav"), mix, 0.85)


ROCK = {
    "kick": "x.......x.x.....",
    "snare": "....x.......x...",
    "hat": "x.x.x.x.x.x.x.x.",
}
DRIVE = {
    "kick": "x...x...x...x...",
    "snare": "....x.......x..x",
    "hat": "xxx.xxx.xxx.xxx.",
}
HALF = {
    "kick": "x.........x.....",
    "snare": "........x.......",
    "hat": "x...x...x...x...",
}


def music():
    # Tema do título: lá menor, calmo e com cara de abertura.
    song("title", 120, ["Am", "F", "C", "G"] * 4, [
        "A4 . . C5 E5 . D5 C5", "A4 . . . F4 . A4 .", "G4 . . E4 G4 . C5 .", "B4 . . . D5 . . .",
        "A4 . . C5 E5 . G5 E5", "F5 . E5 . C5 . A4 .", "G4 . E4 . G4 . C5 D5", "B4 . . . - . - .",
        "E5 . . D5 C5 . A4 .", "C5 . . . A4 . F4 .", "E5 . . G5 . E5 C5 .", "D5 . . B4 . G4 . .",
        "A4 . C5 . E5 . A5 .", "F5 . . E5 . C5 . .", "G5 . . E5 . C5 . .", "B4 . . D5 . . . .",
    ], HALF)
    # Corrida 1: mi menor, acelerado.
    song("race1", 152, ["Em", "C", "G", "D"] * 4, [
        "E5 . G5 . B5 . G5 .", "E5 . . . C5 . E5 .", "D5 . . B4 . D5 G5 .", "F#5 . . . A5 . F#5 .",
        "E5 . G5 . B5 . A5 G5", "E5 . . . G5 . C6 .", "B5 . . G5 . D5 . .", "A5 . . F#5 . D5 . .",
        "B4 . E5 . G5 . E5 .", "C5 . E5 . G5 . C6 .", "B5 . A5 . G5 . D5 .", "F#5 . . . A5 . . .",
        "G5 . F#5 . E5 . B4 .", "C5 . . . E5 . G5 .", "B5 . . . G5 . . .", "A5 . F#5 . D5 . F#5 .",
    ], DRIVE, lead_duty=0.25)
    # Corrida 2: ré maior, pra cima.
    song("race2", 144, ["D", "A", "Bm", "G"] * 4, [
        "F#5 . A5 . D6 . A5 .", "E5 . . C#5 E5 . A5 .", "F#5 . D5 . B4 . D5 .", "G5 . . . B5 . . .",
        "A5 . F#5 . D5 . F#5 A5", "C#6 . . A5 . E5 . .", "D6 . B5 . F#5 . B5 .", "G5 . . . - . - .",
        "D5 . F#5 . A5 . F#5 .", "E5 . A5 . C#6 . A5 .", "B5 . . F#5 . D5 . .", "B4 . D5 . G5 . B5 .",
        "A5 . . . F#5 . A5 .", "C#6 . . . E6 . C#6 .", "D6 . . B5 . F#5 . .", "G5 . . B5 . D6 . .",
    ], ROCK, lead_duty=0.5)
    # Corrida 3: dó menor, tenso.
    song("race3", 160, ["Cm", "Ab", "Eb", "Bb"] * 4, [
        "C5 . Eb5 . G5 . Eb5 C5", "Ab4 . . C5 Eb5 . . .", "G5 . . Eb5 . Bb4 . .", "D5 . F5 . Bb5 . F5 .",
        "C6 . . G5 . Eb5 . C5", "Eb5 . . C5 . Ab4 . .", "Bb4 . Eb5 . G5 . Bb5 .", "F5 . . . D5 . . .",
        "G5 . G5 . Ab5 . G5 .", "Eb5 . . . C5 . Eb5 .", "G5 . . Bb5 . G5 . Eb5", "F5 . . . Bb4 . . .",
        "C5 . Eb5 . G5 . C6 .", "Ab5 . . . Eb5 . C5 .", "Bb5 . . G5 . Eb5 . .", "D5 . F5 . Bb5 . . .",
    ], DRIVE, lead_duty=0.25)
    # Vinheta de fim de corrida (sem loop).
    song("finish", 132, ["C", "F", "G", "C"], [
        "C5 E5 G5 C6 . . E6 .", "C6 . A5 . F5 . A5 .", "B5 . D6 . G5 . B5 .", "C6 . . . . . . .",
    ], ROCK, loop=False, lead_duty=0.5)


# --- Efeitos -----------------------------------------------------------------

def sfx():
    out = os.path.join(ROOT, "sfx")
    # Motor: laço curto e rico em harmônicos; o jogo muda a altura pela rotação.
    d = 0.5
    base = 70.0  # múltiplo de 1/d para o laço fechar sem clique
    t = t_axis(d)
    eng = (saw(base, d) * 0.5 + square(base * 2, d, 0.3) * 0.25 + square(base * 0.5, d, 0.5) * 0.3)
    eng *= 0.85 + 0.15 * np.sin(2 * math.pi * 14 * t)
    eng = lowpass(eng, 0.25)
    write(os.path.join(out, "engine.wav"), eng, 0.7)
    # Batida: estouro de ruído com baque grave.
    d = 0.45
    t = t_axis(d)
    crash = noise(d) * np.exp(-t * 9) * 0.8 + np.sin(2 * math.pi * 60 * t) * np.exp(-t * 12)
    write(os.path.join(out, "crash.wav"), lowpass(crash, 0.35))
    # Nitro: sopro que sobe.
    d = 0.9
    t = t_axis(d)
    n = noise(d)
    sweep = np.zeros_like(n)
    acc = 0.0
    for i, v in enumerate(n):
        a = 0.05 + 0.5 * (i / len(n))
        acc += a * (v - acc)
        sweep[i] = acc
    write(os.path.join(out, "nitro.wav"), sweep * env(len(sweep), 0.05, 0.2, 0.7, 0.3))
    # Troca de marcha: clique mecânico.
    d = 0.08
    t = t_axis(d)
    shift = (noise(d) * 0.5 + square(300, d) * 0.5) * np.exp(-t * 60)
    write(os.path.join(out, "shift.wav"), shift, 0.6)
    # Contagem regressiva e largada.
    for name, f, d in [("beep", 660, 0.18), ("go", 1320, 0.45)]:
        s = square(f, d, 0.5) * env(int(d * RATE), 0.002, 0.05, 0.6, 0.05)
        write(os.path.join(out, name + ".wav"), s, 0.6)
    # Fora da pista: ronco grave em laço.
    d = 0.5
    rough = lowpass(noise(d), 0.05) * (0.7 + 0.3 * np.sin(2 * math.pi * 16 * t_axis(d)))
    write(os.path.join(out, "offroad.wav"), rough, 0.6)
    # Chuva: chiado em laço.
    d = 2.0
    rain = noise(d)
    rain = rain - lowpass(rain, 0.3)
    write(os.path.join(out, "rain.wav"), rain, 0.5)
    # Trovão: estrondo longo e grave.
    d = 2.5
    t = t_axis(d)
    thunder = lowpass(noise(d), 0.02) * np.exp(-t * 1.6) * (1 + 0.5 * np.sin(2 * math.pi * 3 * t))
    write(os.path.join(out, "thunder.wav"), thunder)
    # Menus.
    for name, notes in [("menu_move", ["E6"]), ("menu_ok", ["C6", "G6"]), ("menu_back", ["G5", "C5"])]:
        parts = [square(freq(n), 0.05, 0.25) * env(int(0.05 * RATE), 0.002, 0.02, 0.5, 0.01) for n in notes]
        write(os.path.join(out, name + ".wav"), np.concatenate(parts), 0.5)
    # Dinheiro (prêmio e compra).
    parts = [square(freq(n), 0.06, 0.5) * env(int(0.06 * RATE), 0.002, 0.03, 0.6, 0.01) for n in ["B5", "E6"]]
    write(os.path.join(out, "coin.wav"), np.concatenate(parts + [np.zeros(int(0.05 * RATE))]), 0.5)



def celebration():
    """Cena de campeão: tema em dó maior, triunfal, e o estouro dos fogos.
    Fica depois de music() e sfx() para não mudar o ruído dos outros sons."""
    song("champion", 126, ["C", "G", "Am", "F", "C", "G", "F", "G"] * 2, [
        "C5 . E5 G5 C6 . . .", "B5 . G5 . D5 . G5 .", "C6 . . A5 E5 . A5 .", "F5 . A5 . C6 . A5 .",
        "E5 . G5 . C6 . E6 .", "D6 . . B5 G5 . D6 .", "C6 . A5 . F5 . A5 C6", "D6 . . . B5 . . .",
        "E6 . . D6 C6 . G5 .", "D6 . . B5 G5 . . .", "C6 . E6 . A5 . C6 .", "A5 . . F5 . A5 . C6",
        "G5 . C6 . E6 . G6 .", "F6 . E6 . D6 . B5 .", "C6 . A5 . F5 . A5 .", "B5 . D6 . G6 . . .",
    ], ROCK, lead_duty=0.5)
    # Fogos: assobio que sobe e estouro de ruído com estalos.
    d = 1.1
    t = t_axis(d)
    whistle_d = 0.35
    wt = t_axis(whistle_d)
    whistle = np.sin(2 * math.pi * (900 * wt + 1400 * wt * wt)) * 0.25 * (1 - wt / whistle_d)
    boom = noise(d) * np.exp(-t * 5) * 0.9 + np.sin(2 * math.pi * 55 * t) * np.exp(-t * 10) * 0.6
    crackle = noise(d) * (noise(d) > 0.93) * np.exp(-t * 2.5)
    fw = np.zeros(int((whistle_d + d) * RATE))
    place(fw, 0, whistle)
    place(fw, int(whistle_d * RATE), lowpass(boom, 0.3) + crackle * 0.5)
    write(os.path.join(ROOT, "sfx", "firework.wav"), fw, 0.7)


def opening():
    """Abertura (IntroCutscene): trilha de 11 s a 120 bpm com as viradas nos
    cortes da cena (2, 6, 7,5, 9 e 11 s) e os sons dela. Fica por último para
    não mudar o ruído dos outros sons."""
    beat = 0.5
    total = int(22 * beat * RATE)

    def line(start_beat, bars, voice):
        buf = np.zeros(total)
        part = render_line(bars, beat / 2, total, voice)
        place(buf, int(start_beat * beat * RATE), part)
        return buf

    def hits(sound, beats, gain=1.0):
        buf = np.zeros(total)
        for b in beats:
            place(buf, int(b * beat * RATE), sound * gain)
        return buf

    # 0-2 s: tela preta, só um pulso grave e o tique do prato.
    low = line(0, ["A1 . . . A1 . . ."], bass_voice)
    drum = hits(kick(), [0, 0.5, 2, 2.5], 0.9) + hits(hat(), [1, 3, 3.5], 0.8)
    # 2-6 s: rodovia, com baixo correndo e o tema.
    low += line(4, bass_bars(["Am", "F"]), bass_voice)
    top = line(4, ["A4 . C5 . E5 . A5 G5", "F5 . E5 C5 A4 . C5 E5"], lead_voice(0.25))
    arp = line(4, arp_bars(["Am", "F"]), arp_voice)
    road = range(4, 12)
    drum += hits(kick(), [b for b in road if b % 2 == 0] + [9.5]) + hits(snare(), [b for b in road if b % 2])
    drum += hits(hat(), [b / 2 for b in range(8, 24)], 0.8)
    # 6-9 s: roda e conta-giros, notas repetidas subindo.
    low += line(12, ["G1 G1 G2 G1 G1 G2", "E1 E1 E2 E1 E2 E2"], bass_voice)
    top += line(12, ["G4 G4 B4 B4 D5 D5", "E5 E5 G#5 G#5 B5 B5"], lead_voice(0.25))
    drum += hits(kick(), range(12, 18)) + hits(snare(), [13, 15, 16.5, 17, 17.25, 17.5, 17.75], 0.8)
    drum += hits(hat(), [b / 4 for b in range(48, 72)], 0.7)
    # 9-11 s: silêncio tenso com os faróis e a caixa crescendo até o clarão.
    low += line(18, ["A1 . . . E1 . . ."], bass_voice)
    for k in range(16):
        drum += hits(snare(), [20 + k / 8], 0.15 + 0.055 * k)
    rise_t = t_axis(1.0)
    rise = np.zeros(total)
    sweep = np.sin(2 * math.pi * (110 * rise_t + 165 * rise_t**2)) * rise_t**2
    place(rise, int(10.0 * RATE), sweep)
    mix = top * 0.32 + low * 0.42 + arp * 0.12 + drum * 0.38 + rise * 0.3
    write(os.path.join(ROOT, "music", "intro.wav"), mix, 0.85)
    # Carro passando: ruído que cresce e some, com o motor caindo de tom.
    d = 0.9
    t = t_axis(d)
    swell = np.exp(-(((t - 0.35) / 0.16) ** 2))
    pitch = 150 - 60 / (1 + np.exp(-(t - 0.35) * 18))
    motor = np.sign(np.sin(2 * math.pi * np.cumsum(pitch) / RATE)) * 0.35
    write(os.path.join(ROOT, "sfx", "whoosh.wav"), (lowpass(noise(d), 0.25) + motor) * swell, 0.7)
    # Farol: estalo curto do relé.
    d = 0.12
    t = t_axis(d)
    click = noise(d) * np.exp(-t * 160) + np.sin(2 * math.pi * 210 * t) * np.exp(-t * 45) * 0.8
    write(os.path.join(ROOT, "sfx", "lamp.wav"), click, 0.7)
    # Clarão do logo: prato longo, grave e acorde de lá menor.
    d = 1.8
    t = t_axis(d)
    chord = sum(square(freq(n), d, 0.25) for n in ("A3", "E4", "A4", "C5")) * np.exp(-t * 2.5) * 0.12
    boom = np.sin(2 * math.pi * np.cumsum(70 * np.exp(-t * 3) + 35) / RATE) * np.exp(-t * 4)
    crash = noise(d)
    crash = (crash - lowpass(crash, 0.4)) * np.exp(-t * 3) * 0.4
    write(os.path.join(ROOT, "sfx", "logo_hit.wav"), chord + boom + crash, 0.8)


def podium():
    """Pódio da região (PodiumCutscene): marcha em sol maior a 120 bpm. Os dois
    primeiros compassos (4 s) são só rufos e chamadas que sobem com os degraus;
    a melodia entra com o clarão. Mais três sons: degrau, rolha e torcida."""
    beat = 0.5
    chords = ["G", "D", "G", "C", "G", "D", "Em", "C", "D", "G"]
    total = int(len(chords) * 4 * beat * RATE)
    lead = [
        "G4 . . G4 B4 . . .", "D5 . . D5 F#5 . A5 .",
        "G5 . D5 . B5 . G5 .", "E5 . G5 . C6 . . .", "B5 . G5 . D5 . G5 B5", "A5 . F#5 . D5 . . .",
        "G5 . B5 . E6 . B5 .", "C6 . . B5 A5 . G5 .", "F#5 . A5 . D6 . A5 .", "B5 . . . G5 . . .",
    ]
    top = render_line(lead, beat / 2, total, lead_voice(0.5))
    low = render_line(bass_bars(chords), beat / 2, total, bass_voice)
    arp = render_line(arp_bars(chords), beat / 2, total, arp_voice)
    drum = np.zeros(total)
    for k in range(64):  # rufo que cresce até o clarão
        place(drum, int(k * beat / 8 * RATE), snare() * (0.12 + 0.009 * k))
    party = drums(ROCK, len(chords) - 2, beat / 4, total)
    place(drum, int(8 * beat * RATE), party)
    quiet = int(8 * beat * RATE)
    low[:quiet] *= 0.6
    arp[:quiet] = 0
    write(os.path.join(ROOT, "music", "podium.wav"), top * 0.32 + low * 0.38 + arp * 0.12 + drum * 0.35, 0.85)
    # Degrau travando no lugar: baque grave com um estalo de metal.
    d = 0.35
    t = t_axis(d)
    thud = np.sin(2 * math.pi * np.cumsum(90 * np.exp(-t * 18) + 48) / RATE) * np.exp(-t * 12)
    clank = (square(620, d) + square(933, d)) * np.exp(-t * 38) * 0.18
    write(os.path.join(ROOT, "sfx", "podium_step.wav"), thud + clank + lowpass(noise(d), 0.3) * np.exp(-t * 30) * 0.5, 0.7)
    # Rolha: estalo que sobe de tom e o chiado da espuma.
    d = 1.1
    t = t_axis(d)
    pop = np.sin(2 * math.pi * np.cumsum(260 + 2600 * t) / RATE) * np.exp(-t * 55)
    fizz = noise(d)
    fizz = (fizz - lowpass(fizz, 0.5)) * np.minimum(1.0, t * 30) * np.exp(-t * 3.2) * 0.35
    write(os.path.join(ROOT, "sfx", "cork.wav"), pop + fizz, 0.7)
    # Torcida: ruído em faixa de voz, com ondas, que cresce e some.
    d = 2.6
    t = t_axis(d)
    voices = lowpass(noise(d), 0.28)
    voices = voices - lowpass(voices, 0.06)
    swell = np.minimum(1.0, t * 5) * np.minimum(1.0, (d - t) / 1.4)
    wave = 0.75 + 0.25 * np.sin(2 * math.pi * 6.5 * t) * np.sin(2 * math.pi * 1.3 * t)
    write(os.path.join(ROOT, "sfx", "cheer.wav"), voices * swell * wave, 0.6)


def travel():
    """Viagem entre países (TravelCutscene): o avião de carga passando e o
    carimbo no cartão-postal. Fica por último pelo mesmo motivo."""
    # Avião: ronco das hélices que chega, fica e some caindo de tom.
    d = 4.6
    t = t_axis(d)
    level = np.clip(t / 1.4, 0, 1) ** 1.5 * np.clip((d - t) / 1.4, 0, 1) ** 1.5
    pitch = 92 - 26 / (1 + np.exp(-(t - 3.6) * 5))
    ph = np.cumsum(pitch) / RATE
    motor = (2 * (ph % 1.0) - 1) * 0.5 + (2 * ((ph * 1.013) % 1.0) - 1) * 0.5
    throb = 0.75 + 0.25 * np.sin(2 * math.pi * 11 * t)
    wind = lowpass(noise(d), 0.12)
    write(os.path.join(ROOT, "sfx", "plane.wav"),
          (lowpass(motor, 0.2) * throb + wind * 0.6) * level, 0.55)
    # Carimbo: batida seca e grave na mesa.
    d = 0.22
    t = t_axis(d)
    thud = np.sin(2 * math.pi * np.cumsum(120 * np.exp(-t * 22) + 55) / RATE) * np.exp(-t * 22)
    slap = noise(d) * np.exp(-t * 90) * 0.7
    write(os.path.join(ROOT, "sfx", "stamp.wav"), thud + slap, 0.8)


def new_car():
    """Entrega do carro novo (NewCarCutscene): rufo até a cortina abrir e o
    tema da vitrine. Fica por último para não mudar o ruído dos outros sons."""
    # Rufo de caixa que cresce por 2,4 s, com um grave subindo por baixo.
    d = 2.4
    t = t_axis(d)
    roll = np.zeros(len(t))
    hit = snare()
    for k in range(int(d * 20)):
        at = k / 20.0
        place(roll, int(at * RATE), hit * (0.12 + 0.6 * (at / d) ** 2) * (1.0 if k % 2 else 0.8))
    roll += np.sin(2 * math.pi * (50 * t + 14 * t**2)) * (t / d) ** 2 * 0.35
    write(os.path.join(ROOT, "sfx", "drumroll.wav"), roll, 0.7)
    # Tema da vitrine: fá maior, balançado e brilhante, em laço.
    song("new_car", 116, ["F", "C", "Dm", "Bb", "F", "C", "Bb", "C"], [
        "A5 . C6 . . A5 G5 F5", "G5 . . E5 . C5 . .", "F5 . A5 . . F5 A5 C6", "D6 . . Bb5 . F5 . .",
        "C6 . . A5 . F5 A5 C6", "E6 . . C6 . G5 . .", "D6 . C6 . Bb5 . A5 .", "G5 . . C6 . E6 . .",
    ], ROCK, lead_duty=0.5)


def campaign_end():
    """Fim de campanha (CampaignEndCutscene): tema lento em lá menor (10 s, sem
    laço) e os sons da cena. Fica por último para não mudar o ruído dos outros."""
    beat = 0.75
    total = int(10 * RATE)

    def soft(f, d):
        s = triangle(f, d) * 0.75 + square(f, d, 0.5) * 0.12
        return s * env(int(d * RATE), 0.03, 0.2, 0.7, min(0.3, d * 0.4))

    # Lá menor, fá e mi; o último acorde cai com o título, aos 6 s.
    top = render_line(["E5 . C5 . A4 . B4 C5", "A4 . . F4 G#4 . B4 .", "A4 . . . . . . ."], beat / 2, total, soft)
    low = render_line(["A2 . E3 . A2 . E3 .", "F2 . C3 . E2 . B2 .", "A2 . . . E2 . . ."], beat / 2, total, soft)
    pad = np.zeros(total)
    for at, d, notes in [(0, 3, "A3 C4 E4"), (3, 1.5, "A3 C4 F4"), (4.5, 1.5, "G#3 B3 E4"), (6, 4, "A3 C4 E4")]:
        chord = sum(triangle(freq(n), d) for n in notes.split())
        place(pad, int(at * RATE), chord * env(int(d * RATE), 0.25, 0.3, 0.7, d * 0.5))
    fade = np.clip((10 - np.arange(total) / RATE) / 2.5, 0, 1)
    write(os.path.join(ROOT, "music", "campaign_end.wav"), (top * 0.4 + low * 0.45 + pad * 0.13) * fade, 0.7)
    # Chuva e motor: o carro chega, para (3,4 s) e desliga (4 s); a porta
    # fecha (4,7 s) e a chuva fica abafada até sumir.
    d = 11.0
    t = t_axis(d)
    drops = noise(d)
    bright = drops - lowpass(drops, 0.3)
    dull = lowpass(drops, 0.08) * 1.6
    shut = np.clip((t - 3.7) / 1.0, 0, 1)
    rain = (bright * (1 - shut * 0.9) * 0.5 + dull * (0.35 + 0.35 * shut)) * np.clip(t / 0.4, 0, 1)
    rpm = np.interp(t, [0, 1.8, 3.4, 3.95, 4.3], [62, 54, 34, 32, 14])
    ph = np.cumsum(rpm) / RATE
    motor = lowpass((2 * (ph % 1.0) - 1) + 0.6 * (2 * ((ph * 2.01) % 1.0) - 1), 0.12)
    motor *= np.interp(t, [0, 1.2, 3.4, 3.95, 4.3], [0.15, 0.5, 0.42, 0.38, 0])
    write(os.path.join(ROOT, "sfx", "rain_garage.wav"), (rain + motor) * np.clip((d - t) / 3.0, 0, 1), 0.6)
    # Porta de enrolar: lâminas batendo por 1 s e o baque no chão.
    d = 1.5
    t = t_axis(d)
    door = np.zeros(len(t))
    slat = noise(0.05)
    slat = (slat - lowpass(slat, 0.35)) * np.exp(-t_axis(0.05) * 90)
    for k in range(22):
        place(door, int(k / 22 * RATE), slat * (0.35 + 0.15 * (k % 2)))
    door += lowpass(noise(d), 0.06) * (t < 1.0) * 0.5
    bang_t = t_axis(0.5)
    bang = np.sin(2 * math.pi * np.cumsum(85 * np.exp(-bang_t * 14) + 42) / RATE) * np.exp(-bang_t * 11)
    bang += lowpass(noise(0.5), 0.35) * np.exp(-bang_t * 26) * 0.7
    place(door, RATE, bang)
    write(os.path.join(ROOT, "sfx", "garage_door.wav"), door, 0.7)


if __name__ == "__main__":
    music()
    sfx()
    celebration()
    opening()
    podium()
    travel()
    new_car()
    campaign_end()
