# Arqueiro Lobo Negro (Blender)
Gera `godot-proto/models/fusao/lobo_negro.glb` com o Blender como módulo (`pip install bpy numpy pillow`).
Copie a pasta para um lugar de trabalho e rode, nesta ordem (ajuste os caminhos `/home/user/eva-ai` se preciso):
1. `pelo_tex.py`: textura das mechas (`pelo.png`).
2. `assa.py`: monta tudo (`base` > `modelo` > `lobo` > `lobo2` > `mat`), arco, atlas e texturas assadas (`lobo.blend`).
3. `anim.py`: animações Parado, Andar, Correr, Atirar, Dano e Morte (`lobo_anim.blend`, `lobo_negro.glb` completo).
4. `jogo.py`: GLB do jogo (sem animações: usa as dos heróis).
`quadro.py` tira fotos e quadros de vídeo. No jogo: `MODELOS` em `scripts/fusao.gd`.
O elmo é modelado do zero (desde a v110 não usa mais a cabeça de `models/pets/lobo.glb`).

Armadura fina: `jogo.py` e `quadro.py` chamam `fino.afina()`; copie `../fino.py` para a pasta de trabalho.

Elmo (v110): peças de metal feitas com `../elmo.py` (copie para a pasta de trabalho). `cab.py`, em `lobo_negro/`, tira fotos de perto da cabeça.

Elmo fino (v111): só um arco na testa com a cabecinha do bicho, feito com `../tiara.py` (copie junto com `../elmo.py`). O elmo inteiro ainda é modelado e depois encolhido para virar o enfeite. O rosto e o cabelo no jogo são os do próprio herói (`fusao.gd`).
