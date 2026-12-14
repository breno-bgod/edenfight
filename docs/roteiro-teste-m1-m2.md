# Eden Fight — Roteiro de teste M1+M2 no editor (Breno)

Branch local `eden/m2-poc-3d` (ainda não enviada ao GitHub — está só nesta
máquina, na pasta do projeto).

## Abrir e rodar

1. Na pasta do projeto (`edenfight`), trocar para a branch:
   `git checkout eden/m2-poc-3d`
2. Abrir a pasta no **Godot 4.7** e deixar importar (a primeira vez importa
   o Knight.glb e a biblioteca de clips).
3. Rodar a cena **Stages/Stage1.tscn** com **F6** — entra direto na luta
   com 2 Knights (lembrando o quirk da M1: o da esquerda responde ao WASD
   (P2), o da direita às setas (P1)).
4. Para o fluxo completo: **F5** abre a tela de seleção (cursor WASD/setas,
   selecionar com L/M, Start com `.`), luta, e no fim a tela de resultados
   (o carregamento dela foi corrigido na M2 — vale confirmar que aparece).

## Controles (teclado) — use o P2 para o moveset completo

| Ação | P2 (WASD) | P1 (setas) |
|---|---|---|
| Mover | A / D (W/S = cima/baixo) | Setas |
| Pular | Espaço | Seta cima |
| Ataque | L | M |
| Especial | - (hífen) | — (só controle) |
| Escudo | P | — (só controle) |
| Grab | O | — (só controle) |

## O que observar (o julgamento é seu)

1. **Fluidez 3D**: andar/correr — o ciclo de corrida acompanha o
   movimento? O pé desliza no chão (foot sliding) ou planta bem?
2. **Viradas**: correr para um lado e virar para o outro — o modelo gira
   suave (~0,1 s) ou "pula" de lado? O turnaround rápido/lento lê bem?
3. **Pulo e pulo duplo**: o clip de pulo sobe junto com o personagem? No
   pulo duplo ele dá o flip? A queda e o pouso (Jump_Land) batem com o
   toque no chão?
4. **Jab e hitbox**: encostar no outro Knight e apertar L — o punho
   estende no mesmo momento em que o % sobe (+2,5 por jab)? Se o soco
   visual acertar antes/depois do dano, anota que ajustamos o offset.
5. **Hitlag**: no impacto do jab, os dois congelam por uns frames — o
   modelo 3D congela junto (não continua animando durante o impacto)?
6. **Escudo (P)**: pose de bloqueio + bolha; segurar até quebrar — a pose
   de tonto (placeholder) comunica o stun?
7. **Especial (-)**: clip de magia; especial para cima (W + -) com o pulo
   longo; smash (segurar L com direção) com os clips de espada 2H.
8. **Knockback**: com % alto, ser lançado — o tumble (flip girando) lê
   bem? Morte nas blast zones e respawn na plataforma funcionam?
9. **Borda**: segurar na borda e subir (a pose de borda é placeholder —
   julgar se comunica o suficiente por enquanto).
10. **FPS**: com os 2 Knights na tela, o jogo roda liso? Para ver o
    número: rodar pelo editor e olhar Debugger → Monitors → FPS. Se
    pesar, baixamos a resolução dos viewports 3D (256→192) ou o MSAA.

## Comparar com o visual da M1 (sprites)

Abrir `Characters/Character.tscn`, selecionar o nó raiz **Character** e
desmarcar **Use 3d Visual** no Inspector. Rodar de novo: volta aos
retângulos placeholder da M1. Marcar de novo para voltar ao 3D. (Não
salvar a cena com a flag desligada se quiser manter o 3D como padrão.)

## Se algo quebrar

Anota o que aconteceu (estado, ação, % na tela) e me passa — os testes
automatizados (`tests/SmokeM1.tscn` 28/28 e `tests/SmokeM2.tscn` 51/51)
cobrem os sistemas, mas sensação de controle, alinhamento visual do golpe
e FPS só o seu teste no editor valida.
