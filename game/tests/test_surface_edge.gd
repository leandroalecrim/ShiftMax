extends TestCase
## Emendas irregulares entre os pisos da pista.


func _track(surfaces: Array, file_seed := 7) -> Track:
	var race := {"name": "Teste", "seed": file_seed, "length": 1200, "surfaces": surfaces}
	return TrackGenerator.generate(race, {})


func _seams(track: Track) -> Array[int]:
	var out: Array[int] = []
	for k in range(1, track.segments.size()):
		if track.segments[k].get("surface", "") != track.segments[k - 1].get("surface", ""):
			out.append(k)
	return out


## Parte da largura coberta pelo piso de cima.
func _share(seg: Dictionary) -> float:
	var sum := 0.0
	for part: Vector2 in seg.edge.cover:
		sum += (part.y - part.x) / 2.0
	return sum


func test_the_seam_is_never_a_straight_line() -> void:
	for id: String in ["dirt", "red_dirt", "sand", "cobble"]:
		var track := _track([[id, 2, 220]])
		var seams := _seams(track)
		assert_eq(seams.size(), 4, id)
		for i in seams.size():
			var mixed := 0
			for k in range(seams[i] - SurfaceEdge.REACH, seams[i] + SurfaceEdge.REACH):
				var seg := track.segments[k]
				assert_true(seg.has("edge"), "%s %d" % [id, k])
				mixed += int(_share(seg) > 0.02 and _share(seg) < 0.98)
			assert_true(mixed >= 6, "%s: só %d segmentos misturados" % [id, mixed])
			# Longe da emenda cada lado é só do seu piso.
			var out := _share(track.segments[seams[i] - SurfaceEdge.REACH])
			var inside := _share(track.segments[seams[i] + SurfaceEdge.REACH - 1])
			if i % 2 == 1:
				var held := out
				out = inside
				inside = held
			assert_true(out < 0.15 and inside > 0.85, "%s: %.2f e %.2f" % [id, out, inside])


func test_shapes_stay_inside_the_segment() -> void:
	for id: String in ["dirt", "cobble"]:
		for seg in _track([[id, 2, 220]]).segments:
			for shape: Array in seg.get("edge", {}).get("shapes", []):
				for point: Vector2 in shape.slice(0, 4):
					assert_true(absf(point.x) <= 1.001 and point.y >= 0.0 and point.y <= 1.0)


func test_the_grip_still_changes_at_the_same_place() -> void:
	var track := _track([["dirt", 1, 300]])
	var plan := RoadSurface.stretches(["dirt", 1, 300], track.segments.size())
	assert_eq(_seams(track), [plan[0].x, plan[0].y] as Array[int])


func test_wooden_bridges_keep_a_straight_end() -> void:
	var track := _track([["dirt"], ["wood", 3, 16]])
	for seg in track.segments:
		assert_true(not seg.has("edge"), "segmento %d" % seg.index)


## A tinta, os remendos e as rachaduras não passam por cima da terra.
func test_nothing_is_painted_over_the_dirt() -> void:
	for seg in _track([["dirt", 2, 220]]).segments:
		if not seg.has("edge"):
			continue
		assert_true(not seg.has("patches") and not seg.has("cracks") and not seg.has("gap_spots"))
		for free in RoadPatches.uncovered(seg, -1.0, 1.0):
			for part: Vector2 in seg.edge.cover:
				assert_true(free.y <= part.x + 0.001 or free.x >= part.y - 0.001)


## Com a chuva a terra vira lama, também nas manchas.
func test_the_stains_turn_to_mud_with_the_road() -> void:
	var track := _track([["dirt", 1, 300]])
	RoadSurface.soak(track, 3)
	var seg := track.segments[_seams(track)[0] - 2]
	assert_eq(track.segments[seg.edge.over].surface, "wet_dirt")
	assert_true(not track.segments[seg.edge.base].has("surface"))
