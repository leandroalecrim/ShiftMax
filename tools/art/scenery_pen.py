"""Lápis dos elementos típicos: desenha em frações do tamanho do objeto.

Todas as medidas vão de 0 a 1 (raios em fração da largura) e as cores são hex.
"""
import math

INK = (18, 20, 26)


def rgb(col):
    return tuple(int(col[i:i + 2], 16) for i in (0, 2, 4)) if isinstance(col, str) else col


def shade(col, f):
    """f > 0 clareia, f < 0 escurece."""
    col = rgb(col)
    if f >= 0:
        return tuple(round(v + (255 - v) * f) for v in col)
    return tuple(round(v * (1 + f)) for v in col)


def ramp(col):
    return [shade(col, 0.35), shade(col, 0.15), rgb(col), shade(col, -0.25), shade(col, -0.45)]


class Pen:
    def __init__(self, canvas, rng):
        self.c, self.w, self.h, self.rng = canvas, canvas.w, canvas.h, rng

    def box(self, x0, y0, x1, y1, col):
        self.c.rect(self.w * x0, self.h * y0, self.w * x1 - 1, self.h * y1 - 1, rgb(col))

    def block(self, x0, y0, x1, y1, col, side=0.18):
        """Caixa com o topo claro e a lateral direita na sombra."""
        self.box(x0, y0, x1, y1, col)
        self.box(x1 - (x1 - x0) * side, y0, x1, y1, shade(col, -0.22))
        self.box(x0, y0, x1, y0 + 2.0 / self.h, shade(col, 0.3))

    def poly(self, pts, col):
        self.c.poly([(self.w * x, self.h * y) for x, y in pts], rgb(col))

    def line(self, x0, y0, x1, y1, col, width=1):
        self.c.line(self.w * x0, self.h * y0, self.w * x1, self.h * y1, rgb(col), width)

    def ball(self, x, y, r, col, dither=0.0):
        self.c.ball(self.w * x, self.h * y, self.w * r, ramp(col), self.rng if dither else None, dither)

    def oval(self, x, y, rx, ry, col, flat=False):
        """Elipse com luz do alto à esquerda; [ry] em fração da altura."""
        tones = ramp(col)
        cx, cy, ax, ay = self.w * x, self.h * y, self.w * rx, self.h * ry
        for py in range(int(cy - ay), int(cy + ay) + 1):
            for px in range(int(cx - ax), int(cx + ax) + 1):
                dx, dy = (px + 0.5 - cx) / ax, (py + 0.5 - cy) / ay
                if dx * dx + dy * dy > 1.0:
                    continue
                light = -dx * 0.55 - dy * 0.75
                self.c.set(px, py, tones[2] if flat else tones[0 if light > 0.62 else 1 if light > 0.25 else 2 if light > -0.3 else 3])

    def ring(self, x, y, r, col, width=2):
        n = max(12, int(self.w * r * 7))
        for k in range(n):
            a = math.tau * k / n
            self.c.rect(self.w * (x + r * math.cos(a)) - width // 2, self.h * y + self.w * r * math.sin(a) - width // 2,
                        self.w * (x + r * math.cos(a)) + (width - 1) // 2, self.h * y + self.w * r * math.sin(a) + (width - 1) // 2, rgb(col))

    def wheel(self, x, y, r, hub="b4bac2"):
        self.c.ball(self.w * x, self.h * y, self.w * r, ramp("24262c"))
        self.c.ball(self.w * x, self.h * y, self.w * r * 0.5, ramp(hub))

    def person(self, x, foot, tall, shirt, pants="3c4a66", skin="8a5a3c", hat=None, arms=None, legs=True):
        """Gente em pé: [foot] é a altura do pé e [tall] a da pessoa; [arms] =
        "up" para braços levantados; sem [legs], está atrás de um balcão."""
        half = tall * 0.13 * self.h / self.w
        if legs:
            self.box(x - half * 0.8, foot - tall * 0.46, x - half * 0.1, foot, pants)
            self.box(x + half * 0.1, foot - tall * 0.46, x + half * 0.8, foot, shade(pants, -0.2))
        self.box(x - half, foot - tall * 0.8, x + half, foot - tall * 0.44, shirt)
        self.box(x + half * 0.5, foot - tall * 0.8, x + half, foot - tall * 0.44, shade(shirt, -0.2))
        wide = max(2, int(self.w * half * 0.55))
        for s in (-1, 1):
            end = foot - tall * (1.02 if arms == "up" else 0.48)
            self.line(x + s * half * 1.15, foot - tall * 0.76, x + s * half * (1.7 if arms == "up" else 1.45), end, skin, wide)
        self.ball(x, foot - tall * 0.89, half * 0.8, skin)
        if hat:
            self.box(x - half * 1.5, foot - tall * 0.96, x + half * 1.5, foot - tall * 0.93, hat)
            self.box(x - half * 0.75, foot - tall * 1.03, x + half * 0.75, foot - tall * 0.95, hat)
        else:
            self.box(x - half * 0.65, foot - tall * 0.985, x + half * 0.65, foot - tall * 0.93, "241a16")

    def leaf(self, x, y, length, angle, col, fat=0.24):
        """Folha comprida; [length] em fração da largura."""
        px, py, n = self.w * x, self.h * y, self.w * length
        dx, dy = math.cos(angle) * n, math.sin(angle) * n
        self.c.poly([(px, py), (px + dx * 0.5 - dy * fat, py + dy * 0.5 + dx * fat), (px + dx, py + dy),
                     (px + dx * 0.5 + dy * fat, py + dy * 0.5 - dx * fat)], rgb(col))
        self.c.line(px, py, px + dx * 0.9, py + dy * 0.9, shade(col, 0.22))

    def frond(self, x, y, length, angle, col, droop=0.6):
        """Folha de palmeira, que cai na ponta."""
        px, py, n = self.w * x, self.h * y, int(self.w * length)
        for k in range(n):
            t = k / n
            qx = px + math.cos(angle) * k
            qy = py + math.sin(angle) * k + droop * n * t * t
            size = int(1 + n * 0.17 * math.sin(math.pi * min(1.0, t * 0.9 + 0.1)))
            tone = shade(col, 0.2) if k % 5 == 0 else rgb(col) if k % 5 < 3 else shade(col, -0.25)
            for j in range(size):
                self.c.set(qx - j * 0.3 * (1 if math.cos(angle) > 0 else -1), qy + j, tone)

    def canopy(self, x, y, rx, ry, col, count, spot=None, spots=0.12):
        """Copa de tufos de folhas; [spot] é a cor das flores ou frutos."""
        dark, rng = shade(col, -0.35), self.rng
        self.oval(x, y, rx * 0.95, ry * 0.95, dark, True)
        for _ in range(count):
            a, d = rng.uniform(0, math.tau), math.sqrt(rng.random())
            px, py = self.w * (x + math.cos(a) * d * rx), self.h * (y + math.sin(a) * d * ry)
            lit = -math.sin(a) * d * 0.5 - math.cos(a) * d * 0.25 + rng.uniform(-0.25, 0.25)
            tone = shade(col, 0.22 if lit > 0.35 else 0.06 if lit > 0.05 else -0.14 if lit > -0.25 else -0.3)
            if spot and rng.random() < spots:
                tone = shade(spot, 0.15 if lit > 0 else -0.1)
            r = rng.uniform(2.2, 4.6)
            self.c.rect(px - r, py - r * 0.5, px + r, py + r * 0.5, tone)
            self.c.rect(px - r * 0.5, py - r, px + r * 0.5, py + r, tone)

    def tiles(self, x0, x1, top0, top1, y0, y1, col="b4553a", count=24):
        """Telhado de barro: base de x0 a x1 em y1, cumeeira de top0 a top1 em y0."""
        self.poly([(top0, y0), (top1, y0), (x1, y1), (x0, y1)], col)
        for k in range(count):
            t = k / (count - 1)
            self.line(top0 + (top1 - top0) * t, y0, x0 + (x1 - x0) * t, y1 - 1.0 / self.h, shade(col, -0.24 if k % 2 else 0.16))
        self.box(x0, y1 - 0.012, x1, y1, shade(col, -0.35))

    def rocks(self, x0, x1, y0, y1, col, bulge=0.3, bands=9):
        """Rocha arredondada com o topo claro e camadas."""
        tones = ramp(col)
        for x in range(int(self.w * x0), int(self.w * x1)):
            u = (x / self.w - x0) / (x1 - x0) * 2 - 1
            top = self.h * y0 + self.h * bulge * abs(u) ** 2.6 + math.sin(x * 0.21) * 1.4 + math.sin(x * 0.07) * 2
            for y in range(int(top), int(self.h * y1)):
                t = (y - top) / max(1.0, self.h * y1 - top)
                tone = 0 if t < 0.1 else 1 if t < 0.32 else 2 if t < 0.66 else 3
                if u > 0.62:
                    tone = min(4, tone + 1)
                if int(y + math.sin(x * 0.13) * 2) % bands == 0 and t > 0.12:
                    tone = min(4, tone + 1)
                self.c.set(x, y, tones[tone])

    def water(self, x, y, rx, ry, col, glint):
        """Poça ou lago em elipse, com brilhos."""
        self.oval(x, y, rx, ry, shade(col, -0.3), True)
        self.oval(x, y + ry * 0.06, rx * 0.95, ry * 0.9, col, True)
        for _ in range(int(self.w * rx * 0.3)):
            a, d = self.rng.uniform(0, math.tau), self.rng.random() * 0.75
            px, py = self.w * (x + math.cos(a) * d * rx), self.h * (y + math.sin(a) * d * ry)
            self.c.rect(px, py, px + self.rng.randint(3, 9), py, rgb(glint))
