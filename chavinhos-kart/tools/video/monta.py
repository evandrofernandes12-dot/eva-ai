# monta.py v|q ini fim saida [passo]: compõe os quadros [ini,fim) do vídeo
import sys,glob,subprocess
from functools import lru_cache
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageEnhance
from roteiro import *
fmt,a,b,out=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]
W,H=(1080,1920) if fmt=="v" else (1080,1080);Y0=0 if fmt=="v" else 400
PODERES={p[0] for p in PODER};FPS=30;D="filme/A_"
f=lambda s:ImageFont.truetype("fonte/lilita.ttf",s)
DARK=(22,10,48)
@lru_cache(None)
def letra(t,s,cor,borda=8,maxw=960):
    while f(s).getlength(t)>maxw: s-=2
    F=f(s);w=int(F.getlength(t));p=borda+18
    im=Image.new("RGBA",(w+2*p,int(s*1.25)+2*p),(0,0,0,0))
    sh=Image.new("RGBA",im.size,(0,0,0,0));ImageDraw.Draw(sh).text((p,p+5),t,font=F,fill=(0,0,0,170),stroke_width=borda,stroke_fill=(0,0,0,170))
    im=Image.alpha_composite(im,sh.filter(ImageFilter.GaussianBlur(6)))
    ImageDraw.Draw(im).text((p,p),t,font=F,fill=cor+(255,),stroke_width=borda,stroke_fill=DARK+(255,))
    return im
@lru_cache(None)
def pilula(t,s,fundo,cor):
    F=f(s);w=int(F.getlength(t))+int(s*1.5);h=int(s*1.75)
    im=Image.new("RGBA",(w*2,h*2),(0,0,0,0));ImageDraw.Draw(im).rounded_rectangle((0,0,w*2-1,h*2-1),h,fill=fundo)
    im=im.resize((w,h),Image.LANCZOS);ImageDraw.Draw(im).text((w/2,h/2),t,font=F,fill=cor,anchor="mm");return im
LOGO=Image.open("/home/user/eva-ai/chavinhos-kart/assets/logo/logo.png").convert("RGBA")
@lru_cache(None)
def logo(w): return LOGO.resize((w,LOGO.height*w//LOGO.width),Image.LANCZOS)
ease=lambda x:1-(1-max(0,min(1,x)))**4
def cola(im,s,cx,cy,t,dur=.26,de=.92,sai=None,dy=0):
    """entra crescendo de leve e aparecendo; sai é o tempo que falta para sumir"""
    if t<0: return
    k=ease(t/dur);al=min(1,t/dur*1.6)
    if sai is not None: al*=max(0,min(1,sai/.12))
    z=de+(1-de)*k
    if z<.999 or z>1.001: s=s.resize((max(1,int(s.width*z)),max(1,int(s.height*z))),Image.BICUBIC)
    if al<.999:
        s=s.copy();s.putalpha(s.getchannel("A").point(lambda v:int(v*al)))
    im.paste(s,(int(cx-s.width/2),int(cy-s.height/2+dy*(1-k))),s)
@lru_cache(4)
def lista(n): return sorted(glob.glob(D+n+"/*.jpg"))
def cena(n,t,zoom=1.0):
    L=lista(n);im=Image.open(L[min(len(L)-1,max(0,int(t*FPS+.5)))]).convert("RGB")
    c=960 if fmt=="v" else Y0+540;w,h=W/zoom,H/zoom
    if zoom==1 and fmt=="v": return im
    return im.resize((W,H),Image.BICUBIC,box=(540-w/2,c-h/2,540+w/2,c+h/2))
def clarao(im,v,cor=(255,255,255)): return Image.blend(im,Image.new("RGB",im.size,cor),max(0,min(1,v))) if v>0 else im
def quadro(i):
    t=i/FPS;base=1485 if fmt=="v" else 935;topo=300 if fmt=="v" else 92
    if t<T_LOGO:
        im=cena("portal",t);im=clarao(im,(t-T_LOGO+.35)/.3);pass
        cola(im,letra("A Fenda do Tempo se abriu!",76,(255,255,255)),540,base,t-.5,sai=T_LOGO-.3-t)
    elif t<T_PODER:
        u=t-T_LOGO;im=ImageEnhance.Brightness(cena("fim",4.6+u,1.35)).enhance(.75);im=clarao(im,1-u/.3)
        cola(im,logo(960 if fmt=="v" else 900),540,H*.47,u,dur=.45,de=1.14)
    elif t<T_PISTA:
        k=min(11,int((t-T_PODER)/B+1e-6));id_,nome,pod,tipo=PODER[k];u=t-T_PODER-k*B
        im=cena(id_,u,1.07-.07*ease(u/.35));im=clarao(im,.45*(1-u/.14))
        g=t-T_PODER;cola(im,pilula("12 PILOTOS  •  12 PODERES",44,DARK+(215,),(255,255,255)),540,topo,g,sai=T_PISTA-t)
        cola(im,pilula(nome,46,(255,255,255,240),DARK),540,base-88,u-.03,sai=B-u,dy=14)
        cola(im,letra(pod,104,COR[tipo],10),540,base+18,u-.09,sai=B-u,dy=14)
    elif t<T_FIM:
        g=t-T_PISTA;k=min(7,int(g/Q+1e-6));u=g-k*Q
        im=cena(PISTA[k],u,1.06-.06*ease(u/.3));im=clarao(im,.4*(1-u/.12))
        for x,y,tx,co in ((0,2*Q,"Tobogãs e rampas",(255,181,38)),(2*Q,4*Q,"8 pistas pelo tempo",(255,255,255)),(4*Q,8*Q,"8 corridas secretas",(255,120,220))):
            if x<=g<y: cola(im,letra(tx,104,co,10),540,base,g-x-.03,sai=y-g,dy=14)
    else:
        u=t-T_FIM;im=cena("fim",u);im=clarao(im,.5*(1-u/.15))
        if u>1.5: im=ImageEnhance.Brightness(im).enhance(1-.38*ease((u-1.5)/.8))
        im=clarao(im,.7*(1-(u-3*Q)/.25) if u>=3*Q else 0)
        v=fmt=="v";cola(im,logo(940 if v else 720),540,690 if v else 300,u-3*Q,dur=.45,de=1.12)
        cola(im,letra("Jogue grátis no navegador",84,(255,215,70),9),540,1130 if v else 660,u-4*Q,dy=14)
        cola(im,letra("com seus amigos!",84,(255,255,255),9),540,1235 if v else 760,u-4.25*Q,dy=14)
        cola(im,pilula("evandrofernandes12-dot.github.io/eva-ai",46,(255,255,255,250),DARK),540,1390 if v else 900,u-5*Q,dy=14)
        im=clarao(im,(t-TOTAL+.35)/.35,(0,0,0))
    return im
if __name__=="__main__":
    if len(sys.argv)>5:
        I=range(a,b,int(sys.argv[5]));tw=216;th=tw*H//W;n=9;R=Image.new("RGB",(n*tw,th*((len(I)+n-1)//n)))
        for j,i in enumerate(I): R.paste(quadro(i).resize((tw,th)),(j%n*tw,j//n*th))
        R.save(out)
    else:
        p=subprocess.Popen(["ffmpeg","-v","error","-y","-f","rawvideo","-pix_fmt","rgb24","-s",f"{W}x{H}","-r","30","-i","-","-c:v","libx264","-preset","slow","-crf","20","-maxrate","9M","-bufsize","18M","-pix_fmt","yuv420p","-colorspace","bt709","-color_primaries","bt709","-color_trc","bt709","-vf","scale=out_color_matrix=bt709","-threads","2",out],stdin=subprocess.PIPE)
        for i in range(a,b): p.stdin.write(quadro(i).tobytes())
        p.stdin.close();sys.exit(p.wait())
