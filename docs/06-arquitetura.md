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
    /championship      países, pontos, economia, save
  /data                pistas, carros, países (JSON/Resources)
  /assets              arte e áudio ORIGINAIS
/docs                  documentação de design
/tools                 scripts auxiliares (ex.: editor de pista)
```

## Decisões iniciais
- Resolução interna 320×224 com escala inteira; filtro *nearest*.
- Simulação em `_physics_process` a 60 Hz; renderização da estrada desacoplada da física.
- Dados de jogo (pistas, carros, preços) em arquivos de dados, nunca hardcoded.
- Registro de decisões em `docs/adr/` (Architecture Decision Records) a partir do M1.
