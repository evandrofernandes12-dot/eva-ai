#!/bin/bash
# Exporta a versão para navegador em build/web, com as pistas secretas em pacotes separados.
# Uso, dentro de chavinhos-kart/: tools/exporta_web.sh <versão>
set -euo pipefail
mkdir -p build/web
godot --headless --export-release "Web" build/web/index.html
godot --headless --path . --script tools/empacota.gd -- build/web
mkdir -p build/web/musica
cp assets/musica/*.mp3 build/web/musica/   # baixadas uma a uma, só quando vão tocar
cp tools/musica.js build/web/musica.js
touch build/web/.nojekyll
bash tools/versionar_web.sh build/web "$1"
ls -la build/web
