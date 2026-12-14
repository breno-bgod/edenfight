# Eden Fight — Caminho para a Steam

Data: 2026-12-14 · Estado: preparação apenas. Nenhuma conta foi
criada, nenhum valor foi pago e nenhuma build foi enviada. Este
documento registra o caminho técnico e os marcos até uma página
"Em breve" apresentável e, depois, o lançamento.

## 1. Onde estamos

- Jogo: platform fighter 2.5D em Godot 4.7 (M1 migração, M2
  visual 3D, auditoria de jogabilidade com 38 correções;
  SmokeM1 28/28, SmokeM2 51/51, SmokeM3 62/62).
- Ainda não existe: áudio, IA de CPU, netcode, presets de
  exportação Godot 4.7 (o `export_presets.cfg` atual é do
  Godot 3, com caminhos/nomes do template antigo), ícones
  finais, página da loja, conta Steamworks.
- Skills de apoio: ver `docs/skills-manifesto.md`
  (`godot-export` instalada; `steam-publish`, `godot-addons` e
  `godot-export-ci` identificadas para instalação na retomada
  do rate limit do GitHub).

## 2. Custos e requisitos práticos (Steam Direct)

- **Taxa:** US$ 100 por produto (ou equivalente), paga com
  método suportado pela Steam na região (exceto saldo da
  Carteira Steam). A taxa **não é reembolsável**, mas é
  recuperável no pagamento após o produto atingir
  **US$ 1.000 de Receita Bruta Ajustada** (loja ou compras no
  app). Podem incidir impostos sobre a taxa conforme o país.
  Fonte oficial: [Steam Direct Fee](https://partner.steamgames.com/doc/gettingstarted/appfee).
- **Onboarding:** assinatura eletrônica do NDA e do Steam
  Distribution Agreement; identificação legal; dados bancários
  (titular deve coincidir com o nome legal cadastrado);
  questionário fiscal (verificação pode levar até 30 dias).
  Fonte: [Onboarding](https://partner.steamgames.com/doc/gettingstarted/onboarding).
- **Prazos mínimos antes de lançar:**
  - **21 dias** entre o pagamento da taxa do app e o
    lançamento.
  - Página **"Em breve" pública por pelo menos 2 semanas**
    antes do lançamento.
  - Revisão da Valve (página e build): tipicamente **1–5
    dias**; a revisão da página da loja leva em geral 3–5 dias
    úteis — submeter com pelo menos 7 dias de folga.
  Fontes: [Onboarding](https://partner.steamgames.com/doc/gettingstarted/onboarding),
  [Coming Soon](https://partner.steamgames.com/doc/store/coming_soon).
- **Conteúdo:** só publicar conteúdo com direitos adequados.
  O Eden Fight usa base de estudo do L4igi (permissão
  documentada em `UPSTREAM_STUDY_NOTES.md`) e assets KayKit
  CC0 como placeholder; personagens, estágios, nomes, UI e
  música finais serão próprios. Nada de assets/nomes da
  Nintendo. Manter um inventário de licenças por asset até o
  lançamento.

## 3. Exportação Godot 4.7 (antes da Steam)

O `export_presets.cfg` atual é do Godot 3 e deve ser
**recriado** no Godot 4.7 (não editado à mão por completo):

1. Instalar os export templates **4.7.2** correspondentes ao
   editor (Editor → Manage Export Templates). Templates
   precisam casar com a versão do editor.
2. Criar presets novos:
   - **Windows Desktop** (x86_64): `EdenFight.exe`, ícone do
     projeto convertido para ICO pelo Godot (ou ICO manual),
     metadados (empresa/produto/versão), PCK separado ou
     embutido (decidir pelo tamanho; embutido simplifica o
     depot, separado facilita patches pequenos).
   - **Linux** (x86_64): `EdenFight.x86_64` + PCK.
   - Android fica fora do lançamento Steam (o preset Android
     antigo do template deve sair do arquivo novo).
3. Exportar pela linha de comando para builds repetíveis:
   `godot --headless --export-release "<preset>" <saída>`
   (a pasta de saída precisa existir). Segredos (senhas de
   keystore/chaves) vivem em `.godot/export_credentials.cfg`,
   nunca no `export_presets.cfg` versionado.
4. **Assinatura de código (Windows):** opcional para a Steam,
   recomendada para reduzir alertas de antivírus/SmartScreen
   fora da Steam. Exige certificado e Windows SDK ou
   `osslsigncode`. Decidir depois do primeiro build jogável;
   registrar a decisão.
5. Testar cada build fora do editor: abrir, jogar uma partida
   completa, fechar e reabrir (saves/opções), em Windows e
   Linux. Build que não roda fora do editor não vai para a
   Steam.

Fontes oficiais Godot:
[Exporting projects](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html),
[Exporting for Windows](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html).
Skill instalada: `godot-export` (presets, CLI, templates).

## 4. Integração Steamworks no Godot 4.7 (GodotSteam)

- **O que é obrigatório para lançar:** apenas o upload via
  SteamPipe (o SDK é exigido para enviar conteúdo; os demais
  recursos são opcionais). Dá para lançar sem conquistas,
  sem cloud e sem overlay customizado — mas o esperado pelos
  jogadores inclui pelo menos conquistas e cloud.
- **Caminho técnico:** GodotSteam como **GDExtension**
  (não misturar com versões module; usar templates normais do
  Godot ao exportar com a GDExtension). Expõe o Steamworks
  SDK ao GDScript/C#: conquistas, estatísticas, Steam Cloud,
  overlay, lobbies, networking, Workshop. Versões recentes
  miram Godot 4.4+; compatibilidade com o Steamworks SDK deve
  ser conferida na tabela do projeto antes de fixar a versão
  (SDK 1.65 → GodotSteam 4.21+; quebras conhecidas listadas
  por versão). Licença MIT.
  Fontes: [GodotSteam na Godot Asset Store](https://store.godotengine.org/asset/godotsteam/godotsteam-gdextension/?url_changed=true),
  [repositório GodotSteam (Codeberg)](https://codeberg.org/godotsteam/godotsteam/src/commit/18de104806856c12a0e0dbd106bde49f331c31f9).
- **Plano mínimo de integração (ordem sugerida):**
  1. Inicialização do Steam + fallback gracioso sem Steam
     (build de desenvolvimento fora da Steam continua
     jogável).
  2. **Conquistas/estatísticas:** definir no App Admin,
     publicar para testar; no jogo, `setAchievement` +
     `StoreStats` nos momentos certos (primeira vitória, KO
     com Essência, etc.). Limite inicial padrão: 100
     conquistas. Fonte: [Stats and Achievements](https://partner.steamgames.com/doc/features/achievements).
  3. **Steam Cloud:** Auto-Cloud (configuração no Steamworks,
     sem código) para opções/progresso, ou Remote Storage via
     API. Exige antes o sistema de save local versionado
     (skill `save-systems`, na retomada). Fonte:
     [Features](https://partner.steamgames.com/doc/features).
  4. **Overlay:** funciona no build exportado rodando pelo
     cliente Steam (pode não aparecer rodando pelo editor).
  5. **Online (futuro):** lobbies/convites via GodotSteam +
     netcode rollback próprio (skills `godot-multiplayer` e
     `multiplayer-netcode` instaladas). Não é requisito do
     lançamento inicial; tratar como etapa pós-1.0 ou
     Early Access tardio, com decisão arquitetural própria
     (simulação determinística).
- **Conta de build:** criar conta Steam dedicada para builds,
  com permissões mínimas ("Edit App Metadata" e "Publish App
  Changes"), 2FA ativo. Fonte:
  [Uploading to Steam](https://partner.steamgames.com/doc/sdk/uploading).

## 5. Builds, depots e revisão (SteamPipe)

1. No Steamworks: definir launch options (Windows/Linux) e
   depots (sugestão inicial: depot Windows, depot Linux;
   conteúdo comum pode ir em depot compartilhado se os
   arquivos forem idênticos).
2. Baixar o Steamworks SDK; organizar `ContentBuilder`
   (builder/builder_linux, content, output, scripts) e
   escrever os scripts `app_build_<AppID>.vdf` e
   `depot_build_<DepotID>.vdf`.
3. Enviar com `steamcmd`; testar em branch privada com senha;
   só então promover para a branch default.
4. Checklists de lançamento (página + build) completas →
   submeter página para revisão → submeter build para revisão
   → aguardar aprovação → lançar pelo botão de release quando
   os prazos (21 dias + 2 semanas de "Em breve") estiverem
   cumpridos.

Fonte: [Uploading to Steam](https://partner.steamgames.com/doc/sdk/uploading).
Skill: `steam-publish` (retomada) cobre SteamPipe/depots e o
checklist de release; ela **não** cobre chamadas do SDK no
código — isso é GodotSteam (seção 4).

## 6. Página da loja — checklist

- **Capsules obrigatórias** (key art + logo legível, sem texto
  além do título):
  - Header Capsule: 920×430
  - Small Capsule: 462×174 (logo quase preenchendo)
  - Main Capsule: 1232×706
  - Vertical Capsule: 748×896
  - Page Background (opcional): 1438×810
- **Screenshots:** mínimo **5**, 1920×1080 (16:9), só gameplay
  real (nada de concept art/marketing dentro da imagem);
  marcar pelo menos 4 como adequadas para todas as idades se
  aplicável.
- **Trailer:** gameplay real, curto e legível; o primeiro
  vídeo vira o microtrailer automático.
- **Texto:** descrição curta e longa em pt-BR e en (mínimo),
  recursos (2 jogadores local, gamepad, etc. — só o que o
  build realmente tem), requisitos de sistema medidos.
- **Tags:** platform fighter / fighting / 2D / multiplayer
  local etc., coerentes com o jogo real.
- **Classificação etária:** completar o **Content Survey**
  (conteúdo geral, conteúdo maduro, IA generativa) antes da
  revisão; ele gera classificações regionais. Para a
  Alemanha, sem classificação válida o jogo some da loja
  alemã — o questionário da Valve resolve; nunca declarar
  USK/IARC de outra loja como se fosse da Steam.
  Fontes: [Content Survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey),
  [Age Ratings Mandatory in Germany](https://partner.steamgames.com/doc/gettingstarted/contentsurvey/germany).
- **IA generativa:** a seção 3 do Content Survey pede
  divulgação de uso de IA no desenvolvimento/produto.
  Registrar o que foi gerado com IA e o que é autoral/CC0
  antes de preencher.

Fonte das artes: [Store Graphical Assets](https://partner.steamgames.com/doc/store/assets/standard).

## 7. Marcos sugeridos (do protótipo à página "Em breve")

| Marco | Entrega | Critério de saída |
|---|---|---|
| S0 — Sistema sólido (feito) | Auditoria de jogabilidade, 2 identidades de teste, Essência | Smokes verdes; Breno valida sensação/FPS no editor |
| S1 — Base de personagens | Personagem 1 próprio (modelo, rig, clips, frame data) + Knight/Rogue como treino | Partida completa com personagem próprio; checklist de 35 ações coberta |
| S2 — Estruturas | Estágio próprio com visual final + segundo estágio | Screenshots 1920×1080 apresentáveis |
| S3 — Jogo completo local | Menus/opções/remap/gamepad, áudio (SFX+música), CPU simples, saves | Build Windows+Linux jogável fora do editor |
| S4 — Exportação | Presets 4.7, builds repetíveis, ícones, smoke de build | Builds sobem e rodam limpas em máquina sem o editor |
| S5 — Steamworks | Conta + taxa, AppID, depots, GodotSteam mínimo (conquistas+cloud) | Build privada instala e roda pelo cliente Steam |
| S6 — Página "Em breve" | Capsules, 5+ screenshots, trailer, textos, tags, Content Survey | Página aprovada e pública; wishlist aberta |
| S7 — Lançamento | Build revisada, prazos cumpridos, preço definido | Release pelo Steamworks; plano de patches pronto |

Decisões do Breno ao longo do caminho: personagem 1 (A/B/C),
aprovação da Essência, preço, Early Access vs lançamento
direto, assinatura de código, e o momento de pagar a taxa
(US$ 100) — só pagar quando S3 estiver perto, para o relógio
dos 21 dias correr a favor, não contra.
