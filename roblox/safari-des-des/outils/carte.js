// dessine la place centrale depuis dump.json (2 vues)
const {chromium}=require('playwright'),fs=require('fs');(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-webgl','--ignore-gpu-blocklist']});
const three=require('child_process').execSync('curl -s https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js',{maxBuffer:1e7}).toString();
const p=await b.newPage({viewport:{width:1000,height:1120}});await p.setContent('<body style="margin:0">');await p.addScriptTag({content:three});
await p.evaluate(list=>{const B=new THREE.BoxGeometry(1,1,1),Y=new THREE.CylinderGeometry(.5,.5,1,24).rotateZ(Math.PI/2);
const W=new THREE.BufferGeometry();const v=[[-.5,-.5,-.5],[-.5,-.5,.5],[-.5,.5,.5],[.5,-.5,-.5],[.5,-.5,.5],[.5,.5,.5]],f=[0,1,2,3,5,4,0,3,4,0,4,1,1,4,5,1,5,2,0,2,5,0,5,3];W.setAttribute('position',new THREE.Float32BufferAttribute(f.flatMap(i=>v[i]),3));W.computeVertexNormals();
const sc=new THREE.Scene();sc.background=new THREE.Color('#8cc8f5');sc.add(new THREE.HemisphereLight('#fff','#889',.75));const d=new THREE.DirectionalLight('#fff',.5);d.position.set(1,1.6,1.2);sc.add(d);
for(const o of list){if(o.g)continue;const m=new THREE.Mesh(o.wedge?W:o.cyl?Y:B,new THREE.MeshLambertMaterial({color:'#'+o.c,side:2}));const c=o.m;m.matrixAutoUpdate=false;m.matrix.set(c[3],c[4],c[5],c[0],c[6],c[7],c[8],c[1],c[9],c[10],c[11],c[2],0,0,0,1).multiply(new THREE.Matrix4().makeScale(...o.s));sc.add(m)}
const R=new THREE.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});document.body.append(R.domElement);R.setSize(1000,1120);R.autoClear=false;R.setScissorTest(true);
const V=[[[34,42,-14],[-8,0,62]],[[0,34,92],[0,2,10]]];V.forEach((q,i)=>{const c=new THREE.PerspectiveCamera(65,1000/560,.1,900);c.position.set(...q[0]);c.lookAt(...q[1]);R.setViewport(0,i*560,1000,560);R.setScissor(0,i*560,1000,560);R.clear();R.render(sc,c)})},JSON.parse(fs.readFileSync('dump.json')));
await p.screenshot({path:'carte.png'});await b.close()})()
