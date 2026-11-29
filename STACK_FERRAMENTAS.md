# Stack de Ferramentas do Claude Code — eva-ai

Instalado em 2026-11-29. Skills e comandos ficam versionados em `.claude/`, então funcionam
em qualquer sessão deste repositório (nuvem ou local). As CLIs são instaladas globalmente pelo
setup script do ambiente de nuvem `eva-ai` ou, na máquina local, pelos comandos abaixo.

| # | Ferramenta | Tipo | Onde está | Origem (versão) |
|---|---|---|---|---|
| 1 | Humanizer | Skill | `.claude/skills/humanizer/` | `blader/humanizer` @ a32f244 (v4.0.0) |
| 2 | Apify MCP | MCP remoto | `.mcp.json` → `https://mcp.apify.com` | `apify/apify-mcp-server` (npm `@apify/actors-mcp-server` 0.23.0 como alternativa local) |
| 3 | Google Workspace CLI | — | **não instalado** (decisão) | `googleworkspace/cli` |
| 4 | HyperFrames | CLI + 6 skills | `hyperframes` global; `.claude/skills/hyperframes*`, `media-use`, `reverse-any-video`, `style-sampling` | `heygen-com/hyperframes` v0.9.106 |
| 5 | Agent Skills | 26 skills + 10 comandos + 5 subagentes | `.claude/skills/`, `.claude/commands/`, `.claude/agents/` | `addyosmani/agent-skills` @ e997ac5 |
| 6 | Playwright CLI | CLI + skill | `playwright-cli` global; `.claude/skills/playwright-cli/` | `microsoft/playwright-cli` v0.1.25 |

Referência secundária (não instalada): [`obra/superpowers`](https://github.com/obra/superpowers),
uma biblioteca de skills de engenharia parecida com a Agent Skills (brainstorm → plano → execução com TDD
e subagentes). Instale só se faltar algo na Agent Skills, para não haver duas skills disputando a mesma tarefa.

---

## 1. Humanizer — texto sem cara de IA

**O que faz:** reescreve texto para soar como uma pessoa escreveu, sem mudar o conteúdo. Detecta 26 padrões
(baseados em *Wikipedia: Signs of AI writing*): "não é X, é Y", frases de efeito no fim, travessões em excesso,
tríades forçadas, palavras típicas de IA, negrito como rótulo etc.

**Como acionar:**
- `/humanizer` + o texto colado, ou "humaniza este texto".
- Para calibrar o tom de voz: envie 2–3 textos seus junto com o pedido ("escreva no meu tom, como nestes exemplos").

**Quando eu uso automaticamente:** antes de entregar qualquer texto para publicação (posts, e-mails, legendas,
descrições, textos do bot da EVA), revisar copy, ou quando você pedir algo "mais humano" ou "menos robótico".

## 2. Apify MCP — web scraping (Google Maps, Instagram, LinkedIn…)

**O que faz:** dá acesso aos milhares de "Actors" da Apify Store: busca, lê input/preço, executa e devolve dados estruturados.

**Configuração (`.mcp.json`):** servidor remoto `https://mcp.apify.com` com as ferramentas
`actors, docs, apify/rag-web-browser, compass/crawler-google-places, apify/instagram-scraper` e telemetria desligada.
O token **não** fica no arquivo:
- **Nuvem:** o token é guardado como segredo de rede do ambiente `eva-ai` e o proxy injeta o header `Authorization`.
- **Local:** `export APIFY_TOKEN=apify_api_...` antes de abrir o Claude Code (ou `claude mcp add apify https://mcp.apify.com -t http`, que usa OAuth).

**Ferramentas MCP (`mcp__apify__*`):** `search-actors`, `fetch-actor-details`, `call-actor`, `get-actor-output`,
`search-apify-docs`, além de uma ferramenta direta para cada Actor fixado (Google Maps, Instagram, RAG Web Browser).
LinkedIn: não há ferramenta fixa; use `call-actor` com `harvestapi/linkedin-profile-scraper` (perfis, US$ 4/1000),
`harvestapi/linkedin-profile-search` (busca de pessoas, US$ 0,10 por página + US$ 4/1000 perfis) ou
`harvestapi/linkedin-profile-posts` (posts, US$ 2/1000). São Actors da comunidade, sem cookies; preços do plano FREE em 2026-11-29.

**Quando eu uso:** pedidos de lista de leads/empresas (Google Maps), dados de perfis ou posts (Instagram/LinkedIn),
monitoramento de concorrentes, ou coleta de sites que não abrem pelo navegador local.
**Sempre** confiro o preço do Actor (`fetch-actor-details`) e limito `maxItems` antes de rodar, porque cada execução consome créditos.

## 3. Google Workspace CLI — não instalado

Os conectores desta conta já cobrem Gmail, Calendar, Drive, Docs, Sheets e Slides (`mcp__Gmail__*`,
`mcp__Google_Calendar__*`, `mcp__Google_Sheets__*`…). O CLI `gws` só acrescentaria Google Chat, Admin,
Tasks, Forms e scripts em massa, e exigiria projeto no Google Cloud + OAuth.
Para instalar no futuro: `npm install -g @googleworkspace/cli && gws auth setup && gws auth login`.

## 4. HyperFrames — vídeo programático (HTML → MP4)

**O que faz:** transforma HTML/CSS/JS + animações GSAP em MP4/WebM/GIF determinísticos (Chrome headless + FFmpeg):
motion graphics, legendas cinéticas, cortes, overlays, vídeos verticais.

**Skills (acionam sozinhas pelo pedido, ou pelo nome):**
- `/hyperframes`: **ler primeiro** em qualquer pedido de vídeo (contrato de render + fluxo de trabalho).
- `/hyperframes-cli`: comandos da CLI e recuperação de erros.
- `/hyperframes-registry`: cerca de 450 blocos prontos (transições, títulos, legendas, gráficos, mapas).
- `/media-use`: música, efeitos, voz, imagens, transcrição, color grading.
- `/reverse-any-video`: recriar um vídeo existente como projeto editável.
- `/style-sampling`: episódios em 5 estilos prontos de explainer.
- Sob demanda: `hyperframes skills update slideshow|figma|remotion-to-hyperframes`.

**Comandos CLI:**
```bash
hyperframes init meu-video --example blank --resolution portrait --non-interactive   # 1080x1920 (Reels/TikTok)
hyperframes init meu-video -v entrada.mp4 --language pt                              # importa vídeo + transcreve legendas (whisper)
hyperframes preview                       # preview ao vivo no navegador
hyperframes add <bloco>                   # instala bloco do registry
hyperframes render -o saida.mp4 -q delivery   # qualidades: draft | looks (padrão) | delivery
hyperframes render --format gif -f 15
```
**Aviso para a nuvem:** o template `blank` carrega o GSAP de `cdn.jsdelivr.net`, que está bloqueado no ambiente.
Use `npm i gsap` no projeto e troque o `<script src>` para `node_modules/gsap/dist/gsap.min.js`.

## 5. Agent Skills — engenharia de software estruturada

**O que faz:** fluxo disciplinado: especificar → planejar → construir em fatias com TDD → revisar → entregar.

**Comandos (`.claude/commands/`):**
| Comando | Etapa |
|---|---|
| `/spec` | Escreve `SPEC.md` (objetivo, comandos, estrutura, estilo, testes, limites) antes de qualquer código |
| `/plan` | Quebra a spec em tarefas ordenadas em `tasks/plan.md` |
| `/build` | Implementa a próxima tarefa (teste falhando → código → testes → commit). `/build auto` executa o plano todo após uma aprovação |
| `/test` | Estratégia e escrita de testes |
| `/code-review-5axis` | Revisão em 5 eixos (renomeado de `/review` para não colidir com o comando nativo) |
| `/code-simplify` | Simplifica sem mudar comportamento |
| `/constraints` | Define a régua de qualidade em `CONSTRAINTS.md` |
| `/ship` | Checklist de lançamento |
| `/a11y`, `/webperf` | Acessibilidade e performance web |

Se `/plan` abrir o *plan mode* nativo do Claude Code em vez do comando, peça "use a skill planning-and-task-breakdown".

**Subagentes (`.claude/agents/`):** `code-reviewer`, `test-engineer`, `security-auditor`, `accessibility-auditor`, `web-performance-auditor`.
**Skills automáticas:** `spec-driven-development`, `test-driven-development`, `debugging-and-error-recovery`,
`security-and-hardening`, `api-and-interface-design`, `git-workflow-and-versioning`, `interview-me`, `idea-refine` e outras 18.

**Quando eu uso:** funcionalidade nova ou mudança grande na EVA → `/spec` → `/plan` → `/build`;
bug → `debugging-and-error-recovery` + teste de regressão; código que lida com tokens, entrada de usuário ou APIs → `security-and-hardening`.

## 6. Playwright CLI — navegador pela linha de comando

**O que faz:** controla um Chromium real com comandos curtos. Snapshots e logs vão para arquivos em `.playwright-cli/`
(no `.gitignore`), e não para a janela de contexto.

```bash
playwright-cli open http://127.0.0.1:8000      # abre (headless) e retorna snapshot com refs e1, e2…
playwright-cli snapshot                        # árvore de acessibilidade atual
playwright-cli click e4 | fill e3 "texto" | type "texto" | press Enter
playwright-cli screenshot --filename=tela.png
playwright-cli console | network               # logs do navegador
playwright-cli -s=user2 open <url>             # sessões paralelas (simular vários usuários)
playwright-cli close
```
**Quando eu uso:** testar o app/painel da EVA de ponta a ponta, simular fluxos de usuário, capturar screenshots,
reproduzir bugs de interface, testes de carga leves com várias sessões.
**Nuvem:** sites externos só abrem se o host estiver liberado na rede do ambiente; servidores locais (`127.0.0.1`) funcionam sempre.

---

## Checklist de validação

| Ferramenta | Teste | Resultado esperado | Status (2026-11-29) |
|---|---|---|---|
| Humanizer | `/humanizer` + um parágrafo cheio de "Não é apenas X, é Y 🚀" | Texto reescrito e lista de padrões removidos | ✅ skill carregada |
| Agent Skills | `/spec` num pedido simples | Perguntas de esclarecimento e depois `SPEC.md` | ✅ 26 skills + 10 comandos + 5 agentes carregados |
| Playwright CLI | `playwright-cli --version`; abrir página local, `fill`, `click`, `snapshot` | `0.1.25`; snapshot mostra o resultado da interação | ✅ testado (formulário local) |
| HyperFrames | `hyperframes --version`; `init` + `render -q draft` | `0.9.106`; MP4 gerado (`ffprobe` mostra h264) | ✅ MP4 1080×1080, 3 s |
| Apify MCP | `/mcp` mostra `apify` conectado; pedir "busque Actors de Google Maps" | Lista de Actors com preço | ✅ conectado (plano FREE), `search-actors` respondeu |
| FFmpeg | `ffmpeg -version` | 6.x | ✅ 6.1.1 |

## Instalação na máquina local (fora da nuvem)

```bash
# pré-requisitos: git, Node 22+, Python 3, FFmpeg
npm install -g @playwright/cli@latest hyperframes@latest
playwright-cli install-browser chromium        # baixa o navegador
export APIFY_TOKEN=apify_api_...               # ou use OAuth: claude mcp add apify https://mcp.apify.com -t http
git pull                                       # as skills/comandos/agentes vêm junto com .claude/
```

## Atualização

- Playwright CLI e HyperFrames: `npm install -g @playwright/cli@latest hyperframes@latest`, depois `hyperframes skills check` e `playwright-cli install --skills`.
- Humanizer e Agent Skills (cópias fixas): clonar o repositório de origem, copiar `SKILL.md` e as pastas de novo,
  e remover o prefixo `agent-skills:` (`sed -i 's/agent-skills://g'`), porque aqui as skills não ficam num namespace de plugin.
