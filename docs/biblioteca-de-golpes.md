# Biblioteca de Golpes — Eden Fight

*Arquivo obrigatório do projeto. Esta é a biblioteca geral de golpes: a base universal de movimentação e combate sobre a qual todos os personagens são construídos. Regra do Breno (2026-12-14): todos os personagens têm basicamente o mesmo sistema de golpes — mesmos comandos, mesmos slots; o que muda é a animação, os números e o efeito de cada especial. Personagem novo não cria sistema novo: ele preenche esta biblioteca.*

## 1. Botões (controle)

| Botão (PlayStation / Xbox) | Teclado | Função |
|---|---|---|
| □ / X | J | **Ataque Fraco** |
| △ / Y | K | **Ataque Forte** |
| ○ / B | L | **Especial** |
| ✕ / A | Espaço | **Pulo** (aperte de novo no ar = pulo duplo) |
| R1 / RB | Shift | **Dash** (direção do analógico; no ar = dash aéreo) |
| L1 / LB | I | **Defesa** (escudo; no instante do golpe = **parry**) |
| L2 / LT | U | **Agarrão** |
| R2 / RT | Botão direito do mouse | **Mira** (primeira pessoa, personagens de projétil) |
| Analógico esquerdo | WASD | Mover / direção dos golpes (↑ ↓ →) |
| Analógico direito | Mouse | Câmera (níveis 3–4) |
| Clique analógico esquerdo | T | **Provocação** |
| — | C / roda do mouse | Trocar nível de câmera / zoom |

**Leitura de direção no 3D:** a direção do golpe é lida no espaço da tela (analógico): **cima** = empurrar o analógico pra longe da câmera; **baixo** = puxar pra perto da câmera; **frente/trás** = em relação ao olhar do lutador (frente = pra onde ele olha, trás = o oposto). No chão, trás + golpe vira o lutador e executa a versão de frente; no ar, trás tem golpe próprio.

## 2. Movimentação base (todos os personagens)

| Movimento | Comando | Regra universal |
|---|---|---|
| Andar | Analógico leve | Velocidade por personagem |
| Correr | Analógico até o fim | Velocidade por personagem; freio de arrasto ao parar |
| Pulo | ✕ | Altura por personagem |
| Pulo duplo | ✕ no ar | Segundo impulso; **a animação é do personagem** (espadachim levanta a espada, lutador de corrente joga a corrente) |
| Queda rápida | ↓ no ar (puxar o analógico pra baixo da tela) | Acelera a queda; peso por personagem |
| Dash frente/trás | R1 + direção | Investida curta **sem intangibilidade** (quem tem invencibilidade é a esquiva); no ar, 1 por tempo no ar |
| Dash aéreo | R1 no ar | Cola de combo; acertou, abre o próximo golpe |
| Esquiva (rolamento) | L1 + direção | Invencível por instantes; distância por personagem |
| Esquiva no lugar | L1 + ↓ | Invencível sem sair do lugar |
| Esquiva aérea | L1 no ar | Deriva curta invencível; 1 por tempo no ar |
| Defesa (escudo) | Segurar L1 | Bloqueia golpes; tem vida própria; quebra = vulnerável |
| Parry | L1 no instante do golpe | Janela de **4 frames** ao ativar a defesa; aparar atordoa o atacante e abre contra-ataque (△) |
| Agarrar a borda | Encostar na borda caindo | Uma mão na borda; sobe normal, rolando, pulando ou atacando; borda ocupada não aceita outro lutador no mesmo ponto |
| Levantar do chão | Direção / □ ao cair | Levanta, rola ou levanta atacando; tech ao tocar o chão (L1 no instante do pouso) |
| Agarrão | L2 | Alcance curto; socos (□) e 4 arremessos (→ ↑ ↓ ←); a vítima escapa apertando botões/direções (mash) |
| Provocação | T / clique analógico esquerdo | Expressão do personagem; sem efeito de combate |

## 3. Golpes base (todos os personagens)

Direção + botão define o golpe. **Fraco** = rápido e leve. **Forte** = lento e pesado (segurar carrega). **Especial** = identidade do personagem.

### No chão

| Golpe | Comando | Papel |
|---|---|---|
| Combo fraco (cadeia) | □ □ □ | Sequência base; 3º golpe empurra |
| Fraco frente | → □ | Golpe de alcance |
| Fraco cima | ↑ □ | Anti-aéreo |
| Fraco baixo | ↓ □ | Golpe baixo / varredura |
| Forte frente (smash) | → △ (segurar carrega) | Golpe de KO principal |
| Forte cima | ↑ △ | KO pra cima / anti-aéreo forte |
| Forte baixo | ↓ △ | Limpa espaço em volta |
| Ataque de dash | R1 □ | Golpe saindo da investida |
| Especial neutro | ○ | Identidade (projétil, carga, postura...) |
| Especial lateral | → ○ | Identidade (investida, avanço...) |
| Especial cima | ↑ ○ | Recuperação principal |
| Especial baixo | ↓ ○ | Identidade (contra-ataque, onda, armadilha...) |

### No ar

| Golpe | Comando | Papel |
|---|---|---|
| Aéreo neutro | □ | Giro / golpe em volta |
| Aéreo frente | → □ | Golpe principal no ar |
| Aéreo trás | ← □ | Golpe pra trás |
| Aéreo cima | ↑ □ | Corte ascendente |
| Aéreo baixo | ↓ □ | Mergulho / golpe pra baixo |
| Aéreo forte | △ (qualquer direção) | Versão pesada do aéreo da direção |

## 4. Combos (sequências de botões)

Estilo Budokai: sequências fixas que qualquer personagem executa; a animação e o efeito são do personagem.

| Combo | Sequência | O que faz |
|---|---|---|
| **Combo 1 — Cadeia Básica** | □ □ □ | Três fracos; o terceiro empurra o rival |
| **Combo 2 — Lançador** | □ □ △ | Dois fracos e o forte lança o rival pra cima |
| **Combo 3 — Derrubada** | □ □ ↓ △ | Termina derrubando / onda no chão |
| **Combo 4 — Aéreo** | ✕ □ □ △ | Pulo, dois fracos no ar, forte final |
| **Combo 5 — Investida** | R1 □ △ | Dash, fraco, forte |
| **Combo 6 — Perseguição** | □ □ △ ✕ □ △ | Lança, pula atrás, forte aéreo |
| **Combo 7 — Especial** | □ □ ○ | Cancela a cadeia pro especial neutro |
| **Combo 8 — Agarrão** | □ L2 → arremesso | Fraco, agarra, arremessa (→ ↑ ↓ ←) |
| **Combo 9 — Pulo Duplo Aéreo** | ✕ ✕ □ △ | Pulo duplo (animação do personagem), fraco, forte |
| **Combo 10 — Dash Aéreo** | ✕ R1 □ △ | Dash no ar, fraco, forte — a cola de combo |
| **Parry → Contra-ataque** | L1 (no instante) △ | Apara e responde com o forte |
| **Despertado** | ○ com Essência cheia | Próximo especial ×1,5 (identidade do personagem) |

Regras dos combos: a cadeia só continua se o golpe anterior conectar (acertar ou ser defendido); errar o ar encerra a sequência. Janelas de cancelamento: fraco cancela em fraco/forte/especial/agarrão; forte só cancela em especial com o **Despertado armado** (Essência cheia); smash que conecta lançando pra cima aceita cancelamento de pulo (Combo 6). O rival pode escapar com DI e esquiva entre os elos pesados — combo não é prisão.

## 5. Sistemas universais

- **% de dano e knockback:** quanto maior o %, mais longe voa. Cair da plataforma = perde stock.
- **Hitstun** derivado do knockback; **DI** (segurar direção ao ser lançado) muda a trajetória.
- **Essência (Ressonância):** enche batendo e apanhando; cheia, o próximo especial vira **Despertado** (×1,5, visual dourado/cristal).
- **Escudo:** vida própria, pushback ao defender, quebra = vulnerável. **Parry** na janela de 4 frames ao ativar a defesa: aparar atordoa o atacante e o defensor pode contra-atacar.
- **Armadura/postura:** alguns golpes têm armadura **só durante os frames ativos** (nunca na antecipação) e **só contra golpes fracos** — golpes fortes interrompem. Quem tem armadura sofre o % do golpe, mas não sai do golpe.
- **Classes de golpe:** **fracos** (cadeia, tilts, aéreos fracos, projéteis comuns) e **fortes** (smashes, aéreo forte, especiais). **Golpes fortes destroem projéteis fracos ao contato** (a espada apaga a flecha).
- **Carga:** smashes carregam segurando △ (até ~60 frames; dano/KB até ×1,4). Carga não se guarda: soltou o botão, o golpe sai.
- **Anti-camper:** fora da plataforma principal, após 3 s o % sobe.
- **Manoplas:** habilidade extra equipada (sistema próprio; botão de manopla + troca) — não mudam esta biblioteca, somam uma camada.

## 6. Como cada personagem preenche a biblioteca

A base é a mesma; a manifestação é do personagem. Exemplos:

| Slot | Espadachim Colossal | Arqueiro | Lutador de Corrente (exemplo) |
|---|---|---|---|
| Pulo duplo | Joga a espada pra cima; o peso o carrega | Salto giratório leve | Joga a corrente pra cima e se puxa |
| Dash | Investida de ombro que atordoa | Passo rápido lateral | Corrente puxa ele pra frente |
| Combo 1 (□□□) | Varredura → corte de cima → giro | Soco → chute → flecha curta | Corrente gira → puxa → chicotada |
| Forte frente | Machadada colossal (atraso de chefão, racha o chão) | Flecha carregada | Corrente presa no chão, puxão |
| Especial neutro | Corte carregável | Flecha (mira FP com R2) | Arremesso de corrente (puxa o rival) |
| Especial cima | Salto cortante | Salto com flecha pra baixo | Corrente no alto, sobe |
| Escudo | Reverência: espada cravada, muralha frontal | Escudo comum rápido | Corrente girando como escudo |
| Agarrão | Uma mão na gola, rival pendurado | Puxão e empurrão | Corrente enrola e puxa |
| Despertado | Lâmina acende em cristal; onda colossal | Flecha de Ressonância perfurante | Corrente em chamas de Ressonância |

## 7. Personagens registrados

- **Espadachim Colossal** (primeiro personagem de teste) — tanque de espada gigante de duas mãos; escudo-reverência direcional; dash de ombro que atordoa; pulo duplo jogando a espada pra cima. Ficha completa no documento mestre §7.
- **Arqueiro** (corpo de teste atual, Rogue) — projétil com mira em primeira pessoa.

*Personagem novo entra nesta biblioteca preenchendo a tabela da seção 6 e a sua ficha de números (frame data, dano, knockback, corpo). Nenhum slot novo sem atualizar este arquivo.*
