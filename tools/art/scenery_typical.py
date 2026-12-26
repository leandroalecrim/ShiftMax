"""Elementos típicos das cidades: um atlas por estado, montado por make_scenery.py.

Cada objeto tem a própria escala (unidades de mundo por pixel) e é desenhado em
frações do tamanho. O jogo espelha o que fica à esquerda da pista, por isso nada
aqui tem letreiro.
"""
import random

import scenery_pen
import typical_bahia
import typical_flora
import typical_midwest
import typical_north
import typical_northeast
import typical_south
import typical_southeast

MODULES = (typical_northeast, typical_north, typical_midwest, typical_southeast, typical_south, typical_flora)
STATES = {"ba": typical_bahia.SIZES}  # estado (ou "flora") -> {tipo: tamanho}
for _module in MODULES:
    STATES.update(_module.SIZES)
# O contorno taparia os vãos entre as fitas e as sombrinhas.
NO_OUTLINE = ("ribbon_span_a", "ribbon_span_b", "umbrella_span_a", "umbrella_span_b")


def pixel_size(state, kind):
    if state == "ba":
        return typical_bahia.pixel_size(kind)
    w, h, unit = STATES[state][kind]
    return round(w / unit), round(h / unit)


def draw(c, state, kind):
    """Desenha [kind], de [state], no Canvas."""
    if state == "ba":
        typical_bahia.draw(c, kind, c.w, c.h, scenery_pen.rgb, scenery_pen.ramp, scenery_pen.shade)
        return
    module = next(m for m in MODULES if state in m.SIZES)
    getattr(module, kind)(scenery_pen.Pen(c, random.Random(kind)))
