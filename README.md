# Cristais do Horizonte



Jogo de ação e exploração 3D com mundo infinito gerado proceduralmente, desenvolvido como trabalho final da disciplina de Geração Procedural.



## Equipe

***Otto Yshiro Osawa de Souza***



## Tecnologias Utilizadas

**Motor:** Godot Engine 4.x

**Linguagem:** GDScript



## Downloads e Demonstração

**Build Executáveis (Windows/Linux):** https://drive.google.com/drive/folders/1JYmbIifRj0z66SKlqCQIylEPD-q5SLUD?usp=sharing

*Instrução:* Baixe todos os arquivos localizados nas respectivas pastas (`.pck` e `.exe` ou `.x86_64`) e execute o executável.

**Vídeo de Gameplay (até 5 min):** https://youtu.be/luqlR5muBEc



## Controles

**`W A S D`:** Movimentação do personagem

**`Mouse`:** Controle da câmera

**`Espaço`:** Pular

**`Clique Esquerdo`:** Atacar com a espada

**`E`:** Interagir com o quadro de missões / NPC

**`ESC`:** Fechar janelas de interface / Liberar cursor do mouse

**`F4`:** Salvar progresso manualmente (`user://savegame.json`)



## Conceitos de Geração Procedural Implementados

**Terreno por Ruído e Chunks com Floating Origin:** O mundo é dividido em chunks carregados dinamicamente ao redor do jogador. Um sistema de *Floating Origin* desloca a origem do mundo a cada limite de distância percorrido para evitar imprecisões de ponto flutuante em mapas extensos.

**Itens e Inimigos Determinísticos com Persistência:** A distribuição de cristais e inimigos utiliza sementes derivadas das coordenadas de cada chunk, associando chaves únicas a cada item coletado para impedir o reaparecimento após salvar/carregar.

**Caverna Procedural:** Estrutura subterrânea integrada à geração do terreno.



## Diferenças em relação ao GDD

**Exemplo 1 - Ajuste de Escopo/Mecânica:** *Sistema de regeneração fora de combate:* Adicionada recuperação gradual de vida após 4 segundos sem sofrer dano e fora do raio de perseguição dos inimigos, equilibrando a dificuldade durante a exploração de chunks distantes.

**Exemplo 2 - Ajuste de Persistência no Reinício:** *Restauração condicional de sessão:* Ao morrer e reiniciar a partida, o jogo verifica se houve salvamento na sessão atual para restaurar o último checkpoint, mantendo o reinício limpo caso nenhum save tenha sido realizado.


