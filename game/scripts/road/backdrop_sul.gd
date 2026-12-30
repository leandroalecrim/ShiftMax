class_name BackdropSul
extends BackdropRegion
## Fundos das corridas do Sul: as Cataratas, o lago e a catedral de Londrina, o
## Marumbi e a ponte de Morretes, a estufa do Jardim Botânico, os espigões de
## Balneário Camboriú, as araucárias de São Joaquim, o enxaimel e o
## moinho de Joinville, a ponte Hercílio Luz, os penhascos e balões de Torres,
## os casarões do pampa, a igreja de pedra da serra e o Gasômetro no Guaíba.

const STYLES := [
	"cataratas",
	"lago_igapo",
	"marumbi",
	"jardim_botanico",
	"camboriu",
	"serra_catarinense",
	"enxaimel",
	"hercilio_luz",
	"guarita",
	"pampa",
	"serra_gaucha",
	"gasometro"
]
const SERRA := Color("4a7f5c")
const BASALT := Color("7d6656")
const FOAM := Color("f2fafa")


func _pair(style: String) -> Array[BackdropCanvas]:
	var out: Array[BackdropCanvas] = []
	match style:
		"cataratas":
			out = [_great_falls(), _misty_forest()]
		"lago_igapo":
			out = [_waterfront(50), _lake_cathedral()]
		"marumbi":
			out = [_granite_massif(), _iron_bridge()]
		"jardim_botanico":
			out = [_waterfront(50), _greenhouse()]
		"camboriu":
			out = [_needle_towers(), _ferris_beach()]
		"serra_catarinense":
			out = [_highland_range(), _highland_pines()]
		"enxaimel":
			out = [_range(48, SERRA), _windmill_town()]
		"hercilio_luz":
			out = [_island_city(), _suspension_bridge()]
		"guarita":
			out = [_sea_cliffs(), _dune_strip()]
		"pampa":
			out = [_grassland(), _mansions()]
		"serra_gaucha":
			out = [_range(44, SERRA), _stone_church()]
		_:
			out = [_waterfront(48), _power_station()]
	return out


# --- Paraná -------------------------------------------------------------------


## Paredão em dois degraus com dezenas de quedas e a névoa embaixo.
func _great_falls() -> BackdropCanvas:
	var h := 62
	var img := _image(h)
	var edge := _wave([1, 2, 5])
	var veil := _wave([9, 14, 23])
	var step := _wave([3, 7])
	for x: float in _span(0, W):
		var top := h - 44 - _cut(_at(edge, x) * 8.0)
		var ledge := h - 20 - _cut(_at(step, x) * 8.0)
		var falling := _at(veil, x) > 0.4
		for y: float in _span(top, h):
			var c := BASALT if _mod(_cut(y / 3.0) + _cut(x / 7.0), 3) > 0 else BASALT.darkened(0.2)
			if falling and y > top + 1:
				c = FOAM if _mod(x * 5 + _cut(y / 5.0), 4) > 0 else Color("c4dce4")
				if y > ledge and y < ledge + 3 and floori(x) % 5 < 2:
					c = BASALT.darkened(0.1)
			elif y >= ledge and y < ledge + 4:
				c = LEAF
			_dot(img, x, y, _look.tone(c, 0.14))
		if not falling:
			_fill(img, x, top - 1, _px, 4, _look.tone(LEAF, 0.14))
	var x := 0
	while x < W:
		var r := _rng.randi_range(2, 4)
		if veil[x] < 0.38:
			_crown(img, x, h - 45 - int(edge[x] * 8.0) - r, r, JUNGLE, 0.2)
		x += _rng.randi_range(4, 7)
	# Arco-íris sobre a névoa.
	var hues: Array[Color] = [Color("e86a6a"), Color("f0d060"), Color("6ac08a"), Color("6a9ae0")]
	for i in 220:
		var a := PI * i / 219.0
		for k in 4:
			var at := Vector2i(256 + int(cos(a) * (52 - k)), h - 8 - int(sin(a) * (38 - k)))
			if at.y < h and (at.x + at.y) % 2 == 0:
				_put(img, at.x, at.y, _look.tone(hues[k], 0.1))
	for i in 260:
		var y := h - 1 - int(absf(_rng.randfn(0.0, 5.0)))
		Backdrop.draw_wave(img, _rng.randi() % W, y, _rng.randi_range(3, 9), _look.tone(FOAM, 0.2))
	return img


func _misty_forest() -> BackdropCanvas:
	var h := 20
	var img := _image(h)
	_canopy(img, 9, 17, JUNGLE, 0.0)
	for i in 6:
		_coconut(img, i * 86 + _rng.randi_range(0, 40), h - 6, 11)
	return img


## Lago represado com a catedral de telhado em triângulos na margem.
func _lake_cathedral() -> BackdropCanvas:
	var h := 38
	var img := _image(h)
	_flow(img, h - 7, 7, Color("4f98b4"))
	_fill(img, 0, h - 9, W, 2, _look.tone(Color("a8553a")))
	_shore_trees(img, h - 9, 11)
	for left: int in [96, 352]:
		var white := _look.tone(Color("f4f2ea"))
		var shade := _look.tone(Color("b8b8b4"))
		var glass := _look.tone(Color("4a7ab0"))
		for fold in 5:
			var cx := left + fold * 11
			var tall := 26 - absi(fold - 2) * 4
			for i in tall:
				var half := (tall - i) * 7 / tall
				_fill(img, cx - half, h - 9 - i, half, 1, white)
				_fill(img, cx, h - 9 - i, half + 1, 1, shade)
				if half > 3 and i > 2:
					_fill(img, cx - 1, h - 9 - i, 2, 1, glass)
		_fill(img, left + 22, h - 38, 1, 5, _look.tone(Color("5a6068")))
		_fill(img, left + 20, h - 37, 5, 1, _look.tone(Color("5a6068")))
	return img


## Copas redondas com tronco, da margem até [param bottom].
func _shore_trees(img: BackdropCanvas, bottom: int, tall: int) -> void:
	var x := 3
	while x < W:
		var r := _rng.randi_range(3, 4)
		_fill(img, x, bottom - tall + 4, 1, tall - 4, _look.tone(WOOD))
		_crown(img, x, bottom - tall + _rng.randi_range(0, 3) + 2, r, LEAF, 0.0)
		x += _rng.randi_range(7, 15)


## Pico do Marumbi: blocos de granito com mata até o ombro da pedra.
func _granite_massif() -> BackdropCanvas:
	var h := 66
	var img := _image(h)
	_ridge(img, _wave([1, 3, 5]), 20, 20, SERRA.lightened(0.1), 0.4)
	var rough := _wave([11, 19, 31])
	for x: float in _span(0, W):
		var tall := 0.0
		# centro, meia largura, altura
		for peak: Array in [
			[150, 60, 46], [205, 44, 63], [250, 50, 52], [310, 60, 40], [440, 90, 36]
		]:
			var u := absf(x - float(peak[0])) / float(peak[1])
			tall = maxf(tall, float(peak[2]) * (1.0 - pow(minf(u, 1.0), 2.4)))
		tall += _at(rough, x) * 4.0 - 2.0
		var foot := 26 + _cut(_at(rough, x * 3) * 16.0)
		for y: float in _span(h - _cut(tall), h):
			var up := h - y
			var c := Color("8c8a84") if _at(rough, x + _cut(y / 2.0)) > 0.45 else Color("6c6c6a")
			if up < foot:
				c = SERRA if _mod(x + y, 3) > 0 else SERRA.darkened(0.16)
			elif up > tall - 2:
				c = Color("b0aca2")
			_dot(img, x, y, _look.tone(c, 0.24))
	return img


## Rio de pedras, casas coloridas e a ponte de ferro em arcos.
func _iron_bridge() -> BackdropCanvas:
	var h := 32
	var img := _image(h)
	_canopy_low(img, 22)
	var x := 0
	while x < W:
		var w := _rng.randi_range(13, 20)
		_house(img, x, h - 18, w, 11, HOUSES[_rng.randi() % HOUSES.size()], 0.0)
		x += w + _rng.randi_range(1, 14)
	_flow(img, h - 7, 7, Color("5a9a94"))
	for i in 46:
		var at := Vector2i(_rng.randi() % W, _rng.randi_range(h - 6, h - 2))
		_fill(img, at.x, at.y, _rng.randi_range(2, 4), 1, _look.tone(Color("8a8c86")))
	var iron := _look.tone(Color("d8dcd8"))
	var dark := _look.tone(Color("4a5450"))
	for left: int in [60, 316]:
		for span in 3:
			for i in 33:
				var px := left + span * 33 + i
				var rise := int(10.0 * sin(PI * i / 32.0))
				_fill(img, px, h - 9 - rise, 1, 2, iron)
				if i % 4 == 0:
					_fill(img, px, h - 9 - rise, 1, rise + 1, iron)
			_fill(img, left + span * 33, h - 8, 3, 8, _look.tone(Color("9a948a")))
		_fill(img, left, h - 8, 100, 2, iron)
		_fill(img, left, h - 6, 100, 1, dark)
	return img


## Estufa de três cúpulas, jardim em desenhos e araucárias.
func _greenhouse() -> BackdropCanvas:
	var h := 40
	var img := _image(h)
	_fill(img, 0, h - 8, W, 8, _look.tone(Color("6ab04e")))
	var x := 6
	while x < W:
		if absi(posmod(x, 256) - 128) > 52:
			_araucaria(img, x, h - 7, _rng.randi_range(19, 28))
		x += _rng.randi_range(15, 30)
	for i in range(0, W, 9):
		var bloom: Color = [Color("e2485a"), Color("f2c838"), Color("f4f0f0")][i / 9 % 3]
		_fill(img, i, h - 4, 7, 2, _look.tone(Color("2f7a3c")))
		_fill(img, i + 1, h - 5, 5, 1, _look.tone(bloom))
	var glass := _look.tone(Color("cfeaf0"))
	var bright := _look.glow(Backdrop.WINDOW_LIT).lerp(glass, 0.35 if _look.night > 0.3 else 1.0)
	var iron := _look.tone(Color("f8f8f4"))
	var line := _look.tone(Color("7aa0a8"))
	for left: int in [88, 344]:
		# deslocamento, largura, base, flecha da cúpula
		for dome: Array in [[0, 30, 9, 8], [50, 30, 9, 8], [25, 30, 14, 13]]:
			var w: int = dome[1]
			for px: float in _span(0, w):
				var u := (px + 0.5) / w * 2.0 - 1.0
				var tall := _cut(dome[2]) + _cut(dome[3] * sqrt(1.0 - u * u))
				var at: float = left + dome[0] + px
				_fill(img, at, h - 7 - tall, _px, tall, line if fmod(px, 5.0) == 0.0 else bright)
				_fill(img, at, h - 8 - tall, _px, 2, iron)
			for y: float in _span(4, _cut(dome[2]) + 1, 4):
				_fill(img, left + dome[0], h - 7 - y, w, 1, line)
	return img


# --- Santa Catarina -----------------------------------------------------------


## Espigões muito altos e finos, colados na praia.
func _needle_towers() -> BackdropCanvas:
	var h := 72
	var img := _image(h)
	_ridge(img, _wave([1, 2, 4]), 14, 14, SERRA, 0.36)
	for row in 2:
		var x := 0
		while x < W:
			var w := _rng.randi_range(7, 12)
			var tall := _rng.randi_range(30, 68) if row == 0 else _rng.randi_range(18, 38)
			var haze := 0.3 if row == 0 else 0.1
			var wall := TOWERS[_rng.randi() % TOWERS.size()]
			_fill(img, x, h - tall, w, tall, _look.tone(wall, haze))
			_fill(img, x + w - 2, h - tall, 2, tall, _look.tone(wall.darkened(0.25), haze))
			_fill(img, x + 2, h - tall - 3, w - 4, 3, _look.tone(wall.darkened(0.1), haze))
			if tall > 56:
				_fill(img, x + w / 2, h - tall - 4, 1, 4, _look.tone(Color("8a949c"), haze))
			for y in range(h - tall + 2, h - 2, 3):
				for px in range(1, w - 2, 2):
					var lit := _rng.randf() < 0.6 * _look.night
					var pane := (
						_look.glow(Backdrop.WINDOW_LIT)
						if lit
						else _look.tone(Color("5a86a4"), haze)
					)
					if _detail > 1:
						_fill(img, x + px, y - _px, 1, 1.0 + _px, pane)
						_fill(img, x + px, y - _px, 1, _px, pane.darkened(0.2))
						_fill(
							img,
							x + px,
							y + 1,
							1.0 + _px,
							_px,
							_look.tone(wall.lightened(0.3), haze)
						)
					else:
						_put(img, x + px, y, pane)
			x += w + _rng.randi_range(0, 3 if row == 0 else 12)
	return img


## Mar, areia, guarda-sóis e a roda-gigante.
func _ferris_beach() -> BackdropCanvas:
	var h := 48
	var img := _image(h)
	_flow(img, h - 11, 5, Color("2f9ab4"))
	_fill(img, 0, h - 7, W, 1, _look.tone(FOAM))
	_fill(img, 0, h - 6, W, 6, _look.tone(Color("ecd9a8")))
	var x := 2
	while x < W:
		var c: Color = [Color("e2483c"), Color("f2c838"), Color("3a8ad0"), Color("f4f4f0")][
			_rng.randi() % 4
		]
		_fill(img, x, h - 6, 7, 1, _look.tone(c))
		_fill(img, x + 1, h - 7, 5, 1, _look.tone(c.lightened(0.2)))
		_fill(img, x + 3, h - 5, 1, 4, _look.tone(Color("d8d2c4")))
		x += _rng.randi_range(9, 24)
	var steel := _look.tone(Color("f4f6f6"))
	var cabins: Array[Color] = [Color("e2483c"), Color("f2c838"), Color("3a8ad0"), Color("3aa070")]
	for cx: int in [120, 376]:
		var cy := h - 27
		if _detail > 1:
			_fine_wheel(img, Vector2(cx, cy), steel)
			for k in 12:
				var a := TAU * k / 12.0
				var at := Vector2(cx + cos(a) * 19.0 - 1.0, cy + sin(a) * 19.0 - 1.0)
				var c := cabins[k % 4]
				_fill(img, at.x, at.y, 3, 3, _look.glow(c) if _look.night > 0.3 else _look.tone(c))
				_fill(img, at.x + _px, at.y + _px, 3.0 - 2.0 * _px, 1, _look.tone(Color("cfe6f0")))
				_fill(img, at.x, at.y + 3.0 - _px, 3, _px, _look.tone(c.darkened(0.35)))
			continue
		for i in 26:
			_put(img, cx - i / 3, cy + i, steel)
			_put(img, cx + i / 3, cy + i, steel)
			_put(img, cx + 1 + i / 3, cy + i, steel)
		for k in 120:
			var a := TAU * k / 120.0
			_put(img, cx + roundi(cos(a) * 18.0), cy + roundi(sin(a) * 18.0), steel)
			_put(img, cx + roundi(cos(a) * 16.0), cy + roundi(sin(a) * 16.0), steel)
		for k in 12:
			var a := TAU * k / 12.0
			for i in range(2, 17, 2):
				_put(img, cx + roundi(cos(a) * i), cy + roundi(sin(a) * i), steel)
			var at := Vector2i(cx + roundi(cos(a) * 19.0) - 1, cy + roundi(sin(a) * 19.0) - 1)
			var c := cabins[k % 4]
			_fill(img, at.x, at.y, 3, 3, _look.glow(c) if _look.night > 0.3 else _look.tone(c))
		_fill(img, cx - 1, cy - 1, 3, 3, _look.tone(Color("5a6470")))
	return img


## Roda-gigante na definição alta: dois aros finos, treliça, raios e o cavalete.
func _fine_wheel(img: BackdropCanvas, c: Vector2, steel: Color) -> void:
	var dark := steel.darkened(0.3)
	for i: float in _span(0, 26):
		for lean: float in [-0.36, -0.3, 0.3, 0.36]:
			_dot(img, c.x + i * lean, c.y + i, steel if absf(lean) > 0.33 else dark)
	for k in 260:
		var a := TAU * k / 260.0
		var along := Vector2(cos(a), sin(a))
		for r: float in [18.0, 15.5, 6.0]:
			_dot(img, c.x + along.x * r, c.y + along.y * r, steel)
		var zigzag := 15.5 + absf(fposmod(k / 13.0, 1.0) * 2.0 - 1.0) * 2.5
		_dot(img, c.x + along.x * zigzag, c.y + along.y * zigzag, dark)
	for k in 24:
		var a := TAU * k / 24.0
		for r: float in _span(1, 15.5):
			_dot(img, c.x + cos(a) * r, c.y + sin(a) * r, steel if k % 2 else dark)
	_fill(img, c.x - 1.0, c.y - 1.0, 2.0 + _px, 2.0 + _px, _look.tone(Color("5a6470")))


## Serra com campo no alto e a borda reta dos paredões.
func _highland_range() -> BackdropCanvas:
	var h := 54
	var img := _image(h)
	_ridge(img, _wave([1, 2, 5]), 24, 28, Color("8fa4b0"), 0.35)
	var edge := _wave([1, 3, 4])
	var chunk := _wave([17, 29])
	for x: float in _span(0, W):
		var tall := 14 + _cut(clampf(_at(edge, x) * 2.0 - 0.5, 0.0, 1.0) * 22.0)
		for y: float in _span(h - tall, h):
			var d := y - h + tall
			var c := Color("4e7356") if _mod(x + y, 3) > 0 else Color("44684e")
			if d < 4 + _cut(_at(chunk, x) * 5.0):
				c = Color("7fa574")
			elif d < 14 and tall > 24:
				c = Color("8a8078") if _at(chunk, x + d) > 0.4 else Color("6e665f")
			elif _speck() < 0.3:
				c = Color("567a5c")
			_dot(img, x, y, _look.tone(c, 0.18))
	return img


## Araucárias e fileiras de macieiras carregadas, com geada no campo.
func _highland_pines() -> BackdropCanvas:
	var h := 38
	var img := _image(h)
	_fill(img, 0, h - 6, W, 6, _look.tone(Color("9cbb90")))
	for i in 90:
		var at := Vector2i(_rng.randi() % W, _rng.randi_range(h - 5, h - 1))
		_fill(img, at.x, at.y, _rng.randi_range(2, 6), 1, _look.tone(Color("dce8dc")))
	for x in range(0, W, 9):
		_fill(img, x, h - 11, 1, 6, _look.tone(Color("5a4a40")))
		_fill(img, x - 2, h - 13, 5, 4, _look.tone(Color("4f8a4a")))
		_put(img, x - 1, h - 12, _look.tone(Color("d8382e")))
		_put(img, x + 1, h - 10, _look.tone(Color("d8382e")))
	var x := 5
	while x < W:
		var tall := _rng.randi_range(20, 33)
		_araucaria(img, x, h - 4, tall)
		x += _rng.randi_range(17, 38)
	return img


## Rua de casas de enxaimel, o moinho e a mata da encosta.
func _windmill_town() -> BackdropCanvas:
	var h := 46
	var img := _image(h)
	_canopy(img, 12, 20, JUNGLE, 0.08)
	var x := 2
	while x < W:
		if absi(posmod(x, 256) - 118) > 22:
			_chalet(img, x, h)
		x += _rng.randi_range(25, 40)
	for left: int in [118, 374]:
		var beam := _look.tone(Color("5a3a28"))
		for i in 26:
			var half := 5 + i / 5
			_fill(img, left - half, h - 26 + i, half * 2, 1, _look.tone(Color("f2e8d2")))
			_put(img, left - half, h - 26 + i, beam)
			_put(img, left + half - 1, h - 26 + i, beam)
		for y: int in [8, 17]:
			_fill(img, left - 8, h - y, 16, 1, beam)
		for i in 7:
			_fill(img, left - 7 + i, h - 27 - i, 14 - i * 2, 1, _look.tone(Color("a8482f")))
		_pane(img, left - 2, h - 14, 4, 4)
		for blade in 4:
			var a := TAU * blade / 4.0 + 0.5
			var along := Vector2(cos(a), sin(a))
			for i in range(2, 20):
				var at := Vector2(left, h - 26) + along * i
				_fill(img, int(at.x), int(at.y), 2, 1, beam)
				if i > 5:
					var side := at + along.orthogonal() * 2.0
					_fill(img, int(side.x), int(side.y), 2, 2, _look.tone(Color("f8f4ea")))
	return img


## Morros da ilha com o casario e as torres do centro.
func _island_city() -> BackdropCanvas:
	var h := 56
	var img := _image(h)
	_ridge(img, _wave([1, 2, 3]), 22, 30, SERRA, 0.24)
	var x := 0
	while x < W:
		var w := _rng.randi_range(6, 11)
		var tall := _rng.randi_range(14, 34)
		var wall := TOWERS[_rng.randi() % TOWERS.size()]
		if _rng.randf() < 0.8:
			_fill(img, x, h - tall, w, tall, _look.tone(wall, 0.14))
			_fill(img, x + w - 1, h - tall, 1, tall, _look.tone(wall.darkened(0.3), 0.14))
			for y in range(h - tall + 2, h - 2, 3):
				for px in range(1, w - 1, 2):
					if _rng.randf() < 0.7:
						_put(img, x + px, y, _window())
						if _detail > 1:
							_fill(img, x + px, y + 1, 1, _px, _look.tone(wall.lightened(0.3), 0.14))
		x += w + _rng.randi_range(0, 5)
	return img


## Ponte pênsil de ferro: duas torres, barras em corrente e a treliça do meio.
func _suspension_bridge() -> BackdropCanvas:
	var h := 50
	var img := _image(h)
	_water(img, h - 11)
	var steel := _look.tone(Color("dfe3e4"))
	var dark := _look.tone(Color("8a9298"))
	var deck := h - 17
	_fill(img, 0, deck, W, 2, steel)
	_fill(img, 0, deck + 2, W, 1, dark)
	for x in range(0, W, 6):
		_fill(img, x, deck + 3, 1, 2, dark)
	for left: int in [40, 296]:
		for i in 176:
			# Do encontro à torre, o vão central e a volta ao chão.
			var top := 0
			if i < 40:
				top = 28 * i / 40
			elif i < 136:
				var u := (i - 88) / 48.0
				top = 7 + int(21.0 * u * u)
			else:
				top = 28 * (176 - i) / 40
			_fill(img, left + i, deck - top, 1, 1.0 + _px, steel)
			if _detail > 1:
				if i % 3 == 0:
					_fill(img, left + i, deck - top, _px, top, dark)
			elif i % 6 == 0:
				_fill(img, left + i, deck - top, 1, top, dark)
			if i > 62 and i < 114:
				_put(img, left + i, deck - 1 - i % 6, steel)
				_put(img, left + i, deck - 6 + i % 6, steel)
		for tower: int in [38, 134]:
			_fill(img, left + tower, deck - 31, 2, 42, steel)
			_fill(img, left + tower + 5, deck - 31, 2, 42, dark)
			for y: float in _span(0, 38, 7):
				_fill(img, left + tower, deck - 31 + y, 7, 1, steel)
				for i: float in _span(0, 6):
					_dot(img, left + tower + i, deck - 30 + y + i, dark)
					if _detail > 1:
						_dot(img, left + tower + 6.0 - i, deck - 30 + y + i, dark)
			_fill(img, left + tower - 2, h - 8, 11, 5, _look.tone(Color("b0a898")))
			if _look.night > 0.3:
				_fill(img, left + tower + 2, deck - 33, 3, 2, _look.glow(Backdrop.WINDOW_LIT))
	return img


# --- Rio Grande do Sul --------------------------------------------------------


## Penhascos de basalto à beira-mar e balões no céu.
func _sea_cliffs() -> BackdropCanvas:
	var h := 72
	var img := _image(h)
	_flow(img, h - 13, 13, Color("3a86a8"))
	var joint := _wave([21, 34, 47])
	# início, largura, altura
	for rock: Array in [[10, 92, 32], [126, 26, 25], [262, 116, 35], [398, 34, 28], [448, 22, 20]]:
		var w: int = rock[1]
		for i: float in _span(0, w):
			var u := minf(i, w - 1 - i) / 7.0
			var tall := _cut(rock[2] * minf(1.0, 0.5 + u * 0.5) + _at(joint, i * 2) * 3.0)
			for y: float in _span(h - 9 - tall, h - 8):
				var up := h - 9 - y
				var c := BASALT.lightened(0.14) if _at(joint, i) > 0.5 else BASALT
				if _at(joint, i * 3 + 7) < 0.2:
					c = BASALT.darkened(0.3)
				if up > tall - 5:
					c = Color("6aa04c") if up > tall - 2 else Color("55883e")
				elif i > w * 0.72:
					c = c.darkened(0.2)
				_dot(img, _cut(rock[0]) + i, y, _look.tone(c, 0.12))
		_fill(img, int(rock[0]) - 2, h - 9, w + 4, 1, _look.tone(FOAM))
	var stripes: Array = [
		[56, 14, 9, Color("e2483c"), Color("f4d040")],
		[168, 10, 7, Color("3a70c8"), Color("f4f4f0")],
		[216, 22, 6, Color("8a4ab0"), Color("f0a0c0")],
		[334, 11, 8, Color("2f9a5a"), Color("f4d040")],
		[424, 16, 9, Color("e8782a"), Color("3a70c8")]
	]
	for b: Array in stripes:
		_balloon(img, Vector2i(b[0], b[1]), b[2], b[3], b[4])
	return img


func _balloon(img: BackdropCanvas, at: Vector2i, r: int, a: Color, b: Color) -> void:
	for y: float in _span(-r, r + 5):
		var half := sqrt(maxf(0.0, r * r - y * y)) if y < r / 2 else (r + 5 - y) * 0.62
		for x: float in _span(-_cut(half), _cut(half) + _px):
			var gore := int(floorf((x / maxf(half, 1.0) + 1.0) * 2.5))
			var c := a if gore % 2 == 0 else b
			if x > half * 0.5:
				c = c.darkened(0.18)
			_dot(img, at.x + x, at.y + y, _look.tone(c, 0.05))
	_fill(img, at.x - 1, at.y + r + 6, 3, 2, _look.tone(Color("7a5234")))


func _dune_strip() -> BackdropCanvas:
	var h := 12
	var img := _image(h)
	var edge := _wave([2, 5, 8])
	for x: float in _span(0, W):
		var top := h - 4 - _cut(_at(edge, x) * 6.0)
		_fill(img, x, top, _px, h - top, _look.tone(Color("e8d8ac")))
		_dot(img, x, top, _look.tone(Color("fbf2d8")))
		if _at(edge, x) < 0.55 and _speck() < 0.45:
			_fill(img, x, top - 2, _px, 4, _look.tone(Color("7a9a50")))
	return img


## Coxilhas do pampa com capões de mato e gado pastando.
func _grassland() -> BackdropCanvas:
	var h := 34
	var img := _image(h)
	_ridge(img, _wave([1, 2]), 16, 14, Color("8aa870"), 0.4)
	var edge := _wave([1, 3])
	_ridge(img, edge, 8, 12, Color("8fb458"), 0.14)
	for i in 7:
		var x := i * 73 + _rng.randi_range(0, 30)
		for k in 5:
			var px := x + k * 5
			_crown(img, px, h - 10 - int(edge[px % W] * 12.0), 3, JUNGLE, 0.16)
	for i in 34:
		var x := _rng.randi() % W
		var y := h - _rng.randi_range(3, 8 + int(edge[x] * 8.0))
		var hide := Color("7a3a24") if _rng.randf() < 0.7 else Color("2c2a28")
		_fill(img, x, y - 2, 4, 2, _look.tone(hide, 0.1))
		_put(img, x + 4, y - 2, _look.tone(Color("f4f0e8"), 0.1))
		_put(img, x, y, _look.tone(hide.darkened(0.3), 0.1))
		_put(img, x + 3, y, _look.tone(hide.darkened(0.3), 0.1))
	return img


## Casarões de platibanda com estátuas, a caixa-d'água de ferro e as árvores.
func _mansions() -> BackdropCanvas:
	var h := 38
	var img := _image(h)
	_fill(img, 0, h - 3, W, 3, _look.tone(Color("a8a294")))
	_shore_trees(img, h - 3, 17)
	var walls: Array[Color] = [Color("e8b8a0"), Color("f0e2b0"), Color("b8d0c8"), Color("f0ece0")]
	var trim := _look.tone(Color("fbf8f0"))
	for i in 7:
		var x := i * 73 + _rng.randi_range(0, 10)
		if i % 3 == 2:
			_water_tower(img, x + 14, h - 3)
			continue
		var w := 48
		var wall := walls[i % walls.size()]
		_fill(img, x, h - 21, w, 18, _look.tone(wall))
		_fill(img, x + w - 1, h - 21, 1, 18, _look.tone(wall.darkened(0.3)))
		_fill(img, x - 1, h - 22, w + 2, 1, trim)
		for px in range(0, w, 3):
			_fill(img, x + px, h - 25, 1, 3, trim)
		_fill(img, x, h - 26, w, 1, trim)
		_fill(img, x + 16, h - 28, 16, 6, _look.tone(wall))
		_fill(img, x + 15, h - 29, 18, 1, trim)
		for px: int in [1, 24, 46]:
			_fill(img, x + px, h - 32 if px == 24 else h - 29, 1, 3, trim)
		for px in range(4, w - 4, 8):
			_fill(img, x + px - 1, h - 19, 5, 11, trim)
			_pane(img, x + px, h - 18, 3, 9)
		_fill(img, x + 21, h - 14, 6, 11, _look.tone(Color("4a6a50")))
	return img


func _water_tower(img: BackdropCanvas, x: int, bottom: int) -> void:
	var iron := _look.tone(Color("5a8a80"))
	var dark := _look.tone(Color("34584f"))
	for leg in range(0, 24, 5):
		_fill(img, x + leg, bottom - 18, 1, 18, dark)
	for y: int in [6, 12]:
		_fill(img, x, bottom - y, 21, 1, dark)
	_fill(img, x - 2, bottom - 27, 25, 9, iron)
	_fill(img, x + 17, bottom - 27, 6, 9, dark)
	_fill(img, x - 3, bottom - 28, 27, 1, _look.tone(Color("9ac0b4")))
	for i in 5:
		_fill(img, x + 5 + i, bottom - 29 - i, 11 - i * 2, 1, iron)


## Igreja de pedra com torre em agulha, chalés, araucárias e hortênsias.
func _stone_church() -> BackdropCanvas:
	var h := 58
	var img := _image(h)
	_canopy(img, 9, 15, Color("3f7a4c"), 0.04)
	var x := 6
	while x < W:
		if absi(posmod(x, 256) - 120) > 28:
			_araucaria(img, x, h - 4, _rng.randi_range(20, 32))
		x += _rng.randi_range(16, 36)
	for i: int in [0, 44, 158, 206, 262, 306, 418, 462]:
		_chalet(img, i, h - 1)
	var stone := Color("a08c7c")
	for left: int in [120, 376]:
		_fill(img, left - 22, h - 24, 44, 24, _look.tone(stone))
		for i in 8:
			_fill(img, left - 22 + i, h - 25 - i, 44 - i * 2, 1, _look.tone(Color("5a6268")))
		for px: int in [-19, -13, 10, 16]:
			_pane(img, left + px, h - 19, 3, 11)
		_fill(img, left - 6, h - 36, 13, 36, _look.tone(stone.lightened(0.1)))
		_fill(img, left + 4, h - 36, 3, 36, _look.tone(stone.darkened(0.2)))
		for i in 20:
			var half := 6 - i * 6 / 20
			_fill(img, left - half, h - 37 - i, half * 2 + 1, 1, _look.tone(stone.darkened(0.1)))
			_put(img, left + half, h - 37 - i, _look.tone(stone.darkened(0.35)))
		for side: int in [-7, 6]:
			_fill(img, left + side, h - 42, 2, 7, _look.tone(stone.lightened(0.05)))
		_pane(img, left - 2, h - 31, 5, 7)
		_fill(img, left - 3, h - 10, 6, 10, _look.tone(Color("5a3a28")))
		if _detail > 1:
			_bricks(img, Rect2(left - 22, h - 24, 44, 24), stone)
			for px: int in [-19, -13, 10, 16]:
				_pane(img, left + px, h - 19, 3, 11)
			_bricks(img, Rect2(left - 6, h - 36, 10, 36), stone.lightened(0.1))
			_pane(img, left - 2, h - 31, 5, 7)
			_fill(img, left - 3, h - 10, 6, 10, _look.tone(Color("5a3a28")))
			_fill(img, left - _px, h - 10, _px, 10, _look.tone(Color("33200f")))
		for i in 90:
			var at := Vector2i(left + _rng.randi_range(-21, 20), h - _rng.randi_range(1, 23))
			_put(img, at.x, at.y, _look.tone(stone.darkened(0.16)))
	for i in 130:
		var bloom := Color("7a8ae4") if _rng.randf() < 0.6 else Color("c080c8")
		_fill(img, _rng.randi() % W, h - _rng.randi_range(1, 4), 2, 1, _look.tone(bloom))
	return img


## A usina de tijolo com a chaminé alta, na beira do lago.
func _power_station() -> BackdropCanvas:
	var h := 58
	var img := _image(h)
	_flow(img, h - 9, 9, Color("5a86a0"))
	for i in 60:
		var at := Vector2i(_rng.randi() % W, _rng.randi_range(h - 8, h - 1))
		_fill(img, at.x, at.y, _rng.randi_range(3, 8), 1, _look.tone(Color("f0b880")))
	_fill(img, 0, h - 11, W, 2, _look.tone(Color("8f9a80")))
	_shore_trees(img, h - 11, 12)
	var brick := Color("d8b088")
	for left: int in [78, 334]:
		_fill(img, left, h - 35, 62, 24, _look.tone(brick))
		_fill(img, left + 57, h - 35, 5, 24, _look.tone(brick.darkened(0.25)))
		_fill(img, left - 1, h - 36, 64, 2, _look.tone(brick.lightened(0.25)))
		for px in range(4, 56, 8):
			_fill(img, left + px, h - 32, 4, 18, _look.tone(Color("5a4a40")))
			for y in range(h - 31, h - 15, 3):
				_pane(img, left + px, y, 4, 2)
		if _detail > 1:
			_bricks(img, Rect2(left, h - 33, 57, 22), brick)
		for i in 46:
			var half := 3 + i / 18
			var c := brick.darkened(0.05) if i % 9 > 1 else brick.darkened(0.3)
			_fill(img, left + 72 - half, h - 57 + i, half * 2, 1, _look.tone(c))
			_put(img, left + 71 + half, h - 57 + i, _look.tone(brick.darkened(0.35)))
	for i in 7:
		_base._boat(img, _look, _rng, i * 73 + _rng.randi_range(0, 40), h - 4)
	return img


## Juntas de tijolo ou pedra espalhadas pela parede, na definição alta.
func _bricks(img: BackdropCanvas, box: Rect2, c: Color) -> void:
	var joint := _look.tone(c.darkened(0.14))
	var lit := _look.tone(c.lightened(0.12))
	var row := 0
	for y: float in _span(box.position.y, box.end.y, 1.0):
		row += 1
		for x: float in _span(box.position.x + (row % 2) * 1.5, box.end.x - 2.0, 3.0):
			var roll := _speck()
			if roll < 0.4:
				_fill(img, x, y, 2, _px, joint)
			elif roll < 0.55:
				_fill(img, x, y, 2, _px, lit)
