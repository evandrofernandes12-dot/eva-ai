import trimesh,numpy as np,sys
from PIL import Image,ImageDraw
m=trimesh.load('/tmp/gen2/lf_120k.glb').to_geometry()
c=m.triangles_center;x,y,z=c[:,0],c[:,1],c[:,2]
zf=float(sys.argv[1]) if len(sys.argv)>1 else 0.2
arco=(((x<-0.38)&(y>-0.05)&(y<0.45)) | ((x<-0.3)&(y>-0.35)&(y<=-0.05)) | ((x>0.3)&(y>-0.36)&(y<-0.08))) & (z>-0.15) | ((z>zf)&(y>-0.36)&(y<-0.06)&(x>-0.3)&(x<0.3))
flecha=(z>0.2)&(y>-0.7)&(y<=-0.36)&(np.abs(x)<0.3)
np.save('/tmp/gen2/flecha_mask.npy',flecha)
np.save('/tmp/gen2/arco_mask.npy',arco)
W=800;s=380
for nome,(i,sg) in {'af':(0,1),'al':(2,1)}.items():
  img=Image.new('RGB',(W,W),(255,255,255));d=ImageDraw.Draw(img)
  for k in range(0,len(c),2):
    d.point((W/2+c[k,i]*s,W/2-c[k,1]*s),fill=(220,0,0) if arco[k] else ((0,170,0) if flecha[k] else (150,150,200)))
  img.save(f'/tmp/gen2/{nome}.png')
print(arco.sum())
