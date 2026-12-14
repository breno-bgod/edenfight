# Auditoria de jogabilidade — Eden Fight (2026-12-14)

Auditoria pedida pelo Breno em 2026-12-14 00:56 -03: analisar o
Super Smash Bros. como referência de gênero, encontrar os erros do
nosso projeto, corrigir e acrescentar o que faltar para ser
jogável — com identidade própria do Eden Fight (habilidades,
regras e formas de lutar nossas; nada de assets, nomes ou textos
do Smash — só a mecânica do gênero como referência).

Branch: `eden/auditoria-jogabilidade` (local, sem push).
Base: M1 (migração Godot 4.7) + M2 (visual 3D 2.5D).

Skills usadas de verdade nesta etapa:
`livingworld_verified_delivery` (import headless + smoke como
portão de entrega), `godot-3d-essentials` (câmera/luz do
SubViewport), `godot-nodes-scenes` (estrutura de cenas/estados),
`performance-optimization` (custo do visual 3D). As skills
`godot-shaders` e `create-game-assets` não foram necessárias
(fundo e HUD foram feitos com nós/polígonos, sem shader novo).

---

## 1. Referência do gênero (Super Smash Bros. Ultimate) × nosso projeto

Valores de referência do gênero (SmashWiki/Dragdown Wiki, só
fatos de mecânica): knockback
`KB = (((p/10 + p·d/20)·200/(w+100)·1.4 + 18)·kbg + bkb)`;
hitstun `0.4·KB − 1` (mín. 5f, tumble a 80 unidades); velocidade
de lançamento `KB·0.03` decaindo 0.051/frame no ar; hitlag
escala com o dano (teto 30f); ângulo Sakurai (KB<60 → 0°,
KB≥88 → 38–40°); jump squat 3f; escudo 50 HP, shieldstun
`floor(dmg·0.8·mult + 2)`; DI gira o lançamento até ~9,74°
perpendicular; tech window 20f; invencibilidade de borda
`(airtime·0.2 + 64) − (%·44/120)`; respawn com 120f de
invencibilidade ao sair da plataforma.

Estado do projeto **antes** da auditoria (evidência do probe
`tests/probe_audit.gd`, commit `1ff211f`):

| Sistema do gênero | Antes | Evidência |
|---|---|---|
| Walk/dash/run | PARCIAL | run só ativava saindo do idle após 5f sem input; em movimento ficava preso no walk (medido run=260) |
| Jump squat / short hop / full hop | TEM | short hop ≈85px, full hop ≈195px |
| Double jump | PARCIAL | 9 pulos aéreos possíveis (`availabelJumps=10`) |
| Fast fall | TEM | 26f→17f medido |
| Air drift / momentum aéreo | PARCIAL | clamp duro: momentum 1500 → 417 em 12f |
| Landing lag | PARCIAL | DAIR com 60f de lag (JSON), demais inconsistentes |
| Crouch | PARCIAL | existia, sem efeito no knockback |
| Jab/tilts/smashes | PARCIAL | jab acertava 12× (30.0 de dano, 118f de hitstun); JAB3 não existia no JSON |
| Aerials | TEM | frame data presente |
| Specials | PARCIAL | nenhum projétil spawnava (dependia de Mario/Link) |
| Shield (vida/stun/break) | PARCIAL | pushback fixo 400; quebra por segurar em 335f |
| Spot dodge/roll/air dodge | TEM | i-frames funcionais |
| Grab/throws | PARCIAL | grab conectava; sem mash-out; duração fixa |
| Hitstun | PARCIAL | fixo por golpe (JSON), não escalava com % |
| DI | PARCIAL | DI escalava velocidade, não girava a trajetória |
| Knockback escala com % | TEM | fórmula do gênero presente |
| Hitlag/hitstop | PARCIAL | `dano+4` sem teto |
| Blast zones | PARCIAL | topo/fundo longe demais do padrão (topo −1008, fundo 1656) |
| Stocks | PARCIAL | padrão 99 no fallback, `playerNumber` hardcoded 1 |
| Respawn + invencibilidade | PARCIAL | respawn em y=−1000 (colado na blast zone); plataforma 100f |
| Ledge grab + opções | TEM | grab/getup funcionais |
| Input buffering | TEM | janela de 10f |
| Câmera multi-alvo | PARCIAL | zoom invertido + drift `position += (1,1)` por frame |
| HUD %/stocks/tempo | PARCIAL | timer sem timeout conectado (partida nunca acabava pelo relógio); HUD cortado |
| Controles P1/P2 | PARCIAL | controles trocados no fallback (esquerda=P2); P1 sem escudo/especial/grab no teclado |
| Pausa | NÃO TEM | sem overlay de pausa |
| Fim de partida | PARCIAL | game set existia; timer não decidia; `game_set` duplicável |
| Facing no spawn | PARCIAL | rivais nasciam virados para o mesmo lado ("fileira") |

Depois da auditoria, todos os itens acima estão TEM (validação
na seção 5), exceto os limites honestos da seção 6.

---

## 2. Erros encontrados → correção

Gravidade: **Q** = quebra a jogabilidade, **S** = prejudica a
sensação, **C** = cosmético.

| # | Erro (evidência) | Grav. | Correção |
|---|---|---|---|
| 1 | Lançamento aplicava vetor unitário: `initLaunchVelocity = launchVector` sem multiplicar pelo KB — ninguém voava (medido: velocidade (0.707,−0.707) após fsmash) | Q | `initLaunchVelocity = launchVector * attackedCalculatedVelocity` (Character.gd) |
| 2 | Hitstun no chão nunca terminava: transição para GROUND comentada no template — personagem preso em HITSTUNGROUND até apertar getup | Q | `on_hitstun_timeout`: hitstun leve no chão → GROUND; timer usa o hitstun calculado; knockdown levanta sozinho após 30f |
| 3 | Jab retrigger: seek pós-hitlag reaplicava `disabled=false` → mesmo jab acertava 12× (30.0 de dano) | Q | registro por ativação em HitBoxes (um hit por alvo por ativação) |
| 4 | Hitbox nunca desligava entre jab1→jab2 (chaves caem no mesmo frame de processo) → nenhum `area_entered` novo → jab2 errava sobreposto | Q | `play_attack_animation` desliga as hitboxes antes do golpe novo |
| 5 | `jab3` fora da `attackAnimationList` → fim do jab3 nunca transicionava → Knight preso em ATTACKGROUND para sempre | Q | `jab3` adicionado à lista (Globals.gd) |
| 6 | Step final dos throws na chave t=length (fthrow 0.5/0.5 etc.) não disparava de forma confiável → preso em GRAB | Q | chaves movidas para length−1/60 + saída de segurança no GrabState |
| 7 | Controles trocados no fallback do Stage1 (esquerda respondia ao P2) | Q | fallback Knight=P1 (esquerda) × Rogue=P2 (direita) |
| 8 | P1 no teclado sem Shield/Grab/Special/Start | Q | Special1=N, Shield1=vírgula, Grab1=barra, Start1=Enter |
| 9 | 9 pulos aéreos (`availabelJumps=10`) | Q | 2 (chão + 1 aéreo); apanhar não devolve double jump usado |
| 10 | Câmera: zoom invertido e drift `(1,1)`/frame; `remove_target` quebrado | Q | MultiTargetCamera2D reescrita (zoom `clamp(tela/retângulo, 0.4, 1.6)`, margem 420×320, erase) |
| 11 | Timer do HUD sem timeout: partida nunca acabava pelo relógio | Q | `gameGUITimer.timeout → Globals.on_time_up()` (mais stocks → menor % → primeiro) |
| 12 | `game_set` duplicável: ranking duplicado (4 entradas) e dois timers de troca de cena | Q | guarda `gameSetDone` + timer único na GUI |
| 13 | Respawn em (200..500, −1000) local colado na blast zone; tween +1000 enterrava no piso (y=592) | Q | respawn = centro global + offset local; tween paira a 440 (80px sobre o palco) |
| 14 | Grab bloqueado pelo registro anti-retrigger do golpe anterior | Q | grab avaliado antes do registro + registro limpo ao entrar em GRAB |
| 15 | Run não ativava em movimento (preso no walk) | S | tilt total entra em run mesmo já em movimento |
| 16 | Momentum aéreo com clamp duro (1500→417) | S | sem clamp: input não passa do teto, momentum de lançamento decai por fricção; pulo preserva vx |
| 17 | Hitstun fixo por golpe (não escalava) | S | derivado do KB: `clamp(round(0.4·KB)−1+bônus, 5, 240)`; JSON vira bônus por golpe |
| 18 | DI escalava velocidade | S | DI perpendicular: gira até 0.17 rad (medido 38.1°/45.0°/51.9°) |
| 19 | Hitlag `dano+4` sem teto | S | `floor(dano·0.65+6)`, teto 30f (medido jab 10f, fsmash 21f) |
| 20 | Shield pushback fixo 400 | S | escala: defensor `clamp(150+dmg·25,150,700)`, atacante `clamp(80+dmg·8,80,240)` (medido 658) |
| 21 | Grab sem mash-out, duração fixa | S | duração `clamp(50+%·1.2,50,300)`; mash encurta 4f/input (medido 127f→72f) |
| 22 | JAB3 ausente do JSON; jab2/jab3 com janela ativa de 2f | S | JAB3 criado (dmg 6, BKB 60, KBG 90); janelas 2f→5f; hitbox do jab3 maior |
| 23 | Landing lags inconsistentes (DAIR 60f) | S | NAIR 8, FAIR 10, BAIR 9, UPAIR 7, DAIR 14, especiais 10–16 |
| 24 | Blast zones topo/fundo longe do gênero | S | topo −1008→−490, fundo 1656→1360 (laterais já estavam no padrão) |
| 25 | Stocks padrão 99; `playerNumber` hardcoded | S | `DEFAULT_STOCKS=3`, playerNumber real |
| 26 | Rivais nasciam virados para o mesmo lado | S | spawn de frente um para o outro; respawn virado para o centro (yaw 3D acompanha) |
| 27 | `collision.collider` (Godot 3) → 2.298 SCRIPT ERRORs, bounce quebrado | S | `collision.get_collider()` |
| 28 | `apply_throw` em Nil (agarrado escapou antes do step) | S | guarda de Nil |
| 29 | `remove_stock` com `queue_free` em Nil | S | guarda de lista vazia |
| 30 | Entrar em GROUND/AIR herdando `disableInput` de estado interrompido | S | GROUND/AIR limpam disableInput ao entrar |
| 31 | Modelo 3D da Rogue era o Knight (`set_base_stats` depois do `super()`) | C | stats/modelo antes do `super()` nos dois personagens |
| 32 | Knight ~94px (placeholder 128px) e clipping do elmo no viewport | C | câmera 2.9m@y1.22, escala 0.296 → modelo 133px medidos, sem clipping |
| 33 | Foot sliding (clip × velocidade do corpo) | C | velocidade do clip por velocidade real (nativas medidas: Running_A 2.99 m/s); erro 0.0% medido |
| 34 | Punho fora da janela ativa do jab | C | offset de fase +0.06s: pico do punho no frame 6.2 (janela 5.5–16.4) |
| 35 | Shield break girava o modelo 180° (track de rotação do template) | C | rotação zerada no shieldBreakAirLoop (queda tonta em pé) |
| 36 | Ledge: personagem flutuava com as mãos acima da borda | C | snap +24px (mãos na borda, corpo abaixo do palco) |
| 37 | Fundo cinza chapado, plataformas pretas, HUD cortado | C | fundo "Vale do Amanhecer" (gradiente, sol, 2 cristas, ilhas, nuvens, parallax), plataformas de pedra com faixa de luz, HUD com % inteira em rampa de cor e barra de Essência |
| 38 | Sem pausa | C | PauseOverlay (Start/Esc pausa, Q volta à seleção) |

---

## 3. Tuning antes → depois (números)

| Constante | Antes | Depois |
|---|---|---|
| Pulos aéreos | 9 | 1 |
| Jab1 (Knight) dano total | 30.0 (12 hits) | 3.5 (1 hit) |
| Combo jab1→2→3 | impossível | 16.0 (3.5+4.5+8) |
| Hitstun jab a 0% / 100% | fixo (JSON) | 29f / 218f (com hitlag) |
| Hitlag jab / fsmash | dano+4 sem teto | 10f / 21f (teto 30f) |
| Momentum 1500 após 12f | ~417 | 1340 |
| Pulo correndo (Knight) | vx 185 (walk) | run 520, no pulo 445 |
| DI (fsmash a 60%) | escalava velocidade | 38.1° (down) / 45.0° / 51.9° (up) |
| Crouch × KB | 1.0 | 0.85 (1498 vs 1763 medido) |
| Rage | — | +10% de KB no máximo (atacante a 150%+) |
| Shield pushback (fsmash) | 400 fixo | 658 medido |
| Grab a 50% | fixo | 127f sem mash / 72f com mash |
| Staleness | — | fila 9, −8%/repetição, piso 0.6 (3º jab = 2.90) |
| KO% fsmash Knight→Rogue (centro) | sem lançamento real | 90% (blast lateral/superior) |
| Jab BKB (Knight) | 35/30 | 12/12 (combo não empurra para fora) |
| FireBall / Arrow dano | 20.5 / 2.5 | 7.0 / 6.0 |
| Blast topo / fundo | −1008 / 1656 | −490 / 1360 |
| Respawn plataforma | 100f | 300f, paira 80px sobre o palco |
| Modelo 3D altura | ~94px + clipping | 133px, sem clipping |
| Foot sliding | não medido | erro 0.0% (clip 2.99 m/s × 52.2 px/m) |
| Tumble threshold | 600 | 400 (80 unidades do gênero) |
| Tech window | 11f | 20f |

Personagens de teste (identidades via dados):

| | Knight (pesado) | Rogue (leve) |
|---|---|---|
| Peso | 2.6 | 1.5 |
| Walk/run | 260 / 520 | 340 / 720 |
| Ar / pulo / short hop | 460 / 840 / 560 | 600 / 980 / 660 |
| Gravidade / fall / fast fall | 2100 / 900 / 1250 | 1900 / 800 / 1150 |
| Jab | 3.5 / 4.5 / 8 | 2.0 / 2.5 / 5 |
| Fsmash | 20 (BKB 30, KBG 50) | 15 (BKB 28, KBG 68) |
| Golpe de KO | fsmash/upsmash 17 | bair 13 |
| Nspecial | FireBall (bouncing) | Arrow (rápida) |
| Clips próprios | espada 2H (Chop/Slice), magia | Stab/Slice/Throw/Jump_Chop |

---

## 4. Identidade Eden Fight (adições nossas)

### Essência (implementado, atrás de flag `Globals.eden_essence_enabled`)

Medidor 0–100 por personagem. Enche ao acertar (+0.8/% de
dano), ao apanhar (+0.35/%) e com smash/throw (+3). Cheio, o
próximo especial vira **Especial Despertado**: dano ×1.5 (o
knockback sobe pela fórmula; projétil também ×1.5 — medido
7.0→10.5), modelo dourado com partículas, barra do HUD dourada;
o medidor esvazia e zera no respawn. É a nossa regra central
candidata: recompensa agressividade sem virar "medidor de
super" genérico — potencializa o especial que o personagem já
tem, então cada personagem desperta do seu jeito.

### Outras duas propostas (documentadas, não implementadas)

1. **Sementes do Éden** — sementes caem no palco de tempos em
   tempos; coletar 3 ativa um buff temporário (ex.: +velocidade
   ou regeneração de Essência). Prós: cria disputa por espaço,
   ritmo de partida próprio. Contras: aleatoriedade pode
   frustrar; exige arte/ícones e balanceamento de spawn.
2. **Raízes** — segurar para baixo no chão planta raízes:
   resistência a knockback + Essência regenerando, quebra ao
   apanhar. Prós: identidade defensiva única, sem itens.
   Contras: pode incentivar jogo passivo/camping; precisa de
   regra anti-abuso (tempo máximo).

**Recomendação:** manter a Essência como sistema central
(já jogável e testado) e experimentar Sementes depois, como
modo opcional — Raízes só se o jogo pedir uma ferramenta
defensiva.

### Palco e apresentação

"Vale do Amanhecer": céu em gradiente de amanhecer, sol,
duas cristas de montanhas, ilhas flutuantes com árvores,
colinas e nuvens com parallax; palco e plataformas de pedra
com faixa de luz no topo (leitura de borda). Spawns movidos
para fora das plataformas laterais. Arte completa de estágio
é a próxima etapa (ordem do Breno: sistema → personagens →
estruturas).

---

## 5. Validação (números reais)

- Import headless Godot 4.7.2: **0 ERROR / SCRIPT ERROR /
  SHADER ERROR**.
- SmokeM1: **28/28 PASS**. SmokeM2: **51/51 PASS**.
  SmokeM3 (novo, `tests/smoke_m3.gd`): **62/62 PASS** —
  controles/facing, teclado P1 completo, identidades distintas,
  1 pulo aéreo, jab único 3.5, combo 16.0, hitstun escalando,
  hitlag escalando, staleness, momentum, DI, crouch, escudo,
  mash, throw, borda, projéteis, Essência (ganho, despertar
  ×1.5, flag desligada), KO% 90, câmera nos extremos, respawn
  com facing, escala/foot-sliding/punho do visual 3D, pausa,
  timer decidindo, fluxo completo 3 KOs → game set.
- Capturas inspecionadas visualmente (`docs/auditoria-captures/`):
  spawn de frente um para o outro, run dos dois, short hop,
  shield break, borda, KO, câmera afastada, Essência, palco+HUD.
  Defeitos encontrados nas capturas e corrigidos: Rogue com
  modelo do Knight, plataformas pretas, strip deslocada, HUD
  cortado, shield break de cabeça para baixo, spawns sob as
  plataformas.
- Custo do SubViewport: headless não mede tempo de frame real
  (monitors retornam 0.0ms); o custo real por personagem
  (256×256, 1 modelo de 23 ossos) só o teste no moto g04s
  confirma. **Não validado headless:** sensação fina de
  controle, FPS real no moto g04s, legibilidade em tela
  pequena.

---

## 6. Pendências e decisões do Breno

1. **Sistema Essência**: aprovar/ajustar (valores de ganho,
   ×1.5, visual dourado) + escolher se Sementes/Raízes entram.
2. **Push das branches** M1 (`eden/migracao-godot47`), M2
   (`eden/m2-poc-3d`) e auditoria (`eden/auditoria-jogabilidade`).
3. **Personagem 1 próprio**: conceitos A (brutamontes), B
   (lutador de energia anime), C (lutador de cajado) — Knight e
   Rogue são só identidades de teste.
4. **Julgamento no editor**: sensação de controle, fluidez do
   3D, FPS no desktop e no moto g04s (roteiro na seção 7).
5. Clips de smash/throw/grab/ledge seguem aproximações do
   KayKit (genéricas) até os personagens próprios; projéteis
   usam os do template (FireBall/Arrow) com dano retunado.
6. Arte completa de estágio e segundo estágio: próxima etapa
   (estruturas), depois da base dos personagens.

### Lacunas de skill/conhecimento para a expansão (meta Steam)

- Física/tuning fino de character controller (sensação de
  pulo, buffer, turnaround) — hoje validado por números, não
  por sensação.
- Câmera: enquadramento em 4 jogadores e palcos grandes.
- UI/UX: menus (seleção já existe), opções, remap de
  controles, suporte a gamepad na UI, tela de resultados.
- Áudio: não existe sistema de SFX/música (zero áudio hoje).
- Netcode: ausente (online exige rollback ou delay-based).
- Exportação Steam: `export_presets.cfg` ainda é do Godot 3;
  falta preset Windows/Linux, ícones, página da loja.
- IA de CPU: não existe oponente controlado por IA.
- Animação 3D: autoria/retarget de clips próprios (hoje só
  KayKit CC0), VFX (hit sparks, trilhas), partículas de KO.
- Persistência: save de opções/progresso, localização,
  acessibilidade (remap, daltonismo no HUD).

---

## 7. Roteiro de teste no editor (para o Breno)

1. Abrir o projeto `~/workspace/edenfight` no Godot 4.7,
   branch `eden/auditoria-jogabilidade`.
2. Rodar a cena principal (menu → seleção → Stage1) ou abrir
   `Stages/Stage1.tscn` e rodar (F6) para cair direto na luta
   Knight × Rogue.
3. Controles:
   - **P1 (Knight)**: setas movem/pulam (↑ pulo, ↓ agacha/
     fast fall/plataforma), **M** ataque, **N** especial,
     **,** (vírgula) escudo, **/** grab, **Enter** pausa.
   - **P2 (Rogue)**: WASD (W pulo), **L** ataque, **-**
     especial, **P** escudo, **O** grab, **.** pausa.
   - Direção + ataque = smash (segure para carregar); ataque
     repetido = combo de jab; especial com Essência cheia
     (barra dourada) = Especial Despertado.
4. O que observar:
   - Os dois nascem de frente um para o outro; no respawn,
     virados para o centro.
   - Knight pesado/lento com FireBall; Rogue leve/rápida com
     Arrow — o combo de jab conecta (3 hits) e o fsmash do
     Knight mata a Rogue perto de 90% no centro.
   - Escudo: segurar quebra em ~5s (tonta em pé); fsmash no
     escudo empurra longe. Grab: vítima aperta botões para
     escapar mais rápido (mash).
   - DI: ao ser lançado, segurar ↑/↓ muda o ângulo do voo.
   - Essência: barra azul enche acertando; dourada = próximo
     especial ×1.5 (modelo dourado).
   - Pausa com Enter; Q na pausa volta à seleção. Partida:
     3 stocks; o relógio decide pelo menor % se zerar.
   - Fluidez do modelo 3D correndo/pulando (foot sliding),
     alinhamento do punho no jab, FPS (F3 no editor mostra
     monitores) e, se possível, FPS no moto g04s via export
     Android de teste.

---

## Como nasce um personagem novo no Eden Fight

**Base comum (não muda por personagem):** os mesmos comandos
(ataque, especial, escudo, grab, pulo, direções), os mesmos
slots de golpe (jab1/2/3, tilts, smashes, aerials, 4
especiais, throws), a mesma física (% → knockback pela
fórmula, hitstun derivado, DI, blast zones, bordas), o mesmo
formato de frame data JSON e o mesmo visual 3D espelhado
(SubViewport + modelo riggado sincronizado à animação de
gameplay). É a base que a auditoria deixou jogável.

**Identidade (muda por personagem):** stats (peso,
velocidades, pulo, gravidade), frame data próprio (dano,
BKB/KBG, bônus de hitstun, landing lag), modelo 3D + clips
(overrides por golpe), velocidade de animação por golpe
(`animSpeedMap`), especiais únicos (ex.: projétil próprio) e,
opcionalmente, uma mecânica exclusiva (ex.: um personagem que
gasta Essência de outro jeito).

**Passo a passo prático** (Knight e Rogue como exemplo):

1. Criar `Characters/<Nome>/<Nome>.tscn` instanciando
   `Character.tscn` + `<Nome>.gd` estendendo `Character.gd`.
2. Em `set_base_stats()` (chamado **antes** do `super()`):
   peso, velocidades, pulo, gravidade, `visualModelPath`
   (GLB riggado), `visualTint`/`hudColor`, `animSpeedMap`,
   `visualClipOverrides`.
3. Criar `<nome>Attacks.json` com todos os slots (copiar o do
   Knight e retunar) — JAB3 é obrigatório para o combo fechar.
4. Especiais: em `apply_special_animation_steps(step)`,
   disparar o efeito único (Knight: FireBall no step 1;
   Rogue: Arrow) via `spawn_projectile(...)` ou lógica própria.
5. Criar `characterDataGetter.gd` (nome + caminho da cena) e
   registrar em `Globals.availableCharacters` — a seleção já
   encontra o personagem pela convenção de pasta.
6. Validar: import headless limpo + um check no SmokeM3
   (stats/JSON/modelo distintos) + captura no editor.

Knight e Rogue provam o caminho: mesma base, lutas opostas —
o Knight aguenta e mata com fsmash de espada; a Rogue corre,
combina jabs/tilts e mata com bair. Os personagens do Breno
(A/B/C) nascem do mesmo passo a passo, com modelo e clips
próprios substituindo os KayKit de teste.
