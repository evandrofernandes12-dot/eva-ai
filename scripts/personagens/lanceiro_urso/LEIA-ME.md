# Lanceiro Urso Branco (Blender, módulo `bpy`)

Mesmo esqueleto e mesmas animações dos heróis. Copie `../fino.py` para cá e rode: `pelo_tex.py` (pelo e pele do urso) →
`assa.py` (monta `base → modelo → urso → mat`, assa as texturas, grava `urso.blend`; `PULA=1` reaproveita as texturas prontas) →
`anim.py` (Parado, Andar, Correr, Golpe, Defesa, Dano, Morte) → `jogo.py` (GLB em `godot-proto/models/fusao/lanceiro_urso.glb`,
já com a armadura fina). `ver.py` e `quadro.py` tiram fotos de conferência.
As cabeças pequenas (testa do capacete, cinto e escudo) vêm de `models/pets/urso.glb` (WildMesh 3D, CC-BY 4.0), sem as manchas.

O Godot não substitui texturas já extraídas: ao refazer o GLB, apague antes `models/fusao/lanceiro_urso_t_*` e importe de novo.

No jogo (`godot-proto/scripts/fusao.gd`): `Urso_Corpo`, `Urso_Pelo` e `Urso_Olhos` têm pele; `Lanca_Gelo` (origem no punho, ponta em +Y)
entra no pivô da lança da classe e avança na estocada; `Escudo_Urso` entra no encaixe do escudo e gira para o urso ficar sempre em pé.

Elmo (v110): peças de metal feitas com `../elmo.py` (copie para a pasta de trabalho). `cab.py`, em `lobo_negro/`, tira fotos de perto da cabeça.
