class_name RoadBonus
extends RefCounted
## Bônus sobre a pista: carga de nitro, moedas e faixa de turbo.
##
## Como na referência, só os jogadores pegam. Nitro e moeda somem até o fim da
## corrida quando alguém pega; a faixa de turbo fica e vale em toda volta.
##
## [method install] guarda em `bonus` de cada segmento os bônus que tocam nele:
## Dictionaries com `kind`, `index` (segmento em que começa), `x` (posição
## lateral, em meias larguras) e `taken`. A faixa de turbo ocupa
## [constant PAD_LENGTH] segmentos e aparece em todos eles.

enum Kind { NITRO, MONEY, TURBO }

const COIN_VALUE := 500  ## Dinheiro de cada moeda (só no campeonato).
const LANES: Array[float] = [-0.75, -0.25, 0.25, 0.75]
const REACH := 0.24  ## Distância lateral do meio do carro em que o bônus é pego.
const PAD_LENGTH := 9
const PAD_HALF_WIDTH := 0.2
const FIRST := 70  ## Segmentos livres depois da largada.
const LAST := 140  ## Segmentos livres no fim da volta, onde fica o grid.
const GAP := 60  ## Distância mínima entre dois grupos de bônus.
const COIN_GAP := 9  ## Segmentos entre as moedas de uma fila.
const COINS := [4, 6]  ## Moedas por fila.
const SECOND_NITRO := 0.4  ## Chance de a pista ter duas cargas.
const TURBO_AHEAD := 200  ## Segmentos que o turbo percorre: melhor sem curva.
const HAZARD_ROOM := 6  ## Segmentos livres de obstáculo antes e depois do bônus.
const TRIES := 14  ## Lugares sorteados; fica o de pista mais reta.

const SHEET_PATH := "res://assets/sprites/bonus.png"
const CELL := 48
const FRAMES := 8
const SPIN_FPS := 10.0
## Tamanho do desenho (o quadro inteiro) e altura do chão, em unidades de mundo.
const SIZE := [430.0, 300.0, 330.0]
const FLOAT := 70.0
const BOB := 24.0
const PAD_BASE := Color("2a1a1e")
const PAD_EDGE := Color("ff8a1c")
const PAD_LIGHT := Color("ffe14d")
const PAD_DARK := Color("c23a18")
## Cor de cada bônus nas faíscas de quando é pego, do claro ao escuro.
const SPARKLE := [
	[Color("ffffff"), Color("bfe6ff"), Color("3fa9ff")],
	[Color("ffffff"), Color("ffe14d"), Color("f4b224")],
	[Color("ffffff"), Color("ffe14d"), Color("ff8a1c")],
]

static var _texture: Texture2D
static var _silhouette: Texture2D


## Espalha os bônus de uma corrida, sempre iguais para a mesma pista, e tira
## os que houver. Sem [param with_money] (corrida rápida) não há moedas.
static func install(track: Track, with_money: bool) -> void:
	clear(track)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(track.track_name) + track.segments.size()
	var used: Array[Vector2i] = []  # [começo, comprimento] de cada grupo.
	var at := _pick_place(track, rng, used, PAD_LENGTH, TURBO_AHEAD)
	if at >= 0:
		add(track, Kind.TURBO, at, _lane(rng, track, at, PAD_LENGTH))
	for i in 2 if rng.randf() < SECOND_NITRO else 1:
		at = _pick_place(track, rng, used, 1, 1)
		if at >= 0:
			add(track, Kind.NITRO, at, _lane(rng, track, at, 1))
	if not with_money:
		return
	var coins := rng.randi_range(COINS[0], COINS[1])
	var length := (coins - 1) * COIN_GAP + 1
	at = _pick_place(track, rng, used, length, length)
	if at >= 0:
		var x := _lane(rng, track, at, length)
		for i in coins:
			add(track, Kind.MONEY, at + i * COIN_GAP, x)


static func clear(track: Track) -> void:
	for seg in track.segments:
		seg.erase("bonus")


static func add(track: Track, kind: Kind, index: int, x: float) -> void:
	var item := {"kind": kind, "index": index, "x": x, "taken": false}
	for i in PAD_LENGTH if kind == Kind.TURBO else 1:
		var seg := track.segments[(index + i) % track.segments.size()]
		if not seg.has("bonus"):
			seg["bonus"] = []
		seg.bonus.append(item)


## Todos os bônus da pista, cada um uma vez.
static func all(track: Track) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for seg in track.segments:
		for item: Dictionary in seg.get("bonus", []):
			if item.index == seg.index:
				items.append(item)
	return items


## Entrega a [param racer] os bônus entre a posição do tique anterior e a
## atual (a toda, o carro anda mais de um segmento por tique).
static func collect(track: Track, racer: Racer) -> void:
	if racer.car.is_tumbling():
		return
	var length := track.length()
	var now := racer.z(length)
	var moved := fposmod(now - racer.render_z(0.0, length), length)
	if moved > length / 2.0:
		moved = 0.0  # Recuou (batida).
	var count := track.segments.size()
	var last := floori(now / Track.SEGMENT_LENGTH)
	for i in range(floori((now - moved) / Track.SEGMENT_LENGTH), last + 1):
		for item: Dictionary in track.segments[posmod(i, count)].get("bonus", []):
			if not item.taken and absf(item.x - racer.car.x) < REACH:
				_give(item, racer)


static func _give(item: Dictionary, racer: Racer) -> void:
	match item.kind:
		Kind.NITRO:
			if not racer.car.add_nitro_charge():
				return  # Já está cheio: a garrafa fica para outra volta.
		Kind.MONEY:
			racer.money += COIN_VALUE
		Kind.TURBO:
			if not racer.car.start_turbo():
				return
	item.taken = item.kind != Kind.TURBO
	racer.last_bonus = item.kind
	racer.bonus_count += 1


## Sorteia uma faixa sem obstáculo nos [param size] segmentos do grupo.
static func _lane(rng: RandomNumberGenerator, track: Track, at: int, size: int) -> float:
	var free := LANES.filter(
		func(x):
			return RoadHazard.ahead(track, at - HAZARD_ROOM, size + 2 * HAZARD_ROOM, x).is_empty()
	)
	var lanes: Array = LANES if free.is_empty() else free
	return lanes[rng.randi_range(0, lanes.size() - 1)]


## Sorteia lugares para um grupo de [param size] segmentos, longe dos que já
## existem, e devolve o que tem a pista mais reta pelos próximos
## [param ahead] segmentos (-1 se não couber).
static func _pick_place(
	track: Track, rng: RandomNumberGenerator, used: Array[Vector2i], size: int, ahead: int
) -> int:
	var last := track.segments.size() - LAST - size
	if last < FIRST:
		return -1
	var best := -1
	var best_curve := INF
	for i in TRIES:
		var at := rng.randi_range(FIRST, last)
		if used.any(func(g: Vector2i): return at < g.x + g.y + GAP and g.x < at + size + GAP):
			continue
		var curve := 0.0
		for k in range(0, ahead, 5):
			curve += absf(track.segments[(at + k) % track.segments.size()].curve)
		if curve < best_curve:
			best_curve = curve
			best = at
	if best >= 0:
		used.append(Vector2i(best, size))
	return best


## Desenha o bônus flutuando sobre o ponto do chão ([param cx], [param ground]).
## [param k] converte unidades de mundo em pixels e [param time] move a animação.
static func draw(
	ci: CanvasItem, item: Dictionary, cx: float, ground: float, k: float, time: float
) -> void:
	var size: float = SIZE[item.kind] * k
	if size < 2.0:
		return
	if _texture == null:
		_load()
	CarSprite.ensure_filter(ci)
	var phase: float = time + item.index * 0.13
	var shadow := Rect2(cx - size * 0.3, ground - size * 0.04, size * 0.6, maxf(1.0, size * 0.08))
	ci.draw_rect(shadow, Color(0, 0, 0, 0.35))
	var bottom := ground - (FLOAT + BOB * sin(phase * 4.0)) * k
	var dest := Rect2(cx - size / 2.0, bottom - size, size, size)
	if size >= CELL * 0.5:
		dest.position = dest.position.round()
	var frame := int(phase * SPIN_FPS) % FRAMES
	var src := Rect2(frame * CELL, item.kind * CELL, CELL, CELL)
	ci.draw_texture_rect_region(_texture, dest, src)
	# Brilha no escuro: só metade da neblina e da noite cobre o bônus.
	if Tint.amount > 0.0:
		var fog := Color(Tint.color, CarSprite.safe_alpha(Tint.amount * 0.5))
		ci.draw_texture_rect_region(_silhouette, dest, src, fog)


static func _load() -> void:
	var img := (load(SHEET_PATH) as Texture2D).get_image()
	img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	_texture = ImageTexture.create_from_image(img)
	_silhouette = CarSprite.silhouette_texture(_texture)
