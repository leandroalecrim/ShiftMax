class_name CarParticles
extends RefCounted
## Partículas em pixel art do carro do jogador: fumaça de pneu, poeira fora
## da pista, spray de água, faíscas de batida e chama do nitro.
##
## Cada partícula é um quadrado de pixels inteiros que muda de cor pela vida
## (rampa de cores) e cresce ou encolhe. As de trás saem antes do carro e as
## da frente (faíscas) por cima dele.

const MAX_PARTICLES := 260

const SMOKE := [Color("f4f4f4"), Color("d8dce2"), Color("aab0ba"), Color("80868f")]
const SNOW := [Color("ffffff"), Color("eef4fb"), Color("cfdbe8")]
const SPRAY := [Color("ffffff"), Color("cfe8ff"), Color("8fc4f0")]
const SPARK := [Color("ffffff"), Color("ffe14d"), Color("ff9a1f"), Color("e8361c")]
const FLAME := [Color("ffffff"), Color("bfe6ff"), Color("ffe14d"), Color("ff8a00"), Color("e8361c")]

var _items: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _init(seed_value := 1) -> void:
	_rng.seed = seed_value


func count() -> int:
	return _items.size()


## Cria uma partícula. [param ramp] é a lista de cores do começo ao fim.
func emit(
	pos: Vector2,
	vel: Vector2,
	life: float,
	size_from: float,
	size_to: float,
	ramp: Array,
	front := false,
	gravity := 0.0
) -> void:
	if _items.size() >= MAX_PARTICLES:
		_items.pop_front()
	(
		_items
		. append(
			{
				"pos": pos,
				"vel": vel,
				"age": 0.0,
				"life": life,
				"s0": size_from,
				"s1": size_to,
				"ramp": ramp,
				"front": front,
				"g": gravity,
			}
		)
	)


## Avança a simulação. [param drift] desloca tudo na horizontal (a estrada
## se move quando o carro faz a curva).
func step(delta: float, drift := 0.0) -> void:
	var alive: Array[Dictionary] = []
	for p in _items:
		p.age += delta
		if p.age >= p.life:
			continue
		p.vel.y += p.g * delta
		p.pos += p.vel * delta + Vector2(drift * delta, 0)
		alive.append(p)
	_items = alive


## Desenha as partículas de trás ([param front] falso) ou da frente.
func draw(ci: CanvasItem, front: bool) -> void:
	for p in _items:
		if p.front != front:
			continue
		var t: float = p.age / p.life
		var ramp: Array = p.ramp
		var color: Color = ramp[mini(int(t * ramp.size()), ramp.size() - 1)]
		var s := maxf(1.0, roundf(lerpf(p.s0, p.s1, t)))
		var pos: Vector2 = (p.pos - Vector2(s, s) / 2.0).round()
		# Nuvens grandes ficam pontilhadas logo cedo (meio transparentes, sem
		# esconder o carro) e as pequenas só no fim da vida.
		var dither: bool = s >= 3.0 and (t > 0.6 or (p.front and s >= 6.0))
		if s < 4.0 and not dither:
			ci.draw_rect(Rect2(pos, Vector2(s, s)), color)
			continue
		# Bolinha em pixels (cantos cortados), cheia ou pontilhada.
		var r := s / 2.0
		var phase := int(p.age * 30.0)
		for yy in int(s):
			for xx in int(s):
				var d := Vector2(xx + 0.5 - r, yy + 0.5 - r).length()
				if d > r:
					continue
				if dither and (xx + yy + phase) % 2 != 0:
					continue
				ci.draw_rect(Rect2(pos + Vector2(xx, yy), Vector2.ONE), color)


func randf_range(a: float, b: float) -> float:
	return _rng.randf_range(a, b)


func chance(p: float) -> bool:
	return _rng.randf() < p
