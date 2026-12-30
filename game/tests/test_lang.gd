extends TestCase
## Idiomas: tabela completa, coerente e com letras que as fontes têm.

const FOLDERS := ["ui", "race", "championship", "input", "car"]
## Textos iguais em todos os idiomas.
const SAME := [
	"AUTO",
	"BR",
	"CRT",
	"KM/H",
	"MAN",
	"OK",
	"x1000 RPM",
	"%d × %s km",
	"%s  %d pts",
	"%d pts",
	"SFX",
	PlayerName.LETTERS,
]


func after_each() -> void:
	Lang.code = Lang.DEFAULT


func test_every_text_in_code_has_translation() -> void:
	var literal := RegEx.create_from_string('"((?:[^"\\\\]|\\\\.)*)"')
	# Parece texto para o jogador: maiúsculas seguidas, acento ou frase.
	var wordy := RegEx.create_from_string("[A-ZÀ-Ý]{2}|[À-ÿ]|[a-zà-ÿ,.] +[a-zà-ÿ]")
	var code := RegEx.create_from_string("^[0-9A-Fa-f]{6}$|^[A-Z]+[a-z]+$|res://")
	for folder: String in FOLDERS:
		var dir := "res://scripts/%s" % folder
		for file in DirAccess.get_files_at(dir):
			if not file.ends_with(".gd"):
				continue
			for line in FileAccess.get_file_as_string("%s/%s" % [dir, file]).split("\n"):
				if _is_internal(line):
					continue
				for found in literal.search_all(line):
					var text := found.get_string(1)
					if text in SAME or not wordy.search(text) or code.search(text):
						continue
					if file == "input_setup.gd" and not line.contains("Lang.t("):
						continue  # Nomes dos botões e palavras que identificam o controle.
					assert_true(Lang.table().has(text), "%s: sem tradução: %s" % [file, text])


func _is_internal(line: String) -> bool:
	line = line.strip_edges()
	for start: String in ["#", "push_error(", "print("]:
		if line.begins_with(start):
			return true
	return (
		line.contains("Lang.NAMES") or line.contains("const NAMES := {") or line.contains(" FPS ")
	)


func test_every_name_in_data_has_translation() -> void:
	var texts: Array[String] = ["Noite clara", "Noite escura"]
	for id in Weather.ids():
		texts.append(String(Weather.get_weather(id).name))
	for id in DayTime.ids():
		texts.append(String(DayTime.get_period(id).name))
	for id in Paints.ids():
		texts.append(Paints.name_of(id))
	for id in Cars.ids():
		texts.append(String(Cars.get_car(id).description))
	for category: Dictionary in Upgrades.load_file().categories:
		texts.append(String(category.name))
	for style: Dictionary in Rivals.states().styles.values():
		texts.append(String(style.name))
	for strength: String in Rivals.states().strengths.values():
		texts.append(strength)
	for style: String in RivalTalk.lines():
		if style != "_comment":
			texts.append_array(
				RivalTalk.lines()[style]["pass"] + RivalTalk.lines()[style]["passed"]
			)
	for lines: Array in Challenge.data().lines.values():
		texts.append_array(lines)
	for region: Dictionary in Championship.load_file().regions:
		texts.append(PodiumLook.for_state(region.id).greeting)
	for text in texts:
		assert_true(Lang.table().has(text), "sem tradução: " + text)


## A saudação da festa (fonte grande) cabe na tela 4:3 em todos os idiomas.
func test_podium_greetings_fit_the_screen() -> void:
	for region: Dictionary in Championship.load_file().regions:
		for code: String in Lang.NAMES:
			Lang.code = code
			var text := Lang.t(PodiumLook.for_state(region.id).greeting)
			assert_true(UiKit.text_width(text, 16) + 20.0 <= Display.BASE.x - 4, text)
	after_each()


func test_translations_keep_values_and_fit_the_fonts() -> void:
	var value := RegEx.create_from_string("%[ds%]")
	var font := PixelFont.get_font()
	for key: String in Lang.table():
		var expected := value.search_all(key).map(
			func(m: RegExMatch) -> String: return m.get_string()
		)
		for code: String in ["en", "es"]:
			var text: String = Lang.table()[key].get(code, "")
			assert_true(not text.is_empty(), "%s sem %s" % [key, code])
			var got := value.search_all(text).map(
				func(m: RegExMatch) -> String: return m.get_string()
			)
			assert_eq(got, expected, key)
			for c in text:
				assert_true(font.has_char(c.unicode_at(0)), "fonte sem '%s': %s" % [c, text])
			# O desenho traduz de novo: o texto já traduzido não pode mudar.
			Lang.code = code
			assert_eq(Lang.t(text), text, "traduzido duas vezes")
	after_each()


func test_big_and_small_fonts_have_the_new_letters() -> void:
	for c in "Ññ¡¿":
		assert_true(PixelFont.get_display_font().has_char(c.unicode_at(0)), c)
	for key: String in ["MELHOR"]:
		for code: String in ["en", "es"]:
			for c: String in Lang.table()[key][code]:
				assert_true(PixelFont.get_small_font().has_char(c.unicode_at(0)), c)


func test_numbers_follow_the_language() -> void:
	assert_eq(Lang.ordinal(1), "1º")
	assert_eq(CarPicker.money(12000), "$12.000")
	assert_eq(Lang.decimal(4.3), "4,3")
	Lang.code = "en"
	var places := [1, 2, 3, 4, 11, 12, 13, 21].map(Lang.ordinal)
	assert_eq(places, ["1st", "2nd", "3rd", "4th", "11th", "12th", "13th", "21st"])
	assert_eq(CarPicker.money(12000), "$12,000")
	assert_eq(Lang.t("VOLTAR"), "BACK")
	assert_eq(Lang.t("Salvador"), "Salvador", "nome próprio não muda")
	after_each()


func test_settings_keep_the_language() -> void:
	var settings: Node = load("res://scripts/ui/settings.gd").new()
	settings.from_dict({"language": "es"})
	assert_eq(settings.to_dict().language, "es")
	settings.from_dict({"language": "xx"})
	assert_eq(settings.language, "es", "idioma desconhecido é ignorado")
	settings.free()
