# ASSEMBLE

> Auto battler roguelite com personagens do folclore da computação e da robótica.

Monte seu time com mascotes de linguagens (**Python**, **Perl**, **GNU**, **Vim**, **PostgreSQL**, **Fedora**) e robôs (**Drone FPV**, **Roomba**, **Braço Mecânico**, **Serra Circular**, **Torreta**...). Posicione as unidades no tabuleiro, equipe componentes eletrônicos e atravesse o mapa do Ato 1 até o chefe **Ransomware**.

Projeto desenvolvido por **Vitor Chaves** e **João Pedro Francisco Salles** na disciplina optativa *Desenvolvimento de Jogos com Godot*.

---

## Sobre o jogo

| | |
|---|---|
| **Gênero** | Auto battler / auto chess com estrutura de roguelite |
| **Modo** | Singleplayer |
| **Estilo visual** | Pixel art 2D, resolução interna 640×360 com escala inteira |
| **Tema** | Personagens do "folclore" da computação (os animais das capas da O'Reilly) e robôs reais, organizados em 5 famílias. Os itens são componentes eletrônicos |
| **Design** | Ver [`GDD.md`](GDD.md) |

### Loop de jogo
1. **Lobby:** o menu principal é uma IDE. Pressione ENTER (ou "jogar()") para começar uma run.
2. **Mapa da run:** são 10 andares com caminhos ramificados. Você escolhe entre batalha, elite, evento, loja e descanso, até chegar ao chefe.
3. **Preparação:** os inimigos do próximo combate já aparecem à direita. Você compra unidades, posiciona o time, combina 3 cópias iguais e equipa itens.
4. **Batalha automática:** as unidades lutam sozinhas, usando habilidades, sinergias e itens.
5. **Economia:** depois de cada combate você recebe ouro, juros sobre o que guardou e bônus de sequência. Vale decidir quando gastar e quando economizar.
6. **Chefe:** o Ransomware, no fim do Ato 1. Se você perder e ainda tiver vida, pode tentar de novo.

## Tecnologia

- **Engine:** Godot **4.7** (renderizador *GL Compatibility*)
- **Linguagem:** **GDScript** (cerca de 120 scripts, nenhum C#)
- Usa recursos recentes do Godot 4, como `@abstract`, dicionários tipados e `TileMapLayer`. Por isso não abre em versões antigas do Godot 4.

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
| `select` | Botão esquerdo do mouse | Arrastar e soltar unidades e itens; botões da loja e do mapa; **clicar numa composição** abre o detalhe dela; **clicar num item no tooltip da unidade** devolve o item ao inventário (na preparação) |
| `cancel_drag` | Botão direito do mouse (durante o arraste) | Cancela o arraste e devolve a unidade ou o item à posição original |
| `tooltip` | Botão direito do mouse | Detalhes da unidade (atributos, habilidade, passiva, itens), do item ou da composição. Também funciona nos inimigos |
| `quick_sell` | **S** (com o mouse sobre uma unidade) | Vende a unidade na hora |
| `ui_accept` | **Enter** | No menu: inicia a run |

O botão **Mapa**, no topo, mostra o mapa da run a qualquer momento.

## Estrutura de pastas

```
assets/              Arte, áudio, fontes, shaders e tema (sem alterações nesta versão)
components/          Componentes genéricos (FSM, drag & drop, hitbox/hurtbox,
                     projéteis, modificadores, spawner de cenas)
custom_nodes/        Sistemas da arena: grid, movimentação, spawn, merge, batalha,
                     traits, itens, pathfinding/deslocamento, passivas, efeitos (Fx)
  run/               Run: RunController, gerador de mapa, gerador de inimigos, RunNode
data/                Dados do jogo como Resources (.tres) + classes
  balance/           balance_config.tres — economia, run, inimigos, mecânicas globais
  units/             18 personagens (+ summons/ e boss/)
  traits/            10 composições (famílias e funções) + bonuses/
  items/             5 componentes, 15 combinados, receitas (item_db.tres)
  run/               Eventos da run (events/) e lista de eventos
  enemies/ unit_pool/ player/ game_state/
scenes/              Uma pasta por cena (.tscn + .gd)
  arena/             Cena principal do jogo
  battle_unit/       Unidade em combate, IA (ai/), StatusHandler, Overheat, chefe
  run/               Interface da run: mapa, diálogos, HUD
  _abilities/        Habilidades (uma cena por habilidade)
  trait_ui/ traits/  Painel de composições e detalhe da composição
  ...                Loja, cartas, tooltips, barras etc.
tests/               Testes automatizados headless (ver "Testes")
docs/                Plano de implementação e relatório
```

## Principais cenas e scripts

### Fluxo de cenas
```
menu_ide.tscn ──(Enter)──► arena.tscn (+ RunController: mapa → encontro → mapa ... → chefe)
                                └──(fim da run)──► nova run (recarrega) ou menu
```

A run inteira acontece dentro da Arena. O mapa, os eventos, a loja e o descanso são overlays, e assim o time do jogador nunca é destruído entre os nós.

### Autoloads
| Nome | Função |
|---|---|
| `MusicPlayer` / `SFXPlayer` | Música e efeitos sonoros |
| `UnitNavigation` | Pathfinding A* no tabuleiro e deslocamentos (empurrar, puxar, saltar) |
| `TooltipHandler` | Tooltips, popups e avisos temporários |

### Como tudo se conecta
- **`arena.gd`** liga os sistemas por sinais (loja → spawner → mover, venda, merge; traits → painel; merge → inventário) e cria o **`RunController`**.
- **`RunController`** gera o mapa (`MapGenerator`), monta os encontros (`EnemyGenerator` → `BattleHandler.setup_encounter`) e recebe o resultado (`BattleHandler.battle_finished`). Depois disso aplica a economia e as recompensas e mostra o mapa de novo.
- **`BattleHandler`** prepara a luta: cria as cópias de batalha do jogador, aplica itens e as **composições dos dois times**, chama `BattleUnit.start_battle()` (passivas e Superaquecimento) e liga as IAs. Ele também cria as invocações e detecta o fim da luta ou o tempo esgotado.
- **`BattleUnit`** concentra o combate: `take_damage` (armadura, escudo, roubo de vida, crédito de abate), `heal`, `add_shield`, `stun` e `gain_mana`. Emite os sinais `attack_landed`, `took_damage`, `killed_enemy` e `ability_finished`, que passivas, itens e composições usam como ganchos.
- **`StatusHandler`** guarda escudos, buffs temporários, regeneração, redução de armadura, criptografia e gatilhos de vida baixa.
- **IA** (`battle_unit/ai/`): máquina de estados com Perseguir, Atacar, Lançar habilidade, Travado e Atordoado. O estado Atordoado é novo e é usado pelo Curto-Circuito, pelo Thermal Throttling e pelos empurrões.

## Sistemas implementados

### Personagens (18)
| Família | Personagem | Custo | Função | Habilidade | Especial |
|---|---|---|---|---|---|
| O'Reilly | Python | 1 | Atirador | Script Rápido: + vel. de ataque | Zen do Python: + vel. de ataque por aliado de custo 1 adjacente |
| O'Reilly | Perl | 2 | Tanque | Regex Blindado: escudo | Corcova: + vida por item equipado |
| O'Reilly | Fedora | 2 | Lutador | Investida: dano, empurra e atordoa | |
| O'Reilly | GNU | 3 | Suporte | Copyleft: cura em área + vel. de ataque | |
| O'Reilly | Vim | 3 | Assassino | :wq!: salta no inimigo com menos vida | Roubo de vida 15% |
| O'Reilly | PostgreSQL | 4 | Tanque | Transação ACID: dano ao redor, armadura e cura | ROLLBACK; inabalável |
| Robôs Móveis | Drone FPV | 1 | Atirador | Laser Barrage + crítico para o time | 10% de crítico |
| Robôs Móveis | Seguidor de Linha | 1 | Assassino | Curva Fechada: 2 golpes | Após 2,5 s, corre até o inimigo mais distante e fica 0,6 s atordoado ao chegar; **Solda Fria** |
| Robôs Móveis | Roomba | 2 | Tanque | Modo Limpeza: rebate inimigos e limpa debuffs | |
| Automação | Esteira Rolante | 1 | Suporte | Fluxo de Produção: empurra linhas inimigas | Imóvel |
| Automação | Braço Mecânico | 3 | Lutador | Pick-and-Place: puxa o inimigo mais frágil | |
| Automação | Impressora 3D | 4 | Suporte | Impressão 3D: escudos + imprime um Mini-drone | **Solda Fria** |
| Combate | Robô Sumô | 1 | Tanque | Empurrão de Borda | |
| Combate | Serra Circular | 3 | Lutador | Disco Giratório: dano em área | Cleave, acelera a cada abate; **Superaquecimento** |
| Combate | Martelo Pneumático | 4 | Lutador | Pistão: golpe enorme, atordoa e empurra | |
| Cibernética | Robô K9 | 2 | Assassino | Roer os Fios: **Curto-Circuito** + reduz armadura | Caça a retaguarda; ataques reduzem armadura |
| Cibernética | Drone Soldador | 2 | Suporte | Solda a Quente: cura os mais feridos | **Solda Fria** |
| Cibernética | Torreta Sentinela | 3 | Atirador | Rajada | Imóvel, alcance 7; **Superaquecimento** |

**Mecânicas especiais do GDD:**
- **Superaquecimento:** cada ataque aquece a unidade e aumenta a velocidade de ataque. Com a barra cheia, a unidade para (*Thermal Throttling*) e solta uma explosão térmica.
- **Curto-Circuito:** dano em área, e os inimigos atingidos travam por 1 s.
- **Solda Fria:** a habilidade pode falhar ou sair duas vezes sem gastar mana.

### Composições (10)
Cada personagem tem **1 família + 1 função**. A borda do painel mostra o nível ativo (bronze, prata, ouro). Clique na composição para ver os bônus e os membros: verde = no tabuleiro, azul = no banco, apagado = você ainda não tem.

| Composição | Níveis | Bônus |
|---|---|---|
| O'Reilly | 2/4/6 | Mana inicial e dano; com 6, o time todo recebe |
| Robôs Móveis | 2/3 | Movimento e vel. de ataque (+crítico) |
| Automação | 2/3 | Habilidades mais baratas (+escudo inicial) |
| Combate | 2/3 | Armadura + frenesi abaixo de 50% de vida |
| Cibernética | 2/3 | Aprendizado: + dano a cada acerto (acumula) |
| Tanque | 2/4 | + vida máxima |
| Lutador | 2/4 | + dano e roubo de vida |
| Assassino | 2/3 | Chance e dano de crítico |
| Atirador | 2/3 | Vel. de ataque (+alcance) |
| Suporte | 2/4 | Regeneração para o time todo (+mana) |

Os inimigos também recebem os bônus das próprias composições.

### Itens
- **Componentes:**
  - Resistor: +2 de armadura;
  - Capacitor: +10 de mana e descarga elétrica no 1º ataque;
  - LED RGB: buff aleatório de dano, cura ou mana;
  - Transistor: + vel. de ataque;
  - Bateria Li-Ion: + vida.
- **Combinados:** são 15, um para cada par de componentes. Por exemplo:
  - Bobina de Tesla: Curto-Circuito a cada 3 ataques;
  - Overclock: + vel. de ataque, mas dá Superaquecimento;
  - Nobreak: escudo de emergência;
  - Fusível: sobrevive a um golpe letal.
- Até 3 itens por unidade. Soltar um componente numa unidade que já tem o par certo combina os dois.
- **Remover item:** botão direito na unidade e clique no item. Ele volta para o inventário.
- **Merge sem perder itens:** ao combinar 3 unidades, os itens vão para a unidade resultante. O que não couber volta ao inventário. Se os 8 espaços do inventário estiverem cheios, o item espera numa fila.

### Run, economia e chefe
- **Mapa:** 10 andares e 5 faixas.
  - O andar 1 é sempre batalha, o andar 9 é sempre descanso e o andar 10 é o chefe.
  - Todo mapa tem pelo menos uma loja e uma elite.
- **Economia** (depois de cada combate):
  - renda de 8, mais 1 a cada 2 andares;
  - juros de 1 a cada 10 de ouro guardado, até 5;
  - bônus de sequência de vitórias ou de derrotas (até +4);
  - +2 por vitória;
  - +2 de XP;
  - nova loja de unidades de graça.
- **Inimigos:**
  - montados com os personagens do jogo, a partir de um orçamento que cresce a cada andar e de uma família-tema por andar;
  - tanques e lutadores ficam na frente, suportes e atiradores atrás;
  - as elites têm mais orçamento e carregam itens.
- **Chefe Ransomware:**
  - é imóvel;
  - criptografa unidades do jogador, que ficam sem ganhar mana e mais lentas;
  - invoca Bugs e Malwares;
  - abaixo de 50% de vida ativa o *Backup Criptografado*, um escudo grande, e fica enfurecido.
- **Fim de run:** derrotas tiram vida da run. As telas de fim de run e de vitória oferecem nova run ou voltar ao menu.

### Onde ajustar o balanceamento
| O quê | Arquivo |
|---|---|
| Atributos, habilidade (valores por tier e parâmetros) e passiva de cada personagem | `data/units/*.tres` |
| Bônus de cada nível das composições | `data/traits/*.tres` |
| Itens e receitas | `data/items/*.tres`, `data/items/item_db.tres` |
| Economia, run, inimigos, Superaquecimento, Curto-Circuito, Solda Fria, chefe | `data/balance/balance_config.tres` |
| Eventos | `data/run/events/*.tres` |

Os textos das habilidades usam marcadores: `{valor}` vira os valores por tier e `{nome}` vira um parâmetro. Assim a descrição acompanha o número quando ele muda.

## Testes

Os testes automatizados rodam sem janela (headless):

```bash
Godot --headless --path . res://tests/smoke_test.tscn     # batalhas aleatórias, chefe e merge de itens
Godot --headless --path . res://tests/run_test.tscn       # joga uma run inteira
Godot --headless --path . res://tests/load_all_test.tscn  # carrega todas as cenas e recursos
Godot --path . res://tests/screenshot_test.tscn -- --out=C:/pasta  # captura telas (abre janela)
```

## Status atual

**Em desenvolvimento.** O Ato 1 é jogável do começo ao fim. O que já existe e o que falta estão detalhados em [`docs/RELATORIO.md`](docs/RELATORIO.md).

## Próximos passos

- [ ] Metaprogressão e desbloqueios (GDD 5.2): conquistas de progressão natural, de desafio e de maestria
- [ ] Salvar a run em andamento
- [ ] Ato 2 e novos chefes
- [ ] Animações de ataque próprias para cada personagem (arte)
- [ ] Ajuste fino de balanceamento com partidas reais
- [ ] Fonte com acentos: hoje os textos dentro do jogo ficam sem acentos (só o menu mantém)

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
