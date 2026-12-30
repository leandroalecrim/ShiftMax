class_name Lang
extends RefCounted
## Idioma dos textos do jogo: português, inglês e espanhol.
##
## O português é o texto original, escrito no código e nos arquivos de dados, e
## é também a chave de `data/translations.json`. Os textos fixos são traduzidos
## na hora de desenhar ([UiKit] e [PixelFont]); os que levam valores passam por
## [method t] antes do `%`. Nomes próprios (estados, cidades, carros e
## pilotos) ficam como estão. Veja `docs/08-idiomas.md`.

const PATH := "res://data/translations.json"
const DEFAULT := "pt"
## Idiomas na ordem da opção, cada um com o próprio nome.
const NAMES := {"pt": "PORTUGUÊS", "en": "ENGLISH", "es": "ESPAÑOL"}

static var code := DEFAULT
static var _table := {}


## [param text] no idioma atual; sem tradução, volta igual.
static func t(text: String) -> String:
	if code == DEFAULT:
		return text
	var entry: Dictionary = table().get(text, {})
	return entry.get(code, text)


## Nome escrito pelo jogador, para desenhar sem traduzir: se for igual a um texto do
## jogo ("Sol"), leva um espaço no fim e deixa de ser uma chave da tabela.
static func proper(name: String) -> String:
	return name + " " if table().has(name) else name


## Traduções por texto em português: {"VOLTAR": {"en": "BACK", "es": "VOLVER"}}.
static func table() -> Dictionary:
	if _table.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if typeof(data) == TYPE_DICTIONARY:
			_table = data
		else:
			push_error("Traduções inválidas: %s" % PATH)
	return _table


## Idioma do aparelho para quem ainda não escolheu; inglês para os que o jogo
## não tem.
static func system_code() -> String:
	var system := OS.get_locale_language()
	return system if NAMES.has(system) else "en"


## Posição: 1º em português e espanhol, 1st em inglês.
static func ordinal(n: int) -> String:
	if code != "en":
		return "%dº" % n
	var teen := n % 100 in [11, 12, 13]
	return str(n) + ("th" if teen else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th"))


## Separador de milhar.
static func thousands() -> String:
	return "," if code == "en" else "."


## Número com uma casa decimal.
static func decimal(value: float) -> String:
	var text := "%.1f" % value
	return text if code == "en" else text.replace(".", ",")
