# Eden Fight — Documento Mestre

*Visão fechada em 2026-12-14, em conversa de planejamento com o Breno. Este documento é a fonte da verdade do jogo: o que ele é, como se joga, e o que vem a seguir. Foco atual: o modo de luta.*

## 1. O jogo em uma frase

Eden Fight é o jogo de luta competitivo do universo **EIDEN**: duelos ritualizados em arenas 3D onde o combate do Smash Bros (dano em %, knockback, ring-out, stocks) encontra os objetivos dos grandes jogos competitivos (roubar o estandarte, plantar o cristal), decidindo quem governa o continente nos **Jogos de Velora**.

Não é uma cópia do Smash. É um jogo próprio que pega a essência dele — % de dano, knockback, agarrões, luta aérea — e a coloca num estilo novo: arena 3D fechada, objetivos de equipe e um sistema de competição com história por trás.

## 2. Universo e ficção

- **Fonte:** o livro mestre **EIDEN** (história, raças, classes, cidades, fontes de Ressonância). Tudo no jogo nasce dele.
- **Velora:** cidade autônoma semelhante ao Vaticano, governada pelos **cinco sábios** (os Cinco do livro) — guardiões da magia e da ordem, imparciais, sem criar leis. Nenhum governante manda em Velora.
- **Os Jogos de Velora:** em vez de eleições, a cada 4 anos os candidatos de cada nação duelam; o vencedor governa sua região. Os campeões regionais se enfrentam na competição continental, e o campeão geral comanda o continente.
- **Combate ritual, não-letal:** derrota é cair da plataforma. Os sábios ressuscitam/reiniciam os lutadores — é daí que vêm stocks e respawn. Kills são glória (hall da fama), nunca o critério de vitória.
- **Ressonância = Essência:** a energia do mundo enche a barra do lutador; cheia, o próximo especial vira **Despertado** (×1.5, modelo dourado).
- **Casas e guildas:** as cinco casas nobres (Aldric, Mirella, Varn, Sora, Brynjar) têm brasões e lemas prontos — são os times, com estandartes literais. As guildas e escolas (Cortadores, Vigias, Mergulhadores, Instituto da Aurora Cinza, Academias Militares) formam os campeões.

## 3. Combate (a identidade)

O combate é o mesmo em todos os modos — é a assinatura do jogo:

- **% de dano e knockback:** quanto maior o %, mais longe o lutador voa. Cair da plataforma = perde um stock.
- **Movimento 3D livre** na arena: correr, pular, dash, lutar no ar. Sem câmera fixa de plataforma.
- **Ataques:** leve, pesado, especial de personagem, agarrão, escudo. Hitstun derivado do knockback, DI, staleness — as regras do gênero, medidas e ajustadas na base 2.5D.
- **Manoplas:** artefatos de Ressonância pegos na arena. Não mudam a identidade do personagem — concedem **uma habilidade extra** enquanto equipadas (dash soco, teleporte, barreira de escudo...). Carrega 2, usa 1 por vez, troca com animação punível. Tudo tem **cooldown e durabilidade**: usar na hora errada abre a janela do rival. A manopla compensa fraqueza ou amplifica força (arqueiro + manopla de soco pra sobreviver no corpo a corpo).
- **Papéis nascem do sistema,** não de classes travadas: defensor, aprisionador (raízes/armadilhas), assassino/corredor, escolta — combinando personagem + manoplas + posição.

## 4. A arena: o coliseu

- **Plataforma principal** no chão da arena (estilo torneio de artes marciais): o palco do duelo.
- **Chão da derrota** ao redor: tocar = perde stock, os sábios trazem de volta.
- **Refúgios:** pedras caídas, arquibancadas, telhados — onde o lutador lançado pode pousar, respirar e reorganizar cooldowns em vez de morrer direto. Refúgios têm integridade e quebram.
- **Anti-camper:** fora da plataforma principal, após ~3s de graça, o % do lutador sobe (acelerando). Ficar fora é cálculo temporário, não esconderijo.
- **Arenas com dono:** cada região tem sua arena-casa (Ponte Nova sobre o rio, Cabo Frio no gelo, Buraco Fundo subterrâneo...). O grande coliseu de Velora recebe as finais continentais.

## 5. Modos de luta (foco atual)

Um combate, vários objetivos. Lançamento com 2–3 modos para não dividir a população:

1. **Duelo de Candidatos (1v1)** — stocks, o duelo literal pelo governo. Também serve como modo de treino/escola.
2. **Roubo do Coração (2v2/3v3) — modo principal ranqueado.** Cada equipe guarda seu Coração/estandarte na sua Raiz. Roubar o do rival e trazer pra sua Raiz (com o seu em casa) = 1 ponto. **Primeiro a 3 vence.** Carregador lançado derruba o Coração (ele pousa na plataforma ou num refúgio, com timer de retorno). Ataque e defesa ao mesmo tempo; kills só contam pro hall da fama.
3. **Plantar o Cristal (equipes, rounds)** — plantar um cristal de Ressonância instável na zona rival (canalização interrompida por lançamento), ele cristaliza e estilhaça a área se não for desarmado. Rounds curtos, troca de lados, Essência comprando manoplas entre rounds.

Futuro (mesmo sistema, fora do foco agora): Simulação do Golpe (Battle Royale histórico), jogos de carta regionais, outros spin-offs do universo.

## 6. Câmeras — dinâmicas, sem tontura

O problema a evitar: câmera perto demais + movimento rápido demais = tontura e tela ilegível (a queixa do Breno com Marvel Rivals). O sistema tem **4 níveis**, com zoom manual dentro de cada um:

- **Nível 1 — Arena (longe):** enquadra a plataforma inteira e todos os lutadores. Padrão dos modos de equipe; o objetivo sempre visível.
- **Nível 2 — Dinâmica (média):** segue a ação e afasta conforme os lutadores se espalham. Padrão do duelo.
- **Nível 3 — Sobre o ombro (perto):** terceira pessoa próxima, órbita suave, trava suave no rival. Para quem quer precisão.
- **Nível 4 — Primeira pessoa (mira):** segurar mira com personagem de projétil (arqueiro). Soltou, volta.

**Regras anti-tontura (obrigatórias):**

- Interpolação suave em tudo — nenhuma rotação instantânea, velocidade angular com teto.
- Durante knockback, a câmera **mantém a orientação** e desliza para o meio da ação; nunca gira atrás do lutador voando.
- FOV largo por padrão (75) e ajustável; shake desligado por padrão.
- Indicadores de rival fora da tela nos níveis 2–4; objetivo sempre marcado.
- Padrão de fábrica = nível mais legível (1 ou 2). Quem não é competitivo joga confortável; quem é, aproxima.

## 7. Personagens (produção depois do sistema)

Fórmula: **raça × classe × guilda/escola**, tudo do livro.

- Raças: Humanos (adaptáveis), Sibilantes (floresta/audição), Túneis (subterrâneo/resistência), Ressonantes (emoções que ecoam — aura por proximidade), Cársticos (rocha, quase sem dor).
- Classes: Cortador, Vigia, Mergulhador, Jardineiro, Moldador, Portador, Soprador, Lanterna, Costureiro, Bruxo do Sal, Escutador, Condutor, Ferreiro de Campo.
- Cada personagem: identidade própria (corpo, especiais, ritmo), kit base compartilhado (mesmos comandos e física), manoplas por cima.
- **Template universal (regra do Breno):** todos os personagens têm basicamente o mesmo sistema de golpes — mesmos comandos e slots da `docs/biblioteca-de-golpes.md`; o que muda é a animação, os números e o efeito de cada especial. Personagem novo preenche a biblioteca, não cria sistema.
- **Primeiro personagem de teste: o Espadachim Colossal** — tanque de espada gigante de duas mãos que se sente pesada (referências de sensação: Guts, Cloud, Pyramid Head). Escudo-reverência direcional (espada cravada, um joelho no chão, muralha frontal), pulo duplo jogando a espada pra cima, dash de ombro que atordoa, machadada com atraso de chefão, mergulho de espada com onda, Despertado como fase 2 (lâmina em cristal). Calibragem: tanque forte e lento, mas competitivo — não é chefão. Ficha de números no relatório do Coliseu §11.
- Produção final (modelo/arte) começa quando o Breno planejar os personagens. Até lá, corpos de teste sobre o template (Espadachim Colossal e Arqueiro).

## 8. O que já existe (base 2.5D verificada)

Migração Godot 4.7, personagens 3D, combate do gênero funcionando com números medidos (launch, hitstun, DI, escudo, agarrão, ledges), Essência, CPU oponente, ferramentas de laboratório (hitbox viewer, frame data), 4 branches no GitHub com testes verdes (SmokeM1 28/28, M2 51/51, M3 62/62, Mec 29/29). O sistema de luta está ~90% desenhado e medido; o passo atual é levá-lo ao **espaço 3D com câmeras novas** — reaproveitando fórmulas, frame data e estrutura, reconstruindo movimento, arena e câmeras.

## 9. Protótipo atual — Coliseu 3D (jogabilidade + câmeras)

Escopo: blockout do coliseu (plataforma + chão da derrota + refúgios), movimento e combate 3D (%/knockback/ring-out/respawn), sistema de câmeras de 4 níveis com zoom e regras anti-tontura, arqueiro com mira em primeira pessoa, CPU oponente, anti-camper por % fora da plataforma. **Atualização S0.6 (2026-12-14):** template universal da Biblioteca de Golpes completo no Coliseu (esquivas, borda, tech, parry, agarrão, combos 1–10, armadura) e o **Espadachim Colossal** construído sobre ele como personagem de teste 1 (espada modelada no Blender, escudo de reverência direcional, dash de ombro, onda colossal) — auditoria, números e validação (SmokeColiseu 74/74) no relatório do Coliseu §11.

**Critérios de sucesso (julgamento do Breno no controle):**

1. Mover, pular e lutar em 3D é gostoso e legível.
2. Nenhum nível de câmera dá tontura; dá pra entender o que está acontecendo na tela.
3. Ser lançado e se recuperar num refúgio cria momentos de virada.
4. A mira em primeira pessoa do arqueiro funciona sem quebrar o ritmo.
5. O anti-camper força voltar pra plataforma sem punir quem só foi respirar.

## 10. Rumo à Steam

S0 sistema sólido (feito na base 2.5D) → **S0.5 coliseu 3D + câmeras (agora)** → S1 personagem próprio 1 → S2 arenas → S3 jogo local completo (menus, áudio, CPU, saves) → S4 exportação → S5 Steamworks (taxa US$100 perto do S3) → S6 página "Em breve" → S7 lançamento. Netcode e temporadas ranqueadas (ciclo de 4 anos dos Jogos) entram depois do núcleo local provado.
