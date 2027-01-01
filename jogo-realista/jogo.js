// Interface, som, controles, carregamento, campeonato, desafios e laço principal.
/* ---------- dados salvos ---------- */
let save={level:1,stars:0,paint:0,own:[0],sound:true,musica:true,car:0,decal:1,rim:0,wing:0,lat:0,cars:[0],decals:[0,1],rims:[0],wings:[0],lats:[0],parts:{motor:0,turbo:0,pneu:0},cups:[],run:null,best:{},med:{},nick:'',pil:0,pils:[0,1],ouro:{},des:{}};
const CHAVE='adventure-real';
try{save=Object.assign(save,JSON.parse(localStorage.getItem(CHAVE)||'{}'))}catch(e){}
// controles e preferências
const CTL0={tipo:'arrasta',lado:'esq',auto:true,vib:true,cine:true,mapa:true};save.ctl={...CTL0,...save.ctl,t:{turbo:1,acel:1,freio:1,dir:1,...(save.ctl||{}).t}};delete save.ctl.t.item;
const store=()=>{try{localStorage.setItem(CHAVE,JSON.stringify(save))}catch(e){}},myStats=()=>statsOf(save.car,save.parts,save.wing);

// na loja dá para provar o que ainda não é seu: prova guarda só o que está sendo olhado
let prova={};const montado=()=>{const o={};for(const k of['car','paint','decal','rim','wing','pil','lat'])o[k]=(prova[k]??save[k])|0;return o};

/* ---------- interface ---------- */
const STAR='<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="10" fill="#b97a10"/><circle cx="12" cy="12" r="8.600" fill="#ffc53d"/><circle cx="12" cy="12" r="5.600" fill="none" stroke="#b97a10" stroke-width="1.700"/></svg>';
const ANEL='<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="8" fill="none" stroke="#ffc53d" stroke-width="3.400"/></svg>';
$('life').innerHTML='<svg viewBox="0 0 24 24"><path d="M12 21C5 15.500 2 12 2 7.800 2 4.600 4.400 2.600 7 2.600c2 0 3.800 1.100 5 3 1.200-1.900 3-3 5-3 2.600 0 5 2 5 5.200C22 12 19 15.500 12 21z" fill="#ff4326"/></svg>'.repeat(3);
const race=()=>G.mode==='corrida',emDes=()=>!!L.des,online=()=>race()&&!!L.online,ord=n=>n+'º';
const hud=()=>{[...$('life').children].forEach((e,i)=>e.classList.toggle('off',i>=G.hearts));$('life').setAttribute('aria-label',G.hearts+' vidas');$('stars').innerHTML=L.aneis?ANEL+G.aneis+'<small>/'+L.stars.length+'</small>':STAR+G.got;const b=RV[0]&&RV[0].boss?RV[0]:null;$('boss').hidden=!b;$('meta').hidden=!emDes();if(b)$('boss').innerHTML='<b>'+b.name+'</b><span role="img" aria-label="Energia do chefão: '+b.hp+' de '+b.max+'">'+Array.from({length:b.max},(_,i)=>`<i class="${i<b.hp?'on':''}"></i>`).join('')+'</span>'};
let tt;function toast(t,ms=1000){const e=$('toast');clearTimeout(tt);e.textContent=t;e.className='on';tt=setTimeout(()=>e.className='out',ms)}
const EO='cubic-bezier(.23,1,.32,1)';
function show(id){const e=$(id);e.hidden=false;e.style.pointerEvents='';e.animate([{opacity:0},{opacity:1}],{duration:200,easing:EO});if(!calm&&e.classList.contains('back'))e.firstElementChild.animate([{transform:'translateY(10px) scale(.96)'},{transform:'none'}],{duration:260,easing:EO});const b=e.querySelector('.go');b&&b.focus({preventScroll:true})}
const hiding={};function hide(id){const e=$(id);if(e.hidden)return;e.animate([{opacity:1},{opacity:0}],{duration:150,easing:EO,fill:'none'});e.hidden=true}
function intro(){const k=$('hud').querySelector('.top').children;['translateX(-14px)','translateY(-14px)','translateX(14px)'].forEach((t,i)=>k[i].animate(calm?[{opacity:0},{opacity:1}]:[{opacity:0,transform:t},{opacity:1,transform:'none'}],{duration:280,delay:i*60,easing:EO,fill:'backwards'}));for(const i of['speed','bts','volante','mapa'])$(i).animate(calm?[{opacity:0},{opacity:1}]:[{opacity:0,transform:'translateY(14px)'},{opacity:1,transform:'none'}],{duration:280,delay:200,easing:EO,fill:'backwards'})}

/* ---------- estados do jogo ---------- */
let paused=false,hintT=0,gridT=0,gridN=0,lastPos=6,posT=0,inGarage=false,backTo='menu',tutor=save.level===1&&!save.cups.length;
const PANELS=['pEnd','pPause','pCups','pMap','pNet','pDes','pCred','pLivre','pConf'];
function begin(){fimFesta();cine=null;$('cine').hidden=true;$('hud').classList.remove('some');largaTudo();audio();if(AC&&AC.state==='suspended')AC.resume();paused=false;$('menu').hidden=true;for(const p of PANELS)hide(p);$('hud').hidden=false;$('pos').hidden=!race();$('life').hidden=race()||emDes();$('count').textContent='';hud();weather();snap=true;arruma();mapaPista();intro();
  $('bRestart').hidden=online();hintT=tutor?6:0;$('hint').hidden=!tutor;$('hintT').innerHTML=({arrasta:'Arraste para os lados para dirigir',joy:'Use a alavanca para dirigir',setas:'Use as setas para dirigir'})[save.ctl.tipo]+'<br>No teclado: setas e espaço para o turbo';$('hint').style.opacity=1;tutor=false}
/* ---------- carregamento ---------- */
// baixa o que o mundo e os carros precisam; devolve falso se outro pedido passou na frente
let vezC=0;
async function pronto(w,cfgs){const v=++vezC,e=$('carga');carga.n=carga.ok=0;passoCarga();const t=setTimeout(()=>{$('cargaT').textContent=WORLDS[w].name;$('bCarga').hidden=true;e.hidden=false},120);
  try{await Promise.all([gerais(),mundo(w),...cfgs.map(carregaCarro),...cfgs.filter(c=>c.cheio).map(c=>molde(CARROID[c.car]))]);clearTimeout(t);if(v!==vezC)return false;
    if(!e.hidden){$('cargaT').textContent='Montando a pista';await new Promise(r=>requestAnimationFrame(()=>setTimeout(r,20)));if(v!==vezC)return false}
    requestAnimationFrame(()=>requestAnimationFrame(()=>requestAnimationFrame(()=>{if(v===vezC&&!e.hidden)hide('carga')})));return true}
  catch(x){clearTimeout(t);if(v!==vezC)return false;e.hidden=false;$('cargaT').textContent='A internet falhou ao baixar esta pista.';$('bCarga').hidden=false;return new Promise(ok=>$('bCarga').onclick=()=>ok(pronto(w,cfgs)))}}
const advs=()=>RIVALS.map(q=>({...q}));
async function play(n){const w=worldOf(n),b=isBoss(n)?{...BOSSES[w],boss:true,mundo:w}:null;if(!await pronto(w,[myCfg(),...(b?[b]:[])]))return;G.mode='aventura';setRivals(null);makeLevel(n);build();reset(myStats());if(b)setRivals([b]);G.state=b?'grid':'play';gridT=gridN=0;introK=1;$('lvl').textContent=faseNome(n);begin();if(b){$('hint').hidden=true;hintT=0;cineLarga()}else toast(L.aneis?'Fase dos anéis!':nomePista(),1500)}
// largada das corridas: apresenta os carros e depois conta 3, 2, 1
function largada(t){G.state='grid';gridT=0;gridN=0;introK=1;lastPos=6;$('lvl').textContent=t;tutor=false;begin();cineLarga(()=>toast(emDes()?textoDesafio(L.des):nomePista(),1900))}
let lv={w:4,c:'',n:1,s:0};
async function livre(mesma){if(!mesma)lv.s=Math.random()*1e9|0;const cup=[0,2,4][lv.n];if(!await pronto(lv.w,[myCfg(),...advs()]))return;G.mode='corrida';setRivals(null);makeLivre(lv.w,lv.c,cup,lv.s);build();setRivals(advs());gridUp(cup,myStats());largada('Corrida livre')}
function livreFim(){const R0=ranking(),pos=R0.indexOf(G),p=Math.round(PRIZE[pos]*(.8+lv.n*.4));save.stars+=p+G.got;store();
  $('eTable').innerHTML=R0.map((c,i)=>`<div class="${c.me?'me':''}"><b>${ord(i+1)}</b><span>${c.me?'Você':c.name}</span><span>${fmt(tempoDe(c))}</span><span></span></div>`).join('');$('eT').textContent=pos===0?'Vitória!':pos<3?ord(pos+1)+' lugar, pódio!':ord(pos+1)+' lugar';$('eP').textContent=nomePista()+'. Seu tempo: '+fmt(G.done);$('e1').textContent=ord(pos+1);$('e1l').textContent='lugar';$('e2').textContent='+'+(p+G.got);$('bNext').textContent='Correr de novo';next=()=>livre();show('pEnd');festa(top3())}
const tempoDe=c=>c.done||G.rt+(L.end-c.s)/(L.v*.98);
async function desafio(i){const d=DESAFIOS[i],c=d.tipo==='cacada';if(!await pronto(d.w,[myCfg(),...(c?advs():[])]))return;G.mode=c?'corrida':'aventura';setRivals(null);makeDesafio(i);build();if(c){gridUp(d.cup,myStats());setRivals(advs())}else reset(myStats());
  L.di=i;largada(d.nome)}
const faseNome=n=>n>FASES?'Sem fim '+(n-FASES):isBoss(n)?'Chefão':'Fase '+((n-1)/5+1|0)+'-'+((n-1)%5+1);
async function startRace(){const {cup,race:i}=save.run;if(!await pronto(CUPS[cup][1][i],[myCfg(),...advs()]))return;G.mode='corrida';setRivals(null);makeRace(cup,i);build();setRivals(advs());gridUp(cup,myStats());largada(CUPS[cup][0]+' '+(i+1)+'/4')}
async function home(){Net.sair();fechaCine(true);if(!await pronto(worldOf(save.level),[myCfg()]))return;fimFesta();for(const p of PANELS)hide(p);setRivals(null);if(inGarage)$('bClose').click();G.mode='aventura';makeLevel(save.level);build();reset(myStats());G.state='menu';weather();paused=false;introK=1;$('hud').hidden=true;$('hint').hidden=true;$('count').textContent='';$('menu').hidden=false;$('menu').animate([{opacity:0},{opacity:1}],{duration:260,easing:EO});label0();snap=true}
const label0=()=>{$('where').textContent=save.stars+' moedas, '+(save.level>FASES?'jogo zerado':(isBoss(save.level)?'próximo: chefão '+BOSSES[worldOf(save.level)].name:'próxima: '+faseNome(save.level).toLowerCase()))};
function pause(v){if((G.state!=='play'&&G.state!=='grid')||paused===v)return;paused=v;$('pauseP').textContent=online()?'A corrida continua para os outros.':emDes()?textoDesafio(L.des):L.livre?nomePista():race()?CUPS[L.cup][0]+', corrida '+L.race+' de 4':faseNome(L.n)+', '+nomePista();$('bHome').textContent=online()?'Sair da corrida':'Menu';v?show('pPause'):hide('pPause')}
function ended(win){if(emDes())return desFim(win);const pct=Math.min(100,G.s/L.end*100|0);const B=L.boss?BOSSES[L.boss-1]:null,first=win&&!save.med[L.n];let prize=win&&B?(first?[120,180,250,320,400,800][L.boss-1]:40):0;const pa=L.aneis?G.aneis/L.stars.length:0,ouro=win&&pa>=.8;if(ouro){prize+=save.ouro[L.n]?10:40;save.ouro[L.n]=1}save.stars+=G.got+prize;if(win){save.level=Math.max(save.level,L.n+1);save.med[L.n]=Math.max(save.med[L.n]||0,G.hearts)}store();$('eTable').innerHTML='';
  $('eT').textContent=win?(B?(L.n===FASES?'Você zerou o jogo!':B.name+' derrotado!'):faseNome(L.n)+' completa!'):G.why==='fugiu'?B.name+' escapou!':'Bateu a última!';$('eP').textContent=win?(G.hearts===3?'Sem nenhum arranhão. ':'')+(L.n===FASES?'O modo sem fim está liberado no mapa.':isBoss(L.n+1)?'Agora é com o chefão: '+BOSSES[worldOf(L.n+1)].name+'.':worldOf(L.n+1)!==L.w?'Mundo novo: '+WORLDS[worldOf(L.n+1)].name+'.':'Faltam '+(4-(L.n-1)%5)+' para o chefão.'):B?(G.why==='fugiu'?'Faltou tirar '+RV[0].hp+' de energia. ':'')+'Quando ele soltar fumaça branca, alcance e bata nele com o turbo ligado.':pct>75?'Faltou bem pouco para a chegada.':'Mire nas rampas amarelas e olhe longe.';
  if(win&&L.aneis)$('eP').textContent=G.aneis+' de '+L.stars.length+' anéis. '+(ouro?'Anel de ouro conquistado!':'Pegue 80% para ganhar o anel de ouro.');
  $('e1').textContent=win?G.hearts+'/3':pct+'%';$('e1l').textContent=win?'vidas':'da fase';$('e2').textContent='+'+(G.got+prize);$('bNext').textContent=win?(L.n===FASES?'Ver o mapa':'Próxima fase'):'Tentar de novo';next=()=>win&&L.n===FASES?(home(),mapa()):play(win?L.n+1:L.n);show('pEnd');if(win&&B)festa([{me:1}])}
let next=()=>{};

/* ---------- desafios ---------- */
const TIPO={tempo:'Tempo',limpo:'Sem bater',aneis:'Anéis',turbo:'Turbo',cacada:'Ultrapassagem'},desOk=i=>i<4||DESAFIOS.slice(0,i).filter((_,k)=>save.des[k]).length>=i-2;
function desFim(chegou){const d=L.des,i=L.di,m=metaDesafio(),pos=race()?ranking().indexOf(G):0,ok=chegou&&(d.tipo==='cacada'?pos===0:m.ok!==undefined?m.ok:!m.falhou),novo=ok&&!save.des[i],p=ok?(novo?d.premio:Math.round(d.premio*.25)):0;if(ok)save.des[i]=1;save.stars+=p+G.got;store();$('eTable').innerHTML='';
  $('eT').textContent=ok?'Desafio vencido!':'Não foi desta vez';$('eP').textContent=ok?d.nome+(novo?': concluído. ':': concluído de novo. ')+(d.tipo==='tempo'?'Sobraram '+m.txt+'.':''):!chegou&&d.tipo==='tempo'?'O tempo acabou a '+Math.max(1,Math.round(L.end-G.s))+' metros da chegada.':!chegou&&d.tipo==='limpo'?'Encostou em algo ou caiu. '+textoDesafio(d):d.tipo==='cacada'?'Você chegou em '+ord(pos+1)+'. Precisa vencer.':chegou?'Ficou em '+m.txt+'.':textoDesafio(d);
  $('e1').textContent=Object.keys(save.des).length+'/'+DESAFIOS.length;$('e1l').textContent='desafios';$('e2').textContent='+'+(p+G.got);const nx=DESAFIOS.findIndex((_,k)=>!save.des[k]&&desOk(k));$('bNext').textContent=ok?(nx<0?'Ver desafios':'Próximo desafio'):'Tentar de novo';next=()=>ok?(nx<0?(home(),desafios()):desafio(nx)):desafio(i);show('pEnd');if(ok)festa(d.tipo==='cacada'?top3():[{me:1}])}
const top3=()=>ranking().slice(0,3).map(c=>c.me?{me:1}:{name:c.name,pil:(c.cfg||RIVALS[c.id]||{}).pil|0});
function desafios(){$('dLista').innerHTML=DESAFIOS.map((d,i)=>{const o=desOk(i),f=save.des[i];return`<button id="d-${i}" data-i="${i}" class="${f?'feito':''}" style="--f:url(t/ceu${d.w}.jpg)" ${o?'':'disabled'}><em>${TIPO[d.tipo]}</em><b>${d.nome}</b><small>${o?textoDesafio(d):'Vença mais desafios para abrir'}</small><span>${f?'Concluído':d.premio+STAR}</span></button>`}).join('');show('pDes')}
$('dLista').onclick=e=>{const b=e.target.closest('button');if(b&&!b.disabled){audio();desafio(+b.dataset.i)}};$('bDes').onclick=()=>{audio();desafios()};$('bDesClose').onclick=()=>hide('pDes');$('bCred').onclick=()=>show('pCred');$('bCredClose').onclick=()=>hide('pCred');

const fmt=t=>{const m=t/60|0,s=t-m*60;return m+':'+(s<10?'0':'')+s.toFixed(1).replace('.',',')};
function mapa(){$('worlds').innerHTML=WORLDS.map((w,i)=>{const o=save.level>i*5;return`<section class="${o?'':'lock'}" style="--f:url(t/ceu${i}.jpg)"><h3>${w.name}</h3><div>${[1,2,3,4,5].map(k=>{const n=i*5+k,op=n<=save.level,m=save.med[n]||0,b=k===5;return`<button id="f-${n}" data-n="${n}" class="${b?'chefe':''} ${isAneis(n)?'aneis':''} ${save.ouro[n]?'ouro':''} ${n===save.level?'now':''}" ${op?'':'disabled'} aria-label="${b?'Chefão '+BOSSES[i].name:'Fase '+k+(isAneis(n)?' dos anéis':'')}${op?'':', bloqueada'}">${b?SKULL:k}<em>${[1,2,3].map(h=>`<i class="${h<=m?'on':''}"></i>`).join('')}</em></button>`}).join('')}</div><p>${o?'Chefão: '+BOSSES[i].name+'. '+BOSSES[i].txt+'.':'Vença '+BOSSES[i-1].name+' para abrir.'}</p></section>`}).join('')+(save.level>FASES?`<button class="alt" id="f-fim" data-n="${save.level}">Modo sem fim, fase ${save.level-FASES}</button>`:'');show('pMap');const c=$('f-'+Math.min(save.level,FASES));c&&c.scrollIntoView({block:'center'})}
const SKULL='<svg viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" fill-rule="evenodd" d="M12 2C6.500 2 3 5.800 3 10.500c0 2.900 1.300 4.700 3 5.900V20a1 1 0 0 0 1 1h10a1 1 0 0 0 1-1v-3.600c1.700-1.200 3-3 3-5.900C21 5.800 17.500 2 12 2zM8.500 8.500a2.300 2.300 0 1 1 0 4.600 2.300 2.300 0 0 1 0-4.600zm7 0a2.300 2.300 0 1 1 0 4.600 2.300 2.300 0 0 1 0-4.600zM12 13.500l1.400 2.700h-2.800z"/></svg>';
$('worlds').onclick=e=>{const b=e.target.closest('button');if(b&&!b.disabled)play(+b.dataset.n)};
function raceEnd(){if(emDes())return desFim(true);if(L.livre)return livreFim(); // quem ainda não chegou é estimado pela distância que falta
  const R0=ranking(),run=save.run,time=c=>c.done||G.rt+(L.end-c.s)/(L.v*.98),pos=R0.indexOf(G);R0.forEach((c,i)=>run.pts[c.me?5:c.id]+=POINTS[i]);
  const prize=Math.round(PRIZE[pos]*(1+L.cup*.35)),key=L.cup+'-'+(L.race-1),rec=!save.best[key]||G.done<save.best[key];if(rec)save.best[key]=G.done;save.stars+=prize+G.got;
  const last=run.race===3,cup=run.cup;run.race++;store();
  const rows=(l,f)=>$('eTable').innerHTML=l.map((c,i)=>`<div class="${c.me?'me':''}"><b>${ord(i+1)}</b><span>${c.me?'Você':c.name}</span><span>${f(c)}</span><span>${c.p}</span></div>`).join('');
  rows(R0.map((c,i)=>({me:c.me,name:c.name,t:time(c),p:'+'+POINTS[i]})),c=>fmt(c.t));
  $('eT').textContent=pos===0?'Vitória!':pos<3?ord(pos+1)+' lugar, pódio!':ord(pos+1)+' lugar';$('eP').textContent=(rec?'Seu melhor tempo nesta pista: ':'Seu tempo: ')+fmt(G.done);$('e1').textContent=run.pts[5];$('e1l').textContent='pontos na copa';$('e2').textContent='+'+(prize+G.got);
  $('bNext').textContent=last?'Ver o pódio':'Próxima corrida';next=()=>last?cupEnd(cup):startRace();if(last)save.run.over=1,store();show('pEnd');festa(top3())}
function table(run){return run.pts.map((p,i)=>i===5?{me:1,p}:{name:RIVALS[i].name,p}).sort((a,b)=>b.p-a.p||(a.me?-1:b.me?1:0))}
function cupEnd(cup){const t=table(save.run),pos=t.findIndex(c=>c.me),prize=Math.round([220,130,80,30,20,10][pos]*(1+cup*.4));save.stars+=prize;save.cups[cup]=Math.min(save.cups[cup]||9,pos+1);save.run=null;store();
  $('eTable').innerHTML=t.map((c,i)=>`<div class="${c.me?'me':''}"><b>${ord(i+1)}</b><span>${c.me?'Você':c.name}</span><span></span><span>${c.p}</span></div>`).join('');$('eT').textContent=pos===0?'Campeão da '+CUPS[cup][0]+'!':pos<3?ord(pos+1)+' na '+CUPS[cup][0]:'Fora do pódio';
  $('eP').textContent=pos<3?(cup<5?CUPS[cup+1][0]+' liberada.':'Você correu todas as copas.'):'Fique entre os três primeiros para abrir a próxima. Uma melhoria na loja ajuda.';$('e1').textContent=t[pos].p;$('e1l').textContent='pontos';$('e2').textContent='+'+prize;$('bNext').textContent='Escolher copa';next=()=>home().then(cups);if(pos<3)SOM.vitoria();$('pEnd').hidden=true;show('pEnd');festa(t.slice(0,3).map(c=>c.me?{me:1}:{name:c.name,pil:RIVALS.find(q=>q.name===c.name).pil}))}
const cupOpen=i=>i===0||(save.cups[i-1]||9)<=3;
function cups(){$('cups').innerHTML=CUPS.map((c,i)=>{const o=cupOpen(i),b=save.cups[i],r=save.run&&save.run.cup===i&&!save.run.over;return`<button id="cup-${i}" data-i="${i}" style="--c:${c[2]}" ${o?'':'disabled'}>${c[0]}<small>${!o?'Pódio na copa anterior para abrir':r?'Continuar: corrida '+(save.run.race+1)+' de 4, '+save.run.pts[5]+' pontos':b?(b===1?'Você é campeão':'Melhor resultado: '+ord(b)+' lugar'):[...new Set(c[1])].map(w=>WORLDS[w].name.split(' ')[0]==='Cidade'?(w===5?'Noite':'Ruínas'):['','Bambu','Raízes','Cânion','Neve'][w]).join(', ')}</small></button>`}).join('');show('pCups')}
$('cups').onclick=e=>{const b=e.target.closest('button');if(!b||b.disabled)return;const i=+b.dataset.i;if(!save.run||save.run.cup!==i||save.run.over)save.run={cup:i,race:0,pts:[0,0,0,0,0,0]};store();startRace()};

/* ---------- loja ---------- */
let tab='car';const TABS=[['car','Carro'],['pil','Piloto'],['mel','Melhorias'],['lat','Lataria'],['paint','Pintura'],['decal','Desenho'],['wing','Aerofólio'],['rim','Rodas']];
const SHOP={car:['cars',CARS.map(c=>[c.name,c.price,c.txt])],rim:['rims',RIMS],lat:['lats',LATAS],paint:['own',PAINTS.map(p=>[p[0],p[3],p])],decal:['decals',DECALS],wing:['wings',WINGS.map((w,i)=>[w[0],w[1],i?'Curva +'+i:''])],pil:['pils',PILOTOS.map(q=>[q.name,q.price,q.m?'Piloto':'Pilota'])]};
function garage(){vitrine();$('gStars').innerHTML=save.stars+STAR;const v=montado(),s=statsOf(v.car,save.parts,v.wing);$('stats').innerHTML=[['Velocidade',(s.spd-.9)/.32],['Arrancada',(s.acc-1)/1.7],['Turbo',(s.boost-.1)/.32],['Direção',(s.dir+.8)/5.8],['Curva',(s.grip+1)/10.2],['Suspensão',(s.susp+.8)/5.8]].map(([n,v])=>`<span>${n}<i style="--v:${clamp(v,.05,1).toFixed(3)}"></i></span>`).join('');
  $('tabs').innerHTML=TABS.map(([k,n])=>`<button id="tab-${k}" role="tab" data-k="${k}" aria-selected="${tab===k}">${n}</button>`).join('');
  $('items').classList.toggle('lista',tab==='mel');if(tab==='mel'){$('items').innerHTML=PARTS.map(p=>{const n=save.parts[p[0]]||0,c=partCost(n);return`<div class="upg"><div><b>${p[1]} nível ${n}</b>${p[2]}<em>${[0,1,2,3,4].map(i=>`<i class="${i<n?'on':''}"></i>`).join('')}</em></div><button id="upg-${p[0]}" data-p="${p[0]}" aria-label="Melhorar ${p[1]}" ${n>4||save.stars<c?'disabled':''}>${n>4?'Máximo':'Melhorar'}${n>4?'':`<small>${c}${STAR}</small>`}</button></div>`}).join('');return}
  const [key,list]=SHOP[tab];$('items').innerHTML=list.map((q,i)=>{const o=save[key].includes(i),on=v[tab]===i;return`<button id="it-${i}" data-i="${i}" aria-pressed="${on}" class="${o?'':'fora'}">${tab==='paint'?`<u style="--a:${q[2][1]};--b:${q[2][2]}"></u>`:tab==='pil'?`<u style="--a:${PILOTOS[i].suit};--b:${PILOTOS[i].cor}"></u>`:tab==='rim'?`<u style="--a:${q[2]};--b:${q[2]}"></u>`:tab==='lat'?`<u class="l${i}" style="--a:${PAINTS[v.paint][1]};--b:${PAINTS[v.paint][1]}"></u>`:''}${q[0]}${tab==='car'||tab==='pil'||tab==='lat'||tab==='wing'&&q[2]?`<small>${q[2]}</small>`:''}<small>${on&&o?'Em uso':o?'Usar':q[1]+STAR}</small></button>`}).join('')}
$('tabs').onclick=e=>{const b=e.target.closest('button');if(!b)return;tab=b.dataset.k;const x=$('tabs').scrollLeft;garage();$('tabs').scrollLeft=x;$('items').scrollLeft=0;$('tab-'+tab).scrollIntoView({inline:'nearest',block:'nearest'})};
// tocar em qualquer item mostra na hora; o que não é seu fica só em prova até comprar
function vitrine(){const it=SHOP[tab],i=prova[tab],falta=i===undefined||!it?null:it[1][i][1]-save.stars,c=$('bCompra');c.hidden=falta===null||falta>0;if(!c.hidden)c.innerHTML='Comprar por '+it[1][i][1]+STAR;
  const outros=Object.keys(prova).filter(k=>k!==tab).length;$('gAviso').textContent=falta>0?'Só olhando: faltam '+falta+' moedas para comprar.':falta!==null?'Gostou? Compre para correr com ele.':outros?'Você está vendo itens que ainda não comprou.':''}
$('items').onclick=e=>{const b=e.target.closest('button');if(!b||b.disabled)return;if(b.dataset.p){const k=b.dataset.p,n=save.parts[k]||0;save.stars-=partCost(n);save.parts[k]=n+1;SOM.compra();store();guardaRolagem();G.st=myStats();return}
  const i=+b.dataset.i;if(save[SHOP[tab][0]].includes(i)){delete prova[tab];save[tab]=i;store()}else prova[tab]=i;mostra()};
function guardaRolagem(){const e=$('items'),x=e.scrollLeft,y=e.scrollTop;garage();e.scrollLeft=x;e.scrollTop=y}
function mostra(){if(tab==='car'&&AC)sound.troca=AC.currentTime+.12;if(tab==='pil')trocaPiloto();setMe();guardaRolagem();G.st=myStats()}
$('bCompra').onclick=()=>{const[key,list]=SHOP[tab],i=prova[tab];if(i===undefined)return;if(save.stars<list[i][1]){SOM.negado();return}save.stars-=list[i][1];save[key]=[...save[key],i];save[tab]=i;delete prova[tab];store();SOM.compra();mostra()};
async function openGarage(from){await preparaOficina().catch(()=>{});if(inGarage||$(from).hidden)return;backTo=from;$(from).hidden=true;$('hud').hidden=true;inGarage=true;garIn(true);trocaPiloto().catch(()=>{});garage();show('pGarage')}
$('bGarage').onclick=()=>openGarage('menu');$('bGarage2').onclick=()=>openGarage('pEnd');
$('bClose').onclick=()=>{if(Object.keys(prova).length){prova={};setMe();trocaPiloto()}hide('pGarage');inGarage=false;garIn(false);snap=true;$(backTo).hidden=false;if(backTo==='menu')label0();else{if(emFesta)R.toneMappingExposure=1;else $('hud').hidden=false}};

$('bCups').onclick=()=>{audio();cups()};$('bCupsClose').onclick=()=>hide('pCups');$('bPlay').onclick=()=>{audio();mapa()};$('bMapClose').onclick=()=>hide('pMap');$('bNext').onclick=()=>next();
$('bPause').onclick=()=>pause(true);$('bResume').onclick=()=>pause(false);$('bRestart').onclick=()=>emDes()?desafio(L.di):race()?startRace():play(L.n);$('bNet').onclick=()=>{audio();Net.abrir()};$('bHome').onclick=$('bHome2').onclick=()=>{if(save.run&&save.run.over){cupEnd(save.run.cup);return}home()};
$('bLivre').onclick=()=>{audio();pintaLivre();show('pLivre')};$('lvVolta').onclick=()=>hide('pLivre');$('lvVai').onclick=()=>livre();
const seg=(id,ops,v)=>$(id).innerHTML=ops.map(([k,n])=>`<button role="radio" aria-checked="${k===v}" data-v="${k}">${n}</button>`).join('');
function pintaLivre(){$('lvPistas').innerHTML=WORLDS.map((w,i)=>`<button role="radio" aria-checked="${i===lv.w}" data-v="${i}" style="--f:url(t/ceu${i}.jpg)">${w.name}</button>`).join('');const o=climasDe(lv.w);if(!o.includes(lv.c))lv.c='';seg('lvClima',o.map(c=>[c,c?CLIMA[c].nome:'Limpo']),lv.c);seg('lvNivel',[[0,'Fáceis'],[1,'Médios'],[2,'Difíceis']],lv.n)}
for(const[id,k]of[['lvPistas','w'],['lvClima','c'],['lvNivel','n']])$(id).onclick=e=>{const b=e.target.closest('button');if(!b)return;lv[k]=k==='c'?b.dataset.v:+b.dataset.v;pintaLivre()};

/* ---------- ajustes ---------- */
const TAM=[['turbo','Turbo'],['acel','Acelerar'],['freio','Freio'],['dir','Direção']];
function ajustes(){const c=save.ctl,lig=(k,n,v,d='')=>`<label class="liga"><span>${n}${d?`<small>${d}</small>`:''}</span><input type="checkbox" role="switch" data-l="${k}" ${v?'checked':''}></label>`;
  $('conf').innerHTML=`<h3>Direção</h3><div class="tipos" role="radiogroup" aria-label="Tipo de direção">${[['arrasta','Arrastar na tela','<path d="M8 24h48M16 16l-8 8 8 8M48 16l8 8-8 8"/><circle cx="32" cy="24" r="7" class="ch"/>'],['joy','Alavanca redonda','<circle cx="32" cy="24" r="20"/><circle cx="37" cy="24" r="8" class="ch"/>'],['setas','Setas','<rect x="4" y="10" width="25" height="28" rx="6"/><rect x="35" y="10" width="25" height="28" rx="6"/><path d="m19 18-6 6 6 6M45 18l6 6-6 6"/>']].map(([k,n,g])=>`<button role="radio" aria-checked="${c.tipo===k}" data-t="${k}"><svg viewBox="0 0 64 48">${g}</svg>${n}</button>`).join('')}</div>
  <div class="ligas">${lig('auto','Acelerar sozinho',c.auto,'Desligue para usar o botão de acelerar')}${lig('lado','Direção do lado direito',c.lado==='dir','Troca os botões de lado')}</div>
  <h3>Tamanho dos botões</h3><div id="prev" aria-hidden="true"></div><div class="tams">${TAM.filter(([k])=>(k!=='acel'||!c.auto)&&(k!=='dir'||c.tipo!=='arrasta')).map(([k,n])=>`<label>${n}<input type="range" min="70" max="140" step="5" value="${Math.round(c.t[k]*100)}" data-s="${k}"></label>`).join('')}</div>
  <h3>Som e tela</h3><div class="ligas">${lig('sound','Som',save.sound)}${lig('musica','Música',save.musica)}${lig('vib','Vibrar nas batidas',c.vib)}${lig('cine','Câmera de cinema',c.cine,'Apresentação na largada e na chegada')}${lig('mapa','Mapa da pista',c.mapa)}</div>`;amostra()}
// miniatura de como os botões vão ficar na corrida
function amostra(){const c=save.ctl,p=$('prev'),b=(k,t,n)=>`<b class="${k}" style="--z:${c.t[t]}">${n}</b>`;p.className=c.lado==='dir'?'dir':'';p.innerHTML=`<div>${c.tipo==='joy'?b('j','dir','<i></i>'):c.tipo==='setas'?b('s','dir','‹')+b('s','dir','›'):'<em>Arraste em qualquer lugar</em>'}</div><div>${b('tu','turbo','Turbo')}${c.auto?'':b('p','acel','Acel.')}${b('p','freio','Freio')}</div>`}
$('conf').onclick=e=>{const b=e.target.closest('[data-t]');if(b){save.ctl.tipo=b.dataset.t;store();ajustes();$('conf').querySelector('[data-t][aria-checked=true]').focus({preventScroll:true})}};
$('conf').oninput=e=>{const d=e.target.dataset,c=save.ctl;if(d.s){c.t[d.s]=e.target.value/100;amostra()}else if(d.l){const v=e.target.checked;if(d.l==='lado')c.lado=v?'dir':'esq';else if(d.l==='sound'){save.sound=v;if(saida)saida.gain.value=v?.9:0;if(v)audio()}else if(d.l==='musica')save.musica=v;else c[d.l]=v;if(d.l==='auto'||d.l==='lado')ajustes()}store();arruma()};
$('bConf').onclick=$('bConf2').onclick=()=>{audio();ajustes();show('pConf')};$('bConfOk').onclick=()=>hide('pConf');
// põe os botões da corrida do jeito que a pessoa escolheu
function arruma(){const c=save.ctl,h=$('hud');const t=c.t,dir=c.tipo==='joy'?140*t.dir:c.tipo==='setas'?156*t.dir+10:0,bot=104*t.turbo+12+(c.auto?76*t.freio:92*t.acel),f=dir?Math.min(1,(innerWidth-46)/(dir+bot)):1;for(const k in t)h.style.setProperty('--'+k,t[k]*f);h.classList.toggle('canhoto',c.lado==='dir');h.classList.toggle('vol',c.tipo!=='arrasta');$('joy').hidden=c.tipo!=='joy';$('setas').hidden=c.tipo!=='setas';$('bAcel').hidden=c.auto;$('mapa').hidden=!c.mapa}

addEventListener('resize',()=>arruma());

/* ---------- cinema ---------- */
function abreCine(tipo,lista,dur,fim){cine={tipo,lista,i:0,t:0,dur,fim};$('hud').classList.add('some');$('cine').hidden=false;$('toast').className='';$('count').textContent='';placaCine();snap=true}
function placaCine(){const c=cine.lista[cine.i],ch=cine.tipo==='chega';$('cN').textContent=ch?ord(cine.i+1):c.boss?'Chefão':ord(ranking().indexOf(c)+1);$('cT').textContent=c.me?(online()?save.nick||'Você':PILOTOS[save.pil|0].name+' (você)'):c.name;const q=c.me?save.car:c.cfg?c.cfg.car:c.boss?-1:RIVALS[c.id].car;$('cS').textContent=ch?fmt(tempoDe(c)):c.boss?BOSSES[L.boss-1].txt:CARS[q].name;if(!calm)$('cine').lastElementChild.previousElementSibling.animate([{opacity:0,transform:'translateY(10px)'},{opacity:1,transform:'none'}],{duration:260,easing:EO})}
function fechaCine(mudo){if(!cine)return;const f=cine.fim;cine=null;$('cine').hidden=true;$('hud').classList.remove('some');snap=true;introK=G.state==='grid'?0:1;if(!mudo)f&&f()}
function passaCine(dt){if((cine.t+=dt)<cine.dur)return;if(++cine.i>=cine.lista.length){cine.i--;fechaCine();return}cine.t=0;placaCine()}
// na largada aparecem todos, do primeiro ao último, e você por fim
function cineLarga(fim){const l=[...ranking().filter(c=>!c.me&&!c.fora),G];if(!save.ctl.cine||calm||!RV.length){introK=0;fim&&fim();return}abreCine('larga',l,l.length>3?1.35:2.1,fim)}
function cineChega(fim){const l=ranking().filter(c=>!online()||c.done&&c.done<9999&&!c.fora).slice(0,3);if(!save.ctl.cine||calm){fim();return}abreCine('chega',l,2.1,fim)}
$('cine').addEventListener('pointerdown',()=>cine&&cine.t+cine.i*9>.25&&fechaCine());

/* ---------- mapa ---------- */
let mapaB=null,mapaP=null;
function mapaPista(){const cv=$('mapa'),W=88,H=128,d=2;cv.width=W*d;cv.height=H*d;const P=[];for(let s=0;s<=L.end;s+=6)P.push([mx(s,0),mz(s,0)]);const e=P[P.length-1],a=Math.atan2(e[0]-P[0][0],-(e[1]-P[0][1])),c=Math.cos(a),n=Math.sin(a),g=(x,z)=>[x*c+z*n,-x*n+z*c];let x0=1e9,x1=-1e9,z0=1e9,z1=-1e9;for(const p of P){const q=g(...p);x0=Math.min(x0,q[0]);x1=Math.max(x1,q[0]);z0=Math.min(z0,q[1]);z1=Math.max(z1,q[1])}
  const k=Math.min((H-20)/(z1-z0),(W-20)/Math.max(1,x1-x0)),kx=Math.min((W-22)/Math.max(1,x1-x0),k*1.7);mapaP=s=>{const q=g(mx(s,0),mz(s,0));return[(W/2+(q[0]-(x0+x1)/2)*kx)*d,(H/2+(q[1]-(z0+z1)/2)*k)*d]};
  mapaB=document.createElement('canvas');mapaB.width=cv.width;mapaB.height=cv.height;const b=mapaB.getContext('2d');b.lineJoin=b.lineCap='round';const tr=(a,z,l,cor)=>{b.beginPath();for(let s=a;s<=z;s+=6){const p=mapaP(Math.min(s,L.end));s===a?b.moveTo(...p):b.lineTo(...p)}b.lineWidth=l*d;b.strokeStyle=cor;b.stroke()};tr(0,L.end,6.5,'rgba(8,10,12,.75)');tr(0,L.end,3,'#f1f1ee');for(const q of L.secs)if(q.type==='tunel')tr(q.s0,q.s1,3,'#80868f');const f=mapaP(L.end);for(let i=0;i<4;i++)for(let j=0;j<2;j++){b.fillStyle=(i+j)%2?'#111':'#fff';b.fillRect(f[0]+(i-2)*3*d,f[1]+(j-1)*3*d,3*d,3*d)}}
function mapaPonto(){const g=$('mapa').getContext('2d');g.clearRect(0,0,999,999);g.drawImage(mapaB,0,0);const pt=(c,cor,r,bo)=>{const p=mapaP(clamp(c.s,0,L.end));g.beginPath();g.arc(p[0],p[1],r*2,0,7);g.fillStyle=cor;g.fill();g.lineWidth=bo*2;g.strokeStyle=c.me?'#fff':'rgba(0,0,0,.7)';g.stroke()};for(const c of RV)if(!c.fora)pt(c,c.boss?'#ff4326':PAINTS[c.cfg?c.cfg.paint:RIVALS[c.id].paint][1],3.4,1);pt(G,'#ffb21a',4.6,1.8)}

// o navegador só libera o som depois do primeiro toque
for(const t of['pointerdown','keydown'])addEventListener(t,()=>audio(),{capture:true,passive:true});
document.addEventListener('visibilitychange',()=>{if(document.hidden){pause(true);if(AC)AC.suspend()}else if(AC&&save.sound)AC.resume()});

fx={
  hurt(){if(G.state==='menu')return;$('hurt').classList.add('on');setTimeout(()=>$('hurt').classList.remove('on'),110);shake=calm?0:.5;hud();SOM.batida();burst(16,['#ffc21a','#ff7a1a'],9,4);burst(8,['#6b5a4c'],7);try{save.ctl.vib&&navigator.vibrate&&navigator.vibrate(60)}catch(e){}},
  over(){const l=L;setTimeout(()=>{if(G.state==='over'&&L===l)ended(false)},650)},
  win(){const p=race()?ranking().indexOf(G)+1:0;if(p)$('pos').innerHTML='<b>'+ord(p)+'</b>/'+(RV.length+1);if(L.boss)toast('Chefão derrotado!',1700);else toast(p?(p===1?'Você venceu!':ord(p)+' lugar!'):'Chegou!',1500);if(!p||p<4)SOM.vitoria();for(let i=0;i<3;i++)setTimeout(()=>burst(26,['#ffc21a','#e8391d','#17b3a0','#fff'],13),i*230);const l=L,ok=()=>G.state==='win'&&L===l;setTimeout(()=>{if(!ok())return;if(!race())return ended(true);cineChega(()=>{if(ok())online()?Net.fim():raceEnd()})},1700)},
  star(q){q.o.visible=false;const p=q.o.position;for(let i=0;i<5;i++)puff(p.x,p.y,p.z,'#ffc23a',{l:.45,z:.14,gr:0,a:1,hot:3,v:[(Math.random()-.5)*6,Math.random()*5,-G.speed*.8]});if(G.state==='play'){hud();q.anel?SOM.anel(G.aneis):SOM.moeda(G.got)}},
  combo(n){if(G.state!=='play')return;toast(n+' seguidos! Mais velocidade!',900);SOM.combo()},
  item(t){for(const q of L.itens)if(q.got&&q.o)q.o.visible=false;if(G.state!=='play')return;const c={raio:'#ffd21a',nitro:'#2aa9ff',ima:'#ff3b2a',escudo:'#35e0a0'}[t];burst(16,[c,'#fff'],8,3);toast({raio:'Arrancada!',nitro:'Turbo cheio!',ima:'Ímã ligado!',escudo:'Escudo ligado!'}[t],900);SOM[t]()},
  escudo(){burst(22,['#35e0a0','#fff'],10,4);shake=calm?0:.3;SOM.quebraEscudo();toast('O escudo salvou!',800)},
  jump(){if(G.state!=='play')return;SOM.rampa();if(G.jumps%4===1&&!race())toast(['Uau!','Que salto!','Voou!'][G.jumps/4%3|0],650)},
  pad(){if(G.state==='play')SOM.faixa()},
  drop(o){addObs(o);SOM.rampa()},
  tired(){toast('Ele cansou! Turbo nele!',1500);SOM.valvula();SOM.combo()},
  ram(c){hud();shake=calm?0:.6;SOM.batida(1.2);const m=rivals[0];burst(24,['#ffc21a','#ff7a1a','#fff2d0'],11,4,m);if(c.hp>0)toast(['Pancada!','Boa!','Na lata!'][c.hp%3],800);else{burst(50,['#ff7a1a','#ffc21a','#5a5550'],16,4,m);SOM.explode()}},
  touch(c){if(G.state==='play'){SOM.raspa();shake=calm?0:Math.max(shake,.22);burst(5,['#ffc87a'],5,4)}},
  land(c,v){const m=c.me?me:rivals[c.id];if(!m||!m.root.visible)return;m.sq=clamp(-v*.028,.1,.4);if(c.me&&G.state==='play'){SOM.pouso(clamp(-v*.1,.5,1.3));shake=calm?0:Math.max(shake,.18)}const p=m.root.position;for(let i=0;i<9;i++)puff(p.x+(i-4)*.35,c.y+.15,p.z+.5,DUST[L.w],{z:.6,l:.6,a:.34,v:[(i-4)*.7,1.2,-c.speed*.35]})},
  fall(){if(G.state==='play')SOM.queda()},
  back(){snap=true;trailReset()},rebuild(){makeLevel(L.n);build();reset(myStats());weather();snap=true}};

/* ---------- controles ---------- */
const down={},hold={t:0,a:0,f:0,d:0};let drag=null;const largaTudo=()=>{hold.t=hold.a=hold.f=hold.d=0;const k=$('joy').firstElementChild;k.style.transform='';for(const e of $('setas').children)e.classList.remove('on')};
addEventListener('keydown',e=>{const k=e.key.toLowerCase();if(k==='escape'||k==='p'){if(inGarage)$('bClose').click();else if(cine)fechaCine();else if(!$('pConf').hidden)hide('pConf');else if(!$('pLivre').hidden)hide('pLivre');else if(!$('pCups').hidden)hide('pCups');else if(!$('pMap').hidden)hide('pMap');else if(!$('pDes').hidden)hide('pDes');else if(!$('pCred').hidden)hide('pCred');else pause(!paused);return}if(cine&&(k===' '||k==='enter')){e.preventDefault();fechaCine();return}if(['arrowleft','arrowright','arrowdown','s','a','d',' ','shift','arrowup','w'].includes(k)){down[k]=1;if((G.state==='play'||G.state==='grid')&&!paused)e.preventDefault()}});
addEventListener('keyup',e=>{delete down[e.key.toLowerCase()]});addEventListener('blur',()=>{for(const k in down)delete down[k];largaTudo()});
const cv=$('c');cv.addEventListener('pointerdown',e=>{if(drag)return;drag={id:e.pointerId,x:e.clientX};cv.setPointerCapture(e.pointerId)});
cv.addEventListener('pointermove',e=>{if(!drag||e.pointerId!==drag.id)return;const d=e.clientX-drag.x;drag.x=e.clientX;if(inGarage){gA+=d*.012;gV=d*.4;return}if(emFesta)return;if(G.state==='play'&&!paused&&save.ctl.tipo==='arrasta')G.target+=d/Math.min(innerWidth,620)*19});
for(const t of['pointerup','pointercancel'])cv.addEventListener(t,e=>{if(drag&&e.pointerId===drag.id)drag=null});
for(const[id,k]of[['bTurbo','t'],['bAcel','a'],['bFreio','f']]){const b=$(id);b.addEventListener('pointerdown',e=>{e.preventDefault();hold[k]=1;b.setPointerCapture(e.pointerId)});for(const t of['pointerup','pointercancel','lostpointercapture'])b.addEventListener(t,()=>hold[k]=0);b.addEventListener('contextmenu',e=>e.preventDefault())}
// alavanca: a bolinha segue o dedo dentro do círculo; setas: dá para escorregar o dedo de uma para a outra
function volante(el,f){let id=null;el.addEventListener('pointerdown',e=>{e.preventDefault();if(id!==null)return;id=e.pointerId;el.setPointerCapture(id);f(e,el.getBoundingClientRect())});el.addEventListener('pointermove',e=>{if(e.pointerId===id)f(e,el.getBoundingClientRect())});for(const t of['pointerup','pointercancel','lostpointercapture'])el.addEventListener(t,e=>{if(e.pointerId===id){id=null;f(null)}});el.addEventListener('contextmenu',e=>e.preventDefault())}
volante($('joy'),(e,r)=>{const k=$('joy').firstElementChild;if(!e){hold.d=0;k.style.transform='';return}const R0=r.width*.34;let x=e.clientX-r.left-r.width/2,y=e.clientY-r.top-r.height/2;const m=Math.hypot(x,y),q=m>R0?R0/m:1;x*=q;y*=q;k.style.transform=`translate(${x.toFixed(1)}px,${y.toFixed(1)}px)`;const v=clamp(x/R0,-1,1),a=Math.abs(v);hold.d=a<.1?0:Math.sign(v)*Math.pow((a-.1)/.9,1.25)});
volante($('setas'),(e,r)=>{const v=!e?0:e.clientX<r.left+r.width/2?-1:1;hold.d=v;[...$('setas').children].forEach((b,i)=>b.classList.toggle('on',v===(i?1:-1)))});
let virava=0;function comandos(){const v=clamp((down.arrowright||down.d?1:0)-(down.arrowleft||down.a?1:0)+hold.d,-1,1);if(!v&&virava)G.target=clamp(G.target,G.u-.9,G.u+.9);virava=v;G.gas=save.ctl.auto||hold.a||down.arrowup||down.w?1:0;G.freio=hold.f||down.arrowdown||down.s?1:0;return v}

/* ---------- laço principal ---------- */
let last=0,slowN=0,tier=0,hudN=0;
function counter(dt){gridT+=dt;introK=clamp(gridT/2.4,0,1);const n=gridT<1.2?0:gridT<2?1:gridT<2.8?2:gridT<3.6?3:4;if(n!==gridN){gridN=n;const e=$('count');e.textContent=['','3','2','1','Já!'][n];e.animate(calm?[{opacity:0},{opacity:1}]:[{opacity:0,transform:'scale(1.12)'},{opacity:1,transform:'none'}],{duration:240,easing:EO});SOM.luz(n);if(n===4){G.state='play';introK=1;setTimeout(()=>{$('count').textContent=''},700)}}}
function hudStep(){hudN++;$('tank').style.transform='scaleY('+G.tank.toFixed(3)+')';if(hudN%4)return;$('kmh').textContent=Math.round(G.speed*4.3);$('draft').classList.toggle('on',G.draft>.5);const pw=(G.escudo?'Escudo ':'')+(G.ima>0?'Ímã '+Math.ceil(G.ima)+' s':'');if($('pw').textContent!==pw)$('pw').textContent=pw;if(emDes()){const m=metaDesafio();if($('meta').textContent!==m.txt)$('meta').textContent=m.txt;$('meta').className=m.falhou?'mal':m.ok?'bom':'';if(m.falhou&&G.state==='play'){G.state='over';beep(300,90,.5,'sawtooth',.1);fx.over()}}$('prog').style.transform='scaleX('+clamp(G.s/L.end,0,1)+')';
  if(save.ctl.mapa&&mapaB)mapaPonto();const rl=fmt(G.state==='win'&&G.done?G.done:G.rt);if($('relogio').textContent!==rl)$('relogio').textContent=rl;
  if(race()){const p=ranking().indexOf(G)+1;if(G.state!=='win')$('pos').innerHTML='<b>'+ord(p)+'</b>/'+(RV.length+1);if(p!==lastPos){if(p<lastPos&&G.state==='play'&&G.rt>3&&G.t-posT>1.6){posT=G.t;const o=ranking()[p];SOM.posicao();toast(p===1?'Liderança!':'Passou '+(o?o.name:'')+'!',800)}lastPos=p}}}
function loop(now){requestAnimationFrame(loop);const raw=(now-last)/1000;last=now;if(raw<=0||raw>1)return;frames++;
  // em aparelhos lentos, baixa a qualidade aos poucos
  // 30 quadros por segundo está bom (é o limite do iPhone na economia de bateria)
  if(raw>(tier>2?.055:.04))slowN++;else slowN=Math.max(0,slowN-.5);if(slowN>50&&tier<4&&!window.__stop&&$('carga').hidden){slowN=0;tier++;if(tier===1||tier===3){px=Math.max(Math.min(1,devicePixelRatio||1),px*.8);size()}else if(tier===2){sun.shadow.mapSize.set(768,768);if(sun.shadow.map){sun.shadow.map.dispose();sun.shadow.map=null}}else post.on=false}
  const dt=Math.min(raw,.05);if(inGarage){drawGarage(dt);sound();return}if(!me||!world)return;if(emFesta){drawFesta(dt);Net.passo(dt);sound();return}
  Net.passo(dt);if((!paused||online())&&!window.__stop){if(cine){if(cine.tipo==='larga'&&online()&&Net.ja)fechaCine(true);else passaCine(dt)}if(G.state==='grid'&&!cine&&(!online()||Net.ja))counter(dt);const n=Math.ceil(dt/.0125),auto=G.state==='menu'||window.__auto||(G.state==='win'&&race()),want=!!(hold.t||down[' ']||down.shift),vira=comandos();if(auto)G.gas=1,G.freio=0;
    for(let i=0;i<n;i++){if(G.state!=='grid'){if(auto)pilot(G,dt/n);for(const c of RV)pilot(c,dt/n)}tick(dt/n,vira,auto?null:want)}
    if(G.state==='menu')G.want=false;if(hintT>0&&G.state==='play'&&(hintT-=dt)<=0){$('hint').style.opacity=0;setTimeout(()=>$('hint').hidden=true,240)}}
  if(!$('hud').hidden)hudStep();sound();draw(paused&&!online()?0:dt)}
size();
(async()=>{const w=worldOf(save.level);if(!await pronto(w,[myCfg()]))return;G.mode='aventura';makeLevel(save.level);build();await setMe();reset(myStats());G.state='menu';weather();snap=true;label0();$('menuActs').hidden=false;$('menuActs').animate(calm?[{opacity:0},{opacity:1}]:[{opacity:0,transform:'translateY(10px)'},{opacity:1,transform:'none'}],{duration:280,easing:EO});
requestAnimationFrame(t=>{last=t;requestAnimationFrame(loop)})})();
