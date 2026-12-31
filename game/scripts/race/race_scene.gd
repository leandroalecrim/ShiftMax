extends Node2D
## Corrida contra rivais de IA: corrida rápida (1 ou 2 jogadores, tela
## dividida) ou uma etapa do campeonato, quando `Session` tem uma carreira.
##
## O número de jogadores vem de `InputSetup.player_count` (definido na tela de
## seleção). Na corrida rápida, Start/Enter recomeça ao fim; no campeonato,
## registra o resultado e volta para a tela do campeonato. Antes da contagem
## passa a cena de pré-largada ([GridCutscene]; START pula). Durante a corrida,
## Start ou Esc pausa (continuar, recomeçar ou sair); T alterna o
## câmbio do jogador 1, F3 mostra FPS e custo por quadro e, na corrida
## rápida, F4 troca o clima, F5 o horário e F6 força uma mudança de céu
## (atalhos de teste).

const FIELD_SIZE := 20
const DIVIDER := 2
const DIVIDER_COLOR := Color("101010")
const PLAYER_NAMES: Array[String] = ["Jogador 1", "Jogador 2"]
const MUSIC_FADE := 3.0  ## Duração da troca de música, em segundos.
const SOAK_EVERY := 0.5  ## Segundos entre um trecho de terra encharcado (ou seco) e outro.
const SOAK_MARGIN := 8  ## Segmentos de folga além do que o jogador vê.
const MAIN_MENU := "res://scenes/main_menu.tscn"
const CHAMPIONSHIP := "res://scenes/championship.tscn"

var track: Track
var race: Race
var players: Array[Racer] = []
var views: Array[PlayerView] = []

## Tempo gasto (ms) num tique de simulação e no preparo do desenho de um
## quadro, para a E5-03 (F3 mostra os dois).
var last_update_ms := 0.0
var last_render_ms := 0.0
var weather_id := Weather.CLEAR
## Período do dia da largada (veja [DayTime]).
var period := {"from": DayTime.DAY, "to": DayTime.DAY}
## Clima e período da corrida, da largada à chegada.
var sky: SkyChange
var forced_change := ""  ## Teste: mudança de céu certa, em vez do sorteio.
var _beep := 0
var _storm: RainStorm  ## Só existe quando chove em algum momento.
var _flood_laps := 0.0  ## Voltas já contadas na subida da água.
var _wind: WindGusts  ## Só existe quando venta em algum momento.
var _sky_turned := false  ## Já avisou a mudança e trocou a música.
var _soak_in := 0.0
var _finish_played := false
var _next_song := ""  ## Música do período de chegada (veja [member sky]).
var _perf_label: Label
var _pause: PauseMenu
var _divider: ColorRect
var _cutscene: GridCutscene  ## Só existe enquanto a pré-largada toca.
var _cutscene_canvas: Control


func _ready() -> void:
	if Session.in_championship():
		InputSetup.configure(1)
		track = Session.current_track()
		weather_id = Session.current_weather()
		period = Session.current_period()
	else:
		track = Session.quick_build_track()
		weather_id = Session.quick_resolve_weather()
		period = DayTime.for_theme(Session.quick_theme(), randi(), weather_id)
	_update_detail()
	Display.size_changed.connect(_on_screen_changed)
	start_race()
	_start_cutscene()


func start_race() -> void:
	for view in views:
		view.queue_free()
	views.clear()
	players.clear()
	for child in get_children():
		child.queue_free()

	var count: int = InputSetup.player_count
	var champ := Session.in_championship()
	var theme: Dictionary = Session.current_theme() if champ else Session.quick_theme()
	race = Race.new(track)
	sky = SkyChange.roll(theme, weather_id, period, race.laps, randi(), forced_change)
	PowerLine.install(track, sky.period())
	RoadBonus.install(track, champ)
	if not track.crossings.is_empty():
		Ambulance.prepare()
	for i in count:
		var name: String = Session.career.player_name if champ else PLAYER_NAMES[i]
		var car_id := _car_id(i)
		var alt := i == 1 and car_id == _car_id(0)
		var body := Dealer.car_color(Session.career) if champ else Cars.color_of(car_id, alt)
		var racer := race.add_player(name, body, 0.0)
		racer.model = Cars.model_of(car_id)
		if champ:
			racer.title = PlayerName.of(Session.career, name)
			Session.career.apply_to_car(Session.catalog, racer.car)
		else:
			Cars.apply(racer.car, car_id)
		racer.car.gearbox.mode = Settings.gearbox_mode(i + 1)
		players.append(racer)
	var power_scale: float = Session.rival_power_scale() if champ else 1.0
	var ref: Array = Session.quick_track_ref(Session.quick_track)
	if champ:
		ref = Challenge.place(Session.career)
	var rivals := Rivals.grid_for(Session.championship, ref, weather_id, period, Session.career)
	race.add_rivals(rivals, FIELD_SIZE - count, randi(), power_scale)
	for r in race.racers:
		r.car.set_weather(sky.weather_now())
		# Rivais e a corrida rápida usam o pneu certo; no campeonato, o jogador pode trocar.
		r.car.rain_tires = Weather.is_wet(weather_id)
	if champ:
		players[0].car.rain_tires = Session.uses_rain_tires()

	_install_weather()
	var screen := Display.size
	var view_h := _view_height(race_area(screen).size.y, count)
	for i in count:
		var view := PlayerView.new()
		add_child(view)
		view.setup(race, players[i], i + 1, Vector2i(screen.x, view_h))
		view.position = Vector2(0, i * (view_h + DIVIDER))
		view.set_look(theme, sky)
		view.set_storm(_storm)
		view.set_wind(_wind)
		view.overlay.race_info = _race_info()
		if champ:
			view.overlay.finish_hint = "START / ENTER: continuar"
		views.append(view)
	if count > 1:
		_divider = ColorRect.new()
		_divider.color = DIVIDER_COLOR
		add_child(_divider)
	race.setup_grid(StartGrid.order_for(Session.career) if champ else [])
	_start_audio()
	Audio.prepare_race()
	CarTumble.prepare(players.map(func(r: Racer) -> int: return r.model))
	_perf_label = Label.new()
	_perf_label.add_theme_font_size_override("font_size", 8)
	_perf_label.position = Vector2(screen.x / 2.0 - 30, 2)
	_perf_label.visible = false
	add_child(_perf_label)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_pause = PauseMenu.new()
	layer.add_child(_pause)
	_layout(screen)
	_pause.restart_requested.connect(start_race)
	_pause.quit_requested.connect(_quit)


## Chuva, vento, lama e alagamento da corrida, como estão na largada.
func _install_weather() -> void:
	_sky_turned = not sky.changes()
	_soak_in = 0.0
	_storm = RainStorm.for_weather(sky.rainy_weather(), randi())
	_wind = WindGusts.new(randi()) if sky.has_wind() else null
	if _wind:
		_wind.set_track(track)
	RoadSurface.dry(track)
	track.flood = 0.0
	_flood_laps = 0.0
	if _storm:
		Umbrella.prepare()
		_storm.amount = sky.rain()
		_storm.intensity *= _storm.amount
		if Weather.is_wet(sky.from_weather):
			RoadSurface.soak(track, track.segments.size())
		RoadFlood.install(track, _storm.intensity)
	Umbrella.install(track, sky.rain())


## Cidade (`place`), estado e etapa (`detail`), estado (`region`) e
## id do estado (`state`) da corrida, para a pré-largada e o resultado.
func _race_info() -> Dictionary:
	var ref: Array = Session.quick_track_ref(Session.quick_track)
	if Session.in_championship():
		ref = Challenge.place(Session.career)
	if ref[0] < 0:
		var place := Lang.t("Circuito de Teste")
		return {"place": place, "detail": Lang.t("Corrida rápida"), "region": "", "state": ""}
	var champ := Challenge.venue(Session.career, Session.championship)
	var region := champ.region(ref[0])
	var stage := [Championship.label_of(region), ref[1] + 1, champ.races_per_region()]
	var detail := Lang.t("%s - Corrida %d de %d") % stage
	if Challenge.active(Session.career):
		detail = Lang.t("%s - Desafio do rival") % stage[0]
	return {
		"place": champ.race(ref[0], ref[1]).name,
		"detail": detail,
		"region": Championship.label_of(region),
		"state": String(region.id),
	}


## Pré-largada: só na primeira largada (recomeçar vai direto à contagem).
func _start_cutscene() -> void:
	var info := _race_info()
	_cutscene = GridCutscene.new(
		info.place, info.detail, weather_id, String(period.from), true, DayTime.darkness_of(period)
	)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_cutscene_canvas = Control.new()
	_cutscene_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutscene_canvas.draw.connect(_draw_cutscene)
	layer.add_child(_cutscene_canvas)
	for view in views:
		view.set_cutscene(true)
	TouchControls.tap_anywhere = true


func _draw_cutscene() -> void:
	if _cutscene:
		_cutscene.draw(_cutscene_canvas, Rect2(race_area(Display.size)), views.size() > 1)


func _end_cutscene() -> void:
	_cutscene = null
	_cutscene_canvas.get_parent().queue_free()
	TouchControls.tap_anywhere = false
	for view in views:
		view.set_cutscene(false)


## Área da corrida: a tela toda; com a tela em pé (celular), uma faixa no
## alto com a proporção de tela deitada, deixando embaixo espaço para os
## controles de toque.
static func race_area(screen: Vector2i) -> Rect2i:
	var h := mini(screen.y, Display.MAX_SIZE.y)
	var top := (screen.y - h) / 6
	return Rect2i(0, top, screen.x, h)


## Altura de cada visão: a área toda, ou metade dela na tela dividida.
static func _view_height(area_h: int, count: int) -> int:
	return area_h if count == 1 else (area_h - DIVIDER) / 2


## Reposiciona as visões quando o tamanho da tela muda.
func _layout(screen: Vector2i) -> void:
	_update_detail()
	var area := race_area(screen)
	var view_h := _view_height(area.size.y, views.size())
	for i in views.size():
		views[i].resize(Vector2i(area.size.x, view_h))
		views[i].position = Vector2(0, area.position.y + i * (view_h + DIVIDER))
	TouchControls.race_rect = Rect2(area)
	if is_instance_valid(_divider):
		_divider.position = Vector2(0, area.position.y + view_h)
		_divider.size = Vector2(screen.x, DIVIDER)
	if _pause:
		_pause.size = Vector2(screen)
		var ratio := PlayerView.SPLIT_HORIZON if views.size() > 1 else 0.5
		_pause.horizon_y = area.position.y + view_h * ratio
	if _perf_label:
		_perf_label.position = Vector2(screen.x / 2.0 - 30, 2)


func _unhandled_input(event: InputEvent) -> void:
	if _cutscene:
		if event.is_action_pressed("ui_start") or event.is_action_pressed("ui_cancel"):
			_cutscene.skip()
			_mark_handled()
		return
	var finished := race.state == Race.State.FINISHED
	# Terminada, o OK do toque (ui_accept) também continua.
	if finished and (event.is_action_pressed("ui_start") or event.is_action_pressed("ui_accept")):
		if Session.in_championship():
			_finish_championship_race()
		else:
			start_race()
	elif event.is_action_pressed("ui_start") or event.is_action_pressed("ui_cancel"):
		if race.state == Race.State.FINISHED:
			if Session.in_championship():
				_finish_championship_race()
			else:
				_quit()
		else:
			Audio.play("menu_ok")
			_open_pause()
		_mark_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		_perf_label.visible = not _perf_label.visible
	elif _key(event, KEY_F4) and not Session.in_championship():
		var all_ids := Weather.ids()
		weather_id = all_ids[(all_ids.find(weather_id) + 1) % all_ids.size()]
		start_race()
	elif _key(event, KEY_F5) and not Session.in_championship():
		var from := DayTime.next(String(period.from))
		period = {"from": from, "to": from, "darkness": randf()}
		start_race()
	elif _key(event, KEY_F6) and not Session.in_championship():
		var options := SkyChange.odds(Session.quick_theme(), weather_id, period.from, true).keys()
		forced_change = options[(options.find(forced_change) + 1) % options.size()]
		start_race()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T:
		var gearbox := players[0].car.gearbox
		var manual := gearbox.mode == Gearbox.Mode.MANUAL
		gearbox.mode = Gearbox.Mode.AUTO if manual else Gearbox.Mode.MANUAL


## Definição da corrida pela opção e pela janela; menus e cenas ficam na normal.
func _update_detail() -> void:
	PixelDetail.factor = Display.race_detail()
	ScreenFx.sharp = PixelDetail.is_high()


func _exit_tree() -> void:
	PixelDetail.factor = 1
	ScreenFx.sharp = false
	Audio.set_shelter(0.0)
	TouchControls.tap_anywhere = false
	TouchControls.race_mode = false
	TouchControls.race_rect = Rect2()


## Em pausa nada é desenhado de novo: sem isto a pista ficaria com o tamanho antigo.
func _on_screen_changed(screen: Vector2i) -> void:
	_layout(screen)
	if get_tree().paused:
		for view in views:
			view.render(0.0, 1.0)


## Num desafio, a opção de sair diz quanto custa desistir.
func _open_pause() -> void:
	var leave := "SAIR"
	if Challenge.active(Session.career):
		var cost := Challenge.loss(Session.career, Session.championship)
		leave = Lang.t("DESISTIR: %s") % CarPicker.money(-cost)
	_pause.open(not Session.in_championship(), leave)


## Sai da corrida. No campeonato, sair no meio não conta a corrida; num desafio,
## vale como derrota.
func _quit() -> void:
	get_tree().paused = false
	if Challenge.active(Session.career):
		var order := [Session.career.challenge.rival, Session.career.player_name]
		var fine := players[0].people_hit * RoadCrossing.FINE
		Session.record_race(order, players[0].car.damage, 0, fine)
	var target := CHAMPIONSHIP if Session.in_championship() else MAIN_MENU
	get_tree().change_scene_to_file(target)


func _start_audio() -> void:
	var number := maxi(0, Session.quick_track - 1)
	if Session.in_championship():
		var per_region := Session.championship.races_per_region()
		var ref := Challenge.place(Session.career)
		number = ref[0] * per_region + ref[1]
	var dark := DayTime.darkness_of(period)
	var mood := Audio.mood_for(sky.from_weather, sky.from_period, dark)
	var next_mood := Audio.mood_for(sky.to_weather, sky.to_period, dark)
	Audio.play_music(Audio.race_song(number, mood))
	_next_song = Audio.race_song(number, next_mood)
	# Já deixa carregada, para a troca no meio da corrida não engasgar.
	Audio.load_stream(Audio.music_path(_next_song), true)
	_beep = ceili(race.countdown) + 1
	_finish_played = false
	if _storm:
		add_child(RainSound.new(_storm))
	if _wind:
		add_child(WindSound.new(_wind))


## Bipes da contagem, largada e vinheta de chegada.
func _update_race_audio() -> void:
	if race.state == Race.State.COUNTDOWN:
		var n := ceili(race.countdown)
		if n < _beep:
			_beep = n
			Audio.play("beep")
	elif _beep > 0:
		_beep = 0
		Audio.play("go")
	if race.state == Race.State.FINISHED and not _finish_played:
		_finish_played = true
		Audio.play_music("finish", false)


## Avança a mudança de céu pelo jogador mais adiantado e aplica o que ela muda:
## aderência, chuva, vento, lama, aviso e música.
func _update_sky(delta: float) -> void:
	if not sky.changes():
		return
	sky.advance(_laps_done())
	var now := sky.weather_now()
	for r in race.racers:
		r.car.set_weather(now)
	if _storm:
		_storm.amount = sky.rain()
	Umbrella.step(track, sky.rain(), delta)
	_soak_in -= delta
	if sky.soaks() and _soak_in <= 0.0:
		_soak_in = SOAK_EVERY
		RoadSurface.soak(track, randi(), _out_of_sight)
	elif sky.dries() and _soak_in <= 0.0:
		_soak_in = SOAK_EVERY
		RoadSurface.dry(track, _out_of_sight)
	if not _sky_turned and sky.turned() and race.state == Race.State.RUNNING:
		_sky_turned = true
		if Audio.current_song != _next_song:
			Audio.fade_to_music(_next_song, MUSIC_FADE)
		for view in views:
			view.sky_notice.announce(sky.icons(), sky.ends_windy())


## A água das ruas sobe com as voltas do jogador mais adiantado.
func _update_flood(delta: float) -> void:
	var laps_done := maxf(_laps_done(), _flood_laps)
	var ran := (laps_done - _flood_laps) / race.laps
	_flood_laps = laps_done
	RoadFlood.step(track, _storm.intensity, _storm.amount, ran, delta)


## Voltas percorridas pelo jogador mais adiantado.
func _laps_done() -> float:
	var length := track.length()
	var most := 0.0
	for p in players:
		most = maxf(most, p.distance(length) / length)
	return most


## Se nenhum jogador vê o segmento [param index] agora.
func _out_of_sight(index: int) -> bool:
	var count := track.segments.size()
	for i in players.size():
		var from: int = track.find_segment(players[i].z(track.length())).index - SOAK_MARGIN
		if posmod(index - from, count) < views[i].road.draw_distance + SOAK_MARGIN * 2:
			return false
	return true


## O vento desfaz o vácuo e pega cada carro conforme a direção da pista onde ele
## está.
func _update_wind(delta: float) -> void:
	if _wind == null:
		return
	_wind.level = sky.wind()
	_wind.step(delta)
	for r in race.racers:
		var from := _wind.local(track.find_segment(r.z(track.length())).index)
		r.car.wind = from.x * _wind.gust()
		r.car.wind_along = from.y * _wind.strength()
		r.car.wind_level = _wind.level
	if _storm:
		var cars := PackedFloat32Array()
		for p in players:
			cars.append(p.z(track.length()))
		Umbrella.blow(track, _wind, sky.rain(), cars, delta)


func _car_id(player_index: int) -> String:
	if Session.in_championship():
		return Session.career.car_id
	return Session.quick_cars[player_index]


static func _key(event: InputEvent, code: Key) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.keycode == code


func _finish_championship_race() -> void:
	var order := []
	for r in race.standings():
		order.append(r.name)
	var fine := players[0].people_hit * RoadCrossing.FINE
	Session.record_race(order, players[0].car.damage, players[0].money, fine)
	get_tree().change_scene_to_file(CHAMPIONSHIP)


func _physics_process(delta: float) -> void:
	if _cutscene:
		# Carros parados no grid; a contagem só começa depois da cena.
		for view in views:
			view.refresh(delta)
		return
	var started := Time.get_ticks_usec()
	var inputs := {}
	for i in players.size():
		inputs[players[i]] = CarInput.from_actions("p%d" % (i + 1))
	_update_sky(delta)
	_update_wind(delta)
	race.update(delta, inputs)
	TouchControls.race_mode = race.state != Race.State.FINISHED
	_update_race_audio()
	var shelter := 1.0
	for view in views:
		view.refresh(delta)
		shelter = minf(shelter, view.indoor)
	Audio.set_shelter(shelter)
	last_update_ms = (Time.get_ticks_usec() - started) / 1000.0


## Desenho a cada quadro de tela, entre os tiques de física (veja
## [method PlayerView.render]).
func _process(delta: float) -> void:
	if race == null or views.is_empty():
		return
	if _storm:
		_storm.step(delta)
		_update_flood(delta)
	if _cutscene:
		_cutscene.tick(delta)
		if not _cutscene.finished():
			var shot := _cutscene.shot()
			for view in views:
				view.render_cutscene(delta, shot)
			_cutscene_canvas.queue_redraw()
			return
		_end_cutscene()
	# O aviso de deitar o celular cobre a pista: a corrida espera.
	if Display.turn_asked and race.state != Race.State.FINISHED:
		_open_pause()
		return
	var started := Time.get_ticks_usec()
	var alpha := Engine.get_physics_interpolation_fraction()
	for view in views:
		view.render(delta, alpha)
	last_render_ms = (Time.get_ticks_usec() - started) / 1000.0
	if _perf_label.visible:
		_perf_label.text = (
			"%d FPS  %.1f+%.1f ms"
			% [Engine.get_frames_per_second(), last_update_ms, last_render_ms]
		)


## A cena pode ter saído da árvore (troca de cena) durante o tratamento.
func _mark_handled() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()
