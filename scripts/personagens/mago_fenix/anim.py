import bpy,math,os,json
from mathutils import Vector as V, Matrix as Mx, Quaternion as Q
R='/home/user/eva-ai/godot-proto/models/herois/'
bpy.ops.wm.open_mainfile(filepath=os.path.abspath('fenix.blend')); ARMO=bpy.data.objects['Armature']; sc=bpy.context.scene; sc.render.fps=24
MESH=[o for o in bpy.data.objects if o.type=='MESH']
for o in MESH: o.hide_viewport=True
def carrega(f):
    a0=set(bpy.data.objects); ac=set(bpy.data.actions); bpy.ops.import_scene.gltf(filepath=R+f); n=[o for o in bpy.data.objects if o not in a0]; a=[o for o in n if o.type=='ARMATURE'][0]
    for o in n:
        if o is not a: bpy.data.objects.remove(o)
    return a,{x.name.split('.')[0]:x for x in bpy.data.actions if x not in ac}
S1,A1=carrega('UAL1.glb')
for t in S1.animation_data.nla_tracks: t.mute=True
B=ARMO.pose.bones; NM=[b.name for b in B]
def rl(a): return {b.name:(b.parent.matrix_local.inverted()@b.matrix_local if b.parent else b.matrix_local.copy()) for b in a.data.bones}
LS,LD=rl(S1),rl(ARMO); print('escala armaduras',S1.scale[:],ARMO.scale[:],'pelvis',LS['pelvis'].translation[:],LD['pelvis'].translation[:])
def copia(acao,f):
    for b in B: b.location=(0,0,0); b.scale=(1,1,1)
    S1.animation_data.action=acao
    if hasattr(S1.animation_data,'action_slot') and S1.animation_data.action_slot is None: S1.animation_data.action_slot=acao.slots[0]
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
CAJ=bpy.data.objects['Cajado_Fenix']
def poe_caj(up):
    g=pos('hand_r')+(pos('middle_01_r')-pos('hand_r')).normalized()*GRIP+pal('_r')*.022; z=up.normalized(); y=(-FR-z*(-FR).dot(z)).normalized(); x=y.cross(z); M=Mx((x,y,z)).transposed().to_4x4(); M.translation=g; return M
def pal(l):
    f=(pos('middle_01'+l)-pos('hand'+l)).normalized(); s=(pos('index_01'+l)-pos('pinky_01'+l)).normalized(); return f.cross(s)*(-1 if l=='_r' else 1)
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

UPC=V((-.06,-.10,1))
def descanso(sw=0):
    sh=pos('upperarm_r'); ik('_r',sh+V((-.17,-.27+sw*.06,-.33)),V((-.6,.8,-.3))); mao('_r',(.1,-1,-.05),(1,0,0)); fecha('_r',62)
def simples(src,sw=1,bat=(1,.25),segura=True):
    a=A1[src]; f0=a.frame_range[0]; n=max(1,a.frame_range[1]-f0)
    def fn(f):
        copia(a,f0+f); w=2*math.pi*f/n
        if segura: descanso(sw*math.sin(w)); up_=UPC
        else: fecha('_r',62); s=(pos('index_01_r')-pos('pinky_01_r')).normalized(); up_=s
        fecha('_l',22); return dict(caj=lista(poe_caj(up_)),asa=bat[1]*math.sin(w*bat[0]))
    return fn
def dur(s): a=A1[s]; return int(a.frame_range[1]-a.frame_range[0])
T=60
def magia(f):   # levanta o cajado, abre as asas e joga a magia para a frente
    copia(A1['Idle_Loop'],1+f*60/T*.999); c=ss(2,18,f)*(1-ss(26,31,f)); g=ss(26,31,f)*(1-ss(42,T,f)); sh=pos('upperarm_r')
    eixo('spine_02',(1,0,0),-9*c+13*g); eixo('spine_03',(0,0,1),-14*c+20*g); eixo('Head',(0,0,1),10*c-16*g); eixo('Head',(1,0,0),-6*c-6*g)
    eixo('thigh_l',(1,0,0),-14*g); eixo('calf_l',(1,0,0),12*g); eixo('thigh_r',(1,0,0),12*g); eixo('foot_r',(1,0,0),-10*g)
    sh=pos('upperarm_r'); a0=sh+V((-.17,-.27,-.33)); a1=sh+V((-.16,-.24,.30)); a2=sh+V((.05,-.52,.02)); al=a0.lerp(a1,c) if f<26 else a0.lerp(a2,g) if f>=31 else a1.lerp(a2,ss(26,31,f))
    ik('_r',al,V((-.8,.6,-.3))); mao('_r',V((.1,-1,-.05)),(1,0,0)); fecha('_r',62)
    sl=pos('upperarm_l'); ik('_l',pos('hand_l').lerp(sl+V((.22,-.38,.02)),max(c*.8,g)),V((.7,.6,-.5)),max(c*.8,g)); w=max(c,g); mao('_l',V((.15,-.55,.8)),V((-.1,-1,-.2)),w); fecha('_l',22*(1-w)+4)
    u=UPC.lerp(V((-.10,.16,1)),c) if f<26 else UPC.lerp(V((.02,-.95,.42)),g) if f>=31 else V((-.10,.16,1)).lerp(V((.02,-.95,.42)),ss(26,31,f))
    return dict(caj=lista(poe_caj(u)),asa=-.75*c+.95*g+.12*math.sin(f*.3)*(1-max(c,g)))
grava('Parado',dur('Idle_Loop'),simples('Idle_Loop',.3,(1,.30)),True)
grava('Andar',dur('Walk_Loop'),simples('Walk_Loop',1,(1,.30)),True)
grava('Correr',dur('Jog_Fwd_Loop'),simples('Jog_Fwd_Loop',1,(1,.45)),True)
grava('Magia',T,magia,False)
grava('Dano',dur('Hit_Chest'),simples('Hit_Chest',0,(.5,.6)),False)
grava('Morte',dur('Death01'),simples('Death01',0,(.25,-.7),False),False)
json.dump(OUT,open('anim.json','w'))
bpy.data.objects.remove(S1)
for o in MESH: o.hide_viewport=False
for a in list(bpy.data.actions):
    if a.name not in OUT: bpy.data.actions.remove(a)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('fenix_anim.blend'))
