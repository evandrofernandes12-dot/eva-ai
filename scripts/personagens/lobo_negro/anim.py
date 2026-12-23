import bpy,math,os,json
from mathutils import Vector as V, Matrix as Mx, Quaternion as Q
R='/home/user/eva-ai/godot-proto/models/herois/'
bpy.ops.wm.open_mainfile(filepath=os.path.abspath('lobo.blend')); ARMO=bpy.data.objects['Armature']; sc=bpy.context.scene; sc.render.fps=24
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
ARCO=bpy.data.objects['Arco_Lobo']
def poe_arco(w,puxa_dir=None):
    a=(pos('hand_l')-pos('lowerarm_l')).normalized(); m=(pos('middle_01_l')-pos('hand_l')).normalized(); g=pos('hand_l')+m*GRIP
    y0=(UPV+FR*.28).normalized(); y1=UPV; y=y0.lerp(y1,w).normalized(); x=puxa_dir if puxa_dir else FR; x=x.lerp(FR,1-w) if puxa_dir else x; x=(x-y*x.dot(y)).normalized(); z=x.cross(y); M=Mx((x,y,z)).transposed(); 
    # malha do arco no Blender: X frente, Z cima -> colunas (x, -z_, y)
    M=Mx((x,y.cross(x),y)).transposed().to_4x4(); M.translation=g; return M@Mx.Scale(1.15,4)
def braco_arco(sw):   # arco em descanso na mão esquerda, com balanço do corpo
    sh=pos('upperarm_l'); ik('_l',sh+V((.10,-.20+sw*.05,-.40)),V((.5,.8,-.2))); mao('_l',(-.15,-.85,-.45),(-1,.0,.0)); fecha('_l',58)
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
def simples(src,sw=1,arc=True):
    a=A1[src]; f0=a.frame_range[0]
    def fn(f):
        copia(a,f0+f)
        if arc: braco_arco(sw*math.sin(2*math.pi*f/max(1,a.frame_range[1]-f0)))
        else: fecha('_l',50)
        fecha('_r',32)
        return dict(arco=lista(poe_arco(0)),puxa=0,flecha=None)
    return fn
def dur(s): a=A1[s]; return int(a.frame_range[1]-a.frame_range[0])
T=52; SOLTA=35
def tiro(f):
    copia(A1['Idle_Loop'],1+f*60/T*0.999); w=ss(3,16,f)*(1-ss(43,T,f)); peg=ss(0,8,f)*(1-ss(10,17,f)); puxa=ss(18,30,f) if f<SOLTA else 0; seg=ss(9,17,f)*(1-ss(42,T,f)); rec=ss(SOLTA-1,SOLTA+2,f)*(1-ss(42,T,f))
    for b,g in(('spine_01',-16),('spine_02',-18),('spine_03',-20)): eixo(b,(0,0,1),g*w)
    eixo('neck_01',(0,0,1),22*w); eixo('Head',(0,0,1),26*w); eixo('thigh_l',(1,0,0),-9*w); eixo('thigh_r',(1,0,0),9*w); eixo('foot_l',(1,0,0),9*w); eixo('foot_r',(1,0,0),-9*w); eixo('thigh_r',(0,1,0),5*w)
    sh=pos('upperarm_l'); desc=sh+V((.10,-.20,-.40)); mira=V((-.02,sh.y-.50+.02*rec,1.475+.012*rec)); al=desc.lerp(mira,w)
    ik('_l',al,V((.6,.45,-.5))); d=(mira-sh).normalized(); mao('_l',V((-.15,-.85,-.45)).lerp(V((0,-1,.02)),w),(-1,0,0)); fecha('_l',58)
    g=pos('hand_l')+(pos('middle_01_l')-pos('hand_l')).normalized()*GRIP
    corda=g+V((-.02,.13,.0)); anc=V((-.17,-.115,1.49)); alj=V((-.10,.13,1.70)); livre=pos('hand_r'); 
    alvo=corda.lerp(anc,puxa); 
    if f>=SOLTA: alvo=anc.lerp(anc+V((-.10,.16,.0)),rec)
    pulso=alvo+V((-.02,.095,.0))
    r=livre.lerp(alj,peg); r=r.lerp(pulso,seg)
    ik('_r',r,V((-1,.25,.35)).lerp(V((-.8,.6,.15)),seg),max(peg,seg)); mw=max(seg,peg); mao('_r',V((0,.6,.6)).lerp(V((.12,-1,0)),seg),V((1,0,0)),mw); fecha('_r',32+26*mw*(1-rec*.7))
    dedos=pos('hand_r')+(pos('middle_01_r')-pos('hand_r'))*1.05
    pd=None; px=0
    if f<SOLTA and seg>.6: dv=(g-dedos); pd=dv.normalized(); px=max(0,(dv.length/1.15-.113)/.52)*ss(.6,.95,seg)
    M=poe_arco(w,pd); fl=None; ultimo=OUT.setdefault('_u',{})
    if f<SOLTA and f>=8: 
        dr=(g-dedos).normalized() if seg>.6 else V((.1,-.3,-1)).lerp((g-dedos).normalized(),ss(.1,.6,seg)).normalized(); fl=[list(dedos),list(dr)]; ultimo['f']=(dedos.copy(),dr.copy())
    elif SOLTA<=f<SOLTA+6: p,dr=ultimo['f']; fl=[list(p+dr*(f-SOLTA+1)*.75),list(dr)]
    return dict(arco=lista(M),puxa=px if f<SOLTA else (.10*math.cos((f-SOLTA)*2.4)*math.exp(-(f-SOLTA)*.6)),flecha=fl)
grava('Parado',dur('Idle_Loop'),simples('Idle_Loop',.3),True)
grava('Andar',dur('Walk_Loop'),simples('Walk_Loop'),True)
grava('Correr',dur('Jog_Fwd_Loop'),simples('Jog_Fwd_Loop'),True)
grava('Atirar',T,tiro,False)
grava('Dano',dur('Hit_Chest'),simples('Hit_Chest'),False)
grava('Morte',dur('Death01'),simples('Death01',0),False)
OUT.pop('_u'); json.dump(OUT,open('anim.json','w'))
bpy.data.objects.remove(S1)
for o in MESH: o.hide_viewport=False
for a in list(bpy.data.actions):
    if a.name not in OUT: bpy.data.actions.remove(a)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('lobo_anim.blend'))

# ---------- exporta para o jogo
D=os.path.abspath('.')+'/'
bpy.context.scene.frame_set(0)
A_=bpy.data.objects['Arco_Lobo']
def exp(objs,f,anim):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
    bpy.ops.export_scene.gltf(filepath=D+f,export_format='GLB',use_selection=True,export_animations=anim,export_animation_mode='ACTIONS',export_morph=True,export_tangents=True,export_image_format='AUTO',export_yup=True,export_optimize_animation_size=True)
ARMO.animation_data.action=bpy.data.actions['Parado']
exp([ARMO]+[o for o in MESH if o.name!='Arco_Lobo'],'lobo_negro.glb',True); exp([A_],'arco_lobo.glb',False)
