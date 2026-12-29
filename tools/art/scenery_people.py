"""Pedestres que atravessam a faixa correndo, para o atlas de make_scenery.py.

Cada pessoa é desenhada de lado, virada para a direita (o jogo espelha), parada
ou num dos quadros da corrida. Braços e pernas são articulados: a mesma pose
serve para todos, e só mudam a roupa, o cabelo e o que a pessoa carrega. Com
chuva o braço de perto segura um guarda-chuva (make_umbrellas.py).
"""
import math

UNIT = 5.0
SIZE = (360, 500)  # unidades de mundo; o carro tem 500 de largura
PEOPLE = {
    # Camisa amarela de futebol, bermuda azul e tênis.
    "ped_fan": {"skin": "8a5636", "hair": "1f1713", "top": "f4c81e", "low": "2b62b8", "shoe": "f2f2ee", "legs": "short"},
    # Vestido vermelho, cabelo cacheado preso e bolsa a tiracolo.
    "ped_dress": {"skin": "b9794f", "hair": "2c1a14", "top": "d8354a", "low": "d8354a", "shoe": "7a3f2a", "legs": "dress", "carry": "purse"},
    # Estudante de camiseta branca, calça escura e mochila.
    "ped_student": {"skin": "e2ac86", "hair": "4d2f1c", "top": "f1f3f5", "low": "2f3c58", "shoe": "d9482f", "legs": "long", "carry": "backpack"},
    # Camisa social azul-clara, gravata, calça cinza e pasta.
    "ped_office": {"skin": "5f3b28", "hair": "15110f", "top": "a9cbe8", "low": "4a4b55", "shoe": "241c19", "legs": "long", "carry": "case"},
}
SIZES = {kind: SIZE for kind in PEOPLE}
GRIP = (0.70, 0.37)  # Mão que segura o guarda-chuva, a mesma em todas as poses (Umbrella.GRIP).


def pixel_size(kind):
    return round(SIZE[0] / UNIT), round(SIZE[1] / UNIT)


def _limb(c, a, b, r0, r1, col):
    """Membro arredondado de [a] a [b], afinando de r0 para r1."""
    n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1])) * 2) + 1
    for i in range(n + 1):
        t = i / n
        x, y, r = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, r0 + (r1 - r0) * t
        for yy in range(int(y - r), int(y + r) + 1):
            for xx in range(int(x - r), int(x + r) + 1):
                if (xx + 0.5 - x) ** 2 + (yy + 0.5 - y) ** 2 <= r * r:
                    c.set(xx, yy, col)


def _reach(origin, angle, length):
    """Ponto a [length] de [origin]; ângulo 0 = para baixo, positivo = para a frente."""
    return origin[0] + math.sin(angle) * length, origin[1] + math.cos(angle) * length


def _leg(phase):
    """Ângulos da coxa e da canela na corrida."""
    a = 2 * math.pi * phase
    thigh = 0.15 + 0.85 * math.cos(a)
    # O joelho dobra enquanto a perna volta para a frente.
    knee = 0.25 + 1.35 * max(0.0, -math.sin(a)) ** 0.8
    return thigh, thigh - knee


def draw(c, kind, w, h, hexc, ramp, shade, umbrella=False):
    """Desenha a pessoa no Canvas; False se [kind] não é uma. Com [umbrella], o
    braço de perto fica erguido, com a mão em GRIP."""
    if kind not in PEOPLE:
        return False
    look = PEOPLE[kind]
    skin, hair, top, low, shoe = (ramp(hexc(look[k])) for k in ("skin", "hair", "top", "low", "shoe"))
    run = c.phase is not None
    s = h / 100.0
    bounce = -2.2 * s * abs(math.sin(2 * math.pi * c.phase + 0.5)) if run else 0.0
    lean = 0.2 if run else 0.0
    hip = (w * 0.46, h * 0.56 + bounce)
    neck = (hip[0] + math.sin(lean) * 31 * s, hip[1] - math.cos(lean) * 31 * s)
    shoulder = (neck[0] - 0.5 * s, neck[1] + 4 * s)

    def leg(phase, far):
        thigh, shin = _leg(phase) if run else ((0.08, 0.02) if far else (-0.06, -0.06))
        at = (hip[0] + (1.5 if far else -0.5) * s, hip[1])
        knee = _reach(at, thigh, 21 * s)
        foot = _reach(knee, shin, 19.5 * s)
        tone = 3 if far else 2
        cloth, bare = low[tone], skin[tone]
        _limb(c, at, knee, 5.4 * s, 4.0 * s, bare if look["legs"] == "dress" else cloth)
        _limb(c, knee, foot, 3.6 * s, 2.6 * s, cloth if look["legs"] == "long" else bare)
        if look["legs"] == "short":
            _limb(c, at, _reach(at, thigh, 17 * s), 6.0 * s, 5.6 * s, cloth)
        toe = _reach(foot, shin + math.pi / 2, 6.0 * s)
        _limb(c, (foot[0], foot[1] + 1.0 * s), (toe[0], toe[1] + 1.0 * s), 2.8 * s, 2.0 * s, shoe[tone])

    def arm(phase, far, grip=None):
        swing = 1.0 * math.cos(2 * math.pi * phase) if run else (0.12 if far else -0.05)
        tone = 3 if far else 2
        elbow = _reach(shoulder, swing, 13 * s)
        hand = _reach(elbow, swing + (1.45 if run else 0.15), 12.5 * s)
        if grip:  # Cotovelo para baixo, à frente do corpo.
            hand = grip
            swing = math.atan2(hand[0] - shoulder[0], hand[1] - shoulder[1]) - 0.75
            elbow = _reach(shoulder, swing, 12 * s)
        long_sleeve = kind == "ped_office"
        _limb(c, elbow, hand, 2.7 * s, 2.2 * s, top[tone] if long_sleeve else skin[tone])
        _limb(c, shoulder, elbow, 3.7 * s, 2.9 * s, top[tone + (0 if far else 1)] if long_sleeve else skin[tone])
        if not long_sleeve:
            _limb(c, shoulder, _reach(shoulder, swing, 6.5 * s), 4.3 * s, 4.2 * s, top[tone + (0 if far else 1)])
        _limb(c, hand, hand, 2.8 * s, 2.8 * s, skin[1 if not far else 3])
        return hand

    phase = c.phase if run else 0.0
    far_hand = arm(phase, True)
    if look.get("carry") == "case":
        x, y = far_hand
        c.rect(x - 8 * s, y + 2 * s, x + 8 * s, y + 13 * s, hexc("6b3f22"))
        c.rect(x - 8 * s, y + 2 * s, x + 8 * s, y + 4 * s, hexc("8a5531"))
        c.rect(x - 1 * s, y + 5 * s, x + 1 * s, y + 7 * s, hexc("e0b84c"))
    leg(phase + 0.5, True)
    if look.get("carry") == "backpack":
        back = (shoulder[0] - 9 * s, shoulder[1] + 2 * s)
        _limb(c, back, (back[0] - 4 * s * lean * 4, back[1] + 15 * s), 6.5 * s, 7.5 * s, hexc("2f8f6b"))
        _limb(c, (back[0] - 3 * s, back[1] + 13 * s), (back[0] - 3 * s, back[1] + 16 * s), 3.6 * s, 3.6 * s, hexc("23694f"))
    leg(phase, False)
    if look["legs"] == "dress":
        # Saia rodada, que voa para trás na corrida.
        back = 15 if run else 9
        c.poly([(hip[0] - 6.5 * s, hip[1] - 9 * s), (hip[0] + 6.5 * s, hip[1] - 9 * s), (hip[0] + 11 * s, hip[1] + 15 * s), (hip[0] - back * s, hip[1] + (13 if run else 15) * s)], low[2])
        c.poly([(hip[0] - 6.5 * s, hip[1] - 9 * s), (hip[0] - 2 * s, hip[1] - 9 * s), (hip[0] - 5 * s, hip[1] + 14 * s), (hip[0] - back * s, hip[1] + (13 if run else 15) * s)], low[3])
    # Tronco: claro na frente, sombra nas costas.
    chest = (shoulder[0], shoulder[1] + 1.5 * s)
    waist = (hip[0], hip[1] - 3 * s)
    _limb(c, chest, waist, 7.6 * s, 6.4 * s, top[3])
    _limb(c, (chest[0] + 1.6 * s, chest[1]), (waist[0] + 1.4 * s, waist[1]), 6.2 * s, 5.2 * s, top[2])
    _limb(c, (chest[0] + 3.0 * s, chest[1] - 1 * s), (waist[0] + 3.0 * s, waist[1] - 5 * s), 3.2 * s, 2.0 * s, top[1])
    if kind == "ped_fan":  # Gola e barra verdes.
        _limb(c, (neck[0] - 2 * s, neck[1] + 1 * s), (neck[0] + 4 * s, neck[1] + 1.5 * s), 1.6 * s, 1.6 * s, hexc("1f8a4c"))
        _limb(c, (hip[0] - 5 * s, hip[1] - 1 * s), (hip[0] + 6 * s, hip[1]), 1.4 * s, 1.4 * s, hexc("1f8a4c"))
    if kind == "ped_office":
        _limb(c, (neck[0] + 5 * s, neck[1] + 3 * s), (waist[0] + (10 if run else 6) * s, waist[1] - 6 * s), 1.6 * s, 2.2 * s, hexc("b3263a"))
        _limb(c, (hip[0] - 5 * s, hip[1] - 1 * s), (hip[0] + 6 * s, hip[1] - 1 * s), 1.2 * s, 1.2 * s, hexc("1c1a1c"))
    if look.get("carry") == "purse":
        c.line(neck[0] + 3 * s, neck[1] + 2 * s, hip[0] - 7 * s, hip[1] - 4 * s, hexc("5b341f"), 1)
        _limb(c, (hip[0] - 10 * s, hip[1] - 2 * s), (hip[0] - 7 * s, hip[1] - 1 * s), 4.4 * s, 4.4 * s, hexc("7a4a2c"))
    # Cabeça.
    head = (neck[0] + 2.5 * s, neck[1] - 8.5 * s)
    _limb(c, neck, head, 2.8 * s, 2.8 * s, skin[3])
    if kind == "ped_dress":  # Coque cacheado, que balança.
        _limb(c, (head[0] - 8.5 * s, head[1] - 4 * s), (head[0] - 8.5 * s, head[1] - 4 * s), 5.4 * s, 5.4 * s, hair[3])
        _limb(c, (head[0] - 9.5 * s, head[1] - 5.5 * s), (head[0] - 9.5 * s, head[1] - 5.5 * s), 2.6 * s, 2.6 * s, hair[1])
    _limb(c, head, head, 7.6 * s, 7.6 * s, hair[2])
    _limb(c, (head[0] + 1.8 * s, head[1] + 1.6 * s), (head[0] + 1.8 * s, head[1] + 1.6 * s), 6.2 * s, 6.2 * s, skin[2])
    _limb(c, (head[0] + 3.6 * s, head[1] + 0.6 * s), (head[0] + 3.6 * s, head[1] + 0.6 * s), 3.6 * s, 3.6 * s, skin[1])
    _limb(c, (head[0] - 3.5 * s, head[1] - 4.2 * s), (head[0] + 3.5 * s, head[1] - 5.4 * s), 3.2 * s, 2.6 * s, hair[2])
    _limb(c, (head[0] - 1 * s, head[1] - 6.2 * s), (head[0] + 2 * s, head[1] - 6.4 * s), 1.2 * s, 1.0 * s, hair[1])
    c.rect(head[0] + 5 * s, head[1] - 0.5 * s, head[0] + 5.6 * s, head[1] + 1.2 * s, (18, 20, 26))
    c.set(head[0] + 8.4 * s, head[1] + 2.6 * s, skin[2])
    arm(phase + 0.5, False, (w * GRIP[0], h * GRIP[1]) if umbrella else None)
    return True
