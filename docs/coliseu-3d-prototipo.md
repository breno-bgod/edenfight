# Eden Fight — Protótipo Coliseu 3D (S0.5): jogabilidade + câmeras

Branch: `eden/coliseu-3d` (a partir de `eden/mecanicas-fisica`). Sem push.
Especificação: `docs/documento-mestre.md`. Código novo em `Coliseu3D/`
(a base 2.5D não foi alterada).

## 1. O que foi construído

**Coliseu blockout** (`Coliseu3D/Arena3D.gd`): plataforma quadrada
principal 32×32 m (topo em y=0; espaço para os modos 2v2/3v3
futuros), chão da derrota em y=−2,5 m ao redor (tocar = perde stock),
4 refúgios além dos cantos (±19,5 m; topo y=1,0 m, integridade 60 —
quebram com golpes, flechas e impactos de lutadores lançados;
restauram após 25 s ou ao perder um stock), muro circular afastado
(r=38 m) para sensação de grandiosidade, spawns em lados opostos
olhando um para o outro, respawn no centro com descida e
invencibilidade de 2 s. (Redimensionado em 2026-12-14 a pedido do
Breno: arena grande e explorável; as câmeras 1–2 enquadram a ação,
não a arena inteira.)

**Lutador 3D** (`Coliseu3D/Fighter3D.gd`, CharacterBody3D): movimento
relativo à câmera com aceleração/fricção, pulo + pulo duplo (com
buffer e coyote), dash com janela curta de intangibilidade (também é
o air dodge), leve/pesado/especial (no chão e no ar, com landing lag),
escudo com HP 50, shieldstun, pushback dos dois lados e quebra
(`min(180 + %·1,5, 420)` frames), % de dano, knockback 3D direcional
escalando com %, hitstun derivado do knockback, DI (desvio de até
9,74°), hitlag, tumble com giro visual, Essência (0–100) e Despertado
(especial ×1,5, modelo dourado + partículas), ring-out, 3 stocks,
cronômetro 5:00 decidindo por stocks e depois por menor % (regra da
base 2.5D), tela de resultado com estatísticas e revanche.

Corpos de teste: **Knight** (corpo a corpo; especial = investida de
ombro do perfil Bruto medido na base 2.5D — Despertada atravessa e
destrói flechas) e **Rogue** (arqueira; especial = flecha com mira
suave fora da primeira pessoa e mira livre na primeira pessoa).

**Anti-camper:** sobre um refúgio, após 3 s de graça o % sobe +1 a
cada 0,5 s, acelerando para +2 após 8 s; HUD avisa em dois níveis.

**CPU oponente** (`Coliseu3D/CPUController3D.gd`): aproxima/recua por
distância, ataca no alcance (pesado com rival ≥75%), escudo ocasional
contra ataques próximos, DI para o centro, recovery completo (mira
refúgio ou borda, pulo duplo caindo, dash para voltar, sai do refúgio
pulando de volta). Dois níveis de dificuldade por reação (20f/8f +
taxa de erro). F3 liga/desliga (desligada = treino), F4 troca o nível.

**HUD** (`Coliseu3D/HUD3D.gd`): % com rampa de cor, stocks, barra de
Essência, cronômetro, nível de câmera + zoom, crosshair no nível 4,
seta de rival fora da tela (níveis 2–4), aviso anti-camper, contagem
regressiva, resultado, ajuda (H) e pausa (P).

## 2. Câmeras implementadas (4 níveis + zoom)

| Nível | Comportamento | Uso |
|---|---|---|
| 1 Arena | Enquadra a plataforma inteira (elevação 35°, distância calculada para caber a diagonal da plataforma 32×32 m), azimute segue devagar o meio da ação | Equipes/objetivo sempre visível |
| 2 Dinâmica | Segue o ponto médio dos lutadores, afasta conforme se espalham (9,5–34 m), azimute atrás do jogador | Padrão do duelo |
| 3 Ombro | Atrás do jogador (3,8 m), órbita por mouse/analógico direito, trava suave no rival sem input de órbita, colisão com o cenário | Precisão |
| 4 Mira FP | Segurar mira: câmera nos olhos, crosshair, flecha na direção da mira; soltar volta ao nível anterior | Arqueiro |

Zoom manual dentro de cada nível (roda do mouse, 60%–170%). FOV 75
padrão, ajustável 60–90 com `[` `]`.

**Regras anti-tontura implementadas:** amortecimento exponencial em
toda transição (nenhum snap); teto de velocidade angular automática
(azimute ≤80°/s no nível 2, ≤28°/s no nível 1, trava suave ≤65°/s);
**durante o knockback do jogador a orientação automática congela** — a
câmera mantém o azimute e desliza para o meio da ação, nunca gira
atrás do lutador voando; troca de nível com blend de 0,35 s; shake
inexistente; indicador de rival fora da tela nos níveis 2–4.

## 3. Controles

Conforme a Biblioteca de Golpes (`docs/biblioteca-de-golpes.md` §1).
Direção do golpe: analógico em relação ao olhar do lutador
(frente/trás) e à tela (cima = empurrar pra longe da câmera,
baixo = puxar).

| Ação | Teclado/mouse | Gamepad |
|---|---|---|
| Mover | WASD | Analógico esquerdo |
| Pular (2× = pulo duplo) | Espaço | A |
| Leve □ (□□□ = combo; direção muda) | J | X/quadrado |
| Forte △ (segurar = carregar smash) | K | Y/triângulo |
| Especial ○ (direção muda) | L | B/círculo |
| Defesa (ativar no tempo certo = parry) | Shift | LB/L1 |
| Esquivas | Defesa + direção (rolamento) · Defesa + baixo (no lugar) · Defesa no ar | idem |
| Dash | E | RB/R1 |
| Agarrão | U | LT/L2 |
| Provocação | T | Clique analógico esquerdo |
| Mira 1ª pessoa do arqueiro (segurar) | F | RT/R2 |
| Câmera (alterna 1→2→3) | C | — |
| Zoom | Roda do mouse | — |
| FOV | `[` `]` | — |
| CPU liga/desliga · dificuldade | F3 · F4 | — |
| Personagem (1 Espadachim · 2 Arqueiro) | 1 · 2 | — |
| Pausa · Ajuda · Revanche | P · H · R | — |

Nos níveis 3/4 o mouse é capturado (clique para capturar, Esc libera).

## 4. Validação executada

- Import headless (Godot 4.7.2): **0 erros**.
- **SmokeColiseu 34/34 PASS** (`tests/SmokeColiseu.tscn`): matemática
  portada (KB 369u, hitstun 147f, Sakurai 45°), movimento (2,43 m em
  0,5 s), pulo (1,64 m) + pulo duplo, dash (12,1 m/s), leve acerta
  (5%), escudo bloqueia com pushback, knockback a 60% (15,4 m/s,
  viajou 3,2 m, sobrevive do centro), ring-out a 110% na borda
  (stocks 3→2), respawn no centro invencível, câmeras (distâncias
  L1 30,0 > L2 10,0 > L3 3,9 m; FP a 0,12 m dos olhos; crosshair;
  soltar volta ao nível 3), flecha FP acerta (8%), anti-camper (% 0→3
  em ~4,3 s sobre o refúgio; aviso limpa ao voltar), refúgio quebra
  com 4 pesados, CPU se recupera de lançamento sem perder stock,
  Despertado ×1,5 (16,5%), fim de partida por stocks + tela de
  resultado.
- Capturas em `docs/coliseu-captures/` (4 níveis de câmera, flecha em
  voo, ring-out, refúgio) inspecionadas visualmente.
- Runtime headless 900 frames de partida: 0 erros.
- Não validado headless: sensação no controle, tontura real por nível
  de câmera e FPS no moto g04s (roteiro §5).

## 5. Roteiro de teste para o Breno (sensação + tontura)

Abra o pacote no Godot 4.7 e rode `Coliseu3D/Coliseu3D.tscn` (F6).
P1 Espadachim Colossal × CPU Arqueiro; aperte **2** para jogar de
Arqueiro. (Roteiro atualizado na §11.7–11.8: testar também
reverência, parry, borda, agarrão, combos □□□ e o peso do tanque.)

1. **Mover e lutar (câmera 2):** corra em círculo ao redor do rival,
   pule, dê dash para os lados. O movimento relativo à câmera está
   natural? Virar de direção está seco ou escorregadio?
2. **Lançamentos:** com a CPU ligada, apanhe um pesado a ~60% e segure
   a direção do centro (DI). A viagem do lançamento e o tempo de
   hitstun parecem justos? Dá para se recuperar num refúgio?
3. **Câmera 1 (C):** jogue um stock inteiro só nela. Dá para entender
   tudo? Lutadores pequenos demais?
4. **Câmera 2:** apanhe um lançamento forte e repare: a câmera gira
   atrás de você ou desliza mantendo a orientação? Alguma tontura?
5. **Câmera 3:** orbite com o mouse/analógico enquanto luta. A trava
   suave no rival ajuda ou atrapalha? Tontura em algum momento?
6. **Câmera 4 (Rogue, segurar botão direito):** mire e atire (clique
   esquerdo ou L). Entrar/sair da mira quebra o ritmo? O crosshair
   está onde a flecha vai?
7. **Zoom e FOV:** role a roda do mouse nos níveis 1–3; teste FOV 60
   e 90 com `[` `]`. Qual combinação fica confortável para você?
8. **Anti-camper:** fique num refúgio por 10 s. O % subindo força a
   voltar sem punir quem só foi respirar?
9. **Refúgios:** quebre um refúgio (pesados de cima, flechas ou
   lançando o rival nele). A quebra está legível?
10. **FPS no moto g04s:** exporte/rode e observe fluidez nos 4 níveis
    (a câmera 1 mostra a arena toda — pior caso).

## 6. Limites conhecidos

- Manoplas ainda não (próxima etapa do sistema, spec pronta).
- Sem assist de mira no corpo a corpo: os golpes são direcionais
  pela biblioteca (frente/trás/cima/baixo relativos ao olhar);
  calibrar com o teste de sensação.
- Animações KayKit adaptadas + poses procedurais (ver §11.8); sem
  áudio; sem netcode; 1v1 local contra CPU.
- Plataforma quadrada de blockout vestida pela arte de Velora (Fase 2,
  §8) mantendo as colisões.

## 8. Fase 2 — Coliseu de Velora (arte sobre o blockout)

Arena grande e explorável (refino do Breno, 2026-12-14): plataforma
quadrada 32×32 m (cabe 2v2/3v3), anel inferior largo, arquibancadas
afastadas (r≈39,5 m). Paleta: pedra neutra quente/fria como base,
roxo de cristal como **acento** (não monocromia), fogo laranja
quente, luz fria azul-esverdeada de lua, estandartes vermelhos das
casas. As imagens de referência do Breno foram inspiração, não
mandato; iluminação/paleta ficaram sob gestão da Visão.

### Peças produzidas e pipeline por peça

Pipeline do projeto: Sculta → Blender 5.2.5 LTS headless → GLB →
Godot. Texturas procedurais próprias (PIL, 512–1024 px) em
`Coliseu3D/assets/tex/` (gerador: `tools/velora/make_textures.py`).

| Peça | Pipeline | Observações |
|---|---|---|
| Estátua do sábio (×6) | Sculta (revolve do manto/capuz + cajado com cristal) → Blender (UV smart, PBR pedra) | 3,3 m × escala 1,6 ≈ 5,3 m; previews em `assets/sculta/statue.png` |
| Cristal (grande/médio/MultiMesh) | Sculta (revolve facetado, 6 lados) → Blender (emissivo roxo) | 4 grandes com luz, 4 médios, 80 pequenos em MultiMesh |
| Braseiro (×4) | Sculta (revolve da bacia + brasas emissivas) → Blender (PBR) | Fogo GPUParticles3D + OmniLight com flicker no Godot |
| Plataforma | Blender (caixa 32×32, topo com runa 1024 + mapa emissivo, moldura luminosa, bases em degrau) | Topo visual = topo jogável (y=0) |
| Piso inferior | Blender (disco r=38 + 46 escombros determinísticos unidos) | Textura de ruína repetida 6× |
| Arquibancada (×12) | Blender (5 degraus + parede com aberturas + torres, unidos num mesh) | visibility_range 110 m |
| Estandarte (×8) | Blender (mastro + pano subdividido) + shader de sway no Godot | Brasão espada/estrelas das casas |
| Pilar quebrado (×4) | Blender | Coluna + capitel + segmento caído |
| Ilha flutuante (×5) | Blender (cone de rocha com jitter) | Flutua (bob lento), sem colisão |
| Anel quebrado | Blender (toro com arco removido + filete emissivo) | Gira devagar no céu |
| Pedestal de refúgio (×4) | Blender (cilindro + aro emissivo) | Veste o refúgio; quebra/restaura com a mesma integridade |

Fontes editáveis: `tools/velora/sculta/*.sculta`,
`tools/velora/build_velora.py`, `tools/velora/velora.blend`.

### Luz, céu e legibilidade

- **11 luzes dinâmicas**: lua direcional fria com sombras (principal),
  preenchimento direcional azul, spot central quente sobre os
  lutadores, 4 OmniLight de braseiro (flicker por código), 4
  OmniLight roxas nos cristais grandes.
- Céu procedural crepuscular azul-esverdeado, névoa leve, glow do
  ambiente ativo. Renderer: o projeto não declara `rendering_method`
  em `project.godot` → Forward+ no desktop (glow suportado); as
  capturas rodam em Compatibility/opengl3, que também suporta glow.
- Legibilidade: plataforma de valor médio-escuro com runa e moldura
  emissivas (borda inconfundível em todos os níveis de câmera),
  spot central + preenchimento destacam os lutadores, sombras da lua
  ancoram a posição.

### Performance (medido na cena de captura, 1280×720)

- Draw calls: **480** (blockout: 295; objetos 702, primitivas
  88.794). Arquibancadas unidas num mesh por seção e cristais
  pequenos em MultiMesh seguraram o custo; LOD por
  `visibility_range` em arquibancadas/estátuas/ilhas/anel.
- Texturas 512–1024 px; teto de 11 luzes dinâmicas documentado acima.
- FPS no moto g04s: a medir pelo Breno no teste (roteiro §5).

### Validação da Fase 2

- Import headless: 0 erros. SmokeColiseu com a arena visual:
  **34/34 PASS, failures=0** (colisões intactas).
- Capturas refeitas em `docs/coliseu-captures/` (01–10): 4 níveis de
  câmera, flecha em voo, ring-out, refúgio, vista aérea, close do
  braseiro com fogo, vista da plataforma.
- Limites da arte: estátua estilizada (silhueta de sábio, sem
  detalhe facial — lê bem à distância das arquibancadas); céu das
  capturas (Compatibility) é mais lavado que no Forward+ do desktop;
  sem crowd nas arquibancadas (futuro: MultiMesh de silhuetas).

## 9. Reaproveitamento da base 2.5D (avaliação honesta)

Reaproveitado de verdade: **fórmulas e números medidos** (fórmula de
knockback do gênero, hitstun `0,4·KB−1`, ângulo Sakurai, shieldstun/
pushback/quebra, taxas de Essência, DI 9,74°, pesos e velocidades dos
dois papéis convertidos de px/s para m/s, frame data de referência dos
golpes, investida do Bruto como especial do Knight), **identidades**
(Knight pesado × Rogue leve), **desenho da CPU** (reação/erro/escudo/
recovery), **regras de partida** (stocks, decisão por tempo), modelos
e biblioteca de clips KayKit, e o método de validação (Smoke headless
+ capturas). O decaimento do lançamento foi reduzido (102→62 u/s²)
para manter a faixa de KO na arena maior — documentado em
`CombatMath3D.gd`.

Código novo: movimento 3D, arena, câmeras, hitboxes/projétil 3D,
anti-camper, HUD e input — nada da máquina de estados 2D foi copiado.
Em termos práticos: ~70% do **conhecimento de tuning** veio da base
2.5D; ~15–20% do **código** é porte direto (a matemática). O restante
foi reconstruído para o espaço 3D, como o documento mestre previa.

## 10. Passe de acabamento visual (v2) — resposta ao julgamento do Breno

Julgamento do Breno sobre a fase 2 (2026-12-14 13:00 -03): "muito
simples e com pouco acabamento, sem falar na textura" — abaixo das
referências dele e do padrão visual exigido (detalhe modelado, PBR
de verdade, coesão). Este passe refez texturas, detalhe modelado,
estátuas, estandartes, público, céu e luz, **sem tocar em
jogabilidade nem colisões** (a arte continua vestindo o blockout;
SmokeColiseu segue 34/34). Alvo de riqueza: as referências do Breno
adaptadas à nossa paleta (roxo como acento).

### Diagnóstico da v1 (causas-raiz encontradas)

- Texturas v1: variação de cor por canal aleatório (manchas coloridas
  sem sentido), sem normal map, sem variação de roughness, sem AO —
  aparência de papelão.
- **Bug real encontrado**: o ajuste de ambiente da fase 2 nunca
  aplicou. `VeloraVisuals` procurava o nó `WorldEnvironment` pelo
  nome, mas o nó criado por código se chama `@WorldEnvironment@2`.
  Névoa densa (0,0035) e ambiente claro dos padrões da Arena3D
  lavaram a cena inteira em cinza-azulado. Corrigido: busca por
  classe.
- Geometria simples (caixas sem chanfro/moldura), estátuas pequenas e
  distantes, céu plano.

### Antes/depois por item

**1. Texturas PBR de verdade.** Gerador reescrito
(`tools/velora/make_textures.py`, numpy+PIL): cada conjunto nasce de
um height-field do qual derivam normal (Sobel, OpenGL), AO de
cavidade, roughness com variação e desgaste de borda por curvatura;
ORM empacotado (R=AO, G=Rough, B=Metal). Conjuntos: pedra e pedra
escura 1024 (blocos ashlar com chanfro por bloco, rachaduras, veios
de cristal sutis), piso arruinado 1024 (lajes quebradas com terra
nas juntas), metal 512 (martelado, desgaste de borda, ferrugem
discreta), madeira 512, brasas 256 (emissivo nas rachaduras).
Hero pieces com bake real no Blender (high→low, UV único):
**plataforma 2048** (high = plano subdividido deslocado pelo
height-field: lajes 4×4 + runa esculpida — bake de normal + AO;
runa emissiva), **estátuas 1024** e **pedestal 512** (bake de
cor/normal/AO/roughness a partir de high com subsurf+displace).
Imports Godot corrigidos: compressão VRAM + mipmaps + flag de
normal map (antes: lossless sem mipmaps).

**2. Detalhe modelado.** Plataforma: 3 cornijas em degrau, painéis
laterais recuados, canal luminoso na borda, clusters de cristal nos
cantos. Arquibancadas: balaustrada com 21 balaústres, 5 fileiras
inferiores + escadas laterais, passeio, 4 fileiras superiores,
parede com 3 arcos de aduelas + nichos escuros, arcada superior com
5 arcos, cornijas e torres de canto com capitel piramidal e cristal.
Piso inferior: 110 escombros em 5 variantes (bloco com jitter, laje
inclinada, tambor canelado, bloco com cristal, canto em L). Pilares
quebrados em 2 variantes (caneluras, topo irregular, capitel em pé
ou caído, tambores caídos). Ilhas com 3 camadas de rocha + arco em
ruína + lascas penduradas. Anel com placas de arco e cristais nas
pontas. Pedestal de refúgio: bases em degrau, fuste canelado (16
caneluras), colares, capitel 3,5×3,5 (topo visual = topo da
colisão), aro luminoso e cristais laterais. Chanfros + weighted
normals em toda a marcenaria de pedra; UV por projeção cúbica
(densidade de texel consistente ~0,5 m por bloco).

**3. Estátuas.** Novo passe Sculta (duas variantes: cajado e
espada): capuz em cúpula com rosto em sombra sob a aba, 8 dobras do
manto modeladas, braços em dois segmentos com mãos no cajado/espada
ponta-para-baixo, cinto com fivela, base em 2 degraus, gema/pomo de
cristal emissivos. Escala 2,0 (≈6,8 m) sobre o passeio das
arquibancadas, alternando cajado/espada — presença de monumento
entre o público, como nas referências.

**4. Estandartes.** Três brasões desenhados (512×768, tecido com
trama, dobras e desgaste): **Aldric** (farol dourado sobre marinho),
**Varn** (ponte de três arcos + espada quebrada sobre vermelho),
**Brynjar** (urso rampante branco sobre azul-escuro). Distribuídos
em rodízio nos 8 estandartes, escala 3,0 (≈4,8×6,9 m de pano).

**5. Público.** 1.090 espectadores instanciados (2 MultiMesh: corpos
com paleta de roupas + cabeças com tons de pele; balanço sutil por
shader com fase por instância; sem sombra projetada). Fileiras
espelham a geometria das arquibancadas, com exclusão ao redor das
estátuas. Desligável via ProjectSettings `velora/crowd_enabled`
(padrão ligado) — custo: 2 draw calls.

**6. Céu e luz.** Céu com shader próprio: gradiente crepuscular
índigo→violeta→âmbar quente no azimute da lua, disco+halo de lua
(alinhado à MoonLight), estrelas fracas com cintilação, nuvens fbm
em deriva lenta. Névoa fina e escura (0,0009) com
`fog_sky_affect` 0,3. Luz rebalanceada: lua 1,55 fria, ambiente do
céu 0,68, preenchimento 0,35, **rim violeta 0,6 novo** (recorte dos
lutadores e estátuas), spot central 0,95, braseiros 2,4 com flicker,
cristais 2,6. Glow 0,55/1,15. **12 luzes dinâmicas** no total (era
11; +1 rim, documentado). Exportação GLTF separada com texturas
externas compartilhadas em `assets/tex/` (sem duplicar textura por
peça na VRAM).

### Pipeline por peça (v2)

| Peça | Pipeline |
|---|---|
| Plataforma | Blender: laje+3 cornijas+painéis+canal luminoso+cristais de canto; placa do topo 2048 com bake normal/AO de high deslocado por height-field |
| Piso inferior | Blender: disco r=38 + 110 escombros (5 variantes) unidos |
| Arquibancada ×12 | Blender: balaustrada, 9 fileiras, escadas, arcos de aduelas, nichos, torres — 1 mesh de pedra + 1 de nichos por seção |
| Estátuas ×6 | Sculta v2 (capuz, dobras, mãos, cajado/espada) → Blender: UV único + bake cor/normal/AO/rough 1024 |
| Estandartes ×8 | Blender (mastro+finais de metal+pano) + shader Godot com 3 brasões em rodízio |
| Braseiros ×4 | Sculta v2 (tripé, banda com rebites, alças) + brasas PBR emissivas; fogo GPUParticles3D + luz com flicker |
| Cristais | Sculta (facetado) → Blender emissivo; 4 grandes com luz, 4 médios, 80 pequenos MultiMesh |
| Pilares ×4 | Blender, 2 variantes caneladas com topo quebrado |
| Ilhas ×5 / Anel | Blender: camadas de rocha + arco + lascas / toro com placas e cristais |
| Pedestal ×4 | Blender: fuste canelado + bake 512 (cor da pedra fina) |
| Público | Blender: corpo+cabeça low-poly → 2 MultiMesh com shader de balanço |

Fontes editáveis atualizadas em `tools/velora/` (Sculta, gerador de
texturas, `build_velora.py`, height-fields `.npy`, `velora.blend`).

### Performance (medido na cena de captura, 1280×720)

| Métrica | Fase 2 (v1) | Passe v2 | Orçamento |
|---|---|---|---|
| Draw calls | 480 | **447** | ≤ ~550 |
| Objetos | 702 | 660 | — |
| Primitivas | 88.794 | 422.010 | — |
| Luzes dinâmicas | 11 | 12 | documentado |
| VRAM de texturas (estimativa) | — | **≈48 MB** | — |
| Instâncias de público | 0 | 1.090 (2 draw calls) | — |

Draw calls caíram apesar do detalhe (meshes unidos + MultiMesh +
texturas compartilhadas). Primitivas subiram (público + detalhe
modelado); em GPU móvel o gargalo típico é draw call, não vértice —
FPS no moto g04s segue para o teste do Breno (roteiro §5). LOD por
`visibility_range` mantido nas peças grandes; sombra desligada em
público/cristais pequenos/estandartes/ilhas/anel para conter o
passe de sombras.

### Validação do passe v2

- Import headless: **0 erros**. SmokeColiseu: **34/34 PASS,
  failures=0** (colisões intactas).
- Capturas: mesmos 10 ângulos sobrescritos em
  `docs/coliseu-captures/` + 2 closes novos
  (`11-estatua-close.png`, `12-plataforma-textura-close.png`).
  Inspecionadas: lutadores legíveis, borda da plataforma
  inconfundível, roxo como acento, estátuas e público presentes.
- Bugs encontrados e corrigidos no caminho (evidência no código):
  busca do WorldEnvironment por classe (o tuning da fase 2 nunca
  aplicava); AO de bake por auto-oclusão do high (selected-to-active
  escurecia tudo); roughness da plataforma lido do canal errado do
  ORM; alvo de bake com material único por slot + recarga das
  texturas compartilhadas antes do export (um bake chegou a
  sobrescrever a textura da pedra).

### Limites restantes (honesto)

- Capturas em Compatibility/opengl3; no desktop (Forward+) o céu e
  o glow rendem mais ricos — julgamento final é no editor do Breno.
- Público é low-poly simples (corpos de caixas chanfradas); de perto
  lê como bonecos, de longe como multidão — adequado ao orçamento.
- Estátuas continuam estilizadas (sem escultura fina de rosto/mãos);
  a presença vem de escala, silhueta, sombra do capuz e gema.
- Veios de cristal da pedra são sutis no albedo (emissivo de veio
  existe como mapa, mas não está ligado aos materiais de pedra).
- FPS no moto g04s e sensação/tontura: pendentes do teste do Breno.

## 11. Auditoria contra a Biblioteca de Golpes + Espadachim Colossal

Ordem do Breno (2026-12-14 15:31): com base na
`docs/biblioteca-de-golpes.md`, ver o que já tem e o que precisa ter;
o que foi planejado e não bate com a biblioteca, apaga; o que falta
de movimentação, cria na biblioteca; em seguida, configurar —
completar o template universal e construir o Espadachim Colossal
sobre ele.

### 11.1 Tabela da auditoria (slot × Coliseu hoje × plano do espadachim)

| Slot da biblioteca | Coliseu hoje | Espadachim (plano) | Veredito |
|---|---|---|---|
| Andar / correr | Tem (magnitude do analógico) | Arrasta a lâmina / espada no ombro | TEM (identidade a animar) |
| Freio de arrasto | Só fricção, sem estado/FX | Freia arrastando a lâmina (faíscas) | FALTA |
| Pulo | Tem (buffer + coyote) | Comum pesado | TEM |
| Pulo duplo | Tem (genérico) | Joga a espada pra cima, peso carrega, hitbox ascendente | TEM (identidade a fazer) |
| Queda rápida | Não tem ("sem baixo no 3D", limite antigo) | Queda pesada | FALTA |
| Dash frente/trás | Tem, **com intangibilidade** | Investida de ombro que atordoa | CONFLITA (biblioteca: dash sem intangibilidade; quem tem é a esquiva) |
| Dash aéreo | Tem (1 por tempo no ar, com intangibilidade) | Ombro aéreo, cola de combo | CONFLITA (idem) |
| Esquiva rolamento | Não tem | Rolamento de ombro pesado | FALTA |
| Esquiva no lugar | Não tem | — | FALTA |
| Esquiva aérea | Misturada no dash aéreo | Deriva com guarda de espada | FALTA (separar do dash) |
| Defesa (escudo) | Tem (HP 50, só chão) | Reverência direcional (muralha frontal) | TEM (alinhar HP ao template: 100) |
| Parry | Não tem | Cravar a espada no instante | FALTA |
| Agarrar a borda | Não tem | Uma mão na borda, espada na outra | FALTA |
| Levantar do chão / tech | Parcial (landlag 0,15 s) | Erguer-se apoiado na espada | FALTA |
| Agarrão + socos + 4 arremessos | Não tem | Uma mão na gola, rival pendurado | FALTA |
| Provocação | Não tem (nem botão) | Cravar a espada e reverenciar | FALTA |
| Combo fraco □□□ | Só 1 golpe leve | Varredura → corte de cima → giro | FALTA |
| Fracos direcionais (→↑↓) | Não tem | Empurrão de lâmina / corte ascendente / varredura baixa | FALTA |
| Fortes direcionais c/ carga | Pesado único, sem direção/carga | Machadada com atraso / corte ascendente / giro 360° | FALTA |
| Ataque de dash | Não tem | Corte saindo do ombro | FALTA |
| Especiais ×4 | Só neutro (Knight = investida do Bruto; Rogue = flecha) | Corte carregável / investida arrastando / salto cortante / onda plantada | FALTA + CONFLITA (Bruto) |
| Aéreos ×5 + forte | Mesmos dados do chão | Giro / corte de cima / costas / ascendente / mergulho com onda | FALTA |
| Combos 1–10 | Sem cadeias/cancelamentos | — | FALTA |
| %/KB/hitstun/DI | Tem (fórmulas da base 2.5D) | — | TEM |
| Essência/Despertado | Tem (×1,5, dourado) | Lâmina acende em cristal; onda colossal | TEM (identidade a fazer) |
| Armadura/postura | Não tem | Armadura nos frames ativos dos smashes | FALTA |
| Fortes destroem projéteis | Só a investida Despertada do Bruto | Cortes fortes apagam flechas | FALTA (regra criada na biblioteca §5) |
| Botões (gamepad) | Especial=RB, Dash=B | — | CONFLITA (biblioteca: Especial=B/○, Dash=RB/R1, Agarrão=LT) |
| Perfil Bruto (Knight de teste) | Seleção Knight × Rogue | Espadachim é o teste 1 | CONFLITA → **apagado da seleção** |

### 11.2 O que foi apagado (CONFLITA)

- **Perfil Bruto aposentado:** o Knight genérico (especial = investida
  de ombro do Bruto) sai da seleção do Coliseu. O Espadachim Colossal
  é o personagem de teste 1 (mesmo rig Knight + espada colossal). O
  histórico do Bruto permanece nos relatórios antigos (nada apagado
  dos docs).
- **Intangibilidade do dash:** removida. Dash é investida/movimento;
  invencibilidade é das esquivas (rolamento, no lugar, aérea), como
  manda a biblioteca §2.
- **Mapa de botões antigo:** remapeado para a biblioteca §1
  (Especial ○/B, Dash R1/RB, Defesa L1/LB, Agarrão L2/LT/U,
  Provocação T/clique analógico esquerdo). HUD de ajuda e §3 deste
  relatório atualizados.
- **Escudo HP 50:** alinhado ao template (100), com dreno por dano.
- **Limite "sem fast fall":** superado — a biblioteca define ↓ no 3D
  como puxar o analógico pra baixo da tela; queda rápida implementada.

### 11.3 O que foi criado na biblioteca (FALTA de regra)

- §1: botão de **provocação** (T / clique analógico esquerdo) e a
  **leitura de direção no 3D** (cima/baixo em espaço de tela;
  frente/trás em relação ao olhar do lutador).
- §2: dash explicitado **sem intangibilidade**; queda rápida com
  comando no 3D; parry com **janela de 4 frames** e atordoamento do
  atacante; borda ocupada rejeita segundo lutador no mesmo ponto;
  vítima de agarrão escapa com mash.
- §4: cancelamento forte→especial esclarecido (**só com o
  Despertado armado**); smash que lança pra cima aceita
  cancelamento de pulo (Combo 6).
- §5: **classes de golpe** (fracos × fortes) e a regra **golpes
  fortes destroem projéteis fracos**; armadura refinada (só frames
  ativos, só contra fracos; fortes interrompem); **carga** dos
  smashes (segurar △, até ~60f, ×1,4; carga não se guarda).
- `moves_template.json` v2: campos `power_class`, carga, tempos de
  esquiva/borda/levantar/parry/agarrão e rotas de combo — o
  template que o jogo lê.

### 11.4 Decisões de combate travadas (Breno ajusta depois)

- Especial de baixo do espadachim: **onda de choque plantada**
  (espada cravada, onda dos dois lados).
- Corte carregável (especial neutro): **anda devagar carregando,
  sem guardar carga**.
- **Golpes fortes destroem projéteis** no ar.
- **Armadura só nos frames ativos e só contra golpes fracos**
  (fortes interrompem).
- **Parry = janela de 4 frames** ao ativar a defesa.

### 11.5 O que foi configurado (template completo + Espadachim Colossal)

**Template universal no código** (`Fighter3D` orientado a dados:
`moves_template.json` + ficha por personagem em
`Coliseu3D/data/espadachim.json` / `arqueiro.json`; tempos em frames
convertidos na carga). Sistemas implementados para todos os
personagens:

- Esquivas: rolamento (defesa+direção), no lugar (defesa+baixo),
  aérea (1 por tempo no ar), com invencibilidade do template.
- Borda: agarrar plataforma e refúgios, intangibilidade inicial,
  ocupação por ponto, 4 subidas (normal, rolando, pulando,
  atacando) + soltar para baixo.
- Knockdown/tech: tech ao tocar o chão (defesa/dash na janela),
  levantar normal/rolando/atacando.
- Parry: janela de 4f ao ativar a defesa; aparar golpe corpo a
  corpo atordoa o atacante (26f) e abre contra-ataque; aparar
  projétil o destrói.
- Freio de arrasto (SKID) ao parar de correr; queda rápida (↓).
- Agarrão completo: agarrar (vence escudo), socos, 4 arremessos,
  vítima escapa com mash; tempo de segurar escala com o %.
- Cadeias Combo 1–10: cancelamentos fraco→fraco/forte/especial/
  agarrão, forte→especial só com Despertado, smash pra cima aceita
  pulo; cadeia só continua ao conectar; buffer de entrada 12f,
  janela de cancelamento 14f. Elos pesados só fecham com % (a
  vítima escapa entre elos em % baixo — regra da biblioteca).
- Armadura nos frames ativos contra fracos; fortes interrompem.
  Golpes fortes destroem projéteis fracos. Carga de smash
  (segurar △ até 60f, ×1,4; sem guardar carga; escudo cancela).
- Essência/Despertado mantidos (×1,5 no próximo especial).

**Espadachim Colossal** (personagem de teste 1): rig Knight +
espada colossal nova modelada no Blender
(`tools/espadachim/build_sword.py` → `Coliseu3D/assets/espada_colossal.glb`:
lâmina larga de duas mãos com fio central, guarda larga com pontas
de latão, cabo de couro, pomo de latão, cristais de Ressonância
ocultos para o Despertado; PBR com texturas próprias). Identidade
implementada:

- Andar arrastando a lâmina (faíscas na ponta), correr com a espada
  no ombro.
- **Escudo de reverência direcional**: espada cravada à frente,
  um joelho no chão, cabeça abaixada — bloqueia frente/projéteis,
  vulnerável atrás; entra em 12f, sai em 14f; soltar com forte vira
  corte ascendente (usmash); quebra = espada arrancada, dois
  joelhos até o atordoamento acabar.
- Pulo duplo jogando a espada pra cima (hitbox ascendente, 7 de
  dano).
- **Dash de ombro** frente/trás/aéreo (1 aéreo por tempo no ar):
  6 de dano + atordoamento (+18f de hitstun), armadura contra
  fracos.
- Machadada (fsmash) com **atraso de chefão** (pausa de 6f no
  alto), rachadura no chão (textura de impacto) + poeira; mergulho (dair) com
  onda no pouso; levantar apoiado na espada cravada; provocação
  crava e reverencia.
- Especiais: corte carregável (anda devagar carregando; carga
  cheia dá armadura), investida arrastando (faíscas, atravessa
  projéteis com carga), salto cortante (recuperação), onda
  plantada (dois lados, armadura).
- Despertado: cristais acendem na lâmina; próximo especial neutro
  vira **onda colossal** rente ao chão (16 ×1,5 = 24).
- FX do peso: hitstop 6–10f nos fortes, poeira e rachadura em
  slams/pouso, rastro da lâmina, faíscas do arrasto.
- Seleção: **1 = Espadachim Colossal, 2 = Arqueiro** (CPU joga com
  ambos; overlay de seleção durante a contagem).

### 11.6 Ficha de números do Espadachim (calibragem tanque competitivo)

| Atributo | Espadachim | Arqueiro (referência) |
|---|---|---|
| Peso | **2,9** (máximo do elenco) | 1,5 |
| Corrida | 4,3 m/s (~0,75× do Knight antigo) | 7,9 m/s |
| Andar / aéreo | 2,0 / 3,6 m/s | 3,4 / 6,4 m/s |
| Pulo / pulo duplo | 8,25 / 7,98 | 9,35 / 9,08 |
| Gravidade / queda máx. | 25,5 / 11,5 (rápida ×1,7) | 23,65 / 10,45 |
| Dash | 10,5 m/s, 16f, ombro com hitbox | 13,0 m/s, 10f, sem hitbox |
| Escudo | 100 HP, entra 12f, sai 14f, **direcional** | 100 HP, entra 5f, sai 7f |
| Jab □□□ | 9/10/11f, 4+4+7 = 15 | 5/6/8f, 3+3+4 = 10 |
| fsmash | 24f, 22 de dano, **KO a 75% do centro** (sobrevive a 60%) | flecha carregável 13 |
| usmash / dsmash | 20f/19 · 19f/17 | flecha pra cima / giro |
| Aéreo forte | 16f, 16 de dano, armadura | 12f, 10 |
| Especial neutro | corte carregável 12 (×1,6 cheio) → onda 24 Despertado | flecha 8 (mira FP) |
| Especial lado | investida arrastando 11+6 | tiro com salto |
| Especial cima | salto cortante 13 | salto + flecha pra baixo |
| Especial baixo | onda plantada 14 (armadura) | flecha de recuo |
| Arremessos | frente: slam com quique · baixo: cravar + onda | 7/7/6/8 |

Startups ~1,5× os do arqueiro; combo □□□ completo a 0%; elos
pesados (jab→fsmash, dash attack→fsmash, fair→aéreo forte) fecham
a partir de ~20–40% (antes disso a vítima escapa — por desenho).

### 11.7 Validação (Parte 2)

- Import headless: **0 erros**.
- **SmokeColiseu expandido: 74/74 PASS, failures=0** — cobertura
  anterior mantida (matemática, movimento, câmeras, mira FP,
  anti-camper, refúgio, CPU, fim de partida) + nova: freio,
  queda rápida (13,7 m/s), thrust do pulo duplo (7%), dash de ombro
  atordoa, reverência bloqueia flecha pela frente e apanha por
  trás, 3 esquivas com invencibilidade, parry atordoa e abre
  contra-ataque, borda (agarrar + ocupação + 4 subidas), tech,
  knockdown → levantar atacando, agarrão/soco/arremesso/mash,
  combos 1/2/5/10 conectam em sequência, armadura (fraco não
  interrompe, forte interrompe), forte destrói flecha, fsmash KO
  a 75% e sobrevive a 60%, smash carregado 26,4 > 22, Despertado
  onda 24 (=16×1,5), CPU espadachim se recupera pela borda.
- Capturas novas 13–18 em `docs/coliseu-captures/` (seleção,
  reverência, pulo duplo, dash de ombro, machadada com rachadura,
  Despertado), inspecionadas visualmente.

### 11.8 Limites honestos (Parte 2)

- **Animação é adaptação, não animação própria final:** clipes
  KayKit reaproveitados por slot + poses procedurais de identidade
  (reverência, arrasto, ombro, thrust, levantar apoiado) aplicadas
  sobre o esqueleto. O peso final da espada (inércia, follow-
  through) pede animação dedicada por golpe — etapa futura.
- O escudo de reverência usa a espada cravada como muralha visual;
  a regra direcional é por hemisfério frontal (~100°), não por
  colisão fina da lâmina.
- CPU usa os sistemas novos (borda, tech, parry, agarrão, cadeias
  simples), mas sem leitura de DI avançada nem combos longos.
- Sensação (peso do tanque, janela de parry, altura do KO) só o
  teste do Breno no editor valida; números acima são o ponto de
  partida medido, não o veredito.
