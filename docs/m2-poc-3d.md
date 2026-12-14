# Eden Fight — M2 PoC: personagem 3D nos sistemas 2D (2.5D)

Data: 2026-12-14 · Branch: `eden/m2-poc-3d` (local, **não** enviada ao
GitHub) · Base: M1 (`eden/migracao-godot47`, smoke 28/28).

Pergunta que esta etapa responde: dá para ter personagem 3D com movimento,
ataques e pulos fluidos (animação esquelética) mantendo o gameplay no plano
2D — física, hitboxes, %/knockback, frame data em JSON e a máquina de 30
estados exatamente como na M1? **Sim.** O PoC abaixo prova isso com um
personagem placeholder (Knight do KayKit, CC0) rodando sobre os sistemas
intactos: o jab continua causando exatamente 2,5%, escudo/especial respondem
e os ataques terminam pelo mesmo fluxo `animation_finished` da M1.

## Arquitetura

A física e o frame data não foram tocados. O visual 3D é um espelho do
AnimationPlayer de gameplay:

```
Character (CharacterBody2D, escala 2x)          <- fisica/hitboxes M1, intacto
|-- AnimatedSprite2D (oculto no modo 3D)
|   |-- AnimationPlayer  <- FONTE DA VERDADE: tracks de hitbox + method tracks
|   `-- HitBoxes (colidem normalmente; visibilidade nao afeta fisica)
|-- InteractionAreas / Shield / timers          <- M1, intactos
`-- Visual3D (Node2D, novo)
    |-- Sprite2D  <- mostra a textura do SubViewport sobre o personagem
    `-- SubViewport3D (256x256, fundo transparente, mundo 3D proprio)
        `-- World3D
            |-- SideCamera (Camera3D ortografica lateral, size 2.5 m)
            |-- KeyLight + WorldEnvironment (ambiente claro)
            `-- ModelRoot (gira Y +-90 graus ao virar de lado)
                `-- SpinRoot (flip procedural: tumble/backflip/doublejump)
                    `-- Knight (GLB riggado, 23 ossos)
                        `-- AnimationPlayer3D (biblioteca kaykit_clips.tres)
```

Como a sincronização funciona (`Characters/Placeholder3D/Visual3D.gd`):

- `animation_started` do AnimationPlayer de gameplay troca o clip 3D
  mapeado (tabela abaixo). `State.gd` não mudou: `play_animation` /
  `play_attack_animation` continuam sendo o ponto único dos 30 estados.
- A velocidade do clip 3D é escalada para durar **exatamente** o mesmo tempo
  da animação de gameplay (`clip_len / gameplay_len * speed_scale`), então
  ataques 3D terminam junto com os de gameplay e o fluxo
  `animation_finished -> finish_attack_animation` não muda.
- Hitlag: os helpers `pause_animation`/`resume_animation` do `State.gd` e
  os `pause()` diretos do `Character.gd` (charge de smash, hurt step) são
  espelhados por polling a cada frame de física, com correção de drift
  (seek proporcional se dessincronizar > 0,06 s). Animação de gameplay
  pausada = clip 3D pausado no mesmo frame proporcional.
- Virar de lado gira o **modelo** (yaw +90° direita / −90° esquerda, com
  transição suave de ~0,1 s). As hitboxes continuam espelhando pelo
  `mirror_areas()` da M1. Detalhe importante: o espelhamento do Character
  precisa ser cancelado no sprite 3D (`flip_h`), senão a textura espelha e
  o modelo parece virado ao contrário — no Godot 4 o `apply_scale(-1,1)` se
  decompõe como rotação PI + scale (2,−2), então a detecção usa o
  determinante do transform global, não o sinal de `scale.x`. (Bug pego
  pelas capturas, corrigido e coberto pelo SmokeM2.)
- As tracks de posição/rotação/modulate que as animações de gameplay
  aplicam no AnimatedSprite2D (ex.: agachar, dair) são copiadas para o
  sprite 3D, preservando os deslocamentos autorados.
- Nome de animação sem mapeamento: cai no clip `Idle_A` com aviso único no
  log — nunca quebra.
- Flag de comparação: `@export var use_3d_visual = true` no
  `Character.gd`. Com `false`, nada do 3D é criado e o jogo volta aos
  sprites placeholder da M1 (testado no SmokeM2).

## Assets (KayKit CC0)

- Personagem: `Characters/Placeholder3D/Knight.glb` (KayKit Adventurers
  2.0 FREE, Kay Lousberg — CC0; licença em
  `Characters/Placeholder3D/LICENSE-KayKit-Adventurers.txt`).
- Clips: `Characters/Placeholder3D/kaykit_clips.tres` — AnimationLibrary com
  45 clips extraídos dos GLBs `Rig_Medium` do KayKit Character Animations
  1.1 (CC0; licença em `LICENSE-KayKit-Animations.txt`) pela ferramenta
  `tools/extract_kaykit_clips.gd`. Os GLBs-fonte não são versionados (ficam
  nos zips originais); a ferramenta documenta como regenerar a biblioteca.
  A extração zera o root-motion X/Z do osso `root` (animação in-place: quem
  desloca no plano é a física 2D) e marca os loops de locomoção.
- Os dois jogadores usam o mesmo Knight; a cor de cada jogador
  (`characterColor`) tinge o render 3D como tingia o sprite.

## Mapeamento: animação de gameplay -> clip 3D

| Gameplay | Clip KayKit | Gameplay | Clip KayKit |
|---|---|---|---|
| idle | Idle_A | nair | Melee_2H_Attack_Spin |
| walk | Walking_A | fair | Melee_1H_Attack_Slice_Diagonal |
| run | Running_A | bair | Melee_Unarmed_Attack_Kick |
| crouch | Crouching | dair | Melee_1H_Attack_Jump_Chop |
| turnaround_fast/slow | Walking_Backwards | upair | Melee_2H_Attack_Chop |
| jump | Jump_Start | neutralspecial | Ranged_Magic_Shoot |
| doublejump | Jump_Full_Short (+flip) | sidespecial | Melee_1H_Attack_Slice_Diagonal |
| backflip | Jump_Full_Short (+flip) | upspecial | Jump_Full_Long |
| freefall / helpless | Jump_Idle | downspecial | Ranged_Magic_Summon |
| landinglagnormal | Jump_Land | grab | Interact |
| jab1 / jab2 | Melee_Unarmed_Attack_Punch_A | grabjab | Melee_Unarmed_Attack_Punch_A |
| jab3 | Melee_Unarmed_Attack_Kick | fthrow/bthrow/uthrow/dthrow | Throw |
| ftilt | Melee_1H_Attack_Slice_Horizontal | throw_item_* | Throw |
| dtilt | Melee_Unarmed_Attack_Kick | shield | Melee_Blocking |
| uptilt | Melee_1H_Attack_Chop | shielddrop | Melee_Block |
| dash_attack | Melee_1H_Attack_Jump_Chop | shieldBreakStart | Hit_B |
| fsmash1/2 | Melee_2H_Attack_Slice | shieldBreakGroundLoop | Idle_B |
| fsmash3 | Melee_2H_Attack_Spin | shieldBreakAirLoop | Jump_Idle |
| dsmash1/2/3 | Melee_2H_Attack_Spinning | shieldBreakLanding | Jump_Land |
| upsmash1/2 | Melee_2H_Attack_Chop | spotdodge | Dodge_Backward |
| upsmash3 | Melee_1H_Attack_Jump_Chop | roll | Dodge_Forward |
| hurt / hurt_short | Hit_A | airdodge_neutral/directional | Dodge_Forward |
| hurtTransition | Hit_B | counter | Melee_Block_Attack |
| tumble | Jump_Idle (+flip procedural) | techground / techair | Jump_Land |
| ingrab | Hit_B | techroll | Dodge_Forward |
| rebound | Dodge_Backward | normal_getup / attack_getup | Lie_StandUp |
| edgeSnap | Interact | roll_getup | Dodge_Forward |
| gamestart | Spawn_Ground | jump_getup | Jump_Start |
| victory | Cheering | ledgeAttack_getup | Melee_1H_Attack_Slice_Horizontal |
| lose / loseloop | Death_A / Lie_Idle | cancel_charge | Idle_A |

A fonte da verdade do mapeamento é o dicionário `MAP` em
`Characters/Placeholder3D/Visual3D.gd`.

## Como os personagens do Breno substituem o placeholder

1. **Modelo**: GLB com esqueleto, origem nos pés (y=0), frente para +Z,
   altura ~1,8 m (a câmera ortográfica tem 2,5 m de altura; ajuste
   `CAMERA_SIZE`/`SPRITE_SCALE` em `Visual3D.gd` por personagem se a
   proporção mudar).
2. **Rig**: para reaproveitar os clips KayKit direto, use os mesmos nomes
   de ossos do Rig_Medium (`root, hips, spine, chest, head, upperarm.l/r,
   lowerarm.l/r, wrist.l/r, hand.l/r, handslot.l/r, upperleg.l/r,
   lowerleg.l/r, foot.l/r, toes.l/r`) com o esqueleto em
   `Rig_Medium/Skeleton3D`. Alternativas: retarget no import do Godot
   (BoneMap/SkeletonProfileHumanoid) ou clips próprios.
3. **Clips próprios** (o caminho definitivo): autorar no Blender clips
   in-place (sem deslocamento X/Z do root) e montar uma AnimationLibrary
   do personagem; trocar `CLIPS_LIB`/`MAP` em `Visual3D.gd` (ou, no
   próximo passo, uma biblioteca por personagem). A duração natural do
   clip não precisa bater com o frame data — o Visual3D escala a
   velocidade — mas o **momento do golpe** dentro do clip deve ficar
   proporcional à janela ativa da hitbox na animação de gameplay
   (ex.: no jab1 a hitbox ativa por volta de 20–35% da animação).
4. **Lista de clips**: a especificação continua sendo o checklist de 35
   ações de 2026-12-06 (`jogo-luta-plataforma/checklist-animacoes-personagem-1.md`).
   Correspondência checklist -> nomes de gameplay que o código já chama:
   1 idle · 2 walk · 3 run · 4 crouch · 5 jump · 6 doublejump ·
   7 freefall+landinglagnormal · 8 shield · 9 shieldBreakStart/GroundLoop/
   AirLoop/Landing · 10 roll · 11 spotdodge+airdodge_neutral ·
   12 jab1/jab2/jab3 · 13 ftilt · 14 uptilt · 15 dtilt · 16 dash_attack ·
   17 fsmash1–3 · 18 upsmash1–3 · 19 dsmash1–3 · 20 nair · 21 fair ·
   22 bair · 23 upair · 24 dair · 25 neutralspecial · 26 sidespecial ·
   27 upspecial · 28 downspecial · 29 grab+grabjab · 30 fthrow/bthrow ·
   31 uthrow/dthrow · 32 hurt/hurt_short/tumble · 33 edgeSnap+
   ledgeAttack_getup · 34 normal_getup/attack_getup/roll_getup/jump_getup ·
   35 gamestart/victory/lose. Extras que o código também usa:
   turnaround_fast/slow, backflip, helpless, ingrab, rebound, techground/
   techair/techroll, shielddrop, counter, throw_item_up/down/forward.

## Validação (rodada de verdade, Godot 4.7.2)

- **Import headless**: 0 ERROR, 0 SCRIPT ERROR, 0 SHADER ERROR.
- **SmokeM1** (`tests/SmokeM1.tscn`): **28/28 PASS**, exit 0 — os sistemas
  da M1 intactos com o visual 3D ligado (85 scripts, 41 cenas).
- **SmokeM2** (`tests/SmokeM2.tscn`): **51/51 PASS**, exit 0, 0 SCRIPT
  ERROR. Cobre: nós 3D nos dois personagens (SubViewport transparente,
  câmera ortográfica, Sprite2D com ViewportTexture, esqueleto de 23
  ossos), os 37 clips mapeados presentes na biblioteca, transições
  idle->run->jump->jab trocando o clip 3D, virar gira o modelo ~180° e o
  `flip_h` cancela o espelho do pai, jab causando **exatamente +2,5%**,
  pause/resume de hitlag espelhado, escudo (`Melee_Blocking`) e especial
  (`Ranged_Magic_Shoot`) respondendo, nome não mapeado caindo no fallback
  sem crash, textura do viewport 256×256, fluxo de seleção com Visual3D e
  flag `use_3d_visual=false` voltando ao sprite da M1.
- **Capturas** (`docs/m2-captures/`, xvfb + OpenGL, cena
  `tests/CaptureM2.tscn`): idle, idle virado para a esquerda, run, jump,
  jab acertando e shield — inspecionadas visualmente (modelo visível,
  perfil lateral, pés no chão, soco estendido no jab, flip correto).

### Bug pré-existente corrigido no caminho

O SmokeM2 expôs um bug da M1: ao fim da partida, `SceneSwitcher.gd`
chamava `loader.poll()` (API do Godot 3) sobre o inteiro retornado por
`load_threaded_request` no Godot 4 — erro a cada frame e a tela de
resultados nunca carregava. Corrigido para a API threaded do Godot 4
(`load_threaded_get_status`/`load_threaded_get`). O fluxo completo
seleção -> partida -> resultados continua precisando do teste do Breno no
editor.

## Pendências honestas (para o julgamento do Breno no editor)

- **Clips aproximados**: smash em 3 partes, throws, grab e counter usam
  clips genéricos de melee do KayKit (não há poses dedicadas de charge de
  smash nem de arremesso por direção); `edgeSnap` usa `Interact` (não há
  clip de pendurar na borda); escudo quebrado usa `Idle_B` (sem pose de
  tonto); `tumble` é `Jump_Idle` + flip procedural. Tudo isso é
  placeholder até os clips próprios do checklist de 35 ações.
- **Foot sliding**: o ciclo de walk/run é sincronizado com a duração da
  animação de gameplay, não com a velocidade no chão — o passo pode
  deslizar um pouco. Ajuste fino (speed por velocidade) é passo seguinte.
- **Alinhamento golpe x hitbox**: o momento do soco no clip é proporcional
  à animação de gameplay; se o punho estender antes/depois da janela da
  hitbox, dá para ajustar com offset por clip. Julgar no editor (roteiro).
- **Escala**: o Knight aparece com ~94 px de altura na tela (placeholder
  da M1 tinha 128 px); a cabeça passa um pouco do topo do collider.
  Ajustar `CAMERA_SIZE`/`SPRITE_SCALE` com os personagens definitivos.
- **Performance**: 2 SubViewports 256×256 com MSAA 2×. Medir FPS no editor
  e no moto g04s depois; se pesar, baixar para 192 px / MSAA desligado.
- Projéteis continuam sem spawn (pendência da M1, inalterada); presets de
  exportação Android continuam os do Godot 3.
- Os sprites placeholder da M1 continuam carregados (SpriteFrames) mesmo
  no modo 3D — custo trivial; remoção quando os personagens forem finais.

## Arquivos

- `Characters/Placeholder3D/Visual3D.gd` + `Visual3D.tscn` — componente 2.5D
- `Characters/Placeholder3D/Knight.glb` (+ `.import`, textura) — placeholder CC0
- `Characters/Placeholder3D/kaykit_clips.tres` — biblioteca com 45 clips
- `Characters/Placeholder3D/LICENSE-KayKit-*.txt` — licenças CC0
- `Characters/Character.gd` — flag `use_3d_visual` + `setup_visual3d()`
- `SceneSwitcher.gd` — correção da API threaded (Godot 4)
- `tools/extract_kaykit_clips.gd` — regenera a biblioteca a partir dos zips
- `tests/SmokeM2.tscn`/`smoke_m2.gd`, `tests/CaptureM2.tscn`/`capture_m2.gd`
- `docs/m2-captures/*.png` — capturas de inspeção
