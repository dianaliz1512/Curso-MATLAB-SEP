// Escena de la portada: una línea de transmisión con torres de celosía,
// cadenas de aisladores de vidrio, conductores con su catenaria y cable de guarda.
// Al bajar, la cámara avanza a lo largo de la línea.
import * as THREE from './vendor/three.module.min.js';
import { RoomEnvironment } from './vendor/RoomEnvironment.js';
import { mergeGeometries } from './vendor/BufferGeometryUtils.js';

const CLARO = 70;          // separación entre torres en la escena
const N_TORRES = 6;
const HORIZONTE = '#F0937F';

export function montarEscena(lienzo, { alCambiarTorre } = {}) {
  let renderer;
  try {
    renderer = new THREE.WebGLRenderer({ canvas: lienzo, antialias: true, alpha: true, powerPreference: 'high-performance' });
  } catch (e) { return null; }
  if (!renderer.getContext()) return null;

  renderer.setClearColor(0x000000, 0);
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.1;
  renderer.outputColorSpace = THREE.SRGBColorSpace;

  const escena = new THREE.Scene();
  escena.fog = new THREE.Fog(HORIZONTE, 90, 430);
  const pmrem = new THREE.PMREMGenerator(renderer);
  escena.environment = pmrem.fromScene(new RoomEnvironment(), 0.03).texture;

  const camara = new THREE.PerspectiveCamera(38, 1, 0.5, 900);

  escena.add(new THREE.HemisphereLight('#D8CCFF', '#3A2A66', 1.05));
  const sol = new THREE.DirectionalLight('#FFC9A8', 2.4);
  sol.position.set(60, 120, 40);
  escena.add(sol);

  // Materiales
  const acero = new THREE.MeshStandardMaterial({ color: '#C9D1DA', metalness: 0.92, roughness: 0.28, envMapIntensity: 1.3 });
  const vidrio = new THREE.MeshPhysicalMaterial({ color: '#9FE8FF', metalness: 0, roughness: 0.06, clearcoat: 1, clearcoatRoughness: 0.04, transparent: true, opacity: 0.88, envMapIntensity: 1.6 });
  const aluminio = new THREE.MeshStandardMaterial({ color: '#8E99A6', metalness: 0.85, roughness: 0.38 });
  const brillo = new THREE.MeshBasicMaterial({ color: '#7FE8FF', toneMapped: false });

  // ---------- Torre de celosía (doble circuito) ----------
  const piezas = [];
  const eje = new THREE.Vector3(0, 0, 1);
  function viga(a, b, grueso) {
    const dir = new THREE.Vector3().subVectors(b, a);
    const largo = dir.length();
    const g = new THREE.BoxGeometry(grueso, grueso, largo);
    const m = new THREE.Matrix4().compose(
      new THREE.Vector3().addVectors(a, b).multiplyScalar(0.5),
      new THREE.Quaternion().setFromUnitVectors(eje, dir.normalize()),
      new THREE.Vector3(1, 1, 1));
    g.applyMatrix4(m);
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
      viga(a[k], b[k], 0.34);                      // montantes
      viga(b[k], b[k2], 0.16);                     // horizontales
      viga(a[k], b[k2], 0.12);                     // diagonales en X
      viga(a[k2], b[k], 0.12);
    }
  }
  // Crucetas: tres niveles por lado
  const crucetas = [[19.5, 7.2], [24.5, 8.4], [30, 7.2]];
  const puntas = [];
  for (const [y, L] of crucetas) {
    const w = ancho(y);
    for (const s of [-1, 1]) {
      const punta = V(s * L, y, 0);
      viga(V(s * w, y, -w), punta, 0.2);
      viga(V(s * w, y, w), punta, 0.2);
      viga(V(s * w, y + 2.6, 0), punta, 0.16);
      viga(V(s * w, y + 2.6, -w * 0.9), V(s * w, y, w), 0.1);
      for (let f = 0.33; f < 0.9; f += 0.33) {
        const p = V(s * (w + (L - w) * f), y, 0);
        viga(p, V(s * (w + (L - w) * f), y + 2.6 * (1 - f), 0), 0.1);
      }
      puntas.push(punta);
    }
  }
  // Picos del cable de guarda
  const guardas = [V(-2.4, 36, 0), V(2.4, 36, 0)];
  const tope = esquinas(33);
  for (const g of guardas) {
    const s = Math.sign(g.x);
    viga(tope.find(p => Math.sign(p.x) === s && p.z < 0), g, 0.18);
    viga(tope.find(p => Math.sign(p.x) === s && p.z > 0), g, 0.18);
  }
  const geoTorre = mergeGeometries(piezas);

  // Cadena de suspensión: 5 discos de vidrio con su herraje
  const perfil = [[0.06, 0.07], [0.2, 0.05], [0.38, -0.02], [0.42, -0.07], [0.3, -0.1], [0.14, -0.12], [0.06, -0.1]]
    .map(([x, y]) => new THREE.Vector2(x, y));
  const discos = [], herrajes = [];
  const LARGO_CADENA = 2.9;
  for (const p of puntas) {
    for (let d = 0; d < 5; d++) {
      const g = new THREE.LatheGeometry(perfil, 28);
      g.translate(p.x, p.y - 0.55 - d * 0.42, p.z);
      discos.push(g);
    }
    const varilla = new THREE.CylinderGeometry(0.05, 0.05, LARGO_CADENA, 8);
    varilla.translate(p.x, p.y - LARGO_CADENA / 2, p.z);
    herrajes.push(varilla);
  }
  const geoDiscos = mergeGeometries(discos);
  const geoHerrajes = mergeGeometries(herrajes);

  const torres = [];
  for (let i = 0; i < N_TORRES; i++) {
    const z = -i * CLARO;
    const t = new THREE.Group();
    t.add(new THREE.Mesh(geoTorre, acero), new THREE.Mesh(geoDiscos, vidrio), new THREE.Mesh(geoHerrajes, acero));
    t.position.z = z;
    escena.add(t);
    torres.push(t);
  }

  // ---------- Conductores con catenaria ----------
  const amarres = puntas.map(p => V(p.x, p.y - LARGO_CADENA, 0));
  const tubos = [];
  const rutas = amarres.map(() => []);
  function catenaria(a, b, flecha, muestras = 24) {
    const pts = [];
    for (let s = 0; s <= muestras; s++) {
      const t = s / muestras;
      pts.push(new THREE.Vector3().lerpVectors(a, b, t).add(V(0, -flecha * 4 * t * (1 - t), 0)));
    }
    return pts;
  }
  const zIni = CLARO * 0.9, zFin = -(N_TORRES - 1) * CLARO - CLARO * 1.6;
  const paradas = [zIni, ...torres.map(t => t.position.z), zFin];
  for (let i = 0; i < paradas.length - 1; i++) {
    amarres.forEach((a, k) => {
      const pts = catenaria(V(a.x, a.y, paradas[i]), V(a.x, a.y, paradas[i + 1]), 5.2);
      tubos.push(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 40, 0.09, 6));
      rutas[k].push(...(i ? pts.slice(1) : pts));
    });
    guardas.forEach(g => {
      const pts = catenaria(V(g.x, g.y, paradas[i]), V(g.x, g.y, paradas[i + 1]), 3.6);
      tubos.push(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 40, 0.06, 6));
    });
  }
  escena.add(new THREE.Mesh(mergeGeometries(tubos), aluminio));

  // Pulsos de energía que recorren las tres fases del lado derecho
  const fasesDer = amarres.map((a, k) => [a, k]).filter(([a]) => a.x > 0).map(([, k]) => rutas[k]);
  const pulsos = fasesDer.map((ruta, i) => {
    const m = new THREE.Mesh(new THREE.SphereGeometry(0.32, 16, 12), brillo);
    escena.add(m);
    return { ruta, m, fase: i / 3 };
  });
  function enRuta(ruta, u) {
    const f = u * (ruta.length - 1), i = Math.floor(f);
    return new THREE.Vector3().lerpVectors(ruta[i], ruta[Math.min(i + 1, ruta.length - 1)], f - i);
  }

  // ---------- Suelo con retícula ----------
  const suelo = new THREE.Mesh(new THREE.PlaneGeometry(2400, 2400), new THREE.MeshStandardMaterial({ color: '#3A2A62', roughness: 0.95, metalness: 0 }));
  suelo.rotation.x = -Math.PI / 2;
  suelo.position.y = -0.02;
  escena.add(suelo);
  const reticula = new THREE.GridHelper(2400, 240, '#8A7BFF', '#8A7BFF');
  reticula.material.transparent = true;
  reticula.material.opacity = 0.14;
  escena.add(reticula);

  // ---------- Cámara y animación ----------
  let ancho1 = 1, alto1 = 1, avance = 0, objetivo = 0, t = 0, visible = true, torreActual = -1;
  const mover = !matchMedia('(prefers-reduced-motion: reduce)').matches;
  const reloj = new THREE.Clock();
  const suave = x => x * x * (3 - 2 * x);

  function medir() {
    const r = lienzo.getBoundingClientRect();
    ancho1 = Math.max(1, r.width); alto1 = Math.max(1, r.height);
    renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 1.75));
    renderer.setSize(ancho1, alto1, false);
    camara.aspect = ancho1 / alto1;
    camara.updateProjectionMatrix();
  }

  function cuadro() {
    const dt = Math.min(reloj.getDelta(), 0.05);
    if (mover) t += dt;
    avance += (objetivo - avance) * Math.min(1, dt * 4);
    const p = suave(Math.min(1, Math.max(0, avance)));
    const lejos = camara.aspect < 0.9 ? 1.35 : 1;

    const z = 58 - p * (CLARO * 3.4);
    camara.position.set((34 - 12 * p) * lejos + Math.sin(t * 0.25) * 1.2, 9 + 10 * p + Math.sin(t * 0.4) * 0.4, z);
    camara.lookAt(-2 - 4 * p, 19 + 2 * p, z - 95);

    const n = Math.min(N_TORRES, Math.max(1, Math.round((58 - z) / CLARO) + 1));
    if (n !== torreActual) { torreActual = n; alCambiarTorre && alCambiarTorre(n); }

    for (const pu of pulsos) pu.m.position.copy(enRuta(pu.ruta, ((t * 0.035) + pu.fase) % 1));

    if (visible) renderer.render(escena, camara);
    requestAnimationFrame(cuadro);
  }

  medir();
  addEventListener('resize', medir);
  if ('IntersectionObserver' in window) new IntersectionObserver(es => { visible = es[0].isIntersecting; }).observe(lienzo);
  requestAnimationFrame(cuadro);

  return { fijarAvance(v) { objetivo = v; } };
}
