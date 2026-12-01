# ASSEMBLE

> Auto battler roguelite com personagens do folclore da computação e da robótica.

Monte seu time comprando unidades como **Python**, **PostgreSQL**, **Robo Sumo** e **Drone FPV**, posicione-as no tabuleiro, equipe componentes eletrônicos e veja-as lutar sozinhas.

Projeto desenvolvido por **Vitor Chaves** e **João Pedro Francisco Salles** na disciplina optativa *Desenvolvimento de Jogos com Godot*.

---

## Sobre o jogo

| | |
|---|---|
| **Gênero** | Auto battler / auto chess com elementos de roguelite |
| **Modo** | Singleplayer |
| **Estilo visual** | Pixel art 2D, resolução interna 640×360 com escala inteira |
| **Tema** | Personagens baseados no "folclore" da computação (os animais das capas da O'Reilly, como a píton do Python e o elefante do PostgreSQL) e em robôs reais (seguidor de linha, robô sumô, drone, braço industrial...). As classes ("traits") são áreas como *Open Source*, *Redes* e *Hardware*, e os itens são componentes eletrônicos |
| **Versão interna** | v0.4 (segundo a tela inicial) |

### Conceito
O jogo reúne esses personagens em partidas de auto chess. Cada personagem terá animações de ataque únicas e poderá ser posicionado de forma estratégica em diferentes tabuleiros.

A estrutura planejada é de **runs roguelite**:
- O jogador começa no **lobby**, que é uma IDE com o botão "RUN", menus laterais com submenus e comentários ao clicar em itens desbloqueados.
- Dentro da run, um **mapa em árvore** oferece caminhos diferentes, cada um com recompensas próprias.
- Os inimigos são os próprios personagens do jogo, posicionados para serem desafiadores sem ser impossíveis.
- O **Ato 1** termina com uma batalha contra um **chefe**.
- A **metaprogressão** desbloqueia personagens, atributos, composições e itens por meio de conquistas:
  - de progressão natural, como "vender 10 unidades";
  - de desafio, como "vencer com menos de 10% de vida";
  - de maestria, como "derrotar o chefe do Ato 1 com só 3 unidades".

## Tecnologia

- **Engine:** Godot **4.7** (renderizador *GL Compatibility*)
- **Linguagem:** **GDScript** (83 scripts, nenhum C#)
- Usa recursos recentes do Godot 4, como `@abstract`, dicionários tipados e `TileMapLayer`, por isso não abre em versões antigas do Godot 4.

## Como abrir e rodar

1. Instale o [Godot 4.7](https://godotengine.org/download) (versão padrão, **não** a versão .NET).
2. Clone o repositório:
   ```bash
   git clone <URL-DO-REPOSITÓRIO>
   ```
3. Abra o Godot, clique em **Importar** e selecione o arquivo `project.godot`.
4. Na primeira abertura o editor reimporta os assets e recria a pasta `.godot/`. Isso pode levar alguns segundos.
5. Pressione **F5** (ou o botão ▶) para rodar. O jogo abre no menu principal (`scenes/menu/menu_ide.tscn`).

## Controles

| Ação (Input Map) | Tecla / botão | O que faz |
|---|---|---|
| `select` | Botão esquerdo do mouse | Arrastar e soltar unidades e itens; clicar em botões da loja |
| `cancel_drag` | Botão direito do mouse (durante o arraste) | Cancela o arraste e devolve a unidade/item à posição original |
| `tooltip` | Botão direito do mouse | Mostra detalhes da unidade, item ou trait sob o cursor |
| `quick_sell` | **S** (com o mouse sobre uma unidade) | Vende a unidade na hora |
| `ui_accept` | **Enter** | No menu: inicia a partida |

Também é possível vender arrastando a unidade até o **portal de venda**.

## Estrutura de pastas

```
assets/            Arte, áudio, fontes, shaders e tema da interface
  font/            Fontes pixel (m5x7, Abaddon)
  music/  sfx/     Música e efeitos sonoros
  shaders/         Shader de contorno (destaque ao passar o mouse)
  sprites/         Spritesheets de unidades, itens, ícones de traits, tiles
  theme/           Tema global da UI (game_theme.tres)
components/        Componentes reutilizáveis e genéricos (FSM, drag & drop,
                   hitbox/hurtbox, projéteis, modificadores, spawner de cenas)
custom_nodes/      "Sistemas" da arena: grid, movimentação, spawn, combinação,
                   batalha, traits, itens e pathfinding
data/              Dados do jogo como Resources (.tres) + suas classes
  units/           Unidades do jogador (UnitStats)
  enemies/         Inimigos (Malware)
  items/           Itens, receitas e banco de receitas (ItemDB)
  traits/          Classes/sinergias e seus bônus
  unit_pool/       Pool compartilhado de unidades da loja
  player/          Ouro, XP e nível do jogador
  game_state/      Fase atual (preparação / batalha)
scenes/            Uma pasta por cena, com .tscn e .gd lado a lado
  menu/            Menu principal com visual de IDE
  arena/           Cena principal do jogo
  unit/            Unidade na fase de preparação
  battle_unit/     Unidade em combate + IA (ai/)
  shop/ unit_card/ Loja e cartas de unidade
  _abilities/      Habilidades especiais das unidades
  _projectiles/    Projéteis (laser, bola de fogo)
  _effects/        Efeitos visuais de ataque
  tooltips/        Tooltips e popups
  ...              Demais elementos de UI (ouro, XP, reroll, traits, barras)
script_templates/  Modelos de script para criar novos itens, bônus e habilidades
```

## Principais cenas e scripts

### Fluxo de cenas
```
menu_ide.tscn  ──(Enter / "jogar()")──►  arena.tscn
```

- **`scenes/menu/menu_ide.tscn`**: cena inicial. Toda a interface (que imita um editor de código escuro, com explorador, abas, terminal e barra de status) é construída por código em `menu_ide.gd`. Mostra os arquivos fictícios `main.gd`, `personagens.json` e `sobre.md`.
- **`scenes/arena/arena.tscn`**: onde o jogo acontece. Contém:
  - **GameArea**: tabuleiro de combate (`PlayArea` + `UnitGrid`)
  - **Bench**: banco de reserva (`PlayArea` + `UnitGrid`)
  - **BenchItems**: slots de itens disponíveis para equipar
  - **SellPortal**: portal onde se vendem unidades
  - Nós de lógica: `UnitMover`, `UnitSpawner`, `UnitCombiner`, `BattleHandler`, `TraitTracker`
  - **UI**: `Shop`, `TeamSizeUI`, `Traits`, `StartBattleButton`

### Autoloads (singletons)
| Nome | Arquivo | Função |
|---|---|---|
| `MusicPlayer` | `scenes/audio_player/music_player.tscn` | Toca a música |
| `SFXPlayer` | `scenes/audio_player/sfx_player.tscn` | Toca efeitos sonoros |
| `UnitNavigation` | `custom_nodes/unit_navigation.gd` | Pathfinding A* (`AStarGrid2D`) no tabuleiro de batalha |
| `TooltipHandler` | `scenes/tooltips/tooltip_handler.tscn` | Tooltips e popups temporários |

### Como tudo se conecta

**`arena.gd` é o ponto central.** No `_ready()` ele liga os sistemas por sinais:

```
Shop.unit_bought ─────────► UnitSpawner.spawn_unit
UnitSpawner.unit_spawned ─► UnitMover.setup_unit         (habilita arrastar)
                         ├► SellPortal.setup_unit        (habilita vender)
                         └► UnitCombiner.queue_update    (checa trincas)
TraitTracker.traits_changed ► Traits.update_traits       (UI de sinergias)
SellPortal.unit_sold ─────► BenchItems.return_items_from_unit
```

**Recursos compartilhados como estado global.** `GameState` (`data/game_state/game_state.tres`) e `PlayerStats` (`data/player/player_stats.tres`) são referenciados por vários nós. Quem precisa reagir escuta o sinal `changed`, como os botões de reroll e XP, o display de ouro, as cartas da loja e o botão de batalha.

**Ciclo de batalha:**
1. `StartBattleButton` muda `GameState.current_phase` para `BATTLE`. Ele só fica habilitado se houver pelo menos 1 unidade no tabuleiro e no máximo *nível do jogador* unidades.
2. `BattleHandler` esconde as `Unit` e cria uma `BattleUnit` para cada uma, copiando stats e itens e aplicando bônus de traits e efeitos de itens.
3. Os inimigos (`Malware`) são criados em posições fixas.
4. Cada `BattleUnit` tem uma `UnitAI` com máquina de estados:
   `ChaseState` (anda até o alvo via A*) → `AutoAttackState` (ataca e ganha mana) → `CastState` (com mana cheia, usa a habilidade) → volta a perseguir. Se ficar sem caminho, entra em `StuckState`.
5. Quando um time é eliminado, a fase volta para `PREPARATION`, as unidades de batalha são removidas e as originais reaparecem.

## Sistemas já implementados

- **Loja** com 5 cartas por rodada, raridade sorteada conforme o nível do jogador e pool compartilhado (unidades compradas saem do pool e voltam ao vender ou rolar)
- **Reroll** (2 de ouro) e **compra de XP** (4 de ouro → 4 XP), com níveis de 1 a 10
- **Tamanho do time** limitado ao nível do jogador
- **Arrastar e soltar** unidades entre banco e tabuleiro, com troca de posição e destaque dos tiles
- **Venda** de unidades (portal ou tecla S), devolvendo ouro e itens
- **Combinação 3 → 1**: três unidades iguais viram uma de tier maior (até tier 3)
- **Traits/sinergias** com níveis e bônus:
  - *Open Source*: +10% / +25% de velocidade de ataque
  - *Hardware*: frenesi abaixo de 75% de vida (+70% de velocidade de ataque)
  - *Combate*, *Linguagem*, *Banco de Dados*, *Redes*, *Redes Neurais*: definidos, ainda **sem bônus**
- **Itens** (até 3 por unidade) com modificadores e efeitos de início de batalha:
  - *Capacitor*: descarga elétrica de 8 de dano no 1º ataque
  - *LED RGB*: sorteia vermelho (+50% dano), verde (cura) ou azul (mana)
  - *Resistor*: +2 de armadura
  - *RingRing*: +13 AP e bola de fogo no início (resultado da receita LED RGB + LED RGB)
- **Sistema de modificadores** (vida, mana, velocidade de ataque, dano, AP, armadura, resistência mágica) com valores fixos e percentuais
- **Combate automático**: ataques corpo a corpo e à distância, projéteis, mana por ataque, habilidades
- **Habilidades**: *Laser Barrage* (Drone FPV) e *Sumo Swing* (Robo Sumo)
- **Tooltips** detalhados de unidades, itens e traits
- **Áudio**: música e efeitos para compra, venda, combinação, ataques e habilidades
- **Menu principal** temático em estilo IDE
- **Debug**: `UnitNavigationDebug` (oculto por padrão) desenha os caminhos do A*

### Unidades
| Unidade | Traits | Custo | Alcance | Habilidade |
|---|---|---|---|---|
| Python | Open Source, Redes Neurais | 2 | 3 (distância) | — |
| PostgreSQL | Combate, Banco de Dados | 4 | 1 (corpo a corpo) | — |
| Robo Sumo | Combate, Hardware | 1 | 1 (corpo a corpo) | Sumo Swing |
| Drone FPV | Open Source, Redes | 1 | 4 (distância) | Laser Barrage |
| *Malware* (inimigo) | — | — | 1 | — |

## Status atual

**Em desenvolvimento: protótipo jogável** (v0.4). A base do jogo, construída a partir do tutorial do curso, está pronta. O loop de preparar e batalhar funciona, mas ainda não há progressão entre rodadas nem a estrutura de runs.

Limitações conhecidas:
- Os inimigos são sempre 5 Malwares em posições fixas de teste (`MALWARE_TEST_POSITIONS` em `battle_handler.gd`).
- Os sinais `player_won` / `enemy_won` são emitidos, mas nada os usa ainda: não há recompensa, dano ao jogador nem contagem de rodadas.
- Não há renda de ouro por rodada (o jogador começa com 50 de ouro).
- Itens só aparecem no início da partida (3 sorteados no banco).
- Várias receitas de itens no `item_db.tres` ainda não têm resultado.
- Alguns textos ainda estão em inglês (ex.: "No available space for units!", descrição do RingRing).
- Python e PostgreSQL ainda não têm habilidade especial.
- Os arquivos de traits mantêm nomes antigos (`elf.tres`, `viking.tres`...) diferentes dos nomes exibidos no jogo.

## Roadmap

### Estrutura do jogo
- [ ] Runs roguelite com mapa de caminhos em árvore e recompensas por caminho
- [ ] Sequência de batalhas com inimigos montados a partir dos próprios personagens, posicionados por nível
- [ ] Chefe ao final do Ato 1
- [ ] Vida do jogador, vitória/derrota e economia (ouro por rodada)
- [ ] Metaprogressão: desbloqueios por conquistas (natural, desafio e maestria)
- [ ] Lobby: liberar os submenus bloqueados (Conquistas, Laboratório) e o status do sistema

### Personagens planejados
- **O'Reilly:** Píton (Python), Camelo (Perl), Gnu (GNU/Linux), Morcego (Vim), Elefante (PostgreSQL), Touro (Fedora)
- **Robôs móveis:** Carrinho seguidor de linha, Robô aspirador, Drone FPV
- **Automação industrial:** Braço mecânico, Esteira rolante, CNC / Impressora 3D
- **Robôs de combate:** Serra circular, Martelo pneumático, Robô sumô
- **Cibernética e redes neurais:** Cão robô K9, Torreta sentinela, Drone de manutenção (soldador)

Já existem no jogo: Python, PostgreSQL, Drone FPV e Robô Sumô (ainda sem as mecânicas finais descritas no design).

### Mecânicas planejadas
- [ ] **Superaquecimento:** barra de calor que acelera os ataques até travar a unidade (*thermal throttling*), terminando em uma explosão térmica
- [ ] **Curto-circuito:** habilidade em área que causa dano e "trava" os inimigos atingidos por 1 s
- [ ] **Solda fria:** traço caótico em que a habilidade pode falhar ou disparar duas vezes sem gastar mana
- [ ] Escolher skills do personagem e ver os atributos ao clicar

### Melhorias técnicas
- [ ] Concluir os bônus das traits restantes e as receitas de itens sem resultado
- [ ] Habilidades para Python e PostgreSQL
- [ ] Traduzir os textos restantes para português
- [ ] Renomear os arquivos de traits (`elf.tres`, `viking.tres`...) para os nomes temáticos
- [ ] Configurar a exportação e publicar uma build

## Créditos

### Equipe
| | Contribuições |
|---|---|
| **Vitor Chaves** | Fixação e destaque de unidades, compra e venda, IA e combate, preparação e gerenciamento das batalhas, sistema de combate, itens e tooltips. Nos extras: composições, combos e habilidades |
| **João Pedro Francisco Salles** | Partículas e mapa de fundo, unidades e arrastar, movimentação e spawn, prevenção de bugs, combinação de unidades, efeitos sonoros, movimentação em batalha, gerenciamento de memória, itens, traits e modificadores. Nos extras: personagens, músicas e tabuleiro |

Projeto da disciplina optativa *Desenvolvimento de Jogos com Godot*.

### Base do projeto
Construído a partir do tutorial *Godot 4 Autobattler* (*Godot Singleplayer Autobattler Course*), de Adam Gulacsi, licença MIT.

**Assets de terceiros:**
- [32rogues asset pack](https://sethbb.itch.io/32rogues) por Seth (sprites)
- [Cursor Pixel Pack](https://kenney.nl/assets/cursor-pixel-pack) por Kenney
- Efeitos sonoros: [Sonniss GDC 2024 Game Audio Bundle](https://gdc.sonniss.com/), [StarNinjas](https://opengameart.org/users/starninjas) e [remaxim](https://opengameart.org/users/remaxim)
- Música "Twists" por [Alexander Ehlers](https://opengameart.org/users/tricksntraps)
- Fonte [m5x7](https://managore.itch.io/m5x7) por Daniel Linssen
- Fonte [Abaddon](https://caffinate.itch.io/abaddon) por Nathan Scott (CC BY 3.0)
- [PREENCHER] demais assets próprios ou de terceiros (ex.: `tilesfuturo.png`, sons novos)

## Licença

[PREENCHER] O arquivo `LICENSE` atual é a licença MIT do curso original (© 2024 Adam Gulacsi). Definam se o ASSEMBLE mantém essa licença, adiciona os nomes da equipe ou usa outra.
