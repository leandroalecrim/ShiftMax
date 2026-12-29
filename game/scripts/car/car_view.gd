class_name CarView
extends Node2D
## Desenha o carro do jogador visto de trás, na base da tela.

const PLAYER_COLOR := Color("1e9bd7")
const SMOKE := Color(0.35, 0.35, 0.35, 0.6)
const JOLT_HOP := 5.0  ## Pixels.
const JOLT_TIME := 0.22  ## Segundos.
const RATTLE_TIME := 0.55  ## Segundos que o carro treme depois de um bueiro aberto.
const RATTLE := 5.0  ## Pixels do carro no começo do tremor...
const RATTLE_SCREEN := 2.5  ## ...e da tela.
const WASHBOARD_SHAKE := 5.0  ## Tremor na costela de vaca.
const THROW_TIME := 0.9  ## Segundos do voo de um cone ou caixote.
const AQUA_SWAY := 0.4  ## Quanto o carro balança na aquaplanagem.
const CAR_UNITS := CarPhysics.CAR_WIDTH * Track.ROAD_WIDTH  ## Largura em unidades de mundo.
const STEP_SPEED := 220.0  ## Pixels por segundo ao subir e descer da calçada.
const SMOKE_FROM := 0.5  ## Dano a partir do qual sai fumaça.

var color := PLAYER_COLOR
## Modelo do carro (linha da folha de sprites; veja [method CarSprite.model_index]).
var model := 0
## Escala do desenho; use [method RoadRenderer.player_car_scale] para bater com
## a largura dos rivais na mesma distância.
var car_scale := 1.1
## Escurece o carro na noite e na tempestade (mesma ideia do [Tint]).
var dim_color := Color.BLACK
var dim_amount := 0.0
## Faróis acesos: desenha o facho na estrada à frente.
var headlights := false
## Força dos faróis e das lanternas (0 a 1); muda junto com o período do dia.
var light_level := 1.0
## Quanto é noite: lanternas do carro brilham.
var night_level := 0.0
## Chão molhado (spray de água) ou com neve; cor da poeira fora da pista.
var wet := false
var dry_heat := false  ## Sol forte: chão seco, que solta mais poeira.
var rain_intensity := 0.5  ## 0 a 1: mais chuva, mais água levantada.
var snow := false
var dust_color := Color("b89a6a")
var particles := CarParticles.new()
var _steer := 0.0
var _braking := false
var _bounce := 0.0
var _jolt := 0.0  ## Pulo do carro depois de um buraco (1 = acabou de cair).
var _jolt_power := 1.0
var _big_jump := false  ## No ar depois de uma lombada alta.
var _thrown := {}  ## O que voou na batida: `kind`, `time` e `side` (veja [RoadDebris]).
var _rattle := 0.0  ## Tremor do bueiro aberto (1 = acabou de cair nele).
var _lift := 0.0  ## Altura da calçada embaixo do carro, em pixels.
var _wheel := 0  ## Fase do giro das rodas.
var _time := 0.0
var _damage := 0.0
var _last_speed := 0.0
var _emit_clock := 0.0
var _spark_cooldown := 0.0
var _tumble := CarPhysics.Tumble.NONE
var _tumble_progress := 0.0
var _tumble_dir := 1.0
var _landings := 0  ## Capotagem: quedas no chão que já soltaram faíscas.


func _ready() -> void:
	CarSprite.use_material(self)


## Atualiza a animação a partir do estado da física.
func update_from(car: CarPhysics, braking: bool, delta: float) -> void:
	_time += delta
	var sway := sin(_time * 13.0) * AQUA_SWAY * car.aqua + car.aqua_dir * 0.25 * car.aqua
	_steer = lerpf(
		_steer, clampf(car.steer + sway, -1.0, 1.0), minf(delta * CarSprite.LEAN_SMOOTH, 1.0)
	)
	_braking = braking
	_wheel = CarSprite.wheel_phase(car.position)
	_damage = car.damage
	if car.tumble != _tumble:
		_landings = 0
	_tumble = car.tumble
	_tumble_progress = car.tumble_progress()
	_tumble_dir = car.tumble_dir
	var shake := 1.5 if car.offroad else 0.6
	if not car.offroad and car.surface != "":
		shake = RoadSurface.KINDS[car.surface].rough
	if car.jolted:
		_jolt = 1.0
		_jolt_power = car.jolt_power
		if car.jolt_kind == SandDune.TYPE:
			_sand_burst(_particle_base())
		if car.jolt_kind == RoadHazard.MANHOLE:
			_rattle = 1.0
		_big_jump = car.jolt_kind == RoadHazard.BUMP and car.jolt_power > SpeedBump.BIG_JUMP
	if (car.jolted or car.crashed) and RoadDebris.CHIPS.has(car.jolt_kind):
		_hit_debris(car)
	if car.patch == RoadHazard.WASHBOARD:
		shake = WASHBOARD_SHAKE
	if car.crashed:
		shake = 3.0
	var struggle := roundf(sin(_time * 55.0) * 1.5 * PixelDetail.factor) if car.stuck > 0.0 else 0.0
	var px := float(PixelDetail.factor)
	var step := 0.0
	if car.curb == CityCurb.SIDEWALK:
		step = CityCurb.HEIGHT * car_scale * CarSprite.BASE_WIDTH / CAR_UNITS
	_lift = move_toward(_lift, step, delta * STEP_SPEED * px)
	_bounce = 0.0
	if car.speed > 1.0 and _tumble == CarPhysics.Tumble.NONE:
		_bounce = roundf(sin(_time * 40.0) * shake * car.speed_percent() * px)
		_bounce -= roundf(sin(_jolt * PI) * JOLT_HOP * _jolt_power * px)
		_bounce += roundf(sin(_time * 95.0) * RATTLE * _rattle * _rattle * px)
	_bounce += struggle
	_rattle = move_toward(_rattle, 0.0, delta / RATTLE_TIME)
	_bounce -= roundf(_lift)
	_jolt = move_toward(_jolt, 0.0, delta / (JOLT_TIME * sqrt(_jolt_power)))
	if _big_jump and _jolt <= 0.0:
		_land()
	if not _thrown.is_empty():
		_thrown.time += delta
		if _thrown.time > THROW_TIME:
			_thrown = {}
	_emit(car, braking, delta)
	particles.step(delta, -_steer * car.speed_percent() * 140.0)
	_last_speed = car.speed
	queue_redraw()


## Tremor da tela depois de cair num bueiro aberto, em pixels.
func screen_shake() -> Vector2:
	var k := RATTLE_SCREEN * _rattle * _rattle * PixelDetail.factor
	return Vector2(0.0, roundf(sin(_time * 83.0) * k))


## Meio da base do carro, no chão, em pixels deste nó.
func base_point() -> Vector2:
	var size := get_viewport_rect().size if is_inside_tree() else Vector2(320, 224)
	return Vector2(roundf(size.x / 2.0), size.y - 6.0 * car_scale + _bounce)


## As partículas vivem em pixels do jogo, qualquer que seja a definição: a base
## e a escala do carro nessa medida.
func _particle_base() -> Vector2:
	return base_point() / PixelDetail.factor


func _particle_scale() -> float:
	return car_scale / PixelDetail.factor


func _draw_particles(front: bool) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * PixelDetail.factor)
	particles.draw(self, front)
	draw_set_transform(Vector2.ZERO)


## Quanto o desenho está virado (veja [method CarSprite.frame_for]).
func lean() -> float:
	return _steer


## Rajada de faíscas em volta do carro nas cores [param ramp].
func burst(ramp: Array) -> void:
	var p := particles
	for i in 16:
		var out := -1.0 if i % 2 == 0 else 1.0
		p.emit(
			(
				_particle_base()
				+ Vector2(out * p.randf_range(6, 40), p.randf_range(-34, -4)) * _particle_scale()
			),
			Vector2(out * p.randf_range(30, 110), p.randf_range(-130, -20)) * _particle_scale(),
			p.randf_range(0.3, 0.55),
			3.0,
			1.0,
			ramp,
			true,
			180.0
		)


## Solta partículas conforme o estado do carro (a 60 emissões por segundo).
func _emit(car: CarPhysics, braking: bool, delta: float) -> void:
	_emit_clock += delta
	var k := _particle_scale()
	var base := _particle_base()
	var tires := [base + Vector2(-36, -2) * k, base + Vector2(36, -2) * k]
	var pct := car.speed_percent()
	var accelerating := car.speed > _last_speed + 0.5
	var p := particles
	# Na chuva a terra vira barro e não levanta poeira.
	var loose := RoadSurface.is_loose(car) and not wet
	if car.patch != "" and pct > 0.1:
		_splash(base, RoadHazard.COLORS[car.patch], pct)
	if car.stuck > 0.0:
		_splash(base, RoadHazard.COLORS.bog.lightened(0.15), 0.9)
	elif RoadSurface.is_muddy(car) and particles.chance(pct * 0.6):
		_splash(base, RoadSurface.COLORS[car.surface + "_light"], pct * 0.8)
	if car.flood > 0.1 and pct > 0.25:
		_water_wings(base, clampf(pct * (0.6 + 0.5 * car.flood), 0.0, 1.0))
	if car.aqua > 0.3:
		_water_wings(base, car.aqua)
	while _emit_clock >= 1.0 / 60.0:
		_emit_clock -= 1.0 / 60.0
		# Fumaça de pneu: arrancada forte, freada em alta e curva fechada.
		var skid := car.skid_level(braking, accelerating) > 0.0
		if skid and not car.offroad and not wet and not loose:
			# Os pneus traseiros ficam entre o carro e a câmera: a fumaça sai
			# pelos lados e passa na frente da carroceria.
			for tire: Vector2 in tires:
				var out := signf(tire.x - base.x)
				var ramp := CarParticles.SNOW if snow else CarParticles.SMOKE
				p.emit(
					tire + Vector2(out * p.randf_range(4, 10), p.randf_range(-2, 2)) * k,
					Vector2(out * p.randf_range(15, 55), p.randf_range(-28, -6)) * k,
					p.randf_range(0.5, 0.9),
					4.0 * k,
					14.0 * k,
					ramp,
					true
				)
		# Poeira fora da pista.
		var walking := car.curb == CityCurb.SIDEWALK
		if car.curb == CityCurb.SCRAPE and pct > 0.1:
			_scrape(base, signf(car.x), pct)
		if ((car.offroad and not walking) or loose) and pct > 0.08 and p.chance(0.4 + pct):
			var puff := 1.5 if dry_heat else 1.0
			var tire2: Vector2 = tires[p._rng.randi() % 2]
			var out2 := signf(tire2.x - base.x)
			var earth: Color = (
				dust_color if car.offroad else RoadSurface.COLORS[car.surface + "_light"]
			)
			var dust := [earth.lightened(0.25), earth, earth.darkened(0.25)]
			p.emit(
				tire2 + Vector2(out2 * p.randf_range(2, 10), 0) * k,
				Vector2(out2 * p.randf_range(10, 60), p.randf_range(-45, -10)) * k,
				p.randf_range(0.4, 0.8) * puff,
				3.0 * k * puff,
				11.0 * k * puff,
				dust,
				true,
				60.0
			)
		# Spray de água ou neve levantado pelos pneus.
		var water := lerpf(0.4, 1.6, rain_intensity) if wet else 1.0
		if (wet or snow) and pct > 0.25 and p.chance(pct * water):
			var tire3: Vector2 = tires[p._rng.randi() % 2]
			var side := signf(tire3.x - base.x)
			var ramp2 := CarParticles.SNOW if snow else CarParticles.SPRAY
			p.emit(
				tire3 + Vector2(side * 6, -4) * k,
				Vector2(side * p.randf_range(20, 70), p.randf_range(-90, -40)) * k,
				p.randf_range(0.25, 0.45),
				1.0,
				2.0 * k,
				ramp2,
				true,
				260.0
			)
			# Névoa d'água atrás dos pneus, que se abre e some pontilhada.
			if p.chance(0.5):
				p.emit(
					tire3 + Vector2(side * p.randf_range(0, 8), -2) * k,
					Vector2(side * p.randf_range(10, 40), p.randf_range(-35, -10)) * k,
					p.randf_range(0.3, 0.55),
					4.0 * k,
					13.0 * k,
					[ramp2[1], ramp2[2], ramp2[2]],
					true
				)
	_emit_tumble(base, delta)
	# Faíscas da batida: uma rajada só quando começa o impacto, saindo das
	# quinas do carro para fora.
	if car.crashed and _spark_cooldown <= 0.0:
		_spark_cooldown = 0.35
		for i in 12:
			var out3 := -1.0 if i % 2 == 0 else 1.0
			p.emit(
				base + Vector2(out3 * p.randf_range(30, 38), p.randf_range(-22, -8)) * k,
				Vector2(out3 * p.randf_range(50, 140), p.randf_range(-130, -30)),
				p.randf_range(0.25, 0.45),
				2.0,
				1.0,
				CarParticles.SPARK,
				true,
				380.0
			)
	_spark_cooldown -= delta


## Queda depois do pulo na lombada: faíscas do assoalho e tremor.
func _land() -> void:
	_big_jump = false
	_rattle = 0.7
	var p := particles
	var k := _particle_scale()
	for i in 14:
		var out := -1.0 if i % 2 == 0 else 1.0
		p.emit(
			_particle_base() + Vector2(out * p.randf_range(8, 36), p.randf_range(-4, 0)) * k,
			Vector2(out * p.randf_range(30, 130), p.randf_range(-70, -10)) * k,
			p.randf_range(0.2, 0.45),
			2.0,
			1.0,
			CarParticles.SPARK,
			true,
			240.0
		)


## A sombra fica no chão enquanto o carro está no ar.
func _draw_jump_shadow(size: Vector2) -> void:
	var ground := size.y - 6.0 * car_scale
	for i in 4:
		var half := (38.0 - i * i * 1.6) * car_scale
		var h := maxf(1.0, 1.6 * car_scale)
		for side: float in [-1.0, 1.0]:
			var y := ground + side * i * h
			if i > 0 or side > 0.0:
				draw_rect(
					Rect2(roundf(size.x / 2.0 - half), roundf(y), roundf(half * 2.0), ceilf(h)),
					Color(0.0, 0.0, 0.0, 0.38)
				)


## Pedaços do que estava na pista; o que é leve sai voando inteiro e o
## resto se desfaz em mais pedaços.
func _hit_debris(car: CarPhysics) -> void:
	var p := particles
	var k := _particle_scale()
	var chips: Array = RoadDebris.CHIPS[car.jolt_kind]
	var light := RoadDebris.is_light(car.jolt_kind)
	for i in 22 if light else 44:
		var out := p.randf_range(-1.0, 1.0)
		p.emit(
			_particle_base() + Vector2(out * 40.0, p.randf_range(-26, -2)) * k,
			Vector2(out * p.randf_range(40, 150), p.randf_range(-170, -30)) * k,
			p.randf_range(0.35, 0.8),
			5.0 * k,
			2.0 * k,
			[chips[i % chips.size()]],
			true,
			330.0
		)
	if light:
		var side := -1.0 if p.chance(0.5) else 1.0
		_thrown = {"kind": car.jolt_kind, "time": 0.0, "side": side}


## Cone, caixote ou pneu girando no ar por cima do carro.
func _draw_thrown(size: Vector2) -> void:
	var t: float = _thrown.time / THROW_TIME
	var k := car_scale * CarSprite.BASE_WIDTH / CAR_UNITS * lerpf(1.0, 1.5, t)
	var x: float = size.x / 2.0 + _thrown.side * (20.0 + 130.0 * t) * car_scale
	var up := (40.0 + 230.0 * t - 330.0 * t * t) * car_scale
	draw_set_transform(Vector2(x, size.y - up), _thrown.side * t * 9.0)
	SceneryCatalog.draw_plain(self, _thrown.kind, k)
	draw_set_transform(Vector2.ZERO)


## Pneu raspando no meio-fio, do lado [param side]: fumaça e faíscas da roda.
func _scrape(base: Vector2, side: float, pct: float) -> void:
	var p := particles
	var k := _particle_scale()
	var at := base + Vector2(side * p.randf_range(38, 44), p.randf_range(-8, -1)) * k
	var spark := p.chance(0.5)
	p.emit(
		at,
		Vector2(-side * p.randf_range(5, 60), p.randf_range(-110, -20) * pct) * k,
		p.randf_range(0.2, 0.4),
		(2.0 if spark else 4.0) * k,
		(1.0 if spark else 11.0) * k,
		CarParticles.SPARK if spark else CarParticles.SMOKE,
		true,
		260.0 if spark else 0.0
	)


## A areia do monte que voa por cima e pelos lados do carro.
func _sand_burst(base: Vector2) -> void:
	var p := particles
	var k := _particle_scale()
	for i in 46:
		var out := p.randf_range(-1.0, 1.0)
		var clump := i % 3 == 0
		p.emit(
			base + Vector2(out * 48.0, p.randf_range(-34, 0)) * k,
			Vector2(out * p.randf_range(60, 190), p.randf_range(-190, -40)) * k,
			p.randf_range(0.45, 1.0),
			(12.0 if clump else 4.0) * k,
			(20.0 if clump else 2.0) * k,
			SandDune.SAND,
			true,
			150.0 if clump else 340.0
		)


## Lençóis de água que se abrem dos dois lados do carro na aquaplanagem.
func _water_wings(base: Vector2, level: float) -> void:
	var p := particles
	var k := _particle_scale()
	for out: float in [-1.0, 1.0]:
		p.emit(
			base + Vector2(out * p.randf_range(34, 46), p.randf_range(-6, 0)) * k,
			Vector2(out * p.randf_range(110, 230), p.randf_range(-120, -50)) * level * k,
			p.randf_range(0.3, 0.5),
			5.0 * k,
			2.0 * k,
			CarParticles.SPRAY,
			true,
			330.0
		)


## Lama, água, areia ou grão que os pneus levantam ao passar numa mancha.
func _splash(base: Vector2, color: Color, pct: float) -> void:
	var p := particles
	for i in 4:
		var out := -1.0 if i % 2 == 0 else 1.0
		p.emit(
			base + Vector2(out * p.randf_range(26, 42), p.randf_range(-6, 0)) * _particle_scale(),
			(
				Vector2(out * p.randf_range(30, 120), p.randf_range(-150, -50) * pct)
				* _particle_scale()
			),
			p.randf_range(0.25, 0.5),
			3.0 * _particle_scale(),
			1.0,
			[color.lightened(0.35), color, color.darkened(0.2)],
			true,
			320.0
		)


## Fumaça dos pneus no rodopio; faíscas e poeira a cada vez que a
## capotagem bate no chão.
func _emit_tumble(base: Vector2, delta: float) -> void:
	var p := particles
	var k := _particle_scale()
	var spinning := _tumble == CarPhysics.Tumble.SPIN or _tumble == CarPhysics.Tumble.SPIN_LONG
	if _tumble == CarPhysics.Tumble.FLIP:
		var landings := CarTumble.flip_landings(_tumble_progress)
		if landings > _landings:
			_landings = landings
			_land_burst(base)
	if spinning and _tumble_progress < 0.95 and p.chance(delta * 40.0):
		var side := p.randf_range(-1.0, 1.0)
		p.emit(
			base + Vector2(side * 50.0, p.randf_range(-6, 0)) * k,
			Vector2(side * p.randf_range(20, 60), p.randf_range(-30, -8)) * k,
			p.randf_range(0.5, 0.9),
			5.0 * k,
			16.0 * k,
			CarParticles.SNOW if snow else CarParticles.SMOKE,
			true
		)


func _land_burst(base: Vector2) -> void:
	var p := particles
	var k := _particle_scale()
	for i in 12:
		var out := -1.0 if i % 2 == 0 else 1.0
		p.emit(
			base + Vector2(out * p.randf_range(10, 50), p.randf_range(-8, 0)) * k,
			Vector2(out * p.randf_range(60, 160), p.randf_range(-150, -40)),
			p.randf_range(0.25, 0.5),
			2.0,
			1.0,
			CarParticles.SPARK,
			true,
			380.0
		)
	var dust := [dust_color.lightened(0.25), dust_color, dust_color.darkened(0.25)]
	for i in 8:
		var out2 := p.randf_range(-1.0, 1.0)
		p.emit(
			base + Vector2(out2 * 50.0, -2.0) * k,
			Vector2(out2 * p.randf_range(30, 90), p.randf_range(-50, -15)) * k,
			p.randf_range(0.5, 0.9),
			5.0 * k,
			18.0 * k,
			dust,
			true,
			40.0
		)


func _draw() -> void:
	var size := get_viewport_rect().size
	_draw_car(size)
	if not _thrown.is_empty():
		_draw_thrown(size)


func _draw_car(size: Vector2) -> void:
	if _big_jump:
		_draw_jump_shadow(size)
	_draw_particles(false)
	var tumbling := _tumble != CarPhysics.Tumble.NONE
	if headlights and not tumbling:
		_draw_headlights(size)
	Tint.color = dim_color
	Tint.amount = dim_amount
	if tumbling:
		CarTumble.draw(
			self,
			roundf(size.x / 2.0),
			size.y - 6.0 * car_scale,
			car_scale,
			color,
			_tumble,
			_tumble_progress,
			_tumble_dir,
			model,
			true
		)
		Tint.reset()
		if _damage >= SMOKE_FROM:
			_draw_smoke(size)
		_draw_particles(true)
		return
	CarSprite.draw(
		self,
		roundf(size.x / 2.0),
		size.y - 6.0 * car_scale + _bounce,
		car_scale,
		color,
		_steer,
		_braking,
		-1.0,
		model,
		_wheel
	)
	Tint.reset()
	if night_level > 0.05:
		CarSprite.draw_tail_glow(
			self,
			roundf(size.x / 2.0),
			size.y - 6.0 * car_scale + _bounce,
			car_scale,
			night_level,
			_braking,
			model,
			_steer
		)
	if _damage >= SMOKE_FROM:
		_draw_smoke(size)
	_draw_particles(true)


func _draw_headlights(size: Vector2) -> void:
	var k := car_scale
	var base_y := size.y - 20.0 * k
	var top_y := size.y * 0.58
	var px := float(PixelDetail.factor)
	var cx := size.x / 2.0 + _steer * 12.0 * px
	var light := Color(1.0, 0.95, 0.7, 0.10 * light_level)
	for spread in [1.0, 0.6]:
		draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(size.x / 2.0 - 30.0 * k, base_y),
					Vector2(size.x / 2.0 + 30.0 * k, base_y),
					Vector2(cx + 70.0 * px * spread, top_y),
					Vector2(cx - 70.0 * px * spread, top_y),
				]
			),
			light
		)


func _draw_smoke(size: Vector2) -> void:
	var puffs := int(remap(_damage, SMOKE_FROM, 1.0, 2.0, 5.0))
	for i in puffs:
		var t := fmod(_time * 1.5 + i / float(puffs), 1.0)
		var k := car_scale
		var pos := Vector2(
			size.x / 2.0 + sin(i * 2.3 + _time) * 10.0 * k, size.y - (40.0 + t * 30.0) * k
		)
		draw_circle(pos, (4.0 + t * 8.0) * k, Color(SMOKE, SMOKE.a * (1.0 - t)))
