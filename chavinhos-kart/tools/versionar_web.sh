#!/bin/bash
# Dá nome novo aos arquivos do jogo a cada publicação, para nenhum navegador usar a versão antiga guardada.
# Uso: versionar_web.sh <pasta da exportação> <versão>
set -euo pipefail
cd "$1"; V="${2:0:10}"
mv index.pck "index-$V.pck"
mv index.js "index-$V.js"
# O Godot 4.3 repete os sons esperando o aviso de "acabou", o que deixa um silêncio a cada volta (música e motor).
# Aqui a repetição passa a ser a do próprio navegador, sem emenda.
A='this._source.buffer=this.getSample().getAudioBuffer();'
[ "$(grep -oF "$A" "index-$V.js" | wc -l)" = 2 ] || { echo "ERRO: o áudio do Godot mudou, rever a repetição dos sons"; exit 1; }
sed -i "s/this\._source\.buffer=this\.getSample()\.getAudioBuffer();/&this._source.loop=this.getSample().loopMode!=\"disabled\";/g" "index-$V.js"
sed -i "s/\"index\.pck\":/\"index-$V.pck\":/; s/const GODOT_CONFIG = {/const GODOT_CONFIG = {\"mainPack\":\"index-$V.pck\",/; s/src=\"index\.js\"/src=\"index-$V.js\"/" index.html
echo "$V" > versao.txt
cat > atualizar.html <<J
<script>
(function () { // pergunta ao site qual é a versão atual; se esta página for velha, recarrega
	var v = '$V', hidden = 0;
	function check() {
		fetch('versao.txt?' + Date.now(), { cache: 'no-store' }).then(function (r) { return r.ok ? r.text() : ''; }).then(function (t) {
			t = t.trim();
			if (/^[0-9a-f]{7,40}\$/.test(t) && t !== v && location.search !== '?v=' + t) location.replace(location.pathname + '?v=' + t);
		}).catch(function () {});
	}
	check();
	document.addEventListener('visibilitychange', function () { // aba esquecida aberta por mais de 10 minutos
		if (document.hidden) hidden = Date.now();
		else if (hidden && Date.now() - hidden > 600000) check();
	});
})();
</script>
J
echo "<script src=\"musica.js?v=$V\"></script>" >> atualizar.html
sed -i '/<head>/r atualizar.html' index.html
rm atualizar.html
for t in "\"mainPack\":\"index-$V.pck\"" "\"index-$V.pck\":" "src=\"index-$V.js\"" "versao.txt" "musica.js?v=$V"; do
	grep -qF "$t" index.html || { echo "ERRO: faltou $t no index.html"; exit 1; }
done
