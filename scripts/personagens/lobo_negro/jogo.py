# GLB do jogo: um arquivo só (corpo, pelo, olhos com pele + arco), sem animações, normal/ORM em 1024
import bpy,os; from PIL import Image
D='/home/user/eva-ai/godot-proto/models/fusao/'
import numpy as np
Image.open('t_nor.jpg').resize((1024,1024),Image.LANCZOS).save('t_nor_1k.jpg',quality=92,subsampling=0)
q=np.array(Image.open('t_orm.jpg').resize((1024,1024),Image.LANCZOS)).astype(float); q[...,2]*=.5; q[...,1]=np.clip(q[...,1]*1.1,0,255); Image.fromarray(q.astype('uint8')).save('t_orm_1k.jpg',quality=92,subsampling=0)   # metal pela metade: o renderizador do tablet escurece metal puro
c=np.array(Image.open('t_cor.jpg')).astype(float)/255; Image.fromarray((np.clip(c**.86*np.array([1.03,1.0,.95]),0,1)*255).astype('uint8')).save('t_cor_jogo.jpg',quality=91,subsampling=0)
p=np.array(Image.open('t_pelo.png').convert('RGBA')).astype(float)/255; p[...,:3]=np.clip(p[...,:3]**.86*np.array([1.03,1.0,.95]),0,1); Image.fromarray((p*255).astype('uint8'),'RGBA').save('t_pelo_jogo.png')
bpy.ops.wm.open_mainfile(filepath=os.path.abspath('lobo_anim.blend'))
for i in bpy.data.images:
    for f in('t_orm','t_nor'):
        if i.name.startswith(f+'.jpg'): i.filepath=os.path.abspath(f+'_1k.jpg'); i.reload(); i.name=f+'_1k'
for i in bpy.data.images:
    for f,g in(('t_cor.jpg','t_cor_jogo.jpg'),('t_pelo.png','t_pelo_jogo.png')):
        if i.name.startswith(f): i.filepath=os.path.abspath(g); i.reload(); i.name=g[:-4]
bpy.data.materials['lobo_armadura'].use_backface_culling=False   # peças finas aparecem dos dois lados
b=[n for n in bpy.data.materials['olho'].node_tree.nodes if n.type=='BSDF_PRINCIPLED'][0]; b.inputs['Base Color'].default_value=(.05,0,0,1); b.inputs['Emission Color'].default_value=(1,.10,.01,1); b.inputs['Emission Strength'].default_value=1.0
import sys; sys.path.insert(0,os.getcwd()); import fino; fino.afina()
for o in list(bpy.data.objects):
    if o.name.startswith('Rosto'): bpy.data.objects.remove(o)   # no jogo o rosto é o do herói
A=bpy.data.objects['Armature']; A.animation_data_clear(); A.data.pose_position='REST'
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.data.objects:
    if o.type=='MESH':
        bpy.context.view_layer.objects.active=o
        if not o.data.shape_keys: m=o.modifiers.new('t','TRIANGULATE'); bpy.ops.object.modifier_move_to_index(modifier='t',index=0); bpy.ops.object.modifier_apply(modifier='t')
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=D+'lobo_negro.glb',export_format='GLB',use_selection=True,export_animations=False,export_morph=True,export_tangents=True,export_image_format='AUTO',export_yup=True)
