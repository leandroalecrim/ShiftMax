# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e versionamento [SemVer](https://semver.org/lang/pt-BR/).

## [0.2.0] - 2026-12-12 — M1 Estrada que anda

### Adicionado
- Estrada pseudo-3D com curvas, morros, céu em degradê e morros com paralaxe (#41).
- Formato JSON de pista (`docs/07-formato-de-pista.md`) e circuito de teste original (#41).
- Objetos de cenário provisórios: árvores, pinheiros, arbustos, balizas, placas, pedras e prédios (#41).
- Carro controlável por teclado e controle: aceleração, freio, força centrífuga, perda de velocidade na grama e colisão com o cenário (#42).
- Nitro com 3 cargas (+30% de velocidade máxima por 3 s) (#42).
- Câmbio de 5 marchas automático ou manual, com conta-giros no HUD (#43).
- HUD mínimo: velocidade, marcha, conta-giros, nitro e aviso de fora da pista (#42, #43).
- Executor de testes unitários na CI (24 testes) (#41).

## [0.1.0] - 2026-12-12 — M0 Fundação

### Adicionado
- Documentação inicial: visão, mecânicas, backlog, marcos, regras de originalidade e arquitetura (`docs/`).
- Fluxo GitFlow, Conventional Commits e templates de issue e PR (`CONTRIBUTING.md`, `.github/`).
- Projeto Godot 4.6 vazio em `game/` (320×224, escala inteira, renderizador Compatibility) (#37).
- CI no GitHub Actions: lint de GDScript e smoke test headless do Godot (#38).

[0.2.0]: https://github.com/tjsp-lalecrim/ShiftMax/releases/tag/v0.2.0
[0.1.0]: https://github.com/tjsp-lalecrim/ShiftMax/releases/tag/v0.1.0
