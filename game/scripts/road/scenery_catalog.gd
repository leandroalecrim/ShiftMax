class_name SceneryCatalog
extends RefCounted
## Objetos de cenário em pixel art (atlas gerado por tools/art/make_scenery.py).
##
## Os tamanhos estão em unidades de mundo e também servem para a colisão. O
## sprite de cada tipo tem a mesma proporção e é desenhado com mipmaps, para
## os objetos distantes não virarem ruído.

## Os bichos seguem a escala do carro (500 unidades de largura = ~1,8 m).
const TYPES := {
	"tree": {"w": 900.0, "h": 1800.0, "solid": true},
	"pine": {"w": 700.0, "h": 2000.0, "solid": true},
	"bush": {"w": 700.0, "h": 350.0, "solid": false},
	"post": {"w": 80.0, "h": 500.0, "solid": true},
	"sign_left": {"w": 700.0, "h": 800.0, "solid": true},
	"sign_right": {"w": 700.0, "h": 800.0, "solid": true},
	"rock": {"w": 600.0, "h": 400.0, "solid": true},
	"building": {"w": 1800.0, "h": 2800.0, "solid": true},
	"palm": {"w": 900.0, "h": 2200.0, "solid": true},
	"cactus": {"w": 400.0, "h": 900.0, "solid": true},
	"snow_pine": {"w": 700.0, "h": 2000.0, "solid": true},
	"lamp": {"w": 100.0, "h": 1400.0, "solid": true},
	"barn": {"w": 1600.0, "h": 1300.0, "solid": true},
	"windmill": {"w": 900.0, "h": 2000.0, "solid": true},
	"pyramid": {"w": 3200.0, "h": 2000.0, "solid": true},
	"pagoda": {"w": 1400.0, "h": 2600.0, "solid": true},
	"neon": {"w": 1200.0, "h": 1400.0, "solid": true},
	"tire_stack": {"w": 520.0, "h": 620.0, "solid": true, "shadow": true},
	"tire_stack_red": {"w": 520.0, "h": 620.0, "solid": true, "shadow": true},
	"shrub": {"w": 1300.0, "h": 900.0, "solid": false, "shadow": true},
	"shrub_dry": {"w": 800.0, "h": 440.0, "solid": false, "shadow": true},
	"post_blue": {"w": 80.0, "h": 500.0, "solid": true},
	"post_dark": {"w": 90.0, "h": 420.0, "solid": true},
	"tire_stack_gray": {"w": 520.0, "h": 620.0, "solid": true, "shadow": true},
	"lamp_arm": {"w": 420.0, "h": 1500.0, "solid": true},
	"post_pair": {"w": 260.0, "h": 520.0, "solid": true},
	"cone_marker": {"w": 320.0, "h": 440.0, "solid": true},
	"snow_rock": {"w": 700.0, "h": 420.0, "solid": true, "shadow": true},
	"snow_post": {"w": 110.0, "h": 560.0, "solid": true},
	"power_pole": {"w": 1100.0, "h": 2600.0, "hit": 110.0, "solid": true},
	# Nordeste.
	"coconut": {"w": 1200.0, "h": 2500.0, "hit": 300.0, "solid": true},
	"mandacaru": {"w": 760.0, "h": 1300.0, "solid": true, "shadow": true},
	"carnauba": {"w": 900.0, "h": 2000.0, "hit": 300.0, "solid": true},
	"house_blue": {"w": 1300.0, "h": 1250.0, "solid": true},
	"house_yellow": {"w": 1300.0, "h": 1250.0, "solid": true},
	"house_pink": {"w": 1300.0, "h": 1250.0, "solid": true},
	"raft": {"w": 1500.0, "h": 1500.0, "solid": true},
	"parasol": {"w": 800.0, "h": 760.0, "solid": false, "shadow": true},
	"dune": {"w": 2200.0, "h": 620.0, "hit": 1500.0, "solid": false},
	"party_flags": {"w": 1700.0, "h": 1300.0, "solid": true},
	"red_rock": {"w": 900.0, "h": 700.0, "solid": true, "shadow": true},
	"donkey": {"w": 470.0, "h": 415.0, "solid": true, "shadow": true},
	"sign_animal": {"w": 460.0, "h": 860.0, "solid": true},
	"sign_rocks": {"w": 460.0, "h": 860.0, "solid": true},
	# Norte.
	"brazil_nut": {"w": 1300.0, "h": 3000.0, "hit": 260.0, "solid": true},
	"acai": {"w": 1000.0, "h": 1900.0, "hit": 300.0, "solid": true},
	"zebu": {"w": 640.0, "h": 486.0, "solid": true, "shadow": true},
	"golden_grass": {"w": 760.0, "h": 520.0, "solid": false, "shadow": true},
	"stilt_house": {"w": 1700.0, "h": 1500.0, "solid": true},
	"straw_hut": {"w": 1300.0, "h": 1150.0, "solid": true},
	"lily_pads": {"w": 1700.0, "h": 260.0, "solid": false},
	"boi_red": {"w": 1000.0, "h": 1300.0, "hit": 400.0, "solid": true},
	"boi_blue": {"w": 1000.0, "h": 1300.0, "hit": 400.0, "solid": true},
	# Centro-Oeste.
	"silo": {"w": 1200.0, "h": 2000.0, "solid": true},
	"soy": {"w": 1300.0, "h": 300.0, "solid": false},
	"harvester": {"w": 1900.0, "h": 1200.0, "solid": true, "shadow": true},
	"termite_mound": {"w": 560.0, "h": 760.0, "solid": true, "shadow": true},
	"jabiru": {"w": 220.0, "h": 395.0, "solid": true, "shadow": true},
	"caiman": {"w": 560.0, "h": 112.0, "solid": true, "shadow": true},
	"capybara": {"w": 330.0, "h": 220.0, "solid": true, "shadow": true},
	"ipe_yellow": {"w": 1300.0, "h": 1900.0, "hit": 300.0, "solid": true},
	"ipe_purple": {"w": 1300.0, "h": 1900.0, "hit": 300.0, "solid": true},
	"eucalyptus": {"w": 640.0, "h": 2700.0, "hit": 260.0, "solid": true},
	"water_slide": {"w": 1900.0, "h": 1700.0, "solid": true},
	"house_white": {"w": 1300.0, "h": 1250.0, "solid": true},
	"maned_wolf": {"w": 330.0, "h": 348.0, "solid": true, "shadow": true},
	"anteater": {"w": 560.0, "h": 290.0, "solid": true, "shadow": true},
	# Sudeste.
	"araucaria": {"w": 1500.0, "h": 2400.0, "hit": 260.0, "solid": true},
	"chalet": {"w": 1600.0, "h": 1600.0, "solid": true},
	"hydrangea": {"w": 1000.0, "h": 560.0, "solid": false, "shadow": true},
	"coffee_bush": {"w": 760.0, "h": 680.0, "solid": false, "shadow": true},
	"container_red": {"w": 1700.0, "h": 760.0, "solid": true},
	"container_blue": {"w": 1700.0, "h": 760.0, "solid": true},
	"harbor_crane": {"w": 2000.0, "h": 2900.0, "solid": true},
	"fishing_boat": {"w": 1600.0, "h": 1200.0, "solid": true},
	"kiosk": {"w": 1400.0, "h": 1100.0, "solid": true},
	"lantern": {"w": 300.0, "h": 1200.0, "hit": 120.0, "solid": true},
	"granite_rock": {"w": 1100.0, "h": 760.0, "solid": true, "shadow": true},
	# Sul.
	"coati": {"w": 210.0, "h": 200.0, "solid": true, "shadow": true},
	"apple_tree": {"w": 1200.0, "h": 1400.0, "hit": 260.0, "solid": true, "shadow": true},
	"araucaria_snow": {"w": 1500.0, "h": 2400.0, "hit": 260.0, "solid": true},
	"balloon": {"w": 1700.0, "h": 2600.0, "hit": 500.0, "solid": true, "shadow": true},
	"tall_mill": {"w": 2000.0, "h": 2500.0, "hit": 1000.0, "solid": true},
	"hereford": {"w": 610.0, "h": 422.0, "solid": true, "shadow": true},
	"basalt_rock": {"w": 1300.0, "h": 1000.0, "solid": true, "shadow": true},
	"topiary": {"w": 900.0, "h": 1000.0, "solid": true, "shadow": true},
	"christmas_tree": {"w": 1100.0, "h": 1900.0, "hit": 300.0, "solid": true, "shadow": true},
	"flower_bed": {"w": 1300.0, "h": 420.0, "solid": false, "shadow": true},
	"snow_mound": {"w": 1100.0, "h": 460.0, "solid": true, "shadow": true},
	# Ruas das cidades (veja CityStreets).
	"apartment": {"w": 1700.0, "h": 3600.0, "solid": true},
	"office_tower": {"w": 1800.0, "h": 4400.0, "solid": true},
	"shop_house": {"w": 1600.0, "h": 1750.0, "solid": true},
	"mural_building": {"w": 1700.0, "h": 3100.0, "solid": true},
	"bus_stop": {"w": 1100.0, "h": 820.0, "solid": true, "shadow": true},
	"phone_booth": {"w": 330.0, "h": 640.0, "solid": true, "shadow": true},
	"newsstand": {"w": 900.0, "h": 760.0, "solid": true, "shadow": true},
	"dumpster": {"w": 820.0, "h": 420.0, "solid": true, "shadow": true},
	"food_cart": {"w": 640.0, "h": 760.0, "solid": true, "shadow": true},
	"graffiti_wall": {"w": 1500.0, "h": 620.0, "solid": true},
	"traffic_light": {"w": 900.0, "h": 1560.0, "solid": false},
	"stray_dog": {"w": 280.0, "h": 230.0, "solid": true, "shadow": true},
	"roadwork": {"w": 580.0, "h": 360.0, "solid": true, "shadow": true},
	"warning_branch": {"w": 190.0, "h": 360.0, "solid": false},
	"manhole": {"w": 720.0, "h": 340.0, "solid": false},
	"manhole_closed": {"w": 600.0, "h": 230.0, "solid": false},
	"sign_bump": {"w": 460.0, "h": 860.0, "solid": true},
	"sign_works": {"w": 460.0, "h": 860.0, "solid": true},
	# Elementos típicos: Bahia (as fitinhas atravessam a rua, veja LocalScenery).
	"acaraje_stall": {"w": 900.0, "h": 820.0, "solid": true, "shadow": true},
	"sound_truck": {"w": 960.0, "h": 1500.0, "solid": true, "shadow": true},
	"ribbon_span_a": {"w": 5200.0, "h": 2300.0, "solid": false},
	"ribbon_span_b": {"w": 5200.0, "h": 2300.0, "solid": false},
	"townhouse_ochre": {"w": 1400.0, "h": 1720.0, "solid": true},
	"townhouse_green": {"w": 1400.0, "h": 1720.0, "solid": true},
	"river_pool": {"w": 1500.0, "h": 560.0, "solid": true},
	"cacao_tree": {"w": 1100.0, "h": 1400.0, "hit": 300.0, "solid": true, "shadow": true},
	"cacao_barge": {"w": 2100.0, "h": 1080.0, "solid": true},
	"discovery_mark": {"w": 620.0, "h": 1000.0, "solid": true, "shadow": true},
	"ribbon_fence": {"w": 1500.0, "h": 460.0, "solid": true},
	"sign_crossing": {"w": 460.0, "h": 860.0, "solid": true},
	# Largados na pista (veja RoadDebris), barreira caída e pombas (veja Pigeons).
	"tire_scrap": {"w": 440.0, "h": 130.0, "solid": false},
	"fallen_branch": {"w": 900.0, "h": 340.0, "solid": false, "shadow": true},
	"traffic_cone": {"w": 230.0, "h": 330.0, "solid": false, "shadow": true},
	"market_crate": {"w": 360.0, "h": 250.0, "solid": false, "shadow": true},
	"old_sofa": {"w": 680.0, "h": 358.0, "solid": true, "shadow": true},
	"landslide": {"w": 1500.0, "h": 520.0, "solid": false},
	"pigeon": {"w": 190.0, "h": 160.0, "solid": false},
	# Pedestres (veja RoadCrossing).
	"ped_fan": {"w": 360.0, "h": 500.0, "solid": false, "shadow": true},
	"ped_dress": {"w": 360.0, "h": 500.0, "solid": false, "shadow": true},
	"ped_student": {"w": 360.0, "h": 500.0, "solid": false, "shadow": true},
	"ped_office": {"w": 360.0, "h": 500.0, "solid": false, "shadow": true},
}

const ATLAS_PATH := "res://assets/sprites/scenery.png"
const REGIONS_PATH := "res://data/scenery_sprites.json"
const LAMP_LIGHT := Color("ffe9a0")
## Luminária do poste de energia, em frações do sprite a partir do centro e do topo.
const POLE_LAMP := Rect2(-0.47, 0.235, 0.15, 0.012)
const NEON_COLORS: Array[Color] = [Color("ff4fd8"), Color("3ff2ff"), Color("ffe14d")]

static var _regions := {}
static var _texture: ImageTexture
static var _silhouette: ImageTexture


## Largura de colisão (`hit`, se for menor que o desenho) em meias larguras de
## pista (mesma unidade de x do carro).
static func width_in_road_units(type: String) -> float:
	var info: Dictionary = TYPES.get(type, {"w": 0.0})
	return info.get("hit", info.w) / Track.ROAD_WIDTH


static func is_solid(type: String) -> bool:
	return TYPES.get(type, {"solid": false}).solid


## Só o desenho, centrado na origem de [param ci] (para o que gira no ar).
static func draw_plain(ci: CanvasItem, type: String, k: float) -> void:
	if _texture == null:
		_load()
	var size := Vector2(TYPES[type].w, TYPES[type].h) * k
	var tint := Color.WHITE.darkened(Tint.amount * 0.6)
	ci.draw_texture_rect_region(_texture, Rect2(-size / 2.0, size), _regions[type], tint)


## Desenha o objeto [param type] com a base centrada em ([param cx], [param bottom]).
## [param k] converte unidades de mundo em pixels nessa distância.
## [param flip] espelha o desenho (postes à esquerda, com o braço para a pista).
## [param pose] é outro desenho do mesmo objeto e tamanho, como um quadro do
## passo de um bicho (veja [method RoadHazard.pose]); "" = o normal.
static func draw(
	ci: CanvasItem, type: String, cx: float, bottom: float, k: float, flip := false, pose := ""
) -> void:
	if not TYPES.has(type):
		return
	var w: float = TYPES[type].w * k
	var h: float = TYPES[type].h * k
	if w < 0.5 or h < 0.5:
		return
	if _texture == null:
		_load()
	if ci.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS:
		ci.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	var dest := Rect2(cx - w / 2.0, bottom - h, w, h)
	if TYPES[type].get("shadow", false) and w >= 3.0:
		_shadow(ci, cx, bottom, w)
	if flip:
		dest.size.x = -w  # Largura negativa espelha sem mudar o lugar.
	var src: Rect2 = _regions.get(pose, _regions[type])
	ci.draw_texture_rect_region(_texture, dest, src)
	if Tint.amount > 0.0:
		var fog := Tint.color
		fog.a = CarSprite.safe_alpha(Tint.amount)
		ci.draw_texture_rect_region(_silhouette, dest, src, fog)
	# Luzes ficam acesas mesmo na neblina e na noite.
	match type:
		"lamp":
			ci.draw_rect(
				Rect2(cx - w * 2.0, dest.position.y, w * 4.0, h * 0.04), Tint.of(Color("3d3d46"))
			)
			var lamp := Rect2(cx - w * 2.0, dest.position.y + h * 0.04, w * 1.5, h * 0.03)
			if Tint.night > 0.05:
				_lamp_glow(ci, lamp, bottom, w, Tint.night)
			ci.draw_rect(lamp, LAMP_LIGHT)
		"power_pole":
			_draw_pole_lamp(ci, cx, bottom, w, h, flip)
		"neon":
			if w > 4.0:
				for i in 3:
					var bar := Rect2(
						dest.position.x + w * 0.1,
						dest.position.y + h * (0.06 + i * 0.14),
						w * 0.8,
						h * 0.08
					)
					ci.draw_rect(bar, NEON_COLORS[i])


## Sombra oval no chão, um pouco deslocada para a direita (luz da esquerda).
static func _shadow(ci: CanvasItem, cx: float, bottom: float, w: float) -> void:
	var pts := PackedVector2Array()
	var rx := w * 0.62
	var ry := maxf(1.0, w * 0.09)
	var c := Vector2(cx + w * 0.12, bottom - ry * 0.3)
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(pts, Color(0.02, 0.08, 0.03, 0.28))


## Cone de luz do poste até o chão e halo em volta da lâmpada (à noite).
static func _lamp_glow(ci: CanvasItem, lamp: Rect2, ground: float, w: float, level: float) -> void:
	var c := lamp.get_center()
	var spread := w * 7.0
	var cone := Color(1.0, 0.9, 0.6, 0.16 * level)
	(
		ci
		. draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(lamp.position.x, lamp.end.y),
					Vector2(lamp.end.x, lamp.end.y),
					Vector2(c.x + spread, ground),
					Vector2(c.x - spread, ground),
				]
			),
			cone
		)
	)
	var halo := Color(1.0, 0.92, 0.65, 0.3 * level)
	ci.draw_rect(lamp.grow(maxf(1.0, w * 0.8)), halo)


## Luminária do poste de energia: apagada de dia; à noite, facho e halo.
static func _draw_pole_lamp(
	ci: CanvasItem, cx: float, bottom: float, w: float, h: float, flip: bool
) -> void:
	var lamp := Rect2(
		cx + POLE_LAMP.position.x * w,
		bottom - h + POLE_LAMP.position.y * h,
		POLE_LAMP.size.x * w,
		maxf(1.0, POLE_LAMP.size.y * h)
	)
	if flip:
		lamp.position.x = 2.0 * cx - lamp.end.x
	var level := Tint.night
	if level <= 0.05:
		return
	var foot := w * 0.75
	var c := lamp.get_center()
	var top := Color(1.0, 0.88, 0.58, 0.24 * level)
	var end := Color(1.0, 0.88, 0.58, 0.03 * level)
	(
		ci
		. draw_polygon(
			PackedVector2Array(
				[
					Vector2(lamp.position.x, lamp.end.y),
					lamp.end,
					Vector2(c.x + foot, bottom),
					Vector2(c.x - foot, bottom),
				]
			),
			PackedColorArray([top, top, end, end])
		)
	)
	for i in 2:
		var grow := maxf(1.0, w * 0.035 * (i + 1))
		ci.draw_rect(lamp.grow(grow), Color(1.0, 0.9, 0.62, 0.26 * level))
	ci.draw_rect(lamp, Color(LAMP_LIGHT, CarSprite.safe_alpha(level)))


static func _load() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(REGIONS_PATH))
	for type: String in data:
		var r: Array = data[type]
		_regions[type] = Rect2(r[0], r[1], r[2], r[3])
	var img := (load(ATLAS_PATH) as Texture2D).get_image()
	img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var mask := img.duplicate() as Image
	for y in mask.get_height():
		for x in mask.get_width():
			mask.set_pixel(x, y, Color(1, 1, 1, mask.get_pixel(x, y).a))
	img.generate_mipmaps()
	mask.generate_mipmaps()
	_texture = ImageTexture.create_from_image(img)
	_silhouette = ImageTexture.create_from_image(mask)
