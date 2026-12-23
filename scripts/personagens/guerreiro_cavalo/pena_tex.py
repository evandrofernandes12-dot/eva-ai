# penas de fogo: 4 colunas (0 cobertura escura, 1 média, 2 e 3 longas), raiz em v=1
from PIL import Image; import numpy as np
r=np.random.default_rng(5); W,H=1024,1024; C=np.zeros((H,W,3)); A=np.zeros((H,W))
G=[[(0,(.30,.13,.025)),(.5,(.62,.31,.07)),(.85,(.88,.52,.14)),(1,(.98,.70,.28))],
   [(0,(.42,.43,.47)),(.45,(.66,.67,.71)),(.8,(.86,.87,.90)),(1,(.95,.95,.97))],
   [(0,(.46,.47,.51)),(.35,(.68,.69,.73)),(.65,(.84,.85,.88)),(1,(.97,.97,.99))],
   [(0,(.50,.50,.54)),(.3,(.70,.70,.74)),(.6,(.82,.82,.86)),(1,(.93,.93,.96))]]
Y,X=np.mgrid[0:H,0:256]; t=Y/H; u=(X-128)/118.
for c in range(4):
    pts=G[c]; lar=np.where(t<.12,.35+.65*np.sin(t/.12*np.pi/2),1.0)*np.where(t>.55,np.clip(1-((t-.55)/.45),0,1)**.62,1); curva=.10*np.sin(t*3)*(1 if c%2 else -1)*t; uu=(u-curva)/np.maximum(lar,1e-3)
    # barbas: riscas inclinadas; entalhes nas bordas
    f=t*46+np.abs(uu)*-7; ruido=np.interp((f*3)%200,np.arange(200),r.uniform(0,1,200)); bar=.66+.46*ruido
    ent=np.zeros_like(t)
    for _ in range(5): y0=r.uniform(.35,.9); s=r.choice([-1,1]); d=np.abs((t+.10*(np.abs(uu)-1))-y0); ent=np.maximum(ent,((d<.010*(np.abs(uu)))&(uu*s>.45)).astype(float))
    al=(np.abs(uu)<.97)&(ent<.5)&(t<.995)
    cor=np.stack([np.interp(np.clip(t+.10*np.abs(uu)**2,0,1),[p[0] for p in pts],[p[1][k] for p in pts]) for k in range(3)],-1); cor*=bar[...,None]; 
    haste=np.exp(-(uu*lar/.035)**2)*(1-t)**.4; cor=cor*(1-haste[...,None]*.6)+np.array(pts[-1][1])*haste[...,None]*.6
    bd=np.clip((np.abs(uu)-.80)/.17,0,1)*np.clip(t*2,0,1); cor=cor*(1-.5*bd[...,None])+np.array([1,.74,.34] if c==0 else [.97,.97,1.])*.5*bd[...,None]
    if c==3:   # crina: fios finos, ponta desfiada
        r3=np.random.default_rng(9); al=np.zeros_like(t,bool); cor=np.zeros(t.shape+(3,)); 
        for _ in range(150):
            x0=r3.uniform(-.92,.92); fim_=r3.uniform(.62,.995) if abs(x0)<.75 else r3.uniform(.45,.9); amp=r3.uniform(-.10,.10); fr=r3.uniform(2,5); b_=r3.uniform(.50,1.0); lg=r3.uniform(.03,.07)
            xc=x0*(1-.45*np.clip((t-.5)/.5,0,1)**1.5)+amp*np.sin(t*fr); q=(np.abs(u-xc)<lg*np.clip((fim_-t)/.35,0,1)**.6)&(t<fim_); al|=q; cor[q]=np.array([.93,.93,.96])*b_
    C[:,c*256:c*256+256]=cor; A[:,c*256:c*256+256]=al
from scipy import ndimage as nd
i=nd.distance_transform_edt(A==0,return_distances=False,return_indices=True); C=C[i[0],i[1]]; C=np.clip(C,0,1); g_=np.array([.92,.62,.66,.70]).repeat(256)[None,:,None]; C=C*g_; s=np.where(C<.0031308,C*12.92,1.055*C**(1/2.4)-.055)
Image.fromarray((np.dstack([s,A])*255).astype('uint8'),'RGBA').save('pena.png')
