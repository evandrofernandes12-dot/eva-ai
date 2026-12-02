"""Gera os Shorts verticais (1080x1920) do vídeo 1 em HyperFrames.

Para cada short em roteiros.json: lê assets/narracao.mp3 e assets/palavras.json
(tempo de cada palavra, gerado pela Edge TTS), monta os planos por frase,
legenda animada palavra por palavra, título fixo no topo e o logo no fim.

Uso: python3 build_shorts.py
"""
import json, re, shutil, subprocess, unicodedata, html
from pathlib import Path

HERE = Path(__file__).resolve().parent
IMG = HERE.parent / "video" / "assets" / "img"
LOGO = HERE.parent.parent / "marca" / "logo.png"
GSAP = HERE.parent / "video" / "node_modules" / "gsap" / "dist" / "gsap.min.js"
W, H, FPS = 1080, 1920, 30
BG, ROXO, AMBAR, TEXTO = "#050314", "#8A41FF", "#FFB43A", "#EDE9F5"
TAIL = 2.2   # segundos depois da última palavra
XF = 0.35    # transição curta entre imagens (ritmo de Shorts)


def norm(s):
    s = unicodedata.normalize("NFKD", s.lower())
    return re.sub(r"[^a-z0-9]", "", "".join(c for c in s if not unicodedata.combining(c)))


def assign_sentences(frases, words):
    """Devolve, para cada frase, o índice da primeira palavra dela na lista da TTS.
    Alinha por caracteres normalizados, porque a TTS às vezes junta tokens ("Em 1916")."""
    sent_pos, pos = [], 0
    for f in frases:
        sent_pos.append(pos)
        pos += len(norm(f[0]))
    word_pos, pos = [], 0
    for w in words:
        word_pos.append(pos)
        pos += len(norm(w["w"]))
    starts = []
    for sp in sent_pos:
        idx = next((i for i, wp in enumerate(word_pos) if wp >= sp), len(words) - 1)
        # se a frase começa no meio de um token juntado, usa esse token
        if idx > 0 and word_pos[idx] > sp:
            idx -= 1
        starts.append(idx)
    return starts


def chunks(words):
    """Agrupa palavras em blocos de até 3, quebrando em pontuação natural."""
    out, cur = [], []
    for i, w in enumerate(words):
        cur.append(i)
        if len(cur) >= 3 or len(w["w"]) > 11 and len(cur) >= 2:
            out.append(cur); cur = []
    if cur:
        out.append(cur)
    return out


def build(r):
    d = HERE / r["id"]
    a = d / "assets"
    (a / "img").mkdir(parents=True, exist_ok=True)
    shutil.copy(GSAP, a / "gsap.min.js")
    shutil.copy(LOGO, a / "logo.png")
    words = json.loads((a / "palavras.json").read_text())
    narr_dur = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(a / "narracao.mp3")]))
    total = round(max(narr_dur, words[-1]["t"] + words[-1]["d"]) + TAIL, 2)
    starts = assign_sentences(r["frases"], words)

    els, tw = [], []
    shots = []
    for k, (txt, vis) in enumerate(r["frases"]):
        st = 0.0 if k == 0 else words[starts[k]]["t"] - 0.05
        shots.append([st, vis])
    for k, s in enumerate(shots):
        s.append(shots[k + 1][0] if k + 1 < len(shots) else total)

    for i, (st, vis, en) in enumerate(shots):
        sid = f"s{i:02d}"
        cst = st if i == 0 else st - XF
        dur = round(en - cst + (XF if i + 1 < len(shots) else 0), 3)
        if vis == "logo":
            inner = (f'<div class="kb" id="{sid}-kb"><img src="assets/img/17.jpg" alt=""></div><div class="escuro"></div>'
                     f'<img class="logo" id="{sid}-logo" src="assets/logo.png" alt="Psicaneural">'
                     f'<div class="handle" id="{sid}-h">@PsicaNeuralOficial</div>')
            shutil.copy(IMG / "17.jpg", a / "img" / "17.jpg")
            tw.append(f'tl.fromTo("#{sid}-logo",{{opacity:0,scale:.9,filter:"blur(10px)"}},{{opacity:1,scale:1,filter:"blur(0px)",duration:.7,ease:"expo.out"}},{st+0.15:.3f});')
            tw.append(f'tl.fromTo("#{sid}-h",{{opacity:0}},{{opacity:1,duration:.4}},{st+0.6:.3f});')
            tw.append(f'tl.fromTo("#{sid}-kb",{{scale:1.15}},{{scale:1.25,duration:{dur},ease:"none"}},{cst:.3f});')
        else:
            shutil.copy(IMG / f"{vis}.jpg", a / "img" / f"{vis}.jpg")
            inner = f'<div class="kb" id="{sid}-kb"><img src="assets/img/{vis}.jpg" alt=""></div><div class="vig"></div>'
            # paisagem em tela vertical: panorâmica lenta revelando a imagem
            x0, x1 = (-120, 120) if i % 2 == 0 else (120, -120)
            tw.append(f'tl.fromTo("#{sid}-kb",{{x:{x0},scale:1.08}},{{x:{x1},scale:1.16,duration:{dur},ease:"sine.inOut"}},{cst:.3f});')
        if i > 0:
            tw.append(f'tl.fromTo("#{sid}-in",{{opacity:0}},{{opacity:1,duration:{XF},ease:"power1.inOut"}},{cst:.3f});')
        els.append(f'<div id="{sid}" class="clip cena" data-start="{cst:.3f}" data-duration="{dur}" data-track-index="{1 + i % 2}" style="z-index:{10 + i}"><div class="in" id="{sid}-in">{inner}</div></div>')

    # título fixo no topo (já visível no frame 0: é a miniatura do Short)
    els.append(f'<div id="titulo" class="clip sobre" data-start="0" data-duration="{round(shots[-1][0] - 0.1, 3)}" data-track-index="3" style="z-index:900">'
               f'<div class="titulo" id="titulo-t">{html.escape(r["titulo"])}</div></div>')
    tw.append(f'tl.to("#titulo-t",{{opacity:0,duration:.25}},{shots[-1][0] - 0.4:.3f});')

    # legendas: blocos de até 3 palavras; a palavra falada acende em âmbar
    cs = chunks(words)
    end_caps = shots[-1][0] if shots[-1][1] == "logo" else total
    for ci, idxs in enumerate(cs):
        a0 = words[idxs[0]]["t"]
        a1 = words[cs[ci + 1][0]]["t"] if ci + 1 < len(cs) else min(end_caps, words[idxs[-1]]["t"] + words[idxs[-1]]["d"] + 0.4)
        if a0 >= end_caps:
            break
        a1 = min(a1, end_caps)
        cid = f"l{ci:03d}"
        spans = "".join(f'<span id="{cid}-{j}">{html.escape(words[k]["w"])}</span>' for j, k in enumerate(idxs))
        els.append(f'<div id="{cid}" class="clip sobre" data-start="{a0:.3f}" data-duration="{round(a1 - a0, 3)}" data-track-index="4" style="z-index:950">'
                   f'<div class="leg" id="{cid}-b">{spans}</div></div>')
        tw.append(f'tl.fromTo("#{cid}-b",{{scale:.86,opacity:0}},{{scale:1,opacity:1,duration:.12,ease:"back.out(2.2)"}},{a0:.3f});')
        for j, k in enumerate(idxs):
            tw.append(f'tl.to("#{cid}-{j}",{{color:"{AMBAR}",duration:.06}},{words[k]["t"]:.3f});')

    css = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
html, body {{ width:{W}px; height:{H}px; overflow:hidden; background:{BG}; }}
#root {{ position:relative; width:100%; height:100%; background:{BG}; font-family:"Poppins",sans-serif; color:{TEXTO}; }}
.cena, .sobre {{ position:absolute; inset:0; }}
.in {{ position:absolute; inset:0; }}
.kb {{ position:absolute; top:0; bottom:0; left:-340px; right:-340px; }}
.kb img {{ width:100%; height:100%; object-fit:cover; display:block; }}
.vig {{ position:absolute; inset:0; background:linear-gradient(to bottom, rgba(5,3,20,.65) 0%, rgba(5,3,20,0) 32%, rgba(5,3,20,0) 50%, rgba(5,3,20,.7) 78%, rgba(5,3,20,.9) 100%); }}
.titulo {{ position:absolute; left:130px; right:200px; top:300px; font-family:"League Gothic",sans-serif; font-size:104px; line-height:1; color:#fff; text-transform:uppercase; text-shadow:0 0 30px rgba(138,65,255,.95), 0 4px 24px rgba(0,0,0,.9); }}
.leg {{ position:absolute; left:140px; right:300px; top:1010px; text-align:center; font-weight:800; font-size:66px; line-height:1.1; color:#fff; text-transform:uppercase; text-shadow:0 4px 0 rgba(0,0,0,.6), 0 0 24px rgba(0,0,0,.9); }}
.leg span {{ display:inline-block; margin:0 10px; }}
.escuro {{ position:absolute; inset:0; background:rgba(5,3,20,.82); }}
.logo {{ position:absolute; left:50%; top:560px; width:560px; height:560px; margin-left:-280px; object-fit:contain; mix-blend-mode:screen; }}
.handle {{ position:absolute; left:0; right:0; top:1140px; text-align:center; font-size:46px; font-weight:600; color:{AMBAR}; }}
"""
    doc = f"""<!doctype html>
<html lang="pt-BR">
<head><meta charset="UTF-8"><meta name="viewport" content="width={W}, height={H}">
<script src="assets/gsap.min.js"></script>
<style>{css}</style></head>
<body>
<div id="root" data-composition-id="main" data-start="0" data-duration="{total}" data-width="{W}" data-height="{H}" data-fps="{FPS}" data-resolution="portrait">
<audio id="narracao" class="clip" src="assets/narracao.mp3" data-start="0" data-duration="{round(narr_dur - 0.05, 3)}" data-track-index="10"></audio>
<audio id="trilha" class="clip" src="assets/trilha.mp3" data-start="0" data-duration="{total}" data-track-index="11" data-volume="0.14"></audio>
{chr(10).join(els)}
</div>
<script>
window.__timelines = window.__timelines || {{}};
const tl = gsap.timeline({{ paused: true }});
{chr(10).join(tw)}
window.__timelines["main"] = tl;
</script>
</body></html>
"""
    (d / "index.html").write_text(doc)
    (d / "hyperframes.json").write_text((HERE.parent / "video" / "hyperframes.json").read_text())
    # trilha: recorte da trilha do vídeo longo, com fade
    src = HERE.parent / "video" / "assets" / "trilha.mp3"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-ss", "20", "-t", str(total), "-i", str(src),
                    "-af", f"afade=t=in:d=1,afade=t=out:st={total - 1.5}:d=1.5", "-c:a", "libmp3lame", "-b:a", "128k", str(a / "trilha.mp3")], check=True)
    print(r["id"], f"{total:.1f}s", len(shots), "planos", len(cs), "blocos de legenda")


if __name__ == "__main__":
    for r in json.loads((HERE / "roteiros.json").read_text()):
        build(r)
