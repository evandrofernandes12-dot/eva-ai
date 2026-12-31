// Modelos dos carros, rodas e personalização.
function merge(gs){const p=[],n=[],u=[],ix=[];let o=0;for(const g of gs){for(const v of g.attributes.position.array)p.push(v);for(const v of g.attributes.normal.array)n.push(v);for(const v of g.attributes.uv.array)u.push(v);const c=g.attributes.position.count,I=g.index?g.index.array:null;if(I)for(const i of I)ix.push(i+o);else for(let i=0;i<c;i++)ix.push(i+o);o+=c}
  const r=new T.BufferGeometry();r.setAttribute('position',new T.Float32BufferAttribute(p,3));r.setAttribute('normal',new T.Float32BufferAttribute(n,3));r.setAttribute('uv',new T.Float32BufferAttribute(u,2));r.setIndex(ix);return r}
// junta as peças por material para desenhar rápido
function bake(g){g.updateMatrixWorld(true);const inv=g.matrixWorld.clone().invert(),by=new Map(),out=new T.Group();g.traverse(o=>{if(!o.isMesh)return;const q=o.geometry.clone().applyMatrix4(inv.clone().multiply(o.matrixWorld));if(!by.has(o.material))by.set(o.material,[]);by.get(o.material).push(q)});
  for(const [m,a] of by){const o=new T.Mesh(merge(a),m);o.castShadow=o.receiveShadow=true;out.add(o)}return out}
const mesh=(g,m,x=0,y=0,z=0,p)=>{const o=new T.Mesh(g,m);o.position.set(x,y,z);o.castShadow=o.receiveShadow=true;if(p)p.add(o);return o};
const B=(x,y,z)=>new T.BoxGeometry(x,y,z),CY=(a,b,h,n=12)=>new T.CylinderGeometry(a,b,h,n);

// casca lisa por seções: [z, meia largura, base, topo, quadratura]
function loft(st,rings=44,n=36){const p=[],uv=[],ix=[],z0=st[0][0],z1=st[st.length-1][0];
  const at=(i,k)=>{const f=clamp(i,0,st.length-1.0001),a=f|0,t=f-a,P=st[Math.max(0,a-1)][k],Q=st[a][k],R=st[a+1][k],S=st[Math.min(st.length-1,a+2)][k];const h=.5*(2*Q+(R-P)*t+(2*P-5*Q+4*R-S)*t*t+(3*Q-P-3*R+S)*t*t*t);return k===1?Math.max(.01,h):h};
  for(let i=0;i<=rings;i++){const f=i/rings*(st.length-1),z=at(f,0),hw=at(f,1),yb=at(f,2),yt=at(f,3),pw=2/at(f,4),my=(yb+yt)/2,hy=(yt-yb)/2;for(let j=0;j<=n;j++){const a=-Math.PI/2+j/n*Math.PI*2,c=Math.cos(a),s=Math.sin(a);p.push(hw*Math.sign(c)*Math.pow(Math.abs(c),pw),my+hy*Math.sign(s)*Math.pow(Math.abs(s),pw),z);uv.push(1-j/n,1-(z-z0)/(z1-z0));if(i<rings&&j<n){const q=i*(n+1)+j;ix.push(q,q+1,q+n+1,q+1,q+n+2,q+n+1)}}}
  const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));g.setIndex(ix);g.computeVertexNormals();return g}

const cm={black:mat('#141313',{roughness:.75}),rub:pm('asfalto','#25231f',{roughness:.95}),chrome:mat('#cfcdc8',{metalness:1,roughness:.18}),steel:mat('#77757a',{metalness:.9,roughness:.42}),seat:mat('#3a1d14',{roughness:.7}),glass:mat('#0d1216',{metalness:.2,roughness:.05}),lamp:mat('#ff2a14',{emissive:'#ff1a08',emissiveIntensity:2.2,roughness:.3}),amber:mat('#ff9a2a',{emissive:'#ff6a00',emissiveIntensity:1.2,roughness:.3}),head:mat('#fff',{emissive:'#fff2d0',emissiveIntensity:1.6,roughness:.2}),plate:mat('#e9e4d6',{roughness:.5}),skin:mat('#c98f68'),suit:mat('#27447e'),dark:mat('#1b1512',{roughness:1})};
function drawPaint(g,p,d,num){const w=512,h=512,a=p[1],b=p[2];g.globalAlpha=1;g.fillStyle=a;g.fillRect(0,0,w,h);g.fillStyle=b;
  if(d===1){g.fillRect(212,0,34,h);g.fillRect(266,0,34,h)}
  if(d===2)for(const m of[1,-1]){g.save();g.translate(256,0);g.scale(m,1);g.beginPath();[[110,40],[150,40],[128,190],[160,170],[118,400],[126,250],[96,270]].forEach(q=>g.lineTo(...q));g.fill();g.restore()}
  if(d===3){for(let k=0;k<2;k++){g.fillStyle=k?b:'#ff8a1a';const s=k?.72:1;g.beginPath();g.moveTo(0,0);for(let x=0;x<=w;x+=32){g.quadraticCurveTo(x+4,150*s,x+16,(230+((x*7)%90))*s);g.quadraticCurveTo(x+22,120*s,x+32,90*s)}g.lineTo(w,0);g.fill()}}
  if(d===4){for(let y=0;y<16;y++)for(let x=0;x<6;x++)if((x+y)%2)g.fillRect(160+x*32,y*32,32,32)}
  if(d===5){const r=rng(9);for(let i=0;i<70;i++){g.fillStyle=[b,'rgba(0,0,0,.45)',a][i%3];g.beginPath();g.ellipse(r()*w,r()*h,20+r()*42,12+r()*20,r()*3,0,7);g.fill()}}
  if(num){g.fillStyle='#f6f1e4';g.beginPath();g.arc(256,150,46,0,7);g.fill();g.fillStyle='#161310';g.font='400 62px "Lilita One",sans-serif';g.textAlign='center';g.textBaseline='middle';g.fillText(num,256,154)}
  // poeira grudada na parte de baixo e atrás
  let q=g.createLinearGradient(0,0,130,0);q.addColorStop(0,'rgba(92,70,50,.85)');q.addColorStop(1,'rgba(92,70,50,0)');g.fillStyle=q;g.fillRect(0,0,130,h);q=g.createLinearGradient(w,0,w-130,0);q.addColorStop(0,'rgba(92,70,50,.85)');q.addColorStop(1,'rgba(92,70,50,0)');g.fillStyle=q;g.fillRect(w-130,0,130,h);
  const s=rng(4);for(let i=0;i<420;i++){g.fillStyle='rgba(84,64,46,'+s()*.35+')';g.beginPath();g.arc(s()*w,h-s()*s()*h,s()*2.6,0,7);g.fill()}}

// paralama boleado: ombro redondo que nasce na carroceria, afina nas pontas e tem o vão da roda recortado
function fenderGeo(R0,x0,x1,H){const p=[],uv=[],ix=[],N=36,M=24,ri=R0*1.19,W=x1-x0;for(let i=0;i<=N;i++){const f=i/N,a=lerp(.3,Math.PI-.16,f),e=Math.pow(Math.max(0,Math.sin(Math.PI*f)),.55),h=.012+H*e,w=W*(.62+.38*e);for(let j=0;j<=M;j++){let x,r;const k=w*.36;if(j<=8){const q=j/8*Math.PI/2;x=x0+k*(1-Math.cos(q));r=ri-.26*e+(h+.26*e)*Math.sin(q)}else if(j<=21){const q=(j-8)/13*Math.PI/2;x=x0+k+(w-k)*Math.pow(Math.sin(q),.85);r=ri+h*Math.pow(Math.cos(q),.85)}else{x=x0+w*(1-(j-21)/3*.5);r=ri}p.push(x,R0+Math.sin(a)*r,-Math.cos(a)*r);uv.push(f,j/M);if(i<N&&j<M){const q=i*(M+1)+j;ix.push(q,q+1,q+M+1,q+1,q+M+2,q+M+1)}}}
  const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));g.setIndex(ix);g.computeVertexNormals();return g}

const wheelC={};
function wheelOf(style,big){const k=style+'_'+big;if(wheelC[k])return wheelC[k];const g=new T.Group(),R0=big,W=big*.78;
  const pr=[[.62,-W*.5],[.86,-W*.55],[.97,-W*.46],[1,-W*.25],[1,W*.25],[.97,W*.46],[.86,W*.55],[.62,W*.5]].map(q=>new T.Vector2(q[0]*R0,q[1]));const t=mesh(new T.LatheGeometry(pr,40),cm.rub,0,0,0,g);t.rotation.z=Math.PI/2;
  const lug=B(W*.46,R0*.09,R0*.13);for(let i=0;i<22;i++)for(const d of[-1,1]){const a=(i+(d>0?.5:0))/22*Math.PI*2,l=mesh(lug,cm.rub,d*W*.27,Math.sin(a)*R0*1.0,Math.cos(a)*R0*1.0,g);l.rotation.set(-a+Math.PI/2,0,0);l.rotation.order='XYZ'}
  const rm=RIMS[style],m=mat(rm[2],{metalness:style===3?.4:.95,roughness:.25}),ring=mesh(new T.TorusGeometry(R0*.62,R0*.05,8,32),m,W*.42,0,0,g);ring.rotation.y=Math.PI/2;const r2=ring.clone();r2.position.x=-W*.42;g.add(r2);const brl=mesh(new T.CylinderGeometry(R0*.62,R0*.62,W*.8,28,1,true),m,0,0,0,g);brl.rotation.z=Math.PI/2;m.side=T.DoubleSide;
  for(const d of[-1,1]){const x=d*W*.36;const hub=mesh(CY(R0*.13,R0*.15,W*.2,14),m,x,0,0,g);hub.rotation.z=Math.PI/2;
    const spokes=(n,w,th)=>{for(let i=0;i<n;i++){const a=i/n*Math.PI*2,s=mesh(B(W*.12,R0*.56,w),m,x,Math.cos(a)*R0*.34,Math.sin(a)*R0*.34,g);s.rotation.x=a}};
    if(style===0){const c=mesh(CY(R0*.5,R0*.58,W*.1,20),m,x*.8,0,0,g);c.rotation.z=Math.PI/2;for(let i=0;i<8;i++){const a=i/8*6.283,h=mesh(CY(R0*.07,R0*.07,W*.14,8),cm.black,x*.86,Math.cos(a)*R0*.38,Math.sin(a)*R0*.38,g);h.rotation.z=Math.PI/2}}
    if(style===1)spokes(5,R0*.17);if(style===2)spokes(14,R0*.045);if(style===3){const c=mesh(CY(R0*.6,R0*.6,W*.08,30),m,x,0,0,g);c.rotation.z=Math.PI/2;const o=mesh(new T.TorusGeometry(R0*.4,R0*.03,6,30),cm.chrome,x+d*W*.05,0,0,g);o.rotation.y=Math.PI/2}
    if(style===4){spokes(6,R0*.09);for(let i=0;i<6;i++)for(const e of[-1,1]){const a=(i+.5)/6*6.283,s=mesh(B(W*.1,R0*.34,R0*.05),m,x,Math.cos(a)*R0*.46,Math.sin(a)*R0*.46,g);s.rotation.x=a+e*.5}}}
  const disc=mesh(CY(R0*.4,R0*.4,.03,24),cm.steel,0,0,0,g);disc.rotation.z=Math.PI/2;return wheelC[k]=bake(g)}

const flameG=(()=>{const g=new T.ConeGeometry(.13,1.1,14,1,true);g.rotateX(Math.PI/2);g.translate(0,0,.55);return g})();
const flameM=new T.ShaderMaterial({transparent:true,depthWrite:false,blending:T.AdditiveBlending,side:T.DoubleSide,vertexShader:'varying float z;void main(){z=position.z/1.1;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',fragmentShader:'varying float z;void main(){float a=pow(1.-clamp(z,0.,1.),1.6);gl_FragColor=vec4(mix(vec3(3.2,.7,.1),vec3(1.2,2.4,5.),smoothstep(.55,.0,z))*a,a);}'});
const blobM=new T.MeshBasicMaterial({map:glow,color:'#000',transparent:true,opacity:.62,depthWrite:false,polygonOffset:true,polygonOffsetFactor:-3,polygonOffsetUnits:-3});

// cfg: {car,paint,decal,rim,wing,num}
function makeCar(cfg){
  const type=CARS[cfg.car].type,P=PAINTS[cfg.paint]||PAINTS[0],root=new T.Group(),b=new T.Group();root.rotation.order='YXZ';
  const cnv=document.createElement('canvas');cnv.width=cnv.height=512;drawPaint(cnv.getContext('2d'),P,cfg.decal,cfg.num);
  const clear={roughness:.42,metalness:.12,clearcoat:1,clearcoatRoughness:.06},pmat=(o)=>{const m=new T.MeshPhysicalMaterial(Object.assign({},clear,o));MATS.push(m);return m};
  const paint=pmat({map:wrap(cnv)}),plain=pmat({color:P[1],side:T.DoubleSide}),trim=pmat({color:P[2]});
  const tube=(pts,r,m=cm.chrome)=>mesh(new T.TubeGeometry(new T.CatmullRomCurve3(pts.map(p=>new T.Vector3(...p)),false,'catmullrom',.25),26,r,8),m,0,0,0,b);
  const wheelR=type==='jipe'?.5:.43,wx=type==='jipe'?1.02:type==='cupe'?.9:.88,wz=type==='jipe'?[-.92,.9]:[-.9,.86],pipes=[];
  const fb=new T.Group(),fender=(x,z,sx)=>{const d=Math.sign(x);mesh(fenderGeo(wheelR,d*sx,d*(wx+wheelR*.3),type==='cupe'?.13:.17),plain,0,0,z,fb)};
  const lamp=(x,y,z,r=.1)=>{const l=mesh(CY(r,r,.06,18),cm.lamp,x,y,z,b);l.rotation.x=Math.PI/2;mesh(new T.TorusGeometry(r*1.05,.022,8,20),cm.chrome,x,y,z+.02,b)};
  const exhaust=(x,y,z,r=.06)=>{const e=mesh(CY(r,r,.42,14),cm.chrome,x,y,z,b);e.rotation.x=Math.PI/2;const i=mesh(CY(r*.78,r*.78,.02,12),cm.black,x,y,z+.212,b);i.rotation.x=Math.PI/2;pipes.push([x,y,z+.2])};
  const plate=(y,z)=>{mesh(B(.4,.15,.025),cm.plate,0,y,z,b);mesh(B(.3,.035,.03),cm.black,0,y,z,b)};
  const driver=new T.Group();
  mesh(B(1.2,.1,2.3),cm.dark,0,.36,0,b);for(const z of wz){const a=mesh(CY(.045,.045,1.5,8),cm.steel,0,wheelR,z,b);a.rotation.z=Math.PI/2;for(const x of[-.52,.52]){const s=mesh(new T.TorusGeometry(.075,.018,6,14),cm.steel,x,wheelR+.1,z,b);s.rotation.x=Math.PI/2;for(let i=1;i<5;i++){const q=s.clone();q.position.y+=i*.055;b.add(q)}}}
  if(type==='buggy'){
    mesh(loft([[-1.5,.02,.56,.62,2.6],[-1.44,.4,.47,.74,2.8],[-1.1,.5,.4,.9,2.7],[-.6,.55,.36,1,2.7],[-.36,.56,.36,.98,2.8],[-.26,.56,.36,.76,3],[.42,.56,.36,.76,3],[.5,.56,.36,1.06,2.8],[.8,.54,.38,1.1,2.6],[1.15,.48,.44,.95,2.6],[1.36,.36,.5,.76,2.6],[1.42,.02,.58,.64,2.6]],60),paint,0,0,0,b);
    mesh(B(.86,.05,.66),cm.dark,0,.775,.08,b);for(const x of[-.22,.22]){mesh(B(.34,.42,.1),cm.seat,x,1,.34,b).rotation.x=.18;mesh(B(.34,.1,.34),cm.seat,x,.82,.14,b)}
    for(const x of[-.72,.72])for(const z of wz)fender(x,z,.36);
    tube([[-.5,.95,.52],[-.48,1.44,.46],[-.36,1.6,.44],[.36,1.6,.44],[.48,1.44,.46],[.5,.95,.52]],.04);tube([[-.48,.95,-.34],[-.42,1.3,-.2],[.42,1.3,-.2],[.48,.95,-.34]],.028);tube([[-.42,1.55,.44],[-.4,1.32,-.18]],.024);tube([[.42,1.55,.44],[.4,1.32,-.18]],.024);
    tube([[-.42,.5,1.2],[-.62,.48,1.52],[.62,.48,1.52],[.42,.5,1.2]],.05);tube([[-.32,.5,-1.25],[-.55,.5,-1.62],[.55,.5,-1.62],[.32,.5,-1.25]],.045);
    for(let i=0;i<6;i++)mesh(B(.42,.018,.035),cm.black,0,1.1-i*i*.004,.7+i*.075,b).rotation.x=.12;
    lamp(-.36,.84,1.27);lamp(.36,.84,1.27);plate(.6,1.44);exhaust(-.22,.44,1.42);exhaust(.22,.44,1.42);for(const x of[-.42,.42]){const l=mesh(new T.SphereGeometry(.12,16,12),cm.head,x,.82,-1.28,b);mesh(new T.TorusGeometry(.12,.02,8,20),cm.chrome,x,.82,-1.33,b)}
    for(const x of[-1,1]){mesh(new T.SphereGeometry(.07,10,8),cm.chrome,x*.63,1.14,-.32,b).scale.set(1,.8,.6);tube([[x*.45,1.05,-.3],[x*.63,1.14,-.31]],.014)}driver.position.set(-.22,1,.1)}
  if(type==='cupe'){
    mesh(loft([[-1.72,.02,.42,.5,3],[-1.66,.56,.32,.62,3.4],[-1.3,.56,.27,.76,3.4],[-.8,.56,.25,.86,3.4],[-.3,.62,.24,.9,3.6],[.1,.7,.24,.94,3.6],[.42,.6,.24,.96,3.6],[.95,.57,.25,1,3.4],[1.36,.6,.3,.98,3.4],[1.5,.72,.33,.94,3.4],[1.6,.68,.36,.88,3.4],[1.64,.02,.5,.7,3]],60),paint,0,0,0,b);
    mesh(loft([[-.72,.42,.78,.84,3],[-.45,.58,.78,1.02,3],[-.05,.6,.8,1.3,3.2],[.45,.58,.8,1.33,3.2],[.95,.54,.84,1.14,3],[1.3,.46,.84,.95,3]],40),cm.glass,0,0,0,b);
    mesh(loft([[-.1,.5,1.24,1.31,4],[.1,.55,1.2,1.35,4],[.45,.54,1.22,1.365,4],[.66,.48,1.2,1.29,4]],24),paint,0,0,0,b);
    for(const x of[-.7,.7])for(const z of wz)fender(x,z,.42);
    mesh(B(1.2,.09,.05),cm.lamp,0,.82,1.6,b);mesh(B(1.3,.15,.04),cm.black,0,.82,1.585,b);mesh(B(1.24,.2,.16),cm.black,0,.4,1.52,b);for(let i=-3;i<=3;i++)mesh(B(.02,.16,.24),cm.black,i*.15,.33,1.55,b);plate(.62,1.63);
    exhaust(-.42,.36,1.5,.07);exhaust(-.26,.36,1.5,.07);exhaust(.26,.36,1.5,.07);exhaust(.42,.36,1.5,.07);for(const x of[-.55,.55]){mesh(B(.3,.09,.08),cm.head,x,.62,-1.6,b);mesh(B(.05,.06,.3),plain,x*1.12,1,-.3,b)}
    mesh(loft([[-1.15,.2,.8,.86,3],[-.95,.26,.8,.99,3],[-.6,.24,.82,.98,3]],14),cm.black,0,0,0,b);driver.position.set(0,-9,0)}
  if(type==='jipe'){
    mesh(loft([[-1.55,.02,.7,.8,6],[-1.52,.6,.56,1,7],[-1,.62,.54,1.08,7],[-.5,.64,.54,1.12,7],[.3,.66,.54,1.12,7],[1.45,.66,.56,1.14,7],[1.5,.64,.58,1.12,7],[1.52,.02,.8,.9,6]],60),paint,0,0,0,b);
    mesh(B(1.24,.06,.86),cm.dark,0,1.13,.98,b);mesh(loft([[-.62,.58,1.08,1.16,6],[-.42,.62,1.08,1.62,6],[.3,.62,1.08,1.66,6],[.46,.6,1.08,1.6,6],[.5,.02,1.3,1.35,6]],30),cm.glass,0,0,0,b);mesh(loft([[-.46,.6,1.6,1.66,6],[-.36,.66,1.58,1.74,6],[.4,.66,1.58,1.74,6],[.52,.6,1.6,1.66,6]],16),plain,0,0,0,b);
    for(const x of[-.63,.63])for(const z of[-.42,.45])mesh(B(.07,.56,.09),plain,x,1.36,z,b);
    for(const x of[-.8,.8])for(const z of wz)fender(x,z,.42);
    tube([[-.6,1.1,.72],[-.58,1.8,.66],[.58,1.8,.66],[.6,1.1,.72]],.045,cm.black);for(const x of[-.42,-.14,.14,.42]){const l=mesh(CY(.1,.1,.09,16),cm.head,x,1.88,.62,b);l.rotation.x=Math.PI/2;const k=mesh(CY(.112,.09,.1,16),cm.black,x,1.88,.68,b);k.rotation.x=Math.PI/2}
    mesh(B(1.5,.16,.14),cm.black,0,.56,1.6,b);mesh(B(1.5,.16,.14),cm.black,0,.6,-1.62,b);for(const x of[-.54,.54]){mesh(B(.14,.26,.04),cm.lamp,x,.9,1.51,b);mesh(B(.14,.08,.045),cm.amber,x,.72,1.51,b);mesh(new T.SphereGeometry(.11,12,10),cm.head,x*.75,.84,-1.52,b)}
    mesh(B(.96,.32,.02),trim,0,.9,1.52,b);plate(.66,1.69);exhaust(.5,.42,1.5,.07);exhaust(-.5,.42,1.5,.07);
    const sp=wheelOf(cfg.rim,.36).clone();sp.traverse(o=>{if(o.isMesh)mesh(o.geometry,o.material,0,1.42,1.02,b).rotation.set(0,Math.PI/2-.0,0)});for(const x of[-.55,.55]){const j=mesh(CY(.05,.05,.3,8),cm.steel,x,1.27,1.25,b)}driver.position.set(0,-9,0)}
  if(cfg.wing){const y=type==='cupe'?1.26:type==='jipe'?1.95:1.42,z=type==='cupe'?1.45:type==='jipe'?1.3:1.28,w=cfg.wing===2?1.75:1.35;const pl=mesh(loft([[-.2,w/2,0,.02,6],[0,w/2,-.01,.05,6],[.2,w/2,.03,.05,6]],10),cfg.wing===2?cm.black:plain,0,y,z,b);if(cfg.wing===2){mesh(loft([[-.1,w/2,0,.02,6],[.1,w/2,.03,.05,6]],6),trim,0,y+.13,z+.14,b);for(const x of[-w/2,w/2])mesh(B(.03,.22,.44),trim,x,y+.03,z,b)}for(const x of[-.42,.42]){const h=type==='jipe'?.9:type==='buggy'?.62:.42;mesh(B(.035,h,.1),cm.black,x,y-h/2,z-.05,b).rotation.x=-.12}}
  // piloto
  if(driver.position.y>0){mesh(new T.CapsuleGeometry(.17,.22,6,14),cm.suit,0,.12,0,driver);mesh(new T.SphereGeometry(.19,20,16),cm.skin,0,.47,-.02,driver);const h=mesh(new T.SphereGeometry(.235,24,18),trim,0,.5,0,driver);h.scale.set(.95,1,1.08);mesh(new T.SphereGeometry(.22,20,10,Math.PI*1.1,Math.PI*.8,1.2,.6),cm.glass,0,.5,-.045,driver);const s=mesh(new T.TorusGeometry(.232,.02,6,28,Math.PI),plain,0,.5,0,driver);s.rotation.y=Math.PI/2;s.scale.z=1.05;for(const x of[-.17,.17]){const a=mesh(new T.CapsuleGeometry(.05,.24,4,8),cm.suit,x,.12,-.17,driver);a.rotation.x=1.1}const w=mesh(new T.TorusGeometry(.13,.018,8,20),cm.black,0,.1,-.34,driver);w.rotation.x=-.4}
  if(cfg.boss){ // chifres, espinhos e escapamentos altos do chefão
    const bone=cm.plate,hy=type==='jipe'?1.75:type==='buggy'?1.6:1.25,hz=type==='jipe'?-.1:.2;for(const x of[-1,1]){tube([[x*.45,hy,hz],[x*.95,hy+.1,hz],[x*1.15,hy+.5,hz-.1],[x*.98,hy+.95,hz-.25]],.085,bone);mesh(new T.ConeGeometry(.085,.34,10),bone,x*.93,hy+1.08,hz-.3,b).rotation.z=x*.35;
      for(let i=0;i<4;i++){const s=mesh(new T.ConeGeometry(.09,.42,8),cm.steel,x*1.08,wheelR+.35,-1+i*.65,b);s.rotation.z=-x*Math.PI/2}
      const e=mesh(CY(.08,.08,1.3,12),cm.chrome,x*.62,1.45,.75,b);e.rotation.x=.15;pipes.push([x*.62,2,.9])}
    for(let i=-2;i<=2;i++){const s=mesh(new T.ConeGeometry(.09,.45,8),cm.steel,i*.3,.62,1.72,b);s.rotation.x=Math.PI/2}}
  const body=new T.Group();body.add(bake(b));const fen=bake(fb);root.add(body,fen);let dr=null;if(driver.position.y>0){dr=new T.Group();dr.position.copy(driver.position);driver.position.set(0,0,0);dr.add(bake(driver));body.add(dr)}
  const wheels=[],wg=wheelOf(cfg.rim,wheelR);for(const x of[-wx,wx])for(const z of wz){const piv=new T.Group(),w=wg.clone();piv.position.set(x,wheelR,z);piv.add(w);root.add(piv);wheels.push({piv,w,front:z<0,y:wheelR,lock:type==='jipe'?.13:.2})}
  const ant=new T.Group();ant.position.set(type==='cupe'?.4:.5,type==='jipe'?1.7:1.02,type==='cupe'?.62:.8);body.add(ant);mesh(CY(.008,.016,type==='cupe'?.5:1.2,5),cm.black,0,type==='cupe'?.25:.6,0,ant);mesh(new T.SphereGeometry(type==='cupe'?.03:.065,12,10),trim,0,type==='cupe'?.5:1.22,0,ant);
  const flames=pipes.map(p=>{const f=new T.Mesh(flameG,flameM);f.position.set(...p);f.visible=false;body.add(f);return f});
  const blob=new T.Mesh(new T.PlaneGeometry(3.2,4.6),blobM);blob.rotation.x=-Math.PI/2;blob.position.y=.05;root.add(blob);
  if(cfg.boss)root.scale.setScalar(1.5);
  return{root,body,fen,dr,wheels,ant,flames,blob,av:0,aa:0,sq:0,own:[paint,plain,trim],
    free(){for(const g of[body,fen])g.traverse(o=>o.isMesh&&o.geometry!==flameG&&o.geometry.dispose());for(const m of this.own){if(m.map)m.map.dispose();m.dispose();MATS.splice(MATS.indexOf(m),1)}root.removeFromParent()}}}
function poseCar(m,c,dt,yaw){
  m.root.position.set(cx(c.s)+c.u,c.y,-c.s);m.root.rotation.set(c.pitch,yaw,c.roll);m.sq=Math.max(0,m.sq-dt*1.6);
  const s=c.s,t=c.air?0:Math.sin(s*1.9)*.014+Math.sin(s*3.7)*.008;m.body.position.y=t-m.sq*.2;m.body.rotation.z=clamp(c.uv*.007,-.09,.09);m.body.rotation.x=clamp((c.boost?.05:0)-c.slow*.09,-.08,.08)+t*.5;
  m.fen.position.y=m.body.position.y*.15;m.fen.rotation.set(m.body.rotation.x*.15,0,m.body.rotation.z*.15);
  m.av+=((-c.uv*.022-c.roll*.3)-m.aa)*90*dt;m.av*=1-Math.min(1,6*dt);m.aa+=m.av*dt;m.ant.rotation.z=m.aa;m.ant.rotation.x=.12+(c.air?-c.vy*.02:Math.sin(s*1.3)*.03);if(m.dr)m.dr.rotation.z=-clamp(c.uv*.012,-.2,.2);
  for(const w of m.wheels){w.w.rotation.x-=c.speed*dt/w.y;w.piv.position.y=lerp(w.piv.position.y,c.air?w.y-.15:w.y,Math.min(1,dt*12));if(w.front)w.piv.rotation.y=clamp(-c.uv*.015,-w.lock,w.lock)}
  for(const f of m.flames){f.visible=!!c.boost;if(c.boost)f.scale.set(1+Math.random()*.3,1+Math.random()*.3,.7+Math.random()*.7)}m.blob.visible=!c.air&&!c.falling;
  if(c.dead){const e=G.t-c.dead;m.body.rotation.x+=e*3;m.body.rotation.z+=e*4;m.body.position.y+=Math.max(0,8*e-7*e*e);m.fen.position.copy(m.body.position);m.fen.rotation.copy(m.body.rotation);m.root.visible=e<2.2}else if(c.boss&&c.cansado)m.body.rotation.z+=Math.sin(G.t*22)*.035}
