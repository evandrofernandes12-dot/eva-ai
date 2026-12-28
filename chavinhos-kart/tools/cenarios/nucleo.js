// Kit de modelagem dos cenários das pistas secretas (three.js). Saída: .glb + céu + texturas para o Godot.
import * as THREE from 'three';
import {mergeGeometries,mergeVertices} from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import {RoundedBoxGeometry} from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
export {THREE};
export const PI=Math.PI,V=(x=0,y=0,z=0)=>new THREE.Vector3(x,y,z);
export const lerp=(a,b,t)=>a+(b-a)*t,cl=(x,a=0,b=1)=>Math.max(a,Math.min(b,x)),ss=(a,b,x)=>{x=cl((x-a)/(b-a));return x*x*(3-2*x)};
export function rnd(seed){let a=seed;return()=>{a=(a+0x6D2B79F5)|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}
// ---- materiais
const mc={};
export function M(c,rough=.7,metal=0,glow=0,a=1){const k=[c,rough,metal,glow,a].join();return mc[k]??=Object.assign(new THREE.MeshStandardMaterial({color:c,roughness:rough,metalness:metal*.8,emissive:glow?c:0,emissiveIntensity:glow,transparent:a<.99,opacity:a,side:THREE.DoubleSide}),{name:'m'+k})}
/** brilho puro (neon): no Godot vira material sem luz com a cor multiplicada */
export function N(c,k=1.4,a=1){const id='gl_'+new THREE.Color(c).getHexString()+'_'+k+'_'+a;return mc[id]??=Object.assign(new THREE.MeshBasicMaterial({color:new THREE.Color(c).multiplyScalar(Math.min(k,1.6)),transparent:a<.99,opacity:a,side:THREE.DoubleSide,fog:false}),{name:id})}
const TL=new THREE.TextureLoader();export const loads=[];
/** foto do jogo (assets/textures), colada em metros */
export function T(f,c=0xffffff,m=4,rough=.95){const id='tx_'+f+'_'+c+'_'+m;if(mc[id])return mc[id];let d;loads.push(new Promise(r=>d=r));const t=TL.load('tex/textures/'+f,d,undefined,d);t.wrapS=t.wrapT=1000;t.colorSpace='srgb';t.anisotropy=4;const o=new THREE.MeshStandardMaterial({map:t,color:c,roughness:rough,side:THREE.DoubleSide});o.name=id;o.userData.m=m;return mc[id]=o}
/** desenho feito em canvas; vira arquivo em assets/secretas */
export const IMG={};
export function I(nome,w,h,f,o={}){if(mc['im_'+nome])return mc['im_'+nome];const c=document.createElement('canvas');c.width=w;c.height=h;f(c.getContext('2d'),w,h);IMG[nome]=c;const t=new THREE.CanvasTexture(c);t.colorSpace='srgb';t.wrapS=t.wrapT=1000;t.anisotropy=4;const m=o.luz?new THREE.MeshBasicMaterial({map:t,side:2}):new THREE.MeshStandardMaterial({map:t,roughness:o.r??.8,side:2});m.name='im_'+nome;if(o.m)m.userData.m=o.m;return mc['im_'+nome]=m}
export const VC=Object.assign(new THREE.MeshStandardMaterial({vertexColors:true,roughness:.8,side:2}),{name:'vc'});
export const VCL=Object.assign(new THREE.MeshStandardMaterial({vertexColors:true,roughness:.25,side:2}),{name:'vcl'}); // brilhante (doce, plástico)
// ---- formas
const gc={};
export function G(g){const k=JSON.stringify(g);if(gc[k])return gc[k];let o;const[t,...a]=g;
  if(t=='b')o=a[1]>.001?new RoundedBoxGeometry(...a[0],a[2]||1,Math.min(a[1],Math.min(...a[0])*.47)):new THREE.BoxGeometry(...a[0]);
  if(t=='c')o=new THREE.CylinderGeometry(a[0],a[1],a[2],a[3]||14,1);if(t=='o')o=new THREE.CylinderGeometry(a[0],a[1],a[2],a[3]||14,1,true);
  if(t=='s')o=new THREE.SphereGeometry(a[0],a[1]||12,a[2]||8);if(t=='k')o=new THREE.CapsuleGeometry(a[0],Math.max(a[1]-2*a[0],.001),3,8);
  if(t=='n')o=new THREE.ConeGeometry(a[0],a[1],a[2]||10);if(t=='t')o=new THREE.TorusGeometry(a[0],a[1],a[2]||8,a[3]||28,a[4]||PI*2);if(t=='p')o=new THREE.PlaneGeometry(a[0],a[1]);
  return gc[k]=o}
export function add(p,g,m,x=0,y=0,z=0,rx=0,ry=0,rz=0,s=1){const o=new THREE.Mesh(Array.isArray(g)?G(g):g,m);o.position.set(x,y,z);o.rotation.set(rx,ry,rz);typeof s=='number'?o.scale.setScalar(s):o.scale.set(...s);o.castShadow=!m.transparent&&!m.isMeshBasicMaterial;o.receiveShadow=true;p.add(o);return o}
export const grp=(p,x=0,y=0,z=0,ry=0,s=1)=>{const g=new THREE.Group();g.position.set(x,y,z);g.rotation.y=ry;g.scale.setScalar(s);p&&p.add(g);return g};
export function lig(p,a,b,r0,r1,m,seg=8){const d=b.clone().sub(a),o=new THREE.Mesh(new THREE.CylinderGeometry(r1,r0,d.length(),seg),m);o.position.copy(a).add(b).multiplyScalar(.5);o.quaternion.setFromUnitVectors(V(0,1,0),d.normalize());o.castShadow=true;p.add(o);return o}
/** tubo de raio variável com cor por vértice (bichos) */
export function tubo(pts,rad,col,seg=40,rs=16,sq=1){const c=new THREE.CatmullRomCurve3(pts.map(p=>V(...p)));const pos=[],cc=[],idx=[],K=new THREE.Color();for(let i=0;i<=seg;i++){const u=i/seg,p=c.getPoint(u),t=c.getTangent(u);const r=Math.abs(t.x)>.9?V(0,0,1):V(1,0,0),up=r.clone().cross(t).normalize().negate();if(up.y<0)up.negate();const k=u*(rad.length-1),j=Math.min(Math.floor(k),rad.length-2),R=lerp(rad[j],rad[j+1],(q=>q*q*(3-2*q))(k-j));
    for(let a=0;a<=rs;a++){const an=a/rs*PI*2,q=p.clone().addScaledVector(r,Math.cos(an)*R*sq).addScaledVector(up,Math.sin(an)*R);pos.push(q.x,q.y,q.z);K.set(col(u,Math.sin(an),Math.cos(an)));cc.push(K.r,K.g,K.b);if(i<seg&&a<rs){const A=i*(rs+1)+a,B=A+rs+1;idx.push(A,B,A+1,A+1,B,B+1)}}}
  const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(pos,3));g.setAttribute('color',new THREE.Float32BufferAttribute(cc,3));g.setIndex(idx);g.computeVertexNormals();return g}
/** muitas cópias coloridas da mesma forma numa malha só: [x,y,z,escala,ry,rx,rz,cor] */
export function copias(p,g,list,mat=VC){g=Array.isArray(g)?G(g):g;const d=new THREE.Object3D(),c=new THREE.Color();d.rotation.order='YXZ';const out=list.map(l=>{d.position.set(l[0],l[1],l[2]);d.rotation.set(l[5]||0,l[4]||0,l[6]||0);typeof l[3]=='number'?d.scale.setScalar(l[3]):d.scale.set(...l[3]);d.updateMatrix();const q=g.clone();q.deleteAttribute('uv');q.applyMatrix4(d.matrix);c.set(l[7]??0xffffff);const n=q.attributes.position.count,a=new Float32Array(n*3);for(let i=0;i<n;i++)a.set([c.r,c.g,c.b],i*3);q.setAttribute('color',new THREE.BufferAttribute(a,3));return q});if(!out.length)return;const o=new THREE.Mesh(mergeGeometries(out),mat);o.castShadow=o.receiveShadow=true;o.userData.pronto=1;p.add(o);return o}
/** coordenadas de textura em metros, pela face */
function uvMetros(g,m){g=g.index?g.toNonIndexed():g;g.computeVertexNormals&&0;const p=g.attributes.position,n=g.attributes.normal,uv=new Float32Array(p.count*2);for(let i=0;i<p.count;i+=3){let x=0,y=0,z=0;for(let k=0;k<3;k++){x+=n.getX(i+k);y+=n.getY(i+k);z+=n.getZ(i+k)}x=Math.abs(x);y=Math.abs(y);z=Math.abs(z);for(let k=0;k<3;k++){const j=i+k,a=y>=x&&y>=z?[p.getX(j),p.getZ(j)]:x>z?[p.getZ(j),-p.getY(j)]:[p.getX(j),-p.getY(j)];uv[j*2]=a[0]/m;uv[j*2+1]=a[1]/m}}g.setAttribute('uv',new THREE.BufferAttribute(uv,2));return g}
/** junta o que é parado, por material; grupos com nome ficam separados (o jogo anima) */
export function junta(root){root.updateMatrixWorld(true);const inv=root.matrixWorld.clone().invert(),by=new Map,rm=[],subs=[];
  (function w(n){for(const c of[...n.children]){if(c.name){subs.push(c);continue}if(c.isMesh){if(!by.has(c.material))by.set(c.material,[]);let g=c.geometry;const mt=c.material;
    g=(g.index?g.toNonIndexed():g.clone());const vc=mt.vertexColors,mapa=mt.map;for(const a of Object.keys(g.attributes))if(!(a=='position'||a=='normal'||(a=='uv'&&mapa)||(a=='color'&&vc)))g.deleteAttribute(a);if(!g.attributes.normal)g.computeVertexNormals();
    const m=inv.clone().multiply(c.matrixWorld);g.applyMatrix4(m);if(m.determinant()<0){for(const a of Object.values(g.attributes)){const s=a.itemSize,A=a.array;for(let i=0;i<A.length;i+=3*s)for(let k=0;k<s;k++){const t=A[i+k];A[i+k]=A[i+s+k];A[i+s+k]=t}}}
    if(mt.userData.m)g=uvMetros(g,mt.userData.m);by.get(mt).push(g);rm.push(c)}w(c)}})(root);
  rm.forEach(c=>c.removeFromParent());for(const[m,gs]of by){const gg=mergeVertices(mergeGeometries(gs),2e-3),co=gg.attributes.color;if(co){const a=new Uint8Array(co.count*4);for(let i=0;i<co.count;i++){for(let k=0;k<3;k++)a[i*4+k]=Math.round(cl(co.array[i*3+k])*255);a[i*4+3]=255}gg.setAttribute('color',new THREE.BufferAttribute(a,4,true))}if(gg.attributes.position.count<65536)gg.setIndex(new THREE.BufferAttribute(new Uint16Array(gg.index.array),1));const me=new THREE.Mesh(gg,m);me.castShadow=!m.transparent&&!m.isMeshBasicMaterial;me.receiveShadow=true;root.add(me)}subs.forEach(junta);return root}
// ---- pista fechada e plana, com as mesmas contas do TrackPath.gd
export function pista(pts,n=300){const c=new THREE.CatmullRomCurve3(pts.map(p=>V(p[0],0,p[1])),true,'centripetal');c.arcLengthDivisions=3000;const P=[];for(let i=0;i<n;i++)P.push(c.getPointAt(i/n));P.forEach(p=>{p.x=+p.x.toFixed(2);p.z=+p.z.toFixed(2)});return faz(P)}
export function polar(f,n=300){const P=[];for(let i=0;i<n;i++){const t=PI*2*i/n,r=f(t);P.push(V(+(r*Math.cos(t)).toFixed(2),0,+(r*Math.sin(t)).toFixed(2)))}return faz(P)}
function faz(P){const n=P.length,cum=[0],Tg=[];for(let i=0;i<n;i++){const s=P[(i+1)%n].clone().sub(P[i]);cum.push(cum[i]+s.length());Tg.push(s.normalize())}const L=cum[n];
  const at=d=>{d=((d%L)+L)%L;let a=0,b=n;while(b-a>1){const m=(a+b)>>1;cum[m]<=d?a=m:b=m}const f=(d-cum[a])/(cum[a+1]-cum[a]);const p=P[a].clone().lerp(P[(a+1)%n],f),t=Tg[a].clone().lerp(Tg[(a+1)%n],f).normalize();return{p,t,r:V(-t.z,0,t.x)}};
  const perto=(x,z)=>{let q=1e9;for(const p of P){const d=(p.x-x)**2+(p.z-z)**2;if(d<q)q=d}return Math.sqrt(q)};
  const curva=(d,a)=>{const u=at(d).t,v=at(d+a).t;return Math.atan2(u.x*v.z-u.z*v.x,u.dot(v))};
  return{P,L,at,perto,curva,ponto(d,lat,y=0){const f=at(d);return f.p.addScaledVector(f.r,lat).setY(y)},rumo(d){const t=at(d).t;return Math.atan2(-t.x,-t.z)},
    fora(d){const f=at(d);return f.r.x*f.p.x+f.r.z*f.p.z>0?1:-1}}}
/** faixa ao longo da pista; prof=[[lateral,altura],...] */
export function faixa(pa,prof,d0,d1,passo,m,vlen=8){const pos=[],uv=[],idx=[];let w=[0];for(let i=1;i<prof.length;i++)w.push(w[i-1]+Math.hypot(prof[i][0]-prof[i-1][0],prof[i][1]-prof[i-1][1]));const n=Math.ceil((d1-d0)/passo);
  for(let i=0;i<=n;i++){const d=d0+(d1-d0)*i/n;prof.forEach(([x,y],j)=>{const p=pa.ponto(d,x,y);pos.push(p.x,p.y,p.z);uv.push(w[j]/w.at(-1),d/vlen)});if(i<n)for(let j=0;j<prof.length-1;j++){const a=i*prof.length+j,b=a+prof.length;idx.push(a,a+1,b,b,a+1,b+1)}}
  const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(pos,3));g.setAttribute('uv',new THREE.Float32BufferAttribute(uv,2));g.setIndex(idx);g.computeVertexNormals();const o=new THREE.Mesh(g,m);o.receiveShadow=true;return o}
/** terreno ondulado que fica plano perto da pista */
export function terreno(pa,m,h,plano=17,tam=900,seg=110,cor){const g=new THREE.PlaneGeometry(tam,tam,seg,seg);g.rotateX(-PI/2);const p=g.attributes.position,c=[],K=new THREE.Color();for(let i=0;i<p.count;i++){const x=p.getX(i),z=p.getZ(i),q=pa.perto(x,z),y=-.4+h(x,z,q)*ss(plano,plano+34,q);p.setY(i,y);if(cor){K.set(cor(x,z,y,q));c.push(K.r,K.g,K.b)}}if(cor)g.setAttribute('color',new THREE.Float32BufferAttribute(c,3));g.computeVertexNormals();const o=new THREE.Mesh(g,m);o.receiveShadow=true;const s=tam/seg;o.H=(x,z)=>{const i=Math.round((x+tam/2)/s),j=Math.round((z+tam/2)/s);return i<0||j<0||i>seg||j>seg?0:p.getY(j*(seg+1)+i)};return o}
export function letreiro(nome,txt,W,H,bg,fg,bd){return I(nome,W*32|0,H*32|0,(c,w,h)=>{c.fillStyle=bd;c.fillRect(0,0,w,h);c.fillStyle=bg;c.fillRect(h*.07,h*.07,w-h*.14,h-h*.14);c.font=`${h*.52}px Titan`;const k=c.measureText(txt).width;if(k>w*.86)c.font=`${h*.52*w*.86/k}px Titan`;c.textAlign='center';c.textBaseline='middle';c.fillStyle=fg;c.fillText(txt,w/2,h*.54)})}
export const NOISE=`float h2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}float fbm(vec2 p){float a=.5,s=0.;for(int i=0;i<5;i++){s+=a*n2(p);p=p*2.03+7.1;a*=.5;}return s;}float h3(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}float n3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}float fb3(vec3 p){float a=.5,s=0.;for(int i=0;i<5;i++){s+=a*n3(p);p=p*2.03+7.1;a*=.5;}return s;}`;
