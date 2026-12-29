/* The Jerry-Rig in 3D. Coordinates are the game's (meters, bow -z, port -x, main deck y 0, crew deck y 3.5),
   taken from scenes/ship/jerry_rig.tscn and jerry_rig_exterior.tscn.
   Everything is added with tags, then merged into one mesh per material and tag set:
   look n(ew) | g(ray box) | *   deck m(ain) | u(pper) | o(utside)   stage d(ay one) | l(ater) | *   ceil 1 = hidden in cutaways   obs y | n = only with | without the observation deck */
self.SHIP=(()=>{const T=self.THREE;if(!T)return null;
if(T.ColorManagement){T.ColorManagement.legacyMode=false;T.ColorManagement.enabled=true}
const V=(x,y,z)=>new T.Vector3(x,y,z),PI=Math.PI;
const C={floor:'#5c616b',tile:'#686e79',wall:'#9ea3ad',panel:'#b3b8c1',frame:'#7d838f',dark:'#3a3e47',ink:'#25282f',lamp:'#fff3df',door:'#d98c33',grip:'#f2b81a',steel:'#8d929c',
 teal:'#3f8f8c',bone:'#ddd5c2',olive:'#7b8055',navy:'#40598c',plum:'#7d5f8c',tug:'#687a97',brass:'#b08a4a',tape:'#cfd3d9',air:'#5999d9',cart:'#4dbf8c',hull:'#a9adb5',hull2:'#979ca6',hull3:'#b9bcc1'};
const G={floor:'#5c616b',wall:'#9ea3ad',crate:'#d98c33',hatch:'#e6bf26',engine:'#4d576b',window:'#0d142e',hull:'#75808f',trim:'#525966',nozzle:'#33363d',desk:'#333842',rec:'#4d7380'};
const root=new T.Group(),bins=new Map(),singles=[];
const MATS={matte:new T.MeshStandardMaterial({vertexColors:true,roughness:.87}),gloss:new T.MeshStandardMaterial({vertexColors:true,roughness:.42,metalness:.12}),glow:new T.MeshBasicMaterial({vertexColors:true}),two:new T.MeshStandardMaterial({vertexColors:true,roughness:.87,side:T.DoubleSide})};
let tag={look:'n',deck:'m',stage:'*',ceil:0,obs:'*'},nm=new T.Matrix3();
const withTag=(t,f)=>{const o=tag;tag={...tag,...t};f();tag=o};
function add(g,col,m,mat='matte',cast=1){if(g.index)g=g.toNonIndexed();const k=[mat,tag.look,tag.deck,tag.stage,tag.ceil,tag.obs,cast].join('|');let b=bins.get(k);if(!b)bins.set(k,b={p:[],n:[],c:[],mat,tag,cast});
 const p=g.attributes.position,n=g.attributes.normal,c=new T.Color(col),v=V();nm.getNormalMatrix(m);
 for(let i=0;i<p.count;i++){v.fromBufferAttribute(p,i).applyMatrix4(m);b.p.push(v.x,v.y,v.z);v.fromBufferAttribute(n,i).applyMatrix3(nm).normalize();b.n.push(v.x,v.y,v.z);b.c.push(c.r,c.g,c.b)}}
const E=new T.Euler(),Q=new T.Quaternion(),ONE=V(1,1,1);
const at=(x,y,z,ry=0,rx=0,rz=0)=>new T.Matrix4().compose(V(x,y,z),Q.setFromEuler(E.set(rx,ry,rz,'YXZ')),ONE);
/* ---------- shapes ---------- */
const rr=(w,h,r)=>{const s=new T.Shape(),x=w/2,y=h/2;r=Math.min(r,x*.98,y*.98);s.moveTo(-x+r,-y);s.lineTo(x-r,-y);s.absarc(x-r,-y+r,r,-PI/2,0);s.lineTo(x,y-r);s.absarc(x-r,y-r,r,0,PI/2);s.lineTo(-x+r,y);s.absarc(-x+r,y-r,r,PI/2,PI);s.lineTo(-x,-y+r);s.absarc(-x+r,-y+r,r,PI,PI*1.5);return s};
const memo={};const once=(k,f)=>memo[k]??=f();
const f3=n=>n.toFixed(3);
/* soft solid block, centered */
const block=(w,h,d,r=.045)=>once('b'+[w,h,d,r].map(f3),()=>{r=Math.min(r,w*.45,h*.45,d*.45);const g=new T.ExtrudeGeometry(rr(w-2*r,h-2*r,Math.max(r*.8,.004)),{depth:Math.max(.001,d-2*r),bevelEnabled:true,bevelSize:r,bevelThickness:r,bevelSegments:2,curveSegments:2});g.translate(0,0,-d/2+r);return g});
/* a panel with no back, so cutaways can see through it from behind. Lies in XY, faces +z */
const plate=(w,h,d=.03,r=.06)=>once('p'+[w,h,d,r].map(f3),()=>{const b=Math.min(.014,d*.6),a=rr(w,h,r).getPoints(3),q=rr(w-2*b,h-2*b,Math.max(.002,r-b)).getPoints(3),p=[],n=Math.min(a.length,q.length);
 const tri=(...v)=>v.forEach(o=>p.push(...o));for(let i=0;i<n;i++){const j=(i+1)%n,A=a[i],B=a[j],Cc=q[i],D=q[j];const z1=d-b;tri([A.x,A.y,0],[B.x,B.y,0],[B.x,B.y,z1],[A.x,A.y,0],[B.x,B.y,z1],[A.x,A.y,z1],[A.x,A.y,z1],[B.x,B.y,z1],[D.x,D.y,d],[A.x,A.y,z1],[D.x,D.y,d],[Cc.x,Cc.y,d],[0,0,d],[Cc.x,Cc.y,d],[D.x,D.y,d])}
 const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.computeVertexNormals();return g});
const cyl=(r,h,s=16,r2=r)=>once('c'+[r,h,s,r2].map(f3),()=>new T.CylinderGeometry(r2,r,h,s));
const ball=(r,s=14)=>once('s'+f3(r)+s,()=>new T.SphereGeometry(r,s,s*.7|0));
const pill=(r,h,s=20)=>once('l'+f3(r)+f3(h),()=>new T.CapsuleGeometry(r,h,6,s));
const tor=(r,t,s=28,a=2*PI)=>once('t'+[r,t,s,a].map(f3),()=>new T.TorusGeometry(r,t,8,s,a));
const wire=(pts,r)=>new T.TubeGeometry(new T.CatmullRomCurve3(pts.map(p=>V(...p))),Math.max(8,pts.length*6),r,7);
const I=new T.Matrix4();
/* flat polygon turned to face a point; new and gray versions together */
function face(pts,toward,cn,cg,o={}){const a=pts.map(p=>V(...p)),n=a[1].clone().sub(a[0]).cross(a[2].clone().sub(a[0]));if(n.dot(V(...toward).sub(a[0]))<0)a.reverse();const p=[];for(let i=1;i<a.length-1;i++)for(const v of[a[0],a[i],a[i+1]])p.push(v.x,v.y,v.z);
 const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.computeVertexNormals();for(const[l,c]of[['n',cn],['g',cg]])if(c)withTag({look:l,...o},()=>add(g,c,I,'matte',0))}
function slab(x0,x1,z0,z1,y,up,cn,cg,holes=[]){const s=new T.Shape(),f=up?-1:1;s.moveTo(x0,z0*f);s.lineTo(x1,z0*f);s.lineTo(x1,z1*f);s.lineTo(x0,z1*f);for(const h of holes)s.holes.push(new T.Path(h.map(p=>new T.Vector2(p[0],p[1]*f))));
 const g=new T.ShapeGeometry(s);g.rotateX(up?-PI/2:PI/2);g.translate(0,y,0);for(const[l,c]of[['n',cn],['g',cg]])if(c)withTag({look:l},()=>add(g,c,I,'matte',0))}
const oct=(cx,cz,r,c)=>[[-r,-c],[-c,-r],[c,-r],[r,-c],[r,c],[c,r],[-c,r],[-r,c]].map(p=>[p[0]+cx,p[1]+cz]);
const HATCH=oct(2.85,2,1.2,.7);
/* ---------- lettering ---------- */
function label(text,w,h,m,{bg=null,fg='#25282f',size=.6,font='900',face='Rubik,sans-serif',r=.12,glow=0,lines}={}){const t={...tag},go=()=>{const c=document.createElement('canvas'),k=Math.min(512/h,1024/w);c.width=Math.round(w*k);c.height=Math.round(h*k);const x=c.getContext('2d');if(bg){x.fillStyle=bg;x.beginPath();x.roundRect(0,0,c.width,c.height,c.height*r);x.fill()}
  const L=lines||[[text,fg,size]],tot=L.reduce((a,l)=>a+l[2]*1.18,0);let y=c.height*(.5-tot/2);x.textAlign='center';x.textBaseline='middle';for(const[s,f,z]of L){let px=c.height*z;x.font=`${font} ${px}px ${face}`;const mw=x.measureText(s).width;if(mw>c.width*.9){px*=c.width*.9/mw;x.font=`${font} ${px}px ${face}`}x.fillStyle=f;x.fillText(s,c.width/2,y+c.height*z*.62);y+=c.height*z*1.18}
  return c};const tex=new T.CanvasTexture(go());tex.encoding=T.sRGBEncoding;tex.anisotropy=8;
 const mt=glow?new T.MeshBasicMaterial({map:tex,transparent:!bg}):new T.MeshStandardMaterial({map:tex,transparent:true,roughness:.85,polygonOffset:true,polygonOffsetFactor:-2});const o=new T.Mesh(new T.PlaneGeometry(w,h),mt);o.applyMatrix4(m);o.userData.tag=t;o.userData.redo=()=>{tex.image=go();tex.needsUpdate=true};singles.push(o);return o}
/* ---------- walls ---------- */
/* A wall is a frame: x runs along it, y is up, z points into the room */
const wallOf=(r,side)=>{const y=r.y||0,B={f:[r.x0,r.z0,1,0,r.x1-r.x0],a:[r.x1,r.z1,-1,0,r.x1-r.x0],p:[r.x0,r.z1,0,-1,r.z1-r.z0],s:[r.x1,r.z0,0,1,r.z1-r.z0]}[side],u=V(B[2],0,B[3]),up=V(0,1,0),n=u.clone().cross(up);
 return{m:new T.Matrix4().makeBasis(u,up,n).setPosition(B[0],y,B[1]),len:B[4],h:r.h,side,toU:w=>side==='f'?w-r.x0:side==='a'?r.x1-w:side==='p'?r.z1-w:w-r.z0}};
const on=(w,x,y,z=0,rz=0,ry=0,rx=0)=>w.m.clone().multiply(at(x,y,z,ry,rx,rz));
const bolts=(w,x,y,bw,bh,z,rz=0,c=C.steel)=>{for(const i of[-1,1])for(const j of[-1,1])add(cyl(.022,.02,8),c,on(w,x,y,z,rz).multiply(at(i*(bw/2-.07),j*(bh/2-.07),0,0,PI/2)),'gloss',0)};
function exposed(w,x,y,bw,bh,k=0){add(plate(bw,bh,.012),C.dark,on(w,x,y),'matte',0);const cs=[C.brass,C.steel,C.air,C.tape,C.plum];for(let i=0;i<4;i++){const px=(i-1.5)*bw*.2;if((i+k)%4===3)continue;const g=wire([[px,-bh/2,.03],[px,-bh*.2,.04],[px+(i%2?.09:-.05),bh*.1,.05],[px+(i%2?.09:-.05),bh/2,.03]],.022+.011*((i+k)%3));add(g,cs[(i+k)%5],on(w,x,y),'gloss',0)}
 add(block(bw*.42,.22,.09,.02),C.ink,on(w,x+bw*.08,y-bh*.22,.05),'matte',0);add(ball(.018,8),C.cart,on(w,x+bw*.2,y-bh*.22,.1),'glow',0);add(plate(bw*.7,.07,.02,.005),C.tape,on(w,x-.03,y+bh*.2,.055,.12),'matte',0)}
function patch(w,x,y,pw,ph,col,rz){add(plate(pw,ph,.05,.03),col,on(w,x,y,.02,rz),'matte',0);bolts(w,x,y,pw,ph,.075,rz)}
/* bays: p plain, d donor panel below, D donor both, x open bay, b patched, . leave clear */
function dress(w,doors,spec,donor,y0=0,h=w.h,chamfer=1){const n=spec.length,bw=w.len/n,top=h-(chamfer?.45:.08);
 for(let i=0;i<=n;i++){const x=Math.min(w.len-.07,Math.max(.07,i*bw));if(doors.some(d=>x>d[0]-.14&&x<d[1]+.14))continue;add(plate(.13,top-.02,.075,.02),C.frame,on(w,x,y0+top/2),'matte',0)}
 for(let i=0;i<n;i++){const k=spec[i];let a=i*bw+.12,b=(i+1)*bw-.12;for(const d of doors){if(d[0]<b&&d[1]>a){if(d[0]-.2-a>b-d[1]-.2)b=d[0]-.24;else a=d[1]+.24}}const pw=b-a,x=(a+b)/2;if(k==='.'||pw<.25)continue;
  const lo=Math.min(1,top*.42),up=top-lo-.2;add(plate(pw,lo-.08,.035),k==='d'||k==='D'?donor:C.panel,on(w,x,y0+.08+(lo-.08)/2),'matte',0);const uy=y0+lo+.1+up/2;
  if(k==='x')exposed(w,x,uy,pw,up,i);else add(plate(pw,up,.035),k==='D'?donor:C.panel,on(w,x,uy),'matte',0);if(k==='b')patch(w,x+.04,uy-.1,pw*.72,up*.5,donor,.06*(i%2?1:-1))}}
/* one orange frame lines each doorway: orange always means a way through */
function doorway(x,y,z,wide,deep,side){const w=wide/2,h=2.4,s=new T.Shape([[-w-.15,0],[-w-.15,h-.12],[-w+.15,h+.16],[w-.15,h+.16],[w+.15,h-.12],[w+.15,0],[w,0],[w,h-.24],[w-.24,h],[-w+.24,h],[-w,h-.24],[-w,0]].map(p=>new T.Vector2(...p)));
 const g=new T.ExtrudeGeometry(s,{depth:deep-.03,bevelEnabled:true,bevelSize:.015,bevelThickness:.015,bevelSegments:1});g.translate(0,0,-deep/2+.015);add(g,C.door,at(x,y,z,side?PI/2:0),'matte')}
function doorGray(x,y,z,wide,deep,side){withTag({look:'g'},()=>{const m=at(x,y,z,side?PI/2:0),q=(p)=>{const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute([0,1,2,0,2,3].flatMap(i=>p[i]),3));g.computeVertexNormals();add(g,G.wall,m,'two',0)},w=wide/2,d=deep/2;q([[-w,0,-d],[-w,0,d],[-w,2.4,d],[-w,2.4,-d]]);q([[w,0,-d],[w,0,d],[w,2.4,d],[w,2.4,-d]]);q([[-w,2.4,-d],[w,2.4,-d],[w,2.4,d],[-w,2.4,d]])})}
function tiles(r,skip){const nx=Math.round((r.x1-r.x0)/1.3),nz=Math.round((r.z1-r.z0)/1.3),w=(r.x1-r.x0)/nx,d=(r.z1-r.z0)/nz;for(let i=0;i<nx;i++)for(let j=0;j<nz;j++){const x=r.x0+(i+.5)*w,z=r.z0+(j+.5)*d;if(skip&&skip(x,z,w,d))continue;add(plate(w-.03,d-.03,.012,.05),(i*7+j*5)%11===3?C.frame:C.tile,at(x,r.y||0,z,0,-PI/2),'matte',0)}}
/* a box room: floor, walls with door notches, ceiling, chamfered cornice with light strips */
function room(r){const y=r.y||0,omit=r.omit||'',cy=y+r.h,mid=[(r.x0+r.x1)/2,y+r.h/2,(r.z0+r.z1)/2],c=.45;
 slab(r.x0,r.x1,r.z0,r.z1,y,true,C.floor,G.floor,r.floorHole?[r.floorHole]:[]);const lf=r.loft;slab(r.x0,r.x1,r.z0,r.z1,cy,false,lf?null:C.wall,G.wall,r.ceilHole?[r.ceilHole]:[]);if(lf){slab(r.x0,-lf.x,r.z0,r.z1,cy,false,C.wall,null);slab(lf.x,r.x1,r.z0,r.z1,cy,false,C.wall,null);slab(-lf.x,lf.x,r.z0,lf.z,cy,false,C.wall,null)}
 const side=(s,od)=>{const w=wallOf(r,s),span=d=>{const a=w.toU(d[1]),b=w.toU(d[2]);return[Math.min(a,b),Math.max(a,b)]},ds=[...(r.doors||[]),...(od&&!od[3]?[od]:[])].filter(d=>d[0]===s).map(span).sort((a,b)=>a[0]-b[0]),hi=od&&od[3]?span(od):null;
  const pts=[[0,0]];for(const d of ds)pts.push([d[0],0],[d[0],2.4],[d[1],2.4],[d[1],0]);pts.push([w.len,0],[w.len,r.h],[0,r.h]);const ws=new T.Shape(pts.map(p=>new T.Vector2(...p)));if(hi)ws.holes.push(new T.Path([[hi[0],od[3]],[hi[0],od[3]+2.4],[hi[1],od[3]+2.4],[hi[1],od[3]]].map(p=>new T.Vector2(...p))));const g=new T.ShapeGeometry(ws);
  withTag({look:'n'},()=>add(g,C.wall,w.m,'matte',0));withTag({look:'g'},()=>add(g,G.wall,w.m,'matte',0));
  const a=on(w,0,r.h-c),P=(x,yy,z)=>V(x,yy,z).applyMatrix4(w.m).toArray(),ia=r.open?.includes(s+'0')?0:c,ib=r.open?.includes(s+'1')?0:c;if(lf&&s==='a'){const u0=w.toU(lf.x),u1=w.toU(-lf.x);face([P(0,r.h-c,.002),P(u0,r.h-c,.002),P(u0,r.h,c),P(c,r.h,c)],mid,C.wall,null);face([P(u1,r.h-c,.002),P(w.len,r.h-c,.002),P(w.len-c,r.h,c),P(u1,r.h,c)],mid,C.wall,null);for(const u of[u0,u1])face([P(u,r.h-c,0),P(u,r.h,0),P(u,r.h,c)],P((u0+u1)/2,r.h,.2),C.wall,null)}else face([P(0,r.h-c,.002),P(w.len,r.h-c,.002),P(w.len-ib,r.h,c),P(ia,r.h,c)],mid,C.wall,null);
  const spec=r.bays?.[s];if(spec){if(r.h>4){dress(w,ds,spec,r.donor,0,3.1,0);add(plate(w.len,.2,.12,.03),C.frame,on(w,w.len/2,3.2),'matte',0);dress(w,hi?[hi]:[],r.bays2?.[s]||'p'.repeat(spec.length),r.donor,3.3,r.h-3.3)}else dress(w,ds,spec,r.donor)}
  if((r.lamps||'ps').includes(s))withTag({ceil:1},()=>{const n=Math.max(1,Math.round(w.len/2)),bw=w.len/n;for(let i=0;i<n;i++){const L=Math.min(1.25,bw-.35),m=on(w,(i+.5)*bw,r.h-c/2,c/2+.012,0,0,PI/4);if(lf&&s==='a'&&Math.abs((i+.5)*bw-w.len/2)<lf.x+L/2)continue;if((r.dead||[]).includes(s+i)){add(block(L,.13,.03,.01),C.dark,m,'matte',0);continue}add(block(L+.08,.19,.03,.01),C.frame,m,'matte',0);add(block(L,.12,.045,.01),C.lamp,m,'glow',0)}})};
 for(const s of'fasp'){if(omit.includes(s))continue;if(r.obs?.[0]===s){withTag({obs:'n'},()=>side(s,null));withTag({obs:'y'},()=>side(s,r.obs))}else side(s,null)}
 withTag({look:'n'},()=>tiles(r,r.skipTile));withTag({look:'n',ceil:1},()=>{const L=r.x1-r.x0-1.1,D=r.z1-r.z0-1.1,nx=Math.max(1,Math.round(L/2)),nz=Math.max(1,Math.round(D/2));for(let i=0;i<nx;i++)for(let j=0;j<nz;j++){const x=r.x0+.55+(i+.5)*L/nx,z=r.z0+.55+(j+.5)*D/nz;if(r.ceilHole&&Math.abs(x-2.85)<2.1&&Math.abs(z-2)<2.1)continue;if(lf&&Math.abs(x)-L/nx/2<lf.x&&z>lf.z){if(Math.abs(x)>lf.x-.1)add(plate(r.x1-lf.x-.55,D/nz-.16,.04,.1),C.panel,at(Math.sign(x)*(lf.x+r.x1-.45)/2,cy,z,0,PI/2),'matte',0);continue}add(plate(L/nx-.16,D/nz-.16,.04,.1),(i*3+j)%7===2?r.donor:C.panel,at(x,cy,z,0,PI/2),'matte',0)}})}
/* ---------- octagonal halls, section from the game's Bore polygon ---------- */
const OCT=[[-.9,0],[.9,0],[1.35,.45],[1.35,2.55],[.9,3],[-.9,3],[-1.35,2.55],[-1.35,.45]];
/* One open arch, not an octagon with a hole: nothing crosses the floor, so there is no lip at foot level */
const ribG=(()=>{const out=[[.93,0],[1.377,.429],[1.377,2.571],[.918,3.03]],inn=[[.846,2.918],[1.269,2.492],[1.269,.508],[.76,0]],m=a=>a.map(p=>[-p[0],p[1]]),pts=[...out,...m(out).reverse(),...m(inn).reverse(),...inn];
 const g=new T.ExtrudeGeometry(new T.Shape(pts.map(p=>new T.Vector2(...p))),{depth:.13,bevelEnabled:true,bevelSize:.014,bevelThickness:.014,bevelSegments:2});g.translate(0,0,-.065);return g})();
function hall(y,z0,z1,doors,ribs,o){const c=[0,y+1.5,0];
 for(const s of[-1,1]){const zEnd=s>0&&o.openFrom!=null?o.openFrom:z1,ds=doors.filter(d=>d[0]===s).sort((a,b)=>a[1]-b[1]);let z=z0;const X=s*1.35,x=s*.9,mid=[0,y+1.5,(z0+zEnd)/2],q=(a,b,p1,p2,cn,cg)=>face([[p1[0],y+p1[1],a],[p1[0],y+p1[1],b],[p2[0],y+p2[1],b],[p2[0],y+p2[1],a]],mid,cn||C.wall,cg||G.wall);
  q(z0,zEnd,[X,2.55],[x,3]);for(const d of[...ds,[s,zEnd,zEnd]]){if(d[1]>z){q(z,d[1],[x,0],[X,.45]);q(z,d[1],[X,.45],[X,2.55])}if(d[2]>d[1]){q(d[1],d[2],[X,2.4],[X,2.55]);face([[x,y,d[1]],[x,y,d[2]],[s*1.66,y,d[2]],[s*1.66,y,d[1]]],[s*1.2,y+2,d[1]+.5],C.floor,G.floor);
    for(const[e,k]of[[d[1],1],[d[2],-1]])face([[x,y,e],[X,y+.45,e],[X,y,e]],[X,y,e+k],C.frame,G.wall);doorway(s*1.5,y,(d[1]+d[2])/2,d[2]-d[1],.42,1);doorGray(s*1.5,y,(d[1]+d[2])/2,d[2]-d[1],.3,1)}z=d[2]}}
 const half=o.openFrom!=null;slab(-.9,.9,z0,half?o.openFrom:z1,y,true,C.floor,G.floor);slab(-.9,.9,z0,half?o.openFrom:z1,y+3,false,C.wall,G.wall);if(half){slab(-.9,0,o.openFrom,z1,y,true,C.floor,G.floor);slab(-.9,0,o.openFrom,z1,y+3,false,C.wall,G.wall)}
 for(const r of ribs)if(!(half&&r>o.openFrom+.1))add(ribG,C.frame,at(0,y,r));else for(const[a,b,w,ang]of[[-1.33,1.5,2.1,PI/2]])add(block(w,.13,.1,.02),C.frame,at(a,y+b,r,0,0,ang));
 for(let i=0;i<ribs.length-1;i++){const a=ribs[i]+.12,b=ribs[i+1]-.12,L=b-a,zc=(a+b)/2;for(const s of[-1,1]){if(s>0&&half&&zc>o.openFrom)continue;const wm=new T.Matrix4().makeBasis(V(0,0,s),V(0,1,0),V(-s,0,0)).setPosition(s*1.348,y,zc),w={m:wm},door=doors.some(d=>d[0]===s&&d[1]<b&&d[2]>a),k=(o.kinds?.[s>0?'s':'p']||'')[i]||'p';
   if(door)continue;if(k==='x')exposed(w,0,1.6,L-.08,1.5,i);else{add(plate(L-.08,.9,.03),C.panel,on(w,0,1.95),'matte',0);add(plate(L-.08,.78,.03),k==='d'?o.donor:C.panel,on(w,0,.98),'matte',0)}if(k==='b')patch(w,.03,1.72,Math.min(.8,L*.6),.56,o.donor,.07);
   withTag({ceil:1},()=>{const m=at(s*1.115,y+2.765,zc,0,0,s*-PI/4);add(block(.19,.03,L-.1,.01),C.frame,m,'matte',0);add(block(.12,.045,L-.18,.01),C.lamp,m,'glow',0)})}}
 for(let z=z0+.62;z<z1-.3;z+=1.24)add(plate(1.72,1.2,.012,.05),Math.round(z*3)%5===1?C.frame:C.tile,at(half&&z>o.openFrom?-.02:0,y,Math.min(z,z1-.62),0,-PI/2),'matte',0)}
/* ---------- props ---------- */
const bx=(w,h,d,c,x,y,z,ry=0,r=.045,mat='matte')=>add(block(w,h,d,r),c,at(x,y,z,ry),mat);
const cy=(r,h,c,x,y,z,rx=0,rz=0,s=18,mat='gloss',r2=r)=>add(cyl(r,h,s,r2),c,at(x,y,z,0,rx,rz),mat);
const grayBox=(x,y,z,w,h,d,c)=>withTag({look:'g'},()=>add(once('gb'+[w,h,d],()=>new T.BoxGeometry(w,h,d)),c,at(x,y,z)));
function airTank(x,y,z,rx=0,rz=0){const m=at(x,y,z,0,rx,rz);withTag({look:'*'},()=>{add(pill(.14,.32),C.air,m,'gloss');add(cyl(.146,.12,20),'#f2efe8',m.clone().multiply(at(0,.05,0)),'gloss');add(cyl(.05,.1,12),C.dark,m.clone().multiply(at(0,.34,0)),'gloss')})}
const cartridge=(x,y,z,ry=0)=>withTag({look:'*'},()=>{const m=at(x,y,z,ry);add(block(.26,.42,.26,.04),C.cart,m,'gloss');for(const s of[-.14,.14])add(block(.28,.07,.28,.02),C.ink,m.clone().multiply(at(0,s,0)))});
function shelf(x,z,w,d,ry){const m=at(x,0,z,ry),a=(g,c,p,mt)=>add(g,c,m.clone().multiply(p),mt);for(const i of[-1,1])for(const j of[-1,1])a(block(.07,.9,.07,.015),C.frame,at(i*(w/2-.05),.45,j*(d/2-.05)));for(const y of[.12,.5,.87])a(block(w,.05,d,.015),y>.8?C.panel:C.steel,at(0,y,0));a(block(w,.09,.03,.01),C.grip,at(0,.8,d/2+.01))}
function crate(x,y,z,w,h,d,c,ry=0,tape){const m=at(x,y,z,ry);add(block(w,h,d,.06),c,m);for(const s of[-1,1]){add(block(.1,h+.03,d+.03,.02),C.dark,m.clone().multiply(at(s*w*.32,0,0)))}add(plate(w*.34,h*.3,.02,.02),C.bone,m.clone().multiply(at(0,h*.08,d/2)));if(tape)add(block(w+.02,.08,d+.02,.01),C.tape,m.clone().multiply(at(0,h*.3,0)))}
/* An empty mount: four bolts and white corners. Upgrades land on these. */
function mount(m,w,h,name){withTag({stage:'d'},()=>{add(plate(w,h,.03,.04),C.dark,m,'matte',0);for(const i of[-1,1])for(const j of[-1,1]){add(plate(.16,.035,.012,.004),'#f2efe8',m.clone().multiply(at(i*(w/2-.11),j*(h/2-.05),.03)),'matte',0);add(plate(.035,.16,.012,.004),'#f2efe8',m.clone().multiply(at(i*(w/2-.05),j*(h/2-.11),.03)),'matte',0);add(cyl(.03,.04,8),C.steel,m.clone().multiply(at(i*(w/2-.17),j*(h/2-.17),.04,0,PI/2)),'gloss',0)}label(name,Math.min(w*.7,1),.15,m.clone().multiply(at(0,0,.034)),{fg:'#f2efe8',size:.75,font:'500'})})}
const door=(x,y,z,t,ry,rx=0,w=1.3,bg='#f2efe8')=>label(t,w,.24,at(x,y,z,ry,rx),{bg,size:.62});

/* ================= main deck ================= */
const bridge={x0:-4.85,x1:4.85,z0:-13.85,z1:-7.15,h:3,donor:C.teal,doors:[['a',-1,1]],bays:{f:'d.....d',p:'dDpbd',s:'dpxDd',a:'dp....bd'},lamps:'psa',dead:['s1'],loft:{x:3.2,z:-11.45}};
const artP={x0:-6.85,x1:-1.65,z0:-6.85,z1:-2.15,h:3,donor:C.olive,doors:[['s',-5.5,-3.5]],bays:{f:'dbpd',a:'dpxd',p:'d..d',s:'d..d'},lamps:'fa'};
const artS={x0:1.65,x1:6.85,z0:-6.85,z1:-2.15,h:3,donor:C.navy,doors:[['p',-5.5,-3.5]],bays:{f:'dpbd',a:'dxpd',p:'d..d',s:'d..d'},lamps:'fa',dead:['a0']};
const util={x0:-6.85,x1:-1.65,z0:-1.85,z1:3.85,h:3,donor:C.bone,doors:[['s',.5,2.5]],bays:{f:'DDbD',a:'dxpd',p:'pppp',s:'d..d'},lamps:'ps'};
const cargo={x0:1.65,x1:6.85,z0:-1.85,z1:3.85,h:3,donor:C.navy,doors:[['p',-1.5,.3]],bays:{f:'dDDd',a:'Dbxd',p:'....',s:'dDpD'},lamps:'s',ceilHole:HATCH};
const engine={x0:-6.85,x1:6.85,z0:4.15,z1:11.85,h:6.5,donor:C.tug,doors:[['f',-1,1]],bays:{f:'dDx..pDd',a:'dDbpxDpd',p:'DpxpD',s:'DpbxD'},bays2:{f:'pDppppxp',a:'pxDppbDp',p:'pDpbp',s:'xpDpp'},lamps:'psa',dead:['p2'],obs:['f',-.85,.85,3.5]};
[bridge,artP,artS,util,cargo,engine].forEach(room);
hall(0,-6.85,3.85,[[-1,-5.5,-3.5],[1,-5.5,-3.5],[1,-1.5,.3],[-1,.5,2.5]],[-6.72,-5.74,-3.26,-1.74,.4,2.74,3.72],{donor:C.teal,kinds:{p:'ppdbpp',s:'ppxppp'}});
for(const z of[-7,4]){doorway(0,0,z,2,.42,0);doorGray(0,0,z,2,.3,0)}
withTag({look:'*'},()=>{door(0,2.72,-6.62,'Bridge',0,0,1);door(0,2.72,3.61,'Engine room',PI,0,1.3);for(const[x,z,t]of[[-1,-4.5,'Artillery port'],[1,-4.5,'Artillery starboard'],[-1,1.5,'Utility'],[1,-.6,'Cargo and ladder']])door(x*1.1,2.755,z,t,x<0?PI/2:-PI/2,PI/4,1.5);door(0,2.74,-7.3,'Aft to engine room',PI,0,1.5)});

/* bridge */
withTag({look:'n'},()=>{
 const wx=[-2.45,-1.22,0,1.22,2.45];bx(6.3,1.34,.06,C.frame,0,1.9,-13.82);for(const x of wx){const s=rr(1.1,1.02,.02);const h=.24,o=[[-.55,-.51+h],[-.55+h,-.51],[.55-h,-.51],[.55,-.51+h],[.55,.51-h],[.55-h,.51],[-.55+h,.51],[-.55,.51-h]].map(p=>new T.Vector2(...p));const g=new T.ShapeGeometry(new T.Shape(o));const uv=g.attributes.uv,p=g.attributes.position;for(let i=0;i<p.count;i++)uv.setXY(i,(p.getX(i)+x+3.05)/6.1,(p.getY(i)+.55)/1.1);const e=new T.Mesh(g,self.SHIP_SKY=self.SHIP_SKY||sky());e.position.set(x,1.9,-13.775);e.userData.tag={...tag};singles.push(e)}
 bx(2.7,.12,.95,C.panel,0,.98,-12.62);bx(2.4,.9,.62,C.teal,0,.47,-12.66);bx(.5,.5,.06,C.bone,-.7,.5,-12.33);add(plate(.62,.5,.03),C.dark,at(.55,.5,-12.35));for(let i=0;i<9;i++)cy(.028,.05,[C.bone,C.brass,C.plum,C.steel][i%4],-1.0+i*.13,1.05,-12.32,0,0,10);add(block(2.12,.86,.1,.05),C.frame,at(0,1.3,-12.78,0,-.42));
 const seat=(x,z,c,ry,taped)=>{const m=at(x,0,z,ry),a=(g,cc,p,t)=>add(g,cc,m.clone().multiply(p),t);a(cyl(.28,.07,20),C.dark,at(0,.04,0));a(cyl(.06,.42,12),C.steel,at(0,.25,0),'gloss');a(block(.62,.17,.6,.07),c,at(0,.5,0));a(block(.6,.82,.16,.07),c,at(0,.95,.27,0,.12));a(block(.36,.22,.13,.06),c,at(0,1.44,.33,0,.12));for(const s of[-1,1])a(block(.09,.08,.44,.03),C.dark,at(s*.35,.72,.03));if(taped){a(block(.64,.07,.19,.01),C.tape,at(0,1.05,.28,0,.12,.25));a(block(.64,.07,.19,.01),C.tape,at(0,.95,.27,0,.12,-.3))}};
 seat(-1.15,-11.45,C.brass,.12,1);seat(1.2,-11.5,C.plum,-.15);
 shelf(-4.52,-8.2,1.2,.62,PI/2);
 add(wire([[-4.8,2.45,-13],[-4.7,2.2,-11.5],[-4.72,2.4,-10],[-4.72,2.1,-8.9]],.03),C.dark,I);
 mount(at(4.79,1.55,-10.4,-PI/2),1.5,1.1,'Contract terminal');mount(at(3.1,1.6,-7.2,PI),1.2,.9,'Call box switchboard');});
withTag({look:'n',stage:'l'},()=>{bx(.3,1.25,1.7,C.frame,4.66,1.55,-10.4);label('',1.5,1.05,at(4.5,1.55,-10.4,-PI/2),{bg:'#0c2a2c',glow:1,r:.05,lines:[['CONTRACTS','#8fe3d4',.15],['Recycler to depot','#f2efe8',.11],['Pick up crates','#f2efe8',.11],['Distress beacon','#f2b81a',.11]]});bx(1.2,.9,.22,C.bone,3.1,1.6,-7.3);for(let i=0;i<8;i++)cy(.045,.06,i===2?C.cart:C.dark,2.68+(i%4)*.28,1.78-(i>>2)*.3,-7.43,PI/2,0,12)});
grayBox(0,.5,-12.6,2.6,1,.8,G.desk);grayBox(-4.525,.45,-8.2,.65,.9,1.2,G.crate);grayBox(0,1.9,-13.84,6,1.1,.02,G.window);withTag({look:'g'},()=>add(new T.BoxGeometry(2.4,1.3,.06),'#0a1a1c',at(0,1.75,-12.9,0,-.35)));
const screen=on=>on;let statusTex;withTag({look:'*'},()=>{const c=document.createElement('canvas');c.width=768;c.height=416;statusTex=new T.CanvasTexture(c);statusTex.encoding=T.sRGBEncoding;const o=new T.Mesh(new T.PlaneGeometry(2.3,1.24),new T.MeshBasicMaterial({map:statusTex}));o.position.set(0,1.32,-12.725);o.rotation.x=-.42;o.scale.set(.85,.6,1);o.userData.tag={...tag,look:'n'};singles.push(o);const p=o.clone();p.scale.set(1,1,1);p.rotation.x=-.35;p.position.set(0,1.75,-12.865);p.userData={tag:{...tag,look:'g'}};singles.push(p)});
function status(alarm,grav){const c=statusTex.image,x=c.getContext('2d');x.fillStyle=alarm?'#2a0c0a':'#0a1f20';x.fillRect(0,0,768,416);x.textAlign='center';x.font='700 50px Rubik,sans-serif';x.fillStyle=alarm?'#ff9a86':'#8fe3b0';(alarm?grav?['Ship status','Gravity stabilizer failed','Engine room','Cabin air 100%']:['Ship status','Oxygen recycler failed','Engine room','Cabin air 64%']:['Ship status','All systems normal','','Cabin air 100%']).forEach((t,i)=>x.fillText(t,384,92+i*82));statusTex.needsUpdate=true}
airTank(-4.5,1.25,-8.2);

/* artillery rooms: a ring for the gun that isn't there yet */
for(const s of[-1,1])withTag({look:'n'},()=>{const X=s*6.85,z=-4.5,ry=s<0?PI/2:-PI/2,d=s<0?C.olive:C.navy;const ring=(r,t,c)=>add(tor(r,t,8),c,at(X-s*.05,1.5,z,ry,0,PI/8));ring(1.12,.13,C.frame);ring(.92,.06,C.steel);
 withTag({stage:'d'},()=>{add(cyl(.98,.06,8),d,at(X-s*.05,1.5,z,ry).multiply(at(0,0,0,0,PI/2)).multiply(at(0,0,0,PI/8)));for(let i=0;i<8;i++)cy(.04,.05,C.steel,X-s*.1,1.5+.8*Math.sin(i*PI/4),z+.8*Math.cos(i*PI/4),0,PI/2,8);label('No gun yet',1.1,.26,at(X-s*.09,1.5,z,ry,0,.05),{bg:'#f2efe8',size:.6})});
 withTag({stage:'l'},()=>{add(cyl(.42,1.5,20),C.steel,at(X-s*.75,1.5,z,0,0,PI/2),'gloss');add(cyl(.5,.35,20),C.dark,at(X-s*1.45,1.5,z,0,0,PI/2));bx(1.3,.9,.9,d,X-s*.95,.5,z);add(tor(.24,.035,20),C.grip,at(X-s*1.68,1.5,z,ry))});
 for(let i=0;i<4;i++){const zz=-2.6,xx=s*(5.9-i*.42);cy(.13,.62,i<3?C.brass:C.steel,xx,.39,zz);add(ball(.13),i<3?C.brass:C.steel,at(xx,.7,zz),'gloss')}bx(1.85,.12,.5,C.frame,s*5.27,.1,-2.6);bx(1.85,.08,.06,C.frame,s*5.27,.55,-2.38);
 mount(at(s*3.4,1.6,-6.79,0),.9,.7,'Call box')});
/* utility: a galley full of spares */
withTag({look:'n'},()=>{shelf(-6.48,1,4,.68,PI/2);add(plate(3.9,1.1,.04),C.bone,at(-6.8,1.95,1,PI/2));for(let i=0;i<4;i++)bx(.3,.02,.05,C.steel,-6.72,1.55,-.45+i*.97,PI/2);label('Spares',1.5,.36,at(-6.74,2.15,1,PI/2),{fg:'#25282f',size:.8});crate(-3.5,.5,3.1,1,1,1,C.bone,.12,1);crate(-2.5,.4,3.2,.8,.8,.8,C.teal,-.18);
 bx(1.9,.08,.6,C.panel,-4.2,.95,-1.5);bx(1.8,.85,.5,C.bone,-4.2,.47,-1.52);for(const i of[-1,1])bx(.8,.36,.03,C.panel,-4.2+i*.43,.66,-1.26);cy(.09,.22,C.teal,-4.8,1.1,-1.5);cy(.03,.4,C.steel,-3.7,1.18,-1.6,0,0,10);bx(.4,.24,.2,C.brass,-4.2,1.1,-1.5,.3)});
grayBox(-6.5,.45,1,.7,.9,4,G.crate);grayBox(-3.5,.5,3.1,1,1,1,G.crate);grayBox(-2.5,.4,3.2,.8,.8,.8,G.crate);airTank(-6.5,1.24,-.4);airTank(-6.5,1.24,.2);cartridge(-6.5,1.13,1.6,PI/2);
withTag({look:'*'},()=>{bx(.12,.16,.5,'#d9bf33',-6.5,1.0,2.5);cy(.045,.2,C.dark,-6.5,1.02,2.18,PI/2)});
/* cargo: a container with the end cut off */
withTag({look:'n'},()=>{crate(6,.6,-1.1,1.6,1.2,1.4,C.teal,0,1);crate(6,1.6,-1.1,1.2,.8,1,C.bone,.14);crate(6.2,.5,3.2,1.2,1,1.2,C.olive,-.08);for(let i=0;i<5;i++)bx(.04,.03,2.6,C.steel,4.2+i*.45,.02,1.1,0,.01);mount(at(4.95,2.97,.6,0,PI/2),1,1,'Cargo winch');
 for(let i=0;i<9;i++)cy(.028,.6,C.steel,1.79,.35+i*.5,2,PI/2,0,10);bx(.1,4.6,.86,C.frame,1.68,2.35,2);});
withTag({look:'n',stage:'l'},()=>{bx(.6,.3,.5,C.dark,4.95,2.78,.6);cy(.14,.46,C.brass,4.95,2.58,.6,0,PI/2);cy(.012,1.1,C.steel,4.95,2,.6,0,0,6);add(tor(.09,.025,16,4.7),C.grip,at(4.95,1.37,.6))});
grayBox(6,.6,-1.1,1.6,1.2,1.4,G.crate);grayBox(6,1.6,-1.1,1.2,.8,1,G.crate);grayBox(6.2,.5,3.2,1.2,1,1.2,G.crate);
/* hatch: orange, because it is a way through */
{const mid=[2.85,3.25,2];for(let i=0;i<8;i++){const a=HATCH[i],b=HATCH[(i+1)%8];face([[a[0],3,a[1]],[b[0],3,b[1]],[b[0],3.5,b[1]],[a[0],3.5,a[1]]],mid,C.door,G.floor)}
 const ring=(o,i,d)=>{const f=q=>q.map(p=>new T.Vector2(p[0]-2.85,p[1]-2)),s=new T.Shape(f(o));s.holes.push(new T.Path(f(i)));const g=new T.ExtrudeGeometry(s,{depth:d,bevelEnabled:true,bevelSize:.012,bevelThickness:.012,bevelSegments:1});g.rotateX(-PI/2);return g},g=ring(oct(2.85,2,1.4,.783),HATCH,.14),lid=new T.ExtrudeGeometry(new T.Shape(oct(0,0,1.2,.7).map(p=>new T.Vector2(p[0],p[1]))),{depth:.1,bevelEnabled:true,bevelSize:.02,bevelThickness:.02,bevelSegments:1});
 for(const[l,c]of[['n',C.door],['g',G.hatch]])withTag({look:l,deck:'u'},()=>{add(g,c,at(2.85,3.5,2));add(lid,c,at(4.37,4.85,2,PI/2))});withTag({deck:'u'},()=>{label('Mind your head',1.3,.24,at(4.35,4.9,2,-PI/2),{bg:'#f2efe8',size:.6});add(tor(.16,.03,20),C.steel,at(4.33,4.45,2,PI/2),'gloss')})}
/* engine room: built round an engine from something bigger */
withTag({look:'n'},()=>{add(wire([[-4.7,2.6,11.75],[-5.6,2.9,11.3],[-6.35,3.1,10.2],[-6.45,3.2,8.75]],.075),C.brass,I,'gloss');
 shelf(3,4.48,1,.62,0);
 const r=at(-6.4,0,8,PI/2),a=(g,c,p,t)=>add(g,c,r.clone().multiply(p),t);a(block(1.6,2,.86,.12),C.teal,at(0,1.02,0));a(block(1.66,.2,.92,.05),C.dark,at(0,.12,0));a(block(.62,.95,.12,.04),C.dark,at(0,1.15,.42));for(const s of[-1,1]){a(cyl(.1,1.5,16),C.steel,at(s*.55,2.7,-.2),'gloss');a(tor(.1,.03,16),C.brass,at(s*.55,2.15,-.2,0,PI/2),'gloss');a(plate(.34,.7,.02,.03),C.panel,at(s*.56,1.15,.43))}a(ball(.08),C.cart,at(.6,1.8,.44),'glow');label('Oxygen recycler',1.3,.24,r.clone().multiply(at(0,2.2,.3)),{bg:'#f2efe8',size:.6});
 mount(at(-6.79,1.5,5.75,PI/2),1.5,1.3,'Emergency battery');mount(at(6.79,1.6,6.2,-PI/2),1.1,1,'Fuel pump')});
withTag({look:'n',stage:'l'},()=>{bx(.5,1.3,1.5,C.dark,-6.58,1.5,5.75);for(let i=0;i<3;i++){bx(.12,1.05,.4,C.brass,-6.3,1.5,5.29+i*.46);bx(.05,.1,.2,'#f2efe8',-6.22,1.75,5.29+i*.46)}bx(.4,.9,.9,C.olive,6.6,1.6,6.2);cy(.2,.5,C.steel,6.35,1.6,6.2,0,PI/2)});
grayBox(3,1.75,9,4,3.5,4,G.engine);grayBox(3,.45,4.475,1,.9,.65,G.crate);withTag({look:'g'},()=>{const r=at(-6.4,0,8,PI/2);add(new T.BoxGeometry(1.6,2,.9),G.rec,r.clone().multiply(at(0,1,0)));for(const s of[-1,1])add(cyl(.09,1.2,10),C.steel,r.clone().multiply(at(s*.55,2.6,-.2)))});
airTank(3,1.24,4.5);cartridge(-5.75,1.15,8,PI/2);
withTag({look:'*'},()=>{for(const[x,z,ry]of[[-4.85,-11,PI/2],[-2.5,4.15,0]]){const m=at(x,1.3,z,ry);add(block(.45,.55,.12,.03),C.dark,m.clone().multiply(at(0,0,.06)));add(block(.2,.12,.06,.01),C.cart,m.clone().multiply(at(0,-.1,.13)),'glow');label('Gravity',.38,.12,m.clone().multiply(at(0,.13,.126)),{fg:'#f2efe8',size:.8})}});

/* ================= crew deck ================= */
withTag({deck:'u'},()=>{const y=3.5,h=3;
 room({x0:-6.85,x1:-1.65,z0:-6.85,z1:-2.15,y,h,donor:C.plum,doors:[['s',-5.2,-3.8]],bays:{f:'dppd',a:'dpxd',p:'dppd',s:'d..d'},lamps:'fa'});
 room({x0:-6.85,x1:-1.65,z0:-1.85,z1:3.35,y,h,donor:C.brass,doors:[['s',-1,.4]],bays:{f:'dppd',a:'dbpd',p:'dppd',s:'d..d'},lamps:'fa',dead:['f1']});
 room({x0:1.65,x1:6.85,z0:-6.85,z1:-2.15,y,h,donor:C.teal,doors:[['p',-5.2,-3.8]],bays:{f:'dpbd',a:'dppd',p:'d..d',s:'dppd'},lamps:'fa'});
 room({x0:0,x1:6.85,z0:-1.85,z1:3.35,y,h,donor:C.bone,omit:'pf',bays:{a:'dDppd',s:'dxDd'},lamps:'s',obs:['a',0,.85],floorHole:HATCH,skipTile:(x,z)=>Math.hypot(x-2.85,z-2)<1.9,open:['a1']});
 {const r={x0:1.65,x1:6.85,z0:-1.85,z1:3.35,y,h},w=wallOf(r,'f'),g=new T.PlaneGeometry(5.2,3);for(const[l,c]of[['n',C.wall],['g',G.wall]])withTag({look:l},()=>add(g,c,on(w,2.6,1.5),'matte',0));dress(w,[],'dpbd',C.bone)
  for(const[ob,p2]of[['n',[[0,0],[1.36,0],[1.36,3],[0,3]]],['y',[[.85,0],[1.36,0],[1.36,3],[0,3],[0,2.4],[.85,2.4]]]]){const g2=new T.ShapeGeometry(new T.Shape(p2.map(p=>new T.Vector2(...p))));for(const[l,c]of[['n',C.wall],['g',G.wall]])withTag({look:l,obs:ob},()=>add(g2,c,at(0,y,3.35,PI),'matte',0))}}
 hall(y,-6.85,3.35,[[-1,-5.2,-3.8],[1,-5.2,-3.8],[-1,-1,.4]],[-6.72,-5.44,-3.56,-1.86,-1.2,.62,2,3.22],{openFrom:-1.85,donor:C.plum,kinds:{p:'pbxppdp',s:'pppppp'}});
 {const w=new T.ShapeGeometry(new T.Shape(OCT.map(p=>new T.Vector2(...p))));withTag({look:'g'},()=>add(w,G.wall,at(0,y,-6.84),'matte',0));const w2=new T.ShapeGeometry(new T.Shape([[-.9,0],[-.75,0],[-.75,2.4],[.75,2.4],[.75,0],...OCT.slice(1)].map(p=>new T.Vector2(...p))));withTag({look:'n'},()=>add(w2,C.panel,at(0,y,-6.84),'matte',0));mount(at(6.79,y+1.55,.7,-PI/2),1.1,.9,'Camera screens')}
 bridgeLadder(y);
 withTag({look:'*'},()=>{for(const[x,z,n]of[[-1,-4.5,1],[-1,-.3,2],[1,-4.5,3]])door(x*1.1,y+2.755,z,'Crew '+n,x<0?PI/2:-PI/2,PI/4,.9)});
 /* bunks: a frame and a locker each, and nothing else until the crew brings it */
 for(const[x,z,ry,c,i]of[[-5.7,-6.2,0,C.plum,0],[-5.7,-1.2,0,C.brass,1],[5.7,-6.2,0,C.teal,2]]){const m=at(x,y,z,ry),a=(g,cc,p,t)=>add(g,cc,m.clone().multiply(p),t);
  withTag({look:'n'},()=>{for(const s of[-1,1])for(const t of[-1,1])a(block(.07,.42,.07,.015),C.frame,at(s*.98,.21,t*.42));a(block(2.05,.09,.95,.03),C.frame,at(0,.43,0));for(let k=0;k<6;k++)a(block(.07,.03,.86,.01),C.steel,at(-.8+k*.32,.49,0));
   const s=x<0?1:-1;bx(.7,1.5,.5,C.panel,x+s*2.55,y+.78,z-.32);bx(.62,.6,.04,C.frame,x+s*2.55,y+1.15,z-.06);bx(.62,.6,.04,c,x+s*2.55,y+.45,z-.06);
   withTag({stage:'d'},()=>{a(block(.95,.13,.8,.05),C.bone,at(-.3,.55,0,.08));mount(at(x,y+1.6,z-.6),1.2,.8,'Your stuff here')});
   withTag({stage:'l'},()=>{a(block(1.95,.18,.88,.07),'#f2efe8',at(0,.57,0));a(block(1.35,.12,.92,.05),c,at(.28,.66,0));a(block(.42,.14,.6,.06),C.bone,at(-.74,.7,0));add(plate(2.4,1.7,.03,.2),[C.teal,C.navy,C.plum][i],at(x+s*.6,y+.012,z+2,0,-PI/2));add(plate(1.15,.8,.04,.02),[C.brass,C.teal,C.olive][i],at(x,y+1.6,z-.6));add(cyl(.22,.05,20),'#f2efe8',at(x-.2,y+1.65,z-.55,0,PI/2));
    cy(.15,.24,C.bone,x+s*2.55,y+1.65,z-.3);for(let k=0;k<6;k++)add(pill(.035,.2,8),'#4f8a55',at(x+s*2.55+.09*Math.cos(k),y+1.9,z-.3+.09*Math.sin(k),k,.5));for(let k=0;k<7;k++)add(ball(.035,8),'#ffd98a',at(x-1+k*.33,y+2.3-.12*Math.sin(k*PI/6),z-.57),'glow',0)})})}
 withTag({look:'n'},()=>{crate(5.9,y+.35,2.6,1,.7,.8,C.bone,.1);bx(1.1,.07,.7,C.panel,5.85,y+.75,2.6,.1);for(const[x,z]of[[4.9,2.9],[5.9,1.75]]){cy(.2,.42,C.teal,x,y+.21,z,0,0,16,'matte');cy(.21,.05,C.dark,x,y+.44,z)}withTag({obs:'n'},()=>label('Crew deck',1.6,.3,at(1.3,y+2.2,3.26,PI),{bg:'#f2efe8',size:.62}));observation(y)});
});
/* Second way between decks: an opening at the fore end of the crew hall onto a small platform
   high on the bridge's aft wall, with a ladder off its port end, clear of the bridge door below.
   The bridge is one deck tall, so its ceiling rises here into the empty hull fairing (x +-4.6, sloping
   from y 7.85 at z -7.3 to y 3.85 at z -12.8). Nothing changes outside. */
function bridgeLadder(y){withTag({look:'n',deck:'u'},()=>{const X=3.2,za=-7.15,zb=-8.6,zc=-11.45,top=6.5,mid=[0,4.6,-8.6];
 const w=new T.Shape([[-X,3],[X,3],[X,top],[-X,top]].map(p=>new T.Vector2(...p)));w.holes.push(new T.Path([[-.75,3.5],[-.75,5.9],[.75,5.9],[.75,3.5]].map(p=>new T.Vector2(...p))));add(new T.ShapeGeometry(w),C.wall,at(0,0,za,PI),'matte',0);
 for(const s of[-1,1]){face([[s*X,3,za],[s*X,top,za],[s*X,top,zb],[s*X,3,zc]],mid,C.wall,null);add(plate(1.02,2.3,.035),s<0?C.teal:C.panel,at(s*1.5,4.95,za,PI),'matte',0);add(plate(1.02,2.3,.035),C.panel,at(s*2.6,4.95,za,PI),'matte',0);const m=at(s*X,0,0,s<0?PI/2:-PI/2);add(plate(1.25,2.9,.035),C.panel,at(s*X,4.85,-7.95,s<0?PI/2:-PI/2),'matte',0);bx(.09,3.45,.1,C.frame,s*(X-.04),4.78,-8.68,0,.02)}
 face([[-X,top,za],[X,top,za],[X,top,zb],[-X,top,zb]],mid,C.wall,null);face([[-X,top,zb],[X,top,zb],[X,3,zc],[-X,3,zc]],mid,C.wall,null);
 for(const x of[-2.35,-.79,.79,2.35])add(plate(1.44,3.9,.035,.1),C.panel,new T.Matrix4().makeBasis(V(1,0,0),V(0,3.5,2.85).normalize(),V(0,-2.85,3.5).normalize()).setPosition(x,4.75,(zb+zc)/2),'matte',0);
 withTag({ceil:1},()=>{for(const x of[-1.7,1.7]){bx(1.3,.03,.19,C.frame,x,top-.02,-7.9,0,.01);add(block(1.22,.045,.12,.01),C.lamp,at(x,top-.03,-7.9),'glow',0)}});
 bx(2*X+.1,.16,.1,C.frame,0,3.02,zc+.02,0,.03);
 doorway(0,y,-7,1.5,.44,0);slab(-.75,.75,za,-6.84,y+.001,true,C.floor,null);door(0,y+2.74,-6.55,'Down to bridge',0,0,1.4);door(0,y+2.72,-7.23,'Crew deck',PI,0,1.1)});
 withTag({look:'n',deck:'m'},()=>{const x0=-1.5,x1=1.3,w=x1-x0,cx=(x0+x1)/2,z=-7.7;bx(w,.18,1.1,C.floor,cx,y-.095,z,0,.03);for(let i=0;i<2;i++)add(plate(w/2-.05,1.04,.012,.05),C.tile,at(x0+w/4+i*w/2,y,z,0,-PI/2),'matte',0);
  bx(w,.24,.09,C.frame,cx,y-.1,-8.27,0,.02);bx(.09,.24,1.14,C.frame,x1+.02,y-.1,z,0,.02);bx(.1,.24,1.14,C.door,x0-.02,y-.1,z,0,.02);
  for(const x of[-1.38,-.05,1.24])bx(.06,1,.06,C.frame,x,y+.5,-8.2,0,.015);bx(.06,1,.06,C.frame,1.25,y+.5,-7.22,0,.015);bx(w-.12,.05,.04,C.steel,cx,y+.5,-8.2,0,.015);bx(.04,.05,.98,C.steel,1.25,y+.5,-7.7,0,.015);
  for(const x of[-1.36,1.16])add(block(.09,.09,1.15,.02),C.frame,at(x,y-.5,-7.56,0,.78));
  bx(1.2,.03,.17,C.frame,cx,y-.2,-7.8,0,.01);add(block(1.12,.045,.1,.01),C.lamp,at(cx,y-.21,-7.8),'glow',0);
  for(let i=0;i<9;i++)cy(.026,.6,C.steel,-1.6,.35+i*.39,-7.7,PI/2,0,10);for(const zz of[-7.4,-8])bx(.16,.06,.05,C.dark,-1.54,3.42,zz,0,.01)})}
/* Observation deck: a balcony in the top half of the engine room, level with the crew deck.
   It stops at x 5.5 so the upright rail on the starboard wall (x 6.72, z 5) runs up past its open end. */
function observation(y){withTag({obs:'y',look:'n'},()=>{const x0=-6.85,x1=5.5,z0=4.15,z1=6.5,w=x1-x0,d=z1-z0,cx=(x0+x1)/2,cz=(z0+z1)/2;
 bx(w,.24,d,C.floor,cx,y-.125,cz,0,.03);tiles({x0,x1,z0,z1,y},null);slab(-.85,.85,3.35,4.15,y+.001,true,C.floor,null);slab(x0,x1,z0,z1,y-.252,false,C.panel,null);
 doorway(0,y,3.75,1.7,.92,0);door(0,y+2.76,3.24,'Observation deck',PI,0,1.6);door(0,y+2.76,4.27,'Crew deck',0,0,1.1);
 /* edge beam, with orange on the open end only: that is the way through */
 bx(w,.34,.12,C.frame,cx,y-.13,z1+.03,0,.03);label('Observation deck',2.6,.24,at(0,y-.13,z1+.096),{fg:'#f2efe8',size:.85});bx(.14,.34,d,C.door,x1+.04,y-.13,cz,0,.03);
 for(let x=x0+.35;x<x1;x+=1.72)bx(.07,1.08,.07,C.frame,x,y+.54,z1-.08,0,.02);bx(.09,1.12,.09,C.frame,x1-.06,y+.56,z1-.08,0,.02);bx(w,.05,.04,C.steel,cx,y+.55,z1-.08,0,.015);bx(w,.16,.03,C.tug,cx,y+.09,z1-.08,0,.01);
 for(const x of[-4.6,-.8,3.2])add(block(.12,.12,1.5,.03),C.frame,at(x,y-.62,4.72,0,-.72));
 for(const x of[-4.6,-1.4,1.8,4.4]){bx(1.25,.03,.19,C.frame,x,y-.255,5.55,0,.01);add(block(1.17,.045,.12,.01),C.lamp,at(x,y-.262,5.55),'glow',0)}
 /* a row of seats out of the tour ship, facing the engine */
 for(let i=0;i<3;i++){const x=-4.6+i*.74,c=i===1?C.teal:C.plum;bx(.66,.16,.56,c,x,y+.46,5.15,0,.06);add(block(.66,.72,.15,.06),c,at(x,y+.86,4.88,0,-.14));}bx(2.3,.08,.1,C.steel,-3.86,y+.35,5.15,0,.02);for(const x of[-4.7,-3.02])bx(.09,.34,.5,C.frame,x,y+.17,5.15,0,.02);
 crate(2.9,y+.3,4.75,.8,.6,.7,C.bone,.12,1);mount(at(-5.4,y+1.65,4.19),1.3,.9,'Your stuff here')});
 withTag({obs:'y',look:'n',stage:'l'},()=>{add(plate(1.25,.85,.04,.02),C.brass,at(-5.4,y+1.65,4.2));add(cyl(.24,.05,20),C.teal,at(-5.6,y+1.7,4.25,0,PI/2));add(plate(2.6,1.3,.03,.2),C.navy,at(-3.86,y+.012,5.75,0,-PI/2));cy(.06,.95,C.steel,4.4,y+.48,5.9);add(cyl(.09,.62,18),C.dark,at(4.4,y+1.08,5.98,0,PI/2+.3));add(cyl(.11,.1,18),C.brass,at(4.4,y+.98,6.28,0,PI/2+.3),'gloss');for(let k=0;k<9;k++)add(ball(.035,8),'#ffd98a',at(-5+k*.55,y+2.35-.1*Math.sin(k*PI/8),4.24),'glow',0)})}
/* ---------- rails: every one the scene has, in the same place ---------- */
const RAILS=[[1.79,2.45,1.7,'y',4.7],[1.79,2.45,2.3,'y',4.7],[2.85,3.8,.7,'x',1.4,'u'],[2.85,3.8,3.3,'x',1.4,'u'],[1.77,1.3,-1.75,'y',2.2],[0,2.75,-1.5,'z',10.6],[-1.22,1.2,-1.5,'z',3.6],[-1.25,1.3,-7.27,'y',2.2],[1.25,1.3,-7.27,'y',2.2],[0,1.2,-13.72,'x',8],[-4.3,1.4,3.72,'x',4.6],[-1.25,1.3,4.27,'y',2.2],[1.25,1.3,4.27,'y',2.2],[0,1.2,11.72,'x',12,'m','*','g'],[0,1.2,11.72,'x',3.2,'m','*','n'],[-5.45,1.2,11.72,'x',1.3,'m','*','n'],[5.45,1.2,11.72,'x',1.3,'m','*','n'],[6.72,1.2,8,'z',7],[6.72,3.25,5,'y',5.5],[0,6.2,8,'z',7],[0,6.25,-3,'z',7.5,'u'],[-.5,4.7,3.22,'x',4,'u','n']];
RAILS.push([-1.6,2.45,-7.4,'y',4.7,'m','*','n'],[-1.6,2.45,-8,'y',4.7,'m','*','n'],[-.1,4.5,-8.2,'x',2.75,'m','*','n'],[1.25,4.5,-7.68,'z',.98,'m','*','n'],[-1.15,4.8,3.22,'y',2.2,'u','y'],[1.2,4.8,3.22,'y',2.2,'u','y'],[-.63,4.55,6.42,'x',12.3,'u','y'],[-1.15,4.8,4.27,'y',2.2,'u','y'],[1.15,4.8,4.27,'y',2.2,'u','y']);
for(const[x,y,z,ax,L,d,ob,lk]of RAILS)withTag({look:lk||'*',deck:d||'m',obs:ob||'*',ceil:y===2.75||y===6.2||y===6.25?1:0},()=>{const r=ax==='x'?[0,PI/2]:ax==='z'?[PI/2,0]:[0,0];cy(.035,L,C.grip,x,y,z,...r,12);withTag({look:'n'},()=>{for(const s of[-1,1]){const o=s*(L/2-.06);add(cyl(.055,.1,12),C.dark,at(x+(ax==='x'?o:0),y+(ax==='y'?o:0),z+(ax==='z'?o:0),0,...r),'gloss')}})});

/* ================= outside ================= */
withTag({deck:'o'},()=>{
 const ext=(pts,d,o={})=>new T.ExtrudeGeometry(new T.Shape(pts.map(p=>new T.Vector2(...p))),{depth:d,bevelEnabled:false,...o});
 const both=(g,cn,cg,m,mat='matte')=>{withTag({look:'n'},()=>add(g,cn,m,mat));withTag({look:'g'},()=>add(g,cg,m))};
 const BODY=[[-6.8,-1.3],[6.8,-1.3],[8.6,0],[8.6,3],[7.7,3.9],[7.7,6.9],[6.7,7.9],[-6.7,7.9],[-7.7,6.9],[-7.7,3.9],[-8.6,3],[-8.6,0]];
 both(ext(BODY,19.9),C.frame,G.hull,at(0,0,-7.45));
 const bow=ext([[-7.6,7.25],[7.6,7.25],[5.7,14.5],[-5.7,14.5]],4.9);bow.rotateX(-PI/2);both(bow,C.frame,G.hull,at(0,-1,0));
 const fair=ext([[7.3,3.85],[7.3,7.85],[12.8,3.85]],9.2);both(fair,C.hull2,G.hull,at(4.6,0,0,PI/2).multiply(new T.Matrix4().makeTranslation(0,0,-9.2)));
 both(ext([[-2.2,7.8],[2.2,7.8],[2.2,8.4],[1.6,9],[-1.6,9],[-2.2,8.4]],15.5),C.tug,G.trim,at(0,0,-5));
 const blockP=[[-6.2,-.9],[6.2,-.9],[7.6,.3],[7.6,6.6],[6.4,7.5],[-6.4,7.5],[-7.6,6.6],[-7.6,.3]];both(ext(blockP,1.3),C.dark,G.trim,at(0,0,12.3));
 const noz=(a,b,c,d,h)=>{const g=new T.LatheGeometry([[a,0],[b,0],[c,h],[d,h],[a,0]].map(p=>new T.Vector2(...p)),24);g.rotateX(PI/2);return g},big=noz(.8,1.05,1.45,1.25,1.7),sm=noz(.55,.75,1.05,.85,1.2);
 [[-3.6,1.7],[3.6,1.7],[-3.6,5.3],[3.6,5.3]].forEach((p,i)=>{withTag({look:'g'},()=>add(big,G.nozzle,at(p[0],p[1],13.55),'two'));withTag({look:'g'},()=>add(cyl(.85,.1,20),'#8fd0ff',at(p[0],p[1],13.68,0,PI/2),'glow',0))});
 for(const s of[-1,1]){const X=s*9.6,cn=s<0?C.teal:C.olive;withTag({look:'g'},()=>{add(cyl(1.3,10,8),G.trim,at(X,1.2,8.5,0,PI/2));add(sm,G.nozzle,at(X,1.2,13.45),'two');add(cyl(1.9,2.8,8),G.trim,at(s*9,1.5,-4.5,0,0,PI/2));add(cyl(.9,.6,12),G.nozzle,at(X,3.4,-4.5))});
  withTag({look:'n'},()=>{add(cyl(1.3,s<0?10:9.2,8),cn,at(X,1.2,s<0?8.5:8.9,0,PI/2));add(cyl(1.3,.9,8,.8),C.bone,at(X,1.2,s<0?3.1:3.9,0,-PI/2));for(const z of s<0?[4.6,8.4,12.4]:[5.6,7,10.2,12.6])add(cyl(1.4,.3,8),s<0?C.frame:C.bone,at(X,1.2,z,0,PI/2));add(sm,C.steel,at(X,1.2,13.45),'two');add(tor(.98,.06,28),C.frame,at(X,1.2,14.6));for(const z of[5.5,11.4])add(block(1.6,.5,.7,.1),C.dark,at(s*8.7,1.4,z));
   if(s<0){add(block(.1,1,1.5,.03),C.bone,at(X-1.24,1.2,6.4,0,0,0));add(block(.12,.09,1.9,.02),C.tape,at(X-1.27,1.5,6.4,0,.25));add(block(.12,.09,1.9,.02),C.tape,at(X-1.27,.9,6.4,0,-.2))}
   add(cyl(1.9,2.8,8),s<0?C.olive:C.navy,at(s*9,1.5,-4.5,0,0,PI/2));add(cyl(2.02,.32,8),C.frame,at(s*10.2,1.5,-4.5,0,0,PI/2));add(cyl(2.02,.32,8),C.frame,at(s*8.7,1.5,-4.5,0,0,PI/2));add(cyl(.95,.6,16),C.dark,at(X,3.4,-4.5));
   withTag({stage:'d'},()=>{add(cyl(.8,.22,16,.62),C.bone,at(X,3.8,-4.5));add(tor(.8,.045,24),C.tape,at(X,3.76,-4.5,0,PI/2))});withTag({stage:'l'},()=>{add(ball(.85,20),s<0?C.olive:C.navy,at(X,3.9,-4.5));for(const k of s<0?[-1,1]:[0])add(cyl(.16+(k?0:.08),3.4,16),C.steel,at(X+k*.34,4.25,-6.3,0,-PI/2+.06),'gloss')})})}
 withTag({look:'n'},()=>{
  /* hull plates: mostly gray, some off other ships */
  let k=0;const donors=[C.teal,C.bone,C.olive,C.navy,C.bone,C.plum],pick=()=>{k++;const h=(k*2654435761>>>0)%100;return h<13?donors[(k*7)%6]:h<42?C.hull2:h<60?C.hull3:C.hull};
  const facet=(o,u,v,nu,nv,skip)=>{const U=V(...u),W=V(...v),lu=U.length(),lv=W.length(),x=U.clone().normalize(),yv=W.clone().normalize(),n=x.clone().cross(yv);for(let i=0;i<nu;i++)for(let j=0;j<nv;j++){const c=pick();if(skip&&skip((i+.5)/nu,(j+.5)/nv))continue;const p=V(...o).addScaledVector(U,(i+.5)/nu).addScaledVector(W,(j+.5)/nv);add(plate(lu/nu-.09,lv/nv-.09,.06,.1),c,new T.Matrix4().makeBasis(x,yv,n).setPosition(p),'matte',0)}};
  for(let i=1;i<12;i++){const a=BODY[i],b=BODY[(i+1)%12],L=Math.hypot(b[0]-a[0],b[1]-a[1]);facet([a[0],a[1],12.45],[0,0,-19.9],[b[0]-a[0],b[1]-a[1],0],i%2?9:8,L>8?5:L>2.5?2:1,i===6?(u,v)=>v>.35&&v<.65:null)}
  for(const s of[-1,1]){const a=[s*7.6,-1,-7.25],b=[s*5.7,-1,-14.5];s>0?facet(a,[b[0]-a[0],0,b[2]-a[2]],[0,4.9,0],4,2):facet(b,[a[0]-b[0],0,a[2]-b[2]],[0,4.9,0],4,2)}
  facet([5.7,-1,-14.5],[-11.4,0,0],[0,4.9,0],5,3,(u,v)=>v>.4&&v<.7&&u>.2&&u<.8);facet([4.6,3.85,-12.8],[-9.2,0,0],[0,4,5.5],4,3);
  /* window */
  add(block(7.1,1.75,.22,.12),C.dark,at(0,1.9,-14.52));for(const x of[-2.45,-1.22,0,1.22,2.45]){const o=[[-.53,-.32],[-.32,-.55],[.32,-.55],[.53,-.32],[.53,.32],[.32,.55],[-.32,.55],[-.53,.32]];const g=new T.ShapeGeometry(new T.Shape(o.map(p=>new T.Vector2(...p))));add(g,'#ffe3b0',at(x,1.9,-14.645,PI),'glow',0)}add(block(7.3,.16,.5,.05),C.door,at(0,2.85,-14.6));
  /* the name, one salvaged plate per letter */
  const bg=[C.bone,C.teal,C.bone,C.navy,C.brass,C.dark,C.plum,C.bone,C.olive],ft=['Rubik,sans-serif','Georgia,serif','Impact,sans-serif'];
  for(const s of[-1,1])[...'JERRY-RIG'].forEach((ch,i)=>{const z=(i-4)*1.42*(s<0?1:-1)+2,rz=[.04,-.05,.02,.07,-.03,0,-.06,.05,-.02][i],m=at(s*7.79,5.35+[0,.12,-.06,.1,-.1,0,.08,-.05,.1][i],z,s<0?-PI/2:PI/2,0,rz);if(ch!=='-'){add(plate(1.28,1.75,.09,.08),bg[i],m);const l=['#f2efe8','#25282f'][[C.bone,C.brass].includes(bg[i])?1:0];label(ch,1.2,1.65,m.clone().multiply(at(0,0,.095)),{fg:l,size:.86,font:i%3===1?'700':'900',face:ft[i%3]});for(const a of[-1,1])for(const b of[-1,1])add(cyl(.05,.05,8),C.steel,m.clone().multiply(at(a*.54,b*.77,.1,0,PI/2)),'gloss',0)}else add(block(.8,.2,.1,.03),C.tape,m)});
  /* grab rails, aerials, vents */
  for(const s of[-1,1]){add(cyl(.05,12,10),C.grip,at(s*7.95,7.25,2.5,0,PI/2),'gloss');for(let i=0;i<5;i++)add(cyl(.04,.4,8),C.dark,at(s*7.8,7.15,-3+i*2.75,0,0,s*.9),'gloss')}
  add(cyl(.05,3.4,8),C.steel,at(-1,10.6,-2.6),'gloss');add(cyl(.03,2.2,8),C.steel,at(-.3,10,-2.3,0,0,-.12),'gloss');for(let i=0;i<4;i++)add(cyl(.025,1.3-.22*i,6),C.steel,at(-1,10.6+i*.45,-2.6,0,0,PI/2),'gloss');add(ball(.1),'#ff8a6b',at(-1,12.35,-2.6),'glow',0);
  for(let i=0;i<6;i++)add(block(2.6,.14,.5,.04),C.dark,at(0,9.05,3.4+i*.9));mountOut();
  function mountOut(){for(const z of[-.2,1.6])add(block(1.6,.12,.5,.03),C.steel,at(0,9.05,z))}});
 withTag({look:'n',stage:'l'},()=>{add(cyl(.5,.7,16),C.dark,at(0,9.4,.7));const d=new T.SphereGeometry(1.3,24,10,0,2*PI,0,.95);add(d,C.hull3,at(0,9.2,.7,.5,0,.5).multiply(at(0,1.9,0,0,PI)),'two');});
});
function sky(){const c=document.createElement('canvas');c.width=1024;c.height=186;const x=c.getContext('2d');x.fillStyle='#101523';x.fillRect(0,0,1024,186);let s=7;const r=()=>(s=s*16807%2147483647)/2147483647;for(let i=0;i<150;i++){x.fillStyle=`rgba(255,250,235,${.3+.7*r()})`;x.beginPath();x.arc(r()*1024,r()*186,.5+r()*1.3,0,7);x.fill()}const g=x.createRadialGradient(660,250,60,700,330,240);g.addColorStop(0,'#f0c795');g.addColorStop(.6,'#d18a5e');g.addColorStop(1,'#8c5160');x.fillStyle=g;x.beginPath();x.arc(720,330,235,0,7);x.fill();const t=new T.CanvasTexture(c);t.encoding=T.sRGBEncoding;return new T.MeshBasicMaterial({map:t})}
/* ---------- merge ---------- */
function flush(mark){for(const b of bins.values()){const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(b.p,3));g.setAttribute('normal',new T.Float32BufferAttribute(b.n,3));g.setAttribute('color',new T.Float32BufferAttribute(b.c,3));const m=new T.Mesh(g,MATS[b.mat]);m.castShadow=!!b.cast&&b.mat!=='glow';m.receiveShadow=b.mat!=='glow';m.userData.tag=b.tag;if(mark)mark.push(m);root.add(m)}
bins.clear()}
flush();for(const o of singles)root.add(o);status(false);
/* ================= engines =================
   Four bays on the stern wall, each straight behind an outside nozzle (x +-3.6, y 1.7 and 5.3 in jerry_rig_exterior.tscn).
   fitEngines(state) rebuilds the bays, the gas tank, the hoses and the outside nozzles from
   state = {cells, fuel, cap, bays:[{t,hose,on}]}. */
const FUEL='#e0569b',BAYS=[[-3.6,1.7],[3.6,1.7],[-3.6,5.3],[3.6,5.3]];
/* where each hose plugs in: on the lower units themselves, and at the foot of a feed pipe for the upper pair */
const PORTS=[[-3.6,1.2,9.62],[3.6,1.2,9.62],[-2.15,1.35,11.42],[2.15,1.35,11.42]],REEL=i=>[-.63+i*.42,.72,9.22];
const KIND={scrap:{R:.62,L:1.35,c:C.brass,c2:C.steel,coils:2,glow:'#ffdcae'},standard:{R:.76,L:1.7,c:C.bone,c2:C.frame,coils:3,glow:'#8fd0ff'},efficient:{R:.6,L:2.05,c:'#dfe3e8',c2:C.teal,coils:7,glow:'#bdf3ff'},heavy:{R:.9,L:1.9,c:C.navy,c2:C.dark,coils:4,glow:'#9db4ff'}};
let live=[],spin=[];
const solo=(g,m,mat,tg)=>{const o=new T.Mesh(g,mat);o.applyMatrix4(m);o.userData.tag={look:'n',deck:'m',stage:'*',ceil:0,obs:'*',...tg};root.add(o);live.push(o);return o};
const hosePath=(a,b)=>{const m=[(a[0]+b[0])/2,.07,(a[2]+b[2])/2],n=[a[0]*.75+b[0]*.25,.07,Math.max(a[2],9.4)+.25],l=[a[0]*.22+b[0]*.78,b[1]>.6?.12:.07,a[2]*.2+b[2]*.8-(b[2]<10?.25:.1)];return[a,[a[0],a[1]-.12,a[2]+.22],n,m,l,[b[0],b[1]-.25,b[2]-.22],b]};
function fitEngines(st){for(const o of live){root.remove(o);o.geometry.dispose();if(o.userData.own){o.material.map?.dispose();o.material.dispose()}}live=[];spin=[];const from=singles.length;
 withTag({look:'n',deck:'m'},()=>{
  /* gas tank: one glass cell to start with, room for two more */
  const lv=st.cap?st.fuel/st.cap:0;[0,-1.75,1.75].forEach((x,i)=>{const z=8.2;if(i>=st.cells){add(cyl(.78,.05,28),C.dark,at(x,.03,z));add(tor(.66,.025,28),'#f2efe8',at(x,.06,z,0,PI/2));label('Fuel cell',.9,.16,at(x,.075,z,PI,-PI/2),{fg:'#f2efe8',size:.8,font:'500'});return}
   add(cyl(.86,.24,32,.8),C.dark,at(x,.12,z));add(cyl(.8,.12,32),C.steel,at(x,.3,z),'gloss');add(cyl(.8,.14,32),C.steel,at(x,2.62,z),'gloss');add(cyl(.74,.3,32,.4),i?C.navy:C.bone,at(x,2.84,z));add(cyl(.16,.2,16),C.dark,at(x,3.08,z));add(tor(.13,.03,16),C.grip,at(x,3.2,z,0,PI/2),'gloss');
   for(let k=0;k<4;k++){const a=PI/4+k*PI/2;add(block(.09,2.3,.09,.02),C.frame,at(x+.76*Math.cos(a),1.46,z+.76*Math.sin(a),-a))}for(const y of[1.05,1.88])add(tor(.76,.032,36),C.frame,at(x,y,z,0,PI/2));
   if(lv>.004){const g=new T.CylinderGeometry(.6,.6,2.2*lv,32);const o=solo(g,at(x,.36+1.1*lv,z),new T.MeshBasicMaterial({color:FUEL}),{});o.userData.own=1;const top=solo(new T.CylinderGeometry(.6,.6,.03,32),at(x,.37+2.2*lv,z),new T.MeshBasicMaterial({color:'#ffb3d6'}),{});top.userData.own=1}
   const gl=solo(new T.CylinderGeometry(.7,.7,2.24,36,1,true),at(x,1.47,z),new T.MeshStandardMaterial({color:'#dfeaf2',roughness:.08,metalness:.2,transparent:true,opacity:.2,side:T.DoubleSide,depthWrite:false}),{});gl.userData.own=1;
   add(plate(.62,.34,.03,.04),'#f2efe8',at(x,2.0,z-.81,PI));label(i?'Cell '+(i+1):Math.round(st.fuel)+' / '+st.cap,.56,.24,at(x,2.0,z-.845,PI),{size:.62});
   if(i)add(wire([[x,.32,z+.7],[x*.8,.3,z+.95],[x*.35,.45,z+.9]],.06),C.steel,I,'gloss')});
  /* hose rack on the stern side of the tank */
  bx(1.95,.62,.24,C.dark,0,.66,9.05);bx(2.05,.08,.34,C.grip,0,1.02,9.05,0,.02);label('Hoses',.8,.17,at(0,.46,9.176),{fg:'#f2efe8',size:.8});
  st.bays.forEach((b,i)=>{const p=REEL(i),used=b.hose||st.carry===i;add(cyl(.1,.14,16),C.steel,at(p[0],p[1],p[2]-.02,0,PI/2),'gloss');if(!used){add(tor(.13,.036,20),'#8b4a69',at(p[0],p[1],p[2]+.08));add(tor(.075,.03,16),'#8b4a69',at(p[0],p[1],p[2]+.1))}});
  /* bays */
  st.bays.forEach((b,i)=>{const[x,y]=BAYS[i],W=11.85,up=i>1,P=PORTS[i],k=KIND[b.t],run=b.on&&b.hose&&k&&st.fuel>0;
   add(tor(1.02,.11,36),C.frame,at(x,y,W-.03));add(tor(.86,.05,36),C.steel,at(x,y,W-.06),'gloss');for(let n=0;n<8;n++)add(cyl(.05,.08,8),C.steel,at(x+1.02*Math.cos(n*PI/4+.39),y+1.02*Math.sin(n*PI/4+.39),W-.15,0,PI/2),'gloss');
   if(!k){add(cyl(.84,.1,32),C.dark,at(x,y,W-.05,0,PI/2));for(const a of[.78,-.78])add(block(1.45,.09,.05,.02),C.frame,at(x,y,W-.12,0,0,a));add(plate(1,.34,.03,.05),'#f2efe8',at(x,y,W-.15,PI));label('Bay '+(i+1)+': empty',.92,.22,at(x,y,W-.185,PI),{size:.62})}
   else{const{R,L,c,c2,coils}=k,zf=W-L,zc=W-L/2,m=(dz,rx=PI/2)=>at(x,y,dz,0,rx),cc=run?k.glow:C.steel;
    add(cyl(R*.92,L,40),c,m(zc));add(cyl(R*1.12,.34,40,R*.94),c2,m(W-.2));add(cyl(R*1.04,.2,40),c2,m(zf+.16));add(cyl(R*.8,.16,40),C.dark,m(zf+.02));
    for(let n=0;n<coils;n++){const z=zf+.4+(L-.85)*(coils>1?n/(coils-1):.5);add(tor(R*.98,b.t==='efficient'?.045:.075,36),n%2&&b.t!=='efficient'?C.steel:c2,m(z,0),'gloss');if(run&&n%2===0)add(tor(R*1.0+.045,.016,36),k.glow,m(z+.06,0),'glow',0)}
    /* fins, core and guard */
    for(let n=0;n<(b.t==='heavy'?8:6);n++){const a=n*2*PI/(b.t==='heavy'?8:6)+.26;add(block(.05,.17,L*.5,.015),C.dark,at(x+(R*.92+.07)*Math.cos(a),y+(R*.92+.07)*Math.sin(a),zc+.05,0,0,a-PI/2))}
    const core=solo(new T.SphereGeometry(R*.62,28,16),at(x,y,zf+R*.12),new T.MeshBasicMaterial({color:run?k.glow:'#2b3340'}),{});core.scale.z=.45;core.userData.own=1;
    const ring=new T.Group(),rm=new T.MeshStandardMaterial({color:cc,roughness:.35,metalness:.4});const rg=[new T.TorusGeometry(R*.72,.03,8,36),...[0,1,2].map(n=>{const g=new T.BoxGeometry(R*1.36,.05,.04);g.rotateZ(n*PI/3);return g})];
    for(const g of rg){const o=solo(g,at(x,y,zf-R*.2),rm,{});if(run)spin.push([o,b.t==='scrap'?1.4:b.t==='heavy'?2.2:3.2])}
    if(run)spin.push([core,0,b.t,new T.Color(k.glow)]);
    if(b.t==='scrap'){for(const[a,z]of[[.5,zc-.1],[.2,zc+.14]])add(tor(R*.95,.028,36),C.tape,at(x,y,z,.1*(a>.3?1:-1),0),'matte');add(block(.5,.36,.05,.02),C.teal,at(x-.3,y+R*.8,zc,0,-PI/2+.5,.1));add(wire([[x+.3,y+R*.8,zc-.2],[x+.55,y+R*1.3,zc],[x+.35,y+R*.9,zc+.35]],.03),C.plum,I)}
    if(b.t==='heavy')for(const e of[-1,1]){add(pill(.17,.75,18),C.steel,at(x+e*(R+.12),y-.35,zc,0,PI/2),'gloss');add(tor(.18,.03,18),C.bone,at(x+e*(R+.12),y-.35,zc-.2))}
    /* stands or hangers */
    if(up)for(const e of[-1,1])add(block(.09,.09,1.2,.02),C.frame,at(x+e*R*.7,y-R*.95,W-.5,0,-.7));else for(const z of[zf+.3,W-.4]){bx(R*1.5,.12,.16,C.frame,x,y-R*1.02,z);for(const e of[-1,1])bx(.11,y-R,.13,C.frame,x+e*R*.62,(y-R)/2,z,0,.02)}
    label((i+1)+'',.3,.3,at(x+R*.0,y+R*.93+.012,zc-.05,PI,-PI/2+0),{size:.9,bg:'#f2efe8',r:.5});}
   /* the socket, its switch and its lamp */
   if(up)add(wire([[P[0],P[1]+.1,P[2]+.2],[P[0],3.1,11.66],[x*.86,4.1,11.62],[x*.92,y-(k?k.R:.8)*.9,11.5]],.055),C.steel,I,'gloss');
   else if(k)add(wire([[P[0],P[1],P[2]+.12],[P[0],P[1]-.05,P[2]+.35],[x,y-k.R*.7,11.85-k.L+.3]],.06),C.steel,I,'gloss');
   if(k||up){if(!up)bx(.1,P[1]-.1,.1,C.frame,P[0]+.24,(P[1]-.1)/2,P[2]+.12,0,.02);bx(.5,.44,.2,C.dark,P[0]+(up?0:.12),P[1],P[2]+.12,0,.04);add(cyl(.1,.1,18),C.steel,at(P[0],P[1],P[2],0,PI/2),'gloss');add(cyl(.06,.11,14),b.hose?FUEL:C.ink,at(P[0],P[1],P[2]-.01,0,PI/2));
    add(ball(.045,12),run?C.cart:'#5b616c',at(P[0]+.24,P[1]+.12,P[2]+.01),'glow',0);add(block(.05,.2,.05,.015),C.grip,at(P[0]+.24,P[1]-.06,P[2]-.03,0,0,run?0:1.35),'gloss');label('Thruster '+(i+1),.46,.1,at(P[0]+(up?0:.12),P[1]+.3,P[2]+.12,PI),{bg:'#f2efe8',size:.7})}
   if(b.hose){const a=REEL(i);add(wire(hosePath([a[0],a[1],a[2]+.05],[P[0],P[1],P[2]-.12]),.052),run?FUEL:'#8b4a69',I);for(const c3 of[[P[0],P[1],P[2]-.07],[a[0],a[1],a[2]+.06]])add(cyl(.085,.13,16),C.steel,at(...c3,0,PI/2),'gloss')}});
 });
 /* outside: what's fitted inside is what you see on the stern */
 withTag({look:'n',deck:'o'},()=>st.bays.forEach((b,i)=>{const[x,y]=BAYS[i],k=KIND[b.t],run=b.on&&b.hose&&k&&st.fuel>0;if(!k){add(cyl(1.18,.22,28),C.frame,at(x,y,13.66,0,PI/2));add(cyl(1,.1,28),C.bone,at(x,y,13.8,0,PI/2));for(const a of[.78,-.78])add(block(1.9,.12,.06,.02),C.tape,at(x,y,13.87,0,0,a));return}
  const f={scrap:.72,standard:.95,efficient:.8,heavy:1.15}[b.t],g=new T.LatheGeometry([[.8,0],[1.05,0],[1.45,1.7],[1.25,1.7],[.8,0]].map(p=>new T.Vector2(p[0]*f,p[1]*(b.t==='efficient'?1.15:f))),28);g.rotateX(PI/2);const len=1.7*(b.t==='efficient'?1.15:f);add(g,b.t==='scrap'?C.brass:b.t==='heavy'?C.dark:C.steel,at(x,y,13.55),'two');add(cyl(1.25,.16,28),C.frame,at(x,y,13.62,0,PI/2));add(tor(1.36*f,.07,32),k.c2,at(x,y,13.55+len));if(b.t==='heavy')add(tor(1.2*f,.08,32),C.navy,at(x,y,13.55+len*.5));if(b.t==='scrap')add(tor(1.13*f,.035,32),C.tape,at(x,y,13.55+len*.4,.08));
  add(cyl(.84*f,.1,24),run?k.glow:'#20242c',at(x,y,13.7,0,PI/2),'glow',0);if(run){const L=b.t==='heavy'?6:b.t==='efficient'?4.6:b.t==='scrap'?2.2:3.8;for(const[w,a]of[[1,.1],[.72,.14],[.42,.26]]){const c=new T.ConeGeometry(1.15*f*w,L*w+.6,28,1,true);c.rotateX(PI/2);const o=solo(c,at(x,y,13.9+(L*w+.6)/2),new T.MeshBasicMaterial({color:k.glow,transparent:true,opacity:a,depthWrite:false,side:T.DoubleSide,blending:T.AdditiveBlending}),{deck:'o'});o.userData.own=1;spin.push([o,0,b.t,null])}}}));
 flush(live);for(const o of singles.splice(from)){o.userData.own=1;live.push(o);root.add(o)}}
/* turn the rings and let the cores breathe; the scrap unit sputters */
function run(t,dt){for(const[o,w,kind,col]of spin){if(w){o.rotateOnWorldAxis(AX,w*dt);continue}const f=kind==='scrap'?.55+.45*Math.max(0,Math.sin(t*9)*Math.sin(t*23+1)+.4):.88+.12*Math.sin(t*5);if(col)o.material.color.copy(col).multiplyScalar(f);else o.scale.setScalar(1).setZ(.8+.25*f)}}
const AX=V(0,0,1);
/* ================= gravity stabilizer =================
   A gyroscope under the observation deck, starboard side. fitGravity(state) rebuilds it and the spare coil on the
   utility shelf from {grease, align, coil (0-100), on, failed, mk2, spare}. */
const GRAV=[4.45,1.62,5.45],LILAC='#b9a2ff';let gl=[],gyro=null,gs=null,rate=1;
function fitGravity(st){gs=st;for(const o of gl){root.remove(o);o.traverse(m=>{m.geometry?.dispose();if(m.userData.own){m.material.map?.dispose();m.material.dispose()}})}gl=[];const from=singles.length,[x,y,z]=GRAV,col=l=>l<=0?'#c23c34':l<50?C.door:C.cart;
 withTag({look:'n',deck:'m'},()=>{
  add(cyl(1,.2,8),C.dark,at(x,.1,z,PI/8));add(cyl(.86,.2,8,.7),C.frame,at(x,.3,z,PI/8));add(cyl(.3,.34,24,.2),C.steel,at(x,.56,z),'gloss');
  add(cyl(.62,.16,8),C.frame,at(x,3.14,z,PI/8));add(cyl(.2,.42,24,.3),C.steel,at(x,2.88,z),'gloss');
  for(let k=0;k<4;k++){const a=PI/4+k*PI/2,p=[x+.98*Math.cos(a),z+.98*Math.sin(a)];add(wire([[x+.8*Math.cos(a),.3,z+.8*Math.sin(a)],[p[0],.9,p[1]],[p[0],2.3,p[1]],[x+.55*Math.cos(a),3.1,z+.55*Math.sin(a)]],.05),k===1?C.teal:C.frame,I)}
  add(tor(1,.035,40),C.frame,at(x,.92,z,0,PI/2));
  if(st.mk2)for(const a of[.35,-.35]){add(pill(.12,.8,16),C.bone,at(x+.95*Math.cos(a),1.5,z+.95*Math.sin(a)));add(tor(.13,.025,16),C.steel,at(x+.95*Math.cos(a),1.8,z+.95*Math.sin(a),0,PI/2),'gloss')}
  /* control stand on the port side: three gauges, a grease pump, a hand wheel and the coil socket */
  const X=x-1.16,m=(dx,dy,dz)=>at(X+dx,dy,z+dz,-PI/2);bx(.24,.62,1.5,C.dark,X+.1,.31,z,0,.04);add(block(1.5,.66,.12,.04),C.frame,at(X+.12,.8,z,-PI/2,-.95));
  const pm=at(X+.12,.8,z,-PI/2,-.95).multiply(at(0,0,.062));[['Grease',st.grease],['Align',st.align],['Coil',st.coil]].forEach(([n,l],i)=>{const yy=.19-i*.19,mm=(a,b,c)=>pm.clone().multiply(at(a,b,c));label(n,.4,.14,mm(-.5,yy,.012),{fg:'#f2efe8',size:.85,font:'700'});add(plate(.76,.11,.012,.02),'#1b1d22',mm(.14,yy,0),'matte',0);const L=Math.max(.02,.72*l/100);add(plate(L,.075,.02,.01),col(l),mm(-.22+L/2,yy,.004),'glow',0);add(ball(.03,10),col(l),mm(.62,yy,.01),'glow',0)});
  add(cyl(.09,.36,18),C.brass,at(X+.1,.72,z-.92),'gloss');add(cyl(.05,.12,14),C.steel,at(X+.1,.95,z-.92),'gloss');add(block(.06,.06,.4,.02),C.grip,at(X-.02,1.0,z-.98,1.1,.35),'gloss');bx(.26,.54,.26,C.dark,X+.1,.27,z-.92,0,.03);add(wire([[X+.15,.6,z-.92],[X+.1,.4,z-.85],[x-.5,.35,z-.75]],.025),C.dark,I);
  add(cyl(.04,.2,14),C.steel,at(X-.07,.3,z-.3,0,0,PI/2),'gloss');add(tor(.19,.028,28),C.grip,at(X-.17,.3,z-.3,PI/2),'gloss');for(const a of[0,PI/3,-PI/3])add(block(.36,.03,.03,.01),C.grip,at(X-.17,.3,z-.3,PI/2,0,a),'gloss');
  add(cyl(.17,.12,20),C.frame,at(X-.03,.32,z+.36,0,0,PI/2));add(cyl(.12,.26,20),st.coil>0?LILAC:'#4a4658',at(X-.1,.32,z+.36,0,0,PI/2),st.coil>0?'glow':'matte');add(tor(.125,.022,20),C.steel,at(X-.23,.32,z+.36,PI/2),'gloss');
  label('Gravity stabilizer',1.3,.2,at(x-.68,3,z,-PI/2),{bg:'#f2efe8',size:.66});
  add(wire([[x+.6,.35,z+.6],[x+1.3,.1,z+1],[6.3,.15,5.9],[6.75,1,5.7]],.05),C.dark,I);
  if(st.spare)spareCoil(at(-6.5,1.03,.9))});
 flush(gl);for(const o of singles.splice(from)){o.userData.own=1;gl.push(o);root.add(o)}
 /* the moving part: three nested rings round a heavy core */
 gyro=new T.Group();gyro.position.set(x,y,z);gyro.userData.tag={look:'n',deck:'m',stage:'*',ceil:0,obs:'*'};const M=c=>{const o=new T.MeshStandardMaterial({color:c,roughness:.35,metalness:.25});return o},ring=(R0,c,par)=>{const g=new T.Group();const o=new T.Mesh(new T.TorusGeometry(R0,.05,10,56),M(c));o.castShadow=true;o.userData.own=1;g.add(o);for(const e of[-1,1]){const p=new T.Mesh(new T.SphereGeometry(.075,14,10),M(C.steel));p.position.set(0,e*R0,0);p.userData.own=1;g.add(p)}par.add(g);return g};
 const a=ring(.88,C.bone,gyro),b=ring(.7,C.teal,a),c=ring(.53,C.brass,b),k=new T.Mesh(new T.IcosahedronGeometry(.3,2),new T.MeshBasicMaterial({color:LILAC}));k.userData.own=1;c.add(k);const halo=new T.Mesh(new T.SphereGeometry(.4,24,16),new T.MeshBasicMaterial({color:LILAC,transparent:true,opacity:.18,depthWrite:false}));halo.userData.own=1;c.add(halo);gyro.userData.parts=[a,b,c,k,halo];
 a.rotation.set(0,.4,0);b.rotation.set(.9,0,0);c.rotation.set(0,0,1.1);root.add(gyro);gl.push(gyro)}
const spareCoil=m=>{add(cyl(.12,.26,20),LILAC,m,'glow');for(const e of[-.14,.14])add(cyl(.135,.05,20),C.steel,m.clone().multiply(at(0,e,0)),'gloss')};
/* healthy: smooth. Dry bearings: jerky. Out of line: wobbles. Dead: hangs still and dark */
function runGravity(t,dt){if(!gyro)return;const[a,b,c,k,halo]=gyro.userData.parts,live=gs.on&&!gs.failed,dry=1-gs.grease/100,off=1-gs.align/100;rate+=((live?1:0)-rate)*(1-Math.exp(-dt*(live?1.2:.8)));const w=rate*(1-.75*dry*Math.max(0,Math.sin(t*3.1)*Math.sin(t*1.7+1)));
 a.rotation.y+=dt*.9*w;b.rotation.x+=dt*1.5*w;c.rotation.z+=dt*2.3*w;const o=off>.35?(off-.35)*rate:0;gyro.rotation.set(o*.22*Math.sin(t*4.3),0,o*.22*Math.cos(t*3.7));const f=live?(gs.coil<50?.55+.4*Math.abs(Math.sin(t*7)*Math.sin(t*2.3)):.92+.08*Math.sin(t*2)):.12;k.material.color.set(LILAC).multiplyScalar(f);halo.scale.setScalar(live?1+.08*Math.sin(t*2):.8);halo.material.opacity=live?.2*f:0}

/* view: out | main | upper | in */
function show({look,stage,view,obs}){const ob=obs&&look==='n'?'y':'n';for(const o of root.children){const t=o.userData.tag;o.visible=(t.look==='*'||t.look===look)&&(t.stage==='*'||t.stage===stage)&&(view==='out'?t.deck==='o':t.deck!=='o'&&!(view==='main'&&t.deck==='u'))&&!(t.ceil&&view!=='in')&&(t.obs==='*'||t.obs===ob)}}
return{root,show,status,C,G,engine:fitEngines,gravity:fitGravity,GRAV,LILAC,run:(t,dt)=>{run(t,dt);runGravity(t,dt)},BAYS,PORTS,REEL,hosePath,FUEL,redo:()=>{for(const o of root.children)o.userData.redo?.()}}})();
