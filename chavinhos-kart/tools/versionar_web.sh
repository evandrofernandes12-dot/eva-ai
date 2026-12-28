#!/bin/bash
# Dá nome novo aos arquivos do jogo a cada publicação, para nenhum navegador usar a versão antiga guardada.
# Uso: versionar_web.sh <pasta da exportação> <versão>
set -euo pipefail
cd "$1"; V="${2:0:10}"
mv index.pck "index-$V.pck"
mv index.js "index-$V.js"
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
sed -i '/<head>/r atualizar.html' index.html
rm atualizar.html
for t in "\"mainPack\":\"index-$V.pck\"" "\"index-$V.pck\":" "src=\"index-$V.js\"" "versao.txt"; do
	grep -qF "$t" index.html || { echo "ERRO: faltou $t no index.html"; exit 1; }
done
