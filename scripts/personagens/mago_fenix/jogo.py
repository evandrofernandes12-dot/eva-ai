# GLB do jogo: corpo e penas do elmo com pele; asas (forma "bater") e cajado soltos; sem animações
import bpy,os; from PIL import Image; import numpy as np
D='/home/user/eva-ai/godot-proto/models/fusao/'
Image.open('t_nor.jpg').resize((1024,1024),Image.LANCZOS).save('t_nor_1k.jpg',quality=92,subsampling=0)
q=np.array(Image.open('t_orm.jpg').resize((1024,1024),Image.LANCZOS)).astype(float); q[...,2]*=.5; q[...,1]=np.clip(q[...,1]*1.1,0,255); Image.fromarray(q.astype('uint8')).save('t_orm_1k.jpg',quality=92,subsampling=0)
c=np.array(Image.open('t_cor.jpg')).astype(float)/255; Image.fromarray((np.clip(c**.88*np.array([1.03,1.0,.95]),0,1)*255).astype('uint8')).save('t_cor_jogo.jpg',quality=91,subsampling=0)
Image.open('t_emi.jpg').resize((1024,1024),Image.LANCZOS).save('t_emi_1k.jpg',quality=90)
bpy.ops.wm.open_mainfile(filepath=os.path.abspath('fenix_anim.blend'))
for i in bpy.data.images:
    for f,g in(('t_orm.jpg','t_orm_1k.jpg'),('t_nor.jpg','t_nor_1k.jpg'),('t_emi.jpg','t_emi_1k.jpg'),('t_cor.jpg','t_cor_jogo.jpg')):
        if i.name.startswith(f): i.filepath=os.path.abspath(g); i.reload(); i.name=g[:-4]; break
for m in bpy.data.materials: m.use_backface_culling=False
import sys; sys.path.insert(0,os.getcwd()); import fino; fino.afina()
for o in list(bpy.data.objects):
    if o.name.startswith('Rosto'): bpy.data.objects.remove(o)   # no jogo o rosto é o do herói
A=bpy.data.objects['Armature']; A.animation_data_clear(); A.data.pose_position='REST'
bpy.data.objects['Cajado_Fenix'].matrix_world.identity()
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.data.objects:
    if o.type=='MESH':
        bpy.context.view_layer.objects.active=o
        if not o.data.shape_keys: m=o.modifiers.new('t','TRIANGULATE'); bpy.ops.object.modifier_move_to_index(modifier='t',index=0); bpy.ops.object.modifier_apply(modifier='t')
        else:
            for k in o.data.shape_keys.key_blocks: k.value=0
        print(o.name,o.location[:],o.rotation_euler[:],o.scale[:],o.parent)
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=D+'mago_fenix.glb',export_format='GLB',use_selection=True,export_animations=False,export_morph=True,export_tangents=True,export_image_format='AUTO',export_yup=True)
