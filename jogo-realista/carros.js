// Carros e pilotos realistas: pintura, lataria, rodas, aerofólio e quem dirige.
const B=(x,y,z)=>new T.BoxGeometry(x,y,z),CY=(a,b,h,n=16)=>new T.CylinderGeometry(a,b,h,n);
const mesh=(g,m,x=0,y=0,z=0,p)=>{const o=new T.Mesh(g,m);o.position.set(x,y,z);o.castShadow=o.receiveShadow=true;p&&p.add(o);return o};
const cm={black:mat('#121212',{roughness:.7}),chrome:mat('#d2d2d0',{metalness:1,roughness:.16}),steel:mat('#7d7e82',{metalness:.9,roughness:.42}),carb:new T.MeshPhysicalMaterial({color:'#131417',roughness:.4,metalness:.3,clearcoat:1,clearcoatRoughness:.08}),ouro:new T.MeshPhysicalMaterial({color:'#ffc24a',metalness:1,roughness:.14,clearcoat:.6,envMapIntensity:1.5}),lamp:mat('#ff2a14',{emissive:'#ff1a08',emissiveIntensity:3,roughness:.3})};
const CARROID=CARS.map(c=>c.type),ESC={buggy:.9,jipe:.92,cupe:.86,stock:1,proto:.97,formula:1.06},CHEFE=[{f:'chefe0',k:1.2},{f:'chefe1',k:1.28},{f:'jipe',k:1.24,monstro:1},{f:'chefe3',k:1.02},{f:'chefe4',k:.98},{f:'chefe5',k:1.12}];
const chefeArq=w=>CHEFE[w].f;

/* ---------- desenhos da pintura: branco = segunda cor ---------- */
const desT=[];function desenho(d){return desT[d]=desT[d]||tex(1024,1024,(q,W,H)=>{q.fillStyle='#000';q.fillRect(0,0,W,H);q.fillStyle='#fff';q.scale(2,2);const w=512,h=512,g=q;
  if(d===1){g.fillRect(212,0,34,h);g.fillRect(266,0,34,h)}
  if(d===2)for(const m of[1,-1]){g.save();g.translate(256,0);g.scale(m,1);g.beginPath();[[110,40],[150,40],[128,190],[160,170],[118,400],[126,250],[96,270]].forEach(p=>g.lineTo(...p));g.fill();g.restore()}
  if(d===3)for(let k=0;k<2;k++){g.globalAlpha=k?1:.5;const s=k?.72:1;g.beginPath();g.moveTo(0,0);for(let x=0;x<=w;x+=32){g.quadraticCurveTo(x+4,150*s,x+16,(230+((x*7)%90))*s);g.quadraticCurveTo(x+22,120*s,x+32,90*s)}g.lineTo(w,0);g.fill()}
  if(d===4)for(let y=0;y<16;y++)for(let x=0;x<6;x++)if((x+y)%2)g.fillRect(160+x*32,y*32,32,32);
  if(d===5){const r=rng(9);for(let i=0;i<80;i++){g.fillStyle=i%3?'#fff':'#000';g.globalAlpha=i%3===1?.5:1;g.beginPath();g.ellipse(r()*w,r()*h,20+r()*42,12+r()*20,r()*3,0,7);g.fill()}}
  if(d===6){const r=rng(5);for(let i=0;i<9;i++)for(let j=0;j<7;j++){const X=70+j*62+(i%2)*31,Y=30+i*58,R0=12+r()*9;g.beginPath();for(let k=0;k<10;k++){const a=k*Math.PI/5-Math.PI/2,z=k%2?R0*.45:R0;g.lineTo(X+Math.cos(a)*z,Y+Math.sin(a)*z)}g.fill()}}
  if(d===7)for(let i=0;i<3;i++){g.globalAlpha=[1,.7,.45][i];g.beginPath();for(let x=0;x<=w;x+=8)g.lineTo(x,300-i*70+Math.sin(x/w*Math.PI*6+i)*26);for(let x=w;x>=0;x-=8)g.lineTo(x,340-i*70+Math.sin(x/w*Math.PI*6+i)*26);g.fill()}
  if(d===8)for(const m of[1,-1]){g.save();g.translate(256,0);g.scale(m,1);for(let y=-20;y<h;y+=46){g.beginPath();g.moveTo(0,y+24);g.quadraticCurveTo(90,y-6,250,y+52);g.quadraticCurveTo(100,y+22,0,y+42);g.fill()}g.restore()}
  if(d===9){g.fillRect(196,0,16,h);g.fillRect(228,0,56,h);g.fillRect(300,0,16,h);g.fillRect(0,236,w,26);g.fillRect(0,272,w,10)}
  if(d===10){const p=g.createLinearGradient(0,h,0,60);p.addColorStop(0,'#fff');p.addColorStop(1,'#000');g.fillStyle=p;g.fillRect(0,0,w,h)}},1)}

/* ---------- leitura e preparo dos modelos ---------- */
// separa corpo e rodas, com cada roda girando no próprio centro
const moldes={};
const molde=f=>moldes[f]?Promise.resolve(moldes[f]):gltf('m/'+f).then(g=>{if(moldes[f])return moldes[f];const sc=g.scene;sc.updateMatrixWorld(true);const corpo=[],rodas={},vistos=new Set();
  sc.traverse(m=>{if(!m.isMesh)return;let p=m,id='';while(p&&!id){const q=/^(roda\d|corpo)/.exec(p.name);if(q)id=q[1];p=p.parent}const k=m.material,geo=solta(m.geometry).applyMatrix4(m.matrixWorld);
    if(!vistos.has(k)){vistos.add(k);const n=k.name;k.envMapIntensity=1.2;
      if(/vidro|^Glass$/.test(n)){k.transparent=true;k.opacity=.62;k.color.set('#07090b');k.roughness=.03;k.metalness=0;k.envMapIntensity=1.7;k.depthWrite=false;k.userData.vidro=1;if(f.startsWith('jipe'))k.opacity=.95;if(f.startsWith('stock'))k.opacity=.8}
      if(/pneu|Tireside|Tiretread|car_tire/.test(n)){k.map=k.normalMap=k.roughnessMap=k.metalnessMap=null;k.color.set('#151517');k.metalness=0;k.roughness=.86}
      if(/lanterna|Signallight/.test(n)){k.emissive=C('#ff1a0a');k.emissiveIntensity=1.4}if(/farol/.test(n)){k.emissive=C('#fff0d8');k.emissiveIntensity=1}
      if(/cromado|Mirror/.test(n)){k.metalness=1;k.roughness=.16;k.color.set('#c9cac9')}if(/^aro2?$|Rim[12]/.test(n)){k.metalness=.95;k.roughness=.28}
      if(/Emisive/.test(n)){k.emissiveIntensity=3}k.needsUpdate=true}
    (id==='corpo'||!id?corpo:(rodas[id]=rodas[id]||[])).push({g:geo,m:k})});
  const R2=Object.keys(rodas).sort().map(id=>{const b=new T.Box3();for(const q of rodas[id]){q.g.computeBoundingBox();b.union(q.g.boundingBox)}const o=b.getCenter(new T.Vector3());for(const q of rodas[id]){q.g.translate(-o.x,-o.y,-o.z);q.g.computeBoundingSphere();q.g.computeBoundingBox()}return{o,r:(b.max.y-b.min.y)/2,ps:rodas[id]}});
  const bb=new T.Box3();for(const q of corpo){q.g.computeBoundingBox();q.g.computeBoundingSphere();bb.union(q.g.boundingBox)}const base=Math.min(0,...R2.map(w=>w.o.y-w.r));
  // altura da traseira, para apoiar o aerofólio
  const alt=(z0,z1,xm)=>{let y=-9;for(const q of corpo){const P=q.g.attributes.position;for(let i=0;i<P.count;i++){const z=P.getZ(i);if(z>z0&&z<z1&&Math.abs(P.getX(i))<xm)y=Math.max(y,P.getY(i))}}return y};
  return moldes[f]={corpo,rodas:R2,bb,base,alt}});

/* ---------- pintura ---------- */
// a segunda cor e a trama de carbono são calculadas pela posição na carroceria
function pintura(orig,cfg,bb){const P=PAINTS[cfg.paint]||PAINTS[0],L0=cfg.lat|0,m=new T.MeshPhysicalMaterial({color:P[1],map:orig.map,normalMap:orig.normalMap,metalness:.25,roughness:.34,clearcoat:1,clearcoatRoughness:.04,envMapIntensity:1.25,side:orig.side});
  if(L0===1){m.metalness=.82;m.roughness=.34;m.envMapIntensity=1.6}if(L0===2){m.metalness=.05;m.roughness=.78;m.clearcoat=0;m.envMapIntensity=.9}if(L0===3){m.metalness=.45;m.roughness=.28;m.iridescence=1;m.iridescenceIOR=1.9;m.iridescenceThicknessRange=[260,620]}if(L0===4){m.metalness=.35;m.roughness=.42}if(L0===5){m.metalness=1;m.roughness=.07;m.clearcoat=.4;m.color.lerp(C('#fff'),.35);m.envMapIntensity=1.5}
  if(m.map)m.color.multiplyScalar(1.9);
  const u={mk:{value:desenho(cfg.decal|0)},c2:{value:C(P[2])},bc:{value:new T.Vector4((bb.min.x+bb.max.x)/2,bb.max.y,(bb.min.z+bb.max.z)/2,0)},bt:{value:new T.Vector2(bb.max.x-bb.min.x,bb.max.z-bb.min.z)},cf:{value:L0===4?1:0}};
  m.onBeforeCompile=s=>{Object.assign(s.uniforms,u);s.vertexShader='varying vec3 vOb;\n'+s.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\nvOb=position;');
    s.fragmentShader='varying vec3 vOb;uniform sampler2D mk;uniform vec3 c2;uniform vec4 bc;uniform vec2 bt;uniform float cf;\n'+s.fragmentShader.replace('#include <color_fragment>',`#include <color_fragment>
    {float x=vOb.x-bc.x;vec2 q=vec2(.5+(x+sign(x)*max(0.,bc.y*.8-vOb.y)*.5)/(bt.x*1.5),.5-(vOb.z-bc.z)/bt.y);float k=texture2D(mk,q).r;
    if(cf>.5){vec2 t=vec2(vOb.x+vOb.y*.7,vOb.z+vOb.y*.7)*26.;vec2 f=fract(t),i=floor(t);float e=mod(i.x+i.y,2.);float w=e<.5?abs(f.x-.5):abs(f.y-.5);vec3 cb=mix(vec3(.05,.052,.058),vec3(.008),w*2.);diffuseColor.rgb=mix(cb,diffuseColor.rgb*.9,.0);k*=.9;}
    diffuseColor.rgb=mix(diffuseColor.rgb,c2${'*mix(1.,.9,cf)'},k);}`)};m.customProgramCacheKey=()=>'pintura';return m}
// carbono: a primeira cor aparece nos frisos
const ARO=[null,['#d5d8dc',.95,.22],['#e9e9e6',.1,.35],['#101114',.5,.4],['#d39a2c',1,.22]];

/* ---------- peças novas ---------- */
function asa(w,c,e=.03){const s=new T.Shape(),n=14;for(let i=0;i<=n;i++){const t=i/n;s[i?'lineTo':'moveTo']((t-.5)*c,e*2.2*Math.sqrt(t)*(1-t)*1.6+t*t*c*.12)}for(let i=n;i>=0;i--){const t=i/n;s.lineTo((t-.5)*c,-e*.9*Math.sqrt(t)*(1-t)+t*t*c*.12)}const g=new T.ExtrudeGeometry(s,{depth:w,bevelEnabled:false});g.rotateY(-Math.PI/2);g.translate(w/2,0,0);return g}
function aerofolio(n,type,M,mp,g){if(!n)return;const fo=type==='formula',len=M.bb.max.z-M.bb.min.z,wid=M.bb.max.x-M.bb.min.x,zt=M.bb.max.z;
  if(fo){const z=zt-len*.3,y=M.alt(z-.2,z+.2,.3);for(let i=0;i<n;i++){mesh(asa(.62-.1*i,.17),i%2?mp:cm.carb,0,y+.14+i*.11,z,g);for(const x of[-1,1])mesh(B(.012,.1,.19),mp,x*(.31-.05*i),y+.15+i*.11,z,g)}mesh(B(.03,.2+n*.1,.1),cm.carb,0,y+.06+n*.05,z,g);return}
  const z=zt-(type==='buggy'?.55:type==='jipe'?.5:.42),y0=M.alt(z-.25,z+.3,wid*.34),w=wid*(n===1?.66:type==='buggy'||type==='jipe'?.7:.82),h=type==='buggy'?.55:type==='jipe'?.4:n===1?.12:.22,y=y0+h;
  mesh(asa(w,.3),n===1?mp:cm.carb,0,y,z,g);if(n>1)for(const x of[-1,1])mesh(B(.018,n===3?.34:.2,.38),mp,x*w/2,y+(n===3?-.06:.03),z,g);
  if(n>1)mesh(asa(w*.98,.14,.02),mp,0,y+.1,z+.15,g);if(n===3)mesh(asa(w*.96,.24),cm.carb,0,y-.16,z,g);
  for(const x of[-1,1]){const q=mesh(B(.022,y-y0+.1,.14),cm.carb,x*w*.3,(y+y0)/2-.05,z-.02,g);q.rotation.x=-.08}}

/* ---------- pilotos ---------- */
const PILID=['p_leo','p_bia','p_davi','p_nina'],movArq=i=>PILOTOS[i].m?'m/mov_m':'m/mov_f';
const carregaPiloto=i=>Promise.all([gltf('m/'+PILID[i]),gltf(movArq(i))]);
// gira a cor do macacão, para dois pilotos iguais não usarem a mesma roupa
const matiz=(m,a)=>{if(!a)return m;m=m.clone();const c=Math.cos(a),s=Math.sin(a),k=(1-c)/3,q=s*.57735,M=[c+k,k-q,k+q,k+q,c+k,k-q,k-q,k+q,c+k].map(v=>v.toFixed(4));m.onBeforeCompile=z=>{z.fragmentShader=z.fragmentShader.replace('#include <color_fragment>',`#include <color_fragment>\ndiffuseColor.rgb=max(vec3(0.),mat3(${M.join()})*diffuseColor.rgb);`)};m.customProgramCacheKey=()=>'matiz'+M;return m};
async function fazPiloto(i,giro=0){const[g,mv]=await carregaPiloto(i),root=T.cloneSkinned(g.scene),o=new T.Group();root.traverse(m=>{if(m.isMesh){m.castShadow=m.receiveShadow=true;m.frustumCulled=false;if(/macacao/.test(m.material.name))m.material=matiz(m.material,giro);m.material.envMapIntensity=1}});
  const mix=new T.AnimationMixer(root),ac={};for(const a of mv.animations)ac[a.name]=mix.clipAction(a);o.add(root);let at=null;
  return{root:o,corpo:root,mix,toca(n,f=.3,t0=0){const a=ac[n];if(!a||a===at)return;a.reset();a.time=t0;a.play();if(at)a.crossFadeFrom(at,f,false);at=a},osso(n){let r=null;root.traverse(x=>{if(!r&&x.isBone&&x.name.replace(/[_ ]/g,'')===n)r=x});return r}}}
// capacete pintado com as cores do piloto
const capC={};function capacete(i){if(capC[i])return capC[i].clone();const q=PILOTOS[i],g=new T.Group(),t=tex(512,256,(c,w,h)=>{c.fillStyle=q.suit;c.fillRect(0,0,w,h);c.fillStyle=q.cor;c.beginPath();for(let x=0;x<=w;x+=8)c.lineTo(x,92+Math.sin(x/w*TAU*2)*20);for(let x=w;x>=0;x-=8)c.lineTo(x,120+Math.sin(x/w*TAU*2)*20);c.fill();c.fillRect(0,0,w,26);c.fillStyle='#101114';c.fillRect(0,206,w,50)}),m=new T.MeshPhysicalMaterial({map:t,roughness:.3,clearcoat:1,clearcoatRoughness:.05});
  const c=mesh(new T.SphereGeometry(.145,36,26,0,TAU,0,2.35),m,0,0,0,g);c.scale.set(.93,1.02,1.12);const v=mesh(new T.SphereGeometry(.149,30,14,Math.PI*.14,Math.PI*.72,1.2,.55),new T.MeshPhysicalMaterial({color:'#0a0b0e',metalness:.6,roughness:.06,envMapIntensity:1.8,side:T.DoubleSide}),0,0,0,g);v.scale.copy(c.scale);const q2=mesh(new T.TorusGeometry(.105,.022,10,30),cm.black,0,-.1,.005,g);q2.rotation.x=Math.PI/2;return capC[i]=g}
// piloto sentado: a pose é calculada uma vez e vira uma malha parada, sem custo por quadro
const sentC={};async function sentado(i){if(sentC[i])return sentC[i];const p=await fazPiloto(i);p.toca('senta',0);p.mix.update(0);p.root.updateMatrixWorld(true);const cab=p.osso('Bip01Head').getWorldPosition(new T.Vector3()),q=p.osso('Bip01Pelvis').getWorldPosition(new T.Vector3()),ps=[],v=new T.Vector3();
  p.corpo.traverse(m=>{if(!m.isSkinnedMesh||!/macacao/.test(m.material.name))return;m.skeleton.update();const P=m.geometry.attributes.position,f=new Float32Array(P.count*3);for(let k=0;k<P.count;k++){v.fromBufferAttribute(P,k);m.applyBoneTransform(k,v);v.applyMatrix4(m.matrixWorld);f[k*3]=v.x-q.x;f[k*3+1]=v.y-q.y;f[k*3+2]=v.z-q.z}const g=new T.BufferGeometry();g.setAttribute('position',new T.BufferAttribute(f,3));g.setAttribute('uv',m.geometry.attributes.uv);g.setIndex(m.geometry.index);g.computeVertexNormals();ps.push([g,m.material])});
  return sentC[i]={ps,cab:cab.sub(q)}}
const BANCO={buggy:[-.3,.7,.1,.86,-.24],formula:[0,.3,.12,.84,-.02]}; // x, altura do quadril, z, tamanho, corte das pernas

/* ---------- carro pronto ---------- */
const flameM=new T.ShaderMaterial({transparent:true,depthWrite:false,blending:T.AdditiveBlending,side:T.DoubleSide,uniforms:{t:wind},vertexShader:'varying vec2 v;varying vec3 n;varying vec3 e;void main(){v=uv;vec4 p=modelViewMatrix*vec4(position,1.);n=normalize(normalMatrix*normal);e=normalize(-p.xyz);gl_Position=projectionMatrix*p;}',fragmentShader:'uniform float t;varying vec2 v;varying vec3 n;varying vec3 e;void main(){float k=v.y,f=abs(dot(normalize(n),normalize(e)));float a=pow(k,1.6)*f*(.8+.2*sin(t*90.+k*20.));gl_FragColor=vec4(mix(vec3(1.,.32,.05),vec3(.35,.55,1.),smoothstep(.55,1.,k))*3.*a,a);}'});
const flameG=(()=>{const g=new T.CylinderGeometry(.075,.012,.95,14,6,true);g.rotateX(-Math.PI/2);g.translate(0,0,.47);return g})();
const sombraT=tex(128,256,(x)=>{x.clearRect(0,0,128,256);x.filter='blur(13px)';x.fillStyle='#000';x.fillRect(26,30,76,196)}),sombraM=new T.MeshBasicMaterial({map:sombraT,transparent:true,opacity:.8,depthWrite:false,polygonOffset:true,polygonOffsetFactor:-4,polygonOffsetUnits:-4});
const ESCAPE={buggy:[[-.2,.62],[.2,.62]],jipe:[[-.5,.42],[.5,.42]],cupe:[[-.62,.3],[.62,.3]],stock:[[-.55,.28],[.55,.28]],proto:[[-.18,.42],[.18,.42]],formula:[[-.1,.5],[.1,.5]]};
// pneu de neve: garras de borracha, pregos de metal e corrente em volta da banda de rodagem
const borN=mat('#1a1b1d',{roughness:.95}),pregoM=mat('#d9dde2',{metalness:1,roughness:.25}),neveM=mat('#e9eef4',{roughness:.9}),cacheN=new Map();
function pneuNeve(ps){const k=ps[0].g;if(cacheN.has(k))return cacheN.get(k);const b=new T.Box3();let R0=0;for(const q of ps){b.union(q.g.boundingBox);}
  // raio e largura só do pneu: a parte mais afastada do centro
  let x0=9,x1=-9;for(const q of ps){const P=q.g.attributes.position;for(let i=0;i<P.count;i++)R0=Math.max(R0,Math.hypot(P.getY(i),P.getZ(i)))}for(const q of ps){const P=q.g.attributes.position;for(let i=0;i<P.count;i++)if(Math.hypot(P.getY(i),P.getZ(i))>R0*.965){x0=Math.min(x0,P.getX(i));x1=Math.max(x1,P.getX(i))}}
  const w=x1-x0,xm=(x0+x1)/2,N=26,E=new T.Object3D(),g=new T.Group(),bl=new T.InstancedMesh(B(w*.3,R0*.06,R0*.13),borN,N*3),pr=new T.InstancedMesh(new T.CylinderGeometry(R0*.014,R0*.018,R0*.05,6),pregoM,N*2),nv=new T.InstancedMesh(B(w*.16,R0*.035,R0*.1),neveM,N*2),el=new T.InstancedMesh(new T.TorusGeometry(R0*.03,R0*.009,5,8),pregoM,9*11);
  const poe=(m,i,a,x,r,ry=0,rx=0)=>{E.position.set(xm+x,Math.cos(a)*r,Math.sin(a)*r);E.rotation.set(a+rx,ry,0,'XYZ');E.updateMatrix();m.setMatrixAt(i,E.matrix)};
  for(let i=0;i<N;i++){const a=i/N*TAU;poe(bl,i*3,a,-w*.35,R0*1.005,.25);poe(bl,i*3+1,a+.5/N*TAU,0,R0*1.005);poe(bl,i*3+2,a,w*.35,R0*1.005,-.25);poe(pr,i*2,a,-w*.27,R0*1.03);poe(pr,i*2+1,a+.5/N*TAU,w*.2,R0*1.03);poe(nv,i*2,a+.5/N*TAU,-w*.3,R0*.995);poe(nv,i*2+1,a+.5/N*TAU,w*.3,R0*.995)}
  for(let i=0;i<9;i++)for(let j=0;j<11;j++){const a=i/9*TAU,t=j/10-.5;poe(el,i*11+j,a+Math.abs(t)*.12,t*w*1.06,R0*1.045-(Math.abs(t)>.44?R0*.05:0),j%2?.5:-.5,j%2?1.2:0)}
  for(const m of[bl,pr,nv,el]){m.castShadow=m===bl;m.frustumCulled=false;g.add(m)}cacheN.set(k,g);return g}
// cfg.cheio usa o modelo detalhado; os adversários usam o mais leve
const arqDe=cfg=>cfg.boss?chefeArq(cfg.mundo):CARROID[cfg.car]+(cfg.cheio?'':'_l');
function makeCar(cfg){const ch=cfg.boss?CHEFE[cfg.mundo]:null,type=ch?'':CARROID[cfg.car],M=moldes[arqDe(cfg)]||moldes[CARROID[cfg.car]]||moldes[CARROID[cfg.car]+'_l'],root=new T.Group(),eixo=new T.Group(),body=new T.Group(),own=[],tr=new Map(),k=ch?ch.k:ESC[type];root.rotation.order='YXZ';
  const P=PAINTS[cfg.paint]||PAINTS[0],mp=pintura(new T.MeshStandardMaterial(),cfg,M.bb),sec=new T.MeshPhysicalMaterial({color:P[2],roughness:.35,metalness:.2,clearcoat:1});own.push(mp,sec);
  const troca=m=>{if(tr.has(m))return tr.get(m);let n=m;if(!ch||ch.monstro){const jp=type==='jipe'||ch&&ch.monstro;if(m.name===(jp?'cromado':'pintura')){n=pintura(m,cfg,M.bb);own.push(n)}else if(m.name==='friso'||jp&&m.name==='pintura'){n=sec}else if(/^aro2?$|Rim[12]|^Disc$/.test(m.name)&&cfg.rim>0&&m.name!=='Disc'){const a=ARO[cfg.rim];n=m.clone();n.color.set(a[0]);n.metalness=a[1];n.roughness=a[2];own.push(n)}}tr.set(m,n);return n};
  const poe=(ps,g)=>{for(const q of ps){const o=new T.Mesh(q.g,troca(q.m));o.castShadow=!q.m.userData.vidro;o.receiveShadow=true;o.userData.carro=1;if(q.m.userData.vidro)o.renderOrder=3;g.add(o)}};
  poe(M.corpo,body);if(type)aerofolio(cfg.wing|0,type,M,mp,body);
  const ergue=ch&&ch.monstro?.55:0;body.position.y=ergue;eixo.scale.setScalar(k);eixo.position.y=-M.base*k;eixo.add(body);
  const neve=[],wheels=M.rodas.map(w=>{const piv=new T.Group(),g=new T.Group(),z=ch&&ch.monstro?1.75:1;piv.position.copy(w.o);if(z>1){piv.position.x*=1.12;piv.position.y=w.r*z+M.base}poe(w.ps,g);const nv=pneuNeve(w.ps).clone();nv.visible=false;g.add(nv);neve.push(nv);g.scale.setScalar(z);if(cfg.car===0&&!ch&&cfg.rim>0)g.userData.r=1;piv.add(g);eixo.add(piv);return{piv,w:g,front:w.o.z<0,y:piv.position.y,r:w.r*z*k,lock:type==='formula'?.16:type==='buggy'||type==='jipe'?.22:.26}});
  const b0=BANCO[type];let dr=null;if(b0&&sentC[cfg.pil|0]){const s=sentC[cfg.pil|0];dr=new T.Group();dr.position.set(b0[0],b0[1],b0[2]);dr.scale.setScalar(b0[3]);dr.rotation.y=Math.PI;for(const[g,m]of s.ps){let gg=g;if(b0[4]>-5){const P2=g.attributes.position,I=g.index.array,o=[];for(let i=0;i<I.length;i+=3)if([0,1,2].every(j=>P2.getY(I[i+j])>b0[4]))o.push(I[i],I[i+1],I[i+2]);gg=g.clone();gg.setIndex(o)}const q=new T.Mesh(gg,m);q.castShadow=q.receiveShadow=true;dr.add(q)}const h=capacete(cfg.pil|0);h.position.copy(s.cab);h.position.y+=.085;h.position.z+=.03;dr.add(h);body.add(dr)}
  const zt=M.bb.max.z,flames=(ESCAPE[type]||[[-.4,.6],[.4,.6]]).map(([x,y])=>{const f=new T.Mesh(flameG,flameM);f.position.set(x,y,zt-.12);f.visible=false;f.renderOrder=4;body.add(f);return f});
  const wid=(M.bb.max.x-M.bb.min.x)*k,len=(M.bb.max.z-M.bb.min.z)*k,blob=new T.Mesh(new T.PlaneGeometry(wid*1.5,len*1.26),sombraM);blob.rotation.x=-Math.PI/2;blob.position.y=.045;blob.renderOrder=2;root.add(eixo,blob);
  return{root,neve,eixo,body,ergue,dr,wheels,flames,blob,wid,len,alt:(M.bb.max.y-M.base)*k,firme:{formula:.35,proto:.45,cupe:.5,stock:.6}[type]||1,sq:0,
    free(){for(const m of own)m.dispose();blob.geometry.dispose();root.removeFromParent()}}}
function poseCar(m,c,dt,yaw){
  m.root.position.set(mx(c.s,c.u),c.y,mz(c.s,c.u));for(const n of m.neve)n.visible=L.w===4;m.root.rotation.set(c.pitch,yaw,c.roll);m.sq=Math.max(0,m.sq-dt*1.6);
  const s=c.s,t=c.air?0:Math.sin(s*1.9)*.011+Math.sin(s*3.7)*.006,f=m.firme;m.body.position.y=m.ergue+(t-m.sq*.22)*f;m.body.rotation.z=clamp(c.uv*.0075,-.1,.1)*f;m.body.rotation.x=(clamp((c.boost?.03:0)-c.slow*.07,-.06,.05)+t*.4)*f;
  if(m.dr)m.dr.rotation.z=clamp(c.uv*.008,-.12,.12);
  for(const w of m.wheels){w.w.rotation.x-=c.speed*dt/w.r;w.piv.position.y=lerp(w.piv.position.y,c.air?w.y-.13*f:w.y,Math.min(1,dt*12));if(w.front)w.piv.rotation.y=clamp(-c.uv*.017,-w.lock,w.lock)}
  for(const f of m.flames){f.visible=!!c.boost;if(c.boost)f.scale.set(1+Math.random()*.3,1+Math.random()*.3,.8+Math.random()*.6)}m.blob.visible=!c.air&&!c.falling;
  if(c.dead){const e=G.t-c.dead;m.body.rotation.x+=e*3;m.body.rotation.z+=e*4;m.body.position.y+=Math.max(0,8*e-7*e*e);m.root.visible=e<2.2}else if(c.boss&&c.cansado)m.body.rotation.z+=Math.sin(G.t*22)*.03}
// tudo que um carro precisa antes de aparecer
const carregaCarro=cfg=>Promise.all([molde(arqDe(cfg)),...(BANCO[CARROID[cfg.car]]&&!cfg.boss?[sentado(cfg.pil|0)]:[])]);

// dentro do túnel os carros recebem menos reflexo do céu
let meiaV=0;function meiaLuz(t){if(Math.abs(t-meiaV)<.02&&!(t<.01&&meiaV))return;meiaV=t<.01?0:t;const v=new Set();S.traverse(o=>{if(!o.isMesh||!o.userData.carro)return;const m=o.material;if(v.has(m)||m.envMapIntensity===undefined)return;v.add(m);if(m.userData.e0===undefined)m.userData.e0=m.envMapIntensity;m.envMapIntensity=m.userData.e0*(1-.78*meiaV)})}
