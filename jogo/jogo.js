// Interface, som, controles, campeonato e laço principal.
/* ---------- dados salvos (mantém o progresso da primeira versão) ---------- */
let save={level:1,stars:0,paint:0,own:[0],sound:true,car:0,decal:1,rim:0,wing:0,cars:[0],decals:[0,1],rims:[0],wings:[0],parts:{motor:0,turbo:0,pneu:0},cups:[],run:null,best:{},med:{},nick:''};
try{save=Object.assign(save,JSON.parse(localStorage.getItem('bugginho')||'{}'))}catch(e){}
const store=()=>{try{localStorage.setItem('bugginho',JSON.stringify(save))}catch(e){}},myStats=()=>statsOf(save.car,save.parts);

/* ---------- som ---------- */
let AC=null,eng=[],engG=null,engF=null,wndG=null,trbG=null;
function audio(){if(AC||!save.sound)return;try{AC=new(window.AudioContext||webkitAudioContext)();engF=AC.createBiquadFilter();engF.type='lowpass';engF.frequency.value=500;engG=AC.createGain();engG.gain.value=0;engF.connect(engG).connect(AC.destination);
  eng=[['sawtooth',1],['square',.5],['sawtooth',1.51]].map(([t,k])=>{const o=AC.createOscillator(),g=AC.createGain();o.type=t;g.gain.value=k===1?.6:.35;o.connect(g).connect(engF);o.start();o.k=k;return o});
  const b=AC.createBuffer(1,AC.sampleRate*2,AC.sampleRate),d=b.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1;const ns=(f,q)=>{const s=AC.createBufferSource(),fl=AC.createBiquadFilter(),g=AC.createGain();s.buffer=b;s.loop=true;fl.type='bandpass';fl.frequency.value=f;fl.Q.value=q;g.gain.value=0;s.connect(fl).connect(g).connect(AC.destination);s.start();return g};wndG=ns(700,.5);trbG=ns(2400,1.2)}catch(e){AC=null}}
function beep(f0,f1,d,type='sine',v=.13,at=0){if(!AC||!save.sound)return;const t=AC.currentTime+at,o=AC.createOscillator(),g=AC.createGain();o.type=type;o.frequency.setValueAtTime(f0,t);o.frequency.exponentialRampToValueAtTime(f1,t+d);g.gain.setValueAtTime(v,t);g.gain.exponentialRampToValueAtTime(.001,t+d);o.connect(g).connect(AC.destination);o.start(t);o.stop(t+d)}
function sound(){if(!engG)return;const on=save.sound&&!paused&&(G.state==='play'||G.state==='grid'||G.state==='win'),gear=(G.speed%13)/13,f=42+gear*46+G.speed*.9+(G.boost?18:0)+(G.air?22:0);for(const o of eng)o.frequency.value=f*o.k;engF.frequency.value=380+gear*420+(G.boost?700:0);const L2=(g,v)=>g.gain.value=lerp(g.gain.value,on?v:0,.12);L2(engG,.055);L2(wndG,clamp(G.speed/50,0,1)*.035);L2(trbG,G.boost?.05:0)}

/* ---------- interface ---------- */
const STAR='<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 1.8l3.1 6.6 7.1.9-5.2 5 1.3 7.1L12 17.900l-6.300 3.500L7 14.300l-5.200-5 7.100-.9z" fill="#ffc21a" stroke="#241510" stroke-width="1.6" stroke-linejoin="round"/></svg>';
$('life').innerHTML='<svg viewBox="0 0 24 24"><path d="M12 21C5 15.500 2 12 2 7.800 2 4.600 4.400 2.600 7 2.600c2 0 3.800 1.100 5 3 1.200-1.900 3-3 5-3 2.600 0 5 2 5 5.200C22 12 19 15.500 12 21z" fill="#d8391d" stroke="#fff" stroke-width="2"/></svg>'.repeat(3);
const race=()=>G.mode==='corrida',online=()=>race()&&!!L.online,ord=n=>n+'º';
const hud=()=>{[...$('life').children].forEach((e,i)=>e.classList.toggle('off',i>=G.hearts));$('life').setAttribute('aria-label',G.hearts+' vidas');$('stars').innerHTML=STAR+G.got;const b=RV[0]&&RV[0].boss?RV[0]:null;$('boss').hidden=!b;if(b)$('boss').innerHTML='<b>'+b.name+'</b><span role="img" aria-label="Energia do chefão: '+b.hp+' de '+b.max+'">'+Array.from({length:b.max},(_,i)=>`<i class="${i<b.hp?'on':''}"></i>`).join('')+'</span>'};
let tt;function toast(t,ms=1000){const e=$('toast');clearTimeout(tt);e.textContent=t;e.className='on';tt=setTimeout(()=>e.className='out',ms)}
const EO='cubic-bezier(.23,1,.32,1)';
function show(id){const e=$(id);e.hidden=false;e.style.pointerEvents='';e.animate([{opacity:0},{opacity:1}],{duration:200,easing:EO});if(!calm&&e.classList.contains('back'))e.firstElementChild.animate([{transform:'translateY(10px) scale(.96)'},{transform:'none'}],{duration:260,easing:EO});const b=e.querySelector('.go');b&&b.focus({preventScroll:true})}
const hiding={};function hide(id){const e=$(id);if(e.hidden)return;e.animate([{opacity:1},{opacity:0}],{duration:150,easing:EO,fill:'none'});e.hidden=true}
function intro(){const k=$('hud').querySelector('.top').children;['translateX(-14px)','translateY(-14px)','translateX(14px)'].forEach((t,i)=>k[i].animate(calm?[{opacity:0},{opacity:1}]:[{opacity:0,transform:t},{opacity:1,transform:'none'}],{duration:280,delay:i*60,easing:EO,fill:'backwards'}));for(const i of['speed','bTurbo'])$(i).animate(calm?[{opacity:0},{opacity:1}]:[{opacity:0,transform:'translateY(14px)'},{opacity:1,transform:'none'}],{duration:280,delay:200,easing:EO,fill:'backwards'})}

/* ---------- estados do jogo ---------- */
let paused=false,hintT=0,gridT=0,gridN=0,lastPos=6,posT=0,inGarage=false,backTo='menu',tutor=save.level===1&&!save.cups.length;
const PANELS=['pEnd','pPause','pCups','pMap','pNet'];
function begin(){audio();if(AC&&AC.state==='suspended')AC.resume();paused=false;$('menu').hidden=true;for(const p of PANELS)hide(p);$('hud').hidden=false;$('pos').hidden=!race();$('life').hidden=race();$('count').textContent='';hud();weather();snap=true;hold.t=0;intro();
  $('bRestart').hidden=online();$('dots').innerHTML=race()?[...RV.map(q=>`<i style="--c:${PAINTS[q.cfg?q.cfg.paint:RIVALS[q.id].paint][1]}"></i>`),'<i class="me" style="--c:#ffc21a"></i>'].join(''):'';hintT=tutor?6:0;$('hint').hidden=!tutor;$('hint').style.opacity=1;tutor=false}
function play(n){G.mode='aventura';if(rivals.length)setRivals(false);makeLevel(n);build();reset(myStats());if(L.boss)setRivals([{...BOSSES[L.boss-1],boss:true,num:''}]);G.state='play';introK=1;$('lvl').textContent=faseNome(n);begin();if(L.boss){toast(RV[0].name+'!',1600);if(!save.med.b){$('hint').hidden=true;hintT=0}}else toast(WORLDS[L.w].name,1300)}
const faseNome=n=>n>FASES?'Sem fim '+(n-FASES):isBoss(n)?'Chefão':'Fase '+((n-1)/5+1|0)+'-'+((n-1)%5+1);
function startRace(){const {cup,race:i}=save.run;G.mode='corrida';makeRace(cup,i);build();setRivals(RIVALS);gridUp(cup,myStats());G.state='grid';gridT=0;gridN=0;introK=0;lastPos=6;$('lvl').textContent=CUPS[cup][0]+' '+(i+1)+'/4';begin();toast(WORLDS[L.w].name,1500)}
function home(){Net.sair();for(const p of PANELS)hide(p);if(rivals.length)setRivals(false);G.mode='aventura';makeLevel(save.level);build();reset(myStats());G.state='menu';weather();paused=false;introK=1;$('hud').hidden=true;$('hint').hidden=true;$('count').textContent='';$('menu').hidden=false;$('menu').animate([{opacity:0},{opacity:1}],{duration:260,easing:EO});label0();snap=true}
const label0=()=>{$('where').textContent=save.stars+' estrelas, '+(save.level>FASES?'jogo zerado':(isBoss(save.level)?'próximo: chefão '+BOSSES[worldOf(save.level)].name:'próxima: '+faseNome(save.level).toLowerCase()))};
function pause(v){if((G.state!=='play'&&G.state!=='grid')||paused===v)return;paused=v;$('pauseP').textContent=online()?'A corrida continua para os outros.':race()?CUPS[L.cup][0]+', corrida '+L.race+' de 4':faseNome(L.n)+', '+WORLDS[L.w].name;$('bHome').textContent=online()?'Sair da corrida':'Menu';v?show('pPause'):hide('pPause')}
function ended(win){const pct=Math.min(100,G.s/L.end*100|0);const B=L.boss?BOSSES[L.boss-1]:null,first=win&&!save.med[L.n],prize=win&&B?(first?[120,180,250,320,400,800][L.boss-1]:40):0;save.stars+=G.got+prize;if(win){save.level=Math.max(save.level,L.n+1);save.med[L.n]=Math.max(save.med[L.n]||0,G.hearts)}store();$('eTable').innerHTML='';
  $('eT').textContent=win?(B?(L.n===FASES?'Você zerou o jogo!':B.name+' derrotado!'):faseNome(L.n)+' completa!'):G.why==='fugiu'?B.name+' escapou!':'Bateu a última!';$('eP').textContent=win?(G.hearts===3?'Sem nenhum arranhão. ':'')+(L.n===FASES?'O modo sem fim está liberado no mapa.':isBoss(L.n+1)?'Agora é com o chefão: '+BOSSES[worldOf(L.n+1)].name+'.':worldOf(L.n+1)!==L.w?'Mundo novo: '+WORLDS[worldOf(L.n+1)].name+'.':'Faltam '+(4-(L.n-1)%5)+' para o chefão.'):B?(G.why==='fugiu'?'Faltou tirar '+RV[0].hp+' de energia. ':'')+'Quando ele soltar fumaça branca, alcance e bata nele com o turbo ligado.':pct>75?'Faltou bem pouco para a chegada.':'Mire nas rampas amarelas e olhe longe.';
  $('e1').textContent=win?G.hearts+'/3':pct+'%';$('e1l').textContent=win?'vidas':'da fase';$('e2').textContent='+'+(G.got+prize);$('bNext').textContent=win?(L.n===FASES?'Ver o mapa':'Próxima fase'):'Tentar de novo';next=()=>win&&L.n===FASES?(home(),mapa()):play(win?L.n+1:L.n);show('pEnd')}
let next=()=>{};
const fmt=t=>{const m=t/60|0,s=t-m*60;return m+':'+(s<10?'0':'')+s.toFixed(1).replace('.',',')};
function mapa(){$('worlds').innerHTML=WORLDS.map((w,i)=>{const o=save.level>i*5;return`<section class="${o?'':'lock'}" style="--c:${w.night?'#2b2f63':w.road}"><h3>${w.name}</h3><div>${[1,2,3,4,5].map(k=>{const n=i*5+k,op=n<=save.level,m=save.med[n]||0,b=k===5;return`<button id="f-${n}" data-n="${n}" class="${b?'chefe':''} ${n===save.level?'now':''}" ${op?'':'disabled'} aria-label="${b?'Chefão '+BOSSES[i].name:'Fase '+k}${op?'':', bloqueada'}">${b?SKULL:k}<em>${[1,2,3].map(h=>`<i class="${h<=m?'on':''}"></i>`).join('')}</em></button>`}).join('')}</div><p>${o?'Chefão: '+BOSSES[i].name+'. '+BOSSES[i].txt+'.':'Vença '+BOSSES[i-1].name+' para abrir.'}</p></section>`}).join('')+(save.level>FASES?`<button class="alt" id="f-fim" data-n="${save.level}">Modo sem fim, fase ${save.level-FASES}</button>`:'');show('pMap');const c=$('f-'+Math.min(save.level,FASES));c&&c.scrollIntoView({block:'center'})}
const SKULL='<svg viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" fill-rule="evenodd" d="M12 2C6.500 2 3 5.800 3 10.500c0 2.900 1.300 4.700 3 5.900V20a1 1 0 0 0 1 1h10a1 1 0 0 0 1-1v-3.600c1.700-1.200 3-3 3-5.900C21 5.800 17.500 2 12 2zM8.500 8.500a2.300 2.300 0 1 1 0 4.600 2.300 2.300 0 0 1 0-4.600zm7 0a2.300 2.300 0 1 1 0 4.600 2.300 2.300 0 0 1 0-4.600zM12 13.500l1.400 2.700h-2.800z"/></svg>';
$('worlds').onclick=e=>{const b=e.target.closest('button');if(b&&!b.disabled)play(+b.dataset.n)};
function raceEnd(){ // quem ainda não chegou é estimado pela distância que falta
  const R0=ranking(),run=save.run,time=c=>c.done||G.rt+(L.end-c.s)/(L.v*.98),pos=R0.indexOf(G);R0.forEach((c,i)=>run.pts[c.me?5:c.id]+=POINTS[i]);
  const prize=Math.round(PRIZE[pos]*(1+L.cup*.35)),key=L.cup+'-'+(L.race-1),rec=!save.best[key]||G.done<save.best[key];if(rec)save.best[key]=G.done;save.stars+=prize+G.got;
  const last=run.race===3,cup=run.cup;run.race++;store();
  const rows=(l,f)=>$('eTable').innerHTML=l.map((c,i)=>`<div class="${c.me?'me':''}"><b>${ord(i+1)}</b><span>${c.me?'Você':c.name}</span><span>${f(c)}</span><span>${c.p}</span></div>`).join('');
  rows(R0.map((c,i)=>({me:c.me,name:c.name,t:time(c),p:'+'+POINTS[i]})),c=>fmt(c.t));
  $('eT').textContent=pos===0?'Vitória!':pos<3?ord(pos+1)+' lugar, pódio!':ord(pos+1)+' lugar';$('eP').textContent=(rec?'Seu melhor tempo nesta pista: ':'Seu tempo: ')+fmt(G.done);$('e1').textContent=run.pts[5];$('e1l').textContent='pontos na copa';$('e2').textContent='+'+(prize+G.got);
  $('bNext').textContent=last?'Ver o pódio':'Próxima corrida';next=()=>last?cupEnd(cup):startRace();if(last)save.run.over=1,store();show('pEnd')}
function table(run){return run.pts.map((p,i)=>i===5?{me:1,p}:{name:RIVALS[i].name,p}).sort((a,b)=>b.p-a.p||(a.me?-1:b.me?1:0))}
function cupEnd(cup){const t=table(save.run),pos=t.findIndex(c=>c.me),prize=Math.round([220,130,80,30,20,10][pos]*(1+cup*.4));save.stars+=prize;save.cups[cup]=Math.min(save.cups[cup]||9,pos+1);save.run=null;store();
  $('eTable').innerHTML=t.map((c,i)=>`<div class="${c.me?'me':''}"><b>${ord(i+1)}</b><span>${c.me?'Você':c.name}</span><span></span><span>${c.p}</span></div>`).join('');$('eT').textContent=pos===0?'Campeão da '+CUPS[cup][0]+'!':pos<3?ord(pos+1)+' na '+CUPS[cup][0]:'Fora do pódio';
  $('eP').textContent=pos<3?(cup<5?CUPS[cup+1][0]+' liberada.':'Você correu todas as copas.'):'Fique entre os três primeiros para abrir a próxima. Uma melhoria na garagem ajuda.';$('e1').textContent=t[pos].p;$('e1l').textContent='pontos';$('e2').textContent='+'+prize;$('bNext').textContent='Escolher copa';next=()=>{home();cups()};if(pos<3)[523,659,784,1047].forEach((f,i)=>beep(f,f,.35,'triangle',.14,i*.13));$('pEnd').hidden=true;show('pEnd')}
const cupOpen=i=>i===0||(save.cups[i-1]||9)<=3;
function cups(){$('cups').innerHTML=CUPS.map((c,i)=>{const o=cupOpen(i),b=save.cups[i],r=save.run&&save.run.cup===i&&!save.run.over;return`<button id="cup-${i}" data-i="${i}" style="--c:${c[2]}" ${o?'':'disabled'}>${c[0]}<small>${!o?'Pódio na copa anterior para abrir':r?'Continuar: corrida '+(save.run.race+1)+' de 4, '+save.run.pts[5]+' pontos':b?(b===1?'Você é campeão':'Melhor resultado: '+ord(b)+' lugar'):[...new Set(c[1])].map(w=>WORLDS[w].name.split(' ')[0]==='Cidade'?(w===5?'Noite':'Ruínas'):['','Bambu','Raízes','Cânion','Neve'][w]).join(', ')}</small></button>`}).join('');show('pCups')}
$('cups').onclick=e=>{const b=e.target.closest('button');if(!b||b.disabled)return;const i=+b.dataset.i;if(!save.run||save.run.cup!==i||save.run.over)save.run={cup:i,race:0,pts:[0,0,0,0,0,0]};store();startRace()};

/* ---------- garagem ---------- */
let tab='car';const TABS=[['car','Carro'],['motor','Motor'],['turbo','Turbo'],['pneu','Pneus'],['rim','Rodas'],['paint','Pintura'],['decal','Adesivo'],['wing','Aerofólio']];
const SHOP={car:['cars',CARS.map(c=>[c.name,c.price,c.txt])],rim:['rims',RIMS],paint:['own',PAINTS.map(p=>[p[0],p[3],p])],decal:['decals',DECALS],wing:['wings',WINGS]};
function garage(){$('gStars').innerHTML=save.stars+STAR;const s=myStats();$('stats').innerHTML=[['Velocidade',(s.spd-.9)/.29],['Arrancada',(s.acc-1)/1.7],['Curva',(s.grip+1.5)/9],['Turbo',(s.boost-.1)/.32]].map(([n,v])=>`<span>${n}<i style="--v:${clamp(v,.05,1).toFixed(3)}"></i></span>`).join('');
  $('tabs').innerHTML=TABS.map(([k,n])=>`<button id="tab-${k}" role="tab" data-k="${k}" aria-selected="${tab===k}">${n}</button>`).join('');
  const p=PARTS.find(q=>q[0]===tab);if(p){const n=save.parts[tab],c=partCost(n);$('items').innerHTML=`<div class="upg"><div><b>${p[1]} nível ${n}</b>${p[2]}<em>${[0,1,2,3,4].map(i=>`<i class="${i<n?'on':''}"></i>`).join('')}</em></div><button id="upg" ${n>4||save.stars<c?'disabled':''}>${n>4?'Máximo':'Melhorar'}${n>4?'':`<small>${c}${STAR}</small>`}</button></div>`;return}
  const [key,list]=SHOP[tab];$('items').innerHTML=list.map((q,i)=>{const o=save[key].includes(i),on=save[tab]===i;return`<button id="it-${i}" data-i="${i}" aria-pressed="${on}" class="${!o&&save.stars<q[1]?'no':''}">${tab==='paint'?`<u style="--a:${q[2][1]};--b:${q[2][2]}"></u>`:tab==='rim'?`<u style="--a:${q[2]};--b:${q[2]}"></u>`:''}${q[0]}${tab==='car'?`<small>${q[2]}</small>`:''}<small>${on?'Em uso':o?'Usar':q[1]+STAR}</small></button>`}).join('')}
$('tabs').onclick=e=>{const b=e.target.closest('button');if(!b)return;tab=b.dataset.k;const x=$('tabs').scrollLeft;garage();$('tabs').scrollLeft=x;$('items').scrollLeft=0;$('tab-'+tab).scrollIntoView({inline:'nearest',block:'nearest'})};
$('items').onclick=e=>{const b=e.target.closest('button');if(!b||b.disabled)return;if(b.id==='upg'){save.stars-=partCost(save.parts[tab]);save.parts[tab]++;beep(300,900,.3,'triangle')}
  else{const i=+b.dataset.i,[key,list]=SHOP[tab];if(!save[key].includes(i)){if(save.stars<list[i][1]){beep(180,120,.18,'square',.05);b.querySelector('small:last-child').textContent='Faltam '+(list[i][1]-save.stars);return}save.stars-=list[i][1];save[key]=[...save[key],i];beep(500,1100,.25,'triangle')}save[tab]=i;setMe()}
  store();const x=$('items').scrollLeft;garage();$('items').scrollLeft=x;G.st=myStats();if(inGarage)for(const m of MATS)m.envMapIntensity=2};
function openGarage(from){backTo=from;$(from).hidden=true;$('hud').hidden=true;inGarage=true;garIn(true);garage();show('pGarage')}
$('bGarage').onclick=()=>openGarage('menu');$('bGarage2').onclick=()=>openGarage('pEnd');
$('bClose').onclick=()=>{hide('pGarage');inGarage=false;garIn(false);snap=true;$(backTo).hidden=false;if(backTo==='menu')label0();else $('hud').hidden=false};

$('bCups').onclick=()=>{audio();cups()};$('bCupsClose').onclick=()=>hide('pCups');$('bPlay').onclick=()=>{audio();mapa()};$('bMapClose').onclick=()=>hide('pMap');$('bNext').onclick=()=>next();
$('bPause').onclick=()=>pause(true);$('bResume').onclick=()=>pause(false);$('bRestart').onclick=()=>race()?startRace():play(L.n);$('bNet').onclick=()=>{audio();Net.abrir()};$('bHome').onclick=$('bHome2').onclick=()=>{if(save.run&&save.run.over){cupEnd(save.run.cup);return}home()};
const snd=()=>{$('bSound').textContent=save.sound?'Som ligado':'Som desligado';$('bSound').setAttribute('aria-pressed',save.sound)};snd();$('bSound').onclick=()=>{save.sound=!save.sound;snd();store();if(save.sound)audio()};
document.addEventListener('visibilitychange',()=>{if(document.hidden){pause(true);if(AC)for(const g of[engG,wndG,trbG])g.gain.value=0}});

fx={
  hurt(){if(G.state==='menu')return;$('hurt').classList.add('on');setTimeout(()=>$('hurt').classList.remove('on'),110);shake=calm?0:.5;hud();beep(170,45,.35,'square',.16);burst(16,['#ffc21a','#ff7a1a'],9,4);burst(8,['#6b5a4c'],7);try{navigator.vibrate&&navigator.vibrate(60)}catch(e){}},
  over(){setTimeout(()=>{if(G.state==='over')ended(false)},650)},
  win(){const p=race()?ranking().indexOf(G)+1:0;if(p)$('pos').innerHTML='<b>'+ord(p)+'</b>/'+(RV.length+1);if(L.boss)toast('Chefão derrotado!',1700);else toast(p?(p===1?'Você venceu!':ord(p)+' lugar!'):'Chegou!',1500);if(!p||p<4)[523,659,784,1047].forEach((f,i)=>beep(f,f,.28,'triangle',.14,i*.11));for(let i=0;i<3;i++)setTimeout(()=>burst(26,['#ffc21a','#e8391d','#17b3a0','#fff'],13),i*230);setTimeout(()=>{if(G.state==='win')online()?Net.fim():race()?raceEnd():ended(true)},race()?2600:1700)},
  star(q){q.o.visible=false;const p=q.o.position;for(let i=0;i<5;i++)puff(p.x,p.y,p.z,'#ffc23a',{l:.45,z:.14,gr:0,a:1,hot:3,v:[(Math.random()-.5)*6,Math.random()*5,-G.speed*.8]});if(G.state==='play'){hud();const n=G.got%8;beep(780+n*70,1250+n*90,.13,'triangle',.09)}},
  jump(){if(G.state!=='play')return;beep(190,520,.3,'triangle',.1);if(G.jumps%4===1&&!race())toast(['Uau!','Que salto!','Voou!'][G.jumps/4%3|0],650)},
  pad(){if(G.state==='play')beep(300,1400,.35,'sawtooth',.05)},
  drop(o){addObs(o);beep(240,120,.18,'square',.05)},
  tired(){toast('Ele cansou! Turbo nele!',1500);beep(500,900,.25,'triangle',.12)},
  ram(c){hud();shake=calm?0:.6;beep(140,40,.4,'sawtooth',.16);beep(700,1200,.2,'triangle',.1,.08);const m=rivals[0];burst(24,['#ffc21a','#ff7a1a','#fff2d0'],11,4,m);if(c.hp>0)toast(['Pancada!','Boa!','Na lata!'][c.hp%3],800);else{burst(50,['#ff7a1a','#ffc21a','#5a5550'],16,4,m);beep(90,25,1.1,'square',.18)}},
  touch(c){if(G.state==='play'){beep(120,60,.12,'square',.09);shake=calm?0:Math.max(shake,.22);burst(5,['#ffc87a'],5,4)}},
  land(c,v){const m=c.me?me:rivals[c.id];if(!m||!m.root.visible)return;m.sq=clamp(-v*.028,.1,.4);if(c.me&&G.state==='play'){beep(100,48,.14,'sine',.2);shake=calm?0:Math.max(shake,.18)}const p=m.root.position;for(let i=0;i<9;i++)puff(p.x+(i-4)*.35,c.y+.15,p.z+.5,DUST[L.w],{z:.6,l:.6,a:.34,v:[(i-4)*.7,1.2,-c.speed*.35]})},
  fall(){if(G.state==='play')beep(560,90,.7,'triangle',.1)},
  back(){snap=true;trailReset()},rebuild(){makeLevel((L.n+4)%FASES+1);build();reset(myStats());weather();snap=true}};

/* ---------- controles ---------- */
const down={},hold={t:0};let drag=null;
addEventListener('keydown',e=>{const k=e.key.toLowerCase();if(k==='escape'||k==='p'){if(inGarage)$('bClose').click();else if(!$('pCups').hidden)hide('pCups');else if(!$('pMap').hidden)hide('pMap');else pause(!paused);return}if(['arrowleft','arrowright','a','d',' ','shift','arrowup','w'].includes(k)){down[k]=1;if((G.state==='play'||G.state==='grid')&&!paused)e.preventDefault()}});
addEventListener('keyup',e=>{delete down[e.key.toLowerCase()]});addEventListener('blur',()=>{for(const k in down)delete down[k];hold.t=0});
const cv=$('c');cv.addEventListener('pointerdown',e=>{if(drag)return;drag={id:e.pointerId,x:e.clientX};cv.setPointerCapture(e.pointerId)});
cv.addEventListener('pointermove',e=>{if(!drag||e.pointerId!==drag.id)return;const d=e.clientX-drag.x;drag.x=e.clientX;if(inGarage){gA+=d*.012;gV=d*.4;return}if(G.state==='play'&&!paused)G.target+=d/Math.min(innerWidth,620)*19});
for(const t of['pointerup','pointercancel'])cv.addEventListener(t,e=>{if(drag&&e.pointerId===drag.id)drag=null});
const bt=$('bTurbo');bt.addEventListener('pointerdown',e=>{e.preventDefault();hold.t=1;bt.setPointerCapture(e.pointerId)});for(const t of['pointerup','pointercancel','lostpointercapture'])bt.addEventListener(t,()=>hold.t=0);bt.addEventListener('contextmenu',e=>e.preventDefault());

/* ---------- laço principal ---------- */
let last=0,slowN=0,tier=0,hudN=0;
function counter(dt){gridT+=dt;introK=clamp(gridT/2.4,0,1);const n=gridT<1.2?0:gridT<2?1:gridT<2.8?2:gridT<3.6?3:4;if(n!==gridN){gridN=n;const e=$('count');e.textContent=['','3','2','1','Já!'][n];e.animate(calm?[{opacity:0},{opacity:1}]:[{opacity:0,transform:'scale(1.12)'},{opacity:1,transform:'none'}],{duration:240,easing:EO});beep(n===4?880:440,n===4?880:440,n===4?.5:.16,'square',.07);if(n===4){G.state='play';introK=1;setTimeout(()=>{$('count').textContent=''},700)}}}
function hudStep(){hudN++;$('tank').style.transform='scaleY('+G.tank.toFixed(3)+')';if(hudN%4)return;$('kmh').textContent=Math.round(G.speed*4.3);$('draft').classList.toggle('on',G.draft>.5);$('prog').style.transform='scaleX('+clamp(G.s/L.end,0,1)+')';
  if(race()){const d=$('dots').children;[...RV,G].forEach((c,i)=>d[i]&&(d[i].style.transform='translateX('+clamp(c.s/L.end,0,1)*100+'%)'));const p=ranking().indexOf(G)+1;if(G.state!=='win')$('pos').innerHTML='<b>'+ord(p)+'</b>/'+(RV.length+1);if(p!==lastPos){if(p<lastPos&&G.state==='play'&&G.rt>3&&G.t-posT>1.6){posT=G.t;const o=ranking()[p];toast(p===1?'Liderança!':'Passou '+(o?o.name:'')+'!',800)}lastPos=p}}}
function loop(now){requestAnimationFrame(loop);const raw=(now-last)/1000;last=now;if(raw<=0||raw>1)return;frames++;
  // em aparelhos lentos, baixa a qualidade aos poucos
  if(raw>.026)slowN++;else slowN=Math.max(0,slowN-.5);if(slowN>50&&tier<4&&!window.__stop){slowN=0;tier++;if(tier===1||tier===3){px=Math.max(.7,px*.75);size()}else if(tier===2){sun.shadow.mapSize.set(1024,1024);if(sun.shadow.map){sun.shadow.map.dispose();sun.shadow.map=null}}else post.on=false}
  const dt=Math.min(raw,.05);if(inGarage){drawGarage(dt);sound();return}
  Net.passo(dt);if((!paused||online())&&!window.__stop){if(G.state==='grid'&&(!online()||Net.ja))counter(dt);const n=Math.ceil(dt/.0125),auto=G.state==='menu'||window.__auto||(G.state==='win'&&race()),want=!!(hold.t||down[' ']||down.shift||down.arrowup||down.w);
    for(let i=0;i<n;i++){if(G.state!=='grid'){if(auto)pilot(G,dt/n);for(const c of RV)pilot(c,dt/n)}tick(dt/n,(down.arrowright||down.d?1:0)-(down.arrowleft||down.a?1:0),auto?null:want)}
    if(G.state==='menu')G.want=false;if(hintT>0&&G.state==='play'&&(hintT-=dt)<=0){$('hint').style.opacity=0;setTimeout(()=>$('hint').hidden=true,240)}}
  if(!$('hud').hidden)hudStep();sound();draw(paused&&!online()?0:dt)}
size();makeLevel(save.level);build();setMe();reset(myStats());weather();label0();$('menuActs').hidden=false;$('menuActs').animate(calm?[{opacity:0},{opacity:1}]:[{opacity:0,transform:'translateY(10px)'},{opacity:1,transform:'none'}],{duration:280,easing:EO});
requestAnimationFrame(t=>{last=t;requestAnimationFrame(loop)});
