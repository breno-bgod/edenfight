# Eden Fight — Manifesto de skills (expansão 2026-12-14)

Data: 2026-12-14 · Objetivo: cobrir as lacunas de conhecimento do
Eden Fight (platform fighter 2.5D em Godot 4.7) rumo à Steam, com
skills públicas de procedência e licença verificadas.

## Método e disciplina

- Fontes lidas pelo conector GitHub (`get_file_contents`,
  `list_commits`), com commit SHA fixado por fonte.
- Instalação **text-only**: `SKILL.md` (com cabeçalho de
  procedência) + referências Markdown + `LICENSE` da fonte.
  Nenhum script, hook, instalador ou binário de terceiros foi
  copiado ou executado. Scripts citados pelas skills estão
  inventariados abaixo como limitação: usamos o conhecimento,
  não o script, até uma intake separada e inspecionada.
- Destino: `~/workspace/custom-skills/<nome>/`.
- **Parada dura por rate limit:** após 8 instalações, o conector
  GitHub retornou HTTP 429. Pela regra de parada dura para 429,
  nenhuma nova requisição ao GitHub foi feita nesta rodada. As
  19 skills restantes estão identificadas e verificadas por
  catálogo/descrição, mas **não instaladas**; a lista exata de
  retomada está no fim deste manifesto. Uma cópia parcial de
  `godot-signals-groups` (só `SKILL.md`, sem referência) foi
  retirada de `custom-skills` para não deixar skill incompleta
  ativa.

## Fontes

| Fonte | Commit fixado | Licença | Uso nesta expansão |
|---|---|---|---|
| `gamedev-skills/awesome-gamedev-agent-skills` | `88cd631ecabee53d1a5d0bdb3e05bfab095249a8` | Apache-2.0 | Catálogo principal (Godot 4.7, disciplinas, gênero platformer, workflow Steam) |
| `EL4CTEO/godot-skills` | `04c87d200adaf9bf4cb98eb64b2e7062ea8f386f` (release 1.1.2, base Godot 4.7; o HEAD atual já mira 4.8 e foi evitado) | MIT | Addons/GodotSteam, export+CI, networking, AI, testes |
| `j4flmao/agent-skills` | `bee4cfce58544ee4cb602cd12a4be61ee8956886` | MIT | `multiplayer-netcode` (rollback/GGPO) |

Licenças conferidas no arquivo `LICENSE` de cada fonte antes da
instalação (Apache-2.0 no repo principal; MIT nos outros dois).

## Skills instaladas nesta rodada (8)

| Skill | Fonte · path | Licença | Arquivos Markdown instalados | Scripts citados, **não** copiados |
|---|---|---|---|---|
| `godot-2d-movement` | gamedev-skills · `skills/godot/godot-2d-movement` | Apache-2.0 | `SKILL.md`, `references/controller-recipes.md` | `assets/test_character_controller.gd`; cita `scripts/check_godot_project.py` da skill irmã |
| `godot-physics` | gamedev-skills · `skills/godot/godot-physics` | Apache-2.0 | `SKILL.md`, `references/bodies-and-queries.md` | cita `scripts/check_godot_project.py` da skill irmã |
| `godot-audio` | gamedev-skills · `skills/godot/godot-audio` | Apache-2.0 | `SKILL.md`, `references/buses-and-effects.md` | `assets/check_audio_buses.gd`; cita `scripts/check_godot_project.py` |
| `godot-export` | gamedev-skills · `skills/godot/godot-export` | Apache-2.0 | `SKILL.md`, `references/presets-and-cli.md` | nenhum |
| `godot-multiplayer` | gamedev-skills · `skills/godot/godot-multiplayer` | Apache-2.0 | `SKILL.md`, `references/replication-and-rpc.md` | nenhum |
| `godot-ui-control` | gamedev-skills · `skills/godot/godot-ui-control` | Apache-2.0 | `SKILL.md`, `references/layout-and-theming.md` | cita `scripts/check_godot_project.py` da skill irmã |
| `godot-testing-debug` | EL4CTEO · `skills/godot-testing-debug` | MIT | `SKILL.md`, `references/patterns.md` | `scripts/_godotx.py`, `scripts/test_run.py`; cita `scripts/gd_check.py`, `scripts/cs_build.py`, `scripts/run_godot.py` de skills irmãs |
| `multiplayer-netcode` | j4flmao · `skills/game/multiplayer-netcode` | MIT | `SKILL.md`, `references/merged-game-engine-multiplayer-netcode.md` | nenhum |

Tamanhos instalados (Markdown + LICENSE): godot-2d-movement
22.498 B; godot-physics 26.659 B; godot-audio 23.169 B;
godot-export 24.407 B; godot-multiplayer 29.399 B;
godot-ui-control 26.603 B; godot-testing-debug 11.965 B;
multiplayer-netcode 18.689 B.

### Skill existente completada

- `godot-animation` (pasta local `awesome-godot-animation`,
  Apache-2.0): o `SKILL.md` local já era idêntico ao upstream
  atual (SHA-256 conferido); faltava a referência. Instalados
  `references/animation-tree-and-tween.md` (5.122 B) e
  `LICENSE`. O asset `assets/test_animation_states.gd` citado
  pela skill **não** foi copiado (regra text-only).

## Mapa de lacunas (a–l)

| # | Necessidade | Antes | Agora | Falta / próximo uso |
|---|---|---|---|---|
| a | Física e controle 2D (CharacterBody2D, one-way, coyote, buffer) | Parcial (código do jogo + design de combate) | **Instaladas** `godot-2d-movement`, `godot-physics` | Instalar `physics-tuning` e `platformer` (feel: coyote/buffer/jump tuning) na retomada |
| b | Animação esquelética / AnimationTree / state machines de combate | Coberta (`godot-animation`, `gamestack-animation-systems`, export Blender) | Referência de AnimationTree completada | Usar já na base de personagens (clips próprios, retarget, foot sliding) |
| c | Câmera de luta (multi-alvo, zoom, shake, hitstop) | Parcial (câmera multi-alvo no jogo; `godot-3d-essentials` cobre Camera3D básico) | Sem instalação nova | Instalar `camera-systems` + `game-feel` na retomada |
| d | UI/menus (seleção, HUD, resultados, opções, remap) | Parcial (UI do template) | **Instalada** `godot-ui-control` | Instalar `game-ui-ux` (fluxo/UX) e `input-systems` (remap) |
| e | Áudio (SFX, música, mixagem) | Lacuna (zero áudio) | **Instalada** `godot-audio` (API/buses) | Instalar `audio-design` (mixagem, ducking, música adaptativa) |
| f | Input/gamepad | Parcial (teclado P1/P2; foco de gamepad citado em `godot-ui-control`) | Sem instalação nova | Instalar `input-systems` (buffering, remap, acessibilidade, gamepad) |
| g | Performance (desktop + moto g04s) | Coberta (`performance-optimization`, `godot-3d-essentials`) | Sem mudança | Medir FPS real no editor/celular do Breno; otimizar SubViewport se preciso |
| h | Exportação Godot 4.7 (Windows/Linux, presets, assinatura, ícones) | Lacuna (`export_presets.cfg` ainda Godot 3) | **Instalada** `godot-export` | Instalar `godot-export-ci` (assinatura/CI) na retomada; recriar presets 4.7 |
| i | Steam (Steamworks/GodotSteam, conquistas, loja, depots, Steam Direct) | Lacuna | Caminho documentado em `docs/steam-caminho.md` | Instalar `steam-publish` + `godot-addons` na retomada |
| j | Netcode rollback (futuro) | Lacuna | **Instaladas** `godot-multiplayer`, `multiplayer-netcode` | `godot-networking` (EL4CTEO) opcional na retomada; implementação exige simulação determinística (ver nota abaixo) |
| k | IA de oponente (CPU treino/arcade) | Parcial (design/balanceamento genérico) | Sem instalação nova | Instalar `game-ai`, `ai-behavior-trees-utility-ai`, `godot-navigation-ai` |
| l | Testes automatizados de gameplay | Coberta (`godot-gdscript-headless-testing` + smokes do projeto) | **Instalada** `godot-testing-debug` (GdUnit4, input simulation, debug) | Adotar testes de cena/input nas próximas etapas |

Lacunas adicionais da auditoria: persistência/opções →
`save-systems` (retomada); estágios/estruturas → `level-design`
+ `godot-tilemap` (retomada); linguagem/arquitetura →
`godot-gdscript` + `godot-signals-groups` (retomada).
Localização não tem skill dedicada nos catálogos verificados;
tratar com documentação oficial do Godot quando entrar.

### Nota honesta sobre netcode

As skills instaladas cobrem o **desenho** (autoridade, RPC,
replicação, predição, rollback/GGPO). O Eden Fight atual usa
física do Godot com floats e timers — rollback de verdade
exige simulação determinística (estado serializável, timestep
fixo, sem depender de física não determinística). Isso é uma
decisão arquitetural futura, não um addon que se pluga. Addons
candidatos para avaliação futura (não instalados, não são
skills): Snopek Rollback Netcode e netfox — avaliar com a
skill `godot-addons` quando ela for instalada.

## Avaliado e não instalado

| Item | Motivo |
|---|---|
| `bgrenat/godot-game-dev-studio` → `godot-genre-fighting` | Licença LGPL-3.0 (não é permissiva equivalente a Apache/MIT/CC0) e skill pesada em scripts (12 arquivos `.gd`). Não instalada; no máximo referência de leitura se o Breno aprovar intake separado |
| `ericrisco/rsc-harness` → `gamedev-multiplayer`, `gamedev-shipping` | MIT, mas duplicam `godot-multiplayer`/`multiplayer-netcode` e `godot-export`/`steam-publish` com foco menos específico em Godot 4.7. Não instaladas para evitar duplicação |
| `thedivergentai/game-dev-agentic-skills` | LGPL-3.0 e catálogo enorme (risco de ruído de contexto). Não perseguido |
| Scripts de todas as skills | Regra text-only: nenhum script de terceiros copiado/executado. Onde a skill depende de script (ex.: checkers `check_godot_project.py`, `test_run.py`), escrevemos equivalentes próprios ou pedimos intake separado |

## Retomada (19 skills verificadas, aguardando fim do rate limit)

Instalar sequencialmente (sem paralelismo) com os mesmos refs:

**gamedev-skills/awesome-gamedev-agent-skills @ `88cd631ecabee53d1a5d0bdb3e05bfab095249a8` (Apache-2.0)**

1. `skills/godot/godot-gdscript` — linguagem GDScript 4.7
2. `skills/godot/godot-signals-groups` — arquitetura por sinais/grupos (referência `references/signal-patterns.md` pendente)
3. `skills/godot/godot-tilemap` — TileMapLayer para estágios
4. `skills/disciplines/camera-systems` — câmera multi-alvo, framing, shake
5. `skills/disciplines/input-systems` — buffering, remap, gamepad, acessibilidade
6. `skills/disciplines/audio-design` — mixagem, ducking, música adaptativa
7. `skills/disciplines/game-ui-ux` — fluxo e UX de menus/HUD
8. `skills/disciplines/game-feel` — hitstop, feedback, juice
9. `skills/disciplines/physics-tuning` — timestep, CCD, jitter/tunnelling
10. `skills/disciplines/game-ai` — FSM, percepção, steering, pathfinding
11. `skills/disciplines/ai-behavior-trees-utility-ai` — behavior trees + utility AI (CPU)
12. `skills/disciplines/save-systems` — saves, versionamento, migração
13. `skills/disciplines/level-design` — pacing e fluxo de estágios
14. `skills/genres/platformer` — feel de plataforma (coyote, jump tuning)
15. `skills/workflows/steam-publish` — Steamworks/SteamPipe, loja, release

**EL4CTEO/godot-skills @ `04c87d200adaf9bf4cb98eb64b2e7062ea8f386f` (MIT, base 4.7)**

16. `skills/godot-addons` — vetting de addons (inclui GodotSteam, LimboAI, Beehave, Phantom Camera)
17. `skills/godot-export-ci` — assinatura, CI, plataformas
18. `skills/godot-networking` — multiplayer Godot 4.7 (ENet/WebRTC, autoridade, lobbies)
19. `skills/godot-navigation-ai` — NavigationServer, FSM/BT/utility no Godot, LimboAI/Beehave

## Uso imediato nas próximas etapas

- **Base de personagens:** `godot-animation` (+ referência nova),
  `gamestack-animation-systems`, `godot-2d-movement`,
  `godot-physics`, `godot-resources`, suíte Blender.
- **Estruturas/estágios:** `godot-physics`, `godot-3d-essentials`,
  `create-game-assets`; `level-design`/`godot-tilemap` após a
  retomada.
- **Menus/áudio/opções:** `godot-ui-control`, `godot-audio`;
  `game-ui-ux`, `input-systems`, `audio-design`,
  `save-systems` após a retomada.
- **Exportação/Steam:** `godot-export` agora; `steam-publish`,
  `godot-addons`, `godot-export-ci` após a retomada. Caminho
  completo em `docs/steam-caminho.md`.
- **CPU/online (futuro):** `godot-multiplayer` +
  `multiplayer-netcode` já instaladas; IA após a retomada.
