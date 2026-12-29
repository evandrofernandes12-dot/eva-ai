# Fenda Kart (Godot 4.3+ / GDScript)

Versão atual, publicada: 4.2 (músicas, apresentação antes da largada, painel novo e menu com cenário vivo).

Mapa da corrida: os rostos em `assets/pilotos/` saem do ensaio `--ensaio=rostos` (`scripts/ui/FaceBooth.gd`). Cenário do menu: `scripts/ui/MenuWorld.gd`.

Músicas originais: `tools/musica/compoe.py` escreve e grava `assets/musica/*.ogg`; qual toca em cada pista está em `TrackCatalog.MUSIC`.

Kart arcade 3D no tema "Fenda do Tempo" (vikings, dinossauros, magia, futuro e espaço). MVP jogável: menu → seleção de piloto →
corrida de 3 voltas contra 7 pilotos de IA → pódio.

## Como rodar
1. Abra **Godot 4.3+** → *Import* → selecione `chavinhos-kart/project.godot`.
2. Aperte **F5**. (Renderer: *Mobile*, janela 1280x720.)

## Controles
| Ação | Teclas |
|---|---|
| Acelerar / Frear (ré) | W S ou ↑ ↓ |
| Virar | A D ou ← → |
| Drift (segure em curva, solte p/ mini-turbo azul → laranja → roxo) | Espaço / Shift |
| Usar item | E / Enter |
| Poder do piloto | Q |
| Voltar à pista | R |
| Pausa | Esc |

**Tablet/celular:** os controles de toque aparecem sozinhos (◀ ▶ à esquerda; ACEL, FREIO, DRIFT, ITEM, PODER à direita; VOLTAR e pausa). Multitoque suportado.

## Modos de jogo
- **Corrida Rápida**: escolha piloto, pista (8) e nº de voltas. Salva a melhor volta de cada pista.
- **Copa**: você escolhe 4 pistas e a ordem; corrida contra os mesmos 7 rivais; pontos 15-12-10-8-6-4-2-1 e troféu ouro/prata/bronze.
- **Batalha de Balões**: arena circular, 3 balões por kart (cada rodopio estoura um), 2 minutos, vence o último vivo ou quem tiver mais balões.
- **Desafios**: 6 missões (sem itens, usar foguetes, mini-turbos de drift, acertar rivais, tempo-limite, pódio largando em último). O progresso é salvo.
- **Online** (até 8 pessoas, bots completam o grid): Corrida ou Batalha.

## Pistas

Todas têm texturas reais (grama, areia, terra, neve, asfalto, madeira, pedra e metal), capim, pedras, **obstáculos com colisão**, até 3 **rampas** (madeira, ferro e pedra) e um **tobogã** (`TrackPath.gd` escolhe os lugares; `TrackBase.gd` e `Nature.gd` constroem).
Texturas e céus: [ambientCG](https://ambientcg.com) e [Poly Haven](https://polyhaven.com), licença CC0 (domínio público), em `assets/textures/`.
Vila do Tempo · Praia dos Náufragos · Mansão da Vovó Runa · Ferro-Velho Cósmico · Fiorde de Neon · Vale dos Tiranos · Anéis de Saturno · Templo do Sol Robô.

## Online
Veja **DEPLOY.md** para publicar a versão web e o servidor. Resumo: amigos entram pelo link da versão web, de qualquer aparelho.

- **Mesma rede Wi-Fi**: um toca em *Jogar online → Criar sala*; os outros veem a sala na lista e tocam nela.
- **Pela internet**: o anfitrião libera a porta **UDP 47320** no roteador (ou todos usam uma VPN como Tailscale) e passa o IP; os outros digitam em *Entrar*.
- **Servidor dedicado** (opcional, em um PC/VPS): `godot --headless --path chavinhos-kart -- --server`. Os jogadores entram pelo IP, marcam PRONTO e a corrida começa sozinha (pista sorteada).
- Cada jogador simula o próprio kart e envia o estado 20x/s; o anfitrião simula os bots e decide o resultado. Se alguém sair, o kart vira bot.

## Conteúdo
- **12 pilotos** (`resources/racers/*.tres`, `RacerStats`): Brunhild Trovão, Rexton, Vovó Runa, Ugo Pedrada, Faraó-9, Trixie,
  Capitã Cometa, Olaf Barbagelo, Zuzu, Kenzo-X, Mamu e Faísca — kart e visual em `FendaCast`, `FendaCrew` e `FendaGang`.
- **Itens** (9, modelos em `tools/cenarios/itens.js`): Martelo do Trovão, Ovo de Dino, Escudo Rúnico, Mini-Portal, Relógio do Tempo,
  Foguete Cometa, Gosma da Runa, Bola de Neve e Disco Solar. Quem está atrás recebe os mais fortes; quem está na frente, mais defesa.
- **Vácuo**: ~1 s colado atrás de um rival dá um impulso. **Manobra**: DRIFT durante o pulo da rampa dá um turbo maior no pouso.
- **Pista**: Vila do Tempo (917 m, curvas de até ~30 m de raio, paredes com colisão, zona off-road que reduz a velocidade).
- **Áudio 100% procedural**: motor via `AudioStreamGenerator` (pitch segue a velocidade), SFX sintetizados em `AudioManager`.

## Arquitetura
```
scripts/autoload/  Global (estado/navegação), AudioManager (áudio procedural)
scripts/kart/      KartController (física arcade), KartVisuals (modelos procedurais), KartAI, FollowCamera,
                   RacerStats (Resource), ProcMesh (fábrica de primitivas)
scripts/items/     ItemDefs (tipos/sorteio), ItemBase + derivados, ItemBox
scripts/track/     TrackBase/TrackVila (pista procedural), TrackPath (linha central), CheckpointSystem,
                   LapManager (contagem, voltas, ranking), GameManager (orquestra a corrida)
scripts/ui/        HUDController, MenuController, CharacterSelect, Podium, KartPreview, UIStyle
```
Camadas de física: 1 mundo · 2 paredes · 3 karts · 4 itens · 5 gatilhos (caixas de item) · 6 barreira invisível · 7 obstáculos quebráveis.

## Trocar por assets 3D reais
- **Karts/pilotos**: em `KartVisuals.build()` instancie um `PackedScene` `.glb` em vez de chamar `_build_kart/_build_driver`
  (mantenha os nós de roda se quiser a animação) — `KartController` não depende da malha.
- **Poderes dos pilotos**: nomes e textos em `scripts/kart/PowerDefs.gd`; efeitos e visual em `scripts/items/PilotPower.gd`. Para ver um: `--ensaio=poderes:zuzu` (ou `poderes:zuzu:v`, um rival usa em você).
- **Itens**: substitua o conteúdo de `_build_visual()` em cada item.
- **Pista**: crie uma nova cena herdando `TrackBase` e implemente `_make_centerline()` / `_build_scenery()`.

## Ajuste fino da direção
Constantes em `KartController.gd`: aderência (`grip` normal 9.0 / drift 4.0), `turn` (usa `RacerStats.handling`),
ângulo de derrapagem (`0.45` rad), tempos de nível do drift (`DRIFT_LEVEL_TIMES`) e `OFFROAD_FACTOR`.
