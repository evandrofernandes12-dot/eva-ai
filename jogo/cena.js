// Construção do mundo 3D e desenho de cada quadro.
const S=new T.Scene(),cam=new T.PerspectiveCamera(60,1,.1,420),GS=new T.Scene(),gcam=new T.PerspectiveCamera(34,1,.1,60);
let px=Math.min(devicePixelRatio||1,2);
const size=()=>{const w=innerWidth,h=innerHeight;R.setPixelRatio(px);R.setSize(w,h,false);post.size(Math.round(w*px),Math.round(h*px));cam.aspect=w/h;cam.updateProjectionMatrix()};addEventListener('resize',size);
const sun=new T.DirectionalLight('#fff',3),head=new T.SpotLight('#ffe9c4',0,70,.55,.7,1.1);const fill=new T.PointLight('#a9bcff',0,16,1.4);S.add(sun,sun.target,head,head.target,fill);
sun.castShadow=true;sun.shadow.mapSize.set(2048,2048);Object.assign(sun.shadow.camera,{left:-26,right:26,top:48,bottom:-24,near:1,far:130});sun.shadow.bias=-.0005;sun.shadow.normalBias=.05;S.fog=new T.Fog('#fff',40,200);

/* ---------- peças do cenário ---------- */
const scaleUV=(g,x,y)=>{const u=g.attributes.uv;for(let i=0;i<u.count;i++)u.setXY(i,u.getX(i)*x,u.getY(i)*y);return g};
const smooth=(g,f)=>{const p=g.attributes.position,m=new Map();for(let i=0;i<p.count;i++){const [x,y,z]=f(p.getX(i),p.getY(i),p.getZ(i));p.setXYZ(i,x,y,z)}g.computeVertexNormals();const n=g.attributes.normal,k=i=>[p.getX(i),p.getY(i),p.getZ(i)].map(v=>v.toFixed(3)).join();for(let i=0;i<p.count;i++){const q=k(i),a=m.get(q)||[0,0,0];a[0]+=n.getX(i);a[1]+=n.getY(i);a[2]+=n.getZ(i);m.set(q,a)}for(let i=0;i<p.count;i++){const a=m.get(k(i)),l=Math.hypot(...a)||1;n.setXYZ(i,a[0]/l,a[1]/l,a[2]/l)}return g};
const lump=(det,k,uv=2)=>scaleUV(smooth(new T.IcosahedronGeometry(1,det),(x,y,z)=>{const f=1+k*(Math.sin(x*3.1+y*2)*.5+Math.sin(z*4.3-x*2)*.4+Math.sin(y*7+z*6+x*5)*.22);return[x*f,y*f*.85,z*f]}),uv*2,uv);
const cragG=scaleUV(smooth(new T.CylinderGeometry(1,1.12,1,26,22,false),(x,y,z)=>{const a=Math.atan2(z,x),st=Math.round((y+.5)*9)/9,f=1+Math.sin(a*3+st*9)*.13+Math.sin(a*7-st*21)*.08+Math.sin(st*31)*.07+(y>.49?-.12:0);return[x*f,y+.5+Math.sin(a*5)*.02,z*f]}),5,4);
const cross=(n,w,h,lift)=>{const g=[];for(let i=0;i<n;i++){const p=new T.PlaneGeometry(w,h);p.translate(0,lift,0);p.rotateY(i*Math.PI/n+.3);g.push(p)}return merge(g)};
const bambG=new T.CylinderGeometry(.8,1,1,9,1,true);bambG.translate(0,.5,0);const bT=bambT.clone();bT.repeat.set(1,7);bT.needsUpdate=true;
const archG=(()=>{const g=new T.TorusGeometry(1,.13,12,40,Math.PI*1.16);g.rotateZ(-.08*Math.PI);smooth(g,(x,y,z)=>{const k=Math.sin(x*5+y*3)*.035+Math.sin(x*13-y*9)*.012;return[x+k,y+k,z+Math.sin(y*4+x*2)*.1]});return scaleUV(g,10,2)})();
const cactG=(()=>{const a=[],c=(r,h,x,y,z,rz=0)=>{const g=new T.CapsuleGeometry(r,h,5,12);g.rotateZ(rz);g.translate(x,y,z);a.push(g)};c(.28,2.6,0,1.5,0);c(.19,.5,.5,1.4,0,1.4);c(.19,.8,.8,1.95,0);c(.17,.35,-.42,1.9,0,1.5);c(.17,.6,-.68,2.3,0);return merge(a)})();
const lampG=(()=>{const a=[],p=new T.CylinderGeometry(.07,.12,6.6,8);p.translate(0,3.3,0);a.push(p);const q=new T.CylinderGeometry(.05,.06,2,8);q.rotateZ(Math.PI/2);q.translate(1,6.5,0);a.push(q);const b=new T.BoxGeometry(.75,.14,.3);b.translate(2,6.5,0);a.push(b);return merge(a)})();
const bulbG=new T.BoxGeometry(.62,.05,.24),glowM=c=>new T.MeshBasicMaterial({map:glow,color:c,transparent:true,blending:T.AdditiveBlending,depthWrite:false,fog:false});
const neonT=(txt,c)=>tex(512,256,(g,w,h)=>{g.fillStyle='#08070c';g.fillRect(0,0,w,h);g.strokeStyle=c;g.lineWidth=9;g.shadowColor=c;g.shadowBlur=26;g.strokeRect(22,22,w-44,h-44);g.font='400 120px "Lilita One",sans-serif';g.textAlign='center';g.textBaseline='middle';g.fillStyle='#fff';for(let i=0;i<2;i++)g.fillText(txt,w/2,h/2+6,w-90);g.shadowBlur=0;g.fillStyle=c;g.globalAlpha=.55;g.fillText(txt,w/2,h/2+6,w-90)});
const neonM=[['PNEUS','#ff3aa8'],['TURBO','#2ac8ff'],['CAFÉ','#ffb12a'],['24 HORAS','#59ff9c']].map(([t,c])=>{const m=neonT(t,c);return mat('#000',{emissive:'#fff',emissiveMap:m,emissiveIntensity:2.4,roughness:.4})});
const PROTO={
  rock:[lump(4,.2),pm('rocha','#a39a8d'),1],moss:[lump(4,.14),pm('rocha','#7d8f50'),1],clod:[lump(4,.2),pm('terra','#b0714a'),1],snowr:[lump(4,.15),pm('neve','#eef3f8'),1],
  plant:[cross(3,2,2,.95),leafM(plantT),0],spray:[cross(3,3,3,0),leafM(sprayT),1],grass:[cross(2,1.6,1,.42),leafM(grassT),0],dry:[cross(2,1.6,1,.42),leafM(grassT,{color:'#e0b070'}),0],pine:[cross(3,1,2,1),leafM(pineT,{emissiveIntensity:.08}),1],
  bamb:[bambG,mat('#fff',{map:bT,roughness:.42}),1],arch:[archG,pm('casca','#9c7352'),1],rarch:[archG,pm('rocha','#c47c50'),1],slab:[scaleUV(new T.BoxGeometry(1,1,1),2,2),pm('concreto','#ab9d8b'),1],beam:[scaleUV(new T.BoxGeometry(1,1,1),3,1),pm('ferrugem','#7c5140',{metalness:.5,roughness:.6}),1],
  crag:[cragG,pm('rocha','#c77f55'),1],icecrag:[cragG,pm('rocha','#8c97a5'),1],cact:[cactG,mat('#5f7b3f',{normalMap:TX('casca').nor}),1],
  lamp:[lampG,mat('#2c2e36',{metalness:.7,roughness:.5}),1],bulb:[bulbG,mat('#fff',{emissive:'#ffd9a0',emissiveIntensity:9}),0],halo:[new T.PlaneGeometry(4.5,4.5),glowM('#7a5226'),0],pool:[(()=>{const g=new T.PlaneGeometry(11,11);g.rotateX(-Math.PI/2);return g})(),glowM('#80562c'),0],
  neon0:[B(3,1.5,.15),neonM[0],0],neon1:[B(3,1.5,.15),neonM[1],0],neon2:[B(3,1.5,.15),neonM[2],0],neon3:[B(3,1.5,.15),neonM[3],0],npool0:[(()=>{const g=new T.PlaneGeometry(9,13);g.rotateX(-Math.PI/2);return g})(),glowM('#5e1140'),0],npool1:[(()=>{const g=new T.PlaneGeometry(9,13);g.rotateX(-Math.PI/2);return g})(),glowM('#0c3c55'),0]};
for(const k of['crag','icecrag','arch','rarch','rock'])PROTO[k][1].normalScale.set(1.7,1.7);
const shaftM=new T.MeshBasicMaterial({map:shaftT,transparent:true,opacity:.3,blending:T.AdditiveBlending,depthWrite:false,side:T.DoubleSide,fog:false}),SH=new T.PlaneGeometry(4.5,24);
const fogM=new T.MeshBasicMaterial({map:glow,transparent:true,opacity:.16,depthWrite:false,fog:false});

let world=null,chunks=[],live=[],water=null;
const C=h=>new T.Color(h),CH=70;
function geo(p,c,uv,ix,k){const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.setAttribute('color',new T.Float32BufferAttribute(c,3));g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));if(k)g.setAttribute('aK',new T.Float32BufferAttribute(k,1));g.setIndex(ix);g.computeVertexNormals();g.userData.own=1;return g}
function strip(sA,sB,us,hf,col,kf,skirt){
  const n=Math.max(1,Math.ceil((sB-sA)/1.75)),m=us.length,p=[],c=[],uv=[],ix=[],ak=[];
  for(let i=0;i<=n;i++){const s=lerp(sA,sB,i/n);for(let j=0;j<m;j++){const u=us[j];p.push(cx(s)+u,by(s)+hf(s,u),-s);const k=col(s,u);c.push(k.r,k.g,k.b);uv.push(u/6.5,s/6.5);ak.push(kf(s,u));
    if(i<n&&j<m-1){const a=i*m+j;ix.push(a,a+1,a+m,a+1,a+m+1,a+m)}}}
  const o=new T.Mesh(geo(p,c,uv,ix,ak),roadM);o.receiveShadow=true;const out=[o];
  if(skirt){const q=[],d=[],w=[],x=[],W=C(skirt.c),D=W.clone().multiplyScalar(.6),ring=[],LV=5;
    for(let i=0;i<=n;i++)ring.push([lerp(sA,sB,i/n),us[0]]);if(skirt.end!==false)for(let j=1;j<m;j++)ring.push([sB,us[j]]);
    const r2=[];for(let i=n;i>=0;i--)r2.push([lerp(sA,sB,i/n),us[m-1]]);if(skirt.start!==false)for(let j=m-2;j>=0;j--)r2.push([sA,us[j]]);
    const mid=(us[0]+us[m-1])/2,ms=(sA+sB)/2,t=skirt.taper||0;let base=0;
    for(const rr of[ring,r2]){let run=0;rr.forEach(([s,u],i)=>{if(i)run+=Math.hypot(s-rr[i-1][0],u-rr[i-1][1]);for(let l=0;l<=LV;l++){const k=l/LV,tt=t*Math.pow(k,.6),uu=lerp(u,mid,tt)+(l?wob(s*2,u*1.4+l*1.7)*.55*skirt.r:0),ss=lerp(s,ms,tt)+(l?wob(s*2+9,u-l*1.3)*.5*skirt.r:0);q.push(cx(s)+uu,by(s)+(l?-skirt.d*k:hf(s,u)),-ss);const e=W.clone().lerp(D,k);d.push(e.r,e.g,e.b);w.push(run/6,-l*skirt.d/LV/6);
        if(i<rr.length-1&&l<LV){const a=base+i*(LV+1)+l;x.push(a,a+1,a+LV+1,a+1,a+LV+2,a+LV+1)}}});base+=rr.length*(LV+1)}
    const sk=new T.Mesh(geo(q,d,w,x),cliffM);sk.receiveShadow=sk.castShadow=true;out.push(sk)}
  return out}
const US=[-30,-24,-20,-16,-13,-11.5,-10,-9,-8,-7.2,-6.4,-5.5,-4.5,-3,-1.5,0,1.5,3,4.5,5.5,6.4,7.2,8,9,10,11.5,13,16,20,24,30];

function build(){
  if(world){world.traverse(o=>{if(o.geometry&&o.geometry.userData.own)o.geometry.dispose();if(o.isInstancedMesh)o.dispose()});S.remove(world)}
  const w=L.w,W=WORLDS[w],r=rng(L.seed+5);world=new T.Group();S.add(world);chunks=[];live=[];
  const sk=sky(w);S.background=sk.bg;S.environment=sk.env;for(const m of MATS){m.envMapIntensity=W.env*(m===roadM?.8:1);if(m.userData.leaf)m.emissiveIntensity=m.userData.leaf*(W.night?.15:1)}
  R.toneMappingExposure=W.night?1.65:1.05;S.fog.color.set(W.fog);S.fog.near=W.near;S.fog.far=W.far;sun.color.set(W.sun);sun.intensity=W.sunI;head.intensity=W.night?260:0;fill.intensity=W.night?34:0;
  const [a,b2,c]=W.tex;roadM.map=TX(a).map;roadM.normalMap=TX(a).nor;roadU.map2.value=TX(b2).map;roadU.nor2.value=TX(b2).nor;roadU.wet.value=[.35,1,0,0,.5,1][w];roadM.roughness=W.night?.6:.93;cliffM.map=TX(c).map;cliffM.normalMap=TX(c).nor;
  const inst=[];for(let i=0;i<=Math.ceil(L.len/CH);i++){const g=new T.Group();g.userData.s=i*CH;world.add(g);chunks.push(g);inst.push({})}
  const chunk=s=>clamp(s/CH|0,0,chunks.length-1),Q=new T.Quaternion(),E=new T.Euler(),P3=new T.Vector3(),S3=new T.Vector3();
  const put=(k,s,u,h,sx,sy,sz,rx=0,ry=0,rz=0)=>{const a=inst[chunk(s)];(a[k]=a[k]||[]).push(new T.Matrix4().compose(P3.set(cx(Math.max(0,s))+u,by(s)+h,-s),Q.setFromEuler(E.set(rx,ry,rz)),S3.set(sx,sy,sz)))};
  const cr=C(W.road),ce=C(W.edge),cp=C(W.pipe),cb=C(W.bridge),tmp=C('#fff');
  const roadCol=q=>(s,u)=>{const a=Math.abs(u)+wob(s,u)*.7,k=pipeK(q,s);tmp.copy(cr).lerp(cp,k);tmp.lerp(ce,sm(5,8,a)*(1-.75*k*(1-sm(9.6,11,Math.abs(u)))));return tmp.multiplyScalar((1+.1*Math.sin(s*.17)*Math.sin(s*.07+u*.4))*(1-.2*Math.max(0,Math.cos((Math.abs(u)-1.7)*1.6))*(1-sm(3,4,Math.abs(u)))))};
  const roadK=q=>(s,u)=>clamp(sm(4.6,7.4,Math.abs(u)+wob(s,u)*.8)*(1-.85*pipeK(q,s)*(1-sm(9.4,10.5,Math.abs(u))))+.12*wob(s*.6,u),0,1);
  const secs=L.secs;
  secs.forEach((q,i)=>{const pre=secs[i-1],nxt=secs[i+1];
    for(let a=q.s0;a<q.s1-.01;){const b=Math.min(q.s1,(Math.floor(a/CH+1e-6)+1)*CH),g=chunks[chunk(a+.01)],end=b>=q.s1-.01&&nxt&&!solid(nxt.type),st=a<=q.s0+.01&&pre&&!solid(pre.type);
      if(solid(q.type))g.add(...strip(a,b,US,(s,u)=>prof(q,s,u),roadCol(q),roadK(q),(end||st||W.city)?{c:W.cliff,d:-W.deep,r:1,end,start:st}:null));
      else{
        if(q.type!=='gap'){const br=q.type==='bridge',us=[-1,-.7,-.35,0,.35,.7,1].map(k=>q.c+k*q.w);
          if(br){const o=strip(a,b,us,()=>0,(s,u)=>tmp.copy(cb).multiplyScalar(1-.18*Math.max(0,Math.cos((Math.abs(u)-1.7)*1.6))),()=>0,{c:W.bridge,d:1,r:0,end:b>=q.s1-.01,start:a<=q.s0+.01});o[0].material=o[1].material=bridgeM;o[0].castShadow=true;g.add(...o);
            for(let s=Math.ceil(a/14)*14;s<b;s+=14){put('beam',s,q.c-q.w*.7,W.deep/2-.9,.5,-W.deep,.5);put('beam',s,q.c+q.w*.7,W.deep/2-.9,.5,-W.deep,.5);put('beam',s,q.c,-1.2,q.w*2+.6,.35,.5)}for(let s=Math.ceil(a/3.5)*3.5;s<b;s+=3.5)put('beam',s,q.c,.012,q.w*2,.05,.12);for(const d of[-1,1])for(let s=Math.ceil(a/7)*7;s<b;s+=7)put('beam',s,q.c+d*(q.w+.05),.05,.16,.32,6.9,-Math.atan(-(by(s+1)-by(s-1))/2),-Math.atan((cx(s+1)-cx(s-1))/2))}
          else g.add(...strip(a,b,us,()=>0,(s,u)=>tmp.copy(cr).lerp(ce,sm(.6,1,Math.abs(u-q.c)/q.w)),(s,u)=>sm(.55,1.05,Math.abs(u-q.c)/q.w+wob(s,u)*.12),null))}
        if(!W.city)for(const d of[-1,1]){const us=[9.6,10.6,12,14,17,21,26,30].map(x=>x*d).sort((x,y)=>x-y);g.add(...strip(a,b,us,(s,u)=>side(u,s),()=>ce,()=>1,{c:W.cliff,d:-W.deep,r:1,end:false,start:false}))}}
      a=b}
    if(q.type==='isle')chunks[chunk(q.s0)].add(strip(q.s0,q.s1,[-1,-.5,0,.5,1].map(k=>q.c+k*q.w),()=>-.04,()=>cr,()=>0,{c:W.cliff,d:w===1?10:24,r:1,taper:.6})[1])});
  const open=s=>!solid(secAt(clamp(s,0,L.len-.1)).type),hAt=(s,u)=>{const q=secAt(s);return solid(q.type)?prof(q,s,u):side(u,s)};
  // enfeites da beirada
  const scatter=(step,near,far,f)=>{for(let s=4;s<L.len;s+=step*(.6+r()*.8)){const d=r()<.5?-1:1,q=secAt(s),op=!solid(q.type),u=d*((op?10.2:q.type==='pipe'?Math.max(near,10.6):near)+r()*far);if(op&&W.city)continue;f(s,u,hAt(s,u),d,q)}};
  if(W.city){const F=facM(!!W.night);
    for(const d of[-1,1])for(let s=-12;s<L.len;){const len=11+r()*9,ww=9+r()*6,h=22+r()*26,m=Math.max(0,s+len/2),bh=h+28,x=d*(12.6+r()*2.5+ww/2),b=new T.Mesh(new T.BoxGeometry(ww,bh,len),F[r()*4|0]);b.geometry.userData.own=1;b.position.set(cx(m)+x,by(m)+bh/2-28,-(s+len/2));b.rotation.y=(r()-.5)*.1;b.castShadow=b.receiveShadow=true;
        const bk=new T.Mesh(b.geometry,b.material);bk.position.copy(b.position);bk.position.x+=d*(ww+3);bk.position.y+=6;bk.position.z+=8;bk.scale.set(1,1,1.5);chunks[chunk(m)].add(b,bk);
        const fx0=x-d*ww/2;for(let y=h-3-r()*3;y>3;y-=bh/9)if(r()<.7)put('slab',m,fx0-d*.25,y,.9,.35,len*(.5+r()*.5),0,b.rotation.y);for(let i=0;i<2;i++)if(r()<.6)put('slab',m+(i-.5)*len*.9,fx0-d*.2,h/2-14,.8,bh*.9,.9);
        if(W.night){if(r()<.62){const n=r()*4|0;put('neon'+n,m-len*.3,fx0-d*1.7,4.5+r()*7,1,1,1,0,d*-.15);if(!open(m))put('npool'+(n%2),m-len*.3-3,d*6.5,.35,1,1,1)}}
        else for(let i=0;i<4;i++)if(!open(m))put('spray',Math.max(0,m+(r()-.5)*len),d*(12+r()),r()*14+1,1.1+r(),1.3+r(),1.1+r(),r()*3,r()*3);s+=len+r()*3}
    if(W.night)for(let s=16,d=1;s<L.len;s+=22,d=-d){if(open(s))continue;const y=hAt(s,d*8.4);put('lamp',s,d*8.4,y,1,1,1,0,d>0?Math.PI:0);put('bulb',s,d*6.4,y+6.4,1,1,1);put('halo',s-.3,d*6.4,y+6.4,1,1,1);if(secAt(s).type==='road')put('pool',s,d*4.6,.3,1,1,1)}
    else for(let s=70;s<L.len;s+=75+r()*60){const h=17+r()*6;put('slab',s,0,h,34,2.2,3);put('slab',s,0,h+3.5,30,.8,2.4);for(let i=0;i<7;i++)put('spray',s,(r()-.5)*26,h-1.8,1.4,1.7,1.3,0,r()*3)}
    scatter(1.1,7,5,(s,u,h)=>{const k=r();if(k<.45){const z=.15+r()*r()*1.2;put('rock',s,u,h+z*.2,z*1.3,z,z,r()*3,r()*3)}else if(k<.8){if(!W.night)put(r()<.5?'plant':'grass',s,u,h+.05,.6+r()*.7,.5+r()*.7,.6+r()*.6,0,r()*3)}else put('slab',s,u,h+.25,1+r()*2,.3,.8+r(),r()-.5,r()*3,r()-.5)})}
  if(w===1){for(let s=0;s<L.len;s+=.6){const d=r()<.5?-1:1,q=secAt(s),u=d*((open(s)?11:q.type==='pipe'?11.5:8.6)+r()*r()*17),z=.22+r()*.32,h=22+r()*14;put('bamb',s,u,hAt(s,u)-.4,z,h,z,(r()-.5)*.12,r()*3,(r()-.5)*.12);if(r()<.85){const k=1.1+r()*1.2;put('spray',s,u,4+r()*16,k,k*.8,k,(r()-.5)*.8,r()*3,(r()-.5)*.6)}}
    scatter(.55,6.9,5,(s,u,h)=>{const k=r();if(k<.45)put('plant',s,u,h,.8+r()*.9,.7+r()*.8,.8+r()*.9,0,r()*3);else if(k<.85)put('grass',s,u,h,.7+r()*.7,.6+r()*.6,.8,0,r()*3);else{const z=.3+r()*.8;put('moss',s,u,h,z*1.2,z,z,0,r()*3)}})}
  if(w===2){for(let s=16;s<L.len;s+=9+r()*7){const z=12+r()*5;put('arch',s,(r()-.5)*3,-1+r()*2,z,z*(.82+r()*.3),z*(.8+r()*.5),(r()-.5)*.4,(r()-.5)*.5,(r()-.5)*.3);for(let i=0;i<6;i++){const a=.3+r()*2.5;put('spray',s+r()*3,Math.cos(a)*z*.93,Math.sin(a)*z*.9,1+r(),.9+r()*.6,1+r(),r()*3,r()*3)}
      if(r()<.6){const m=new T.Mesh(SH,shaftM);m.position.set(cx(s)+(r()-.5)*11,by(s)+9,-s);m.rotation.set(0,(r()-.5)*.5,.42);chunks[chunk(s)].add(m)}}
    scatter(.9,7,5,(s,u,h,d)=>{const k=r();if(k<.4)put('plant',s,u,h-.1,.7+r()*.8,.6+r()*.7,.8+r()*.6,0,r()*3,-d*.3);else if(k<.65)put('grass',s,u,h,.8,.6+r()*.4,.8,0,r()*3,-d*.3);else{const z=.2+r()*.8;put('clod',s,u,h,z,z,z,r()*3,r()*3)}})}
  if(w===3){for(const d of[-1,1])for(let s=0;s<L.len;s+=7+r()*6){const z=5+r()*6,h=14+r()*26;put('crag',s,d*(17+z*.6+r()*6),-20,z,h+20,z*(1+r()*.5),0,r()*6);if(r()<.5)put('crag',s,d*(34+r()*16),-20,12+r()*8,h+38,14,0,r()*6)}
    for(let s=110;s<L.len;s+=130+r()*120)put('rarch',s,0,-3,17,19+r()*4,26,(r()-.5)*.2,(r()-.5)*.4);
    scatter(1.5,7,8,(s,u,h)=>{const k=r();if(k<.55)put('dry',s,u,h,.6+r()*.8,.5+r()*.7,.7,0,r()*3);else if(k<.68&&Math.abs(u)>8.5){const z=.7+r()*.9;put('cact',s,u,h-.1,z,z,z,0,r()*6)}else{const z=.15+r()*r()*1.4;put('clod',s,u,h+z*.2,z*1.2,z,z,r()*3,r()*3)}})}
  if(w===4){for(const d of[-1,1])for(let s=0;s<L.len;s+=26+r()*22){const z=8+r()*7;put('icecrag',s,d*(31+r()*14),-20,z,34+r()*34,z,0,r()*6)}
    scatter(1.1,9.6,20,(s,u,h)=>{const z=4+r()*6.5;put('pine',s,u,h-.4,z*.95,z,z*.95,0,r()*3)});
    scatter(1.6,7,4,(s,u,h)=>{const z=.2+r()*r()*1.2;put(r()<.7?'snowr':'rock',s,u,h,z*1.5,z,z*1.2,0,r()*3)})}
  inst.forEach((a,i)=>{for(const k in a){const [g,m,cast]=PROTO[k],o=new T.InstancedMesh(g,m,a[k].length);a[k].forEach((x,j)=>o.setMatrixAt(j,x));o.castShadow=!!cast;o.receiveShadow=!m.isMeshBasicMaterial;chunks[i].add(o)}});
  water=null;if(w===1){water=new T.Mesh(new T.PlaneGeometry(90,L.len+80),waterM);water.geometry.userData.own=1;water.rotation.x=-Math.PI/2;water.position.set(0,-8.2,-L.len/2);world.add(water)}
  for(const p of L.ramps){const o=new T.Group(),n=Math.max(1,Math.round(p.w/3.3)),ww=p.w/n;for(let i=0;i<n;i++){const m=new T.Mesh(wedge(ww-.12,p.h,p.len),rampM);m.position.x=(i-(n-1)/2)*ww;m.castShadow=m.receiveShadow=true;o.add(m)}place(o,p.s,p.u,0);live.push({s:p.s,o})}
  for(const p of L.pads){const o=new T.Mesh(padG,padM);place(o,p.s,p.u,.09+prof(secAt(p.s),p.s,p.u));live.push({s:p.s,o})}
  for(const q of L.obs){const o=MAKE[q.kind](r,q);live.push({s:q.s,o,q});world.add(o);moveOb(q,o,0)}
  for(const q of L.itens){const o=itemG(q.tipo).clone();q.o=o;o.position.set(cx(q.s)+q.u,by(q.s)+prof(secAt(q.s),q.s,q.u)+1.15,-q.s);o.userData.y=o.position.y;world.add(o);live.push({s:q.s,o,item:q})}
  for(const q of L.stars){const o=q.anel?new T.Mesh(anelG,anelM):new T.Mesh(starG,starM);q.o=o;const h=q.h||prof(secAt(q.s),q.s,q.u);o.position.set(cx(q.s)+q.u,by(q.s)+h+(q.anel?1.3:1.05),-q.s);o.castShadow=true;world.add(o);live.push({s:q.s,o,star:q})}
  const f=new T.Group();for(const d of[-1,1])for(const e of[-.5,.5]){mesh(B(.22,9,.22),PROTO.beam[1],d*8+e,4.5,0,f);for(let y=1;y<9;y+=1.3)if(e>0){const x=mesh(B(.1,1.6,.1),PROTO.beam[1],d*8,y,0,f);x.rotation.z=.75}}
  mesh(B(17,2.3,.3),checkA,0,8.2,0,f);const ln=mesh(new T.PlaneGeometry(13,3.2),checkB,0,.14,0,f);ln.rotation.x=-Math.PI/2;ln.castShadow=false;place(f,L.end,0,0);f.rotation.x=0;live.push({s:L.end,o:f});
  if(L.race){const g=new T.Mesh(new T.PlaneGeometry(13,1.6),checkB);g.rotation.x=-Math.PI/2;const h=new T.Group();h.add(g);place(h,33,0,.1);live.push({s:33,o:h})}
  trailReset()}
const waterM=mat('#4c6f6c',{normalMap:waterT,roughness:.08,metalness:.1});waterM.normalScale.set(1.5,1.5);
const bridgeM=pm('ferrugem','#fff',{vertexColors:true,metalness:.35,roughness:.62,side:T.DoubleSide});
const ck=(a,b)=>{const t=check.clone();t.repeat.set(a,b);t.needsUpdate=true;return mat('#fff',{map:t,roughness:.6})},checkA=ck(4,.6),checkB=ck(4,1);
const slope=s=>Math.atan(by(s+.5)-by(s-.5)),bend=s=>-Math.atan(cx(s+.5)-cx(s-.5));
function place(o,s,u,h){o.position.set(cx(s)+u,by(s)+h,-s);o.rotation.set(slope(s),bend(s),0,'YXZ');world.add(o)}
function wedge(w,h,l){const g=new T.BufferGeometry(),a=w/2,v=[],uv=[],quad=(p,q)=>{const[A,B,D,E]=p;v.push(...A,...B,...D,...B,...E,...D);uv.push(...q[0],...q[1],...q[2],...q[1],...q[3],...q[2])},z=[[.02,.02],[.05,.02],[.02,.05],[.05,.05]];
  quad([[-a,.12,0],[a,.12,0],[-a,h,-l],[a,h,-l]],[[0,0],[1,0],[0,1],[1,1]]);quad([[-a,0,0],[a,0,0],[-a,.12,0],[a,.12,0]],z);quad([[a,0,-l],[-a,0,-l],[a,h,-l],[-a,h,-l]],z);quad([[a,0,0],[a,0,-l],[a,.12,0],[a,h,-l]],z);quad([[-a,0,-l],[-a,0,0],[-a,h,-l],[-a,.12,0]],z);
  g.setAttribute('position',new T.Float32BufferAttribute(v,3));g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));g.computeVertexNormals();g.userData.own=1;return g}
const rampM=mat('#fff',{map:chev,normalMap:normalOf(chev.image,1.6),roughness:.5,metalness:.15,emissive:'#fff',emissiveMap:chev,emissiveIntensity:.12});
const padG=new T.PlaneGeometry(3.2,4.4);padG.rotateX(-Math.PI/2);const padT=tex(256,256,(g,w,h)=>{g.clearRect(0,0,w,h);g.fillStyle='rgba(10,40,60,.75)';g.fillRect(8,8,240,240);g.fillStyle='#6fe3ff';for(let i=0;i<3;i++){const y=24+i*74;g.beginPath();g.moveTo(40,y+54);g.lineTo(128,y);g.lineTo(216,y+54);g.lineTo(216,y+74);g.lineTo(128,y+24);g.lineTo(40,y+74);g.fill()}}),padM=new T.MeshBasicMaterial({map:padT,transparent:true,color:new T.Color(1.6,1.9,2.2),polygonOffset:true,polygonOffsetFactor:-2,polygonOffsetUnits:-2});
const starG=(()=>{const s=new T.Shape();for(let i=0;i<10;i++){const a=i*Math.PI/5+Math.PI/2,q=i%2?.25:.52;s[i?'lineTo':'moveTo'](Math.cos(a)*q,Math.sin(a)*q)}const g=new T.ExtrudeGeometry(s,{depth:.1,bevelSize:.07,bevelThickness:.08,bevelSegments:3});g.center();return g})(),starM=mat('#ffbe1a',{emissive:'#d98200',emissiveIntensity:.7,metalness:.8,roughness:.22});
// anel de ouro grande, para passar por dentro, e itens de força
const anelG=new T.TorusGeometry(1.28,.115,14,44),anelM=mat('#ffc933',{emissive:'#c97a00',emissiveIntensity:.75,metalness:.95,roughness:.16});
const itC={};function itemG(t){if(itC[t])return itC[t];const g=new T.Group(),em=(c,k=1)=>mat(c,{emissive:c,emissiveIntensity:k,roughness:.3}),ext=(pts,m,d=.14)=>{const s=new T.Shape();pts.forEach((p,i)=>s[i?'lineTo':'moveTo'](...p));const e=new T.ExtrudeGeometry(s,{depth:d,bevelSize:.05,bevelThickness:.05,bevelSegments:3});e.translate(0,0,-d/2);return mesh(e,m,0,0,0,g)};const cor={raio:'#ffd21a',nitro:'#2aa9ff',ima:'#ff3b2a',escudo:'#35e0a0'}[t];
  if(t==='raio')ext([[.12,.62],[-.34,-.06],[-.04,-.06],[-.16,-.62],[.34,.12],[.04,.12]],em(cor,1.1));
  if(t==='nitro'){const b=em(cor,.45);mesh(new T.CapsuleGeometry(.25,.5,8,22),b,0,-.08,0,g);mesh(CY(.1,.13,.2,14),cm.chrome,0,.47,0,g);mesh(B(.3,.06,.08),cm.chrome,0,.58,0,g);const f=mesh(CY(.257,.257,.2,22),em('#fff',.3),0,-.08,0,g)}
  if(t==='ima'){const a=mesh(new T.TorusGeometry(.33,.13,14,26,Math.PI),em(cor,.45),0,.08,0,g);for(const x of[-.33,.33]){mesh(CY(.13,.13,.26,16),em(cor,.45),x,-.04,0,g);mesh(CY(.132,.132,.2,16),em('#f2f2f5',.35),x,-.27,0,g)}}
  if(t==='escudo'){ext([[0,.56],[.42,.4],[.4,-.08],[.22,-.4],[0,-.58],[-.22,-.4],[-.4,-.08],[-.42,.4]],em(cor,.5));ext([[0,.34],[.07,.1],[.28,.1],[.11,-.05],[.18,-.28],[0,-.13],[-.18,-.28],[-.11,-.05],[-.28,.1],[-.07,.1]],em('#fff',.5),.22)}
  const k=bake(g),h=new T.Group();h.add(k);k.scale.setScalar(1.15);const d=new T.Mesh(new T.RingGeometry(.75,.98,36),new T.MeshBasicMaterial({color:new T.Color(cor).multiplyScalar(1.8),transparent:true,opacity:.85,side:T.DoubleSide}));d.rotation.x=-Math.PI/2;d.position.y=-1.02;h.add(d);return itC[t]=h}
const bolha=new T.Mesh(new T.SphereGeometry(2,32,20),new T.ShaderMaterial({transparent:true,depthWrite:false,blending:T.AdditiveBlending,vertexShader:'varying float f;void main(){vec3 n=normalize(normalMatrix*normal);vec4 p=modelViewMatrix*vec4(position,1.);f=1.-abs(dot(n,normalize(-p.xyz)));gl_Position=projectionMatrix*p;}',fragmentShader:'varying float f;void main(){float a=pow(f,2.2)*.85+.05;gl_FragColor=vec4(vec3(.15,1.,.65)*a*1.3,a);}'}));bolha.scale.set(.85,.62,1.15);bolha.visible=false;S.add(bolha);

/* ---------- obstáculos ---------- */
const barG=(()=>{const p=[[0,-1.3],[.9,-1.3],[.95,-1.34],[.98,-1.3],[.95,-1.24],[.94,-.5],[.99,-.44],[.94,-.38],[.94,.38],[.99,.44],[.94,.5],[.95,1.24],[.98,1.3],[.95,1.34],[.9,1.3],[0,1.3]].map(q=>new T.Vector2(...q));return scaleUV(new T.LatheGeometry(p,32),3,1.4)})(),barM=pm('ferrugem','#b0633f',{metalness:.45,roughness:.6});
const jerG=(()=>{const s=new T.Shape();[[-.85,0],[.85,0],[.8,.35],[.35,.75],[.25,1.6],[-.25,1.6],[-.35,.75],[-.8,.35]].forEach((p,i)=>s[i?'lineTo':'moveTo'](...p));const g=new T.ExtrudeGeometry(s,{depth:2.9,bevelSize:.05,bevelThickness:.05,bevelSegments:2});g.rotateY(Math.PI/2);g.center();g.translate(0,.82,0);return scaleUV(g,.45,.45)})(),jerM=pm('concreto','#cdbda6');
const yb=mat('#fff',{map:stripes('#e8a90c','#1d1a18'),roughness:.55}),rw=mat('#fff',{map:stripes('#f0ebe0','#b41d20'),roughness:.55}),wood=pm('casca','#7a5538'),signM=mat('#fff',{map:signT,transparent:true,roughness:.35}),bigRock=lump(5,.14,2);
const rockMs=['#b5a48f','#87935f','#b0754c','#c07a50','#a9b2bc','#777783'].map((c,i)=>pm('rocha',c));rockMs.forEach(m=>m.normalScale.set(1.8,1.8));
const once=f=>{let c;return()=>{c=c||bake(f());return c.clone()}};
const bBar=once(()=>{const o=new T.Group();mesh(B(3,.42,.07),yb,0,1.3,0,o);mesh(B(3,.28,.07),yb,0,.68,0,o);for(const x of[-1.1,1.1])for(const e of[-1,1]){const l=mesh(B(.1,1.7,.1),wood,x,.78,e*.25,o);l.rotation.x=e*-.3}for(const x of[-1.1,1.1])mesh(CY(.09,.09,.1,12),cm.amber,x,1.62,0,o);return o});
const bSign=once(()=>{const o=new T.Group();mesh(B(2.7,.5,.08),rw,0,.75,0,o);for(const x of[-1,1]){mesh(B(.08,1,.08),cm.steel,x,.45,0,o);mesh(B(.3,.12,.7),cm.black,x,.06,0,o)}[[-.7,2],[.65,2.7]].forEach(([x,y])=>{mesh(CY(.04,.04,y,8),cm.steel,x,y/2,0,o);mesh(new T.CircleGeometry(.52,32),signM,x,y,.06,o)});return o});
const heliB=once(()=>{const h=new T.Group(),w=mat('#f1ede4',{roughness:.25,metalness:.1}),k=cm.glass,red=mat('#b8181d',{roughness:.3});
  mesh(loft([[-1.45,.02,-.2,0,2.6],[-1.2,.42,-.5,.42,2.6],[-.5,.78,-.72,.78,2.7],[.4,.76,-.7,.84,2.7],[1,.42,-.28,.66,2.4],[1.6,.19,.12,.5,2],[3.1,.1,.24,.44,2],[3.2,.02,.3,.4,2]],50),w,0,0,0,h);mesh(loft([[-1.42,.02,-.02,.05,2.6],[-1.1,.44,-.2,.5,2.6],[-.5,.795,-.18,.8,2.7],[-.05,.8,-.12,.82,2.7],[.0,.02,.2,.3,2.6]],30),k,0,0,0,h);
  mesh(loft([[.1,.785,-.3,-.05,2.7],[.9,.52,-.12,.12,2.5]],8),red,0,0,0,h);mesh(B(.07,1.05,.5),red,0,.75,3.05,h).rotation.x=-.3;mesh(B(1.1,.05,.3),red,0,.36,2.7,h);
  for(const x of[-.68,.68]){const s=mesh(new T.CapsuleGeometry(.045,2.3,4,8),cm.steel,x,-1.2,-.1,h);s.rotation.x=Math.PI/2;for(const z of[-.6,.5]){const q=mesh(CY(.03,.03,.65,6),cm.steel,x*.86,-.93,z,h);q.rotation.z=x>0?.35:-.35}}mesh(CY(.09,.14,.42,10),cm.steel,0,1,0,h);mesh(new T.SphereGeometry(.05,8,8),cm.lamp,0,-.76,0,h);return h});
const rotG=B(5.4,.03,.2),bladeM=mat('#8c1418',{roughness:.4}),discM=new T.MeshBasicMaterial({color:'#5a1a1a',transparent:true,opacity:.16,side:T.DoubleSide,depthWrite:false}),discG=new T.CircleGeometry(2.7,36);discG.rotateX(-Math.PI/2);
const bombG=new T.SphereGeometry(.8,24,18),bombM=mat('#17151a',{roughness:.35,metalness:.5}),bombR=mat('#000',{emissive:'#ff3410',emissiveIntensity:4}),ringG=new T.TorusGeometry(.82,.09,8,30),spot=(()=>{const g=new T.PlaneGeometry(5,5);g.rotateX(-Math.PI/2);return g})(),spotM=new T.MeshBasicMaterial({map:glow,color:'#ff2a08',transparent:true,blending:T.AdditiveBlending,depthWrite:false});
const MAKE={
  bomb(){const o=new T.Group();mesh(bombG,bombM,0,.8,0,o);mesh(ringG,bombR,0,.8,0,o).rotation.x=Math.PI/2;mesh(CY(.12,.16,.3,10),bombR,0,1.65,0,o);const g=new T.Mesh(spot,spotM);g.position.y=.12;o.add(g);return o},
  barrel(){const o=new T.Group(),b=mesh(barG,barM);b.rotation.z=Math.PI/2;const r=new T.Group();r.add(b);r.position.y=.98;o.add(r);o.userData.roll=r;return o},
  block(){const o=new T.Group();mesh(jerG,jerM,0,0,0,o);return o},barrier:()=>bBar(),sign:()=>bSign(),
  rock(r){const o=new T.Group(),m=mesh(bigRock,rockMs[L.w],0,.95,0,o);m.scale.set(1.5,1.42,1.5);m.rotation.set(r()*3,r()*3,0);if(L.w===4){const s=mesh(PROTO.snowr[0],PROTO.snowr[1],0,1.75,0,o);s.scale.set(1.15,.5,1.1)}return o},
  heli(r,q){const o=new T.Group(),h=new T.Group();h.position.y=1.65;o.add(h);const b=heliB();b.rotation.y=Math.PI;h.add(b);const rt=new T.Group();rt.position.y=1.24;for(let i=0;i<2;i++)mesh(rotG,bladeM,0,0,0,rt).rotation.y=i*Math.PI/2;h.add(rt);const d=new T.Mesh(discG,discM);d.position.y=1.24;h.add(d);const t=new T.Group();t.position.set(.14,.95,-3.15);mesh(B(.03,1.1,.1),bladeM,0,0,0,t);h.add(t);h.rotation.y=q.u<0?2.2:-2.2;h.scale.setScalar(.92);o.userData={rot:rt,tail:t,h};return o}};
function moveOb(q,o,dt){const u=obU(q,G.t),d=o.userData;
  if(q.hit){const e=G.t-q.hit;if(e>1.6){o.visible=false;return}o.position.x+=q.dir*13*dt;o.position.y+=(11-24*e)*dt;o.position.z-=22*dt;o.rotation.x-=7*dt;o.rotation.z-=q.dir*6*dt}
  else{const h=prof(secAt(q.s),q.s,u);o.position.set(cx(q.s)+u,by(q.s)+(q.kind==='heli'?0:h),-q.s);o.rotation.set(0,bend(q.s),0);
    if(d.roll){const k=q.amp?Math.atan2(prof(secAt(q.s),q.s,u+.4)-prof(secAt(q.s),q.s,u-.4),.8):0;o.rotation.z=k;d.roll.rotation.y=q.amp?Math.PI/2:.12;d.roll.children[0].rotation.x=q.amp?-(u-q.u)*1.05:0}}
  if(q.born&&!q.hit){const e=G.t-q.born;o.position.y+=Math.max(0,2.2-e*7);o.children[1].scale.setScalar(1+.08*Math.sin(G.t*14))}
  if(d.rot){d.rot.rotation.y+=dt*26;d.tail.rotation.x+=dt*30;d.h.position.y=1.65+Math.sin(G.t*2.4+q.ph)*.16;d.h.rotation.z=q.hit?0:-Math.cos(G.t*q.w*2+q.ph)*.16}}

/* ---------- marcas de pneu, partículas e clima ---------- */
const TN=80,trP=new Float32Array(TN*12),trC=new Float32Array(TN*16),trG=new T.BufferGeometry();let trail=[];
trG.setAttribute('position',new T.BufferAttribute(trP,3));trG.setAttribute('color',new T.BufferAttribute(trC,4));{const ix=[];for(let i=0;i<TN-1;i++)for(const k of[0,2]){const a=i*4+k;ix.push(a,a+4,a+1,a+1,a+4,a+5)}trG.setIndex(ix)}
const trM=new T.Mesh(trG,new T.MeshBasicMaterial({vertexColors:true,transparent:true,depthWrite:false,side:T.DoubleSide,polygonOffset:true,polygonOffsetFactor:-2,polygonOffsetUnits:-2}));trM.frustumCulled=false;S.add(trM);
function trailReset(){trail=[]}
function trailStep(){const on=!G.air&&!G.ramp&&!G.falling,l=trail[0];if(!l||G.s-l.s>.5||G.s<l.s){if(l&&G.s<l.s)trail=[];const q={s:G.s,on,p:[]};for(const o of[-.98,-.64,.64,.98]){const u=G.u+o,g=on?ground(G.s,u):null;q.p.push(cx(G.s)+u,(g??G.y)+.035,-G.s)}trail.unshift(q);if(trail.length>TN)trail.pop()}
  for(let i=0;i<TN;i++){const q=trail[Math.min(i,trail.length-1)];for(let j=0;j<4;j++){const a=i*4+j;trP[a*3]=q.p[j*3];trP[a*3+1]=q.p[j*3+1];trP[a*3+2]=q.p[j*3+2];trC[a*4]=.03;trC[a*4+1]=.02;trC[a*4+2]=.015;trC[a*4+3]=q.on&&i<trail.length?.42*(1-i/TN):0}}
  trG.attributes.position.needsUpdate=trG.attributes.color.needsUpdate=true}
const PN=240,pP=new Float32Array(PN*3),pC=new Float32Array(PN*4),pS=new Float32Array(PN),pG=new T.BufferGeometry(),parts=[...Array(PN)].map(()=>({l:0,v:[0,0,0],c:new T.Color()}));let pi=0;
pG.setAttribute('position',new T.BufferAttribute(pP,3));pG.setAttribute('col',new T.BufferAttribute(pC,4));pG.setAttribute('sz',new T.BufferAttribute(pS,1));
const pM=new T.ShaderMaterial({uniforms:{h:{value:800},t:{value:glow}},transparent:true,depthWrite:false,vertexShader:'attribute vec4 col;attribute float sz;uniform float h;varying vec4 c;void main(){c=col;vec4 m=modelViewMatrix*vec4(position,1.);gl_Position=projectionMatrix*m;gl_PointSize=min(sz*h/max(.5,-m.z),h*.5);}',fragmentShader:'uniform sampler2D t;varying vec4 c;void main(){gl_FragColor=vec4(c.rgb,c.a*texture2D(t,gl_PointCoord).a);\n#include <tonemapping_fragment>\n#include <colorspace_fragment>\n}'});
const pts=new T.Points(pG,pM);pts.frustumCulled=false;S.add(pts);
function puff(x,y,z,c,o={}){const i=pi=(pi+1)%PN,p=parts[i];p.c.set(c);if(o.hot)p.c.multiplyScalar(o.hot);pP[i*3]=x;pP[i*3+1]=y;pP[i*3+2]=z;p.l=p.L=o.l||.6;p.z=o.z||.5;p.gr=o.gr??2.4;p.a=o.a??.4;p.v=o.v||[(Math.random()-.5)*2,1+Math.random(),0];p.g=o.g||0}
function partStep(dt){for(let i=0;i<PN;i++){const p=parts[i];if(p.l<=0){pC[i*4+3]=0;pS[i]=0;continue}p.l-=dt;p.v[1]-=p.g*dt;for(let k=0;k<3;k++)pP[i*3+k]+=p.v[k]*dt;const q=1-p.l/p.L;pS[i]=p.z+p.gr*q;pC[i*4]=p.c.r;pC[i*4+1]=p.c.g;pC[i*4+2]=p.c.b;pC[i*4+3]=Math.max(0,p.a*(1-q))}for(const k of['position','col','sz'])pG.attributes[k].needsUpdate=true}
const burst=(n,cols,pow,hot=1,m=me)=>{const q=m.root.position;for(let i=0;i<n;i++)puff(q.x,q.y+.8,q.z,cols[i%cols.length],{l:.9,z:.2,gr:0,a:1,g:14,hot,v:[(Math.random()-.5)*pow,Math.random()*pow*.9+2,-G.speed*.7+(Math.random()-.5)*pow]})};
// clima: poeira no ar, neve ou chuva em volta da câmera
const AIR=[['#ffe9c0',260,.05,[.4,-.15,0],.55,0],['#e8f5d0',200,.06,[.3,-.5,0],.5,0],['#ffd890',320,.07,[.2,-.25,0],.7,0],['#ffd9a8',320,.06,[2.2,-.1,.4],.5,0],['#ffffff',900,.11,[1.4,-3.2,0],.95,0],['#9fb4e8',900,0,[.6,-26,0],.3,1]];let air=null;
function weather(){if(air){S.remove(air);air.geometry.dispose();air.material.dispose()}const [c,n,z,v,a,rain]=AIR[L.w],p=[],e=[];for(let i=0;i<n;i++){const q=[Math.random()*36,Math.random()*22,Math.random()*46];for(let k=0;k<=rain;k++){p.push(...q);e.push(k)}}
  const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.setAttribute('e',new T.Float32BufferAttribute(e,1));
  const m=new T.ShaderMaterial({uniforms:{t:{value:0},c:{value:C(c)},v:{value:new T.Vector3(...v)},k:{value:new T.Vector3()},h:{value:800},z:{value:z},a:{value:a}},transparent:true,depthWrite:false,vertexShader:`uniform float t,h,z;uniform vec3 v,k;attribute float e;varying float f;void main(){vec3 b=vec3(36.,22.,46.);vec3 o=k-vec3(18.,8.,43.);vec3 p=mod(position+v*t-o,b)+o;${rain?'p.y+=e*.75;p.x-=e*.02;':'p.x+=sin(t*1.3+position.z*3.)*.25;'}vec4 m=viewMatrix*vec4(p,1.);gl_Position=projectionMatrix*m;gl_PointSize=z*h/max(.6,-m.z);f=smoothstep(43.,20.,-m.z)*smoothstep(.8,3.,-m.z);}`,fragmentShader:`uniform vec3 c;uniform float a;varying float f;void main(){${rain?'float d=1.;':'float d=smoothstep(.5,.1,length(gl_PointCoord-.5));'}gl_FragColor=vec4(c,a*f*d);\n#include <tonemapping_fragment>\n#include <colorspace_fragment>\n}`});
  air=new(rain?T.LineSegments:T.Points)(g,m);air.frustumCulled=false;S.add(air)}

/* ---------- carros em cena ---------- */
let me=null,rivals=[];
const label=(txt,c)=>{const t=tex(256,64,g=>{g.font='800 34px Nunito,sans-serif';g.textAlign='center';g.textBaseline='middle';g.lineWidth=8;g.strokeStyle='rgba(20,12,8,.8)';g.strokeText(txt,128,32);g.fillStyle='#fff';g.fillText(txt,128,32)}),s=new T.Sprite(new T.SpriteMaterial({map:t,transparent:true,depthWrite:false,fog:false,toneMapped:false}));s.scale.set(2.6,.65,1);s.position.y=2.5;return s};
const myCfg=()=>({car:save.car,paint:save.paint,decal:save.decal,rim:save.rim,wing:save.wing,pil:save.pil|0,num:7});
function setMe(){const par=me&&me.root.parent;if(me)me.free();me=makeCar(myCfg());(par||S).add(me.root)}
function addObs(q){const o=MAKE[q.kind](Math.random,q);world.add(o);live.push({s:q.s,o,q});moveOb(q,o,0)}
function setRivals(list){for(const r of rivals)r.free();rivals=list?list.map((q,i)=>{const m=makeCar(Object.assign({num:[23,8,41,12,5][i]},q));S.add(m.root);m.tag=label(q.name);m.root.add(m.tag);return m}):[];for(const m of MATS)m.envMapIntensity=WORLDS[L.w].env*(m===roadM?.8:1)}

/* ---------- câmera e quadro ---------- */
let shake=0,snap=true,camY=0,camU=0,frames=0,introK=1;const PV=new T.Vector3();
const DUST=['#b5a68e','#8f6a50','#d3a274','#d9a878','#eef3f8','#6a7288'],hzY=v=>v;
function draw(dt){
  const s=G.s,W=WORLDS[L.w],k7=snap?1:1-Math.exp(-dt*7),port=cam.aspect<.8;
  const yawOf=c=>bend(c.s)-Math.atan2(c.uv,Math.max(14,c.speed))*.75;
  poseCar(me,G,dt,yawOf(G));me.root.visible=!(G.inv>0&&G.state!=='over'&&Math.sin(G.t*38)>.35);
  rivals.forEach((m,i)=>{const c=RV[i];if(!c){m.root.visible=false;return}const d=c.s-s;if(c.fora){m.root.visible=false;return}m.root.visible=d>-5.5&&d<170&&!(c.inv>0&&Math.sin(G.t*38)>.35);if(!m.root.visible)return;poseCar(m,c,dt,yawOf(c));m.tag.visible=d>2.5&&d<60;const z=clamp(d/16,.8,2.6);m.tag.scale.set(2.6*z,.65*z,1);m.tag.position.y=2.2+z*.35;if(c.boss){m.tag.visible=false;if(c.cansado&&frames%4===0){const p=m.root.position;puff(p.x+(Math.random()-.5)*1.5,p.y+2.2,p.z+1,'#e8e8ea',{a:.6,z:.8,l:.9,v:[Math.random()-.5,2.5,-c.speed*.5]})}}
    if(!c.air&&c.speed>12&&frames%5===i&&d<60){const q=m.root.position;puff(q.x,q.y+.15,q.z+1.2,DUST[L.w],{a:.26,z:.5,l:.7,v:[(i%2-.5)*2,.8,-c.speed*.6]})}});
  const D=port?9.6:8.4,H=port?4.5:3.5;camY+=((G.falling?camY:lerp(by(s),G.y,.72))-camY)*k7;camU+=(G.u*.78-camU)*(snap?1:1-Math.exp(-dt*8));
  const sb=s-D;shake=Math.max(0,shake-dt*1.5);const sh=shake*shake*2+(G.boost&&!calm?.035:0);
  cam.position.set(cx(Math.max(0,sb))+camU+(Math.random()-.5)*sh,camY+H+(Math.random()-.5)*sh,-sb);
  if(introK<1&&!calm){const e=1-Math.pow(1-introK,3),a=lerp(2.5,0,e),d=lerp(7.5,D,e);cam.position.set(cx(s)+G.u+Math.sin(a)*d*(1-e*.0)+lerp(0,cx(Math.max(0,sb))+camU-cx(s)-G.u,e),camY+lerp(1.3,H,e),-s+Math.cos(a)*d)}
  cam.up.set(calm?0:-Math.sin(G.roll*.25+G.uv*.0016),1,0);
  const e2=introK<1&&!calm?sm(.2,1,introK):1;cam.lookAt(lerp(cx(s)+G.u,cx(s+9)+camU*.9,e2),camY+lerp(.7,port?.55:.9,e2),-(s+9*e2));
  const f=(port?66:54)+(calm?0:clamp((G.speed-20)*.35+G.kick*30+(G.boost?9:0),0,20));if(Math.abs(cam.fov-f)>.05){cam.fov=snap?f:lerp(cam.fov,f,Math.min(1,dt*4));cam.updateProjectionMatrix()}snap=false;
  sun.target.position.set(cx(s+16),by(s),-(s+16));sun.position.copy(sun.target.position).add(PV.set(-26,42,-32));
  if(W.night){fill.position.set(cx(s)+G.u+1.5,G.y+4.2,-s+4.5);head.position.set(cx(s)+G.u,G.y+1.2,-s-1.4);head.target.position.set(cx(s+22)+G.u,G.y-1,-s-22)}
  for(const c of chunks)c.visible=c.userData.s<s+S.fog.far+10&&c.userData.s+CH>s-16;
  for(const l of live){const d=l.s-s;l.o.visible=d<160&&d>-10&&!(l.star&&l.star.got)&&!(l.item&&l.item.got)&&!(l.q&&l.q.hit&&G.t-l.q.hit>1.6);if(l.o.visible){if(l.star){const q=l.star;l.o.rotation.y=q.anel?Math.sin(G.t*2+l.s*.1)*.22:Math.sin(G.t*3+l.s*.2)*.7;if(q.mv)l.o.position.set(cx(q.s)+q.u,by(q.s)+q.h+(q.anel?1.3:1.05),-q.s)}else if(l.item){l.o.children[0].rotation.y=G.t*2.4+l.s;l.o.children[0].position.y=Math.sin(G.t*3+l.s)*.1}else if(l.q)moveOb(l.q,l.o,dt)}}
  if(water)waterT.offset.y+=dt*.6;wind.value=G.t;trailStep();
  const q=me.root.position;if(!G.air&&G.speed>12&&!G.falling)for(const e of[-.8,.8])if((frames+(e>0))%2===0)puff(q.x+e,G.y+.12,q.z+1.1,DUST[L.w],{a:.17,z:.35,l:.7,v:[e*1.5,.9,-G.speed*.55]});
  bolha.visible=G.escudo&&me.root.visible;if(bolha.visible)bolha.position.set(q.x,q.y+.75,q.z);
  if(G.ima>0&&frames%3===0){const a=G.t*9;puff(q.x+Math.cos(a)*1.5,q.y+.8+Math.sin(a)*.5,q.z-1,'#ff5a4a',{a:.9,z:.16,gr:0,l:.3,hot:2,v:[-Math.cos(a)*4,0,-G.speed*.9]})}
  if(G.boost||G.kick>.3)puff(q.x+(Math.random()-.5)*.6,G.y+.55,q.z+1.7,Math.random()<.5?'#ff8a2a':'#6fc4ff',{a:.9,z:.22,gr:.2,l:.35,hot:3,v:[(Math.random()-.5)*2,Math.random(),-G.speed*.4]});
  partStep(dt);pM.uniforms.h.value=innerHeight*px/(2*Math.tan(cam.fov*Math.PI/360));if(air){const u=air.material.uniforms;u.t.value=G.t;u.k.value.copy(cam.position);u.h.value=pM.uniforms.h.value}
  cam.updateMatrixWorld();PV.set(q.x,q.y+.7,q.z).project(cam);post.car.set(PV.x*.5+.5,PV.y*.5+.5);post.b=calm||G.state==='grid'?0:(clamp((G.speed-14)/50,0,.3)*.5+(G.boost?.13:0)+G.kick*.15)*(port?.7:.45);
  post.draw(S,cam,G.t,W.night)}

/* ---------- garagem 3D ---------- */
let gA=.6,gV=0;
{const f=new T.Mesh(new T.CircleGeometry(14,48),pm('concreto','#5a5654',{roughness:.5}));scaleUV(f.geometry,6,6);f.rotation.x=-Math.PI/2;f.receiveShadow=true;const p=mesh(CY(2.5,2.6,.12,64),mat('#2a2a2e',{metalness:.7,roughness:.35}),0,.06,0),ring=new T.Mesh(new T.TorusGeometry(2.56,.025,8,90),mat('#ffb347',{emissive:'#ff9a2a',emissiveIntensity:5}));ring.rotation.x=Math.PI/2;ring.position.y=.12;
 const wall=new T.Mesh(new T.CylinderGeometry(13,13,9,40,1,true),pm('concreto','#6a5c52',{side:T.BackSide}));scaleUV(wall.geometry,12,2);wall.position.y=4.5;const k=new T.SpotLight('#fff1dc',620,30,.6,.6,1.6);k.position.set(5,8,5);k.target.position.set(0,.5,0);k.castShadow=true;k.shadow.mapSize.set(1024,1024);k.shadow.bias=-.0004;const r=new T.SpotLight('#9cc4ff',420,30,.7,.8,1.6);r.position.set(-6,5,-5);r.target.position.set(0,.5,0);GS.add(f,p,ring,wall,k,k.target,r,r.target);GS.fog=new T.Fog('#3a302a',11,26);GS.background=C('#3a302a')}
function garIn(on){if(on){R.toneMappingExposure=1.05;GS.environment=studio();for(const m of MATS)m.envMapIntensity=2;GS.add(me.root)}else{R.toneMappingExposure=WORLDS[L.w].night?1.65:1.05;S.add(me.root);for(const m of MATS)m.envMapIntensity=WORLDS[L.w].env*(m===roadM?.8:1)}}
let pilo=null,piloI=-1;
function drawGarage(dt){const vp=tab==='pil';if(vp&&piloI!==save.pil){if(pilo)pilo.removeFromParent();pilo=makePilot(piloI=save.pil);GS.add(pilo)}if(pilo)pilo.visible=vp;gA+=(gV+(calm?0:.25))*dt;gV*=1-Math.min(1,dt*3);me.root.position.set(0,vp?0:.12,vp?-3.6:0);me.root.rotation.set(0,vp?.9:gA,0);if(vp){pilo.position.set(0,.12,1.2);pilo.rotation.y=Math.sin(gA)*.55}me.root.visible=true;for(const f of me.flames)f.visible=false;me.body.position.y=0;me.body.rotation.set(0,0,0);me.fen.position.set(0,0,0);me.fen.rotation.set(0,0,0);for(const w of me.wheels){w.piv.position.y=w.y;w.piv.rotation.y=w.front?w.lock:0}
  const a=innerWidth/innerHeight,up=a<1;gcam.aspect=a;gcam.fov=up?46:32;gcam.position.set(0,vp?1.5:2.5,vp?(up?5.4:6.2):up?8.6:9);gcam.setViewOffset(innerWidth,innerHeight,up?0:innerWidth*.2,up?innerHeight*.2:0,innerWidth,innerHeight);gcam.lookAt(0,vp?1:.75,0);gcam.updateProjectionMatrix();post.b=0;post.glow=.1;post.draw(GS,gcam,G.t,false);post.glow=.55}
