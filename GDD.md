# Assemble — Documento de Design (GDD)

Legenda de status (vinda do documento original da equipe):
- ✅ **FEITO** — já implementado no jogo
- 🟡 **INCOMPLETO** — existe no jogo, mas falta terminar/melhorar
- 🟠 **NÃO IMPLEMENTADO** — nada disso existe no jogo ainda

Responsáveis: **Vitor** (composições, combos, habilidades, itens, runs) · **Salles** (personagens/arte, músicas, tabuleiro/background).
⚠️ Background/tabuleiro é responsabilidade do Salles — não alterar.

---

## 1. Conceito
Auto battler / auto chess. Reunir personagens baseados no folclore da computação (mascotes de linguagens e sistemas) e em robôs, cada um com animações de ataque próprias, posicionados estrategicamente no tabuleiro. Há uma sequência de inimigos balanceados de forma inteligente e, ao final do Ato 1, uma batalha contra um chefe.

## 2. Personagens 🟡
Os sprites de todos os personagens já estão na pasta de assets do projeto. As famílias abaixo são a base natural para as **composições (traits/sinergias)**.

### O'Reilly (mascotes de linguagens/sistemas)
- **A Píton (Python):** velocidade, invocação ou facilidade de uso (talvez bônus se houver outras unidades "simples" ao lado).
- **O Camelo (Perl):** resistente, tanque ou "carregador" de buffs pesados de itens/magias.
- **O Gnu (GNU/Linux):** buffs de "Open Source" — bônus de velocidade de ataque ou regeneração para aliados adjacentes.
- **O Morcego (Vamp/Vim):** rápido, assassino, rouba vida.
- **O Elefante (PostgreSQL):** tanque colossal, difícil de mover, muita defesa e estabilidade.
- **O Touro (Fedora/Linux):** agressivo, investida que quebra a linha de frente inimiga.

### Robôs Móveis (Locomoção)
- **Carrinho Seguidor de Linha:** lutador ágil que corre direto para a retaguarda inimiga, ou ganha velocidade de ataque ao se mover em linha reta.
- **Robô Aspirador (Roomba):** tanque irritante que rebate inimigos ao colidir e "limpa" debuffs do próprio time a cada investida.
- **Drone FPV / Câmera:** longo alcance/suporte; revela furtivos e aumenta precisão/chance de crítico dos aliados.

### Automação Industrial (Ferramentas e Manipulação)
- **Braço Mecânico (Pick-and-Place):** corpo a corpo; puxa o inimigo mais frágil da retaguarda para a frente ou arremessa um aliado em perigo para longe.
- **Esteira Rolante:** estrutura estática/semi-estática que empurra aliados ou inimigos para posições do grid, controlando o fluxo da batalha.
- **CNC / Impressora 3D:** retaguarda; "fabrica" pequenos drones ou escudos temporários para aliados durante o combate.

### Robôs de Competição e Combate (Robot Wars / BattleBots)
- **Robô de Serra Circular (Spinner/Wedge):** corpo a corpo, dano em área à frente (cleave); ganha velocidade de movimento a cada inimigo derrubado.
- **Robô de Martelo / Pneumático:** golpe devastador a cada poucos segundos que atordoa (stun) e empurra o alvo para trás.
- **Robô Sumô (Autônomo de Borda):** especialista em empurrar tanques inimigos para desalinhar a formação.

### Cibernética e Redes Neurais
- **Robô K9 / Cão Guardião:** batedor ágil que morde a retaguarda e aplica "Redução de Armadura" (roendo os fios).
- **Torreta Sentinela:** não se move; alcance longo/global, atira muito rápido no inimigo mais próximo.
- **Drone de Manutenção (Soldador):** voa ao redor da linha de frente "soldando" e restaurando HP dos aliados.

## 3. Itens 🟡
A mecânica de itens já existe; falta melhorar e definir atributos.
- **Resistor:** reduz o dano recebido.
- **Capacitor:** acumula energia e solta uma descarga elétrica no primeiro ataque básico.
- **LED RGB:** muda a cor do robô e concede buff aleatório (Vermelho = Dano, Verde = Cura, Azul = Mana).

## 4. Mecânicas especiais 🟠
- **Superaquecimento (Overheating):** alguns robôs poderosos têm barra de calor. Quanto mais atacam, mais rápido batem; quando o medidor estoura, entram em *Thermal Throttling* (ficam parados resfriando alguns segundos), mas causam uma explosão térmica ao redor.
- **Curto-Circuito (Short Circuit):** habilidade de área — faíscas que causam dano e fazem os inimigos atingidos "travarem" (perdem o ataque por 1 segundo).
- **Solda Fria (Loose Connection):** traço passivo caótico — chance de falhar a habilidade, mas também chance de disparar a habilidade duas vezes sem gastar mana.

## 5. Loop principal 🟡
Runs com mecânicas de roguelite: o jogador é recompensado ao longo da run e desbloqueia personagens, atributos, composições, itens e metaprogressão.

### 5.1 Lobby ✅
Uma "IDE" com botão "run" à direita, opções à esquerda com submenus, comentários ao clicar em algo desbloqueado.

### 5.2 Requisitos de desbloqueio 🟠
- **Progressão natural:** só tempo/exploração. Ex.: "Chegar ao Ato 2 pela primeira vez", "Vender 10 unidades na loja". Desbloqueia o básico que ensina as mecânicas.
- **Desafio / estilo de jogo:** força experimentação. Ex.: "Vencer uma batalha com menos de 10% de vida", "Ativar uma sinergia de 4 unidades de Programação Funcional".
- **Conquistas de sistema:** maestria de longo prazo. Ex.: "Derrotar o Chefe do Ato 1 usando apenas 3 unidades".

### 5.3 A run 🟠
Uma árvore (estilo binária/árvore de busca) de nós com ramificações: o jogador escolhe entre caminhos distintos, com recompensas diferentes. Ideia do Vitor: sequência estilo **Mewgenics** — batalhas e encontros em sequência até um chefe final.

## 6. Inimigos ✅
Os inimigos são os próprios personagens do jogo, posicionados de forma inteligente a cada nível: desafiadores, mas nunca impossíveis.

## 7. Chefe final 🟠
Por enquanto, um chefe ao final do Ato 1.

## 8. Controles ✅
1. Pegar e arrastar personagens do tabuleiro e do banco.
2. Comprar personagens da loja e colocar no campo ou no banco.
3. Clicar no personagem para ver atributos e habilidades.

## 9. Já implementado (cronograma do tutorial)
Partículas e mapa de fundo · unidades e arrastar · fixar/realçar unidades · movimentação e surgimento · venda e compra · prevenção de bugs · combinar unidades (merge) · IA, combate e habilidades · preparação e gerenciamento de batalhas · movimentação · gerenciamento de memória · combate corpo a corpo, à distância e cast de habilidades · itens e ferramentas.

**Parcial ou sem marcação de "feito":** sistema de poderes (vídeo 12), efeitos sonoros e música (vídeo 13), vídeos 22–23 de combate, trait tracking e sistema de modificação (vídeos 25–26), sistema de itens + tooltip + bugfixes (vídeos 27–29).

Referência: série "Godot 4 Autobattler Tutorial".
