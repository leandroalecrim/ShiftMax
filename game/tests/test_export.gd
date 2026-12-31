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


## Sem isto o navegador espera a placa de vídeo a cada quadro (veja o comentário no
## próprio `head_include`). Reexportar pelo editor não pode apagar.
func test_web_nao_espera_a_placa_de_video() -> void:
	var cfg := ConfigFile.new()
	assert_eq(cfg.load("res://export_presets.cfg"), OK)
	for section in cfg.get_sections():
		if cfg.get_value(section, "platform", "") == "Web":
			var head: String = cfg.get_value(section + ".options", "html/head_include", "")
			assert_true(head.contains("gl.getParameter = function"), "head_include da Web")
			return
	assert_true(false, "sem preset Web")


## A página deita a tela do celular e avisa quando não consegue, nos três idiomas.
func test_web_deita_a_tela_do_celular() -> void:
	var cfg := ConfigFile.new()
	assert_eq(cfg.load("res://export_presets.cfg"), OK)
	for section in cfg.get_sections():
		if cfg.get_value(section, "platform", "") == "Web":
			var head: String = cfg.get_value(section + ".options", "html/head_include", "")
			assert_true(head.contains("orientation.lock('landscape')"), "trava da tela")
			assert_true(head.contains("window.smPhone"), "conversa com display.gd")
			for code in Lang.NAMES:
				assert_true(head.contains("%s: { tap: '" % code), "aviso em %s" % code)
			return
	assert_true(false, "sem preset Web")
