# Plano de implementação — branch `implementacoes-finais`

Base: `GDD.md` + análise do código atual (Godot 4.7, GDScript).

## Princípios
- **Estender, não reescrever.** Reaproveitar `UnitStats`, `BattleUnit`, `UnitAI` (máquina de estados), `ItemHandler`/`ItemDB`, `Trait`/`TraitBonus`, `TraitTracker`, `Shop`, `UnitCombiner` e `BattleHandler`.
- **Não tocar** em background, tabuleiro (tilemaps), músicas nem arte. Os sprites são só *referenciados*: personagens em `rogues.png`, monstros do chefe em `monsters.png` e itens em `items.png`.
- **Balanceamento em dados:**
  - atributos, habilidades e passivas de cada personagem → `data/units/*.tres`;
  - traits e bônus → `data/traits/*.tres`;
  - itens → `data/items/*.tres`;
  - economia, run, inimigos e mecânicas globais → `data/balance/balance_config.tres`;
  - eventos → `data/run/events/*.tres`.
- **Um commit por fase.** Depois de cada fase, verificar com o Godot 4.7.2 em linha de comando (`--headless`).

## Mapeamento de sprites (`rogues.png`, coordenadas x,y)
| Família | Personagem | Sprite |
|---|---|---|
| O'Reilly | Python (0,0), Perl (1,0), GNU (2,0), Vim (3,0), PostgreSQL (4,0), Fedora (0,1) | animais da O'Reilly |
| Robôs Móveis | Seguidor de Linha (1,1), Roomba (2,1), Drone FPV (3,1) | |
| Automação | Braço Mecânico (4,1), Esteira (0,2), Impressora 3D (1,2) | |
| Combate | Serra Circular (2,2), Martelo Pneumático (3,2), Robô Sumô (4,2) | |
| Cibernética | K9 (0,3), Torreta (1,3), Drone Soldador (2,3) | |
| Invocação | Mini-drone impresso (2,4) | |
| Chefe | Ransomware (`monsters.png` 1,3) + Malware (2,2) e Bug (0,0) como lacaios | |

## Fase 1 — Personagens
- Estender `UnitStats` com:
  - `spritesheet` (inimigos podem usar o próprio personagem), `visual_scale`;
  - dados de habilidade: nome, descrição com marcadores, `ability_values` por tier e `ability_params`;
  - passiva (`passive_id` + descrição);
  - flags `immobile`, `overheat`, `loose_connection`, `displacement_immune`;
  - `crit_chance`, `lifesteal`, `move_speed`, `target_priority`.
- `BattleUnit` ganha uma API de combate: `take_damage` (armadura, escudo, crítico, roubo de vida, crédito de abate), `heal`, `add_shield`, `stun`, `gain_mana` e sinais `attack_landed`, `took_damage`, `killed_enemy`.
- Novo `StatusHandler` (escudo, debuffs, regeneração, criptografia), novo `StunnedState` na FSM e deslocamento no grid (`UnitNavigation.move_unit_to_tile`, empurrar e puxar).
- Mecânicas do GDD:
  - **Superaquecimento**: componente `Overheat` (Serra Circular, Torreta e o item Overclock);
  - **Curto-Circuito**: efeito em área com dano e "trava" de 1 s (K9 e item Bobina de Tesla);
  - **Solda Fria**: no `CastState`, chance de falhar ou de lançar 2x (Seguidor de Linha, Soldador, Impressora 3D).
- 18 personagens com uma habilidade única cada (14 habilidades novas; Drone e Sumô adaptados).
- Custo e raridade de 1 a 4 ouro; pool ajustado.

## Fase 2 — Composições
- **5 famílias:** O'Reilly 2/4/6, Robôs Móveis 2/3, Automação 2/3, Combate 2/3, Cibernética 2/3.
- **5 funções:** Tanque 2/4, Lutador 2/4, Assassino 2/3, Atirador 2/3, Suporte 2/4.
- Cada personagem tem 1 família + 1 função.
- `TraitBonus` genérico (`StatTraitBonus`) mais bônus especiais (frenesi, aprendizado), com alvo "membros" ou "todos os aliados".
- Os inimigos também recebem os bônus das próprias composições.
- Interface:
  - painel de traits em 2 colunas com cor por nível (bronze/prata/ouro);
  - clique (esquerdo ou direito) abre um detalhe com os bônus de cada nível e os retratos dos membros, destacando os que estão no tabuleiro e os que estão no banco.
- O tooltip da unidade passa a mostrar traits, atributos, habilidade e passiva.

## Fase 3 — Itens
- Novo `EffectItem` (atributos simples em campos + efeitos especiais por flag).
- 5 componentes (Resistor, Capacitor, LED RGB, Transistor, Bateria) e 15 combinados (todas as combinações de 2 componentes têm receita).
- Remover item: clicar no item dentro do tooltip da unidade, na fase de preparação, devolve o item ao inventário.
- Inventário com fila de espera quando os 8 espaços estão cheios, para que nada se perca.
- Correção do merge: os itens das 2 unidades consumidas vão para a unidade resultante; o que não couber volta ao inventário.
- Itens instanciados com `duplicate()`, para não compartilharem estado entre unidades.

## Fase 4 — Run, economia e chefe
- `RunController` dentro da Arena, com overlay de mapa, para não perder o time ao trocar de cena.
- **Mapa:** 10 andares em colunas, 5 faixas, caminhos ramificados ao estilo Slay the Spire.
  - Nós: batalha, elite, evento, loja, descanso e chefe.
  - O andar 8 é sempre descanso e o 9 é o chefe.
- **Economia:**
  - renda base + juros (1 a cada 10 guardados, teto de 5) + bônus de sequência de vitórias ou derrotas + bônus de vitória;
  - +XP passiva por combate e reroll grátis da loja após cada combate.
- **Inimigos:** gerador por orçamento que cresce por andar, escolhe um tema (família), usa custo máximo por andar e sobe tiers.
  - Posicionamento: tanques e lutadores à frente, assassinos no meio, suporte e atiradores atrás.
  - Elites recebem itens e um orçamento maior.
- **Chefe "Ransomware":**
  - imóvel e com bastante vida;
  - criptografa aliados (sem mana e mais lentos);
  - invoca Bugs e Malwares;
  - abaixo de 50% de vida ganha escudo "Backup criptografado" e fica enfurecido.
- Vida da run, derrota com dano, tela de fim de run e de vitória, limite de tempo de batalha.

## Fase 5 — Finalização
- Rodar o Godot 4.7.2 headless (importação, carregamento de cenas e um smoke test que simula combate), corrigir erros, atualizar o README e escrever `docs/RELATORIO.md`.
