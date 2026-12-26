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
