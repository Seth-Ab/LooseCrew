/* The crew from the Crew Locker: same builder, same looks. Exposes self.CREW = {Crew, LOOKS}. Needs THREE. */
self.CREW=(()=>{const T=self.THREE;if(!T)return null;
if(T.ColorManagement){T.ColorManagement.legacyMode=false;T.ColorManagement.enabled=true}
const calm=matchMedia('(prefers-reduced-motion:reduce)').matches;
const COL={
 skin:[['porcelain','#f6d7c3'],['peach','#ecbb98'],['honey','#d9a074'],['tan','#c08455'],['umber','#a0683f'],['chestnut','#7d4c2e'],['cocoa','#5c3724'],['espresso','#40271c']],
 hair_color:[['black','#25222a'],['brown','#553522'],['auburn','#8c3f22'],['ginger','#cc6a2b'],['blond','#dcb064'],['grey','#a5a6aa'],['teal','#2f9a97'],['pink','#db6f9a']],
 suit_color:[['brick','#c4473a'],['teal','#1f8a86'],['plum','#7b4b8f'],['olive','#7b8440'],['navy','#34518a'],['bubblegum','#e48aa6'],['bone','#e6dfcf'],['charcoal','#4a4e57']],
 trim_color:[['white','#f2efe8'],['ink','#33363d'],['yellow','#f0b92b'],['orange','#e07b2c'],['sky','#7db7dc'],['mint','#8cc7a1'],['red','#c23c34'],['lilac','#b49ad0']]};
const hex=(k,id)=>(COL[k].find(c=>c[0]===id)||COL[k][0])[1];
const START=()=>({who:0,crew:true,pose:'stand',light:'ship',tab:0,zoom:3.6,loose:.55,looks:[
 {name:'Sprocket',number:7,build:'standard',skin:'umber',eyes:'round',brows:'flat',mouth:'smile',beard:'none',hair:'curls',hair_color:'black',hat:'goggles',suit:'coverall',suit_color:'brick',trim_color:'white',gear:'none'},
 {name:'Moss',number:42,build:'stout',skin:'peach',eyes:'sleepy',brows:'stern',mouth:'flat',beard:'beard',hair:'crop',hair_color:'ginger',hat:'beanie',suit:'dungarees',suit_color:'teal',trim_color:'yellow',gear:'none'},
 {name:'Dot',number:3,build:'lanky',skin:'cocoa',eyes:'wide',brows:'worried',mouth:'oh',beard:'none',hair:'bun',hair_color:'pink',hat:'headset',suit:'jacket',suit_color:'plum',trim_color:'mint',gear:'none'}]});
const V=(x,y,z)=>new T.Vector3(x,y,z),ss=(a,b,x)=>{x=Math.min(1,Math.max(0,(x-a)/(b-a)));return x*x*(3-2*x)},mix=(a,b,t)=>a+(b-a)*t;
const mat=(c,o={})=>new T.MeshStandardMaterial({color:c,roughness:.85,...o});
const mesh=(g,m,x=0,y=0,z=0,sx=1,sy=1,sz=1)=>{const o=new T.Mesh(g,m);o.position.set(x,y,z);o.scale.set(sx,sy,sz);o.castShadow=o.receiveShadow=true;return o};
const BALL=new T.SphereGeometry(1,28,20);

/* ---------- head: everything is a thickness field over one egg ---------- */
const H={x:.235,y:.255,z:.225};
function P(ax,ay,t=0){const c=Math.cos(ay),k=(1+.07*ss(.1,-.7,ay))*(1+t);return V(H.x*Math.sin(ax)*c*k,H.y*Math.sin(ay)*(1+t),H.z*Math.cos(ax)*c*k)}
function shell(f,m,nx=112,ny=76){const p=[],ix=[];
 for(let j=0;j<=ny;j++)for(let i=0;i<=nx;i++){const ax=(i/nx-.5)*2*Math.PI,ay=(j/ny-.5)*Math.PI,v=P(ax,ay,f(ax,ay));p.push(v.x,v.y,v.z)}
 for(let j=0;j<ny;j++)for(let i=0;i<nx;i++){const a=j*(nx+1)+i,b=a+1,c=a+nx+1,d=c+1;ix.push(a,b,d,a,d,c)}
 const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.setIndex(ix);g.computeVertexNormals();
 const n=g.attributes.normal;for(let j=0;j<=ny;j++){const a=j*(nx+1),b=a+nx,q=V(n.getX(a)+n.getX(b),n.getY(a)+n.getY(b),n.getZ(a)+n.getZ(b)).normalize();n.setXYZ(a,q.x,q.y,q.z);n.setXYZ(b,q.x,q.y,q.z)}
 return mesh(g,m)}
const HEAD=shell(()=>0,mat(0)).geometry;
const line=(pts,r,m)=>mesh(new T.TubeGeometry(new T.CatmullRomCurve3(pts),24,r,8),m);
function hairline(ax,low){const a=Math.abs(ax);return mix(mix(.6,-.08,ss(.85,1.2,a)),low,ss(1.45,1.75,a))}
const area=(ax,ay,low)=>ss(-.04,.05,ay-hairline(ax,low));
function onFace(o,ax,ay,t=0){const p=P(ax,ay,t);o.position.copy(p);o.lookAt(p.clone().multiplyScalar(2).setY(p.y*1.4));return o}

function headOf(L,gear,closed){const g=new T.Group(),skin=new T.Color(hex('skin',L.skin)),sm=mat(skin),hc=mat(hex('hair_color',L.hair_color),{roughness:.95}),trim=mat(hex('trim_color',L.trim_color)),dark=mat('#1d1a20',{roughness:.45}),white=mat('#fbf8f2',{roughness:.5});
 const deep=['chestnut','cocoa','espresso'].includes(L.skin),lip=mat(deep?skin.clone().lerp(new T.Color('#d98a80'),.55):skin.clone().lerp(new T.Color('#5a1f1c'),.62)),brow=mat(new T.Color(hex('hair_color',L.hair_color)).multiplyScalar(.8));
 g.add(mesh(HEAD,sm));
 const warm=mat(skin.clone().lerp(new T.Color('#c8443a'),.22));
 g.add(mesh(BALL,warm,0,-.012,.232,.034,.029,.028));
 for(const s of[-1,1]){g.add(mesh(BALL,sm,s*.24,-.005,-.012,.028,.052,.042));
  const e=new T.Group(),x=s*.37,y=.07;onFace(e,x,y);g.add(e);e.userData.eye=1;
  const k=closed?'closed':L.eyes;
  if(k==='closed'){e.userData.eye=0;e.add(line([V(-.036,.004,.006),V(0,-.012,.012),V(.036,.004,.006)],.0065,dark))}
  else if(k==='happy'){e.add(line([V(-.034,-.012,.006),V(0,.02,.012),V(.034,-.012,.006)],.008,deep?white:dark))}
  else if(k==='dots'){e.add(mesh(BALL,dark,0,0,0,.021,.031,.014),mesh(BALL,white,-.006,.011,.012,.0065,.0065,.004))}
  else{const r=k==='wide'?.056:.045;e.add(mesh(BALL,white,0,0,0,r*.92,r*1.08,.018),mesh(BALL,dark,-s*.006,k==='sleepy'?-.012:0,.012,k==='wide'?.016:.021,k==='wide'?.018:.026,.0095));
   if(k==='sleepy'){const lid=mesh(new T.SphereGeometry(1,24,12,0,Math.PI*2,0,Math.PI/2),warm,0,.002,0,r*1.02,r*1.17,.025);e.add(lid)}}
  if(L.brows!=='none'){const t={flat:0,worried:.055,stern:-.055}[L.brows],q=[-.13,0,.13].map((d,i)=>P(x+s*d,.4+(L.hat==='none'?0:-.05)-(i-1)*t*1.3+(i===1?.025:0),.022));g.add(line(q,.0125,brow))}}
 const M=L.mouth,my=-.36,arc=(w,f,r=.0075)=>line([-1,-.5,0,.5,1].map(i=>P(i*w,my+f(i),.012)),r,lip);
 if(closed)g.add(arc(.13,()=>0));
 else if(M==='smile')g.add(arc(.27,i=>.1*i*i-.05));else if(M==='flat')g.add(arc(.2,()=>0));
 else if(M==='smirk')g.add(arc(.21,i=>.05*(i+1)**2/2-.04));else if(M==='wobble')g.add(arc(.25,i=>[.03,-.05,.04,-.05,.03][Math.round((i+1)*2)]));
 else if(M==='oh'){const o=new T.Group();onFace(o,0,my);o.add(mesh(BALL,lip,0,0,0,.034,.043,.012),mesh(BALL,mat('#3a1216'),0,0,.005,.025,.034,.01));g.add(o)}
 else{const o=new T.Group();onFace(o,0,my+.05);const sh=new T.Shape();sh.moveTo(-.07,.014);sh.quadraticCurveTo(0,-.002,.07,.014);sh.quadraticCurveTo(.045,-.062,0,-.064);sh.quadraticCurveTo(-.045,-.062,-.07,.014);
  const mouth=mesh(new T.ExtrudeGeometry(sh,{depth:.006,bevelEnabled:false,curveSegments:14}),mat('#4a151a'),0,0,.004);const te=new T.Shape();te.moveTo(-.058,.009);te.quadraticCurveTo(0,-.004,.058,.009);te.quadraticCurveTo(.05,-.018,0,-.022);te.quadraticCurveTo(-.05,-.018,-.058,.009);
  o.add(mouth,mesh(new T.ExtrudeGeometry(te,{depth:.004,bevelEnabled:false}),white,0,0,.008));g.add(o)}
 if(L.beard==='stubble'||L.beard==='beard'){const full=L.beard==='beard';
  const f=(ax,ay)=>{const a=Math.abs(ax),top=mix(-.2,-.02,ss(.4,1.35,a)),m=ss(.05,-.05,ay-top)*ss(1.62,1.5,a),hole=ss(1,.8,Math.hypot(ax/.33,(ay+.36)/.13));return -.06+m*(1-hole)*(full?.13+.09*ss(-.4,-1,ay):.069)};
  g.add(shell(f,full?hc:mat(skin.clone().lerp(new T.Color(hex('hair_color',L.hair_color)),.45))))}
 if(L.beard==='moustache')for(const s of[-1,1])g.add(line([P(0,-.19,.05),P(s*.14,-.21,.06),P(s*.3,-.3,.04)],.019,hc));
 /* hair, squashed where headgear covers it */
 const hat=L.hat,cover=['cap','beanie','hardhat'].includes(hat),lid=(ay,t)=>cover?mix(t,Math.min(t,.05),ss(.1,.35,ay)):t;
 const K=L.hair;
 if(K!=='none'){const low={bob:-.95,braids:-.5,curls:-.5}[K]??-.42;
  const thick=(ax,ay)=>{const d=P(ax,ay).normalize(),front=ss(1.1,.2,Math.abs(ax));
   if(K==='buzz')return .035;if(K==='crop')return .085+.1*front*ss(.5,1,ay);if(K==='bob')return .13+.03*ss(0,-.6,ay);if(K==='curls')return .09;
   if(K==='mohawk')return cover?.03:.018+.3*ss(.24,.14,Math.abs(d.x))*ss(-.35,.25,ay+ss(1,2,Math.abs(ax))*.3);return .07-.018*ss(.09,.02,Math.abs(d.x))*(K==='braids'?1:0)};
  const bobSide=(ax,ay)=>{const a=Math.abs(ax);return ss(-.04,.05,ay-mix(mix(.52,-.95,ss(.8,1.0,a)),-.95,ss(1,1.3,a)))};
  g.add(shell((ax,ay)=>{const m=K==='bob'?bobSide(ax,ay):area(ax,ay,low);return mix(-.07,lid(ay,thick(ax,ay)),m)},hc));
  if(K==='curls'){let n=0;for(let i=0;i<150;i++){const y=1-2*(i+.5)/150,ay=Math.asin(y),ax=((i*2.39996)%(2*Math.PI))-Math.PI;if(ay<hairline(ax,-.45)+.06||(cover&&ay>.2))continue;const p=P(ax,ay,.13),r=.046+.012*((n++*7)%5)/5;g.add(mesh(BALL,hc,p.x,p.y,p.z,r,r,r))}}
  if(K==='bun'){const p=cover?P(Math.PI,-.1,.3):P(Math.PI,1.12,.36);g.add(mesh(BALL,hc,p.x,p.y,p.z,.095,.085,.095));}
  if(K==='ponytail'){const a=P(Math.PI,cover?.05:.45,.05);g.add(mesh(new T.TorusGeometry(.04,.014,8,18),trim,a.x,a.y,a.z-.025));g.add(line([a,V(0,a.y+.02,a.z-.11),V(.01,a.y-.14,a.z-.15),V(0,a.y-.3,a.z-.1)],.052,hc));g.add(mesh(BALL,hc,0,a.y-.3,a.z-.1,.052,.06,.052))}
  if(K==='braids')for(const s of[-1,1])for(let i=0;i<6;i++)g.add(mesh(BALL,i===5?trim:hc,s*(.225+.012*Math.sin(i)),-.1-i*.052,-.06+i*.018,.04-i*.003,.036,.04-i*.003))}
 /* headgear */
 const brim=(ax)=>.36-.1*ss(1,2.6,Math.abs(ax));
 const dome=(t,m)=>g.add(shell((ax,ay)=>mix(-.07,t,ss(-.03,.03,ay-brim(ax))),m));
 const ring=(ay,t,r,m)=>{const pts=[];for(let i=0;i<40;i++){const a=i/40*2*Math.PI-Math.PI;pts.push(P(a,ay(a),t))}g.add(mesh(new T.TubeGeometry(new T.CatmullRomCurve3(pts,true),80,r,10,true),m))};
 if(hat==='cap'){dome(.11,trim);const b=mesh(BALL,trim,0,P(0,.4).y+.006,.25,.155,.014,.135);b.rotation.x=.12;g.add(b,mesh(BALL,trim,0,H.y*1.115,0,.018,.01,.018))}
 if(hat==='beanie'){dome(.13,trim);ring(a=>brim(a)+.07,.13,.034,mat(new T.Color(hex('trim_color',L.trim_color)).multiplyScalar(.82)));g.add(mesh(BALL,trim,0,H.y*1.2,0,.045,.045,.045))}
 if(hat==='hardhat'){g.add(shell((ax,ay)=>{const d=P(ax,ay).normalize();return mix(-.07,.17+.035*ss(.13,.09,Math.abs(d.x)),ss(-.03,.03,ay-brim(ax)))},mat(hex('trim_color',L.trim_color),{roughness:.4})));ring(brim,.2,.016,trim);const b=mesh(BALL,trim,0,P(0,.37).y,.235,.17,.015,.1);b.rotation.x=.15;g.add(b)}
 if(hat==='headset'){const big={curls:.32,bob:.2,mohawk:.05}[K]??.13,q=[];for(let i=0;i<=16;i++){const a=i/16*Math.PI;q.push(V(Math.cos(a)*(H.x+.028),Math.sin(a)*H.y*(1+big),-.01))}
  g.add(line(q,.014,mat('#33363d')));for(const s of[-1,1]){const c=mesh(new T.CylinderGeometry(.062,.062,.05,24),trim,s*.262,-.005,-.01);c.rotation.z=Math.PI/2;g.add(c)}g.add(line([V(-.27,-.03,.02),V(-.24,-.12,.13),V(-.1,-.125,.225)],.008,mat('#33363d')),mesh(BALL,mat('#33363d'),-.1,-.125,.23,.018,.018,.018))}
 if(hat==='goggles'){const t=K==='curls'?.2:K==='bob'||K==='crop'?.16:.09;ring(a=>.62-.42*ss(.6,2,Math.abs(a)),t,.016,mat('#33363d'));for(const s of[-1,1]){const o=new T.Group();onFace(o,s*.3,.64,t+.03);const c=mesh(new T.CylinderGeometry(.058,.064,.05,24),trim);c.rotation.x=Math.PI/2;o.add(c,mesh(BALL,mat('#6fb6c9',{roughness:.12,metalness:.3}),0,0,.018,.047,.047,.02));g.add(o)}}
 if(hat==='cone'){const o=new T.Group(),or=mat('#e8702a'),y=H.y*(K==='none'?.86:.95);o.add(mesh(new T.BoxGeometry(.25,.024,.25),or,0,y,0),mesh(new T.CylinderGeometry(.024,.092,.27,24),or,0,y+.14,0),mesh(new T.CylinderGeometry(.049,.069,.075,24),white,0,y+.14,0));o.rotation.z=-.14;g.add(o)}
 /* breather: worn tank on, face half covered */
 if(gear==='tank'||gear==='both'){const o=new T.Group();onFace(o,0,-.4,.02);const c=mesh(new T.CylinderGeometry(.058,.078,.07,24),mat('#33363d'));c.rotation.x=Math.PI/2;const f=mesh(new T.CylinderGeometry(.04,.04,.03,20),mat('#5999d9'),0,0,.045);f.rotation.x=Math.PI/2;o.add(c,f);g.add(o);
  for(const s of[-1,1])g.add(line([P(s*.2,-.38,.06),P(s*.9,-.2,.045),P(s*1.45,-.22,.05),P(s*2.3,-.1,cover?.1:.12)],.01,mat('#33363d')));
  g.add(line([V(-.05,-.13,.25),V(-.2,-.2,.2),V(-.24,-.25,-.02),V(-.14,-.12,-.36)],.018,mat('#33363d')))}
 return g}

/* ---------- body ---------- */
const W={standard:[1,1],stout:[1.2,1.2],lanky:[.86,.84]};
const PROF=new T.SplineCurve([[.001,.53],[.11,.54],[.18,.6],[.208,.72],[.212,.85],[.2,1],[.186,1.1],[.15,1.19],[.095,1.245],[.07,1.27]].map(p=>new T.Vector2(...p))).getSpacedPoints(64);
const TW=1024,TH=768,py=y=>{let i=PROF.findIndex(p=>p.y>=y);if(i<0)i=64;return TH*(1-i/64)};
function cloth(L){const c=document.createElement('canvas');c.width=TW;c.height=TH;const x=c.getContext('2d'),a=hex('suit_color',L.suit_color),b=hex('trim_color',L.trim_color),F=TW/2,dk='#0000002e';
 const box=(col,l,y1,r,y0)=>{x.fillStyle=col;x.fillRect(l,py(y1),r-l,py(y0)-py(y1))},rr=(col,l,y1,w,y0,r=14)=>{x.fillStyle=col;x.beginPath();x.roundRect(l,py(y1),w,py(y0)-py(y1),r);x.fill()};
 box(a,0,2,TW,0);let ink=b,back=b;
 if(L.suit==='coverall'){box(b,0,1.3,TW,1.17);box(dk,F-3,1.17,F+3,.56);box(dk,0,.76,TW,.72);rr(b,F+55,1.1,105,.98)}
 if(L.suit==='vest'){box(b,0,1.3,TW,.78);x.fillStyle=a;x.beginPath();x.moveTo(F-26,py(.78));x.lineTo(F-95,py(1.27));x.lineTo(F+95,py(1.27));x.lineTo(F+26,py(.78));x.fill();for(const y of[.88,1.02])for(const[l,r]of[[0,F-60],[F+60,TW]]){box('#d9dde2',l,y+.035,r,y);box('#0000001f',l,y,r,y-.004)}rr(a,F+110,1.16,100,1.065);back=a}
 if(L.suit==='dungarees'){box(b,0,1.3,TW,.5);box(a,0,.9,TW,0);rr(a,F-125,1.1,250,.86,18);for(const s of[-1,1]){x.fillStyle=a;x.beginPath();x.moveTo(F+s*70,py(1.08));x.lineTo(F+s*110,py(1.08));x.lineTo(F+s*150,py(1.3));x.lineTo(F+s*105,py(1.3));x.fill();x.fillStyle='#f0d9a0';x.beginPath();x.arc(F+s*92,py(1.065),11,0,7);x.fill()}
  for(const o of[0,TW]){x.strokeStyle=a;x.lineWidth=40;x.beginPath();x.moveTo(o-60,py(.88));x.lineTo(o-140,py(1.3));x.moveTo(o+60,py(.88));x.lineTo(o+140,py(1.3));x.stroke()}rr('#00000022',F-60,1.0,120,.89);back=a}
 if(L.suit==='jacket'){box('#3f434c',0,.74,TW,0);box(b,0,.8,TW,.74);box(b,0,1.3,TW,1.2);box(b,F-5,1.2,F+5,.8);for(const s of[-1,1]){x.fillStyle=dk;x.save();x.translate(F+s*110,py(.93));x.rotate(s*.25);x.fillRect(-7,-34,14,68);x.restore()}}
 const con=h=>{const n=parseInt(h.slice(1),16);return((n>>16)*.3+(n>>8&255)*.59+(n&255)*.11)>140?'#1d1f25':'#fff'},tag=(t,px,y,s,col)=>{x.font=`900 ${s}px Rubik,sans-serif`;x.textAlign='center';x.textBaseline='middle';x.fillStyle=col;x.fillText(t,px,py(y))};
 const n=String(L.number);
 if(L.suit==='coverall')tag(n,F+107,1.036,82,con(b));if(L.suit==='vest')tag(n,F+160,1.108,66,con(a));if(L.suit==='dungarees')tag(n,F,.944,78,con(a));if(L.suit==='jacket')tag(n,F+92,1.08,82,con(a));
 const bc=L.suit==='coverall'||L.suit==='jacket'?con(a):back;
 for(const o of[0,TW]){if(L.suit==='vest'){rr(a,o-105,1.0,210,.8,16);tag(n,o,.9,120,con(a));}else tag(n,o,.96,L.suit==='dungarees'?110:180,L.suit==='dungarees'?con(b):bc);tag(L.name.toUpperCase(),o,L.suit==='vest'?1.12:1.1,40,L.suit==='coverall'||L.suit==='jacket'?con(a):con(b))}
 const t=new T.CanvasTexture(c);t.encoding=T.sRGBEncoding;t.wrapS=T.RepeatWrapping;t.anisotropy=8;return t}

class Hose{constructor(m,r0,r1){this.n=20;this.k=14;this.r0=r0;this.r1=r1;const g=new T.BufferGeometry(),c=(this.n+1)*(this.k+1);g.setAttribute('position',new T.BufferAttribute(new Float32Array(c*3),3));g.setAttribute('normal',new T.BufferAttribute(new Float32Array(c*3),3));const ix=[];for(let i=0;i<this.n;i++)for(let j=0;j<this.k;j++){const a=i*(this.k+1)+j,b=a+this.k+1;ix.push(a,a+1,b,b,a+1,b+1)}g.setIndex(ix);this.mesh=mesh(g,m);this.mesh.frustumCulled=false}
 set(a,b,pole,len){const d=b.clone().sub(a),D=d.length(),dir=d.clone().divideScalar(D||1),h=D<len?Math.sqrt(len*len-D*D)*.5:0,side=pole.clone().addScaledVector(dir,-pole.dot(dir)).normalize(),c=a.clone().add(b).multiplyScalar(.5).addScaledVector(side,h*1.25),thin=Math.sqrt(Math.min(1,len/D));
  const pa=this.mesh.geometry.attributes.position,na=this.mesh.geometry.attributes.normal,bn=dir.clone().cross(side).normalize(),t=V(),p=V(),n=V(),q=V();let v=0;
  for(let i=0;i<=this.n;i++){const u=i/this.n,w=1-u;p.set(0,0,0).addScaledVector(a,w*w).addScaledVector(c,2*u*w).addScaledVector(b,u*u);t.set(0,0,0).addScaledVector(c.clone().sub(a),w).addScaledVector(b.clone().sub(c),u).normalize();n.crossVectors(bn,t).normalize();const r=mix(this.r0,this.r1,u)*mix(1,thin,Math.sin(u*Math.PI)*.8+.2);
   for(let j=0;j<=this.k;j++){const an=j/this.k*2*Math.PI;q.set(0,0,0).addScaledVector(n,Math.cos(an)).addScaledVector(bn,Math.sin(an));na.setXYZ(v,q.x,q.y,q.z);pa.setXYZ(v,p.x+q.x*r,p.y+q.y*r,p.z+q.z*r);v++}}
  pa.needsUpdate=na.needsUpdate=true;this.dir=t.clone()}}
function tankOf(col='#5999d9'){const g=new T.Group(),m=mat(col,{roughness:.45});g.add(mesh(new T.CapsuleGeometry(.14,.32,8,28),m),mesh(new T.CylinderGeometry(.145,.145,.12,28),mat('#f2efe8'),0,.05,0),mesh(new T.CylinderGeometry(.04,.05,.1,16),mat('#33363d'),0,.33,0));return g}
/* Pose targets in metres, facing +z here (the game faces -z). hr/hl hands, fr/fl feet. */
const POSE={
 stand:{y:0,rot:[0,0,0],hr:[-.35,.64,.07],hl:[.35,.64,.07],fr:[-.12,.1,0],fl:[.12,.1,0],head:[0,0,0],feet:1},
 wave:{y:0,rot:[0,0,.04],hr:[-.5,1.56,.14],hl:[.35,.64,.07],fr:[-.13,.1,0],fl:[.13,.1,0],head:[-.05,0,-.1],feet:1},
 grip:{y:.36,rot:[.22,0,-.3],hr:[-.36,1.66,.2],hl:[.5,.98,.25],fr:[-.16,.14,-.3],fl:[.12,.06,-.16],head:[-.25,0,.12],rail:1},
 drift:{y:.42,rot:[.18,.3,.22],hr:[-.62,1.3,.3],hl:[.6,1.02,.28],fr:[-.24,.12,-.12],fl:[.24,.2,.2],head:[-.1,0,-.12]},
 catch:{y:.3,rot:[.12,0,.1],hr:[-.46,1.86,.78],hl:[.55,.95,-.02],fr:[-.16,.12,-.28],fl:[.2,.1,-.12],head:[-.08,-.2,0],stretch:1},
 carry:{y:0,rot:[-.06,0,0],hr:[-.19,.85,.35],hl:[.19,.85,.35],fr:[-.14,.1,.02],fl:[.14,.1,-.02],head:[.05,0,0],feet:1,tank:1},
 out:{y:.42,rot:[.3,-.2,.16],hr:[-.38,1.0,.42],hl:[.42,.95,.4],fr:[-.16,.16,-.12],fl:[.18,.12,-.02],head:[.42,.1,.22],out:1}};
const ARM=.62,LEG=.54;
class Crew{constructor(){this.root=new T.Group();this.tilt=new T.Group();this.root.add(this.tilt);this.cur=null;this.pt={};this.ph=Math.random()*6;this.yaw=0;this.free=[]}
 build(L,closed){for(const f of this.free)f.dispose();this.tilt.clear();this.L=L;this.closed=closed;const[w,lw]=W[L.build],a=hex('suit_color',L.suit_color),b=hex('trim_color',L.trim_color),glove=mat('#3a3d45'),tex=cloth(L),t=this.tilt;
  const cm=new T.MeshStandardMaterial({map:tex,roughness:.92}),lathe=new T.LatheGeometry(PROF,56,Math.PI);this.free=[tex];
  t.add(mesh(lathe,cm,0,0,0,w,1,.82*Math.sqrt(w)));
  const col=L.suit==='dungarees'||L.suit==='jacket'?b:a,leg=L.suit==='jacket'?'#3f434c':a,sl=mat(col,{roughness:.92}),lm=mat(leg,{roughness:.92}),cf=mat(L.suit==='dungarees'||L.suit==='jacket'?a:b),bt=mat('#33363d'),sole=mat('#8d929c');
  const c=mesh(new T.TorusGeometry(.088,.027,12,32),mat(L.suit==='vest'?a:b),0,1.262,0);c.rotation.x=Math.PI/2;t.add(c);
  this.head=headOf(L,L.gear,closed);this.neck=new T.Group();this.neck.position.set(0,1.27,0);this.head.position.y=.27;this.neck.add(this.head);t.add(this.neck);
  this.w=w;this.limb={};
  for(const k of['hr','hl','fr','fl']){const s=k[1]==='r'?-1:1,arm=k[0]==='h',h=arm?new Hose(sl,.073*lw,.056*lw):new Hose(lm,.108*lw,.084*lw),e=new T.Group();
   if(arm){const cu=mesh(new T.CylinderGeometry(.069*Math.sqrt(lw),.066*Math.sqrt(lw),.05,20),cf,0,.03,0);const th=mesh(new T.CapsuleGeometry(.026,.045,6,12),glove,-s*.066,-.045,.03);th.rotation.z=-s*.55;const fi=new T.Group();fi.position.set(0,-.1,.004);for(let i=-1;i<2;i++)fi.add(mesh(new T.CapsuleGeometry(.0265,.05,6,12),glove,i*.043,-.028,0));e.add(cu,mesh(BALL,glove,0,-.055,0,.077,.074,.05),fi,th);h.fi=fi}
   else{const cu=mesh(new T.CylinderGeometry(.101*Math.sqrt(lw),.092,.11,22),bt,0,.035,0);e.add(cu,mesh(BALL,bt,0,-.035,.05,.088,.07,.145),mesh(new T.CylinderGeometry(1,1,1,28),sole,0,-.087,.05,.086,.026,.143))}
   t.add(arm?mesh(BALL,sl,s*.158*w,1.128,0,.079*lw,.079*lw,.077*lw):mesh(BALL,lm,s*.098*w,.61,0,.112*lw,.1*lw,.112*lw));h.end=e;t.add(h.mesh,e);this.limb[k]=h}
  this.gear=new T.Group();t.add(this.gear);const G=L.gear,strap=mat('#33363d');
  if(G==='tank'||G==='both'){const k=tankOf();k.position.set(0,1.2,-.42);this.gear.add(k,mesh(new T.BoxGeometry(.24,.42,.1),strap,0,1.02,-.225));for(const s of[-1,1])this.gear.add(line([V(s*.1,.86,-.2*w),V(s*.215*w,.95,0),V(s*.15*w,1.04,.168*Math.sqrt(w)),V(s*.125,1.19,.115),V(s*.115,1.25,0),V(s*.1,1.2,-.16)],.017,strap))}
  this.jets=[];if(G==='jetpack'||G==='both'){const r=mesh(new T.TorusGeometry(.212,.024,10,40),strap,0,.76,0,w,.84*Math.sqrt(w),1);r.rotation.x=Math.PI/2;this.gear.add(r);for(const s of[-1,1]){const x=s*(.212*w+.05);this.gear.add(mesh(new T.CapsuleGeometry(.055,.15,8,20),mat(b,{roughness:.4}),x,.76,-.09),mesh(new T.CylinderGeometry(.032,.05,.05,18),mat('#8d929c',{metalness:.5,roughness:.4}),x,.605,-.09));const f=mesh(new T.ConeGeometry(.036,.17,16),new T.MeshBasicMaterial({color:'#73bfff',transparent:true,opacity:.85}),x,.5,-.09);f.rotation.x=Math.PI;f.castShadow=false;this.jets.push(f);this.gear.add(f)}}
  this.held=tankOf('#c7ccd6');this.held.position.set(0,.86,.42);t.add(this.held);
  t.traverse(o=>{if(o.isMesh)this.free.push(o.material,...(o.geometry===BALL||o.geometry===HEAD?[]:[o.geometry]))})}
 tick(dt,time,name,loose){const p=POSE[name],c=this.cur??={y:p.y,rot:[...p.rot],head:[...p.head],a:{}},f=dt>0?1-Math.exp(-dt*7):1,w=calm?0:1,ph=this.ph;
  c.y=mix(c.y,p.y,f);for(let i=0;i<3;i++){c.rot[i]=mix(c.rot[i],p.rot[i],f);c.head[i]=mix(c.head[i],p.head[i],f)}
  const fl=p.feet?0:1,bob=w*(fl*.05*Math.sin(time*.9+ph)),br=w*Math.sin(time*2.1+ph);
  const e=new T.Euler(c.rot[0]+w*fl*.05*Math.sin(time*.7+ph),c.rot[1],c.rot[2]+w*fl*.06*Math.sin(time*.6+ph));this.tilt.quaternion.setFromEuler(e);const o=V(0,.95,0).applyQuaternion(this.tilt.quaternion);this.tilt.position.set(-o.x,.95-o.y+c.y+(p.rail?0:bob),-o.z);
  this.root.rotation.y=this.yaw;this.root.updateMatrixWorld(true);
  this.neck.rotation.set(c.head[0]+.015*br,c.head[1]+w*.06*Math.sin(time*.5+ph),c.head[2]);
  const blink=w&&!this.closed&&((time+ph)%3.7)<.13?.12:1;for(const q of this.head.children)if(q.userData.eye)q.scale.y=blink;
  this.held.visible=!!p.tank;for(const j of this.jets){j.visible=!p.feet&&name!=='out'&&!p.rail;j.scale.y=.8+.25*Math.sin(time*40+ph)}
  for(const k in this.limb){const h=this.limb[k],arm=k[0]==='h',s=k[1]==='r'?-1:1,sh=arm?V(s*.165*this.w,1.135,0):V(s*.098*this.w,.6,0),g=V(...p[k]);
   if(arm&&!p.tank)g.x+=s*(this.w-1)*.16;if(p.tank&&arm)g.x*=1;if(name==='wave'&&k==='hr')g.x+=w*.1*Math.sin(time*7);if(arm&&p.feet)g.y+=.006*br;if(!p.feet&&!(p.rail&&k==='hr')){g.y+=w*.04*Math.sin(time*1.1+ph+s+(arm?0:2));g.z+=w*.05*Math.cos(time*.8+ph+s*2)}
   const goal=this.tilt.localToWorld(g.clone()),st=this.pt[k]??={p:goal.clone(),v:V(0,0,0)},hold=(p.rail&&k==='hr')||(!arm&&p.feet)||(p.tank&&arm);
   const K=hold?700:mix(420,34,loose),C=2*Math.sqrt(K)*(hold?1:mix(1,.2,loose));let left=Math.min(dt,.05);if(!dt)st.p.copy(goal);while(left>0){const q=Math.min(left,.008);st.v.addScaledVector(goal.clone().sub(st.p),K*q).multiplyScalar(Math.exp(-C*q));st.p.addScaledVector(st.v,q);left-=q}
   if(!calm===false)st.p.copy(goal);
   const L=arm?ARM:LEG,loc=this.tilt.worldToLocal(st.p.clone()),d=loc.clone().sub(sh),mx=L*(p.stretch&&k==='hr'?2.2:1.06);if(d.length()>mx)loc.copy(sh).addScaledVector(d,mx/d.length());
   h.set(sh,loc,arm?V(s*.8,-.35,-.7):V(s*.15,0,1),L);const y=h.dir.clone().negate(),z0=arm?V(0,0,1):V(0,.0,1);if(Math.abs(y.z)>.85)z0.set(0,y.z>0?-1:1,0);const x=z0.clone().addScaledVector(y,-z0.dot(y)).normalize(),X=y.clone().cross(x);h.end.quaternion.setFromRotationMatrix(new T.Matrix4().makeBasis(X,y,x));if(!arm&&p.feet)h.end.quaternion.identity();h.end.position.copy(loc);
   if(arm)h.fi.rotation.x=(p.rail&&k==='hr')||p.tank?-1.5:name==='wave'&&k==='hr'||p.stretch?-.1:-.45}}}


return{Crew,LOOKS:START().looks}})();
