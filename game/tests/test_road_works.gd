extends TestCase
## Túneis, pontes e ladeiras ([RoadWorks]): onde ficam, paredes, luz e relevo.

const DT := 1.0 / 60.0
const PLAYER_Z := 840.0

static var _tracks: Array[Track] = []
static var _races: Array[Dictionary] = []


## As 64 pistas, montadas uma vez só.
func _all() -> Array[Track]:
	if _tracks.is_empty():
		var champ := Championship.load_file()
		for region in champ.regions.size():
			for index in champ.races_per_region():
				_tracks.append(champ.build_track(region, index))
				_races.append(champ.race(region, index))
	return _tracks


func _zones(track: Track) -> Array[Dictionary]:
	var zones: Array[Dictionary] = []
	for seg in track.segments:
		if seg.has("works") and seg.works.from == seg.index:
			zones.append(seg.works)
	return zones


func _tube(kind: String) -> Track:
	var track := Track.new()
	track.add_section(0, 400, 0, 0.0, 0.0)
	var zone := {"kind": kind, "style": "hill", "water": "", "from": 100, "to": 200}
	RoadWorks.install(track, [zone] as Array[Dictionary])
	return track


func test_every_requested_work_is_built() -> void:
	var tunnels := 0
	var bridges := 0
	for i in _all().size():
		var zones := _zones(_tracks[i])
		assert_eq(zones.size(), _races[i].get("works", []).size(), _tracks[i].track_name)
		for zone in zones:
			tunnels += int(zone.kind == RoadWorks.TUNNEL)
			bridges += int(zone.kind == RoadWorks.BRIDGE)
			assert_true(zone.to - zone.from >= 70, "%s: obra curta" % _tracks[i].track_name)
	assert_true(tunnels >= 10 and bridges >= 15, "%d túneis, %d pontes" % [tunnels, bridges])


func test_works_are_flat_and_clear() -> void:
	for track in _all():
		for seg in track.segments:
			if not seg.has("works"):
				continue
			var name := "%s, segmento %d" % [track.track_name, seg.index]
			assert_true(seg.scenery.is_empty(), "cenário em " + name)
			for key: String in ["hazards", "street", "surface", "curb", "walkers", "flood"]:
				assert_true(not seg.has(key), "%s em %s" % [key, name])
			var slope := absf(seg.y2 - seg.y1) / Track.SEGMENT_LENGTH
			assert_true(slope < 0.02, "inclinação %.2f em %s" % [slope, name])


func test_steep_hills_reach_the_asked_slope() -> void:
	var steep_tracks := 0
	for i in _all().size():
		var track := _tracks[i]
		var steepest := 0.0
		for seg in track.segments:
			steepest = maxf(steepest, absf(seg.y2 - seg.y1) / Track.SEGMENT_LENGTH)
		assert_near(track.segments[-1].y2, 0.0, 0.5, "%s fecha a volta" % track.track_name)
		var plan: Array = _races[i].get("steep", [])
		if plan.is_empty():
			assert_true(steepest < 0.62, "%s: %.2f" % [track.track_name, steepest])
			continue
		steep_tracks += 1
		assert_near(steepest, float(plan[1]), 0.15, track.track_name)
	assert_true(steep_tracks >= 15, "%d pistas com ladeira" % steep_tracks)


func test_walls_hold_the_car() -> void:
	for kind: String in [RoadWorks.TUNNEL, RoadWorks.BRIDGE]:
		var track := _tube(kind)
		var car := CarPhysics.new()
		car.position = 110.0 * Track.SEGMENT_LENGTH
		car.speed = CarPhysics.MAX_SPEED * 0.9
		car.gearbox.gear = car.gearbox.gear_count()
		var input := CarInput.new()
		input.accelerate = 1.0
		input.steer = 1.0
		var scraped := false
		for i in 60:
			car.update(DT, input, track, PLAYER_Z)
			scraped = scraped or car.curb == CityCurb.SCRAPE
			assert_true(
				absf(car.x) <= RoadWorks.LIMIT + 0.001, "%s: saiu para %.2f" % [kind, car.x]
			)
		assert_true(scraped, "%s: raspa na parede" % kind)
		assert_true(not car.is_tumbling(), "%s: raspar não capota" % kind)
		assert_true(car.speed_percent() < 0.9, "%s: raspar segura o carro" % kind)


func test_mouth_is_solid_for_who_is_off_the_road() -> void:
	var track := _tube(RoadWorks.TUNNEL)
	var car := CarPhysics.new()
	car.position = 90.0 * Track.SEGMENT_LENGTH
	car.x = 1.8
	car.speed = CarPhysics.MAX_SPEED * 0.55
	var crashes := 0
	for i in 240:
		var input := CarInput.new()
		input.accelerate = 1.0
		car.update(DT, input, track, PLAYER_Z)
		crashes += int(car.crashed)
	assert_eq(crashes, 1, "uma batida só")
	assert_true(absf(car.x) <= RoadWorks.LIMIT + 0.001, "entra no túnel depois da batida")
	assert_true(car.position > 105.0 * Track.SEGMENT_LENGTH, "segue adiante")


func test_light_fades_into_the_tunnel() -> void:
	var track := _tube(RoadWorks.TUNNEL)
	assert_near(RoadWorks.indoor(track.segments[99]), 0.0)
	assert_near(RoadWorks.indoor(track.segments[150]), 1.0)
	assert_near(RoadWorks.indoor(track.segments[200]), 0.0)
	assert_true(RoadWorks.indoor(track.segments[100]) < 0.2, "a boca ainda tem luz de fora")
	assert_eq(RoadWorks.shade(track.segments[50]), Color.WHITE)
	var lamp := RoadWorks.shade(track.segments[100 + 8 * 6 + RoadWorks.LAMP_AT])
	var gap := RoadWorks.shade(track.segments[100 + 8 * 6 + RoadWorks.LAMP_AT + 3])
	assert_true(lamp.r > gap.r + 0.2, "mais claro embaixo da lâmpada")
	assert_near(RoadWorks.indoor(_tube(RoadWorks.BRIDGE).segments[150]), 0.0)


func test_night_poles_stay_out_of_works() -> void:
	var track := _tube(RoadWorks.TUNNEL)
	PowerLine.install(track, {"from": DayTime.NIGHT, "to": DayTime.NIGHT, "darkness": 1.0})
	assert_true(not track.pole_sides.is_empty(), "a noite tem postes")
	for k in range(100, 200):
		assert_true(track.segments[k].scenery.is_empty(), "poste no segmento %d" % k)


func test_day_poles_stay_out_of_works() -> void:
	var track := _tube(RoadWorks.BRIDGE)
	track.power_line = "road"
	PowerLine.install(track, {"from": DayTime.DAY, "to": DayTime.DAY})
	assert_true(track.segments.any(func(seg): return seg.has("wire")), "a estrada tem rede")
	for k in range(100, 200):
		assert_true(not track.segments[k].has("wire"), "fio no segmento %d" % k)
		assert_true(track.segments[k].scenery.is_empty(), "poste no segmento %d" % k)


func test_wind_does_not_push_inside_a_tunnel() -> void:
	var drift := {}
	for kind: String in [RoadWorks.TUNNEL, RoadWorks.BRIDGE]:
		var track := _tube(kind)
		var car := CarPhysics.new()
		car.wind = 1.0
		car.wind_level = 1.0
		car.position = 140.0 * Track.SEGMENT_LENGTH
		car.speed = CarPhysics.MAX_SPEED * 0.8
		for i in 10:
			car.update(DT, CarInput.new(), track, PLAYER_Z)
		drift[kind] = car.x
		assert_eq(car.windswept, kind == RoadWorks.BRIDGE, "vácuo só no túnel")
	assert_near(drift[RoadWorks.TUNNEL], 0.0, 0.0001, "o túnel protege do vento")
	assert_true(drift[RoadWorks.BRIDGE] > 0.0, "a ponte não protege")


func test_rivals_cross_tunnels_and_bridges() -> void:
	for kind: String in [RoadWorks.TUNNEL, RoadWorks.BRIDGE]:
		var track := _tube(kind)
		var race := Race.new(track)
		for i in 6:
			var rival := race.add_rival("IA %d" % i, Color.RED, 0.95, 0.9, 0.0, i)
			rival.place((60.0 + i * 4.0) * Track.SEGMENT_LENGTH, -0.75 + 0.3 * i, track.length())
			rival.car.speed = CarPhysics.MAX_SPEED * 0.8
		race.state = Race.State.RUNNING
		for i in int(3.5 / DT):
			race.update(DT, {})
		for racer in race.racers:
			assert_near(racer.car.damage, 0.0, 0.08, "%s bateu em %s" % [racer.name, kind])


func test_tunnel_is_drawn_to_the_end_of_the_view() -> void:
	var track := Track.new()
	track.add_section(0, 900, 0, 0.0, 0.0)
	var zone := {"kind": RoadWorks.TUNNEL, "style": "hill", "water": "", "from": 100, "to": 600}
	RoadWorks.install(track, [zone] as Array[Dictionary])
	var road := RoadRenderer.new()
	# O fim do que está à vista cai em pontos diferentes dos grupos de segmentos.
	for start in range(200, 200 + TunnelArt.STEP):
		road.projected.clear()
		for n in 80:
			var near := road._project_point(0.0, 0.0, n * 200.0 + 100.0, 1000.0, 0.0)
			var far := road._project_point(0.0, 0.0, n * 200.0 + 300.0, 1000.0, 0.0)
			var seg := track.segments[start + n]
			road.projected.append({"seg": seg, "p1": near, "p2": far, "clip": 224.0})
		for n in range(80 - TunnelArt.STEP, 80):
			road._ground_count = 0
			TunnelArt.draw(road, n, road.projected[n], 0.0)
			if road.projected[n].seg.index % TunnelArt.STEP == 0:
				assert_true(road._ground_count >= 66, "paredes no segmento %d" % n)
	road.free()


func test_tunnel_ahead_does_not_darken_the_sidewalk() -> void:
	var tails: Array[PackedColorArray] = []
	for kind: String in [RoadWorks.BRIDGE, RoadWorks.TUNNEL]:
		var track := _tube(kind)
		for k in range(60, 80):
			track.segments[k]["curb"] = Vector2.ONE * CityCurb.HEIGHT
			track.segments[k]["walk_end"] = CityStreets.FRONT
			track.segments[k]["paving"] = {-1.0: "slabs", 1.0: "slabs"}
		var road := RoadRenderer.new()
		# O último segmento à vista fica bem dentro do túnel.
		_look_from(road, track, 60)
		assert_eq(RoadWorks.is_tunnel(road.projected[-1].seg), kind == RoadWorks.TUNNEL)
		road._gather_ground(Vector2(320, 224))
		# As calçadas são as últimas do chão, a mais próxima no fim.
		tails.append(road._ground_colors.slice(road._ground_count - 300, road._ground_count))
		road.free()
	assert_eq(tails[1], tails[0], "cor da calçada com um túnel ao longe")


## Deixa em [param road] os 90 segmentos à vista a partir de [param start].
func _look_from(road: RoadRenderer, track: Track, start: int) -> void:
	road._track = track
	road.projected.clear()
	for n in 90:
		var near := road._project_point(0.0, 0.0, n * 200.0 + 900.0, 1000.0, 0.0)
		var far := road._project_point(0.0, 0.0, n * 200.0 + 1100.0, 1000.0, 0.0)
		var item := {"p1": near, "p2": far, "clip": 224.0, "visible": near.y > far.y}
		item["seg"] = track.segments[start + n]
		road.projected.append(item)


func test_tunnel_shadow_is_not_seen_from_outside() -> void:
	var track := _tube(RoadWorks.TUNNEL)
	var road := RoadRenderer.new()
	for start: int in [60, 110]:
		_look_from(road, track, start)
		var item: Dictionary = road.projected[60]
		assert_true(RoadWorks.is_tunnel(item.seg))
		road._ground_count = 0
		RoadWorks.draw_ground(road, item, 320.0, 0.0, 0.0)
		var widest := 0.0
		for i in road._ground_count:
			widest = maxf(widest, absf(road._ground_points[i].x - item.p1.x))
		var outside := start == 60
		assert_eq(RoadWorks.is_outside(road, item.seg), outside)
		assert_eq(widest <= item.p1.w * TunnelArt.HALF + 1.0, outside, "sombra vista de %d" % start)
	assert_true(not RoadWorks.is_outside(road, _tube(RoadWorks.BRIDGE).segments[150]))
	road.free()
