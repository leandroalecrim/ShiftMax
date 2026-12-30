class_name RoadRenderer
extends Node2D
## Desenha céu, morros ao fundo, estrada pseudo-3D e objetos de cenário.
##
## A cada quadro, chame [method update_view] com a posição da câmera; o desenho
## acontece em [method _draw]. A técnica projeta as bordas de cada segmento em
## faixas horizontais e acumula a curvatura para "entortar" a estrada.

const DRAW_DISTANCE := 200  ## Segmentos desenhados à frente (tela cheia).
const BASE_ASPECT := 320.0 / 224.0  ## Proporção da tela cheia, mantida na tela dividida.
const CAMERA_HEIGHT := 1000.0
const FIELD_OF_VIEW := 100.0  ## Graus.
## Faixa de segmento (fração da altura da tela) a partir da qual o gramado
## fica liso com [member solid_near_grass].
const NEAR_GRASS_BAND := 0.02
const BOTTOM_BAR_H := 4.0
## Quanto o horizonte pode sair do lugar nos morros, em fração da altura dele.
const PITCH_LIMIT := 0.7
## Quanto a garoa e o aguaceiro multiplicam a neblina do clima.
const RAIN_FOG := Vector2(0.6, 1.6)
const LAMP_ROAD := 0.55  ## Quanto da cor original o poste devolve à pista.
const LAMP_CLEARS := 0.6  ## Quanto da escuridão some embaixo do poste.
const LAMP_WARM := Color(1.0, 0.88, 0.66)
const WIRE_COLOR := Color("565c72")

## Cores padrão; cada região pode trocar qualquer uma com [method set_look].
const DEFAULT_PALETTE := {
	"sky_top": Color("1f4fa3"),
	"sky_horizon": Color("a8dcf2"),
	"hills_far": Color("6c9a8b"),
	"hills_near": Color("3f7a52"),
	"grass_light": Color("47a854"),
	"grass_dark": Color("3b9147"),
	"road_light": Color("6e6e78"),
	"road_dark": Color("676771"),
	"rumble_light": Color("ececec"),
	"rumble_dark": Color("d0402f"),
	"lane": Color("f2f2f2"),
}

## Distância da câmera até o plano de projeção (derivada do campo de visão).
var camera_depth := 1.0 / tan(deg_to_rad(FIELD_OF_VIEW / 2.0))
## Altura do horizonte como fração da tela (0,5 na tela cheia; menor na
## tela dividida, para mostrar mais estrada numa faixa baixa).
var horizon_ratio := 0.5
var draw_distance := DRAW_DISTANCE
## Altura extra da câmera (cena de pré-largada; 0 na corrida).
var camera_lift := 0.0
## Tamanho de tudo na estrada: menor que 1 abre o ângulo da câmera (impulso).
var lens := 1.0
var anim_time := 0.0  ## Relógio dos bônus e do fogo dos rivais, em segundos.
var palette := DEFAULT_PALETTE.merged(RoadSurface.ground_colors())
## Neblina pela distância: 1 - exp(-densidade × d²), com d de 0 a 1 até o fim
## do desenho. Também faz a escuridão da noite (neblina preta).
var fog_color := Color("a8dcf2")
var fog_density := 0.0
var stars := false
## Escurecimento mínimo de cenário e carros (noite, tempestade).
var sprite_dim := 0.0
## Quanto é noite (0 a 1): estrelas, postes acesos e lanternas brilhando.
var night_level := 0.0
## Mudança de céu em andamento (0 = largada, 1 = chegada).
var time_blend := 0.0
## Fundo do tema ("" = serras; veja os estilos das classes [BackdropRegion]).
var backdrop_style := ""
## Tufos de grama desenhados nas laterais (temas com gramado).
var grass_detail := false
## Pedrinhas e manchas de terra nas laterais (temas de terra).
var dirt_detail := false
## Gramado liso perto da câmera e faixas alternadas só ao fundo.
var solid_near_grass := false
## Barra preta contínua embaixo da cena.
var bottom_bar := false
## Ajustes do tema para a noite: `tint` (quanto a noite escurece a paleta) e
## `fog_density` (até onde a pista aparece). Vazio = valores do período.
var night_look := {}
## O céu do tema vale mesmo com o clima (ex.: cinza próprio na chuva).
var keep_sky := false
## Chuva da corrida (null sem chuva): fecha a neblina e risca raios no céu.
var storm: RainStorm
## Sol forte do clima (0 a 1); à noite não vale (veja [method heat_level]).
var heat := 0.0

## Quanto o segmento em desenho está dentro de um túnel, e a luz de lá.
var indoor := 0.0
var shade := Color.WHITE
## Vezes a escala de um ponto projetado, dá os pixels por unidade de mundo.
var frame_scale_x := 160.0

## Segmentos à vista no quadro, do mais perto ao mais longe.
var projected: Array[Dictionary] = []

## Chão com textura, só na definição alta.
var ground_texture := GroundTexture.new()

var _track: Track
var _position := 0.0
var _camera_x := 0.0
var _sky_offset := 0.0
## Medidas da tela no quadro atual (veja [method _project_point]).
var _frame_half_w := 160.0
var _frame_horizon := 112.0
var _frame_scale_y := 112.0
## Quanto o horizonte desce (subida) ou sobe (descida), em pixels, e a altura da
## câmera (veja [method _aim_camera]).
var _frame_pitch := 0.0
var _frame_camera_y := CAMERA_HEIGHT

## Triângulos do chão do quadro, enviados de uma vez (veja [method flush_ground]).
var _ground_points := PackedVector2Array()
var _ground_colors := PackedColorArray()
var _ground_count := 0
var _cars_by_segment := {}
var _backdrop := Backdrop.new()
var _backdrop_to := Backdrop.new()
var _backdrop_key := ""
## Visual completo (paleta, neblina etc.) do céu da largada e do da chegada.
var _look_from := {}
var _look_to := {}
## Paleta sem o escuro da noite, amarelada: a cor da pista sob um poste.
var _lit_palette := {}


## Usa o fundo e o detalhe de chão do tema (campos `backdrop`, `grass_detail`,
## `dirt_detail`, `solid_near_grass`, `bottom_bar`, `night_look` e `keep_sky`).
func set_theme_style(theme: Dictionary) -> void:
	backdrop_style = String(theme.get("backdrop", ""))
	grass_detail = bool(theme.get("grass_detail", false))
	dirt_detail = bool(theme.get("dirt_detail", false))
	solid_near_grass = bool(theme.get("solid_near_grass", false))
	bottom_bar = bool(theme.get("bottom_bar", false))
	night_look = theme.get("night_look", {})
	keep_sky = bool(theme.get("keep_sky", false))
	_backdrop_key = ""


## Troca cores da paleta. [param overrides] mapeia nomes de [constant DEFAULT_PALETTE]
## para cores em hexadecimal (ex.: `{"grass_light": "e3c27a"}`).
func _ready() -> void:
	CarSprite.use_material(self)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _set_palette(overrides: Dictionary) -> void:
	palette = DEFAULT_PALETTE.merged(RoadSurface.ground_colors())
	for key in overrides:
		if palette.has(key):
			palette[key] = Color(str(overrides[key]))


## Aplica um clima de `data/weather.json` sobre a paleta atual. Chame depois
## de [method set_look].
func apply_weather(weather: Dictionary) -> void:
	var tint: Dictionary = weather.get("tint", {})
	sprite_dim = float(tint.get("amount", 0.0))
	if not tint.is_empty():
		var tint_color := Color(str(tint.color))
		for key in palette:
			if key != "lane":
				palette[key] = palette[key].lerp(tint_color, float(tint.amount))
	var overrides: Dictionary = weather.get("palette", {})
	for key in overrides:
		if keep_sky and key in ["sky_top", "sky_horizon"]:
			continue
		if palette.has(key):
			palette[key] = Color(str(overrides[key]))
	var blends: Dictionary = weather.get("blend", {})
	for key in blends:
		palette[key] = palette[key].lerp(Color(str(blends[key][0])), float(blends[key][1]))
	heat = float(weather.get("heat", 0.0))
	var fog: Dictionary = weather.get("fog", {})
	fog_density = float(fog.get("density", 0.0))
	fog_color = Color(str(fog.color)) if fog.has("color") else palette.sky_horizon
	stars = bool(weather.get("stars", false))


## Monta o visual de tema + clima + período do dia. [param period] tem
## `from`, `to` e `darkness` (veja [DayTime]) e [param to_weather] é o clima do
## fim (vazio = o mesmo). Use [method set_time_blend] para a transição.
func set_look(
	theme_palette: Dictionary, weather: Dictionary, period: Dictionary, to_weather := {}
) -> void:
	var darkness := DayTime.darkness_of(period)
	var from_id := String(period.get("from", DayTime.DAY))
	_look_from = _compose(theme_palette, weather, DayTime.get_period(from_id), darkness)
	var to_id := String(period.get("to", period.get("from", DayTime.DAY)))
	if to_weather.is_empty():
		to_weather = weather
	_look_to = _compose(theme_palette, to_weather, DayTime.get_period(to_id), darkness)
	_backdrop_key = ""
	set_time_blend(0.0)


## Mistura o visual de largada e de chegada ([param t] de 0 a 1).
func set_time_blend(t: float) -> void:
	time_blend = clampf(t, 0.0, 1.0)
	if _look_from.is_empty():
		return
	var a: Dictionary = _look_from
	var b: Dictionary = _look_to
	var u := time_blend
	palette = {}
	for key in a.palette:
		palette[key] = (a.palette[key] as Color).lerp(b.palette[key], u)
		_lit_palette[key] = (a.lit[key] as Color).lerp(b.lit[key], u)
	fog_color = (a.fog_color as Color).lerp(b.fog_color, u)
	fog_density = lerpf(a.fog_density, b.fog_density, u)
	if b.fog_density < a.fog_density and b.fog_density > 0.0:
		# Ao abrir, a névoa se desfaz logo. Em linha reta ela ainda seria densa
		# com o céu já claro, como um paredão branco.
		fog_density = a.fog_density * pow(b.fog_density / a.fog_density, u)
	sprite_dim = lerpf(a.sprite_dim, b.sprite_dim, u)
	heat = lerpf(a.heat, b.heat, u)
	night_level = lerpf(a.night, b.night, u)
	stars = lerpf(a.stars, b.stars, u) > 0.01


## Força do sol forte agora (0 a 1): some conforme anoitece.
func heat_level() -> float:
	return heat * (1.0 - night_level)


## Onde o centro do sol está na tela (pode estar fora dela).
func sun_point() -> Vector2:
	var size := get_viewport_rect().size
	var sky := size.y * horizon_ratio
	return Vector2(
		roundf(HotSun.sun_x(_sky_offset * size.x, size.x)),
		roundf(sky * HotSun.SUN_HEIGHT + _frame_pitch)
	)


## Luz dos faróis do jogador (0 a 1) no visual atual.
func headlight_level() -> float:
	if _look_from.is_empty():
		return 0.0
	return lerpf(_look_from.headlights, _look_to.headlights, time_blend)


func _compose(
	theme_palette: Dictionary, weather: Dictionary, period: Dictionary, darkness: float
) -> Dictionary:
	# O clima "noite" vira o período da noite com céu limpo (sem escurecer duas vezes).
	if String(weather.get("id", "")) == DayTime.NIGHT:
		weather = Weather.get_weather(Weather.CLEAR)
	_set_palette(theme_palette)
	apply_weather(weather)
	var weather_palette: Dictionary = weather.get("palette", {})
	var tint: Dictionary = period.get("tint", {})
	var amount := float(tint.get("amount", 0.0))
	var is_night := float(period.get("night", 0.0)) > 0.0
	if is_night and night_look.has("tint"):
		amount = float(night_look.tint)
	if is_night:
		var left := (1.0 - amount) * DayTime.night_scale("light", darkness)
		amount = clampf(1.0 - left, 0.0, 1.0)
	var lit := {}
	for key in palette:
		lit[key] = palette[key] * LAMP_WARM
	if amount > 0.0:
		var tint_color := Color(str(tint.color))
		for key in palette:
			if key != "lane":
				palette[key] = palette[key].lerp(tint_color, amount)
		fog_color = fog_color.lerp(tint_color, amount)
	# O céu do período só vale onde o clima não troca (chuva continua cinza).
	var overrides: Dictionary = period.get("palette", {})
	for key in overrides:
		if palette.has(key) and not weather_palette.has(key):
			palette[key] = Color(str(overrides[key]))
			if is_night:
				var glow := DayTime.night_scale("sky", darkness)
				palette[key] = (palette[key] * Color(glow, glow, glow)).clamp()
	var fog: Dictionary = period.get("fog", {})
	var weather_fog: Dictionary = weather.get("fog", {})
	if fog.has("color") and not weather_fog.has("color"):
		fog_color = Color(str(fog.color))
	elif not weather_fog.has("color"):
		fog_color = palette.sky_horizon
	var period_density := float(fog.get("density", 0.0))
	if is_night and night_look.has("fog_density"):
		period_density = float(night_look.fog_density)
	if is_night:
		period_density *= DayTime.night_scale("fog", darkness)
	fog_density = maxf(fog_density, period_density)
	var night := float(period.get("night", 0.0))
	# Estrelas só com céu limpo (o clima não troca a cor do céu).
	var clear_sky := not weather_palette.has("sky_top")
	var star_glow := 1.0 if not is_night else DayTime.night_scale("stars", darkness)
	return {
		"palette": palette.duplicate(),
		"lit": lit,
		"fog_color": fog_color,
		"fog_density": fog_density,
		"sprite_dim": 1.0 - (1.0 - sprite_dim) * (1.0 - amount),
		"heat": heat,
		"night": night,
		"stars": star_glow if (bool(period.get("stars", false)) or stars) and clear_sky else 0.0,
		"headlights": maxf(1.0 if bool(weather.get("headlights", false)) else 0.0, night),
	}


## Quanto da neblina cobre o segmento [param n] (0 a 1).
func fog_amount(n: int) -> float:
	if fog_density <= 0.0:
		return 0.0
	var d := float(n) / float(draw_distance)
	var density := fog_density
	if storm:
		density *= lerpf(1.0, lerpf(RAIN_FOG.x, RAIN_FOG.y, storm.intensity), storm.amount)
	return 1.0 - exp(-density * d * d)


func _fogged(c: Color, amount: float) -> Color:
	if indoor > 0.0:
		c = c * shade
	return c.lerp(fog_color, amount) if amount > 0.0 else c


## Neblina do segmento projetado [param n]; no túnel quase não entra.
func _item_fog(n: int) -> float:
	RoadWorks.set_light(self, projected[n].seg)
	return fog_amount(n) * lerpf(1.0, RoadWorks.FOG_LEFT, indoor)


## Pixels por unidade projetada no eixo vertical: do horizonte à base da tela.
func _scale_y(size: Vector2) -> float:
	return size.y * (1.0 - horizon_ratio) * lens


## Escala do [CarSprite] do jogador para a largura bater com a dos rivais (já
## com a [member lens]).
func player_car_scale() -> float:
	var size := get_viewport_rect().size
	var px_per_unit := (camera_depth / player_distance()) * _scale_y(size) * BASE_ASPECT
	return CarPhysics.CAR_WIDTH * Track.ROAD_WIDTH * px_per_unit / CarSprite.BASE_WIDTH


## Ponto da tela para onde a estrada some numa reta.
func vanishing_point() -> Vector2:
	return Vector2(_frame_half_w, _frame_horizon + _frame_pitch)


## Quanto a base do carro do jogador sobe na tela com o carro no tamanho
## [param zoom] (1 = o normal).
func car_rise(zoom: float) -> float:
	return get_viewport_rect().size.y * (1.0 - horizon_ratio) * (1.0 - zoom)


## Distância fixa entre a câmera e o carro do jogador (unidades de mundo).
func player_distance() -> float:
	return CAMERA_HEIGHT * camera_depth


## Atualiza a câmera. [param position] é a posição da câmera na pista,
## [param player_x] a posição lateral do jogador (±1 = bordas) e
## [param sky_offset] o deslocamento horizontal do fundo (paralaxe).
##
## [param cars] lista outros carros a desenhar, cada um um Dictionary com
## `z` (posição na pista), `x`, `color`, `braking` e `lean`.
func update_view(
	track: Track, position_z: float, player_x: float, sky_offset: float, cars: Array = []
) -> void:
	if track != _track:
		SceneryCatalog.prepare(track)
	_track = track
	_position = position_z
	_camera_x = player_x * Track.ROAD_WIDTH
	_sky_offset = sky_offset
	_cars_by_segment.clear()
	for car in cars:
		var index: int = track.find_segment(car.z).index
		if not _cars_by_segment.has(index):
			_cars_by_segment[index] = []
		_cars_by_segment[index].append(car)
	_project()
	queue_redraw()


func _project() -> void:
	projected.clear()
	if _track == null or _track.segments.is_empty():
		return
	var size := get_viewport_rect().size
	var track_length := _track.length()
	var base := _track.find_segment(_position)
	var base_percent := fposmod(_position, Track.SEGMENT_LENGTH) / Track.SEGMENT_LENGTH
	var max_y := size.y
	var x := 0.0
	var dx: float = -(base.curve * base_percent)
	var count := _track.segments.size()

	_frame_half_w = size.x / 2.0
	_frame_horizon = size.y * horizon_ratio
	_frame_scale_y = _scale_y(size)
	frame_scale_x = _frame_scale_y * BASE_ASPECT
	_aim_camera()
	var camera_y := _frame_camera_y
	# O segmento da frente é o mesmo de trás do seguinte: projeta cada borda uma vez.
	var p1 := {}
	for n in draw_distance:
		var seg: Dictionary = _track.segments[(base.index + n) % count]
		var looped: bool = seg.index < base.index
		var cam_z := _position - (track_length if looped else 0.0)
		var z1: float = seg.index * Track.SEGMENT_LENGTH
		if n == 0 or seg.index == 0:
			p1 = _project_point(_camera_x - x, seg.y1, z1, camera_y, cam_z)
		var p2 := _project_point(
			_camera_x - x - dx, seg.y2, z1 + Track.SEGMENT_LENGTH, camera_y, cam_z
		)
		x += dx
		dx += seg.curve

		var visible: bool = p1.depth > camera_depth and p2.y < p1.y and p2.y < max_y
		projected.append({"seg": seg, "p1": p1, "p2": p2, "clip": max_y, "visible": visible})
		if visible:
			max_y = p2.y
		p1 = p2


## Inclina a câmera junto com a estrada: ela gira em torno do carro, então o chão
## perto dele fica sempre igual e o que se mexe é o fundo, que desce na subida e
## sobe na descida. Em ladeiras muito fortes a câmera para de acompanhar
## ([constant PITCH_LIMIT]) para o fundo não sair da tela.
func _aim_camera() -> void:
	var at_car := _position + player_distance()
	var per_slope := camera_depth * _frame_scale_y
	var limit := _frame_horizon * PITCH_LIMIT
	_frame_pitch = limit * tanh(_track.slope_at(at_car) * per_slope / limit)
	_frame_camera_y = (
		CAMERA_HEIGHT
		+ camera_lift
		+ _track.height_at(at_car)
		- _frame_pitch / per_slope * player_distance()
	)


## Projeta um ponto de mundo na tela. Retorna x, y, w (meia largura da pista em
## pixels), scale e a profundidade relativa à câmera.
## Usa as medidas da tela guardadas em [method _project].
func _project_point(
	cam_x: float, world_y: float, world_z: float, cam_y: float, cam_z: float
) -> Dictionary:
	var depth := world_z - cam_z
	var scale := camera_depth / maxf(depth, 0.001)
	return {
		"x": roundf(_frame_half_w - scale * cam_x * frame_scale_x),
		"y": roundf(_frame_horizon + _frame_pitch - scale * (world_y - cam_y) * _frame_scale_y),
		"w": roundf(scale * Track.ROAD_WIDTH * frame_scale_x),
		"scale": scale,
		"depth": depth,
	}


## Onde fica na tela um ponto do chão a [param depth] unidades da câmera, na
## posição lateral [param x] (±1 = bordas), sem contar a curva da pista.
## Devolve x, y e, em z, a escala relativa à distância do carro do jogador.
func ground_point(depth: float, x: float) -> Vector3:
	var scale := camera_depth / maxf(depth, 0.001)
	var z := _position + depth
	return Vector3(
		_frame_half_w + scale * (x * Track.ROAD_WIDTH - _camera_x) * frame_scale_x,
		(
			_frame_horizon
			+ _frame_pitch
			- scale * (_track.height_at(z) - _frame_camera_y) * _frame_scale_y
		),
		player_distance() / maxf(depth, 0.001)
	)


func _draw() -> void:
	var size := get_viewport_rect().size
	_draw_sky(size)
	_draw_hills(size)
	if projected.is_empty():
		return
	_gather_ground(size)
	ground_texture.flush(self)
	flush_ground()
	# Cenário de trás para a frente para sobrepor corretamente.
	Tint.color = fog_color
	Tint.night = night_level
	for i in range(projected.size() - 1, 0, -1):
		var seg: Dictionary = projected[i].seg
		var light := RoadWorks.lamp_light(seg) * night_level
		Tint.amount = maxf(fog_amount(i), sprite_dim) * shade_left(light)
		if seg.has("works"):
			RoadWorks.draw(self, i, projected[i], _item_fog(i))
			Tint.amount *= lerpf(1.0, RoadWorks.FOG_LEFT, indoor)
			RoadWorks.set_light(self, {})
		if _ground_count > 0 and _has_sprites(seg):
			flush_ground()
		_draw_scenery(projected[i], size)
	flush_ground()
	Tint.reset()
	_draw_wires(size)
	if bottom_bar:
		var bar := BOTTOM_BAR_H * PixelDetail.factor
		draw_rect(Rect2(0, size.y - bar, size.x, bar), Color("0b0c10"))


## Junta o chão do quadro: pista, laterais e, por cima, as calçadas.
func _gather_ground(size: Vector2) -> void:
	_ground_count = 0
	ground_texture.start_with(_verge())
	for i in projected.size():
		if projected[i].visible:
			_draw_segment(projected[i], size, _item_fog(i))
	# Sem isto, a luz do último segmento (um túnel ao longe) escurece as calçadas.
	RoadWorks.set_light(self, {})
	for i in range(projected.size() - 1, -1, -1):
		if projected[i].visible and projected[i].seg.has("curb"):
			var glow := float(projected[i].seg.get("lamp_light", 0.0)) * night_level
			CityCurb.draw(self, projected[i], fog_amount(i), glow)


func _draw_sky(size: Vector2) -> void:
	var horizon := size.y * horizon_ratio
	_ensure_backdrop(size, horizon)
	# O céu sobe e desce com o horizonte; o que sobra em cima tem a cor do topo.
	var pitch := roundf(_frame_pitch)
	var at := Vector2(0, pitch)
	draw_texture(_backdrop.sky, at)
	if _crossfading():
		draw_texture(_backdrop_to.sky, at, Color(1, 1, 1, CarSprite.safe_alpha(time_blend)))
	var above := position.y + pitch
	if above > 0.0:
		draw_rect(Rect2(0, -position.y, size.x, above), palette.sky_top)
	if stars:
		_draw_stars(size, horizon)
	if heat_level() > 0.0:
		HotSun.draw_sun(self, sun_point(), horizon * HotSun.SUN_RADIUS, heat_level())
	if storm:
		storm.draw_lightning(self, Rect2(0, -position.y, size.x, horizon + pitch + position.y))
	# Abaixo do horizonte fica o chão distante (visível ao descer de um morro).
	horizon += pitch
	draw_rect(Rect2(0, horizon, size.x, size.y - horizon), _fogged(palette.grass_dark, _far_fog()))


## Refaz as camadas de fundo quando paleta, clima ou tamanho mudam.
func _ensure_backdrop(size: Vector2, horizon: float) -> void:
	var key := (
		"%s|%s|%d|%s|%s|%.3f|%s|%s"
		% [
			backdrop_style,
			size,
			int(horizon),
			palette.sky_top,
			palette.hills_far,
			_far_fog(),
			palette.hills_near,
			"" if _track == null else _track.track_name,
		]
	)
	if not _look_from.is_empty():
		# Na transição as duas pontas ficam prontas e são misturadas no desenho.
		key = (
			"%s|%s|%d|%s"
			% [backdrop_style, size, int(horizon), "" if _track == null else _track.track_name]
		)
	if key == _backdrop_key:
		return
	_backdrop_key = key
	var seed_value := 7 if _track == null else hash(_track.track_name)
	if _look_from.is_empty():
		_backdrop.build(
			Vector2i(size),
			ceili(horizon),
			palette,
			_far_fog(),
			fog_color,
			seed_value,
			backdrop_style,
			PixelDetail.factor
		)
		return
	for pair in [[_backdrop, _look_from], [_backdrop_to, _look_to]]:
		var look: Dictionary = pair[1]
		var far := _fog_at(look.fog_density, draw_distance)
		(pair[0] as Backdrop).build(
			Vector2i(size),
			ceili(horizon),
			look.palette,
			far,
			look.fog_color,
			seed_value,
			backdrop_style,
			PixelDetail.factor
		)


func _crossfading() -> bool:
	return time_blend > 0.0 and not _look_from.is_empty()


func _fog_at(density: float, n: int) -> float:
	if density <= 0.0:
		return 0.0
	var d := float(n) / float(draw_distance)
	return 1.0 - exp(-density * d * d)


## Neblina no fim do desenho (morros e chão distante).
func _far_fog() -> float:
	return fog_amount(draw_distance)


func _draw_stars(size: Vector2, horizon: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var shift := _sky_offset * 0.2 * size.x
	var px := float(PixelDetail.factor)
	for i in 60:
		var sx := fposmod(rng.randf() * size.x * 2.0 - shift, size.x)
		var sy := rng.randf() * horizon * 0.85 + _frame_pitch
		var c := Color(1, 1, 1, rng.randf_range(0.3, 0.9) * _star_alpha())
		draw_rect(Rect2(floorf(sx), floorf(sy), px, px), c)
		if position.y + _frame_pitch > 0.0:
			draw_rect(Rect2(floorf(sx), floorf(sy - horizon * 0.85), px, px), c)


func _star_alpha() -> float:
	if _look_from.is_empty():
		return 1.0
	return lerpf(_look_from.stars, _look_to.stars, time_blend)


func _draw_hills(size: Vector2) -> void:
	var horizon := size.y * horizon_ratio + roundf(_frame_pitch) + 1.0
	var shift := _sky_offset * size.x
	Backdrop.draw_layer(self, _backdrop.far, horizon, shift * 0.5, size.x)
	Backdrop.draw_layer(self, _backdrop.near, horizon, shift, size.x)
	if _crossfading():
		var mix := Color(1, 1, 1, CarSprite.safe_alpha(time_blend))
		Backdrop.draw_layer(self, _backdrop_to.far, horizon, shift * 0.5, size.x, mix)
		Backdrop.draw_layer(self, _backdrop_to.near, horizon, shift, size.x, mix)


func _draw_segment(item: Dictionary, size: Vector2, fog := 0.0) -> void:
	var seg: Dictionary = item.seg
	var p1: Dictionary = item.p1
	var p2: Dictionary = item.p2
	var dark: bool = seg.dark
	var lanes := _track.lanes

	var works: bool = seg.has("works")
	var light := RoadWorks.lamp_light(seg) * night_level
	if RoadWorks.is_outside(self, seg):
		# Em volta do túnel vale a luz de fora, com a neblina inteira.
		var outside_fog := fog / lerpf(1.0, RoadWorks.FOG_LEFT, indoor)
		RoadWorks.set_light(self, {})
		_draw_verge(item, size, outside_fog)
		RoadWorks.set_light(self, seg)
	if works:
		RoadWorks.draw_ground(self, item, size.x, fog, light)

	var street: bool = seg.has("curb") or works
	if seg.has("curb"):
		CityCurb.draw_ground(self, item, fog, light)
	var r1: float = p1.w / maxf(6.0, 2.0 * lanes)
	var r2: float = p2.w / maxf(6.0, 2.0 * lanes)
	var paved: bool = not seg.has("surface")
	var rumble: Color
	if paved:
		rumble = lit("rumble_dark" if dark else "rumble_light", fog, light)
	else:
		rumble = lit(seg.surface + "_mark", fog, light)
	if not street:
		_quad(p1.x - p1.w - r1, p1.y, p1.x - p1.w, p2.x - p2.w, p2.y, p2.x - p2.w - r2, rumble)
		_quad(p1.x + p1.w, p1.y, p1.x + p1.w + r1, p2.x + p2.w + r2, p2.y, p2.x + p2.w, rumble)
	if seg.has("edge"):
		SurfaceEdge.draw(self, item, _track.segments, Vector2(fog, light))
	elif paved:
		RoadSurface.pave(self, item, lit("road_dark" if dark else "road_light", fog, light))
		if seg.has("patches"):
			RoadPatches.draw(self, item, fog, light)
	else:
		RoadSurface.draw(self, item, fog, light)

	# Faixa escura de acostamento junto à zebra e a pintura do asfalto.
	var gravel := _fogged(palette.grass_dark.darkened(0.25), fog)
	if not street:
		var x1l: float = p1.x - p1.w
		var x2l: float = p2.x - p2.w
		var x1r: float = p1.x + p1.w
		var x2r: float = p2.x + p2.w
		_quad(x1l - r1 * 1.6, p1.y, x1l - r1, x2l - r2, p2.y, x2l - r2 * 1.6, gravel)
		_quad(x1r + r1, p1.y, x1r + r1 * 1.6, x2r + r2 * 1.6, p2.y, x2r + r2, gravel)
	if paved:
		if seg.has("crossing"):
			RoadCrossing.draw_ground(self, item, fog, light)
		else:
			RoadPaint.draw(self, item, lanes, fog, light)
		if seg.has("cracks"):
			RoadCracks.draw(self, item, fog, light)
	if seg.has("hazards"):
		RoadHazard.draw_ground(self, item, fog, light)
	if _track.flood > 0.0:
		RoadFlood.draw(self, item, _track, fog, light)
	if heat > 0.0 and paved:
		HotSun.draw_mirage(self, item)
	if light > 0.0 and not works:
		PowerLine.draw_pools(self, item, fog)


## O gramado, a areia ou a terra dos lados, de um lado ao outro da tela.
func _draw_verge(item: Dictionary, size: Vector2, fog: float) -> void:
	var grass: Color = palette.grass_dark if item.seg.dark else palette.grass_light
	if solid_near_grass and item.p1.y - item.p2.y > size.y * NEAR_GRASS_BAND:
		grass = palette.grass_light.lerp(palette.grass_dark, 0.5)
	if PixelDetail.is_high():
		ground_texture.add(_verge(), item, camera_depth, _fogged(grass, fog), size.x)
	else:
		_rect(0.0, item.p2.y, size.x, item.p1.y - item.p2.y, _fogged(grass, fog))
	if grass_detail or dirt_detail:
		_draw_grass_tufts(item, size, fog)


## Faixa do chão num segmento, de [param from] a [param to] na borda de perto e
## de [param far_from] a [param far_to] na de longe (±1 = bordas da pista), com o
## meio em [param x].
func strip(
	item: Dictionary, from: float, to: float, far_from: float, far_to: float, color: Color, x := 0.0
) -> void:
	var p1: Dictionary = item.p1
	var p2: Dictionary = item.p2
	_quad(
		p1.x + p1.w * (x + from),
		p1.y,
		p1.x + p1.w * (x + to),
		p2.x + p2.w * (x + far_to),
		p2.y,
		p2.x + p2.w * (x + far_from),
		color
	)


## Cor [param key] da paleta sob a luz de poste [param light] (0 a 1).
func lit(key: String, fog: float, light: float) -> Color:
	var c: Color = palette[key]
	if indoor > 0.0:
		return _fogged(c.lerp(_lit_palette.get(key, c), indoor * night_level), fog)
	if light <= 0.0:
		return _fogged(c, fog)
	return _fogged(c.lerp(_lit_palette[key], light * LAMP_ROAD), fog * shade_left(light))


## Quanto da escuridão resta sob a luz de poste [param light].
func shade_left(light: float) -> float:
	return 1.0 - LAMP_CLEARS * light


## Luz de poste (0 a 1) na posição [param z] da pista, no visual atual.
func lamp_light_at(z: float) -> float:
	if _track == null or night_level <= 0.0:
		return 0.0
	return RoadWorks.lamp_light(_track.find_segment(z)) * night_level


## Tufos de grama e manchas claras ou de terra espalhados pelo gramado do segmento, em
## posições fixas por segmento (não piscam com o movimento).
func _draw_grass_tufts(item: Dictionary, size: Vector2, fog: float) -> void:
	var p1: Dictionary = item.p1
	var p2: Dictionary = item.p2
	var band: float = p1.y - p2.y
	var px := float(PixelDetail.factor)
	var tuft: float = minf(p1.w * 0.06, 4.0 * px)
	if band < px or tuft < 0.8 * px:
		return
	var base: Color = palette.grass_dark if item.seg.dark else palette.grass_light
	var blade := _fogged(base.darkened(0.28), fog)
	var tip := _fogged(base.lightened(0.22), fog)
	var patch := _fogged(base.lightened(0.1), fog)
	var earth := _fogged(base.lerp(Color("8a6a3f"), 0.55), fog)
	var h := int(item.seg.index) * 2654435 + 977
	for k in 16:
		h = (h * 1103515245 + 12345) & 0x7fffffff
		var r1 := float(h % 4096) / 4096.0
		h = (h * 1103515245 + 12345) & 0x7fffffff
		var r2 := float(h % 4096) / 4096.0
		var side := -1.0 if k % 2 == 0 else 1.0
		var t := 0.15 + r2 * 0.3
		var y: float = lerpf(p1.y, p2.y, t)
		var half: float = lerpf(p1.w, p2.w, t)
		var x: float = lerpf(p1.x, p2.x, t) + half * side * (1.3 + r1 * r1 * 7.0)
		if x < -tuft * 3.0 or x > size.x + tuft * 3.0:
			continue
		if k % 4 == 3:
			var ph := maxf(1.0, band * 0.3)
			_rect(x - tuft * 2.0, y - ph, tuft * 4.0, ph, earth if k % 8 == 7 else patch)
			continue
		if dirt_detail:
			var stone := _fogged(base.darkened(0.35 if k % 3 else 0.55), fog)
			var sw := maxf(1.0, tuft * 0.8)
			_rect(x - sw / 2.0, y - maxf(1.0, sw * 0.5), sw, maxf(1.0, sw * 0.5), stone)
			continue
		var th := clampf(tuft * 1.3, 1.0, band * 0.8)
		var bw := maxf(1.0, tuft * 0.35)
		_rect(x - tuft * 0.6, y - th * 0.7, bw, th * 0.7, blade)
		_rect(x - bw * 0.5, y - th, bw, th, blade)
		_rect(x + tuft * 0.4, y - th * 0.8, bw, th * 0.8, blade)
		if tuft > 1.6 * px:
			_rect(x - bw * 0.5, y - th, bw, maxf(1.0, th * 0.25), tip)


## Trapézio com base em [param y1] (x de [param bl] a [param br]) e topo em
## [param y2] (x de [param tl] a [param tr]). A ordem dos argumentos segue o
## contorno: base esquerda, base direita, topo direito, topo esquerdo.
##
## Não desenha na hora: junta os triângulos do chão do quadro todo para uma
## única chamada em [method flush_ground] (centenas de polígonos por quadro
## custavam caro um a um).
func _quad(bl: float, y1: float, br: float, tr: float, y2: float, tl: float, color: Color) -> void:
	quad_points(Vector2(bl, y1), Vector2(br, y1), Vector2(tr, y2), Vector2(tl, y2), color)


## Junta um quadrilátero qualquer ao chão, com os cantos em volta dele.
func quad_points(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	var i := _ground_count
	_ground_count += 6
	if _ground_points.size() < _ground_count:
		_ground_points.resize(_ground_count * 2)
		_ground_colors.resize(_ground_count * 2)
	_ground_points[i] = a
	_ground_points[i + 1] = b
	_ground_points[i + 2] = c
	_ground_points[i + 3] = a
	_ground_points[i + 4] = c
	_ground_points[i + 5] = d
	for k in 6:
		_ground_colors[i + k] = color


## Retângulo do chão (veja [method _quad]).
func _rect(x: float, y: float, w: float, h: float, color: Color) -> void:
	_quad(x, y + h, x + w, x + w, y, x, color)


## Desenha de uma vez os triângulos juntados por [method _quad], na ordem em
## que foram pedidos (os de trás cobrem os da frente como antes).
func flush_ground() -> void:
	if _ground_count == 0:
		return
	RenderingServer.canvas_item_add_triangle_array(
		get_canvas_item(),
		PackedInt32Array(),
		_ground_points.slice(0, _ground_count),
		_ground_colors.slice(0, _ground_count)
	)
	_ground_count = 0


## Textura dos lados da pista.
func _verge() -> String:
	return "grass" if grass_detail else "dirt" if dirt_detail else "soft"


## O segmento tem algo desenhado com imagem, que precisa vir depois do que está
## junto para desenhar?
func _has_sprites(seg: Dictionary) -> bool:
	return (
		not seg.scenery.is_empty()
		or _cars_by_segment.has(seg.index)
		or seg.has("bonus")
		or seg.has("hazards")
		or seg.has("walkers")
		or seg.has("spills")
		or seg.index == 0
	)


func _draw_scenery(item: Dictionary, size: Vector2) -> void:
	var seg: Dictionary = item.seg
	var p1: Dictionary = item.p1
	if p1.depth <= camera_depth:
		return
	var px_per_unit: float = p1.scale * _scale_y(size) * BASE_ASPECT
	if seg.has("hazards"):
		SpeedBump.draw(self, item, px_per_unit)
	if _cars_by_segment.has(seg.index):
		_draw_cars(item, _cars_by_segment[seg.index], size)
	for bonus: Dictionary in seg.get("bonus", []):
		_draw_bonus(item, bonus, px_per_unit)
	if seg.has("hazards"):
		RoadHazard.draw_solids(self, item, px_per_unit)
	if seg.has("spills") and _track.flood > 0.0:
		DrainSpill.draw(self, item, _track.flood, px_per_unit)
	if seg.has("pigeons"):
		Pigeons.draw(self, item, px_per_unit)
	if seg.has("walkers"):
		RoadCrossing.draw_people(self, item, px_per_unit)
	if seg.has("rescue"):
		Ambulance.draw(self, item, px_per_unit)
	if seg.index == 0 and p1.y <= item.clip + 1.0:
		# Pórtico da linha de chegada, na frente dos carros deste segmento.
		FinishGate.draw(self, p1.x, p1.w, p1.y, px_per_unit)
	if seg.scenery.is_empty():
		return
	for obj in seg.scenery:
		var center_x: float = p1.x + px_per_unit * obj.offset * Track.ROAD_WIDTH
		var bottom: float = p1.y - CityCurb.lift(seg, obj.offset, px_per_unit)
		# Objetos com a base escondida atrás de um morro não são desenhados.
		if bottom > item.clip + 1.0:
			continue
		if obj.has("fled"):
			ShyAnimals.draw(self, obj, center_x, bottom, px_per_unit)
			continue
		var left: bool = obj.offset < 0.0
		var pose := SandDune.pose(obj)
		Tint.lamp = obj.get("lamp", 1.0)
		SceneryCatalog.draw(self, obj.type, center_x, bottom, px_per_unit, left, pose)


## Bônus flutuando na pista.
func _draw_bonus(item: Dictionary, bonus: Dictionary, px_per_unit: float) -> void:
	if bonus.taken or item.p1.y > item.clip + 1.0:
		return
	var x: float = item.p1.x + item.p1.w * bonus.x
	RoadBonus.draw(self, bonus, x, item.p1.y, px_per_unit, anim_time)


## Fios entre os postes de energia, com a barriga entre um e outro. Somem na
## escuridão ao longe e atrás dos morros.
func _draw_wires(size: Vector2) -> void:
	if _track == null or _track.pole_sides.is_empty():
		return
	for side: float in _track.pole_sides:
		for spread: float in PowerLine.WIRE_SPREAD:
			var x := side * PowerLine.POLE_OFFSET + spread
			var points := PackedVector2Array()
			var colors := PackedColorArray()
			for i in range(1, projected.size()):
				var item := projected[i]
				var p1: Dictionary = item.p1
				if p1.depth <= camera_depth:
					continue
				if RoadWorks.is_tunnel(item.seg):
					break  # Os fios passam por cima do morro.
				if not item.seg.has("wire"):  # A rede para aqui e volta adiante.
					if points.size() > 1:
						draw_polyline_colors(points, colors, PixelDetail.factor)
					points.clear()
					colors.clear()
					continue
				var alpha := 0.8 * (1.0 - maxf(fog_amount(i), sprite_dim * 0.5))
				var k: float = p1.scale * _scale_y(size) * BASE_ASPECT
				var at := Vector2(p1.x + p1.w * x, p1.y - k * float(item.seg.wire))
				if alpha < 0.08 or at.y > item.clip:
					break
				points.append(at)
				colors.append(Color(WIRE_COLOR, alpha))
			if points.size() > 1:
				draw_polyline_colors(points, colors, PixelDetail.factor)


## Desenha carros de um segmento, interpolando entre as bordas projetadas.
func _draw_cars(item: Dictionary, cars: Array, size: Vector2) -> void:
	var p1: Dictionary = item.p1
	var p2: Dictionary = item.p2
	var bottom_clip: float = item.clip
	for car in cars:
		var t: float = fposmod(car.z, Track.SEGMENT_LENGTH) / Track.SEGMENT_LENGTH
		var scale: float = lerpf(p1.scale, p2.scale, t)
		var px_per_unit := scale * _scale_y(size) * BASE_ASPECT
		var cx: float = lerpf(p1.x, p2.x, t) + px_per_unit * car.x * Track.ROAD_WIDTH
		var by: float = lerpf(p1.y, p2.y, t) - CityCurb.lift(item.seg, car.x, px_per_unit)
		by -= SpeedBump.lift(item.seg, t) * px_per_unit
		if by > bottom_clip + 1.0:
			continue
		var sprite_scale := (
			CarPhysics.CAR_WIDTH * Track.ROAD_WIDTH * px_per_unit / CarSprite.BASE_WIDTH
		)
		# Carros dos lados da tela aparecem um pouco de lado (perspectiva).
		var view_lean := clampf((cx - size.x / 2.0) / (size.x / 2.0), -1.0, 1.0) * 0.2
		var lean := clampf(car.lean + view_lean, -1.0, 1.0)
		var model: int = car.get("model", 0)
		var wheel: int = car.get("wheel", 0)
		var tumble: int = car.get("tumble", CarPhysics.Tumble.NONE)
		if tumble != CarPhysics.Tumble.NONE:
			CarTumble.draw(
				self,
				cx,
				by,
				sprite_scale,
				car.color,
				tumble,
				car.get("tumble_progress", 0.0),
				car.get("tumble_dir", 1.0),
				model
			)
			continue
		CarSprite.draw(self, cx, by, sprite_scale, car.color, lean, car.braking, -1.0, model, wheel)
		if car.get("boosting", false):
			BoostFx.draw_on_car(self, Vector2(cx, by), sprite_scale, model, lean, anim_time)
		if night_level > 0.05:
			CarSprite.draw_tail_glow(
				self, cx, by, sprite_scale, night_level, car.braking, model, lean
			)
