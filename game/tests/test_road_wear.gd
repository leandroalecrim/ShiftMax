extends TestCase
## Buracos irregulares, lama com atoleiros, blocos do calçamento e alagamento.

const DT := 1.0 / 60.0


func _straight() -> Track:
	var track := Track.new()
	track.track_name = "Reta"
	track.add_section(0, 900, 0, 0.0, 0.0)
	return track


func _race(track: Track, x := 0.25) -> Race:
	var race := Race.new(track, 3)
	var player := race.add_player("P", Color.BLUE, 840.0)
	race.setup_grid()
	race.state = Race.State.RUNNING
	player.place(0.0, x, track.length())
	player.car.speed = CarPhysics.MAX_SPEED
	player.car.gearbox.gear = player.car.gearbox.gear_count()
	return race


func _drive(race: Race, seconds: float, steer := 0.0) -> void:
	var input := CarInput.new()
	input.accelerate = 1.0
	for i in int(seconds / DT):
		input.steer = steer * (1.0 if i / 12 % 2 == 0 else -1.0)
		race.update(DT, {race.racers[0]: input})


func test_buracos_sao_todos_diferentes_e_deixam_faixa_livre() -> void:
	var track := _straight()
	var sizes := {}
	var halves := {}
	for i in 30:
		var hole := RoadHazard.add(track, RoadHazard.POTHOLE, 20 + i * 25, 0.25)
		sizes[hole.size] = true
		halves[snappedf(hole.half, 0.01)] = true
		assert_true(hole.half <= Pothole.MAX_HALF and hole.size <= Pothole.MAX_SIZE)
		assert_true(not RoadHazard.blocks(hole, -0.25), "sobra faixa")
		assert_eq(Pothole.outline(hole, 0.0), Vector2.ZERO)
		var edge := Pothole.outline(hole, 0.5)
		assert_true(edge.x > 0.3 and edge.x <= 1.0 and edge.y > 0.3 and edge.y <= 1.0)
	assert_true(sizes.size() >= 4 and halves.size() >= 6)


func test_buraco_maior_castiga_mais() -> void:
	var small := {"half": Pothole.MIN_HALF, "size": Pothole.MIN_SIZE}
	var big := {"half": Pothole.MAX_HALF, "size": Pothole.MAX_SIZE}
	assert_true(Pothole.keep(big) < Pothole.keep(small))
	assert_true(Pothole.damage(big) > Pothole.damage(small))
	assert_true(Pothole.power(big) > Pothole.power(small))


func test_chuva_vira_lama_so_na_terra() -> void:
	var track := _straight()
	RoadSurface.install(track, [["dirt", 1, 500], ["wood", 1, 20]])
	RoadSurface.soak(track, 1)
	var kinds := {}
	for seg in track.segments:
		kinds[seg.get("surface", "")] = true
	assert_eq(kinds, {"": true, "wet_dirt": true, "wood": true})
	var bogs := track.hazards.size()
	assert_true(bogs >= 2, "%d atoleiros" % bogs)
	RoadSurface.soak(track, 1)
	assert_eq(track.hazards.size(), bogs, "recomeçar não repete")
	assert_true(RoadSurface.KINDS.wet_dirt.speed < RoadSurface.KINDS.dirt.speed)


func test_atoleiro_prende_e_balancar_o_volante_solta_antes() -> void:
	var times := []
	for steer: float in [0.0, 1.0]:
		var track := _straight()
		RoadHazard.add(track, RoadSurface.BOG, 20, 0.25)
		var race := _race(track)
		var car := race.racers[0].car
		car.stick_chance = 1.0
		_drive(race, 0.4)
		assert_true(car.stuck > 0.0, "atolou")
		var time := 0.0
		while car.stuck > 0.0 and time < 5.0:
			_drive(race, 0.2, steer)
			time += 0.2
		times.append(time)
		_drive(race, 3.0)
		assert_true(car.speed > CarPhysics.MAX_SPEED * 0.4, "saiu andando")
	assert_true(times[1] < times[0], str(times))
	assert_true(times[0] < 2.0, str(times))


func test_atoleiro_nem_sempre_prende() -> void:
	var track := _straight()
	RoadHazard.add(track, RoadSurface.BOG, 20, 0.25)
	var race := _race(track)
	race.racers[0].car.stick_chance = 0.0
	_drive(race, 0.6)
	assert_eq(race.racers[0].car.stuck, 0.0)


func _flood_track() -> Track:
	return TrackGenerator.generate({"seed": 3, "length": 1500, "streets": [2, 300]}, {})


## Uma volta de 40 s numa corrida de [param laps] voltas, com a chuva constante.
func _flood_lap(track: Track, laps: int, intensity: float, amount := 1.0) -> void:
	for i in 60 * 40:
		RoadFlood.step(track, intensity, amount, 1.0 / (60 * 40 * laps), DT)


func test_alagamento_sobe_com_chuva_forte_e_poupa_o_meio() -> void:
	var track := _flood_track()
	RoadFlood.install(track, 0.5)
	_flood_lap(track, 3, 0.5)
	assert_eq(track.flood, 0.0, "chuva fraca não alaga")
	for i in 3:
		_flood_lap(track, 3, 1.0)
	assert_near(track.flood, 1.0)
	var flooded := track.segments.filter(func(seg): return seg.get("flood", 0.0) >= 1.0)
	assert_true(flooded.size() > 60)
	for seg: Dictionary in flooded:
		assert_true(seg.has("street"))
	assert_true(RoadFlood.depth_at(track, flooded[0], 0.8) > 0.8)
	assert_true(RoadFlood.depth_at(track, flooded[0], 0.0) < 0.05)


func test_alagamento_piora_a_cada_volta() -> void:
	for laps: int in [2, 6]:
		var track := _flood_track()
		RoadFlood.install(track, 1.0)
		var last := [0.0, 0, 0.0]
		for lap in laps:
			_flood_lap(track, laps, 1.0)
			var wet := track.segments.filter(func(seg): return RoadFlood.reach(track, seg) > 0.0)
			var low: Array = track.segments.filter(func(seg): return seg.get("flood", 0.0) >= 1.0)
			var now := [track.flood, wet.size(), RoadFlood.depth_at(track, low[0], 0.6)]
			for i in 3:
				assert_true(now[i] > last[i], "volta %d de %d: %s, %s" % [lap + 1, laps, last, now])
			last = now
		assert_near(track.flood, 1.0)


func test_alagamento_so_baixa_quando_para_de_chover() -> void:
	var track := _flood_track()
	RoadFlood.install(track, 1.0)
	_flood_lap(track, 3, 1.0)
	var level := track.flood
	_flood_lap(track, 3, 0.3)
	assert_eq(track.flood, level, "chuva mais fraca segura a água")
	for i in 60 * 5:
		RoadFlood.step(track, 0.0, 0.0, 0.0, DT)
	assert_true(track.flood < level and track.flood > 0.0, "baixa aos poucos")
	_flood_lap(track, 3, 0.0, 0.0)
	assert_eq(track.flood, 0.0, "secou")


func test_bueiros_transbordam_mais_sem_tampa() -> void:
	assert_eq(DrainSpill.power(0.0, true), 0.0, "sem água na rua, nada")
	assert_eq(DrainSpill.power(0.3, false), 0.0, "o tampado aguenta no começo")
	assert_true(DrainSpill.power(0.1, true) > 0.0)
	for level: float in [0.5, 0.75, 1.0]:
		assert_true(DrainSpill.power(level, true) > 2.0 * DrainSpill.power(level, false))
	assert_true(DrainSpill.power(0.6, false) < DrainSpill.power(0.9, false))


func test_agua_do_bueiro_se_espalha_em_volta_dele() -> void:
	var track := _flood_track()
	var street := track.segments.filter(func(seg): return seg.has("street"))
	var at: int = street[40].index
	RoadHazard.add(track, RoadHazard.MANHOLE, at, 0.25)
	RoadFlood.install(track, 0.0)
	var seg := track.segments[at]
	assert_eq(RoadFlood.depth_at(track, seg, 0.25), 0.0, "sem alagamento")
	track.flood = 0.3
	var early := DrainSpill.depth_at(track, seg, 0.25)
	track.flood = 1.0
	assert_true(early > 0.0 and DrainSpill.depth_at(track, seg, 0.25) > early)
	assert_true(DrainSpill.depth_at(track, seg, 0.25) > DrainSpill.depth_at(track, seg, 0.0))
	assert_eq(DrainSpill.depth_at(track, track.segments[at + 20], 0.25), 0.0)
	var count: int = seg.spills.size()
	RoadFlood.install(track, 0.0)
	assert_eq(seg.spills.size(), count, "recomeçar a corrida não repete os bueiros")


func test_algumas_bocas_de_lobo_estao_sem_tampa() -> void:
	var track := _flood_track()
	RoadFlood.install(track, 0.0)
	var open := {}
	for seg in track.segments:
		for spill: Dictionary in seg.get("spills", []):
			open[spill.index * signf(spill.x)] = spill.open
	assert_true(true in open.values() and false in open.values(), str(open))


func test_agua_funda_segura_o_carro() -> void:
	var speeds := []
	for x: float in [0.0, 0.8]:
		var track := _straight()
		track.flood = 1.0
		for seg in track.segments:
			seg["flood"] = 1.0
		var race := _race(track, x)
		_drive(race, 0.8)
		speeds.append(race.racers[0].car.speed_percent())
	assert_true(speeds[0] > 0.9 and speeds[1] < 0.8, str(speeds))


func test_monte_de_areia_se_desfaz_e_freia_o_carro() -> void:
	var track := _straight()
	track.add_scenery(30, SandDune.TYPE, 1.8)
	var dune: Dictionary = track.segments[30].scenery[0]
	var race := _race(track, 1.8)
	race.racers[0].car.speed = CarPhysics.MAX_SPEED * 0.5
	assert_eq(SandDune.pose(dune), "")
	_drive(race, 1.0)
	var car := race.racers[0].car
	assert_eq(car.jolt_kind, SandDune.TYPE)
	assert_true(not car.is_tumbling() and car.damage == 0.0)
	var speed := car.speed
	assert_true(speed < CarPhysics.MAX_SPEED * 0.45, "perdeu velocidade")
	assert_eq(SandDune.pose(dune).begins_with("dune_break"), true)
	_drive(race, 0.5)
	assert_eq(SandDune.pose(dune), "dune_break3", "ficou baixo")
	assert_true(race.racers[0].car.speed > speed, "seguiu em frente")
	SandDune.reset(track)
	assert_eq(SandDune.pose(dune), "")


func test_calcamento_tem_os_dois_desenhos_de_bloco() -> void:
	var champ := Championship.load_file()
	var seen := {}
	for region in champ.region_count():
		for i in champ.races_per_region():
			for entry: Array in champ.race(region, i).get("surfaces", []):
				if entry[0] == "cobble":
					var track := champ.build_track(region, i)
					for seg in track.segments:
						if seg.get("surface", "") == "cobble":
							seen[seg.octagon] = seen.get(seg.octagon, 0) + 1
	assert_eq(seen.size(), 2, str(seen))


func test_calcamento_tem_pecas_faltando() -> void:
	var champ := Championship.load_file()
	for region in champ.region_count():
		for i in champ.races_per_region():
			var track := champ.build_track(region, i)
			var blocks := 0
			var gone := 0
			for seg in track.segments:
				var gaps: Array = seg.get("gaps", [])
				gone += gaps.size()
				if seg.get("surface", "") == "cobble":
					blocks += BlockGaps.COLUMNS
				else:
					assert_true(gaps.is_empty(), "só falta peça onde há blocos")
			if blocks > 0:
				var share := float(gone) / blocks
				assert_true(share > 0.003 and share < 0.04, "%s: %.3f" % [track.track_name, share])
