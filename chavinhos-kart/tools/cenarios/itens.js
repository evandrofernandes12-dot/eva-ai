// Itens da Fenda do Tempo (modelos). Cada item tem uns 2 m, com a frente virada para +Z.
import {THREE,V,PI,M,N,T,VC,VCL,add,grp,tubo,lig,lerp,ss} from './nucleo.js';
const OU=0xffc23a,ouro=()=>M(OU,.28,1),ferro=()=>M(0x8d97a8,.35,.9),liso=c=>()=>c;
const raio=(p,pts,r,m)=>{for(let i=0;i<pts.length-1;i++){lig(p,V(...pts[i]),V(...pts[i+1]),r*(1-i/pts.length*.6),r*(1-(i+1)/pts.length*.7),m,6);add(p,['s',r*(1-(i+1)/pts.length*.7)],m,...pts[i+1])}};
const giro=(pts,n=40)=>new THREE.LatheGeometry(pts.map(p=>new THREE.Vector2(...p)),n);

export function martelo(raios=true){const g=grp(null),k=grp(g,0,0,0);if(raios)k.rotation.set(.1,-.45,.42);const br=N(0x7fe8ff,1.5);
  add(k,['b',[1.7,.92,.92],.16],ferro(),0,.72,0);for(const s of[-1,1]){add(k,['b',[.2,1.06,1.06],.09],ouro(),s*.62,.72,0);add(k,['b',[.12,.7,.7],.1],M(0xb8c4d6,.25,.9),s*.89,.72,0)}
  // runa em forma de raio
  for(const s of[-1,1])raio(k,[[.14,1.02,s*.475],[-.1,.74,s*.475],[.1,.74,s*.475],[-.14,.42,s*.475]],.055,br);
  add(k,['c',.13,.15,1.5,14],M(0x6b3f22,.8),0,-.42,0);for(let i=0;i<6;i++)add(k,['t',.145,.035,8,18],M(0xb5722f,.7),0,-.98+i*.17,0,PI/2+.18);add(k,['s',.21,18,12],ouro(),0,-1.22,0);add(k,['c',.2,.2,.14,18],ouro(),0,.22,0);
  if(!raios)return g;const f=N(0xaef4ff,1.6);raio(g,[[-1.15,1.35,.2],[-1.0,1.0,.3],[-1.28,.85,.3],[-1.1,.35,.4]],.05,f);raio(g,[[1.1,.75,.3],[1.32,.45,.35],[1.05,.3,.4],[1.25,-.2,.4]],.05,f);raio(g,[[.3,1.62,.2],[.52,1.42,.2],[.32,1.3,.2],[.55,1.0,.4]],.04,f);return g}

export function ovo(){const g=grp(null),c=M(0xf4e7c4,.55),pts=[];const R=y=>Math.sqrt(Math.max(0,1-y*y))*(1-.16*y);
  for(let i=0;i<=16;i++){const y=lerp(-1,.12,i/16);pts.push([Math.max(.001,R(y)*.86),y*1.05])}
  const s=giro(pts,54),q=s.attributes.position;for(let i=0;i<q.count;i++){const h=q.getY(i),a=Math.atan2(q.getZ(i),q.getX(i)),k=ss(-.1,.126,h);q.setY(i,h+k*(Math.abs((a/PI*7+20)%1-.5)*.46-.06))}s.computeVertexNormals();add(g,s,c,0,-.35,0);
  // manchas: pedaços da própria casca, um pouco para fora
  [[-.62,-.42,.2],[.0,-.38,.27],[.62,-.3,.2],[-.3,-.78,.17],[.42,-.72,.19],[1.25,-.5,.24],[-1.3,-.6,.22]].forEach(([a,h,r])=>{const P=[],I=[],pt=(x,y)=>{const Y=Math.max(-.97,h+y),q=R(Y)*.86+.012,w=a+x/Math.max(.3,q);P.push(Math.sin(w)*q,Y*1.05-.35,Math.cos(w)*q)};pt(0,0);for(let j=1;j<=4;j++)for(let i=0;i<28;i++){const w=i/28*PI*2,k=r*j/4;pt(Math.cos(w)*k,Math.sin(w)*k*1.12)}for(let i=0;i<28;i++){const n=(i+1)%28;I.push(0,1+i,1+n);for(let j=0;j<3;j++){const A=1+j*28;I.push(A+i,A+28+i,A+n,A+n,A+28+i,A+28+n)}}const o=new THREE.BufferGeometry();o.setAttribute('position',new THREE.Float32BufferAttribute(P,3));o.setIndex(I);o.computeVertexNormals();add(g,o,M(0x59b35a,.6)).castShadow=false});
  // filhote
  const v=0x6cc24a,ve=M(v,.6),b=M(0xf3ecc0,.6);add(g,tubo([[0,-.5,0],[0,.1,0],[0,.42,.04]],[.62,.55,.42],(u,s,x)=>v,20,20),VC);const h=grp(g,0,.78,.1);add(h,['s',.56,28,20],ve,0,0,0,0,0,0,[1,.92,.95]);add(h,['s',.4,24,16],ve,0,-.14,.42,0,0,0,[1.05,.72,.95]);add(h,['s',.36,22,14],b,0,-.27,.4,0,0,0,[1.05,.55,.98]);
  for(const s of[-1,1]){add(h,['s',.2,20,14],M(0xffffff,.15),s*.27,.17,.42);add(h,['s',.125,16,12],M(0x1a120c,.1),s*.27,.17,.55);add(h,['s',.045],N(0xffffff,1.5),s*.23,.23,.66);add(h,['s',.035],M(0x2c4a1c),s*.11,-.02,.79);add(h,['n',.045,.12,8],M(0xffffff,.3),s*.16,-.32,.72,PI);add(g,['k',.1,.42],ve,s*.5,.12,.45,-1.0,0,s*.3)}
  for(let i=0;i<4;i++)add(h,['n',.13-.015*i,.3,8],M(0xff8a3a,.6),0,.54-.09*i*i*.5,-.02-.2*i,-.35*i);
  // casquinha na cabeça
  const cp=giro([[.001,.36],[.2,.32],[.36,.2],[.44,.02]],30),w=cp.attributes.position;for(let i=0;i<w.count;i++)if(w.getY(i)<.1){const a=Math.atan2(w.getZ(i),w.getX(i));w.setY(i,w.getY(i)+Math.abs((a/PI*5+20)%1-.5)*.24-.1)}cp.computeVertexNormals();const cq=add(h,cp,c,.16,.4,.05,0,0,-.3);return g}

export function escudo(){const g=grp(null),k=grp(g,0,0,0);k.rotation.y=-.38;
  const m=M(0x2b5fc4,.5,.2),w=M(0xf2ead8,.6);for(let i=0;i<8;i++){const a=i*PI/4,sh=new THREE.Shape();sh.moveTo(0,0);sh.absarc(0,0,1.02,a,a+PI/4,false);sh.lineTo(0,0);const q=new THREE.ExtrudeGeometry(sh,{depth:.1,bevelEnabled:false,curveSegments:10});add(k,q,i%2?m:w,0,0,0)}
  add(k,['t',1.03,.12,14,60],ouro(),0,0,.06);add(k,['s',.36,28,18],ouro(),0,0,.12,0,0,0,[1,1,.75]);add(k,['s',.17,20,14],N(0x7ff0ff,1.5),0,0,.34);for(let i=0;i<8;i++){const a=i*PI/4+PI/8;add(k,['s',.075,14,10],ouro(),Math.cos(a)*1.03,Math.sin(a)*1.03,.17);const r=.68,b=N(0x9af6ff,1.5),x=Math.cos(a)*r,y=Math.sin(a)*r,d=grp(k,x,y,.14);d.rotation.z=a-PI/2;add(d,['b',[.045,.3,.03],0],b);add(d,['b',[.045,.17,.03],0],b,.06,i%2?.07:-.04,0,0,0,i%2?-.8:.8)}
  add(g,['s',1.5,40,28],new THREE.MeshPhysicalMaterial({name:'bolha',color:0x6fdcff,transparent:true,opacity:.17,roughness:.05,metalness:0,emissive:0x2aa8ff,emissiveIntensity:.35,depthWrite:false}));add(g,['t',1.5,.022,8,80],N(0x9af2ff,1.4,.8));g.scale.setScalar(.86);return g}

export function miniPortal(tex,raios=true){const g=grp(null),k=grp(g,0,.05,0);if(raios)k.rotation.y=-.42;for(let i=0;i<18;i++){const a=i/18*PI*2,l=Math.cos(a)<0;const d=grp(k,Math.cos(a)*1.02,Math.sin(a)*1.02,0);d.rotation.z=a;add(d,['b',[.3,.33,.34],.05],l?M(0x8a5a30,.75):M(0x2c3350,.35,.7));if(l)add(d,['s',.05],ouro(),0,0,.19);else add(d,['b',[.05,.26,.36],.01],N(i%2?0xff6be0:0x5cf0ff,1.5))}
  add(k,new THREE.CircleGeometry(.92,60),tex,0,0,0);
  if(!raios)return g;const f=N(0xd9f4ff,1.6);raio(k,[[-.85,.5,.12],[-1.2,.72,.2],[-1.1,.95,.2],[-1.42,1.2,.2]],.035,f);raio(k,[[.8,-.5,.12],[1.15,-.6,.2],[1.12,-.85,.2],[1.42,-1.0,.2]],.035,f);
  for(let i=0;i<7;i++){const a=i*.9+.4;add(k,['b',[.1,.1,.1],.02],i%2?M(0x8a5a30,.7):N(0x7fe8ff,1.4),Math.cos(a)*1.42,Math.sin(a)*1.35,.15,i,i*2,0)}return g}

export function relogio(){const g=grp(null),k=grp(g,0,0,0);k.rotation.y=-.3;const v=new THREE.MeshPhysicalMaterial({name:'vidro',color:0xcff4ff,transparent:true,opacity:.24,roughness:.04,depthWrite:false,side:2});
  for(const s of[-1,1]){add(k,['c',.78,.78,.16,32],M(0x7a4524,.55),0,s*1.18,0);add(k,['t',.78,.07,12,44],ouro(),0,s*1.18,0,PI/2);add(k,['c',.6,.6,.1,32],ouro(),0,s*1.06,0)}
  for(let i=0;i<4;i++){const a=i*PI/2+PI/4,x=Math.cos(a)*.66,z=Math.sin(a)*.66;add(k,['c',.06,.06,2.2,12],ouro(),x,0,z);add(k,['s',.1],ouro(),x,0,z)}
  const pf=[];for(let i=0;i<=30;i++){const y=lerp(-1,1,i/30);pf.push([.09+.46*Math.pow(Math.sin(Math.min(1,Math.abs(y))*PI*.62),1.15)*(Math.abs(y)>.8?1:1),y])}add(k,giro(pf,44),v);
  const ar=N(0x6fe6ff,1.35),sb=[[.001,-.98]];for(let i=0;i<=8;i++){const y=lerp(-.97,-.5,i/8);sb.push([(.09+.46*Math.pow(Math.sin(Math.abs(y)*PI*.62),1.15))*.9,y])}sb.push([.001,-.32]);add(k,giro(sb,36),ar);const st=[[.001,.1]];for(let i=0;i<=8;i++){const y=lerp(.1,.55,i/8);st.push([(.09+.46*Math.pow(Math.sin(y*PI*.62),1.15))*.86,y])}st.push([.001,.48]);add(k,giro(st,36),ar);add(k,['c',.022,.022,.75,8],ar,0,-.1,0);
  // anel com ponteiros e engrenagens girando em volta
  const r=grp(g,0,0,0);r.rotation.set(PI/2-.32,.22,0);add(r,['t',1.42,.045,10,90],N(0xffd76a,1.4));for(let i=0;i<12;i++){const a=i/12*PI*2;add(r,['b',[i%3?.06:.1,i%3?.17:.3,.06],.01],N(0xffe9a8,1.5),Math.cos(a)*1.42,Math.sin(a)*1.42,0,0,0,a-PI/2)}return g}

export function foguete(faiscas=true){const g=grp(null),k=grp(g,.05,.18,0);if(faiscas)k.rotation.set(.25,0,-.72);else{k.position.set(0,0,0);k.rotation.x=PI/2}
  add(k,giro([[.001,1.3],[.12,1.17],[.3,.85],[.44,.4],[.48,-.05],[.42,-.55],[.3,-.82],[.001,-.82]],44),M(0xf6f3ee,.3,.1));add(k,giro([[.001,1.32],[.125,1.18],[.315,.85],[.33,.8]],40),M(0xe8322e,.35,.1));add(k,['t',.45,.05,10,40],ouro(),0,.36,0,PI/2);add(k,['t',.425,.05,10,40],ouro(),0,-.52,0,PI/2);
  add(k,['t',.2,.06,12,32],ouro(),0,.05,.44,-.02);add(k,['s',.19,22,14],M(0x39c6ff,.08,.1,.35),0,.05,.42,0,0,0,[1,1,.45]);
  for(let i=0;i<3;i++){const a=i*PI*2/3+PI/2+PI,sh=new THREE.Shape();sh.moveTo(.36,-.1);sh.quadraticCurveTo(.95,-.35,.92,-1.12);sh.quadraticCurveTo(.62,-.78,.3,-.74);const q=new THREE.ExtrudeGeometry(sh,{depth:.09,bevelEnabled:true,bevelSize:.03,bevelThickness:.03,bevelSegments:3,curveSegments:14});q.translate(0,0,-.045);add(k,q,M(0xe8322e,.35,.1),0,0,0,0,a)}
  add(k,['c',.26,.34,.2,26],M(0x4a5060,.4,.8),0,-.9,0);const ch=[[0xff6a1a,.33,1.15],[0xffb52e,.24,.85],[0xfff3b0,.14,.52]];ch.forEach(([c,r,l],i)=>add(k,giro([[.001,0],[r*.9,-.05],[r,-.22],[r*.6,-l*.6],[.001,-l]],30),N(c,1.5,i==0?.85:1),0,-.98,0));
  if(faiscas)for(let i=0;i<9;i++){const a=i*2.4;add(k,['s',.05+.025*(i%3)],N(i%2?0xffd25a:0x7fe8ff,1.5),Math.cos(a)*(.25+.05*i),-1.45-.09*i,Math.sin(a)*.3)}return g}

export function caldeirao(){const g=grp(null),k=grp(g,0,-.15,0),p=M(0x353a4a,.45,.6),gs=M(0x4fc41c,.12,0,.12);
  add(k,giro([[.001,-.78],[.4,-.74],[.78,-.45],[.92,0],[.82,.38],[.7,.52],[.8,.62],[.72,.68],[.62,.6]],48),p);add(k,['t',.76,.085,12,50],p,0,.6,0,PI/2);for(const s of[-1,1]){add(k,['t',.2,.05,10,28],ouro(),s*.95,.22,0,0,0,0)}for(let i=0;i<3;i++){const a=i*PI*2/3+PI/2;add(k,['n',.13,.36,12],p,Math.cos(a)*.52,-.83,Math.sin(a)*.52,PI)}
  add(k,['c',.7,.66,.12,40],gs,0,.6,0);[[0,.72,.1,.26],[-.35,.68,.2,.19],[.36,.7,.05,.21],[.12,.68,.42,.15],[-.15,.7,-.3,.2]].forEach(([x,y,z,r])=>add(k,['s',r,22,16],gs,x,y,z));
  [[-.42,.95],[.1,1.25],[.55,.7]].forEach(([a,l])=>{const x=Math.sin(a),z=Math.cos(a);add(k,tubo([[x*.7,.66,z*.7],[x*.86,.56,z*.86],[x*.93,.2,z*.93],[x*.98,.62-l,z*.98]],[.13,.13,.1,.12],liso(0x7dff3a),18,12),gs);add(k,['s',.135,16,12],gs,x*.98,.6-l,z*.98)});
  [[-.3,1.15,.13],[.32,1.3,.17],[.02,1.55,.1],[.55,1.02,.08]].forEach(([x,y,r])=>add(k,['s',r,20,14],M(0x7be03a,.08,0,.25,.7),x,y,.1));
  const e=M(0xffffff,.15);for(const s of[-1,1]){add(k,['s',.17,20,14],e,s*.24,.93+.03*s,.12);add(k,['s',.085,14,10],M(0x14200c,.1),s*.24,.93+.03*s,.27)}
  add(g,['c',1.15,1.25,.07,44],gs,.0,-1.2,.05,0,0,0,[1,1,.8]);return g}

export function bolaNeve(flocos=true){const g=grp(null),q=new THREE.SphereGeometry(.98,44,30),p=q.attributes.position;for(let i=0;i<p.count;i++){const v=V(p.getX(i),p.getY(i),p.getZ(i)),n=Math.sin(v.x*7+1)*Math.sin(v.y*6)*Math.sin(v.z*8+2)*.05+Math.sin(v.x*17)*Math.sin(v.y*19)*Math.sin(v.z*16)*.018;v.multiplyScalar(1+n);p.setXYZ(i,v.x,v.y,v.z)}q.computeVertexNormals();add(g,q,M(0xf2f9ff,.75,0,.06),0,-.05,0);
  const k=grp(g,0,-.05,0);k.rotation.y=-.2;for(const s of[-1,1]){add(k,['s',.16,20,14],M(0x18202e,.12),s*.3,.24,.88,0,0,0,[1,1.2,.6]);add(k,['s',.05],N(0xffffff,1.5),s*.26,.31,.98);add(k,['b',[.34,.08,.1],.035],M(0x2f6fb0,.5),s*.32,.52,.83,-.45,0,-s*.42)}
  add(k,tubo([[-.3,-.16,.93],[-.12,-.28,.95],[.12,-.28,.95],[.3,-.16,.93]],[.04,.055,.055,.04],liso(0x18202e),16,8),VC);const ge=new THREE.MeshPhysicalMaterial({name:'gelo',color:0x9fe4ff,roughness:.08,metalness:.1,emissive:0x3ab4ff,emissiveIntensity:.35});
  [[.9,.6,.1,-.9],[-.92,.55,.1,.95],[.25,1.0,-.2,-.2],[-.35,.98,-.1,.35],[1.0,-.1,-.1,-1.6],[-1.0,-.15,-.1,1.65]].forEach(([x,y,z,r],i)=>add(g,['n',.17,.62,6],ge,x,y,z,0,0,r));
  if(flocos)for(const [x,y,s] of[[-1.25,.95,.2],[1.3,.85,.16],[1.2,-.8,.17],[-1.28,-.75,.14]]){const f=grp(g,x,y,.3);for(let i=0;i<3;i++)add(f,['b',[.035,s*2,.035],.005],N(0xd8f6ff,1.5),0,0,0,0,0,i*PI/3)}return g}

export function disco(rastro=true){const g=grp(null),k=grp(g,0,0,0);if(rastro)k.rotation.set(-.25,-.45,.2);add(k,['c',.78,.78,.16,48],ouro(),0,0,0,PI/2);add(k,['t',.78,.09,12,54],M(0xff9a2a,.3,.8),0,0,0);
  for(let i=0;i<12;i++){const a=i/12*PI*2,d=grp(k);d.rotation.z=a;if(i%2)add(d,['n',.13,.36,4],M(0x1fb6b0,.3,.5),0,1.0,0,0,0,0,[1,1,.5]);else add(d,['n',.19,.56,4],ouro(),0,1.1,0,0,0,0,[1,1,.5])}
  for(const s of[1,-1]){add(k,['t',.52,.045,10,48],M(0x1fb6b0,.25,.4),0,0,s*.09);add(k,['s',.34,30,20],N(0xffb12a,1.5),0,0,s*.06,0,0,0,[1,1,.55]);add(k,['s',.2,24,16],N(0xfff0b0,1.6),0,0,s*.16,0,0,0,[1,1,.55]);for(let i=0;i<8;i++){const a=i*PI/4+PI/8;add(k,['s',.05],N(0x6ff5ee,1.5),Math.cos(a)*.65,Math.sin(a)*.65,s*.09)}}
  // rastro de quem vai e volta
  if(rastro)for(let j=0;j<3;j++)add(g,['t',1.42+j*.1,.03-.007*j,8,60,PI*(.62-.12*j)],N(j?0xffc75a:0xffe9a8,1.4,.9-.22*j),0,0,-.2,0,0,PI*.88+j*.1);return g}

const nome=(g,n)=>{g.name=n;return g};
/** filhote que corre atrás do rival: pernas separadas para o jogo animar */
export function filhote(){const g=grp(null),o=ovo(),c=o.children.find(x=>x.isGroup),v=()=>0x6cc24a,ve=M(0x6cc24a,.6);c.position.set(0,1.25,.35);g.add(c);
  add(g,tubo([[0,.55,-1.35],[0,.5,-.8],[0,.6,-.2],[0,.85,.2],[0,1.15,.35]],[.04,.24,.5,.5,.34],v,26,18),VC);add(g,['s',.38,18,14],M(0xf3ecc0,.6),0,.62,.22,.3,0,0,[.95,1.15,.8]);
  for(let i=0;i<4;i++)add(g,['n',.11-.015*i,.26,8],M(0xff8a3a,.6),0,1.12-.13*i,-.25-.28*i,-.5);for(const s of[-1,1])add(g,['k',.08,.4],ve,s*.36,.82,.5,-1,0,s*.3);
  [-1,1].forEach((s,i)=>{const l=nome(new THREE.Group(),'perna'+i);l.position.set(s*.32,.5,-.05);add(l,['s',.24,16,12],ve,0,-.02,0,0,0,0,[.8,1.1,1.1]);add(l,['k',.1,.42],ve,0,-.27,.02);add(l,['s',.17,14,10],ve,0,-.43,.12,0,0,0,[.9,.45,1.5]);for(const q of[-.09,0,.09])add(l,['s',.05,8,6],M(0xffffff,.3),q,-.45,.34);g.add(l)});return g}
/** poça no chão, com olhos e bolhas */
export function poca(){const g=grp(null),gs=M(0x4fc41c,.12,0,.12),n=64,P=[0,.16,0],I=[];for(const [k,h] of[[.55,.15],[.85,.11],[1,.0]])for(let i=0;i<n;i++){const a=i/n*PI*2,r=1.9*(1+.13*Math.sin(a*3+.6)+.08*Math.sin(a*5+2)+.05*Math.sin(a*8))*k;P.push(Math.cos(a)*r,h,Math.sin(a)*r)}for(let i=0;i<n;i++){const j=(i+1)%n;I.push(0,1+j,1+i);for(let q=0;q<2;q++){const A=1+q*n;I.push(A+i,A+j,A+n+i,A+j,A+n+j,A+n+i)}}const o=new THREE.BufferGeometry();o.setAttribute('position',new THREE.Float32BufferAttribute(P,3));o.setIndex(I);o.computeVertexNormals();add(g,o,gs);
  add(g,['s',.62,26,18],gs,0,.12,0,0,0,0,[1,.85,1]);for(const s of[-1,1]){add(g,['s',.2,20,14],M(0xffffff,.15),s*.25,.66,.22);add(g,['s',.1,14,10],M(0x14200c,.1),s*.25,.66,.39)}add(g,['b',[.34,.07,.08],.03],M(0x14200c,.3),0,.36,.55);
  [[1.1,.4,.2],[-1.15,-.35,.24],[.3,-1.15,.17],[-.6,1.15,.15],[.95,-.75,.12]].forEach(([x,z,r])=>add(g,['s',r,16,12],gs,x,.13,z));return g}
/** bloco de gelo em volta do kart */
export function gelo(){const g=grp(null),m=new THREE.MeshStandardMaterial({name:'bloco_gelo',color:0xa8e6ff,transparent:true,opacity:.5,roughness:.06,emissive:0x2f9fe0,emissiveIntensity:.25}),s=M(0xf4fbff,.8);add(g,['b',[2.5,1.9,3.3],.18],m,0,1,0);
  for(const [x,z,h,r] of[[-1.2,-1.4,1.3,.3],[1.25,-1.1,1.0,-.35],[1.15,1.35,1.5,-.25],[-1.2,1.2,.9,.4],[0,-1.7,.8,0]])add(g,['n',.32,h,6],m,x,.2+h/2,z,0,0,r);for(const [x,z,q] of[[-.6,-.8,.5],[.5,.3,.7],[-.4,1,.45],[.8,-1,.35]])add(g,['s',q,16,10],s,x,1.95,z,0,0,0,[1,.28,1]);return g}
/** raio que cai do céu */
export function raioCeu(){const g=grp(null);raio(g,[[.6,9,0],[-.5,6.6,.2],[.45,6.1,0],[-.45,3.6,.1],[.4,3.2,0],[0,.1,0]].map(p=>p),.2,N(0x9af0ff,1.6));return g}
/** bolha com três escudinhos girando em volta do kart */
export function escudoOrbita(){const g=grp(null),e=escudo();const b=e.children.filter(o=>o.isMesh)[0];b.geometry=new THREE.SphereGeometry(1.75,40,28);g.add(b);const d=e.children.find(o=>o.isGroup);d.rotation.set(0,0,0);for(let i=0;i<3;i++){const a=i*PI*2/3,h=grp(g,Math.sin(a)*1.72,.1,Math.cos(a)*1.72,a,.42);h.add(i?d.clone():d)}return g}
/** molde de cada peça usada dentro do jogo */
export const JOGO=tex=>({martelo:martelo(false),filhote:filhote(),escudo:escudoOrbita(),portal:miniPortal(tex,false),relogio:relogio(),foguete:foguete(false),poca:poca(),neve:bolaNeve(false),disco:disco(false),gelo:gelo(),raio:raioCeu()});

export const LISTA=[
 ['martelo','Martelo do Trovão','Solta um raio em volta e faz rodar quem estiver perto',martelo,0x3a86ff],
 ['ovo','Ovo de Dino','O filhote sai correndo atrás do rival da frente',ovo,0x57b84a],
 ['escudo','Escudo Rúnico','Protege você do próximo ataque',escudo,0x29a9e0],
 ['portal','Mini-Portal','Você some e aparece mais à frente na pista',miniPortal,0x9b4dff],
 ['relogio','Relógio do Tempo','Deixa todos os rivais lentos por 3 segundos',relogio,0x1fb3c8],
 ['foguete','Foguete Cometa','Um super turbo por alguns segundos',foguete,0xff6a2a],
 ['caldeirao','Gosma da Runa','Deixa uma poça grudenta para quem vem atrás',caldeirao,0x6ecb2e],
 ['neve','Bola de Neve','Rola pela pista, cresce e congela quem acertar',bolaNeve,0x7cc4f0],
 ['disco','Disco Solar','Vai, volta e pode acertar duas vezes',disco,0xffa21f]];
