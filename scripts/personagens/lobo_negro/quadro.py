# quadro.py saida larg alt amostras cam lista(acao:quadro[:giro],...)
import bpy,sys,os,json,math,time; from mathutils import Matrix as Mx,Vector as V
out,W,H,S,cam,lst=sys.argv[1],*map(int,sys.argv[2:5]),sys.argv[5],sys.argv[6].split(',')
bpy.ops.wm.open_mainfile(filepath=os.path.abspath('lobo_anim.blend')); J=json.load(open('anim.json')); R='/home/user/eva-ai/godot-proto/models/'
sys.path.insert(0,os.getcwd()); import fino; fino.afina()
ARMO=bpy.data.objects['Armature']; ARC=bpy.data.objects['Arco_Lobo']; col=bpy.context.scene.collection

for b in ARMO.pose.bones: b.location=(0,0,0); b.scale=(1,1,1)
a0=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=R+'armas/Flecha.glb'); fm=[o for o in bpy.data.objects if o not in a0]; FL=[o for o in fm if o.type=='MESH' and not o.name.startswith('Ico')][0]; bpy.context.view_layer.update(); mfl=FL.matrix_world.copy(); FL.parent=None
for o in fm:
    if o is not FL: bpy.data.objects.remove(o)
import base_l
sc=base_l.palco(W,H,S)
C=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',C); col.objects.link(co); sc.camera=co
def olha(p,al,l): C.lens=l; co.location=p; co.rotation_euler=(V(al)-V(p)).to_track_quat('-Z','Y').to_euler()
CAM={'corpo':((-2.6,-5.6,1.45),(0,-.05,.98),88),'frente':((0,-6.2,1.3),(0,0,.98),90),'costas':((1.8,5.8,1.6),(0,0,.98),90),'lado':((-6,-1.6,1.3),(0,-.2,1.0),80),'rosto':((-1.1,-2.6,1.75),(0,-.08,1.55),105),'largo':((-3.6,-5.4,1.4),(0,-.2,.95),72)}
olha(*CAM[cam])
for i,t in enumerate(lst):
    p=t.split(':'); a,f=p[0],int(p[1]); g=float(p[2]) if len(p)>2 else 0; ad=ARMO.animation_data_create(); ad.action=bpy.data.actions[a]
    if ad.action_slot is None: ad.action_slot=ad.action.slots[0]
    G=Mx.Rotation(math.radians(g),4,'Z'); ARMO.matrix_world=G; sc.frame_set(f); q=J[a]['q'][f]; ARC.parent=None; ARC.matrix_world=G@Mx(q['arco']); ARC.data.shape_keys.key_blocks['puxar'].value=q['puxa']; ARC.data.shape_keys.key_blocks['puxar'].slider_max=2
    FL.hide_render=q['flecha'] is None
    if q['flecha']: p0,d=map(V,q['flecha']); d.normalize(); FL.matrix_world=G@Mx.Translation(p0+d*.36)@d.to_track_quat('X','Z').to_matrix().to_4x4()@Mx.Scale(.82,4)@mfl
    sc.render.filepath=os.path.abspath(out%int(p[3]) if '%' in out and len(p)>3 else (out%i if '%' in out else out)); t0=time.time(); bpy.ops.render.render(write_still=True); print('ok',t,round(time.time()-t0,1),flush=True)
