class_name CarView
extends Node2D
## Desenha o carro do jogador visto de trás, na base da tela.

const PLAYER_COLOR := Color("1e9bd7")
const SMOKE := Color(0.35, 0.35, 0.35, 0.6)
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
var rain_intensity := 0.5  ## 0 a 1: mais chuva, mais água levantada.
var snow := false
var dust_color := Color("b89a6a")
var particles := CarParticles.new()
var _steer := 0.0
var _braking := false
var _nitro := false
var _bounce := 0.0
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
	_steer = lerpf(_steer, car.steer, minf(delta * CarSprite.LEAN_SMOOTH, 1.0))
	_braking = braking
	_wheel = CarSprite.wheel_phase(car.position)
	_nitro = car.is_nitro_active()
	_damage = car.damage
	if car.tumble != _tumble:
		_landings = 0
	_tumble = car.tumble
	_tumble_progress = car.tumble_progress()
	_tumble_dir = car.tumble_dir
	var shake := 1.5 if car.offroad else 0.6
	if car.crashed:
		shake = 3.0
	_bounce = 0.0
	if car.speed > 1.0 and _tumble == CarPhysics.Tumble.NONE:
		_bounce = roundf(sin(_time * 40.0) * shake * car.speed_percent())
	_emit(car, braking, delta)
	particles.step(delta, -_steer * car.speed_percent() * 140.0)
	_last_speed = car.speed
	queue_redraw()


## Solta partículas conforme o estado do carro (a 60 emissões por segundo).
func _emit(car: CarPhysics, braking: bool, delta: float) -> void:
	_emit_clock += delta
	var size := get_viewport_rect().size if is_inside_tree() else Vector2(320, 224)
	var k := car_scale
	var base := Vector2(roundf(size.x / 2.0), size.y - 6.0 * k + _bounce)
	var tires := [base + Vector2(-36, -2) * k, base + Vector2(36, -2) * k]
	var pct := car.speed_percent()
	var accelerating := car.speed > _last_speed + 0.5
	var p := particles
	while _emit_clock >= 1.0 / 60.0:
		_emit_clock -= 1.0 / 60.0
		# Fumaça de pneu: arrancada forte, freada em alta e curva fechada.
		var skid := accelerating and pct < 0.25 and car.speed > 1.0
		skid = skid or (braking and pct > 0.35) or (absf(car.steer) > 0.8 and pct > 0.75)
		if skid and not car.offroad and not wet:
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
		if car.offroad and pct > 0.08 and p.chance(0.4 + pct):
			var tire2: Vector2 = tires[p._rng.randi() % 2]
			var out2 := signf(tire2.x - base.x)
			var dust := [dust_color.lightened(0.25), dust_color, dust_color.darkened(0.25)]
			p.emit(
				tire2 + Vector2(out2 * p.randf_range(2, 10), 0) * k,
				Vector2(out2 * p.randf_range(10, 60), p.randf_range(-45, -10)) * k,
				p.randf_range(0.4, 0.8),
				3.0 * k,
				11.0 * k,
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
		# Chama do nitro: bolas de fogo que abrem nos escapamentos (vêm na
		# direção da câmera, então crescem em vez de escorrer).
		if car.is_nitro_active():
			var pipes := CarSprite.points("exhausts", model, _steer)
			for i in 4:
				var ex: Vector2 = pipes[i % pipes.size()] if not pipes.is_empty() else Vector2.ZERO
				p.emit(
					base + (ex + Vector2(p.randf_range(-1, 1), 0)) * k,
					Vector2(p.randf_range(-30, 30), p.randf_range(-25, 15)) * k,
					p.randf_range(0.08, 0.16),
					3.0 * k,
					9.0 * k,
					CarParticles.FLAME,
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


## Fumaça dos pneus no rodopio; faíscas e poeira a cada vez que a
## capotagem bate no chão.
func _emit_tumble(base: Vector2, delta: float) -> void:
	var p := particles
	var k := car_scale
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
	var k := car_scale
	Audio.play("crash", p.randf_range(0.7, 0.85))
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
	var flame := -1.0  # A chama agora vem das partículas.
	particles.draw(self, false)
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
			model
		)
		Tint.reset()
		if _damage >= SMOKE_FROM:
			_draw_smoke(size)
		particles.draw(self, true)
		return
	CarSprite.draw(
		self,
		roundf(size.x / 2.0),
		size.y - 6.0 * car_scale + _bounce,
		car_scale,
		color,
		_steer,
		_braking,
		flame,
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
	particles.draw(self, true)


func _draw_headlights(size: Vector2) -> void:
	var k := car_scale
	var base_y := size.y - 20.0 * k
	var top_y := size.y * 0.58
	var cx := size.x / 2.0 + _steer * 12.0
	var light := Color(1.0, 0.95, 0.7, 0.10 * light_level)
	for spread in [1.0, 0.6]:
		draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(size.x / 2.0 - 30.0 * k, base_y),
					Vector2(size.x / 2.0 + 30.0 * k, base_y),
					Vector2(cx + 70.0 * spread, top_y),
					Vector2(cx - 70.0 * spread, top_y),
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
