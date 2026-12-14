extends TestCase
## Garante que os dados em JSON entram nos executáveis exportados.
## "all_resources" só leva recursos importados; .json precisa de include_filter.


func test_presets_incluem_json_de_dados() -> void:
	var cfg := ConfigFile.new()
	assert_eq(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg ausente")
	var count := 0
	for section in cfg.get_sections():
		if not section.ends_with(".options") and cfg.has_section_key(section, "include_filter"):
			count += 1
			var include: String = cfg.get_value(section, "include_filter")
			assert_true(include.contains("data/*.json"), "%s sem data/*.json" % section)
			assert_true(include.contains("data/tracks/*.json"), "%s sem data/tracks" % section)
	assert_eq(count, 4, "esperava 4 presets (Linux, Windows, Web, Android)")
