// Oficina da loja e pódio: cenas de estúdio com luz própria. No pódio só aparecem os pilotos.
const GS=new T.Scene(),PS=new T.Scene(),gcam=new T.PerspectiveCamera(32,1,.1,120);let envEst=null,gA=.6,gV=0;
// luz de estúdio: painéis brancos refletidos na lataria
function estudio(){if(envEst)return envEst;const s=new T.Scene(),lum=(w,h,d,x,y,z,k,c='#ffffff')=>{const m=new T.Mesh(new T.BoxGeometry(w,h,d),new T.MeshBasicMaterial({color:C(c).multiplyScalar(k)}));m.position.set(x,y,z);s.add(m)};
  const q=new T.Mesh(new T.BoxGeometry(20,9,20),new T.MeshBasicMaterial({color:C('#1b1d21'),side:T.BackSide}));q.position.y=3.5;s.add(q);for(const x of[-4.5,-1.5,1.5,4.5])lum(.55,.1,13,x,7.4,0,9);lum(.1,3.4,7,-9.6,3,1,2.4,'#dfe9ff');lum(.1,3,6,9.6,2.6,-2,1.7,'#ffe6c8');lum(6,2.2,.1,0,3,-9.6,1.1);
  const p=new T.PMREMGenerator(R);envEst=p.fromScene(s,.012).texture;p.dispose();return envEst}
const foco=(s,c,i,p,a,t=[0,.6,0],sombra)=>{const l=new T.SpotLight(c,i,40,a,.6,1.7);l.position.set(...p);l.target.position.set(...t);if(sombra){l.castShadow=true;l.shadow.mapSize.set(leve?1024:2048,leve?1024:2048);l.shadow.bias=-.0003;l.shadow.normalBias=.02}s.add(l,l.target);return l};

/* ---------- oficina ---------- */
const chaoO=mat('#9b9da0',{roughness:.42,metalness:.1,envMapIntensity:.7}),paredeO=mat('#8a8d92',{roughness:.9,side:T.DoubleSide,envMapIntensity:.5});
{const f=new T.Mesh(new T.PlaneGeometry(40,40),chaoO);scaleUV(f.geometry,11,11);f.rotation.x=-Math.PI/2;f.receiveShadow=true;GS.add(f);
 const w=new T.Mesh(new T.PlaneGeometry(40,7),paredeO);scaleUV(w.geometry,9,1.6);w.position.set(0,3.5,-7.5);w.receiveShadow=true;GS.add(w);
 const w2=w.clone();w2.rotation.y=Math.PI/2;w2.position.set(-9,3.5,2);GS.add(w2);const w3=w.clone();w3.rotation.y=-Math.PI/2;w3.position.set(9,3.5,2);GS.add(w3);
 const aco=mat('#33363b',{metalness:.7,roughness:.45}),luzM=mat('#fff',{emissive:'#f4f8ff',emissiveIntensity:5});
 for(const x of[-4.5,-1.5,1.5,4.5]){mesh(B(.34,.1,11),aco,x,5.6,-1,GS);mesh(B(.2,.04,10.8),luzM,x,5.53,-1,GS).castShadow=false}
 // faixas pintadas no chão, estante, tambores e pneus empilhados
 const fx2=mat('#d8a018',{roughness:.6});for(const x of[-2.1,2.1]){const q=mesh(new T.PlaneGeometry(.09,7.4),fx2,x,.006,0,GS);q.rotation.x=-Math.PI/2}for(const z of[-3.7,3.7]){const q=mesh(new T.PlaneGeometry(4.29,.09),fx2,0,.006,z,GS);q.rotation.x=-Math.PI/2}
 const arm=mat('#9c1d16',{metalness:.45,roughness:.38});for(const x of[-6.3,-4.9,4.9,6.3]){mesh(B(1.3,1.9,.6),arm,x,.95,-7,GS);for(let i=0;i<5;i++)mesh(B(1.16,.03,.05),cm.chrome,x,.3+i*.35,-6.68,GS)}
 mesh(B(3.6,.09,.8),aco,0,.95,-6.9,GS);for(const x of[-1.7,1.7])mesh(B(.09,.95,.7),aco,x,.47,-6.9,GS);
 const marca=tex(1024,256,(g,w,h)=>{g.clearRect(0,0,w,h);g.fillStyle='#f4f4f1';g.font='italic 800 132px "Barlow Condensed",sans-serif';g.textAlign='center';g.textBaseline='middle';g.fillText('ADVENTURE RACE',w/2,88);g.fillStyle='#ffb21a';g.font='italic 800 104px "Barlow Condensed",sans-serif';g.fillText('TURBO REAL',w/2,196)});
 const l=new T.Mesh(new T.PlaneGeometry(5.6,1.4),new T.MeshBasicMaterial({map:marca,transparent:true}));l.position.set(0,3.1,-7.47);GS.add(l);
 foco(GS,'#fff6ea',210,[3.5,7,4.5],.55,[0,.3,0],1);foco(GS,'#cfe0ff',120,[-6,4.5,-3],.6);GS.add(new T.HemisphereLight('#e8eeff','#6a6258',1.5));foco(GS,'#ffe9cf',160,[0,5.2,-1.5],1.05,[0,2.2,-7.5]);GS.background=C('#0d0e10')}
let oficinaPronta=false;
async function preparaOficina(){if(oficinaPronta)return;await gerais();const[a,b,c,d]=await Promise.all([foto('ch5_d.jpg',1),foto('ch5_n.jpg',0),foto('conc_d.jpg',1),foto('conc_n.jpg',0)]);if(oficinaPronta)return;oficinaPronta=true;chaoO.map=a;chaoO.normalMap=b;paredeO.map=c;paredeO.normalMap=d;chaoO.color.set('#fff');paredeO.color.setRGB(1.15,1.3,1.5);chaoO.needsUpdate=paredeO.needsUpdate=true;
  poe('barril',1,GS,-7.6,0,-4.6,1);poe('tambor',1,GS,-7.1,0,-3.6,2);for(let i=0;i<4;i++){const g=new T.Group();g.position.set(7.4,.13+i*.22,-4.2);g.rotation.y=i;poe('pneu',.72,g).rotation.x=Math.PI/2;GS.add(g)}}
let pilo=null,piloN=0,piloI=-1;
async function trocaPiloto(){const i=montado().pil,n=++piloN;if(piloI===i)return;const p=await fazPiloto(i);if(n!==piloN)return;if(pilo)pilo.root.removeFromParent();pilo=p;piloI=i;GS.add(p.root);p.toca('aceno',0);p.fim=G.t}
let clk=0;
function garIn(on){if(on){for(const n of me.neve)n.visible=false;meiaLuz(0);GS.environment=estudio();R.toneMappingExposure=1;GS.add(me.root);R.shadowMap.needsUpdate=true}else{S.add(me.root);me.root.rotation.set(0,0,0);R.toneMappingExposure=baseL.exp;cam.clearViewOffset()}}
// posiciona a câmera deixando espaço para o painel: à direita no computador, embaixo no celular
function enquadra(x,y,z,tx,ty,fov,dx=.2,dy=.2){const a=innerWidth/innerHeight,up=a<1;gcam.aspect=a;gcam.fov=fov;gcam.position.set(x,y,z);gcam.setViewOffset(innerWidth,innerHeight,up?0:innerWidth*dx,up?innerHeight*dy:0,innerWidth,innerHeight);gcam.lookAt(tx,ty,0);gcam.updateProjectionMatrix()}
function drawGarage(dt){clk+=dt;wind.value+=dt;const vp=tab==='pil',up=innerWidth<innerHeight;gA+=(gV+(calm||vp?0:.22))*dt;gV*=1-Math.min(1,dt*3);
  if(pilo){pilo.root.visible=vp;if(vp){pilo.mix.update(dt);pilo.root.position.set(0,0,1.5);pilo.root.rotation.y=vp?gA-.6:0;if(G.t-pilo.fim<-9)pilo.toca('parado')}}
  const r=me.root;r.visible=true;r.position.set(vp?-.4:0,0,vp?-2.4:0);r.rotation.set(0,vp?2.3:gA+Math.PI,0);me.blob.visible=true;me.body.position.y=me.ergue;me.body.rotation.set(0,0,0);if(me.dr)me.dr.rotation.z=0;for(const f of me.flames)f.visible=false;for(const w of me.wheels){w.piv.position.y=w.y;w.piv.rotation.y=w.front?w.lock:0}
  vp?enquadra(0,1.35,up?7.6:6.3,0,up?1.12:1,up?40:26):enquadra(0,1.55,up?10.2*Math.max(1,(me.len||4)/4):8.2,0,up?.5:.62,up?38:33);post.b=0;const g0=post.glow;post.glow=.25;post.draw(GS,gcam,clk,false);post.glow=g0}

/* ---------- pódio ---------- */
const ouroM=new T.MeshPhysicalMaterial({color:'#ffc650',metalness:1,roughness:.18,clearcoat:.5}),prataM=ouroM.clone(),bronzeM=ouroM.clone();prataM.color.set('#dfe3e8');bronzeM.color.set('#c97b45');
const tacaG=(()=>{const g=new T.LatheGeometry([[0,0],[.14,0],[.14,.03],[.1,.05],[.035,.09],[.025,.17],[.05,.2],[.03,.22],[.09,.27],[.15,.36],[.175,.48],[.18,.5],[.165,.5],[.14,.37],[.06,.29],[0,.28]].map(p=>new T.Vector2(...p)),48);return g})();
const taca=(m,k)=>{const g=new T.Group();mesh(tacaG,m,0,.1,0,g);mesh(CY(.13,.15,.1,32),cm.black,0,.05,0,g);for(const x of[-1,1]){const a=mesh(new T.TorusGeometry(.09,.014,10,28,Math.PI*1.15),m,x*.17,.47,0,g);a.rotation.z=x>0?-Math.PI*.62:Math.PI*.47}g.scale.setScalar(k);return g};
const DEG=[[0,1.02],[-1.62,.68],[1.62,.42]],confN=leve?170:320,conf=new T.InstancedMesh(new T.PlaneGeometry(.055,.09),new T.MeshStandardMaterial({side:T.DoubleSide,roughness:.5,metalness:.35}),confN),confP=[],feixes=[];
{const r=rng(8),preto=new T.MeshPhysicalMaterial({color:'#15171a',roughness:.28,clearcoat:1,clearcoatRoughness:.1}),led=c=>mat('#fff',{emissive:c,emissiveIntensity:5.5}),L1=led('#ffb21a'),L2=led('#ff5a1a');
 const palco=mesh(CY(5.2,5.3,.28,80),preto,0,-.14,0,PS),anel=mesh(new T.TorusGeometry(5.22,.022,8,120),L1,0,-.03,0,PS);anel.rotation.x=Math.PI/2;
 const ch=new T.Mesh(new T.CircleGeometry(40,48),mat('#0c0d10',{roughness:.5}));ch.rotation.x=-Math.PI/2;ch.position.y=-.28;ch.receiveShadow=true;PS.add(ch);
 const xadrez=new T.Mesh(new T.PlaneGeometry(6.4,1.1),new T.MeshStandardMaterial({map:(()=>{const t=check.clone();t.repeat.set(5.8,1);t.needsUpdate=true;return t})(),roughness:.35}));xadrez.rotation.x=-Math.PI/2;xadrez.position.set(0,.004,1.75);xadrez.receiveShadow=true;PS.add(xadrez);
 const num=(n,c)=>tex(256,256,(g,w,h)=>{g.fillStyle='#15171a';g.fillRect(0,0,w,h);g.fillStyle=c;g.font='italic 800 230px "Barlow Condensed",sans-serif';g.textAlign='center';g.textBaseline='middle';g.fillText(n,w/2-6,h/2+14)});
 DEG.forEach(([x,h],i)=>{mesh(B(1.58,h,1.35),preto,x,h/2,0,PS);mesh(B(1.58,.035,.03),i?L2:L1,x,h-.02,.68,PS);const p=Math.min(.62,h*.8),q=new T.Mesh(new T.PlaneGeometry(p,p),new T.MeshStandardMaterial({map:num(i+1,['#ffc43a','#dfe3e8','#d08a55'][i]),roughness:.4}));q.position.set(x,h*.47,.681);PS.add(q);
   const t=taca([ouroM,prataM,bronzeM][i],i?.8:1.15);t.position.set(x+.52,h,.38);PS.add(t)});
 // telão com o nome do jogo e treliças
 const tela=tex(2048,1024,(g,w,h)=>{const q=g.createLinearGradient(0,0,w,h);q.addColorStop(0,'#2a0d06');q.addColorStop(.5,'#c43a10');q.addColorStop(1,'#2a0d06');g.fillStyle=q;g.fillRect(0,0,w,h);g.globalAlpha=.16;g.fillStyle='#fff';for(let i=-4;i<16;i++){g.beginPath();g.moveTo(i*190,h);g.lineTo(i*190+70,h);g.lineTo(i*190+570,0);g.lineTo(i*190+500,0);g.fill()}g.globalAlpha=1;for(let y=0;y<3;y++)for(let x=0;x<48;x++)if((x+y)%2){g.fillStyle='rgba(255,255,255,.85)';g.fillRect(x*42.7,h-128+y*42.7,42.7,42.7)}
   g.fillStyle='#fff';g.textAlign='center';g.textBaseline='middle';g.font='italic 800 250px "Barlow Condensed",sans-serif';g.fillText('ADVENTURE RACE',w/2,300);g.fillStyle='#ffc43a';g.font='italic 800 300px "Barlow Condensed",sans-serif';g.fillText('TURBO REAL',w/2,580)});
 const tl=new T.Mesh(new T.PlaneGeometry(8.4,4.2),new T.MeshBasicMaterial({map:tela,color:new T.Color(.5,.5,.5)}));tl.position.set(0,3.25,-3.1);PS.add(tl);mesh(B(8.7,4.5,.16),preto,0,3.25,-3.2,PS);
 for(const x of[-4.75,4.75]){const p=new T.Group();trelG(6.6,p);p.position.set(x,3.05,-2.9);PS.add(p)}const t=new T.Group();trelG(10,t);t.rotation.z=Math.PI/2;t.position.set(0,6.2,-2.9);PS.add(t);
 // feixes de luz e pontos desfocados da arquibancada
 const fm=new T.ShaderMaterial({transparent:true,depthWrite:false,blending:T.AdditiveBlending,side:T.DoubleSide,vertexShader:'varying vec2 v;varying vec3 n,e;void main(){v=uv;vec4 p=modelViewMatrix*vec4(position,1.);n=normalize(normalMatrix*normal);e=normalize(-p.xyz);gl_Position=projectionMatrix*p;}',fragmentShader:'varying vec2 v;varying vec3 n,e;void main(){float a=pow(abs(dot(normalize(n),normalize(e))),2.)*pow(v.y,1.6)*.16;gl_FragColor=vec4(vec3(1.,.82,.58)*a,a);}'}),fg=new T.CylinderGeometry(.06,1.1,7,28,1,true);fg.translate(0,-3.5,0);
 for(const x of[-4.2,-1.5,1.5,4.2]){const f=new T.Mesh(fg,fm);f.position.set(x,6.1,-2.7);f.rotation.set(-.55,0,x*-.06);f.userData.x=x;feixes.push(f);PS.add(f);mesh(CY(.13,.17,.3,20),cm.black,x,6.1,-2.7,PS).rotation.x=-.55}
 const n=260,p=new Float32Array(n*3),c=new Float32Array(n*3),k=new T.Color();for(let i=0;i<n;i++){const a=Math.PI*(1.02+r()*.96),d=17+r()*9;p[i*3]=Math.cos(a)*d;p[i*3+1]=.3+r()*6.5;p[i*3+2]=Math.sin(a)*d;k.set(['#ffb066','#fff2dd','#7fa2ff','#ff6a3a'][r()*4|0]).multiplyScalar(.12+r()*.5);k.toArray(c,i*3)}const bg=new T.BufferGeometry();bg.setAttribute('position',new T.BufferAttribute(p,3));bg.setAttribute('color',new T.BufferAttribute(c,3));PS.add(new T.Points(bg,new T.PointsMaterial({size:.95,map:glow,vertexColors:true,transparent:true,depthWrite:false,blending:T.AdditiveBlending})));
 foco(PS,'#fff1de',260,[2.6,6.4,6.5],.42,[0,1.2,0],1);foco(PS,'#8fb0ff',170,[-6.5,4.2,-1.5],.6,[0,1.6,0]);foco(PS,'#ff9a5a',170,[6.5,4.2,-1.5],.6,[0,1.6,0]);PS.background=C('#07080b');PS.fog=new T.Fog('#07080b',18,60);
 const cc=['#ffb21a','#ff4d1c','#f4f4f1','#2f8fe0','#2fb36a'];for(let i=0;i<confN;i++){confP.push({x:(r()-.5)*9,y:r()*7,z:(r()-.5)*5+.6,v:.7+r()*.8,a:r()*6,w:2+r()*5,f:r()*6});conf.setColorAt(i,C(cc[i%5]))}conf.frustumCulled=false;PS.add(conf)}
let emFesta=false,festaN=0,atores=[],festaT=0;
// lista = [{me,pil}|{name,pil}] em ordem de chegada; quem joga sempre aparece, mesmo fora dos três primeiros
async function festa(lista){const n=++festaN,l=lista.map(q=>({pil:q.me?save.pil|0:q.pil|0,me:!!q.me}));if(!l.some(q=>q.me))l.push({pil:save.pil|0,me:true,fora:1});
  const vistos={};l.sort((a,b)=>b.me-a.me).forEach(q=>{q.giro=(vistos[q.pil]||0)*2.1;vistos[q.pil]=(vistos[q.pil]||0)+1});const ordem=lista.map(q=>l.find(o=>!o.usado&&o.me===!!q.me&&(o.me||o.pil===(q.pil|0))&&(o.usado=1)));const extra=l.find(q=>q.fora);if(extra)ordem.push(extra);
  let ps;try{ps=await Promise.all(ordem.map(q=>fazPiloto(q.pil,q.giro)))}catch(e){return}
  if(n!==festaN)return;limpaFesta();PS.environment=estudio();
  atores=ps.map((p,i)=>{const fora=ordem[i].fora,[x,h]=fora?[3.05,0]:DEG[i];p.root.position.set(fora?x:x-.1,h,fora?1:.05);p.root.rotation.y=fora?-.35:-x*.1;const k=i===0?(PILOTOS[ordem[i].pil].m?'festa1':'festa2'):['','palmas','aceno'][i]||'palmas';p.toca(k,0,i*.7);p.ciclo=i===0?['festa1','festa2','danca']:fora?['palmas']:['palmas','aceno'];p.prox=5+i*1.3;p.k=0;PS.add(p.root);return p});
  emFesta=true;festaT=0;R.toneMappingExposure=1;$('pEnd').classList.add('festa');$('hud').hidden=true}
function limpaFesta(){for(const p of atores){p.mix.stopAllAction();p.root.removeFromParent()}atores=[]}
function fimFesta(){festaN++;if(!emFesta)return;emFesta=false;limpaFesta();R.toneMappingExposure=baseL.exp;$('pEnd').classList.remove('festa');snap=true}
const _m=new T.Matrix4(),_e=new T.Euler(),_q=new T.Quaternion(),_p=new T.Vector3(),_s=new T.Vector3(1,1,1);
function drawFesta(dt){festaT+=dt;clk+=dt;const up=innerWidth<innerHeight;for(const p of atores){p.mix.update(dt);if(festaT>p.prox){p.prox+=5.5;p.k=(p.k+1)%p.ciclo.length;p.toca(p.ciclo[p.k],.45)}}
  conf.visible=!calm;if(!calm){confP.forEach((c,i)=>{c.y-=c.v*dt;if(c.y<-.2)c.y=6.6;const t=clk*c.w+c.f;conf.setMatrixAt(i,_m.compose(_p.set(c.x+Math.sin(t*.5)*.2,c.y,c.z+Math.cos(t*.4)*.15),_q.setFromEuler(_e.set(t,c.a,t*.7)),_s))});conf.instanceMatrix.needsUpdate=true;for(const f of feixes)f.rotation.z=-f.userData.x*.06+Math.sin(clk*.7+f.userData.x)*.22}
  const k=calm?1:1-Math.pow(1-clamp(festaT/3.2,0,1),3),a=calm?0:Math.sin(clk*.25)*.22*k+lerp(-.9,0,k),q4=atores.length>3,d=lerp(4.6,(up?15:8.8)+(q4?up?6:1.5:0),k);enquadra(Math.sin(a)*d,lerp(1.1,1.75,k),Math.cos(a)*d,0,lerp(1.9,up?1.35:1.5,k),up?33:34,.19,.235);if(q4)gcam.translateX(.55*k);post.b=0;const g0=post.glow;post.glow=.55;post.draw(PS,gcam,clk,false);post.glow=g0}
