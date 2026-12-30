class_name PlayerView
extends SubViewportContainer
## Visão de um jogador: estrada, carro e HUD numa SubViewport própria.
##
## Ocupa a tela inteira (tamanho em [code]Display[/code]) ou metade dela na
## tela dividida, com o horizonte mais alto e menos segmentos desenhados.

const SKY_SPEED := 0.001
const SPLIT_HORIZON := 0.36
const SPLIT_DRAW_DISTANCE := 150
const MAP_SIZE := 56.0
## Ampliação a partir da qual o carro do jogador ainda não aparece na cena.
const CUTSCENE_MAX_ZOOM := 4.0
const MAP_SIZE_SPLIT := 44.0
const PIGEONS_DB := 0.0  ## Revoada, comparada ao motor.
const SIREN_DB := 2.0
const BONUS_DB := 4.0  ## Sons dos bônus em relação ao motor.

var player_number := 1
var racer: Racer
var race: Race
var road: RoadRenderer
var car_view: CarView
var hud: RaceHud
var overlay: RaceOverlay
var notice: RaceNotice
var sky_notice: SkyNotice
var popup: BonusPopup
var talk: RivalTalk
var boost: BoostFx
var wind: SlipstreamFx
var mini_map: MiniMap
var weather_fx: WeatherOverlay
var wind_fx: WindFx
var hot_sun: HotSun
var shimmer: HeatShimmer
var engine_sound: EngineSound
var indoor := 0.0  ## Quanto o carro está dentro de um túnel (0 a 1).
var _sky_offset := 0.0
var _sky_prev := 0.0
var _viewport: SubViewport
var _hud_layer: CanvasLayer
var _split := false
var _was_crashed := false
var _shiver := 0.0  ## Segundos até a próxima vibração do calçamento ou do atoleiro.
var _was_floating := false  ## Aquaplanando no quadro anterior.
var _sky: SkyChange
var _lamp_light := 0.0  ## Luz de poste sobre o carro do jogador (0 a 1).


## Monta a visão para [param view_size] pixels.
func setup(p_race: Race, p_racer: Racer, number: int, view_size: Vector2i) -> void:
	race = p_race
	racer = p_racer
	player_number = number
	stretch = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_resize_viewport(view_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var viewport := SubViewport.new()
	_viewport = viewport
	viewport.canvas_item_default_texture_filter = (
		Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	)
	add_child(viewport)

	var split := view_size.y < 200
	_split = split
	road = RoadRenderer.new()
	if split:
		road.horizon_ratio = SPLIT_HORIZON
		road.draw_distance = SPLIT_DRAW_DISTANCE
	viewport.add_child(road)
	shimmer = HeatShimmer.new()
	viewport.add_child(shimmer)
	racer.offset = road.player_distance()

	car_view = CarView.new()
	car_view.color = racer.color
	car_view.model = racer.model
	boost = BoostFx.new(car_view)
	wind = SlipstreamFx.new()
	viewport.add_child(wind.node)
	viewport.add_child(boost.back)
	viewport.add_child(car_view)
	viewport.add_child(boost.front)
	car_view.car_scale = road.player_car_scale()
	weather_fx = WeatherOverlay.new()
	viewport.add_child(weather_fx)
	wind_fx = WindFx.new()
	viewport.add_child(wind_fx)
	hot_sun = HotSun.new()
	viewport.add_child(hot_sun)
	engine_sound = EngineSound.new(racer.model)
	if split:
		engine_sound.volume_db = -16.0
	add_child(engine_sound)

	var layer := CanvasLayer.new()
	viewport.add_child(layer)
	_hud_layer = layer
	hud = RaceHud.new()
	overlay = RaceOverlay.new()
	notice = RaceNotice.new()
	sky_notice = SkyNotice.new()
	popup = BonusPopup.new()
	talk = RivalTalk.new()
	for control in [popup, hud, notice, talk, sky_notice, overlay]:
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		control.size = view_size
		layer.add_child(control)
	mini_map = MiniMap.new()
	var map_size := MAP_SIZE_SPLIT if split else MAP_SIZE
	mini_map.map_size = Vector2(map_size, map_size)
	mini_map.size = mini_map.map_size
	layer.add_child(mini_map)
	mini_map.set_track(race.track)
	resize(view_size)


## Ajusta a visão a um novo tamanho (janela redimensionada, celular girado).
func resize(view_size: Vector2i) -> void:
	_resize_viewport(view_size)
	_hud_layer.scale = Vector2.ONE * PixelDetail.factor
	for control in [popup, hud, notice, talk, sky_notice, overlay]:
		control.size = view_size
	# Canto superior direito, com volta e posição centralizadas embaixo; o
	# esquerdo é do conta-giros e do câmbio.
	var map := mini_map.map_size
	var right := float(view_size.x) - (6.0 if _split else 8.0)
	mini_map.position = Vector2(right - map.x, 5 if _split else 7)
	overlay.info_anchor = Vector2(roundf(right - map.x / 2.0), mini_map.position.y + map.y + 1)
	car_view.car_scale = road.player_car_scale()
	racer.offset = road.player_distance()


## Na definição alta a SubViewport tem mais pixels e o contêiner encolhe para
## ocupar o mesmo lugar. O contêiner ajusta a SubViewport sozinho (`stretch`).
func _resize_viewport(view_size: Vector2i) -> void:
	scale = Vector2.ONE / PixelDetail.factor
	size = view_size * PixelDetail.factor


## Aplica as cores, o fundo e o detalhe do chão do tema com o clima e o período
## do dia da corrida, da largada à chegada ([param sky]).
func set_look(theme: Dictionary, sky: SkyChange) -> void:
	_sky = sky
	road.set_theme_style(theme)
	road.set_look(
		theme.get("palette", {}),
		Weather.get_weather(sky.from_weather),
		sky.period(),
		Weather.get_weather(sky.to_weather)
	)
	weather_fx.rain_color = Color(str(theme.get("rain_color", WeatherOverlay.RAIN_COLOR.to_html())))
	var fx := sky.particles()
	weather_fx.setup(fx, player_number)
	car_view.snow = fx == "snow"
	engine_sound.snow = car_view.snow
	car_view.dust_color = road.palette.grass_dark.lerp(Color("b89a6a"), 0.6)
	_apply_light()


## Usa a chuva da corrida ([param storm]; null se não chove).
func set_storm(storm: RainStorm) -> void:
	road.storm = storm
	weather_fx.storm = storm


## Usa as rajadas da corrida ([param gusts]; null se não venta).
func set_wind(gusts: WindGusts) -> void:
	wind_fx.gusts = gusts


## Atualiza escurecimento do carro e faróis com o visual atual da estrada.
func _apply_light() -> void:
	car_view.dim_color = road.fog_color
	car_view.dim_amount = road.sprite_dim * 0.5 * road.shade_left(_lamp_light)
	car_view.dim_amount = lerpf(car_view.dim_amount, 0.12, indoor)
	car_view.light_level = maxf(road.headlight_level(), indoor)
	car_view.headlights = car_view.light_level > 0.02
	car_view.night_level = road.night_level
	car_view.dry_heat = road.heat > 0.0
	wind_fx.dim = road.sprite_dim


## Acompanha a mudança de clima ou de período da corrida.
func _update_sky() -> void:
	car_view.wet = _sky.is_wet()
	engine_sound.wet = car_view.wet
	var t := _sky.blend()
	# Passos de 1/256: imperceptíveis, sem recalcular a cada quadro à toa.
	t = roundf(t * 256.0) / 256.0
	if t != road.time_blend:
		road.set_time_blend(t)
		_apply_light()


## Atualiza HUD, som e efeitos depois de [method Race.update] (um tique de
## física). A estrada é desenhada à parte, a cada quadro, por [method render].
func refresh(delta: float) -> void:
	var track := race.track
	var car := racer.car
	_update_sky()
	var seg := track.find_segment(car.position + racer.offset)
	_sky_prev = _sky_offset
	_sky_offset += SKY_SPEED * seg.curve * car.speed_percent()
	car_view.rain_intensity = weather_fx.intensity()
	car_view.update_from(car, racer.braking, delta)
	weather_fx.speed_factor = car.speed_percent()
	wind_fx.speed_factor = car.speed_percent()
	wind_fx.turn_to(seg.index, delta)
	wind_fx.wet = 1.0 if car_view.snow else _sky.wetness()
	weather_fx.wind = wind_fx.side()
	var running := race.state != Race.State.COUNTDOWN
	engine_sound.update_from(car, running, racer.throttle, racer.braking, delta)
	hud.update_from(car, car.nitro_capacity)
	overlay.update_from(race, racer)
	if racer.finished:
		# A placa de resultado fica no lugar do painel.
		for control in [popup, hud, mini_map]:
			control.visible = false
	# Na tela dividida o topo e o centro são o mesmo lugar: um aviso por vez.
	sky_notice.hold = _split and notice.kind != RaceNotice.Kind.NONE
	notice.hold = _split and sky_notice.is_active()
	notice.update_from(race, racer, delta)
	talk.update_from(race, racer, delta)
	sky_notice.wind = wind_fx.from
	sky_notice.step(delta)
	sky_notice.visible = not racer.finished  # O resultado cobre a tela.
	if boost.update_from(car, delta):
		InputSetup.rumble(player_number, 0.7, 0.35)
		car_view.burst(BoostFx.COLORS)
	wind.update_from(racer.slipstream, delta)
	engine_sound.update_wind(car, racer.slipstream, delta)
	if popup.update_from(racer, delta):
		_celebrate_bonus()
	var length := track.length()
	mini_map.update_cars(_map_dots(length))
	if car.crashed and not _was_crashed:
		InputSetup.rumble(player_number, 0.4 + 0.6 * car.speed_percent(), 0.2)
	if car.jolted:
		var long := car.jolt_kind == RoadHazard.MANHOLE
		var strength := minf(0.5 * car.jolt_power, 1.0 if long else 0.75)
		InputSetup.rumble(player_number, strength, 0.4 if long else 0.12)
	if Pigeons.startled_near(track, racer.z(length)):
		Audio.play("pigeons", randf_range(0.92, 1.08), engine_sound.volume_db + PIGEONS_DB)
	if Ambulance.calls(track, racer, delta):
		Audio.play("siren", 1.0, engine_sound.volume_db + SIREN_DB)
	_shiver -= delta
	var rough := car.surface == "cobble" or car.patch == RoadHazard.WASHBOARD
	if _shiver <= 0.0 and (rough or car.stuck > 0.0) and car.speed > 1.0:
		_shiver = 0.2
		InputSetup.rumble(player_number, 0.45 if car.stuck > 0.0 else 0.15, 0.22)
	if car.aqua > 0.0 and not _was_floating:
		InputSetup.rumble(player_number, 0.25, 0.3)
	_was_floating = car.aqua > 0.0
	_was_crashed = car.crashed


## Som e faíscas do bônus que o jogador acabou de pegar.
func _celebrate_bonus() -> void:
	car_view.burst(RoadBonus.SPARKLE[racer.last_bonus])
	match racer.last_bonus:
		RoadBonus.Kind.NITRO:
			Audio.play("pickup_nitro", 1.0, engine_sound.volume_db + BONUS_DB)
		RoadBonus.Kind.MONEY:
			Audio.play("coin", 1.0, engine_sound.volume_db + BONUS_DB)


## Desenha a estrada a cada quadro de tela, com os carros na posição
## interpolada entre os dois últimos tiques de física ([param alpha] de 0 a 1).
## Assim o movimento fica liso em monitores de 75, 120 ou 144 Hz e não
## engasga quando um quadro tem dois tiques e o seguinte nenhum.
func render(delta: float, alpha: float) -> void:
	var length := race.track.length()
	var sky := lerpf(_sky_prev, _sky_offset, alpha)
	var position := racer.render_position(alpha, length)
	road.anim_time += delta
	PowerLine.flicker(race.track, road.anim_time)
	road.lens = boost.lens()
	road.position = boost.shake() + car_view.screen_shake()
	road.update_view(race.track, position, racer.render_x(alpha), sky, _other_cars(alpha))
	talk.follow(road, race.track, alpha)
	# Com a câmera mais aberta o carro fica menor e mais perto do horizonte.
	var zoom := road.lens * boost.lunge()
	car_view.car_scale = road.player_car_scale() * boost.lunge()
	car_view.position = Vector2(0, -roundf(road.car_rise(zoom))) + road.position
	boost.place(road.vanishing_point() + road.position, Vector2(_viewport.size))
	_place_wind(position, alpha)
	_update_heat(delta)
	var light := road.lamp_light_at(position + racer.offset)
	var inside := RoadWorks.indoor(race.track.find_segment(position + racer.offset))
	if light != _lamp_light or inside != indoor:
		_lamp_light = light
		indoor = inside
		_apply_light()
	weather_fx.shelter = indoor
	weather_fx.modulate.a = 1.0 - indoor
	wind_fx.modulate.a = 1.0 - indoor
	wind_fx.center = road.vanishing_point() / PixelDetail.factor
	hot_sun.modulate.a = 1.0 - indoor
	shimmer.visible = shimmer.visible and indoor <= 0.0
	weather_fx.step(delta)
	wind_fx.step(delta)


## Liga o vento do vácuo à traseira do rival e ao carro do jogador.
func _place_wind(camera: float, alpha: float) -> void:
	var leader := racer.slipstream.leader
	if leader == null:
		return
	var length := race.track.length()
	var depth := fposmod(leader.render_z(alpha, length) - camera, length)
	var from := road.ground_point(depth, leader.render_x(alpha))
	var foot := car_view.position + car_view.base_point()
	var size := car_view.car_scale
	var shift := road.position
	wind.place(
		Vector3(from.x + shift.x, from.y + shift.y, from.z * size), Vector3(foot.x, foot.y, size)
	)


## Brilho do sol e ar tremendo, na posição atual da câmera.
func _update_heat(delta: float) -> void:
	hot_sun.update_from(road)
	shimmer.update_from(road, delta)


## Desenha a cena de pré-largada: a câmera recua da primeira fila até a
## câmera de corrida ([param shot] vem de [method GridCutscene.shot]).
func render_cutscene(delta: float, shot: Dictionary) -> void:
	var length := race.track.length()
	var target := racer.distance(length) - racer.offset
	var start := GridCutscene.start_distance(race.track, target)
	var camera := lerpf(start, target, shot.pull)
	road.camera_lift = shot.lift
	road.position.y = roundf(shot.tilt * _viewport.size.y)
	var x: float = racer.car.x * shot.pull
	road.update_view(
		race.track, fposmod(camera, length), x, _sky_offset + shot.pan, _other_cars(1.0)
	)
	_update_heat(delta)
	# O carro do jogador entra por baixo quando a câmera passa por ele.
	var at := road.ground_point(target + racer.offset - camera, racer.car.x)
	car_view.visible = target + racer.offset > camera and at.z < CUTSCENE_MAX_ZOOM
	car_view.scale = Vector2(at.z, at.z)
	var foot := Vector2(_viewport.size.x / 2.0, _viewport.size.y) * at.z
	car_view.position = (Vector2(at.x, at.y + road.position.y) - foot).round()
	car_view.light_level = road.headlight_level() * shot.lamps
	weather_fx.step(delta)
	wind_fx.step(delta)


## Liga ([param active]) ou desliga o modo da cena de pré-largada, sem HUD.
func set_cutscene(active: bool) -> void:
	for control in [popup, hud, notice, talk, sky_notice, overlay, mini_map]:
		control.visible = not active
	if active:
		return
	road.camera_lift = 0.0
	road.position = Vector2.ZERO
	car_view.visible = true
	car_view.scale = Vector2.ONE
	car_view.position = Vector2.ZERO
	_apply_light()


func _other_cars(alpha: float) -> Array:
	var cars := []
	var length := race.track.length()
	for r in race.racers:
		if r == racer:
			continue
		var z := r.render_z(alpha, length)
		(
			cars
			. append(
				{
					"z": z,
					"x": r.render_x(alpha),
					"color": r.color,
					"braking": r.braking,
					"lean": r.lean,
					"model": r.model,
					"wheel": CarSprite.wheel_phase(z),
					"boosting": r.car.is_nitro_active(),
					"tumble": r.car.tumble,
					"tumble_progress": r.car.tumble_progress(),
					"tumble_dir": r.car.tumble_dir,
				}
			)
		)
	return cars


## Pontos do mini-mapa: jogadores com "J1"/"J2" e o líder com "1º" quando
## não é um dos jogadores.
func _map_dots(length: float) -> Array:
	var leader: Racer = race.standings()[0]
	var dots := []
	var number := 0
	for r: Racer in race.racers:
		var dot := {"z": r.z(length), "kind": MiniMap.Kind.RIVAL, "label": ""}
		if r.is_player:
			number += 1
			dot.kind = MiniMap.Kind.ME if r == racer else MiniMap.Kind.PLAYER
			dot.label = Lang.t("J%d") % number
		elif r == leader:
			dot.kind = MiniMap.Kind.LEADER
			dot.label = RaceOverlay.ordinal(1)
		dots.append(dot)
	return dots
