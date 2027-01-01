// Carregamento de modelos e fotos, luz medida de lugares reais, materiais e acabamento da imagem.
const T=window.THREE,$=i=>document.getElementById(i),TAU=Math.PI*2,calm=matchMedia('(prefers-reduced-motion:reduce)').matches;
const leve=matchMedia('(pointer:coarse)').matches; // celular: começa com menos sombra e menos mato
const R=new T.WebGLRenderer({canvas:$('c'),antialias:false,powerPreference:'high-performance'});
R.toneMapping=T.ACESFilmicToneMapping;R.shadowMap.enabled=true;R.shadowMap.type=T.PCFSoftShadowMap;
const C=h=>new T.Color(h),mat=(c,o={})=>new T.MeshStandardMaterial(Object.assign({color:c,roughness:.8},o));
const wind={value:0};

/* ---------- leitura de arquivos ---------- */
// faz o leitor de modelos abrir as texturas como imagem comum: a página não permite ler blobs
try{self.createImageBitmap=undefined}catch(e){}
const TLd=new T.TextureLoader(),GLd=new T.GLTFLoader(),guarda=new Map(),carga={n:0,ok:0};
const conta=p=>{carga.n++;passoCarga();return p.then(x=>{carga.ok++;passoCarga();return x},e=>{carga.ok++;passoCarga();throw e})};
const uma=(k,f)=>{let p=guarda.get(k);if(!p){p=conta(f().catch(()=>new Promise(r=>setTimeout(r,900)).then(f)));p.catch(()=>guarda.delete(k));guarda.set(k,p)}return p};
function passoCarga(){const b=$('barra');if(b)b.style.transform='scaleX('+(carga.n?carga.ok/carga.n:0)+')'}
const foto=(f,srgb,rep=true)=>uma('t/'+f,()=>TLd.loadAsync('t/'+f).then(t=>{t.colorSpace=srgb?T.SRGBColorSpace:T.NoColorSpace;if(rep){t.wrapS=t.wrapT=T.RepeatWrapping;t.anisotropy=Math.min(8,R.capabilities.getMaxAnisotropy())}return t}));
// os modelos vão dentro de arquivos .js, que abrem para qualquer visitante do link
const chegou={};self.modelo=(f,b)=>{chegou[f]=b};
const gltf=f=>uma(f,()=>new Promise((ok,no)=>{const s=document.createElement('script');s.src=f+'.js';s.onload=()=>{s.remove();const b=chegou[f];delete chegou[f];b?ok(b):no(new Error(f))};s.onerror=()=>{s.remove();no(new Error(f))};document.head.append(s)}).then(b=>{const t=atob(b),u=new Uint8Array(t.length);for(let i=0;i<t.length;i++)u[i]=t.charCodeAt(i);return GLd.parseAsync(u.buffer,'')}));
// as posições vêm comprimidas em inteiros; abre em decimais antes de mover
const solta=g=>{g=g.clone();for(const k of['position','normal','tangent']){const a=g.attributes[k];if(!a)continue;const n=a.itemSize,f=new Float32Array(a.count*n);for(let i=0;i<a.count;i++)for(let j=0;j<n;j++)f[i*n+j]=a[['getX','getY','getZ','getW'][j]](i);g.setAttribute(k,new T.BufferAttribute(f,n))}return g};
// peça de cenário com base no chão e altura 1
function peca(sc,fx){sc.updateMatrixWorld(true);const b=new T.Box3().setFromObject(sc),h=b.max.y-b.min.y,c=b.getCenter(new T.Vector3()),M=new T.Matrix4().makeScale(1/h,1/h,1/h).multiply(new T.Matrix4().makeTranslation(-c.x,-b.min.y,-c.z)),o=[];
  sc.traverse(m=>{if(!m.isMesh)return;let k=m.material;if(k.transparent||k.alphaTest){k.transparent=false;k.alphaTest=.3;k.side=T.DoubleSide;k.depthWrite=true;k.userData.folha=1}k.envMapIntensity=.9;if(fx&&!k.userData.fx){k.userData.fx=1;k=fx(k)||k}o.push([m.geometry,k,M.clone().multiply(m.matrixWorld)])});return{o,sombra:1,w:(b.max.x-b.min.x)/h,d:(b.max.z-b.min.z)/h}}

/* ---------- texturas desenhadas ---------- */
const tex=(w,h,f,lin)=>{const c=document.createElement('canvas');c.width=w;c.height=h;f(c.getContext('2d'),w,h);const t=new T.CanvasTexture(c);t.colorSpace=lin?T.NoColorSpace:T.SRGBColorSpace;t.wrapS=t.wrapT=T.RepeatWrapping;t.anisotropy=4;return t};
const glow=tex(64,64,(g,w)=>{const q=g.createRadialGradient(32,32,0,32,32,32);q.addColorStop(0,'rgba(255,255,255,1)');q.addColorStop(.35,'rgba(255,255,255,.5)');q.addColorStop(1,'rgba(255,255,255,0)');g.fillStyle=q;g.fillRect(0,0,w,w)});
const sujo=(g,w,h,n,cor,a)=>{const r=rng(n);for(let i=0;i<n;i++){g.fillStyle=`rgba(${cor},${r()*a})`;const s=r()*r()*26+1;g.beginPath();g.ellipse(r()*w,r()*h,s,s*(.3+r()*.7),r()*3,0,7);g.fill()}};
const chev=tex(512,1024,(g,w,h)=>{g.fillStyle='#3b3d40';g.fillRect(0,0,w,h);sujo(g,w,h,260,'20,18,16',.35);g.fillStyle='#d99a12';for(let i=0;i<4;i++){const y=60+i*250;g.beginPath();g.moveTo(50,y+150);g.lineTo(256,y);g.lineTo(462,y+150);g.lineTo(462,y+230);g.lineTo(256,y+80);g.lineTo(50,y+230);g.fill()}sujo(g,w,h,420,'45,42,40',.55);g.fillStyle='#8d9196';g.fillRect(0,0,14,h);g.fillRect(w-14,0,14,h)});
const check=tex(256,256,(g,w)=>{for(let y=0;y<8;y++)for(let x=0;x<8;x++){g.fillStyle=(x+y)%2?'#17181a':'#e9e7e1';g.fillRect(x*32,y*32,32,32)}sujo(g,w,w,90,'90,80,70',.25)});
const faixaT=tex(2048,256,(g,w,h)=>{g.fillStyle='#0d0f12';g.fillRect(0,0,w,h);g.fillStyle='#ffb21a';g.fillRect(0,0,w,10);g.fillRect(0,h-10,w,10);g.fillStyle='#fff';g.font='italic 800 168px "Barlow Condensed",sans-serif';g.textAlign='center';g.textBaseline='middle';g.fillText('CHEGADA',w/2,h/2+8);for(const x0 of[0,w-512])for(let y=0;y<5;y++)for(let x=0;x<10;x++){g.fillStyle=(x+y)%2?'#111':'#f2f2ef';g.fillRect(x0+x*51.2,14+y*45.6,51.2,45.6)}});
const ruido=tex(256,256,(g,w,h)=>{const d=g.createImageData(w,h),r=rng(7),o=[];for(let k=0;k<5;k++){const n=4<<k,a=[...Array(n*n)].map(r);o.push((x,y)=>{const u=x/w*n,v=y/h*n,i=u|0,j=v|0,f=sm(0,1,u-i),e=sm(0,1,v-j),q=(a0,b0)=>a[(b0%n)*n+a0%n];return lerp(lerp(q(i,j),q(i+1,j),f),lerp(q(i,j+1),q(i+1,j+1),f),e)})}for(let y=0;y<h;y++)for(let x=0;x<w;x++){let v=0,s=0;o.forEach((f,k)=>{const q=.5**k;v+=f(x,y)*q;s+=q});v=v/s*255;const i=(y*w+x)*4;d.data[i]=d.data[i+1]=d.data[i+2]=v;d.data[i+3]=255}g.putImageData(d,0,0)},1);
const normalDe=(img,k)=>{const w=img.width,h=img.height,c=document.createElement('canvas');c.width=w;c.height=h;const g=c.getContext('2d');g.drawImage(img,0,0);const s=g.getImageData(0,0,w,h).data,o=g.createImageData(w,h),q=(x,y)=>s[(((y+h)%h)*w+(x+w)%w)*4]/255;for(let y=0;y<h;y++)for(let x=0;x<w;x++){const a=(q(x-1,y)-q(x+1,y))*k,b=(q(x,y+1)-q(x,y-1))*k,l=Math.hypot(a,b,1),i=(y*w+x)*4;o.data[i]=(a/l*.5+.5)*255;o.data[i+1]=(b/l*.5+.5)*255;o.data[i+2]=(1/l*.5+.5)*255;o.data[i+3]=255}g.putImageData(o,0,0);const t=new T.CanvasTexture(c);t.wrapS=t.wrapT=T.RepeatWrapping;return t};
const aguaN=normalDe(ruido.image,5);
const tabuaT=tex(512,512,(g,w,h)=>{const r=rng(3);for(let i=0;i<8;i++){const v=58+r()*34;g.fillStyle=`rgb(${v*1.15|0},${v*.95|0},${v*.78|0})`;g.fillRect(0,i*64,w,64);for(let k=0;k<70;k++){g.fillStyle=`rgba(${r()<.5?'18,13,9':'150,130,108'},${r()*.22})`;g.fillRect(r()*w-60,i*64+r()*62,60+r()*260,1+r()*1.6)}g.fillStyle='rgba(6,4,3,.95)';g.fillRect(0,i*64,w,5);for(const x of[38,474]){g.fillStyle='rgba(20,18,17,.9)';g.beginPath();g.arc(x,i*64+34,5,0,7);g.fill()}}}),tabuaN=normalDe(tabuaT.image,2.2);

/* ---------- mundos ---------- */
// luz e chão de cada mundo; ceu/env multiplicam a foto do céu, sol é a direção da luz
const AMB=[
 {ceu:.72,env:.85,sol:[.79,.66,.57],cor:'#ffe2bd',i:4.3,fog:[.36,.37,.37],near:60,far:360,exp:1.02,pista:'asf0',chao:'ch0',tubo:'conc',penha:'rocha',faixa:.8,cru:[1,1,1],rel:3,
  pc:[1.02,.95,.85],tc:[1.55,1.65,1.75],pecas:['predio1','ruina3','ruina4','ruina5','arv1','arv2','carrovelho','musgo','mureta2','pneu'],grama:['#77742f',.5,700]},
 {ceu:.8,env:1.05,sol:[.6,1.1,.5],cor:'#f4f6ea',i:2.1,fog:[.44,.47,.44],near:22,far:210,exp:1.05,pista:'lama1',chao:'ch1',tubo:'lama1',penha:'musgo',faixa:0,cru:[.66,.8,.55],rel:7,
  pc:[.86,.74,.58],tc:[.86,.74,.58],pecas:['bambu1','bambu2','samambaia','musgo','tronco'],grama:['#56762a',.55,1100]},
 {ceu:.5,env:.62,sol:[.7,1.0,.35],cor:'#ffdca4',i:5,fog:[.36,.38,.24],near:40,far:250,exp:1.08,pista:'trilha2',chao:'ch2',tubo:'trilha2',penha:'musgo',faixa:0,cru:[1.35,1.3,1.05],rel:0,
  pc:[.5,.43,.34],tc:[.5,.43,.34],pecas:['raizes','arvore2','anciao','cipos','tronco','toco','samambaia','musgo'],grama:['#4f6b22',.5,900]},
 {ceu:.8,env:1,sol:[.79,.34,.57],cor:'#ffd0a0',i:5.2,fog:[.42,.28,.16],near:90,far:430,exp:1.22,pista:'asf3',chao:'ch3',tubo:'ch3',penha:'penha',faixa:1,cru:[.92,1.02,.98],rel:3,
  pc:[1.14,.97,.8],tc:[1,1,1],pecas:['arvseca','pedra1','pedra2','pedra3','paredao','moita1','moita2'],grama:['#a98646',.36,1100]},
 {ceu:.42,env:.5,sol:[.79,.5,.57],cor:'#ffe6cf',i:3.5,fog:[.46,.52,.62],near:80,far:520,exp:1.0,pista:'asf4',chao:'ch4',tubo:'ch4',penha:'rocha',faixa:.5,cru:[1,1.02,1.06],rel:5,
  pc:[1,.97,.95],tc:[1,1,1],pecas:['pinheiro','pinho','pedra1','pedra2','pedra3','face1','face2'],grama:['#8d8259',.42,140]},
 {ceu:.1,env:.3,sol:[-.5,.8,.45],cor:'#a9bcff',i:.9,fog:[.022,.027,.052],near:50,far:330,exp:1.45,pista:'asf5',chao:'ch5',tubo:'conc',penha:'conc',faixa:1,cru:[.8,.85,.95],rel:0,
  pc:[1,1,1],tc:[1.2,1.3,1.5],pecas:['predio1','predio2','poste','mureta','carrovelho','pneu'],grama:['#556',0,0]}];
const GERAIS=['barril','tambor','mureta','placa','cone','pneu','pedra1'],PROTO={},LUZ=[];
const DUST=['#a59a86','#8c7a5c','#a98a60','#c9a073','#eef2f8','#7c8494'];

async function luz(w){if(LUZ[w])return LUZ[w];const im=(await foto('luz'+w+'.png',0,false)).image,W=im.width,H=im.height,c=document.createElement('canvas');c.width=W;c.height=H;const g=c.getContext('2d',{willReadFrequently:true});g.drawImage(im,0,0);const d=g.getImageData(0,0,W,H).data,f=new Float32Array(W*H*4),e=AMB[w].env;
  for(let y=0;y<H;y++)for(let x=0;x<W;x++){const i=(y*W+x)*4,o=((H-1-y)*W+x)*4;for(let k=0;k<3;k++)f[o+k]=Math.min(12,(d[i+k]/255)**4*40)*e;f[o+3]=1}
  // 16 bits: o iPhone não suaviza texturas de 32 bits e a luz do céu sumia
  const hf=new Uint16Array(f.length);for(let i=0;i<f.length;i++)hf[i]=T.DataUtils.toHalfFloat(Math.min(f[i],65000));const t=new T.DataTexture(hf,W,H,T.RGBAFormat,T.HalfFloatType);t.mapping=T.EquirectangularReflectionMapping;t.minFilter=t.magFilter=T.LinearFilter;t.needsUpdate=true;const p=new T.PMREMGenerator(R),q=p.fromEquirectangular(t).texture;p.dispose();t.dispose();return LUZ[w]=q}

// enfeites que dependem do mundo
const venta=(m,k)=>{m.onBeforeCompile=s=>{s.uniforms.wd=wind;s.vertexShader='uniform float wd;\n'+s.vertexShader.replace('#include <begin_vertex>',`#include <begin_vertex>
  #ifdef USE_INSTANCING
  {float hv=max(0.,(instanceMatrix*vec4(position,1.)).y-instanceMatrix[3].y)/max(.001,length(instanceMatrix[1].xyz));transformed.xz+=sin(wd*1.7+instanceMatrix[3].xz*.35+position.yx*3.)*hv*hv*${k.toFixed(3)};}
  #endif`)};m.customProgramCacheKey=()=>'vento'+k;return m};
const neva=(m,k=.55)=>{m.onBeforeCompile=s=>{s.vertexShader='varying float vNv;\n'+s.vertexShader.replace('#include <beginnormal_vertex>',`#include <beginnormal_vertex>
  {vec3 nn=objectNormal;
  #ifdef USE_INSTANCING
  nn=mat3(instanceMatrix)*nn;
  #endif
  vNv=normalize(mat3(modelMatrix)*nn).y;}`);s.fragmentShader='varying float vNv;\n'+s.fragmentShader.replace('#include <color_fragment>',`#include <color_fragment>
  {float l=dot(diffuseColor.rgb,vec3(.33));float q=smoothstep(${(k-.25).toFixed(2)},${(k+.2).toFixed(2)},vNv+(l-.15)*.8);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.82,.86,.92),q);}`)};m.customProgramCacheKey=()=>'neve'+k;return m};
// janelas acesas: o vidro escuro da foto da fachada brilha em algumas salas
const acende=(m,cel)=>{m.onBeforeCompile=s=>{s.vertexShader='varying vec3 vPj;varying float vSj;\n'+s.vertexShader.replace('#include <begin_vertex>',`#include <begin_vertex>
  vPj=position;vSj=0.;
  #ifdef USE_INSTANCING
  vPj=(instanceMatrix*vec4(position,0.)).xyz;vSj=fract(instanceMatrix[3].x*.137+instanceMatrix[3].z*.071);
  #endif`);s.fragmentShader='varying vec3 vPj;varying float vSj;\n'+s.fragmentShader.replace('#include <emissivemap_fragment>',`#include <emissivemap_fragment>
  {vec3 q=floor(vPj/vec3(${cel})+.5);float h=fract(sin(dot(q,vec3(12.9,78.2,37.7))+vSj*91.)*43758.5);float l=dot(diffuseColor.rgb,vec3(.33));float j=(1.-smoothstep(.02,.075,l))*step(.62,h)*step(3.2,vPj.y);
  totalEmissiveRadiance+=mix(vec3(1.,.55,.2),vec3(.55,.75,1.),step(.93,h))*j*(1.1+h*1.4);}`)};m.customProgramCacheKey=()=>'janela'+cel;return m};
const tinge=(r,g,b)=>m=>{m.color.multiply(new T.Color(r,g,b))};
const FX={
  0:{predio1:tinge(.95,.9,.82),carrovelho:tinge(2.6,2.3,2),ruina3:tinge(.62,.58,.52),ruina4:tinge(.62,.58,.52),ruina5:tinge(.62,.58,.52),arv1:m=>venta(m,.05),arv2:m=>venta(m,.05)},
  1:{bambu1:m=>{m.color.multiply(new T.Color(.62,.56,.5));return venta(m,.07)},bambu2:m=>{m.color.multiply(new T.Color(.55,.5,.45));return venta(m,.07)},samambaia:m=>venta(m,.04)},
  2:{samambaia:m=>venta(m,.04),anciao:tinge(1.15,1.1,1)},
  3:{pedra1:tinge(1.12,.97,.82),pedra2:tinge(1.12,.97,.82),pedra3:tinge(1.12,.97,.82),paredao:tinge(1.12,.97,.82),moita1:m=>{m.color.setRGB(1.7,1.6,1.3)},moita2:m=>{m.color.setRGB(1.9,1.8,1.35)}},
  4:{pinheiro:m=>neva(m,.72),pinho:m=>neva(m,.72),pedra1:m=>neva(m,.72),pedra2:m=>neva(m,.72),pedra3:m=>neva(m,.72),face1:m=>neva(m,.6),face2:m=>neva(m,.6),montanha:m=>neva(m,.5)},
  5:{predio1:m=>acende(m,'2.6,3.4,3.4'),predio2:m=>acende(m,'3.,3.,3.'),carrovelho:tinge(2.2,2.1,2.1)}};
const clona=sc=>{const mp=new Map(),c=sc.clone(true);c.traverse(m=>{if(m.isMesh){if(!mp.has(m.material))mp.set(m.material,m.material.clone());m.material=mp.get(m.material)}});return c};
// capim: tufos de lâminas finas, um só modelo por mundo
function capim(cor,alt){const v=[],c=[],ix=[],n=[],r=rng(4),b=C(cor);for(let i=0;i<22;i++){const a=r()*TAU,d=r()*.3,h=.55+r()*.45,l=.25+r()*.5,bx=Math.cos(a)*d,bz=Math.sin(a)*d,px=-Math.sin(a)*.013,pz=Math.cos(a)*.013,o=v.length/3,t=.75+r()*.5;for(let j=0;j<3;j++){const k=j/2,e=1-k*.9,x=bx+Math.cos(a)*l*k*k*h,z=bz+Math.sin(a)*l*k*k*h,y=h*k*(1-.18*k);v.push(x-px*e,y,z-pz*e,x+px*e,y,z+pz*e);for(let q=0;q<2;q++){const s=(.4+.9*k)*t;c.push(b.r*s,b.g*s,b.b*s);n.push(Math.cos(a)*.3,1,Math.sin(a)*.3)}}for(const j of[0,2])ix.push(o+j,o+j+1,o+j+2,o+j+1,o+j+3,o+j+2)}
  const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(v,3));g.setAttribute('color',new T.Float32BufferAttribute(c,3));g.setAttribute('normal',new T.Float32BufferAttribute(n,3));g.setIndex(ix);return{o:[[g,venta(new T.MeshStandardMaterial({vertexColors:true,side:T.DoubleSide,roughness:.85}),.1),new T.Matrix4()]],ate:2}}
const PM=[];let mundoAtual=-1;
async function mundo(w){if(PM[w])return PM[w];const A=AMB[w],ps={},tx={};
  await Promise.all([luz(w),foto('ceu'+w+'.jpg',0,false).then(t=>{t.wrapS=T.RepeatWrapping;t.generateMipmaps=false;t.minFilter=T.LinearFilter;tx.ceu=t}),
    ...['pista','chao','tubo','penha'].flatMap(k=>[foto(A[k]+'_d.jpg',1).then(t=>tx[k]=t),foto(A[k]+'_n.jpg',0).then(t=>tx[k+'N']=t)]),
    ...A.pecas.map(k=>gltf('c/'+k).then(g=>{ps[k]=peca(clona(g.scene),(FX[w]||{})[k])}))]);
  if(A.grama[2])ps.capim=capim(A.grama[0],A.grama[1]);return PM[w]={ps,tx}}
const gerais=()=>Promise.all(GERAIS.map(k=>gltf('c/'+k).then(g=>{PROTO[k]=PROTO[k]||peca(g.scene)})).concat(['helicoptero','heliR','heliC'].map(k=>gltf('c/'+k).then(g=>{PROTO[k]=PROTO[k]||peca(g.scene)}))));
// tira da placa de vídeo o que é dos outros mundos; volta sozinho quando for usado de novo
function soltaMundos(w){PM.forEach((p,i)=>{if(!p||i===w)return;for(const k in p.tx)p.tx[k].dispose();for(const k in p.ps)for(const[g,m]of p.ps[k].o){g.dispose();for(const t of['map','normalMap','roughnessMap','metalnessMap'])m[t]&&m[t].dispose()}});mundoAtual=w}

/* ---------- acabamento da imagem: brilho, velocidade e cor de filme ---------- */
const post={on:true,b:0,glow:.55,car:new T.Vector2(.5,.4)};
{const qs=new T.Scene(),qc=new T.OrthographicCamera(-1,1,1,-1,0,1),q=new T.Mesh(new T.PlaneGeometry(2,2));q.frustumCulled=false;qs.add(q);
 const vs='varying vec2 v;void main(){v=uv;gl_Position=vec4(position.xy,0.,1.);}',sh=(u,f)=>new T.ShaderMaterial({uniforms:u,vertexShader:vs,fragmentShader:'varying vec2 v;'+f,depthTest:false,depthWrite:false,toneMapped:true});
 const HF={type:T.HalfFloatType};let A=null,B1=null,B2=null;
 const br=sh({t:{value:null},p:{value:new T.Vector2()}},'uniform sampler2D t;uniform vec2 p;void main(){vec3 c=vec3(0.);for(int i=0;i<4;i++){vec2 o=vec2(float(i&1)*2.-1.,float(i/2)*2.-1.);c+=min(texture2D(t,v+o*p).rgb,vec3(12.));}c*=.25;float l=max(c.r,max(c.g,c.b));gl_FragColor=vec4(c*smoothstep(1.3,3.5,l),1.);}');
 const bl=sh({t:{value:null},d:{value:new T.Vector2()}},'uniform sampler2D t;uniform vec2 d;void main(){vec3 c=texture2D(t,v).rgb*.2;for(int i=1;i<=6;i++){float f=float(i);float w=.133*exp(-f*f*.055)*1.0;c+=(texture2D(t,v+d*f*1.6).rgb+texture2D(t,v-d*f*1.6).rgb)*w;}gl_FragColor=vec4(c,1.);}');
 const fi=sh({t:{value:null},g:{value:null},b:{value:0},asp:{value:1},car:{value:post.car},vp:{value:new T.Vector2(.5,.6)},gl:{value:.55},tm:{value:0},night:{value:0}},`uniform sampler2D t,g;uniform float b,asp,tm,night,gl;uniform vec2 car,vp;
  float mk(vec2 p){vec2 d=(p-car)*vec2(asp,1.)/vec2(.15,.13);return 1.-smoothstep(.75,1.25,length(d));}
  float h(vec2 p){return fract(sin(dot(p,vec2(12.9,78.2)))*43758.5);}
  void main(){vec2 d=v-vp;float a=b*smoothstep(.1,.8,length(d*vec2(asp,1.)))*(1.-mk(v));float j=h(v*917.+tm);vec3 c=vec3(0.);float w=0.;
   for(int i=0;i<10;i++){vec2 p=v-d*a*((float(i)+j)/10.-.3);float k=1.-.95*mk(p)*step(.001,a);c+=texture2D(t,p).rgb*k;w+=k;}
   c/=w;c+=texture2D(g,v).rgb*gl;gl_FragColor=vec4(c,1.);
   #include <tonemapping_fragment>
   #include <colorspace_fragment>
   vec3 e=gl_FragColor.rgb;float l=dot(e,vec3(.3,.59,.11));e=mix(vec3(l),e,1.04);e=mix(e,e*e*(3.-2.*e),.16);
   e*=1.-.26*pow(length((v-.5)*vec2(.95,1.05)),2.2)*1.5;e+=(h(v*611.+tm)-.5)*.028;gl_FragColor=vec4(e,1.);}`);
 post.size=(w,h)=>{for(const r of[A,B1,B2])r&&r.dispose();A=new T.WebGLRenderTarget(w,h,{...HF,samples:4});const a=Math.max(1,w>>2),b=Math.max(1,h>>2);B1=new T.WebGLRenderTarget(a,b,{...HF,depthBuffer:false});B2=B1.clone();br.uniforms.p.value.set(1/w,1/h);post.w=a;post.h=b;fi.uniforms.asp.value=w/h};
 const pass=(m,o)=>{q.material=m;R.setRenderTarget(o);R.render(qs,qc)};
 post.draw=(S,cam,tm,night)=>{if(!post.on){R.setRenderTarget(null);R.render(S,cam);return}
  R.setRenderTarget(A);R.render(S,cam);const info=R.info.render;post.calls=info.calls;post.tris=info.triangles;br.uniforms.t.value=A.texture;pass(br,B1);for(let i=0;i<2;i++){bl.uniforms.t.value=B1.texture;bl.uniforms.d.value.set((1+i*1.5)/post.w,0);pass(bl,B2);bl.uniforms.t.value=B2.texture;bl.uniforms.d.value.set(0,(1+i*1.5)/post.h);pass(bl,B1)}
  const u=fi.uniforms;u.t.value=A.texture;u.g.value=B1.texture;u.b.value=post.b;u.gl.value=post.glow;u.tm.value=tm%7;u.night.value=night?1:0;pass(fi,null)}}
