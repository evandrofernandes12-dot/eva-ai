// Corrida online: salas de até 6 pessoas usando o canal ao vivo da página.
// Cada aparelho calcula o próprio carro e publica posição; o anfitrião também calcula os adversários extras.
const Net={ja:false};{
let lobby=null,sala=null,cod='',t0=0,vez=null,corrida='',conf=null,acc=0,tab=0,offs=[],premio=0,emFim=false,wait=0,ultimo=0;
const esc=s=>String(s).replace(/[&<>"']/g,c=>'&#'+c.charCodeAt(0)+';'),nome=v=>typeof v==='string'&&v.trim()?v.trim().slice(0,14):'Piloto';
const int=(v,n)=>Number.isInteger(v)&&v>=0&&v<n?v:0,cfgOk=c=>{c=c&&typeof c==='object'?c:{};return{car:int(c.car,CARS.length),paint:int(c.paint,PAINTS.length),decal:int(c.decal,DECALS.length),rim:int(c.rim,RIMS.length),wing:int(c.wing,WINGS.length),lat:int(c.lat,LATAS.length),pil:int(c.pil,PILOTOS.length)}};
const gente=()=>sala?sala.peers().filter(p=>p.kind==='viewer'&&p.presence&&Number.isFinite(p.presence.t)).sort((a,b)=>a.presence.t-b.presence.t||(a.peer<b.peer?-1:1)):[];
const eu=()=>gente().find(p=>p.sameTab),dono=()=>gente()[0],souDono=()=>{const d=dono();return!!d&&d.sameTab};
const quieto=p=>p&&p.catch(()=>{}),diga=t=>{$('nP').textContent=t};
function tela(t){$('nLobby').hidden=t!=='lobby';$('nSala').hidden=t!=='sala';$('nVoltar').textContent=t==='sala'?'Sair da sala':'Voltar'}
let abrindo=null;
Net.abrir=async()=>{show('pNet');if(sala){pintaSala();return}tela('');$('nT').textContent='Online';diga('Conectando…');$('nNick').value=save.nick;
  if(!lobby){abrindo=abrindo||(window.claude&&window.claude.use?window.claude.use('room'):Promise.resolve(null)).catch(()=>null);const espera=setTimeout(()=>{if(!lobby)diga('Ainda conectando…')},6000);lobby=await abrindo;abrindo=null;clearTimeout(espera);
    if(lobby)lobby.onPeers(pintaLobby,()=>{lobby=null;sala=null;if(online()||!$('pNet').hidden){home();toast('Conexão perdida',1800)}})}
  if($('pNet').hidden||sala)return;
  if(!lobby){diga('O online não está disponível aqui. Abra o link do jogo com sua conta do Claude conectada. Quem joga com você precisa ter sido convidado para o jogo.');return}
  diga('Crie uma sala e passe o código, ou entre na sala de alguém.');tela('lobby');pintaLobby()};
function pintaLobby(){if($('nLobby').hidden||!lobby)return;const m=new Map();for(const p of lobby.peers()){const s=p.presence&&p.presence.sala;if(typeof s==='string'&&/^[A-Z0-9]{4}$/.test(s))m.set(s,[...(m.get(s)||[]),nome(p.presence.nick)])}
  $('nSalas').innerHTML=m.size?'<h3>Salas abertas</h3>'+[...m].slice(0,12).map(([s,g])=>`<button class="alt" data-c="${s}" ${g.length>5?'disabled':''}>${s}<small>${esc(g.slice(0,3).join(', '))}, ${g.length}/6</small></button>`).join(''):''}
const nick=()=>{save.nick=$('nNick').value.trim().slice(0,14);store();return nome(save.nick)};
async function entrar(c){if(!lobby)return;const meu=nick();tela('');diga('Entrando na sala '+c+'…');let s;
  try{s=await lobby.join('sala-'+c.toLowerCase())}catch(e){tela('lobby');diga(e&&e.code==='not_permitted'?'Sua conta não pode usar salas neste jogo.':'Não deu para entrar. Tente de novo.');return}
  if($('pNet').hidden){quieto(s.leave());return}
  await new Promise(r=>setTimeout(r,1300)); // espera a lista de quem já está lá
  const la=s.peers().filter(p=>!p.sameTab&&p.presence&&Number.isFinite(p.presence.t));if(la.length>5){quieto(s.leave());tela('lobby');diga('Essa sala já está cheia.');return}
  sala=s;cod=c;t0=Math.max(Date.now(),...la.map(p=>p.presence.t+1));corrida='';vez=null;const g=la.find(p=>p.presence.go);ultimo=g?g.presence.go.id:'';
  quieto(s.presence({t:t0,nick:meu,cfg:cfgOk(save),fase:'sala',pr:'',st:null,go:null,b:null}));quieto(lobby.presence({sala:c,nick:meu}));offs=[s.onPeers(mudou,()=>{if(sala===s){home();toast('Conexão perdida',1800)}})];pintaSala()}
function pintaSala(){if(!sala)return;tela('sala');$('nT').textContent='Sala '+cod;const g=gente(),d=souDono(),oc=g.some(p=>!p.sameTab&&p.presence.fase==='corrida');diga('Passe este código para quem vai jogar com você.');
  $('nGente').innerHTML=g.map((p,i)=>{const c=PAINTS[cfgOk(p.presence.cfg).paint];return`<div><u style="--a:${c[1]};--b:${c[2]}"></u><b>${esc(nome(p.presence.nick))}</b><span>${p.sameTab?'você':p.presence.fase==='corrida'?'correndo':i?'':'anfitrião'}</span></div>`}).join('');
  $('nHost').hidden=!d;const trava=oc&&Date.now()-wait<30000;$('nStart').disabled=trava||(g.length<2&&!$('nBots').checked);$('nEspera').textContent=d?(trava?'Esperando quem ainda está correndo.':g.length<2?'Você está sozinho na sala por enquanto.':''):g.length?'Quem larga a corrida é '+nome(dono().presence.nick)+'.':''}
function mudou(){if(!sala)return;const g=gente(),d=g.find(p=>p.presence.go&&typeof p.presence.go==='object'&&p.presence.go.id!==ultimo);
  if(d)comecar(d.presence.go,g);
  if(corrida&&conf){for(const c of RV){if(c.peer){const p=sala.peers().find(q=>q.peer===c.peer);if(!p){c.fora=true;c.n=null;c.done=c.done||9999}else if(p.presence.pr===corrida&&p.presence.st!==c.raw){c.raw=p.presence.st;const n=unpack(c.raw);if(n)c.n=n}}
      else if(!souDono()){const h=dono(),b=h&&h.presence.b;if(b&&b!==conf.b0&&Array.isArray(b)&&h.presence.pr===corrida){const a=b[c.id-conf.gente];if(a!==c.raw){c.raw=a;const n=unpack(a);if(n)c.n=n}}}}
    const go=g.map(p=>p.presence.go).find(x=>x&&x.id===corrida);if(go&&go.on)Net.ja=true}
  if(!$('pNet').hidden)pintaSala()}
async function comecar(go,g){ultimo=go.id;wait=Date.now();const sl=sala;
  // carrega o cenário e os carros antes de dizer aos outros que está pronto
  if(inGarage)$('bClose').click();const bs=RIVALS.slice(0,int(go.n,6)).map(cfgOk);if(!await pronto(int(go.w,6),[myCfg(),...g.map(p=>cfgOk(p.presence.cfg)),...bs])||sala!==sl||ultimo!==go.id)return;g=gente();const l=Array.isArray(go.l)?go.l.filter(x=>typeof x==='string').slice(0,6):[],m=eu();if(!m||!l.includes(m.peer)||typeof go.id!=='string')return;
  corrida=go.id;Net.ja=false;acc=0;emFim=false;premio=0;conf={gente:0};const ps=l.map(x=>sala.peers().find(p=>p.peer===x)).filter(Boolean),bots=int(go.n,6);
  G.mode='corrida';setRivals(null);makeOnline(int(go.w,6),go.seed|0,CLIMA[go.c]?go.c:'');build();const st=statsOf(0,{motor:2,turbo:2,pneu:2});reset(st); // desempenho igual para todos
  RV=[];l.forEach((x,i)=>{if(x===m.peer)return;const p=ps.find(q=>q.peer===x);RV.push(newCar({id:RV.length,vaga:i,peer:x,net:true,name:p?nome(p.presence.nick):'Piloto',cfg:cfgOk(p&&p.presence.cfg),fora:!p,done:p?0:9999,st}))});
  conf.gente=RV.length;const nomes=ps.map(p=>nome(p.presence.nick).trim().toLowerCase().split(' ')[0]),robo=i=>nomes.includes(RIVALS[i].name.toLowerCase())?['Carlos','Fernanda','Rafael','Mariana','Eduardo'][i]:RIVALS[i].name; // o robô troca de nome se alguém da sala já usa o dele
  for(let i=0,q=Math.min(bots,5-RV.length);i<q;i++)RV.push(newCar({id:RV.length,vaga:l.length+i,bot:true,name:robo(i),cfg:cfgOk(RIVALS[i]),miss:RIVALS[i].miss,st:Object.assign(statsOf(0,{motor:2,turbo:1,pneu:3}),{spd:1.03+RIVALS[i].skill})}));
  const vaga=(c,i)=>{c.s=30-i*4.2;c.u=c.target=i%2?2.6:-2.6;c.y=ground(c.s,c.u)};vaga(G,l.indexOf(m.peer));RV.forEach(c=>vaga(c,c.vaga));
  setRivals(RV.map(c=>({...c.cfg,name:c.name})));G.t=0;G.state='grid';gridT=0;gridN=0;introK=1;lastPos=RV.length+1;$('lvl').textContent='Sala '+cod;begin();cineLarga(RV.length>bots?()=>toast('Esperando todos…',1800):null);
  wait=Date.now();quieto(sala.presence({pr:corrida,fase:'corrida',st:pack(G),b:null,go:souDono()?go:null}))}
$('nStart').onclick=()=>{if(!souDono())return;const g=gente().slice(0,6),w=$('nPista').value;const go={id:Math.random().toString(36).slice(2,10),seed:Math.random()*1e9|0,w:w==='x'?Math.random()*6|0:+w,c:'',l:g.map(p=>p.peer),n:$('nBots').checked?6-g.length:0,on:0};{const k=$('nClima').value,o=climasDe(go.w);go.c=k==='x'?o[Math.random()*3|0]:k==='r'?o[1]:k}vez=go;audio();quieto(sala.presence({go}));comecar(go,g)};
// chamado a cada quadro
Net.passo=dt=>{if(!sala||!corrida||!online())return;const d=souDono();for(const c of RV)if(c.bot)c.net=!d;
  G.ref=(()=>{const h=[G,...RV.filter(c=>c.peer&&!c.fora)];return h.reduce((a,c)=>a+c.s,0)/h.length})();
  if(d&&!Net.ja&&G.state==='grid'){const go=vez&&vez.id===corrida?vez:null,todos=RV.filter(c=>c.peer&&!c.fora).every(c=>{const p=sala.peers().find(q=>q.peer===c.peer);return!p||p.presence.pr===corrida});if(todos&&!cine||Date.now()-wait>45000){Net.ja=true;vez={...(go||{id:corrida,l:[]}),on:1};quieto(sala.presence({go:vez}))}}
  if(!d&&!Net.ja&&Date.now()-wait>60000)Net.ja=true;
  acc+=dt;if(acc>.066){acc=0;const o={st:pack(G)};if(d)o.b=RV.filter(c=>c.bot).map(pack);quieto(sala.presence(o))}
  if(emFim&&(tab+=dt)>.4){tab=0;placar()}};
function placar(){const R=ranking(),me=R.indexOf(G);$('eTable').innerHTML=R.map((c,i)=>`<div class="${c.me?'me':''}"><b>${ord(i+1)}</b><span>${esc(c.me?'Você':c.name)}</span><span>${c.fora?'saiu':c.done?fmt(c.done):'correndo'}</span><span></span></div>`).join('');$('eT').textContent=me===0?'Vitória!':ord(me+1)+' lugar'}
Net.fim=()=>{if(!sala)return;emFim=true;tab=0;const pos=ranking().indexOf(G);premio=Math.round(PRIZE[Math.min(pos,5)]*1.5);save.stars+=premio+G.got;store();quieto(sala.presence({fase:'sala',st:pack(G)}));wait=Date.now();placar();
  $('eP').textContent='Seu tempo: '+fmt(G.done);$('e1').textContent=gente().length;$('e1l').textContent='na sala';$('e2').textContent='+'+(premio+G.got);$('bNext').textContent='Voltar à sala';next=()=>{fimFesta();hide('pEnd');show('pNet');pintaSala()};show('pEnd');festa(ranking().slice(0,3).map(c=>c.me?{me:1}:{name:c.name,pil:c.cfg?c.cfg.pil:0,cor:c.cfg?c.cfg.paint:0}))};
Net.sair=()=>{if(sala){const s=sala;sala=null;offs.forEach(f=>f());offs=[];quieto(s.leave());if(lobby)quieto(lobby.presence({sala:null}))}corrida='';conf=null;emFim=false;Net.ja=false;delete G.ref};
$('nPista').innerHTML='<option value="x">Surpresa</option>'+WORLDS.map((w,i)=>`<option value="${i}">${w.name}</option>`).join('');$('nClima').innerHTML='<option value="">Limpo</option><option value="r">Forte (chuva, areia ou nevasca)</option><option value="neblina">Neblina</option><option value="x">Surpresa</option>';$('nBots').onchange=pintaSala;
$('nCriar').onclick=()=>{let c='';while(c.length<4)c+='ABCDEFGHJKMNPQRSTUVWXYZ23456789'[Math.random()*31|0];entrar(c)};
$('nForm').onsubmit=e=>{e.preventDefault();const c=$('nCod').value.trim().toUpperCase();if(/^[A-Z0-9]{4}$/.test(c))entrar(c);else diga('O código tem 4 letras ou números.')};
$('nSalas').onclick=e=>{const b=e.target.closest('button');if(b&&!b.disabled)entrar(b.dataset.c)};
$('nVoltar').onclick=()=>{if(sala){if(online())home();else Net.sair();show('pNet');Net.abrir()}else hide('pNet')};
}
