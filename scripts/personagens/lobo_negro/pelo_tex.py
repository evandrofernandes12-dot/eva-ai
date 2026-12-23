# textura das mechas: 4 colunas, alfa, raiz em cima (v=1) e ponta em baixo
from PIL import Image; import numpy as np
r=np.random.default_rng(3); W,H=1024,1024; C=np.zeros((H,W,3)); A=np.zeros((H,W)); 
for c in range(4):
    x0=c*256+128
    for k in range(170):
        u=r.normal(0,.34); u=np.clip(u,-.8,.8); L=H*(.98-abs(u)*.45)*r.uniform(.55,1); b=r.uniform(.45,1.25)*(0.8+.13*c); y=np.arange(int(L)); t=y/L
        x=x0+u*118*(1-.55*t**1.5)+r.normal(0,9)*t*t+7*np.sin(t*4+r.uniform(0,6))*t; w=r.uniform(3.2,5.5)*(1-t**2.2)+.5
        col=np.array([.017,.0185,.025])*b*(0.35+1.5*t[:,None]**.9)
        for d in range(-6,7):
            m=np.abs(d)<=w; yy=y[m]; xx=np.clip((x[m]+d).astype(int),c*256+2,c*256+253); C[yy,xx]=col[m]*(1.12-.35*np.abs(d)/w[m])[:,None]; A[yy,xx]=1
# dilata cor no fundo
from scipy import ndimage as nd
i=nd.distance_transform_edt(A==0,return_distances=False,return_indices=True); C=C[i[0],i[1]]
C=np.clip(C,0,1); s=np.where(C<.0031308,C*12.92,1.055*C**(1/2.4)-.055)
Image.fromarray((np.dstack([s,A])*255).astype('uint8'),'RGBA').save('pelo.png')
