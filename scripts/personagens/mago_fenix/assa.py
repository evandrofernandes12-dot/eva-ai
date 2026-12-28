from mat import *
from PIL import Image
import sys
RES=2048
col=bpy.context.scene.collection
def limpa(o,dist):
    b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b,verts=b.verts,dist=dist); b.to_mesh(o.data); b.free()
def reduz(o,r):
    md=o.modifiers.new('d','DECIMATE'); md.ratio=r
    while o.modifiers.find('d')>0: bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_move_up(modifier='d')
    bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier='d')
D={n:o for n,o,l in PECAS}
import tiara; tiara.compensa([o for n,o,l in PECAS if n in TIARA or (n.endswith('_r') and n[:-2] in TIARA)])   # os espelhos também
for o in ROSTO: o.hide_render=True
limpa(D['botas'],.006); reduz(D['luva'],.62); reduz(D['botas'],.6); reduz(D['tunica'],.6)
for m in M.values():
    b=[n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'][0]
    if not b.inputs['Emission Color'].is_linked: b.inputs['Emission Color'].default_value=(0,0,0,1)
ARC=CJ
def une(objs,nome):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
    if len(objs)>1: bpy.ops.object.join()
    objs[0].name=nome; return objs[0]
FORA={'penas_elmo'}; BASE=[(n,o,l) for n,o,l in PECAS if n not in FORA and l!='R']
ESCU={'rosto':.3,'tunica':.5,'calca':.45,'botas':.55,'luva':.9,'pescoco':.3,'costas':.5,'peitoral':1.35,'broche':1.6,'casaco':.62,'cinto':1.0,'tabardo':1.1,'cupula1':1.4,'cupula-1':1.4,'bochecha':.6,'boch0':1.6,'boch1':1.6,'boch2':1.5,'sobrancelha':1.8,'bico':1.8,'testa':1.5,'palato':.3,'olho':1.5,'joia':1.4}
for n in TIARA: ESCU[n]=2.4 if n in('arco_t','reb_t') or n.startswith(('lam_t','asa_t')) else .3 if n in('palato','narina') else 1.5
def caixa_uv(me):
    # projeta por eixo dominante (suavizado pelos vizinhos), em metros; ilhas = faces vizinhas no mesmo eixo
    F=[tuple(p.vertices) for p in me.polygons]; Nf=np.array([p.normal for p in me.polygons]); P=np.array([x.co for x in me.vertices]); av={}
    key={}; 
    for i,p in enumerate(P): key.setdefault(tuple(np.round(p,4)),len(key))
    vk=[key[tuple(np.round(p,4))] for p in P]
    for i,f in enumerate(F):
        for q in f: av.setdefault(vk[q],[]).append(i)
    S=Nf.copy()
    for _ in range(4):
        T=S.copy()
        for i,f in enumerate(F):
            for q in f:
                for j in av[vk[q]]: T[i]+=S[j]*.3
        S=T/(np.linalg.norm(T,axis=1,keepdims=True)+1e-9)
    ax=np.abs(S).argmax(1)*2+(np.take_along_axis(S,np.abs(S).argmax(1)[:,None],1)[:,0]>0)
    co=np.zeros((len(me.loops),2))
    for i,p in enumerate(me.polygons):
        k=ax[i]//2; e=[(1,2),(0,2),(0,1)][k]; sg=1 if (ax[i]%2)^(k==1) else -1
        for li,q in zip(p.loop_indices,p.vertices): co[li]=(P[q][e[0]]*sg+ax[i]*3.0,P[q][e[1]])   # ilhas de eixos diferentes ficam longe
    return co
def atlas(o,n):
    me=o.data; a=me.uv_layers.new(name='ATLAS'); me.uv_layers.active=a
    if n in('tunica','calca','botas','luva','pescoco'):
        co=caixa_uv(me)
        if n not in('cabeca','dentes'): # UV métrica para os materiais
            me.uv_layers['UV'].data.foreach_set('uv',co.ravel())
    else: co=np.zeros(len(me.loops)*2); me.uv_layers['UV'].data.foreach_get('uv',co); co=co.reshape(-1,2)
    me.uv_layers['ATLAS'].data.foreach_set('uv',(co*ESCU.get(n,1.0)).ravel())
for n,o,l in BASE: atlas(o,n)
for o in ARC: atlas(o,'arco')
def junta_grupo(nome,L):
    for o in L:
        o['g']=nome
    return une(L,nome)
C=junta_grupo('centro',[o for n,o,l in BASE if l=='C']); E=junta_grupo('esq',[o for n,o,l in BASE if l=='L']); A=junta_grupo('arco',ARC)
bpy.ops.object.select_all(action='DESELECT')
for o in(C,E,A): o.select_set(True); o.data.uv_layers.active=o.data.uv_layers['ATLAS']
bpy.context.view_layer.objects.active=C; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True,margin_method='FRACTION',margin=.0022,shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT')
ARMO.data.pose_position='REST'
sc=cena(64,64,8); sc.cycles.use_denoising=False; sc.render.bake.margin=6; sc.render.bake.use_clear=False
for o in(ASA,tub,FXO): o.hide_render=True
for n,o,l in PECAS:
    if n in FORA or l=='R':
        try: o.hide_render=True
        except ReferenceError: pass
imgs={}
def assa(nome,tipo,cor):
    im=bpy.data.images.new(nome,RES,RES,float_buffer=False); im.colorspace_settings.name='sRGB' if cor else 'Non-Color'; imgs[nome]=im
    ms={s.material for o in(C,E,A) for s in o.material_slots if s.material}
    vol=[]
    for m in ms:
        nt=m.node_tree; t=nt.nodes.new('ShaderNodeTexImage'); t.image=im; nt.nodes.active=t; vol.append((nt,t))
        if tipo!='NORMAL':
            b=[x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'][0]; out=[x for x in nt.nodes if x.type=='OUTPUT_MATERIAL'][0]; em=nt.nodes.new('ShaderNodeEmission'); i=b.inputs[tipo]
            if i.is_linked: nt.links.new(i.links[0].from_socket,em.inputs[0])
            else: v_=i.default_value; em.inputs[0].default_value=tuple(v_) if hasattr(v_,'__len__') else (v_,v_,v_,1)
            nt.links.new(em.outputs[0],out.inputs[0]); vol.append((nt,em,b,out))
    for o in(C,E,A):
        for q in(C,E,A): q.hide_render=(q is A)!=(o is A)
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
        t0=time.time(); bpy.ops.object.bake(type='NORMAL' if tipo=='NORMAL' else 'EMIT',margin=6,use_clear=False); print('assa',nome,o.name,round(time.time()-t0,1),flush=True)
    for x in vol:
        if len(x)==4: x[0].links.new(x[2].outputs[0],x[3].inputs[0])
        x[0].nodes.remove(x[1])
    im.filepath_raw=os.path.abspath(nome+'.png'); im.file_format='PNG'; im.save()
assa('t_cor','Base Color',True); assa('t_rug','Roughness',False); assa('t_met','Metallic',False); assa('t_nor','NORMAL',False)
assa('t_emi','Emission Color',True); r=np.array(Image.open('t_rug.png').convert('L'));m=np.array(Image.open('t_met.png').convert('L')); Image.fromarray(np.dstack([np.full_like(r,255),r,m])).save('t_orm.png')
for q_ in('t_cor','t_orm','t_nor','t_emi'): Image.open(q_+'.png').convert('RGB').save(q_+'.jpg',quality=91,subsampling=0)
# ---------- materiais finais
def mfin(nome,cor,orm=None,nor=None,alfa=False,emi=None,fe=1.):
    x=bpy.data.materials.new(nome); x.use_nodes=True; nt=x.node_tree; b=nt.nodes['Principled BSDF']; L=nt.links
    def T(f,ns): t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.abspath(f)); t.image.colorspace_settings.name='Non-Color' if ns else 'sRGB'; return t
    t=T(cor,False); L.new(t.outputs[0],b.inputs['Base Color'])
    if alfa: g=nt.nodes.new('ShaderNodeMath'); g.operation='GREATER_THAN'; g.inputs[1].default_value=.5; L.new(t.outputs[1],g.inputs[0]); L.new(g.outputs[0],b.inputs['Alpha']); b.inputs['Roughness'].default_value=.72; b.inputs['Specular IOR Level'].default_value=.25; x.use_backface_culling=False
    else: x.use_backface_culling=False
    if orm: s=nt.nodes.new('ShaderNodeSeparateColor'); L.new(T(orm,True).outputs[0],s.inputs[0]); L.new(s.outputs[1],b.inputs['Roughness']); L.new(s.outputs[2],b.inputs['Metallic'])
    if nor: n_=nt.nodes.new('ShaderNodeNormalMap'); L.new(T(nor,True).outputs[0],n_.inputs[1]); L.new(n_.outputs[0],b.inputs['Normal'])
    if emi: L.new(T(emi,False).outputs[0] if emi!=cor else t.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=fe
    return x
MF=mfin('fenix_armadura','t_cor.jpg','t_orm.jpg','t_nor.jpg',emi='t_emi.jpg'); MP=mfin('fenix_penas','pena.png',alfa=True,emi='pena.png',fe=.6)
PE_=[o for n,o,l in PECAS if n.startswith('penas_elmo')]
for n,o,l in list(PECAS):
    if l=='R' and o not in PE_: bpy.data.objects.remove(o)
Dr=E.copy(); Dr.data=E.data.copy(); col.objects.link(Dr)
for x in Dr.data.vertices: x.co.x*=-1
Dr.data.flip_normals()
for g in Dr.vertex_groups: g.name='#'+troca(g.name)
for g in Dr.vertex_groups: g.name=g.name[1:]
for o in(C,E,Dr,A):
    o.hide_render=False; me=o.data; me.uv_layers.active=me.uv_layers['ATLAS']; me.uv_layers.remove(me.uv_layers['UV']); me.uv_layers[0].name='UV'; me.materials.clear(); me.materials.append(MF); me.polygons.foreach_set('material_index',[0]*len(me.polygons))
for o in PE_+[ASA,tub,FXO]: o.hide_render=False; o.data.materials.clear(); o.data.materials.append(MP)
CORPO=une([C,E,Dr],'Mago_Corpo'); PLU=une(PE_,'Mago_Penas'); ASA=une([ASA,tub],'Asa_l'); A=une([A,FXO],'Cajado_Fenix')
for o in(ASA,A):
    for md in list(o.modifiers): o.modifiers.remove(md)
AR_=ASA.copy(); AR_.data=ASA.data.copy(); AR_.name='Asa_r'; col.objects.link(AR_); AR_.location.x*=-1
for x in AR_.data.vertices: x.co.x*=-1
AR_.data.flip_normals()
for o in(ASA,AR_):   # bater: a asa dobra para a frente, mais na ponta
    sg=1 if o is ASA else -1; o.shape_key_add(name='Basis'); k=o.shape_key_add(name='bater')
    for i,x in enumerate(o.data.vertices):
        c=x.co; d=min(1.2,abs(c.x)/.8); a=-sg*.55*d**1.25; k.data[i].co=V((c.x*math.cos(a)-c.y*math.sin(a),c.x*math.sin(a)+c.y*math.cos(a),c.z+.05*d*d))
ARMO.data.pose_position='POSE'
FIC=(ARMO,CORPO,PLU,ASA,AR_,A,*ROSTO)
for o in list(bpy.data.objects):
    if o not in FIC: bpy.data.objects.remove(o)
for o in FIC[1:]: print(o.name,sum(len(p.vertices)-2 for p in o.data.polygons),'tri',[m.name for m in o.data.materials])
bpy.ops.outliner.orphans_purge(do_recursive=True); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('fenix.blend'))
