class_name SkyClouds
extends RefCounted
## Nuvens do céu nublado, em pixel art: duas fileiras, a do fundo menor e mais
## perto do horizonte, que andam devagar e acompanham as curvas.
##
## O campo `clouds` do clima (`data/weather.json`) diz quanto do céu elas cobrem. Cada
## nuvem é um cacho de bolas que nascem uma a uma e crescem conforme a cobertura
## sobe, então na mudança de clima dá para vê-las se formando, ou se desfazendo
## quando o tempo abre. Cada fileira é uma imagem que se repete na horizontal,
## refeita só quando a cobertura ou a luz muda.

const TILE := 512  ## Largura da fileira, em pixels do jogo.
const STEPS := 72.0  ## Passos da formação: uma imagem nova em cada um.
const GROWTH := 0.45  ## Parte da cobertura que uma nuvem leva para crescer.
const PUFFS := [9, 15]
## [quantas, altura no céu de, até, raio de, até, paralaxe, pixels por segundo].
const ROWS := [
	[19, 0.62, 0.88, 4.0, 8.0, 0.18, 0.7],
	[17, 0.14, 0.58, 8.0, 16.0, 0.3, 1.6],
]
const CLOUDS_PER_FRAME := 2  ## Nuvens pintadas por quadro ao refazer as fileiras.
const MIN_COVER := 0.02
const MASK := 128  ## Lado das máscaras: cabe a maior bola na definição mais alta.

static var _discs := {}  ## {raio: máscara}.

var _seed := 0
var _key := ""
var _frame := ""  ## Tamanho e definição das imagens prontas.
var _job := {}  ## Imagens sendo refeitas.
var _tiles: Array[ImageTexture] = []


## Cada semente dá um céu com outras nuvens.
func sow(seed_value: int) -> void:
	if seed_value != _seed:
		_seed = seed_value
		_frame = ""


## As nuvens do céu da corrida, com o clima e a luz do momento.
func draw_on_road(road: RoadRenderer, at: Vector2, size: Vector2, shift: float) -> void:
	var detail := PixelDetail.factor
	draw(road, at, size, road.clouds, road.palette, shift, road.anim_time, detail)


## Desenha as nuvens num céu de [param size] pixels a partir de [param at].
## [param cover] vai de 0 a 1; [param shift] é o deslocamento do fundo, em pixels, e
## [param detail] o fator da definição ([PixelDetail]).
func draw(
	ci: CanvasItem,
	at: Vector2,
	size: Vector2,
	cover: float,
	palette: Dictionary,
	shift: float,
	time: float,
	detail := 1
) -> void:
	if cover < MIN_COVER:
		return
	cover = ceilf(cover * STEPS) / STEPS
	var tones := tones_for(palette)
	var frame := "%d|%d" % [int(size.y), detail]
	var key := "%s|%.3f|%s" % [frame, cover, tones]
	if _tiles.is_empty() or frame != _frame:
		_frame = frame
		_key = key
		_bake(int(size.y), cover, tones, detail)
	elif not _job.is_empty():
		_work(CLOUDS_PER_FRAME)
	elif key != _key:
		_key = key
		_plan(int(size.y), cover, tones, detail)
	for i in ROWS.size():
		var tile := _tiles[i]
		var width := tile.get_width()
		var x := -fposmod(shift * ROWS[i][5] + time * ROWS[i][6] * detail, width)
		while x < size.x:
			var left := maxf(-x, 0.0)
			var part := Rect2(left, 0, minf(width - left, size.x - maxf(x, 0.0)), tile.get_height())
			ci.draw_texture_rect_region(
				tile, Rect2(at + Vector2(maxf(x, 0.0), 0).round(), part.size), part
			)
			x += width


## Sombra, corpo e topo iluminado das nuvens, com as cores do céu do momento.
static func tones_for(palette: Dictionary) -> Array[Color]:
	var low: Color = palette.sky_horizon
	var high: Color = palette.sky_top
	var grey := low.lerp(Color(low.v, low.v, low.v), 0.55)
	return [
		high.lerp(grey, 0.45).lerp(Color(high.v, high.v, high.v), 0.3),
		grey.lerp(high, 0.12),
		grey.lightened(0.38 * grey.v),
	]


## Refaz as fileiras de uma vez.
func _bake(height: int, cover: float, tones: Array[Color], detail: int) -> void:
	_plan(height, cover, tones, detail)
	while not _job.is_empty():
		_work(CLOUDS_PER_FRAME)


## Prepara as imagens novas, que [method _work] pinta aos poucos para a corrida não
## engasgar.
func _plan(height: int, cover: float, tones: Array[Color], detail: int) -> void:
	_job = {"images": [], "clouds": [], "detail": detail}
	for i in ROWS.size():
		var img := Image.create(TILE * detail, maxi(height, 1), false, Image.FORMAT_RGBA8)
		_job.images.append(img)
		var paints: Array[Image] = []
		for tone in tones:
			var paint := Image.create(MASK, MASK, false, Image.FORMAT_RGBA8)
			# As do fundo somem um pouco no céu.
			paint.fill(tone.lerp(tones[1], 0.4) if i == 0 else tone)
			paints.append(paint)
		for cloud in _clouds(i, height / float(detail)):
			var growth := growth_of(cloud.birth, cover)
			if growth > 0.0:
				_job.clouds.append([img, cloud, growth, paints])


## Pinta [param count] nuvens; com todas prontas, troca as fileiras.
func _work(count: int) -> void:
	for i in count:
		if _job.clouds.is_empty():
			_tiles.clear()
			for img: Image in _job.images:
				_tiles.append(ImageTexture.create_from_image(img))
			_job = {}
			return
		var next: Array = _job.clouds.pop_back()
		_paint(next[0], next[1], next[2], next[3], _job.detail)


## Tamanho (0 a 1) de uma nuvem que nasce com a cobertura em [param birth].
static func growth_of(birth: float, cover: float) -> float:
	return clampf((cover - birth) / GROWTH, 0.0, 1.0)


## Nuvens da fileira [param row]: lugar, quando nascem e as bolas de cada uma.
func _clouds(row: int, height: float) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d nuvens %d" % [_seed, row])
	var spec: Array = ROWS[row]
	var count: int = spec[0]
	# Nas telas baixas (tela dividida, painel) as nuvens encolhem junto.
	var scale := clampf(height / 112.0, 0.5, 1.2)
	var order := range(count)
	for i in range(count - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var held: int = order[i]
		order[i] = order[k]
		order[k] = held
	var out: Array[Dictionary] = []
	for i in count:
		var puffs := []
		var amount := rng.randi_range(PUFFS[0], PUFFS[1])
		var radius := rng.randf_range(spec[3], spec[4]) * scale
		var half := radius * rng.randf_range(1.5, 2.6)
		for p in amount:
			# As do meio são maiores e nascem antes.
			var side := (p + rng.randf()) / amount * 2.0 - 1.0
			var big := (1.0 - 0.55 * side * side) * rng.randf_range(0.65, 1.0)
			(
				puffs
				. append(
					{
						"x": side * half,
						"y": -radius * big * rng.randf_range(0.3, 0.8),
						"r": radius * big,
						"wait": clampf(absf(side) * 0.45 + rng.randf() * 0.2, 0.0, 0.6),
					}
				)
			)
		(
			out
			. append(
				{
					"x": (i + rng.randf_range(0.1, 0.9)) * TILE / count,
					"base": rng.randf_range(spec[1], spec[2]) * height,
					"birth": (1.0 - GROWTH) * order[i] / float(count),
					"puffs": puffs,
				}
			)
		)
	return out


## Uma nuvem: a sombra embaixo, o corpo e o topo claro, com a base reta.
static func _paint(
	img: Image, cloud: Dictionary, growth: float, paints: Array[Image], detail: int
) -> void:
	for tone in paints.size():
		for puff: Dictionary in cloud.puffs:
			var size := smoothstep(puff.wait, 1.0, growth)
			var r := float(puff.r) * size
			if r < 1.0:
				continue
			var at := Vector2(cloud.x + puff.x * (0.5 + 0.5 * growth), cloud.base + puff.y * size)
			if tone == 1:
				at.y -= r * 0.2
				r *= 0.94
			elif tone == 2:
				at -= Vector2(r * 0.12, r * 0.4)
				r *= 0.78
			_disc(img, paints[tone], at * detail, roundi(r * detail), int(cloud.base * detail))


## Bola cheia de raio [param r], cortada em [param floor_y] e repetida na emenda.
static func _disc(img: Image, paint: Image, at: Vector2, r: int, floor_y: int) -> void:
	r = mini(r, MASK / 2 - 1)
	if r < 1:
		return
	var left := posmod(roundi(at.x) - r, img.get_width())
	var top := roundi(at.y) - r
	var side := r * 2 + 1
	var high := mini(side, floor_y - top)
	if high <= 0:
		return
	var mask := _mask(r)
	for x: int in [left, left - img.get_width()]:
		if x + side > 0:
			img.blit_rect_mask(paint, mask, Rect2i(0, 0, side, high), Vector2i(x, top))


static func _mask(r: int) -> Image:
	if not _discs.has(r):
		var img := Image.create(MASK, MASK, false, Image.FORMAT_LA8)
		for y in r * 2 + 1:
			var half := int(sqrt(maxf((r + 0.4) * (r + 0.4) - (y - r) * (y - r), 0.0)))
			img.fill_rect(Rect2i(r - half, y, half * 2 + 1, 1), Color.WHITE)
		_discs[r] = img
	return _discs[r]
