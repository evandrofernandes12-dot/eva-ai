# Capacete de lobo (osso Head) + manto de pelo e peitoral (osso spine_03), pintados com as 3 vistas.
import trimesh,numpy as np,json
from PIL import Image,ImageFilter,ImageDraw
from scipy import ndimage
A=json.load(open('alinha.json'));_,ax,sg,*_r=A['ll']
m=trimesh.load('cab_alinhada.glb').to_geometry()
c=m.triangles_center;x,y,z=c[:,0],c[:,1],c[:,2]
aljava=((x>0.17)&(y>0.72))|((x>0.25)&(y>0.6)&(z<0.05))
fio=x<-0.44
braco=(np.abs(x)>0.30)&(y<0.47)
fundo=y<0.27
cab=(y>0.57)&(np.abs(x)<0.17)&~aljava
resto=~aljava&~fio&~braco&~fundo&~cab
def limpa(sel):
    p=m.submesh([np.where(sel)[0]],append=True)
    cs=p.split(only_watertight=False);big=max(len(q.faces) for q in cs)
    p=trimesh.util.concatenate([q for q in cs if len(q.faces)>big*0.05])
    import pymeshlab as ml
    ms=ml.MeshSet();ms.add_mesh(ml.Mesh(p.vertices,p.faces))
    ms.meshing_repair_non_manifold_edges();ms.meshing_close_holes(maxholesize=250)
    try:
        ms.meshing_repair_non_manifold_vertices();ms.meshing_repair_non_manifold_edges();ms.meshing_re_orient_faces_coherently()
    except Exception as e: print('orient', e)
    q=ms.current_mesh();return trimesh.Trimesh(q.vertex_matrix(),q.face_matrix())
pc=limpa(cab);pm=limpa(resto);nc=len(pc.faces)
tudo=trimesh.util.concatenate([pc,pm]);V=tudo.vertices;F=tudo.faces;FN=tudo.face_normals
imgs={n:Image.open(f'{n}.png').convert('RGB') for n in ['lf','lb','ll']}
def mask(im):
    a=np.asarray(im).astype(int);k=np.abs(a-np.array([54,54,59])).sum(2)>30
    return ndimage.binary_fill_holes(ndimage.binary_opening(k))
vistas=[('lf',V[:,0],np.array([0,0,1.0]),V[:,2]),('lb',-V[:,0],np.array([0,0,-1.0]),-V[:,2]),
        ('ll',sg*V[:,2],np.array([-sg*1.0,0,0]),-sg*V[:,0]),('ll',sg*V[:,2],np.array([sg*1.0,0,0]),sg*V[:,0])]
score=np.full((4,len(F)),-9.0);PX=[];PY=[]
for vi,(n,X,d,prof) in enumerate(vistas):
    _,_,_,s,ox,oy,sx=A[n];W,H=imgs[n].size
    px=W/2+ox+X*s*sx;py=H/2+oy-V[:,1]*s;PX.append(px);PY.append(py)
    M=mask(imgs[n]);zb=np.full((H,W),-1e9);tri=np.stack([px[F],py[F],prof[F]],2)
    for f in range(len(F)):
        t=tri[f];x0,x1=int(max(t[:,0].min(),0)),int(min(t[:,0].max(),W-1));y0,y1=int(max(t[:,1].min(),0)),int(min(t[:,1].max(),H-1))
        if x1<x0 or y1<y0: continue
        sub=zb[y0:y1+1,x0:x1+1];np.maximum(sub,t[:,2].mean(),out=sub)
    cx=px[F].mean(1);cy=py[F].mean(1);cz=prof[F].mean(1)
    ix=np.clip(cx.astype(int),0,W-1);iy=np.clip(cy.astype(int),0,H-1)
    score[vi]=np.where((cz>=zb[iy,ix]-0.02)&M[iy,ix],FN@d,-9.0)
    if vi==3: score[vi]-=0.15
score[2:,np.abs(FN[:,0])<0.55]=-9.0   # vista de lado só para faces bem de lado
cz_=V[F].mean(1)[:,2];score[1,cz_>np.median(V[:,2])]=-9.0   # metade da frente nunca usa a vista de costas
cima=FN[:,1]>0.45   # faces viradas para cima (ombros): só a frente, senão pegam a aljava pintada nas costas
score[1:,cima]=-9.0;score[0,cima]=np.maximum(score[0,cima],0.05)
Cc=V[F].mean(1)
dentro=(np.arange(len(F))>=nc)&(np.abs(Cc[:,0])<0.2)&(Cc[:,1]>0.48)&(FN[:,2]>0.0)&(Cc[:,2]<np.median(V[:,2]))   # parte de dentro da gola, atrás do capacete
score[:,dentro]=-9.0
best=score.argmax(0);ok=score.max(0)>0.0
print('sem vista',(~ok).sum(),len(F))
# atlas em alta: cada vista ampliada 4x (com nitidez) — só a parte de cima do corpo
K=4;TOP=300
sl=[]
for n in ['lf','lb','ll']:
    im=imgs[n].crop((0,0,imgs[n].width,TOP)).resize((imgs[n].width*K,TOP*K),Image.LANCZOS)
    sl.append(im.filter(ImageFilter.UnsharpMask(radius=3,percent=120,threshold=2)))
SW=max(i.width for i in sl);SH=TOP*K
atlas=Image.new('RGB',(SW*4,SH),(30,30,34))
for i,im in enumerate(sl): atlas.paste(im,(i*SW,0))
atlas.paste(sl[0].filter(ImageFilter.GaussianBlur(30)),(3*SW,0))
slot={0:0,1:1,2:2,3:2}
fx=np.zeros((len(F),3));fy=np.zeros((len(F),3))
for f in range(len(F)):
    vi=best[f] if ok[f] else 0;s_=slot[vi] if ok[f] else 3
    fx[f]=PX[vi][F[f]]*K+s_*SW;fy[f]=PY[vi][F[f]]*K
PELO=(175,110)   # pixel de pelo escuro na vista de frente
for f in np.where(cima&(np.arange(len(F))>=nc))[0]:   # topo do manto: cor do pelo (na frente, nessa altura, aparece o peito claro)
    fx[f]=PELO[0]*K+np.array([0,2,4]);fy[f]=PELO[1]*K+np.array([0,3,0])
u=np.clip(fx/(SW*4),0,1);v=1-np.clip(fy/SH,0,1)
a=np.asarray(atlas).astype(float)/255;r,g,b=a[...,0],a[...,1],a[...,2]
em=((r>0.6)&(r>g*1.4)&(r>b*2.0)&(g>0.25)).astype(float);em[:,SW:]=0
emi=Image.fromarray((a*em[...,None]*255).astype(np.uint8))
atlas=atlas.resize((4096,int(SH*4096/(SW*4))),Image.LANCZOS);emi=emi.resize(atlas.size,Image.LANCZOS)
def salvar(sel,nome):
    idx=np.where(sel)[0];Vs=V[F[idx]].reshape(-1,3);uv=np.stack([u[idx].ravel(),v[idx].ravel()],1)
    out=trimesh.Trimesh(Vs,np.arange(len(Vs)).reshape(-1,3),process=False)
    mat=trimesh.visual.material.PBRMaterial(baseColorTexture=atlas,emissiveTexture=emi,emissiveFactor=[1,1,1],metallicFactor=0.05,roughnessFactor=0.9)
    out.visual=trimesh.visual.TextureVisuals(uv=uv,material=mat);out.export(nome)
idx=np.arange(len(F))
salvar(idx<nc,'lobo_capacete.glb');salvar(idx>=nc,'lobo_manto.glb');salvar(idx>=0,'lobo_pecas.glb')
print('ok',nc,len(F)-nc,atlas.size)
