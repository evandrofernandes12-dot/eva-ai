# Guerreiro Cavalo Alado (Blender, módulo `bpy`)

Mesmo esqueleto e mesmas animações dos heróis. Ordem: `pena_tex.py` (texturas das penas e da crina) → `assa.py` (monta
`base → modelo → corpo → cavalo → mat`, assa as texturas e grava `cavalo.blend`) → `anim.py` (Parado, Andar, Correr, Golpe,
Defesa, Dano e Morte; grava `cavalo_anim.blend` e `anim.json`) → `jogo.py` (GLB em `godot-proto/models/fusao/guerreiro_cavalo.glb`).
`ver.py` e `quadro.py` tiram fotos de conferência. As cabeças de cavalo vêm de `models/animais/ua/Horse_White.glb` (Quaternius, CC0).

O Godot não substitui texturas já extraídas: ao refazer o GLB, apague antes `models/fusao/guerreiro_cavalo_*` e importe de novo.

No jogo (`godot-proto/scripts/fusao.gd`): `Cavalo_Corpo` e `Cavalo_Penas` têm pele; `Cavalo_Capa` também, com a forma `voar`
(0 a 1, segue a velocidade); `Asa_l`/`Asa_r` ficam no osso `spine_03` e batem pela forma `bater`; `Espada_Alada` e `Escudo_Alado`
têm a origem no encaixe e entram no lugar das armas da classe. O modelo não tem rosto: aparece o do próprio herói.

Armadura fina: `jogo.py` e `quadro.py` chamam `fino.afina()`; copie `../fino.py` para a pasta de trabalho.
