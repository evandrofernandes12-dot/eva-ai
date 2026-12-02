# eva-ai — instruções para o Claude Code

Projeto Python (assistente EVA: `main.py`, `app.py`, `eva_core.py`, `eva_bot.py`). Responda em português.

## Stack de ferramentas
Referência completa (comandos, checklist, instalação local): @STACK_FERRAMENTAS.md

Quando usar cada uma, sem esperar o usuário pedir:
- **Texto para publicar ou enviar** (posts, e-mails, legendas, respostas do bot): passar pela skill `humanizer` antes de entregar.
- **Funcionalidade nova ou mudança grande**: `/spec` → `/plan` → `/build` (Agent Skills). Bug: skill `debugging-and-error-recovery` + teste de regressão.
- **Revisão de código**: `/code-review-5axis` ou subagente `code-reviewer`; código sensível: `security-auditor`.
- **Testar interface ou fluxo no navegador / screenshot**: `playwright-cli` (skill `playwright-cli`), não o MCP de navegador.
- **Qualquer vídeo, motion graphic, legenda ou corte**: ler a skill `hyperframes` primeiro e depois usar a CLI `hyperframes`.
- **Scraping (Google Maps, Instagram, LinkedIn, sites)**: ferramentas `mcp__apify__*`; conferir preço do Actor e limitar `maxItems` antes de `call-actor`.
- **Gmail, Agenda, Sheets, Docs, Drive**: conectores `mcp__Gmail__*`, `mcp__Google_Calendar__*` etc. (o Google Workspace CLI não foi instalado).

Na nuvem, hosts externos fora da allowlist do ambiente `eva-ai` são bloqueados (ex.: `cdn.jsdelivr.net`); prefira dependências via npm/pip.
