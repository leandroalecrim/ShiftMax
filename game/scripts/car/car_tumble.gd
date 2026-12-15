class_name CarTumble
extends RefCounted
## Carro rodopiando (batida lenta) ou capotando (batida rápida).
##
## Tudo sai de assets/sprites/car_spin.png (tools/art/make_car_spin.py): uma
## volta inteira em torno do centro do carro, com as mesmas cores-marcador da
## folha normal. Nas cambalhotas o carro fica de perfil e o desenho gira no
## plano da tela (bico para baixo, teto no chão, traseira para cima...).

## Rodopio: volta inteira em torno do centro (tools/art/make_car_spin.py).
const SPIN_PATH := "res://assets/sprites/car_spin.png"
const SPIN_MIPS_PATH := "res://assets/sprites/car_spin_mips.png"
const SPIN_META_PATH := "res://data/car_spin.json"
## Capotagem (segundos): vira de lado no chão, 3 cambalhotas baixas (cada
## uma é um pulinho que volta a tocar o chão) e um giro no chão até ficar de
## costas para a câmera. O carro fica no centro da tela.
const FLIP_TURN_IN := 0.2
const FLIP_HOP := 0.4
const FLIP_HOPS := 3
const FLIP_HOP_HEIGHT := 26.0  ## Pixels na escala 1 (cerca de uma altura do carro).
## Centro do giro, acima do chão (meia altura do carro de lado).
const PIVOT := 16.0
## Meio comprimento do carro de perfil (pixels na escala 1): nas cambalhotas o
## centro sobe o bastante para o bico e a traseira não entrarem no chão.
const HALF_LENGTH := 86.0
## Escala nas cambalhotas: de perfil o carro é bem mais comprido que largo, e
## em pé não caberia na tela.
const FLIP_SCALE := 0.7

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
	var s := scale
	if s * CarSprite.BASE_WIDTH < 2.0:
		return
	var p := pose(kind, progress, dir)
	s *= p.scale
	var m := spin_meta()
	var frames := int(m.get("frames", 1))
	var f: Array = m.get("frame", [240, 120])
	var size := Vector2(f[0], f[1])
	var models: Array = m.get("models", [])
	var row := clampi(model, 0, maxi(models.size() - 1, 0))
	var col := posmod(roundi(fposmod(p.yaw, 360.0) / 360.0 * frames), frames)
	var name: String = models[row] if row < models.size() else ""
	var anc: Array = (m.get("rear_anchor", {}) as Dictionary).get(name, m.get("anchor", [120, 78]))
	var center := Vector2(m.get("anchor", [120, 78])[0], m.get("anchor", [120, 78])[1])
	# A base (pneus traseiros) fica parada; o carro gira em volta do centro,
	# que está um pouco à frente na tela.
	var ground := Vector2(cx, by) - Vector2(0.0, float(anc[1]) - center.y) * s
	CarSprite.ensure_filter(ci)
	# A sombra fica no chão e encolhe com a altura.
	var shrink := 1.0 - 0.4 * clampf(p.height / (FLIP_HOP_HEIGHT + HALF_LENGTH), 0.0, 1.0)
	var w := 112.0 * s * shrink
	ci.draw_rect(Rect2(ground.x - w / 2.0, ground.y - 4 * s, w, 7 * s), Tint.of(CarSprite.SHADOW))
	var pivot_in_frame := center - Vector2(0.0, PIVOT)
	var pivot := ground - Vector2(0.0, PIVOT + p.height) * s
	var src := Rect2(Vector2(col * size.x, row * size.y), size)
	var dest := Rect2(-pivot_in_frame * s, size * s)
	var rolled: bool = p.roll != 0.0
	if rolled:
		ci.draw_set_transform(pivot, p.roll, Vector2.ONE)
	else:
		dest.position += pivot
		if s >= 0.9:
			dest.position = dest.position.round()
	CarSprite.use_material(ci)
	ci.draw_texture_rect_region(spin_sheet(), dest, src, Color(body, CarSprite.CAR_ALPHA))
	if Tint.amount > 0.0:
		var fog := Tint.color
		fog.a = CarSprite.safe_alpha(Tint.amount)
		ci.draw_texture_rect_region(CarSprite.silhouette_texture(spin_sheet()), dest, src, fog)
	if rolled:
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Pose da animação: "yaw" (graus, 0 = de costas para a câmera, girando
## para o lado [param dir]), "height" (pixels na escala 1 acima do chão) e
## "roll" (radianos no plano da tela, nas cambalhotas) e "scale".
static func pose(kind: int, progress: float, dir: float) -> Dictionary:
	var p := clampf(progress, 0.0, 1.0)
	var out := {"yaw": 0.0, "height": 0.0, "roll": 0.0, "scale": 1.0}
	match kind:
		CarPhysics.Tumble.SPIN:
			out.yaw = dir * 360.0 * p
			return out
		CarPhysics.Tumble.SPIN_LONG:
			out.yaw = dir * 720.0 * p
			return out
	var t := p * CarPhysics.FLIP_TIME
	var air_end := FLIP_TURN_IN + FLIP_HOP * FLIP_HOPS
	if t < FLIP_TURN_IN:
		# Vira de lado, ainda no chão, encostado no obstáculo.
		var a := t / FLIP_TURN_IN
		out.yaw = dir * 90.0 * a
		out.scale = lerpf(1.0, FLIP_SCALE, a)
	elif t < air_end:
		var k := (t - FLIP_TURN_IN) / FLIP_HOP
		var u := k - floorf(k)
		out.yaw = dir * 90.0
		out.roll = dir * TAU * k
		out.scale = FLIP_SCALE
		# Pulinho, mais o quanto o carro em pé precisa subir para não
		# atravessar o chão (relativo ao tamanho com que é desenhado).
		var lift := maxf(
			0.0, absf(sin(out.roll)) * HALF_LENGTH - PIVOT * (1.0 - absf(cos(out.roll)))
		)
		out.height = (4.0 * u * (1.0 - u) * FLIP_HOP_HEIGHT) / FLIP_SCALE + lift
	else:
		# Caiu de lado: mais um giro no chão até ficar de costas de novo.
		var v := clampf((t - air_end) / maxf(CarPhysics.FLIP_TIME - air_end, 0.001), 0.0, 1.0)
		out.yaw = dir * (90.0 + 270.0 * v)
		out.scale = lerpf(FLIP_SCALE, 1.0, smoothstep(0.0, 0.5, v))
	return out


## Quantas vezes a capotagem já bateu no chão depois de um pulo (0 a 3).
static func flip_landings(progress: float) -> int:
	var t := clampf(progress, 0.0, 1.0) * CarPhysics.FLIP_TIME
	return clampi(floori((t - FLIP_TURN_IN) / FLIP_HOP), 0, FLIP_HOPS)
