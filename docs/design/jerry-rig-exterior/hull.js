/* The new Jerry-Rig exterior. Meters, the game's axes: bow -z, port -x, main deck y 0, crew deck y 3.5.
   HULL.build({shape, win, paint, name, wear}) returns a group. Rooms are never touched: every hull is a
   loft through cross-sections (half outlines, belly to roof), and HULL.clearance checks each one against
   the space jerry_rig_exterior.tscn cuts out for the rooms. */
self.HULL = (() => {
const T = self.THREE, V = (x, y, z) => new T.Vector3(x, y, z);

/* ---------- options ---------- */
/* sections: z, then [half width, y] x 6: belly edge, hip bottom, hip top, shoulder, upper wall top, roof edge */
const MID = [[6.6, -1.4], [8.7, .2], [8.7, 2.8], [7.9, 4], [7.9, 6.45], [6.1, 8.25]];
const SHAPES = {
  hauler: { label: 'Hauler', note: 'One line from the engines to the window. The roof rakes down to the bridge, the hips narrow toward the bow, and a blunt chin sits under the glass.',
    hull: [[-14.5, [4.7, -1.3], [6.1, -.1], [6.1, 2.4], [5.45, 3.6], [5.2, 3.8], [4.5, 4.05]], [-9.2, [6, -1.4], [7.9, .1], [7.9, 2.75], [6.6, 4], [6.3, 5.7], [4.4, 7.3]], [-7.4, ...MID], [12.25, ...MID], [13, [6.3, -1.2], [8.2, .3], [8.2, 2.8], [7.5, 4], [7.5, 6.6], [6, 7.9]]],
    nose: [[-14.5, [4.4, -1.3], [5.6, -.6], [5.4, .1], [4.8, .45]], [-16.3, [3.7, -1.2], [4.7, -.7], [4.6, -.25], [4, .02]], [-17.1, [3.1, -1.05], [3.9, -.75], [3.8, -.42], [3.4, -.25]]] },
  tug: { label: 'Tug', note: 'Short, tall and square-shouldered, with a stand-up cab, a bumper, and frames showing on the outside. The toughest of the three.',
    hull: [[-14.5, [5.2, -1.4], [6.7, -.2], [6.7, 2.6], [6, 3.7], [5.8, 4.1], [5.2, 4.5]], [-11.9, [5.9, -1.4], [7.5, 0], [7.5, 2.7], [6.3, 3.9], [6, 5], [5.1, 6]], [-10.4, [6.2, -1.4], [8.1, .1], [8.1, 2.8], [6.9, 4], [6.7, 6.2], [5.2, 7.9]], [-7.4, [6.8, -1.5], [9, .2], [9, 2.9], [7.9, 4], [7.9, 6.6], [6.4, 8.2]], [12.6, [6.8, -1.5], [9, .2], [9, 2.9], [7.9, 4], [7.9, 6.6], [6.4, 8.2]]],
    nose: [[-14.5, [5, -1.35], [6.2, -.7], [6.1, .1], [5.6, .5]], [-15.7, [4.9, -1.25], [5.9, -.75], [5.8, 0], [5.4, .3]]], ribs: [-10.4, -7.4, -4, 7.55, 11.4] },
  runner: { label: 'Long nose', note: 'A longer chin, a keel, and two tail fins over the engines. Reads fastest, and costs the most of the workhorse feel.',
    hull: [[-14.5, [4.4, -1.5], [6.1, -.1], [5.9, 2], [5.5, 3.6], [5.1, 3.75], [4, 3.95]], [-8.9, [5.2, -1.9], [7.7, .3], [7.7, 2.5], [6.6, 4], [6.2, 5.8], [4.1, 7.5]], [-7.4, [5.6, -2.1], [8.8, .6], [8.8, 2.5], [7.9, 4], [7.9, 6.55], [5.9, 8.4]], [12.25, [5.6, -2.1], [8.8, .6], [8.8, 2.5], [7.9, 4], [7.9, 6.55], [5.9, 8.4]], [13, [5.9, -1.4], [8, .4], [8, 2.6], [7.4, 4], [7.4, 6.6], [5.8, 7.8]]],
    nose: [[-14.5, [3.4, -1.45], [5.5, -.4], [5.2, .1], [4.5, .5]], [-18, [2.3, -1.25], [3.9, -.65], [3.7, -.35], [3, -.12]], [-20.2, [1.1, -1], [2.1, -.75], [2, -.6], [1.6, -.5]]], fins: 1 },
};
const PAINT = {
  bone: { label: 'Bone and oxide', note: 'Weathered off-white over graphite, with one band of red oxide primer. Closest to your pale, panelled references.', main: '#aaa598', top: '#86847c', dark: '#34373a', acc: '#7d3526', ink: '#2b2d2f' },
  gun: { label: 'Gunmetal', note: 'Near-black plate with pale lettering. Closest to the Kepler reference. The hardest to see against space.', main: '#50565b', top: '#3e4448', dark: '#212426', acc: '#a9ada9', ink: '#d5d6cf' },
  slate: { label: 'Faded slate', note: 'A retired rescue ship: chalky blue-gray, an old white band, dark belly.', main: '#6c7d88', top: '#55646e', dark: '#2b3238', acc: '#cfd0c8', ink: '#e4e3da' },
  drab: { label: 'Surplus drab', note: 'Army surplus gray-green with cream lettering. Reads as secondhand straight away.', main: '#74776a', top: '#5b5e53', dark: '#2d302b', acc: '#c5bfa6', ink: '#ddd8c4' },
};
const NAMES = {
  stencil: { label: 'Stencil', note: 'Sprayed through a cut template, the way a yard would mark a hull.', font: '400 {}px "Saira Stencil One",Impact,sans-serif', k: 1.02 },
  freight: { label: 'Freight', note: 'Tall, narrow painted capitals, like the side of a rail car.', font: '700 {}px "Barlow Condensed","Arial Narrow",sans-serif', k: 1.3 },
  wide: { label: 'Wide', note: 'Squared, spaced-out capitals. The most science fiction of the four.', font: '400 {}px Michroma,"Arial Black",sans-serif', k: .82 },
  over: { label: 'Painted over', note: 'The last owner\u2019s name shows through a rolled-on patch, with yours on top. \u201cMeridian\u201d is a placeholder.', font: '700 {}px "Barlow Condensed","Arial Narrow",sans-serif', k: 1.18, ghost: 1 },
};
const WINS = {
  cupola: { label: 'Cupola', note: 'One big octagon with eight panes sloping back to the hull. It repeats the shape of your corridors and matches all three of your references.' },
  wheel: { label: 'Wheelhouse', note: 'Five tall panes wrap the bow and lean forward at the top, like a harbor tug. The widest view from the seats.' },
  split: { label: 'Split screen', note: 'Two big raked panes and a center post, like an old truck. The simplest, but the post sits dead ahead of the console.' },
};

/* ---------- painted metal ---------- */
const NOISE = `
float h1(float n){return fract(sin(n*127.1)*43758.5453);}
float h2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float h3(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float n3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
float fb(vec3 p){return .5*n3(p)+.27*n3(p*2.1+3.)+.15*n3(p*4.3+7.)+.08*n3(p*8.7+1.);}`;
const U = { uWear: { value: .5 }, uAcc: { value: new T.Color() } };
function metal(color, { band = 0, panel = 1, rough = .62, met = .15 } = {}) {
  const m = new T.MeshStandardMaterial({ color, roughness: rough, metalness: met, side: T.DoubleSide });
  m.onBeforeCompile = s => {
    Object.assign(s.uniforms, U, { uBand: { value: band }, uPanel: { value: panel } });
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec2 vM;varying vec3 vW;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\nvM=uv;vW=(modelMatrix*vec4(position,1.)).xyz;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec2 vM;varying vec3 vW;uniform float uWear,uBand,uPanel;uniform vec3 uAcc;float gChip=0.,gDirt=0.;' + NOISE)
      .replace('#include <color_fragment>', `
 {vec3 c=diffuseColor.rgb;float z=vW.z;
  float inB=uBand*(step(8.7,z)*step(z,10.3)+step(8.1,z)*step(z,8.35));c=mix(c,uAcc,inB);
  /* plates: seams line up from belly to roof like real frames, some plates run double */
  float fac=floor(vM.y/16.9),vy=vM.y-fac*16.9,rh=2.05,cw=2.7,cu=(vM.x+.55*sin(vM.x*.9))/cw,row=floor(vy/rh);vec2 id=vec2(floor(cu),row+fac*7.);
  float a=fract(cu),b=fract(vy/rh);vec2 dd=vec2(step(.34,h2(id+vec2(0.,3.))),step(.34,h2(id+vec2(1.,3.))));
  float ex=min(a+(1.-dd.x)*9.,1.-a+(1.-dd.y)*9.)*cw,seam=min(ex,min(b,1.-b)*rh),fw=length(fwidth(vM));
  float ln=(1.-smoothstep(.008,.02+fw,seam))*clamp(.035/(fw+.001),0.,1.)*uPanel;
  /* an access hatch on some plates */
  vec2 q=abs(vec2((a-.5)*cw,(b-.5)*rh))-vec2(.62,.42);float ht=abs(max(q.x,q.y));ln=max(ln,(1.-smoothstep(.006,.016+fw,ht))*clamp(.03/(fw+.001),0.,1.)*.7*uPanel*step(.8,h2(id+5.)));
  float two=step(.5,dd.x);id.x-=1.-two;
  c*=1.+(h2(id)-.5)*mix(.05,.17,uWear)*uPanel;
  float rep=step(h2(id+9.),.09*uWear)*uPanel;c=mix(c,vec3(dot(c,vec3(.33)))*.62+vec3(.035,.02,.012),rep*.75);
  float f=fb(vW*.55),st=n3(vec3(vW.z*3.2+vW.x*3.2,vW.y*.45,2.))*n3(vec3(vW.z*9.+vW.x*9.,vW.y*.8,5.));
  gDirt=clamp((smoothstep(.42,.72,f)*.42+smoothstep(.22,.6,st)*.5)*uWear,0.,1.);
  gDirt=max(gDirt,smoothstep(9.,14.5,z+f*3.)*.5*uWear);
  c=mix(c,c*vec3(.42,.39,.35),gDirt);
  float e=1.-smoothstep(0.,.16,seam)*uPanel;
  gChip=smoothstep(.775,.8,fb(vW*3.4)+e*.12*uPanel+uWear*.09-.02)*step(.05,uWear);
  c=mix(c,vec3(.27,.26,.25),gChip*.85);c*=1.-.55*ln;diffuseColor.rgb=c;}`)
      .replace('#include <roughnessmap_fragment>', '#include <roughnessmap_fragment>\nroughnessFactor=clamp(roughnessFactor+gDirt*.3-gChip*.2,.2,1.);')
      .replace('#include <metalnessmap_fragment>', '#include <metalnessmap_fragment>\nmetalnessFactor=mix(metalnessFactor,.65,gChip);');
  };
  m.customProgramCacheKey = () => 'jr' + band + panel; /* band and panel are baked in per program */
  return m;
}
const M = {
  main: metal('#fff', { band: 1 }), top: metal('#fff', { band: 1 }), dark: metal('#333'), acc: metal('#a33', { panel: 0 }), trim: metal('#333', { panel: 0, met: .35, rough: .5 }),
  steel: metal('#85878a', { panel: 0, met: .6, rough: .42 }), rail: new T.MeshStandardMaterial({ color: '#f2b81a', roughness: .5 }),
  lamp: new T.MeshBasicMaterial({ color: '#fff0cf', side: T.DoubleSide }), red: new T.MeshBasicMaterial({ color: '#ff6a4a', side: T.DoubleSide }),
  glass: new T.MeshStandardMaterial({ color: '#6f8790', roughness: .06, metalness: .55, transparent: true, opacity: .2, side: T.DoubleSide, depthWrite: false }),
  wall: new T.MeshStandardMaterial({ color: '#9ea3ad', roughness: .87, side: T.DoubleSide }),
};

/* ---------- geometry ---------- */
/* half outline -> closed ring; segments run right side up, roof, left side down, belly */
const ring = ([z, ...h]) => [...h.map(p => V(p[0], p[1], z)), ...[...h].reverse().map(p => V(-p[0], p[1], z))];
const seg = (i, n) => i < n - 1 ? i : i === n - 1 ? 'roof' : i === 2 * n - 1 ? 'belly' : 2 * n - 2 - i;
function mesh(tris, uvs, mat) {
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(tris, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(uvs, 2)); g.computeVertexNormals();
  const o = new T.Mesh(g, mat); o.castShadow = o.receiveShadow = true; return o;
}
/* flat-shaded skin through rings of equal length. pick(i) names the material of each side */
function loft(G, rings, pick, caps = '') {
  const by = {}, put = (k, ps, uv) => { const b = by[k] ??= [[], []]; for (const i of ps.length === 4 ? [0, 1, 2, 0, 2, 3] : [0, 1, 2]) { b[0].push(ps[i].x, ps[i].y, ps[i].z); b[1].push(...uv[i]); } };
  let u = 0; const n = rings[0].length;
  for (let r = 0; r < rings.length - 1; r++) {
    const A = rings[r], B = rings[r + 1], du = A[0].distanceTo(B[0]);
    for (let i = 0; i < n; i++) { const j = (i + 1) % n, la = A[i].distanceTo(A[j]), lb = B[i].distanceTo(B[j]), v = i * 13 * 1.3; put(pick(i), [A[i], A[j], B[j], B[i]], [[u, v], [u, v + la], [u + du, v + lb], [u + du, v]]); }
    u += du;
  }
  for (const c of caps) { const R = c === 'a' ? rings[0] : rings.at(-1), m = R.reduce((a, p) => a.add(p), V(0, 0, 0)).multiplyScalar(1 / n); for (let i = 0; i < n; i++) { const t = [m, R[i], R[(i + 1) % n]]; put('cap' in pick ? pick.cap : 'dark', t, t.map(p => [p.x, p.y])); } }
  for (const k in by) G.add(mesh(by[k][0], by[k][1], M[k]));
}
const all = k => Object.assign(() => k, { cap: k });
function box(G, w, h, d, x, y, z, k, rx = 0, ry = 0, rz = 0, c = Math.min(w, h, d) * .22) { /* chamfered block */
  const o = new T.Group(), r = (s, zz) => [[-w / 2 + s, -h / 2], [w / 2 - s, -h / 2], [w / 2, -h / 2 + s], [w / 2, h / 2 - s], [w / 2 - s, h / 2], [-w / 2 + s, h / 2], [-w / 2, h / 2 - s], [-w / 2, -h / 2 + s]].map(p => V(p[0], p[1], zz));
  loft(o, [r(c, -d / 2), r(c, d / 2)], all(k), 'ab'); o.position.set(x, y, z); o.rotation.set(rx, ry, rz); G.add(o); return o;
}
const cyl = (G, r, r2, h, n, x, y, z, k, rx = 0, rz = 0) => { const g = new T.CylinderGeometry(r2, r, h, n); const o = new T.Mesh(g.toNonIndexed(), M[k]); if (n < 14) o.geometry.computeVertexNormals(); o.position.set(x, y, z); o.rotation.set(rx, 0, rz); o.castShadow = o.receiveShadow = true; G.add(o); return o; };
/* a square bar between two points */
function bar(G, a, b, w, k = 'trim') { const o = new T.Mesh(new T.BoxGeometry(w, w, a.distanceTo(b) + w * .6), M[k]); o.position.copy(a).add(b).multiplyScalar(.5); o.lookAt(b); o.castShadow = o.receiveShadow = true; G.add(o); }
const loop = (G, P, w, k) => P.forEach((p, i) => bar(G, p, P[(i + 1) % P.length], w, k));
const oct = (a, b, c, y, z) => [[-a, -b + c], [-a + c, -b], [a - c, -b], [a, -b + c], [a, b - c], [a - c, b], [-a + c, b], [-a, b - c]].map(p => V(p[0], y + p[1], z));

/* ---------- bridge window ---------- */
const Z0 = -14.5, IN = -13.84;
function windowParts(t) {
  let hole, panes = [], lids = [], bars = [];
  if (t === 'cupola') { hole = oct(3.9, .97, .72, 1.9, Z0); const C = oct(1.95, .64, .42, 1.94, Z0 - 1.05); for (let i = 0; i < 8; i++) { const j = (i + 1) % 8; panes.push([hole[i], hole[j], C[j], C[i]]); bars.push([hole[i], C[i], .12], [C[i], C[j], .13]); } panes.push(C); }
  if (t === 'wheel') { const X = [-4.1, -2.55, -.9, .9, 2.55, 4.1], D = [0, .75, 1, 1, .75, 0], lo = X.map((x, i) => V(x, .93, Z0 - D[i])), hi = X.map((x, i) => V(x, 2.87, Z0 - D[i] * 1.38 - .02)); hole = [...lo.map(p => V(p.x, p.y, Z0)), ...[...hi].reverse().map(p => V(p.x, p.y, Z0))]; for (let i = 0; i < 5; i++) { panes.push([lo[i], lo[i + 1], hi[i + 1], hi[i]]); bars.push([lo[i], lo[i + 1], .15], [hi[i], hi[i + 1], .17]); } X.forEach((x, i) => bars.push([lo[i], hi[i], .13])); lids = [lo, hi]; }
  if (t === 'split') { const a = V(-3.9, .95, Z0), b = V(3.9, .95, Z0), c = V(3.3, 2.85, Z0), d = V(-3.3, 2.85, Z0), m = V(0, .95, Z0 - 1.15), n = V(0, 2.85, Z0 - .55); hole = [a, b, c, d]; panes = [[a, m, n, d], [m, b, c, n]]; lids = [[a, m, b], [d, n, c]]; bars = [[a, m, .17], [m, b, .17], [d, n, .17], [n, c, .17], [a, d, .15], [b, c, .15], [m, n, .2]]; }
  return { hole, panes, lids, bars };
}
const fan = P => { const t = [], u = []; for (let i = 1; i < P.length - 1; i++) for (const p of [P[0], P[i], P[i + 1]]) { t.push(p.x, p.y, p.z); u.push(p.x, p.y); } return [t, u]; };
const area = P => { let s = 0; for (let i = 1; i < P.length - 1; i++) s += P[i].clone().sub(P[0]).cross(P[i + 1].clone().sub(P[0])).length() / 2; return s; };
const v2 = P => P.map(p => new T.Vector2(p.x, p.y));
function holed(G, outline, hole, z, k) { const s = new T.Shape(v2(outline)); s.holes.push(new T.Path(v2(hole))); const o = new T.Mesh(new T.ShapeGeometry(s), M[k]); o.position.z = z; o.receiveShadow = true; G.add(o); return o; }

/* ---------- lettering ---------- */
function lettering(id, paint, wear) {
  const c = document.createElement('canvas'), x = c.getContext('2d'), N = NAMES[id]; c.width = 2048; c.height = 440; x.textAlign = 'center'; x.textBaseline = 'middle';
  const put = (s, font, px, col, cx, cy, max, sp = 0) => { try { x.letterSpacing = sp + 'px'; } catch { } x.font = font.replace('{}', px); const w = x.measureText(s).width; if (w > max) x.font = font.replace('{}', px * max / w); x.fillStyle = col; x.fillText(s, cx, cy); };
  if (N.ghost) { x.globalAlpha = .3; put('MERIDIAN', NAMES.wide.font, 270, paint.ink, 1024, 200, 1960, 20); x.globalAlpha = .93; x.fillStyle = '#' + new T.Color(paint.main).lerp(new T.Color(paint.top), .6).getHexString(); x.beginPath(); x.moveTo(330, 62); x.lineTo(1700, 48); x.lineTo(1716, 352); x.lineTo(318, 366); x.fill(); x.globalAlpha = 1; put('JERRY-RIG', N.font, 290 * N.k * .92, paint.ink, 1020, 214, 1270, 10); }
  else { put('JERRY-RIG', N.font, 300 * N.k, paint.ink, 1024, 175, 1960, 12); put('LC-01   LOOSECREW FREIGHT', '600 {}px "Barlow Condensed","Arial Narrow",sans-serif', 62, paint.ink, 1024, 382, 1500, 8); }
  x.globalCompositeOperation = 'destination-out'; let s = 11; const r = () => (s = s * 16807 % 2147483647) / 2147483647;
  for (let i = 0; i < wear * 1500; i++) { x.globalAlpha = .35 + .65 * r(); const q = r() ** 5 * 13 + 1; x.beginPath(); x.ellipse(r() * 2048, r() * 440, q, q * (.4 + r()), r() * 3, 0, 7); x.fill(); }
  for (let i = 0; i < wear * 70; i++) { x.globalAlpha = .12 + .2 * r(); x.fillRect(r() * 2048, r() * 200, 2 + r() * 7, 90 + r() * 200); }
  const t = new T.CanvasTexture(c); t.encoding = T.sRGBEncoding; t.anisotropy = 8; return t;
}

/* ---------- the ship ---------- */
let decal = null;
function paint({ paint: p, name, wear }) {
  const P = PAINT[p]; for (const k of ['main', 'top', 'dark', 'acc']) M[k].color.set(P[k]); M.trim.color.set(P.dark); U.uAcc.value.set(P.acc); U.uWear.value = wear;
  decal?.map?.dispose(); decal ??= new T.MeshStandardMaterial({ transparent: true, roughness: .75, polygonOffset: true, polygonOffsetFactor: -3, depthWrite: false }); decal.map = lettering(name, P, wear); decal.needsUpdate = true;
}
function build({ shape, win }) {
  const S = SHAPES[shape], G = new T.Group(), inside = new T.Group(), hull = new T.Group(); G.add(hull, inside);
  const zone = i => ({ 0: 'dark', belly: 'dark', 1: 'main', 3: 'main' })[seg(i, 6)] || 'top';
  const R = S.hull.map(ring), W = windowParts(win); loft(hull, R, zone);
  /* bow face, window tunnel, glass */
  holed(hull, R[0], W.hole, Z0, 'top'); loft(hull, [W.hole.map(p => V(p.x, p.y, IN)), W.hole], all('trim'));
  for (const L of W.lids) hull.add(mesh(...fan(L), M.trim)); for (const b of W.bars) bar(hull, ...b); loop(hull, W.hole.map(p => V(p.x, p.y, Z0 - .04)), .2, 'trim');
  for (const p of W.panes) { const g = mesh(...fan(p), M.glass); g.castShadow = false; g.renderOrder = 2; hull.add(g); }
  /* brow: the accent over the window */
  const bw = R[0][4].x * 1.62; box(hull, bw, .2, 1.1, 0, 3.32, Z0 - .5, 'acc', .1); for (const s of [-1, 1]) { box(hull, .3, .34, .9, s * bw * .43, 3.5, Z0 - .3, 'trim', .1); box(hull, .5, .22, .12, s * bw * .27, 3.52, Z0 - .72, 'lamp'); }
  /* the same hole seen from the pilot's seat */
  const fw = holed(inside, [V(-4.85, 0, 0), V(4.85, 0, 0), V(4.85, 3, 0), V(-4.85, 3, 0)], W.hole, IN, 'wall'); fw.castShadow = false; loop(inside, W.hole.map(p => V(p.x, p.y, IN + .03)), .1, 'trim');
  /* chin */
  const N = S.nose.map(ring), n = S.nose[0].length - 1; loft(hull, N, Object.assign(i => ({ 0: 'dark', belly: 'dark', 1: 'main' })[seg(i, n)] || 'top', { cap: 'dark' }), 'b');
  const e = S.nose.at(-1), ex = e[2][0], ez = e[0], ey = (e[1][1] + e[4][1]) / 2;
  for (const s of [-1, 1]) { box(hull, .62, .3, .16, s * ex * .62, ey + .05, ez - .05, 'trim'); box(hull, .46, .17, .08, s * ex * .62, ey + .05, ez - .15, 'lamp'); }
  box(hull, .8, .3, .3, 0, ey, ez - .1, 'steel');
  if (shape === 'tug') { box(hull, 11.4, .55, .5, 0, -.35, ez - .35, 'acc'); for (const x of [-4.4, -1.6, 1.6, 4.4]) box(hull, .4, .5, .6, x, -.35, ez - .1, 'trim'); }
  /* stern: dark block, one cowl per nozzle */
  loft(hull, [ring([12.6, [5.9, -1], [7.5, .3], [7.5, 2.9], [7, 4], [7, 6.3], [5.7, 7.5]]), ring([13.6, [5.6, -.8], [7.1, .4], [7.1, 2.9], [6.7, 4], [6.7, 6.2], [5.4, 7.3]])], all('dark'), 'ab');
  for (const [x, y] of [[-3.6, 1.7], [3.6, 1.7], [-3.6, 5.3], [3.6, 5.3]]) { const q = (r, z) => Array.from({ length: 8 }, (_, i) => V(x + r * Math.cos((i + .5) * Math.PI / 4), y + r * Math.sin((i + .5) * Math.PI / 4), z)); loft(hull, [q(1.95, 13.4), q(1.8, 14.7), q(1.6, 14.7), q(1.6, 13.5)], all('trim')); }
  /* spine */
  loft(hull, [ring([-6.6, [2.1, 7.9], [1.9, 8.1], [1.4, 8.2]]), ring([-4.6, [2.6, 7.9], [2.6, 8.75], [1.9, 9.25]]), ring([10.6, [2.6, 7.9], [2.6, 8.75], [1.9, 9.25]]), ring([12.4, [2.3, 7.6], [2.3, 8.2], [1.7, 8.5]])], Object.assign(i => 'top', { cap: 'dark' }), 'ab');
  for (let i = 0; i < 6; i++) box(hull, 2.7, .16, .42, 0, 9.28, 4.6 + i * .8, 'trim', .35); box(hull, 1.8, .5, 1.6, .5, 9.4, .6, 'top'); box(hull, .9, .34, 1.1, -1.1, 9.35, 2.1, 'trim');
  cyl(hull, .07, .05, 2.6, 8, -1, 10.5, -2.8, 'steel'); cyl(hull, .04, .03, 1.7, 8, -.5, 10.1, -2.5, 'steel', 0, -.08); cyl(hull, .1, .1, .12, 10, -1, 11.86, -2.8, 'red');
  const mid = ring([0, ...section(S, 0)]), w = mid[3].x, hip = Math.max(...S.hull.slice(1).map(h => h[2][0]));
  for (const s of [-1, 1]) {
    const mir = P => P.map(p => V(s * p[0], p[1], p[2]));
    /* gun blister, faired into the hip, with the mount on top */
    const sq = (x, g) => mir([[x, .75 - g, -7.6 + g * .4], [x, -.35 + g * .3, -6.3 + g * .2], [x, -.35 + g * .3, -2.7 - g * .2], [x, .75, -.9 - g * 1.2], [x, 2.35, -.9 - g * 1.2], [x, 3.1, -2.7 - g * .2], [x, 3.1, -6.3 + g * .2], [x, 2.35, -7.6 + g * .4]]);
    loft(hull, [sq(7.4, 0), sq(9.5, .2), sq(10.5, 1)], Object.assign(i => i === 5 || i === 4 || i === 6 ? 'top' : i < 3 ? 'dark' : 'main', { cap: 'main' }), 'b');
    cyl(hull, 1.15, 1, .4, 8, s * 9.35, 3.2, -4.5, 'trim'); cyl(hull, .85, .7, .28, 16, s * 9.35, 3.52, -4.5, 'steel');
    /* engine pod, tucked under the shoulder */
    const o8 = (r, z) => Array.from({ length: 8 }, (_, i) => V(s * (hip + 1.05) + r * Math.cos((i + .5) * Math.PI / 4), 1.3 + r * Math.sin((i + .5) * Math.PI / 4), z));
    loft(hull, [o8(.72, 2.95), o8(1.02, 2.5), o8(1.3, 3.8), o8(1.45, 5.4), o8(1.45, 11.4), o8(1.12, 13.4)], i => i === 4 || i === 5 || i === 6 ? 'dark' : i === 1 || i === 2 ? 'top' : 'main'); hull.add(mesh(...fan(o8(.72, 2.95)), M.trim));
    for (const z of [5.4, 11.2]) loft(hull, [o8(1.5, z), o8(1.56, z + .12), o8(1.56, z + .4), o8(1.5, z + .52)], all('trim')); loft(hull, [o8(1.1, 13.3), o8(.95, 13.4), o8(1.12, 14.5), o8(.98, 14.5), o8(.7, 13.45)], all('steel')); hull.add(mesh(...fan(o8(.72, 13.6)), M.trim));
    /* pipe and boxes on the shoulder */
    const sx = (hip + w) / 2; for (const [z, l] of [[1.2, 1.5], [6.6, 2.2]]) box(hull, .55, .5, l, s * (sx + .12), 3.55, z, 'trim', 0, 0, -s * .55); cyl(hull, .1, .1, 12.5, 10, s * (sx + .22), 3.62, 4.6, 'steel', Math.PI / 2);
    /* roof rail: yellow stays, because yellow means you can hold it */
    const a = mid[4], b = mid[5], rx = (a.x + b.x) / 2 + .2, ry = (a.y + b.y) / 2 + .2; cyl(hull, .05, .05, 13, 10, s * rx, ry, 2, 'rail', Math.PI / 2); for (let i = 0; i < 6; i++) cyl(hull, .04, .04, .4, 8, s * (rx - .1), ry - .13, -4.2 + i * 2.5, 'trim', 0, -s * .75);
    /* the name */
    const d = new T.Mesh(new T.PlaneGeometry(10.4, 2.234), decal); d.position.set(s * (w + .02), 5.12, 1.9); d.rotation.y = s * Math.PI / 2; d.receiveShadow = true; d.userData.decal = 1; hull.add(d);
    if (S.fins) loft(hull, [[7.5, 3.9, .3, 7], [13.6, 3.2, .22, 7], [15.6, 1.5, .08, 11.2], [12.6, 1.4, .1, 11.2]].slice(0, 1).flatMap(() => [mir([[6.5, 7.5, 5.8], [6.9, 7.3, 5.8], [6.9, 7.3, 12.4], [6.5, 7.5, 12.4]]), mir([[7.7, 10.7, 10.6], [7.85, 10.7, 10.6], [7.85, 10.7, 13.8], [7.7, 10.7, 13.8]])]), Object.assign(i => 'main', { cap: 'acc' }), 'b');
  }
  for (const z of S.ribs || []) { const at = section(S, z), g = k => ring([0, ...at.map(p => [p[0] * k, 3.3 + (p[1] - 3.3) * (k + .008)])]); const q = (k, zz) => g(k).map(p => V(p.x, p.y, zz)); loft(hull, [q(1, z - .17), q(1.022, z - .13), q(1.022, z + .13), q(1, z + .17)], all('trim')); }
  G.userData = { hull, inside, glass: area(W.hole), bow: ez, half: hip + 2.5 };
  return G;
}

/* ---------- does it clear the rooms? ---------- */
function section(S, z) { const H = S.hull; let i = 0; while (i < H.length - 2 && z > H[i + 1][0]) i++; const a = H[i], b = H[i + 1], t = (z - a[0]) / (b[0] - a[0]); return a.slice(1).map((p, k) => p.map((v, j) => v + (b[k + 1][j] - v) * t)); }
/* the cavities in jerry_rig_exterior.tscn: rooms, bridge, and the raised ceiling over the bridge ladder */
function needs(z) { const o = []; if (z >= -7.2 && z <= 12.2) o.push([7.2, -.55], [7.2, 7.05]); if (z <= -7 && z >= -14.4) o.push([5.2, -.55], [5.2, 3.55]); if (z <= -7.1 && z >= -11.41) o.push([3.42, z >= -8.705 ? 6.72 : 6.72 - (-8.705 - z) / 2.705 * 3.32]); return o; }
function clearance(id) { /* smallest distance from a cavity corner to the hull; negative = the hull cuts into a room */
  let best = 9; for (let z = -14.4; z <= 12.2; z += .05) { const h = section(SHAPES[id], z), P = [[0, h[0][1]], ...h, [0, h.at(-1)[1]]];
    const inside = q => { let on = false; for (let i = 0, j = P.length - 1; i < P.length; j = i++) if ((P[i][1] > q[1]) !== (P[j][1] > q[1]) && q[0] < (P[j][0] - P[i][0]) * (q[1] - P[i][1]) / (P[j][1] - P[i][1]) + P[i][0]) on = !on; return on; };
    /* the cavity sides too, so a notch in the hull can't dip in between two corners */
    for (const c of needs(z)) for (let y = -.55; y <= c[1] + 1e-6; y += .2) { const q = [c[0], Math.min(y, c[1])]; let d = 9; for (let i = 0; i < P.length - 1; i++) { const [a, b] = [P[i], P[i + 1]], ex = b[0] - a[0], ey = b[1] - a[1], L = ex * ex + ey * ey; if (L < 1e-9) continue; const t = Math.max(0, Math.min(1, ((q[0] - a[0]) * ex + (q[1] - a[1]) * ey) / L)); d = Math.min(d, Math.hypot(q[0] - a[0] - t * ex, q[1] - a[1] - t * ey)); } best = Math.min(best, inside(q) ? d : -d); }
    for (const c of needs(z)) if (!inside([c[0], c[1]])) best = Math.min(best, -.01); } return best; }
return { SHAPES, PAINT, NAMES, WINS, M, build, paint, clearance, section, IN };
})();
