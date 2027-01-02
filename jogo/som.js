// Som: motores por tipo de carro, pneus por tipo de piso, itens, batidas e uma música para cada cenário.
// Motores e efeitos são sintetizados na hora. As músicas foram compostas em TEMAS (fim do arquivo) e gravadas em s/*.mp3.
// este jogo não tem festa em 3D, túnel com eco nem prova de carro: aqui ficam os valores fixos
const TAU=Math.PI*2,emFesta=false,tunK=0,CARROID=CARS.map(c=>c.type),montado=()=>save,leve=matchMedia('(pointer:coarse)').matches;
let AC=null,saida=null,busM=null,busF=null,busC=null,eco=null,ecoN={},ruidoB=null;
const NS={}; // sons contínuos: pneu, terra, vento, turbo
const semi=(f,n)=>f*Math.pow(2,n/12),hz=m=>440*Math.pow(2,(m-69)/12);
function audio(){if(AC){if(AC.state==='suspended')AC.resume();return}if(!save.sound)return;
  try{AC=new(window.AudioContext||webkitAudioContext)()}catch(e){return}
  const g=v=>{const q=AC.createGain();q.gain.value=v;return q},cp=AC.createDynamicsCompressor();cp.threshold.value=-14;cp.ratio.value=5;cp.attack.value=.004;cp.release.value=.18;saida=g(.9);saida.connect(cp).connect(AC.destination);busM=g(.36);busF=g(1.7);busC=g(0);for(const b of[busM,busF,busC])b.connect(saida);
  const sr=AC.sampleRate;ruidoB=AC.createBuffer(1,sr*2,sr);{const d=ruidoB.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1}
  eco=AC.createConvolver();const ev=g(.5);eco.connect(ev).connect(saida);eco.v=ev;const em=g(.3);busM.connect(em).connect(eco);eco.m=em;
  const nz=(...fs)=>{const s=AC.createBufferSource(),o=g(0);s.buffer=ruidoB;s.loop=true;s.start(0,Math.random());for(const[t,f,q,v]of fs){const b=AC.createBiquadFilter(),k=g(v);b.type=t;b.frequency.value=f;b.Q.value=q;s.connect(b).connect(k).connect(o);(o.fl=o.fl||[]).push(b)}o.connect(busF);return o};
  NS.pneu=nz(['bandpass',940,26,3.4],['bandpass',1430,30,2.6],['bandpass',2210,24,1.2],['highpass',2600,.7,.07]);NS.terra=nz(['bandpass',420,.7,1],['bandpass',1900,.8,.55]);NS.neve=nz(['bandpass',2600,1.4,.8],['bandpass',700,.9,.6]);NS.vento=nz(['bandpass',560,.5,1]);NS.jato=nz(['bandpass',900,.9,1.2],['highpass',3200,.6,.35],['lowpass',180,1,1.6]);NS.chuva=nz(['highpass',3800,.5,.5],['bandpass',1300,.5,.3])}
// eco do lugar: túnel comprido, cidade média, campo aberto quase nada
function ecoDe(w){if(ecoN.w===w)return;ecoN.w=w;const[t,v,lp]=[[1.1,.5,.5],[.5,.25,.7],[2.1,.75,.55],[1.3,.28,.5],[.6,.16,.8],[1.5,.6,.45]][w],sr=AC.sampleRate,b=AC.createBuffer(2,sr*t,sr);for(let c=0;c<2;c++){const d=b.getChannelData(c);let y=0;for(let i=0;i<d.length;i++){y+=(Math.random()*2-1-y)*lp;d[i]=y*Math.pow(1-i/d.length,2.6)}}eco.buffer=b;eco.v.gain.value=v}

/* ---------- motores ---------- */
// cil: cilindros; lo/hi: giro mínimo e máximo; mar: marchas; irr: irregularidade entre os cilindros; res: ressonância do escape; tau: duração de cada explosão
const MOTOR={
 buggy:{cil:4,lo:950,hi:5200,mar:4,irr:.34,des:.05,res:92,tau:.011,rui:.35,sat:2.2,form:[[150,8,1.2],[720,5,1.4]],lp:[900,2600],vol:.5},
 jipe:{cil:6,lo:800,hi:4100,mar:5,irr:.3,des:.03,res:64,tau:.016,rui:.5,sat:3,form:[[95,10,1],[430,5,1.2]],lp:[700,2100],vol:.44,sopro:1},
 cupe:{cil:6,lo:1100,hi:8300,mar:6,irr:.12,des:0,res:140,tau:.006,rui:.18,sat:2.4,form:[[310,6,1.2],[1250,6,1.6]],lp:[1300,5200],vol:.42,turbina:.5},
 stock:{cil:8,lo:1300,hi:9000,mar:4,irr:.5,des:.11,res:78,tau:.01,rui:.42,sat:4.2,form:[[120,11,1],[520,7,1.2],[1900,4,1.4]],lp:[1400,4800],vol:.42,estalo:1},
 proto:{cil:6,lo:2200,hi:8600,mar:7,irr:.08,des:0,res:180,tau:.0045,rui:.22,sat:3,form:[[420,7,1.3],[2300,6,1.8]],lp:[1700,6200],vol:.4,turbina:1},
 formula:{cil:10,lo:4200,hi:18000,mar:7,irr:.05,des:0,res:420,tau:.0019,rui:.14,sat:3.4,form:[[900,5,1.1],[2700,9,1.5],[5200,4,1.6]],lp:[3400,11000],vol:.36,estalo:1},
 chefe:{cil:8,lo:620,hi:3000,mar:5,irr:.45,des:.07,res:48,tau:.02,rui:.7,sat:4.5,form:[[70,12,1],[330,6,1.2]],lp:[600,2000],vol:.5,sopro:1}};
const curva=k=>{const c=new Float32Array(1024);for(let i=0;i<1024;i++){const x=i/511.5-1;c[i]=Math.tanh(x*k+.12*k*.25)/Math.tanh(k)}return c};
// uma volta gravada de explosões, no giro rp, que depois é acelerada ou freada
const volta={};function ronco(t,rp){const k=t+rp;if(volta[k])return volta[k];const M=MOTOR[t],sr=AC.sampleRate,cyc=Math.round(sr*120/rp),N=Math.max(6,Math.ceil(sr*.9/cyc)),n=cyc*N,d=new Float32Array(n),r=rng(rp|0),amp=[...Array(M.cil)].map(()=>1-M.irr*r()),off=[...Array(M.cil)].map((_,i)=>(i+(i%2?M.des*2:0)+(i%4===3?-M.des:0))/M.cil),L1=Math.min(n,sr*M.tau*7|0),w=TAU*M.res/sr;
  for(let c=0;c<N;c++)for(let i=0;i<M.cil;i++){const a=amp[i]*(.9+.2*r()),p=(c+off[i])*cyc+(r()-.5)*cyc*.004|0;let y=0;for(let j=0;j<L1;j++){const e=Math.exp(-j/(sr*M.tau)),at=Math.min(1,j/(sr*.0004));y+=((r()*2-1)-y)*.45;d[(p+j)%n]+=a*e*at*(Math.cos(w*j)+.45*Math.cos(w*2.7*j)+y*M.rui*2)}}
  let m=0,s=0;for(const v of d)s+=v;s/=n;for(let i=0;i<n;i++){d[i]-=s;m=Math.max(m,Math.abs(d[i]))}const b=AC.createBuffer(1,n,sr);const o=b.getChannelData(0);for(let i=0;i<n;i++)o[i]=d[i]/m;return volta[k]=b}
function novoMotor(t){const M=MOTOR[t],G1=v=>{const g=AC.createGain();g.gain.value=v;return g},o={t,M,rpm:M.lo,mar:0,troca:0,cam:[],g:G1(0),pan:AC.createStereoPanner?AC.createStereoPanner():G1(1)},mix=G1(1),sh=AC.createWaveShaper();sh.curve=curva(M.sat);
  for(const f of[.16,.42,.82]){const rp=Math.round(lerp(M.lo,M.hi,f)),s=AC.createBufferSource(),g=G1(0);s.buffer=ronco(t,rp);s.loop=true;s.connect(g).connect(mix);s.start(0,Math.random()*.5);o.cam.push({s,g,rp})}
  let n=mix;n.connect(sh);n=sh;for(const[f,db,q]of M.form){const b=AC.createBiquadFilter();b.type='peaking';b.frequency.value=f;b.gain.value=db;b.Q.value=q;n.connect(b);n=b}o.lp=AC.createBiquadFilter();o.lp.type='lowpass';o.lp.Q.value=.8;n.connect(o.lp);o.lp.connect(o.g);o.g.connect(o.pan).connect(busM);
  if(M.turbina){o.ap=AC.createOscillator();o.ap.type='triangle';o.apg=G1(0);o.ap.connect(o.apg).connect(o.g);o.ap.start()}
  o.fim=()=>{o.g.gain.setTargetAtTime(0,AC.currentTime,.05);setTimeout(()=>{for(const c of o.cam)c.s.stop();o.ap&&o.ap.stop();o.pan.disconnect()},400)};return o}
// giro e marcha saem da velocidade; gas de 0 a 1
function rodaMotor(o,v,vmax,gas,ar,vol,pan,dt,dop=1){const M=o.M,now=AC.currentTime,x=clamp(v/vmax,0,1.12);let alvo;if(v<1.5){o.mar=0;alvo=lerp(M.lo,M.hi,gas*.62)+(gas>.3?Math.sin(now*9)*M.hi*.05:0)}
  else{const lim=i=>Math.pow((i+1)/M.mar,.82);let m=o.mar;if(m<M.mar-1&&x>lim(m)*.985)m++;else if(m>0&&x<lim(m-1)*.8)m--;if(m!==o.mar){if(m>o.mar){o.troca=.11;if(M.estalo&&o.eu&&gas>.5)estalo(.16)}o.mar=m}alvo=clamp(x/lim(o.mar),.28,1.04)*M.hi}
  if(ar)alvo=Math.min(M.hi*1.05,alvo*1.18);o.troca=Math.max(0,o.troca-dt);o.rpm+=(alvo-o.rpm)*Math.min(1,dt*(alvo>o.rpm?9:13));const k=clamp((o.rpm-M.lo)/(M.hi-M.lo),0,1.1),c=.03,w=[.16,.42,.82];
  o.cam.forEach((q,i)=>{const a=i?w[i-1]:-1,b=w[i],d=i<2?w[i+1]:3,z=k<b?(i?clamp((k-a)/(b-a),0,1):1):(i<2?clamp((d-k)/(d-b),0,1):1);q.g.gain.setTargetAtTime(Math.sin(z*Math.PI/2)*.8,now,c);q.s.playbackRate.setTargetAtTime(o.rpm/q.rp*dop*(1+.004*Math.sin(now*31+i)),now,c)});
  const abre=clamp(.25+gas*.75,0,1)*(o.troca>0?.35:1);o.lp.frequency.setTargetAtTime(lerp(M.lp[0],M.lp[1],abre*(.35+.65*k)),now,c);o.g.gain.setTargetAtTime(vol*M.vol*(.5+.5*abre)*(o.troca>0?.55:1)*(.75+.3*k),now,c);if(o.pan.pan)o.pan.pan.setTargetAtTime(clamp(pan,-.85,.85),now,.05);
  if(o.ap){o.ap.frequency.setTargetAtTime((1700+k*6200)*dop,now,.08);o.apg.gain.setTargetAtTime(M.turbina*.05*gas*k,now,.08)}}

/* ---------- efeitos ---------- */
const env=(g,t,v,a,d)=>{g.gain.setValueAtTime(.0001,t);g.gain.linearRampToValueAtTime(v,t+a);g.gain.exponentialRampToValueAtTime(.0001,t+a+d)};
function tom(f0,f1,d,o={}){if(!AC||!save.sound)return;const t=AC.currentTime+(o.at||0),s=AC.createOscillator(),g=AC.createGain();s.type=o.tipo||'sine';s.frequency.setValueAtTime(f0,t);if(f1!==f0)s.frequency.exponentialRampToValueAtTime(f1,t+d);env(g,t,o.v||.12,o.a||.003,d);s.connect(g);g.connect(busF);if(o.eco){const e=AC.createGain();e.gain.value=o.eco;g.connect(e).connect(eco)}s.start(t);s.stop(t+d+(o.a||.003)+.03)}
function chiado(d,tipo,f0,f1,v,o={}){if(!AC||!save.sound)return;const t=AC.currentTime+(o.at||0),s=AC.createBufferSource(),b=AC.createBiquadFilter(),g=AC.createGain();s.buffer=ruidoB;b.type=tipo;b.Q.value=o.q||1;b.frequency.setValueAtTime(f0,t);b.frequency.exponentialRampToValueAtTime(f1,t+d);env(g,t,v,o.a||.002,d);s.connect(b).connect(g);g.connect(busF);if(o.eco){const e=AC.createGain();e.gain.value=o.eco;g.connect(e).connect(eco)}s.start(t,Math.random()*1.5);s.stop(t+d+.05)}
const beep=(a,b,d,t='sine',v=.13,at=0)=>tom(a,b,d,{tipo:t,v,at});
const sino=(f,d,v,at=0,e=.4)=>[[1,1],[2.76,.38],[5.4,.16],[8.9,.06]].forEach(([k,a])=>f*k<15000&&tom(f*k,f*k,d/(.6+k*.4),{v:v*a,at,eco:e}));
const estalo=v=>{chiado(.09,'bandpass',900,240,v*1.6,{q:.8,eco:.5});tom(150,52,.09,{v:v})};
const SOM={
 moeda(n){const f=[1319,1480,1760,1976,2217,2637][Math.min(5,n%6)];tom(f*.75,f*.75,.07,{tipo:'square',v:.05});sino(f,.35,.17,.055,.25)},
 anel(n){const e=[0,4,7,11,12,14],b=semi(784,e[n%6]);sino(b,.9,.15,0,.7);sino(b*1.5,.8,.08,.06,.7);sino(b*2,.9,.07,.12,.8);chiado(.35,'bandpass',5200,9500,.05,{q:3,a:.05,eco:.6})},
 nitro(){tom(2400,1900,.06,{tipo:'square',v:.05});chiado(.9,'highpass',2400,6500,.22,{a:.03,eco:.3});tom(90,420,.7,{tipo:'sawtooth',v:.07,a:.12});tom(180,1260,.75,{tipo:'triangle',v:.1,a:.1,at:.05})},
 raio(){for(let i=0;i<7;i++){chiado(.05,'bandpass',3800+Math.random()*3000,900,.3,{q:2,at:i*.035});tom(1800+Math.random()*1400,180,.06,{tipo:'sawtooth',v:.07,at:i*.035})}tom(95,38,.7,{v:.34,at:.05});chiado(.7,'lowpass',1600,90,.4,{at:.08,eco:.9})},
 ima(){for(let i=0;i<5;i++)tom(130+i*45,260+i*70,.13,{tipo:'sawtooth',v:.07,at:i*.085});tom(70,140,.6,{v:.2,a:.1});sino(1568,.4,.05,.45)},
 escudo(){[523,784,1047,1568].forEach((f,i)=>sino(f,1,.07,i*.05,.9));chiado(.8,'bandpass',700,4200,.1,{q:2,a:.3,eco:.8})},
 quebraEscudo(){for(let i=0;i<9;i++)tom(2200+Math.random()*4200,1800+Math.random()*3000,.1+Math.random()*.3,{v:.06,at:Math.random()*.18,eco:.6});chiado(.4,'highpass',3000,6000,.25);tom(220,60,.25,{v:.25})},
 batida(k=1){tom(125,36,.3,{v:.42*k});chiado(.16,'lowpass',3200,300,.6*k,{eco:.5});[311,523,847,1393,2210].forEach((f,i)=>tom(f*(1+Math.random()*.05),f,.18+.3*Math.random(),{tipo:i%2?'triangle':'square',v:.045*k,at:Math.random()*.02,eco:.4}));for(let i=0;i<5;i++)chiado(.05,'bandpass',2500+Math.random()*3500,1500,.12*k,{q:4,at:.12+Math.random()*.4})},
 raspa(){chiado(.22,'bandpass',2600,1500,.28,{q:3});tom(190,90,.1,{v:.18});tom(740,690,.12,{tipo:'square',v:.03})},
 pouso(k=1){tom(92,34,.2,{v:.42*k});chiado(.16,'lowpass',900,140,.4*k);tom(1400,900,.05,{tipo:'square',v:.015})},
 rampa(){tom(70,130,.16,{v:.25});for(let i=0;i<4;i++)chiado(.03,'bandpass',1700,1300,.2,{q:5,at:i*.035})},
 faixa(){chiado(.55,'bandpass',500,5200,.3,{q:1.4,a:.05});tom(220,1400,.4,{tipo:'sawtooth',v:.05,a:.03})},
 valvula(){chiado(.34,'bandpass',4200,1300,.2,{q:1.2});for(let i=0;i<4;i++)chiado(.03,'bandpass',2600,1900,.09,{q:3,at:.05+i*.045})},
 queda(){tom(620,70,1.1,{v:.13,a:.05});chiado(1.1,'bandpass',1400,260,.12,{a:.2})},
 explode(){tom(80,24,1.3,{v:.5});chiado(1.5,'lowpass',2600,70,.8,{eco:1});for(let i=0;i<8;i++)chiado(.06,'bandpass',1500+Math.random()*3000,900,.2,{q:3,at:.2+Math.random()*.9})},
 luz(n){tom(n===4?1046:523,n===4?1046:523,n===4?.7:.2,{tipo:'square',v:.05,eco:.5});tom(n===4?2093:1046,n===4?2093:1046,n===4?.6:.16,{v:.06})},
 compra(){sino(1047,.4,.09);sino(1568,.7,.09,.09);chiado(.05,'highpass',5000,7000,.16,{at:.09})},negado(){tom(180,120,.18,{tipo:'square',v:.06})},
 combo(){[784,988,1319,1568].forEach((f,i)=>sino(f,.5,.07,i*.055,.6))},posicao(){tom(660,990,.14,{tipo:'triangle',v:.09});chiado(.25,'bandpass',900,2600,.07,{q:1})},
 vitoria(){[523,659,784,1047].forEach((f,i)=>{for(const k of[1,1.005,.5])tom(f*k,f*k,i===3?.9:.16,{tipo:'sawtooth',v:.04,a:.012,at:i*.12,eco:.6})});chiado(1.8,'bandpass',900,1400,.09,{q:.5,a:.5,eco:.5})}};

/* ---------- quadro a quadro ---------- */
let motEu=null,motRv=[],turboAnt=false,chuvaV=0;
function sound(){if(!AC||!engOk())return;const on=save.sound,now=AC.currentTime,dt=Math.min(.1,now-(sound.t||now))||.016;sound.t=now;const cor=on&&!emFesta&&!inGarage,viva=cor&&(!paused||online())&&(G.state==='play'||G.state==='grid'||G.state==='win'||G.state==='over'),w=L.w;ecoDe(tunK>.5?2:w);
  const t=CARROID[montado().car];if(!motEu||motEu.t!==t){motEu&&motEu.fim();motEu=novoMotor(t);motEu.eu=1}
  const vm=(L.v||30)*((G.st&&G.st.spd)||1)*1.22,want=!!(hold.t||down[' ']||down.shift||G.gas&&!save.ctl.auto),gas=G.state==='grid'?(want?1:.25+.2*Math.max(0,Math.sin(now*2.3))):G.state==='over'?0:G.slow>.05||G.falling||G.freio?.25:G.boost?1:G.gas===0?.3:.72;
  // na loja o motor responde quando o carro acaba de ser trocado
  const ac=clamp(1-(now-(sound.troca||-9))/1.5,0,1),loja=on&&inGarage&&ac>0;rodaMotor(motEu,loja?0:viva?G.speed:0,vm,loja?Math.sin(ac*Math.PI):gas,viva&&G.air,loja?.8:viva?1:0,0,dt);
  // os dois adversários mais próximos também roncam, com lado, distância e efeito de passagem
  const per=viva?RV.map((c,i)=>({c,i,d:c.fora||c.dead?999:Math.hypot(c.s-G.s,(c.u-G.u)*1.4)})).filter(q=>q.d<46&&rivals[q.i]).sort((a,b)=>a.d-b.d).slice(0,leve?1:2):[];
  for(let k=0;k<2;k++){const q=per.find(z=>motRv[k]&&motRv[k].id===z.i&&motRv[k].lw===L)||per.find(z=>!motRv.some(m=>m&&m.id===z.i&&m.lw===L));if(!q){if(motRv[k]){rodaMotor(motRv[k],0,vm,0,0,0,0,dt);if((motRv[k].sil=(motRv[k].sil||0)+dt)>1){motRv[k].fim();motRv[k]=null}}continue}per.splice(per.indexOf(q),1);const rt=q.c.boss?'chefe':CARROID[(q.c.cfg||RIVALS[q.c.id]||{car:0}).car|0];if(!motRv[k]||motRv[k].t!==rt||motRv[k].id!==q.i||motRv[k].lw!==L){motRv[k]&&motRv[k].fim();motRv[k]=Object.assign(novoMotor(rt),{id:q.i,lw:L})}const m=motRv[k];m.sil=0;rodaMotor(m,q.c.speed,vm,q.c.boost?1:.7,q.c.air,(q.c.boss?1:.72)*Math.pow(1-q.d/46,1.7),(q.c.u-G.u)*.13,dt,1+clamp((G.speed-q.c.speed)*Math.sign(q.c.s-G.s)*.012,-.12,.12))}
  const jogo=viva&&G.state!=='grid',chao=jogo&&!G.air&&!G.falling,sl=chao?clamp((Math.abs(G.uv)-4.2)/9,0,1)+clamp(G.slow*1.4,0,.6)+(G.freio&&G.speed>9?.5:0):0,asf=w===0||w===3||w===5?1:0,vel=clamp(G.speed/50,0,1),na=(n,v,c=.04)=>n.gain.setTargetAtTime(v,now,c);
  na(NS.pneu,asf*Math.min(1,sl)*.34);if(sl>.02)NS.pneu.fl.forEach((f,i)=>f.frequency.setTargetAtTime([940,1430,2210,2600][i]*(.9+.22*vel+.05*Math.sin(now*23+i)),now,.03));
  na(NS.terra,chao?(asf?.02:w===4?.03:.085+Math.min(1,sl)*.3)*(.3+.7*vel):0);na(NS.neve,chao&&w===4?(.05+Math.min(1,sl)*.3)*(.3+.7*vel):0);na(NS.vento,jogo?(vel*vel*.14*(G.air?1.5:1)+(L.clima==='areia'||L.clima==='nevasca'?.16+.07*Math.sin(now*.9)*Math.sin(now*2.3):0))*(1-.6*tunK):0,.1);na(NS.jato,jogo&&G.boost?.3:0,.05);NS.jato.fl[0].frequency.setTargetAtTime(G.boost?1500:700,now,.25);na(NS.chuva,cor?(L.clima==='chuva'?.24:w===5?.05:0)*(1-.8*tunK):0,.15);na(eco.v,tunK>.3&&cor?1.15:.5,.2);
  if(turboAnt&&!G.boost&&jogo)SOM.valvula();turboAnt=G.boost;
  tocaMusica(!on||!save.musica?'':emFesta?'podio':inGarage||G.state==='menu'||!$('menu').hidden?'loja':'m'+w,L.boss?1.06:1);busC.gain.setTargetAtTime((on&&save.musica?1:0)*(paused?.35:emFesta||inGarage||!$('menu').hidden?.75:.6),now,.15)}
const engOk=()=>!!world&&!!L;

/* ---------- músicas ---------- */
// Cada mp3 tem uma folga antes e depois do trecho que se repete, para a emenda não aparecer. Se o arquivo falhar, compoe() toca a partir das notas.
const DUR={loja:40.85106,m0:27.82609,m1:34.28572,m2:33.10344,m3:25.94594,m4:30,m5:36.22641,podio:30.96775};
async function arquivo(id){const q=await fetch('s/'+id+'.mp3');if(!q.ok)throw 0;const d=await q.arrayBuffer(),b=await new Promise((ok,no)=>{const p=AC.decodeAudioData(d,ok,no);p&&p.catch&&p.catch(no)});if(b.duration<DUR[id]+.12)throw 0;b.ini=.1;b.fim=.1+DUR[id];return b}
const MUS={},ORDEM=[];let tocando=null;
function tocaMusica(id,vel=1){if(tocando&&tocando.id===id){if(tocando.n)tocando.n.playbackRate.value=vel;return}if(tocando&&tocando.g){const g=tocando.g,n=tocando.n;g.gain.setTargetAtTime(0,AC.currentTime,.22);setTimeout(()=>{try{n.stop()}catch(e){}g.disconnect()},1400)}
  const q=tocando={id};if(!id)return;musica(id).then(b=>{if(tocando!==q)return;const n=AC.createBufferSource(),g=AC.createGain();n.buffer=b;n.loop=true;if(b.fim){n.loopStart=b.ini;n.loopEnd=b.fim}n.playbackRate.value=vel;g.gain.value=0;g.gain.setTargetAtTime(1,AC.currentTime,id==='podio'?.03:.35);n.connect(g).connect(busC);n.start(0,b.ini||0);q.n=n;q.g=g}).catch(()=>{})}
function musica(id){const i=ORDEM.indexOf(id);if(i>=0)ORDEM.splice(i,1);ORDEM.push(id);while(ORDEM.length>4)delete MUS[ORDEM.shift()];return MUS[id]=MUS[id]||arquivo(id).catch(()=>compoe(id))}
const ESCALA={menor:[0,2,3,5,7,8,10],maior:[0,2,4,5,7,9,11],insen:[0,1,5,7,10],dorico:[0,2,3,5,7,9,10],frigio:[0,1,4,5,7,8,10],penta:[0,3,5,7,10]};
async function compoe(id){const P=TEMAS[id],SR=32000,pas=60/P.bpm/(P.pc||4),nb=P.compassos||16,st=P.st||16,dur=nb*st*pas,X=new(window.OfflineAudioContext||webkitOfflineAudioContext)(2,Math.ceil((dur+2.6)*SR),SR),r=rng(id.length*77+P.bpm);
  const mk=(v,t)=>{const g=X.createGain();g.gain.value=v;g.connect(t);return g},cp=X.createDynamicsCompressor();cp.threshold.value=-16;cp.ratio.value=3.5;cp.connect(X.destination);const mas=mk(.8,cp),rv=X.createConvolver(),ib=X.createBuffer(2,SR*1.9,SR);for(let c=0;c<2;c++){const d=ib.getChannelData(c);let y=0;for(let i=0;i<d.length;i++){y+=(r()*2-1-y)*.55;d[i]=y*Math.pow(1-i/d.length,3)*.55}}rv.buffer=ib;rv.connect(mas);const rs=mk(1,rv);
  // barramento que abaixa a cada bumbo, para a batida respirar
  const duck=mk(1,mas),dk=t=>{if(!P.bomba)return;duck.gain.setValueAtTime(P.bomba,t);duck.gain.linearRampToValueAtTime(1,t+.24)};
  const nb0=X.createBuffer(1,SR*2,SR);{const d=nb0.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=r()*2-1}
  const sai=(g,o)=>{let n=g;if(o.pan&&X.createStereoPanner){n=X.createStereoPanner();n.pan.value=o.pan;g.connect(n)}n.connect(o.duck?duck:mas);if(o.rev)n.connect(mk(o.rev,rs))};
  const osc=(t,tp,f0,f1,d,v,o={})=>{const s=X.createOscillator(),g=X.createGain();s.type=tp;s.frequency.setValueAtTime(f0,t);if(f1&&f1!==f0)s.frequency.exponentialRampToValueAtTime(f1,t+(o.gl||d));if(o.det)s.detune.value=o.det;if(o.vib){const l=X.createOscillator(),lg=X.createGain();l.frequency.value=5.3;lg.gain.setValueAtTime(0,t);lg.gain.linearRampToValueAtTime(o.vib,t+.3);l.connect(lg).connect(s.detune);l.start(t);l.stop(t+d+.3)}g.gain.setValueAtTime(.0001,t);g.gain.linearRampToValueAtTime(v,t+(o.a||.003));if(o.sus){g.gain.setValueAtTime(v,t+Math.max(o.a||.003,d-.02));g.gain.linearRampToValueAtTime(.0001,t+d+(o.r||.06))}else g.gain.exponentialRampToValueAtTime(.0001,t+d);let n=s;if(o.lp){const b=X.createBiquadFilter();b.type='lowpass';b.Q.value=o.q||1;b.frequency.setValueAtTime(o.lp,t);if(o.lp2)b.frequency.exponentialRampToValueAtTime(o.lp2,t+d*.8);n.connect(b);n=b}n.connect(g);sai(g,o);s.start(t);s.stop(t+d+(o.r||.06)+.05)};
  const ns=(t,tp,f,d,v,o={})=>{const s=X.createBufferSource(),b=X.createBiquadFilter(),g=X.createGain();s.buffer=nb0;b.type=tp;b.frequency.value=f;b.Q.value=o.q||.8;g.gain.setValueAtTime(.0001,t);g.gain.linearRampToValueAtTime(v,t+(o.a||.001));g.gain.exponentialRampToValueAtTime(.0001,t+(o.a||0)+d);s.connect(b).connect(g);sai(g,o);s.start(t,r()*1.2);s.stop(t+d+(o.a||0)+.05)};
  // corda dedilhada (guitarra, koto): ruído que circula e vai perdendo brilho
  const cc={};const corda=(m,bri,dec)=>{const k=m+'_'+bri+'_'+dec;if(cc[k])return cc[k];const f=hz(m),N=SR/f,n=Math.floor(N),fr=N-n,len=Math.ceil(SR*Math.min(2.4,dec*3.2)),b=X.createBuffer(1,len,SR),d=b.getChannelData(0),l=new Float32Array(n+1),fb=Math.pow(.001,1/(f*dec));let y=0,p=0,u=0;for(let i=0;i<=n;i++){y+=(r()*2-1-y)*bri;l[i]=y}for(let i=0;i<len;i++){const a=l[p],q=l[(p+1)%(n+1)];const v=a*(1-fr)+q*fr;u+=(v-u)*(.45+bri*.5);d[i]=v;l[p]=u*fb;p=(p+1)%(n+1)}let mx=0;for(const v of d)mx=Math.max(mx,Math.abs(v));for(let i=0;i<len;i++)d[i]/=mx||1;return cc[k]=b};
  const pluca=(t,m,v,o={})=>{const s=X.createBufferSource(),g=X.createGain();s.buffer=corda(m,o.bri||.6,o.dec||.9);g.gain.setValueAtTime(v,t);if(o.d){g.gain.setValueAtTime(v,t+o.d);g.gain.linearRampToValueAtTime(.0001,t+o.d+.03)}if(o.bend){s.playbackRate.setValueAtTime(semi(1,-o.bend),t);s.playbackRate.linearRampToValueAtTime(1,t+.07)}s.connect(g);if(o.para)g.connect(o.para);else sai(g,o);s.start(t);if(o.d)s.stop(t+o.d+.05)};
  // guitarra com distorção: todas as cordas passam pelo mesmo amplificador
  let amp=null;const guita=(t,m,d,v)=>{if(!amp){amp=X.createGain();const sh=X.createWaveShaper(),c=new Float32Array(2048);for(let i=0;i<2048;i++){const x=i/1023.5-1;c[i]=Math.tanh(x*9+.3)}sh.curve=c;const h=X.createBiquadFilter(),l=X.createBiquadFilter(),k=X.createBiquadFilter();h.type='highpass';h.frequency.value=95;l.type='lowpass';l.frequency.value=3900;l.Q.value=.6;k.type='peaking';k.frequency.value=1500;k.gain.value=4;amp.connect(sh).connect(h).connect(k).connect(l);const a=mk(.17,mas),dl=X.createDelay(),pa=X.createStereoPanner?X.createStereoPanner():mk(1,mas);dl.delayTime.value=.017;l.connect(a);if(pa.pan)pa.pan.value=.7;l.connect(dl);const dg=mk(.11,mas);dl.connect(dg);l.connect(mk(.05,rs))}for(const k of[0,7,12])pluca(t+r()*.004,m+k,v*.3,{bri:.8,dec:d>.2?2.2:.5,d,para:amp})};
  const B0={bumbo:(t,v=1)=>{osc(t,'sine',150,44,.32,.8*v,{gl:.11});ns(t,'highpass',2500,.012,.25*v);dk(t)},caixa:(t,v=1,o={})=>{osc(t,'triangle',215,160,.13,.28*v,o);ns(t,'bandpass',2300,o.d||.19,.55*v,{q:.5,...o});ns(t,'highpass',5200,.11,.2*v)},chimbal:(t,v=1,ab)=>ns(t,'highpass',7600,ab?.24:.045,.17*v,{pan:.25}),palma:(t,v=1)=>{for(const k of[0,.011,.022])ns(t+k,'bandpass',1400,k?.14:.02,.4*v,{q:1.3,rev:.35})},tambor:(t,f,v=1,p=0)=>{osc(t,'sine',f*1.5,f,.42,.62*v,{gl:.07,pan:p,rev:.22});ns(t,'lowpass',900,.05,.35*v,{pan:p})},taiko:(t,v=1)=>{osc(t,'sine',112,54,.75,.85*v,{gl:.12,rev:.4});osc(t,'triangle',170,82,.2,.25*v);ns(t,'lowpass',620,.1,.7*v,{rev:.3})},conga:(t,f,v=1,p=0)=>{osc(t,'sine',f*1.12,f,.2,.42*v,{gl:.04,pan:p,rev:.15});ns(t,'bandpass',f*4,.018,.3*v,{pan:p})},ganza:(t,v=1)=>ns(t,'highpass',6200,.05,.13*v,{a:.012,pan:-.3}),prato:(t,v=1)=>{ns(t,'highpass',5200,1.5,.3*v,{rev:.3});ns(t,'bandpass',3300,.6,.14*v,{q:.5})}};
  const I={...B0,osc,ns,pluca,guita,baixo:(t,m,d,v=1,o={})=>{osc(t,o.tp||'sawtooth',hz(m),0,d,.3*v,{lp:o.lp||900,lp2:o.lp2||240,q:o.q||3,sus:o.sus,duck:1});osc(t,'sine',hz(m),0,d,.34*v,{sus:o.sus,duck:1})},
    cama:(t,ms,d,v=1,o={})=>ms.forEach((m,i)=>{for(const k of[-9,8])osc(t,'sawtooth',hz(m),0,d,.045*v,{a:o.a||.18,sus:1,r:.35,det:k,lp:o.lp||1500,pan:k<0?-.45:.45,rev:.3,duck:1})}),
    lead:(t,m,d,v=1,o={})=>{for(const k of[-7,6])osc(t,o.tp||'sawtooth',hz(m),0,d,.1*v,{a:.012,sus:1,r:.12,det:k,lp:o.lp||2900,vib:14,rev:.35,pan:o.pan||0})},
    sino:(t,m,d,v=1,p=0)=>{for(const[k,a]of[[1,1],[2.76,.3],[5.4,.1]])if(hz(m)*k<14000)osc(t,'sine',hz(m)*k,0,d/(.5+k*.5),.15*v*a,{pan:p,rev:.5})},
    marimba:(t,m,v=1,p=0)=>{osc(t,'sine',hz(m),0,.42,.3*v,{pan:p,rev:.25});osc(t,'sine',hz(m)*3.93,0,.07,.09*v,{pan:p});ns(t,'bandpass',hz(m)*2,.012,.12*v,{pan:p})},
    metal:(t,m,d,v=1,p=0)=>{for(const k of[-6,0,7])osc(t,'sawtooth',hz(m),0,d,.085*v,{a:.028,sus:1,r:.09,det:k,lp:700,lp2:3300,q:.8,pan:p,rev:.28})},
    piano:(t,m,d,v=1,p=0)=>{osc(t,'sine',hz(m),0,d,.17*v,{pan:p,rev:.2});osc(t,'sine',hz(m)*2,0,d*.6,.05*v,{pan:p});osc(t,'sine',hz(m)*14,0,.05,.02*v,{pan:p})},
    flauta:(t,m,d,v=1)=>{osc(t,'triangle',semi(hz(m),-.5),hz(m),d,.2*v,{a:.05,gl:.09,sus:1,r:.14,vib:22,rev:.5});ns(t,'bandpass',hz(m)*2,d,.06*v,{a:.04,q:3,rev:.4})}};
  // notação: cada letra é um passo; 0-9 e a-e são graus da escala, '-' segura, '.' é pausa
  const grau=(s,i)=>{const c=s[i];return c===undefined||c==='.'||c==='-'?null:parseInt(c,16)},seg=(s,i)=>{let n=1;while(s[i+n]==='-')n++;return n};
  const E=ESCALA[P.esc],nota=g=>P.tom+E[g%E.length]+12*Math.floor(g/E.length);
  const mel=(t,s,i,f)=>{const g=grau(s,i);if(g!==null)f(t,nota(g),seg(s,i)*pas)};
  for(let b=0;b<nb;b++){const ac=P.ac[b%P.ac.length];for(let i=0;i<st;i++){const t=(b*st+i+(i%2?(P.suingue||0):0))*pas+.003;P.toca(I,{t,b,i,ac,r,pas,mel,x:(s,v=i)=>s[v%s.length]==='x'||s[v%s.length]==='X',X:s=>s[i%s.length]==='X',nota})}if(b%4===0)await 0}
  const q=await new Promise((ok,no)=>{const z=X.startRendering();X.oncomplete=e=>ok(e.renderedBuffer);z&&z.catch&&z.catch(no)}),n=Math.round(dur*SR),out=AC.createBuffer(2,n,SR);let mx=0;
  for(let c=0;c<2;c++){const a=q.getChannelData(Math.min(c,q.numberOfChannels-1)),o=out.getChannelData(c);for(let i=0;i<n;i++)o[i]=a[i]+(i+n<a.length?a[i+n]:0);for(let i=0;i<n;i+=3)mx=Math.max(mx,Math.abs(o[i]))}
  for(let c=0;c<2;c++){const o=out.getChannelData(c);for(let i=0;i<n;i++)o[i]*=.8/mx}return out}

// ac = tônica de cada compasso em semitons; toca() é chamada a cada passo
const TEMAS={
 // loja e menu: groove calmo de oficina
 loja:{bpm:94,tom:57,esc:'dorico',ac:[0,0,5,5,-2,-2,3,7],suingue:.16,toca(I,{t,b,i,ac,x,mel,nota}){const R=57+ac;if(x('x..x......x..x..'))I.bumbo(t,.8);if(x('....x.......x...'))I.caixa(t,.55,{rev:.1});if(i%2===0)I.chimbal(t,i%4===2?1:.6,i===14);if(x('....x..x....x...')&&b%2)I.ganza(t);
   if(i===0||i===7||i===10&&b%2)for(const[k,m]of[0,3,7,10,14].entries())I.piano(t+k*.006,R+m,i===0?1.1:.35,.75,(k-2)*.15);const B=['0..0..7...a.c.a.','0..0..7.a...3.5.'][b%2],c=B[i];if(c!=='.')I.baixo(t,R-24+parseInt(c,16),.2,.9,{lp:600,q:2});
   if(b>=8)mel(t,['..7-9-7-5-4-5---','....5-7-9---7---','..b-9-7-9-7-5---','4---5---7-------'][b%4],i,(t,m,d)=>I.lead(t,m+12,d,.42,{tp:'triangle',lp:2200}))}},
 // cidade em ruínas: rock pesado com batida quebrada
 m0:{bpm:138,tom:40,esc:'menor',ac:[0,0,3,5,0,0,8,10],toca(I,{t,b,i,ac,x,pas,mel,X}){const cheio=b>=8;if(x('x..x..x...x..x..'))I.bumbo(t);if(x('....x.......x..'+(b%4===3?'x':'.')))I.caixa(t,1,{rev:.12});if(b%4===3&&i>12)I.caixa(t,.6);if(i%2===0)I.chimbal(t,i%4?.6:1,cheio&&i%4===0);if(i===0&&b%8===0)I.prato(t);
   const g=cheio?'X--X--X-x.xxX-x.':'x.xxx.xxx.xxX-xx';if(x(g))I.guita(t,40+ac,X(g)?pas*2.6:pas*.75,X(g)?1:.8);if(i%2===0)I.baixo(t,28+ac,pas*1.7,.85,{lp:1100,lp2:420});
   if(cheio)mel(t,['7---9-8-7---4---','7---9-b-a---9---','c---b-9-7---9---','b---a---9-8-6---'][b%4],i,(t,m,d)=>I.lead(t,m+24,d,.6,{lp:3400}))}},
 // floresta de bambu: koto, flauta e tambores japoneses
 m1:{bpm:112,tom:50,esc:'insen',ac:[0,0,-4,0,0,5,-4,-2],toca(I,{t,b,i,ac,x,pas,mel,X}){const c=b%4===3?'X..x..x.X.x.xxxx':'X.....x.X..x..x.';if(x(c))I.taiko(t,X(c)?1:.55);if(x('....x.......x...')&&b>=4)I.ns(t,'bandpass',1900,.06,.4,{q:6,rev:.4});if(i%2&&b>=4)I.ganza(t,.8);if(i===0)I.baixo(t,38+ac,pas*10,.6,{lp:420,lp2:160,sus:1});if(b>=8&&i%4===0)I.bumbo(t,.5);
   mel(t,['5-4-2-4-5-7-5---','4-2-1-2-4---2-1-','0-2-4-5-7-5-4-2-','4-5-4-2-1-0-----'][b%4],i,(t,m)=>I.pluca(t,m+12,.4,{bri:.72,dec:1.5,rev:.35,pan:-.2,bend:i%8===0?1:0}));if(i%8===6)I.pluca(t,62+ac,.18,{bri:.8,dec:.8,pan:.4,rev:.3});
   if(b>=8)mel(t,['a-------9---7---','9-----7-5-------','7---9---a---c---','b-------a-------'][b%4],i,(t,m,d)=>I.flauta(t,m,d,.75))}},
 // túnel de raízes: percussão tribal em doze por oito
 m2:{bpm:116,pc:3,st:12,tom:45,esc:'dorico',ac:[0,0,-2,-2,3,3,-2,0],toca(I,{t,b,i,ac,x,pas,mel}){if(x('x.....x..x..'))I.tambor(t,62,1);if(x('...x..x..x.x'))I.conga(t,196,.8,-.35);if(x('.xx..x.xx..x'))I.conga(t,262,.55,.35);if(b%4===3&&i>5)I.conga(t,[330,294,262,220,196,175][i-6],.9,(i-8)*.15);I.ganza(t,i%3?.6:1.2);if(x('..x..x..x..x')&&b>=4)I.ns(t,'bandpass',2500,.03,.3,{q:9,pan:.5,rev:.2});
   if(i===0){I.osc(t,'sawtooth',hz(33+ac),0,pas*12,.13,{sus:1,a:.2,r:.3,lp:260,q:4});I.cama(t,[57+ac,64+ac],pas*12,.5,{lp:700})}if(x('x..x.x......'))I.baixo(t,33+ac,pas*1.6,.8,{lp:500,tp:'triangle'});
   mel(t,['7.97.49.77.4','5.75.27.55.2','9.b9.7b.99.7','7.97.45.42.0'][(b>>1)%4],i,(t,m)=>I.marimba(t,m+12,.9,i%2?.3:-.3));if(b>=8)mel(t,['e-----b-----','c-----9-----','b--c--e-----','9-----------'][b%4],i,(t,m,d)=>I.flauta(t,m,d,.6))}},
 // cânion do deserto: guitarra de faroeste a galope
 m3:{bpm:148,tom:52,esc:'frigio',ac:[0,0,1,0,0,5,1,0],toca(I,{t,b,i,ac,x,pas,mel}){if(x('x.....x.x.....x.'))I.bumbo(t,.9);if(x('....x.......x...'))I.caixa(t,.85,{rev:.3});if(x('x.xxx.xxx.xxx.xx'))I.conga(t,i%4?330:247,.4,-.3);if(i%4===2)I.chimbal(t,.9);if(x('..xx..xx..xx..xx'))I.ganza(t,.8);
   if(x('x.xxx.xxx.xxx.xx'))I.pluca(t,40+ac,.34,{bri:.5,dec:.5,d:pas*.9});if(i%4===0)I.baixo(t,(i%8?35:28)+ac,pas*3,.8,{lp:700,lp2:300});if(b%2===0&&i===0)for(const[k,m]of[0,7,12,16,19].entries())I.pluca(t+k*.022,52+ac+m,.17,{bri:.55,dec:1.8,rev:.4,pan:.3});
   mel(t,['7---8-7---5-4---','2---4-5---4-----','7---8-a---8-7---','5-4-2-1---0-----'][b%4],i,(t,m,d)=>{I.pluca(t,m+(b>=8?12:0),.5,{bri:.9,dec:1.6,rev:.5,bend:d>pas*3?1:0});if(b>=8)I.pluca(t+pas*.5,m,.22,{bri:.9,dec:1,rev:.4,pan:-.4})});if(b>=12&&i===0)I.cama(t,[64+ac,71+ac],pas*16,.55,{lp:1800});if(i===0&&b===8)I.prato(t,.8)}},
 // serra nevada: eletrônica clara com sinos
 m4:{bpm:128,tom:57,esc:'menor',ac:[0,-4,3,-2],bomba:.35,toca(I,{t,b,i,ac,x,pas,mel}){const cheio=b>=4;if(i%4===0)I.bumbo(t,cheio?1:.6);if(x('....x.......x...'))I.palma(t,.8);if(i%4===2&&cheio)I.chimbal(t,1,true);if(i%2)I.chimbal(t,.45);if(i===0&&b%8===0)I.prato(t,.7);const t3=[0,3].includes(((ac%12)+12)%12)&&ac===0?[0,3,7]:ac===0?[0,3,7]:[0,4,7];
   if(i===0)I.cama(t,[...t3,12,...(cheio?[t3[1]+12]:[])].map(m=>57+ac+m),pas*15.5,1.1,{lp:cheio?3200:1400,a:.05});if(i%4!==0)I.baixo(t,33+ac,pas*.85,.85,{lp:800});const ar=[0,7,12,t3[1]+12,7,12,19,12];I.sino(t,69+ac+ar[i%8],.5,i%4?.35:.55,i%2?.45:-.45);
   if(b>=8)mel(t,['b---9---7-9-b---','c---b---9-------','e---c---b-c-b---','9---a---b-------'][b%4],i,(t,m,d)=>I.lead(t,m+12,d,.55,{lp:4200}))}},
 // cidade à noite: sintetizadores dos anos 80
 m5:{bpm:106,tom:54,esc:'menor',ac:[0,-4,3,-2,0,-4,5,7],bomba:.4,toca(I,{t,b,i,ac,x,pas,mel}){if(i%4===0)I.bumbo(t);if(x('....x.......x...')){I.caixa(t,1,{rev:.75,d:.26})}if(i%2===0)I.chimbal(t,i%4?1:.5,i%4===2&&b>=8);if(b%8===7&&i>9)I.tambor(t,[196,175,147,131,110,98][i-10],.9,(i-12)*.2);if(i===0&&b%8===0)I.prato(t,.8);
   I.baixo(t,30+ac+(i%8===6?12:0),pas*.8,.8,{lp:1400,lp2:300,q:5});const mn=ac===0||ac===5||ac===7;if(i===0)I.cama(t,[0,mn?3:4,7,10].map(m=>54+ac+m),pas*15,1,{lp:1300});const ar=[0,mn?3:4,7,12,mn?15:16,12,7,mn?3:4];if(b>=4)I.osc(t,'square',hz(66+ac+ar[i%8]),0,pas*.9,.035,{lp:2600,lp2:700,pan:i%2?.5:-.5,rev:.3});
   if(b>=8)mel(t,['7-----9-b-----9-','7-----5-4-------','9-----b-c-----b-','9---8---7-------'][b%4],i,(t,m,d)=>I.lead(t,m+12,d,.75,{lp:2600}))}},
 // pódio: fanfarra de campeão
 podio:{bpm:124,tom:60,esc:'maior',ac:[0,7,9,5,0,7,5,0],compassos:16,toca(I,{t,b,i,ac,x,pas,mel}){const A=ac>7?ac-12:ac;if(i%4===0)I.bumbo(t,.9);if(x('....x.......x...')){I.caixa(t,.7,{rev:.25});I.palma(t,.9)}if(x('..x...x...x...x.'))I.chimbal(t,1,true);if(b%4===3&&i>7)I.caixa(t,.25+.07*(i-8));if(i===0&&b%4===0)I.prato(t);
   if(i%2===0)I.baixo(t,36+A+(i%8===6?7:0),pas*1.6,.85,{lp:900});const tr=ac===9?[0,3,7]:[0,4,7];if(x('x..x..x...x.x...'))for(const[k,m]of tr.entries())I.metal(t,60+A+m,pas*(i===12?3:1.6),.7,(k-1)*.45);if(i===0)I.cama(t,tr.map(m=>60+A+m),pas*15,.7,{lp:2400});
   mel(t,b<8?['7--7--7-9---b---','b--b--9-8-------','9--9--b-c---b---','a---9---7-------'][b%4]:['e---c-b-9---b---','b---9-8-b-------','c---b-9-7---9---','a---b---c-d-e---'][b%4],i,(t,m,d)=>{I.metal(t,m,d*.9,1.15);I.metal(t,m+12,d*.9,.45,.3)});if(b>=8&&i%2===0)I.sino(t,84+A+[0,tr[1],7,12][(i/2)%4],.4,.3,i%4?.5:-.5)}}};

// trovão: estalo seco e ronco comprido, um pouco depois do clarão
function trovao(at){chiado(.25,'bandpass',1800,300,.25,{at,q:.6,eco:.8});chiado(3.2,'lowpass',520,60,.75,{at:at+.05,a:.08,eco:1});chiado(2.2,'lowpass',240,50,.6,{at:at+.7,a:.3,eco:1})}
