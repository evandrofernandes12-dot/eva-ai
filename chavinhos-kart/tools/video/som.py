import numpy as np,subprocess
from roteiro import *
SR=44100;R=np.random.default_rng(3);TAU=2*np.pi
def syn(d,f):
    n=int(d*SR);t=np.arange(n)/SR;return f(t,t/d)
N=lambda t:np.interp(np.arange(len(t)),np.arange(0,len(t)+2,2),R.uniform(-1,1,len(np.arange(0,len(t)+2,2))))
s,pi=np.sin,np.pi
saw=lambda t,f:np.mod(t*f,1)*2-1
F={
"boost":syn(.9,lambda t,p:(s(TAU*(180+700*p)*t)*.35+N(t)*.3)*s(p*pi)),
"hit":syn(.35,lambda t,p:(s(TAU*(130-90*p)*t)*.8+N(t)*.4*(1-p))*(1-p)**1.5),
"spin":syn(.8,lambda t,p:s(TAU*300*t+3*s(t*28))*.4*(1-p)),
"throw":syn(.25,lambda t,p:N(t)*.4*s(p*pi)),
"vidro":syn(.8,lambda t,p:(s(TAU*2350*t)*.3+s(TAU*3170*t)*.22)*(1-p)**3),
"trovao":syn(1.2,lambda t,p:(s(TAU*(75-40*p)*t)*.7+N(t)*np.where(p<.12,.9,.35*(.6+.4*s(t*43))))*(1-p)**1.6),
"gelo":syn(.7,lambda t,p:(s(TAU*(1900+900*p)*t)*.25+s(TAU*3300*t)*.15+N(t)*.35*(1-p)**4)*(1-p)),
"boing":syn(.45,lambda t,p:s(TAU*(150+260*p)*t+1.5*s(t*60))*.6*(1-p)),
"portal":syn(2.6,lambda t,p:((s(TAU*(48+34*p)*t)*.55+s(TAU*(97+70*p)*t+s(t*9)*2)*.25)+N(t)*.22*(.4+.6*s(t*31)))*np.minimum(p*5,1)*np.minimum((1-p)*3,1)),
"entra":syn(.6,lambda t,p:(s(TAU*(240+900*p*p)*t)*.4+N(t)*.3)*s(pi*np.minimum(p*1.6,1))*(1-p*.4)),
"rugido":syn(1.1,lambda t,p:(saw(t,95+70*s(p*pi)+9*s(t*130)/40)*.6+N(t)*.3)*np.minimum(p*9,1)*(1-p)*1.3),
"vento":syn(1.3,lambda t,p:N(t)*(.35+.2*s(t*17))*s(p*pi)),
"pedra":syn(1.1,lambda t,p:(s(TAU*52*t)*.6+N(t)*.4)*(.45+.55*abs(s(t*24)))*(1-p)),
"abduz":syn(1.2,lambda t,p:(s(TAU*(320+420*p)*t+5*s(t*45))*.38+s(TAU*110*t)*.2)*s(p*pi)),
"poder":syn(.45,lambda t,p:(s(TAU*np.select([p<.25,p<.5],[659,880],1318)*t)*.35)*(1-p)),
}
n=int(TOTAL*SR);fx=np.zeros(n+SR*3)
def put(k,t,v=1.,r=1.):
    a=F[k]
    if r!=1: a=np.interp(np.arange(0,len(a),r),np.arange(len(a)),a)
    i=int(t*SR);fx[i:i+len(a)]+=a*v
put("portal",.2,1.1);put("entra",2.6,1);put("trovao",T_LOGO,1.1);put("vidro",T_LOGO,.5)
E={"brunhild":[("boost",.1,1),("hit",.8,.8)],"zuzu":[("abduz",.05,1)],"rexton":[("rugido",.1,1.1)],"olaf":[("gelo",.1,.9),("spin",.7,.5)],
"ugo":[("throw",.3,.8),("pedra",.4,1.1)],"runa":[("poder",.1,.8),("throw",.5,.9)],"cometa":[("boost",.15,1.2)],"farao":[("vento",.1,1.3)],
"kenzo":[("vento",.1,.9,1.6),("throw",.15,1,1.4),("throw",.7,1,1.6)],"trixie":[("boing",.3,1),("boing",.8,1,1.15)],
"faisca":[("poder",.1,.9),("boost",.1,.7,1.3),("poder",.8,.9,1.15)],"mamu":[("throw",.1,.9,.6),("boost",.7,.7)]}
for i,p in enumerate(PODER):
    t=T_PODER+i*B;put("throw",t-.08,.7,.8)
    for e in E[p[0]]: put(e[0],t+e[1],e[2]*.9,e[3] if len(e)>3 else 1)
for i in range(8): put("throw",T_PISTA+i*.75-.06,.7,.9)
put("boost",T_PISTA,.6);put("boost",T_PISTA+.75,.6,1.2);put("entra",T_FIM-.2,.8);put("boost",T_FIM+.3,.7);put("entra",T_FIM+1.3,.9);put("trovao",T_FIM+1.8,.9);put("throw",T_FIM+2.4,.6);put("poder",T_FIM+3.0,.8)
raw=subprocess.run(["ffmpeg","-v","error","-i","/home/user/eva-ai/chavinhos-kart/assets/musica/batalha.ogg","-f","f32le","-ac","2","-ar",str(SR),"-"],capture_output=True).stdout
m=np.frombuffer(raw,np.float32).reshape(-1,2).astype(float);print("musica",len(m)/SR,"total",TOTAL)
m=np.vstack([m,m])[:n].copy()
t=np.arange(n)/SR
g=np.interp(t,[0,T_LOGO-.05,T_LOGO,TOTAL-1.6,TOTAL],[.45,.6,1,1,0])
fx=fx[:n];k=int(.12*SR);env=np.convolve(abs(fx),np.ones(k)/k,"same")
g*=1-.35*np.clip(env*3,0,1)
out=m*g[:,None]*.75+fx[:,None]*.55*np.interp(t,[0,TOTAL-.8,TOTAL],[1,1,0])[:,None]
out=np.tanh(out*1.1);out*=.89/abs(out).max()
open("som.raw","wb").write(out.astype(np.float32).tobytes())
subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ac","2","-ar",str(SR),"-i","som.raw","-af","loudnorm=I=-14:TP=-1:LRA=9","-ar","44100","som.wav"])
