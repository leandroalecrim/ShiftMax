extends TestCase
## Nuvens do céu nublado e a formação delas na mudança de clima.


## Parte do céu coberta pelas nuvens.
func _filled(cover: float, detail := 1) -> float:
	var sky := SkyClouds.new()
	sky.sow(5)
	sky._bake(80 * detail, cover, SkyClouds.tones_for(RoadRenderer.DEFAULT_PALETTE), detail)
	var hits := 0
	var total := 0
	for tile in sky._tiles:
		var img := tile.get_image()
		for y in range(0, img.get_height(), 2 * detail):
			for x in range(0, img.get_width(), 4 * detail):
				total += 1
				hits += int(img.get_pixel(x, y).a > 0.5)
	return float(hits) / total


func test_clouds_grow_little_by_little() -> void:
	var last := -1.0
	for cover: float in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]:
		var now := _filled(cover)
		assert_true(now > last, "%.1f: %.3f depois de %.3f" % [cover, now, last])
		last = now
	assert_near(_filled(0.0), 0.0)
	assert_true(last > 0.1, "céu coberto: %.2f" % last)
	assert_near(_filled(1.0, 2), last, 0.03, "igual na definição alta")


func test_only_overcast_weathers_have_clouds() -> void:
	for id in Weather.ids():
		var main: String = Weather.parts(id)[0]
		var cover := float(Weather.get_weather(id).get("clouds", 0.0))
		assert_eq(cover > 0.0, main in ["cloudy", "rain", "storm", "snow"], id)


func test_the_sky_change_forms_and_clears_the_clouds() -> void:
	var road := RoadRenderer.new()
	var day := {"from": "day", "to": "day"}
	road.set_look({}, Weather.get_weather("clear"), day, Weather.get_weather("cloudy"))
	assert_near(road.clouds, 0.0)
	road.set_time_blend(0.5)
	assert_true(road.clouds > 0.2 and road.clouds < 0.7)
	road.set_look({}, Weather.get_weather("rain"), day, Weather.get_weather("clear"))
	assert_near(road.clouds, 1.0)
	road.set_time_blend(1.0)
	assert_near(road.clouds, 0.0)
	road.free()
