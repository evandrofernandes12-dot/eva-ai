# Guia para começar um jogo novo com a base do Fenda Kart

Para quem for criar o **jogo de aventura** (outra conversa, outro repositório). O Fenda Kart serve de
**referência só para leitura**: copie as ideias e os arquivos úteis, não altere nada aqui.
O código está em `evandrofernandes12-dot/eva-ai`, branch **`ccr-62111919-vl22sn`** (não na `main`), pasta `chavinhos-kart/`.

## O que o jogo novo é
- Aventura 3D em terceira pessoa no estilo dos clássicos de explorar, lutar, resolver enigmas e vencer chefes.
- História, nomes, personagens, símbolos, músicas e mapas **originais**. Zelda é só referência de gênero:
  nada de Link, Hyrule, Triforce, Master Sword nem versões levemente alteradas.
- Separado do Fenda Kart: outro repositório, outro nome, outro link e outra pasta de progresso salvo.
- A decidir com quem pediu: história e herói, tema do mundo, se usa algo do universo "Fenda do Tempo", um jogador ou online.

## Como trabalhar com quem pediu
- Responder em português do Brasil, simples e curto. A pessoa não programa.
- Ela testa no **iPhone (Chrome, deitado)** e no **tablet**: tudo tem de funcionar por toque.
- Entregar sempre **um link** que abre no navegador. Avisar claramente quando estiver no ar.
- Em mudanças grandes: explicar antes, mostrar imagem ou vídeo, esperar a aprovação e só então colocar no jogo.
- Mostrar o número da versão no menu, para ela conferir que recebeu a atualização.

## Base técnica que funcionou
| Assunto | Solução | Onde olhar |
|---|---|---|
| Motor | Godot 4.3, GDScript com tipos, física a 60 passos/s | `project.godot` |
| Navegador | Exportação Web, tela 1280x720 que se adapta | `export_presets.cfg`, `tools/exporta_web.sh` |
| Publicação | GitHub Actions testa, exporta e publica no GitHub Pages | `../.github/workflows/deploy-web.yml` |
| Versão de teste | `[teste]` na mensagem do commit publica em `/teste/` sem mexer no jogo no ar | mesmo arquivo |
| Cache do iPhone | Nome dos arquivos muda a cada versão; `versao.txt` diz o que está no ar | `tools/versionar_web.sh` |
| Carregamento | Jogo principal pequeno e mapas extras em pacotes `.pck` baixados em segundo plano | `tools/empacota.gd`, `scripts/track/SecretLib.gd` |
| Estado global | Autoloads: Global, Save, AudioManager, NetworkManager, Transition | `scripts/autoload/` |
| Formas 3D por código | Fábrica de peças arredondadas, materiais e junção de malhas (essencial para o desempenho) | `scripts/kart/ProcMesh.gd` |
| Personagens | Montados por código, com animação própria | `scripts/kart/KartVisuals.gd`, `Fenda*.gd` |
| Natureza | Capim, pedras e árvores repetidos com pouco custo | `scripts/track/Nature.gd` |
| Luz e cor | `polish(env)`: ACES, brilho suave; exposição ajustada por cenário | `scripts/track/TrackBase.gd`, `TrackSecret.gd` |
| Efeitos | Portal, lava, brilho e porta que quebra como espelho | `assets/shaders/`, `PortalFX.gd` |
| Cenas filmadas | Câmera por etapas, que espera se o aparelho engasgar | `scripts/track/PortalShow.gd` |
| Toque | Botões grandes, direcional ajustável e tela para configurar | `scripts/ui/TouchControls.gd`, `ControlsEditor.gd` |
| Interface | Botões, cores e textos num só lugar | `scripts/ui/UIStyle.gd` |
| Som | Efeitos e música gerados por código | `scripts/autoload/AudioManager.gd` |
| Online | Servidor Godot dedicado no Render, por WebSocket; servidor e jogo na mesma versão | `NetworkManager.gd`, `../Dockerfile` |

Texturas e céus vêm de ambientCG e Poly Haven (CC0). Registrar a licença de tudo o que for baixado.

## O que muda numa aventura
- `KartController` e `KartAI` não servem: fazer personagem com andar, correr, pular, rolar, atacar, defender e mirar no inimigo.
- `FollowCamera` vira câmera que gira com o dedo e não atravessa paredes.
- `TrackPath` vira mapa por regiões, carregadas conforme o herói chega.
- Peças novas: vida, inimigos, itens e inventário, chaves e portas, baús, conversas, missões, mapa e pontos de salvamento.
- Controles de toque: direcional à esquerda; atacar, pular, defender e usar item à direita.

## Lições que custaram caro
1. O desempenho no celular depende da quantidade de malhas soltas: juntar com `merge_meshes` e reduzir a resolução em telas de toque.
2. Conferir no navegador, com imagens da exportação feita na nuvem. Testes de lógica não pegam placa virada, cor lavada ou câmera tapada.
3. Criar desde cedo atalhos para abrir direto em qualquer cena (aqui: `--ensaio` e `--foto`).
4. Manter um jogador-robô que joga sozinho nos testes: se ele não termina a fase, a versão não é publicada.
5. Nunca mudar a pasta nem o arquivo do progresso salvo depois do lançamento.
6. Texto e botões precisam ser conferidos em tela deitada pequena, sem cobrir a ação.
7. O áudio no iPhone só começa depois do primeiro toque.
8. Commits com `[skip ci] [skip render]` não publicam nada.

## Ordem sugerida
1. Conversa curta sobre história, herói e mundo, com imagens de proposta para aprovar.
2. Primeira versão pequena e já no link: uma vila, um campo, três inimigos e uma espada, com bons controles de toque.
3. Um templo com enigmas, chave, item novo e chefe.
4. Mundo maior, missões, mapa e mais templos.
