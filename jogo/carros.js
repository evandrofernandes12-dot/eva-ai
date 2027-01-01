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

const cm={black:mat('#141313',{roughness:.75}),rub:pm('asfalto','#25231f',{roughness:.95}),chrome:mat('#cfcdc8',{metalness:1,roughness:.18}),steel:mat('#77757a',{metalness:.9,roughness:.42}),seat:mat('#3a1d14',{roughness:.7}),glass:mat('#0d1216',{metalness:.2,roughness:.05}),lamp:mat('#ff2a14',{emissive:'#ff1a08',emissiveIntensity:2.2,roughness:.3}),amber:mat('#ff9a2a',{emissive:'#ff6a00',emissiveIntensity:1.2,roughness:.3}),head:mat('#fff',{emissive:'#fff2d0',emissiveIntensity:1.6,roughness:.2}),plate:mat('#e9e4d6',{roughness:.5}),skin:mat('#c98f68'),suit:mat('#27447e'),dark:mat('#1b1512',{roughness:1}),faixa:mat('#ffd23a',{roughness:.6}),carb:mat('#1d1e22',{roughness:.38,metalness:.35})};
function drawPaint(g,p,d,num){const w=512,h=512,a=p[1],b=p[2];g.globalAlpha=1;g.fillStyle=a;g.fillRect(0,0,w,h);g.fillStyle=b;
  if(d===1){g.fillRect(212,0,34,h);g.fillRect(266,0,34,h)}
  if(d===2)for(const m of[1,-1]){g.save();g.translate(256,0);g.scale(m,1);g.beginPath();[[110,40],[150,40],[128,190],[160,170],[118,400],[126,250],[96,270]].forEach(q=>g.lineTo(...q));g.fill();g.restore()}
  if(d===3){for(let k=0;k<2;k++){g.fillStyle=k?b:'#ff8a1a';const s=k?.72:1;g.beginPath();g.moveTo(0,0);for(let x=0;x<=w;x+=32){g.quadraticCurveTo(x+4,150*s,x+16,(230+((x*7)%90))*s);g.quadraticCurveTo(x+22,120*s,x+32,90*s)}g.lineTo(w,0);g.fill()}}
  if(d===4){for(let y=0;y<16;y++)for(let x=0;x<6;x++)if((x+y)%2)g.fillRect(160+x*32,y*32,32,32)}
  if(d===5){const r=rng(9);for(let i=0;i<70;i++){g.fillStyle=[b,'rgba(0,0,0,.45)',a][i%3];g.beginPath();g.ellipse(r()*w,r()*h,20+r()*42,12+r()*20,r()*3,0,7);g.fill()}}
  if(d===6){const r=rng(5),st=(x,y,q)=>{g.beginPath();for(let i=0;i<10;i++){const a=i*Math.PI/5-Math.PI/2,k=i%2?q*.45:q;g.lineTo(x+Math.cos(a)*k,y+Math.sin(a)*k)}g.fill()};for(let i=0;i<9;i++)for(let j=0;j<7;j++)st(70+j*62+(i%2)*31,30+i*58,14+r()*10)}
  if(d===7)for(let i=0;i<3;i++){g.globalAlpha=[1,.7,.45][i];g.beginPath();g.moveTo(0,h);for(let x=0;x<=w;x+=8)g.lineTo(x,300+i*-70+Math.sin(x/w*Math.PI*6+i)*26);for(let x=w;x>=0;x-=8)g.lineTo(x,340+i*-70+Math.sin(x/w*Math.PI*6+i)*26);g.fill()}
  if(d===8)for(const m of[1,-1]){g.save();g.translate(256,0);g.scale(m,1);for(let y=-20;y<h;y+=46){g.beginPath();g.moveTo(0,y+24);g.quadraticCurveTo(90,y-6,250,y+52);g.quadraticCurveTo(100,y+22,0,y+42);g.fill()}g.restore()}
  if(d===9){g.fillRect(196,0,120,h);g.fillStyle=a;g.fillRect(212,0,88,h);g.fillStyle=b;g.fillRect(228,0,56,h);g.fillRect(0,236,w,26);g.fillRect(0,272,w,10)}
  if(d===10){const q=g.createLinearGradient(0,h,0,60);q.addColorStop(0,b);q.addColorStop(1,a);g.fillStyle=q;g.fillRect(0,0,w,h)}
  g.globalAlpha=1;
  if(num){g.fillStyle='#f6f1e4';g.beginPath();g.arc(256,150,46,0,7);g.fill();g.fillStyle='#161310';g.font='400 62px "Lilita One",sans-serif';g.textAlign='center';g.textBaseline='middle';g.fillText(num,256,154)}
  // poeira grudada na parte de baixo e atrás
  let q=g.createLinearGradient(0,0,130,0);q.addColorStop(0,'rgba(92,70,50,.85)');q.addColorStop(1,'rgba(92,70,50,0)');g.fillStyle=q;g.fillRect(0,0,130,h);q=g.createLinearGradient(w,0,w-130,0);q.addColorStop(0,'rgba(92,70,50,.85)');q.addColorStop(1,'rgba(92,70,50,0)');g.fillStyle=q;g.fillRect(w-130,0,130,h);
  const s=rng(4);for(let i=0;i<420;i++){g.fillStyle='rgba(84,64,46,'+s()*.35+')';g.beginPath();g.arc(s()*w,h-s()*s()*h,s()*2.6,0,7);g.fill()}}

// paralama boleado: ombro redondo que nasce na carroceria, afina nas pontas e tem o vão da roda recortado
function fenderGeo(R0,x0,x1,H){const p=[],uv=[],ix=[],N=36,M=24,ri=R0*1.19,W=x1-x0;for(let i=0;i<=N;i++){const f=i/N,a=lerp(.3,Math.PI-.16,f),e=Math.pow(Math.max(0,Math.sin(Math.PI*f)),.55),h=.012+H*e,w=W*(.62+.38*e);for(let j=0;j<=M;j++){let x,r;const k=w*.36;if(j<=8){const q=j/8*Math.PI/2;x=x0+k*(1-Math.cos(q));r=ri-.26*e+(h+.26*e)*Math.sin(q)}else if(j<=21){const q=(j-8)/13*Math.PI/2;x=x0+k+(w-k)*Math.pow(Math.sin(q),.85);r=ri+h*Math.pow(Math.cos(q),.85)}else{x=x0+w*(1-(j-21)/3*.5);r=ri}p.push(x,R0+Math.sin(a)*r,-Math.cos(a)*r);uv.push(f,j/M);if(i<N&&j<M){const q=i*(M+1)+j;ix.push(q,q+1,q+M+1,q+1,q+M+2,q+M+1)}}}
  const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));g.setIndex(ix);g.computeVertexNormals();return g}

// suaviza as curvas e mantém vivas as quinas
function crease(g,lim=.72){const P=g.attributes.position,n=P.count,N=[],by=new Map(),a=new T.Vector3(),b=new T.Vector3(),c=new T.Vector3();for(let i=0;i<n;i+=3){a.fromBufferAttribute(P,i);b.fromBufferAttribute(P,i+1).sub(a);c.fromBufferAttribute(P,i+2).sub(a);const f=b.clone().cross(c),A=f.length();f.normalize();for(let k=0;k<3;k++){const key=[P.getX(i+k),P.getY(i+k),P.getZ(i+k)].map(v=>Math.round(v*2000)).join();if(!by.has(key))by.set(key,[]);by.get(key).push([f,A]);N.push([key,f])}}
  const o=new Float32Array(n*3);N.forEach(([key,f],i)=>{a.set(0,0,0);for(const [q,A] of by.get(key))if(q.dot(f)>lim)a.addScaledVector(q,A);a.normalize();o.set([a.x,a.y,a.z],i*3)});g.setAttribute('normal',new T.BufferAttribute(o,3));return g}
// carroceria de pista: perfil lateral com o vão redondo das rodas, estreitando nas pontas; dip afunda o meio entre os paralamas
function bodyGeo(top,o){const {hw,yb,R,ra,wz}=o,s=new T.Shape(),z1=top[top.length-1][0],z0=top[0][0];s.moveTo(z0,yb);s.lineTo(...top[0]);s.splineThru(top.slice(1).map(q=>new T.Vector2(...q)));s.lineTo(z1,yb);const al=-Math.asin((R-yb)/ra),dx=Math.cos(al)*ra;for(const z of[...wz].sort((x,y)=>y-x)){s.lineTo(z+dx,yb);s.absarc(z,R,ra,al,Math.PI-al,false)}s.closePath();
  const bv=.07,g0=new T.ExtrudeGeometry(s,{depth:2*(hw-bv),steps:14,bevelThickness:bv,bevelSize:.06,bevelOffset:-.06,bevelSegments:4,curveSegments:22}),g=g0.index?g0.toNonIndexed():g0,P=g.attributes.position,uv=new Float32Array(P.count*2);
  for(let i=0;i<P.count;i++){const z=P.getX(i),y0=P.getY(i),x0=hw-bv-P.getZ(i),k=x0/hw,w=o.w?o.w(z):1,y=y0-(o.dip?o.dip(z)*sm(.4,.7,y0)*(1-sm(.3,.62,Math.abs(k))):0);P.setXYZ(i,x0*w*(1-(o.tum||0)*(y0-yb)),y,z);const lado=Math.abs(k)>.985?1:0;uv[i*2]=.5+Math.sign(k)*(Math.abs(k)*.22+lado*.19*clamp(1-(y-yb)/.6,0,1));uv[i*2+1]=1-(z-z0)/(z1-z0)}
  g.setAttribute('uv',new T.BufferAttribute(uv,2));return crease(g)}
const numC={};function numMat(n,a){const k=n+a;return numC[k]||(numC[k]=new T.MeshStandardMaterial({roughness:.5,transparent:true,polygonOffset:true,polygonOffsetFactor:-2,map:tex(128,128,g=>{g.clearRect(0,0,128,128);g.fillStyle='#f6f1e4';g.beginPath();g.arc(64,64,60,0,7);g.fill();g.fillStyle='#161310';g.font='400 82px "Lilita One",sans-serif';g.textAlign='center';g.textBaseline='middle';g.fillText(n,64,69)})}))}

/* ---------- pilotos ---------- */
const pilC={};function pilM(i){return pilC[i]||(pilC[i]=(q=>({q,skin:mat(q.skin,{roughness:.55}),hair:mat(q.hair,{roughness:.5}),suit:mat(q.suit,{roughness:.65}),cor:mat(q.cor,{roughness:.4}),olho:mat('#fff',{roughness:.2}),iris:mat('#1c1210',{roughness:.1}),boca:mat('#8e2f2c',{roughness:.5}),bota:mat('#17151a',{roughness:.5})}))(PILOTOS[i]||PILOTOS[0]))}
const TG=(pts,a,b,n=20)=>{const c=new T.CatmullRomCurve3(pts.map(p=>new T.Vector3(...p))),g=new T.TubeGeometry(c,n,1,10),P=g.attributes.position,v=new T.Vector3(),q=new T.Vector3();for(let i=0;i<P.count;i++){const f=(i/11|0)/n;c.getPointAt(f,q);v.fromBufferAttribute(P,i).sub(q).multiplyScalar(lerp(a,b,f));P.setXYZ(i,q.x+v.x,q.y+v.y,q.z+v.z)}g.computeVertexNormals();return g};
// corpo inteiro, olhando para +z, 1,8 de altura
function makePilot(i){const m=pilM(i),q=m.q,g=new T.Group(),f=!q.m,cap=(r,h)=>new T.CapsuleGeometry(r,h,8,18),S=(r)=>new T.SphereGeometry(r,28,22),ho=f?.13:.125,sh=f?.2:.245;
  for(const x of[-1,1]){const l=mesh(cap(.088,.44),m.suit,x*ho*.85,.42,0,g);l.rotation.z=x*.03;mesh(cap(.082,.1),m.bota,x*ho*.95,.13,0,g);const b=mesh(S(.1),m.bota,x*ho*.97,.07,.05,g);b.scale.set(.9,.66,1.5);const li=mesh(cap(.03,.42),m.cor,x*(ho*.85+.074),.43,0,g);li.rotation.z=x*.03;li.scale.set(.75,1,1);mesh(S(.083),m.suit,x*(sh-.045),1.185,0,g)}
  const tr=mesh(loft([[0,.01,-.1,.1,2.3],[.02,ho+.07,-.12,.11,2.3],[.1,ho+.075,-.125,.12,2.3],[.22,f?.145:.18,-.1,.11,2.3],[.36,f?.18:.225,-.115,f?.14:.13,2.3],[.46,sh-.01,-.1,.105,2.3],[.53,.13,-.07,.07,2.2],[.56,.01,-.03,.03,2]],30,28),m.suit,0,.72,0,g);tr.rotation.x=-Math.PI/2;
  const ci=mesh(new T.TorusGeometry(f?.15:.172,.022,8,26),m.bota,0,.93,0,g);ci.rotation.x=Math.PI/2;ci.scale.y=.74;mesh(B(.06,.04,.03),cm.chrome,0,.93,f?.118:.135,g);
  for(const x of[-1,1]){mesh(TG([[x*.09,1.26,.05],[x*.1,1.14,f?.135:.125],[x*.085,.98,f?.112:.125]],.012,.012,10),m.cor,0,0,0,g)}mesh(CY(.07,.085,.07,18),m.cor,0,1.27,0,g);mesh(CY(.058,.062,.12,16),m.skin,0,1.3,0,g);
  // braços: um na cintura, outro segurando o capacete
  mesh(TG([[sh-.05,1.19,0],[sh+.05,1.08,-.01],[sh+.13,.95,.0],[sh+.06,.9,.09],[ho+.07,.92,.13]],.08,.052),m.suit,0,0,0,g);mesh(S(.06),m.bota,ho+.06,.92,.135,g);
  mesh(TG([[-sh+.05,1.19,0],[-sh-.045,1.07,-.01],[-sh-.11,.92,.03],[-sh-.1,.83,.13]],.08,.052),m.suit,0,0,0,g);mesh(S(.06),m.bota,-sh-.09,.82,.16,g);
  const H=new T.Group();H.position.set(-sh-.12,.72,.15);g.add(H);const c=mesh(S(.165),m.cor,0,0,0,H);c.scale.set(.95,1,1.08);mesh(new T.SphereGeometry(.17,24,12,Math.PI*.12,Math.PI*.76,1.15,.65),cm.glass,0,0,.012,H);const fx=mesh(new T.TorusGeometry(.166,.016,6,30,Math.PI),m.suit,0,0,0,H);fx.rotation.y=Math.PI/2;
  // cabeça
  const h=new T.Group();h.position.y=1.5;g.add(h);const cb=mesh(S(.185),m.skin,0,0,0,h);cb.scale.set(.93,1.06,.95);const qx=mesh(S(.12),m.skin,0,-.1,.035,h);qx.scale.set(f?.9:1.08,.8,.95);
  for(const x of[-1,1]){const or=mesh(S(.036),m.skin,x*.17,-.01,0,h);or.scale.set(.6,1.1,.9);const e=mesh(S(.034),m.olho,x*.066,.012,.153,h);e.scale.set(1,1.15,.55);const ir=mesh(S(.021),m.iris,x*.064,.01,.169,h);ir.scale.z=.45;mesh(S(.006),m.olho,x*.064+.007,.019,.179,h);
    const sb=mesh(cap(f?.008:.012,.05),m.hair,x*.066,.07,.166,h);sb.rotation.set(.1,0,Math.PI/2-x*.14);if(f){const ci2=mesh(new T.TorusGeometry(.036,.006,6,12,Math.PI),m.iris,x*.066,.013,.168,h);ci2.scale.y=1.05}}
  const nz=mesh(S(.021),m.skin,0,-.035,.178,h);nz.scale.set(.9,1,.9);const bo=mesh(new T.TorusGeometry(.042,f?.0105:.008,8,18,Math.PI*.8),m.boca,0,-.064,.161,h);bo.rotation.set(-.15,0,Math.PI*1.1);
  const ht=new T.SphereGeometry(.2,32,20,0,Math.PI*2,0,Math.PI*.5);
  const tp=mesh(ht,m.hair,0,.03,-.022,h);tp.rotation.x=-.34;tp.scale.set(.98,1.04,1);const nu=mesh(S(.186),m.hair,0,-.005,-.032,h);nu.scale.set(.98,f?1.05:.9,.94);
  if(f){mesh(TG([[0,.13,-.16],[0,.17,-.27],[.02,.05,-.36],[.03,-.16,-.33],[.01,-.34,-.27]],.07,.018,24),m.hair,0,0,0,h);const el=mesh(new T.TorusGeometry(.05,.018,8,16),m.cor,0,.145,-.2,h);el.rotation.x=.5;for(const x of[-1,1]){mesh(TG([[x*.02,.19,.1],[x*.11,.15,.145],[x*.168,.05,.1],[x*.172,-.08,.06]],.034,.012,14),m.hair,0,0,0,h);mesh(S(.014),cm.chrome,x*.18,-.055,.01,h)}}
  else{for(let k=0;k<5;k++){const x=-.11+k*.05;mesh(TG([[x-.01,.2,-.07],[x+.005,.245-Math.abs(k-2)*.006,.03],[x+.035,.205-Math.abs(k-2)*.008,.125],[x+.06,.15,.15]],.052,.016,14),m.hair,0,0,0,h)}for(const x of[-1,1])mesh(cap(.016,.06),m.hair,x*.166,.035,.05,h);if(i===2){const ba=mesh(S(.124),m.hair,0,-.105,.028,h);ba.scale.set(1.09,.8,.96)}}
  return bake(g)}

const wheelC={};
function wheelOf(style,big,lisa){const k=style+'_'+big+(lisa||'');if(wheelC[k])return wheelC[k];const g=new T.Group(),R0=big,W=big*.78;
  const pr=[[.62,-W*.5],[.86,-W*.55],[.97,-W*.46],[1,-W*.25],[1,W*.25],[.97,W*.46],[.86,W*.55],[.62,W*.5]].map(q=>new T.Vector2(q[0]*R0,q[1]));const t=mesh(new T.LatheGeometry(pr,40),cm.rub,0,0,0,g);t.rotation.z=Math.PI/2;
  if(lisa)for(const x of[-1,1]){const f=mesh(new T.TorusGeometry(R0*.8,R0*.014,6,44),cm.faixa,x*W*.545,0,0,g);f.rotation.y=Math.PI/2}
  else{const lug=B(W*.46,R0*.09,R0*.13);for(let i=0;i<22;i++)for(const d of[-1,1]){const a=(i+(d>0?.5:0))/22*Math.PI*2,l=mesh(lug,cm.rub,d*W*.27,Math.sin(a)*R0*1.0,Math.cos(a)*R0*1.0,g);l.rotation.set(-a+Math.PI/2,0,0);l.rotation.order='XYZ'}}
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
  const clear={roughness:.42,metalness:cfg.paint===15?.85:.12,clearcoat:1,clearcoatRoughness:.06},pmat=(o)=>{const m=new T.MeshPhysicalMaterial(Object.assign({},clear,o));MATS.push(m);return m};
  const paint=pmat({map:wrap(cnv)}),plain=pmat({color:P[1],side:T.DoubleSide}),trim=pmat({color:P[2]});
  const tube=(pts,r,m=cm.chrome)=>mesh(new T.TubeGeometry(new T.CatmullRomCurve3(pts.map(p=>new T.Vector3(...p)),false,'catmullrom',.25),26,r,8),m,0,0,0,b);
  const DM={buggy:[.43,.88,[-.9,.86],.2],jipe:[.5,1.02,[-.92,.9],.13],cupe:[.43,.9,[-.9,.86],.2],stock:[.37,.74,[-1.04,1],.07],proto:[.39,.77,[-1.1,1.04],.07],formula:[.41,.9,[-1.2,1.04],.16]}[type],[wheelR,wx,wz,lock]=DM,lisa=type==='stock'||type==='proto'||type==='formula'?1:0,pipes=[];
  const PW=(x,y,z,w,h,rx=0)=>{const o=mesh(new T.PlaneGeometry(w,h),numMat(cfg.num,''),x,y,z,b);o.castShadow=false;return o};
  const fb=new T.Group(),fender=(x,z,sx)=>{const d=Math.sign(x);mesh(fenderGeo(wheelR,d*sx,d*(wx+wheelR*.3),type==='cupe'?.13:.17),plain,0,0,z,fb)};
  const lamp=(x,y,z,r=.1)=>{const l=mesh(CY(r,r,.06,18),cm.lamp,x,y,z,b);l.rotation.x=Math.PI/2;mesh(new T.TorusGeometry(r*1.05,.022,8,20),cm.chrome,x,y,z+.02,b)};
  const exhaust=(x,y,z,r=.06)=>{const e=mesh(CY(r,r,.42,14),cm.chrome,x,y,z,b);e.rotation.x=Math.PI/2;const i=mesh(CY(r*.78,r*.78,.02,12),cm.black,x,y,z+.212,b);i.rotation.x=Math.PI/2;pipes.push([x,y,z+.2])};
  const plate=(y,z)=>{mesh(B(.4,.15,.025),cm.plate,0,y,z,b);mesh(B(.3,.035,.03),cm.black,0,y,z,b)};
  const driver=new T.Group();
  if(!lisa)mesh(B(1.2,.1,2.3),cm.dark,0,.36,0,b);if(!lisa)for(const z of wz){const a=mesh(CY(.045,.045,1.5,8),cm.steel,0,wheelR,z,b);a.rotation.z=Math.PI/2;for(const x of[-.52,.52]){const s=mesh(new T.TorusGeometry(.075,.018,6,14),cm.steel,x,wheelR+.1,z,b);s.rotation.x=Math.PI/2;for(let i=1;i<5;i++){const q=s.clone();q.position.y+=i*.055;b.add(q)}}}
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
  if(type==='stock'){
    mesh(bodyGeo([[-1.84,.34],[-1.86,.52],[-1.76,.66],[-1.45,.8],[-1.04,.87],[-.6,.91],[0,.95],[.7,.98],[1.3,1],[1.72,.99],[1.8,.9],[1.79,.5]],{hw:.92,yb:.19,R:wheelR,ra:.45,wz,w:z=>1-.16*Math.pow(sm(-1.2,-1.86,z),2)-.06*sm(1.2,1.8,z),tum:.06}),paint,0,0,0,b);mesh(B(.9,.5,2.7),cm.dark,0,.46,0,b);
    mesh(loft([[-.82,.6,.86,.92,4],[-.55,.66,.86,1.12,4],[-.2,.66,.88,1.36,4.5],[.45,.65,.88,1.38,4.5],[.85,.62,.9,1.24,4.5],[1.28,.58,.92,.99,4]],44),cm.glass,0,0,0,b);mesh(loft([[-.26,.56,1.3,1.35,5],[-.16,.63,1.28,1.4,5],[.45,.62,1.28,1.415,5],[.6,.54,1.28,1.36,5]],20),paint,0,0,0,b);
    for(const x of[-1,1]){const pi=(z0,y0,z1,y1,w)=>{tube([[x*.615,y0,z0],[x*.605,lerp(y0,y1,.5)+.02,lerp(z0,z1,.5)],[x*.545,y1,z1]],w,plain)};pi(-.74,.9,-.2,1.345,.045);pi(.28,.9,.28,1.345,.045);pi(1.16,.94,.52,1.34,.07);pi(1.0,.94,.46,1.34,.06);
      if(cfg.num)PW(x*.925,.6,-.02,.56,.56).rotation.y=x*Math.PI/2;{const l=mesh(loft([[-.16,.02,-.02,.02,3],[0,.16,-.03,.03,3.5],[.1,.02,-.02,.02,3]],10),cm.head,x*.52,.68,-1.7,b);l.rotation.set(-.6,x*.1,0)};mesh(B(.42,.12,.03),cm.lamp,x*.55,.82,1.79,b);mesh(B(.03,.05,1.1),trim,x*.905,.27,-.02,b)}
    mesh(B(1.1,.14,.06),cm.black,0,.42,-1.85,b);mesh(B(1.5,.07,.3),cm.carb,0,.2,-1.74,b);mesh(B(1.66,.2,.05),cm.black,0,.36,1.78,b);plate(.58,1.805);if(cfg.num){const n=PW(0,1.424,.16,.7,.7);n.rotation.x=-Math.PI/2}
    for(let i=0;i<5;i++)mesh(B(.34,.015,.03),cm.black,0,.912-i*.009,-.72-i*.07,b);for(const x of[-.3,.3]){const q=mesh(CY(.03,.03,.02,12),cm.chrome,x,.83,-1.42,b)}exhaust(-.5,.25,1.62,.06);exhaust(.5,.25,1.62,.06);driver.position.set(0,-9,0)}
  if(type==='proto'){
    mesh(bodyGeo([[-1.98,.26],[-1.97,.36],[-1.75,.56],[-1.42,.81],[-1.1,.895],[-.75,.82],[-.35,.7],[.1,.7],[.6,.84],[1.04,.93],[1.5,.91],[1.84,.86],[1.9,.74],[1.88,.44]],{hw:.95,yb:.15,R:wheelR,ra:.485,wz,w:z=>1-.2*Math.pow(sm(-1.3,-1.98,z),2)-.05*Math.exp(-Math.pow((z+.05)/.45,2)),dip:z=>.3*sm(-.3,-1,z)*(1-sm(-1.7,-1.95,z)*.6)+.14*sm(.3,.9,z),tum:.05}),paint,0,0,0,b);mesh(B(.9,.34,2.9),cm.dark,0,.34,0,b);
    mesh(loft([[-.95,.3,.56,.6,2.6],[-.7,.44,.56,.82,2.7],[-.3,.48,.56,1.12,2.8],[.1,.46,.6,1.17,2.8],[.5,.36,.62,1.07,2.6],[.95,.2,.66,.9,2.4],[1.3,.05,.7,.82,2.2]],50),cm.glass,0,0,0,b);mesh(loft([[-.16,.3,1.1,1.155,3],[-.02,.37,1.05,1.19,3],[.3,.32,.95,1.15,3],[.8,.18,.8,1,2.6],[1.25,.05,.76,.86,2.4]],30),paint,0,0,0,b);
    mesh(loft([[.0,.08,1.16,1.18,3],[.06,.1,1.14,1.3,3],[.3,.07,1.1,1.26,3],[.5,.02,1.05,1.14,3]],14),cm.carb,0,0,0,b);const ba=new T.Shape();ba.moveTo(.35,1.02);ba.lineTo(.75,1.24);ba.lineTo(1.5,1.24);ba.lineTo(1.5,.8);ba.lineTo(.35,.8);const bg=new T.ExtrudeGeometry(ba,{depth:.025,bevelEnabled:false});bg.rotateY(-Math.PI/2);mesh(bg,plain,.0125,0,0,b);
    for(const x of[-1,1]){const l=mesh(loft([[-.17,.03,-.02,.02,3],[0,.07,-.035,.035,3],[.17,.03,-.02,.02,3]],10),cm.head,x*.66,.69,-1.66,b);l.rotation.set(-.68,x*.15,0);mesh(B(.3,.05,.03),cm.lamp,x*.68,.76,1.9,b);mesh(B(.05,.3,.03),cm.lamp,x*.8,.64,1.9,b);if(cfg.num)PW(x*.935,.47,-.08,.42,.42).rotation.y=x*Math.PI/2;mesh(B(.04,.05,1),trim,x*.895,.19,-.05,b);tube([[x*.44,.84,-.5],[x*.66,.94,-.52]],.018,cm.carb);mesh(B(.16,.09,.1),plain,x*.7,.95,-.52,b)}
    mesh(B(1.75,.03,.34),cm.carb,0,.145,-1.86,b);mesh(B(1.5,.22,.06),cm.black,0,.5,1.9,b);for(let i=-4;i<=4;i++)mesh(B(.02,.2,.3),cm.carb,i*.17,.25,1.82,b);plate(.52,1.94);exhaust(-.16,.42,1.78,.07);exhaust(.16,.42,1.78,.07);driver.position.set(0,-9,0)}
  if(type==='formula'){
    mesh(loft([[-2.12,.02,.3,.34,2.4],[-2.05,.1,.27,.38,2.6],[-1.6,.14,.27,.5,2.8],[-1.1,.2,.25,.61,3],[-.62,.29,.2,.7,3.2],[-.42,.31,.2,.73,3.2],[-.36,.31,.2,.62,3.2],[.2,.33,.2,.62,3.2],[.27,.3,.2,.9,2.8],[.7,.22,.2,.92,2.5],[1.15,.14,.22,.74,2.5],[1.6,.08,.28,.52,2.5],[1.66,.02,.34,.46,2.4]],80),paint,0,0,0,b);
    mesh(loft([[-.42,.36,.3,.5,3.6],[-.38,.58,.22,.56,3.8],[-.1,.64,.19,.6,3.8],[.35,.58,.19,.54,3.4],[.8,.36,.2,.42,3],[1.15,.16,.22,.34,2.6]],44),paint,0,0,0,b);for(const x of[-1,1]){const e=mesh(B(.24,.2,.03),cm.black,x*.46,.41,-.425,b);e.rotation.y=-x*.1;mesh(B(.02,.14,.5),trim,x*.642,.4,0,b)}
    for(const x of[-1,1]){const z=mesh(TG([[x*.27,.69,-.4],[x*.285,.73,-.05],[x*.25,.8,.22]],.04,.04,12),cm.black,0,0,0,b)}mesh(B(.44,.02,.58),cm.dark,0,.635,-.08,b);mesh(loft([[.24,.1,.86,.96,2.8],[.27,.15,.84,1.22,2.8],[.42,.13,.8,1.2,2.6],[.8,.06,.7,1.02,2.4],[1.2,.015,.6,.78,2.2]],26),plain,0,0,0,b);const ad=mesh(CY(.095,.095,.02,20),cm.black,0,1.07,.262,b);ad.rotation.x=Math.PI/2;
    mesh(B(1.22,.035,2),cm.carb,0,.17,.1,b);
    // halo, suspensão e asa dianteira
    tube([[-.26,.84,.24],[-.3,1.0,-.02],[-.2,1.06,-.34],[0,1.07,-.44],[.2,1.06,-.34],[.3,1.0,-.02],[.26,.84,.24]],.033,cm.carb);tube([[0,1.07,-.44],[0,.9,-.5],[0,.7,-.58]],.028,cm.carb);
    for(const x of[-1,1]){const arm=(y0,z0,y1,z1,x0)=>tube([[x*x0,y0,z0],[x*.74,y1,z1]],.017,cm.carb);arm(.5,-1.36,.5,-1.2,.14);arm(.5,-.98,.5,-1.2,.18);arm(.32,-1.36,.32,-1.2,.14);arm(.32,-.98,.32,-1.2,.18);arm(.56,-1.14,.34,-1.2,.16);arm(.48,.8,.48,1.04,.14);arm(.48,1.3,.48,1.04,.1);arm(.3,.8,.3,1.04,.14);arm(.3,1.3,.3,1.04,.1);
      const as=(z,y,w,rx,m)=>{const o=mesh(loft([[-.1,w/2,-.008,.008,8],[0,w/2,-.012,.016,8],[.1,w/2,.012,.024,8]],8,20),m,x*(w/2+.02),y,z,b);o.rotation.x=-rx};as(-2.02,.2,.9,.02,cm.carb);as(-1.88,.25,.84,.22,plain);as(-1.78,.31,.78,.4,trim);mesh(B(.025,.2,.44),plain,x*.94,.27,-1.9,b);
      tube([[x*.3,.72,-.56],[x*.52,.78,-.58]],.014,cm.carb);mesh(B(.17,.08,.06),plain,x*.6,.79,-.58,b)}
    for(const x of[-.05,.05])mesh(B(.02,.13,.16),cm.carb,x,.3,-1.96,b);mesh(B(.09,.14,.04),cm.lamp,0,.4,1.68,b);for(let i=-3;i<=3;i++)mesh(B(.018,.16,.36),cm.carb,i*.14,.26,1.28,b);exhaust(0,.56,1.45,.055);driver.position.set(0,.56,-.06)}
  if(lisa){const fo=type==='formula',W=cfg.wing||(fo?1:0),[y,z,w0,h]=fo?[.98,1.52,1.24,.5]:type==='stock'?[1.2,1.68,1.5,.24]:[1.28,1.74,1.7,.46];if(type==='stock'&&!W)mesh(B(1.5,.12,.03),cm.carb,0,1.05,1.74,b).rotation.x=-.25;
    if(W){const as=(dy,dz,w,rx,m,c=.17)=>{const o=mesh(loft([[-c,w/2,-.008,.012,8],[-c*.2,w/2,-.02,.024,8],[c,w/2,.02,.032,8]],10,20),m,0,y+dy,z+dz,b);o.rotation.x=-rx},w=w0+(W===1?-.1:0);as(0,0,w,.08,W===1?plain:cm.carb);if(W>1)as(.13,.13,w,.35,trim,.11);if(W>2){as(-.17,.02,w*.94,.05,plain,.13)}const ph=(W>2?.5:W>1?.34:.2)*(type==='stock'?.62:1);for(const x of[-1,1])mesh(B(.025,ph,.44),W===1?plain:trim,x*w/2,y+(W>2?-.02:.04),z+.05,b);for(const x of fo?[-.05,.05]:[-.36,.36])mesh(B(.025,h,.14),cm.carb,x,y-h/2-.02,z,b)}}
  else if(cfg.wing){const y=type==='cupe'?1.26:type==='jipe'?1.95:1.42,z=type==='cupe'?1.45:type==='jipe'?1.3:1.28,w=cfg.wing>1?1.75:1.35;if(cfg.wing===3)mesh(loft([[-.16,w*.46,0,.02,6],[0,w*.46,-.01,.04,6],[.16,w*.46,.02,.04,6]],10),plain,0,y-.19,z,b);const pl=mesh(loft([[-.2,w/2,0,.02,6],[0,w/2,-.01,.05,6],[.2,w/2,.03,.05,6]],10),cfg.wing>1?cm.black:plain,0,y,z,b);if(cfg.wing>1){mesh(loft([[-.1,w/2,0,.02,6],[.1,w/2,.03,.05,6]],6),trim,0,y+.13,z+.14,b);for(const x of[-w/2,w/2])mesh(B(.03,cfg.wing===3?.44:.22,.44),trim,x,y+(cfg.wing===3?-.06:.03),z,b)}for(const x of[-.42,.42]){const h=type==='jipe'?.9:type==='buggy'?.62:.42;mesh(B(.035,h,.1),cm.black,x,y-h/2,z-.05,b).rotation.x=-.12}}
  // piloto
  if(driver.position.y>0){const pm0=pilM(cfg.pil|0);mesh(new T.CapsuleGeometry(.17,.22,6,14),pm0.suit,0,.12,0,driver);mesh(new T.SphereGeometry(.19,20,16),pm0.skin,0,.47,-.02,driver);const h=mesh(new T.SphereGeometry(.235,24,18),trim,0,.5,0,driver);h.scale.set(.95,1,1.08);mesh(new T.SphereGeometry(.22,20,10,Math.PI*1.1,Math.PI*.8,1.2,.6),cm.glass,0,.5,-.045,driver);const s=mesh(new T.TorusGeometry(.232,.02,6,28,Math.PI),plain,0,.5,0,driver);s.rotation.y=Math.PI/2;s.scale.z=1.05;for(const x of[-.17,.17]){const a=mesh(new T.CapsuleGeometry(.05,.24,4,8),pm0.suit,x,.12,-.17,driver);a.rotation.x=1.1}const w=mesh(new T.TorusGeometry(.13,.018,8,20),cm.black,0,.1,-.34,driver);w.rotation.x=-.4;if(!pm0.q.m){mesh(TG([[0,.4,.19],[0,.36,.3],[.02,.2,.36],[.02,.04,.33]],.062,.02,16),pm0.hair,0,0,0,driver);const el=mesh(new T.TorusGeometry(.045,.016,8,14),pm0.cor,0,.37,.25,driver);el.rotation.x=.4}}
  if(cfg.boss){ // chifres, espinhos e escapamentos altos do chefão
    const bone=cm.plate,hy=type==='jipe'?1.75:type==='buggy'?1.6:1.25,hz=type==='jipe'?-.1:.2;for(const x of[-1,1]){tube([[x*.45,hy,hz],[x*.95,hy+.1,hz],[x*1.15,hy+.5,hz-.1],[x*.98,hy+.95,hz-.25]],.085,bone);mesh(new T.ConeGeometry(.085,.34,10),bone,x*.93,hy+1.08,hz-.3,b).rotation.z=x*.35;
      for(let i=0;i<4;i++){const s=mesh(new T.ConeGeometry(.09,.42,8),cm.steel,x*1.08,wheelR+.35,-1+i*.65,b);s.rotation.z=-x*Math.PI/2}
      const e=mesh(CY(.08,.08,1.3,12),cm.chrome,x*.62,1.45,.75,b);e.rotation.x=.15;pipes.push([x*.62,2,.9])}
    for(let i=-2;i<=2;i++){const s=mesh(new T.ConeGeometry(.09,.45,8),cm.steel,i*.3,.62,1.72,b);s.rotation.x=Math.PI/2}}
  const body=new T.Group();body.add(bake(b));const fen=bake(fb);root.add(body,fen);let dr=null;if(driver.position.y>0){dr=new T.Group();dr.position.copy(driver.position);driver.position.set(0,0,0);dr.add(bake(driver));body.add(dr)}
  const wheels=[],wg=wheelOf(cfg.rim,wheelR,lisa);for(const x of[-wx,wx])for(const z of wz){const piv=new T.Group(),w=wg.clone();piv.position.set(x,wheelR,z);piv.add(w);root.add(piv);wheels.push({piv,w,front:z<0,y:wheelR,lock})}
  const curta=type!=='buggy'&&type!=='jipe',ant=new T.Group();ant.position.set(...({cupe:[.4,1.02,.62],jipe:[.5,1.7,.8],stock:[.45,1.38,.5],proto:[.3,.94,.75],formula:[0,.68,-.72]}[type]||[.5,1.02,.8]));body.add(ant);mesh(CY(.008,.016,curta?.5:1.2,5),cm.black,0,curta?.25:.6,0,ant);mesh(new T.SphereGeometry(curta?.03:.065,12,10),trim,0,curta?.5:1.22,0,ant);
  const flames=pipes.map(p=>{const f=new T.Mesh(flameG,flameM);f.position.set(...p);f.visible=false;body.add(f);return f});
  const blob=new T.Mesh(new T.PlaneGeometry(3.2,4.6),blobM);blob.rotation.x=-Math.PI/2;blob.position.y=.05;root.add(blob);
  if(cfg.boss)root.scale.setScalar(1.5);
  return{root,firme:type==='formula'?.45:type==='proto'?.1:lisa?.2:1,body,fen,dr,wheels,ant,flames,blob,av:0,aa:0,sq:0,own:[paint,plain,trim],
    free(){for(const g of[body,fen])g.traverse(o=>o.isMesh&&o.geometry!==flameG&&o.geometry.dispose());for(const m of this.own){if(m.map)m.map.dispose();m.dispose();MATS.splice(MATS.indexOf(m),1)}root.removeFromParent()}}}
function poseCar(m,c,dt,yaw){
  m.root.position.set(cx(c.s)+c.u,c.y,-c.s);m.root.rotation.set(c.pitch,yaw,c.roll);m.sq=Math.max(0,m.sq-dt*1.6);
  const s=c.s,t=c.air?0:Math.sin(s*1.9)*.014+Math.sin(s*3.7)*.008;m.body.position.y=t-m.sq*.2;m.body.rotation.z=clamp(c.uv*.007,-.09,.09);m.body.rotation.x=clamp((c.boost?.05:0)-c.slow*.09,-.08,.08)+t*.5;
  if(m.firme<1){m.body.position.y*=m.firme;m.body.rotation.z*=m.firme;m.body.rotation.x*=m.firme}
  m.fen.position.y=m.body.position.y*.15;m.fen.rotation.set(m.body.rotation.x*.15,0,m.body.rotation.z*.15);
  m.av+=((-c.uv*.022-c.roll*.3)-m.aa)*90*dt;m.av*=1-Math.min(1,6*dt);m.aa+=m.av*dt;m.ant.rotation.z=m.aa;m.ant.rotation.x=.12+(c.air?-c.vy*.02:Math.sin(s*1.3)*.03);if(m.dr)m.dr.rotation.z=-clamp(c.uv*.012,-.2,.2);
  for(const w of m.wheels){w.w.rotation.x-=c.speed*dt/w.y;w.piv.position.y=lerp(w.piv.position.y,c.air?w.y-.15:w.y,Math.min(1,dt*12));if(w.front)w.piv.rotation.y=clamp(-c.uv*.015,-w.lock,w.lock)}
  for(const f of m.flames){f.visible=!!c.boost;if(c.boost)f.scale.set(1+Math.random()*.3,1+Math.random()*.3,.7+Math.random()*.7)}m.blob.visible=!c.air&&!c.falling;
  if(c.dead){const e=G.t-c.dead;m.body.rotation.x+=e*3;m.body.rotation.z+=e*4;m.body.position.y+=Math.max(0,8*e-7*e*e);m.fen.position.copy(m.body.position);m.fen.rotation.copy(m.body.rotation);m.root.visible=e<2.2}else if(c.boss&&c.cansado)m.body.rotation.z+=Math.sin(G.t*22)*.035}
