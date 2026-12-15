class_name CarTumble
extends RefCounted
## Carro rodopiando (batida lenta) ou capotando (batida rápida).
##
## O rodopio usa assets/sprites/car_spin.png (tools/art/make_car_spin.py):
## uma volta inteira em torno do centro do carro, com as mesmas
## cores-marcador da folha normal. A capotagem gira a própria traseira na
## tela (o carro rola em torno do eixo do comprimento, que aponta para a
## câmera) enquanto sobe e cai, com a sombra parada no chão.

## Rodopio: volta inteira em torno do centro (tools/art/make_car_spin.py).
const SPIN_PATH := "res://assets/sprites/car_spin.png"
const SPIN_MIPS_PATH := "res://assets/sprites/car_spin_mips.png"
const SPIN_META_PATH := "res://data/car_spin.json"
## Capotagem: altura do salto (em pixels da escala 1) e voltas no ar.
const FLIP_HEIGHT := 46.0
const FLIP_TURNS := 1.0
const FLIP_AIR := 0.68  ## Parte da capotagem no ar; o resto é o quique.
## A capotagem anda na diagonal: o carro é lançado para o lado (pixels da
## escala 1) e para a frente (encolhe, longe da câmera), aterrissa lá e
## depois volta ao centro da tela enquanto quica.
const FLIP_DRIFT := 72.0
const FLIP_FAR := 0.22  ## Quanto encolhe no ponto mais distante.
const FLIP_YAW := 0.7  ## Inclinação do desenho para o lado do voo.
const FLIP_BOUNCE := 7.0
## Centro do giro da capotagem, acima da base (meia altura do carro).
const FLIP_PIVOT := 22.0

static var _spin_sheet: Texture2D
static var _spin_meta := {}


static func spin_sheet() -> Texture2D:
	if _spin_sheet == null:
		_spin_sheet = ImageTexture.create_from_image(
			CarSprite.sheet_image(SPIN_PATH, SPIN_MIPS_PATH, spin_meta())
		)
	return _spin_sheet


static func spin_meta() -> Dictionary:
	if _spin_meta.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string(SPIN_META_PATH))
		_spin_meta = data if typeof(data) == TYPE_DICTIONARY else {"frames": 1}
	return _spin_meta


## Desenha o carro rodopiando ou capotando ([param kind] é um
## [enum CarPhysics.Tumble]) com a base em ([param cx], [param by]).
## [param progress] vai de 0 a 1; [param dir] é o lado do giro.
static func draw(
	ci: CanvasItem,
	cx: float,
	by: float,
	scale: float,
	body: Color,
	kind: int,
	progress: float,
	dir: float,
	model: int = 0
) -> void:
	if scale * CarSprite.BASE_WIDTH < 2.0:
		return
	if kind == CarPhysics.Tumble.SPIN:
		_draw_spin(ci, cx, by, scale, body, progress, dir, model)
	else:
		_draw_flip(ci, cx, by, scale, body, progress, dir, model)


## Ângulo (graus) do rodopio: começa rápido e freia no fim, como um carro
## que perde a traseira e para de lado... e volta para a frente.
static func spin_angle(progress: float, dir: float) -> float:
	var p := clampf(progress, 0.0, 1.0)
	return dir * 360.0 * (1.0 - pow(1.0 - p, 2.2))


## Altura (pixels na escala 1) e giro (radianos) da capotagem.
static func flip_pose(progress: float, dir: float) -> Vector2:
	var p := clampf(progress, 0.0, 1.0)
	var height := 0.0
	var angle := 0.0
	if p < FLIP_AIR:
		var a := p / FLIP_AIR
		height = 4.0 * a * (1.0 - a) * FLIP_HEIGHT
		angle = dir * TAU * FLIP_TURNS * smoothstep(0.0, 1.0, a)
	else:
		var b := (p - FLIP_AIR) / (1.0 - FLIP_AIR)
		height = 4.0 * b * (1.0 - b) * FLIP_BOUNCE
		# No quique ainda balança um pouco antes de assentar.
		angle = -dir * sin(b * PI) * 0.12
	return Vector2(height, angle)


## Deslocamento da capotagem na diagonal: x = lado (pixels da escala 1),
## y = encolhimento por estar mais longe (0 = no lugar).
static func flip_drift(progress: float, dir: float) -> Vector2:
	var p := clampf(progress, 0.0, 1.0)
	var out := 0.0
	if p < FLIP_AIR:
		out = smoothstep(0.0, 1.0, p / FLIP_AIR)
	else:
		out = 1.0 - smoothstep(0.0, 1.0, (p - FLIP_AIR) / (1.0 - FLIP_AIR))
	return Vector2(dir * FLIP_DRIFT * out, FLIP_FAR * out)


static func _draw_spin(
	ci: CanvasItem,
	cx: float,
	by: float,
	s: float,
	body: Color,
	progress: float,
	dir: float,
	model: int
) -> void:
	var m := spin_meta()
	var frames := int(m.get("frames", 1))
	var f: Array = m.get("frame", [240, 120])
	var size := Vector2(f[0], f[1])
	var models: Array = m.get("models", [])
	var row := clampi(model, 0, maxi(models.size() - 1, 0))
	var angle := fposmod(spin_angle(progress, dir), 360.0)
	var col := posmod(roundi(angle / 360.0 * frames), frames)
	var name: String = models[row] if row < models.size() else ""
	var anc: Array = (m.get("rear_anchor", {}) as Dictionary).get(name, m.get("anchor", [120, 78]))
	var center: Array = m.get("anchor", [120, 78])
	# A base (pneus traseiros) fica parada; o carro gira em volta do centro,
	# que está um pouco à frente na tela.
	var ground := Vector2(cx, by) - Vector2(0.0, float(anc[1]) - float(center[1])) * s
	CarSprite.ensure_filter(ci)
	ci.draw_rect(
		Rect2(ground.x - 56 * s, ground.y - 4 * s, 112 * s, 7 * s), Tint.of(CarSprite.SHADOW)
	)
	var pos := ground - Vector2(center[0], center[1]) * s
	if s >= 0.9:
		pos = pos.round()
	var dest := Rect2(pos, size * s)
	var src := Rect2(Vector2(col * size.x, row * size.y), size)
	CarSprite.use_material(ci)
	ci.draw_texture_rect_region(spin_sheet(), dest, src, Color(body, CarSprite.CAR_ALPHA))
	if Tint.amount > 0.0:
		var fog := Tint.color
		fog.a = CarSprite.safe_alpha(Tint.amount)
		ci.draw_texture_rect_region(CarSprite.silhouette_texture(spin_sheet()), dest, src, fog)


static func _draw_flip(
	ci: CanvasItem,
	cx: float,
	by: float,
	s: float,
	body: Color,
	progress: float,
	dir: float,
	model: int
) -> void:
	var pose := flip_pose(progress, dir)
	var drift := flip_drift(progress, dir)
	# Mais longe da câmera: menor e com a base mais alta na tela.
	var far := 1.0 - drift.y
	var gx := cx + drift.x * s
	var gy := by - drift.y * 60.0 * s
	s *= far
	var height := pose.x
	# A sombra fica no chão, segue o carro e encolhe com a altura.
	var shrink := 1.0 - 0.5 * clampf(height / FLIP_HEIGHT, 0.0, 1.0)
	var w := 84.0 * s * shrink
	ci.draw_rect(Rect2(gx - w / 2.0, gy - 3 * s, w, 5 * s), Tint.of(CarSprite.SHADOW))
	var pivot := Vector2(gx, gy - (height + FLIP_PIVOT) * s)
	# Virado para o lado do voo (mostra a lateral), menos ao assentar.
	var yaw := dir * FLIP_YAW * clampf(drift.y / FLIP_FAR, 0.0, 1.0)
	ci.draw_set_transform(pivot, pose.y, Vector2.ONE)
	CarSprite.draw_shadow = false
	CarSprite.draw(ci, 0.0, FLIP_PIVOT * s, s, body, yaw, false, -1.0, model, 0)
	CarSprite.draw_shadow = true
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
