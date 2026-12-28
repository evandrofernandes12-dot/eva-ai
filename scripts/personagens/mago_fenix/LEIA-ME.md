# Mago Fênix Flamejante (Blender, módulo `bpy`)

Mesmo esqueleto e mesmas animações dos heróis. Ordem: `pena_tex.py` (textura das penas) → `assa.py` (monta
`base → modelo → corpo → fenix → mat`, assa as texturas e grava `fenix.blend`) → `anim.py` (Parado, Andar, Correr, Magia,
Dano e Morte; grava `fenix_anim.blend` e `anim.json`) → `jogo.py` (GLB do jogo em `godot-proto/models/fusao/mago_fenix.glb`).
`ver.py` e `quadro.py` tiram fotos de conferência.

No jogo: `Mago_Corpo` e `Mago_Penas` têm pele; `Asa_l`/`Asa_r` ficam no osso `spine_03` e batem pela forma `bater`
(-1 aberta para trás, 1 para a frente); `Cajado_Fenix` tem o punho na origem e é segurado por `scripts/cajado_ik.gd`.

Armadura fina: `jogo.py` e `quadro.py` chamam `fino.afina()`; copie `../fino.py` para a pasta de trabalho.

Elmo (v110): peças de metal feitas com `../elmo.py` (copie para a pasta de trabalho). `cab.py`, em `lobo_negro/`, tira fotos de perto da cabeça.

Elmo fino (v111): só um arco na testa com a cabecinha do bicho, feito com `../tiara.py` (copie junto com `../elmo.py`). O elmo inteiro ainda é modelado e depois encolhido para virar o enfeite. O rosto e o cabelo no jogo são os do próprio herói (`fusao.gd`).
