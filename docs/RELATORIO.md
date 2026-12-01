# Relatório — branch `implementacoes-finais`

Este relatório resume o que foi feito em cima do GDD (`GDD.md`), as decisões de design e balanceamento, o que ficou de fora ou pode ter bugs, e o que testar no editor.

Commits, um por fase:
1. `Adiciona GDD e plano de implementação` (`docs/PLANO_IMPLEMENTACAO.md`)
2. `Fase 1: personagens do GDD e mecânicas especiais`
3. `Fase 2: composições (famílias do GDD + funções) e interface`
4. `Fase 3: itens, remoção de itens e correção do merge`
5. `Fase 4: run com mapa de nós, economia, inimigos e chefe Ransomware`
6. `Fase 5: verificação, README e relatório`

Não foram alterados background, tabuleiro (tilemaps), músicas nem arte. Os sprites existentes são só referenciados:
- personagens: `rogues.png`;
- chefe e lacaios: `monsters.png`;
- ícones dos itens: `items.png`;
- ícones das composições: `traits/*.png` e retratos dos personagens.

---

## 1. O que foi implementado

### Fase 1 — Personagens e mecânicas
- **18 personagens** do GDD, cada um com sprite, atributos por tier, custo de 1 a 4, habilidade única e, em alguns casos, uma passiva. As tabelas completas estão no `README.md`.
- **Mini-drone:** invocação da Impressora 3D.
- **Mapeamento de sprites** (`rogues.png`, coluna × linha):

  | Personagem | Sprite | Personagem | Sprite | Personagem | Sprite |
  |---|---|---|---|---|---|
  | Python | 0,0 | Perl | 1,0 | GNU | 2,0 |
  | Vim | 3,0 | PostgreSQL | 4,0 | Fedora | 0,1 |
  | Seguidor | 1,1 | Roomba | 2,1 | Drone FPV | 3,1 |
  | Braço | 4,1 | Esteira | 0,2 | Impressora 3D | 1,2 |
  | Serra | 2,2 | Martelo | 3,2 | Sumô | 4,2 |
  | K9 | 0,3 | Torreta | 1,3 | Soldador | 2,3 |
  | Mini-drone | 2,4 | | | | |

  A linha 4 de `rogues.png` tem mais 3 sprites sem uso (0,4; 1,4; 3,4), que ficam livres para personagens futuros.
- **Motor de combate estendido, sem reescrever o original:**
  - `BattleUnit.take_damage/heal/add_shield/stun/gain_mana` e sinais de evento;
  - `StatusHandler`;
  - `StunnedState` na máquina de estados;
  - deslocamento no grid: empurrar, puxar e saltar.
- **Mecânicas do GDD:**
  - Superaquecimento: Serra Circular, Torreta e o item Overclock;
  - Curto-Circuito: Robô K9 e os itens Bobina de Tesla e Fusível;
  - Solda Fria: Seguidor de Linha, Drone Soldador e Impressora 3D.

### Fase 2 — Composições
- **5 famílias do GDD + 5 funções.** Cada personagem tem exatamente 2 composições.
- **Os bônus são dados editáveis**, em três tipos:
  - `StatTraitBonus`: atributos, mana, regeneração, escudo, alcance e salto;
  - `FrenzyTraitBonus`: Combate;
  - `LearningTraitBonus`: Cibernética.
- **Interface:**
  - painel em 2 colunas, com borda bronze/prata/ouro conforme o nível;
  - clique numa composição mostra os bônus por nível e os retratos dos membros, marcando os que estão no tabuleiro, no banco ou que você ainda não tem.

### Fase 3 — Itens
- `EffectItem` permite criar itens só com dados.
- **5 componentes e 15 combinados**, com receitas para todas as combinações.
- Remoção de item pelo tooltip da unidade.
- Fila de espera no inventário.
- **Correção do merge:** os itens das unidades consumidas vão para a resultante, e o que não couber volta ao inventário.
- **Bugs antigos corrigidos:**
  - itens compartilhavam a mesma instância entre unidades;
  - um espaço vazio ainda contava como ocupado;
  - a receita só era testada com o 1º componente equipado.

### Fase 4 — Run, economia e chefe
- **Mapa de nós com ramificações**, com batalha, elite, evento, loja, descanso e chefe.
- **Economia entre os nós:** juros, sequências, bônus de vitória, XP e loja renovada de graça.
- **Gerador de inimigos** com orçamento por andar, família-tema, tiers e posicionamento por função. Elites recebem itens.
- **Chefe Ransomware** com mecânicas próprias.
- **6 eventos temáticos:** Stack Overflow, Merge Conflict, Doação Open Source, Hackathon, Ferro-velho e Code Review.
- Telas de fim de run e de vitória.

### Fase 5 — Verificação
O projeto foi verificado com o Godot 4.7.2 em linha de comando:
- importação sem erros de script;
- `tests/load_all_test.tscn`: carrega e instancia as 121 cenas e recursos sem falhas;
- `tests/smoke_test.tscn`: 8 batalhas com times e itens aleatórios, 3 batalhas contra o chefe e um teste de merge que confere que nenhum item some nem duplica;
- `tests/run_test.tscn`: um bot joga runs inteiras até o fim;
- `tests/screenshot_test.tscn`: captura as telas principais para revisão visual.

Erros encontrados e corrigidos durante a verificação:
- acesso a unidades já destruídas;
- mudanças de física dentro de callbacks;
- lambdas que sobreviviam à unidade;
- conexão de sinal duplicada com velocidade de ataque muito alta;
- HUD sobreposta ao botão de batalha;
- avisos que dividiam o popup com os tooltips.

---

## 2. Decisões de design e balanceamento

**Valores centralizados**
- Os números de cada personagem, composição, item e evento ficam nos próprios `.tres`.
- Os números globais ficam em `data/balance/balance_config.tres`.
- O código não tem números de balanceamento espalhados. A exceção são valores padrão usados quando um parâmetro está ausente.

**Escala dos personagens**
- Por tier, a vida cresce ×1,6 / ×2,6 e o dano ×1,5 / ×2,25.
- Os valores-base seguem a escala do jogo original (vida entre 20 e 110, dano entre 2 e 9).

**Funções dos personagens**
- **Tanques** (Perl, PostgreSQL, Roomba, Sumô): muita vida e armadura.
- **Assassinos** (Vim, Seguidor, K9): rápidos e com dano alto.
- **Atiradores** (Python, Drone, Torreta): à distância.
- **Suportes** (GNU, Esteira, Impressora, Soldador): curam, dão escudo ou controlam o campo.

**Custo e raridade**
- O custo vai de 1 a 4, e a raridade acompanha o custo.
- Pool: 12 cópias de cada personagem de custo 1, 10 de custo 2, 8 de custo 3 e 6 de custo 4.
- As tabelas originais de chance da loja por nível foram mantidas.

**Dano**
- Ataques básicos são reduzidos pela armadura.
- Habilidades, Curto-Circuito e a explosão térmica ignoram armadura.
- Poder de habilidade: cada ponto dá +1% de efeito.

**Mana**
- +10 por ataque (como antes).
- **Novo:** +3 ao receber golpe, para que os tanques também lancem habilidades.
- O crítico causa ×1,5 de dano.

**Composições**
- As famílias com 3 membros ativam com 2 e 3; a O'Reilly ativa com 2, 4 e 6.
- As funções ativam com 2 e 4 (Tanque, Lutador, Suporte) ou com 2 e 3 (Assassino, Atirador).
- Assim nenhuma composição exige mais unidades do que existem, e as de 2 são fáceis de ativar.
- Bônus que valem para o time todo (Suporte, O'Reilly com 6) abrem espaço para composições mistas.

**Economia** (inspirada em TFT, com nós de StS)
- O jogo começa com **15 de ouro e nível 2**. O original começava com 50 de ouro, o que tornaria os juros irrelevantes.
- Renda de 8 por combate + 1 a cada 2 andares, juros de 1 a cada 10 guardados (máx. 5), sequência de +1/+2/+3/+4 e +2 por vitória. Elite dá +6 de ouro e batalha normal tem 50% de chance de componente. Esses valores foram aumentados depois do primeiro teste, em que as recompensas estavam fracas.
- Guardar ouro rende até +5 por combate, mas significa um time mais fraco agora: é a decisão estratégica pedida.

**Inimigos**
- O orçamento por andar é `[2, 3, 5, 7, 9, 12, 14, 17, 19]` e a quantidade máxima de unidades é `[2, 2, 3, 3, 4, 4, 5, 5, 6]`.
- Os inimigos usam as mesmas composições e recebem os mesmos bônus. Cada andar tem 60% de chance de unidades da família-tema, para que o inimigo tenha sinergia.

**Derrota**
- Custa 2 + andar×0,5 + soma dos tiers inimigos vivos, com teto de 10.
- Contra o chefe, custa 10 e você pode tentar de novo enquanto tiver vida. A vida da run começa em 30.

**Chefe**
- 800 de vida, armadura 3, alcance 8, imóvel.
- Criptografa 2 unidades a cada 7 s por 3 s.
- Invoca 2 lacaios a cada 9 s (máximo de 4 vivos).
- O Backup dá um escudo de 30% da vida e +50% de velocidade de ataque.
- Nos testes, um time forte (7 unidades tier 2 com itens combinados) venceu 3 de 3 lutas. Ele é vencível, mas pode estar fácil para um time bem montado. Ajuste em `data/units/boss/ransomware.tres` e no grupo "Chefe" do `balance_config.tres`.

---

## 3. O que ficou incompleto ou pode ter bugs

### Não implementado (fora das fases pedidas ou depende de arte)
- **Metaprogressão e desbloqueios** (GDD 5.2) e salvamento da run.
- **Ato 2.**
- **Animações de ataque únicas por personagem.** Todos usam as animações genéricas (precisa de arte).

### Simplificações em relação ao GDD
- **Drone FPV:** "revela furtivos" não existe, porque o jogo não tem furtividade. Ele aumenta o crítico do time, que é a outra parte da descrição.
- **Roomba:** "rebate ao colidir" virou a habilidade *Modo Limpeza*, que rebate os inimigos colados e limpa debuffs.
- **Esteira Rolante:** empura só inimigos. Empurrar aliados seria confuso de controlar.
- **Torreta:** o alcance é longo (7), não global.
- **Python:** o bônus de "unidades simples ao lado" é calculado só no início da batalha.

### Pontos de atenção
- **Balanceamento:** só foi testado por bots, que não compram, não usam itens e não montam sinergias. O bot perde no meio do ato, mas um jogador deve ir mais longe. Vale jogar algumas runs e ajustar `enemy_budget_per_floor` e a vida do chefe.
- **Itens equipados no meio da batalha:** aplicam só os modificadores (dano, velocidade, armadura, poder). Vida extra, mana inicial e efeitos especiais valem a partir da próxima batalha.
- **Crafting automático no merge:** se um item transferido formar receita com outro da unidade resultante, eles se combinam sozinhos. Isso é transformação, não perda, mas pode surpreender.
- **Empurrões e puxões:** interrompem a ação. Se a unidade estava no meio de um passo, ela "termina" o passo instantaneamente.
- **Tempo esgotado:** 75 s (120 s no chefe) conta como derrota. Para evitar travamentos, quando só sobram unidades imóveis num time, elas passam a andar.
- **Evento sem espaço:** se o evento der uma unidade com o banco cheio, aparece "Sem espaço para unidades!" e a unidade não é entregue.
- **Cores sobrepostas:** o LED RGB, a criptografia do chefe e o frenesi de Combate pintam a unidade, e a última cor aplicada prevalece.
- **Textos sem acentos:** as fontes do jogo não têm ç, ã, é etc., e o Godot usava uma fonte de reserva. Por isso todos os textos dentro do jogo foram convertidos para ASCII. O menu ficou como estava.
- **Assassinos:** foram enfraquecidos depois do primeiro teste. O nível 3 não salta mais; o Seguidor de Linha só salta depois de 2,5 s e fica 0,6 s atordoado ao chegar; Vim e K9 causam menos dano.
- **`TooltipHandler.show_timed_popup`:** passou a mostrar um aviso próprio, que não bloqueia a tela, no topo, em vez de usar o popup dos tooltips.
- **Pasta `tests/`:** fica fora da exportação (filtro `tests/*` no `export_presets.cfg`).

---

## 4. O que testar manualmente no editor

1. **Fluxo completo:** Menu → ENTER → boas-vindas → mapa → escolher batalha → comprar e posicionar → iniciar batalha → relatório → mapa. Vá até o chefe.
2. **Mapa:** o botão "Mapa" deve abrir só para visualização, com o botão "Fechar mapa". Confira os tooltips dos nós e as linhas destacadas para os próximos nós.
3. **Inimigos:** devem aparecer visíveis antes da batalha. Botão direito num inimigo mostra o tooltip completo. O botão de batalha só liga com um encontro preparado e pelo menos 1 unidade no tabuleiro.
4. **Habilidades:** use o botão direito para ver a descrição de cada uma e observe em combate:
   - empurrões (Fedora, Sumô, Martelo, Roomba, Esteira);
   - puxão (Braço);
   - salto (Vim, Seguidor);
   - Curto-Circuito ("travou!", no K9);
   - Superaquecimento (Serra/Torreta ficam avermelhadas e "superaqueceu!");
   - Solda Fria ("falhou!" ou "x2!");
   - ROLLBACK (PostgreSQL);
   - Mini-drone (Impressora 3D).
5. **Composições:** coloque 2 ou 3 unidades da mesma família e veja a borda mudar. Clique na composição para conferir os bônus e os retratos (tabuleiro, banco, não tem).
6. **Itens:**
   - soltar 2 componentes iguais numa unidade combina os dois;
   - botão direito na unidade → clique no item → ele volta ao inventário;
   - com o inventário cheio, o item entra na fila ("+N na fila").
7. **Merge com itens:** compre 3 unidades iguais com itens (até 3 cada) e confira que a resultante fica com até 3 e o resto volta ao inventário.
8. **Economia:** guarde ouro e confira os juros na HUD (abaixo do tabuleiro) e no relatório pós-combate. Teste também sequências de vitórias e de derrotas.
9. **Eventos, loja e descanso:** opções que custam ouro ficam desativadas sem ouro; a loja marca "[vendido]"; o descanso cura ou dá XP.
10. **Chefe:** criptografia (unidades roxas, "criptografado!"), lacaios invocados, "BACKUP CRIPTOGRAFADO!" abaixo de 50% de vida, lacaios somem quando o chefe cai, e tela de vitória.
11. **Fim de run:** perder toda a vida → "Fim da run" → "Nova run" e "Voltar ao menu".
12. **Balanceamento:** jogue 2 ou 3 runs e ajuste `balance_config.tres` (inimigos, economia, chefe) e os `.tres` das unidades.
