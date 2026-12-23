# GLB do jogo: corpo e penas do elmo com pele; asas (forma "bater") e cajado soltos; sem animações
import bpy,os; from PIL import Image; import numpy as np
D='/home/user/eva-ai/godot-proto/models/fusao/'
Image.open('t_nor.jpg').resize((1024,1024),Image.LANCZOS).save('t_nor_1k.jpg',quality=92,subsampling=0)
c=np.array(Image.open('t_cor.jpg')).astype(float)/255; sat=np.clip((c[...,0]-c[...,2]-.10)/.15,0,1)   # 1 = ouro/couro, 0 = prata/aço
g=c**.88*np.array([1.02,1.0,.97]); p=c**.95*np.array([1.03,1.0,.95]); k=sat[...,None]; Image.fromarray((np.clip(g*k+p*(1-k),0,1)*255).astype('uint8')).save('t_cor_jogo.jpg',quality=88,subsampling=0)
q=np.array(Image.open('t_orm.jpg').resize((1024,1024),Image.LANCZOS)).astype(float); s1=np.array(Image.fromarray((sat*255).astype('uint8')).resize((1024,1024)))/255.
q[...,2]*=.30+.20*s1; q[...,1]=np.clip(q[...,1]*1.05,0,255); Image.fromarray(q.astype('uint8')).save('t_orm_1k.jpg',quality=92,subsampling=0)   # prata pouco metálica: senão reflete o céu e fica azul
f=np.array(Image.open('t_pelo.png').convert('RGBA')).astype(float)/255; f[...,:3]=np.clip(f[...,:3]**1.35*np.array([.90,.90,.89]),0,1); Image.fromarray((f*255).astype('uint8'),'RGBA').save('t_pelo_jogo.png')
bpy.ops.wm.open_mainfile(filepath=os.path.abspath('urso_anim.blend'))
for m in bpy.data.materials:   # as imagens vêm embutidas no .blend: troca o nó pela imagem nova do disco
    for n in (m.node_tree.nodes if m.node_tree else []):
        if n.type=='TEX_IMAGE' and n.image:
            for f,g in(('t_orm.jpg','t_orm_1k.jpg'),('t_nor.jpg','t_nor_1k.jpg'),('t_cor.jpg','t_cor_jogo.jpg'),('t_pelo.png','t_pelo_jogo.png')):
                if n.image.name.startswith(f): cs=n.image.colorspace_settings.name; n.image=bpy.data.images.load(os.path.abspath(g)); n.image.name=g[:-4]; n.image.colorspace_settings.name=cs; print('TROCOU',g); break
for m in bpy.data.materials:
    m.use_backface_culling=False; b=[n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'] if m.node_tree else []
    if b and m.name in('olho','gelo','urso_pelo'): b[0].inputs['Emission Strength'].default_value={'olho':2.6,'gelo':2.2,'urso_pelo':.07}[m.name]
import fino; fino.afina()
A=bpy.data.objects['Armature']; A.animation_data_clear(); A.data.pose_position='REST'
for n in('Lanca_Gelo','Escudo_Urso'): bpy.data.objects[n].matrix_world.identity()
for o in list(bpy.data.objects):
    if o.name.startswith('Rosto'): bpy.data.objects.remove(o)   # no jogo o rosto é o do herói
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.data.objects:
    if o.type=='MESH':
        bpy.context.view_layer.objects.active=o
        if not o.data.shape_keys: m=o.modifiers.new('t','TRIANGULATE'); bpy.ops.object.modifier_move_to_index(modifier='t',index=0); bpy.ops.object.modifier_apply(modifier='t')
        else:
            for k in o.data.shape_keys.key_blocks: k.value=0
        print(o.name,o.location[:],o.rotation_euler[:],o.scale[:],o.parent)
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=D+'lanceiro_urso.glb',export_format='GLB',use_selection=True,export_animations=False,export_morph=True,export_tangents=False,export_image_format='AUTO',export_yup=True)
