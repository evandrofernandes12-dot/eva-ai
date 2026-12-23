# textura das mechas: 4 colunas, alfa, raiz em cima (v=1) e ponta em baixo
from PIL import Image; import numpy as np
r=np.random.default_rng(3); W,H=1024,1024; C=np.zeros((H,W,3)); A=np.zeros((H,W)); 
for c in range(4):
    x0=c*256+128
    for k in range(120):
        u=r.normal(0,.42); u=np.clip(u,-.92,.92); L=H*(.98-abs(u)*.45)*r.uniform(.55,1); b=r.uniform(.45,1.25)*(0.8+.13*c); y=np.arange(int(L)); t=y/L
        x=x0+u*118*(.40+.60*np.minimum(1,t/.35))*(1-.55*t**1.5)+r.normal(0,9)*t*t+7*np.sin(t*4+r.uniform(0,6))*t; w=r.uniform(3.2,5.5)*(1-t**2.2)+.5
        col=np.array([.50,.53,.60])*(.38+.62*b)*(0.50+.80*t[:,None]**.7)
        for d in range(-6,7):
            m=np.abs(d)<=w; yy=y[m]; xx=np.clip((x[m]+d).astype(int),c*256+2,c*256+253); C[yy,xx]=col[m]*(1.12-.35*np.abs(d)/w[m])[:,None]; A[yy,xx]=1
# dilata cor no fundo
from scipy import ndimage as nd
i=nd.distance_transform_edt(A==0,return_distances=False,return_indices=True); C=C[i[0],i[1]]
C=np.clip(C,0,1); s=np.where(C<.0031308,C*12.92,1.055*C**(1/2.4)-.055)
Image.fromarray((np.dstack([s,A])*255).astype('uint8'),'RGBA').save('pelo.png')

# textura da cabeça sem as manchas do pet
g=np.array(Image.open('/home/user/eva-ai/godot-proto/models/pets/urso_Image_2.png').convert('L')).astype(float)/255
val=nd.binary_erosion(g>.35,iterations=2); i=nd.distance_transform_edt(~val,return_distances=False,return_indices=True); g=np.where(g>.35,g,g[i[0],i[1]])
sm=np.array(Image.fromarray((g*255).astype('uint8')).resize((256,256))); md=np.array(Image.fromarray(nd.median_filter(sm,21)).resize((1024,1024),Image.BICUBIC)).astype(float)/255
man=nd.gaussian_filter(g,2)<md-.035; man=nd.gaussian_filter(nd.binary_dilation(man,iterations=6).astype(float),4).clip(0,1); hf=g-nd.gaussian_filter(g,6); hf=np.where(np.abs(hf)>.12,0,hf); h2=np.roll(hf,(170,240),(0,1))
g=(md+hf)*(1-man)+(md+h2)*man; g=np.clip((g-md)*2.6+.5+(md-.85)*.6,0,1); Image.fromarray((g*255).astype('uint8')).save('urso_pele.png')
