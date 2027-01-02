#!/usr/bin/env python3
"""Aplicativos Android dos jogos.

  python3 app/monta.py lista          depois de mexer em um jogo: refaz app/<jogo>.json.
                                      Ao enviar ao GitHub, os aplicativos instalados se atualizam.
  python3 app/monta.py apk SDK CHAVE  monta os APKs (só quando o próprio aplicativo mudar).
                                      CHAVE = pasta com chave.p12 e senha.txt (nunca vai para o GitHub).
"""
import hashlib, json, os, re, shutil, subprocess, sys, time, urllib.parse, urllib.request
AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.dirname(AQUI)
REPO = 'https://raw.githubusercontent.com/evandrofernandes12-dot/eva-ai/'
BASES = [REPO + 'claude/clever-turing-ebdnec/', REPO + 'main/']
VERSAO_APP = 1
JOGOS = {'bugrinho': ('jogo', 'Bugrinho Aventura', 'br.com.bugrinho.aventura', 'Bugrinho-Aventura'),
         'turbo': ('jogo-realista', 'Adventure Race Turbo', 'br.com.adventurerace.turbo', 'Adventure-Race-Turbo')}
TEM = ('.html', '.js', '.css', '.jpg', '.png', '.webp', '.mp3', '.woff2')
UA = 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36'

def pede(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers={'User-Agent': UA}), timeout=30).read()

def nome_de_fora(u):
    u = u.split('://', 1)[1]; u, _, q = u.partition('?')
    return 'fora/' + u + ('-' + hashlib.sha256(q.encode()).hexdigest()[:10] + '.css' if q else '')

def fora(u, usados):
    """guarda em app/fora o que o jogo pede a outros sites (motor 3D e letras)"""
    n = nome_de_fora(u); p = os.path.join(AQUI, n)
    if n in usados: return
    usados.add(n)
    if not os.path.exists(p):
        d = pede(u)
        if 'fonts.googleapis.com' in u:  # só as letras usadas em português
            b = re.findall(r'/\* ([\w-]+) \*/\s*(@font-face \{.*?\})', d.decode(), re.S)
            d = '\n'.join(x for k, x in b if k in ('latin', 'latin-ext')).encode()
            assert d
        os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(d)
    t = open(p, 'rb').read()
    if p.endswith('.css'):
        for x in re.findall(r'url\((https://[^)]+)\)', t.decode()): fora(x, usados)
    if p.endswith('.js'):
        for x in re.findall(r"from\s*['\"](\.[^'\"]+)['\"]", t.decode()): fora(urllib.parse.urljoin(u, x), usados)

def lista(j):
    pasta = JOGOS[j][0]; arq = {}
    def poe(nome, origem):
        d = open(os.path.join(RAIZ, origem), 'rb').read()
        arq[nome] = [hashlib.sha256(d).hexdigest(), len(d), origem]
    for d, _, fs in os.walk(os.path.join(RAIZ, pasta)):
        for f in fs:
            p = os.path.join(d, f)
            if f.endswith(TEM): poe(os.path.relpath(p, os.path.join(RAIZ, pasta)), os.path.relpath(p, RAIZ))
    h = open(os.path.join(RAIZ, pasta, 'index.html')).read().replace('&amp;', '&'); usados = set()
    for u in re.findall(r'https://(?:cdn\.jsdelivr\.net|fonts\.googleapis\.com)/[^\'"<>\s]+', h): fora(u, usados)
    for n in sorted(usados): poe(n, 'app/' + n)
    arq = dict(sorted(arq.items())); p = os.path.join(AQUI, j + '.json')
    velho = json.load(open(p)) if os.path.exists(p) else {'numero': 0, 'arquivos': {}}
    if velho['arquivos'] == arq: print(j, 'sem mudança'); return velho
    v = {'numero': max(int(time.time()), velho['numero'] + 1), 'arquivos': arq}
    json.dump(v, open(p, 'w'), ensure_ascii=False, indent=0)
    print(j, 'versão', v['numero'], len(arq), 'arquivos', sum(x[1] for x in arq.values()) // 1024, 'KB'); return v

def apk(j, sdk, chave, saida, bases=None):
    pasta, rotulo, pid, arq = JOGOS[j]; teste = bool(bases)
    bt = sdk + '/build-tools/35.0.0/'; plat = sdk + '/platforms/android-35/android.jar'
    t = os.path.join(saida, 'tmp-' + j); shutil.rmtree(t, ignore_errors=True)
    for d in ('assets/f', 'res/drawable-nodpi', 'res/mipmap-anydpi', 'res/values', 'cls', 'dex'): os.makedirs(f'{t}/{d}')
    v = json.load(open(f'{AQUI}/{j}.json'))
    for n, (h, _, o) in v['arquivos'].items():
        d = open(os.path.join(RAIZ, o), 'rb').read(); assert hashlib.sha256(d).hexdigest() == h, 'rode "lista" antes: ' + n
        os.makedirs(os.path.dirname(f'{t}/assets/f/{n}'), exist_ok=True); open(f'{t}/assets/f/{n}', 'wb').write(d)
    shutil.copy(f'{AQUI}/{j}.json', f'{t}/assets/base.json')
    json.dump({'lista': f'app/{j}.json', 'bases': bases or BASES}, open(f'{t}/assets/fonte.json', 'w'))
    shutil.copy(f'{AQUI}/icone-{j}.png', f'{t}/res/drawable-nodpi/icone_fundo.png')
    shutil.copy(f'{AQUI}/logo-{j}.png', f'{t}/res/drawable-nodpi/logo.png')
    open(f'{t}/res/mipmap-anydpi/icone.xml', 'w').write('<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android"><background android:drawable="@drawable/icone_fundo"/><foreground android:drawable="@android:color/transparent"/></adaptive-icon>')
    open(f'{t}/res/values/v.xml', 'w').write('<resources><style name="Jogo" parent="@android:style/Theme.Material.NoActionBar.Fullscreen"><item name="android:windowBackground">@android:color/black</item><item name="android:colorAccent">#ffb21a</item></style></resources>')
    open(f'{t}/AndroidManifest.xml', 'w').write(f'''<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="{pid}" android:versionCode="{VERSAO_APP}" android:versionName="1.{VERSAO_APP}">
<uses-sdk android:minSdkVersion="26" android:targetSdkVersion="35"/>
<uses-permission android:name="android.permission.INTERNET"/><uses-permission android:name="android.permission.VIBRATE"/>
<uses-feature android:glEsVersion="0x00030000" android:required="true"/><uses-feature android:name="android.hardware.touchscreen" android:required="false"/>
<application android:label="{rotulo}" android:icon="@mipmap/icone" android:theme="@style/Jogo" android:appCategory="game" android:allowBackup="true" android:hardwareAccelerated="true" android:usesCleartextTraffic="{'true' if teste else 'false'}"{' android:debuggable="true"' if teste else ''}>
<activity android:name="br.com.adventurerace.Tela" android:exported="true" android:launchMode="singleTask" android:screenOrientation="fullUser" android:resizeableActivity="true" android:configChanges="orientation|screenSize|smallestScreenSize|screenLayout|keyboard|keyboardHidden|navigation|uiMode|density|fontScale|locale|layoutDirection">
<intent-filter><action android:name="android.intent.action.MAIN"/><category android:name="android.intent.category.LAUNCHER"/></intent-filter></activity></application></manifest>''')
    r = lambda *a: subprocess.run(a, check=True)
    r('javac', '-nowarn', '--release', '11', '-encoding', 'UTF-8', '-cp', plat, '-d', f'{t}/cls', f'{AQUI}/src/Tela.java', f'{AQUI}/src/Pacote.java')
    cls = [os.path.join(d, f) for d, _, fs in os.walk(f'{t}/cls') for f in fs]
    r(bt + 'd8', '--release', '--min-api', '26', '--lib', plat, '--output', f'{t}/dex', *cls)
    r(bt + 'aapt2', 'compile', '--dir', f'{t}/res', '-o', f'{t}/res.zip')
    r(bt + 'aapt2', 'link', '-o', f'{t}/a.apk', '-I', plat, '--manifest', f'{t}/AndroidManifest.xml', '-A', f'{t}/assets', f'{t}/res.zip')
    r('zip', '-qj', f'{t}/a.apk', f'{t}/dex/classes.dex')
    r(bt + 'zipalign', '-f', '-P', '16', '4', f'{t}/a.apk', f'{t}/b.apk')
    fim = f'{saida}/{arq}{"-teste" if teste else ""}.apk'
    r(bt + 'apksigner', 'sign', '--ks', f'{chave}/chave.p12', '--ks-type', 'PKCS12', '--ks-pass', f'file:{chave}/senha.txt', '--out', fim, f'{t}/b.apk')
    for f in os.listdir(saida):
        if f.endswith('.idsig'): os.remove(f'{saida}/{f}')
    shutil.rmtree(t); print(fim, os.path.getsize(fim) // 1048576, 'MB')

if __name__ == '__main__':
    if sys.argv[1] == 'lista': [lista(j) for j in JOGOS]
    else:
        sai = os.environ.get('SAIDA', AQUI + '/apk'); os.makedirs(sai, exist_ok=True)
        b = os.environ.get('TESTE'); [apk(j, sys.argv[2], sys.argv[3], sai, [b] if b else None) for j in os.environ.get('SO', 'bugrinho turbo').split()]
