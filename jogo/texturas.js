// Renderizador, texturas (fotos em tex/ ou desenhadas), materiais, céu e efeitos de câmera.
const T=window.THREE,$=i=>document.getElementById(i),calm=matchMedia('(prefers-reduced-motion:reduce)').matches;
const R=new T.WebGLRenderer({canvas:$('c'),antialias:true,powerPreference:'high-performance'});
R.toneMapping=T.ACESFilmicToneMapping;R.toneMappingExposure=1.05;R.shadowMap.enabled=true;R.shadowMap.type=T.PCFSoftShadowMap;
// névoa que também engole o fundo dos abismos
{const K=T.ShaderChunk;K.fog_pars_vertex=K.fog_pars_vertex.replace('varying float vFogDepth;','varying float vFogDepth;varying float vFogY;');
K.fog_vertex=K.fog_vertex.replace('vFogDepth = - mvPosition.z;','vFogDepth = - mvPosition.z;vFogY=dot(viewMatrix[1].xyz,mvPosition.xyz-viewMatrix[3].xyz);');
K.fog_pars_fragment=K.fog_pars_fragment.replace('varying float vFogDepth;','varying float vFogDepth;varying float vFogY;');
K.fog_fragment=K.fog_fragment.replace('gl_FragColor.rgb = mix','fogFactor=max(fogFactor,smoothstep(-9.,-25.,vFogY));gl_FragColor.rgb = mix')}

const V=rng(77);
function wrap(c,rep,srgb=true){const t=new T.CanvasTexture(c);if(srgb)t.colorSpace=T.SRGBColorSpace;t.anisotropy=8;if(rep)t.wrapS=t.wrapT=T.RepeatWrapping;return t}
function tex(w,h,draw,rep){const c=document.createElement('canvas');c.width=w;c.height=h;draw(c.getContext('2d',{willReadFrequently:true}),w,h);return wrap(c,rep)}
const blot=(g,w,h,n,cols,r0,r1,sx=1,sy=1)=>{for(let i=0;i<n;i++){const x=V()*w,y=V()*h,r=lerp(r0,r1,V()*V());g.fillStyle=cols[V()*cols.length|0];for(const ox of[-w,0,w])for(const oy of[-h,0,h]){if(x+ox<-r*sx||x+ox>w+r*sx||y+oy<-r*sy||y+oy>h+r*sy)continue;g.beginPath();g.ellipse(x+ox,y+oy,r*sx,r*sy,0,0,7);g.fill()}}};
// ruído em várias escalas, que se repete sem emenda
function fbm(w,h,cell,oct,seed){const o=new Float32Array(w*h);let amp=.5;for(let k=0;k<oct;k++){const gx=Math.max(2,Math.round(w/cell)),gy=Math.max(2,Math.round(h/cell)),r=rng(seed+k*17),n=new Float32Array(gx*gy).map(()=>r());
  for(let y=0;y<h;y++){const fy=y/h*gy,y0=fy|0,ty=fy-y0,sy=ty*ty*(3-2*ty),a=y0*gx,b=((y0+1)%gy)*gx;for(let x=0;x<w;x++){const fx=x/w*gx,x0=fx|0,tx=fx-x0,sx=tx*tx*(3-2*tx),x1=(x0+1)%gx;o[y*w+x]+=amp*lerp(lerp(n[a+x0],n[a+x1],sx),lerp(n[b+x0],n[b+x1],sx),sy)}}amp*=.5;cell/=2}return o}
const grain=(g,w,h,cell,oct,seed,k)=>{const n=fbm(w,h,cell,oct,seed),d=g.getImageData(0,0,w,h),p=d.data;for(let i=0;i<w*h;i++){const m=1+(n[i]-.48)*k;p[i*4]*=m;p[i*4+1]*=m;p[i*4+2]*=m}g.putImageData(d,0,0)};
function normalOf(src,k){const w=src.width,h=src.height,c=document.createElement('canvas');c.width=w;c.height=h;const g=c.getContext('2d');g.fillStyle='#777';g.fillRect(0,0,w,h);g.drawImage(src,0,0);const d=g.getImageData(0,0,w,h),p=d.data,l=new Float32Array(w*h);
  for(let i=0;i<w*h;i++)l[i]=(p[i*4]+p[i*4+1]+p[i*4+2])/765;
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){const X=(l[y*w+(x+w-1)%w]-l[y*w+(x+1)%w])*k,Y=(l[((y+1)%h)*w+x]-l[((y+h-1)%h)*w+x])*k,q=1/Math.hypot(X,Y,1),i=(y*w+x)*4;p[i]=(X*q*.5+.5)*255;p[i+1]=(Y*q*.5+.5)*255;p[i+2]=(q*.5+.5)*255;p[i+3]=255}
  g.putImageData(d,0,0);return wrap(c,true,false)}
const PROC={
  asfalto(g,w,h){g.fillStyle='#c4c1bd';g.fillRect(0,0,w,h);blot(g,w,h,6000,['rgba(255,255,255,.3)','rgba(25,22,20,.35)','rgba(120,112,104,.4)'],.6,2.4);grain(g,w,h,128,6,5,.8);g.strokeStyle='rgba(25,18,14,.75)';for(let i=0;i<7;i++){let x=V()*w,y=V()*h;for(let j=0;j<16;j++){g.lineWidth=.6+V()*2;g.beginPath();g.moveTo(x,y);g.lineTo(x+=(V()-.5)*36,y+=V()*26);g.stroke()}}},
  terra(g,w,h){g.fillStyle='#cfc6bb';g.fillRect(0,0,w,h);grain(g,w,h,160,7,9,1.3);blot(g,w,h,900,['rgba(255,245,225,.35)','rgba(60,40,28,.4)','rgba(130,110,90,.5)'],1,5);blot(g,w,h,3000,['rgba(255,255,255,.25)','rgba(40,25,18,.3)'],.5,1.6)},
  lama(g,w,h){g.fillStyle='#c8beb4';g.fillRect(0,0,w,h);grain(g,w,h,90,7,21,1.7);blot(g,w,h,260,['rgba(50,32,22,.35)','rgba(255,240,220,.2)'],2,12,1,1.6)},
  areia(g,w,h){g.fillStyle='#d8d0c6';g.fillRect(0,0,w,h);grain(g,w,h,200,7,33,.7);const d=g.getImageData(0,0,w,h),p=d.data,n=fbm(w,h,170,3,4);for(let y=0;y<h;y++)for(let x=0;x<w;x++){const i=(y*w+x)*4,m=1+.035*Math.sin(y/h*Math.PI*2*16+n[y*w+x]*22);p[i]*=m;p[i+1]*=m;p[i+2]*=m}g.putImageData(d,0,0);blot(g,w,h,3500,['rgba(255,255,255,.25)','rgba(70,45,30,.25)'],.4,1.3)},
  neve(g,w,h){g.fillStyle='#e4e8ec';g.fillRect(0,0,w,h);grain(g,w,h,130,7,41,.35);blot(g,w,h,1600,['rgba(255,255,255,.6)','rgba(120,140,165,.2)'],.5,2)},
  concreto(g,w,h){g.fillStyle='#cbc7c0';g.fillRect(0,0,w,h);grain(g,w,h,170,7,51,.7);blot(g,w,h,1500,['rgba(40,32,26,.25)','rgba(255,250,240,.2)'],.5,3);blot(g,w,h,60,['rgba(60,46,34,.12)'],8,40,.4,2.6)},
  rocha(g,w,h){g.fillStyle='#c4bdb4';g.fillRect(0,0,w,h);grain(g,w,h,120,8,61,2);const d=g.getImageData(0,0,w,h),p=d.data,n=fbm(w,h,190,4,14);for(let y=0;y<h;y++)for(let x=0;x<w;x++){const i=(y*w+x)*4,q=n[y*w+x],m=1+.07*Math.sin(y/h*Math.PI*2*3+q*9)+.05*Math.sin(y/h*Math.PI*2*8+q*17);p[i]*=m;p[i+1]*=m;p[i+2]*=m}g.putImageData(d,0,0)},
  casca(g,w,h){g.fillStyle='#c5b8aa';g.fillRect(0,0,w,h);const d=g.getImageData(0,0,w,h),p=d.data,n=fbm(w,h,110,6,71),q=fbm(w,h,24,3,72);for(let y=0;y<h;y++)for(let x=0;x<w;x++){const i=(y*w+x)*4,m=.72+.5*Math.pow(Math.abs(Math.sin(y/h*Math.PI*2*9+n[y*w+x]*9)),.6)+(q[y*w+x]-.45)*.6;p[i]*=m;p[i+1]*=m;p[i+2]*=m}g.putImageData(d,0,0)},
  ferrugem(g,w,h){g.fillStyle='#c9beb6';g.fillRect(0,0,w,h);grain(g,w,h,110,7,81,1.5);blot(g,w,h,500,['rgba(60,24,10,.35)','rgba(255,190,140,.22)'],1,9)},
  folhas(g,w,h){g.fillStyle='#8d8a78';g.fillRect(0,0,w,h);grain(g,w,h,90,6,91,1.4);const c=['#c9b98a','#a8a070','#d8caa0','#7c7a56','#b39a68','#6a7048'];for(let i=0;i<1500;i++)leaf(g,V()*w,V()*h,9+V()*20,V()*6.3,c[V()*6|0])}};
const leaf=(g,x,y,l,a,c)=>{g.save();g.translate(x,y);g.rotate(a);g.fillStyle=c;g.beginPath();g.moveTo(0,0);g.quadraticCurveTo(l*.45,-l*.22,l,0);g.quadraticCurveTo(l*.45,l*.22,0,0);g.fill();g.fillStyle='rgba(0,0,0,.2)';g.beginPath();g.moveTo(0,0);g.quadraticCurveTo(l*.45,l*.22,l,0);g.fill();g.restore()};
const TXC={};
function TX(name){if(TXC[name])return TXC[name];const im=IMG[name],nn=IMG[name+'_n'];const pic=(i,s)=>{const t=new T.Texture(i);t.needsUpdate=true;t.wrapS=t.wrapT=T.RepeatWrapping;t.anisotropy=8;if(s)t.colorSpace=T.SRGBColorSpace;return t};
  const map=im?pic(im,true):tex(512,512,PROC[name],true);return TXC[name]={map,nor:nn?pic(nn):normalOf(map.image,im?3:4.5)}}

/* ---------- materiais ---------- */
const MATS=[];const mat=(c,o={})=>{const m=new T.MeshStandardMaterial(Object.assign({color:c,roughness:.85},o));MATS.push(m);return m};
const pm=(name,c,o={})=>{const t=TX(name);return mat(c,Object.assign({map:t.map,normalMap:t.nor},o))};
const shiny=(c,o={})=>mat(c,Object.assign({roughness:.3,metalness:.05},o));
// chão: duas texturas misturadas (pista e beirada) e poças
const roadU={map2:{value:null},nor2:{value:null},wet:{value:0}};
const roadM=mat('#fff',{vertexColors:true,roughness:.93,map:TX('asfalto').map,normalMap:TX('asfalto').nor});roadM.normalScale.set(1.1,1.1);
roadM.onBeforeCompile=s=>{Object.assign(s.uniforms,roadU);
  s.vertexShader='attribute float aK;varying float vK;\n'+s.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\nvK=aK;');
  s.fragmentShader='uniform sampler2D map2,nor2;uniform float wet;varying float vK;\n'+s.fragmentShader
   .replace('#include <map_fragment>',`vec4 t1=texture2D(map,vMapUv),t2=texture2D(map2,vMapUv*1.17);float kk=smoothstep(.36,.64,vK+(t2.g-t1.g)*.45);
     float big=texture2D(map,vMapUv*.083).g;vec3 tc=mix(t1.rgb,t2.rgb,kk)*(.72+1.05*big);
     vec2 q=vMapUv*.8;float pud=wet*smoothstep(.25,.62,sin(q.x*1.9+sin(q.y*.63)*1.7)*sin(q.y*.47+sin(q.x*.9)*1.3)+(t1.g-.5)*.5)*(1.-kk);
     diffuseColor.rgb*=tc*mix(1.,.38,pud);`)
   .replace('#include <roughnessmap_fragment>','float roughnessFactor=mix(roughness-wet*.35,.04,pud);')
   .replace('#include <normal_fragment_maps>',T.ShaderChunk.normal_fragment_maps.replace('texture2D( normalMap, vNormalMapUv ).xyz * 2.0 - 1.0','mix(mix(texture2D(normalMap,vNormalMapUv).xyz,texture2D(nor2,vNormalMapUv*1.17).xyz,kk)*2.-1.,vec3(0.,0.,1.),pud*.96)'))};
const cliffM=pm('rocha','#fff',{vertexColors:true,side:T.DoubleSide});cliffM.normalScale.set(1.6,1.6);

/* ---------- folhagem ---------- */
const wind={value:0};
const LEAF=['#2f4d1a','#456a28','#5b7f33','#22400f','#789a45'];
const leafM=(t,o={})=>{const m=mat('#fff',Object.assign({map:t,alphaTest:.42,side:T.DoubleSide,roughness:.7,emissive:'#fff',emissiveMap:t,emissiveIntensity:.13},o));m.userData.leaf=o.emissiveIntensity||.13;
  m.onBeforeCompile=s=>{s.uniforms.wind=wind;s.vertexShader='uniform float wind;\n'+s.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\n#ifdef USE_INSTANCING\nfloat ph=instanceMatrix[3].z*.7+instanceMatrix[3].x;transformed.x+=sin(wind*1.7+ph)*.07*uv.y;transformed.y+=sin(wind*2.3+ph*1.3)*.03;\n#endif')
     .replace('#include <beginnormal_vertex>','#include <beginnormal_vertex>\nobjectNormal=normalize(vec3(objectNormal.x*.35,1.,objectNormal.z*.35));')};return m};
const plantT=tex(512,512,(g,w)=>{for(let i=0;i<70;i++){const a=-Math.PI*(.04+.92*V());leaf(g,w/2+(V()-.5)*90,506,160+V()*300,a,LEAF[(i/70*3+V()*2)|0])}});
const sprayT=tex(512,512,(g,w)=>{for(let b=0;b<17;b++){let x=w/2,y=w/2;const a=b*.37+V()*.5;for(let i=0;i<10;i++){x+=Math.cos(a)*(13+V()*10);y+=Math.sin(a)*(13+V()*10);const k=LEAF[(V()*2+i*.3)|0]||LEAF[4];leaf(g,x,y,34+V()*36,a-.8-V()*.5,k);leaf(g,x,y,34+V()*36,a+.8+V()*.5,k)}}});
const grassT=tex(256,256,(g,w)=>{for(let i=0;i<110;i++){const x=V()*w,l=80+V()*170,b=(V()-.5)*70;g.strokeStyle=['#5c7a35','#3d5a22','#8a9a50','#4c6a2a'][V()*4|0];g.lineWidth=2+V()*3;g.beginPath();g.moveTo(x,258);g.quadraticCurveTo(x+b*.3,258-l*.6,x+b,258-l);g.stroke()}});
const pineT=tex(512,1024,(g,w,h)=>{g.fillStyle='#3a2a1e';g.fillRect(w/2-9,120,18,h);for(let y=40;y<h-70;y+=13){const r=(y/h)*w*.5;for(const d of[-1,1])for(let i=0;i<9;i++){const l=r*(.35+V()*.65),a=d>0?.32+V()*.25:Math.PI-.32-V()*.25;leaf(g,w/2+d*V()*r*.35,y+V()*12,l,a,['#1d3322','#28452d','#16291b'][V()*3|0])}
  for(let i=0;i<5;i++){const x=(V()-.5)*r*1.35;g.fillStyle='rgba(240,246,252,'+(.55+V()*.4)+')';g.beginPath();g.ellipse(w/2+x,y+Math.abs(x)*.38,r*.16+4,5+V()*4,Math.sign(x)*.35,0,7);g.fill()}}});
const bambT=tex(128,512,(g,w,h)=>{const d=g.createLinearGradient(0,0,w,0);d.addColorStop(0,'#53782e');d.addColorStop(.4,'#86a84a');d.addColorStop(1,'#436a28');g.fillStyle=d;g.fillRect(0,0,w,h);grain(g,w,h,40,5,7,.5);for(let i=0;i<2;i++){const y=i*256+20;g.fillStyle='#3d2a14';g.fillRect(0,y,w,7);g.fillStyle='#cfcf98';g.fillRect(0,y+7,w,5);g.fillStyle='rgba(70,48,20,.45)';g.fillRect(0,y-16,w,16)}},true);

/* ---------- fachadas ---------- */
function facade(seed,night){const q=rng(seed),lit=document.createElement('canvas');lit.width=512;lit.height=1024;const e=lit.getContext('2d');e.fillStyle='#000';e.fillRect(0,0,512,1024);
  const t=tex(512,1024,(g,w,h)=>{const im=TX('concreto').map.image;g.drawImage(im,0,0,w,w);g.drawImage(im,0,w,w,w);g.globalCompositeOperation='multiply';g.fillStyle=(night?['#5a5c68','#66606a','#4f5561','#6a6468']:['#b3a28c','#a39a8a','#bda68b','#a88f78'])[seed%4];g.fillRect(0,0,w,h);g.globalCompositeOperation='source-over';
  const cw=w/4,ch=h/9;for(let j=0;j<9;j++){g.fillStyle='rgba(30,22,16,.55)';g.fillRect(0,j*ch+2,w,8);g.fillStyle='rgba(255,244,224,.35)';g.fillRect(0,j*ch-6,w,7);
    for(let i=0;i<4;i++){const x=i*cw+26,y=j*ch+26,ww=cw-52,hh=ch-44,k=q();g.fillStyle='rgba(255,244,224,.22)';g.fillRect(x-7,y-7,ww+14,hh+14);g.fillStyle='rgba(20,14,10,.5)';g.fillRect(x-3,y-3,ww+6,hh+6);
      const d=g.createLinearGradient(0,y,0,y+hh);d.addColorStop(0,'#0c0a09');d.addColorStop(1,'#322a24');g.fillStyle=d;g.fillRect(x,y,ww,hh);
      if(night&&k<.42){const c=['#ffcf87','#ffe3b0','#9fd0ff','#ffb35c'][q()*4|0];for(const m of[g,e]){m.fillStyle=c;m.globalAlpha=m===e?.35+q()*.65:.8;m.fillRect(x+2,y+2,ww-4,hh-4);m.globalAlpha=1;m.fillStyle=m===e?'#000':'#2a2420';m.fillRect(x+ww/2-2,y,4,hh);m.fillRect(x,y+hh*.4,ww,4);if(q()<.5)m.fillRect(x,y,ww,hh*(.2+q()*.5))}}
      else if(!night&&k<.3&&j<5)g.clearRect(x+4,y+4,ww-8,hh-8);else if(k<.65){g.fillStyle='#5f5244';g.fillRect(x+ww/2-3,y,6,hh);g.fillRect(x,y+hh*.45,ww,5);g.fillStyle='rgba(150,170,180,.25)';g.fillRect(x+3,y+4,ww/2-8,hh*.4)}
      g.fillStyle='rgba(20,14,10,.22)';g.fillRect(x+q()*ww,y+hh+6,5+q()*8,30+q()*60);
      if(!night&&k>.78){g.fillStyle='#1c1612';g.beginPath();g.moveTo(x-14,y+hh*.6);for(let a=0;a<8;a++)g.lineTo(x+q()*ww*1.2-8,y+hh*.5+a*8);g.fill();g.fillStyle='#7d4a34';for(let a=0;a<9;a++)g.fillRect(x+q()*ww,y+hh*.6+q()*30,11,5)}}}
  if(night)return;
  g.globalCompositeOperation='destination-out';g.beginPath();g.moveTo(0,0);let y=60+q()*90;for(let x=0;x<=w;x+=16){if(q()<.35)y=clamp(y+(q()-.5)*190,16,260);g.lineTo(x,y);g.lineTo(x+16,y+(q()-.5)*20)}g.lineTo(w,0);g.fill();g.globalCompositeOperation='source-atop';
  for(let v=0;v<8;v++){let x=q()*w,y=q()*300,n=20+q()*40;for(let i=0;i<n;i++){y+=9+q()*6;x+=(q()-.5)*18;const sp=32*(1-i/n)+8;for(let m=0;m<11;m++)leaf(g,x+(q()-.5)*sp*2,y+(q()-.5)*26,8+q()*11,q()*6.3,LEAF[q()*5|0])}}g.globalCompositeOperation='source-over'});
  const m=mat('#fff',{map:t,normalMap:normalOf(t.image,2.2),alphaTest:night?0:.5,side:night?T.FrontSide:T.DoubleSide,roughness:.95});if(night){m.emissive.set('#fff');m.emissiveMap=wrap(lit);m.emissiveIntensity=1.5}return m}
const facs={};const facM=n=>facs[n]||(facs[n]=[11,24,37,54].map(s=>facade(s,n)));

const chev=tex(512,512,(g,w,h)=>{g.fillStyle='#e8a90c';g.fillRect(0,0,w,h);g.fillStyle='#2f2d2b';for(let i=0;i<3;i++){const y=60+i*152;g.beginPath();g.moveTo(48,y+88);g.lineTo(w/2,y);g.lineTo(w-48,y+88);g.lineTo(w-48,y+132);g.lineTo(w/2,y+60);g.lineTo(48,y+132);g.fill()}g.strokeStyle='#a87400';g.lineWidth=22;g.strokeRect(0,0,w,h);grain(g,w,h,120,7,3,.75);blot(g,w,h,170,['rgba(70,45,20,.35)','rgba(90,80,70,.4)'],1,9,.5,2.2);for(const x of[22,490])for(const y of[22,256,490]){g.fillStyle='#6b665e';g.beginPath();g.arc(x,y,9,0,7);g.fill()}});
const stripes=(a,b)=>tex(512,128,(g,w,h)=>{g.fillStyle=a;g.fillRect(0,0,w,h);g.fillStyle=b;for(let x=-128;x<w;x+=128){g.beginPath();g.moveTo(x,h);g.lineTo(x+64,h);g.lineTo(x+192,0);g.lineTo(x+128,0);g.fill()}grain(g,w,h,60,6,8,.7);blot(g,w,h,60,['rgba(60,45,35,.4)'],1,6)},true);
const check=tex(256,256,(g,w,h)=>{g.fillStyle='#efe9dc';g.fillRect(0,0,w,h);g.fillStyle='#171413';for(let i=0;i<4;i++)for(let j=0;j<4;j++)if((i+j)%2)g.fillRect(i*64,j*64,64,64);grain(g,w,h,64,6,2,.4)},true);
const signT=tex(256,256,g=>{g.scale(2,2);g.fillStyle='#eee';g.beginPath();g.arc(64,64,62,0,7);g.fill();g.fillStyle='#b8191c';g.beginPath();g.arc(64,64,54,0,7);g.fill();g.fillStyle='#fff';g.beginPath();g.moveTo(26,64);g.lineTo(62,30);g.lineTo(62,50);g.lineTo(100,50);g.lineTo(100,78);g.lineTo(62,78);g.lineTo(62,98);g.fill()});
const glow=tex(128,128,g=>{const d=g.createRadialGradient(64,64,0,64,64,64);d.addColorStop(0,'rgba(255,255,255,1)');d.addColorStop(.3,'rgba(255,255,255,.35)');d.addColorStop(1,'rgba(255,255,255,0)');g.fillStyle=d;g.fillRect(0,0,128,128)});
const waterT=TX('lama').nor.clone();waterT.needsUpdate=true;waterT.repeat.set(10,90);
const shaftT=tex(64,256,(g,w,h)=>{const d=g.createLinearGradient(0,0,0,h);d.addColorStop(0,'rgba(255,225,150,.6)');d.addColorStop(1,'rgba(255,205,130,0)');g.fillStyle=d;g.fillRect(0,0,w,h);const e=g.createLinearGradient(0,0,w,0);e.addColorStop(0,'rgba(0,0,0,1)');e.addColorStop(.5,'rgba(0,0,0,0)');e.addColorStop(1,'rgba(0,0,0,1)');g.globalCompositeOperation='destination-out';g.fillStyle=e;g.fillRect(0,0,w,h)});

/* ---------- céu panorâmico: serve de fundo e de luz ambiente ---------- */
const SKYC=[['#3f74b5','#a9c4d8','#ecd9b8'],['#7fa9a0','#bcd6c6','#dcebd4'],['#8fae58','#e3dc9c','#eab377'],['#2f62a8','#d9a987','#ffcf96'],['#2f69b3','#a8c6e2','#eef2f6'],['#05070f','#0d1430','#33264f']];
const pmrem=new T.PMREMGenerator(R),skies=[];
function sky(w){if(skies[w])return skies[w];const c=SKYC[w],W=WORLDS[w];
  const t=tex(2048,1024,(g,X,Y)=>{const h=Y/2,d=g.createLinearGradient(0,0,0,h);d.addColorStop(0,c[0]);d.addColorStop(.62,c[1]);d.addColorStop(.95,c[2]);g.fillStyle=d;g.fillRect(0,0,X,h+2);
    const sx=X*.145,sy=Y*.25;if(!W.night){const s=g.createRadialGradient(sx,sy,0,sx,sy,520);s.addColorStop(0,'rgba(255,252,240,1)');s.addColorStop(.045,'rgba(255,248,225,.95)');s.addColorStop(.12,'rgba(255,238,200,.5)');s.addColorStop(1,'rgba(255,230,180,0)');g.fillStyle=s;g.fillRect(0,0,X,h)}
    else{for(let i=0;i<700;i++){g.fillStyle='rgba(220,230,255,'+V()*.8+')';g.fillRect(V()*X,V()*h*.85,1+V(),1+V())}const s=g.createRadialGradient(sx+300,sy,14,sx+300,sy,170);s.addColorStop(0,'#fdf8e6');s.addColorStop(.1,'#efe9d2');s.addColorStop(.14,'rgba(160,175,230,.35)');s.addColorStop(1,'rgba(120,140,220,0)');g.fillStyle=s;g.fillRect(0,0,X,h)}
    const n=fbm(512,256,120,6,100+w),k=document.createElement('canvas');k.width=512;k.height=256;const kg=k.getContext('2d'),im=kg.createImageData(512,256),cv=[.5,.42,.55,.56,.47,.5][w];for(let y=0;y<256;y++)for(let x=0;x<512;x++){const a=sm(cv,cv+.2,n[y*512+x])*sm(0,60,y),i=(y*512+x)*4,l=W.night?40:255-60*sm(cv+.1,cv+.32,n[y*512+x]);im.data[i]=l;im.data[i+1]=W.night?46:l*.975;im.data[i+2]=W.night?80:l*.95;im.data[i+3]=a*215}kg.putImageData(im,0,0);g.globalAlpha=.85;g.drawImage(k,0,0,X,h);g.globalAlpha=1;
    // silhuetas no horizonte
    const F=new T.Color(W.fog);for(let l=0;l<3;l++){const tone=F.clone().lerp(new T.Color(c[0]),.42-l*.17);g.fillStyle='#'+tone.getHexString();const r=rng(w*50+l);
      if(W.city){for(let x=0;x<X;){const bw=16+r()*44,bh=(120-l*34)*(.4+r()*.8);g.fillRect(x,h-bh,bw,bh+4);if(W.night)for(let i=0;i<bw*bh/60;i++){g.save();g.fillStyle=['#ffd28a','#a8c8ff','#ff8fd0'][r()*3|0];g.globalAlpha=.75;g.fillRect(x+2+r()*(bw-5),h-bh+r()*bh,2,2);g.restore()}x+=bw+r()*12}}
      else{const f=fbm(1024,2,w===4?200:w===3?150:90,w===3?2:6,w*9+l,),RG=w===4?1:0,A=[0,90,60,120,230,0][w]*(1-l*.27);g.beginPath();g.moveTo(0,h+3);for(let x=0;x<1024;x++){let v=f[x];if(RG)v=f[x]=Math.pow(1-Math.abs(f[x]*2-.95),1.6);if(w===3)v=sm(.42,.5,v)*.75+.1*f[(x*5)%1024];g.lineTo(x*2,h-A*v)}g.lineTo(X,h+3);g.fill();
        if(w===4){g.save();g.clip();const z=fbm(1024,2,26,4,w*7+l);g.fillStyle='rgba(245,249,255,.75)';for(let x=0;x<1024;x++){const y=h-A*f[x];g.fillRect(x*2,y,2,Math.max(3,(z[x]-.22)*A*.75))}g.restore()}}}
    const m=g.createLinearGradient(0,h-120,0,h+2);const rg=`${F.clone().convertLinearToSRGB().toArray().map(v=>v*255|0)}`;m.addColorStop(0,`rgba(${rg},0)`);m.addColorStop(1,`rgba(${rg},1)`);g.fillStyle=m;g.fillRect(0,h-120,X,122);
    if(W.night){for(let i=0;i<24;i++){const x=V()*X,s=g.createRadialGradient(x,h,0,x,h,150);s.addColorStop(0,['rgba(255,60,170,.5)','rgba(40,170,255,.5)','rgba(255,150,50,.45)'][i%3]);s.addColorStop(1,'rgba(0,0,0,0)');g.fillStyle=s;g.fillRect(x-150,h-150,300,150)}}
    g.fillStyle=W.fog;g.fillRect(0,h+1,X,h);});
  t.mapping=T.EquirectangularReflectionMapping;t.wrapS=T.RepeatWrapping;
  // versão com chão escuro só para os reflexos
  const e=document.createElement('canvas');e.width=1024;e.height=512;const eg=e.getContext('2d');eg.drawImage(t.image,0,0,1024,512);const lg=eg.createLinearGradient(0,256,0,330);lg.addColorStop(0,'rgba(60,46,34,.0)');lg.addColorStop(1,'rgba(60,46,34,.8)');eg.fillStyle=lg;eg.fillRect(0,256,1024,256);
  const et=wrap(e);et.mapping=T.EquirectangularReflectionMapping;const env=pmrem.fromEquirectangular(et).texture;et.dispose();return skies[w]={bg:t,env}}
let STUDIO=null;function studio(){if(STUDIO)return STUDIO;const t=tex(1024,512,(g,w,h)=>{g.fillStyle='#17181c';g.fillRect(0,0,w,h);const box=(x,y,a,b,c)=>{g.fillStyle=c;g.filter='blur(6px)';g.fillRect(x,y,a,b);g.filter='none'};box(60,40,250,70,'#fff');box(420,20,260,80,'#fff');box(760,60,220,60,'#ffe9cc');box(0,170,40,120,'#ffb070');box(330,150,40,150,'#bcd8ff');box(700,160,30,140,'#fff');g.fillStyle='#2b2724';g.fillRect(0,320,w,200)});t.mapping=T.EquirectangularReflectionMapping;return STUDIO=pmrem.fromEquirectangular(t).texture}

/* ---------- pós-processamento: brilho, borrão de velocidade e cor de cinema ---------- */
const post={on:true,b:0,glow:.55,car:new T.Vector2(.5,.4)};
{const qs=new T.Scene(),qc=new T.OrthographicCamera(-1,1,1,-1,0,1),q=new T.Mesh(new T.PlaneGeometry(2,2));q.frustumCulled=false;qs.add(q);
 const vs='varying vec2 v;void main(){v=uv;gl_Position=vec4(position.xy,0.,1.);}',sh=(u,f)=>new T.ShaderMaterial({uniforms:u,vertexShader:vs,fragmentShader:'varying vec2 v;'+f,depthTest:false,depthWrite:false,toneMapped:true});
 const HF={type:T.HalfFloatType};let A=null,B1=null,B2=null;
 const br=sh({t:{value:null},p:{value:new T.Vector2()}},'uniform sampler2D t;uniform vec2 p;void main(){vec3 c=vec3(0.);for(int i=0;i<4;i++){vec2 o=vec2(float(i&1)*2.-1.,float(i/2)*2.-1.);c+=min(texture2D(t,v+o*p).rgb,vec3(12.));}c*=.25;float l=max(c.r,max(c.g,c.b));gl_FragColor=vec4(c*smoothstep(.85,2.2,l),1.);}');
 const bl=sh({t:{value:null},d:{value:new T.Vector2()}},'uniform sampler2D t;uniform vec2 d;void main(){vec3 c=texture2D(t,v).rgb*.2;for(int i=1;i<=6;i++){float f=float(i);float w=.133*exp(-f*f*.055)*1.0;c+=(texture2D(t,v+d*f*1.6).rgb+texture2D(t,v-d*f*1.6).rgb)*w;}gl_FragColor=vec4(c,1.);}');
 const fi=sh({t:{value:null},g:{value:null},b:{value:0},asp:{value:1},car:{value:post.car},vp:{value:new T.Vector2(.5,.6)},gl:{value:.55},tm:{value:0},night:{value:0}},`uniform sampler2D t,g;uniform float b,asp,tm,night,gl;uniform vec2 car,vp;
  float mk(vec2 p){vec2 d=(p-car)*vec2(asp,1.)/vec2(.15,.13);return 1.-smoothstep(.75,1.25,length(d));}
  float h(vec2 p){return fract(sin(dot(p,vec2(12.9,78.2)))*43758.5);}
  void main(){vec2 d=v-vp;float a=b*smoothstep(.1,.8,length(d*vec2(asp,1.)))*(1.-mk(v));float j=h(v*917.+tm);vec3 c=vec3(0.);float w=0.;
   for(int i=0;i<10;i++){vec2 p=v-d*a*((float(i)+j)/10.-.3);float k=1.-.95*mk(p)*step(.001,a);c+=texture2D(t,p).rgb*k;w+=k;}
   c/=w;c+=texture2D(g,v).rgb*gl;gl_FragColor=vec4(c,1.);
   #include <tonemapping_fragment>
   #include <colorspace_fragment>
   vec3 e=gl_FragColor.rgb;float l=dot(e,vec3(.3,.59,.11));e=mix(vec3(l),e,1.06);e=mix(e,e*e*(3.-2.*e),.28);e+=vec3(-.012,-.002,.018)*(1.-l)*(1.-night)+vec3(.018,.006,-.014)*l;
   e*=1.-.38*pow(length((v-.5)*vec2(.95,1.05)),2.2)*1.5;e+=(h(v*611.+tm)-.5)*.028;gl_FragColor=vec4(e,1.);}`);
 post.size=(w,h)=>{for(const r of[A,B1,B2])r&&r.dispose();A=new T.WebGLRenderTarget(w,h,{...HF,samples:4});const a=Math.max(1,w>>2),b=Math.max(1,h>>2);B1=new T.WebGLRenderTarget(a,b,{...HF,depthBuffer:false});B2=B1.clone();br.uniforms.p.value.set(1/w,1/h);post.w=a;post.h=b;fi.uniforms.asp.value=w/h};
 const pass=(m,o)=>{q.material=m;R.setRenderTarget(o);R.render(qs,qc)};
 post.draw=(S,cam,tm,night)=>{if(!post.on){R.setRenderTarget(null);R.render(S,cam);return}
  R.setRenderTarget(A);R.render(S,cam);const info=R.info.render;post.calls=info.calls;post.tris=info.triangles;br.uniforms.t.value=A.texture;pass(br,B1);for(let i=0;i<2;i++){bl.uniforms.t.value=B1.texture;bl.uniforms.d.value.set((1+i*1.5)/post.w,0);pass(bl,B2);bl.uniforms.t.value=B2.texture;bl.uniforms.d.value.set(0,(1+i*1.5)/post.h);pass(bl,B1)}
  const u=fi.uniforms;u.t.value=A.texture;u.g.value=B1.texture;u.b.value=post.b;u.gl.value=post.glow;u.tm.value=tm%7;u.night.value=night?1:0;pass(fi,null)}}
