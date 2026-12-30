class_name CarTumble
extends RefCounted
## Carro rodopiando (batida lenta) ou capotando (batida rápida).
##
## Os quadros saem de tools/art/make_car_spin.py, com as mesmas
## cores-marcador da folha normal:
## - car_spin.png: volta inteira no chão, em torno do centro do carro;
## - car_flip.png: cambalhota para a frente (traseira sobe por cima do bico)
##   em torno de um eixo inclinado 45 graus na tela. Desenhado normal, a
##   cambalhota inclina no sentido anti-horário; espelhado, no horário.

const SPIN_PATH := "res://assets/sprites/car_spin.png"
const SPIN_MIPS_PATH := "res://assets/sprites/car_spin_mips.png"
const SPIN_META_PATH := "res://data/car_spin.json"
const FLIP_PATH := "res://assets/sprites/car_flip.png"
const FLIP_MIPS_PATH := "res://assets/sprites/car_flip_mips.png"
const FLIP_META_PATH := "res://data/car_flip.json"
## Capotagem (segundos): 3 cambalhotas para a frente, cada uma um pulinho que
## volta a tocar o chão, inclinadas no sentido anti-horário, horário e
## anti-horário; depois quica até assentar. O carro fica no centro da tela.
const FLIP_HOP := 0.55
const FLIP_HOPS := 3
const FLIP_HOP_HEIGHT := 18.0  ## Pulinho acima do necessário (pixels na escala 1).
## Quiques depois da última cambalhota (altura em pixels na escala 1).
const SETTLE_BOUNCES := [9.0, 3.0]
## Escala na capotagem: em pé o carro é bem mais alto do que de costas, e não
## caberia na tela.
const FLIP_SCALE := 0.72

## Camadas da sombra: (escala do contorno, opacidade); somadas, o miolo fica
## mais escuro que a borda.
const SHADOW_LAYERS := [Vector2(1.12, 0.18), Vector2(1.0, 0.2), Vector2(0.78, 0.24)]
## Altura (pixels na escala 1) em que a sombra fica mais clara e espalhada.
const SHADOW_FADE_HEIGHT := 90.0

## Quadros em dobro (definição alta), um arquivo por modelo.
const HD_PATH := "res://assets/sprites/car_%s_%s_hd.png"

static var _hd_sheets := {}
static var _spin_sheet: Texture2D
static var _spin_meta := {}
static var _flip_sheet: Texture2D
static var _flip_meta := {}


static func spin_sheet() -> Texture2D:
	if _spin_sheet == null:
		_spin_sheet = ImageTexture.create_from_image(
			CarSheet.with_mips(SPIN_PATH, SPIN_MIPS_PATH, spin_meta())
		)
	return _spin_sheet


static func spin_meta() -> Dictionary:
	if _spin_meta.is_empty():
		_spin_meta = _load_meta(SPIN_META_PATH)
	return _spin_meta


static func flip_sheet() -> Texture2D:
	if _flip_sheet == null:
		_flip_sheet = ImageTexture.create_from_image(
			CarSheet.with_mips(FLIP_PATH, FLIP_MIPS_PATH, flip_meta())
		)
	return _flip_sheet


static func flip_meta() -> Dictionary:
	if _flip_meta.is_empty():
		_flip_meta = _load_meta(FLIP_META_PATH)
	return _flip_meta


## Folha em dobro do rodopio ou da capotagem ([param kind]) do modelo.
static func hd_sheet(kind: String, model_name: String) -> Texture2D:
	var path := HD_PATH % [kind, model_name]
	if not _hd_sheets.has(path):
		_hd_sheets[path] = ImageTexture.create_from_image(PixelDetail.load_rgba(path))
	return _hd_sheets[path]


## Deixa prontas as folhas do rodopio e da capotagem, com as em dobro dos
## [param models] dos jogadores, para a primeira batida não travar a corrida.
static func prepare(models: Array) -> void:
	spin_sheet()
	flip_sheet()
	if not PixelDetail.is_high():
		return
	var names: Array = spin_meta().get("models", [])
	for model: int in models:
		if model < names.size():
			hd_sheet("spin", names[model])
			hd_sheet("flip", names[model])


static func _load_meta(path: String) -> Dictionary:
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if typeof(data) == TYPE_DICTIONARY else {"frames": 1}


## Desenha o carro rodopiando ou capotando ([param kind] é um
## [enum CarPhysics.Tumble]) com a base em ([param cx], [param by]).
## [param progress] vai de 0 a 1; [param dir] é o lado do giro. Com
## [param close] (o carro do jogador), a definição alta usa a arte em dobro.
static func draw(
	ci: CanvasItem,
	cx: float,
	by: float,
	scale: float,
	body: Color,
	kind: int,
	progress: float,
	dir: float,
	model: int = 0,
	close := false
) -> void:
	if scale * CarSprite.BASE_WIDTH < 2.0:
		return
	var p := pose(kind, progress, dir)
	var flip := kind == CarPhysics.Tumble.FLIP
	var m := flip_meta() if flip else spin_meta()
	var s: float = scale * p.scale
	var f: Array = m.get("frame", [240, 120])
	var size := Vector2(f[0], f[1])
	var models: Array = m.get("models", [])
	var row := clampi(model, 0, maxi(models.size() - 1, 0))
	var name: String = models[row] if row < models.size() else ""
	var a: Array = m.get("anchor", [120, 78])
	var center := Vector2(a[0], a[1])
	var anc: Array = (m.get("rear_anchor", {}) as Dictionary).get(name, a)
	var col: int = p.frame
	var height: float = p.height
	if flip:
		var lifts: Array = (m.get("lift", {}) as Dictionary).get(name, [])
		if col < lifts.size():
			height += float(lifts[col])
	# A base (pneus traseiros) fica parada; o carro gira em volta do centro,
	# que está um pouco à frente na tela.
	var ground := Vector2(cx, by) - Vector2(0.0, float(anc[1]) - center.y) * s
	CarSprite.ensure_filter(ci)
	var outline: Array = (m.get("shadow", {}) as Dictionary).get(name, [])
	var points: Array = outline[col] if col < outline.size() else []
	draw_shadow(ci, ground, s, points, height, p.mirror)
	var origin := ground - Vector2(0.0, height) * s
	var frames := int(m.get("frames", 1))
	var columns := int(m.get("columns", frames))
	# Cada modelo ocupa um bloco de linhas da grade.
	var cell := Vector2(col % columns, row * ceili(frames / float(columns)) + col / columns)
	var src := Rect2(cell * size, size)
	var sheet: Texture2D
	if close and PixelDetail.is_high():
		sheet = hd_sheet("flip" if flip else "spin", name)
		columns = int(m.get("hd_columns", frames))
		cell = Vector2(col % columns, col / columns)
		src = Rect2(cell * size * CarSprite.HD_SCALE, size * CarSprite.HD_SCALE)
	else:
		sheet = flip_sheet() if flip else spin_sheet()
	var dest := Rect2(-center * s, size * s)
	var mirrored: bool = p.mirror
	if mirrored:
		ci.draw_set_transform(origin, 0.0, Vector2(-1.0, 1.0))
	else:
		dest.position += origin
		if s >= 0.9:
			dest.position = dest.position.round()
	CarSprite.use_material(ci)
	ci.draw_texture_rect_region(sheet, dest, src, Color(body, CarSprite.CAR_ALPHA))
	Tint.cover(ci, sheet, dest, src)
	if mirrored:
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Sombra no chão com a forma do carro naquele quadro ([param points]:
## contorno em pixels da escala 1, relativo a [param ground]). Em camadas, do
## contorno mais largo e claro ao miolo mais escuro; quanto mais alto o carro,
## mais clara e espalhada.
static func draw_shadow(
	ci: CanvasItem, ground: Vector2, s: float, points: Array, height: float, mirror := false
) -> void:
	if points.size() < 6:
		var w := 84.0 * s
		ci.draw_rect(
			Rect2(ground.x - w / 2.0, ground.y - 4 * s, w, 7 * s), Tint.of(CarSprite.SHADOW)
		)
		return
	var up := clampf(height / SHADOW_FADE_HEIGHT, 0.0, 1.0)
	var alpha := lerpf(1.0, 0.45, up)
	var spread := 1.0 + 0.15 * up
	var poly := PackedVector2Array()
	var center := Vector2.ZERO
	for i in range(0, points.size() - 1, 2):
		var v := Vector2(float(points[i]), float(points[i + 1]))
		if mirror:
			v.x = -v.x
		poly.append(v)
		center += v
	center /= poly.size()
	for layer in SHADOW_LAYERS:
		var k: float = layer.x * spread
		var shape := PackedVector2Array()
		for v in poly:
			shape.append(ground + (center + (v - center) * k) * s)
		ci.draw_colored_polygon(shape, Tint.of(Color(0, 0, 0, layer.y * alpha)))


## Pose da animação: "frame" (coluna da folha), "mirror" (desenha espelhado),
## "height" (pixels na escala 1 acima do chão, sem o lift da cambalhota) e
## "scale".
static func pose(kind: int, progress: float, dir: float) -> Dictionary:
	var p := clampf(progress, 0.0, 1.0)
	var out := {"frame": 0, "mirror": false, "height": 0.0, "scale": 1.0}
	if kind != CarPhysics.Tumble.FLIP:
		var turns := 2.0 if kind == CarPhysics.Tumble.SPIN_LONG else 1.0
		var frames := int(spin_meta().get("frames", 1))
		var yaw := dir * 360.0 * turns * p
		out.frame = posmod(roundi(fposmod(yaw, 360.0) / 360.0 * frames), frames)
		return out
	var t := p * CarPhysics.FLIP_TIME
	var air_end := FLIP_HOP * FLIP_HOPS
	out.scale = FLIP_SCALE
	if t < air_end:
		var k := t / FLIP_HOP
		var hop := floori(k)
		var u := k - hop
		var frames := int(flip_meta().get("frames", 1))
		out.frame = clampi(floori(u * frames), 0, frames - 1)
		# Anti-horário, horário, anti-horário.
		out.mirror = hop % 2 == 1
		out.height = 4.0 * u * (1.0 - u) * FLIP_HOP_HEIGHT
		# Entra e sai da escala menor aos poucos na primeira e na última.
		if hop == 0:
			out.scale = lerpf(1.0, FLIP_SCALE, smoothstep(0.0, 0.25, u))
		return out
	# Quica até assentar, voltando ao tamanho normal.
	var v := clampf((t - air_end) / maxf(CarPhysics.FLIP_TIME - air_end, 0.001), 0.0, 1.0)
	var n := SETTLE_BOUNCES.size()
	var b := v * n
	var i := mini(floori(b), n - 1)
	var w := b - i
	out.height = 4.0 * w * (1.0 - w) * float(SETTLE_BOUNCES[i])
	out.scale = lerpf(FLIP_SCALE, 1.0, smoothstep(0.0, 0.6, v))
	return out


## Quantas vezes a capotagem já bateu no chão depois de um pulo (0 a 3).
static func flip_landings(progress: float) -> int:
	var t := clampf(progress, 0.0, 1.0) * CarPhysics.FLIP_TIME
	return clampi(floori(t / FLIP_HOP), 0, FLIP_HOPS)
