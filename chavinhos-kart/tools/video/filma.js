// node filma.js nome "opcoes" segundos [largura altura fps passo] — grava quadro a quadro com relógio falso
const {chromium}=require('playwright');const fs=require('fs');(async()=>{const [,,nome,op,seg,w=1080,h=1920,fps=30,passo=1]=process.argv;
const D='/tmp/claude-0/s/364289346320/scratchpad/filme/'+nome+'/';fs.rmSync(D,{recursive:true,force:true});fs.mkdirSync(D,{recursive:true});
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
const p=await b.newPage({viewport:{width:+w,height:+h}});
await p.addInitScript(()=>{const now=performance.now.bind(performance),raf=window.requestAnimationFrame.bind(window),dn=Date.now;let falso=null;let fila=[];
performance.now=()=>falso===null?now():falso;Date.now=()=>falso===null?dn():Math.round(falso);
window.requestAnimationFrame=f=>{if(falso===null)return raf(t=>{if(falso===null)f(t);else fila.push(f)});fila.push(f);return 1};
const log=console.log;console.log=(...a)=>{if(String(a[0]).includes('FILME JA')){falso=now();window.__ja=true}log(...a)};
window.__passo=(ms)=>{falso+=ms;const q=fila;fila=[];q.forEach(f=>f(falso));return q.length};
window.__foto=()=>document.querySelector('canvas').toDataURL('image/jpeg',0.95)});
p.on('console',m=>{if(/ERROR|at: /.test(m.text()))console.log(nome,m.text().slice(0,250))});
await p.route('**/',async r=>{const q=await r.fetch();let t=await q.text();t=t.replace(/"args":\[\]/,'"args":'+JSON.stringify(['--','--ensaio=filme:'+op]));await r.fulfill({response:q,body:t})});
await p.goto('http://localhost:8166/teste/');await p.waitForFunction(()=>window.__ja,null,{timeout:90000,polling:200});await p.waitForTimeout(300);
const N=Math.round(seg*fps/passo);const t0=Date.now();
for(let i=0;i<N;i++){const s=await p.evaluate(({ms,k})=>{window.__passo(ms);return window.__foto()},{ms:1000*passo/fps});fs.writeFileSync(D+String(i).padStart(4,'0')+'.jpg',Buffer.from(s.split(',')[1],'base64'))}
console.log(nome,N,'quadros em',Math.round((Date.now()-t0)/1000)+'s');await b.close()})()
