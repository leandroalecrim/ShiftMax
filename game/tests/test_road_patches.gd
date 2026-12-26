extends TestCase
## Remendos do asfalto: retângulos de outro tom espalhados pela pista.


func _patches(track: Track) -> Array:
	var found := []
	for seg in track.segments:
		for patch: Dictionary in seg.get("patches", []):
			if not found.has(patch):
				found.append(patch)
	return found


func _track(hazards := [], surfaces := []) -> Track:
	var race := {"seed": 7, "length": 1200, "hazards": hazards, "surfaces": surfaces}
	return TrackGenerator.generate(race, {})


func test_remendos_ficam_dentro_da_pista_e_variam_de_tom() -> void:
	var tones := {}
	var found := _patches(_track())
	assert_true(found.size() > 20, "%d remendos" % found.size())
	for patch: Dictionary in found:
		assert_true(patch.from < patch.to and patch.from >= -1.0 and patch.to <= 1.0)
		tones[patch.tone] = true
	assert_eq(tones.size(), RoadPatches.TONES.size())


func test_mesma_semente_mesmos_remendos() -> void:
	assert_eq(_patches(_track()), _patches(_track()))


func test_asfalto_com_buracos_tem_mais_remendos() -> void:
	var worse := _patches(_track([["pothole", 10]])).size()
	assert_true(worse > _patches(_track()).size())


func test_terra_nao_tem_remendo() -> void:
	assert_eq(_patches(_track([], [["dirt"]])).size(), 0)
