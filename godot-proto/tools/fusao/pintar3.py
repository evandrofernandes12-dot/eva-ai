# Pinta a malha com as 3 vistas da arte (frente, costas, lado) e separa o arco.
import trimesh,numpy as np,json,pymeshlab as ml
from PIL import Image,ImageFilter
from scipy import ndimage
A=json.load(open('/tmp/gen2/alinha.json'))
m=trimesh.load('/tmp/gen2/lf_120k.glb').to_geometry()
arco=np.load('/tmp/gen2/arco_mask.npy');flecha=np.load('/tmp/gen2/flecha_mask.npy')
def parte(sel,minfr,alvo,fechar):
    p=m.submesh([np.where(sel)[0]],append=True)
    cs=p.split(only_watertight=False);big=max(len(c.faces) for c in cs)
    p=trimesh.util.concatenate([c for c in cs if len(c.faces)>big*minfr])
    ms=ml.MeshSet();ms.add_mesh(ml.Mesh(p.vertices,p.faces))
    ms.meshing_decimation_quadric_edge_collapse(targetfacenum=alvo,preservenormal=True,qualitythr=0.5)
    if fechar: ms.meshing_close_holes(maxholesize=300)
    else:   # arco: superfície lisa e normais coerentes (senão o metal fica pontilhado)
        ms.meshing_repair_non_manifold_edges();ms.meshing_re_orient_faces_coherently()
        ms.apply_coord_laplacian_smoothing(stepsmoothnum=4)
    c=ms.current_mesh();return trimesh.Trimesh(c.vertex_matrix(),c.face_matrix())
corpo=parte(~arco&~flecha,0.02,40000,True)
bow=parte(arco,0.03,8000,False)
nc=len(corpo.faces)
tudo=trimesh.util.concatenate([corpo,bow])
V=tudo.vertices;F=tudo.faces;FN=tudo.face_normals
imgs={n:Image.open(f'/tmp/gen2/{n}.png').convert('RGB') for n in ['lf','lb','ll']}
orig=m
def mascara_arco(n,X):
    _,_,_,s_,ox,oy,sx=A[n];im=imgs[n];W,H=im.size
    sel=np.where(arco|flecha)[0];T=orig.vertices[orig.faces[sel]]
    Xs={'lf':T[...,0],'lb':-T[...,0],'ll':sg*T[...,2]}[n]
    px=W/2+ox+Xs*s_*sx;py=H/2+oy-T[...,1]*s_
    from PIL import ImageDraw
    mk=Image.new('L',(W,H),0);d=ImageDraw.Draw(mk)
    for a_,b_ in zip(px,py): d.polygon(list(zip(a_,b_)),fill=255)
    mk=np.asarray(mk)>0
    # o arco gerado não fica exatamente onde está o da arte: encaixa (desloca/estica) pelos pixels fora do corpo
    selc=np.where(~(arco|flecha))[0];Tc=orig.vertices[orig.faces[selc]].mean(1)
    Xc={'lf':Tc[:,0],'lb':-Tc[:,0],'ll':sg*Tc[:,2]}[n]
    cx=np.clip((W/2+ox+Xc*s_*sx).astype(int),0,W-1);cy=np.clip((H/2+oy-Tc[:,1]*s_).astype(int),0,H-1)
    corpo_s=np.zeros((H,W),bool);corpo_s[cy,cx]=True;corpo_s=ndimage.binary_closing(ndimage.binary_dilation(corpo_s,iterations=3),iterations=3)
    alvo=mask(im)&~corpo_s
    yy,xx=np.nonzero(mk);cxm,cym=xx.mean(),yy.mean();best=(-1,)
    for k in [0.95,1.0,1.05,1.1,1.15]:
      for ky in [0.9,1.0,1.1]:
        for dx in range(-30,31,3):
          for dy in range(-36,31,3):
            nx=((xx-cxm)*k+cxm+dx).astype(int);ny=((yy-cym)*ky+cym+dy).astype(int)
            ok_=(nx>=0)&(nx<W)&(ny>=0)&(ny<H)
            sc=alvo[ny[ok_],nx[ok_]].sum()-0.3*(~alvo[ny[ok_],nx[ok_]]&~corpo_s[ny[ok_],nx[ok_]]).sum()
            if sc>best[0]: best=(sc,k,ky,dx,dy)
    _,k,ky,dx,dy=best;print(n,'arco encaixe',best)
    nm=np.zeros_like(mk);nx=((xx-cxm)*k+cxm+dx).astype(int);ny=((yy-cym)*ky+cym+dy).astype(int);ok_=(nx>=0)&(nx<W)&(ny>=0)&(ny<H)
    nm[ny[ok_],nx[ok_]]=True;nm=ndimage.binary_closing(nm,iterations=2)
    return ndimage.binary_dilation(nm,iterations=6)
def sem_arco(n):
    a=np.asarray(imgs[n]).astype(float);mk=mascara_arco(n,None)
    fig=mask(imgs[n])
    idx=ndimage.distance_transform_edt(mk|~fig,return_distances=False,return_indices=True)
    b=a[idx[0],idx[1]]
    bb=np.stack([ndimage.gaussian_filter(b[...,c],3) for c in range(3)],2)
    out=np.where((mk&fig)[...,None],bb,a)
    return Image.fromarray(out.astype(np.uint8))
def mask(im):
    a=np.asarray(im).astype(int);k=np.abs(a-np.array([54,54,59])).sum(2)>30
    return ndimage.binary_fill_holes(ndimage.binary_opening(k))
# vistas: (imagem, eixo X da tela, direção da câmera para o modelo -> normal que encara)
_,ax,sg,*_r=A['ll']
vistas=[]
def proj(n,X):
    _,_,_,s,ox,oy,sx=A[n];im=imgs[n];W,H=im.size
    return W/2+ox+X*s*sx, H/2+oy-V[:,1]*s
vistas.append(('lf',V[:,0],np.array([0,0,1.0]),V[:,2]))
vistas.append(('lb',-V[:,0],np.array([0,0,-1.0]),-V[:,2]))
Xl=sg*V[:,2]
vistas.append(('ll',Xl,np.array([-sg*1.0,0,0]) if True else None,-sg*V[:,0]))   # câmera de um lado
vistas.append(('ll',Xl,np.array([sg*1.0,0,0]),sg*V[:,0]))                         # outro lado: espelho
# lado certo: sg=+1 (frente à direita na tela) = câmera no -X
score=np.full((len(vistas),len(F)),-9.0);PX=[];PY=[]
for vi,(n,X,d,prof) in enumerate(vistas):
    px,py=proj(n,X);PX.append(px);PY.append(py)
    W,H=imgs[n].size;M=mask(imgs[n])
    zb=np.full((H,W),-1e9)
    tri=np.stack([px[F],py[F],prof[F]],2)   # (nf,3,3)
    for f in range(len(F)):
        t=tri[f];x0,x1=int(max(t[:,0].min(),0)),int(min(t[:,0].max(),W-1));y0,y1=int(max(t[:,1].min(),0)),int(min(t[:,1].max(),H-1))
        if x1<x0 or y1<y0: continue
        zm=t[:,2].mean()
        sub=zb[y0:y1+1,x0:x1+1];np.maximum(sub,zm,out=sub)
    cx=px[F].mean(1);cy=py[F].mean(1);cz=prof[F].mean(1)
    ix=np.clip(cx.astype(int),0,W-1);iy=np.clip(cy.astype(int),0,H-1)
    vis=(cz>=zb[iy,ix]-0.03)&M[iy,ix]
    sc=FN@d
    score[vi]=np.where(vis,sc,-9.0)
    if n=='ll' and vi==3: score[vi]-=0.15   # o lado espelhado só se não houver melhor
best=score.argmax(0);ok=score.max(0)>0.05
print('sem vista',(~ok).sum(),'de',len(F),[int((best==i).sum()) for i in range(4)])
# atlas: 4 faixas (frente, costas, lado, frente borrada como reserva)
SW,SH=512,640
atlas=Image.new('RGB',(SW*7,SH),(30,30,34))
limpas={n:sem_arco(n) for n in ['lf','lb','ll']}
for i,n in enumerate(['lf','lb','ll']): atlas.paste(imgs[n],(i*SW,0)); atlas.paste(limpas[n],((i+4)*SW,0))
atlas.paste(limpas['lf'].filter(ImageFilter.GaussianBlur(14)),(3*SW,0))
fx=np.zeros((len(F),3));fy=np.zeros((len(F),3))
slot={0:0,1:1,2:2,3:2}
for f in range(len(F)):
    vi=best[f] if ok[f] else 0
    s=slot[vi] if ok[f] else 3
    if f<nc and s<3: s+=4   # corpo usa as vistas sem o arco
    fx[f]=PX[vi][F[f]]+s*SW;fy[f]=PY[vi][F[f]]
u=np.clip(fx/(SW*7),0,1);v=1-np.clip(fy/SH,0,1)
a=np.asarray(atlas).astype(float)/255;r,g,b=a[...,0],a[...,1],a[...,2]
em=((r>0.6)&(r>g*1.4)&(r>b*2.0)&(g>0.25)).astype(float)
em[:, SW:]=0   # só os olhos da frente brilham
emi=Image.fromarray((a*em[...,None]*255).astype(np.uint8))
def salvar(sel,nome):
    idx=np.where(sel)[0];Vs=V[F[idx]].reshape(-1,3);uv=np.stack([u[idx].ravel(),v[idx].ravel()],1)
    out=trimesh.Trimesh(Vs,np.arange(len(Vs)).reshape(-1,3),process=False)
    mat=trimesh.visual.material.PBRMaterial(baseColorTexture=atlas,emissiveTexture=emi,emissiveFactor=[1,1,1],metallicFactor=0.3,roughnessFactor=0.6)
    out.visual=trimesh.visual.TextureVisuals(uv=uv,material=mat)
    out.export(f'/tmp/gen2/{nome}.glb');return out
salvar(np.arange(len(F))<nc,'lobo_corpo');salvar(np.arange(len(F))>=nc,'lobo_arco')
salvar(np.ones(len(F),bool),'lobo_tudo')
atlas.save('/tmp/gen2/atlas.png');print('ok',nc,len(F)-nc)
