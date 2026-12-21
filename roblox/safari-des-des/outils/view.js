const {chromium}=require('playwright'),fs=require('fs');(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-webgl','--ignore-gpu-blocklist']});
const three=require('child_process').execSync('curl -s https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js',{maxBuffer:1e7}).toString();
const p=await(await b.newContext({viewport:{width:390*5,height:2280},ignoreHTTPSErrors:true})).newPage();p.on('pageerror',e=>console.log('ERR',e.message));
await p.setContent('<link rel=stylesheet href="https://fonts.googleapis.com/css2?family=Fredoka+One&display=block"><style>body{margin:0;display:grid;grid-template-columns:repeat(5,390px)}.s{position:relative;width:390px;height:760px;overflow:hidden;background:#8cc8f5}.s *{position:absolute;box-sizing:border-box}</style>');
await p.addScriptTag({content:three});
await p.evaluate(()=>{
 window.R=new THREE.WebGLRenderer({antialias:true,alpha:true,preserveDrawingBuffer:true});
 window.mesh=(o,geo)=>{const m=new THREE.Mesh(geo,new THREE.MeshLambertMaterial({color:'#'+String(o.c).replace('#','')}));const c=o.m;m.matrixAutoUpdate=false;m.matrix.set(c[3],c[4],c[5],c[0],c[6],c[7],c[8],c[1],c[9],c[10],c[11],c[2],0,0,0,1).multiply(new THREE.Matrix4().makeScale(...(o.cyl?[o.s[0],o.s[1],o.s[2]]:o.s)));return m};
 const B=new THREE.BoxGeometry(1,1,1),S=new THREE.SphereGeometry(.5,24,16),Y=new THREE.CylinderGeometry(.5,.5,1,24).rotateZ(Math.PI/2);
 window.draw3=(list,cam,fov,w,h,bg)=>{const sc=new THREE.Scene();if(bg)sc.background=new THREE.Color(bg);sc.add(new THREE.HemisphereLight('#fff','#889',.75));const d=new THREE.DirectionalLight('#fff',.5);d.position.set(1,1.6,1.2);sc.add(d);for(const o of list)sc.add(mesh(o,o.b?S:o.cyl?Y:B));
  const c=new THREE.PerspectiveCamera(fov,w/h,.1,1500);c.matrixAutoUpdate=false;const m=cam;c.matrix.set(m[3],m[4],m[5],m[0],m[6],m[7],m[8],m[1],m[9],m[10],m[11],m[2],0,0,0,1);c.updateMatrixWorld(true);R.setSize(w,h);R.render(sc,c);return R.domElement.toDataURL()};
 window.render=(j)=>{const s=document.createElement('div');s.className='s';document.body.append(s);s.style.background=`url(${draw3(j.world,j.cam,j.fov,390,760,'#8cc8f5')})`;
  const K=(n,c)=>n.k.find(x=>x.C===c);
  const size=(n,w,h)=>{let z=n.Size||[1,0,1,0],W=z[0]*w+z[1],H=z[2]*h+z[3];const m=K(n,'UISizeConstraint');if(m){W=Math.min(W,m.MaxSize[0]);H=Math.min(H,m.MaxSize[1])}const a=K(n,'UIAspectRatioConstraint');if(a){const r=a.AspectRatio||1;if(W/H>r)W=H*r;else H=W/r}return[W,H]};
  const paint=(n,par,w,h,over)=>{if(!('BackgroundTransparency'in n)||n.Visible===false)return 0;let[W,H]=size(n,w,h);const e=document.createElement('div');par.append(e);
   const pos=n.Position||[0,0,0,0],an=n.AnchorPoint||[0,0];let x=pos[0]*w+pos[1]-an[0]*W,y=pos[2]*h+pos[3]-an[1]*H;if(over){x=over[0];y=over[1]}
   if(n.AutomaticSize==='XY'){e.style.width='max-content';e.style.maxWidth='370px'}else{e.style.width=W+'px';e.style.height=H+'px'}
   e.style.left=x+'px';e.style.top=y+'px';if(n.AutomaticSize==='XY')e.style.transform='translateX(-50%)',e.style.left=pos[0]*w+'px';
   e.style.zIndex=n.ZIndex||1;const alpha=1-(n.BackgroundTransparency||0);const g=K(n,'UIGradient');if(alpha>0){e.style.background=g?`linear-gradient(${90+(g.Rotation||0)}deg,${g.Color[0]},${g.Color[1]})`:n.BackgroundColor3+Math.round(alpha*255).toString(16).padStart(2,'0')}
   const c=K(n,'UICorner');if(c)e.style.borderRadius=(c.CornerRadius[0]*Math.min(W,H)+c.CornerRadius[1])+'px';
   const st=K(n,'UIStroke'),isT=n.Text!==undefined;if(st&&(!isT||st.ApplyStrokeMode==='Border'))e.style.boxShadow=`0 0 0 ${st.Thickness}px ${st.Color}`;
   let tr='';if(n.Rotation)tr+=`rotate(${n.Rotation}deg)`;const us=K(n,'UIScale');if(us)tr+=`scale(${us.Scale})`;if(tr)e.style.transform=tr;
   if(n.Text){const t=document.createElement('div');const pd=K(n,'UIPadding');t.style.cssText=`${n.AutomaticSize==='XY'?'position:static;padding:8px 14px;':'inset:0;'}display:flex;align-items:center;white-space:${n.TextWrapped?'pre-wrap':'pre'};color:${n.TextColor3};font:${n.TextScaled?(H<33?(H>32.5||H<=32&&W<80?11:Math.min(H*.7,30)):Math.min(H*.75,Math.min(30,W/Math.max(6,n.Text.length*.56)))):n.TextSize}px/1.1 "Fredoka One";justify-content:${{Left:'flex-start',Right:'flex-end'}[n.TextXAlignment]||'center'};text-align:${n.TextXAlignment==='Left'?'left':'center'};opacity:${1-(n.TextTransparency||0)};`+(st&&st.ApplyStrokeMode!=='Border'?'text-shadow:0 2px #0a1a12,0 -2px #0a1a12,2px 0 #0a1a12,-2px 0 #0a1a12':'');t.textContent=n.Text;e.append(t)}
   if(n.C==='ViewportFrame'){const parts=[];const walk=q=>{if(q.C==='Part')parts.push({m:q.CFrame,s:q.Size,c:q.Color});q.k.forEach(walk)};n.k.forEach(walk);const ca=K(n,'Camera');e.style.background=`url(${draw3(parts,ca.CFrame,40,Math.round(W),Math.round(H))})`;return H}
   if(n.C==='ScrollingFrame')e.style.overflow='hidden';
   const pd=K(n,'UIPadding'),pl=pd&&!isT?pd.PaddingLeft[1]:0,pr=pd&&!isT?pd.PaddingRight[1]:0,pt=pd&&!isT?pd.PaddingTop[1]:0;const iw=W-pl-pr;
   const L=K(n,'UIListLayout'),G=K(n,'UIGridLayout'),ks=n.k.filter(q=>'BackgroundTransparency'in q&&q.Visible!==false);
   if(L||G)ks.sort((a,b)=>(a.LayoutOrder||0)-(b.LayoutOrder||0));
   if(L){const gap=L.Padding;if(L.FillDirection==='Horizontal'){const q=ks.map(k=>size(k,iw,H)),g=gap[0]*iw+gap[1];let X=(iw-q.reduce((a,z)=>a+z[0],0)-g*(q.length-1))/2;ks.forEach((k,i)=>{paint(k,e,iw,H,[X,(H-q[i][1])/2]);X+=q[i][0]+g})}
    else{let Y=pt;ks.forEach(k=>{Y+=paint(k,e,iw,H,[pl,Y])+gap[1]})}}
   else if(G){const cw=G.CellSize[1],ch=G.CellSize[3],g=G.CellPadding[1],n0=Math.floor((iw+g)/(cw+g));ks.forEach((k,i)=>{k.Size=[0,cw,0,ch];paint(k,e,iw,H,[(i%n0)*(cw+g),Math.floor(i/n0)*(ch+g)])});H=Math.ceil(ks.length/n0)*(ch+g);e.style.height=H+'px'}
   else ks.forEach(k=>paint(k,e,W,H));return H};
  const scr=j.ui.k.filter(q=>q.C==='ScreenGui'&&q.Enabled!==false).sort((a,b)=>(a.DisplayOrder||0)-(b.DisplayOrder||0));
  for(const g of scr){const top=g.Name==='Lunette'?0:36,l=document.createElement('div');l.style.cssText=`left:0;top:${top}px;width:390px;height:${760-top}px;z-index:${10+(g.DisplayOrder||0)}`;s.append(l);g.k.forEach(q=>paint(q,l,390,760-top))}}});
for(const f of fs.readdirSync('.').filter(f=>/^shot_.*json$/.test(f)).sort()){const j=JSON.parse(fs.readFileSync(f));const fx=n=>{if(!Array.isArray(n.k))n.k=[];n.k.forEach(fx)};fx(j.ui);await p.evaluate(j=>render(j),j)}
await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(500);await p.screenshot({path:'ecrans.png'});await b.close()})().catch(e=>{console.log('FAIL',e.message);process.exit(1)})
