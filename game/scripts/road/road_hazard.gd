class_name RoadHazard
extends RefCounted
## Obstáculos sobre a pista, típicos de cada lugar: buracos, manchas no chão
## (lama, água, areia, grãos, barreira caída), costela de vaca na terra, coisas
## largadas ([RoadDebris]), bichos atravessando e, nas cidades, lombadas
## ([SpeedBump]), bueiros (abertos e fechados) e obras.
##
## Ficam em `track.hazards` e, para achar rápido, em `hazards` de cada segmento
## em que tocam. Cada um é um Dictionary com `kind`, `index` (segmento em que
## começa), `size` (segmentos), `x`, `half` (meia largura) e, nos bichos,
## `home`, `dir`, `scared` (segundos de susto que faltam) e `safe` (segundos em
## que não apanha de novo depois de uma batida). Coisas largadas e obras
## destruídas ganham `gone` e não voltam nas voltas seguintes.

## Manchas: `grip` multiplica a aderência em cima delas e `limit` é a fração da
## velocidade máxima até onde seguram o carro ([constant DRAG] por segundo).
const PATCHES := {
	"mud": {"size": 9, "half": 0.3, "grip": 0.6, "limit": 0.55, "shore": false},
	"puddle": {"size": 9, "half": 0.38, "grip": 0.5, "limit": 0.8, "shore": false},
	"sand_drift": {"size": 14, "half": 0.5, "grip": 0.75, "limit": 0.55, "shore": true},
	"grain": {"size": 11, "half": 0.3, "grip": 0.5, "limit": 0.9, "shore": false},
	"landslide": {"size": 13, "half": 0.42, "grip": 0.65, "limit": 0.5, "shore": true},
	"washboard": {"size": 14, "half": 0.46, "grip": 0.72, "limit": 0.75, "shore": false},
	"bog": {"size": 10, "half": 0.32, "grip": 0.5, "limit": 0.4, "shore": false},
}
const COLORS := {
	"mud": Color("5e4026"),
	"puddle": Color("6f8ea6"),
	"sand_drift": Color("e6d09c"),
	"grain": Color("d9b45a"),
	"bog": Color("4a321d"),
	"landslide": Color("8f5c36"),
	"washboard": Color("8a6236"),
	"speed_bump": Color("4a4a52"),
	"speed_bump_mark": Color("f0b820"),
}
## Bichos: desenho do [SceneryCatalog], meia largura da batida e velocidades, em
## meias larguras por segundo: atravessando a pista e fugindo de um carro.
const ANIMALS := {
	"donkey": {"half": 0.11, "walk": 0.05, "run": 2.0},
	"zebu": {"half": 0.15, "walk": 0.04, "run": 1.8},
	"hereford": {"half": 0.14, "walk": 0.04, "run": 1.8},
	"caiman": {"half": 0.13, "walk": 0.03, "run": 1.7},
	"capybara": {"half": 0.08, "walk": 0.07, "run": 2.2},
	"anteater": {"half": 0.13, "walk": 0.07, "run": 1.9},
	"maned_wolf": {"half": 0.08, "walk": 0.12, "run": 2.8},
	"coati": {"half": 0.05, "walk": 0.12, "run": 2.2},
	"stray_dog": {"half": 0.06, "walk": 0.16, "run": 2.6},
	"goat": {"half": 0.08, "walk": 0.08, "run": 2.4},
	"armadillo": {"half": 0.05, "walk": 0.09, "run": 2.1},
	"tapir": {"half": 0.12, "walk": 0.06, "run": 2.0},
	"buffalo": {"half": 0.15, "walk": 0.04, "run": 1.8},
	"rhea": {"half": 0.08, "walk": 0.12, "run": 2.9},
	"seriema": {"half": 0.05, "walk": 0.12, "run": 2.7},
	"sheep": {"half": 0.08, "walk": 0.06, "run": 2.1},
	"horse": {"half": 0.14, "walk": 0.07, "run": 2.7},
}
const POTHOLE := "pothole"
const MANHOLE := "manhole"  ## Bueiro com a tampa fora do lugar.
const LID := "manhole_closed"  ## Bueiro fechado: só a tampa batendo.
const BUMP := "speed_bump"  ## Lombada, de um lado ao outro da pista.
const WASHBOARD := "washboard"  ## Costela de vaca: ondas atravessadas na terra.
const LANDSLIDE := "landslide"  ## Terra que desceu do barranco numa das beiras.
const ROADWORK := "roadwork"  ## Cavalete de obra fechando uma faixa.
## Placa posta antes de cada um (os outros não têm aviso).
const SIGNS := {
	LANDSLIDE: "sign_rocks",
	ROADWORK: "sign_works",
	BUMP: "sign_bump",
	"stray_dog": "",
}
const MANHOLE_HALF := 0.09
# Água parada no atoleiro: posição, primeira linha, quantas linhas e meia largura.
const BOG_POOLS := [[-0.1, 1, 5, 0.09], [0.08, 3, 6, 0.07], [-0.05, 6, 3, 0.05]]
const MANHOLE_SIZE := 3
const MANHOLE_KEEP := 0.8
const MANHOLE_DAMAGE := 0.035
const MANHOLE_JOLT := 2.2
const LID_JOLT := 0.35
const LID_COOLDOWN := 0.3  ## Curto, para não livrar o carro do obstáculo seguinte.
const ROADWORK_HALF := 0.14
const ROADWORK_KEEP := 0.6
const ROADWORK_DAMAGE := 0.05
const ANIMAL := "animal"  ## Em [member CarPhysics.jolt_kind]: freada de susto.
## Nenhum bicho é atropelado: ele salta para longe e o carro freia, sem dano.
const ANIMAL_KEEP := 0.7
const ANIMAL_JOLT := 0.4
const URBAN := [MANHOLE, LID, BUMP, ROADWORK, "stray_dog"]  ## Procuram as ruas de prédios.
const HALVES := {
	MANHOLE: MANHOLE_HALF,
	LID: MANHOLE_HALF,
	BUMP: EDGE,
	ROADWORK: ROADWORK_HALF,
}
const DRAG := 0.9  ## Fração da máxima perdida por segundo numa mancha.
const HIT_COOLDOWN := 0.5
const LANES: Array[float] = [-0.75, -0.25, 0.25, 0.75]
const ROAM := 0.85  ## Até onde o bicho vai antes de dar meia-volta.
const REACTION := 0.6  ## Foge de um carro que chegaria nele em tantos segundos.
const REACTION_MIN := 8.0 * Track.SEGMENT_LENGTH  ## Distância mínima do susto.
const VERGE := 1.5  ## Onde o bicho para de fugir, já fora da pista.
const SCARE_TIME := 2.5  ## Segundos na beira, depois do último carro.
const SAFE_TIME := 1.5
const GAIT_WALK := 1.1  ## Passadas por segundo andando.
const GAIT_RUN := 3.5  ## Passadas por segundo fugindo ou voltando depressa.
const GAIT_FRAMES := 8  ## Quadros do passo (tools/art/make_scenery.py).
const HOP := 22.0  ## Altura do galope, em unidades de mundo.
const FIRST := 90  ## Segmentos livres depois da largada.
const LAST := 150  ## Segmentos livres no fim da volta, onde fica o grid.
const GAP := 44  ## Segmentos livres entre um obstáculo e o seguinte.
const TRIES := 40
const MAX_CURVE := 3.5  ## O que fica em pé, só onde dá para desviar.
const SIGHT := 60  ## Segmentos de antecedência com que precisam ser vistos.
const SIGN_AHEAD := 45
const SIGN_OFFSET := 1.55
const RIPPLES := 2  ## Ondas da costela de vaca por segmento.
const SLIDE_OFFSET := 1.42  ## Onde fica o monte da barreira caída.
const PATCH_ALPHA := 0.88
const EDGE := 1.0  ## As manchas não passam da zebra.


## Espalha os obstáculos de uma corrida ([[tipo, quantos], ...]) e as placas de
## aviso. A mesma pista e semente dão sempre os mesmos lugares.
static func install(track: Track, plan: Array, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d obstáculos" % seed_value)
	# Os que exigem mais do lugar escolhem primeiro.
	var order := plan.duplicate()
	order.sort_custom(func(a, b): return _demand(a[0]) > _demand(b[0]))
	var used := {}
	for entry: Array in order:
		var kind := String(entry[0])
		if not is_known(kind):
			push_error("Obstáculo desconhecido: %s" % kind)
			continue
		for i in int(entry[1]):
			var at := _pick_place(track, rng, used, kind)
			if at < 0:
				break
			for k in range(at - GAP, at + size_of(kind) + GAP):
				used[k] = true
			var item := add(track, kind, at, _pick_x(rng, kind))
			if kind == LANDSLIDE:
				track.add_scenery(at + item.size / 2, LANDSLIDE, signf(item.x) * SLIDE_OFFSET)
			var sign_type: String = SIGNS.get(kind, "sign_animal" if ANIMALS.has(kind) else "")
			if sign_type != "":
				var side := -1.0 if rng.randf() < 0.5 else 1.0
				track.add_scenery(at - SIGN_AHEAD, sign_type, side * SIGN_OFFSET)


## Os da cidade disputam os trechos de rua; depois, os que precisam de visão.
static func _demand(kind: String) -> int:
	return (2 if kind in URBAN else 0) + (1 if _needs_view(kind) else 0)


static func is_known(kind: String) -> bool:
	return PATCHES.has(kind) or _needs_view(kind) or kind in [POTHOLE, MANHOLE, LID]


## Obra, bicho ou coisa largada: fica em pé na pista.
static func is_solid(kind: String) -> bool:
	return kind == ROADWORK or RoadDebris.KINDS.has(kind) or ANIMALS.has(kind)


## Só fica onde dá para ver de longe.
static func _needs_view(kind: String) -> bool:
	return is_solid(kind) or kind in [BUMP, LANDSLIDE]


static func size_of(kind: String) -> int:
	if PATCHES.has(kind):
		return PATCHES[kind].size
	if kind == BUMP:
		return SpeedBump.MAX_SIZE
	if kind == POTHOLE:
		return Pothole.MAX_SIZE
	return MANHOLE_SIZE if kind == MANHOLE else 1


static func half_of(kind: String) -> float:
	if PATCHES.has(kind):
		return PATCHES[kind].half
	if ANIMALS.has(kind):
		return ANIMALS[kind].half
	if kind == POTHOLE:
		return Pothole.MAX_HALF
	if RoadDebris.KINDS.has(kind):
		return RoadDebris.KINDS[kind].half
	return HALVES[kind]


static func add(track: Track, kind: String, index: int, x: float) -> Dictionary:
	var item := {"kind": kind, "index": index, "size": size_of(kind), "x": x, "half": half_of(kind)}
	if kind == POTHOLE:
		Pothole.shape(item, RoadSurface.is_earth(track.segments[index % track.segments.size()]))
	if kind == BUMP:
		SpeedBump.shape(track, item)
	if ANIMALS.has(kind):
		item.merge({"home": x, "dir": -1.0 if x > 0.0 else 1.0, "scared": 0.0, "safe": 0.0})
		item["gait"] = fposmod(index * 0.37, 1.0)  # Cada um num ponto do passo.
	track.hazards.append(item)
	for i in item.size:
		var seg := track.segments[(index + i) % track.segments.size()]
		if not seg.has("hazards"):
			seg["hazards"] = []
		seg.hazards.append(item)
	return item


## Devolve os bichos e o que foi destruído ao lugar (corrida recomeçada).
static func reset(track: Track) -> void:
	for item in track.hazards:
		item.erase("gone")
		if item.has("home"):
			item.x = item.home
			item.dir = -1.0 if item.home > 0.0 else 1.0
			item.scared = 0.0
			item.safe = 0.0


## Anda com os bichos: atravessam devagar, fogem para o acostamento quando um
## carro se aproxima e voltam quando a pista sossega.
static func step(track: Track, racers: Array[Racer], dt: float) -> void:
	for item in track.hazards:
		if not item.has("home"):
			continue
		var pace: Dictionary = ANIMALS[item.kind]
		item.safe = maxf(item.safe - dt, 0.0)
		var racer := _approaching(track, item, racers)
		var car: CarPhysics = racer.car if racer else null
		if car:
			if item.scared <= 0.0:
				# Corre para longe do carro; de frente, para a beira mais perto.
				var gap: float = item.x - car.x
				item.dir = signf(gap) if absf(gap) > 0.08 else (1.0 if item.x >= 0.0 else -1.0)
			item.scared = SCARE_TIME
		if item.scared > 0.0:
			item.scared -= dt
			var run: float = pace.run
			if car:
				var eta := _gap(track, item, racer) / car.speed
				run = ShyAnimals.escape(item, item.x, item.half, car, eta, run)
			# Com um carro em cima dele na beira, vai mais longe.
			var limit := maxf(VERGE, absf(item.x)) if run <= pace.run else ShyAnimals.FAR
			item.x = clampf(item.x + item.dir * run * dt, -limit, limit)
			_stride(item, GAIT_RUN * dt)
			continue
		if absf(item.x) > ROAM:
			item.dir = -signf(item.x)
		var hurry := 5.0 if absf(item.x) > 1.0 else 1.0  # Volta logo do acostamento.
		item.x += item.dir * pace.walk * hurry * dt
		_stride(item, (GAIT_RUN if hurry > 1.0 else GAIT_WALK) * dt)


static func _stride(item: Dictionary, amount: float) -> void:
	item.gait = fposmod(item.gait + amount, 1.0)


## Desenho do obstáculo agora: o quadro do passo de um bicho que anda, ou ""
## (parado, ou uma coisa).
static func pose(item: Dictionary) -> String:
	if not item.has("gait"):
		return ""
	if item.scared > 0.0 and absf(item.x) >= VERGE:
		return ""  # Chegou à beira e espera o carro passar.
	return "%s_walk%d" % [item.kind, mini(int(item.gait * GAIT_FRAMES), GAIT_FRAMES - 1)]


## Quem vai chegar primeiro no bicho (null = ninguém por perto).
static func _approaching(track: Track, item: Dictionary, racers: Array[Racer]) -> Racer:
	var first: Racer = null
	var soonest := INF
	for racer in racers:
		var speed := racer.car.speed
		if speed < CarPhysics.MAX_SPEED * 0.05:
			continue
		var gap := _gap(track, item, racer)
		if gap < maxf(speed * REACTION, REACTION_MIN) and gap / speed < soonest:
			soonest = gap / speed
			first = racer
	return first


static func _gap(track: Track, item: Dictionary, racer: Racer) -> float:
	var length := track.length()
	return fposmod(item.index * Track.SEGMENT_LENGTH - racer.z(length), length)


## Bate [param racer] nos obstáculos entre a posição do tique anterior e a atual
## (a toda, o carro anda mais de um segmento por tique).
static func touch(track: Track, racer: Racer) -> void:
	var car := racer.car
	if car.is_tumbling() or car.hazard_cooldown > 0.0:
		return
	var length := track.length()
	var now := racer.z(length)
	var moved := fposmod(now - racer.render_z(0.0, length), length)
	if moved > length / 2.0:
		return  # Recuou (batida).
	var count := track.segments.size()
	var last := floori(now / Track.SEGMENT_LENGTH)
	for i in range(floori((now - moved) / Track.SEGMENT_LENGTH), last + 1):
		for item: Dictionary in track.segments[posmod(i, count)].get("hazards", []):
			if PATCHES.has(item.kind) or item.get("safe", 0.0) > 0.0 or item.has("gone"):
				continue
			# O buraco pega a roda; o resto, qualquer parte do carro.
			var reach: float = item.half + CarPhysics.CAR_WIDTH / 2.0
			if absf(item.x - car.x) < reach:
				_hit(item, car)
				return


static func _hit(item: Dictionary, car: CarPhysics) -> void:
	var impact := car.speed_percent()
	if impact < 0.05:
		return
	car.hazard_cooldown = HIT_COOLDOWN
	var away := 1.0 if car.x >= item.x else -1.0
	car.jolt_kind = item.kind
	if item.kind in [POTHOLE, MANHOLE, LID, BUMP]:
		_run_over(item, car, impact)
		return
	if RoadDebris.KINDS.has(item.kind):
		RoadDebris.hit(item, car)
		return
	if ANIMALS.has(item.kind):
		_startle(item, car, -away)
		return
	car.crashed = true
	car.push_sideways(away * 0.12)
	if item.kind == ROADWORK:
		car.speed *= ROADWORK_KEEP
		car.add_damage(ROADWORK_DAMAGE)
		item["gone"] = true
		return


## O bicho que o carro ia pegar salta para o lado [param side], ileso.
static func _startle(item: Dictionary, car: CarPhysics, side: float) -> void:
	item.dir = side
	item.x = car.x + side * ShyAnimals.clearance(item.half)
	item.scared = SCARE_TIME
	item.safe = SAFE_TIME
	car.speed *= ANIMAL_KEEP
	car.jolted = true
	car.jolt_power = ANIMAL_JOLT
	car.jolt_kind = ANIMAL


## O que o carro atravessa sem bater.
static func _run_over(item: Dictionary, car: CarPhysics, impact: float) -> void:
	var kind: String = item.kind
	match kind:
		POTHOLE:
			_jolt(car, Pothole.keep(item), Pothole.damage(item), Pothole.power(item))
		MANHOLE:
			_jolt(car, MANHOLE_KEEP, MANHOLE_DAMAGE, MANHOLE_JOLT)
		LID:  # Não atrapalha: um tranco leve e o barulho.
			car.hazard_cooldown = LID_COOLDOWN
			_jolt(car, 1.0, 0.0, LID_JOLT)
		BUMP:
			var power := SpeedBump.power(item, impact)
			_jolt(car, SpeedBump.keep(item, impact), SpeedBump.damage(item, impact), power)


## Solavanco: o carro pula ([param power]; 1 = buraco) e segue em frente.
static func _jolt(car: CarPhysics, keep: float, damage: float, power: float) -> void:
	car.jolted = true
	car.jolt_power = power
	car.speed *= keep
	car.add_damage(damage)


## Mancha embaixo de um carro na posição lateral [param x] ("" = nenhuma).
static func patch_at(seg: Dictionary, x: float) -> String:
	for item: Dictionary in seg.get("hazards", []):
		if PATCHES.has(item.kind) and absf(item.x - x) < item.half:
			return item.kind
	return ""


## O obstáculo mais perto que um carro em [param x] vai pegar, de
## [param from] até [param reach] segmentos à frente ({} = pista livre).
static func ahead(track: Track, from: int, reach: int, x: float) -> Dictionary:
	if track.hazards.is_empty():
		return {}
	var count := track.segments.size()
	for i in reach:
		var seg := track.segments[(from + i) % count]
		if not seg.has("hazards"):
			continue
		for item: Dictionary in seg.hazards:
			if blocks(item, x):
				return item
	return {}


static func blocks(item: Dictionary, x: float) -> bool:
	if item.get("scared", 0.0) > 0.0 or item.has("gone"):
		return false  # Já saiu da frente.
	if item.kind in [BUMP, LID]:
		return false  # A lombada pega a pista toda, e a tampa não atrapalha.
	return absf(item.x - x) < item.half + CarPhysics.CAR_WIDTH * 0.6


static func _pick_x(rng: RandomNumberGenerator, kind: String) -> float:
	if kind == BUMP:
		return 0.0
	if PATCHES.has(kind) and PATCHES[kind].shore:
		return -0.72 if rng.randf() < 0.5 else 0.72  # Avança de uma das beiras.
	return LANES[rng.randi_range(0, LANES.size() - 1)]


## O chão combina com o obstáculo: bueiro, lombada, obra e cone não ficam em
## estrada de terra; costela de vaca, só nela. Nas pontes não fica nada.
static func _suits(track: Track, kind: String, at: int, size: int) -> bool:
	for k: int in [at, at + size]:
		var seg := track.segments[k]
		var id: String = seg.get("surface", "")
		var loose := RoadSurface.is_earth(seg) or id == "sand"
		if id == "wood" or (kind == WASHBOARD and not RoadSurface.is_earth(seg)):
			return false
		if loose and kind in [MANHOLE, LID, BUMP, ROADWORK]:
			return false
		if loose and kind in RoadDebris.PAVED:
			return false
		if kind == POTHOLE and id == "cobble":
			return false  # Lá o que falta são as peças (veja [BlockGaps]).
	return true


## Sorteia lugares livres e fica com o melhor: reto para o que fica em pé, com
## alguma curva para o que escorrega. -1 se não couber.
static func _pick_place(
	track: Track, rng: RandomNumberGenerator, used: Dictionary, kind: String
) -> int:
	var size := size_of(kind)
	var last := track.segments.size() - LAST - size
	if last <= FIRST:
		return -1
	var slippery: bool = PATCHES.has(kind) and PATCHES[kind].limit >= 0.8
	# Numa corrida com terra, mais da metade dos buracos fica nela.
	var earthy := kind == POTHOLE and rng.randf() < 0.6
	var best := -1
	var best_score := INF
	for i in TRIES * (8 if kind in URBAN or kind in RoadDebris.URBAN else 1):
		var at := rng.randi_range(FIRST, last)
		if used.has(at) or used.has(at + size) or not _suits(track, kind, at, size):
			continue
		if RoadWorks.touches(track, at - SIGN_AHEAD, at + size + 2):
			continue
		var curve := absf(track.segments[at].curve)
		var score := absf(curve - 2.0) if slippery else rng.randf()
		if _needs_view(kind):
			score = curve
			if curve > MAX_CURVE or not is_visible_from_afar(track, at):
				continue
		if kind in URBAN and not track.segments[at].has("street"):
			score += 100.0
		if earthy and not RoadSurface.is_earth(track.segments[at]):
			score += 10.0
		if score < best_score:
			best_score = score
			best = at
	# Nas cidades com ruas, o que é da rua não sobra para fora delas.
	if best_score >= 100.0 and track.segments.any(func(seg): return seg.has("street")):
		return -1
	return best


## Dá para ver o segmento [param at] de [constant SIGHT] segmentos atrás, sem um
## morro na frente.
static func is_visible_from_afar(track: Track, at: int) -> bool:
	var from := at - SIGHT
	var eye: float = track.segments[from].y1 + RoadRenderer.CAMERA_HEIGHT
	var goal: float = track.segments[at].y1
	for k in range(1, SIGHT):
		if track.segments[from + k].y1 > lerpf(eye, goal, k / float(SIGHT)):
			return false
	return true


## Desenha no chão as manchas e os buracos do segmento.
static func draw_ground(road: RoadRenderer, item: Dictionary, fog: float, light: float) -> void:
	var count := road._track.segments.size()
	for hazard: Dictionary in item.seg.hazards:
		if is_solid(hazard.kind) or hazard.kind in [MANHOLE, LID, BUMP]:
			continue
		var row := posmod(item.seg.index - hazard.index, count)
		if hazard.kind == POTHOLE:
			Pothole.draw(road, item, hazard, row, fog, light)
			continue
		if hazard.kind == WASHBOARD:
			_draw_ripples(road, item, hazard, row, fog, light)
			continue
		var near := _outline(hazard, row)
		var far := _outline(hazard, row + 1)
		var color := road.lit(hazard.kind, fog, light)
		if hazard.kind == "sand_drift" and item.seg.get("surface", "") == "sand":
			color = road.lit("sand_mark", fog, light)  # Areia fofa numa pista de areia.
		_blob(road, item, hazard.x, near, far, Color(color, PATCH_ALPHA))
		if hazard.kind == "puddle":
			_blob(road, item, hazard.x - 0.04, near * 0.6, far * 0.6, color.lightened(0.18))
		elif hazard.kind == "bog":
			# Sulcos fundos e a água que ficou neles.
			_blob(road, item, hazard.x, near * 0.72, far * 0.72, color.darkened(0.3))
			for pool: Array in BOG_POOLS:
				var wide := Vector2(_pool_half(pool, row), _pool_half(pool, row + 1))
				if wide != Vector2.ZERO:
					var shine := road.lit("puddle", fog, light).lerp(color, 0.45)
					var edges := [Vector2(wide.x, wide.x * 0.7), Vector2(wide.y, wide.y * 0.7)]
					_blob(road, item, hazard.x + pool[0], edges[0], edges[1], shine)
		elif hazard.kind == LANDSLIDE:
			_draw_clods(road, item, hazard, row, color)
		elif hazard.kind == "mud":
			_blob(road, item, hazard.x + 0.03, near * 0.55, far * 0.55, color.darkened(0.2))


## Torrões e raízes na terra da barreira, mais juntos do lado do barranco.
static func _draw_clods(
	road: RoadRenderer, item: Dictionary, hazard: Dictionary, row: int, color: Color
) -> void:
	var out := signf(hazard.x)
	var reach := _outline(hazard, row)
	_blob(road, item, hazard.x + out * 0.12, reach * 0.7, reach * 0.7, color.darkened(0.14))
	for i in 9:
		var roll := RoadPaint.roll(hazard.index + row, i, 91)
		var x: float = hazard.x - out * hazard.half * (1.15 - 2.0 * sqrt(roll))
		var half := 0.012 + 0.03 * RoadPaint.roll(hazard.index + row, i, 92)
		var t := 0.7 * RoadPaint.roll(hazard.index + row, i, 93)
		if absf(x) > EDGE - half:
			continue
		var tall := {"p1": RoadPatches.point_at(item, t), "p2": RoadPatches.point_at(item, t + 0.3)}
		var top := {
			"p1": RoadPatches.point_at(item, t + 0.14), "p2": RoadPatches.point_at(item, t + 0.3)
		}
		road.strip(tall, x - half, x + half, x - half * 0.6, x + half * 0.6, color.darkened(0.35))
		road.strip(top, x - half, x + half, x - half * 0.6, x + half * 0.6, color.lightened(0.18))


## Costela de vaca: ondas curtas atravessadas, claras em cima e escuras no vão.
static func _draw_ripples(
	road: RoadRenderer, item: Dictionary, hazard: Dictionary, row: int, fog: float, light: float
) -> void:
	var id: String = item.seg.get("surface", "dirt")
	if not RoadSurface.is_earth(item.seg):
		id = "dirt"
	var dark := road.lit(id + "_mark", fog, light).darkened(0.18)
	var bright := road.lit(id + "_light", fog, light).lightened(0.14)
	var near := _outline(hazard, row)
	var far := _outline(hazard, row + 1)
	for i in RIPPLES:
		var t := float(i) / RIPPLES
		for part: Array in [[t, t + 0.28, dark], [t + 0.28, t + 0.46, bright]]:
			var piece := {
				"p1": RoadPatches.point_at(item, part[0]), "p2": RoadPatches.point_at(item, part[1])
			}
			_blob(road, piece, hazard.x, near.lerp(far, part[0]), near.lerp(far, part[1]), part[2])


## Meia largura da poça [param pool] do atoleiro na borda [param row]: some nas pontas.
static func _pool_half(pool: Array, row: int) -> float:
	return pool[3] * maxf(0.0, sin(PI * clampf((row - pool[1]) / float(pool[2]), 0.0, 1.0)))


static func _blob(
	road: RoadRenderer, item: Dictionary, x: float, near: Vector2, far: Vector2, color: Color
) -> void:
	road.strip(
		item,
		clampf(x - near.x, -EDGE, EDGE),
		clampf(x + near.y, -EDGE, EDGE),
		clampf(x - far.x, -EDGE, EDGE),
		clampf(x + far.y, -EDGE, EDGE),
		color
	)


## Meia largura da mancha para cada lado na borda [param row]: uma elipse com
## o contorno irregular, sempre o mesmo.
static func _outline(hazard: Dictionary, row: int) -> Vector2:
	var t: float = 2.0 * row / hazard.size - 1.0
	var width: float = hazard.half * sqrt(maxf(0.0, 1.0 - t * t))
	var h := absi(hash(hazard.index * 31 + row))
	return Vector2(width * (0.8 + h % 20 * 0.01), width * (0.8 + h / 20 % 20 * 0.01))


## Desenha em pé, na pista, os bichos e as coisas do segmento.
static func draw_solids(road: RoadRenderer, item: Dictionary, px_per_unit: float) -> void:
	if item.p1.y > item.clip + 1.0:
		return
	for hazard: Dictionary in item.seg.hazards:
		var x: float = item.p1.x + item.p1.w * hazard.x
		if hazard.kind == MANHOLE and item.seg.index == hazard.index:
			# O galho fica fincado atrás da borda, sem tapar o buraco.
			var branch := Vector2(x - 200.0 * px_per_unit, item.p1.y - 120.0 * px_per_unit)
			SceneryCatalog.draw(road, "warning_branch", branch.x, branch.y, px_per_unit)
			SceneryCatalog.draw(road, MANHOLE, x, item.p1.y, px_per_unit)
		if hazard.kind == LID:
			var jump := DrainSpill.rattle(road, road._track.flood, hazard.index) * px_per_unit
			SceneryCatalog.draw(road, LID, x, item.p1.y - jump, px_per_unit)
		if not is_solid(hazard.kind) or hazard.has("gone"):
			continue
		var left: bool = hazard.get("dir", 1.0) < 0.0
		var ground: float = item.p1.y
		if hazard.get("scared", 0.0) > 0.0 and absf(hazard.x) < VERGE:
			ground -= absf(sin(hazard.gait * TAU)) * HOP * px_per_unit
		SceneryCatalog.draw(road, hazard.kind, x, ground, px_per_unit, left, pose(hazard))
