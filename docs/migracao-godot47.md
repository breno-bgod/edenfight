# Eden Fight — Migração Godot 3 → Godot 4.7 (etapa M1)

Data: 2026-12-13/14 · Branch: `eden/migracao-godot47` · Base: import do
L4igi/PlatformFighterGodot (commit `b58d733`), Godot 3 (`config_version=4`).
Rota escolhida pelo Breno em 2026-12-13 23:58 -03: migrar o projeto do
L4igi para Godot 4.7 e adaptar, preservando os sistemas.

Objetivo da M1: o jogo rodando em Godot 4.7 com os sistemas intactos
(máquina de estados, frame data em JSON, estágios/bordas, HUD, seleção de
personagem), ainda com sprites. A etapa M2 (personagens 3D, 2.5D) vem
depois; os pontos de acoplamento do visual estão mapeados no fim deste
documento.

## O que a conversão automática fez

Comando (Godot 4.7.2): `godot --headless --path . --convert-3to4`
(validação prévia com `--validate-conversion-3to4`: 99 de 185 arquivos
seriam convertidos). Commit `052ce0a` — 99 arquivos, +2.503/−2.446 linhas.

A conversão cuidou de: `KinematicBody2D→CharacterBody2D`,
`AnimatedSprite→AnimatedSprite2D`, `Sprite→Sprite2D`, `export/onready→
@export/@onready`, `yield→await`, `deg2rad→deg_to_rad`,
`Pool*Array→Packed*Array`, sinais `connect()`→Callable, `move_and_slide`
sem argumentos (usa `velocity` nativo), formato de cena e `project.godot`
para o padrão do Godot 4, `default_env.tres→Environment`, e a reimportação
dos assets (`.import` novos).

## Correções manuais (arquivo · problema · solução)

### Scripts — API do Godot 4

1. **Characters/Character.gd, Projectiles/Projectile.gd,
   CharacterSelect/UIControl.gd** — `var velocity` redeclarada colide com a
   propriedade nativa do `CharacterBody2D` no Godot 4 (erro de parse).
   Removida a declaração; o código já usa `velocity` nativo.
2. **Characters/Character.gd (`_ready`)** — o Godot 3 usava
   `move_and_slide_with_snap(..., Vector2.DOWN, ...)` (snap de 1 px). No
   Godot 4 o equivalente é `floor_snap_length`; definido explicitamente
   como `1.0` (mesmo valor).
3. **Todos os `set_collision_mask_value/bit`** — o conversor renomeou
   `set_collision_mask_bit` (Godot 3, índices 0–31) para
   `set_collision_mask_value` (Godot 4, camadas 1–32) **mantendo os
   números**, o que deslocava todas as camadas. Todos os índices foram
   corrigidos +1 (inclusive via `call_deferred`). Camadas do projeto:
   1=Character, 2=Platform, 3=CenterStage, 4=Background, 5=CollisionBody,
   6=Edge, 7=EdgeSnap, 8=Projectile, 9=Cursor, 10=UIComponent.
4. **Characters/Character.gd, Characters/HitBoxes.gd,
   Characters/HitBoxManager.gd** — `funcref()`→`Callable()`,
   `.call_funcv()`→`.callv()`.
5. **21 arquivos (CharacterSelect, GameplayUI, Results)** —
   `set_bbcode(x)`→`.text = x` (RichTextLabel do Godot 4).
6. **Characters/Character.gd, Projectiles/Projectile.gd** —
   `animationPlayer.set_process_callback(0)`→
   `animationPlayer.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS`
   (animações continuam sincronizadas com a física, como no Godot 3).
7. **Characters/Character.gd** — `characterSprite.frames.get_frame()`→
   `characterSprite.sprite_frames.get_frame_texture()`.
8. **HitBoxes.gd e outros (3 arquivos)** — `String(x)` não existe mais no
   Godot 4 → `str(x)`.
9. **Characters/CharacterStates/State.gd,
   Projectiles/ProjectileStates/ProjectileState.gd** —
   `animationPlayer.playback_speed` não existe no Godot 4 (é
   `speed_scale`). Corrigido nos scripts e nas cenas (`playback_speed =`
   → `speed_scale =`).
10. **Stages/World.gd** — `class_name CurrentStage` estava depois das
    variáveis; no Godot 4 `class_name` precisa vir logo após `extends`.
11. **Characters/Shield.gd** — função `setup()` morta (copiada de um
    estado) chamava `super.setup()` inexistente em `Node2D` (erro de
    parse no Godot 4). Removida (nunca era chamada).

### `_ready` da classe base (mudança de comportamento do Godot 4)

No Godot 3, o `_ready()` da classe base era chamado automaticamente junto
com o da subclasse. No Godot 4, **não**: a subclasse precisa chamar
`super()`. Sem isso, timers/fábricas da base nunca inicializavam.

- Adicionado `super()` no `_ready()` de: `Characters/Sandbag/Sandbag.gd`,
  projéteis (`Arrow`, `Bomb`, `ChargeShot`, `FireBall`) e dos 27 estados
  em `Characters/CharacterStates/` (o `_ready` de `State` cria o timer de
  invencibilidade).

### Tween (nó removido no Godot 4)

O Godot 4 não tem nó `Tween`. Equivalente mínimo com `create_tween()`:

- **Characters/Character.gd**: nova função
  `tween_global_position(target, duration) -> Tween`; o snap de borda usa
  `await tween_global_position(...).finished`. Nó `Tween` removido de
  `Characters/Character.tscn`.
- **EdgeGetUpState.gd** (4 usos) e **RespawnState.gd** migrados para a
  mesma função. O original usava interpolação linear — o padrão do
  `create_tween()` também é linear.

### Hitlag: pause/resume de animação

`animationPlayer.stop(false)` (Godot 3: pausa mantendo a posição) virou
`pause()`. Porém, no Godot 4, `play()` após `pause()` pode reiniciar a
animação do zero neste projeto (AnimationPlayer em callback de física),
o que re-disparava a hitbox e fazia o jab acertar em loop infinito
(+2,5% a cada 10 frames, medido em probe). Correção: helpers
`pause_animation()`/`resume_animation()` em `State.gd` e
`ProjectileState.gd` guardam nome+posição antes de pausar e retomam com
`play(nome)` + `seek(posição, true)` — mesmo comportamento do Godot 3.

### JSON (parser novo, formato de dados intacto)

O conversor gerou código quebrado (`File.new()`, `JSON.new()` sobre
Dictionary). Reescrito com a API do Godot 4, **sem mudar o formato dos
JSONs**:

- **Projectiles/Arrow|Bomb|ChargeShot|FireBall**: 
  `FileAccess.open(path, FileAccess.READ)` + `JSON.parse_string(...)`.
- **Characters/Character.gd**: nova `load_attack_data(path)` com a mesma
  API. Ninguém carregava o JSON de ataques do personagem após a remoção
  de Mario/Link; o Sandbag agora carrega `Characters/debugAttacks.json`
  (mesmo schema: `JAB1_neutral` com `damage_1`, `launchAngle_1` etc.).

### Peças que viviam nos personagens removidos (Mario/Link)

O import removeu Mario/Link, e com eles sumiram peças que a base esperava:

1. **StateFactory**: quem criava era o script de cada personagem.
   `Character._ready` agora cria `state_factory = StateFactory.new()`.
2. **Conexão `animation_finished`**: vivia nas cenas Mario.tscn/Link.tscn.
   `Character._ready` agora conecta
   `animationPlayer.animation_finished → _on_AnimationPlayer_animation_finished`
   (sem isso, ataques nunca terminavam).
3. **Especiais**: `change_to_special_state()` da base era stub retornando
   `null` (quebrava `change_state`). Base agora retorna
   `SPECIALGROUND`/`SPECIALAIR` conforme o chão; personagens podem
   sobrescrever. Adicionado stub `initialize_special_animation_steps()`
   (os estados de especial chamam; Mario/Link definiam).
4. **Animações faltantes**: os estados chamam `jab3`, `fsmash1..3`,
   `dsmash1..3`, `upsmash1..3` (combo de jab e smash em partes), que só
   existiam nas cenas removidas. Criados clones placeholder na biblioteca
   base (a partir de `jab2`/`fsmash`/`dsmash`/`upsmash`) para nenhum
   estado travar por animação inexistente.
5. **Sprites**: `Character.tscn` referenciava 458 texturas do Mario
   removidas. Gerados 66 sprites placeholder (48×64, um por animação,
   com o nome escrito) em `Characters/Sandbag/placeholders/` e o
   `SpriteFrames` foi reescrito preservando loop/speed e o número de
   frames exigido pelas tracks de `frame` das animações. Textura órfã
   com `load_path` para `.stex` do Godot 3 removida.
6. **Dark_Mario.tscn**: as tracks de hitbox apontavam para
   `HitBoxes/NeutralSpot/...`, `SweetSpot/...`, `SourSpot/...` (nomes da
   cena do Mario). Corrigidos para os nomes reais
   (`HitBoxNeutralArea`, `HitBoxSweetArea`, `HitBoxSourArea`) — sem isso
   nenhuma hitbox do Sandbag ativava.
7. **CharacterSelect**: criado `Characters/Sandbag/characterDataGetter.gd`
   com a interface que a tela espera (nome, ícone, cena, cores).
   `Globals.availableCharacters` passou de `{Mario, Link}` para
   `{Sandbag}` (os dois jogadores podem escolher o Sandbag com cores
   diferentes). Ícone do botão reapontado para `res://icon.png`
   (placeholder).
8. **Stages/World.gd**: fallback de spawn (quando a partida começa sem
   passar pela seleção) instancia o Sandbag para os dois jogadores.
   **Quirk pré-existente mantido**: o fallback entrega os controles P2 ao
   primeiro personagem e os P1 ao segundo (já era assim no original).
9. **Characters/Sandbag/Sandbag.gd**: corrigido `character.disableInputDI`
   → `disableInputDI` (identificador inexistente); os controles padrão P2
   do Sandbag-dummy agora só são aplicados se nenhum controle foi definido
   antes (o fluxo de seleção define antes do `add_child` e era
   sobrescrito).

### project.godot

Removidos os blocos `_global_script_classes`/`_global_script_class_icons`
(formato Godot 3; o Godot 4 usa `.godot/global_script_class_cache.cfg`).
Isso eliminou os erros repetidos de import `!global_classes.has(...)`.
`export_presets.cfg` ficou como estava (presets do Godot 3 não servem no
4; exportação Android/desktop é trabalho futuro, fora da M1).

## Decisões de equivalência

| Godot 3 | Godot 4.7 (M1) | Observação |
|---|---|---|
| `move_and_slide_with_snap(..., Vector2.DOWN)` | `floor_snap_length = 1.0` + `move_and_slide()` | mesmo snap de 1 px; sensação ao sair de bordas é item de teste do Breno |
| Nó `Tween` + `interpolate_property` | `create_tween().tween_property` | linear, como o original |
| `stop(false)` + `play()` (hitlag) | `pause()` + `play(nome)` + `seek(pos, true)` | retoma do mesmo frame, sem re-disparar hitbox |
| `set_collision_mask_bit(n)` (0-based) | `set_collision_mask_value(n+1)` | camadas idênticas às do original |
| `File`/`JSON.parse` | `FileAccess`/`JSON.parse_string` | formato dos JSONs **não mudou** |
| `_ready` da base automático | `super()` explícito | mesmo efeito |
| Sprites do Mario (removidos) | placeholders gerados por animação | visual temporário até a M2 |
| `playback_speed` | `speed_scale` | mesmo multiplicador |

Comportamentos preservados sem alteração: constantes de física (peso,
gravidade, velocidades, frame data), máquina de 30 estados, schema dos
JSONs de ataque, plataformas atravessáveis, bordas (EdgeSnap), HUD de
%/stocks/tempo, fluxo seleção → partida → resultados.

## Validação (rodada de verdade, Godot 4.7.2 headless)

- **Import headless**: 0 ERROR, 0 SCRIPT ERROR, 0 SHADER ERROR.
- **Smoke test** (`tests/SmokeM1.tscn`, roda com
  `godot --headless --path . res://tests/SmokeM1.tscn`): **28/28 PASS**,
  exit 0, 0 SCRIPT ERROR, 0 ERROR/WARNING no log. Cobre:
  - parse de todos os 82 scripts e load de todas as 40 cenas;
  - CharacterSelect instancia, cria o botão do Sandbag, getter retorna
    nome/ícone/cena válidos;
  - Stage1 spawna 2 personagens; `attackData` carrega do JSON
    (`JAB1_neutral.damage_1 == 2.5`, `launchAngle_1 == 350`);
  - game start conclui; personagem anda (dx=230 px), pula (sobe 85 px,
    entra em AIR), pousa em GROUND;
  - jab entra em ATTACKGROUND e volta a GROUND; jab acertando o oponente:
    % 0 → 2,5 (valor exato do JSON) e oponente em HITSTUNAIR;
  - escudo (SHIELD) e especial (SPECIALGROUND → GROUND);
  - fluxo de seleção: `Globals.setup_characters` instancia o Sandbag com
    controles P1 e frame data carregado.
- **Cena principal** (CharacterSelect) e **Stage1 direto**: rodaram 900
  frames headless com exit 0 e 0 SCRIPT ERROR.

### O que NÃO foi possível validar headless (teste do Breno no editor)

- Sensação de controle: aceleração, turnaround, snap ao sair de bordas,
  drop-through (baixo + pulo em plataforma atravessável), grab de borda
  (EdgeSnap), tech/roll/airdodge, DI no hitstun.
- Câmera multi-target com 2 jogadores se afastando; HUD em tela cheia.
- Fluxo completo da tela de seleção com cursores (mover, selecionar,
  trocar cor, Start) e tela de resultados ao fim da partida.
- Projéteis em partida real (o Sandbag não spawna projétil; Arrow/Bomb/
  FireBall/ChargeShot carregam e têm os estados, mas o spawn dependia
  dos especiais do Mario/Link — entra com os personagens da M2).
- Performance/FPS no editor e no celular (moto g04s) — exportação
  Android ainda não configurada.

## Teste do Breno no editor (Godot 4.7)

1. Abrir a pasta do projeto no Godot 4.7 e deixar importar.
2. Rodar o jogo (F5) — abre na tela de seleção. Mover o cursor com as
   setas (P1) ou WASD (P2), selecionar o Sandbag com o botão de ataque
   (M = P1, L = P2) e iniciar com Start (Start1 = botão 6 do controle;
   no teclado, Start2 = `.`).
   - Atalho: abrir `Stages/Stage1.tscn` e rodar a cena (F6) — entra
     direto na luta com 2 Sandbags (lembrando o quirk: o da esquerda
     responde ao WASD, o da direita às setas).
3. Controles (teclado):

   | Ação | P1 | P2 |
   |---|---|---|
   | Mover | Setas | A/D (W/S = cima/baixo) |
   | Pular | Seta cima | Espaço |
   | Ataque | M | L |
   | Especial | — (só controle) | - |
   | Escudo | — (só controle) | P |
   | Grab | — (só controle) | O |

   P1 sem escudo/especial/grab no teclado é o mapeamento original do
   projeto (esses botões só existem no controle). Para testar o moveset
   completo no teclado, use o P2 (WASD). Dá para remapear em
   Project → Project Settings → Input Map, se quiser.
4. O que observar: andar/correr e turnaround; pulo curto e alto; cair
   pela plataforma atravessável (baixo + pulo); segurar na borda e subir;
   jab acertando (a % do HUD sobe 2,5 por jab); escudo segurando e
   quebrando; especial neutro; knockback aumentando com a %; morte nas
   blast zones e respawn; fim da partida e tela de resultados.
5. Os personagens são retângulos coloridos com o nome da animação escrita
   — é placeholder da M1, o visual 3D é a M2.

## Pendências para a M2 (visual 3D, 2.5D)

### Onde o visual sprite é acionado (pontos de troca)

- `Characters/CharacterStates/State.gd`:
  - `play_animation(nome)` e `play_attack_animation(nome)` → chamam
    `animationPlayer.play(nome)`; é o ponto único por onde todos os 30
    estados pedem animação.
  - `reset_animatedSprite()` — zera rotação/posição/modulate/flip do
    sprite a cada animação.
  - `pause_animation()`/`resume_animation()` — hitlag (guardam
    nome+posição; o equivalente 3D precisa do mesmo cuidado).
- `Characters/Character.gd`: `_on_AnimationPlayer_animation_finished`
  (fecha ataques via `Globals.attackAnimationList`/
  `specialAnimationList`), `finish_attack_animation`,
  `finish_special_animation`, `mirror_areas()` (espelha hitboxes ao
  virar — no 3D, o modelo gira e as hitboxes acompanham).
- `Characters/Character.tscn`: `AnimationPlayer` com tracks de valor
  sobre `AnimatedSprite2D:animation`/`:frame` e tracks de posição/
  escala/`disabled` das hitboxes (`HitBoxes/HitBox*/<Shape>`) + method
  tracks chamando o Character (`apply_special_animation_steps`,
  `set_current_hitbox`, `apply_throw_animation_step`, etc.). **Na M2, as
  tracks de hitbox e os method tracks continuam valendo** (são o frame
  data visual); só as tracks `.:animation`/`:frame` são substituídas
  pela animação esquelética (AnimationTree tocando o clip de mesmo nome).
- `Characters/Sandbag/Dark_Mario.tscn`: sobrescreve 20 animações do
  AnimationPlayer (timings próprios) — na M2, cada personagem terá sua
  cena com seu modelo 3D + biblioteca de clips, instanciando a base.
- `State.gd` também lê `animationPlayer.get_current_animation_length()`
  (buffer de input no fim da animação) — os clips 3D precisam manter as
  durações do frame data (ou o JSON vira a fonte das durações).

### Animações chamadas pelos estados (nomes reais do código)

Estados de personagem chamam: `idle`, `walk`, `run`, `crouch`,
`turnaround_fast`, `turnaround_slow`, `jump_getup` (via getup), `jab1`,
`jab2`, `jab3`, `ftilt`, `dtilt`, `uptilt`, `dash_attack`, `fsmash1..3`,
`dsmash1..3`, `upsmash1..3`, `nair`, `fair`, `bair`, `dair`, `upair`,
`neutralspecial`, `sidespecial`, `upspecial`, `downspecial`, `grab`,
`grabjab`, `fthrow`, `bthrow`, `uthrow`, `dthrow`, `shield`,
`shielddrop`, `spotdodge`, `roll`, `airdodge_neutral`, `counter`,
`hurt`, `hurt_short`, `tumble`, `helpless`, `freefall`, `ingrab`,
`rebound`, `techground`, `techair`, `techroll`, `normal_getup`,
`attack_getup`, `roll_getup`, `jump_getup`, `landinglagnormal`,
`gamestart`, `throw_item_up/down/forward`, `cancel_charge`.

Biblioteca atual do AnimationPlayer (base + Dark_Mario): 82 animações
(inclui também `backflip`, `doublejump`, `edgeSnap`, `lose`, `loseloop`,
`victory`, `shieldBreak*`, `ledgeAttack_getup`, `hurtTransition` etc.).
Projéteis usam `idle`, `charge`, `hold`, `shoot`, `shoot_no_hitbox`,
`impact`, `destroy` (biblioteca própria em `Projectiles/Projectile.tscn`).

A lista de 35 ações do checklist de 2026-12-06
(`jogo-luta-plataforma/checklist-animacoes-personagem-1.md`) continua
sendo a especificação dos clips 3D da M2; os nomes acima são os que o
código já espera — a M2 deve mapear checklist → estes nomes.

### Outras pendências registradas

- `export_presets.cfg` do Godot 3 (exportação precisa de presets novos).
- Ícone do Sandbag na seleção é `icon.png` (placeholder).
- Projéteis sem spawn (dependem dos especiais dos personagens da M2).
- Quirk do fallback do `World.gd` (controles P1/P2 trocados) — mantido
  da base; corrigir é decisão de design, não de migração.
- Cenas ainda em `format=2` (o conversor manteve; o Godot 4.7 carrega e
  instancia normalmente — validado pelo smoke test). Re-salvar pelo
  editor converte para `format=3` quando for conveniente.
