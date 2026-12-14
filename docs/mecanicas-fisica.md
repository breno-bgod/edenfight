# Eden Fight — Mecânicas e física (sensação)

Etapa de mecânicas e física, na direção do Breno (2026-12-14): nada de
produção final de personagem — o papel do brutamontes (conceito A, pesado)
serve de base de teste sobre o rig atual (Knight/KayKit), e o visual final
vem quando os personagens forem planejados.

Branch: `eden/mecanicas-fisica` (a partir de `eden/auditoria-jogabilidade`).
Sem push (aguardando a decisão de acesso do GitHub).

## 1. Auditoria de sensação: nosso jogo × referência do gênero

Medições antes do tuning com `tests/ProbeFeel.tscn` / `ProbeFeel2.tscn`
(saída `FEEL ...`), referência = convenções de frame data do gênero
(Smash Ultimate: Ultimate Frame Data / SSBWiki / Dragdown). Escala de
conversão usada nas comparações: 1 unidade do gênero ≈ 27,8 px no nosso
palco (palco 1164 px ≈ 42 u).

| Sistema | Antes (medido) | Referência do gênero | Veredito → ação |
|---|---|---|---|
| Run (startup) | 1f, velocidade cheia imediata | dash com aceleração curta | OK (instantâneo é aceitável no gênero) |
| Parar de correr (skid) | 21f / 85,8 px | skid curto (~10–14f) | ❌ longo demais → fricção 1500→2600 (12f / 47,7 px) |
| Turnaround correndo | cruza zero em 21f, total 22f | skid de virada ~12–15f | ❌ → slide 21f→14f, velocidade do skid = runMaxSpeed (cruza zero em 13f) |
| Jump squat | 3f | 3f | ✅ |
| Short hop / full hop | 0,44 (Knight), 0,45 (Rogue) | 0,55–0,65 | ❌ baixo demais → shortHopSpeed Knight 560→640, Rogue 660→760 (0,57 / 0,60) |
| Double jump | = full hop (1,0×) | ~0,8–0,9× do full hop | ❌ → doubleJumpSpeed novo (Knight 775, Rogue 900, Bruto 755) |
| Fast fall | só com toque novo de ↓ após o apex; segurar desde a subida NÃO ativava | segurar ↓ ativa no apex | ❌ → fast fall com ↓ segurado (Air, AttackAir, Helpless); razão FF/queda 1,39–1,44 (gênero ~1,6, aceitável) |
| Air drift (acelerar) | ~11f até o teto | ~10–15f | ✅ |
| Air drift (parar) | airStopForce 450 (arrastava) | parada rápida | ❌ → 900 |
| Landing lag | nair 8, fair 10, bair 9, upair 7, dair 14 (JSON) | nair ~6–10, fair ~17, bair ~6–11, upair ~7–15, dair ~14–15 | fair curto p/ golpe de 61f → 13; resto ✅ |
| Escudo (startup) | ativo no frame 1 | frame 1 | ✅ |
| Shieldstun | `floor(dano·0,8+2)` | `dano·0,8+2` | ✅ (fsmash medido 32–33f c/ hitlag) |
| Escudo (drop) | 11f | 11f | ✅ |
| Shield break | stun fixo 500f (8,3 s!) | escala com %, ~3–5 s | ❌ → `min(180 + %·1,5, 420)` (180f a 0%, 330f a 100%) |
| Spot dodge | 42f total, intangível ~25f | ~24f total, intangível 3–17 | ❌ → anim 1,62× (~26f), intangibilidade 25→15f |
| Roll | 40f total, intangível 25f, 100 px | ~30–35f, intangível ~4–16, ~80–90 px | ❌ → anim 1,25× (32f), intangibilidade 25→12f, distância medida 80 px |
| Air dodge neutro | 45f, intangível 2–29, landing lag 20f | ~49f, intangível 3–30, lag ~10–12f | lag alto → neutro 48f/intang. 3–29/lag 12f |
| Air dodge direcional | 45f, intangível 3–23, lag 20f, vel. 800 | intangível 3–21, lag 18f, ~175 px | → 55f, lag 18f, vel. 560 (distância medida 172 px) |
| Subida normal da borda | 30f, intangível 10f | 34f, intangível 1–33 | ❌ → anim 0,88× (36f medidos), intangibilidade 33f |
| Subida com roll | 78f (!), intangível 20f | 45f, intangível 1–28 | ❌❌ → anim 1,70× (47f), intangibilidade 28f |
| Subida com ataque | 34f, intangibilidade NUNCA aplicada (bug: match `"attack_getup"` ≠ `"ledgeAttack_getup"`) | 55f, intangível 1–25 | ❌ bug + tempo → match corrigido, anim 0,71× (49f), intangibilidade 25f |
| Subida com pulo | acionável ~25f | 14f | ❌ → anim 1,80× (~15f) |
| Invencibilidade de borda | fórmula do gênero (64f a 0%, 27f a 100%) | idem | ✅ |
| Knockback | fórmula do gênero (BKB/KBG, Sakurai 361) | idem | ✅ fórmula; constantes afinadas (abaixo) |
| Hitstun | `0,4·KB−1` (mín. 5) | `0,4·KB−1` | ✅ |
| Decaimento do lançamento | 1000 px/s² (lançamentos "morriam" cedo) | 0,051 u/f ≈ 510 px/s² na nossa escala | ❌ 2× rápido → 510 (fsmash a 50%: 742→946 px de viagem) |
| Queda em hitstun | sem teto (medido vy 1813) | teto de queda | ❌ → teto 1600 px/s |
| Tumble | drift ×1 (preguiçoso), sem air dodge | drift normal, air dodge após hitstun | ❌ → drift ×4 + air dodge do tumble (com altura mínima p/ não roubar o tech) |
| DI | máx. 9,7° medidos | máx. 9,74° | ✅ |
| Crouch | ×0,85 KB | ×0,85 | ✅ |
| Smash charge | máx. ×1,4 em 60f | ×1,4 em ~60f | ✅ |
| Buffer de input | janela efetiva ~10–12f | 9f | ✅ (bufferInputWindow=10) |
| Grab | startup 9f, whiff total 25f | startup ~6–9f | ✅ |
| Blast zones | laterais ±1610 do centro (~1028 além das bordas), topo 1050 acima, fundo 800 abaixo | — (depende do palco) | ✅ mantidas; KO% afinado nas constantes |
| Respawn | acionável em 177f; invencibilidade EXPIRAVA aos 300f com a plataforma ainda ativa (bug) | descida rápida, invencível a plataforma inteira | ❌ → espera 40f + descida 45f (acionável ~87f), invencibilidade dura a plataforma toda |
| Recovery | **impossível**: upspecial não tinha velocidade vertical nenhuma (só animação) | double jump + upspecial alcançam a borda | ❌❌ → upspecial com impulso real (ver §2) |
| Fair | ângulo 80 (lançava p/ baixo-frente) | fair lança p/ cima-frente | ❌ → 335 |
| Dair | ângulo 340 (lançava p/ cima-frente!) | dair é meteor (para baixo) | ❌ → 85 (meteor; mata fora do palco a 40%) |
| Nair | BKB 0 (lançamento ~90 px/s, sem pop de combo) | pop inicial | ❌ → BKB 35 |
| Dash attack | BKB 150/180 (lançava demais p/ golpe de aproximação) | BKB moderado | ❌ → Knight 95, Rogue 110 |
| Upsmash | matava a leve entre 60–80% no centro | ~100–120% | ❌ forte demais → KBG Knight 58→44, Rogue 62→55 (Bruto 36: mata a 100%) |
| Fsmash | matava a 90% (Knight) | pesado mata leve ~85–95% | ✅ faixa mantida após tuning (Bruto KBG 34: 90%) |
| Jab combo | 16,0 total | combo de 3 conecta | ⚠️ quebrou com o decaimento novo (jab3 não alcançava) → passo à frente do jab + BKB/KBG menores (ver §2) |

Nota de medição: durações baseadas em `Timer` comprimem em headless sob
carga de CPU (timers medem tempo real; frames de física podem demorar
mais que 16,7 ms na VM compartilhada). Por isso landing lags medidos
aparecem uniformes (~9f) no probe — os valores do JSON são a verdade, e
os checks do SmokeMec usam lógica de frames de física com tolerâncias.

Geometria real do palco (corrigida nesta etapa): o `CenterStage` tem
`scale=(1.3, 1)`, então o topo do palco vai de x≈26 a x≈1190 (bordas em
26/1190), topo em y=448. As constantes de "fora do palco" da CPU usam
esses valores.

## 2. Passe de tuning (antes → depois, com o porquê)

Movimento:
- `groundStopForce` 1500 → 2600: parar de correr 21f→12f.
- Turnaround: `slideTurnAroundFrames` 21 → 14; velocidade do skid era
  fixa ∓600 → agora ∓`runMaxSpeed` (Knight 520, Rogue 720, Bruto 500).
- Jump squat preserva momentum: sem fricção horizontal durante os 3f de
  squat (sem isso, a fricção nova roubava 520→390 px/s do pulo correndo).
- `airStopForce` 450 → 900.
- Short hop: Knight 560→640, Rogue 660→760 (razões 0,44→0,57 e 0,45→0,60).
- Double jump novo: `doubleJumpSpeed` (Knight 775, Rogue 900, Bruto 755)
  ≈ 0,85× do full hop (antes = full hop).
- Fast fall com ↓ segurado desde a subida (ativa no apex), também durante
  aéreos e no helpless.

Combate/física:
- Decaimento horizontal em hitstun 1000 → 510 px/s² (0,051 u/f do gênero).
- Teto de queda em hitstun: 1600 px/s (antes sem teto).
- Tumble: drift ×4 (igual ao aéreo normal) + air dodge após o hitstun
  (exige >110 px de altura sobre o chão, senão o tech tem prioridade).
- Shield break: 500f fixos → `min(180 + %·1,5, 420)`.
- Respawn: espera 50f→40f, descida fixa de 45f (antes ~125f), invencibilidade
  renovada enquanto estiver na plataforma.
- Upspecial de verdade: `upspecialVelocity` (Knight 835, Rogue 840,
  Bruto 820) com gravidade ×0,55 durante a subida → ~300 px de ganho;
  ao terminar no ar vai para HELPLESS (sem double jump restaurado —
  bug antigo corrigido), landing lag de helpless 16f. Upspecial no chão
  agora sobe (antes era cancelado). Side-special correndo p/ fora da
  borda continua no ar (uma vez por ida ao ar).
- Velocidades de animação dos sistemas universais (mapa `BASE_ANIM_SPEEDS`,
  sobrescrevível por personagem via `animSpeedMap`): spotdodge 1,62×,
  roll 1,25×, subida normal 0,88×, subida roll 1,70×, subida ataque
  0,71×, subida pulo 1,80×. Intangibilidades: roll 25→12f, spot 25→15f,
  subida normal 10→33f, subida roll 20→28f, subida ataque 15→25f
  (+ bug do nome da animação corrigido), subida pulo 15→12f.
- Air dodge: neutro 48f/intangível 3–29/lag 12f; direcional 55f/3–23/
  lag 18f; velocidade 800→560 (172 px medidos).
- Ângulos: fair 80→335, dair 340→85 (meteor), nair BKB 0→35.
- Dash attack BKB: Knight 150→95, Rogue 180→110.
- KBG de smash: Knight fsmash 50→40, upsmash 58→44; Rogue fsmash 68→56,
  upsmash 62→55. Resultado: fsmash do pesado mata a leve a 90% no centro
  (faixa 85–95 mantida), upsmash a 100%.
- Jab: BKB 12→7 (Rogue 10→6), KBG 80→55 (Rogue 58) + passo à frente de
  300 px/s no início do jab1/jab2 (como no gênero) — com o decaimento
  novo, sem isso o jab3 não alcançava o oponente empurrado (combo caía
  de 16,0 para 8,0; voltou a 16,0).
- Essência (só valores, conceito intacto): ganho ao acertar 0,8→1,0 por
  ponto de dano; ao apanhar 0,35→0,45. Medido: ~7 combos completos de jab
  enchem a barra; o Despertado aparece com frequência decente sem virar
  spam. O check antigo do SmokeM3 (2,8) foi atualizado para 3,5 com essa
  justificativa.

## 3. Ficha de mecânicas do Bruto (base de teste do conceito A)

Personagem de teste selecionável "Bruto (teste)" — visual provisório:
modelo Knight (KayKit CC0) com tint quente e escala 1,06. **Nenhum modelo
novo foi produzido**; esta ficha é o molde para quando o Breno planejar os
personagens (troca-se o visual, mantêm-se os números).

Stats (pesado): peso 2,6 · walk 240 · run 500 · air 440 · pulo 820 ·
short hop 625 (0,57×) · double jump 755 · gravidade 2150 · queda 920 ·
fast fall 1280 · upspecial 820.

| Golpe | Dano | BKB/KBG | Ângulo | Notas |
|---|---|---|---|---|
| Jab 1/2/3 | 3,0 / 4,0 / 9,0 | jab3 75/95 | 361 | combo total 16,0 (com passo à frente) |
| Ftilt / Utilt / Dtilt | 11 / 10 / 9 | — | — | |
| Fsmash (ombro/punho) | 22 (sour 18) | 34/34 | 361 | **mata a Rogue no centro a 90%** |
| Upsmash | 18 | 42/36 | — | mata a 100% |
| Dsmash | 14 | — | — | |
| Nair / Fair / Bair / Uair / Dair | 7 / 14 / 15 / 11 / 13 | — | fair 335, dair 85 | dair = meteor (mata fora do palco a 40%) |
| Dash attack | 12 | — | — | |
| Nspecial (soco pesado) | 12 | 60/70 | 361 | sem projétil (identidade do brutamontes) |
| **Sidespecial — Investida de ombro** | 11 | 55/62 | 361 | ver abaixo |
| Upspecial | 6 | — | — | sobe ~300 px, helpless depois |

Investida de ombro (medido no SmokeMec):
- Startup ~6f (pés plantados), hitbox ativa a partir do frame ~8–10,
  ativa até o frame 21, recuperação até o fim da animação (52f a 1,25× ≈ 42f).
- Velocidade: 800→520 px/s (decai ao longo da ativa); distância total 226 px.
- Dano 11,0; transcendente (não clasha com golpes).
- No ar: gravidade ×0,35 durante a ativa (voa reto), uma vez por ida ao ar;
  correndo para fora da borda, continua no ar.
- **Despertada** (Essência cheia): 1080→700 px/s, distância 306 px,
  atravessa projéteis destruindo-os (medido: flecha da Rogue destruída,
  dano sofrido 0,0) e dano ×1,5 (regra geral do Despertado).

Recovery do papel pesado: double jump (755) + upspecial (820, ~300 px) +
investida aérea horizontal — volta de (1350, 900) com folga.

## 4. Ferramentas de laboratório (teclas F1/F2/F3)

Desligadas por padrão; ligam em qualquer partida:

- **F1 — visualizador de hitbox/hurtbox**: círculos em tempo real.
  Hurtbox verde = vulnerável, azul = intangível; hitbox vermelha
  (sweet mais clara, sour rosada, special roxa); projétil laranja.
- **F2 — overlay de dados**: por personagem — estado, %, Essência,
  velocidade; golpe atual com contador de frames (startup/ativo/recovery)
  e o último hit (% resultante e velocidade de lançamento em px/s).
- **F3 — CPU de teste** (liga/desliga; ver §5).

Capturas em `docs/mecanicas-captures/`: turnaround/skid, short hop,
full hop, investida, Despertado atravessando a flecha, hitbox viewer,
CPU lutando.

## 5. CPU de teste

Controla o personagem 2 injetando inputs (mesmas ações do jogador).
Dificuldade por `Globals.cpu_difficulty` (0 fácil, 1 normal, 2 difícil):

| Nível | Reação | Erro | Chance de escudo |
|---|---|---|---|
| 0 | 20f | 30% | 15% |
| 1 | 11f | 15% | 35% |
| 2 | 6f | 5% | 55% |

Comportamento: aproxima/recua por distância; jab (<58 px, com combo),
ftilt (58–120 px), dash attack ou aproximação (120–200 px), fsmash se o
oponente está ≥75%; escudo ocasional quando o oponente ataca de perto;
DI para cima em hitstun; recovery completo (drift p/ o centro, double
jump caindo, upspecial abaixo da borda); na borda espera 18–48f e sobe
com normal/roll/ataque/pulo. Medido: acerta oponente parado (8,0 de dano
na troca) e se recupera de lançamento sem perder stock.

## 6. Propostas que precisam do gosto do Breno

1. **Técnicas de movimento opcionais**: hoje o dashdance emerge do
   turnaround. Wavedash/landing cancel são possíveis, mas mudam a
   identidade do controle — quer movimento avançado ou controle simples?
2. **Dair meteor (85°)**: implementado como spike de verdade. Se preferir
   semi-spike diagonal (empurra p/ fora em vez de cravar), é 1 número.
3. **Shield break com mash**: no gênero, apertar botões encurta o stun.
   Não implementado — quer?
4. **Ritmo da Essência**: 1,0/0,45 por dano (~7 combos p/ encher). Só o
   teste no editor diz se o Despertado aparece na frequência certa.
5. **Blast zones × KO%**: fsmash 90% / upsmash 100% medidos no centro.
   Se no teste parecer que morre cedo/tarde demais, mexe-se em KBG ou
   nas blast zones (documentado onde).
6. **CPU padrão**: nível 1 (reação 11f). Ajustável por constante.
7. **Bruto final**: nome, visual, roupa, personalidade e se o nspecial
   continua soco pesado — tudo para a etapa de planejamento de personagens.
8. **Fast fall segurando ↓ através de plataforma**: implementado; sentir
   no editor se a queda pela plataforma ficou boa.

## 7. Roteiro de teste no editor (sensação)

Abra o projeto no Godot 4.7, rode a cena principal, escolha
"Bruto (teste)" × Rogue. Ligue **F2** (dados) e **F3** (CPU) quando quiser
medir; **F1** para ver as caixas.

1. **Corrida e virada**: corra de um lado ao outro e vire no meio — o skid
   deve ser curto e a virada, seca. Solte o direcional: para em ~12f.
2. **Pulos**: toque rápido no pulo (short hop ~metade do full hop) e pulo
   completo; pule de novo no ar (double jump um pouco menor). Segure ↓
   desde a subida: o fast fall deve engajar no topo.
3. **Aéreos**: short hop + cada aéreo aterrissando — fair demora um pouco
   mais para recuperar que nair/bair. Dair fora do palco: crava para baixo.
4. **Jab**: combo de 3 completo a 0% (16,0) — o passo à frente mantém o
   oponente no alcance.
5. **Escudo**: segure até quebrar (stun ~3 s a 0%); bloqueie um fsmash e
   sinta o pushback dos dois lados.
6. **Dodges**: spot dodge, roll e air dodge (neutro e direcional) —
   intangibilidade curta, air dodge direcional viaja ~170 px.
7. **Borda**: pendure e suba das 4 formas (normal/ataque/roll/pulo) —
   nenhuma deve parecer lenta; a de ataque agora tem intangibilidade.
8. **Lançamentos e DI**: com a CPU ligada, apanhe um fsmash a ~50% e
   segure ↑ ou diagonal — a trajetória desvia até ~10°. A viagem do
   lançamento ficou mais longa (decaimento do gênero).
9. **Recovery**: saia do palco de propósito — double jump + upspecial
   (↑+especial) voltam de bem fundo; depois do upspecial você fica
   helpless (só drift e fast fall).
10. **Investida do Bruto**: →+especial: startup curto, ombro ativo por
    ~15f, 226 px. Encha a Essência (barra dourada) e repita contra a
    flecha da Rogue: a Despertada atravessa e destrói o projétil.
11. **CPU**: F3 liga a Rogue CPU — ela aproxima, jabba, escuda às vezes
    e volta da borda sozinha. Bom para testar sensação sem segundo jogador.
12. **FPS no moto g04s**: exporte/rode e observe — o custo do SubViewport
    3D ×2 + overlay só aparece no aparelho.

## 8. Validação executada

- Import headless (Godot 4.7.2): 0 ERROR / SCRIPT / SHADER.
- SmokeM1 28/28, SmokeM2 51/51, SmokeM3 62/62 (checks: Essência 2,8→3,5
  por tuning documentado; combo de jab com press guiado por frame data),
  **SmokeMec 29/29** — short/full hop, fast fall segurado, parada 12f,
  buffer 9f, DI 9,7°, investida (226 px, ativa f10, 11,0), Despertado ×
  projétil (0,0 de dano, projétil destruído, 306 px), KO% 90/100,
  recovery, respawn invencível no frame 320, air dodge do tumble, meteor
  a 40%, subidas de borda 36/47/49f, air dodge direcional 172 px,
  hitbox viewer liga/desliga, CPU acerta e se recupera.
- Capturas xvfb/opengl3 inspecionadas visualmente (7 PNGs); defeito do
  viewer (círculos deslocados por coordenada local) corrigido e recapturado.
- Não validado headless: sensação fina no controle e FPS real no moto g04s
  (roteiro §7).
