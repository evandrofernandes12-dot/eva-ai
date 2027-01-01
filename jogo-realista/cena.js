// Construção das pistas realistas e desenho de cada quadro.
const S=new T.Scene(),cam=new T.PerspectiveCamera(55,1,.12,2600);
let px=Math.min(devicePixelRatio||1,leve?1.5:1.75);
const size=()=>{const w=innerWidth,h=innerHeight;R.setPixelRatio(px);R.setSize(w,h,false);post.size(Math.round(w*px),Math.round(h*px));cam.aspect=w/h;cam.updateProjectionMatrix()};addEventListener('resize',size);
const sun=new T.DirectionalLight('#fff',3),head=new T.SpotLight('#fff0d4',0,62,.5,.75,1.15),fill=new T.PointLight('#a9bcff',0,18,1.3);S.add(sun,sun.target,head,head.target,fill);
sun.castShadow=true;sun.shadow.mapSize.set(leve?1024:2048,leve?1024:2048);Object.assign(sun.shadow.camera,{left:-30,right:30,top:46,bottom:-30,near:1,far:190});sun.shadow.bias=-.0004;sun.shadow.normalBias=.045;S.fog=new T.Fog('#fff',40,200);

/* ---------- céu ---------- */
const skyU={t:{value:null},k:{value:1},f:{value:C('#fff')},az:{value:new T.Vector3(1,1,1)},nv:{value:0}},skyO=new T.Mesh(new T.SphereGeometry(1900,64,40),new T.ShaderMaterial({side:T.BackSide,depthWrite:false,fog:false,uniforms:skyU,vertexShader:'varying vec3 d;void main(){d=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader:`uniform sampler2D t;uniform float k,nv;uniform vec3 f,az;varying vec3 d;void main(){vec3 n=normalize(d);float u=atan(n.z,n.x)/6.2831853+.5,v=.5-asin(n.y)/3.14159265;vec3 c=textureLod(t,vec2(u,1.-min(v*2048./1240.,.999)),0.).rgb;c=min(c*c*c*6.,vec3(9.))*k*az;c=mix(c,f,max((1.-smoothstep(-.01,.085,n.y))*.8,nv*(1.-.25*smoothstep(.1,.8,n.y))));gl_FragColor=vec4(c,1.);
  #include <tonemapping_fragment>
  #include <colorspace_fragment>
  }`}));skyO.frustumCulled=false;skyO.renderOrder=-5;S.add(skyO);

/* ---------- chão: pista, terreno e concreto numa só peça ---------- */
const roadU={dP:{value:null},nP:{value:null},dT:{value:null},nT:{value:null},rd:{value:ruido},fx:{value:1},wet:{value:0},cru:{value:new T.Vector3(1,1,1)},pc:{value:new T.Vector3(1,1,1)},tc:{value:new T.Vector3(1,1,1)},neve:{value:0}};
const roadM=new T.MeshStandardMaterial({vertexColors:true,roughness:1,map:glow,normalMap:aguaN});
roadM.shadowSide=T.DoubleSide;
roadM.onBeforeCompile=s=>{Object.assign(s.uniforms,roadU);s.vertexShader='attribute vec2 aK;varying vec2 vK;\n'+s.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\nvK=aK;');
  s.fragmentShader=s.fragmentShader.replace('#include <common>',`#include <common>
  uniform sampler2D dP,nP,dT,nT,rd;uniform float fx,wet,neve;uniform vec3 cru,pc,tc;varying vec2 vK;float gD,gW;vec2 gM;vec3 lu=vec3(.3,.59,.11);`).replace('#include <map_fragment>',`gM=vMapUv;vec2 m=gM;float au=abs(m.x),tn=step(vK.x,-1.5);
  float n1=texture2D(rd,m*.021).r,n2=texture2D(rd,m*.0067+.3).r;
  vec3 c1=texture2D(map,m/3.3).rgb,c2=texture2D(map,m*.061+.37).rgb;vec3 chao=c1*(.5+1.05*n1)*mix(vec3(1.),c2/max(.02,dot(c2,lu))*.9,.2)*cru*(.75+.5*n2);
  vec3 p1=texture2D(dP,m/3.6).rgb,p2=texture2D(dP,m*.083+.2).rgb;vec3 pi=p1*pc*(.62+.75*n1)*mix(vec3(1.),p2/max(.02,dot(p2,lu)),.25);
  float tr=exp(-pow((au-1.55)/.5,2.))*mix(.13,.24,neve);pi*=1.-tr;pi*=1.-.12*exp(-au*au*.5);
  vec3 tb=texture2D(dT,m/4.6).rgb*tc*(.6+.8*n1);
  float g=dot(p1,lu),gasto=smoothstep(.01,.09,g)*smoothstep(.28,.52,n1+.1);
  float meio=(1.-smoothstep(.06,.085,au))*step(fract(m.y/11.),.42),beira=1.-smoothstep(.06,.085,abs(au-4.95));
  pi=mix(pi,vec3(.62,.6,.55),max(meio,beira)*gasto*fx*(1.-vK.y)*.8);
  pi=mix(pi,tb,vK.y);
  gD=smoothstep(0.,1.,vK.x+(dot(c1,lu)/max(.02,dot(c2,lu))-1.)*.28+(n1-.5)*.9*(1.-abs(vK.x*2.-1.)));
  gW=(1.-tn)*wet*smoothstep(.52,.6,n1*.7+n2*.3)*(1.-gD)*(1.-vK.y);pi*=1.-.45*wet*(1.-tn)*(1.-gD)*.6;pi*=1.-.35*gW;
  diffuseColor.rgb*=mix(pi,chao,gD);`).replace('#include <roughnessmap_fragment>','float roughnessFactor=mix(mix(mix(mix(.9,.42,wet),.05,gW),.96,gD),.97,tn);').replace('#include <emissivemap_fragment>','#include <emissivemap_fragment>\ntotalEmissiveRadiance+=diffuseColor.rgb*tn*max(0.,1.35-.95*dot(vColor.rgb,vec3(.33)));').replace('#include <normal_fragment_maps>',`vec3 mN=mix(mix(texture2D(nP,gM/3.6).xyz,texture2D(nT,gM/4.6).xyz,vK.y),texture2D(normalMap,gM/3.3).xyz,gD)*2.-1.;mN.xy*=mix(1.15,0.05,gW);normal=normalize(tbn*mN);`)};
const cliffM=new T.MeshStandardMaterial({vertexColors:true,roughness:.95,side:T.DoubleSide});
const bridgeM=new T.MeshStandardMaterial({map:tabuaT,normalMap:tabuaN,vertexColors:true,roughness:.85,side:T.DoubleSide});
const waterM=mat('#1d2b2c',{normalMap:aguaN,roughness:.05,metalness:.2,envMapIntensity:1.2});waterM.normalScale.set(.35,.35);
const tunM=new T.MeshStandardMaterial({vertexColors:true,roughness:.92,side:T.DoubleSide});
// dentro do túnel quem ilumina são as lâmpadas pintadas nos vértices (aK.x = 1)
tunM.onBeforeCompile=s=>{s.vertexShader='attribute vec2 aK;varying float vL;\n'+s.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\nvL=aK.x;');s.fragmentShader='varying float vL;\n'+s.fragmentShader.replace('#include <emissivemap_fragment>','#include <emissivemap_fragment>\ntotalEmissiveRadiance+=diffuseColor.rgb*vL*max(0.,1.6-.9*dot(vColor.rgb,vec3(.33)));')};
const acoM=mat('#5b4a41',{metalness:.75,roughness:.62,roughnessMap:ruido}),concM=mat('#b8b1a6',{roughness:.93}),bocaM=new T.MeshStandardMaterial({vertexColors:true,roughness:.9,side:T.DoubleSide}),cascaM=mat('#8f7357',{roughness:.95}),rochM=mat('#d9b394',{roughness:.95});

/* ---------- peças feitas no jogo ---------- */
const scaleUV=(g,x,y)=>{const u=g.attributes.uv;for(let i=0;i<u.count;i++)u.setXY(i,u.getX(i)*x,u.getY(i)*y);return g};
const smooth=(g,f)=>{const p=g.attributes.position,m=new Map();for(let i=0;i<p.count;i++){const [x,y,z]=f(p.getX(i),p.getY(i),p.getZ(i));p.setXYZ(i,x,y,z)}g.computeVertexNormals();const n=g.attributes.normal,k=i=>[p.getX(i),p.getY(i),p.getZ(i)].map(v=>v.toFixed(3)).join();for(let i=0;i<p.count;i++){const q=k(i),a=m.get(q)||[0,0,0];a[0]+=n.getX(i);a[1]+=n.getY(i);a[2]+=n.getZ(i);m.set(q,a)}for(let i=0;i<p.count;i++){const a=m.get(k(i)),l=Math.hypot(...a)||1;n.setXYZ(i,a[0]/l,a[1]/l,a[2]/l)}return g};
const arcoG=(gr,det)=>{const g=new T.TorusGeometry(1,gr,18,64,Math.PI*1.16);g.rotateZ(-.08*Math.PI);smooth(g,(x,y,z)=>{const a=Math.atan2(y,x),k=Math.sin(a*9+z*14)*.02*det+Math.sin(a*23-z*30)*.009*det+Math.sin(a*4)*.04,e=1+.35*Math.pow(Math.abs(Math.cos(a)),3);return[x*(1+k),y*(1+k)+Math.sin(a*7)*.01,z*e+Math.sin(a*3)*.06]});return scaleUV(g,9,2)};
const chaoG=(w,d)=>{const g=new T.PlaneGeometry(w,d);g.rotateX(-Math.PI/2);return g},glowM=c=>new T.MeshBasicMaterial({map:glow,color:c,transparent:true,blending:T.AdditiveBlending,depthWrite:false,fog:false});
const um=(g,m,sombra,ate)=>({o:[[g,m,new T.Matrix4()]],sombra,ate});
Object.assign(PROTO,{slab:um(scaleUV(B(1,1,1),2,2),concM,1),beam:um(B(1,1,1),acoM,1),arco:um(arcoG(.1,1.6),cascaM,1),rarco:um(arcoG(.17,2.6),rochM,1),
  halo:um(new T.PlaneGeometry(2.6,2.6),glowM(C('#ffb066').multiplyScalar(.4)),0),pool:um(chaoG(15,15),glowM('#3f2a14'),0),lamp:{o:[[B(2.4,.12,.5),mat('#fff',{emissive:'#e8f1ff',emissiveIntensity:7}),new T.Matrix4()],[B(2.6,.1,.66),mat('#33363b',{metalness:.5,roughness:.5}),new T.Matrix4().makeTranslation(0,.1,0)]],sombra:0},bulb:um(new T.SphereGeometry(.17,10,8),mat('#fff',{emissive:'#ffb469',emissiveIntensity:14}),0)});
// o concreto usa a posição em metros, para a textura não esticar nas vigas longas
concM.onBeforeCompile=s=>{s.vertexShader=s.vertexShader.replace('#include <uv_vertex>',`#include <uv_vertex>
#ifdef USE_INSTANCING
{vec3 q=(instanceMatrix*vec4(position,1.)).xyz/4.,a=abs(normal);vec2 t=a.y>.5?q.xz:a.x>.5?q.zy:q.xy;vMapUv=t;vNormalMapUv=t;}
#endif`)};
const shaftT=tex(64,256,(g,w,h)=>{const q=g.createLinearGradient(0,0,w,0);q.addColorStop(0,'rgba(255,240,200,0)');q.addColorStop(.5,'rgba(255,240,200,1)');q.addColorStop(1,'rgba(255,240,200,0)');g.fillStyle=q;g.fillRect(0,0,w,h);const p=g.createLinearGradient(0,0,0,h);p.addColorStop(0,'rgba(0,0,0,.3)');p.addColorStop(.3,'rgba(0,0,0,0)');p.addColorStop(1,'rgba(0,0,0,1)');g.globalCompositeOperation='destination-out';g.fillStyle=p;g.fillRect(0,0,w,h)}),shaftM=new T.MeshBasicMaterial({map:shaftT,transparent:true,opacity:.13,blending:T.AdditiveBlending,depthWrite:false,side:T.DoubleSide,fog:false}),SH=new T.PlaneGeometry(4.5,26);

let world=null,chunks=[],live=[],water=null;const CH=70;
function geo(p,c,uv,ix,k){const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.setAttribute('color',new T.Float32BufferAttribute(c,3));g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));if(k)g.setAttribute('aK',new T.Float32BufferAttribute(k,2));g.setIndex(ix);g.computeVertexNormals();g.userData.own=1;return g}
// terreno fora da pista: só visual, a física usa apenas a faixa central
const ondaT=(s,u)=>Math.sin(u*.05+Math.sin(s*.026)*2)*Math.cos(s*.036+u*.021)+.5*Math.sin(u*.13+s*.055)+.28*Math.sin(u*.31-s*.13);
// perto da pista o terreno acompanha a altura dela; longe, usa um relevo do mundo, igual para os dois trechos que se encontram
function terra(s,u){const a=Math.abs(u),A=AMB[L.w],t=alcance(s,u),p=side(Math.min(a,20)*Math.sign(u),s)+sm(9,13,a)*ondaT(s*3,u*3)*.16,v=A.rel*sm(13,80,a),k=sm(14,Math.max(20,Math.min(90,t*.95)),a);if(!k)return p+v*(1+.6*ondaT(s,u));
  const x=mx(s,u),z=mz(s,u);return p+lerp(v*(1+.6*ondaT(s,u)),by(sDeZ(z))-by(s)+v*(1+.6*ondaT(-z,x)),k)}
const perfil=(q,s,u)=>Math.abs(u)<=9?prof(q,s,u):lerp(prof(q,s,u),terra(s,u),sm(9,20,Math.abs(u)));
const pertoU=(s,u)=>{const a=Math.abs(u);return a<10?u:Math.sign(u)*Math.min(a,Math.max(10,alcance(s,u)))};
const noTunel=s=>secAt(s).type==='tunel';
// morro por cima do túnel, mais estreito nas bocas
const morro=(q,s,u)=>{const a=Math.abs(u),e=Math.min(s-q.s0,q.s1-s),l=lerp(15,38,sm(0,26,e)),b=Math.max(a,9);return terra(s,Math.sign(u||1)*b)+(9.4+sm(0,20,e)*2+wob(s*.5,u*.3)*.7*sm(0,8,e))*(1-sm(8,l,a))};
// luz das lâmpadas pintada no chão e nas paredes
const LAMP=14,corTun=()=>L.w===4?[1.02,.93,.82]:[1.15,.84,.55],luzTun=(q,s,a,city)=>{const d=Math.min(s-q.s0,q.s1-s),dia=Math.exp(-Math.max(0,d)/7)*(WORLDS[L.w].night?.25:1),f=((s-q.s0)%LAMP)-LAMP/2,g=Math.exp(-f*f/20)*(city?1.15-.05*a:.45+.1*a),b=.13+g*.95;return city?[lerp(b*.95,1,dia),lerp(b,1,dia),lerp(b*1.02,1,dia)]:corTun().map(c=>lerp(b*c,1,dia))};
function tunel(q,a,b,g,ini,fim){const city=!!WORLDS[L.w].city,pts=[];if(city)for(const p of[[-7.9,-.2],[-7.9,2],[-7.9,5.4],[-6.8,6.9],[-3,7.1],[0,7.1],[3,7.1],[6.8,6.9],[7.9,5.4],[7.9,2],[7.9,-.2]])pts.push(p);else for(let i=0;i<=18;i++){const t=Math.PI*(1-i/18);pts.push(i===0?[-8.1,-.3]:i===18?[8.1,-.3]:[Math.cos(t)*8.2,1.2+Math.sin(t)*6.1])}
  const faz=(n,pos,cor,uvk,M,inv)=>{const P=[],c=[],uv=[],ix=[],m=pts.length;for(let i=0;i<=n;i++){const s=lerp(a,b,i/n);let run=0;pts.forEach(([u,h],j)=>{if(j)run+=Math.hypot(u-pts[j-1][0],h-pts[j-1][1]);const[uu,hh]=pos(s,u,h,i);P.push(mx(s,uu),by(s)+hh,mz(s,uu));c.push(...cor(s,u,h));uv.push(run/uvk,s/uvk);if(i<n&&j<m-1){const v=i*m+j;inv?ix.push(v,v+m,v+1,v+1,v+m,v+m+1):ix.push(v,v+1,v+m,v+1,v+m+1,v+m)}})}const o=new T.Mesh(geo(P,c,uv,ix,P.flatMap((_,i)=>i%3?[]:[1,0])),M);o.receiveShadow=true;g.add(o);return o};
  faz(Math.max(2,Math.ceil((b-a)/1.75)),(s,u,h)=>{const k=city||h<.5?0:(wob(s*1.3,u*1.1+h)*.34+wob(s*3.1,h*2.3)*.14);return[u*(1+k/9),h*(1+k/8)]},(s,u,h)=>{const q2=luzTun(q,s,city?h*.6:Math.max(0,7-Math.abs(h-4)*1.4),city);return q2},city?4:5.5,tunM,1);
  // por fora: laje na cidade, morro na natureza
  const alto=(s,u)=>city?8.7:morro(q,s,u);
  if(city){const e=[[-10.4,terra],[-10.3,0],[-10.3,8.7],[10.3,8.7],[10.3,0]],P=[],c=[],uv=[],ix=[],n=Math.max(2,Math.ceil((b-a)/5)),x=[[-10.3,-1],[-10.3,8.7],[10.3,8.7],[10.3,-1]];for(let k=0;k<3;k++)for(let i=0;i<=n;i++){const s=lerp(a,b,i/n);for(const j of[k,k+1]){const[u,h]=x[j],v=P.length/3;P.push(mx(s,u),by(s)+h,mz(s,u));c.push(.8,.8,.8);uv.push((k===1?u:h)/4,s/4);if(i<n&&j===k)ix.push(v,v+1,v+2,v+1,v+3,v+2)}}const o=new T.Mesh(geo(P,c,uv,ix,P.flatMap((_,i)=>i%3?[]:[0,0])),tunM);o.castShadow=o.receiveShadow=true;g.add(o)}
  else{const o=strip(a,b,US,(s,u)=>alto(s,u),()=>1,()=>[1,0],null)[0];o.castShadow=true;g.add(o)}
  // bocas: parede da frente com o vão recortado e um arco de concreto em volta
  for(const[liga,s,d]of[[ini,q.s0,1],[fim,q.s1,-1]])if(liga){const P=[],c=[],uv=[],ix=[],lim=city?10.3:15,vao=u=>{const t=Math.abs(u);if(t>=8.1)return terra(s,u)-.6;if(city)return t>6.8?lerp(6.9,5.4,(t-6.8)/1.1):7;return 1.2+6.1*Math.sqrt(Math.max(0,1-(t/8.2)**2))},U=[];for(let u=-lim;u<=lim+.01;u+=.5)U.push(u);U.push(-8.09,-8.11,8.09,8.11);U.sort((x,y)=>x-y);
    U.forEach((u,i)=>{const h0=vao(u),h1=Math.max(h0,alto(s+d*.01,u)+(city?.9:.25));for(let k=0;k<=6;k++){const h=lerp(h0,h1,k/6),w=city?0:wob(u*1.9+k,h*2)*.35*Math.min(1,k/2);P.push(mx(s-d*(.15+w),u),by(s)+h,mz(s-d*(.15+w),u));const e=.75+.25*k/6;c.push(e,e,e);uv.push(u/4.5,h/4.5);if(i<U.length-1&&k<6){const v=i*7+k;ix.push(v,v+7,v+1,v+1,v+7,v+8)}}});
    const o=new T.Mesh(geo(P,c,uv,ix,P.flatMap((_,i)=>i%3?[]:[0,0])),tunM);o.castShadow=o.receiveShadow=true;g.add(o);
    const A=[];pts.forEach(([u,h])=>A.push([u,Math.max(-.3,h)]));const Q=[],cc=[],uu=[],ii=[];A.forEach(([u,h],i)=>{const k=1+.9/Math.hypot(u,h+.01||1),n=[u*(1+.1),h*(1+.115)+.05];for(const[x,y,z]of[[u*.985,h*.985,1.1],[u*.985,h*.985,-.7],[n[0],n[1],-.7],[n[0],n[1],1.1]]){Q.push(mx(s+d*z,x),by(s)+y,mz(s+d*z,x));cc.push(1.15,1.13,1.1);uu.push(z/3+i*.3,y/3+x/3)}if(i<A.length-1)for(let k2=0;k2<3;k2++){const v=i*4+k2;ii.push(v,v+4,v+1,v+1,v+4,v+5)}});const o2=new T.Mesh(geo(Q,cc,uu,ii),bocaM);o2.castShadow=o2.receiveShadow=true;g.add(o2)}}
function strip(sA,sB,us,hf,col,kf,skirt,M=roadM){
  const n=Math.max(1,Math.ceil((sB-sA)/1.75)),m=us.length,p=[],c=[],uv=[],ix=[],ak=[];
  for(let i=0;i<=n;i++){const s=lerp(sA,sB,i/n);for(let j=0;j<m;j++){const u=pertoU(s,us[j]);p.push(mx(s,u),by(s)+hf(s,u),mz(s,u));const k=col(s,u);k.length?c.push(...k):c.push(k,k,k);uv.push(u,s);ak.push(...kf(s,u));
    if(i<n&&j<m-1){const a=i*m+j;ix.push(a,a+1,a+m,a+1,a+m+1,a+m)}}}
  const o=new T.Mesh(geo(p,c,uv,ix,ak),M);o.receiveShadow=true;const out=[o];
  if(skirt){const q=[],d=[],w=[],x=[],ring=[],LV=6;
    for(let i=0;i<=n;i++)ring.push([lerp(sA,sB,i/n),us[0]]);if(skirt.end!==false)for(let j=1;j<m;j++)ring.push([sB,us[j]]);
    const r2=[];for(let i=n;i>=0;i--)r2.push([lerp(sA,sB,i/n),us[m-1]]);if(skirt.start!==false)for(let j=m-2;j>=0;j--)r2.push([sA,us[j]]);
    const mid=(us[0]+us[m-1])/2,ms=(sA+sB)/2,t=skirt.taper||0;let base=0;
    for(const rr of[ring,r2]){let run=0;rr.forEach(([s,u],i)=>{if(i)run+=Math.hypot(s-rr[i-1][0],u-rr[i-1][1]);for(let l=0;l<=LV;l++){const k=l/LV,tt=t*Math.pow(k,.6);let uu=lerp(u,mid,tt)+(l?wob(s*2,u*1.4+l*1.7)*.6*skirt.r:0);const ss=lerp(s,ms,tt)+(l?wob(s*2+9,u-l*1.3)*.55*skirt.r:0);uu=pertoU(s,uu);q.push(mx(ss,uu),by(s)+(l?lerp(Math.min(0,hf(s,u)),-skirt.d,k):hf(s,u)),mz(ss,uu));const e=1-.55*k;d.push(e,e,e);w.push(run/7,-l*skirt.d/LV/7);
        if(i<rr.length-1&&l<LV){const a=base+i*(LV+1)+l;x.push(a,a+1,a+LV+1,a+1,a+LV+2,a+LV+1)}}});base+=rr.length*(LV+1)}
    const sk=new T.Mesh(geo(q,d,w,x),cliffM);sk.receiveShadow=sk.castShadow=true;out.push(sk)}
  return out}
const LADO=[9.6,10.6,12,14,17,21,27,35,46,62,85,120,170,250],US=[...LADO.map(x=>-x).reverse(),-9,-8,-7.2,-6.4,-5.6,-4.5,-3,-1.5,0,1.5,3,4.5,5.6,6.4,7.2,8,9,...LADO];

// tempo ruim: muda céu, sol e neblina do mundo; baseL guarda os valores para a luz do túnel e o relâmpago
const baseL={sol:1,ceu:1,exp:1,farol:0,perto:40,longe:200};
function aplicaTempo(A,W){const n=W.night,t=L.clima,Q={chuva:[n?[.02,.024,.036]:[.2,.222,.245],12,185,.16,.3,.82,.72],neblina:[n?[.05,.058,.08]:[.47,.5,.52],3,82,.25,.8,1,.95],areia:[[.47,.29,.15],5,112,.45,.8,.93,1],nevasca:[[.5,.55,.62],5,118,.35,.8,.96,.95]}[t];
  skyU.nv.value=Q?Q[5]:0;if(Q){S.fog.color.setRGB(...Q[0]);S.fog.near=Q[1];S.fog.far=Q[2];skyU.f.value.copy(S.fog.color)}
  Object.assign(baseL,{sol:A.i*(Q?Q[3]:1),ceu:A.ceu*(Q?Q[4]:1),exp:A.exp*(Q?Q[6]:1),farol:n?420:t?170:0,perto:S.fog.near,longe:S.fog.far});sun.intensity=baseL.sol;skyU.k.value=baseL.ceu;R.toneMappingExposure=baseL.exp;head.intensity=baseL.farol}
function build(){
  if(world){world.traverse(o=>{if(o.geometry&&o.geometry.userData.own)o.geometry.dispose();if(o.isInstancedMesh)o.dispose()});S.remove(world)}
  const w=L.w,W=WORLDS[w],A=AMB[w],r=rng(L.seed+5),MP=PM[w],X=MP.tx;if(mundoAtual!==w)soltaMundos(w);world=new T.Group();S.add(world);chunks=[];live=[];
  skyU.t.value=X.ceu;skyU.k.value=A.ceu;S.fog.color.setRGB(...A.fog);skyU.f.value.copy(S.fog.color);skyU.az.value.set(...(W.night?[.62,.72,1.15]:[1,1,1]));S.environment=LUZ[w];S.fog.near=A.near;S.fog.far=A.far;sun.color.set(A.cor);sun.intensity=A.i;head.intensity=W.night?420:0;fill.intensity=W.night?26:0;R.toneMappingExposure=A.exp;
  aplicaTempo(A,W);tunM.map=X[W.city?'tubo':'penha'];tunM.normalMap=X[W.city?'tuboN':'penhaN'];tunM.color.copy(W.city?C('#fff').setRGB(...A.tc):C(['#fff','#b9b3a0','#b7a184','#e0b795','#a3b4cc','#fff'][w]));bocaM.map=X.tubo;bocaM.normalMap=X.tuboN;bocaM.color.set(['#b5aa9c','#9b9a86','#b09a7c','#cfa684','#aab0b8','#8d93a6'][w]);tunM.needsUpdate=bocaM.needsUpdate=true;
  roadM.map=X.chao;roadM.normalMap=X.chaoN;roadU.dP.value=X.pista;roadU.nP.value=X.pistaN;roadU.dT.value=X.tubo;roadU.nT.value=X.tuboN;roadU.fx.value=A.faixa;roadU.wet.value=L.clima==='chuva'?1:[0,.35,0,0,0,1][w];roadU.neve.value=w===4?1:0;roadU.cru.value.set(...A.cru);roadU.pc.value.set(...A.pc);roadU.tc.value.set(...A.tc);concM.color.setRGB(...(w===0||w===5?A.tc:[1,1,1]));cliffM.map=X.penha;cliffM.normalMap=X.penhaN;cliffM.color.set(['#b9ada0','#9aa08a','#a08a70','#d8b090','#9aa2ad','#8b8d96'][w]);
  for(const m of[concM,cascaM,rochM]){m.map=X[m===concM&&w!==1&&w!==2?'tubo':'penha'];m.normalMap=X[m===concM&&w!==1&&w!==2?'tuboN':'penhaN'];m.needsUpdate=true}waterM.color.set(['#26302c','#2c3b30','#24301f','#3a4a48','#35505e','#0b0f18'][w]);
  const inst=[];for(let i=0;i<=Math.ceil(L.len/CH);i++){const g=new T.Group();g.userData.s=i*CH;world.add(g);chunks.push(g);inst.push({})}
  const chunk=s=>clamp(s/CH|0,0,chunks.length-1),Q=new T.Quaternion(),E=new T.Euler(),P3=new T.Vector3(),S3=new T.Vector3(),QY=new T.Quaternion(),EIXO=new T.Vector3(0,1,0);
  const put=(k,s,u,h,sx,sy=sx,sz=sx,rx=0,ry=0,rz=0)=>{if(k in PROTO&&/^(beam|slab)$/.test(k)||/bulb|halo|pool/.test(k));else{const t=Math.abs(u),q=secAt(s),f=/face|paredao|ruina|predio/.test(k)?sx*.42:/arvore|anciao|raizes|arco/.test(k)?2:1;if(t>9&&t+f>alcance(s,u))return;if((q.type==='tunel'||secAt(s-9).type==='tunel'||secAt(s+9).type==='tunel')&&(t<(W.city?12:11)||/^(arco|rarco|cipos)$/.test(k)))return}
    if(sx>.9&&/^(pedra|rocha|face)/.test(k)){const e=sx*.55,o=Math.max(h-hAt(s,u),-sx*.3);h=Math.min(h,...[[e,0],[-e,0],[0,e],[0,-e]].map(([x,y])=>{const v=u+x;return hAt(s+y,Math.abs(v)<9?9*Math.sign(u):v)+by(s+y)-by(s)+o*.6}))}
    const a=inst[chunk(s)];(a[k]=a[k]||[]).push(new T.Matrix4().compose(P3.set(mx(s,u),by(s)+h,mz(s,u)),Q.setFromEuler(E.set(rx,ry,rz)).premultiply(QY.setFromAxisAngle(EIXO,bend(s))),S3.set(sx,sy,sz)))};
  const roadCol=q=>(s,u)=>(1+.06*Math.sin(s*.17)*Math.sin(s*.07+u*.4))*(1-.18*sm(7,8.6,Math.abs(u))*(1-sm(8.6,13,Math.abs(u))));
  const roadK=q=>(s,u)=>{const a=Math.abs(u),k=pipeK(q,s);return[(a-5.5)/1.5*(1-k)+k*(a-9.3)/1.3,k]};
  const secs=L.secs,fundo=W.deep;
  secs.forEach((q,i)=>{const pre=secs[i-1],nxt=secs[i+1];
    for(let a=i?q.s0:-105;a<q.s1-.01;){const b=Math.min(q.s1,(Math.floor(a/CH+1e-6)+1)*CH),g=chunks[chunk(a+.01)],end=b>=q.s1-.01&&nxt&&!solid(nxt.type),st=a<=q.s0+.01&&pre&&!solid(pre.type);
      if(q.type==='tunel'){const city=!!W.city;tunel(q,a,b,g,a<=q.s0+.01,b>=q.s1-.01);g.add(...strip(a,b,[-8.3,-7.4,-6.4,-5.5,-4,-2.5,-1,0,1,2.5,4,5.5,6.4,7.4,8.3],()=>0,(s,u)=>luzTun(q,s,Math.abs(u),city),()=>[-2,0],null));
        if(city)for(const d of[-1,1])g.add(...strip(a,b,LADO.map(x=>x*d).sort((x,y)=>x-y),terra,()=>1,()=>[1,0],null));
        for(let s=q.s0+LAMP/2+Math.ceil((a-q.s0-LAMP/2)/LAMP)*LAMP;s<b;s+=LAMP)if(city)put('lamp',s,0,6.62,1);else for(const d of[-1,1]){put('bulb',s,d*6,4.75,1.1);put('halo',s+.3,d*6,4.75,1.1)}}
      else if(solid(q.type))g.add(...strip(a,b,US,(s,u)=>perfil(q,s,u),roadCol(q),roadK(q),end||st?{d:-fundo,r:1,end,start:st}:null));
      else{
        if(q.type!=='gap'){const br=q.type==='bridge',us=[-1,-.7,-.35,0,.35,.7,1].map(k=>q.c+k*q.w);
          if(br){const o=strip(a,b,us,()=>0,()=>1,()=>[0,0],{d:.5,r:0,end:b>=q.s1-.01,start:a<=q.s0+.01},bridgeM),u=o[0].geometry.attributes.uv;for(let j=0;j<u.count;j++)u.setXY(j,u.getX(j)/4,u.getY(j)/3.2);o[1].material=acoM;o[0].castShadow=true;g.add(...o);
            for(let s=Math.ceil(a/14)*14;s<b;s+=14){for(const d of[-1,1])put('beam',s,q.c+d*q.w*.72,fundo/2-.6,.42,-fundo,.42);put('beam',s,q.c,-1,q.w*2+.6,.4,.4);if(s+14<b)for(const d of[-1,1]){const z=Math.atan2(8,13);put('beam',s+7,q.c+d*q.w*.72,-4.6,.16,.16,15,d*0+z)}}
            const rx=slope;for(const d of[-1,1])for(let s=Math.ceil(a/3.5)*3.5;s<b-1;s+=3.5){put('beam',s,q.c+d*(q.w+.04),.42,.07,.95,.07);for(const y of[.48,.9])put('beam',s+1.75,q.c+d*(q.w+.04),y,.045,.06,3.55,rx(s+1.75))}}
          else g.add(...strip(a,b,us,()=>0,()=>1,(s,u)=>[(Math.abs(u-q.c)/q.w-.72)/.3,0],null))}
        for(const d of[-1,1]){const us=LADO.map(x=>x*d).sort((x,y)=>x-y);g.add(...strip(a,b,us,terra,()=>1,()=>[1,0],{d:-fundo,r:1,end:false,start:false}))}}
      a=b}
    if(q.type==='isle')chunks[chunk(q.s0)].add(strip(q.s0,q.s1,[-1,-.5,0,.5,1].map(k=>q.c+k*q.w),()=>-.04,()=>1,()=>[0,0],{d:w===1?10:24,r:1,taper:.55})[1])});
  const open=s=>!solid(secAt(clamp(s,0,L.len-.1)).type),hAt=(s,u)=>{const q=secAt(clamp(s,0,L.len-.1));return q.type==='tunel'&&!W.city?morro(q,s,u):solid(q.type)?perfil(q,s,u):terra(s,u)};
  const mato=leve?.55:1;
  // espalha peças: passo médio, distância da pista e alcance lateral
  const espalha=(step,near,far,f,pot=1)=>{for(let s=-80;s<L.len;s+=step*(.6+r()*.8)){const d=r()<.5?-1:1,q=secAt(s),op=!solid(q.type),n=Math.max(near,op?10.6:q.type==='pipe'?10.8:near),u=d*(n+Math.pow(r(),pot)*far);f(s,u,hAt(s,u),d,q)}};
  const capins=(n,near,far,a,b)=>espalha(1/(n*mato/CH),near,far,(s,u,h)=>{const e=Math.sin(u*.19+s*.11+2*Math.sin(s*.05))*Math.cos(u*.11-s*.14);if(e<-.1&&r()<.8)return;const z=a+r()*b;put('capim',s,u,h-.02,z*(1+r()*.6),z,z*(1+r()*.6),0,r()*TAU)},1.7);
  const giro=()=>r()*TAU;
  if(w===0){
    for(const d of[-1,1])for(let s=-90;s<L.len;){const h=17+r()*13,len=h*.57,m=s+len/2;if(r()<.8){const u=d*(13.4+h*.205+r()*5);put('predio1',m,u,Math.min(0,hAt(m,u))-.4,h*(.95+r()*.25),h,h,(r()-.5)*.02,d>0?Math.PI:0,(r()-.5)*.03)}else for(let k=0;k<3;k++)put(r()<.5?'arv1':'arv2',Math.max(0,m+(r()-.5)*len),d*(13+r()*12),hAt(m,d*15),6+r()*5,undefined,undefined,0,giro());s+=len+1.5+r()*7}
    for(const d of[-1,1])for(let s=30;s<L.len;s+=46+r()*36){const h=48+r()*46;put(['ruina3','ruina4','ruina5'][r()*3|0],s,d*(48+r()*44),-4,h,h,h,(r()-.5)*.04,giro(),(r()-.5)*.05)}
    for(let s=90;s<L.len;s+=150+r()*130){if(open(s)||noTunel(s)||noTunel(s-20)||noTunel(s+20))continue;const y=12.5;put('slab',s,0,y,44,1.5,8);for(const d of[-1,1]){put('slab',s,d*9.6,y/2-.6,1.6,y,5);put('slab',s-3.9*d,0,y+1.1,44,.9,.25)}}
    espalha(15,8.2,5,(s,u,h,d)=>{const k=r();if(k<.3)put('carrovelho',s,u+d*.8,h,1.35,undefined,undefined,0,giro());else if(k<.6)put('mureta2',s,u,h,1.05,undefined,undefined,0,giro());else if(k<.8)for(let i=0;i<3;i++)put('pneu',s+i*.5,u+r(),h+.12,.7,.7,.7,Math.PI/2+.1,giro(),0);else put('arv2',s,u+d*3,h,5+r()*3,undefined,undefined,0,giro())});
    espalha(7,7.6,16,(s,u,h)=>{const z=.25+r()*.55;put('pedra1',s,u,h-.2*z,z,undefined,undefined,giro()*.1,giro())});capins(A.grama[2],6.7,30,.2,.45)}
  if(w===1){espalha(leve?1.7:1.15,9.4,34,(s,u,h)=>{const z=8+r()*7,b2=r()<.2;if(b2)u+=Math.sign(u)*z*.8;put(b2?'bambu2':'bambu1',s,u,h-.25,z*(1+r()*.3),z,z*(1+r()*.3),(r()-.5)*.1,giro(),(r()-.5)*.1)},1.35);
    espalha(2.1,7.6,18,(s,u,h)=>{const z=.35+r()*.5;put('samambaia',s,u,h-.05,z,undefined,undefined,0,giro())},1.4);espalha(13,8,12,(s,u,h)=>{const z=.4+r()*.9;put('musgo',s,u,h-.15*z,z,undefined,undefined,0,giro())});espalha(38,9.5,5,(s,u,h)=>put('tronco',s,u,h-.1,1.1,undefined,undefined,0,giro()));capins(A.grama[2],6.6,16,.22,.42)}
  if(w===2){for(let s=-60;s<L.len;s+=17+r()*13){const z=12.5+r()*4;put('arco',s,(r()-.5)*2,-2+r(),z,z*(.78+r()*.25),z*(1+r()*.7),(r()-.5)*.35,(r()-.5)*.5,(r()-.5)*.16);if(r()<.75){const q=4.2+r()*2.5;put('cipos',s,(r()-.5)*9,z*.78-q*.9,q,undefined,undefined,0,(r()-.5)*.8)}
      if(r()<.55){const m=new T.Mesh(SH,shaftM);if(noTunel(s))continue;const u0=(r()-.5)*11;m.position.set(mx(s,u0),by(s)+9,mz(s,u0));m.rotation.set(0,bend(s)+(r()-.5)*.5,.42);chunks[chunk(s)].add(m)}}
    for(const d of[-1,1])for(let s=-70;s<L.len;s+=14+r()*12){const k=r(),u=d*(13.5+r()*7),h=hAt(s,u);if(k<.45){const z=19+r()*9;put('raizes',s,u,h-1.4,z*1.1,z,z*1.1,0,giro(),-d*(.04+r()*.1))}else if(k<.78){const z=11+r()*6;put('arvore2',s,u,h-1,z,z*1.5,z,0,giro(),-d*.05)}else{const z=13+r()*6;put('anciao',s,d*(17+r()*8),h-1,z,undefined,undefined,0,giro())}}
    espalha(2.1,7.6,13,(s,u,h)=>{const z=.35+r()*.55;put('samambaia',s,u,h-.06,z,undefined,undefined,0,giro())});espalha(15,7.9,8,(s,u,h)=>{const k=r();if(k<.4)put('toco',s,u,h-.1,.7+r()*.6,undefined,undefined,0,giro());else if(k<.7)put('tronco',s,u+Math.sign(u)*1.5,h,1.1+r()*.5,undefined,undefined,0,giro());else put('musgo',s,u,h-.2,.6+r()*.7,undefined,undefined,0,giro())});capins(A.grama[2],6.7,13,.2,.34)}
  if(w===3){const ped=['pedra1','pedra2','pedra3'];espalha(19,11,26,(s,u,h)=>{const z=1.2+r()*3.4;put(ped[r()*3|0],s,u,h-.18*z,z*(1+r()*.4),z,z,(r()-.5)*.3,giro(),(r()-.5)*.3)});espalha(7,7.3,7,(s,u,h)=>{const z=.14+r()*.5;put('pedra1',s,u,h-.15*z,z*1.2,z,z,giro(),giro())});
    for(const d of[-1,1])for(let s=10;s<L.len;s+=40+r()*42){const z=15+r()*16,u=d*(46+r()*26);put('paredao',s,u,hAt(s,u)-z*.16,z*1.2,z,z*1.2,0,giro())}
    espalha(5,7.4,52,(s,u,h)=>{const z=.5+r()*.85;put(r()<.65?'moita2':'moita1',s,u,h-.03,z,undefined,undefined,0,giro())},1.5);espalha(36,11,32,(s,u,h)=>{const z=3.8+r()*2.6;put('arvseca',s,u,h-.08,z,undefined,undefined,0,giro())});
    for(let s=190;s<L.len;s+=270+r()*200)put('rarco',s,0,-3,19,17+r()*3,24,(r()-.5)*.12,(r()-.5)*.3);capins(A.grama[2],6.7,42,.16,.34)}
  if(w===4){espalha(3.1,10.4,46,(s,u,h)=>{const z=7+r()*8;put(r()<.55?'pinho':'pinheiro',s,u,h-.25,z*1.25,z,z*1.25,0,giro())},1.2);const ped=['pedra1','pedra2','pedra3'];
    espalha(9,7.8,12,(s,u,h)=>{const z=.35+r()*r()*2;put(ped[r()*3|0],s,u,h-.6*z,z*1.2,z*1.25,z,(r()-.5)*.2,giro(),0)});
    for(const d of[-1,1])for(let s=-70;s<L.len;s+=58+r()*50){const z=34+r()*30,u=d*(84+r()*26);put(['face1','face2'][r()*2|0],s,u,hAt(s,u)-z*.2,z*1.5,z,z*1.5,0,d>0?-Math.PI/2+(r()-.5)*.6:Math.PI/2+(r()-.5)*.6)}capins(A.grama[2],6.9,22,.2,.4)}
  if(w===5){for(const d of[-1,1])for(let s=-90;s<L.len;){const two=r()<.22,h=two?17+r()*3:21+r()*17,len=two?h*1.32:h*.57,m=s+len/2,u=d*(13.2+h*(two?.42:.205)+r()*1.6);put(two?'predio2':'predio1',m,u,Math.min(0,hAt(m,u))-.3,h,h,h,0,two?(d>0?-Math.PI/2:Math.PI/2):d>0?Math.PI:0);if(!two){const h2=h*1.5+8;put('predio1',m,u+d*(h*.3+13),-1,h2,h2,h2,0,d>0?Math.PI:0)}s+=len+.8+r()*3.5}
    for(let s=14,d=1;s<L.len;s+=21,d=-d){if(open(s)||noTunel(s))continue;const u=d*8.5,y=hAt(s,u);put('poste',s,u,y,6.4,undefined,undefined,0,0);put('bulb',s,u,y+5.75,1);put('halo',s+.2,u,y+5.75,1);if(secAt(s).type==='road')put('pool',s,d*5.4,.1,1)}
    espalha(24,8.1,2.5,(s,u,h,d)=>{const k=r();if(k<.45)put('mureta',s,d*8.9,h,.95,undefined,undefined,0,Math.PI/2);else if(k<.75)put('carrovelho',s,d*9.6,h,1.35,undefined,undefined,0,(r()-.5)*.3);else for(let i=0;i<4;i++)put('pneu',s,u,h+.12+i*.2,.72,.72,.72,Math.PI/2,0,giro())})}
  const cor=C('#fff');inst.forEach((a,i)=>{for(const k in a){const P=MP.ps[k]||PROTO[k];if(!P)continue;const n=a[k].length,t=[];for(let j=0;j<n;j++)t.push(.84+r()*.3);for(const[g,m,M]of P.o){const o=new T.InstancedMesh(g,m,n),Z=new T.Matrix4();a[k].forEach((x,j)=>{o.setMatrixAt(j,Z.multiplyMatrices(x,M));if(!m.isMeshBasicMaterial)o.setColorAt(j,cor.setRGB(t[j],t[j],t[j]))});
      const som=!!P.sombra&&k!=='capim';o.userData={som,ate:k==='capim'?2:/samambaia|moita|musgo|pneu/.test(k)?3:/paredao|montanha|face|ruina/.test(k)?9:6};o.receiveShadow=!m.isMeshBasicMaterial;o.computeBoundingSphere();chunks[i].add(o)}}});
  // água no fundo de cada vão
  for(let i=0;i<secs.length;i++)if(!solid(secs[i].type)){let j=i;while(j+1<secs.length&&!solid(secs[j+1].type))j++;const a=secs[i].s0-2,b=secs[j].s1+2;let m=1e9;for(let s=a;s<=b;s+=3)m=Math.min(m,by(s));const o=strip(a,b,[-30,-10,0,10,30],s=>m-(w===1?4.6:17)-by(s),()=>1,()=>[0,0],null,waterM)[0],u=o.geometry.attributes.uv;for(let k=0;k<u.count;k++)u.setXY(k,u.getX(k)/8,u.getY(k)/8);chunks[chunk((a+b)/2)].add(o);i=j}
  for(const p of L.ramps){const o=new T.Group(),n=Math.max(1,Math.round(p.w/3.3)),ww=p.w/n;for(let i=0;i<n;i++){const m=new T.Mesh(wedge(ww-.1,p.h,p.len),rampM);m.position.x=(i-(n-1)/2)*ww;m.castShadow=m.receiveShadow=true;o.add(m)}place(o,p.s,p.u,0);live.push({s:p.s,o})}
  for(const p of L.pads){const o=new T.Mesh(padG,padM);place(o,p.s,p.u,.06+prof(secAt(p.s),p.s,p.u));live.push({s:p.s,o})}
  for(const q of L.obs){const o=MAKE[q.kind](r,q);live.push({s:q.s,o,q});world.add(o);moveOb(q,o,0)}
  for(const q of L.itens){const o=itemG(q.tipo).clone();q.o=o;o.position.set(mx(q.s,q.u),by(q.s)+prof(secAt(q.s),q.s,q.u)+.95,mz(q.s,q.u));o.rotation.y=bend(q.s);world.add(o);live.push({s:q.s,o,item:q})}
  for(const q of L.stars){const o=new T.Mesh(q.anel?anelG:moedaG,cm.ouro);q.o=o;const h=q.h||prof(secAt(q.s),q.s,q.u);o.position.set(mx(q.s,q.u),by(q.s)+h+ALT,mz(q.s,q.u));o.castShadow=true;world.add(o);live.push({s:q.s,o,star:q})}
  portal(L.end,bannerM);if(L.race){const h=new T.Group(),g=new T.Mesh(new T.PlaneGeometry(11.6,1.5),checkB);g.rotation.x=-Math.PI/2;g.receiveShadow=true;h.add(g);place(h,33,0,.05);live.push({s:33,o:h})}
  trailReset()}
const ALT=.95;
const bannerM=mat('#fff',{map:faixaT,roughness:.6}),ck=check.clone();ck.repeat.set(4,.6);ck.needsUpdate=true;const checkB=mat('#fff',{map:ck,roughness:.8,polygonOffset:true,polygonOffsetFactor:-2,polygonOffsetUnits:-2});
// pórtico de treliça de aço
const trelG=(()=>{const g=new T.Group();return(L0,p)=>{for(const x of[-.28,.28])for(const z of[-.28,.28])mesh(B(.07,L0,.07),cm.steel,x,0,z,p);for(let y=-L0/2;y<L0/2-.3;y+=.56){for(const z of[-.28,.28]){const q=mesh(B(.035,.8,.035),cm.steel,0,y+.28,z,p);q.rotation.z=.78*(z>0?1:-1)}for(const x of[-.28,.28]){const q=mesh(B(.035,.8,.035),cm.steel,x,y+.28,0,p);q.rotation.x=.78*(x>0?1:-1)}}}})();
function portal(s,m){const f=new T.Group();for(const d of[-1,1]){const p=new T.Group();trelG(7.6,p);p.position.set(d*7.6,3.6,0);f.add(p);mesh(B(1.3,.3,1.3),concM,d*7.6,.1,0,f)}const t=new T.Group();trelG(15.2,t);t.rotation.z=Math.PI/2;t.position.y=7.1;f.add(t);mesh(B(13.4,1.68,.06),m,0,6,.34,f);const ln=mesh(new T.PlaneGeometry(11.6,2.4),checkB,0,.05,0,f);ln.rotation.x=-Math.PI/2;ln.castShadow=false;place(f,s,0,0);f.rotation.x=0;live.push({s,o:f});return f}
const slope=s=>Math.atan(ladeira(s)),bend=s=>-rumo(s);
function place(o,s,u,h){o.position.set(mx(s,u),by(s)+h,mz(s,u));o.rotation.set(slope(s),bend(s),0,'YXZ');world.add(o)}
function wedge(w,h,l){const g=new T.BufferGeometry(),a=w/2,v=[],uv=[],quad=(p,q)=>{const[A,B,D,E]=p;v.push(...A,...B,...D,...B,...E,...D);uv.push(...q[0],...q[1],...q[2],...q[1],...q[3],...q[2])},z=[[.02,.02],[.05,.02],[.02,.05],[.05,.05]];
  quad([[-a,.05,0],[a,.05,0],[-a,h,-l],[a,h,-l]],[[0,0],[1,0],[0,1],[1,1]]);quad([[-a,0,0],[a,0,0],[-a,.05,0],[a,.05,0]],z);quad([[a,0,-l],[-a,0,-l],[a,h,-l],[-a,h,-l]],z);quad([[a,0,0],[a,0,-l],[a,.05,0],[a,h,-l]],z);quad([[-a,0,-l],[-a,0,0],[-a,h,-l],[-a,.05,0]],z);
  g.setAttribute('position',new T.Float32BufferAttribute(v,3));g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));g.computeVertexNormals();g.userData.own=1;return g}
const rampM=mat('#fff',{map:chev,normalMap:normalDe(chev.image,1.2),roughness:.48,metalness:.55});
const padG=chaoG(2.9,4.2),padT=tex(256,384,(g,w,h)=>{g.clearRect(0,0,w,h);for(let i=0;i<3;i++){const y=24+i*118;g.fillStyle='rgba(70,205,255,.95)';g.beginPath();g.moveTo(40,y+74);g.lineTo(128,y);g.lineTo(216,y+74);g.lineTo(216,y+100);g.lineTo(128,y+28);g.lineTo(40,y+100);g.fill()}}),padM=new T.MeshBasicMaterial({map:padT,transparent:true,color:new T.Color(1.5,1.8,2.1),polygonOffset:true,polygonOffsetFactor:-2,polygonOffsetUnits:-2,depthWrite:false});
// moeda com borda e anel de ouro pequeno, na altura do carro
const moedaG=(()=>{const g=new T.LatheGeometry([[0,-.035],[.25,-.035],[.27,-.055],[.33,-.055],[.35,-.03],[.35,.03],[.33,.055],[.27,.055],[.25,.035],[0,.035]].map(p=>new T.Vector2(...p)),36);g.rotateX(Math.PI/2);return g})(),anelG=new T.TorusGeometry(.66,.058,16,56);
const itC={};function itemG(t){if(itC[t])return itC[t];const g=new T.Group(),em=(c,k=.35,me=.5)=>new T.MeshPhysicalMaterial({color:c,emissive:c,emissiveIntensity:k,roughness:.22,metalness:me,clearcoat:1,clearcoatRoughness:.05}),ext=(pts,m,d=.14)=>{const s=new T.Shape();pts.forEach((p,i)=>s[i?'lineTo':'moveTo'](...p));const e=new T.ExtrudeGeometry(s,{depth:d,bevelSize:.045,bevelThickness:.05,bevelSegments:4});e.translate(0,0,-d/2);return mesh(e,m,0,0,0,g)};const cor={raio:'#ffb400',nitro:'#1273ff',ima:'#e01818',escudo:'#12a86a'}[t];
  if(t==='raio')ext([[.12,.62],[-.34,-.06],[-.04,-.06],[-.16,-.62],[.34,.12],[.04,.12]],em(cor,.55,.7));
  if(t==='nitro'){const b=em(cor,.16,.75),k=new T.Group();k.rotation.z=.3;g.add(k);mesh(new T.CapsuleGeometry(.21,.56,10,28),b,0,-.08,0,k);mesh(CY(.085,.11,.16,18),cm.chrome,0,.47,0,k);mesh(B(.2,.07,.07),cm.chrome,.06,.58,0,k);mesh(CY(.06,.06,.05,14),cm.black,.17,.58,0,k).rotation.z=Math.PI/2;for(const y of[.14,-.3])mesh(CY(.216,.216,.035,28),cm.chrome,0,y,0,k);mesh(CY(.2145,.2145,.2,28),mat('#f4f4f2',{roughness:.4}),0,-.08,0,k)}
  if(t==='ima'){const a=em(cor,.2,.3);mesh(new T.TorusGeometry(.31,.125,18,34,Math.PI),a,0,.08,0,g);for(const x of[-.31,.31]){mesh(CY(.125,.125,.26,22),a,x,-.04,0,g);mesh(CY(.127,.127,.18,22),cm.chrome,x,-.25,0,g)}}
  if(t==='escudo'){ext([[0,.56],[.42,.4],[.4,-.08],[.22,-.4],[0,-.58],[-.22,-.4],[-.4,-.08],[-.42,.4]],cm.steel,.1);const q=ext([[0,.47],[.34,.34],[.33,-.06],[.18,-.33],[0,-.47],[-.18,-.33],[-.33,-.06],[-.34,.34]],em(cor,.3,.5),.2);ext([[.1,.24],[.24,.14],[-.02,-.26],[-.24,-.04],[-.12,.06],[-.03,-.04]],cm.chrome,.27)}
  g.traverse(o=>{if(o.isMesh)o.receiveShadow=false});const h=new T.Group();h.add(g);const d=new T.Mesh(new T.RingGeometry(.62,.7,48),new T.MeshBasicMaterial({color:C(cor).multiplyScalar(2.2),transparent:true,opacity:.9,side:T.DoubleSide,depthWrite:false}));d.rotation.x=-Math.PI/2;d.position.y=-.88;h.add(d);return itC[t]=h}
const bolha=new T.Mesh(new T.SphereGeometry(2,40,26),new T.ShaderMaterial({transparent:true,depthWrite:false,blending:T.AdditiveBlending,vertexShader:'varying float f;void main(){vec3 n=normalize(normalMatrix*normal);vec4 p=modelViewMatrix*vec4(position,1.);f=1.-abs(dot(n,normalize(-p.xyz)));gl_Position=projectionMatrix*p;}',fragmentShader:'varying float f;void main(){float a=pow(f,2.6)*.7+.02;gl_FragColor=vec4(vec3(.25,.95,.7)*a*1.2,a);}'}));bolha.visible=false;bolha.renderOrder=6;S.add(bolha);

/* ---------- obstáculos ---------- */
const poe=(k,h,p,x=0,y=0,z=0,ry=0,P=PROTO[k])=>{const g=new T.Group();for(const[a,m,M]of P.o){const q=new T.Mesh(a,m);q.applyMatrix4(M);q.castShadow=q.receiveShadow=true;g.add(q)}g.scale.setScalar(h);g.position.set(x,y,z);g.rotation.y=ry;p&&p.add(g);return g};
const bombM=mat('#26282c',{roughness:.38,metalness:.85}),bombR=mat('#200',{emissive:'#ff2408',emissiveIntensity:7}),spot=chaoG(4.4,4.4),spotM=glowM('#7a1206');
const MAKE={
  bomb(){const o=new T.Group();mesh(CY(.62,.72,.3,28),bombM,0,.15,0,o);const g=new T.Group();g.position.y=.42;mesh(new T.SphereGeometry(.42,24,14,0,TAU,0,1.6),bombM,0,-.12,0,g);mesh(new T.SphereGeometry(.13,14,10),bombR,0,.32,0,g);for(let i=0;i<6;i++){const a=i*TAU/6;mesh(CY(.03,.03,.2,8),cm.steel,Math.cos(a)*.56,-.06,Math.sin(a)*.56,o).position.y=.38}o.add(g);const q=new T.Mesh(spot,spotM);q.position.y=.08;o.add(q);o.userData.p=g;return o},
  barrel(r,q){const o=new T.Group(),k=r()<.5?'barril':'tambor';if(q.amp){const a=new T.Group(),b=poe(k,2.3,a,0,0,0);b.position.y=-1.15;const c=new T.Group();c.rotation.z=Math.PI/2;c.add(a);const d=new T.Group();d.add(c);d.position.y=.78;o.add(d);o.userData.roll=d;o.userData.gira=a}else{poe(k,1.3,o,-.5,0,.3,1);poe(k==='barril'?'tambor':'barril',1.3,o,.52,0,.1,2);poe(k,1.3,o,0,0,-.62,4);if(r()<.5)poe(k,1.25,o,0,1.3,-.1,5)}return o},
  block(r){const o=new T.Group();poe('mureta',1.2,o,0,0,0,(r()-.5)*.25);return o},
  barrier(){const o=new T.Group();poe('placa',1.55,o,0,0,0,0);return o},
  sign(){const o=new T.Group();for(const x of[-1,0,1])poe('cone',1.2,o,x,0,0,x);return o},
  rock(r){const o=new T.Group(),P=PM[L.w].ps.pedra2||PROTO.pedra1,h=1.75,k=poe('pedra1',h,o,0,-.25,0,r()*TAU,P),w=Math.max(P.w,P.d)*h,e=2.9/w;k.scale.set(h*e,h,h*e);return o},
  heli(r,q){const o=new T.Group(),h=new T.Group(),k=2;h.position.y=1.55;o.add(h);const b=new T.Group();b.rotation.y=Math.PI/2;h.add(b);poe('helicoptero',k,b,0,-.95,0);const rt=new T.Group();rt.position.set(.1*k,-.95+k*.97,0);poe('heliR',.5,rt,0,-.2,0);b.add(rt);h.rotation.y=q.u<0?2.2:-2.2;h.scale.setScalar(.95);o.userData={rot:rt,h};return o}};
function moveOb(q,o,dt){const u=obU(q,G.t),d=o.userData;
  if(q.hit){const e=G.t-q.hit;if(e>1.6){o.visible=false;return}const t=rumo(q.s),c=Math.cos(t),n=Math.sin(t);o.position.x+=(q.dir*13*c+22*n)*dt;o.position.y+=(11-24*e)*dt;o.position.z+=(q.dir*13*n-22*c)*dt;o.rotation.x-=7*dt;o.rotation.z-=q.dir*6*dt}
  else{const h=prof(secAt(q.s),q.s,u);o.position.set(mx(q.s,u),by(q.s)+(q.kind==='heli'?0:h),mz(q.s,u));o.rotation.set(0,bend(q.s),0);
    if(d.roll){const k=Math.atan2(prof(secAt(q.s),q.s,u+.4)-prof(secAt(q.s),q.s,u-.4),.8);o.rotation.z=k;d.roll.rotation.y=Math.PI/2;d.gira.rotation.y=(u-q.u)*1.28}}
  if(q.born&&!q.hit){const e=G.t-q.born;o.position.y+=Math.max(0,2.2-e*7);d.p.scale.setScalar(1+.06*Math.sin(G.t*14))}
  if(d.rot){d.rot.rotation.y+=dt*27;d.h.position.y=1.55+Math.sin(G.t*2.4+q.ph)*.14;d.h.rotation.z=q.hit?0:-Math.cos(G.t*q.w*2+q.ph)*.13}}

/* ---------- marcas de pneu, partículas e clima ---------- */
const TN=80,trP=new Float32Array(TN*12),trC=new Float32Array(TN*16),trG=new T.BufferGeometry();let trail=[];
trG.setAttribute('position',new T.BufferAttribute(trP,3));trG.setAttribute('color',new T.BufferAttribute(trC,4));{const ix=[];for(let i=0;i<TN-1;i++)for(const k of[0,2]){const a=i*4+k;ix.push(a,a+4,a+1,a+1,a+4,a+5)}trG.setIndex(ix)}
const trM=new T.Mesh(trG,new T.MeshBasicMaterial({vertexColors:true,transparent:true,depthWrite:false,side:T.DoubleSide,polygonOffset:true,polygonOffsetFactor:-2,polygonOffsetUnits:-2}));trM.frustumCulled=false;S.add(trM);
function trailReset(){trail=[]}
function trailStep(){const on=!G.air&&!G.ramp&&!G.falling,l=trail[0];if(!l||G.s-l.s>.5||G.s<l.s){if(l&&G.s<l.s)trail=[];const q={s:G.s,on,p:[]};for(const o of[-.98,-.64,.64,.98]){const u=G.u+o,g=on?ground(G.s,u):null;q.p.push(mx(G.s,u),(g??G.y)+.035,mz(G.s,u))}trail.unshift(q);if(trail.length>TN)trail.pop()}
  for(let i=0;i<TN;i++){const q=trail[Math.min(i,trail.length-1)];for(let j=0;j<4;j++){const a=i*4+j;trP[a*3]=q.p[j*3];trP[a*3+1]=q.p[j*3+1];trP[a*3+2]=q.p[j*3+2];trC[a*4]=.03;trC[a*4+1]=.02;trC[a*4+2]=.015;trC[a*4+3]=q.on&&i<trail.length?.3*(1-i/TN):0}}
  trG.attributes.position.needsUpdate=trG.attributes.color.needsUpdate=true}
const PN=240,pP=new Float32Array(PN*3),pC=new Float32Array(PN*4),pS=new Float32Array(PN),pG=new T.BufferGeometry(),parts=[...Array(PN)].map(()=>({l:0,v:[0,0,0],c:new T.Color()}));let pi=0;
pG.setAttribute('position',new T.BufferAttribute(pP,3));pG.setAttribute('col',new T.BufferAttribute(pC,4));pG.setAttribute('sz',new T.BufferAttribute(pS,1));
const pM=new T.ShaderMaterial({uniforms:{h:{value:800},t:{value:glow}},transparent:true,depthWrite:false,vertexShader:'attribute vec4 col;attribute float sz;uniform float h;varying vec4 c;void main(){c=col;vec4 m=modelViewMatrix*vec4(position,1.);gl_Position=projectionMatrix*m;gl_PointSize=min(sz*h/max(.5,-m.z),h*.5);}',fragmentShader:'uniform sampler2D t;varying vec4 c;void main(){gl_FragColor=vec4(c.rgb,c.a*texture2D(t,gl_PointCoord).a);\n#include <tonemapping_fragment>\n#include <colorspace_fragment>\n}'});
const pts=new T.Points(pG,pM);pts.frustumCulled=false;S.add(pts);
let dirC=1,dirS=0; // direção da pista onde o carro está: as velocidades das partículas são dadas em relação a ela
function puff(x,y,z,c,o={}){const i=pi=(pi+1)%PN,p=parts[i];p.c.set(c);if(o.hot)p.c.multiplyScalar(o.hot);pP[i*3]=x;pP[i*3+1]=y;pP[i*3+2]=z;p.l=p.L=o.l||.6;p.z=o.z||.5;p.gr=o.gr??2.4;p.a=o.a??.4;const v=o.v||[(Math.random()-.5)*2,1+Math.random(),0];p.v=[v[0]*dirC-v[2]*dirS,v[1],v[0]*dirS+v[2]*dirC];p.g=o.g||0}
function partStep(dt){for(let i=0;i<PN;i++){const p=parts[i];if(p.l<=0){pC[i*4+3]=0;pS[i]=0;continue}p.l-=dt;p.v[1]-=p.g*dt;for(let k=0;k<3;k++)pP[i*3+k]+=p.v[k]*dt;const q=1-p.l/p.L;pS[i]=p.z+p.gr*q;pC[i*4]=p.c.r;pC[i*4+1]=p.c.g;pC[i*4+2]=p.c.b;pC[i*4+3]=Math.max(0,p.a*(1-q))}for(const k of['position','col','sz'])pG.attributes[k].needsUpdate=true}
const burst=(n,cols,pow,hot=1,m=me)=>{const q=m.root.position;for(let i=0;i<n;i++)puff(q.x,q.y+.8,q.z,cols[i%cols.length],{l:.9,z:.2,gr:0,a:1,g:14,hot,v:[(Math.random()-.5)*pow,Math.random()*pow*.9+2,-G.speed*.7+(Math.random()-.5)*pow]})};
// clima: poeira no ar, neve ou chuva em volta da câmera
// [cor, quantidade, tamanho, vento, força, risco de chuva]
const AIR=[['#d8ccb0',160,.03,[.4,-.15,0],.4,0],['#d5dcc8',140,.03,[.3,-.4,0],.4,0],['#ffe2a8',220,.035,[.2,-.2,0],.6,0],['#e8c49a',260,.035,[2.2,-.1,.4],.45,0],['#ffffff',1000,.07,[1.4,-2.8,0],.9,0],['#8d9cc4',700,0,[.6,-26,0],.16,1]];
const AR={chuva:['#c3cfdd',leve?1500:2400,0,[3,-31,0],.3,1.25],neblina:['#e9edf0',26,15,[1.1,0,.3],.055,0],areia:['#e3b67c',leve?1400:2200,.055,[17,-.5,2],.75,0],nevasca:['#ffffff',leve?1900:3000,.075,[9,-4.5,1.5],.95,0]};
let air=null,tunK=0,raioT=6,raioF=0;
function weather(){if(air){S.remove(air);air.geometry.dispose();air.material.dispose()}const [c,n,z,v,a,rain]=AR[L.clima]||AIR[L.w],p=[],e=[],fofo=z>1;for(let i=0;i<n;i++){const q=[Math.random()*46,Math.random()*22,Math.random()*46];for(let k=0;k<=(rain?1:0);k++){p.push(...q);e.push(k)}}
  const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.setAttribute('e',new T.Float32BufferAttribute(e,1));
  const m=new T.ShaderMaterial({uniforms:{t:{value:0},c:{value:C(c)},v:{value:new T.Vector3(...v)},k:{value:new T.Vector3()},h:{value:800},z:{value:z},a:{value:a},m:{value:glow}},transparent:true,depthWrite:false,vertexShader:`uniform float t,h,z;uniform vec3 v,k;attribute float e;varying float f;void main(){vec3 b=vec3(46.,22.,46.);vec3 o=k-vec3(23.,${fofo?'5.':'9.'},23.);vec3 p=mod(position+v*t-o,b)+o;${rain?`p.y+=e*${rain.toFixed(2)}*.8;p.x-=e*${(v[0]*.03*rain).toFixed(3)};`:'p.x+=sin(t*1.3+position.z*3.)*.25;'}vec4 m=viewMatrix*vec4(p,1.);gl_Position=projectionMatrix*m;gl_PointSize=min(z*h/max(.6,-m.z),h*.9);f=smoothstep(43.,20.,-m.z)*smoothstep(${fofo?'4.,14.':'.8,3.'},-m.z);}`,fragmentShader:`uniform vec3 c;uniform float a;uniform sampler2D m;varying float f;void main(){${rain?'float d=1.;':fofo?'float d=texture2D(m,gl_PointCoord).a;':'float d=smoothstep(.5,.1,length(gl_PointCoord-.5));'}gl_FragColor=vec4(c,a*f*d);\n#include <tonemapping_fragment>\n#include <colorspace_fragment>\n}`});
  m.userData.a=a;air=new(rain?T.LineSegments:T.Points)(g,m);air.frustumCulled=false;S.add(air)}
// poeira levantada pelos pneus: água na chuva, neve, areia
const poOf=()=>L.clima==='chuva'?'#b6c2cd':DUST[L.w];

/* ---------- carros em cena ---------- */
let me=null,rivals=[],meN=0;
const label=txt=>{const t=tex(256,64,g=>{g.font='700 36px "Barlow Condensed",sans-serif';g.textAlign='center';g.textBaseline='middle';g.lineWidth=7;g.strokeStyle='rgba(8,10,12,.75)';g.strokeText(txt,128,32);g.fillStyle='#fff';g.fillText(txt,128,32)}),s=new T.Sprite(new T.SpriteMaterial({map:t,transparent:true,depthWrite:false,fog:false,toneMapped:false}));s.scale.set(2.6,.65,1);s.position.y=2.5;s.renderOrder=7;return s};
const myCfg=()=>({...montado(),cheio:1});
const ajustaBolha=()=>bolha.scale.set(me.wid*.36,me.alt*.44,me.len*.31);
async function setMe(){const n=++meN,c=myCfg();await carregaCarro(c);if(n!==meN)return;const par=me&&me.root.parent;if(me)me.free();me=makeCar(c);(par||S).add(me.root);ajustaBolha()}
function addObs(q){const o=MAKE[q.kind](Math.random,q);world.add(o);live.push({s:q.s,o,q});moveOb(q,o,0)}
// os modelos já foram carregados por pronto()
function setRivals(list){for(const r of rivals)r.free();rivals=list?list.map(q=>{const m=makeCar(Object.assign({mundo:L.w},q));S.add(m.root);m.tag=label(q.name);m.root.add(m.tag);return m}):[]}

/* ---------- câmera e quadro ---------- */
let shake=0,snap=true,camY=0,camU=0,frames=0,introK=1,cine=null,camF=50;const PV=new T.Vector3(),FR=new T.Vector3();
function luzEm(x,y,z,d){const A=AMB[L.w];sun.target.position.set(x,y,z);sun.position.set(...A.sol).normalize().multiplyScalar(d).add(sun.target.position)}
// ponto ao lado de um lugar da pista: x para a direita, z para trás
const ponto=(v,s,u,y,x=0,z=0)=>{const t=rumo(s),c=Math.cos(t),n=Math.sin(t);return v.set(mx(s,u)+x*c-z*n,y,mz(s,u)+x*n+z*c)};
const carroDe=c=>c.me?me:rivals[RV.indexOf(c)];
// câmera de cinema: apresenta cada carro na largada e os três primeiros na chegada
function filma(port){const q=cine,c=q.lista[q.i],k=clamp(q.t/q.dur,0,1),e=k*k*(3-2*k),l=(c.u>=0?1:-1);
  if(q.tipo==='larga'){const m=carroDe(c),f=(port?1.45:1)*(c.boss?1.35:1),P=[[3.1,1.05,-5.4,2.1,.9,-4.3],[4.5,.75,-2.6,4.2,1.1,1.6],[1.2,.7,-5.6,-.6,1.5,-5.1],[3.4,1.9,4.9,4,1.1,2.2]][c.me?0:q.i%3];
    ponto(cam.position,c.s,c.u,c.y+lerp(P[1],P[4],e)*(port?1.15:1),l*lerp(P[0],P[3],e)*f,lerp(P[2],P[5],e)*f);ponto(FR,c.s,c.u,c.y+(port?.25:.55)+(m?m.alt*.12:0));cam.lookAt(FR);return port?50:42}
  const s=c.cs,y=by(L.end+8),P=[[4.3,1,7],[-4.2,.65,7.6],[4,1.7,8]][q.i%3];ponto(cam.position,L.end+P[2]+(port?1:0),P[0]*(port?.75:1),y+P[1]);ponto(FR,s,c.cu||0,by(s)+(port?.5:.8));cam.lookAt(FR);return port?58:44}
function draw(dt){
  const fimC=cine&&cine.tipo==='chega',s=fimC?L.end-26:G.s,W=WORLDS[L.w],k7=snap?1:1-Math.exp(-dt*7),port=cam.aspect<.8;
  {const t=rumo(G.s);dirC=Math.cos(t);dirS=Math.sin(t)}
  const yawOf=c=>bend(c.s)-Math.atan2(c.uv,Math.max(14,c.speed))*.75;
  if(fimC){me.root.visible=false;for(const m of rivals)m.root.visible=false;const c=cine.lista[cine.i],m=carroDe(c),k=clamp(cine.t/cine.dur,0,1);c.cs=L.end+lerp(-15,3.6,1-Math.pow(1-k,1.7));c.cu=[0,-1.6,1.6][cine.i%3];if(m){poseCar(m,{...c,s:c.cs,u:c.cu,y:ground(c.cs,c.cu)??by(c.cs),speed:20,uv:0,air:false,falling:0,dead:0,boost:false,pitch:slope(c.cs),roll:0,slow:0,inv:0},dt,bend(c.cs));m.root.visible=true;if(m.tag)m.tag.visible=false}}
  else{poseCar(me,G,dt,yawOf(G));me.root.visible=!(G.inv>0&&G.state!=='over'&&Math.sin(G.t*38)>.35);
  rivals.forEach((m,i)=>{const c=RV[i];if(!c||c.fora){m.root.visible=false;return}const d=c.s-s;m.root.visible=(d>-5.5||!!cine)&&d<190&&!(c.inv>0&&Math.sin(G.t*38)>.35);if(!m.root.visible)return;poseCar(m,c,dt,yawOf(c));m.tag.visible=!cine&&!c.boss&&d>2.5&&d<60;const z=clamp(d/16,.8,2.6);m.tag.scale.set(2.3*z,.575*z,1);m.tag.position.y=m.alt+.5+z*.3;if(c.boss&&c.cansado&&frames%3===0){const p=m.root.position;puff(p.x+(Math.random()-.5)*1.5,p.y+2.2,p.z+1,'#c9c9cb',{a:.5,z:.8,l:1,v:[Math.random()-.5,2.5,-c.speed*.5]})}
    if(!c.air&&c.speed>12&&frames%4===i%4&&d<60){ponto(PV,c.s,c.u,c.y+.15,0,m.len*.45);puff(PV.x,PV.y,PV.z,poOf(),{a:L.clima==='chuva'?.3:.2,z:.5,l:.8,v:[(i%2-.5)*2,.8,-c.speed*.6]})}})}
  const D=(port?8.8:7.2)+me.len*.12,H=(port?3.7:2.75)+me.alt*.16;camY+=((G.falling?camY:lerp(by(s),G.y,.75))-camY)*k7;camU+=(G.u*.8-camU)*(snap?1:1-Math.exp(-dt*8));
  const sb=s-D;shake=Math.max(0,shake-dt*1.5);const sh=shake*shake*2+(G.boost&&!calm?.03:0);let f;
  if(cine){cam.up.set(0,1,0);f=filma(port)}else{
  // em ladeira a câmera acompanha a subida para não entrar no chão
  const ya=camY+H+Math.max(0,by(sb)-by(s))*.9;cam.position.set(mx(sb,camU)+(Math.random()-.5)*sh,ya+(Math.random()-.5)*sh,mz(sb,camU));
  const e0=introK<1&&!calm?introK:1,e=1-Math.pow(1-e0,3);if(e0<1){const a=lerp(2.5,0,e),d=lerp(6.6,D,e);ponto(PV,s,lerp(G.u,camU,e),camY+lerp(.95,H,e),Math.sin(a)*d,Math.cos(a)*d);cam.position.lerpVectors(PV,cam.position,e)}
  const rl=calm?0:-Math.sin(G.roll*.25+G.uv*.0016+curvaDe(s)*G.speed*.045);cam.up.set(rl*dirC,1,rl*dirS);
  const e2=e0<1?sm(.2,1,e0):1,la=s+10*e2;cam.lookAt(mx(la,lerp(G.u,camU*.9,e2)),camY+lerp(.6,port?.35:.8,e2)+(by(la)-by(s))*.55*e2,mz(la,lerp(G.u,camU*.9,e2)));
  f=(port?62:50)+(calm?0:clamp((G.speed-20)*.35+G.kick*26+(G.boost?8:0),0,20))}
  if(Math.abs(cam.fov-f)>.05){cam.fov=snap||cine?f:lerp(cam.fov,f,Math.min(1,dt*4));cam.updateProjectionMatrix()}snap=false;
  skyO.position.copy(cam.position);{const a=cine?fimC?L.end:cine.lista[cine.i].s:s+15;luzEm(mx(a,0),by(a),mz(a,0),95)}
  // dentro do túnel: menos sol no carro, farol aceso e nada de chuva
  const tn=secAt(Math.max(0,cine?s:s-2)),alvoT=tn.type==='tunel'?1:0;tunK+=(alvoT-tunK)*Math.min(1,dt*5);if(!dt)tunK=alvoT;
  raioF=Math.max(0,raioF-dt*5);if(L.clima==='chuva'&&!calm&&(raioT-=dt)<0){raioT=5+Math.random()*9;raioF=1;trovao(.5+Math.random()*1.6)}
  const rl2=raioF>0?(raioF>.55||raioF<.3?raioF:.15)*(1-tunK):0;head.intensity=Math.max(baseL.farol,tunK*200);fill.intensity=W.night?26:tunK*16;sun.intensity=baseL.sol*(1-.35*tunK)+rl2*5;skyU.k.value=baseL.ceu*(1+rl2*7);R.toneMappingExposure=baseL.exp;meiaLuz(tunK);
  if(head.intensity){ponto(fill.position,s,G.u,G.y+3.6,1.5,4.5);ponto(head.position,s,G.u,G.y+1,0,-1.9);ponto(head.target.position,s+24,G.u,by(s+24)-1+(G.y-by(s))*.5)}
  const c0=Math.max(0,s/CH|0);chunks.forEach((c,i)=>{const d=i-c0;c.visible=c.userData.s<s+S.fog.far+10&&(c.userData.s+CH>s-14||!!cine&&c.userData.s+CH>s-90);if(c.visible)for(const m of c.children){const u=m.userData;if(u.ate){m.visible=d<(tier>2?u.ate*.6:u.ate);m.castShadow=u.som&&d<(leve?1:2)&&c.userData.s<s+70}}});
  for(const l of live){const d=l.s-s;l.o.visible=d<170&&d>-10&&!(l.star&&l.star.got)&&!(l.item&&l.item.got)&&!(l.q&&l.q.hit&&G.t-l.q.hit>1.6);if(l.o.visible){if(l.star){const q=l.star;l.o.rotation.y=bend(q.s)+(q.anel?Math.sin(G.t*2+l.s*.1)*.3:G.t*2.6+l.s*.2);if(q.mv)l.o.position.set(mx(q.s,q.u),by(q.s)+q.h+ALT,mz(q.s,q.u))}else if(l.item){l.o.children[0].rotation.y=G.t*2+l.s;l.o.children[0].position.y=Math.sin(G.t*3+l.s)*.07}else if(l.q)moveOb(l.q,l.o,dt)}}
  aguaN.offset.y+=dt*.12;wind.value=G.t;trailStep();
  const q=me.root.position,zt=me.len*.46,chu=L.clima==='chuva';if(!cine&&!G.air&&G.speed>12&&!G.falling)for(const e of[-.8,.8])if((frames+(e>0))%2===0){ponto(PV,G.s,G.u,G.y+.1,e,zt);puff(PV.x,PV.y,PV.z,poOf(),{a:chu?.22:.13,z:.35,l:.8,gr:chu?3.4:2.8,v:[e*1.5,chu?1.9:.8,-G.speed*.55]})}
  // pingos batendo no chão; fumaça de pneu na freada e na curva forte
  if(chu&&tunK<.5&&dt)for(let i=0;i<(leve?2:4);i++){const a=s+3+Math.random()*26,u=(Math.random()-.5)*14,g=ground(a,u);if(g!=null)puff(mx(a,u),g+.05,mz(a,u),'#dfe8f0',{a:.5,z:.05,gr:.35,l:.16,v:[0,.5,0]})}
  if(G.state==='play'&&!G.air&&(G.freio&&G.speed>L.v*.45||Math.abs(G.uv)>13)&&frames%2){const e=frames%4<2?.75:-.75;ponto(PV,G.s,G.u,G.y+.12,e,zt-.5);puff(PV.x,PV.y,PV.z,chu||L.w===4?'#e8eef4':L.w===0||L.w===5?'#b9b9ba':DUST[L.w],{a:.3,z:.4,l:.7,gr:3,v:[e,1.1,-G.speed*.3]})}
  bolha.visible=G.escudo&&me.root.visible&&!cine;if(bolha.visible)bolha.position.set(q.x,q.y+me.alt*.45,q.z);
  if(G.ima>0&&frames%3===0){const a=G.t*9;ponto(PV,G.s,G.u,q.y+.7+Math.sin(a)*.4,Math.cos(a)*1.4,-1);puff(PV.x,PV.y,PV.z,'#ff5a4a',{a:.9,z:.12,gr:0,l:.3,hot:2,v:[-Math.cos(a)*4,0,-G.speed*.9]})}
  if((G.boost||G.kick>.3)&&frames%2&&!cine){ponto(PV,G.s,G.u,G.y+.4,(Math.random()-.5)*.6,zt+.5);puff(PV.x,PV.y,PV.z,Math.random()<.5?'#ff8a2a':'#6fa4ff',{a:.7,z:.16,gr:.2,l:.25,hot:3,v:[(Math.random()-.5)*2,Math.random(),-G.speed*.4]})}
  partStep(dt);pM.uniforms.h.value=innerHeight*px/(2*Math.tan(cam.fov*Math.PI/360));if(air){const u=air.material.uniforms;u.t.value=G.t;cam.getWorldDirection(FR);u.k.value.copy(cam.position).addScaledVector(FR,17);u.k.value.y=cam.position.y;u.h.value=pM.uniforms.h.value;u.a.value=air.material.userData.a*(1-tunK);air.visible=tunK<.98}
  cam.updateMatrixWorld();PV.set(q.x,q.y+.6,q.z).project(cam);post.car.set(PV.x*.5+.5,PV.y*.5+.5);post.b=calm||cine||G.state==='grid'?0:(clamp((G.speed-14)/50,0,.3)*.45+(G.boost?.13:0)+G.kick*.15)*(port?.4:.24);
  post.draw(S,cam,G.t,W.night)}
