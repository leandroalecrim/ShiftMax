extends TestCase
## Pintura das faixas: alguns trechos gastos, tortos ou repintados.


func _track(seed_value := 7) -> Track:
	return TrackGenerator.generate({"seed": seed_value, "length": 1500}, {})


func test_so_algumas_faixas_sao_mal_pintadas() -> void:
	var track := _track()
	var counts := {}
	var total := 0
	for seg in track.segments:
		assert_eq(seg.paint.size(), track.lanes + 1, "um estado por linha")
		for state: int in seg.paint:
			counts[state] = counts.get(state, 0) + 1
			total += 1
	assert_eq(counts.size(), RoadPaint.STATES.size(), "todos os estados aparecem")
	var good := float(counts[RoadPaint.GOOD]) / total
	assert_true(good > 0.3 and good < 0.75, "%.2f bem pintadas" % good)


func test_mesma_semente_mesma_pintura() -> void:
	var a := _track()
	var b := _track()
	for k in a.segments.size():
		assert_eq(a.segments[k].paint, b.segments[k].paint)


func test_onde_ha_remendo_nao_ha_pintura() -> void:
	var seg := {"patches": [{"from": -0.5, "to": 0.0}, {"from": 0.3, "to": 0.4}]}
	assert_eq(RoadPatches.uncovered(seg, -0.4, -0.1).size(), 0, "linha toda coberta")
	assert_eq(RoadPatches.uncovered(seg, 0.6, 0.7), [Vector2(0.6, 0.7)], "linha livre")
	var parts := RoadPatches.uncovered(seg, -0.1, 0.5)
	assert_eq(parts.size(), 2, "sobra antes e depois do segundo remendo")
	for part in parts:
		assert_true(part.x > 0.0 and (part.y < 0.3 or part.x > 0.4), str(part))


func test_atalho_da_pintura_combina_com_os_remendos() -> void:
	for seg in _track().segments:
		for k in 40:
			var x := -1.0 + k * 0.05
			if not RoadPatches.covers(seg, x, x + 0.02):
				assert_eq(RoadPatches.uncovered(seg, x, x + 0.02), [Vector2(x, x + 0.02)])


func test_remendos_interrompem_as_faixas() -> void:
	var track := _track()
	var cut := 0
	for seg in track.segments:
		for line in track.lanes + 1:
			var x := -1.0 + 2.0 * line / track.lanes
			if RoadPatches.uncovered(seg, x - 0.01, x + 0.01).is_empty():
				cut += 1
	assert_true(cut > 50, "%d linhas interrompidas" % cut)
