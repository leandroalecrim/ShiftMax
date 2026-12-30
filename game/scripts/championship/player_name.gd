class_name PlayerName
extends RefCounted
## Regras do nome informado pelo jogador (`CareerState.nickname`). Ele sai com
## iniciais maiúsculas, como o dos rivais. Vazio, o jogador continua sendo "VOCÊ".

const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZÇÑ-'ÁÂÃÉÊÍÓÔÕÚ0123456789"
const LONE := " -'"  ## Não começam o nome nem se repetem; depois deles vem maiúscula.
const MAX_LENGTH := 12
const MAX_WIDTH := 84.0  ## Cabe na plaquinha do pódio.


## Nome de [param pilot] para mostrar na tela: o do jogador é o que ele informou.
static func of(career: CareerState, pilot: String) -> String:
	if pilot != career.player_name or career.nickname.is_empty():
		return pilot
	return Lang.proper(career.nickname)


## [param text] com mais uma letra, ou igual se ela não serve ou não cabe.
static func append(text: String, letter: String) -> String:
	letter = letter.to_upper()
	if letter != " " and not letter in LETTERS:
		return text
	var fresh := text.is_empty() or text.right(1) in LONE
	if fresh and letter in LONE:
		return text
	var longer := text + (letter if fresh else letter.to_lower())
	var fits := UiKit.text_width(Lang.proper(longer), 8) <= MAX_WIDTH
	return longer if longer.length() <= MAX_LENGTH and fits else text


## Troca o nome do jogador, também no checkpoint, para não se desfazer se a
## campanha voltar atrás.
static func rename(career: CareerState, nick: String) -> void:
	career.nickname = nick
	if not career.checkpoint.is_empty():
		career.checkpoint["nickname"] = nick
