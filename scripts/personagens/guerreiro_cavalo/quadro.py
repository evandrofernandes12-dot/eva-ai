# quadro.py saida larg alt amostras cam lista(acao:quadro[:giro],...)
import bpy,sys,os,json,math,time; from mathutils import Matrix as Mx,Vector as V
out,W,H,S,cam,lst=sys.argv[1],*map(int,sys.argv[2:5]),sys.argv[5],sys.argv[6].split(',')
bpy.ops.wm.open_mainfile(filepath=os.path.abspath('cavalo_anim.blend')); J=json.load(open('anim.json')); R='/home/user/eva-ai/godot-proto/models/'
sys.path.insert(0,os.getcwd()); import fino; fino.afina()
ARMO=bpy.data.objects['Armature']; ESP=bpy.data.objects['Espada_Alada']; ESC=bpy.data.objects['Escudo_Alado']; CAPA=bpy.data.objects['Cavalo_Capa'].data.shape_keys.key_blocks['voar']; AS=[bpy.data.objects[n] for n in('Asa_l','Asa_r')]; RZ=[a.matrix_world.copy() for a in AS]; col=bpy.context.scene.collection

for b in ARMO.pose.bones: b.location=(0,0,0); b.scale=(1,1,1)
import base_l
# encaixes iguais aos do jogo (hero.gd): espada no hand_r, escudo no lowerarm_l
g_=json.load(open(R+'herois/G1.gltf'))['nodes']; pai={c:i for i,n in enumerate(g_) for c in n.get('children',[])}
from mathutils import Quaternion as Q_
def loc(n): return Mx.Translation(n.get('translation',(0,0,0)))@Q_([n.get('rotation',(0,0,0,1))[k] for k in(3,0,1,2)]).to_matrix().to_4x4()@Mx.Diagonal((*n.get('scale',(1,1,1)),1))
def glo(nome):
    i=[k for k,n in enumerate(g_) if n.get('name')==nome][0]; M=loc(g_[i])
    while i in pai: i=pai[i]; M=loc(g_[i])@M
    return M
Bc=Mx.Rotation(math.radians(90),4,'X'); rr=lambda a,x:Mx.Rotation(math.radians(a),4,x)
W1=Bc@glo('hand_r')@Mx.Translation((-.03,.085,0))@rr(90,'X')@Bc.inverted(); W2=Bc@glo('lowerarm_l')@Mx.Translation((-.09,.13,0))@rr(-90,'Y')@rr(180,'Z')@Bc.inverted()
sc=base_l.palco(W,H,S)
C=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',C); col.objects.link(co); sc.camera=co
def olha(p,al,l): C.lens=l; co.location=p; co.rotation_euler=(V(al)-V(p)).to_track_quat('-Z','Y').to_euler()
CAM={'corpo':((-2.6,-5.6,1.45),(0,-.05,1.05),70),'frente':((0,-6.2,1.3),(0,0,1.08),72),'costas':((1.8,5.8,1.6),(0,0,1.08),72),'lado':((-6,-1.6,1.3),(0,-.1,1.05),68),'rosto':((-1.1,-2.6,1.75),(0,-.08,1.55),105),'largo':((-3.6,-5.4,1.4),(0,-.2,.95),72)}
olha(*CAM[cam])
for i,t in enumerate(lst):
    p=t.split(':'); a,f=p[0],int(p[1]); g=float(p[2]) if len(p)>2 else 0; ad=ARMO.animation_data_create(); ad.action=bpy.data.actions[a]
    if ad.action_slot is None: ad.action_slot=ad.action.slots[0]
    G=Mx.Rotation(math.radians(g),4,'Z'); ARMO.matrix_world=G; sc.frame_set(f); q=J[a]['q'][f]; CAPA.value=q['capa']
    for o_,b_,w_ in((ESP,'hand_r',W1),(ESC,'lowerarm_l',W2)): b=ARMO.pose.bones[b_]; o_.matrix_world=G@b.matrix@b.bone.matrix_local.inverted()@w_
    b=ARMO.pose.bones['spine_03']; K=G@b.matrix@b.bone.matrix_local.inverted()
    for a_,r in zip(AS,RZ): a_.matrix_world=K@r; k=a_.data.shape_keys.key_blocks['bater']; k.slider_min=-1; k.value=q['asa']
    sc.render.filepath=os.path.abspath(out%int(p[3]) if '%' in out and len(p)>3 else (out%i if '%' in out else out)); t0=time.time(); bpy.ops.render.render(write_still=True); print('ok',t,round(time.time()-t0,1),flush=True)
