# Shift Max

Jogo de corrida arcade **original**, em pseudo-3D, com campeonato brasileiro por estados, tela dividida para 2 jogadores, prêmios em dinheiro, upgrades e nitro.

As mecânicas são inspiradas nos clássicos de corrida dos consoles 16-bit (referência principal: *Top Gear 2*, Mega Drive). **Nome, arte, música, sons, pistas e código são criados do zero.** Veja [docs/05-referencia-e-originalidade.md](docs/05-referencia-e-originalidade.md).

## Jogar

Os executáveis de **Windows**, **Linux** e **Web** ficam anexados a cada [release](https://github.com/tjsp-lalecrim/ShiftMax/releases). Baixe o `.zip` da sua plataforma, descompacte e rode `ShiftMax.exe` (Windows) ou `ShiftMax.x86_64` (Linux). A versão Web é uma pasta com `index.html`; sirva-a por um servidor HTTP (não abre direto do disco).

Para testar a versão em desenvolvimento (atualizada a cada merge), use o pré-lançamento [dev-latest](https://github.com/tjsp-lalecrim/ShiftMax/releases/tag/dev-latest): [Windows](https://github.com/tjsp-lalecrim/ShiftMax/releases/download/dev-latest/ShiftMax-dev-windows.zip) · [Linux](https://github.com/tjsp-lalecrim/ShiftMax/releases/download/dev-latest/ShiftMax-dev-linux.zip) · [Web](https://github.com/tjsp-lalecrim/ShiftMax/releases/download/dev-latest/ShiftMax-dev-web.zip) · [Android (APK)](https://github.com/tjsp-lalecrim/ShiftMax/releases/download/dev-latest/ShiftMax-dev-android.apk).

### Celular (Android)

Abra o link do APK no celular, baixe e toque no arquivo para instalar. Na primeira vez o Android pede para permitir a instalação de apps daquela fonte (o navegador ou o gerenciador de arquivos). Os botões de toque aparecem sozinhos: direcional (volante e marchas), ACEL, FREIO, NITRO e PAUSA. O botão/gesto "voltar" do Android pausa a corrida e volta nos menus. O jogo fica sempre com a tela deitada, mesmo com o aparelho em pé, e pode ser virado para qualquer um dos dois lados. Fica também sempre em tela cheia, com os botões do sistema escondidos: para sair, deslize a partir da borda e repita o gesto. O Android não deixa nenhum app bloquear esse gesto; para travar de vez, use "Fixar app" nas configurações de segurança do aparelho.

**No navegador do celular:** o primeiro toque põe o jogo em tela cheia e deita a tela, mesmo com o aparelho em pé. Onde o navegador não permite isso (iPhone), um aviso pede para girar o aparelho e deixa jogar em pé.

**iPhone:** não há instalação direta de arquivos no iOS. As opções são a versão Web (no Safari) ou, no futuro, a App Store/TestFlight, que exigem conta de desenvolvedor da Apple (US$ 99/ano) e um Mac para gerar o build.

## Documentação

| Documento | Conteúdo |
|---|---|
| [01 - Visão](docs/01-visao.md) | Conceito, público, pilares e escopo |
| [02 - Mecânicas](docs/02-mecanicas.md) | Regras de corrida, campeonato, economia, upgrades |
| [03 - Backlog](docs/03-backlog.md) | Épicos e histórias iniciais priorizadas |
| [04 - Marcos](docs/04-marcos.md) | Roadmap por marcos (M0 a M6) |
| [05 - Referência e originalidade](docs/05-referencia-e-originalidade.md) | O que pode e o que não pode vir da referência |
| [06 - Arquitetura](docs/06-arquitetura.md) | Engine, estrutura de pastas e decisões técnicas |
| [07 - Formato de pista](docs/07-formato-de-pista.md) | JSON de pistas: trechos, curvas, morros e cenário |
| [CONTRIBUTING](CONTRIBUTING.md) | GitFlow, commits, PRs e versionamento |

## Stack (proposta)

- **Engine:** Godot 4.6+ (GDScript) — gratuita, exporta para Windows/Linux/macOS/Web, suporte nativo a múltiplos viewports (tela dividida) e controles locais.
- **Renderização da estrada:** pseudo-3D por segmentos (projeção de faixas horizontais), desenhada em 2D.
- **Resolução interna:** 320×224 escalada (pixel art), estética 16-bit.

## Status

**v1.3.0**: campeonato brasileiro com 16 estados e 64 corridas, 11 pistas de desafio, 1 ou 2 jogadores, clima que muda durante a corrida, 4 carros, oficina e pintura, três idiomas (português, inglês e espanhol), controles configuráveis e versões para Windows, Linux, Web e Android.

![Shift Max v1.0.0](docs/img/m5-climas.png)
