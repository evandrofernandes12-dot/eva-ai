import bpy,math,os,json
from mathutils import Vector as V, Matrix as Mx, Quaternion as Q
R='/home/user/eva-ai/godot-proto/models/herois/'
bpy.ops.wm.open_mainfile(filepath=os.path.abspath('cavalo.blend')); ARMO=bpy.data.objects['Armature']; sc=bpy.context.scene; sc.render.fps=24
MESH=[o for o in bpy.data.objects if o.type=='MESH']
for o in MESH: o.hide_viewport=True
def carrega(f):
    a0=set(bpy.data.objects); ac=set(bpy.data.actions); bpy.ops.import_scene.gltf(filepath=R+f); n=[o for o in bpy.data.objects if o not in a0]; a=[o for o in n if o.type=='ARMATURE'][0]
    for o in n:
        if o is not a: bpy.data.objects.remove(o)
    return a,{x.name.split('.')[0]:x for x in bpy.data.actions if x not in ac}
S1,A1=carrega('UAL1.glb'); S2,A2=carrega('UAL2.glb'); A1={**A2,**A1}; bpy.data.objects.remove(S2)
for t in S1.animation_data.nla_tracks: t.mute=True
B=ARMO.pose.bones; NM=[b.name for b in B]
def rl(a): return {b.name:(b.parent.matrix_local.inverted()@b.matrix_local if b.parent else b.matrix_local.copy()) for b in a.data.bones}
LS,LD=rl(S1),rl(ARMO); print('escala armaduras',S1.scale[:],ARMO.scale[:],'pelvis',LS['pelvis'].translation[:],LD['pelvis'].translation[:])
def copia(acao,f):
    for b in B: b.location=(0,0,0); b.scale=(1,1,1)
    S1.animation_data.action=acao
    S1.animation_data.action_slot=acao.slots[0]
    sc.frame_set(int(f),subframe=f-int(f))
    for n in NM:
        s=S1.pose.bones.get(n)
        if s is None: continue
        ab=LS[n]@s.matrix_basis; q=(LD[n].to_quaternion().inverted()@ab.to_quaternion()); B[n].rotation_mode='QUATERNION'; B[n].rotation_quaternion=q
        if n in('pelvis','root'): 
            d=ab.translation-LS[n].translation; k=LD['pelvis'].translation.length/LS['pelvis'].translation.length; B[n].location=LD[n].to_3x3().inverted()@(d*k)
    up()
def up(): bpy.context.view_layer.update()
MW=ARMO.matrix_world
def pos(b): return MW@B[b].head
def gm(b,m):
    l=B[b].location.copy(); B[b].matrix=MW.inverted()@m; B[b].location=l; B[b].scale=(1,1,1); B[b].rotation_quaternion.normalize(); up()
def rot(b,r):
    m=MW@B[b].matrix; p=m.translation.copy(); gm(b,Mx.Translation(p)@r.to_matrix().to_4x4()@Mx.Translation(-p)@m)
def eixo(b,ax,g): rot(b,Q(V(ax),math.radians(g)))
def ik(l,alvo,polo,w=1):
    a,b,c='upperarm'+l,'lowerarm'+l,'hand'+l; q0=[B[x].rotation_quaternion.copy() for x in(a,b)]
    p,e,h=pos(a),pos(b),pos(c); L1=(e-p).length; L2=(h-e).length; d=alvo-p; D=min(max(d.length,abs(L1-L2)+.01),L1+L2-.004); u=d.normalized(); al=math.acos(max(-1,min(1,(L1*L1+D*D-L2*L2)/(2*L1*D)))); pp=(polo-u*polo.dot(u)).normalized(); E=p+u*L1*math.cos(al)+pp*L1*math.sin(al)
    rot(a,(pos(b)-p).rotation_difference(E-p)); rot(b,(pos(c)-pos(b)).rotation_difference(p+u*D-pos(b)))
    if w<1:
        for x,q in zip((a,b),q0): B[x].rotation_quaternion=q.slerp(B[x].rotation_quaternion,w)
        up()
def mao(l,dirdedos,palma,w=1):   # dedos apontam p/ dirdedos; palma: para onde a palma olha
    h='hand'+l; q0=B[h].rotation_quaternion.copy(); f=(pos('middle_01'+l)-pos(h)).normalized(); rot(h,f.rotation_difference(V(dirdedos).normalized()))
    f=(pos('middle_01'+l)-pos(h)).normalized(); s=(pos('index_01'+l)-pos('pinky_01'+l)).normalized(); n=f.cross(s)*(-1 if l=='_r' else 1); 
    t=V(palma); t=(t-f*t.dot(f)).normalized(); n=(n-f*n.dot(f)).normalized(); an=math.atan2(f.dot(n.cross(t)),n.dot(t)); rot(h,Q(f,an))
    B[h].rotation_quaternion=q0.slerp(B[h].rotation_quaternion,w); up()
def fecha(l,g,pol=35):
    f=(pos('middle_01'+l)-pos('hand'+l)).normalized(); s=(pos('index_01'+l)-pos('pinky_01'+l)).normalized(); n=f.cross(s)*(-1 if l=='_r' else 1); ax=f.cross(n)
    for d in('index','middle','ring','pinky'):
        for k,x in(('_01',g),('_02',g*1.15),('_03',g*.7)): eixo(d+k+l,ax,x)
    for k in('_02','_03'): eixo('thumb'+k+l,ax,pol*.6)
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(max(0,min(1,(x-a)/(b-a))))
FR=V((0,-1,0)); UPV=V((0,0,1)); ESQ=V((1,0,0)); GRIP=.085
OUT={}
def grava(nome,n,fn,laco):
    ARMO.animation_data_create(); act=bpy.data.actions.new(nome); ARMO.animation_data.action=act; act.use_fake_user=True; D=[]
    for f in range(n+1):
        A_=ARMO.animation_data.action; ARMO.animation_data.action=None; r=fn(f); ARMO.animation_data.action=A_
        for b in B:
            b.keyframe_insert('rotation_quaternion',frame=f)
            if b.name in('pelvis','root'): b.keyframe_insert('location',frame=f)
        D.append(r)
    ARMO.animation_data.action=None; OUT[nome]=dict(n=n,laco=laco,q=D); print(nome,n,flush=True)
def lista(M): return [list(r) for r in M]

def dur(s): a=A1[s]; return int(a.frame_range[1]-a.frame_range[0])
def solto(src,bat=(1,.25),capa=lambda q:0.,ini=0,fim=None):
    a=A1[src]; f0=a.frame_range[0]+ini; n=max(1,(fim or a.frame_range[1]-a.frame_range[0])-ini)
    def fn(f): copia(a,f0+f); q=f/n; return dict(asa=bat[1]*math.sin(2*math.pi*q*bat[0]),capa=capa(q))
    return fn
w_=lambda b,a,k=1:(lambda q:b+a*math.sin(2*math.pi*q*k))
grava('Parado',dur('Sword_Idle'),solto('Sword_Idle',(1,.25),w_(.06,.05)),True)
grava('Andar',dur('Walk_Loop'),solto('Walk_Loop',(1,.25),w_(.28,.06,2)),True)
grava('Correr',dur('Jog_Fwd_Loop'),solto('Jog_Fwd_Loop',(1,.40),w_(.80,.10,2)),True)
grava('Golpe',dur('Sword_Regular_A'),solto('Sword_Regular_A',(1,-.70),lambda q:.1+.5*math.sin(math.pi*q)),False)
sd=[x for x in A1 if x in('Idle_Shield_Loop','Idle_Shield')][0]
grava('Defesa',min(48,dur(sd)),solto(sd,(1,.2),w_(.08,.05)),True)
grava('Dano',dur('Hit_Chest'),solto('Hit_Chest',(.5,.6),lambda q:.1),False)
grava('Morte',dur('Death01'),solto('Death01',(.25,-.6),lambda q:.1*(1-q)),False)
json.dump(OUT,open('anim.json','w'))
bpy.data.objects.remove(S1)
for o in MESH: o.hide_viewport=False
for a in list(bpy.data.actions):
    if a.name not in OUT: bpy.data.actions.remove(a)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('cavalo_anim.blend'))
