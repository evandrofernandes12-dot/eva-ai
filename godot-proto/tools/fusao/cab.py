import trimesh,numpy as np,json,sys
from PIL import Image,ImageDraw
m=trimesh.load('cab_60k.glb').to_geometry()
lf=trimesh.load('lf_120k.glb').to_geometry()
v=m.vertices
sc=0.461/1.0*(1.0)  # escala pela altura
ys=(0.9967-0.2533)/(v[:,1].max()-v[:,1].min())
x0,x1=np.percentile(v[:,0],[0.5,99.5])
V=v*ys
V[:,1]+=0.9967-V[:,1].max()
V[:,0]+=((-0.395+0.4313)/2)-(V[:,0].max()+V[:,0].min())/2
# z: casa com o lf na faixa da cabeça
L=lf.vertices;sel=(L[:,1]>0.55)&(np.abs(L[:,0])<0.15);zc=(L[sel,2].max()+L[sel,2].min())/2
s2=(V[:,1]>0.55)&(np.abs(V[:,0])<0.15);V[:,2]+=zc-(V[s2,2].max()+V[s2,2].min())/2
m.vertices=V;m.export('cab_alinhada.glb')
c=m.triangles_center;x,y,z=c[:,0],c[:,1],c[:,2]
P=json.loads(sys.argv[1]) if len(sys.argv)>1 else {}
cab=(y>P.get('pesc',0.58))&(np.abs(x)<P.get('lc',0.16))&(z>P.get('zc',-0.12))
aljava=(x>P.get('ax',0.17))&(z<P.get('az',-0.02))&(y>0.45)
peito=(z>P.get('pz',0.1))&(y<P.get('py',0.52))&(np.abs(x)<P.get('px',0.26))
braco=(np.abs(x)>P.get('bx',0.33))&(y<P.get('by',0.42))
fio=(x<-0.42)
manto=~cab&~aljava&~peito&~braco&~fio&(y>P.get('my',0.28))
np.save('cab_cab.npy',cab&~aljava);np.save('cab_manto.npy',manto)
W=600;s=600
img=Image.new('RGB',(W*2,W),(255,255,255));d=ImageDraw.Draw(img)
for k in range(len(c)):
  col=(220,0,0) if cab[k]&~aljava[k] else ((0,150,0) if manto[k] else (190,190,220))
  d.point((W/2+x[k]*s,W/2-(y[k]-0.62)*s),fill=col);d.point((W+W/2+z[k]*s,W/2-(y[k]-0.62)*s),fill=col)
img.save('cab_seg.png');print((cab&~aljava).sum(),manto.sum())
