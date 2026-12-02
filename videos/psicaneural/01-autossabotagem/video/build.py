"""Gera a narração completa, a trilha, as legendas (.srt) e o index.html (HyperFrames)
do vídeo 1 do Psicaneural a partir de paragrafos.json e dos .mp3/.srt de cada trecho.

Uso: python3 build.py   (rodar dentro desta pasta)
"""
import json, re, subprocess, html
from pathlib import Path

HERE = Path(__file__).resolve().parent
VOZ = HERE / "assets" / "voz"
FPS = 30
W, H = 1920, 1080

# Paleta da marca (logo Psicaneural)
BG, ROXO, AMBAR, TEXTO = "#050314", "#8A41FF", "#FFB43A", "#EDE9F5"

INTRO_SIL = 0.8      # silêncio antes da primeira fala
GAP = 0.55           # pausa entre parágrafos
CARD = 3.2           # duração dos cartões de seção
XF = 0.8             # crossfade entre imagens
OUTRO = 8.0          # logo + aviso no fim

# Cartão de seção ANTES do parágrafo indicado
CARDS = {
    "p03": None,  # o título principal vem antes de p03 (tratado à parte)
    "p05": "Os que fracassam ao triunfar",
    "p09": "A compulsão à repetição",
    "p13": "O cérebro que prevê",
    "p17": "A dor conhecida",
    "p21": "Onde mora o sentimento",
    "p25": "O que dá para fazer",
}

# Planos por parágrafo: (frase inicial, visual, sobreposição opcional)
# visual: número da imagem em assets/img, ou "cursor", "cursor_click", "grafico"
SHOTS = {
    "p00": [(0, "cursor"), (1, "10"), (2, "01", ("relogio", "04:00"))],
    "p01": [(0, "09"), (1, "04")],
    "p02": [(0, "12"), (2, "02")],
    "p03": [(0, "06", ("nome", "Sigmund Freud", "1856–1939 · criador da psicanálise")),
            (2, "17", ("nome", "Mark Solms", "neurocientista · fundador da neuropsicanálise"))],
    "p04": [(0, "18")],
    "p05": [(0, "13", ("ano", "1916")), (1, "07")],
    "p06": [(0, "02"), (2, "11")],
    "p07": [(0, "14"), (2, "15")],
    "p08": [(0, "06", ("citacao", "necessidade de punição"))],
    "p09": [(0, "14", ("ano", "1920")), (1, "08"), (3, "04")],
    "p10": [(0, "05", ("citacao", "compulsão à repetição"))],
    "p11": [(0, "15")],
    "p12": [(0, "17")],
    "p13": [(0, "18")],
    "p14": [(0, "grafico")],
    "p15": [(0, "17", ("nome", "Karl Friston", "neurocientista · princípio da energia livre"))],
    "p16": [(0, "15"), (2, "11")],
    "p17": [(0, "16")],
    "p18": [(0, "05")],
    "p19": [(0, "06"), (2, "15")],
    "p20": [(0, "13")],
    "p21": [(0, "17")],
    "p22": [(0, "14"),
            (1, "17", ("palavras", ["medo", "desejo", "raiva", "separação"]))],
    "p23": [(0, "07"), (2, "03")],
    "p24": [(0, "10")],
    "p25": [(0, "12")],
    "p26": [(0, "16"), (2, "11")],
    "p27": [(0, "12")],
    "p28": [(0, "06")],
    "p29": [(0, "01"), (1, "cursor_click")],
    "p30": [(0, "16")],
}


def srt_times(path):
    out = []
    for m in re.finditer(r"(\d+):(\d+):(\d+),(\d+) --> (\d+):(\d+):(\d+),(\d+)\s*\n(.+?)(?:\n\n|\Z)", path.read_text(), re.S):
        g = list(map(int, m.groups()[:8]))
        a = g[0] * 3600 + g[1] * 60 + g[2] + g[3] / 1000
        b = g[4] * 3600 + g[5] * 60 + g[6] + g[7] / 1000
        out.append((a, b, m.group(9).strip().replace("\n", " ")))
    return out


def fmt_srt(t):
    ms = int(round(t * 1000))
    return f"{ms // 3600000:02d}:{ms // 60000 % 60:02d}:{ms // 1000 % 60:02d},{ms % 1000:03d}"


def main():
    ps = json.loads((HERE / "paragrafos.json").read_text())
    t = INTRO_SIL
    segs, cards, shots, subs = [], [], [], []
    title_main = None
    for p in ps:
        pid = p["id"]
        if pid == "p03":
            title_main = (t, CARD + 0.8)
            t += CARD + 0.8
        elif CARDS.get(pid):
            cards.append((t, CARD, CARDS[pid]))
            t += CARD
        sents = srt_times(VOZ / f"{pid}.srt")
        segs.append((pid, t, p["dur"]))
        for a, b, txt in sents:
            subs.append((t + a, t + b, txt))
        plan = SHOTS[pid]
        for k, sh in enumerate(plan):
            si = min(sh[0], len(sents) - 1)
            st = t + (0 if k == 0 else sents[si][0])
            shots.append({"start": st, "vis": sh[1], "ov": sh[2] if len(sh) > 2 else None})
        t += p["dur"] + GAP
    end_narr = t
    total = round(end_narr + OUTRO, 2)

    # fim de cada plano = início do próximo evento visual (plano ou cartão)
    breaks = sorted([s["start"] for s in shots] + [c[0] for c in cards] + ([title_main[0]] if title_main else []) + [end_narr])
    for s in shots:
        nxt = min(b for b in breaks if b > s["start"] + 1e-6)
        s["end"] = nxt

    # ---- áudio: narração em uma faixa
    lst = HERE / "assets" / "concat.txt"
    sil = HERE / "assets" / "sil.wav"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "lavfi", "-i", "anullsrc=r=24000:cl=mono", "-t", "0.01", str(sil)], check=True)
    parts, cur = [], 0.0
    pieces = []
    for pid, st, dur in segs:
        if st > cur:
            pieces.append(("sil", st - cur))
        pieces.append(("mp3", VOZ / f"{pid}.mp3"))
        cur = st + dur
    filt, inputs = [], []
    for i, (kind, v) in enumerate(pieces):
        if kind == "sil":
            inputs += ["-f", "lavfi", "-t", f"{v:.3f}", "-i", "anullsrc=r=24000:cl=mono"]
        else:
            inputs += ["-i", str(v)]
        filt.append(f"[{i}:a]aresample=24000,aformat=channel_layouts=mono[a{i}]")
    filt.append("".join(f"[a{i}]" for i in range(len(pieces))) + f"concat=n={len(pieces)}:v=0:a=1[out]")
    narr = HERE / "assets" / "narracao.mp3"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *inputs, "-filter_complex", ";".join(filt), "-map", "[out]", "-c:a", "libmp3lame", "-b:a", "128k", str(narr)], check=True)
    lst.unlink(missing_ok=True); sil.unlink(missing_ok=True)

    narr_dur = round(float(subprocess.check_output(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",str(narr)])) - 0.05, 3)

    # ---- trilha escura gerada (drone grave + ruído filtrado), sem direitos autorais
    trilha = HERE / "assets" / "trilha.mp3"
    expr = ("0.30*sin(2*PI*55*t)*(0.6+0.4*sin(2*PI*0.05*t))"
            "+0.22*sin(2*PI*82.41*t)*(0.6+0.4*sin(2*PI*0.031*t+1))"
            "+0.12*sin(2*PI*110*t+sin(2*PI*0.2*t))*(0.5+0.5*sin(2*PI*0.017*t))")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error",
                    "-f", "lavfi", "-i", f"aevalsrc='{expr}':s=44100:d={total}",
                    "-f", "lavfi", "-i", f"anoisesrc=color=brown:amplitude=0.25:d={total}:r=44100",
                    "-filter_complex",
                    f"[1:a]lowpass=f=400,volume=0.6[n];[0:a][n]amix=inputs=2:normalize=0,lowpass=f=1200,"
                    f"afade=t=in:d=3,afade=t=out:st={total-4}:d=4,volume=0.9[o]",
                    "-map", "[o]", "-ac", "2", "-c:a", "libmp3lame", "-b:a", "128k", str(trilha)], check=True)

    # ---- legendas para o YouTube
    srt = "\n".join(f"{i}\n{fmt_srt(a)} --> {fmt_srt(b)}\n{txt}\n" for i, (a, b, txt) in enumerate(subs, 1))
    (HERE.parent / "legendas.srt").write_text(srt)

    # ---- HTML
    els, tw = [], []
    z = 10
    for i, s in enumerate(shots):
        st, en = s["start"], s["end"]
        first = i == 0 or any(abs(st - c[0] - c[1]) < 0.01 for c in cards) or (title_main and abs(st - sum(title_main)) < 0.01)
        cst = 0.0 if i == 0 else (st if first else max(0, st - XF))
        dur = round(en - cst + (XF if en < end_narr - 0.01 else 0.6), 3)
        sid = f"s{i:02d}"
        z += 1
        vis = s["vis"]
        if vis.isdigit():
            inner = f'<div class="kb" id="{sid}-kb"><img src="assets/img/{vis}.jpg" alt=""></div><div class="vig"></div>'
            zin, zout = (1.04, 1.13) if i % 2 == 0 else (1.13, 1.04)
            dx = 40 if i % 3 == 0 else (-40 if i % 3 == 1 else 0)
            tw.append(f'tl.fromTo("#{sid}-kb",{{scale:{zin},x:{-dx}}},{{scale:{zout},x:{dx},duration:{dur},ease:"sine.inOut"}},{cst:.3f});')
        elif vis.startswith("cursor"):
            click = vis == "cursor_click"
            inner = (f'<div class="kb" id="{sid}-kb"><div class="ui"><div class="campo">curriculo_final_v3.pdf</div>'
                     f'<div class="botao" id="{sid}-btn">enviar currículo</div></div>'
                     f'<svg class="seta" id="{sid}-seta" viewBox="0 0 24 24"><path d="M3 2l7 19 2.5-7.5L20 11z"/></svg></div>')
            tw.append(f'tl.fromTo("#{sid}-seta",{{x:260,y:200}},{{x:0,y:0,duration:1.6,ease:"power3.out"}},{cst+0.2:.3f});')
            if click:
                tw.append(f'tl.fromTo("#{sid}-btn",{{scale:1,backgroundColor:"rgba(138,65,255,0)"}},{{scale:0.95,backgroundColor:"rgba(138,65,255,1)",duration:0.15,ease:"power2.out"}},{cst+2.6:.3f});')
                tw.append(f'tl.to("#{sid}-btn",{{scale:1,duration:0.3,ease:"power2.out"}},{cst+2.75:.3f});')
        elif vis == "grafico":
            inner = (f'<div class="kb" id="{sid}-kb"><svg class="graf" viewBox="0 0 1600 600">'
                     f'<path id="{sid}-lin" d="M0 400 L700 400 Q760 400 790 330 L830 90 L870 400 Q900 420 960 400 L1600 400" '
                     f'fill="none" stroke="{ROXO}" stroke-width="6" stroke-linecap="round"/>'
                     f'<circle id="{sid}-pico" cx="830" cy="90" r="16" fill="{AMBAR}"/></svg>'
                     f'<div class="graf-l1">previsão</div><div class="graf-l2" id="{sid}-erro">erro de previsão</div></div>')
            tw.append(f'tl.fromTo("#{sid}-lin",{{strokeDasharray:2200,strokeDashoffset:2200}},{{strokeDashoffset:0,duration:5,ease:"none"}},{cst+0.4:.3f});')
            tw.append(f'tl.fromTo("#{sid}-pico",{{opacity:0,scale:0.2,transformOrigin:"50% 50%"}},{{opacity:1,scale:1,duration:0.35,ease:"back.out(2)"}},{cst+2.6:.3f});')
            tw.append(f'tl.fromTo("#{sid}-erro",{{opacity:0}},{{opacity:1,duration:0.4}},{cst+2.8:.3f});')
        if not first:
            tw.append(f'tl.fromTo("#{sid}-in",{{opacity:0}},{{opacity:1,duration:{XF},ease:"power1.inOut"}},{cst:.3f});')
        els.append(f'<div id="{sid}" class="clip cena" data-start="{cst:.3f}" data-duration="{dur}" data-track-index="{1 + i % 2}" style="z-index:{z}"><div class="in" id="{sid}-in">{inner}</div></div>')

        ov = s["ov"]
        if ov:
            oid = f"o{i:02d}"
            ost = st + 0.6
            odur = round(min(en, st + 7.5) - ost - 0.1, 3)
            if ov[0] == "nome":
                body = f'<div class="nome" id="{oid}-c"><div class="nome-a">{html.escape(ov[1])}</div><div class="nome-b">{html.escape(ov[2])}</div></div>'
                tw.append(f'tl.fromTo("#{oid}-c",{{opacity:0,x:-30,filter:"blur(6px)"}},{{opacity:1,x:0,filter:"blur(0px)",duration:0.6,ease:"expo.out"}},{ost:.3f});')
                tw.append(f'tl.to("#{oid}-c",{{opacity:0,filter:"blur(6px)",duration:0.25,ease:"power2.in"}},{ost+odur-0.3:.3f});')
            elif ov[0] == "ano":
                body = f'<div class="ano" id="{oid}-c">{ov[1]}</div>'
                tw.append(f'tl.fromTo("#{oid}-c",{{opacity:0,filter:"blur(10px)"}},{{opacity:1,filter:"blur(0px)",duration:0.5,ease:"power4.out"}},{ost:.3f});')
                tw.append(f'tl.to("#{oid}-c",{{opacity:0,duration:0.25}},{ost+odur-0.3:.3f});')
            elif ov[0] == "citacao":
                body = f'<div class="cit" id="{oid}-c">“{html.escape(ov[1])}”</div>'
                ost = st + 2.0
                tw.append(f'tl.fromTo("#{oid}-c",{{opacity:0,filter:"blur(8px)"}},{{opacity:1,filter:"blur(0px)",duration:0.5,ease:"power4.out"}},{ost:.3f});')
                tw.append(f'tl.to("#{oid}-c",{{opacity:0,duration:0.25}},{ost+odur-1.7:.3f});')
                odur = round(odur - 1.4, 3)
            elif ov[0] == "relogio":
                body = f'<div class="relogio" id="{oid}-c">{ov[1]}</div>'
                ost = st + 1.2
                tw.append(f'tl.fromTo("#{oid}-c",{{opacity:0}},{{opacity:1,duration:0.4,ease:"power2.out"}},{ost:.3f});')
                odur = round(en - ost - 0.1, 3)
            elif ov[0] == "palavras":
                ws = "".join(f'<span id="{oid}-w{k}">{html.escape(w)}</span>' for k, w in enumerate(ov[1]))
                body = f'<div class="palavras">{ws}</div>'
                ost = st + 0.8
                odur = round(en - ost - 0.1, 3)
                for k in range(len(ov[1])):
                    tw.append(f'tl.fromTo("#{oid}-w{k}",{{opacity:0,filter:"blur(8px)"}},{{opacity:1,filter:"blur(0px)",duration:0.4,ease:"power3.out"}},{ost+0.2+k*0.9:.3f});')
            els.append(f'<div id="{oid}" class="clip sobre" data-start="{ost:.3f}" data-duration="{odur}" data-track-index="3" style="z-index:900">{body}</div>')

    # cartão do título principal
    if title_main:
        a, d = title_main
        letters = "".join(f'<span class="lt">{html.escape(ch) if ch != " " else "&nbsp;"}</span>' for ch in "POR QUE VOCÊ SE SABOTA?")
        els.append(f'<div id="titulo" class="clip cartao" data-start="{a:.3f}" data-duration="{d:.3f}" data-track-index="4" style="z-index:950">'
                   f'<div class="cartao-bg"><img src="assets/img/18.jpg" alt=""></div><div class="cartao-in">'
                   f'<div class="t1" id="titulo-t">{letters}</div><div class="t2" id="titulo-s">Freud e a neurociência explicam</div></div></div>')
        tw.append(f'tl.fromTo("#titulo-t .lt",{{opacity:0,filter:"blur(8px)"}},{{opacity:1,filter:"blur(0px)",duration:0.25,stagger:0.05,ease:"power2.out"}},{a+0.2:.3f});')
        tw.append(f'tl.fromTo("#titulo-s",{{opacity:0,y:10}},{{opacity:1,y:0,duration:0.6,ease:"expo.out"}},{a+1.6:.3f});')
        tw.append(f'tl.to("#titulo .cartao-in",{{opacity:0,filter:"blur(8px)",duration:0.3,ease:"power2.in"}},{a+d-0.4:.3f});')
    for k, (a, d, txt) in enumerate(cards):
        cid = f"c{k}"
        els.append(f'<div id="{cid}" class="clip cartao" data-start="{a:.3f}" data-duration="{d:.3f}" data-track-index="4" style="z-index:950">'
                   f'<div class="cartao-in" id="{cid}-in"><div class="linha" id="{cid}-l"></div><div class="t1 t1s" id="{cid}-t">{html.escape(txt)}</div></div></div>')
        tw.append(f'tl.fromTo("#{cid}-l",{{scaleX:0}},{{scaleX:1,duration:0.7,ease:"expo.out"}},{a+0.15:.3f});')
        tw.append(f'tl.fromTo("#{cid}-t",{{opacity:0,filter:"blur(10px)"}},{{opacity:1,filter:"blur(0px)",duration:0.5,ease:"power4.out"}},{a+0.3:.3f});')
        tw.append(f'tl.to("#{cid}-in",{{opacity:0,filter:"blur(8px)",duration:0.3,ease:"power2.in"}},{a+d-0.4:.3f});')

    # outro
    els.append(f'<div id="outro" class="clip cartao" data-start="{end_narr:.3f}" data-duration="{OUTRO}" data-track-index="4" style="z-index:960">'
               f'<div class="cartao-in" id="outro-in"><img class="logo" id="outro-logo" src="assets/logo.png" alt="Psicaneural">'
               f'<div class="aviso" id="outro-av">Este vídeo é educativo e não substitui acompanhamento profissional.<br>'
               f'Se você está em sofrimento, procure ajuda. CVV: ligue 188 ou acesse cvv.org.br</div></div></div>')
    tw.append(f'tl.fromTo("#outro-logo",{{opacity:0,scale:0.96,filter:"blur(10px)"}},{{opacity:1,scale:1,filter:"blur(0px)",duration:1.2,ease:"expo.out"}},{end_narr+0.2:.3f});')
    tw.append(f'tl.fromTo("#outro-av",{{opacity:0}},{{opacity:1,duration:0.6}},{end_narr+1.2:.3f});')

    css = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
html, body {{ width:{W}px; height:{H}px; overflow:hidden; background:{BG}; }}
#root {{ position:relative; width:100%; height:100%; background:{BG}; font-family:"Poppins",sans-serif; color:{TEXTO}; }}
.cena, .cartao, .sobre {{ position:absolute; inset:0; }}
.in {{ position:absolute; inset:0; }}
.kb {{ position:absolute; inset:0; }}
.kb img {{ width:100%; height:100%; object-fit:cover; display:block; }}
.vig {{ position:absolute; inset:0; background:radial-gradient(ellipse at center, rgba(5,3,20,0) 45%, rgba(5,3,20,.75) 100%), linear-gradient(to top, rgba(5,3,20,.55), rgba(5,3,20,0) 35%); }}
.ui {{ position:absolute; left:50%; top:50%; width:900px; margin-left:-450px; margin-top:-90px; display:flex; flex-direction:column; gap:28px; align-items:center; }}
.campo {{ width:100%; padding:26px 32px; border:2px solid rgba(237,233,245,.25); border-radius:14px; font-size:34px; color:rgba(237,233,245,.8); }}
.botao {{ padding:22px 60px; border:3px solid {ROXO}; border-radius:14px; font-size:38px; font-weight:600; color:{TEXTO}; box-shadow:0 0 30px rgba(138,65,255,.5); }}
.seta {{ position:absolute; left:1060px; top:640px; width:56px; height:56px; fill:{TEXTO}; }}
.graf {{ position:absolute; left:160px; top:240px; width:1600px; height:600px; }}
.graf-l1 {{ position:absolute; left:180px; top:560px; font-size:34px; color:rgba(237,233,245,.7); }}
.graf-l2 {{ position:absolute; left:900px; top:260px; font-size:40px; font-weight:600; color:{AMBAR}; }}
.nome {{ position:absolute; left:120px; bottom:140px; padding-left:28px; border-left:6px solid {ROXO}; }}
.nome-a {{ font-size:58px; font-weight:700; color:{TEXTO}; text-shadow:0 2px 20px rgba(0,0,0,.8); }}
.nome-b {{ font-size:30px; font-weight:500; color:{AMBAR}; letter-spacing:.04em; text-shadow:0 2px 16px rgba(0,0,0,.8); }}
.ano {{ position:absolute; right:140px; top:50%; margin-top:-170px; font-family:"League Gothic",sans-serif; font-size:340px; line-height:1; color:{TEXTO}; text-shadow:0 0 40px rgba(138,65,255,.8); }}
.cit {{ position:absolute; left:0; right:0; bottom:150px; text-align:center; font-family:"League Gothic",sans-serif; font-size:110px; color:{TEXTO}; text-shadow:0 0 30px rgba(138,65,255,.9), 0 4px 30px rgba(0,0,0,.9); }}
.relogio {{ position:absolute; right:160px; top:140px; font-family:"League Gothic",sans-serif; font-size:200px; color:{AMBAR}; text-shadow:0 0 40px rgba(255,180,58,.7); }}
.palavras {{ position:absolute; left:0; right:0; bottom:140px; display:flex; justify-content:center; gap:70px; font-family:"League Gothic",sans-serif; font-size:110px; color:{TEXTO}; text-shadow:0 0 30px rgba(138,65,255,.9); }}
.palavras span {{ opacity:0; }}
.cartao {{ background:{BG}; }}
.cartao-bg {{ position:absolute; inset:0; opacity:.35; }}
.cartao-bg img {{ width:100%; height:100%; object-fit:cover; }}
.cartao-in {{ position:absolute; inset:0; display:flex; flex-direction:column; align-items:center; justify-content:center; gap:26px; }}
.t1 {{ font-family:"League Gothic",sans-serif; font-size:170px; line-height:1; color:{TEXTO}; text-shadow:0 0 36px rgba(138,65,255,.85); text-transform:uppercase; }}
.t1s {{ font-size:140px; }}
.t2 {{ font-size:44px; font-weight:500; color:{AMBAR}; letter-spacing:.12em; }}
.lt {{ display:inline-block; opacity:0; }}
.linha {{ width:260px; height:5px; background:{AMBAR}; box-shadow:0 0 18px rgba(255,180,58,.8); }}
.logo {{ width:620px; height:620px; object-fit:contain; mix-blend-mode:screen; }}
.aviso {{ font-size:28px; line-height:1.5; text-align:center; color:rgba(237,233,245,.75); max-width:1400px; }}
"""
    doc = f"""<!doctype html>
<html lang="pt-BR" data-composition-variables='[{{"id":"roxo","type":"color","label":"Roxo da marca","default":"{ROXO}"}},{{"id":"ambar","type":"color","label":"Âmbar da marca","default":"{AMBAR}"}}]'>
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width={W}, height={H}">
<script src="node_modules/gsap/dist/gsap.min.js"></script>
<style>{css}</style>
</head>
<body>
<div id="root" data-composition-id="main" data-start="0" data-duration="{total}" data-width="{W}" data-height="{H}" data-fps="{FPS}">
<audio id="narracao" class="clip" src="assets/narracao.mp3" data-start="0" data-duration="{narr_dur}" data-track-index="10" data-volume="1"></audio>
<audio id="trilha" class="clip" src="assets/trilha.mp3" data-start="0" data-duration="{total}" data-track-index="11" data-volume="0.16"></audio>
{chr(10).join(els)}
</div>
<script>
window.__timelines = window.__timelines || {{}};
const tl = gsap.timeline({{ paused: true }});
{chr(10).join(tw)}
window.__timelines["main"] = tl;
</script>
</body>
</html>
"""
    (HERE / "index.html").write_text(doc)
    print(f"duração total {total:.1f}s, planos {len(shots)}, cartões {len(cards) + 1}, legendas {len(subs)}")


if __name__ == "__main__":
    main()
