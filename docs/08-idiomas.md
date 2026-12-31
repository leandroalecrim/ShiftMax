# 08 - Idiomas

O jogo está em português, inglês e espanhol. O português é o texto original: fica no código e nos arquivos de dados e serve de chave para as traduções em `game/data/translations.json`:

```json
"VOLTAR": {"en": "BACK", "es": "VOLVER"}
```

## Como um texto é traduzido
- **Texto fixo:** escreva em português e desenhe com `UiKit` ou `PixelFont`. A tradução acontece na hora de desenhar e de medir a largura.
- **Texto com valores:** traduza antes do `%`: `Lang.t("Corrida %d/%d") % [corrida, total]`. Os mesmos `%d` e `%s` precisam aparecer em todos os idiomas, na mesma ordem.
- **Números:** `Lang.ordinal` (1º ou 1st), `CarPicker.money` ($12.000 ou $12,000) e `Lang.decimal` (3,8 ou 3.8).
- **Nomes próprios** (estados, cidades, carros e pilotos) não são traduzidos.

## Texto novo
Acrescente a linha em `translations.json` com `en` e `es`. Os testes de `test_lang.gd` falham se um texto do código ou dos dados não tiver tradução, se faltar um valor ou se a fonte não tiver alguma letra. Confira a tela 4:3 (320x224), onde o espaço é menor.

O aviso de deitar o celular na versão web aparece antes de o jogo carregar, então os textos dele ficam na página: `TEXTS`, no `head_include` do preset Web (`game/export_presets.cfg`).

## Idioma novo
1. Acrescente o código e o nome em `Lang.NAMES`.
2. Acrescente a tradução em cada linha de `translations.json` e o código nas listas de `test_lang.gd`.
3. Desenhe as letras que faltarem em `tools/art/make_font.py`, `make_display_font.py` e `make_small_font.py`.

O idioma escolhido fica em `user://settings.json` (`language`). Sem escolha, vale o do aparelho, ou inglês se o jogo não o tiver.
