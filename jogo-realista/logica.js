// Adventure Race Turbo Real: regras, pistas, física e adversários. Não depende da parte 3D.
const clamp=(v,a,b)=>v<a?a:v>b?b:v, lerp=(a,b,t)=>a+(b-a)*t, sm=(a,b,v)=>{v=clamp((v-a)/(b-a),0,1);return v*v*(3-2*v)};
const rng=s=>()=>{s|=0;s=s+0x6D2B79F5|0;let t=Math.imul(s^s>>>15,1|s);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296};

/* ---------- garagem ---------- */
const PAINTS=[['Fogo','#d42a12','#fff3dc',0],['Mar','#0b8397','#ffe28a',40],['Uva','#5b1fa0','#ffb3e6',90],['Noite','#14161c','#ff7a1a',160],['Chiclete','#f0468f','#ffffff',240],['Campeão','#e0a008','#a3130a',400],['Selva','#2c5a24','#f0d060',120],['Gelo','#dfe8ee','#1669c9',180],['Azul rali','#0f3fae','#ffffff',150],['Cobre','#a4522a','#1d1512',300],['Limão','#8fc91d','#16201a',160],['Laranja','#f0680f','#0f2a52',160],['Turquesa','#16b5a4','#ffffff',200],['Vinho','#6d1028','#e8c98a',240],['Grafite','#4a4e55','#e2301a',280],['Ouro','#d9a72c','#1b1510',900]];
const DECALS=[['Liso',0],['Faixas',0],['Raio',80],['Chamas',140],['Xadrez',200],['Camuflado',260],['Estrelas',180],['Ondas',220],['Zebra',260],['Retrô',320],['Degradê',380]];
const RIMS=[['Original',0,'#8f9296'],['Prata',90,'#d5d8dc'],['Branca',160,'#f2f2f0'],['Preta',220,'#17181b'],['Dourada',350,'#d9a02a']];
const LATAS=[['Brilhante',0,'Verniz de fábrica'],['Metálica',120,'Brilho com flocos'],['Fosca',150,'Sem reflexo'],['Perolada',300,'Muda de cor na luz'],['Carbono',450,'Trama aparente'],['Cromada',700,'Espelho']];
const WINGS=[['Sem',0],['Clássico',100],['Corrida',260],['Duplo',480]];
const CARS=[{name:'Bugginho',type:'buggy',price:0,spd:0,grip:2,tough:0,turbo:0,txt:'Leve e ágil nas curvas'},{name:'Jipão',type:'jipe',price:350,spd:.008,grip:0,tough:.35,turbo:0,txt:'Perde pouca velocidade ao bater'},{name:'Trovão',type:'cupe',price:700,spd:.03,grip:1,tough:0,turbo:.04,txt:'Veloz, com turbo forte'},{name:'Brutus',type:'stock',price:1000,spd:.038,grip:.6,tough:.3,turbo:.02,txt:'Stock car: aguenta pancada'},{name:'Cometa',type:'proto',price:1500,spd:.05,grip:2,tough:.05,turbo:.06,txt:'Protótipo: o turbo mais forte'},{name:'Flecha',type:'formula',price:2200,spd:.062,grip:3.2,tough:-.15,turbo:.04,txt:'Fórmula: a mais veloz, mas frágil'}];
const PARTS=[['motor','Motor','Mais velocidade e arrancada'],['turbo','Turbo','Mais força e tanque maior'],['dir','Direção','O carro responde mais rápido'],['pneu','Pneus','Mais firme e mais rápido na curva'],['susp','Suspensão','Sai do salto acelerando e sente menos as batidas']];
const PILOTOS=[{name:'Lucas',price:0,m:1,skin:'#c98f68',hair:'#2a1a12',suit:'#27447e',cor:'#ffc21a'},{name:'Juliana',price:0,m:0,skin:'#e0a884',hair:'#5a2413',suit:'#b3202e',cor:'#fff3dc'},{name:'Pedro',price:150,m:1,skin:'#6f4630',hair:'#15100e',suit:'#1f6b45',cor:'#f4f4f4'},{name:'Camila',price:150,m:0,skin:'#8d5a3d',hair:'#17100f',suit:'#5a2a8c',cor:'#ffc21a'}];
const partCost=n=>[60,130,240,400,650][n];
const statsOf=(car,p,wing=0)=>{const c=CARS[car]||CARS[0],q=k=>p[k]||0;return{spd:1+c.spd+.03*q('motor'),acc:1.5+.22*q('motor'),grip:c.grip+q('pneu')*.9+wing*.5,dir:q('dir'),scrub:-.005*q('pneu')-.003*wing,tough:Math.min(.8,c.tough+.07*q('susp')),susp:q('susp'),boost:.2+c.turbo+.03*q('turbo'),tank:1+.22*q('turbo')}};

/* ---------- mundos e copas ---------- */
const WORLDS=[
 {name:'Cidade em ruínas',city:1,fog:'#b4b9b6',near:55,far:230,sun:'#ffdcab',sunI:4.2,env:.75,road:'#c2b8ae',edge:'#b39a7c',cliff:'#8d8071',bridge:'#b4694a',pipe:'#aaa39b',deep:-26,tex:['asfalto','terra','concreto']},
 {name:'Floresta de bambu',fog:'#a9c4ae',near:30,far:170,sun:'#fff0cc',sunI:3.4,env:.95,road:'#a8745a',edge:'#7f9a4a',cliff:'#7d5a45',bridge:'#9a7a4c',pipe:'#a06e55',deep:-9,tex:['lama','folhas','rocha']},
 {name:'Túnel de raízes',fog:'#c39565',near:40,far:190,sun:'#ffcf8c',sunI:4.4,env:.95,road:'#d19a68',edge:'#b0713f',cliff:'#9a5d3a',bridge:'#a97345',pipe:'#cc9160',deep:-24,tex:['terra','folhas','casca']},
 {name:'Cânion do deserto',fog:'#d9a67c',near:70,far:300,sun:'#ffc58a',sunI:4.6,env:1.05,road:'#d3a27a',edge:'#c98858',cliff:'#bd6f45',bridge:'#a4583c',pipe:'#d09468',deep:-26,tex:['areia','areia','rocha']},
 {name:'Serra nevada',fog:'#cdd9e4',near:45,far:220,sun:'#fff4e2',sunI:3.7,env:.9,road:'#a9b1b8',edge:'#f2f6fa',cliff:'#8e99a6',bridge:'#7f6a58',pipe:'#dfe8f0',deep:-26,tex:['asfalto','neve','rocha']},
 {name:'Cidade à noite',city:1,night:1,fog:'#141a30',near:40,far:230,sun:'#8fa6ff',sunI:1.5,env:1,road:'#5f636e',edge:'#5c5a62',cliff:'#6a6976',bridge:'#6a4f58',pipe:'#6b6f7c',deep:-26,tex:['asfalto','asfalto','concreto']}];
const CUPS=[['Copa Ferrugem',[0,1,0,2],'#b4562b'],['Copa Raiz',[2,1,3,1],'#3f7d2c'],['Copa Poeira',[3,0,3,2],'#d98a1f'],['Copa Gelo',[4,1,4,0],'#2f7fc4'],['Copa Neon',[5,4,5,3],'#c02a86'],['Copa Lenda',[3,4,2,5],'#8a1c1c']];
const POINTS=[10,7,5,3,2,1],PRIZE=[60,42,30,18,12,8];
const RIVALS=[{name:'Paulo',car:5,pil:2,paint:5,decal:3,rim:4,wing:2,skill:.02,miss:.04},{name:'Ana',pil:1,car:0,paint:3,decal:2,rim:1,wing:1,skill:.008,miss:.05},{name:'Jorge',car:1,paint:6,decal:5,rim:0,wing:0,skill:-.012,miss:.09},{name:'Beatriz',car:3,pil:3,paint:4,decal:1,rim:2,wing:1,skill:-.03,miss:.11},{name:'Marcos',car:4,pil:0,paint:8,decal:4,rim:3,wing:0,skill:-.05,miss:.13}];

// chefões do modo solo, um por mundo: hp = pancadas de turbo para vencer
const BOSSES=[
 {name:'Sucatão',hp:3,car:1,paint:9,decal:5,rim:0,wing:0,txt:'Feito de restos da cidade'},
 {name:'Bambuzão',hp:3,car:0,paint:6,decal:3,rim:1,wing:0,txt:'O dono da floresta'},
 {name:'Raiz Braba',hp:4,car:1,paint:7,decal:3,rim:4,wing:0,txt:'Nunca perdeu no túnel'},
 {name:'Escorpião',hp:4,car:2,paint:3,decal:3,rim:4,wing:2,txt:'Ataca com o rabo'},
 {name:'Avalanche',hp:5,car:1,paint:7,decal:2,rim:3,wing:0,txt:'Desce a serra sem freio'},
 {name:'Barão Neon',hp:6,car:2,paint:2,decal:2,rim:4,wing:2,txt:'O chefão final'}];
const FASES=30,isBoss=n=>n<=FASES&&n%5===0,isAneis=n=>n%5===2||n%5===4,worldOf=n=>n<=FASES?((n-1)/5|0):(n-1)%6;

/* ---------- tempo ---------- */
// ader: quanto o carro obedece na hora (1 = piso seco)
const CLIMA={chuva:{nome:'Chuva forte',ader:.45},neblina:{nome:'Neblina',ader:.9},areia:{nome:'Tempestade de areia',ader:.7},nevasca:{nome:'Nevasca',ader:.6}};
const climasDe=w=>['',...(w===3?['areia','neblina']:w===4?['nevasca','neblina']:['chuva','neblina'])];
const climaFase=(w,k)=>[['','','','chuva',''],['','neblina','','chuva','neblina'],['','','neblina','','chuva'],['','','','areia',''],['','nevasca','','neblina','nevasca'],['','chuva','','neblina','chuva']][w][k];
const CLIMA_COPA=[['','','chuva',''],['neblina','','','chuva'],['areia','chuva','',''],['','neblina','nevasca','chuva'],['chuva','nevasca','','neblina'],['areia','nevasca','neblina','chuva']];
const nomePista=()=>WORLDS[L.w].name+(L.clima?', '+CLIMA[L.clima].nome.toLowerCase():'');

/* ---------- pista ---------- */
const newCar=o=>Object.assign({s:4,u:0,y:0,vy:0,uv:0,target:0,air:false,falling:0,inv:0,kick:0,speed:0,pitch:0,roll:0,slow:0,ramp:null,tank:.35,boost:false,want:false,draft:0,done:0,gv:0,hits:0,falls:0,st:statsOf(0,{motor:0,turbo:0,pneu:0})},o);
const G=newCar({me:true,state:'menu',mode:'aventura',hearts:3,got:0,t:0,jumps:0,rt:0});
let RV=[],L=null;
// traçado de verdade: a pista vira e sobe; tudo é medido pela distância s ao longo dela e pelo desvio lateral u
const ANTES=120,noT=(a,s)=>{const t=clamp(s+ANTES,0,a.length-1.001),i=t|0;return a[i]+(a[i+1]-a[i])*(t-i)};
const rumo=s=>noT(L.TH,s),by=s=>noT(L.H,s),mx=(s,u)=>noT(L.X,s)+u*Math.cos(noT(L.TH,s)),mz=(s,u)=>noT(L.Z,s)+u*Math.sin(noT(L.TH,s));
const curvaDe=s=>(rumo(s+2)-rumo(s-2))/4,ladeira=s=>(by(s+1)-by(s-1))/2;
function assenta(){const n=Math.ceil(L.len)+ANTES+90,X=L.X=new Float64Array(n),Z=L.Z=new Float64Array(n),H=L.H=new Float64Array(n),A=L.TH=new Float64Array(n);
  for(let i=0;i<n;i++){const s=i-ANTES,k=sm(20,140,s);let a=k*(.05*Math.sin(s/60+L.p1)+.035*Math.sin(s/33+L.p2)),h=2.6*Math.sin(s/60+L.p2)+1.1*Math.sin(s/27+L.p1);
    for(const c of L.curvas)if(s>c.s)a+=c.a*sm(c.s,c.s+c.len,s);for(const c of L.morros)if(s>c.s)h+=c.h*sm(c.s,c.s+c.len,s);A[i]=a;H[i]=h;if(i){const m=(a+A[i-1])/2;X[i]=X[i-1]+Math.sin(m);Z[i]=Z[i-1]-Math.cos(m)}}
  const x0=X[ANTES],z0=Z[ANTES];for(let i=0;i<n;i++){X[i]-=x0;Z[i]-=z0}
  // até onde o terreno de cada lado pode ir sem invadir outro trecho da própria pista
  const P=4,m=Math.floor(n/P);L.alc=[new Float32Array(m),new Float32Array(m)];
  for(let i=0;i<m;i++){const a=i*P,ca=Math.cos(A[a]),sa=Math.sin(A[a]);let e=400,d=400;for(let j=Math.max(0,i-130);j<Math.min(m,i+130);j++){if(j===i)continue;const dx=X[j*P]-X[a],dz=Z[j*P]-Z[a],k=dx*ca+dz*sa,q=dx*dx+dz*dz;if(k>.01)d=Math.min(d,q/(2*k));else if(k<-.01)e=Math.min(e,-q/(2*k))}L.alc[0][i]=e;L.alc[1][i]=d}}
const alcance=(s,u)=>{const a=L.alc[u<0?0:1];return a[clamp(Math.round((s+ANTES)/4),0,a.length-1)]};
// distância s de um ponto do mundo pela profundidade z (a pista nunca volta para trás)
function sDeZ(z){let a=0,b=L.Z.length-1;while(b-a>1){const m=(a+b)>>1;if(L.Z[m]>z)a=m;else b=m}return a-ANTES+(L.Z[a]-z)/Math.max(1e-6,L.Z[a]-L.Z[b])}
const secAt=s=>{const a=L.secs;let i=clamp(L.hint|0,0,a.length-1);while(i>0&&s<a[i].s0)i--;while(i<a.length-1&&s>=a[i].s1)i++;L.hint=i;return a[i]};
const pipeK=(q,s)=>q.type==='pipe'?sm(q.s0,q.s0+14,s)*(1-sm(q.s1-14,q.s1,s)):0;
const wob=(s,u)=>Math.sin(s*.31+u*1.7)*.5+Math.sin(s*.83+u*.9)*.3+Math.sin(s*.13-u*2.3)*.4;
function side(u,s){const a=Math.abs(u);if(a<=6.5)return 0;const k=sm(6.5,9,a);
  if(L.w===2)return k*(.6+wob(s,u)*.35)+Math.max(0,a-8.5)*1.15*k;
  if(L.w===1)return k*(.7+wob(s,u)*.4)+Math.max(0,a-9)*.18;
  if(L.w===3)return k*(.5+wob(s,u)*.4)+Math.max(0,a-10)*.55;
  if(L.w===4)return k*(1+wob(s,u)*.3)+Math.max(0,a-9)*.32;
  return k*(.3+wob(s,u)*(L.w===5?.12:.4))}
const pipeH=a=>a<=9?5.6*Math.pow(a/9,2.5):5.6;
const bump=(q,s)=>q.type!=='bumps'?0:.75*Math.pow(Math.sin((s-q.s0)*Math.PI/q.wl),2)*sm(q.s0,q.s0+4,s)*(1-sm(q.s1-4,q.s1,s));
function prof(q,s,u){if(q.type==='tunel')return 0;const k=pipeK(q,s),a=Math.abs(u),h=side(u,s)+bump(q,s)*(1-sm(7,11,a));if(!k)return h;return lerp(h,lerp(pipeH(a),h,sm(10,13,a)),k)}
const solid=t=>t==='road'||t==='pipe'||t==='bumps'||t==='tunel';
function ground(s,u){const q=secAt(s);if(q.type==='gap')return null;if(!solid(q.type)&&Math.abs(u-q.c)>q.w+.35)return null;return by(s)+(solid(q.type)?prof(q,s,u):0)}
const LAUNCH=8.6,GRAV=24;

const KINDS=[['barrel','barrier','block','rock'],['rock','sign','barrel'],['rock','sign','barrier'],['rock','barrel','sign'],['rock','barrier','sign'],['block','barrier','sign','barrel']];
function makeTrack(o){ // {seed,w,v,hard,goal,first,race,n}
  const r=rng(o.seed),{w,v,hard}=o;L=Object.assign({secs:[],curvas:[],morros:[],ramps:[],obs:[],stars:[],pads:[],safe:[{s:4,u:0}],p1:r()*6,p2:r()*6,hint:0},o);L.ader=(w===4?.72:1)*(L.clima?CLIMA[L.clima].ader/(w===4&&L.clima==='nevasca'?.72:1):1);
  let s=0,giro=0,alto=0;const pick=a=>a[r()*a.length|0];
  const add=(type,len,x={})=>{const last=L.secs[L.secs.length-1];if(last&&last.type==='road'&&type==='road')last.s1=s+len;else L.secs.push(Object.assign({type,s0:s,s1:s+len,c:0,w:6.5},x));s+=len};
  const star=(ss,u,h=0)=>L.stars.push({s:ss,u,h}),pad=(ss,u)=>L.pads.push({s:ss,u}),safe=(ss,u=0)=>L.safe.push({s:ss,u});
  const ob=(kind,ss,u,x={})=>L.obs.push(Object.assign({kind,s:ss,u,amp:0,w:1,ph:r()*6,k:r()},x));
  const vira=(ss,len,a)=>{a=clamp(giro+a,-.92,.92)-giro;L.curvas.push({s:ss,len,a});giro+=a;return a},sobe=(ss,len,h)=>{L.morros.push({s:ss,len,h});alto+=h},lado=()=>giro>.2?-1:giro<-.2?1:r()<.5?-1:1;
  const dobra=(a,R)=>{const len=Math.max(40,1.5*Math.abs(clamp(giro+a,-.92,.92)-giro)*R);vira(s,len,a);line(s+len*.3,a>0?3.6:-3.6,4);add('road',len)};
  const line=(ss,u,c=4)=>{for(let i=0;i<c;i++)star(ss+i*3,u)};
  // a rampa termina 1,5 m antes do abismo e o vão sempre cabe no tempo de voo
  const jump=(c,rw)=>{const len=6,h=1.7,g=v*lerp(.46,.6,Math.min(1,hard*r()+.15*r()));L.ramps.push({s:s-len-1.5,len,h,u:c,w:rw});safe(s-7.5-v*.6,c);
    const at=s;add('gap',g);for(let i=0;i<5;i++){const d=(i+.6)*(g+3)/5,t=d/(v*1.1);star(at+d,c,h+LAUNCH*t-GRAV*t*t/2+.3)}};
  const P={
    slalom(){add('road',26);const de=s,rows=3+(r()*3|0);for(let i=0;i<rows;i++){add('road',v*lerp(1.05,.8,hard));const free=pick([-4,0,4]),lanes=[-4,0,4].filter(x=>x!==free);
        (r()<.45+hard*.4?lanes:[pick(lanes)]).forEach(u=>ob(pick(KINDS[w]),s,u+(r()-.5)*.6));line(s-5,free,4);if(r()<.3)pad(s-9,free)}vira(de,s-de,lado()*(.15+r()*.25));add('road',16)},
    pipe(){add('road',18);const len=v*3.6,a=s;add('pipe',len);vira(a+14,len-28,lado()*(.2+r()*.3));let sd=r()<.5?-1:1;for(let d=28;d<len-22;d+=v*.85){sd=-sd;
        ob('barrel',a+d,sd*2.4,hard>.05?{amp:1.7,w:.9+r()*.7}:{});for(let i=0;i<4;i++)star(a+d-4+i*3,-sd*lerp(3.4,6,Math.sin(i/3*Math.PI)))}add('road',16)},
    bridge(){add('road',24);const len=v*2.6,a=s;if(r()<.5)pad(s-12,0);safe(s-4);add('bridge',len,{w:3.4});let sd=r()<.5?-1:1;for(let d=v*.75;d<len-8;d+=v*.95){sd=-sd;
        ob('heli',a+d,sd*2.5,hard>.25?{amp:.7,w:1.4}:{amp:.25,w:1.1});line(a+d-4,-sd*1.7,3)}add('road',28)},
    jump(){const c=hard<.15?0:pick([-3,0,3]);add('road',44);jump(c,hard<.15?11:6.5);add('road',34)},
    isles(){const k=2+(r()*2|0)+(hard>.5?1:0);let c=0;add('road',40);jump(0,8);for(let i=0;i<k;i++){c=clamp(c+pick([-1,1])*lerp(1.2,2.6,hard),-3,3);
        add('isle',v*1.6,{c,w:3.6});line(s-v*.9,c,3);jump(c,4.6)}add('road',36)},
    bumps(){add('road',14);const k=4+(r()*3|0),wl=v*.62,a=s;add('bumps',k*wl,{wl});const u=pick([-3,0,3]);for(let i=0;i<k;i++){star(a+(i+.5)*wl,u);star(a+(i+.5)*wl+3,u)}pad(a+k*wl+8,u);add('road',26)},
    // curvas, ladeiras e túnel
    fechada(){add('road',18);const d=lado(),R=lerp(74,54,hard);dobra(d*(.95+r()*.3),R);if(hard>.2&&r()<.6)ob(pick(KINDS[w]),s+8,d*-4);add('road',26)},
    esse(){add('road',14);const d=lado(),R=lerp(78,58,hard);dobra(d*(.7+r()*.2),R);add('road',8);dobra(-d*(1+r()*.3),R);add('road',22)},
    aberta(){add('road',10);const d=lado();dobra(d*(.5+r()*.25),180+r()*60);if(r()<.5)pad(s-20,-d*2);add('road',16)},
    subida(){const h=(alto>14?-1:alto<-10?1:r()<.5?-1:1)*(11+r()*5),len=105+r()*25;add('road',12);sobe(s,len,h);if(r()<.6)vira(s,len,lado()*(.2+r()*.25));const u=pick([-4,0,4]);line(s+len*.45,u,4);if(h>0)pad(s+len*.25,u);else ob(pick(KINDS[w]),s+len*.7,pick([-4,0,4]));add('road',len);add('road',20)},
    descida(){const h=(alto<-10?1:-1)*(12+r()*5),len=110+r()*25;add('road',12);sobe(s,len,h);const u=pick([-4,0,4]);line(s+len*.3,u,4);ob(pick(KINDS[w]),s+len*.62,u?0:4);add('road',len);add('road',20)},
    tunel(){add('road',22);const len=Math.round(v*(3.6+r()*1.2)),a=s;add('tunel',len);vira(a+8,len-16,lado()*(.3+r()*.3));for(let d=v*1.15,i=0;d<len-16;d+=v*1.05,i++){const u=pick([-4,0,4]);ob(pick(KINDS[w].filter(k=>k!=='rock').concat('barrel')),a+d,u);line(a+d-5,u?0:pick([-4,4]),3)}add('road',24)}};
  add('road',o.race?80:62);line(o.race?52:30,0,5);
  // um saco com todos os trechos, sorteado sem repetir até acabar
  const first=[...(o.first||[])];let saco=[],prev='',s2=0;
  while(s<o.goal||first.length){let k=first.shift();if(!k){if(!saco.length){saco=Object.keys(P);for(let i=saco.length-1;i>0;i--){const j=r()*(i+1)|0;[saco[i],saco[j]]=[saco[j],saco[i]]}if(saco[0]===prev)saco.push(saco.shift());if(!s2){s2=1;for(const k of['tunel','fechada']){saco.splice(saco.indexOf(k),1);saco.splice(1+(r()*4|0),0,k)}}}k=saco.shift()}prev=k;safe(s+3);P[k]()}
  add('road',34);L.end=s;add('road',300);L.len=s;L.safe.sort((a,b)=>a.s-b.s);assenta();extras(rng(o.seed+77))}
// poucos anéis de ouro no lugar das moedas e itens de força espalhados pela pista
function extras(r){L.itens=[];
  if(L.aneis){let u=-99;L.stars=L.stars.sort((a,b)=>a.s-b.s).filter(q=>{if(q.s-u<13)return false;u=q.s;q.anel=1;return true});L.stars.forEach((q,i)=>q.i=i)}
  else{let u=-99;L.stars=L.stars.sort((a,b)=>a.s-b.s).filter(q=>{if(q.s-u<5.8)return false;u=q.s;return true})}
  if(L.n===1&&!L.race)return;const tipos=L.race?['nitro','raio','raio','ima']:L.boss?['escudo','nitro','ima','escudo']:['raio','nitro','ima','escudo','raio'];let k=r()*tipos.length|0;
  for(let s=L.race?230:150;s<L.end-60;s+=(L.race?250:175)+r()*70)for(let d=0;d<90;d+=6){const q=s+d,ok=x=>solid(secAt(x).type)&&secAt(x).type!=='pipe';if(!ok(q)||!ok(q-16)||!ok(q+16)||L.ramps.some(p=>q>p.s-16&&q<p.s+p.len+4))continue;
    const us=[-4,0,4].filter(u=>!L.obs.some(o=>Math.abs(o.s-q)<13&&Math.abs(o.u-u)<3.4));if(!us.length)continue;const u=us[r()*us.length|0];L.itens.push({tipo:tipos[k++%tipos.length],s:q,u});L.stars=L.stars.filter(x=>Math.abs(x.s-q)>3||Math.abs(x.u-u)>2);s+=d;break}
  L.hint=0}
const makeLevel=n=>{const b=isBoss(n),w=worldOf(n);makeTrack({n,clima:n>FASES?climasDe(w)[n%3]:climaFase(w,(n-1)%5),aneis:isAneis(n),boss:b?w+1:0,seed:n*7919+13,w,v:Math.min(27+n*.55,43)*(b?.95:1),hard:Math.min(1,(n-1)/24)*(b?.6:1),goal:b?1900+BOSSES[w].hp*430:1000+Math.min(n,18)*45,first:b?['slalom','bumps']:n===1?['slalom','jump','fechada','tunel','pipe','subida']:n===2?['bumps','esse','isles','descida']:[]})};
const makeOnline=(w,seed,clima='')=>makeTrack({n:1,online:1,race:1,seed,w,clima,v:33,hard:.45,goal:1900});
const makeLivre=(w,clima,cup,seed)=>makeTrack({n:3,livre:1,race:1,cup,clima,seed,w,v:30+cup*1.9,hard:.12+cup*.17,goal:1700});
const makeRace=(cup,i)=>makeTrack({cup,race:i+1,n:cup*4+i+1,seed:cup*9173+i*577+41,w:CUPS[cup][1][i],clima:CLIMA_COPA[cup][i],v:30+cup*1.7+i*.35,hard:Math.min(1,.05+cup*.17+i*.03),goal:1600+cup*100+i*60});

/* ---------- física, igual para todos ---------- */
const obU=(o,t)=>o.u+(o.amp?Math.sin(t*o.w*2+o.ph)*o.amp:0);
const SIZE={barrel:[1.35,1.9,1.9],barrier:[1.5,.8,1.6],block:[1.45,.9,1.8],rock:[1.6,1.5,2.4],sign:[1.35,.8,2.6],heli:[1.5,1.7,3.4],bomb:[1,1,1.9]};
let fx={};const call=(k,...a)=>fx[k]&&fx[k](...a);
const base0={vy:0,uv:0,air:false,falling:0,inv:0,kick:0,speed:0,pitch:0,roll:0,slow:0,ramp:null,tank:.35,boost:false,want:false,draft:0,done:0,gv:0,hits:0,falls:0,ima:0,tb:0,escudo:false,comboN:0,comboI:-1,seq:0,aneis:0,gas:1,freio:0};
function reset(st){Object.assign(G,base0,{s:4,u:0,target:0,y:by(4),hearts:3,got:0,jumps:0,rt:0,why:'',bolso:[]},st?{st}:{});RV=[];if(L.boss&&G.mode==='aventura')bossUp()}
function gridUp(cup,st){reset(st); // largada: 6 carros, jogador na última fila
  RV=RIVALS.map((q,i)=>newCar({id:i,name:q.name,miss:Math.max(.02,q.miss-cup*.012),st:Object.assign(statsOf(q.car,{motor:0,turbo:Math.min(5,cup),pneu:Math.min(5,1+cup)}),{spd:.955+cup*.036+q.skill,acc:1.5+cup*.18}),s:30-i*4.2,u:i%2?2.6:-2.6,target:i%2?2.6:-2.6,tank:.3+i*.05}));
  G.s=30-5*4.2;G.u=G.target=2.6;[G,...RV].forEach(c=>c.y=ground(c.s,c.u))}
function bossUp(){const b=BOSSES[L.boss-1];RV=[newCar({id:0,boss:true,name:b.name,hp:b.hp,max:b.hp,cansado:false,fase:8,solta:4,miss:0,s:42,y:by(42),st:Object.assign(statsOf(b.car,{motor:3,turbo:0,pneu:5}),{tough:1})})]}
// o chefão foge na frente soltando bombas; de tempos em tempos cansa e dá para bater nele com o turbo
function bossThink(c,dt){
  if(G.state!=='play'||c.hp<=0)return;c.fase-=dt;
  if(c.fase<=0){c.cansado=!c.cansado;c.fase=c.cansado?6.5:Math.max(4.5,6.5-L.boss*.3);if(c.cansado){G.tank=Math.max(G.tank,.55);call('tired',c)}}
  c.solta-=dt;if(c.cansado||c.solta>0||c.air||c.s-G.s<22)return;
  const s=c.s-3,ok=x=>x>0&&solid(secAt(x).type);if(!ok(s)||!ok(s+16)||!ok(s-14)||secAt(s).type==='pipe'||L.ramps.some(p=>s>p.s-14&&s<p.s+p.len+30))return;
  c.solta=Math.max(1,1.7-L.boss*.1);const n=L.boss>4?1+(G.t*7|0)%2:1;
  for(let i=0;i<n;i++){const o={kind:'bomb',s:s-i*.5,u:clamp(c.u+(i?(c.u>0?-3.4:3.4):0),-5.4,5.4),amp:0,w:1,ph:0,k:1,born:G.t};L.obs.push(o);call('drop',o)}}
function ram(c){c.hp--;c.cansado=false;c.fase=Math.max(4.5,6.5-L.boss*.3);c.solta=1.5;c.inv=2;c.kick=.5;G.kick=0;G.speed*=.72;call('ram',c);if(c.hp<=0){c.dead=G.t;if(G.state==='play'){G.state='win';G.done=G.rt;call('win')}}}
// carro de outra pessoa (ou controlado por outro aparelho): segue o que chegou pela rede
function netMove(c,dt){const n=c.n;if(!n){c.speed=0;return}n.age+=dt;const a=Math.min(.5,n.age+.05),ts=Math.min(n.s+n.v*a,L.len-5),tu=n.u+n.uv*a*.4;
  if(Math.abs(ts-c.s)>22){c.s=ts;c.u=tu}else{c.s+=(n.age<.5?n.v*dt:0)+(ts-c.s)*Math.min(1,dt*6);c.u+=(tu-c.u)*Math.min(1,dt*10)}
  const fl=n.f;c.air=!!(fl&1);c.boost=!!(fl&2);c.falling=fl&4?.3:0;c.inv=fl&8?.5:0;c.speed=n.v;c.uv=n.uv;c.vy=n.vy;c.target=c.u;
  const y=c.air||c.falling?n.y+n.vy*a-GRAV/2*a*a:ground(c.s,c.u)??n.y;c.y+=(y-c.y)*Math.min(1,dt*18);c.pitch+=(n.p-c.pitch)*Math.min(1,dt*10);c.roll+=(n.r-c.roll)*Math.min(1,dt*10);if(n.d)c.done=n.d}
const pack=c=>[c.s,c.u,c.y,c.speed,c.uv,c.vy,c.pitch,c.roll,(c.air?1:0)|(c.boost?2:0)|(c.falling?4:0)|(c.inv>0?8:0),c.done||0].map(v=>Math.round(v*1000)/1000);
function unpack(a){if(!Array.isArray(a)||a.length!==10||!a.every(Number.isFinite))return null;const [s,u,y,v,uv,vy,p,r,f,d]=a;return{s:clamp(s,0,L.len-5),u:clamp(u,-9,9),y,v:clamp(v,0,120),uv,vy,p,r,f:f|0,d,age:0}}
const ranking=()=>[G,...RV].sort((a,b)=>a.done&&b.done?a.done-b.done:a.done?-1:b.done?1:b.s-a.s);

function pilot(c,dt){if(c.net||c.dead)return;
  const sec=secAt(c.s),v=Math.max(L.v,c.speed);let best=0,bc=1e9,want=null;
  for(let i=L.hint;i<L.secs.length;i++){const q=L.secs[i];if(q.type==='gap'&&q!==sec&&q.s0-c.s<v*1.7){const p=L.ramps.find(p=>Math.abs(p.s+p.len+1.5-q.s0)<.5);want=clamp(c.u,p.u-p.w/2+1.6,p.u+p.w/2-1.6);const nx=L.secs[i+1];if(!solid(nx.type))want=clamp(nx.c,p.u-p.w/2+1.4,p.u+p.w/2-1.4);break}
    if(q!==sec&&(q.type==='isle'||q.type==='bridge')&&q.s0-c.s<v*.9){want=q.c;break}if(q.s0-c.s>v*2)break}
  if(sec.type==='gap')want=clamp(c.u,L.secs[L.hint+1].c-(solid(L.secs[L.hint+1].type)?5:1),L.secs[L.hint+1].c+(solid(L.secs[L.hint+1].type)?5:1));
  const free=solid(sec.type),lim=free?5.8:sec.w-1.1,c0=free?0:sec.c,lane=c.id!=null?(c.id-2)*1.1:0;
  const near=L.obs.filter(o=>!o.hit&&o.s-c.s>-2&&o.s-c.s<v*1.35&&!(c.miss&&(o.k*7.3+c.id*.37)%1<c.miss)),cars=[G,...RV].filter(o=>o!==c&&o.s-c.s>-2.5&&o.s-c.s<11&&o.speed<c.speed+2);
  const perto=(L.boss?[]:c.me?[...L.stars,...L.itens]:L.itens).filter(q=>!(c.me&&q.got)&&q.s>c.s&&q.s-c.s<v*.7);
  const pads=L.pads.filter(p=>p.s>c.s&&p.s-c.s<v);
  for(let u=c0-lim;u<=c0+lim+.01;u+=.4){let k=Math.abs(u-c.u)*.12+Math.abs(u-c0-lane)*.05;if(want!=null)k+=Math.abs(u-want)*2;
    for(const o of near){const d=o.s-c.s,e=Math.abs(u-obU(o,G.t+Math.max(0,d)/v))-SIZE[o.kind][0]-1.05;if(e<0)k+=(6-e*3)*(1.4-d/(v*1.35))}
    for(const o of cars){const e=Math.abs(u-o.u)-1.9;if(e<0)k-=e*.9}
    for(const p of pads)if(Math.abs(u-p.u)<1.2)k-=.5;
    if(want==null)for(const q of perto)if(Math.abs(u-q.u)<1.1)k-=.45;
    const b=RV[0];if(b&&b.boss&&b.hp>0){if(c===b&&!b.cansado)k+=Math.abs(u-G.u)*.35;if(c.me&&b.cansado&&b.s>c.s-1&&b.s-c.s<30&&want==null)k+=Math.abs(u-b.u)*1.2}
    if(k<bc){bc=k;best=u}}
  c.target+=clamp(best-c.target,-15*dt,15*dt);
  const bs=RV[0]&&RV[0].boss?RV[0]:null;if(c.boss){c.want=false;return}if(bs){c.want=c.tank>.08&&bs.cansado&&bs.s-c.s<16;return}
  if(c.tank>.75&&!sec.type.match(/bridge/))c.want=true;if(c.tank<.05)c.want=false}

function hurt(c,fall){if(!c.me&&fall)c.slow=0;c.inv=c.me&&G.mode==='aventura'?1.5:1.1;fall?c.falls++:c.hits++;if(!c.me)return;G.comboN=0;if(G.mode==='aventura'&&G.state==='play')G.hearts--;call('hurt');if(G.hearts<=0&&G.state==='play'){G.state='over';call('over')}}
// o item fica guardado até a pessoa apertar o botão
function usaItem(c,t){if(t==='raio')c.kick=Math.max(c.kick,L.race?.32:.5);if(t==='nitro')c.tank=1;if(t==='ima')c.ima=7;if(t==='escudo')c.escudo=true;if(c.me)call('item',t)}
function sim(c,dt){
  c.inv=Math.max(0,c.inv-dt);c.kick=Math.max(0,c.kick-dt*.13);c.slow=Math.max(0,c.slow-dt*.9);
  const fin=c.done||(c.me&&(G.state==='win'||G.state==='over')),racing=G.state==='play'||G.state==='win';
  c.boost=c.want&&c.tank>0&&!c.falling&&!fin&&c.speed>6;
  if(c.boost){c.tb+=dt;c.tank=Math.max(0,c.tank-dt*.42/c.st.tank);if(!c.tank)c.want=false}else c.tank=Math.min(1,c.tank+dt*.035);
  let rub=0;if(!c.me&&G.mode==='corrida')rub=clamp(((G.ref??G.s)-c.s)/420,-.07,.17);
  let goal=L.v*(c.st.spd+rub)*(1-(c.st.scrub||0)*clamp((Math.abs(c.uv)-4)/10,0,1))*(1+c.kick+c.draft*.05+(c.boost?c.st.boost:0))*(1-c.slow);
  if(c.boss)goal=c.dead?0:G.state==='play'?clamp(Math.max(G.speed,L.v*.6)+((c.cansado?6:40)-(c.s-G.s))*.8,L.v*.45,L.v*(G.s>c.s-10&&!c.cansado?1.75:1.5)):L.v*1.3;
  goal*=1-clamp(ladeira(c.s),-.25,.25)*.9;let solta=0;
  if(c.me&&G.state==='play'){if(c.freio){goal*=.2;c.boost=false;solta=1.7}else if(!c.gas&&!c.boost){goal*=.25;solta=.7}}
  if(fin&&!c.boss)goal=c.me&&G.state==='over'?0:L.v*.75*clamp((L.end+230-c.s-(c.id||0)*7)/120,0,1);
  if(!(c.air&&goal<c.speed&&!c.falling))c.speed+=(goal-c.speed)*Math.min(1,dt*(fin?1.6:c.falling?6:c.speed<goal?c.st.acc*(c.boost?1.8:1):solta||2.4));
  if(c.falling)c.speed*=1-dt*2.5;
  const s0=c.s;c.s+=c.speed*dt;const sec=secAt(c.s),k=pipeK(sec,c.s),lim=solid(sec.type)?lerp(6.1,8.7,k):7;
  // na curva o carro é empurrado para fora: quanto mais rápido e liso, mais empurra
  const ad=lerp(L.ader,1,clamp(c.st.grip*.07,0,.45));if(!c.air)c.target-=curvaDe(c.s)*c.speed*c.speed*lerp(.2,.1,ad)*dt;
  c.target=clamp(c.target,-lim,lim);
  const dr=c.st.dir||0,vm=18+c.st.grip+dr*.6,uv=clamp((c.target-c.u)*(10.5+c.st.grip+dr*1.1),-vm,vm)*clamp(c.speed/9,0,1);c.uv+=(uv-c.uv)*Math.min(1,dt*(18+dr*2.4)*ad);if(!c.falling)c.u=clamp(c.u+c.uv*dt,-lim,lim);
  let gy=ground(c.s,c.u),on=null;
  for(const p of L.ramps)if(c.s>=p.s&&c.s<=p.s+p.len&&Math.abs(c.u-p.u)<p.w/2+.5&&gy!=null){const h=p.h*(c.s-p.s)/p.len;if(gy+h<c.y+.9){gy+=h;on=p}}
  const left=c.ramp&&!on&&c.s>c.ramp.s+c.ramp.len;
  if(!c.air){
    if(left){c.air=true;c.vy=LAUNCH;c.kick=Math.max(c.kick,.12);c.speed=clamp(c.speed,L.v*.88,L.v*1.35);c.tank=Math.min(1,c.tank+.07);if(c.me){G.jumps++;call('jump')}}
    else if(gy==null){c.air=true;c.vy=0}
    else if(gy<c.y-.55){c.air=true;c.vy=0}
    else{const gv=(gy-c.y)/dt;if(sec.type==='bumps'&&c.gv>2.2&&gv<c.gv-1.2){c.air=true;c.vy=Math.min(c.gv,6)*.75;c.gv=0}else{c.y=gy;c.gv=sec.type==='bumps'?lerp(c.gv,gv,.5):0}}}
  if(c.air){c.vy-=GRAV*dt;c.y+=c.vy*dt;
    if(gy!=null&&!c.falling&&c.y<=gy){if(c.y>gy-1.5-Math.max(0,-c.vy*dt)){c.y=gy;c.air=false;if(c.vy<-4){if(c.st.susp)c.kick=Math.max(c.kick,.03*c.st.susp);call('land',c,c.vy)}c.vy=0;c.gv=0}else c.falling=.01}
    if(gy==null&&c.y<by(c.s)-2.2&&!c.falling){c.falling=.01;if(c.me)call('fall')}}
  c.ramp=on;
  if(c.falling&&(c.falling+=dt)>.75){const at=L.safe.filter(q=>q.s<c.s-3).pop()||L.safe[0];hurt(c,true);
    if(!(c.me&&G.state==='over')){Object.assign(c,{s:at.s,u:at.u,target:at.u,y:ground(at.s,at.u)??by(at.s),vy:0,falling:0,air:false,inv:2,speed:L.v*.6,ramp:null,kick:0,slow:0});if(c.me)call('back')}else c.falling=0}
  // inclinação da carroceria
  const e=1.1,ya=ground(c.s+e,c.u),yb=ground(c.s-e,c.u),yl=ground(c.s,c.u-.7),yr=ground(c.s,c.u+.7);
  let pt=c.air?clamp(c.vy*.035,-.35,.3):ya!=null&&yb!=null?Math.atan2(ya-yb,2*e):0;if(on)pt+=Math.atan2(on.h,on.len);
  const rl=!c.air&&yl!=null&&yr!=null?Math.atan2(yr-yl,1.4):0;
  c.pitch+=(pt-c.pitch)*Math.min(1,dt*12);c.roll+=(rl-c.roll)*Math.min(1,dt*12);if(c.falling)c.pitch-=dt*1.6;
  if(fin||c.falling)return;
  if(!c.inv)for(const o of L.obs){const d=o.s-c.s;if(o.hit||d>3||d<-3)continue;const z=SIZE[o.kind],g=ground(o.s,o.u);
    if(Math.abs(d)<z[1]+.9&&Math.abs(c.u-obU(o,G.t))<z[0]+.62&&c.y-(g??0)<z[2]){o.hit=G.t;o.dir=c.u<obU(o,G.t)?1:-1;if(c.me&&c.escudo){c.escudo=false;c.inv=1;call('escudo',o);break}c.slow=.55*(1-c.st.tough);hurt(c);break}}
  if(!c.air)for(const p of L.pads)if(p.s>s0&&p.s<=c.s&&Math.abs(c.u-p.u)<1.7){c.kick=.3;c.tank=Math.min(1,c.tank+.12);if(c.me)call('pad')}
  if(c.me){c.ima=Math.max(0,c.ima-dt);
    for(const q of L.stars){if(q.got||q.s>c.s+17)continue;if(q.s<s0-1.2){if(q.anel&&!q.foi){q.foi=1;if(q.s>s0-8)G.comboN=0}continue}
      const puxa=c.ima>0&&q.s>c.s;if(puxa){q.u+=(c.u-q.u)*Math.min(1,dt*7);q.h=lerp(q.h||prof(secAt(q.s),q.s,q.u),c.y-by(q.s),Math.min(1,dt*7));q.mv=1}
      if(q.s>c.s+1.4)continue;const hy=(c.y-by(q.s))-(q.h||prof(secAt(q.s),q.s,q.u));if(Math.abs(q.u-c.u)<1.75&&(Math.abs(hy)<2.3||c.ima>0)){q.got=true;G.got+=q.anel?2:1;c.tank=Math.min(1,c.tank+(q.anel?.05:.035));
        if(q.anel){G.aneis++;G.comboN++;if(G.comboN%5===0){c.kick=Math.max(c.kick,.32);call('combo',G.comboN)}}call('star',q)}}
  }
  // na corrida os adversários também aproveitam os itens; cada carro pega o seu
  if(!c.boss&&!c.air)for(const q of L.itens){if(c.me?q.got:c.item===q)continue;if(q.s>s0-1.2&&q.s<=c.s+1.2&&Math.abs(q.u-c.u)<1.9){if(!c.me){c.item=q;usaItem(c,q.tipo)}else if(G.auto){q.got=true;usaItem(c,q.tipo)}else if(G.bolso.length<2){q.got=true;G.bolso.push(q.tipo);call('pega',q)}}}
  if(c.s>=L.end&&!c.done&&L.boss&&G.state==='play'&&RV.length){c.done=1;G.state='over';G.why='fugiu';call('over');return}
  if(c.s>=L.end&&!c.done){c.done=G.rt+1e-4*(c.id||0)+.001;if(c.me){if(G.state==='play'){G.state='win';call('win')}else if(G.state==='menu'){c.done=0;call('rebuild')}}}}
function tick(dt,keys,boost){
  G.t+=dt;if(G.state==='grid')return;if(G.state!=='menu')G.rt+=dt;
  if(keys)G.target+=keys*15*dt;if(G.state==='play'&&boost!=null)G.want=boost;
  const all=[G,...RV];
  for(const c of all){let d=0;if(RV.length&&!c.air&&!c.done)for(const o of all){const g=o.s-c.s;if(o!==c&&g>3&&g<17&&Math.abs(o.u-c.u)<1.4&&!o.falling){d=1;c.tank=Math.min(1,c.tank+dt*.14);break}}c.draft=lerp(c.draft,d,Math.min(1,dt*4));if(c.net)netMove(c,dt);else{if(c.boss)bossThink(c,dt);sim(c,dt)}}
  // toques entre carros
  for(let i=0;i<all.length;i++)for(let j=i+1;j<all.length;j++){const a=all[i],b=all[j],ds=a.s-b.s,du=a.u-b.u;
    if(b.boss){if(b.hp>0&&G.state==='play'&&!a.falling&&!b.falling&&Math.abs(ds)<4.4&&Math.abs(du)<2.5&&Math.abs(a.y-b.y)<2.6){if(a.boost&&!b.inv)ram(b);else if(Math.abs(du)>1.2||ds>0){const d=du>=0?1:-1;a.target+=d*9*dt;a.u+=d*3*dt}else if(a.speed>b.speed)a.speed=b.speed;if(G.t-(G.bump||0)>.6){G.bump=G.t;call('touch',b)}}continue}if(Math.abs(ds)>3.9||Math.abs(du)>1.85||Math.abs(a.y-b.y)>1.1||a.falling||b.falling||a.inv>1||b.inv>1)continue;
    if(!a.me&&!b.me&&(a.air||b.air||!solid(secAt(a.s).type)||!solid(secAt(b.s).type)))continue; // rivais não se derrubam das pontes
    const dir=du>=0?1:-1,p=(1.85-Math.abs(du));if(Math.abs(du)<1.15&&Math.abs(ds)>2.5){const back=ds<0?a:b,front=ds<0?b:a;if(back.speed>front.speed){const v=back.speed-front.speed;if(!back.net)back.speed-=v*.6;if(!front.net)front.speed+=v*.25}}
    const q=p*Math.min(1,dt*9);if(!a.net){a.u+=dir*q*.5;a.target+=dir*q*.5}if(!b.net){b.u-=dir*q*.5;b.target-=dir*q*.5}if((a.me||b.me)&&G.t-(G.bump||0)>.45&&p>.3){G.bump=G.t;call('touch',a.me?b:a)}}}

/* ---------- desafios ---------- */
// tipo: tempo (k = ritmo exigido), limpo (sem bater nem cair), aneis (fração), cacada (vencer saindo de último), turbo (segundos de turbo), saltos (todas as rampas)
const DESAFIOS=[
 {nome:'Contra o relógio',w:0,tipo:'tempo',k:.92,v:31,hard:.15,goal:1150,premio:60},
 {nome:'Lataria intacta',w:1,tipo:'limpo',v:31,hard:.3,goal:1000,premio:70},
 {nome:'Caça aos anéis',w:3,tipo:'aneis',k:.7,v:31,hard:.25,goal:1200,premio:80},
 {nome:'De último a primeiro',w:2,tipo:'cacada',cup:0,premio:100},
 {nome:'Pé embaixo',w:3,tipo:'turbo',k:8,v:33,hard:.3,goal:1350,premio:100},
 {nome:'Gelo fino',w:4,tipo:'limpo',v:34,hard:.5,goal:1250,premio:120},
 {nome:'Relógio na mata',w:1,tipo:'tempo',k:.98,v:35,hard:.45,goal:1400,premio:130},
 {nome:'Ouro na neve',w:4,tipo:'aneis',k:.8,v:35,hard:.5,goal:1400,premio:140},
 {nome:'Ultrapassagem no cânion',w:3,tipo:'cacada',cup:2,premio:170},
 {nome:'Turbo nas raízes',w:2,tipo:'turbo',k:10,v:36,hard:.55,goal:1600,premio:180},
 {nome:'Contra a madrugada',w:5,tipo:'tempo',k:1.03,v:38,hard:.7,goal:1650,premio:240},
 {nome:'Rei da noite',w:5,tipo:'cacada',cup:4,premio:350},
 {nome:'Debaixo de chuva',w:0,clima:'chuva',tipo:'limpo',v:32,hard:.3,goal:1100,premio:110},
 {nome:'Sem ver um palmo',w:1,clima:'neblina',tipo:'tempo',k:.92,v:33,hard:.35,goal:1300,premio:130},
 {nome:'Olho na areia',w:3,clima:'areia',tipo:'cacada',cup:1,premio:150},
 {nome:'Nevasca',w:4,clima:'nevasca',tipo:'cacada',cup:3,premio:220}];
function makeDesafio(i){const d=DESAFIOS[i],seed=i*6151+907,clima=d.clima||'';
  if(d.tipo==='cacada')makeTrack({n:3,race:1,clima,cup:d.cup,des:d,seed,w:d.w,v:30+d.cup*1.7,hard:Math.min(1,.1+d.cup*.17),goal:1700+d.cup*110});
  else makeTrack({n:2,clima,des:d,aneis:d.tipo==='aneis',seed,w:d.w,v:d.v,hard:d.hard,goal:d.goal*1.15});
  if(d.tipo==='tempo')L.limite=Math.ceil(L.end/(L.v*d.k)+2)}
// situação do desafio: texto do placar, fração cumprida e se já falhou
function metaDesafio(){const d=L.des,t=d.tipo;
  if(t==='tempo'){const f=Math.max(0,L.limite-G.rt);return{txt:f.toFixed(1).replace('.',',')+' s',k:f/L.limite,falhou:f<=0}}
  if(t==='limpo')return{txt:'Sem bater',k:G.s/L.end,falhou:G.hits+G.falls>0};
  if(t==='aneis'){const q=Math.ceil(L.stars.length*d.k);return{txt:G.aneis+' de '+q+' anéis',k:G.aneis/q,ok:G.aneis>=q}}
  if(t==='turbo')return{txt:Math.min(d.k,G.tb||0).toFixed(0)+' de '+d.k+' s de turbo',k:(G.tb||0)/d.k,ok:(G.tb||0)>=d.k};
  return{txt:'Chegue em 1º',k:0}}
const textoDesafio=d=>({tempo:'Chegue antes do tempo acabar.',limpo:'Termine sem bater nem cair.',aneis:'Pegue '+Math.round(d.k*100)+'% dos anéis.',turbo:'Use '+d.k+' segundos de turbo na pista.',cacada:'Largue em último e vença a corrida.'})[d.tipo];
