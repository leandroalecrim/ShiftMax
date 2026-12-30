# 06 - Arquitetura (proposta)

## Engine: Godot 4.6+
**Por quê:** gratuita e open source (MIT), leve, exporta para desktop e web, `SubViewport` resolve a tela dividida, input de múltiplos controles nativo, GDScript é rápido de aprender.

**Alternativas consideradas:**
- *TypeScript + Canvas/Phaser:* ótimo para web, mas 2P local e exports desktop exigem mais trabalho.
- *Unity:* mais pesado para um projeto 2D/pseudo-3D e com licenciamento mais complexo.

## Estrutura de pastas
```
/game                  projeto Godot (project.godot)
  /scenes              cenas (.tscn): race, menu, garage...
  /scripts             GDScript
    /road              renderizador pseudo-3D e segmentos
    /car               física, input, nitro, dano
    /ai                rivais
    /championship      estados, pontos, economia, save
  /data                pistas, carros, estados (JSON/Resources)
  /assets              arte e áudio ORIGINAIS
/docs                  documentação de design
/tools                 scripts auxiliares (ex.: editor de pista)
```

## Decisões iniciais
- Resolução interna 320×224 com escala inteira; filtro *nearest*. Na definição alta (`PixelDetail`), só a corrida é desenhada com 2 ou 3 pixels por pixel do jogo, numa SubViewport maior; HUD, menus e cenas continuam na resolução interna. Os fundos das cidades são desenhados em `BackdropCanvas` com medidas em pixels do jogo que aceitam fração: o mesmo código serve às duas definições, e os detalhes finos ficam em `if _detail > 1`.
- Simulação em `_physics_process` a 60 Hz; renderização da estrada desacoplada da física.
- Textos em português no código e nos dados, traduzidos na tela por `Lang` (veja `docs/08-idiomas.md`).
- Dados de jogo (pistas, carros, preços) em arquivos de dados, nunca hardcoded.
- Registro de decisões em `docs/adr/` (Architecture Decision Records) a partir do M1.

## Campeonato (M4)
- `Championship` lê `data/championship.json` (regras, temas, regiões e corridas) e monta a pista de cada corrida com `TrackGenerator`.
- `Upgrades` lê `data/upgrades.json` e aplica os níveis ao `CarPhysics`.
- `CareerState` guarda o progresso (região, corrida, dinheiro, dano, upgrades, pontos) e o checkpoint do início da região. Salva em `user://save_N.json`.
- Autoload `Session` liga as telas: a cena de corrida pergunta a ela se há carreira ativa; se houver, usa a pista, a paleta, os rivais e o carro do campeonato e devolve o resultado.
- Fluxo de telas: `main_menu` (título, menu, corrida rápida, carros, opções) → `championship` (slots, região, oficina) → `race` → `championship` (resultado, classificação, fim de região ou campeão).
