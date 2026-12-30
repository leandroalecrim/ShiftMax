"""Pórticos de chegada, um por estado (veja make_finish_gates.py).

Medidas em pixels do desenho (W x H, com o chão em H). Os pilares ficam em
x < PILLAR e no espelho dele, fora da pista; a travessa, acima de BEAM. Todo
pórtico tem a faixa quadriculada e a placa com a sigla, que dizem que é a
chegada; o resto é do lugar.
"""
import math

from scenery_pen import Pen, rgb, shade

W, H = 480, 240
PILLAR = 52  # Largura máxima do pilar.
BEAM = 116  # Fundo da travessa: daqui para baixo, só os pilares.
MID = W // 2

GLYPHS = {
    "A": "01110 10001 10001 11111 10001 10001 10001", "B": "11110 10001 10001 11110 10001 10001 11110",
    "C": "01111 10000 10000 10000 10000 10000 01111", "D": "11110 10001 10001 10001 10001 10001 11110",
    "E": "11111 10000 10000 11110 10000 10000 11111", "F": "11111 10000 10000 11110 10000 10000 10000",
    "G": "01111 10000 10000 10011 10001 10001 01111", "I": "11111 00100 00100 00100 00100 00100 11111",
    "J": "00111 00010 00010 00010 00010 10010 01100", "L": "10000 10000 10000 10000 10000 10000 11111",
    "M": "10001 11011 10101 10101 10001 10001 10001", "N": "10001 11001 10101 10101 10011 10001 10001",
    "O": "01110 10001 10001 10001 10001 10001 01110", "P": "11110 10001 10001 11110 10000 10000 10000",
    "R": "11110 10001 10001 11110 10100 10010 10001", "S": "01111 10000 10000 01110 00001 00001 11110",
    "T": "11111 00100 00100 00100 00100 00100 00100",
}


class GatePen(Pen):
    """Lápis em pixels, com o que os pórticos têm em comum."""

    def __init__(self, canvas, rng):
        super().__init__(canvas, rng)
        self.w = self.h = 1

    def mirror(self):
        """Copia a metade esquerda para a direita."""
        for row in self.c.px:
            for x in range(MID):
                row[W - 1 - x] = row[x]

    def checks(self, x0, x1, y, a="f4f4f0", b="1c1e24", size=7, rows=2):
        n = round((x1 - x0) / size)
        for r in range(rows):
            for k in range(n):
                self.box(x0 + (x1 - x0) * k / n, y + r * size, x0 + (x1 - x0) * (k + 1) / n, y + (r + 1) * size,
                         a if (k + r) % 2 else b)

    def plate(self, uf, y, back="1f7a4a", ink="f4f4f0", x=MID):
        """Placa com a sigla do estado."""
        self.box(x - 27, y, x + 27, y + 31, shade(back, -0.45))
        self.box(x - 26, y + 1, x + 26, y + 30, ink)
        self.box(x - 24, y + 3, x + 24, y + 28, back)
        for i, letter in enumerate(uf):
            for r, bits in enumerate(GLYPHS[letter].split()):
                for k, bit in enumerate(bits):
                    if bit == "1":
                        gx, gy = x - 17 + i * 19 + k * 3, y + 5 + r * 3
                        self.box(gx, gy, gx + 3, gy + 3, ink)

    def column(self, x0, x1, y0, y1, col):
        """Coluna redonda, clara do lado da luz."""
        n = x1 - x0
        for x in range(x0, x1):
            t = (x - x0) / max(1, n - 1)
            self.box(x, y0, x + 1, y1, shade(col, 0.25 if t < 0.2 else 0.08 if t < 0.5 else -0.12 if t < 0.8 else -0.32))

    def stones(self, x0, x1, y0, y1, cols, size=9, joint="5c5852"):
        self.box(x0, y0, x1, y1, joint)
        y, r = y0, 0
        while y < y1:
            x = x0 - (r % 2) * size * 0.6
            while x < x1:
                wide = self.rng.uniform(size, size * 1.7)
                a, b = max(x0, x), min(x1, x + wide - 1)
                if b - a >= 1:
                    self.block(a, y, b, min(y1, y + size - 1), self.rng.choice(cols), 0.12)
                x += wide
            y += size
            r += 1

    def roof(self, x0, x1, t0, t1, y0, y1, col="b4553a"):
        self.poly([(t0, y0), (t1, y0), (x1, y1), (x0, y1)], col)
        n = max(4, int((x1 - x0) / 5))
        for k in range(n + 1):
            t = k / n
            self.line(t0 + (t1 - t0) * t, y0, x0 + (x1 - x0) * t, y1 - 1, shade(col, -0.24 if k % 2 else 0.16))
        self.box(x0, y1 - 2, x1, y1, shade(col, -0.4))

    def planks(self, x0, x1, y0, y1, col, size=9):
        """Tábuas deitadas."""
        y = y0
        while y < y1:
            self.block(x0, y, x1, min(y1, y + size), shade(col, self.rng.uniform(-0.1, 0.08)), 0.0)
            self.box(x0, min(y1, y + size) - 1, x1, min(y1, y + size), shade(col, -0.4))
            y += size

    def flags(self, x0, y0, x1, y1, sag, cols, step=12, size=8, cut=True):
        """Varal de bandeirinhas, com a barriga no meio."""
        n = int(abs(x1 - x0) / step)
        last = None
        for k in range(n + 1):
            t = k / n
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + sag * 4 * t * (1 - t)
            if last:
                self.line(*last, x, y, "3a3430")
            last = (x, y)
            if k == n:
                break
            col = cols[k % len(cols)]
            self.box(x + 2, y + 1, x + 2 + size, y + 1 + size, col)
            if cut:
                self.poly([(x + 2 + size / 2, y + size * 0.6), (x + 3 + size, y + size + 2), (x + 1, y + size + 2)], col)
                for d in range(int(size * 0.4)):
                    for px in range(int(x + 2 + size / 2 - d), int(x + 3 + size / 2 + d)):
                        yy = int(y + size * 0.6 + d + 2)
                        if 0 <= px < W and 0 <= yy < H:
                            self.c.px[yy][px] = None

    def star(self, x, y, r, col, points=8, inner=0.45):
        pts = []
        for k in range(points * 2):
            a, d = math.pi * k / points - math.pi / 2, r if k % 2 == 0 else r * inner
            pts.append((x + math.cos(a) * d, y + math.sin(a) * d))
        self.poly(pts, col)

    def arc(self, x, y, rx, ry, col, width=3, a0=math.pi, a1=math.tau):
        n = int(max(rx, ry) * abs(a1 - a0))
        for k in range(n + 1):
            a = a0 + (a1 - a0) * k / n
            px, py = x + math.cos(a) * rx, y + math.sin(a) * ry
            self.box(int(px - width / 2), int(py - width / 2), int(px + width / 2), int(py + width / 2), col)

    def window(self, x0, y0, x1, y1, frame="f4f1ea", glass="2f5a78", arch=True):
        if arch:
            self.ball((x0 + x1) / 2, y0, (x1 - x0) / 2, frame)
        self.box(x0, y0, x1, y1, frame)
        self.box(x0 + 2, y0, x1 - 2, y1 - 2, glass)
        self.box((x0 + x1) // 2, y0, (x0 + x1) // 2 + 1, y1 - 2, frame)


# --- Campanha -------------------------------------------------------------


def ba(p):
    """Sobrados coloridos, com tambores e fitas na travessa."""
    p.box(2, 74, 50, H, "e9b440")
    p.box(42, 74, 50, H, "c8922c")
    p.roof(0, 52, 8, 44, 58, 76)
    for y in (96, 150):
        p.window(8, y, 21, y + 26, glass="2f6a5a")
        p.window(27, y, 40, y + 26, glass="2f6a5a")
        p.box(4, y + 26, 46, y + 29, "f4f1ea")
    p.box(4, 128, 46, 132, "f4f1ea")
    p.window(15, 202, 35, H, glass="5a3420")
    p.box(50, 84, MID, 102, "2f86c0")
    p.box(50, 84, MID, 86, "f4f1ea")
    p.box(50, 82, MID, 84, "1c5a88")
    ribbon = ["e8382e", "ffc83c", "2f8ad0", "3aa850", "f4f4f4", "e85aa0", "f2883c"]
    p.mirror()
    p.box(430, 77, 438, H, "c86478")
    for x in range(436, 478):
        for y in range(76, H):
            if p.c.get(x, y) == rgb("e9b440"):
                p.c.set(x, y, rgb("e07c90"))
    p.checks(50, 430, 102)
    for k in range(76):
        x = 52 + k * 5
        if abs(x - MID) > 30:
            p.box(x, 88, x + 3, 88 + p.rng.randint(6, 12), ribbon[k % 7])
    for x in (104, 146, 334, 376):  # tambores
        p.box(x - 15, 54, x + 15, 82, "2c8a48")
        p.box(x - 15, 62, x + 15, 68, "f6c832")
        p.box(x - 15, 68, x + 15, 74, "d8302c")
        p.box(x + 9, 56, x + 15, 82, "1c1e24")
        p.oval(x, 54, 15, 5, "f0e6d0", True)
        for s in (-12, 0, 12):
            p.line(x + s, 58, x + s + 3, 80, "f4f1ea")
    p.plate("BA", 60, "2f6fb8")


def pe(p):
    """Carrancas do São Francisco nos pilares e sombrinha de frevo no alto."""
    p.column(12, 42, 150, H, "8a5a34")
    p.box(8, 226, 46, H, "6a4226")
    p.box(6, 78, 46, 156, "b83228")  # cara
    p.box(38, 78, 46, 156, "8a2420")
    for x in range(4, 48, 6):  # juba
        p.poly([(x, 84), (x + 3, 62 + (x % 4) * 3), (x + 6, 84)], "241a16")
    for x in (17, 35):
        p.ball(x, 100, 7, "f4f1ea")
        p.ball(x, 101, 3, "181a20")
        p.line(x - 8, 88 if x > 25 else 92, x + 8, 92 if x > 25 else 88, "241a16", 3)
    p.poly([(26, 100), (34, 122), (18, 122)], "8a2420")
    p.box(9, 128, 43, 148, "241014")
    for k in range(5):
        p.box(11 + k * 6, 128, 15 + k * 6, 135, "f8f4e8")
        p.box(11 + k * 6, 141, 15 + k * 6, 148, "f8f4e8")
    p.box(46, 84, MID, 102, "f6c832")
    for k in range(17):
        p.poly([(48 + k * 12, 84), (60 + k * 12, 84), (54 + k * 12, 101)], ("e8382e", "2f8ad0", "3aa850")[k % 3])
    p.mirror()
    p.checks(46, 434, 102)
    cols = ("e8382e", "f6c832", "2f8ad0", "3aa850")
    for cx, r in ((MID, 58), (128, 32), (352, 32)):
        base = 62 if cx == MID else 78
        for y in range(int(base - r * 0.9), base):  # gomos
            half = r * math.sqrt(max(0.0, 1 - ((base - y) / (r * 0.92)) ** 2))
            for k in range(8):
                a, b = (math.sin(math.pi * (j / 8 - 0.5)) for j in (k, k + 1))
                p.box(round(cx + half * a), y, round(cx + half * b), y + 1, shade(cols[k % 4], 0.12 if k < 3 else -0.1 if k > 5 else 0))
        for k in range(8):
            x = cx - r + r * 2 * (k + 0.5) / 8
            p.ball(x, base, r / 8, cols[k % 4])
        p.box(cx - 1, base, cx + 2, 88, "f4f1ea")
    p.plate("PE", 68, "2f5aa8")


def ce(p):
    """Mandacarus floridos, travessa de couro e chapéu de vaqueiro."""
    p.column(17, 37, 72, H, "3f8a4c")
    p.ball(27, 72, 10, "3f8a4c")
    p.column(2, 12, 112, 160, "3f8a4c")
    p.ball(7, 112, 5, "3f8a4c")
    p.box(4, 154, 20, 163, "357a42")
    p.column(42, 51, 134, 178, "3f8a4c")
    p.ball(46.5, 134, 4.5, "3f8a4c")
    p.box(34, 172, 48, 180, "2f6a3a")
    for y in range(76, 236, 7):
        for x in (20, 27, 34):
            p.box(x, y, x + 1, y + 3, "e8e4b0")
    for x, y in ((27, 62), (7, 107), (46, 129)):
        p.star(x, y, 9 if x == 27 else 6, "f4f1ea", 6)
        p.ball(x, y, 2.5, "f0b0c0")
    p.oval(27, 236, 25, 5, "c89a5c", True)
    p.box(37, 80, MID, 102, "8a5228")
    p.box(37, 80, MID, 83, "b07840")
    for x in range(44, MID, 9):  # costura e tachas
        p.box(x, 85, x + 5, 86, "e8c888")
    for x in range(58, MID, 26):
        p.star(x, 94, 6, "e8c04a", 8, 0.6)
    p.mirror()
    p.checks(37, 443, 102)
    p.oval(MID, 66, 78, 12, "6a3c1c")
    p.oval(MID, 62, 74, 9, "a8683a")
    p.oval(MID, 38, 42, 28, "a8683a")
    p.box(MID - 42, 40, MID + 42, 58, "a8683a")
    p.box(MID - 42, 52, MID + 42, 57, "5a3018")
    for k in range(7):
        p.star(MID - 36 + k * 12, 45, 5, "f0d890", 6)
    p.plate("CE", 72, "2f86b4")


def ma(p):
    """Azulejos azuis e o boi de fitas do bumba meu boi."""
    def tile(x, y, s):
        p.box(x, y, x + s, y + s, "f2efe6")
        p.box(x, y, x + s, y + 1, "a8b4c8")
        p.box(x, y, x + 1, y + s, "a8b4c8")
        p.poly([(x + s / 2, y + 2), (x + s - 1, y + s / 2), (x + s / 2, y + s - 1), (x + 2, y + s / 2)], "2f6fb8")
        p.box(x + s // 2 - 1, y + s // 2 - 1, x + s // 2 + 2, y + s // 2 + 2, "f0c040")
    for y in range(78, 226, 12):
        for x in range(4, 48, 11):
            tile(x, y, 11)
        p.box(4, y + 11, 48, y + 12, "a8b4c8")
    p.block(0, 68, 52, 78, "e8e0cc", 0.1)
    p.block(0, 222, 52, H, "b8ac94", 0.1)
    for x in range(48, MID, 11):
        tile(x, 80, 11)
        tile(x, 91, 11)
    p.mirror()
    p.checks(48, 432, 102)
    cols = ("e8382e", "f6c832", "3aa850", "f4f4f4", "e85aa0", "2f8ad0")
    p.oval(MID, 38, 74, 26, "241a2a")  # boi bordado
    for k in range(60):
        a, d = p.rng.uniform(0, math.tau), math.sqrt(p.rng.random()) * 0.85
        p.star(MID + math.cos(a) * d * 70, 38 + math.sin(a) * d * 23, 3, cols[k % 6], 4)
    for k in range(38):
        p.box(MID - 74 + k * 4, 52, MID - 71 + k * 4, 78, cols[k % 6])
    p.oval(MID - 80, 40, 17, 16, "241a2a")
    p.box(MID - 97, 42, MID - 84, 52, "4a3a50")
    p.ball(MID - 84, 37, 2.5, "f4f4f4")
    p.arc(MID - 80, 24, 17, 15, "f0e6d0", 4, 0, math.pi)
    p.star(MID - 72, 40, 5, "f6c832", 5)
    p.plate("MA", 70, "b8322c")


def to(p):
    """Feixes e mandalas de capim dourado."""
    for k in range(24):
        x = 4 + k * 2
        p.line(x, H - 1, 26 + (x - 26) * 0.55, 150, shade("e0a828", p.rng.uniform(-0.3, 0.3)), 2)
        p.line(26 + (x - 26) * 0.55, 150, 26 + (x - 26) * 1.0, 76 + p.rng.randint(0, 12), shade("e8b438", p.rng.uniform(-0.3, 0.35)), 2)
    p.box(12, 144, 41, 157, "a8641c")
    p.box(12, 149, 41, 152, "f6dc84")
    p.box(8, 196, 45, 203, "a8641c")
    for y in range(82, 103, 7):  # trança
        for k, x in enumerate(range(40, MID, 8)):
            p.poly([(x, y + 6), (x + 5, y), (x + 9, y), (x + 4, y + 6)], ("f0c040", "c88a24")[(k + y) % 2])
    p.mirror()
    p.checks(40, 440, 102, "f6e8b0", "5a3414")
    for x, r in ((MID, 40), (118, 27), (362, 27), (66, 16), (414, 16)):
        y = 82 - r if x != MID else 42
        p.ball(x, y, r, "e0a828")
        for j, rr in enumerate(range(r - 3, 3, -5)):
            p.ring(x, y, rr, ("a8641c", "f8e08c")[j % 2], 2)
        for k in range(12):
            a = math.tau * k / 12
            p.line(x + math.cos(a) * r * 0.35, y + math.sin(a) * r * 0.35, x + math.cos(a) * r * 0.9, y + math.sin(a) * r * 0.9, "8a5016")
        p.ball(x, y, r * 0.2, "f8e08c")
    p.plate("TO", 70, "a8501c")


def marajoara(p, x0, x1, y0, y1, light="efe0c0", dark="a83a24"):
    """Faixa de gregas marajoaras."""
    p.box(x0, y0, x1, y1, light)
    h = y1 - y0
    p.box(x0, y0, x1, y0 + 2, dark)
    p.box(x0, y1 - 2, x1, y1, dark)
    for k, x in enumerate(range(int(x0) + 3, int(x1) - 12, 18)):
        a, b, u = y0 + 4, y1 - 4, 2
        p.box(x, a, x + 13, a + u, dark)
        p.box(x + 11, a, x + 13, b, dark)
        p.box(x + 4, b - u, x + 13, b, dark)
        p.box(x + 4, a + h * 0.3, x + 6, b, dark)
        p.box(x, a, x + 2, b, "2c1a16")


def pa(p):
    """Vasos marajoaras empilhados e travessa de gregas, com açaí."""
    for base, tall in ((H, 86), (156, 76)):
        for k in range(tall):
            t = k / tall
            half = 14 + 11 * math.sin(math.pi * min(1, t * 1.12)) if t < 0.86 else 15 + 5 * (t - 0.86) / 0.14
            y = base - k
            band = int(t * 9)
            col = "efe0c0" if band % 3 else "a83a24"
            p.box(26 - half, y - 1, 26 + half, y, col)
            p.box(26 + half * 0.55, y - 1, 26 + half, y, shade(col, -0.22))
        for k in range(4):
            y = base - tall * 0.52
            x = 7 + k * 10
            p.box(x, y - 9, x + 7, y - 7, "2c1a16")
            p.box(x + 5, y - 9, x + 7, y + 3, "2c1a16")
            p.box(x, y + 1, x + 7, y + 3, "a83a24")
        p.oval(26, base - tall, 20, 3, "2c1a16", True)
    marajoara(p, 40, MID, 78, 102)
    p.mirror()
    p.checks(40, 440, 102, "f4f1ea", "2c1a16")
    for cx in (110, 370):  # paneiros de açaí
        p.poly([(cx - 34, 50), (cx + 34, 50), (cx + 24, 79), (cx - 24, 79)], "c89a5c")
        for k in range(-3, 4):
            p.line(cx + k * 10, 51, cx + k * 7, 78, "8a6030", 2)
        p.box(cx - 31, 62, cx + 31, 64, "8a6030")
        for _ in range(90):
            a, d = p.rng.uniform(math.pi, math.tau), math.sqrt(p.rng.random())
            p.ball(cx + math.cos(a) * d * 31, 51 + math.sin(a) * d * 18, 3.4, p.rng.choice(("3a2050", "4a2a66", "2c1840")))
    for s in (-1, 1):  # folhas do açaizeiro
        for a in (0.15, 0.5, 0.9):
            p.frond(MID, 60, 74, -a if s > 0 else -math.pi + a, "3a9a4c", 0.5)
    p.plate("PA", 62, "a83a24")


def am(p):
    """Maloca de palha, com araras e vitórias-régias."""
    p.column(16, 36, 84, H, "7a5230")
    for y in range(110, 236, 24):
        p.box(14, y, 38, y + 4, "c8a060")
    p.oval(26, 235, 26, 5, "3aa858", True)  # vitória-régia
    p.box(4, 231, 48, 233, "8ad890")
    p.ball(26, 226, 6, "f0b0d0")
    p.box(36, 84, MID, 102, "8a5a34")
    marajoara(p, 38, MID, 84, 103, "f0ece0", "2c1a16")
    for row in range(9):  # palha
        y0 = 22 + row * 7
        half = 92 + row * 17
        for x in range(MID - half, MID, 3):
            p.box(x, y0, x + 3, y0 + 9 + p.rng.randint(0, 4), shade("c8a050", p.rng.uniform(-0.28, 0.22) - (0.12 if row % 2 else 0)))
    p.mirror()
    p.block(MID - 98, 16, MID + 98, 24, "7a5230", 0.0)
    p.checks(38, 442, 102)
    for x, s, body, wing in ((118, 1, "e0384a", "2f6ad0"), (362, -1, "2f6ad0", "f6c832")):  # araras
        p.line(x - s * 6, 46, x - s * 22, 84, body, 5)
        p.line(x - s * 8, 46, x - s * 27, 78, wing, 3)
        p.oval(x, 32, 11, 19, body)
        p.poly([(x - s * 2, 22), (x - s * 13, 48), (x + s * 3, 44)], wing)
        p.ball(x + s * 5, 12, 8, body)
        p.ball(x + s * 8, 12, 4, "f4f1ea")
        p.ball(x + s * 8, 11, 1.5, "181a20")
        p.poly([(x + s * 11, 8), (x + s * 19, 13), (x + s * 12, 19)], "2c2a2e")
    p.plate("AM", 66, "1f7a4a")


def mt(p):
    """Silos de grãos, esteira e soja."""
    p.column(3, 49, 92, H, "b8c0c8")
    for y in range(98, H, 9):
        p.box(3, y, 49, y + 1, "7c868e")
        p.box(3, y + 1, 49, y + 2, "e0e6ea")
    p.poly([(26, 62), (51, 93), (1, 93)], "98a2aa")
    p.poly([(26, 62), (51, 93), (30, 93)], "74808a")
    p.box(21, 56, 31, 65, "d8a030")
    for y in range(100, H, 6):  # escada
        p.box(35, y, 41, y + 1, "4a525a")
    p.box(35, 94, 36, H, "4a525a")
    p.box(41, 94, 42, H, "4a525a")
    p.box(26, 76, MID, 102, "d8a030")  # esteira em treliça
    p.box(26, 81, MID, 97, "3a4248")
    for x in range(30, MID, 16):
        p.line(x, 81, x + 8, 96, "f0c860", 2)
        p.line(x + 8, 96, x + 16, 81, "f0c860", 2)
    p.mirror()
    p.checks(46, 434, 102)
    for cx in (92, 160, 320, 388):  # montes de soja
        for _ in range(130):
            a = p.rng.uniform(-1, 1)
            top = 22 * (1 - abs(a)) ** 0.8
            p.ball(cx + a * 32, 76 - p.rng.random() * top, 2.4, p.rng.choice(("e8cc78", "d8b858", "f0dc98")))
    for s in (-1, 1):  # ramos
        for k in range(3):
            p.leaf(MID + s * 6, 60, 46 - k * 9, -math.pi / 2 + s * (0.45 + k * 0.42), "4a9a3c", 0.24)
    for k in (-1, 0, 1):
        p.oval(MID + k * 15, 32 + abs(k) * 8, 6, 17, "b8a040")
        for j in range(3):
            p.ball(MID + k * 15, 22 + j * 10 + abs(k) * 8, 4.5, "d8c060")
    p.plate("MT", 66, "1f7a4a")


def ms(p):
    """Mourões de curral com tuiuiús e um berrante."""
    p.column(6, 22, 78, H, "8a6440")
    p.column(30, 46, 78, H, "7a5636")
    for y in (118, 158, 198):
        p.block(0, y, 52, y + 10, "a47a50", 0.06)
        for x in (14, 38):
            p.ball(x, y + 5, 2, "3a3430")
    p.block(0, 74, MID, 100, "8a6440", 0.0)
    for y in (80, 87, 94):
        for _ in range(9):
            x = p.rng.randint(4, 200)
            p.box(x, y, x + p.rng.randint(12, 34), y + 1, "6a4a2c")
    p.mirror()
    p.checks(46, 434, 101)
    for x, s in ((40, 1), (440, -1)):  # tuiuiús
        p.line(x - 3, 58, x - 3, 75, "24262c", 2)
        p.line(x + 3, 58, x + 3, 75, "24262c", 2)
        p.oval(x, 48, 19, 11, "f4f4f0")
        p.poly([(x - s * 8, 44), (x - s * 26, 58), (x - s * 4, 57)], "d8d8d4")
        p.line(x + s * 13, 44, x + s * 17, 24, "24262c", 6)
        p.box(x + s * 14 - 4, 38, x + s * 14 + 4, 43, "d8302c")
        p.ball(x + s * 18, 21, 6, "24262c")
        p.poly([(x + s * 22, 17), (x + s * 44, 25), (x + s * 21, 25)], "24262c")
    for k in range(150):  # berrante
        t = k / 149
        x, y = MID - 88 + 176 * t, 46 + 22 * math.sin(t * math.pi) - t * 18
        r = 3 + 15 * t ** 1.5
        col = "f0e6d0" if t < 0.3 else "b89060" if t < 0.7 else "4a3426"
        p.ball(x, y, r, col)
    p.oval(MID + 90, 27, 7, 18, "1c1410", True)
    for t in (0.3, 0.7):
        x, y = MID - 88 + 176 * t, 46 + 22 * math.sin(t * math.pi) - t * 18
        p.box(x - 2, y - 12, x + 2, y + 12, "d8b04a")
    p.plate("MS", 70, "2f6fb8")


def go(p):
    """Lanças das cavalhadas, estandartes e máscaras de boi."""
    p.column(20, 32, 40, H, "f4f1ea")
    for y in range(44, H, 16):
        p.poly([(20, y + 8), (32, y), (32, y + 8), (20, y + 16)], "d8302c")
    p.poly([(26, 14), (34, 40), (18, 40)], "d0d6dc")
    p.block(12, 226, 40, H, "a89880", 0.15)
    p.poly([(2, 122), (50, 122), (50, 186), (26, 206), (2, 186)], "f0c040")  # estandarte
    p.poly([(5, 125), (47, 125), (47, 184), (26, 201), (5, 184)], "d8302c")
    p.star(26, 156, 17, "f0c040", 8, 0.4)
    p.box(32, 82, MID, 102, "2f5ab8")
    p.box(32, 82, MID, 85, "f0c040")
    for x in range(44, MID, 24):
        p.star(x, 93, 6, "f4f1ea", 4, 0.35)
    p.mirror()
    for y in range(120, 208):  # do lado direito, os cavaleiros de azul
        for x in range(428, 480):
            if p.c.get(x, y) == rgb("d8302c"):
                p.c.set(x, y, rgb("2f5ab8"))
    p.checks(32, 448, 102)
    cols = ("e8382e", "f6c832", "2f8ad0", "e85aa0", "f4f1ea")
    for cx in (124, MID, 356):  # máscaras de boi, com flores
        r = 24 if cx == MID else 20
        y = 60 if cx != MID else 42
        for s in (-1, 1):
            p.line(cx + s * r * 0.7, y - r * 0.5, cx + s * r * 1.35, y - r * 1.15, "f0e6d0", 5)
            p.poly([(cx + s * r * 0.8, y - 5), (cx + s * r * 1.6, y - 1), (cx + s * r * 0.8, y + 6)], "e8a0a0")
        p.oval(cx, y, r, r * 1.15, "f0c040" if cx == MID else "f4f1ea")
        for s in (-1, 1):
            p.ball(cx + s * r * 0.42, y - 3, r * 0.2, "181a20")
        p.oval(cx, y + r * 0.62, r * 0.6, r * 0.36, "e07a7a")
        for k in range(7):
            p.star(cx - r * 0.9 + k * r * 0.3, y - r * (0.75 + 0.3 * math.sin(math.pi * k / 6)), 6, cols[k % 5], 6, 0.5)
    p.plate("GO", 70, "1f7a4a")


def mg(p):
    """Igreja barroca: torres brancas com pedra-sabão."""
    p.box(6, 70, 46, H, "f4efe2")
    p.box(38, 70, 46, H, "d4ccb8")
    for x in (3, 42):
        p.block(x, 70, x + 7, H, "c08a50", 0.3)
    p.block(0, 64, 52, 72, "c08a50", 0.1)
    p.oval(26, 62, 21, 22, "8a8478")
    p.box(4, 63, 48, 65, "6a645a")
    p.box(24, 18, 28, 42, "c08a50")
    p.ball(26, 20, 5, "f0c040")
    p.window(17, 90, 35, 118, "c08a50", "3a3430")
    p.ball(26, 104, 6, "b8862c")  # sino
    p.box(3, 128, 49, 134, "c08a50")
    p.window(18, 150, 34, 182, "c08a50", "2f6a88")
    p.box(3, 194, 49, 200, "c08a50")
    p.window(15, 214, 37, H, "c08a50", "2a5a44")
    p.box(46, 78, MID, 102, "f4efe2")
    p.box(46, 78, MID, 82, "c08a50")
    p.box(46, 98, MID, 102, "c08a50")
    for x in range(66, MID, 22):  # volutas
        p.arc(x, 91, 6, 5, "c08a50", 2, 0, math.tau * 0.75)
    p.mirror()
    p.checks(46, 434, 102)
    for k in range(120):  # frontão curvo
        t = abs(k - 60) / 60
        top = 14 + 62 * t ** 1.6 + 5 * math.sin(t * 9)
        p.box(MID - 120 + k * 2, top, MID - 118 + k * 2, 79, "f4efe2")
        p.box(MID - 120 + k * 2, top - 5, MID - 118 + k * 2, top, "c08a50")
    p.ball(MID, 40, 16, "c08a50")
    p.ball(MID, 40, 12, "2f6a88")
    for k in range(6):
        a = math.pi * k / 6
        p.line(MID - math.cos(a) * 11, 40 - math.sin(a) * 11, MID + math.cos(a) * 11, 40 + math.sin(a) * 11, "c8d8e0")
    for s in (-1, 1):
        p.arc(MID + s * 50, 66, 11, 9, "a89a80", 3, 0, math.tau * 0.8)
    p.plate("MG", 64, "a83a2c")


def rj(p):
    """Calçadão de ondas, morros e bondinho."""
    def waves(x0, x1, y0, y1, period=24, amp=5, step=12):
        for x in range(x0, x1):
            for y in range(y0, y1):
                v = (y + math.sin(x * math.tau / period) * amp) // (step / 2)
                p.c.set(x, y, rgb("f4f4f0" if int(v) % 2 else "24262c"))
    waves(5, 47, 80, H, 42, 6, 20)
    p.box(47, 80, 50, H, "8a8a88")
    p.block(1, 72, 52, 82, "e8e4d8", 0.1)
    p.block(1, 228, 52, H, "e8e4d8", 0.1)
    waves(50, MID, 84, 102, 38, 3, 12)
    p.box(50, 81, MID, 84, "e8e4d8")
    p.mirror()
    p.checks(50, 430, 102, "f6d13c", "1c5a88")
    p.rocks(84, 196, 34, 81, "5a7a5c", 34, 14)
    p.rocks(290, 392, 46, 81, "5a7a5c", 26, 14)
    p.rocks(168, 312, 2, 81, "6a7a78", 62, 16)
    p.canopy(196, 77, 80, 5, "2f7a44", 50)
    p.canopy(320, 77, 74, 5, "2f7a44", 50)
    p.line(140, 34, MID, 4, "24262c")
    p.line(MID, 4, 340, 47, "24262c")
    p.block(174, 24, 200, 37, "e8b030", 0.2)
    p.box(177, 27, 195, 33, "bfe0f0")
    p.line(187, 19, 187, 24, "24262c")
    p.plate("RJ", 62, "2f6fb8")


def sp(p):
    """Torres de vidro e ponte estaiada."""
    for x0, x1, top, col in ((2, 24, 88, "4a6a88"), (22, 50, 56, "37506c")):
        p.box(x0, top, x1, H, col)
        p.box(x1 - 5, top, x1, H, shade(col, -0.3))
        p.box(x0, top, x1, top + 3, "c8d0d8")
        for y in range(top + 7, H - 6, 8):
            for x in range(x0 + 2, x1 - 6, 5):
                p.box(x, y, x + 3, y + 5, "ffe49a" if p.rng.random() < 0.38 else "8ab4d0")
    p.line(36, 26, 36, 56, "c8d0d8", 2)
    p.ball(36, 26, 3, "e8382e")
    p.box(50, 88, MID, 102, "9aa2aa")
    p.box(50, 88, MID, 91, "d4dade")
    p.box(50, 98, MID, 102, "6a727a")
    p.mirror()
    p.checks(50, 430, 102, "f6c832", "1c1e24")
    for k in range(9):  # estais do X
        t = (k + 1) / 9
        p.line(MID - 22, 6 + k * 4, MID - 26 - t * 160, 88, "f6c832")
        p.line(MID + 22, 6 + k * 4, MID + 26 + t * 160, 88, "f6c832")
    for s in (-1, 1):
        p.line(MID - s * 36, 88, MID + s * 22, 2, "aeb4b8", 8)
        p.line(MID - s * 33, 88, MID + s * 25, 2, "7c8488", 3)
    p.plate("SP", 60, "24262c")


def araucaria(p, x, foot, top, size):
    """Pinheiro-do-paraná: tronco reto e copa em taça, de galhos virados para cima."""
    p.column(int(x - 4), int(x + 4), int(top), foot, "7a5a42")
    for k, y in enumerate((top + 38, top + 25, top + 12, top)):
        r = size * (0.62 + k * 0.12)
        for s in (-1, 1):
            p.line(x, y + 7, x + s * r * 0.7, y + 1, "4a3a2c", 3)
            p.oval(x + s * r * 0.72, y - 1, r * 0.28, 5, "2f7a48")
            p.oval(x + s * r * 0.36, y + 2, r * 0.24, 4, "276a3e")
    p.oval(x, top - 2, size * 0.5, 5, "3a8a52")


def pr(p):
    """Araucárias e estufa de vidro."""
    araucaria(p, 26, H, 34, 25)
    p.block(8, 226, 44, H, "8e8a84", 0.15)
    p.box(14, 84, MID, 102, "2a5a44")
    p.box(14, 84, MID, 87, "4a8a68")
    for x in range(44, MID, 20):  # pinhões
        p.poly([(x - 4, 90), (x + 4, 90), (x, 100)], "b0542c")
        p.box(x - 4, 89, x + 4, 91, "e8c890")
    p.mirror()
    p.checks(32, 448, 102)
    for cx, r in ((MID, 54), (MID - 82, 31), (MID + 82, 31)):  # estufa
        for y in range(int(82 - r * 1.3), 84):
            t = (84 - y) / (r * 1.3)
            if t <= 1:
                half = r * math.sqrt(max(0, 1 - t ** 2.4))
                p.box(cx - half, y, cx + half, y + 1, "cfe6e4" if t > 0.5 else "b4d6d2")
                p.box(cx + half * 0.5, y, cx + half, y + 1, "94bcb8")
                p.box(cx - half - 1, y, cx - half + 2, y + 1, "f4f8f6")
                p.box(cx + half - 2, y, cx + half + 1, y + 1, "f4f8f6")
                if y % 9 == 0:
                    p.box(cx - half, y, cx + half, y + 1, "f4f8f6")
                for f in (-0.6, -0.2, 0.2, 0.6):
                    p.box(cx + half * f, y, cx + half * f + 1, y + 1, "f4f8f6")
        p.box(cx - 1, 76 - r * 1.3, cx + 2, 84 - r * 1.3, "f4f8f6")
    p.plate("PR", 66, "1f7a4a")


def sc(p):
    """Ponte pênsil de ferro, com correntes entre as torres."""
    for x in (6, 36):
        p.block(x, 24, x + 10, H, "8e9aa4", 0.3)
    for y in range(34, 226, 24):
        p.line(14, y, 38, y + 22, "7a8690", 3)
        p.line(38, y, 14, y + 22, "6a7680", 3)
        p.box(12, y - 2, 40, y + 1, "a8b2ba")
    p.block(2, 16, 50, 26, "a8b2ba", 0.1)
    p.block(0, 224, 52, H, "8a8478", 0.12)
    p.ball(11, 12, 4, "e8382e")
    p.ball(41, 12, 4, "e8382e")
    p.box(46, 82, MID, 102, "7a8690")
    p.box(46, 86, MID, 98, "2c3238")
    for x in range(48, MID, 14):
        p.line(x, 86, x + 7, 97, "a8b2ba", 2)
        p.line(x + 7, 97, x + 14, 86, "a8b2ba", 2)
    for x in range(46, MID):
        t = (x - 46) / (MID - 46)
        y = 24 + 40 * (1 - (1 - t) ** 2)
        p.box(x, y, x + 1, y + 5, "a8b2ba")
        if x % 13 == 0:
            p.box(x - 2, y - 1, x + 3, y + 6, "5c666e")
            p.box(x, y + 5, x + 1, 82, "8e9aa4")
    p.mirror()
    p.checks(46, 434, 102)
    p.plate("SC", 66, "b8322c")


def rs(p):
    """Barris de vinho, parreira e cuia de chimarrão."""
    for top in (180, 122, 64):
        for y in range(top, top + 58):
            half = 19 + 6 * math.sin(math.pi * (y - top) / 58)
            for k in range(6):
                a, b = 26 - half + half * k / 3, 26 - half + half * (k + 1) / 3
                p.box(a, y, b, y + 1, shade("a0643a", (0.18, 0.08, 0.0, -0.08, -0.2, -0.34)[k]))
                p.box(b - 1, y, b, y + 1, "6a3e22")
            if y - top in (5, 6, 7, 17, 18, 40, 41, 51, 52, 53):
                p.box(26 - half, y, 26 + half, y + 1, "4a5058")
        p.box(8, top, 44, top + 2, "6a3e22")
        p.ball(26, top + 29, 3, "3a2416")
    p.block(46, 86, MID, 102, "7a5636", 0.0)
    p.mirror()
    p.canopy(MID, 82, 202, 8, "4a8a3c", 330)
    p.checks(46, 434, 102)
    for x in (72, 104, 150, 180, 300, 330, 376, 408):  # uvas
        for r in range(4):
            for k in range(4 - r):
                p.ball(x - (3 - r) * 3 + k * 6, 80 + r * 5, 3.4, "6a2c7a")
    p.oval(MID, 40, 32, 30, "8a4a26")  # cuia
    p.box(MID - 23, 10, MID + 23, 22, "8a4a26")
    p.oval(MID, 11, 25, 6, "d0d6dc", True)
    p.oval(MID, 10, 21, 5, "5aa03c", True)
    p.line(MID + 6, 12, MID + 34, 0, "e0e4e8", 4)
    p.oval(MID - 13, 34, 5, 13, "b87448", True)
    p.plate("RS", 60, "1f7a4a")


# --- Estados dos desafios --------------------------------------------------


def rn(p):
    """Cajueiro gigante carregado de cajus."""
    for x0, x1, lean in ((8, 26, 6), (22, 44, -4)):
        for y in range(70, H):
            t = (H - y) / 170
            x = lean * t + math.sin(y * 0.05) * 3
            p.box(x0 + x, y, x1 + x, y + 1, "7a5c44")
            p.box(x0 + x, y, x0 + x + 4, y + 1, "9a7a5c")
            p.box(x1 + x - 5, y, x1 + x, y + 1, "54402e")
    p.oval(26, 235, 25, 6, "e8d4a0", True)
    p.mirror()
    for x in range(20, 460):
        y = 88 + math.sin(x * 0.045) * 4
        p.box(x, y, x + 1, y + 14, "7a5c44")
        p.box(x, y, x + 1, y + 3, "9a7a5c")
    p.canopy(MID, 54, 224, 30, "3f8a44", 620)
    p.canopy(MID, 36, 130, 28, "4a9a4c", 260)
    p.checks(46, 434, 102)
    for k, x in enumerate((60, 96, 132, 168, 204, 276, 312, 348, 384, 420)):
        y = 66 + (k * 7) % 16
        p.oval(x, y, 7, 9, ("e8482c", "f0b030")[k % 2])
        p.oval(x + 1, y + 11, 4, 4, "6a5a4c")
        p.line(x, y - 14, x, y - 8, "54402e", 2)
    p.plate("RN", 66, "2f86b4")


def pi(p):
    """Arco de pedra vermelha com pinturas rupestres."""
    p.rocks(0, 53, 62, H, "c0683c", 12, 17)
    p.rocks(30, 450, 40, 103, "c87444", 30, 15)
    p.mirror()
    p.checks(50, 430, 102)
    ink = "7a1c14"
    for x, y in ((70, 78), (138, 72), (322, 72), (392, 78)):  # veados
        p.oval(x, y, 13, 6, ink, True)
        for d in (-9, -4, 5, 9):
            p.line(x + d, y + 4, x + d - 1, y + 16, ink, 2)
        p.line(x + 11, y - 2, x + 17, y - 11, ink, 3)
        p.box(x + 15, y - 14, x + 23, y - 9, ink)
        p.line(x + 17, y - 14, x + 13, y - 23, ink)
        p.line(x + 19, y - 14, x + 22, y - 23, ink)
    for x in (104, 174, 186, 294, 358):  # gente
        p.line(x, 66, x, 80, ink, 3)
        p.ball(x, 62, 3, ink)
        p.line(x, 70, x - 7, 63, ink, 2)
        p.line(x, 70, x + 7, 63, ink, 2)
        p.line(x, 80, x - 5, 92, ink, 2)
        p.line(x, 80, x + 5, 92, ink, 2)
    for side in (26, 454):
        for y in (110, 140, 170):
            p.ring(side, y, 8, "f0dcb0", 2)
            p.line(side - 12, y + 15, side + 12, y + 15, ink, 2)
    p.plate("PI", 62, "8a3a1c")


def pb(p):
    """São João: bambus, bandeirinhas e balões."""
    for x in (10, 22, 34):
        p.column(x, x + 9, 62, H, "c8b04a")
        for y in range(70 + x % 7, H, 26):
            p.box(x - 1, y, x + 10, y + 3, "8a7428")
    for y in (92, 160, 214):
        p.box(8, y, 46, y + 6, "a8743c")
        p.box(8, y + 2, 46, y + 3, "6a4420")
    p.column(8, 45, 80, 88, "c8b04a")
    p.box(45, 80, MID, 88, "c8b04a")
    p.box(45, 80, MID, 82, "e8d47a")
    p.box(45, 86, MID, 88, "8a7428")
    p.mirror()
    cols = ("e8382e", "f6c832", "2f8ad0", "3aa850", "e85aa0")
    p.checks(45, 435, 102)
    p.flags(45, 88, 435, 88, 0, cols, 13, 9)
    p.flags(26, 62, MID, 34, 14, cols)
    p.flags(MID, 34, 454, 62, 14, cols[::-1])
    for x, y, r in ((MID, 28, 27), (112, 44, 19), (368, 44, 19)):  # balões
        for k in range(4):
            a, b = x - r + k * r / 2, x - r + (k + 1) * r / 2
            top_a, top_b = x - r * 0.35 + k * r * 0.175, x - r * 0.35 + (k + 1) * r * 0.175
            p.poly([(top_a, y - r), (top_b, y - r), (b, y), (a, y)], cols[k])
            p.poly([(a, y), (b, y), (top_b, y + r), (top_a, y + r)], shade(cols[k], -0.18))
        p.box(x - r * 0.35, y + r - 1, x + r * 0.35, y + r + 3, "ffe49a")
    p.plate("PB", 62, "b8322c")


def df(p):
    """Colunas brancas curvas e as duas cúpulas."""
    for y in range(72, H):
        t = (y - 72) / (H - 72)
        half = 4 + 14.5 * abs(2 * t ** 1.3 - 0.72) ** 1.5
        p.box(26 - half, y, 26 + half, y + 1, "f6f6f4")
        p.box(26 + half * 0.25, y, 26 + half, y + 1, "ccd2d8")
    p.box(0, 72, MID, 80, "f6f6f4")
    p.box(0, 80, MID, 94, "24506c")
    for x in range(6, MID, 14):
        p.box(x, 80, x + 2, 94, "8ab4d0")
    p.box(0, 94, MID, 102, "d8dce0")
    p.mirror()
    p.checks(30, 450, 102)
    p.oval(124, 72, 48, 30, "f0f2f4")  # cúpula para baixo e para cima
    for y in range(42, 73):
        half = 60 * math.sqrt(max(0.0, 1 - ((y - 42) / 34) ** 2))
        p.box(356 - half, y, 356 + half, y + 1, "f0f2f4" if y < 46 else "dfe3e8")
        p.box(356 + half * 0.3, y, 356 + half, y + 1, "b8c0c8")
    p.box(60, 72, 420, 74, "ffffff")
    for y in range(74, 103):  # O que a cúpula cobriu da laje.
        for x in range(70, 180):
            p.c.px[y][x] = p.c.px[y][x + 126 - (x + 126 - 6) % 14 + (x - 6) % 14]
    for x in (MID - 17, MID + 5):  # torres gêmeas
        p.box(x, 4, x + 12, 72, "f0f2f4")
        p.box(x + 2, 7, x + 10, 72, "4a7a98")
        for y in range(10, 72, 5):
            p.box(x + 2, y, x + 10, y + 1, "c0d4e0")
    p.box(MID - 5, 34, MID + 5, 39, "f0f2f4")
    p.plate("DF", 68, "1f7a4a")


def es(p):
    """Panelas de barro empilhadas e a moqueca fumegante."""
    for base, r in ((H, 25), (200, 23), (160, 21), (120, 18)):
        p.oval(26, base - 19, r, 22, "3c3230")
        p.box(26 - r, base - 32, 26 + r, base - 27, "5a4a44")
        for s in (-1, 1):
            p.box(26 + s * r - 3, base - 23, 26 + s * r + 3, base - 17, "2a2220")
        p.box(26 - r * 0.6, base - 14, 26 - r * 0.35, base - 8, "7a6a62")
    p.box(26, 82, MID, 102, "e07ca0")
    p.box(26, 82, MID, 85, "f4f1ea")
    p.box(26, 99, MID, 102, "2f6fb8")
    for x in range(48, MID, 22):  # conchas
        p.poly([(x - 7, 89), (x, 86), (x + 7, 89), (x, 98)], "f8e8d8")
        for d in (-3, 0, 3):
            p.line(x + d, 88, x, 97, "d0a890")
    p.mirror()
    p.checks(42, 438, 102)
    p.oval(MID, 48, 84, 32, "3c3230")
    p.box(MID - 87, 28, MID + 87, 36, "5a4a44")
    p.oval(MID, 29, 84, 11, "5a4a44", True)
    p.oval(MID, 29, 77, 9, "e8742c", True)
    for s in (-1, 1):
        p.box(MID + s * 90 - 7, 40, MID + s * 90 + 7, 50, "2a2220")
    for k in range(16):
        a = math.tau * k / 16
        x, y = MID + math.cos(a) * 56 * (0.6 + k % 3 * 0.2), 28 + math.sin(a) * 5
        p.oval(x, y, 7, 3, ("f4e8d0", "d8302c", "3aa850", "f6c832")[k % 4], True)
    for x in (MID - 44, MID, MID + 44):  # vapor
        for k in range(20):
            p.box(x + math.sin(k * 0.45) * 5, 20 - k, x + math.sin(k * 0.45) * 5 + 3, 21 - k, "e8ecf0")
    p.plate("ES", 66, "2f6fb8")


def al(p):
    """Coqueiros inclinados e renda filé."""
    for y in range(66, H):
        t = (H - y) / 174
        x = 14 + 20 * t ** 2
        p.box(x - 7 + t * 2, y, x + 7 - t * 2, y + 1, "9a7a54" if y % 9 else "5c4630")
        p.box(x + 3 - t, y, x + 7 - t * 2, y + 1, "6a5238")
    p.oval(20, 235, 20, 5, "f0e0b0", True)
    p.box(34, 84, MID, 102, "22a0a8")  # filé
    cols = ("f6c832", "e8382e", "f4f1ea", "e85aa0", "f2883c")
    for k, x in enumerate(range(48, MID, 18)):
        p.star(x, 93, 8, cols[k % 5], 8, 0.5)
        p.ball(x, 93, 2.5, cols[(k + 2) % 5])
    p.box(34, 82, MID, 85, "f4f1ea")
    p.mirror()
    p.checks(40, 440, 102)
    for x, s in ((34, 1), (446, -1)):
        for a in (-2.9, -2.4, -1.9, -1.3, -0.75, -0.2):
            p.frond(x, 66, 54, a, "3a9a4c", 0.7)
        for d in (-7, 0, 7):
            p.ball(x + d, 71, 5, "7a9a3c")
    for k in range(9):  # sol de renda
        a = math.pi + math.pi * k / 8
        p.line(MID, 80, MID + math.cos(a) * 74, 80 + math.sin(a) * 74, "f2a03c", 4)
    for r, col in ((62, "f6c832"), (50, "f4f1ea"), (38, "f2883c"), (26, "f6c832")):
        p.arc(MID, 80, r, r, col, 5)
    p.plate("AL", 64, "2f6fb8")


def se(p):
    """Arcos brancos da orla e um caranguejo gigante."""
    for x in range(1, 52):
        p.box(x, 78, x + 1, H, "f4f1ea" if x < 42 else "ccc6b8")
    for x in range(12, 40):
        top = 138 - 14 * math.sqrt(max(0, 1 - ((x - 26) / 14) ** 2))
        p.box(x, top, x + 1, 226, "2f86b4")
        p.box(x, top + 60, x + 1, 226, "e8d4a0")
    p.arc(26, 138, 16, 16, "e8b030", 3)
    p.block(0, 72, 52, 80, "e8b030", 0.1)
    p.block(0, 226, 52, H, "e8b030", 0.1)
    p.box(50, 82, MID, 102, "f4f1ea")
    p.box(50, 80, MID, 84, "e8b030")
    for x in range(62, MID, 24):
        p.ball(x + 8, 95, 8, "2f86b4")
        p.box(x, 95, x + 16, 102, "2f86b4")
    p.mirror()
    p.checks(50, 430, 102)
    shell = "d8482c"
    for s in (-1, 1):  # caranguejo
        for k in range(4):
            x = MID + s * (40 + k * 9)
            p.line(x, 56, x + s * 20, 46 + k * 5, shade(shell, -0.2), 5)
            p.line(x + s * 20, 46 + k * 5, x + s * 27, 80, shade(shell, -0.2), 4)
        p.line(MID + s * 46, 44, MID + s * 82, 32, shell, 8)
        p.oval(MID + s * 92, 22, 17, 13, shell)
        p.poly([(MID + s * 90, 22), (MID + s * 104, 4), (MID + s * 110, 16)], "e8b0a0")
        p.line(MID + s * 14, 30, MID + s * 16, 16, shell, 4)
        p.ball(MID + s * 16, 14, 6, "f4f4f0")
        p.ball(MID + s * 16, 14, 2.5, "181a20")
    p.oval(MID, 52, 58, 27, shell)
    p.oval(MID, 42, 40, 10, shade(shell, 0.2), True)
    p.plate("SE", 64, "2f6fb8")


def ac(p):
    """Seringueiras sangradas, com as canecas do látex."""
    p.column(9, 43, 58, H, "8a8478")
    for y in range(64, H, 5):
        x = p.rng.randint(11, 32)
        p.box(x, y, x + p.rng.randint(4, 10), y + 1, "6a645a")
    for y in (124, 140, 156, 172, 188):  # cortes
        p.line(12, y - 8, 27, y + 4, "f4f1ea", 2)
        p.line(40, y - 8, 27, y + 4, "f4f1ea", 2)
        p.line(12, y - 5, 27, y + 7, "5a4a3c", 1)
    p.line(27, 120, 27, 202, "f4f1ea", 2)
    p.poly([(18, 202), (36, 202), (33, 220), (21, 220)], "a8b0b8")
    p.oval(27, 202, 9, 2.5, "f8f8f4", True)
    p.poly([(9, 222), (2, H), (52, H), (43, 222)], "7a7468")
    p.box(40, 84, MID, 102, "7a4c30")
    p.planks(40, MID, 84, 102, "9a6440", 9)
    p.mirror()
    p.canopy(56, 46, 54, 26, "2f7a40", 170)
    p.canopy(424, 46, 54, 26, "2f7a40", 170)
    p.canopy(MID, 80, 170, 7, "3a8a48", 180)
    p.checks(43, 437, 102)
    for cx in (150, 330):  # castanhas
        p.ball(cx, 56, 20, "7a4c2c")
        p.oval(cx, 55, 13, 11, "2c1a12", True)
        for k in range(5):
            a = math.tau * k / 5
            p.oval(cx + math.cos(a) * 7, 55 + math.sin(a) * 6, 4, 5, "c08a58")
    p.star(MID, 38, 28, "e8382e", 5, 0.42)
    p.star(MID, 38, 18, "f4604c", 5, 0.42)
    p.plate("AC", 62, "1f7a4a")


def ap(p):
    """Guaritas da fortaleza e o marco da linha do equador."""
    cols = ("c89468", "b8825a", "d4a47c", "a87450")
    p.stones(2, 50, 128, H, cols, 10, "6a4a34")
    p.block(0, 120, 52, 130, "e8dcc4", 0.1)
    p.box(9, 78, 43, 120, "f0e6d2")  # guarita
    p.box(34, 78, 43, 120, "c8bca4")
    p.window(20, 90, 32, 112, "c89468", "2c2420")
    p.oval(26, 78, 20, 20, "b8825a")
    p.box(6, 77, 46, 80, "8a5c3c")
    p.ball(26, 56, 4, "e8dcc4")
    p.stones(43, MID, 84, 102, cols, 9, "6a4a34")
    for x in range(44, MID, 22):
        p.block(x, 74, x + 13, 85, "c89468", 0.2)
    p.mirror()
    p.checks(43, 437, 102)
    p.box(MID - 22, 3, MID + 22, 84, "f0f2f4")  # marco zero
    p.box(MID + 12, 3, MID + 22, 84, "c4ccd4")
    p.ball(MID, 26, 17, "a8b0b8")
    p.ball(MID, 26, 14, "2f8ad0")
    p.ball(MID, 26, 9, "ffd45a")
    p.box(46, 92, 434, 95, "f6d13c")  # linha do equador
    p.plate("AP", 58, "2f6fb8")


def ro(p):
    """Caixas-d'água de ferro e a locomotiva da Madeira-Mamoré."""
    p.column(4, 48, 72, 118, "5a6a70")
    p.oval(26, 72, 23, 10, "8a4a34")
    p.box(3, 71, 49, 75, "5c2e20")
    for y in (82, 94, 106):
        p.box(4, y, 48, y + 2, "3a464c")
    p.block(1, 116, 51, 124, "8a4a34", 0.1)
    for x in (6, 22, 40):
        p.block(x, 124, x + 6, H, "6a747a", 0.3)
    for y in (126, 180):
        p.line(8, y, 44, y + 50, "8a949a", 2)
        p.line(44, y, 8, y + 50, "8a949a", 2)
    p.box(4, 178, 48, 182, "8a949a")
    p.box(48, 84, MID, 102, "8a4a34")  # treliça
    p.box(48, 88, MID, 98, "2c2420")
    for x in range(50, MID, 16):
        p.line(x, 88, x + 8, 97, "b8644a", 2)
        p.line(x + 8, 97, x + 16, 88, "b8644a", 2)
    p.mirror()
    p.box(48, 80, 432, 84, "4a5058")
    p.checks(48, 432, 102)
    for x, r in ((120, 9), (142, 9), (272, 14), (304, 14), (340, 9)):  # rodas
        p.ring(x, 80 - r, r - 2, "b8322c", 4)
        p.ball(x, 80 - r, 3, "d8b04a")
    p.block(98, 40, 164, 64, "3a2c24", 0.05)  # tênder com lenha
    for k in range(8):
        p.ball(104 + k * 8, 38, 5, "a8743c")
    p.box(164, 60, 180, 64, "24262c")
    p.box(178, 14, 226, 64, "2c4a3a")
    p.box(174, 8, 230, 15, "b8322c")
    p.box(188, 22, 216, 40, "bfd8e0")
    p.column(260, 262, 30, 60, "2c3036")
    for y in range(30, 62):
        t = (y - 30) / 32
        p.box(226, y, 350, y + 1, shade("3a4048", 0.3 if t < 0.2 else 0.1 if t < 0.5 else -0.15))
    for x in (252, 284, 318):
        p.box(x, 29, x + 3, 62, "d8b04a")
    p.oval(270, 28, 10, 9, "d8b04a")
    p.poly([(326, 30), (330, 9), (322, 2), (346, 2), (338, 9), (342, 30)], "24262c")
    p.ball(352, 44, 9, "ffe49a")
    p.poly([(350, 62), (376, 80), (346, 80)], "b8322c")
    p.plate("RO", 66, "2f6fb8", x=MID)


def rr(p):
    """Monte de topo plano, com cachoeiras."""
    p.rocks(1, 52, 72, H, "8a7a80", 4, 22)
    for x in range(1, 52):
        for y in range(76, H):
            if (x * 7 + y // 30) % 11 == 0:
                p.c.set(x, y, rgb("5c4e58"))
    p.canopy(26, 233, 26, 7, "3a8a48", 40)
    for y in range(76, 226):  # cachoeira
        p.box(18 + math.sin(y * 0.11) * 1.5, y, 28 + math.sin(y * 0.11) * 1.5, y + 1, "e8f4f8" if (y // 3) % 3 else "a8d0e0")
    p.canopy(26, 72, 25, 5, "4a9a4c", 40)
    p.mirror()
    p.rocks(48, 432, 82, 103, "8a7a80", 1, 30)
    for half, top in ((120, 30), (100, 14)):  # tepui
        for x in range(MID - half, MID + half):
            edge = min(1.0, (half - abs(x - MID)) / 16)
            y0 = top + (1 - edge) ** 2 * 40 + math.sin(x * 0.4) * 1.5
            for y in range(int(y0), 84):
                col = shade("a08a8e", 0.1 - 0.3 * (x - MID + half) / (2 * half))
                if (x * 5 + int(math.sin(y * 0.09) * 3)) % 13 < 3:
                    col = shade(col, -0.28)
                p.c.set(x, y, col)
            p.box(x, y0, x + 1, y0 + 4, "4a9a4c")
    for x in (MID - 66, MID + 58):
        for y in range(20, 84):
            p.box(x - (y - 20) * 0.03, y, x + 6 + (y - 20) * 0.03, y + 1, "e8f4f8" if (y // 3) % 3 else "a8d0e0")
    for x, y, rx in ((MID - 96, 58, 42), (MID + 100, 50, 46), (MID + 4, 78, 90)):  # nuvens
        p.oval(x, y, rx, 6, "e4ecf2", True)
        p.oval(x - rx * 0.2, y - 4, rx * 0.5, 6, "f8fbfd", True)
    p.checks(52, 428, 102)
    p.plate("RR", 58, "1f7a4a")


ALL = {f.__name__: f for f in (ba, pe, ce, ma, to, pa, am, mt, ms, go, mg, rj, sp, pr, sc, rs,
                              rn, pi, pb, df, es, al, se, ac, ap, ro, rr)}
