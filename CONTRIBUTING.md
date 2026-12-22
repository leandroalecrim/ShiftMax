# Como contribuir

## Modelo de branches (GitFlow)

| Branch | Origem | Destino (merge) | Uso |
|---|---|---|---|
| `main` | — | — | Somente versões lançadas. Cada merge recebe tag `vX.Y.Z`. |
| `develop` | `main` | — | Integração contínua do próximo marco. Branch padrão do repositório. |
| `feature/<id>-<descricao>` | `develop` | `develop` | Nova funcionalidade. Ex.: `feature/E2-01-estrada-reta` |
| `release/vX.Y.Z` | `develop` | `main` e `develop` | Estabilização de um marco (só correções). |
| `hotfix/vX.Y.Z` | `main` | `main` e `develop` | Correção urgente numa versão lançada. |
| `docs/<descricao>` | `develop` | `develop` | Só documentação (opcional; pode ser `feature/`). |

### Regras
- Ninguém faz commit direto em `main` ou `develop`: tudo entra por Pull Request.
- PRs para `develop` usam *squash merge*; `release/*` e `hotfix/*` para `main` usam *merge commit* (preserva o histórico) e recebem tag.
- Apague a branch depois do merge.

## Commits (Conventional Commits)
```
<tipo>(escopo opcional): resumo no imperativo

feat(road): adiciona curvas por segmento
fix(car): corrige derrapagem com nitro em curva
docs: atualiza backlog do M2
```
Tipos: `feat`, `fix`, `docs`, `refactor`, `test`, `chore`, `perf`, `ci`, `art`, `audio`.

## Versionamento
SemVer. Cada marco gera uma versão menor (`v0.2.0`, `v0.3.0`...); `v1.0.0` é o lançamento (ver `docs/04-marcos.md`).

## Issues
- Use os templates (história ou bug).
- Rótulos: épico (`E1`…`E8`), marco (`M0`…`M6`), prioridade (`P0`/`P1`/`P2`), tipo (`feat`/`bug`/`docs`/`art`/`audio`).

## Originalidade
Leia `docs/05-referencia-e-originalidade.md` antes de contribuir com arte, áudio ou pistas.

## CI
Todo PR para `develop` ou `main` roda o workflow `.github/workflows/ci.yml`:
- **Lint GDScript:** `gdlint game/` e `gdformat --check game/` (instale com `pip install "gdtoolkit==4.*"`).
- **Godot headless:** importa o projeto e roda a abertura até o título e as outras cenas por alguns segundos; falha em qualquer erro de script (`tools/ci/godot-smoke.sh`).
- **Testes unitários:** todo método `test_*` em `game/tests/test_*.gd` (classes estendem `TestCase`). Rode com `godot --headless --path game -s res://tests/run_tests.gd`.

Rode localmente antes de abrir o PR: `gdformat game/ && gdlint game/`.

## Builds

- Os presets de exportação ficam em `game/export_presets.cfg` (Linux, Windows e Web, sem os testes).
- O workflow `.github/workflows/build.yml` exporta as três plataformas:
  - em PRs para `main` (confere que a exportação funciona);
  - em push na `main` e manualmente (artefatos no Actions);
  - ao **publicar um release** no GitHub, anexa os `.zip` ao release automaticamente.
- Para exportar localmente: instale os templates do Godot 4.6.3 e rode `godot --headless --path game --export-release "Linux"` (ou `Windows`, `Web`). A saída vai para `build/`, que é ignorada pelo git.
