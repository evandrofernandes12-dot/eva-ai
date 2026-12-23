# penas de fogo: 4 colunas (0 cobertura escura, 1 média, 2 e 3 longas), raiz em v=1
from PIL import Image; import numpy as np
r=np.random.default_rng(5); W,H=1024,1024; C=np.zeros((H,W,3)); A=np.zeros((H,W))
G=[[(0,(.16,.012,.004)),(.5,(.50,.045,.008)),(.85,(.95,.20,.02)),(1,(1,.42,.05))],
   [(0,(.34,.028,.006)),(.45,(.85,.13,.012)),(.8,(1,.36,.03)),(1,(1,.62,.10))],
   [(0,(.55,.05,.008)),(.35,(.98,.20,.015)),(.65,(1,.46,.035)),(1,(1,.80,.18))],
   [(0,(.60,.06,.008)),(.3,(1,.26,.018)),(.6,(1,.55,.05)),(1,(1,.86,.25))]]
Y,X=np.mgrid[0:H,0:256]; t=Y/H; u=(X-128)/118.
for c in range(4):
    pts=G[c]; lar=np.where(t<.12,.35+.65*np.sin(t/.12*np.pi/2),1.0)*np.where(t>.55,np.clip(1-((t-.55)/.45),0,1)**.62,1); curva=.10*np.sin(t*3)*(1 if c%2 else -1)*t; uu=(u-curva)/np.maximum(lar,1e-3)
    # barbas: riscas inclinadas; entalhes nas bordas
    f=t*46+np.abs(uu)*-7; ruido=np.interp((f*3)%200,np.arange(200),r.uniform(0,1,200)); bar=.78+.34*ruido
    ent=np.zeros_like(t)
    for _ in range(5): y0=r.uniform(.35,.9); s=r.choice([-1,1]); d=np.abs((t+.10*(np.abs(uu)-1))-y0); ent=np.maximum(ent,((d<.010*(np.abs(uu)))&(uu*s>.45)).astype(float))
    al=(np.abs(uu)<.97)&(ent<.5)&(t<.995)
    cor=np.stack([np.interp(np.clip(t+.10*np.abs(uu)**2,0,1),[p[0] for p in pts],[p[1][k] for p in pts]) for k in range(3)],-1); cor*=bar[...,None]; 
    haste=np.exp(-(uu*lar/.035)**2)*(1-t)**.4; cor=cor*(1-haste[...,None]*.6)+np.array(pts[-1][1])*haste[...,None]*.6
    bd=np.clip((np.abs(uu)-.80)/.17,0,1)*np.clip(t*2,0,1); cor=cor*(1-.5*bd[...,None])+np.array([1,.62,.12])*.5*bd[...,None]
    C[:,c*256:c*256+256]=cor; A[:,c*256:c*256+256]=al
from scipy import ndimage as nd
i=nd.distance_transform_edt(A==0,return_distances=False,return_indices=True); C=C[i[0],i[1]]; C=np.clip(C,0,1); s=np.where(C<.0031308,C*12.92,1.055*C**(1/2.4)-.055)
Image.fromarray((np.dstack([s,A])*255).astype('uint8'),'RGBA').save('pena.png')
