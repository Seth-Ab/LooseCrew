/* The viewer: SHIP (ship.js) is today's ship and its real rooms, HULL (hull.js) is the new outside. */
{
const T = self.THREE, SHIP = self.SHIP, H = self.HULL, $ = id => document.getElementById(id), V = (x, y, z) => new T.Vector3(x, y, z);
const START = { shape: 'hauler', win: 'cupola', paint: 'bone', name: 'stencil', wear: 50 }, S = { ...START, view: 'bow', now: false };
const OPT = { shape: H.SHAPES, win: H.WINS, paint: H.PAINT, name: H.NAMES };
try { const o = JSON.parse(localStorage.getItem('jr-exterior') || '{}'); for (const k in OPT) if (OPT[k][o[k]]) S[k] = o[k]; if (o.wear >= 0 && o.wear <= 100) S.wear = o.wear; } catch { }

const cv = $('view'); let R;
try { R = new T.WebGLRenderer({ canvas: cv, antialias: true }); } catch { $('msg').textContent = 'This page needs WebGL, which this browser has turned off.'; throw 0; }
R.outputEncoding = T.sRGBEncoding; R.toneMapping = T.ACESFilmicToneMapping; R.shadowMap.enabled = true; R.shadowMap.type = T.PCFSoftShadowMap; R.shadowMap.autoUpdate = false;
const scene = new T.Scene(), cam = new T.PerspectiveCamera(34, 1, .08, 900); scene.background = new T.Color('#0e1013');

/* ---------- light and sky ---------- */
const hemi = new T.HemisphereLight('#c9d3dc', '#55504a', .34), sun = new T.DirectionalLight('#fff0dc', 1.75), rim = new T.DirectionalLight('#a9c0d4', .65), lamp = new T.PointLight('#ffe2b8', 1.1, 11, 1.2), eng = [-3.6].map(x => { const l = new T.PointLight('#ffd9a0', .9, 7, 1.6); l.position.set(x, 1.7, 16.4); return l; });
sun.position.set(-30, 34, -26); rim.position.set(30, 8, 30); lamp.position.set(0, 2.5, -11); sun.castShadow = true; sun.shadow.mapSize.set(4096, 4096); sun.shadow.normalBias = .06; sun.shadow.bias = -.0004;
Object.assign(sun.shadow.camera, { left: -26, right: 26, top: 24, bottom: -24, near: 5, far: 110 }); scene.add(hemi, sun, rim, lamp, ...eng);
{ /* a soft studio sky for reflections */
  const e = new T.Scene(), b = (c, x, y, z, w, h) => { const m = new T.Mesh(new T.PlaneGeometry(w, h), new T.MeshBasicMaterial({ color: c, side: T.DoubleSide })); m.position.set(x, y, z); m.lookAt(0, 0, 0); e.add(m); };
  e.background = new T.Color('#1a1d20'); b('#fff3e0', -30, 30, -20, 36, 20); b('#7d8c96', 40, 4, 10, 40, 18); b('#8a7f70', 0, -40, 0, 80, 80); const p = new T.PMREMGenerator(R); scene.environment = p.fromScene(e, .03).texture;
}
let s = 5; const rnd = () => (s = s * 16807 % 2147483647) / 2147483647;
{ const p = []; for (let i = 0; i < 1400; i++) { const a = rnd() * 6.283, y = rnd() * 2 - 1, r = Math.sqrt(1 - y * y); p.push(400 * r * Math.cos(a), 400 * y, 400 * r * Math.sin(a)); } const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(p, 3)); scene.add(new T.Points(g, new T.PointsMaterial({ color: '#cfd3d6', size: 1.5, sizeAttenuation: false }))); }
{ /* a pale, banded planet, off the starboard bow and big enough to silhouette the ship */
  const c = document.createElement('canvas'); c.width = 8; c.height = 512; const x = c.getContext('2d'), k = ['#8f8a7e', '#a39c8c', '#7f7d75', '#b0a896', '#96907f', '#77766f']; for (let y = 0; y < 512;) { const h = 8 + rnd() * 46; x.fillStyle = k[rnd() * 6 | 0]; x.fillRect(0, y, 8, h); y += h; }
  const d = document.createElement('canvas'); d.width = 8; d.height = 512; const z = d.getContext('2d'); z.filter = 'blur(5px)'; z.drawImage(c, 0, 0); const t = new T.CanvasTexture(d); t.encoding = T.sRGBEncoding;
  const m = new T.Mesh(new T.SphereGeometry(120, 96, 64), new T.MeshStandardMaterial({ map: t, roughness: 1, color: '#8b919b', envMapIntensity: .1 })); m.position.set(170, -70, 215); m.rotation.z = .35; scene.add(m);
  const m2 = m.clone(); m2.scale.setScalar(.62); m2.position.set(46, -52, -235); scene.add(m2);
}

/* ---------- today's ship: outside for comparing, rooms for the see-through views ---------- */
scene.add(SHIP.root); const before = new Set(SHIP.root.children), bay = t => ({ t: t || '', hose: !!t, on: !!t });
SHIP.engine({ cells: 1, fuel: 120, cap: 120, carry: -1, bays: [bay('scrap'), bay(), bay(), bay()] }); const nozzles = new Set(SHIP.root.children.filter(o => !before.has(o) && o.userData.tag.deck === 'o'));
SHIP.gravity({ grease: 90, align: 90, coil: 90, on: true, failed: false }); SHIP.run(0, 0);
/* with a new window on, today's front wall on the bridge is cut away (all but the handrail) */
const cut = { value: 0 }; { const done = new Set(); SHIP.root.traverse(o => { const m = o.material; if (!m || done.has(m)) return; done.add(m); m.onBeforeCompile = q => { q.uniforms.uCut = cut; q.vertexShader = q.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vCut;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvCut=(modelMatrix*vec4(position,1.)).xyz;'); q.fragmentShader = q.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec3 vCut;uniform float uCut;').replace('#include <clipping_planes_fragment>', '#include <clipping_planes_fragment>\nif(uCut>.5&&vCut.z<-13.62&&vCut.z>-13.95&&vCut.y<2.99&&abs(vCut.x)<4.84&&abs(vCut.y-1.2)>.06)discard;'); }; m.needsUpdate = true; }); }

/* ---------- state ---------- */
let ship = null, dirty = 3; const ghost = () => S.view === 'main' || S.view === 'upper', seat = () => S.view === 'seat';
const gm = new T.MeshBasicMaterial({ color: '#c9d2d6', transparent: true, opacity: .045, side: T.DoubleSide, depthWrite: false }), gl = new T.LineBasicMaterial({ color: '#dfe3e0', transparent: true, opacity: .5 }); let shell = null;
function rebuild() {
  if (ship) { scene.remove(ship, shell); for (const g of [ship, shell]) g.traverse(o => o.geometry?.dispose()); }
  H.paint({ ...S, wear: S.wear / 100 }); ship = H.build(S); scene.add(ship); shell = new T.Group();
  ship.updateMatrixWorld(true); ship.userData.hull.traverse(o => { if (!o.isMesh || o.userData.decal) return; const m = new T.Mesh(o.geometry, gm), l = new T.LineSegments(new T.EdgesGeometry(o.geometry, 24), gl); for (const q of [m, l]) { q.matrixAutoUpdate = false; q.matrix.copy(o.matrixWorld); shell.add(q); } }); scene.add(shell); sync();
}
function sync() {
  const g = ghost(), i = seat(), now = S.now; cut.value = now ? 0 : 1;
  SHIP.show({ look: 'n', stage: 'd', view: g ? S.view : i ? 'in' : 'main', obs: true }); /* rooms */
  for (const o of SHIP.root.children) { const t = o.userData.tag; if (t.deck === 'o') o.visible = !g && !i && (nozzles.has(o) || (now && t.look !== 'g' && t.stage !== 'l')); else if (now && !g && !i) o.visible = false; if (t.deck === 'm' && o.geometry?.type === 'ShapeGeometry' && Math.abs(o.position.z + 13.775) < .01) o.visible = now && (g || i); }
  ship.visible = !now && !g; ship.userData.hull.visible = !g; shell.visible = g && !now; ship.userData.inside.visible = !now && !g;
  hemi.intensity = i ? .62 : g ? .8 : .34; H.M.glass.opacity = i ? .07 : .2; lamp.intensity = i ? .9 : g ? .3 : 1.1; sun.castShadow = !g; R.toneMappingExposure = i ? .8 : g ? .72 : .92;
  document.querySelectorAll('#versions button').forEach((b, k) => b.setAttribute('aria-pressed', !!k === now)); document.querySelectorAll('#views button').forEach(b => b.setAttribute('aria-pressed', b.dataset.v === S.view));
  R.shadowMap.needsUpdate = true; dirty = 3;
}

/* ---------- camera ---------- */
const VIEWS = { bow: ['Bow', -2.42, .2, 41, 0, 3, -1.5], side: ['Side', -1.571, .05, 46, 0, 3.4, -1.5], front: ['Front', -3.1416, .06, 33, 0, 2.6, -6], glass: ['Window', -2.72, .12, 15, 0, 2, -14.4], stern: ['Stern', -.62, .22, 42, 0, 3, 1.5], top: ['Above', -2.2, .95, 46, 0, 3, -1.5], seat: ['From the bridge', 0, 0, 0, 0, 1.86, -9.5], main: ['Main deck', -2.2, .8, 45, 0, 1, -1.5], upper: ['Crew deck', -2.2, .8, 45, 0, 3, -1.5] };
const c = { yaw: 0, pit: 0, d: 40, p: V(0, 0, 0) }, to = { yaw: 0, pit: 0, d: 40, p: V(0, 0, 0) }; let zoom = 1;
function go(v, snap) { const was = seat(); S.view = v; const [, y, p, d, ...t] = VIEWS[v]; Object.assign(to, { yaw: y, pit: p, d }); to.p.set(...t); zoom = 1; if (snap || was || seat() || matchMedia('(prefers-reduced-motion:reduce)').matches) { Object.assign(c, { yaw: y, pit: p, d }); c.p.copy(to.p); } sync(); }
const pts = new Map(); let pinch = 0;
cv.addEventListener('pointerdown', e => { cv.setPointerCapture(e.pointerId); pts.set(e.pointerId, [e.clientX, e.clientY]); pinch = 0; });
cv.addEventListener('pointermove', e => { const o = pts.get(e.pointerId); if (!o) return; const dx = e.clientX - o[0], dy = e.clientY - o[1]; pts.set(e.pointerId, [e.clientX, e.clientY]); if (pts.size > 1) { const [a, b] = [...pts.values()], q = Math.hypot(a[0] - b[0], a[1] - b[1]); if (pinch) scale(pinch / q); pinch = q; return; } turn(dx * .006, dy * .005); });
for (const e of ['pointerup', 'pointercancel']) cv.addEventListener(e, q => { pts.delete(q.pointerId); pinch = 0; });
const turn = (x, y) => { const k = seat() ? .5 : 1; to.yaw = c.yaw - x * k * (seat() ? -1 : 1); to.pit = Math.max(seat() ? -.7 : -.5, Math.min(seat() ? .7 : 1.5, c.pit + y * k * (seat() ? 1 : 1))); c.yaw = to.yaw; c.pit = to.pit; dirty = 2; }, scale = k => { zoom = Math.max(.3, Math.min(1.7, zoom * k)); dirty = 2; };
cv.addEventListener('wheel', e => { e.preventDefault(); scale(Math.exp(e.deltaY * .001)); }, { passive: false });
cv.addEventListener('keydown', e => { const k = { ArrowLeft: [-.1, 0], ArrowRight: [.1, 0], ArrowUp: [0, -.08], ArrowDown: [0, .08] }[e.key]; if (k) { e.preventDefault(); turn(...k); } if (e.key === '+' || e.key === '=') scale(.9); if (e.key === '-') scale(1.1); });
const ro = new ResizeObserver(() => { const b = cv.parentElement, w = b.clientWidth, h = b.clientHeight; if (!w || !h) return; R.setPixelRatio(Math.min(devicePixelRatio, 2)); R.setSize(w, h, false); cam.aspect = w / h; dirty = 3; }); ro.observe(cv.parentElement);
let last = 0;
function frame(t) {
  requestAnimationFrame(frame); const dt = Math.min(.05, (t - last) / 1000); last = t; const k = 1 - Math.exp(-dt * 7), gap = Math.abs(to.yaw - c.yaw) + Math.abs(to.pit - c.pit) + Math.abs(to.d - c.d) * .1 + to.p.distanceTo(c.p);
  if (gap > .002) { c.yaw += (to.yaw - c.yaw) * k; c.pit += (to.pit - c.pit) * k; c.d += (to.d - c.d) * k; c.p.lerp(to.p, k); dirty = Math.max(dirty, 1); }
  if (!dirty) return; dirty--;
  if (seat()) { cam.fov = Math.min(95, (cam.aspect < 1 ? 84 : 62) * zoom); cam.position.copy(c.p); cam.rotation.set(-c.pit, c.yaw, 0, 'YXZ'); }
  else { cam.fov = 34; const d = c.d * zoom * Math.max(1, 1.42 / cam.aspect); cam.position.set(c.p.x + d * Math.sin(c.yaw) * Math.cos(c.pit), c.p.y + d * Math.sin(c.pit), c.p.z + d * Math.cos(c.yaw) * Math.cos(c.pit)); cam.lookAt(c.p); }
  cam.updateProjectionMatrix(); R.render(scene, cam);
}

/* ---------- panel ---------- */
const FACE = { stencil: '400 16px "Saira Stencil One"', freight: '700 19px "Barlow Condensed"', wide: '400 13px Michroma', over: '700 19px "Barlow Condensed"' };
for (const k in OPT) { $('o-' + k).innerHTML = Object.entries(OPT[k]).map(([id, o]) => `<button data-id="${id}"${k === 'name' ? ` style='font:${FACE[id]}'` : ''}>${k === 'paint' ? `<i>${['main', 'top', 'dark', 'acc'].map(x => `<b style="background:${o[x]}"></b>`).join('')}</i>` : ''}${o.label}</button>`).join(''); $('o-' + k).addEventListener('click', e => { const b = e.target.closest('button'); if (b) { S[k] = b.dataset.id; S.now = false; if (k === 'win' && !['seat', 'glass', 'front'].includes(S.view)) go('glass'); if ((k === 'shape' || k === 'name' || k === 'paint') && ['seat', 'glass'].includes(S.view)) go(k === 'name' ? 'side' : 'bow'); change(); } }); }
$('versions').innerHTML = '<button>New exterior</button><button>Today</button>'; $('versions').addEventListener('click', e => { const i = [...$('versions').children].indexOf(e.target); if (i >= 0) { S.now = !!i; sync(); } });
$('views').innerHTML = Object.entries(VIEWS).map(([v, o]) => `<button data-v="${v}">${o[0]}</button>`).join(''); $('views').addEventListener('click', e => { if (e.target.dataset.v) go(e.target.dataset.v); });
$('wear').value = S.wear; $('wear').addEventListener('input', e => { S.wear = +e.target.value; S.now = false; H.paint({ ...S, wear: S.wear / 100 }); save(); sync(); });
const save = () => { try { localStorage.setItem('jr-exterior', JSON.stringify({ shape: S.shape, win: S.win, paint: S.paint, name: S.name, wear: S.wear })); } catch { } };
/* today: five 1.1 x 1.02 m panes with .24 m corners; hull from z -14.6 to 15.25 */
const OLD = { glass: 5 * (1.1 * 1.02 - 2 * .24 * .24), len: 29.9 };
function change() {
  rebuild(); save(); for (const k in OPT) { $('n-' + k).textContent = OPT[k][S[k]].note; for (const b of $('o-' + k).children) b.setAttribute('aria-pressed', b.dataset.id === S[k]); }
  const u = ship.userData, gap = H.clearance(S.shape), f = (n, d = 1) => n.toFixed(d);
  $('facts').innerHTML = `<dt></dt><dd class="old">Today</dd><dd>New</dd><dt>Bridge window, head-on</dt><dd class="old">${f(OLD.glass)} m²</dd><dd>${f(u.glass)} m²</dd><dt>Length</dt><dd class="old">${f(OLD.len)} m</dd><dd>${f(15.25 - u.bow)} m</dd><dt>Room space cut into</dt><dd class="old">None</dd><dd>${gap >= 0 ? 'None' : 'Yes, ' + f(-gap, 2) + ' m'}</dd><dt>Tightest gap, rooms to hull</dt><dd class="old"></dd><dd>${f(Math.max(0, gap) * 100, 0)} cm</dd>`;
}
$('copy').addEventListener('click', async e => { const t = 'Jerry-Rig exterior picks: ' + Object.entries({ shape: 'hull', win: 'window', paint: 'paint', name: 'name' }).map(([k, n]) => `${n} = ${OPT[k][S[k]].label}`).join(', ') + `, wear = ${S.wear}%.`; try { await navigator.clipboard.writeText(t); e.target.textContent = 'Copied'; } catch { e.target.textContent = t; } setTimeout(() => e.target.textContent = 'Copy my picks', 4000); });
change(); go('bow', true); $('msg').hidden = true; requestAnimationFrame(frame);
Promise.all(['16px "Saira Stencil One"', '700 16px "Barlow Condensed"', '600 16px "Barlow Condensed"', '16px Michroma', '900 16px Rubik'].map(f => document.fonts.load(f))).then(() => { SHIP.redo(); SHIP.status(false); H.paint({ ...S, wear: S.wear / 100 }); dirty = 3; }).catch(() => { });
self.JR = { S, go, change, sync, H };
}
