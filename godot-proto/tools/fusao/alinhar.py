import trimesh,numpy as np,json
from PIL import Image
from scipy import ndimage
m=trimesh.load('/tmp/gen2/lf_120k.glb').to_geometry()
P=m.vertices[np.random.default_rng(0).choice(len(m.vertices),40000)]
def mask(n):
    a=np.asarray(Image.open(f'/tmp/gen2/{n}.png').convert('RGB')).astype(int)
    k=np.abs(a-np.array([54,54,59])).sum(2)>30
    k=ndimage.binary_opening(k,iterations=1);k=ndimage.binary_fill_holes(k)
    return k
def sil(X,Y,s,ox,oy,sx,W,H):
    px=(W/2+ox+X*s*sx).astype(int);py=(H/2+oy-Y*s).astype(int)
    im=np.zeros((H,W),bool);ok=(px>=0)&(px<W)&(py>=0)&(py<H)
    im[py[ok],px[ok]]=True
    return ndimage.binary_closing(ndimage.binary_dilation(im,iterations=2),iterations=2)
res={}
for n,eixos in {'lf':[('x',1)],'lb':[('x',-1)],'ll':[('z',1),('z',-1)]}.items():
    M=mask(n);H,W=M.shape;best=(0,)
    for ax,sg in eixos:
        X=sg*P[:,0 if ax=='x' else 2];Y=P[:,1]
        for s in np.arange(250,340,6):
          for sx in [0.9,0.95,1.0,1.05]:
            for ox in range(-40,41,8):
              for oy in range(-40,41,8):
                S=sil(X,Y,s,ox,oy,sx,W,H)
                iou=(S&M).sum()/max((S|M).sum(),1)
                if iou>best[0]: best=(iou,ax,sg,s,ox,oy,sx)
    print(n,best);res[n]=[float(best[0]),best[1],int(best[2]),float(best[3]),int(best[4]),int(best[5]),float(best[6])]
json.dump(res,open('/tmp/gen2/alinha.json','w'))
