// Fondo de la portada: una línea de 115 kV que cruza un valle con niebla
// y termina al pie de una montaña nevada. La cámara recorre la escena al bajar
// y cada capítulo de la página tiene su propia toma (luz, niebla, nubes).
import * as THREE from './vendor/three.module.min.js';
import { RoomEnvironment } from './vendor/RoomEnvironment.js';
import { mergeGeometries } from './vendor/BufferGeometryUtils.js';

const CLARO = 70;
const N_TORRES = 6;

// ---------- Tomas: una por capítulo ----------
// pos y mira: cámara; cielo: [arriba, horizonte, resplandor]; niebla: [color, cerca, lejos]
const TOMAS = [
  { // 0 · Portada: amanecer azul, la cumbre encendida y rayos de luz
    pos: [-18, 12, 125], mira: [-250, 80, -900], fov: 40,
    cielo: ['#08101F', '#2E3F60', '#F2C9A0'], niebla: ['#2E3F60', 160, 2500],
    sol: ['#FFD4A8', 2.3], hemi: ['#9FB3D9', '#141A26', .55], rayos: .95, nubes: 0, bruma: .45, polvo: .35, pulsos: .25 },
  { // 1 · El sistema: niebla crema, todo se vuelve suave
    pos: [-8, 64, 190], mira: [-190, 24, -760], fov: 42,
    cielo: ['#DCD8CF', '#F1EDE5', '#FFFFFF'], niebla: ['#ECE8E0', 30, 1250],
    sol: ['#FFFFFF', 1.5], hemi: ['#FFFFFF', '#B8B2A6', 1.15], rayos: 0, nubes: 0, bruma: 1, polvo: .15, pulsos: 0 },
  { // 2 · Generación: al pie de la primera torre, mirando hacia arriba
    pos: [-16, 3.5, 24], mira: [3, 30, -12], fov: 52,
    cielo: ['#9DA6B2', '#CBD0D6', '#FFFFFF'], niebla: ['#C9CED4', 25, 900],
    sol: ['#FFFFFF', 1.7], hemi: ['#E8EDF3', '#7E858F', 1], rayos: 0, nubes: 0, bruma: .8, polvo: .25, pulsos: 0 },
  { // 3 · Transmisión: sobre un mar de nubes, solo asoman las puntas de las torres
    pos: [46, 60, 90], mira: [-14, 24, -420], fov: 40,
    cielo: ['#323944', '#8B929B', '#E6E1D8'], niebla: ['#8B929B', 120, 1900],
    sol: ['#F3EFE8', 1.5], hemi: ['#C9D0D9', '#3A4049', .8], rayos: .15, nubes: 1, bruma: 0, polvo: 0, pulsos: 0 },
  { // 4 · Subestación: de cerca, la cadena de aisladores de vidrio
    pos: [16.5, 23.4, -50], mira: [8.4, 22.4, -70], fov: 34,
    cielo: ['#141B28', '#46546B', '#BFD8FF'], niebla: ['#3E4B60', 30, 900],
    sol: ['#DCE8FF', 2.1], hemi: ['#9FB3D9', '#10141C', .6], rayos: 0, nubes: 0, bruma: .25, polvo: .3, pulsos: .4 },
  { // 5 · Cálculo: de noche, la energía corre por los conductores
    pos: [-34, 19, 24], mira: [6, 22, -260], fov: 42,
    cielo: ['#04060B', '#121A2A', '#7FA8FF'], niebla: ['#121A2A', 60, 1300],
    sol: ['#8FA8D8', .7], hemi: ['#5A6B8C', '#05070B', .35], rayos: .45, nubes: 0, bruma: .2, polvo: .5, pulsos: 1 },
  { // 6 · Temas: de noche, alejándose
    pos: [-46, 95, 170], mira: [4, 22, -420], fov: 44,
    cielo: ['#04060B', '#101726', '#7FA8FF'], niebla: ['#101726', 90, 1600],
    sol: ['#8FA8D8', .6], hemi: ['#5A6B8C', '#05070B', .3], rayos: .35, nubes: 0, bruma: .1, polvo: .3, pulsos: .8 },
  { // 7 · Cierre: vuelve el amanecer, ahora desde lo alto
    pos: [6, 44, 220], mira: [36, 96, -1000], fov: 40,
    cielo: ['#0A1324', '#3A4B6C', '#F5CFA6'], niebla: ['#3A4B6C', 180, 2600],
    sol: ['#FFD4A8', 2.4], hemi: ['#9FB3D9', '#141A26', .6], rayos: 1, nubes: .35, bruma: .3, polvo: .3, pulsos: .3 }
];
export const NUM_TOMAS = TOMAS.length;

// ---------- Ruido para el terreno ----------
function hash(x, y) {
  const s = Math.sin(x * 127.1 + y * 311.7) * 43758.5453;
  return s - Math.floor(s);
}
function ruido(x, y) {
  const ix = Math.floor(x), iy = Math.floor(y), fx = x - ix, fy = y - iy;
  const u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy);
  const a = hash(ix, iy), b = hash(ix + 1, iy), c = hash(ix, iy + 1), d = hash(ix + 1, iy + 1);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}
function fbm(x, y, oct = 5) {
  let s = 0, a = .5, f = 1;
  for (let i = 0; i < oct; i++) { s += a * ruido(x * f, y * f); f *= 2.03; a *= .5; }
  return s;
}
function cresta(x, y, oct = 5) {
  let s = 0, a = .5, f = 1;
  for (let i = 0; i < oct; i++) { s += a * (1 - Math.abs(ruido(x * f, y * f) * 2 - 1)); f *= 2.1; a *= .5; }
  return s;
}

function texturaNube(semilla) {
  const c = document.createElement('canvas');
  c.width = c.height = 256;
  const g = c.getContext('2d');
  let r = semilla;
  const azar = () => (r = (r * 9301 + 49297) % 233280) / 233280;
  for (let i = 0; i < 46; i++) {
    const ang = azar() * Math.PI * 2, dist = Math.pow(azar(), .7) * 70;
    const x = 128 + Math.cos(ang) * dist * 1.25, y = 136 + Math.sin(ang) * dist * .62;
    const rad = 26 + azar() * 46;
    const gr = g.createRadialGradient(x, y, 0, x, y, rad);
    gr.addColorStop(0, 'rgba(255,255,255,.34)');
    gr.addColorStop(.6, 'rgba(255,255,255,.12)');
    gr.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = gr;
    g.beginPath(); g.arc(x, y, rad, 0, Math.PI * 2); g.fill();
  }
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  return t;
}
function texturaRayo() {
  const c = document.createElement('canvas');
  c.width = 64; c.height = 512;
  const g = c.getContext('2d');
  const v = g.createLinearGradient(0, 0, 0, 512);
  v.addColorStop(0, 'rgba(255,255,255,0)');
  v.addColorStop(.55, 'rgba(255,255,255,.35)');
  v.addColorStop(.92, 'rgba(255,255,255,1)');
  v.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = v; g.fillRect(0, 0, 64, 512);
  g.globalCompositeOperation = 'destination-in';
  const h = g.createLinearGradient(0, 0, 64, 0);
  h.addColorStop(0, 'rgba(0,0,0,0)'); h.addColorStop(.5, 'rgba(0,0,0,1)'); h.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = h; g.fillRect(0, 0, 64, 512);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

const hex3 = h => { const n = parseInt(h.slice(1), 16); return new THREE.Vector3((n >> 16 & 255) / 255, (n >> 8 & 255) / 255, (n & 255) / 255); };

export function montarPaisaje(lienzo) {
  let renderer;
  try {
    renderer = new THREE.WebGLRenderer({ canvas: lienzo, antialias: true, powerPreference: 'high-performance' });
  } catch (e) { return null; }
  if (!renderer.getContext()) return null;
  renderer.toneMapping = THREE.NoToneMapping;
  renderer.outputColorSpace = THREE.SRGBColorSpace;

  const escena = new THREE.Scene();
  escena.fog = new THREE.Fog('#2E3F60', 160, 2500);
  const pmrem = new THREE.PMREMGenerator(renderer);
  escena.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
  const camara = new THREE.PerspectiveCamera(40, 1, 0.4, 7000);

  const hemi = new THREE.HemisphereLight('#9FB3D9', '#141A26', .55);
  const sol = new THREE.DirectionalLight('#FFD4A8', 2.3);
  sol.position.set(420, 260, -120);
  escena.add(hemi, sol);

  // ---------- Cielo ----------
  const uCielo = { arriba: { value: hex3('#08101F') }, horizonte: { value: hex3('#2E3F60') }, brillo: { value: hex3('#F2C9A0') }, dirBrillo: { value: new THREE.Vector3(.35, .12, -1).normalize() } };
  const cielo = new THREE.Mesh(new THREE.SphereGeometry(5000, 48, 24), new THREE.ShaderMaterial({
    uniforms: uCielo, side: THREE.BackSide, depthWrite: false, fog: false,
    vertexShader: 'varying vec3 vDir; void main(){ vDir = normalize(position); gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.0); }',
    fragmentShader: `varying vec3 vDir; uniform vec3 arriba; uniform vec3 horizonte; uniform vec3 brillo; uniform vec3 dirBrillo;
      void main(){ float h = clamp(vDir.y, -0.2, 1.0);
        vec3 c = mix(horizonte, arriba, smoothstep(-0.02, 0.55, h));
        float g = max(dot(normalize(vDir), dirBrillo), 0.0);
        c += brillo * (pow(g, 18.0) * 0.55 + pow(g, 3.0) * 0.12) * smoothstep(-0.1, 0.25, h + 0.1);
        gl_FragColor = vec4(c, 1.0); }`
  }));
  cielo.renderOrder = -10;
  escena.add(cielo);

  // ---------- Montañas ----------
  function cordillera(anchoM, prof, cx, cz, alto, semilla, pico) {
    const g = new THREE.PlaneGeometry(anchoM, prof, 220, 70);
    g.rotateX(-Math.PI / 2);
    const p = g.attributes.position, col = [];
    const roca = new THREE.Color('#353B47'), roca2 = new THREE.Color('#4A505B'), nieve = new THREE.Color('#F4F1EA');
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i) + cx, z = p.getZ(i) + cz;
      let y = (cresta(x * .0028 + semilla, z * .0028) * .75 + fbm(x * .006, z * .006 + semilla) * .4) * alto;
      if (pico) {
        const dx = (x - pico[0]) / pico[2], dz = (z - pico[1]) / (pico[2] * .9);
        y += pico[3] * Math.exp(-(dx * dx + dz * dz)) * (.75 + .35 * cresta(x * .012, z * .012));
      }
      y *= Math.pow(Math.min(1, Math.max(0, (prof / 2 - p.getZ(i)) / (prof * .35))), 1.4);   // baja a cero hacia el frente
      p.setY(i, y);
      const n = fbm(x * .02, z * .02);
      const limite = alto * .95 + (pico ? 40 : 0) + n * 60;
      const c = y > limite ? nieve.clone().lerp(roca2, Math.max(0, .35 - (y - limite) / 120)) : roca.clone().lerp(roca2, n);
      col.push(c.r, c.g, c.b);
    }
    g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
    g.computeVertexNormals();
    const m = new THREE.Mesh(g, new THREE.MeshStandardMaterial({ vertexColors: true, flatShading: true, roughness: .92, metalness: 0 }));
    m.position.set(cx, 0, cz);
    escena.add(m);
  }
  cordillera(4200, 900, 0, -1250, 170, 3.1, [60, -1250, 190, 360]);
  cordillera(5200, 700, -300, -1900, 260, 7.7, null);

  // ---------- Suelo del valle ----------
  const geoSuelo = new THREE.PlaneGeometry(5000, 1700, 160, 60);
  geoSuelo.rotateX(-Math.PI / 2);
  { const p = geoSuelo.attributes.position;
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), z = p.getZ(i) - 250;
      const lejos = Math.min(1, Math.abs(x) / 900);
      p.setY(i, (fbm(x * .008, z * .008) - .45) * 10 + lejos * lejos * 60 * fbm(x * .003 + 9, z * .003));
    }
    geoSuelo.computeVertexNormals(); }
  const suelo = new THREE.Mesh(geoSuelo, new THREE.MeshStandardMaterial({ color: '#2B3038', roughness: 1, metalness: 0, flatShading: true }));
  suelo.position.set(0, -1.5, -250);
  escena.add(suelo);

  // ---------- Torres de celosía (doble circuito) ----------
  const piezas = [];
  const eje = new THREE.Vector3(0, 0, 1);
  function viga(a, b, grueso) {
    const dir = new THREE.Vector3().subVectors(b, a);
    const g = new THREE.BoxGeometry(grueso, grueso, dir.length());
    g.applyMatrix4(new THREE.Matrix4().compose(new THREE.Vector3().addVectors(a, b).multiplyScalar(.5),
      new THREE.Quaternion().setFromUnitVectors(eje, dir.normalize()), new THREE.Vector3(1, 1, 1)));
    piezas.push(g);
  }
  const V = (x, y, z) => new THREE.Vector3(x, y, z);
  const ancho = y => y <= 30 ? 4.6 - (4.6 - 1.25) * (y / 30) : 1.25;
  const niveles = [0, 4.5, 9, 13, 16.5, 19.5, 22, 24.5, 27, 30, 33];
  const esquinas = y => { const w = ancho(y); return [V(-w, y, -w), V(w, y, -w), V(w, y, w), V(-w, y, w)]; };
  for (let i = 0; i < niveles.length - 1; i++) {
    const a = esquinas(niveles[i]), b = esquinas(niveles[i + 1]);
    for (let k = 0; k < 4; k++) {
      const k2 = (k + 1) % 4;
      viga(a[k], b[k], .34); viga(b[k], b[k2], .16); viga(a[k], b[k2], .12); viga(a[k2], b[k], .12);
    }
  }
  const puntas = [];
  for (const [y, L] of [[19.5, 7.2], [24.5, 8.4], [30, 7.2]]) {
    const w = ancho(y);
    for (const s of [-1, 1]) {
      const punta = V(s * L, y, 0);
      viga(V(s * w, y, -w), punta, .2); viga(V(s * w, y, w), punta, .2);
      viga(V(s * w, y + 2.6, 0), punta, .16); viga(V(s * w, y + 2.6, -w * .9), V(s * w, y, w), .1);
      for (let f = .33; f < .9; f += .33) viga(V(s * (w + (L - w) * f), y, 0), V(s * (w + (L - w) * f), y + 2.6 * (1 - f), 0), .1);
      puntas.push(punta);
    }
  }
  const guardas = [V(-2.4, 36, 0), V(2.4, 36, 0)];
  const tope = esquinas(33);
  for (const g of guardas) {
    const s = Math.sign(g.x);
    viga(tope.find(p => Math.sign(p.x) === s && p.z < 0), g, .18);
    viga(tope.find(p => Math.sign(p.x) === s && p.z > 0), g, .18);
  }
  const geoTorre = mergeGeometries(piezas);

  const perfil = [[.06, .07], [.2, .05], [.38, -.02], [.42, -.07], [.3, -.1], [.14, -.12], [.06, -.1]].map(([x, y]) => new THREE.Vector2(x, y));
  const LARGO_CADENA = 2.9, discos = [], herrajes = [];
  for (const p of puntas) {
    for (let d = 0; d < 5; d++) { const g = new THREE.LatheGeometry(perfil, 32); g.translate(p.x, p.y - .55 - d * .42, p.z); discos.push(g); }
    const v = new THREE.CylinderGeometry(.05, .05, LARGO_CADENA, 8); v.translate(p.x, p.y - LARGO_CADENA / 2, p.z); herrajes.push(v);
  }
  const acero = new THREE.MeshStandardMaterial({ color: '#B9C0C8', metalness: .55, roughness: .42, envMapIntensity: 1 });
  const vidrio = new THREE.MeshPhysicalMaterial({ color: '#A9D8E6', metalness: 0, roughness: .05, clearcoat: 1, clearcoatRoughness: .03, transparent: true, opacity: .9, envMapIntensity: 1.8 });
  const aluminio = new THREE.MeshStandardMaterial({ color: '#8C949E', metalness: .6, roughness: .45 });
  const geoDiscos = mergeGeometries(discos), geoHerrajes = mergeGeometries(herrajes);
  const torres = [];
  for (let i = 0; i < N_TORRES; i++) {
    const t = new THREE.Group();
    t.add(new THREE.Mesh(geoTorre, acero), new THREE.Mesh(geoDiscos, vidrio), new THREE.Mesh(geoHerrajes, acero));
    t.position.z = -i * CLARO;
    escena.add(t); torres.push(t);
  }

  // Conductores
  const amarres = puntas.map(p => V(p.x, p.y - LARGO_CADENA, 0));
  const tubos = [], rutas = amarres.map(() => []);
  const catenaria = (a, b, fl, m = 24) => Array.from({ length: m + 1 }, (_, s) => { const t = s / m; return new THREE.Vector3().lerpVectors(a, b, t).add(V(0, -fl * 4 * t * (1 - t), 0)); });
  const paradas = [CLARO * 2.2, ...torres.map(t => t.position.z), -(N_TORRES - 1) * CLARO - CLARO * 1.6];
  for (let i = 0; i < paradas.length - 1; i++) {
    amarres.forEach((a, k) => {
      const pts = catenaria(V(a.x, a.y, paradas[i]), V(a.x, a.y, paradas[i + 1]), 5.2);
      tubos.push(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 40, .09, 6));
      rutas[k].push(...(i ? pts.slice(1) : pts));
    });
    guardas.forEach(g => tubos.push(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(catenaria(V(g.x, g.y, paradas[i]), V(g.x, g.y, paradas[i + 1]), 3.6)), 40, .06, 6)));
  }
  escena.add(new THREE.Mesh(mergeGeometries(tubos), aluminio));

  // Pulsos de energía en las seis fases
  const matPulso = new THREE.MeshBasicMaterial({ color: '#CFE4FF', transparent: true, opacity: 0, fog: false });
  const matHalo = new THREE.SpriteMaterial({ map: (() => { const c = document.createElement('canvas'); c.width = c.height = 64; const g = c.getContext('2d'); const r = g.createRadialGradient(32, 32, 0, 32, 32, 32); r.addColorStop(0, 'rgba(255,255,255,1)'); r.addColorStop(.3, 'rgba(190,215,255,.5)'); r.addColorStop(1, 'rgba(190,215,255,0)'); g.fillStyle = r; g.fillRect(0, 0, 64, 64); const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t; })(), transparent: true, opacity: 0, depthWrite: false, blending: THREE.AdditiveBlending, fog: false });
  const pulsos = rutas.flatMap((ruta, k) => [0, .5].map(f => {
    const m = new THREE.Mesh(new THREE.SphereGeometry(.22, 12, 8), matPulso);
    const h = new THREE.Sprite(matHalo); h.scale.set(3.2, 3.2, 1); m.add(h);
    escena.add(m);
    return { ruta, m, fase: (k * .17 + f) % 1 };
  }));
  const enRuta = (ruta, u) => { const f = u * (ruta.length - 1), i = Math.floor(f); return new THREE.Vector3().lerpVectors(ruta[i], ruta[Math.min(i + 1, ruta.length - 1)], f - i); };

  // ---------- Nubes y bruma ----------
  let semilla = 11;
  const azar = () => (semilla = (semilla * 9301 + 49297) % 233280) / 233280;
  const texNubes = [1, 2, 3, 4].map(n => texturaNube(n * 977));
  const matNubes = texNubes.map(t => new THREE.SpriteMaterial({ map: t, transparent: true, depthWrite: false, opacity: 0, color: '#FFFFFF' }));
  const matBruma = texNubes.map(t => new THREE.SpriteMaterial({ map: t, transparent: true, depthWrite: false, opacity: 0, color: '#FFFFFF' }));
  const nubes = [], brumas = [];
  for (let i = 0; i < 150; i++) {
    const s = new THREE.Sprite(matNubes[i % 4]);
    const sc = 110 + azar() * 190;
    s.scale.set(sc * 1.6, sc * .7, 1);
    s.position.set((azar() - .5) * 1500, 14 + azar() * 12, 240 - azar() * 1150);
    escena.add(s); nubes.push({ s, x: s.position.x, v: 2 + azar() * 3 });
  }
  for (let i = 0; i < 70; i++) {
    const s = new THREE.Sprite(matBruma[i % 4]);
    const sc = 70 + azar() * 130;
    s.scale.set(sc * 1.8, sc * .5, 1);
    s.position.set((azar() - .5) * 900, 1 + azar() * 7, 160 - azar() * 900);
    escena.add(s); brumas.push({ s, x: s.position.x, v: 1 + azar() * 2 });
  }

  // ---------- Rayos de luz sobre la cumbre ----------
  const texR = texturaRayo();
  const rayos = [[-40, 26, 1], [42, 40, .8], [10, 14, 1.15], [96, 22, .55], [-110, 18, .5]].map(([x, w, f]) => {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(w, 1700), new THREE.MeshBasicMaterial({ map: texR, transparent: true, opacity: 0, blending: THREE.AdditiveBlending, depthWrite: false, fog: false, color: '#BFD3FF' }));
    m.position.set(x + 60, 700, -1500);
    escena.add(m);
    return { m, f, fase: azar() * 6 };
  });

  // ---------- Partículas finas en el aire ----------
  const N_POLVO = 900, pos = new Float32Array(N_POLVO * 3);
  for (let i = 0; i < N_POLVO; i++) { pos[i * 3] = (azar() - .5) * 260; pos[i * 3 + 1] = azar() * 90; pos[i * 3 + 2] = 200 - azar() * 520; }
  const geoPolvo = new THREE.BufferGeometry();
  geoPolvo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  const matPolvo = new THREE.PointsMaterial({ color: '#FFFFFF', size: .28, transparent: true, opacity: 0, depthWrite: false, sizeAttenuation: true });
  const polvo = new THREE.Points(geoPolvo, matPolvo);
  escena.add(polvo);

  // ---------- Interpolar entre tomas ----------
  const cA = new THREE.Color(), cB = new THREE.Color();
  const mezclaHex = (a, b, t) => cA.set(a).lerp(cB.set(b), t).getHexString();
  const lerp = (a, b, t) => a + (b - a) * t;
  const lerp3 = (a, b, t) => a.map((v, i) => lerp(v, b[i], t));
  function toma(f) {
    const i = Math.max(0, Math.min(TOMAS.length - 1, Math.floor(f)));
    const j = Math.min(TOMAS.length - 1, i + 1);
    const t0 = Math.max(0, Math.min(1, f - i)), t = t0 * t0 * (3 - 2 * t0);
    const A = TOMAS[i], B = TOMAS[j];
    return {
      pos: lerp3(A.pos, B.pos, t), mira: lerp3(A.mira, B.mira, t), fov: lerp(A.fov, B.fov, t),
      cielo: [0, 1, 2].map(k => '#' + mezclaHex(A.cielo[k], B.cielo[k], t)),
      niebla: ['#' + mezclaHex(A.niebla[0], B.niebla[0], t), lerp(A.niebla[1], B.niebla[1], t), lerp(A.niebla[2], B.niebla[2], t)],
      sol: ['#' + mezclaHex(A.sol[0], B.sol[0], t), lerp(A.sol[1], B.sol[1], t)],
      hemi: ['#' + mezclaHex(A.hemi[0], B.hemi[0], t), '#' + mezclaHex(A.hemi[1], B.hemi[1], t), lerp(A.hemi[2], B.hemi[2], t)],
      rayos: lerp(A.rayos, B.rayos, t), nubes: lerp(A.nubes, B.nubes, t), bruma: lerp(A.bruma, B.bruma, t),
      polvo: lerp(A.polvo, B.polvo, t), pulsos: lerp(A.pulsos, B.pulsos, t)
    };
  }

  // ---------- Bucle ----------
  let anchoL = 1, altoL = 1, objetivo = 0, actual = 0, t = 0, visible = true;
  const mover = !matchMedia('(prefers-reduced-motion: reduce)').matches;
  const reloj = new THREE.Clock();
  const mira = new THREE.Vector3();
  let ratonX = 0, ratonY = 0, rx = 0, ry = 0;
  if (mover) addEventListener('pointermove', e => { ratonX = e.clientX / innerWidth - .5; ratonY = e.clientY / innerHeight - .5; }, { passive: true });

  function medir() {
    anchoL = Math.max(1, innerWidth); altoL = Math.max(1, innerHeight);
    renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 1.5));
    renderer.setSize(anchoL, altoL, false);
    camara.aspect = anchoL / altoL;
  }

  function cuadro() {
    const dt = Math.min(reloj.getDelta(), .05);
    if (mover) t += dt;
    actual += (objetivo - actual) * (mover ? Math.min(1, dt * 3.2) : 1);
    rx += (ratonX - rx) * Math.min(1, dt * 2); ry += (ratonY - ry) * Math.min(1, dt * 2);
    const k = toma(actual);
    const estrecho = camara.aspect < .85;

    camara.fov = k.fov * (estrecho ? 1.38 : 1);
    camara.position.set(k.pos[0] + Math.sin(t * .18) * .8 + rx * 2.5, k.pos[1] + Math.sin(t * .27) * .35 - ry * 1.2, k.pos[2]);
    mira.set(k.mira[0] + rx * 6, k.mira[1] - ry * 3, k.mira[2]);
    camara.lookAt(mira);
    camara.updateProjectionMatrix();

    uCielo.arriba.value.copy(hex3(k.cielo[0])); uCielo.horizonte.value.copy(hex3(k.cielo[1])); uCielo.brillo.value.copy(hex3(k.cielo[2]));
    escena.fog.color.set(k.niebla[0]); escena.fog.near = k.niebla[1]; escena.fog.far = k.niebla[2];
    sol.color.set(k.sol[0]); sol.intensity = k.sol[1];
    hemi.color.set(k.hemi[0]); hemi.groundColor.set(k.hemi[1]); hemi.intensity = k.hemi[2];

    matNubes.forEach(m => { m.opacity = k.nubes * .95; m.color.set(k.niebla[0]).lerp(cB.set('#FFFFFF'), .55); });
    matBruma.forEach(m => { m.opacity = k.bruma * .55; m.color.set(k.niebla[0]).lerp(cB.set('#FFFFFF'), .35); });
    for (const n of nubes) n.s.position.x = n.x + ((t * n.v) % 300) - 150;
    for (const n of brumas) n.s.position.x = n.x + Math.sin(t * .05 * n.v) * 40;
    for (const r of rayos) r.m.material.opacity = k.rayos * r.f * (.34 + .12 * Math.sin(t * .5 + r.fase));
    matPolvo.opacity = k.polvo * .55;
    polvo.position.y = -((t * 1.2) % 30);
    polvo.position.z = camara.position.z - 40;
    matPulso.opacity = k.pulsos; matHalo.opacity = k.pulsos * .9;
    for (const p of pulsos) p.m.position.copy(enRuta(p.ruta, (t * .03 + p.fase) % 1));

    if (visible) renderer.render(escena, camara);
    requestAnimationFrame(cuadro);
  }

  medir();
  addEventListener('resize', medir);
  document.addEventListener('visibilitychange', () => { visible = !document.hidden; });
  requestAnimationFrame(cuadro);
  return { fijar(f) { objetivo = f; } };
}
