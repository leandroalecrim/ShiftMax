#!/usr/bin/env python3
"""Gera os sons dos carros na corrida: motor, derrapadas, capotagem e bueiros (tudo
original, sintetizado). Os outros efeitos ficam em make_audio.py.

Uso: python3 tools/audio/make_car_audio.py   (precisa de numpy)
Saída: game/assets/audio/sfx/{engine,skid,flip,manhole,curb}_*.wav, sidewalk.wav,
puddle.wav, tire_yelp.wav e sand_hit.wav, 22050 Hz, mono, 16 bits.

Os laços fecham sem clique porque tudo neles é periódico: os filtros são
aplicados por FFT na volta inteira do laço (convolução circular). Cada arquivo
tem o próprio sorteio de ruído, então mudar um som não altera os outros.
"""
import math
import os
import wave
import zlib

import numpy as np

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "audio", "sfx")

# Motores. `fire` é o ângulo de ignição de cada cilindro (fração do ciclo de
# duas voltas) e `bank` a saída de escape de cada um: no V8 do Trovão os tiros
# de cada lado são desiguais, e é isso que faz o borbulhar.
# `body` são as ressonâncias do escape: (Hz, largura em Hz, ganho).
ENGINES = {
    "sport": {  # 4 cilindros, seco e rouco.
        "redline": 6800,
        "fire": [0, 0.25, 0.5, 0.75],
        "bank": [0, 1, 1, 0],
        "bank_gain": 0.9,
        "body": [(160, 160, 0.6), (430, 260, 1.0), (950, 500, 0.9), (1800, 900, 0.5)],
        "uneven": 0.16,
        "drive": 1.7,
    },
    "gt": {  # 6 em linha, liso e cheio.
        "redline": 6500,
        "fire": [k / 6 for k in range(6)],
        "bank": [0, 1, 0, 1, 0, 1],
        "bank_gain": 0.9,
        "body": [(170, 170, 0.7), (370, 240, 1.0), (780, 420, 0.8), (1500, 800, 0.35)],
        "uneven": 0.1,
        "drive": 1.3,
    },
    "muscle": {  # V8 de virabrequim cruzado, grave e borbulhante.
        "redline": 5400,
        "fire": [k / 8 for k in range(8)],
        "bank": [0, 1, 1, 0, 1, 0, 0, 1],
        "bank_gain": 0.6,
        "body": [(110, 110, 0.8), (270, 190, 1.0), (620, 380, 0.9), (1300, 800, 0.4)],
        "uneven": 0.2,
        "drive": 2.0,
    },
    "wedge": {  # V8 de virabrequim plano, de corrida: mais agudo e metálico.
        "redline": 7600,
        "fire": [k / 8 for k in range(8)],
        "bank": [0, 1, 0, 1, 0, 1, 0, 1],
        "bank_gain": 0.85,
        "body": [(200, 180, 0.5), (520, 300, 1.0), (1100, 560, 0.9), (2000, 900, 0.5)],
        "uneven": 0.14,
        "drive": 1.6,
    },
}
# Rotações gravadas, em fração da máxima (iguais às de EngineSound): acelerando
# e com o pé fora do acelerador.
LOAD_RPM = [0.2, 0.48, 0.95]
COAST_RPM = [0.25, 0.75]


def rng_for(name):
    return np.random.default_rng(zlib.crc32(name.encode()))


def t_axis(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def write(name, data, rms_db, peak=0.95):
    """Grava com o volume médio [rms_db]; os picos que passam são arredondados."""
    data = data - np.mean(data)
    data = data * 10 ** (rms_db / 20) / np.sqrt(np.mean(data**2))
    data = peak * np.tanh(data / peak)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((data * 32767).astype("<i2").tobytes())
    print(f"{name}: {len(data) / RATE:.2f} s")


def filtered(x, response):
    """Filtra em círculo; [response] recebe as frequências e devolve o ganho."""
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    return np.fft.irfft(np.fft.rfft(x) * response(f), len(x))


def low(f, cut, order=2):
    return 1 / np.sqrt(1 + (f / cut) ** (2 * order))


def high(f, cut, order=2):
    return 1 - low(f, cut, order)


def resonances(f, body):
    out = np.zeros(len(f), complex)
    for center, width, gain in body:
        out += gain * 1j * f * width / (center**2 - f**2 + 1j * f * width)
    return out


def wander(rng, n, speed):
    """Curva suave e periódica, de média 0 e desvio 1, que varia até [speed] Hz."""
    x = filtered(rng.standard_normal(n), lambda f: (f > 0) * low(f, speed, 4))
    return x / np.std(x)


# --- Motor -------------------------------------------------------------------

def engine_loop(name, spec, fraction, load):
    rng = rng_for(name)
    cycle = 120 / (spec["redline"] * fraction)  # Duas voltas do virabrequim.
    cycles = max(8, round(1.6 / cycle))
    n = round(cycles * cycle * RATE)
    t = np.arange(n) / RATE
    cycle = n / RATE / cycles
    cylinders = len(spec["fire"])
    # Cada cilindro tem sua força, igual em todos os ciclos: dá o ronco grave,
    # abaixo da nota dos tiros.
    strength = 1 + spec["uneven"] * rng.uniform(-1, 1, cylinders)
    width = 0.00022 + 0.025 * cycle / cylinders
    banks = np.zeros((2, n))
    gate = np.zeros(n)
    for c in range(cycles):
        for k in range(cylinders):
            jitter = rng.normal(0, 0.012 / cylinders)
            at = (c + spec["fire"][k] + jitter) * cycle
            dt = (t - at + t[-1] / 2) % (n / RATE) - t[-1] / 2
            near = np.abs(dt) < width * 14
            x = dt[near] / width
            # Abertura da válvula: sobe de repente e esvazia aos poucos.
            pulse = np.where(x > 0, x * np.exp(1 - x), 0.0)
            force = strength[k] * (1 + rng.normal(0, 0.05 if load else 0.14))
            banks[spec["bank"][k]][near] += pulse * force
            gate[near] += pulse
    banks[1] *= spec["bank_gain"]
    # O segundo lado sai por um cano mais comprido (0,9 ms de atraso).
    delay = lambda f: np.exp(-2j * math.pi * f * 0.0009)
    pulses = banks[0] + filtered(banks[1], delay)
    breath = rng.standard_normal(n) * gate
    x = pulses / np.std(pulses) + breath / np.std(breath) * (0.3 if load else 0.18)
    bright = 2000 + 1400 * fraction if load else 800 + 500 * fraction

    def exhaust(f):
        pipe = 1 + 0.25 * np.exp(-2j * math.pi * f * 0.0058)
        return (resonances(f, spec["body"]) + 0.3) * pipe * low(f, bright) * high(f, 45)

    x = filtered(x, exhaust)
    x /= np.std(x)
    drive = spec["drive"] if load else spec["drive"] * 0.4
    x = np.tanh(x * drive * 0.6)
    # A saturação cria agudos; o silenciador corta de novo.
    x = filtered(x, lambda f: low(f, bright * 1.5) * high(f, 45))
    write(name, x, -14.0)


def engines():
    for model, spec in ENGINES.items():
        for i, fraction in enumerate(LOAD_RPM):
            engine_loop(f"engine_{model}_load{i}", spec, fraction, True)
        for i, fraction in enumerate(COAST_RPM):
            engine_loop(f"engine_{model}_coast{i}", spec, fraction, False)


# --- Derrapadas --------------------------------------------------------------

def skids():
    # Asfalto: a borracha prende e solta centenas de vezes por segundo. Três
    # pneus em alturas vizinhas, que oscilam sozinhas, com chiado por baixo.
    # Fica na região média (500 a 1000 Hz) para não cansar.
    rng = rng_for("skid_road")
    d = 3.0
    t = t_axis(d)
    n = len(t)
    squeal = np.zeros(n)
    for base, gain in ((520, 0.9), (655, 1.0), (790, 0.55)):
        f = base * (1 + 0.035 * wander(rng, n, 5) + 0.012 * wander(rng, n, 45))
        turns = np.cumsum(f) / RATE
        turns *= round(turns[-1]) / turns[-1]  # Voltas inteiras: o laço fecha.
        ph = 2 * math.pi * turns
        tone = np.sin(ph) + 0.35 * np.sin(2 * ph + 0.6) + 0.12 * np.sin(3 * ph)
        squeal += tone * gain * np.clip(0.65 + 0.35 * wander(rng, n, 7), 0.1, 1.5)
    rub = filtered(rng.standard_normal(n), lambda f: high(f, 250) * low(f, 1300))
    x = squeal / np.std(squeal) + rub / np.std(rub) * 0.75
    write("skid_road", filtered(x, lambda f: low(f, 2600)), -15.0)

    # Molhado: água espirrada, um chiado largo que ondula.
    rng = rng_for("skid_wet")
    hiss = filtered(rng.standard_normal(n), lambda f: high(f, 400) * low(f, 2000))
    hiss *= np.clip(1 + 0.3 * wander(rng, n, 9), 0.2, 2)
    body = filtered(rng.standard_normal(n), lambda f: high(f, 90) * low(f, 320))
    write("skid_wet", hiss / np.std(hiss) + body / np.std(body) * 0.6, -16.0)

    # Terra, grama e neve: chão arrastado com pedrinhas batendo na lata.
    rng = rng_for("skid_dirt")
    grind = filtered(rng.standard_normal(n), lambda f: high(f, 110) * low(f, 700))
    grind *= np.clip(1 + 0.4 * wander(rng, n, 14), 0.1, 2.2)
    stones = np.where(rng.random(n) < 0.006, rng.standard_normal(n), 0.0)
    stones = filtered(stones, lambda f: resonances(f, [(850, 500, 1.0), (1900, 900, 0.7)]))
    write("skid_dirt", grind / np.std(grind) + stones / np.std(stones) * 0.55, -15.0)


# --- Capotagem ---------------------------------------------------------------

def decaying(n, delay, rate):
    """Envelope que começa em [delay] s (com 1 ms de subida) e cai a [rate] por s."""
    t = np.arange(n) / RATE - delay
    return np.where(t >= 0, np.minimum(1, t / 0.001) * np.exp(-np.maximum(t, 0) * rate), 0.0)


def thump(n, start, end, rate):
    """Baque: grave que cai de [start] para [end] Hz."""
    t = np.arange(n) / RATE
    ph = np.cumsum(end + (start - end) * np.exp(-t * 22)) / RATE
    return np.sin(2 * math.pi * ph) * decaying(n, 0, rate)


def sheet_metal(rng, n, delay, tone, rate):
    """Lataria amassando: chapas que vibram em alturas sem relação entre si."""
    t = np.arange(n) / RATE
    out = np.zeros(n)
    for _ in range(16):
        f = tone * rng.uniform(0.6, 5.5)
        level = (tone / f) ** 0.6 * rng.uniform(0.4, 1)
        ring = np.sin(2 * math.pi * f * t + rng.uniform(0, 6.28))
        out += ring * level * decaying(n, delay, rate * (0.7 + f / tone * 0.3))
    crunch = filtered(rng.standard_normal(n), lambda f: high(f, 200) * low(f, 1800))
    return out / 4 + crunch / np.std(crunch) * 0.55 * decaying(n, delay, rate * 1.3)


def debris(rng, n, count, start, end, f_low, f_high):
    """Cacos e peças soltas caindo, cada um com seu tilintar curto."""
    t = np.arange(n) / RATE
    out = np.zeros(n)
    for at in np.sort(rng.uniform(start, end, count)):
        f = rng.uniform(f_low, f_high)
        fade = 1 - 0.75 * (at - start) / (end - start)
        out += np.sin(2 * math.pi * f * t) * decaying(n, at, rng.uniform(35, 90)) * fade
    return out


def ending(n, seconds):
    return np.clip((n - np.arange(n)) / (seconds * RATE), 0, 1)


def flips():
    # Pancada que joga o carro para o alto: baque, lataria e vidro.
    rng = rng_for("flip_hit")
    n = int(1.3 * RATE)
    x = thump(n, 190, 62, 11) * 0.85
    x += sheet_metal(rng, n, 0, 210, 9) * 1.1 + sheet_metal(rng, n, 0.07, 300, 12) * 0.7
    x += debris(rng, n, 26, 0.06, 0.8, 1800, 4200) * 0.16
    write("flip_hit", np.tanh(x * 1.4) * ending(n, 0.3), -14.0)
    # Cada queda no chão, com três versões para as cambalhotas não se repetirem.
    for i, (tone, start) in enumerate(((170, 165), (205, 185), (150, 150))):
        rng = rng_for(f"flip_land{i}")
        n = int(0.85 * RATE)
        x = thump(n, start, 58, 13) * 0.9
        x += sheet_metal(rng, n, 0, tone, 11) + sheet_metal(rng, n, 0.05, tone * 1.5, 16) * 0.5
        x += debris(rng, n, 12, 0.08, 0.5, 1300, 3400) * 0.13
        write(f"flip_land{i}", np.tanh(x * 1.4) * ending(n, 0.25), -14.5)
    # O carro girando no ar entre uma queda e outra.
    rng = rng_for("flip_air")
    n = int(0.5 * RATE)
    t = np.arange(n) / RATE
    air = filtered(rng.standard_normal(n), lambda f: high(f, 180) * low(f, 900))
    write("flip_air", air * np.sin(math.pi * t / 0.5) ** 2, -19.0)
    # Arrastando de lado até parar: lata raspando, cada vez mais devagar.
    rng = rng_for("flip_scrape")
    n = int(1.1 * RATE)
    t = np.arange(n) / RATE
    body = [(260, 60, 1.0), (430, 70, 0.9), (790, 110, 0.7), (1350, 200, 0.35)]
    grit = rng.standard_normal(n) * np.clip(1 + 0.6 * wander(rng, n, 25), 0, 3)
    scrape = filtered(grit, lambda f: resonances(f, body) * low(f, 2400))
    scrape *= np.minimum(1, t / 0.03) * (1 - t / 1.1) ** 1.3
    write("flip_scrape", scrape, -17.0)


def iron(rng, n, delay, tone, rate, damp=1.0):
    """Tampa de ferro fundido: disco grosso, com parciais fora da série
    harmônica que somem mais rápido quanto mais agudas."""
    x = np.zeros(n)
    for k, ratio in enumerate((1.0, 1.73, 2.33, 3.91, 4.6, 6.3)):
        f = tone * ratio * rng.uniform(0.985, 1.015)
        if f < RATE * 0.42:
            t = np.maximum(np.arange(n) / RATE - delay, 0.0)
            ring = np.sin(2 * math.pi * f * t) * decaying(n, delay, rate * (1 + 0.55 * k * damp))
            x += ring / (1 + 0.45 * k)
    tick = filtered(rng.standard_normal(n), lambda f: high(f, 900) * low(f, 5200))
    return x + tick / np.std(tick) * decaying(n, delay, 190) * 0.5


def manholes():
    # Tampa fechada: "tlec-tlec", a roda da frente e a de trás.
    rng = rng_for("manhole_lid")
    n = int(0.5 * RATE)
    x = iron(rng, n, 0.0, 410, 20) + iron(rng, n, 0.085, 372, 17) * 0.85
    x += thump(n, 130, 70, 26) * 0.7 + np.roll(thump(n, 120, 66, 26), int(0.085 * RATE)) * 0.55
    write("manhole_lid", np.tanh(x * 0.9) * ending(n, 0.12), -17.0)
    # Aberto: a roda cai na boca, o poço ecoa e a tampa solta quica até parar.
    rng = rng_for("manhole_open")
    n = int(1.25 * RATE)
    x = thump(n, 150, 48, 9) * 1.2 + sheet_metal(rng, n, 0.0, 180, 14) * 0.6
    hole = filtered(rng.standard_normal(n), lambda f: resonances(f, [(92, 14, 1.0), (178, 22, 0.6), (300, 40, 0.3)]))
    x += hole / np.std(hole) * decaying(n, 0.02, 6.5) * 0.4
    x += iron(rng, n, 0.03, 300, 9) * 0.9
    at, gap, loud = 0.2, 0.15, 0.6
    while gap > 0.022:  # cada quique mais perto e mais fraco que o anterior
        x += iron(rng, n, at, 330 * rng.uniform(0.95, 1.06), 18) * loud
        at, gap, loud = at + gap, gap * 0.78, loud * 0.8
    write("manhole_open", np.tanh(x * 1.1) * ending(n, 0.3), -15.0)


def curbs():
    # Batida no meio-fio: pneu e roda contra o concreto, seco e grave.
    rng = rng_for("curb_hit")
    n = int(0.6 * RATE)
    x = thump(n, 165, 55, 15) * 1.2
    stone = filtered(rng.standard_normal(n), lambda f: resonances(f, [(240, 90, 1.0), (620, 200, 0.7), (1500, 500, 0.4)]))
    x += stone / np.std(stone) * decaying(n, 0.0, 45) * 0.5
    x += iron(rng, n, 0.012, 540, 26) * 0.35  # a roda
    x += debris(rng, n, 10, 0.05, 0.3, 900, 2600) * 0.1
    write("curb_hit", np.tanh(x * 1.3) * ending(n, 0.2), -15.0)
    # Descendo da calçada: duas quedas macias da suspensão.
    rng = rng_for("curb_drop")
    n = int(0.45 * RATE)
    x = thump(n, 120, 48, 16) + np.roll(thump(n, 110, 46, 18), int(0.09 * RATE)) * 0.7
    slap = filtered(rng.standard_normal(n), lambda f: high(f, 200) * low(f, 1100))
    x += slap / np.std(slap) * decaying(n, 0.0, 60) * 0.3
    write("curb_drop", np.tanh(x * 1.2) * ending(n, 0.15), -16.0)
    # Raspando: borracha no concreto, com a aspereza passando.
    rng = rng_for("curb_scrape")
    d = 2.0
    n = len(t_axis(d))
    rub = filtered(rng.standard_normal(n), lambda f: resonances(f, [(380, 160, 1.0), (900, 300, 0.8), (1900, 700, 0.35)]))
    rub *= np.clip(1 + 0.5 * wander(rng, n, 30), 0.1, 2.4)
    grit = np.where(rng.random(n) < 0.004, rng.standard_normal(n), 0.0)
    grit = filtered(grit, lambda f: resonances(f, [(1300, 500, 1.0), (2600, 900, 0.6)]))
    write("curb_scrape", rub / np.std(rub) + grit / np.std(grit) * 0.5, -16.0)
    # Na calçada: ronco baixo e as juntas das placas, "tum-tum", sem parar.
    rng = rng_for("sidewalk")
    n = len(t_axis(d))
    x = filtered(rng.standard_normal(n), lambda f: high(f, 60) * low(f, 420))
    x = x / np.std(x) * 0.55
    for k in range(12):
        for shift, gain in ((0.0, 1.0), (0.055, 0.75)):
            hit = thump(int(0.12 * RATE), 135 * rng.uniform(0.94, 1.06), 70, 34) * gain * 2.4
            at = int((k / 12 + shift / d) * n)
            x[(at + np.arange(len(hit))) % n] += hit
    write("sidewalk", x, -16.0)


def surprises():
    # Poça em alta: a pancada da água, o lençol que se abre e os respingos.
    rng = rng_for("puddle")
    n = int(0.9 * RATE)
    sheet = filtered(rng.standard_normal(n), lambda f: high(f, 350) * low(f, 4200))
    x = sheet / np.std(sheet) * (decaying(n, 0.0, 5.5) + 0.5 * decaying(n, 0.1, 7))
    x *= np.clip(1 + 0.35 * wander(rng, n, 22), 0.2, 2.0)
    x += thump(n, 110, 50, 16) * 1.3
    x += debris(rng, n, 26, 0.2, 0.75, 1400, 4200) * 0.25
    write("puddle", np.tanh(x * 0.8) * ending(n, 0.25), -17.0)
    # Monte de areia: pancada fofa e a areia que cai por cima do carro.
    rng = rng_for("sand_hit")
    n = int(1.1 * RATE)
    x = thump(n, 95, 42, 9) * 1.6
    fall = filtered(rng.standard_normal(n), lambda f: high(f, 700) * low(f, 5200))
    x += fall / np.std(fall) * (decaying(n, 0.0, 9) * 0.9 + decaying(n, 0.12, 4.5) * 0.4)
    x += debris(rng, n, 40, 0.15, 0.95, 1800, 5000) * 0.15
    write("sand_hit", np.tanh(x) * ending(n, 0.3), -16.0)
    # Freada de susto: o pneu canta curto e agudo, caindo de tom.
    rng = rng_for("tire_yelp")
    n = int(0.55 * RATE)
    t = np.arange(n) / RATE
    tone = 1050 - 330 * t / 0.55 + 18 * wander(rng, n, 24)
    phase = 2 * np.pi * np.cumsum(tone) / RATE
    x = np.sin(phase) + 0.5 * np.sin(2 * phase + 0.4) + 0.25 * np.sin(3 * phase)
    rub = filtered(rng.standard_normal(n), lambda f: resonances(f, [(900, 260, 1.0), (1900, 600, 0.6)]))
    x = x * 0.6 + rub / np.std(rub) * 0.6
    x *= np.minimum(t / 0.03, 1.0) * np.exp(-3.0 * t)
    write("tire_yelp", np.tanh(x) * ending(n, 0.2), -18.0)


def road_debris():
    # Borracha: tapa surdo na lataria e o pneu batendo embaixo do carro.
    rng = rng_for("rubber_hit")
    n = int(0.6 * RATE)
    x = thump(n, 190, 62, 17) + np.roll(thump(n, 150, 58, 20), int(0.11 * RATE)) * 0.8
    slap = filtered(rng.standard_normal(n), lambda f: resonances(f, [(330, 110, 1.0), (760, 240, 0.5)]))
    x += slap / np.std(slap) * (decaying(n, 0.0, 34) + decaying(n, 0.11, 38) * 0.7) * 0.4
    write("rubber_hit", np.tanh(x * 1.2) * ending(n, 0.15), -16.0)
    # Galho: estalos secos e o farfalhar das folhas.
    rng = rng_for("branch_snap")
    n = int(0.9 * RATE)
    x = thump(n, 120, 60, 22) * 0.7
    for at in (0.0, 0.035, 0.09, 0.14, 0.22):
        crack = filtered(rng.standard_normal(n), lambda f: resonances(f, [(1250, 420, 1.0), (2900, 900, 0.7)]))
        x += crack / np.std(crack) * decaying(n, at, 85) * rng.uniform(0.4, 0.9)
    leaves = filtered(rng.standard_normal(n), lambda f: high(f, 1800) * low(f, 7000))
    x += leaves / np.std(leaves) * decaying(n, 0.02, 5.5) * 0.28 * np.clip(1 + 0.6 * wander(rng, n, 30), 0.1, 2)
    write("branch_snap", np.tanh(x) * ending(n, 0.25), -16.0)
    # Cone: "toc" oco de plástico, que quica duas vezes.
    rng = rng_for("cone_hit")
    n = int(0.8 * RATE)
    x = np.zeros(n)
    for at, loud, tone in ((0.0, 1.0, 310), (0.34, 0.4, 350), (0.52, 0.22, 365)):
        body = filtered(rng.standard_normal(n), lambda f: resonances(f, [(tone, 40, 1.0), (tone * 2.3, 110, 0.5), (tone * 4.1, 300, 0.25)]))
        x += body / np.std(body) * decaying(n, at, 24) * loud
    write("cone_hit", np.tanh(x * 0.8) * ending(n, 0.2), -17.0)
    # Caixote: a madeira racha e as ripas se espalham.
    rng = rng_for("crate_break")
    n = int(1.0 * RATE)
    x = thump(n, 170, 80, 22) * 0.9
    for at in (0.0, 0.03, 0.07, 0.16, 0.27, 0.41):
        tone = rng.uniform(420, 900)
        slat = filtered(rng.standard_normal(n), lambda f: resonances(f, [(tone, 70, 1.0), (tone * 2.7, 260, 0.6)]))
        x += slat / np.std(slat) * decaying(n, at, 42) * rng.uniform(0.35, 0.8)
    x += debris(rng, n, 22, 0.1, 0.75, 700, 2600) * 0.16
    write("crate_break", np.tanh(x) * ending(n, 0.25), -16.0)
    # Revoada: muitas asas batendo juntas, cada uma no seu ritmo.
    rng = rng_for("pigeons")
    n = int(1.5 * RATE)
    t = np.arange(n) / RATE
    x = np.zeros(n)
    for _ in range(9):
        beat, start = rng.uniform(8.5, 12.5), rng.uniform(0.0, 0.25)
        wing = filtered(rng.standard_normal(n), lambda f: resonances(f, [(620, 330, 1.0), (1700, 800, 0.55)]))
        flap = np.clip(np.sin(2 * np.pi * (beat * (t - start) * (1 - 0.08 * t))), 0, 1) ** 5
        x += wing / np.std(wing) * flap * np.where(t < start, 0, np.exp(-2.4 * (t - start)))
    write("pigeons", np.tanh(x * 0.7) * ending(n, 0.4), -20.0)


def siren():
    """Sirene de dois tons da ambulância, que chega e vai ficando para trás."""
    n = int(2.4 * RATE)
    t = np.arange(n) / RATE
    tone = np.where((t / 0.4).astype(int) % 2 == 0, 660.0, 880.0)
    tone = np.convolve(np.pad(tone, 200, mode="edge"), np.ones(401) / 401, "valid")
    phase = 2 * np.pi * np.cumsum(tone) / RATE
    x = np.sin(phase) + 0.35 * np.sin(2 * phase) + 0.2 * np.sin(3 * phase)
    x *= np.clip(t / 1.7, 0.08, 1) ** 1.5 * ending(n, 0.5)
    write("siren", np.tanh(x), -20.0)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    engines()
    skids()
    flips()
    manholes()
    curbs()
    surprises()
    road_debris()
    siren()
