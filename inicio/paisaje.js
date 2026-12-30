// Fondo de la portada: la construcción de una línea de 115 kV que cruza un valle
// con bosque y llega a una subestación al pie de la montaña. Al bajar, la cámara
// baja entre nubes, ve el trazo desde arriba, sigue el montaje de las torres y el
// tendido del conductor, y termina de noche con la energía corriendo por la línea.
import * as THREE from './vendor/three.module.min.js';
import { RoomEnvironment } from './vendor/RoomEnvironment.js';
import { mergeGeometries } from './vendor/BufferGeometryUtils.js';

const CLARO = 115;
const N_TORRES = 4;
const FLECHA = 6;                                      // flecha dibujada a mitad del claro
const Z_FIN = -462;   // pórtico de llegada a la subestación
const Z_SUB = -535;                                    // centro de la subestación

// ---------- Tomas: una por capítulo, en el orden de las secciones de index.html ----------
const T = Object.fromEntries(['inicio', 'viaje', 'matlab', 'torre', 'aislamiento', 'flecha', 'linea', 'subestacion', 'barras', 'esfera', 'proteccion', 'calculo', 'diseno', 'temas', 'cierre'].map((n, i) => [n, i]));
// pos y mira: cámara; cielo: [arriba, horizonte, resplandor]; niebla: [color, cerca, lejos]
// obra: avance de la construcción (0 = solo cimentaciones, 1 = línea terminada); luces: reflectores de obra
// dx: cuánto se recorre la escena a la derecha para librar la ficha de texto (fracción del ancho);
// dy: lo mismo hacia arriba en el celular (fracción del alto)
const TOMAS = [
  { // Portada: desde el aire, al atardecer, la línea ya terminada
    pos: [120, 88, 240], mira: [-6, 58, -300], fov: 46, dx: .17, dy: .1,
    cielo: ['#1B3A7A', '#8088BC', '#D98A4C'], niebla: ['#7C86B8', 420, 3600],
    sol: ['#FFC48A', 2.3], hemi: ['#BFD0F5', '#3A4636', 1.25], rayos: 0, nubes: 0, bruma: 0, polvo: .1, pulsos: .5, disco: .6, obra: 1, luces: .5 },
  { // El curso: vista de dron, el trazo de la línea visto desde arriba
    pos: [70, 400, -210], mira: [10, 0, -262], fov: 62, dx: .2, dy: .24,
    cielo: ['#1B3A7A', '#7F8CC0', '#FFB066'], niebla: ['#7C8CB4', 700, 3600],
    sol: ['#FFD3A2', 1.9], hemi: ['#DCE6FF', '#4A5644', 1], rayos: 0, nubes: 0, bruma: 0, polvo: 0, pulsos: 0, disco: 0, obra: .45, luces: .3 },
  { // Por qué MATLAB: sección opaca; la cámara baja hacia la obra detrás de ella
    pos: [-20, 120, 60], mira: [2, 8, -90], fov: 46, dx: 0, dy: 0,
    cielo: ['#1E4084', '#8797C9', '#FFB879'], niebla: ['#8492BE', 300, 2400],
    sol: ['#FFCF9C', 2.1], hemi: ['#D2DEFB', '#485240', 1.3], rayos: 0, nubes: 0, bruma: 0, polvo: 0, pulsos: 0, disco: 0, obra: .35, luces: .4 },
  { // La torre: a ras de suelo, la grúa arma la primera
    pos: [-34, 8, 62], mira: [2, 20.5, 0], fov: 44, dx: .2, dy: .23,
    cielo: ['#20458C', '#8FA0D2', '#FFB879'], niebla: ['#8A98C6', 110, 1500],
    sol: ['#FFCB96', 2.3], hemi: ['#C9D6F7', '#46503E', 1.5], rayos: .1, nubes: 0, bruma: .15, polvo: .3, pulsos: 0, disco: .5, obra: .3, luces: .6 },
  { // El aislamiento: de cerca, una cadena y el aire que necesita
    pos: [17.5, 24.5, 16], mira: [6.8, 22.4, 0], fov: 42, dx: .2, dy: .23,
    cielo: ['#24508F', '#93A6D6', '#FFB879'], niebla: ['#8A9CCA', 110, 1700],
    sol: ['#FFCB96', 2.1], hemi: ['#CEDAF8', '#4A5442', 1.5], rayos: 0, nubes: 0, bruma: 0, polvo: .1, pulsos: 0, disco: 0, obra: .62, luces: .3 },
  { // La flecha: la línea de costado
    pos: [158, 24, -57], mira: [0, 17, -57], movil: [205, 27, -57], fov: 47, dx: .2, dy: .23,
    cielo: ['#24508F', '#A6B4DC', '#FFB879'], niebla: ['#98A6D0', 170, 1900],
    sol: ['#FFCB96', 2.2], hemi: ['#CEDAF8', '#4A5442', 1.5], rayos: 0, nubes: 0, bruma: 0, polvo: 0, pulsos: 0, disco: 0, obra: 1, luces: .3 },
  { // La línea: las torres ya están arriba y se tiende el conductor
    pos: [104, 44, 58], mira: [-4, 12, -168], movil: [92, 50, 92], fov: 42, dx: .2, dy: .23,
    cielo: ['#24407F', '#A39BC8', '#FFAF74'], niebla: ['#968FBC', 260, 2700],
    sol: ['#FFC48A', 2.4], hemi: ['#C4CBF0', '#424A3C', 1.35], rayos: .12, nubes: 0, bruma: 0, polvo: 0, pulsos: 0, disco: .7, obra: 1, luces: .25 },
  { // La subestación: el equipo, con la línea que llega al fondo
    pos: [58, 27, -584], mira: [9, 7, -506], fov: 46, dx: .2, dy: .23,
    cielo: ['#234A8E', '#8797CC', '#FF9F62'], niebla: ['#8493C6', 120, 620],
    sol: ['#FFC79A', 1.9], hemi: ['#C4D2F6', '#40465A', 1.45], rayos: 0, nubes: 0, bruma: 0, polvo: .1, pulsos: 0, disco: 0, obra: 1, luces: .5 },
  { // Las barras, de cerca
    pos: [37, 25, -541], mira: [2, 6, -508], fov: 46, dx: .2, dy: .23,
    cielo: ['#234A8E', '#8797CC', '#FF9F62'], niebla: ['#8493C6', 120, 620],
    sol: ['#FFC79A', 1.9], hemi: ['#C4D2F6', '#40465A', 1.45], rayos: 0, nubes: 0, bruma: 0, polvo: .1, pulsos: 0, disco: 0, obra: 1, luces: .5 },
  { // La esfera rodante sobre los transformadores
    pos: [-40, 30, -656], mira: [0, 22, -550], fov: 50, dx: .2, dy: .23,
    cielo: ['#234A8E', '#8797CC', '#FF9F62'], niebla: ['#8493C6', 120, 620],
    sol: ['#FFC79A', 1.9], hemi: ['#C4D2F6', '#40465A', 1.45], rayos: 0, nubes: 0, bruma: 0, polvo: .1, pulsos: 0, disco: 0, obra: 1, luces: .5 },
  { // La protección: hora azul, del TC a la caseta y al interruptor
    pos: [-47, 18, -500], mira: [-20, 3, -543], fov: 50, dx: .2, dy: .23,
    cielo: ['#152C62', '#5468A8', '#FF9F62'], niebla: ['#4E609C', 160, 1700],
    sol: ['#FFB988', 1.6], hemi: ['#AFC0F2', '#30364A', 1.35], rayos: 0, nubes: 0, bruma: 0, polvo: .2, pulsos: 0, disco: 0, obra: 1, luces: 1 },
  { // El cálculo: de noche, la energía corre por los conductores
    pos: [-60, 22, 44], mira: [4, 17, -150], fov: 44, dx: .2, dy: .23,
    cielo: ['#070C22', '#22305F', '#D98A55'], niebla: ['#1D2A55', 90, 1500],
    sol: ['#A9B8F0', .9], hemi: ['#7D8CCB', '#10142A', .75], rayos: .1, nubes: 0, bruma: .1, polvo: .5, pulsos: 1, disco: 0, obra: 1, luces: 1 },
  { // El diseño: sección opaca; la escena se detiene detrás
    pos: [-40, 60, 100], mira: [3, 21, -310], fov: 44, dx: 0, dy: 0,
    cielo: ['#2B4078', '#7D82AE', '#C08A5A'], niebla: ['#7A7CA6', 150, 2100],
    sol: ['#D9C4C0', 1.6], hemi: ['#BFC0DC', '#363A3C', 1], rayos: 0, nubes: 0, bruma: 0, polvo: 0, pulsos: .5, disco: .2, obra: 1, luces: .4 },
  { // Las sesiones: sección opaca; la escena se detiene detrás
    pos: [-46, 95, 170], mira: [4, 22, -420], fov: 44, dx: 0, dy: 0,
    cielo: ['#5A78B8', '#F0C9A8', '#FFE2B8'], niebla: ['#D9BFB4', 200, 2600],
    sol: ['#FFD9A6', 2.2], hemi: ['#FFEEDA', '#5A5A4C', 1.2], rayos: 0, nubes: 0, bruma: 0, polvo: 0, pulsos: .5, disco: .5, obra: 1, luces: 0 },
  { // Cierre: amanece
    pos: [70, 52, 190], mira: [0, 62, -420], fov: 48, dx: .12, dy: .12,
    cielo: ['#4F7AC2', '#EDBE92', '#C08A4E'], niebla: ['#E3C3AE', 300, 3000],
    sol: ['#FFD9A6', 2.8], hemi: ['#FFF0DE', '#5E6450', 1.2], rayos: 0, nubes: 0, bruma: .1, polvo: .1, pulsos: .4, disco: .5, obra: 1, luces: 0 }
];
// Etiquetas sobre la escena: [toma, punto en la escena, nombre, qué hace, lado, altura de obra a la que aparece, acomodo de fases]
const ETIQUETAS = [
  [T.viaje, [0, 4, Z_SUB + 20], 'Subestación', 'Protege y baja la tensión'],
  [T.viaje, [0, 20, -210], 'Torres', 'Una cada 115 m'],
  [T.viaje, [0, 0, 0], 'Inicio de la obra', 'Aquí trabaja la grúa'],
  [T.torre, [4.6, -.6, 4.6], 'Puesta a tierra', 'Lleva el rayo al suelo', '', 0, 'vertical delta'],
  [T.torre, [4.6, -.6, .9], 'Puesta a tierra', 'Lleva el rayo al suelo', '', 0, 'horizontal'],
  [T.torre, [-3, 11, 3], 'Celosía', 'Carga el peso y el viento', 'izq', 11, 'vertical delta'],
  [T.torre, [-5.5, 11, .9], 'Celosía', 'Carga el peso y el viento', 'izq', 11, 'horizontal'],
  [T.torre, [8.4, 23, 0], 'Cadena de aisladores', 'Separa la fase del acero', '', 25, 'vertical'],
  [T.torre, [9, 22.6, 0], 'Cadena de aisladores', 'Separa la fase del acero', '', 25, 'horizontal'],
  [T.torre, [7, 26, 0], 'Cadena de aisladores', 'Separa la fase del acero', '', 28, 'delta'],
  [T.torre, [-2.4, 36, 0], 'Cable de guarda', 'Recibe el rayo; puede llevar fibra óptica', 'izq', 36, 'vertical'],
  [T.torre, [-4.6, 28.5, 0], 'Cable de guarda', 'Recibe el rayo; puede llevar fibra óptica', 'izq', 28.5, 'horizontal'],
  [T.torre, [0, 36, 0], 'Cable de guarda', 'Recibe el rayo; puede llevar fibra óptica', 'izq', 36, 'delta'],
  [T.aislamiento, [8.4, 24.5, 0], 'Herraje', 'Une la cadena a la cruceta'],
  [T.flecha, [7.2, 15.9, -CLARO + 1.9], 'Amortiguador Stockbridge', 'Calma la vibración del viento'],
  [T.flecha, [-2.4, 32.4, -CLARO / 2], 'Boya de aviso', 'La ven las aeronaves', ''],
  [T.linea, [7.2, 10.6, -CLARO / 2], 'Conductor', 'Tiene R y X', ''],
  [T.linea, [2.4, 36, -CLARO], 'Cable de guarda', 'Blinda contra rayos', 'izq'],
  [T.subestacion, [-13, 21, Z_FIN], 'Pórtico', 'Aquí llega la línea', '', 0, 'conjunto'],
  [T.subestacion, [20, 8.6, -506], 'Barras', 'Reparten la energía', '', 0, 'conjunto'],
  [T.subestacion, [13, 5, -550], 'Transformador', 'Cambia la tensión', 'izq', 0, 'conjunto'],
  [T.subestacion, [34, 5, -520], 'Banco de capacitores', 'Ayuda a sostener la tensión', 'izq', 0, 'conjunto'],
  [T.subestacion, [16, 7.4, -548.6], 'Boquillas', 'Sacan el conductor del tanque', 'izq', 0, 'transformador'],
  [T.subestacion, [11.7, 6.2, -551], 'Conservador', 'Da espacio al aceite caliente', 'izq', 0, 'transformador'],
  [T.subestacion, [15.4, 1.2, -553.8], 'Radiadores', 'Enfrían el aceite', 'izq', 0, 'transformador'],
  [T.subestacion, [20.5, 2.6, -550], 'Cambiador', 'Mueve la derivación y ajusta la tensión', '', 0, 'transformador'],
  [T.subestacion, [3, 6, -487], 'Tanque vivo', 'La cámara va arriba, a la tensión de la línea', '', 0, 'interruptor'],
  [T.subestacion, [-3, 3.2, -487], 'Tanque muerto', 'La cámara va en un tanque aterrizado', 'izq', 0, 'interruptor'],
  [T.subestacion, [9, 7.4, -500.5], 'Abierta', 'El corte se ve a simple vista', '', 0, 'cuchilla'],
  [T.subestacion, [-3, 5.4, -499], 'Cerrada', 'Deja pasar la corriente', 'izq', 0, 'cuchilla'],
  [T.subestacion, [9, 5.3, -493], 'TC', 'Mide la corriente', '', 0, 'medicion'],
  [T.subestacion, [9, 4.6, -470], 'TP capacitivo', 'Mide la tensión', '', 0, 'medicion'],
  [T.subestacion, [18.6, 4, -541], 'Apartarrayos', 'Cerca del equipo que protege', '', 0, 'apartarrayos'],
  [T.barras, [4, 8.6, -506], 'Barra 1', 'Tres tubos, uno por fase'],
  [T.barras, [8, 8.6, -515], 'Barra 2', 'La otra alimentación', 'izq'],
  [T.esfera, [0, 22, -544.5], 'Bayoneta', 'Detiene la esfera', '', 0, 'con'],
  [T.esfera, [16, 6, -550], 'Transformador', 'Lo que hay que cubrir', ''],
  [T.proteccion, [-36, 3.6, -562], '2. Relevador', 'En la caseta: decide si es falla', ''],
  [T.proteccion, [-18.6, 5.8, -533], '1. TC', 'Le dice cuánta corriente pasa', ''],
  [T.proteccion, [-13.4, 3, -526], '3. Interruptor', 'Recibe la orden y abre', 'izq'],
  [T.calculo, [-7.2, 10.6, -CLARO / 2], 'Flujo de potencia', 'S = P + jQ', 'izq']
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
const lim = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const suave = (a, b, v) => { const t = lim((v - a) / (b - a)); return t * t * (3 - 2 * t); };

// Altura del terreno: el corredor de la línea y la subestación quedan planos
function alturaSuelo(x, z) {
  const lejos = Math.min(1, Math.abs(x) / 900);
  const y = (fbm(x * .008, z * .008) - .45) * 10 + lejos * lejos * 60 * fbm(x * .003 + 9, z * .003);
  const dz = z > 260 ? z - 260 : z < -650 ? -650 - z : 0;
  const d = Math.hypot(Math.max(0, Math.abs(x) - (z < -430 ? 70 : 22)), dz);
  return y * suave(0, 90, d) - 1.5;
}

function texturaHalo(r0, r1) {
  const c = document.createElement('canvas'); c.width = c.height = 128;
  const g = c.getContext('2d');
  const r = g.createRadialGradient(64, 64, 0, 64, 64, 64);
  r.addColorStop(0, 'rgba(255,255,255,1)'); r.addColorStop(r0, 'rgba(255,214,160,.7)'); r.addColorStop(r1, 'rgba(255,170,90,.12)'); r.addColorStop(1, 'rgba(255,150,80,0)');
  g.fillStyle = r; g.fillRect(0, 0, 128, 128);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t;
}

export function montarPaisaje(lienzo, capa) {
  let renderer;
  try {
    renderer = new THREE.WebGLRenderer({ canvas: lienzo, antialias: true, powerPreference: 'high-performance' });
  } catch (e) { return null; }
  if (!renderer.getContext()) return null;
  renderer.toneMapping = THREE.NoToneMapping;
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.localClippingEnabled = true;
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.shadowMap.autoUpdate = false;   // las sombras solo se recalculan cuando avanza la obra

  const escena = new THREE.Scene();
  escena.fog = new THREE.Fog('#2E3F60', 160, 2500);
  const pmrem = new THREE.PMREMGenerator(renderer);
  escena.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
  const camara = new THREE.PerspectiveCamera(40, 1, 0.4, 7000);

  const hemi = new THREE.HemisphereLight('#9FB3D9', '#141A26', .55);
  // El sol queda bajo, detrás de la cordillera: las sombras largas vienen hacia la cámara
  const sol = new THREE.DirectionalLight('#FFD4A8', 1.5);
  sol.position.set(-300, 150, -900);
  sol.target.position.set(-20, 0, -230);
  sol.castShadow = true;
  sol.shadow.mapSize.set(2048, 2048);
  Object.assign(sol.shadow.camera, { left: -380, right: 380, top: 420, bottom: -420, near: 20, far: 1800 });
  sol.shadow.bias = -.0004; sol.shadow.normalBias = .6;
  const relleno = new THREE.DirectionalLight('#DCE6FF', .5);
  relleno.position.set(200, 260, 500);
  escena.add(hemi, sol, sol.target, relleno);

  // ---------- Cielo ----------
  const uCielo = { arriba: { value: hex3('#08101F') }, horizonte: { value: hex3('#2E3F60') }, brillo: { value: hex3('#F2C9A0') }, dirBrillo: { value: new THREE.Vector3(.35, .12, -1).normalize() } };
  const cielo = new THREE.Mesh(new THREE.SphereGeometry(5000, 48, 24), new THREE.ShaderMaterial({
    uniforms: uCielo, side: THREE.BackSide, depthWrite: false, fog: false,
    vertexShader: 'varying vec3 vDir; void main(){ vDir = normalize(position); gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.0); }',
    fragmentShader: `varying vec3 vDir; uniform vec3 arriba; uniform vec3 horizonte; uniform vec3 brillo; uniform vec3 dirBrillo;
      void main(){ float h = clamp(vDir.y, -0.2, 1.0);
        vec3 c = mix(horizonte, arriba, smoothstep(-0.02, 0.55, h));
        float g = max(dot(normalize(vDir), dirBrillo), 0.0);
        c += brillo * (pow(g, 18.0) * 0.55 + pow(g, 3.0) * 0.14 + pow(1.0 - abs(h), 9.0) * 0.08) * smoothstep(-0.1, 0.25, h + 0.1);
        gl_FragColor = vec4(c, 1.0); }`
  }));
  cielo.renderOrder = -10;
  escena.add(cielo);

  // ---------- Montañas ----------
  function cordillera(anchoM, prof, cx, cz, alto, semilla, pico) {
    const g = new THREE.PlaneGeometry(anchoM, prof, 260, 90);
    g.rotateX(-Math.PI / 2);
    const p = g.attributes.position, col = [];
    const roca = new THREE.Color('#2B2C3A'), roca2 = new THREE.Color('#474456'), pino = new THREE.Color('#1D2A2C'), nieve = new THREE.Color('#C3CCE2');
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i) + cx, z = p.getZ(i) + cz;
      let y = (cresta(x * .0028 + semilla, z * .0028) * .75 + fbm(x * .006, z * .006 + semilla) * .4) * alto;
      if (pico) {
        const dx = (x - pico[0]) / pico[2], dz = (z - pico[1]) / (pico[2] * .9);
        y += pico[3] * Math.exp(-(dx * dx + dz * dz)) * (.75 + .35 * cresta(x * .012, z * .012));
      }
      y *= Math.pow(Math.min(1, Math.max(0, (prof / 2 - p.getZ(i)) / (prof * .35))), 1.4);
      y += fbm(x * .05, z * .05) * 6;
      p.setY(i, y);
      const n = fbm(x * .02, z * .02);
      const limite = alto * .95 + (pico ? 40 : 0) + n * 60;
      let c;
      if (y > limite) c = nieve.clone().lerp(roca2, Math.max(0, .35 - (y - limite) / 120));
      else if (y < alto * .45 + n * 40) c = pino.clone().lerp(roca, suave(alto * .3, alto * .55, y + n * 30));
      else c = roca.clone().lerp(roca2, n);
      col.push(c.r, c.g, c.b);
    }
    g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
    g.computeVertexNormals();
    const m = new THREE.Mesh(g, new THREE.MeshStandardMaterial({ vertexColors: true, roughness: .95, metalness: 0 }));
    m.position.set(cx, 0, cz);
    escena.add(m);
  }
  cordillera(4200, 900, 0, -1250, 170, 3.1, [60, -1250, 190, 360]);
  cordillera(5200, 700, -300, -1900, 260, 7.7, null);

  // ---------- Suelo del valle ----------
  const geoSuelo = new THREE.PlaneGeometry(5000, 1700, 250, 110);
  geoSuelo.rotateX(-Math.PI / 2);
  { const p = geoSuelo.attributes.position, col = [];
    const pasto = new THREE.Color('#41614A'), pasto2 = new THREE.Color('#66784C'), tierra = new THREE.Color('#7A6A4C');
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), z = p.getZ(i) - 250;
      p.setY(i, alturaSuelo(x, z) + 1.5);
      const c = pasto.clone().lerp(pasto2, fbm(x * .01 + 4, z * .01)).lerp(tierra, Math.max(0, fbm(x * .004, z * .004 + 7) - .55) * 1.6);
      col.push(c.r, c.g, c.b);
    }
    geoSuelo.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
    geoSuelo.computeVertexNormals(); }
  const suelo = new THREE.Mesh(geoSuelo, new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 1, metalness: 0 }));
  suelo.position.set(0, -1.5, -250);
  suelo.receiveShadow = true;
  escena.add(suelo);

  // Camino de terracería a lo largo de la línea y explanadas al pie de cada torre
  const tierraM = new THREE.MeshStandardMaterial({ color: '#8A7153', roughness: 1, metalness: 0, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 });
  const camino = new THREE.Mesh(new THREE.PlaneGeometry(9, 790).rotateX(-Math.PI / 2), tierraM);
  camino.position.set(-14, -1.48, -135);
  camino.receiveShadow = true;
  escena.add(camino);

  // ---------- Torres de celosía (doble circuito) ----------
  const eje = new THREE.Vector3(0, 0, 1);
  function viga(lista, a, b, grueso) {
    const dir = new THREE.Vector3().subVectors(b, a);
    const g = new THREE.BoxGeometry(grueso, grueso, dir.length());
    g.applyMatrix4(new THREE.Matrix4().compose(new THREE.Vector3().addVectors(a, b).multiplyScalar(.5),
      new THREE.Quaternion().setFromUnitVectors(eje, dir.normalize()), new THREE.Vector3(1, 1, 1)));
    lista.push(g);
  }
  const V = (x, y, z) => new THREE.Vector3(x, y, z);
  const piezas = [];
  const ancho = y => y <= 30 ? 4.6 - (4.6 - 1.25) * (y / 30) : 1.25;
  const niveles = [0, 4.5, 9, 13, 16.5, 19.5, 22, 24.5, 27, 30, 33];
  const esquinas = y => { const w = ancho(y); return [V(-w, y, -w), V(w, y, -w), V(w, y, w), V(-w, y, w)]; };
  for (let i = 0; i < niveles.length - 1; i++) {
    const a = esquinas(niveles[i]), b = esquinas(niveles[i + 1]);
    for (let k = 0; k < 4; k++) {
      const k2 = (k + 1) % 4;
      viga(piezas, a[k], b[k], .34); viga(piezas, b[k], b[k2], .16); viga(piezas, a[k], b[k2], .12); viga(piezas, a[k2], b[k], .12);
    }
  }
  const puntas = [];
  for (const [y, L] of [[19.5, 7.2], [24.5, 8.4], [30, 7.2]]) {
    const w = ancho(y);
    for (const s of [-1, 1]) {
      const punta = V(s * L, y, 0);
      viga(piezas, V(s * w, y, -w), punta, .2); viga(piezas, V(s * w, y, w), punta, .2);
      viga(piezas, V(s * w, y + 2.6, 0), punta, .16); viga(piezas, V(s * w, y + 2.6, -w * .9), V(s * w, y, w), .1);
      for (let f = .33; f < .9; f += .33) viga(piezas, V(s * (w + (L - w) * f), y, 0), V(s * (w + (L - w) * f), y + 2.6 * (1 - f), 0), .1);
      puntas.push(punta);
    }
  }
  const guardas = [V(-2.4, 36, 0), V(2.4, 36, 0)];
  const tope = esquinas(33);
  for (const g of guardas) {
    const s = Math.sign(g.x);
    viga(piezas, tope.find(p => Math.sign(p.x) === s && p.z < 0), g, .18);
    viga(piezas, tope.find(p => Math.sign(p.x) === s && p.z > 0), g, .18);
  }
  const geoTorre = mergeGeometries(piezas);
  const ALTO_TORRE = 36.4;
  // Mástil de celosía entre dos alturas; a0 y a1 son los medios anchos abajo y arriba
  function mastil(lista, cx, y0, y1, a0, a1, tramos) {
    const esq = k => { const f = k / tramos, w = a0 + (a1 - a0) * f, y = y0 + (y1 - y0) * f; return [V(cx - w, y, -w), V(cx + w, y, -w), V(cx + w, y, w), V(cx - w, y, w)]; };
    for (let k = 0; k < tramos; k++) {
      const a = esq(k), b = esq(k + 1);
      for (let c = 0; c < 4; c++) { const d = (c + 1) % 4; viga(lista, a[c], b[c], .26); viga(lista, b[c], b[d], .13); viga(lista, a[c], b[d], .1); viga(lista, a[d], b[c], .1); }
    }
  }
  const FORMAS = {};
  { // Horizontal: portal con las tres fases a la misma altura
    const pz = [];
    for (const x of [-4.6, 4.6]) { mastil(pz, x, 0, 24, .9, .9, 13); viga(pz, V(x - .9, 25.5, 0), V(x, 28.5, 0), .16); viga(pz, V(x + .9, 25.5, 0), V(x, 28.5, 0), .16); }
    for (const z of [-.8, .8]) {
      viga(pz, V(-9.6, 24, z), V(9.6, 24, z), .2); viga(pz, V(-8.4, 25.5, z), V(8.4, 25.5, z), .2);
      for (let k = 0; k < 12; k++) { const x = -8.4 + k * 1.4; viga(pz, V(x, k % 2 ? 24 : 25.5, z), V(x + 1.4, k % 2 ? 25.5 : 24, z), .1); }
      viga(pz, V(-9.6, 24, z), V(-8.4, 25.5, z), .16); viga(pz, V(9.6, 24, z), V(8.4, 25.5, z), .16);
    }
    for (const x of [-9, 0, 9]) viga(pz, V(x, 24, -.8), V(x, 24, .8), .2);
    for (const [x, d] of [[-4.6, -1], [4.6, 1]]) for (const z of [-9, 9]) viga(pz, V(x, 23, 0), V(x + d * 6, -1, z), .07);   // retenidas
    FORMAS.horizontal = [pz, [V(-9, 24, 0), V(0, 24, 0), V(9, 24, 0)]];
  }
  { // Delta: las tres fases en los vértices de un triángulo
    const pz = [], pts = [];
    for (let i = 0; i < niveles.length - 1; i++) {
      const a = esquinas(niveles[i]), b = esquinas(niveles[i + 1]);
      for (let k = 0; k < 4; k++) { const d = (k + 1) % 4; viga(pz, a[k], b[k], .3); viga(pz, b[k], b[d], .14); viga(pz, a[k], b[d], .11); viga(pz, a[d], b[k], .11); }
    }
    for (const [s, y] of [[1, 19.5], [-1, 23.5], [1, 27.5]]) {
      const w = ancho(y), punta = V(s * 7, y, 0);
      viga(pz, V(s * w, y, -w), punta, .2); viga(pz, V(s * w, y, w), punta, .2); viga(pz, V(s * w, y + 2.6, 0), punta, .16);
      pts.push(punta);
    }
    for (const p of esquinas(33)) viga(pz, p, V(0, 36, 0), .16);
    FORMAS.delta = [pz, pts];
  }

  const perfil = [[.06, .07], [.2, .05], [.38, -.02], [.42, -.07], [.3, -.1], [.14, -.12], [.06, -.1]].map(([x, y]) => new THREE.Vector2(x, y));
  const LARGO_CADENA = 2.9;
  function cadenas(pts) {
    const d = [], h = [];
    for (const p of pts) {
      for (let k = 0; k < 6; k++) d.push(new THREE.LatheGeometry(perfil, 24).translate(p.x, p.y - .42 - k * .42, p.z));
      h.push(new THREE.CylinderGeometry(.07, .07, LARGO_CADENA, 8).translate(p.x, p.y - LARGO_CADENA / 2, p.z),
        new THREE.CylinderGeometry(.17, .17, .9, 10).rotateX(Math.PI / 2).translate(p.x, p.y - LARGO_CADENA, p.z));   // grapa
    }
    return [mergeGeometries(d), mergeGeometries(h)];
  }
  const [geoDiscos, geoHerrajes] = cadenas(puntas);
  // Zapatas de concreto en las cuatro patas
  const geoZapatas = mergeGeometries([[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([a, b]) => new THREE.BoxGeometry(1.7, 1, 1.7).translate(a * 4.6, -1.2, b * 4.6)));
  const concreto = new THREE.MeshStandardMaterial({ color: '#8E8A84', roughness: .9 });
  const geoExplanada = new THREE.CircleGeometry(11, 28).rotateX(-Math.PI / 2);

  const torres = [];
  for (let i = 0; i < N_TORRES; i++) {
    // Cada torre tiene su propio plano de corte: así se ve crecer nivel por nivel
    const corte = new THREE.Plane(new THREE.Vector3(0, -1, 0), ALTO_TORRE);
    const acero = new THREE.MeshStandardMaterial({ color: '#B9C0C8', metalness: .55, roughness: .42, clippingPlanes: [corte], clipShadows: true });
    const vidrio = new THREE.MeshPhysicalMaterial({ color: '#A9D8E6', metalness: 0, roughness: .05, clearcoat: 1, clearcoatRoughness: .03, transparent: true, opacity: .9, envMapIntensity: 1.8, clippingPlanes: [corte] });
    const t = new THREE.Group();
    const cuerpo = new THREE.Mesh(geoTorre, acero);
    cuerpo.castShadow = true;
    const zap = new THREE.Mesh(geoZapatas, concreto); zap.castShadow = zap.receiveShadow = true;
    const expl = new THREE.Mesh(geoExplanada, tierraM); expl.position.y = -1.47; expl.receiveShadow = true;
    const aislan = new THREE.Group(); aislan.add(new THREE.Mesh(geoDiscos, vidrio), new THREE.Mesh(geoHerrajes, acero));
    const completa = new THREE.Group(); completa.add(cuerpo, aislan, zap);
    t.add(completa, expl);
    t.position.set(0, -1.5 + 1.5, -i * CLARO);
    escena.add(t);
    torres.push({ t, corte, acero, vidrio, completa, aislan });
  }

  // Las otras formas de la primera torre, para el selector de fases
  const formas = { vertical: torres[0].completa };
  for (const [nombre, [pz, pts]] of Object.entries(FORMAS)) {
    const g = new THREE.Group(), [d, h] = cadenas(pts), { acero, vidrio, t } = torres[0];
    const cuerpo = new THREE.Mesh(mergeGeometries(pz), acero); cuerpo.castShadow = true;
    g.add(cuerpo, new THREE.Mesh(d, vidrio), new THREE.Mesh(h, acero));
    for (const [x, z] of nombre === 'delta' ? [[-4.6, -4.6], [4.6, -4.6], [4.6, 4.6], [-4.6, 4.6]] : [[-4.6, 0], [4.6, 0], [-10.6, -9], [-10.6, 9], [10.6, -9], [10.6, 9]]) {
      const zap = new THREE.Mesh(new THREE.BoxGeometry(1.7, 1, 1.7).translate(x, -1.2, z), concreto); zap.castShadow = true; g.add(zap);
    }
    g.visible = false; t.add(g); formas[nombre] = g;
  }

  // ---------- Muestra de aislamiento: cadenas a escala real y la burbuja de aire ----------
  const PASO = .146, muestra = new THREE.Group(); muestra.visible = false; escena.add(muestra);
  const MAX_PIEZAS = 40;
  const matMuestra = new THREE.MeshPhysicalMaterial({ color: '#1C7FA6', roughness: .12, clearcoat: 1, envMapIntensity: 1.6 });
  const plato = new THREE.LatheGeometry([[.03, .07], [.05, .06], [.07, .02], [.127, -.02], [.12, -.045], [.05, -.03], [.03, -.07]].map(([x, y]) => new THREE.Vector2(x, y)), 28);
  const platos = new THREE.InstancedMesh(plato, matMuestra, MAX_PIEZAS * puntas.length);
  platos.frustumCulled = false;
  const matBurbuja = new THREE.MeshBasicMaterial({ color: '#F4BC64', transparent: true, opacity: .2, depthWrite: false });
  const burbuja = new THREE.Mesh(new THREE.SphereGeometry(1, 48, 32), matBurbuja);
  const aro = new THREE.Mesh(new THREE.TorusGeometry(1, .012, 8, 90), new THREE.MeshBasicMaterial({ color: '#FFE3B4' }));
  const tramos = puntas.map(() => new THREE.Mesh(new THREE.CylinderGeometry(.05, .05, 30, 8).rotateX(Math.PI / 2), new THREE.MeshStandardMaterial({ color: '#C9D0D8', metalness: .5, roughness: .4 })));
  muestra.add(platos, burbuja, aro, ...tramos);
  // Tramos de acero cercanos a la fase de en medio, para saber si la burbuja los toca
  const aceros = [[V(ancho(19.5), 22.1, 0), V(7.2, 19.5, 0)], [V(ancho(24.5), 24.5, 0), V(ancho(19.5), 19.5, 0)]];
  const seg = new THREE.Line3(), cerca3 = new THREE.Vector3();
  function aislar(piezas, aire) {
    const n = Math.min(MAX_PIEZAS, piezas), largo = n * PASO + .3, m = new THREE.Matrix4();
    puntas.forEach((p, k) => {
      for (let i = 0; i < n; i++) platos.setMatrixAt(k * n + i, m.makeTranslation(p.x, p.y - .22 - i * PASO, 0));
      tramos[k].position.set(p.x, p.y - largo, 0);
    });
    platos.count = n * puntas.length; platos.instanceMatrix.needsUpdate = true;
    const c = V(8.4, 24.5 - largo, 0);
    burbuja.position.copy(c); burbuja.scale.setScalar(aire); aro.position.copy(c); aro.scale.setScalar(aire);
    const cabe = aceros.every(([a, b]) => { seg.set(a, b).closestPointToPoint(c, true, cerca3); return cerca3.distanceTo(c) >= aire; });
    matBurbuja.color.set(cabe ? '#F4BC64' : '#FF5A4A');
    return cabe;
  }

  // ---------- Grúa que arma la primera torre ----------
  const grua = new THREE.Group();
  { const pz = [];
    const base = V(14, 3.2, -6), punta = V(3.2, 47, -1.5);
    const dirB = new THREE.Vector3().subVectors(punta, base);
    const lado = new THREE.Vector3().crossVectors(dirB, V(0, 1, 0)).normalize().multiplyScalar(.7);
    const arriba = new THREE.Vector3().crossVectors(lado, dirB).normalize().multiplyScalar(.7);
    const c = [lado.clone().add(arriba), lado.clone().sub(arriba), lado.clone().negate().sub(arriba), lado.clone().negate().add(arriba)];
    const N = 22;
    for (let s = 0; s < N; s++) {
      const a = base.clone().addScaledVector(dirB, s / N), b = base.clone().addScaledVector(dirB, (s + 1) / N);
      const ang = 1 - s / N * .6;
      for (let k = 0; k < 4; k++) {
        const k2 = (k + 1) % 4;
        viga(pz, a.clone().addScaledVector(c[k], ang), b.clone().addScaledVector(c[k], ang - .6 / N), .16);
        viga(pz, b.clone().addScaledVector(c[k], ang - .6 / N), b.clone().addScaledVector(c[k2], ang - .6 / N), .08);
        viga(pz, a.clone().addScaledVector(c[k], ang), b.clone().addScaledVector(c[k2], ang - .6 / N), .07);
      }
    }
    const geoPluma = mergeGeometries(pz);
    const amarillo = new THREE.MeshStandardMaterial({ color: '#E0A02C', metalness: .1, roughness: .62 });
    const oscuro = new THREE.MeshStandardMaterial({ color: '#2A2B2F', metalness: .4, roughness: .7 });
    const pluma = new THREE.Mesh(geoPluma, amarillo); pluma.castShadow = true;
    const orugas = new THREE.Mesh(new THREE.BoxGeometry(7, 1.6, 9).translate(15.5, -.6, -7), oscuro); orugas.castShadow = true;
    const cabina = new THREE.Mesh(new THREE.BoxGeometry(5, 3.2, 6.5).translate(15.5, 1.8, -7), amarillo); cabina.castShadow = true;
    const cable = new THREE.Mesh(new THREE.CylinderGeometry(.06, .06, 1, 4).translate(0, -.5, 0), oscuro);
    cable.position.copy(punta);
    const gancho = new THREE.Mesh(new THREE.BoxGeometry(.7, 1, .7), amarillo);
    // Tramo de celosía colgando del gancho
    const carga = new THREE.Mesh(new THREE.BoxGeometry(5.4, .3, .3), new THREE.MeshStandardMaterial({ color: '#B9C0C8', metalness: .55, roughness: .42 }));
    grua.add(pluma, orugas, cabina, cable, gancho, carga);
    grua.userData.subir = altura => {
      const y = Math.min(punta.y - 3, altura + 4);
      cable.scale.y = punta.y - y; gancho.position.set(punta.x, y, punta.z); carga.position.set(punta.x, y - 1, punta.z);
    };
    grua.userData.subir(0);
  }
  escena.add(grua);

  // ---------- Conductores ----------
  const amarres = puntas.map(p => V(p.x, p.y - LARGO_CADENA, 0));
  const tubos = [], rutas = amarres.map(() => []);
  const catenaria = (a, b, fl, m = 24) => Array.from({ length: m + 1 }, (_, s) => { const t = s / m; return new THREE.Vector3().lerpVectors(a, b, t).add(V(0, -fl * 4 * t * (1 - t), 0)); });
  const Z_INI = CLARO * 2;
  const paradas = [Z_INI, ...torres.map(t => t.t.position.z), Z_FIN];
  // En el pórtico las tres fases de cada circuito quedan a la misma altura y rematan en una cadena de tensión
  const Y_VIGA = 17, X_COL = 13, Y_PUNTA = 24, remates = [];
  for (let i = 0; i < paradas.length - 1; i++) {
    const ultimo = i === paradas.length - 2;
    amarres.forEach((a, k) => {
      const A = V(a.x, a.y, paradas[i]), B = V(a.x, a.y, paradas[i + 1]);
      if (ultimo) {
        B.set(Math.sign(a.x) * 3 * (Math.floor(k / 2) + 1), Y_VIGA, Z_FIN);
        const c = catenaria(A, B, FLECHA), d = new THREE.Vector3().subVectors(c.at(-2), c.at(-1)).normalize();
        const viga0 = B.clone(); B.addScaledVector(d, 3.1); remates.push([viga0, B.clone(), d]);
      }
      const pts = catenaria(A, B, FLECHA);
      tubos.push(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 40, .15, 6));
      rutas[k].push(...(i ? pts.slice(1) : pts));
    });
    guardas.forEach(g => tubos.push(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(catenaria(V(g.x, g.y, paradas[i]), ultimo ? V(Math.sign(g.x) * X_COL, Y_PUNTA, Z_FIN) : V(g.x, g.y, paradas[i + 1]), 3.6)), 40, .1, 6)));
  }
  // El tendido avanza de la cámara hacia la subestación
  const corteTendido = new THREE.Plane(new THREE.Vector3(0, 0, 1), -Z_FIN + 10);
  const aluminio = new THREE.MeshStandardMaterial({ color: '#8C949E', metalness: .6, roughness: .45, clippingPlanes: [corteTendido] });
  // Amortiguadores Stockbridge: dos pesas en un cablecito, a un lado y otro de cada torre
  for (const { t } of torres) for (const c of amarres) for (const l of [-1.9, 1.9]) {
    const f = 1.9 / CLARO, y = c.y - FLECHA * 4 * f * (1 - f) - .32, z = t.position.z + l;
    tubos.push(new THREE.CylinderGeometry(.03, .03, .34, 5).translate(c.x, y + .17, z), new THREE.CylinderGeometry(.03, .03, 1, 5).rotateX(Math.PI / 2).translate(c.x, y, z));
    for (const e of [-.5, .5]) tubos.push(new THREE.CylinderGeometry(.12, .12, .3, 8).rotateX(Math.PI / 2).translate(c.x, y, z + e));
  }
  const cables = new THREE.Mesh(mergeGeometries(tubos), aluminio);
  const boyas = new THREE.Mesh(mergeGeometries([-.5, -1.5, -2.5].map(n => n * CLARO).flatMap((z, i) => [new THREE.SphereGeometry(.75, 18, 12).translate(i % 2 ? 2.4 : -2.4, 36 - 3.6, z)])),
    new THREE.MeshStandardMaterial({ color: '#F0642C', roughness: .5, clippingPlanes: [corteTendido] }));
  escena.add(cables, boyas);
  // Para cambiar la flecha se baja cada vértice según su lugar en el claro
  const colgados = [cables, boyas].map(m => {
    const p = m.geometry.attributes.position, y0 = Float32Array.from({ length: p.count }, (_, i) => p.getY(i));
    const forma = Float32Array.from({ length: p.count }, (_, i) => {
      const z = p.getZ(i), k = paradas.findIndex((q, j) => j < paradas.length - 1 && z <= q + .01 && z >= paradas[j + 1] - .01);
      if (k < 0) return 0;
      const u = (paradas[k] - z) / (paradas[k] - paradas[k + 1]); return 4 * u * (1 - u);
    });
    m.frustumCulled = false;
    return { p, y0, forma };
  });
  let bajaActual = 0;
  function colgar(baja) {           // metros extra de flecha a mitad del claro
    if (Math.abs(baja - bajaActual) < .01) return;
    bajaActual = baja;
    for (const { p, y0, forma } of colgados) { for (let i = 0; i < p.count; i++) p.setY(i, y0[i] - baja * forma[i]); p.needsUpdate = true; }
  }

  // Pulsos de energía en las seis fases
  const matPulso = new THREE.MeshBasicMaterial({ color: '#FFE2B0', transparent: true, opacity: 0, fog: false });
  const matHalo = new THREE.SpriteMaterial({ map: texturaHalo(.3, .6), transparent: true, opacity: 0, depthWrite: false, blending: THREE.AdditiveBlending, fog: false });
  const pulsos = rutas.flatMap((ruta, k) => [0, .5].map(f => {
    const m = new THREE.Mesh(new THREE.SphereGeometry(.22, 12, 8), matPulso);
    const h = new THREE.Sprite(matHalo); h.scale.set(3.2, 3.2, 1); m.add(h);
    escena.add(m);
    return { ruta, m, fase: (k * .17 + f) % 1 };
  }));
  const enRuta = (ruta, u) => { const f = u * (ruta.length - 1), i = Math.floor(f); return new THREE.Vector3().lerpVectors(ruta[i], ruta[Math.min(i + 1, ruta.length - 1)], f - i); };

  // ---------- Subestación ----------
  const sub = new THREE.Group();
  { const pzAcero = [], pzPorc = [], pzGris = [];
    const porcelana = new THREE.MeshStandardMaterial({ color: '#D9D4C8', roughness: .3, metalness: 0 });
    const aceroG = new THREE.MeshStandardMaterial({ color: '#9EA4AB', metalness: .55, roughness: .45 });
    const gris = new THREE.MeshStandardMaterial({ color: '#5E6670', metalness: .35, roughness: .6 });
    // Patio de grava
    const grava = new THREE.Mesh(new THREE.PlaneGeometry(96, 130).rotateX(-Math.PI / 2), new THREE.MeshStandardMaterial({ color: '#8B8D94', roughness: 1, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }));
    grava.position.set(0, -1.47, Z_SUB - 5); grava.receiveShadow = true; sub.add(grava);
    // Aislador de columna con faldones
    const faldon = [[.18, 0], [.34, .08], [.2, .16], [.32, .26], [.2, .34], [.32, .44], [.2, .52], [.32, .62], [.2, .7], [.3, .8], [.18, .9], [.18, 1]].map(([x, y]) => new THREE.Vector2(x, y * 2.4));
    const columna = (x, y, z, alto = 2.4) => { const g = new THREE.LatheGeometry(faldon, 14); g.scale(1, alto / 2.4, 1); g.translate(x, y, z); pzPorc.push(g); };
    const poste = (x, z, alto) => { viga(pzAcero, V(x, -1.5, z), V(x, alto, z), .5); };
    // Pórtico de llegada de la línea
    { const pt = [], h = 1.6, f = .7;
      for (const x of [-X_COL, 0, X_COL]) {
        mastil(pt, x, -1.5, Y_VIGA + h, 1.25, f, 9);
        if (x) for (const [a, b] of [[-f, -f], [f, -f], [f, f], [-f, f]]) viga(pt, V(x + a, Y_VIGA + h, b), V(x, Y_PUNTA, 0), .16);
      }
      // Viga de celosía de columna a columna
      const n = 16, paso = 2 * X_COL / n;
      for (const z of [-f, f]) for (const y of [0, h]) viga(pt, V(-X_COL, Y_VIGA + y, z), V(X_COL, Y_VIGA + y, z), .2);
      for (let k = 0; k < n; k++) {
        const a = -X_COL + k * paso, b = a + paso, u = k % 2;
        for (const z of [-f, f]) viga(pt, V(a, Y_VIGA + (u ? h : 0), z), V(b, Y_VIGA + (u ? 0 : h), z), .11);
        for (const y of [0, h]) viga(pt, V(a, Y_VIGA + y, u ? f : -f), V(b, Y_VIGA + y, u ? -f : f), .1);
      }
      for (const g of pt) pzAcero.push(g.translate(0, 0, Z_FIN));
      // Cadenas de tensión: quedan alineadas con el conductor
      for (const [a, b, d] of remates) {
        const q = new THREE.Quaternion().setFromUnitVectors(V(0, -1, 0), d), largo = a.distanceTo(b);
        const pon = (g, l) => g.applyQuaternion(q).translate(a.x + d.x * l, a.y + d.y * l, a.z + d.z * l);
        for (let k = 0; k < 6; k++) pzPorc.push(pon(new THREE.LatheGeometry(perfil, 18), .5 + k * .42));
        pzAcero.push(pon(new THREE.BoxGeometry(.13, largo, .13), largo / 2)); pzGris.push(pon(new THREE.BoxGeometry(.32, .7, .32), largo));
      }
    }
    // ----- Equipo primario. z: distancia a lo largo de la bahía -----
    const pzCable = [], pzTanque = [];
    const cil = (lista, r, largo, x, y, z, eje = 'y', r2 = r) => { const g = new THREE.CylinderGeometry(r, r2, largo, 18); if (eje === 'z') g.rotateX(Math.PI / 2); if (eje === 'x') g.rotateZ(Math.PI / 2); lista.push(g.translate(x, y, z)); };
    const caja = (lista, a, h, f, x, y, z) => lista.push(new THREE.BoxGeometry(a, h, f).translate(x, y, z));
    const cable = (...pts) => { for (let k = 0; k < pts.length - 1; k++) viga(pzCable, V(...pts[k]), V(...pts[k + 1]), .09); };
    const boquilla = (x, y, z, alto, giro = 0, e = 1) => { const g = new THREE.LatheGeometry(faldon, 14); g.scale(e, alto / 2.4, e); g.rotateX(giro); g.translate(x, y, z); pzPorc.push(g); };
    const apartarrayos = (x, z) => { poste(x, z, 2.4); caja(pzGris, .5, .3, .5, x, 2.5, z); boquilla(x, 2.6, z, 2.9); pzAcero.push(new THREE.TorusGeometry(.5, .05, 8, 24).rotateX(Math.PI / 2).translate(x, 5.1, z)); cil(pzGris, .1, .4, x, 5.6, z); };
    const tc = (x, z) => { poste(x, z, 2.4); caja(pzGris, .8, .5, .8, x, 2.4, z); boquilla(x, 2.6, z, 2.2); cil(pzGris, .55, .9, x, 5.2, z); cil(pzAcero, .6, .12, x, 5.7, z); };
    const tp = (x, z) => { poste(x, z, 2); caja(pzGris, 1, .9, 1, x, 2.4, z); boquilla(x, 2.9, z, 1.6); boquilla(x, 4.5, z, 1.6); cil(pzGris, .3, .25, x, 6.2, z); };
    const cuchilla = (x, z, abierta) => {
      for (const d of [-1.2, 1.2]) { poste(x, z + d, 2.9); columna(x, 2.9, z + d, 2.3); caja(pzGris, .35, .2, .35, x, 5.3, z + d); }
      viga(pzAcero, V(x, 2.7, z - 1.4), V(x, 2.7, z + 1.4), .3);
      if (abierta) { viga(pzCable, V(x, 5.35, z - 1.2), V(x, 7.5, z - 1.5), .16); }
      else viga(pzCable, V(x, 5.35, z - 1.2), V(x, 5.35, z + 1.2), .16);
    };
    const tanqueMuerto = (x, z) => {
      for (const d of [-.9, .9]) viga(pzAcero, V(x, -1.5, z + d), V(x, 2.2, z + d), .35);
      cil(pzTanque, .55, 3, x, 2.6, z, 'z'); for (const d of [-1.5, 1.5]) cil(pzGris, .62, .14, x, 2.6, z + d, 'z');
      caja(pzTanque, .7, 1.2, .7, x, 1, z);
      for (const d of [-1, 1]) boquilla(x, 3, z + d * .9, 2.7, d * .2, .85);
    };
    const tanqueVivo = (x, z) => {
      poste(x, z, 2.2); caja(pzTanque, .9, 1, .7, x, 1.4, z + .3); columna(x, 2.3, z, 3);
      caja(pzGris, .6, .6, .6, x, 5.6, z);
      for (const d of [-1, 1]) { const g = new THREE.LatheGeometry(faldon, 14); g.scale(.95, 1.35 / 2.4, .95); g.rotateX(d * Math.PI / 2); g.translate(x, 5.6, z + d * .3); pzPorc.push(g); cil(pzGris, .2, .14, x, 5.6, z + d * 1.7, 'z'); }
    };
    const FASES_Z = { 1: [-504, -506, -508], 2: [-513, -515, -517] };
    // Dos bahías de línea: la izquierda va a la barra 1 y la derecha a la 2
    [[-3, -6, -9], [3, 6, 9]].forEach((xs, bahia) => xs.forEach((x, k) => {
      const izq = !bahia, fin = remates.find(m => m[0].x === x)[1], zb = FASES_Z[bahia + 1][k];
      cable([fin.x, fin.y, fin.z], [x, fin.y - 1.7, fin.z - .5], [x, 13.4, Z_FIN - .6], [x, 11.2, Z_FIN - 2.6], [x, 6.3, -470], [x, 5.8, -474], [x, 5.35, -478.8]);
      tp(x, -470); apartarrayos(x, -474); cuchilla(x, -480); tc(x, -493); cuchilla(x, -499, bahia === 1);
      if (izq) tanqueMuerto(x, -487); else tanqueVivo(x, -487);
      const h = izq ? 5.7 : 5.6, d = izq ? 1.45 : 1.75;
      cable([x, 5.35, -481.2], [x, h, -487 + d]); cable([x, h, -487 - d], [x, 5.75, -493], [x, 5.35, -497.8]);
      cable([x, 5.35, -500.2], [x, 5.5, zb], [x, 8.5, zb]);
    }));
    // Barras: tres tubos por barra, uno por fase
    for (const b of [1, 2]) for (const z of FASES_Z[b]) {
      cil(pzCable, .13, 54, 0, 8.6, z, 'x');
      for (const x of [-26, -13, 0, 13, 26]) columna(x, 6, z);
    }
    for (const b of [1, 2]) for (const x of [-26, -13, 0, 13, 26]) { const [z1, , z3] = FASES_Z[b]; poste(x, z1, 5.8); poste(x, z3, 5.8); viga(pzAcero, V(x, 5.8, z1 + .4), V(x, 5.8, z3 - .4), .4); }
    // Transformadores de potencia, cada uno con su bahía
    const tanque = new THREE.MeshStandardMaterial({ color: '#7F8FA0', metalness: .3, roughness: .5 });
    for (const xT of [-16, 16]) {
      const z = Z_SUB - 15, b = xT < 0 ? 1 : 2;
      [-2.6, 0, 2.6].forEach((ox, k) => {
        const x = xT + ox;
        cable([x, 8.5, FASES_Z[b][k]], [x, 5.7, -524.5]); tanqueMuerto(x, -526); cable([x, 5.7, -527.5], [x, 5.75, -533], [x, 5.8, -541], [xT + ox * .8, 7.2, z + 1.6]);
        tc(x, -533); apartarrayos(x, -541);
        boquilla(xT + ox * .8, 4, z + 1, 3, .18, 1);            // alta tensión
        boquilla(xT + ox * .6, 4, z - 1, 1.3, -.12, .7);        // baja tensión
      });
      caja(pzGris, 10, .5, 8, xT, -1.3, z);
      caja(pzTanque, 7, 4.8, 3.6, xT, 1.5, z); caja(pzGris, 7.3, .2, 3.9, xT, 3.95, z);
      for (let k = -3; k <= 3; k++) caja(pzTanque, .14, 4.4, 3.8, xT + k, 1.5, z);
      cil(pzTanque, .75, 3.8, xT - 4.3, 6, z - .2, 'z'); for (const d of [-1.3, 1]) viga(pzAcero, V(xT - 4.3, -1, z + d), V(xT - 4.3, 5.4, z + d), .22);
      viga(pzGris, V(xT - 4.3, 5.4, z), V(xT - 2.8, 4, z), .2);
      for (const g of [-1.8, 1.8]) {                            // radiadores con ventiladores
        for (let k = -5; k <= 5; k++) caja(pzTanque, .1, 3.8, 1.5, xT + g + k * .28, 1.3, z - 3);
        for (const y of [-.5, 3.1]) cil(pzGris, .13, 3.2, xT + g, y, z - 2.2, 'x');
        for (const d of [-.7, .7]) cil(pzAcero, .5, .12, xT + g + d, 1.3, z - 3.85, 'z');
      }
      caja(pzTanque, .9, 2.6, 1.4, xT + 4, 1.6, z); caja(pzGris, .7, 1.1, .9, xT + 4.2, -.2, z);   // cambiador de derivaciones y su gabinete
    }
    // Banco de capacitores
    for (const z of [-512, -520, -528]) {
      for (const y of [1, 2.6, 4.2]) {
        for (const x of [32, 36]) viga(pzAcero, V(x, y - .5, z - 2.2), V(x, y - .5, z + 2.2), .14);
        for (let k = -4; k <= 4; k++) for (const x of [33, 35]) { caja(pzTanque, 1.1, .8, .28, x, y, z + k * .48); cil(pzPorc, .06, .3, x, y + .5, z + k * .48); }
      }
      for (const x of [32, 36]) for (const d of [-2.2, 2.2]) viga(pzAcero, V(x, -1.5, z + d), V(x, 5, z + d), .16);
    }
    for (const [lista, m] of [[pzCable, new THREE.MeshStandardMaterial({ color: '#D5DAE0', metalness: .6, roughness: .35 })], [pzTanque, tanque]]) {
      const o = new THREE.Mesh(mergeGeometries(lista.map(g => g.index ? g.toNonIndexed() : g)), m); o.castShadow = o.receiveShadow = true; sub.add(o);
    }
    pzGris.push(new THREE.BoxGeometry(.6, 7, 9).translate(0, 2, Z_SUB - 15));
    // Caseta de control con las ventanas encendidas
    const caseta = new THREE.Mesh(new THREE.BoxGeometry(16, 5, 8).translate(-36, 1, Z_SUB - 30), new THREE.MeshStandardMaterial({ color: '#B8B2A7', roughness: .85 }));
    caseta.castShadow = caseta.receiveShadow = true; sub.add(caseta);
    const ventanas = []; for (const vx of [-41, -37.5, -34, -30.5]) ventanas.push(new THREE.PlaneGeometry(2, 1.4).translate(vx, 1.4, Z_SUB - 25.95));
    sub.add(new THREE.Mesh(mergeGeometries(ventanas), new THREE.MeshBasicMaterial({ color: '#FFC27A' })));
    // Cerca perimetral
    const cerca = [];
    const esq = [[-46, Z_FIN + 4], [46, Z_FIN + 4], [46, Z_SUB - 70], [-46, Z_SUB - 70]];
    for (let k = 0; k < 4; k++) {
      const [x1, z1] = esq[k], [x2, z2] = esq[(k + 1) % 4], L = Math.hypot(x2 - x1, z2 - z1);
      for (let s = 0; s <= L; s += 5) { const x = x1 + (x2 - x1) * s / L, z = z1 + (z2 - z1) * s / L; cerca.push(new THREE.CylinderGeometry(.06, .06, 2.6, 4).translate(x, -.2, z)); }
      for (const y of [-.4, .9]) viga(cerca, V(x1, y, z1), V(x2, y, z2), .03);
    }
    sub.add(new THREE.Mesh(mergeGeometries(cerca), gris));
    const mA = new THREE.Mesh(mergeGeometries(pzAcero.map(g => g.index ? g.toNonIndexed() : g)), aceroG), mP = new THREE.Mesh(mergeGeometries(pzPorc.map(g => g.index ? g.toNonIndexed() : g)), porcelana), mG = new THREE.Mesh(mergeGeometries(pzGris.map(g => g.index ? g.toNonIndexed() : g)), gris);
    for (const m of [mA, mP, mG]) { m.castShadow = true; m.receiveShadow = true; sub.add(m); }
  }
  escena.add(sub);

  // ---------- Bayonetas y esfera rodante ----------
  const BAYONETAS = [[-32, 22, -550], [0, 22, -544.5], [32, 22, -550]];
  const bayonetas = new THREE.Mesh(mergeGeometries(BAYONETAS.flatMap(([x, y, z]) => [new THREE.CylinderGeometry(.18, .42, y - 3, 10).translate(x, (y - 6) / 2, z), new THREE.CylinderGeometry(.04, .1, 4.5, 8).translate(x, y - 2.25, z)])),
    new THREE.MeshStandardMaterial({ color: '#C7CDD5', metalness: .5, roughness: .4 }));
  bayonetas.castShadow = true; sub.add(bayonetas);
  // Puntos altos del equipo: si la esfera se apoya en uno, un rayo de esa corriente le puede pegar
  const EQUIPO = [-16, 16].flatMap(x => [[x - 2.1, 7.1, -548.5], [x, 7.1, -548.5], [x + 2.1, 7.1, -548.5], [x - 4.3, 6.8, -550.2], [x + 4, 3.2, -550]]);
  const bola = new THREE.Group(); bola.visible = false; escena.add(bola);
  const matBola = new THREE.MeshBasicMaterial({ color: '#F4BC64', transparent: true, opacity: .2, depthWrite: false });
  const matMalla = new THREE.LineBasicMaterial({ color: '#FFE3B4', transparent: true, opacity: .5 });
  { const pts = [];
    for (let k = 0; k < 6; k++) for (let i = 0; i < 72; i++) for (const j of [i, i + 1]) { const a = j / 72 * Math.PI * 2, b = k / 6 * Math.PI; pts.push(V(Math.cos(a) * Math.cos(b), Math.sin(a), Math.cos(a) * Math.sin(b))); }
    for (const h of [-.6, 0, .6]) for (let i = 0; i < 72; i++) for (const j of [i, i + 1]) { const a = j / 72 * Math.PI * 2, c = Math.sqrt(1 - h * h); pts.push(V(Math.cos(a) * c, h, Math.sin(a) * c)); }
    bola.add(new THREE.Mesh(new THREE.SphereGeometry(1, 48, 32), matBola), new THREE.LineSegments(new THREE.BufferGeometry().setFromPoints(pts), matMalla)); }
  let conBayonetas = true;
  // Baja la esfera de radio R en x (corte por los transformadores) hasta que toca algo
  function rodar(x, R, con) {
    conBayonetas = con;
    const z = -550; let y = R - 1.5, toca = 'suelo';
    const prueba = (lista, nombre) => { for (const [px, py, pz] of lista) { const h2 = R * R - (px - x) ** 2 - (pz - z) ** 2; if (h2 > 0 && py + Math.sqrt(h2) > y) { y = py + Math.sqrt(h2); toca = nombre; } } };
    prueba(EQUIPO, 'equipo'); if (con) prueba(BAYONETAS, 'bayoneta');
    bola.position.set(x, y, z); bola.scale.setScalar(R); bola.rotation.z = -x / R;
    matBola.color.set(toca === 'equipo' ? '#FF5A4A' : '#F4BC64');
    return toca;
  }
  // Acercamientos al equipo: [cámara, punto al que mira]
  const ACERCA = {
    transformador: [[27, 10, -566], [15.5, 3, -550]], interruptor: [[4, 16, -470], [1.5, 3, -487]],
    cuchilla: [[20, 9.5, -495], [4, 4.6, -499]], medicion: [[41, 14, -484.5], [8, 2.5, -484]], apartarrayos: [[28, 8, -536], [16, 4, -544]]
  };
  const acercado = { peso: 0, pos: [0, 0, 0], mira: [0, 0, 0] };

  // ---------- Bosque de pinos ----------
  let semilla = 11;
  const azar = () => (semilla = (semilla * 9301 + 49297) % 233280) / 233280;
  { const partes = [new THREE.CylinderGeometry(.22, .3, 2.2, 5).translate(0, 1.1, 0),
      new THREE.ConeGeometry(2.3, 5, 7).translate(0, 4.2, 0), new THREE.ConeGeometry(1.8, 4.2, 7).translate(0, 6.6, 0), new THREE.ConeGeometry(1.15, 3.4, 7).translate(0, 8.9, 0)];
    const geoPino = mergeGeometries(partes);
    const matPino = new THREE.MeshStandardMaterial({ color: '#FFFFFF', roughness: .95, metalness: 0 });
    const N = 3400;
    const pinos = new THREE.InstancedMesh(geoPino, matPino, N);
    const m4 = new THREE.Matrix4(), q = new THREE.Quaternion(), s3 = new THREE.Vector3(), p3 = new THREE.Vector3(), col = new THREE.Color();
    const tonos = ['#2F5A46', '#3B6A4C', '#28503F', '#4A7550'];
    let n = 0, intentos = 0;
    while (n < N && intentos < 60000) {
      intentos++;
      const x = (azar() - .5) * 1700, z = 330 - azar() * 1120;
      if (Math.abs(x) < 26 && z > Z_FIN - 10 && z < Z_INI + 120) continue;
      if (Math.abs(x) < 62 && z < Z_FIN + 14 && z > Z_SUB - 165) continue;
      if (x > 0 && x < 215 && Math.abs(z + CLARO / 2) < 30 + x * .42) continue;   // se despeja la vista de costado del claro
      if (fbm(x * .012 + 3, z * .012) < .46 + Math.abs(x) * .00004) continue;
      const e = .75 + azar() * .8;
      p3.set(x, alturaSuelo(x, z), z); q.setFromAxisAngle(V(0, 1, 0), azar() * 6.28); s3.set(e, e * (.85 + azar() * .4), e);
      pinos.setMatrixAt(n, m4.compose(p3, q, s3));
      pinos.setColorAt(n, col.set(tonos[n % 4]));
      n++;
    }
    pinos.count = n;
    pinos.castShadow = pinos.receiveShadow = true;
    pinos.name = 'pinos';
    escena.add(pinos);
  }

  // ---------- Reflectores de obra y de la subestación ----------
  const texFaro = texturaHalo(.12, .35);
  const matFaro = new THREE.SpriteMaterial({ map: texFaro, transparent: true, opacity: 0, depthWrite: false, blending: THREE.AdditiveBlending, color: '#FFE3BE' });
  const matCono = new THREE.MeshBasicMaterial({ color: '#FFD9A8', transparent: true, opacity: 0, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, fog: true });
  const geoCono = new THREE.ConeGeometry(7, 14, 24, 1, true).translate(0, -7, 0);
  { const u = geoCono.attributes.position, c = [];
    for (let i = 0; i < u.count; i++) { const k = 1 - Math.min(1, -u.getY(i) / 14); c.push(k, k, k); }
    geoCono.setAttribute('color', new THREE.Float32BufferAttribute(c, 3)); matCono.vertexColors = true; }
  const postes = [], focos = [], luces = [];
  const FAROS = [[13, 12, 0, 0, 1], [-12, -10, 0, 0, 1], [12, 10 - CLARO, 0, -CLARO, 1], [-13, -12 - CLARO, 0, -CLARO, 0],
    [-44, Z_FIN, -20, Z_SUB, 1], [44, Z_FIN - 2, 20, Z_SUB, 0], [-44, Z_SUB - 66, -16, Z_SUB - 20, 0], [44, Z_SUB - 66, 16, Z_SUB - 20, 1]];
  const grisP = new THREE.MeshStandardMaterial({ color: '#3A3E45', metalness: .5, roughness: .6 });
  for (const [x, z, tx, tz, conLuz] of FAROS) {
    const alto = 11;
    const y0 = alturaSuelo(x, z);
    const poste = new THREE.Mesh(new THREE.CylinderGeometry(.14, .2, alto, 6).translate(x, y0 + alto / 2, z), grisP);
    poste.castShadow = true; escena.add(poste); postes.push(poste);
    const cabeza = new THREE.Mesh(new THREE.BoxGeometry(1.4, .9, .6).translate(x, y0 + alto, z), grisP); escena.add(cabeza);
    const foco = new THREE.Sprite(matFaro); foco.scale.set(7, 7, 1); foco.position.set(x, y0 + alto - .1, z);
    escena.add(foco); focos.push(foco);
    const cono = new THREE.Mesh(geoCono, matCono);
    cono.position.set(x, y0 + alto, z);
    const destino = V(tx, -1.5, tz), dir = new THREE.Vector3().subVectors(destino, cono.position).normalize();
    cono.quaternion.setFromUnitVectors(V(0, -1, 0), dir);
    cono.scale.set(1, Math.min(2.2, cono.position.distanceTo(destino) / 14), 1);
    escena.add(cono);
    if (conLuz) {
      const l = new THREE.PointLight('#FFC98E', 0, 90, 1.6);
      l.position.set(x + dir.x * 4, y0 + alto - 2, z + dir.z * 4);
      escena.add(l); luces.push(l);
    }
  }

  // ---------- Nubes y bruma ----------
  const texNubes = [1, 2, 3, 4].map(n => texturaNube(n * 977));
  const matNubes = texNubes.map(t => new THREE.SpriteMaterial({ map: t, transparent: true, depthWrite: false, opacity: 0, color: '#FFFFFF' }));
  const matBruma = texNubes.map(t => new THREE.SpriteMaterial({ map: t, transparent: true, depthWrite: false, opacity: 0, color: '#FFFFFF' }));
  const matAlta = texNubes.map(t => new THREE.SpriteMaterial({ map: t, transparent: true, depthWrite: false, opacity: 0, color: '#FFFFFF', fog: false }));
  const nubes = [], brumas = [], altas = [], velo = [];
  for (let i = 0; i < 150; i++) {
    const s = new THREE.Sprite(matNubes[i % 4]);
    const sc = 110 + azar() * 190;
    s.scale.set(sc * 1.6, sc * .7, 1);
    s.position.set((azar() - .5) * 1500, 14 + azar() * 12, 240 - azar() * 1150);
    escena.add(s); nubes.push({ s, x: s.position.x, v: 2 + azar() * 3 });
  }
  for (let i = 0; i < 80; i++) {
    const s = new THREE.Sprite(matBruma[i % 4]);
    const sc = 70 + azar() * 130;
    s.scale.set(sc * 1.8, sc * .5, 1);
    s.position.set((azar() - .5) * 1100, 1 + azar() * 9, 200 - azar() * 1000);
    escena.add(s); brumas.push({ s, x: s.position.x, v: 1 + azar() * 2 });
  }
  // Capa alta de nubes que la cámara atraviesa al llegar a la página
  const INI_INTRO = new THREE.Vector3(260, 560, 620);
  const FIN_INTRO = new THREE.Vector3(...TOMAS[0].pos);
  for (let i = 0; i < 70; i++) {
    const s = new THREE.Sprite(matAlta[i % 4]);
    const sc = 120 + azar() * 200;
    s.scale.set(sc * 1.5, sc * .8, 1);
    const u = .2 + azar() * .55;
    s.position.lerpVectors(INI_INTRO, FIN_INTRO, u).add(V((azar() - .5) * 320, (azar() - .5) * 60, (azar() - .5) * 260));
    escena.add(s); altas.push(s);
  }
  // Velo que cubre la cámara en el paso de la portada a la vista de dron
  for (let i = 0; i < 26; i++) {
    const s = new THREE.Sprite(matAlta[i % 4]);
    const sc = 50 + azar() * 70;
    s.scale.set(sc * 1.5, sc * .9, 1);
    velo.push({ s, local: V((azar() - .5) * 110, (azar() - .5) * 60, -25 - azar() * 70), v: (azar() - .5) * 8 });
    escena.add(s);
  }

  // ---------- Rayos de luz sobre la cumbre ----------
  const texR = texturaRayo();
  const rayos = [[-40, 26, 1], [42, 40, .8], [10, 14, 1.15], [96, 22, .55], [-110, 18, .5]].map(([x, w, f]) => {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(w, 1700), new THREE.MeshBasicMaterial({ map: texR, transparent: true, opacity: 0, blending: THREE.AdditiveBlending, depthWrite: false, fog: false, color: '#FFD6A8' }));
    m.position.set(x + 60, 700, -1500);
    escena.add(m);
    return { m, f, fase: azar() * 6 };
  });

  // ---------- Sol ----------
  const POS_SOL = new THREE.Vector3(-470, 200, -2900);
  uCielo.dirBrillo.value.copy(POS_SOL).normalize();
  const texSol = (() => {
    const c = document.createElement('canvas'); c.width = c.height = 512;
    const g = c.getContext('2d');
    const r = g.createRadialGradient(256, 256, 0, 256, 256, 256);
    r.addColorStop(0, 'rgba(255,250,235,1)'); r.addColorStop(.16, 'rgba(255,236,190,1)'); r.addColorStop(.19, 'rgba(255,190,110,.62)');
    r.addColorStop(.4, 'rgba(255,140,80,.2)'); r.addColorStop(1, 'rgba(255,120,70,0)');
    g.fillStyle = r; g.fillRect(0, 0, 512, 512);
    const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t;
  })();
  const matSol = new THREE.SpriteMaterial({ map: texSol, transparent: true, opacity: 0, depthWrite: false, blending: THREE.AdditiveBlending, fog: false });
  const discoSol = new THREE.Sprite(matSol);
  discoSol.scale.set(1300, 1300, 1); discoSol.position.copy(POS_SOL); discoSol.renderOrder = -5;
  escena.add(discoSol);

  // ---------- Partículas finas en el aire ----------
  const N_POLVO = 900, pos = new Float32Array(N_POLVO * 3);
  for (let i = 0; i < N_POLVO; i++) { pos[i * 3] = (azar() - .5) * 260; pos[i * 3 + 1] = azar() * 90; pos[i * 3 + 2] = 200 - azar() * 520; }
  const geoPolvo = new THREE.BufferGeometry();
  geoPolvo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  const matPolvo = new THREE.PointsMaterial({ color: '#FFE6C4', size: .3, transparent: true, opacity: 0, depthWrite: false, sizeAttenuation: true });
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
    const A = TOMAS[i], B = TOMAS[j], de = o => camara.aspect < .85 && o.movil || o.pos;
    // De la portada a la vista de dron: las nubes tapan la cámara y la obra vuelve a empezar
    const paso = i === T.inicio;
    // Hacia la subestación y de regreso, la cámara pasa por arriba de las torres
    const pos = lerp3(de(A), de(B), t);
    if (i === T.linea || i === T.proteccion) pos[1] += Math.sin(Math.PI * t0) * 55;
    return {
      pos, mira: lerp3(A.mira, B.mira, t), fov: lerp(A.fov, B.fov, t), dx: lerp(A.dx, B.dx, t), dy: lerp(A.dy, B.dy, t),
      cielo: [0, 1, 2].map(k => '#' + mezclaHex(A.cielo[k], B.cielo[k], t)),
      niebla: ['#' + mezclaHex(A.niebla[0], B.niebla[0], t), lerp(A.niebla[1], B.niebla[1], t), lerp(A.niebla[2], B.niebla[2], t)],
      sol: ['#' + mezclaHex(A.sol[0], B.sol[0], t), lerp(A.sol[1], B.sol[1], t)],
      hemi: ['#' + mezclaHex(A.hemi[0], B.hemi[0], t), '#' + mezclaHex(A.hemi[1], B.hemi[1], t), lerp(A.hemi[2], B.hemi[2], t)],
      rayos: lerp(A.rayos, B.rayos, t), nubes: lerp(A.nubes, B.nubes, t), bruma: lerp(A.bruma, B.bruma, t),
      polvo: lerp(A.polvo, B.polvo, t), pulsos: lerp(A.pulsos, B.pulsos, t), disco: lerp(A.disco, B.disco, t),
      obra: paso ? (t0 < .5 ? A.obra : B.obra) : lerp(A.obra, B.obra, t), luces: lerp(A.luces, B.luces, t),
      velo: paso ? Math.pow(Math.sin(Math.PI * t0), .7) : 0
    };
  }

  // ---------- Etiquetas ----------
  const vEt = new THREE.Vector3();
  const etiquetas = capa ? ETIQUETAS.map(([toma, p, titulo, dato, lado, desde, forma]) => {
    const el = document.createElement('div');
    el.className = 'etiqueta' + (lado ? ' ' + lado : '');
    el.innerHTML = `<i></i><span><b>${titulo}</b><em>${dato}</em></span>`;
    capa.appendChild(el);
    return { toma, p: new THREE.Vector3(...p), el, vis: false, izq: lado === 'izq', desde, forma, ancho: el.lastChild.offsetWidth + 40, cuelga: titulo === 'Boya de aviso' };
  }) : [];

  // ---------- Bucle ----------
  let montaje = 1, enPausa = false, firma = '', fases = 'vertical', equipo = 'conjunto', extra = 0, extraVista = 0;
  let anchoL = 1, altoL = 1, objetivo = 0, actual = 0, t = 0, visible = true;
  const mover = !matchMedia('(prefers-reduced-motion: reduce)').matches;
  const reloj = new THREE.Clock();
  const mira = new THREE.Vector3(), vTmp = new THREE.Vector3();
  let ratonX = 0, ratonY = 0, rx = 0, ry = 0;
  const directo = /[?&]directo/.test(location.search);   // para revisar cada toma sin transiciones
  let intro = mover && !directo && scrollY < 40 ? 0 : 1;   // 0 → 1: llegada entre nubes
  if (mover) addEventListener('pointermove', e => { ratonX = e.clientX / innerWidth - .5; ratonY = e.clientY / innerHeight - .5; }, { passive: true });

  function medir() {
    anchoL = Math.max(1, innerWidth); altoL = Math.max(1, innerHeight);
    renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 1.5));
    renderer.setSize(anchoL, altoL, false);
    camara.aspect = anchoL / altoL;
  }

  function cuadro() {
    requestAnimationFrame(cuadro);
    const real = Math.min(reloj.getDelta(), .5), dt = Math.min(real, .05);   // la cámara avanza con tiempo real aunque el equipo sea lento
    if (!visible || enPausa) return;
    if (mover) t += dt;
    if (intro < 1) intro = Math.min(1, intro + real / (objetivo > .6 ? 1 : 4.2));
    const e = 1 - Math.pow(1 - intro, 3);
    actual += (objetivo - actual) * (mover && !directo ? 1 - Math.exp(-real * 3.2) : 1);
    rx += (ratonX - rx) * Math.min(1, dt * 2); ry += (ratonY - ry) * Math.min(1, dt * 2);
    const k = toma(actual);
    const estrecho = camara.aspect < .85;
    // Acercamiento al equipo elegido en la parada de la subestación
    { const A = ACERCA[equipo], v = mover && !directo ? 1 - Math.exp(-real * 3) : 1;
      if (A) { const w = acercado.peso < .02 ? 1 : v; for (let n = 0; n < 3; n++) { acercado.pos[n] += (A[0][n] - acercado.pos[n]) * w; acercado.mira[n] += (A[1][n] - acercado.mira[n]) * w; } }
      acercado.peso += ((A ? 1 : 0) - acercado.peso) * v;
      const w = acercado.peso * suave(.6, 0, Math.abs(actual - T.subestacion));
      if (w > .001) { k.pos = lerp3(k.pos, acercado.pos, w); k.mira = lerp3(k.mira, acercado.mira, w); } }

    camara.fov = k.fov * (estrecho ? 1.45 : 1);
    const ancha = anchoL > 900;
    camara.setViewOffset(anchoL, altoL, ancha ? -k.dx * anchoL : 0, ancha ? 0 : k.dy * altoL, anchoL, altoL);
    camara.position.set(k.pos[0] + Math.sin(t * .18) * .8 + rx * 2.5, k.pos[1] + Math.sin(t * .27) * .35 - ry * 1.2, k.pos[2]);
    if (e < 1) camara.position.lerpVectors(INI_INTRO, camara.position, e);
    mira.set(k.mira[0] + rx * 6, k.mira[1] - ry * 3, k.mira[2]);
    if (e < 1) mira.y -= (1 - e) * 260;
    camara.lookAt(mira);
    camara.updateProjectionMatrix();
    camara.updateMatrixWorld();

    uCielo.arriba.value.copy(hex3(k.cielo[0])); uCielo.horizonte.value.copy(hex3(k.cielo[1])); uCielo.brillo.value.copy(hex3(k.cielo[2]));
    escena.fog.color.set(k.niebla[0]); escena.fog.near = k.niebla[1]; escena.fog.far = k.niebla[2];
    sol.color.set(k.sol[0]); sol.intensity = k.sol[1];
    hemi.color.set(k.hemi[0]); hemi.groundColor.set(k.hemi[1]); hemi.intensity = k.hemi[2];

    // Obra: las torres suben una tras otra y luego avanza el tendido
    const obra = k.obra;
    let alto0 = 1;
    torres.forEach((tr, i) => {
      let p = lim((obra / .7 - i * .08) / .6);
      // En la parada de la torre, la primera sigue el control de la página
      if (i === 0) { p += (montaje - p) * suave(1, .45, Math.abs(actual - T.torre)); alto0 = p; }
      tr.corte.constant = p >= 1 ? ALTO_TORRE + 5 : p * ALTO_TORRE;
    });
    const tend = suave(.7, 1, obra);
    corteTendido.constant = -(Z_INI + 2 - (Z_INI - Z_FIN + 12) * tend);
    const cercaDe = n => suave(1, .4, Math.abs(actual - n));
    // Muestra de aislamiento y forma de la torre
    const conMuestra = Math.abs(actual - T.aislamiento) < .5, forma = Math.abs(actual - T.torre) < .5 ? fases : 'vertical';
    const enEsfera = Math.abs(actual - T.esfera) < .5;
    bola.visible = enEsfera; bayonetas.visible = conBayonetas || !enEsfera;
    const filtro = Math.abs(actual - T.subestacion) < .5 ? equipo : enEsfera ? (conBayonetas ? 'con' : 'sin') : forma;
    muestra.visible = conMuestra; torres[0].aislan.visible = !conMuestra;
    torres.forEach((tr, i) => { if (i) tr.t.visible = !conMuestra; });   // sin torres detrás de la burbuja
    for (const [n, g] of Object.entries(formas)) g.visible = n === forma;
    extraVista += (extra - extraVista) * (mover && !directo ? Math.min(1, dt * 5) : 1);
    colgar(extraVista * cercaDe(T.flecha));
    grua.visible = obra < .9 && !conMuestra;
    grua.userData.subir(alto0 * ALTO_TORRE);
    const nueva = `${obra.toFixed(3)}|${alto0.toFixed(3)}|${forma}|${conMuestra}|${bayonetas.visible}`;
    if (nueva !== firma) { firma = nueva; renderer.shadowMap.needsUpdate = true; }

    matNubes.forEach(m => { m.opacity = k.nubes * .5; m.color.set(k.niebla[0]).lerp(cB.set('#FFFFFF'), .55); });
    const bajo = lim(1 - (camara.position.y - 18) / 50);
    matBruma.forEach(m => { m.opacity = k.bruma * .4 * bajo; m.color.set(k.niebla[0]).lerp(cB.set('#FFFFFF'), .35); });
    const alta = e < 1 ? Math.min(1, (1 - e) * 2.2) : 0;
    const veloO = Math.max(k.velo, 0);
    matAlta.forEach(m => { m.opacity = Math.max(alta, veloO) * .9; m.color.set(k.niebla[0]).lerp(cB.set('#E9E2EA'), .6); });
    for (const s of altas) s.visible = alta > .01;
    for (const v of velo) {
      v.s.visible = veloO > .01;
      if (v.s.visible) { vTmp.copy(v.local); vTmp.x += Math.sin(t * .2) * v.v; v.s.position.copy(vTmp.applyMatrix4(camara.matrixWorld)); }
    }
    for (const n of nubes) n.s.position.x = n.x + ((t * n.v) % 300) - 150;
    for (const n of brumas) n.s.position.x = n.x + Math.sin(t * .05 * n.v) * 40;
    for (const r of rayos) r.m.material.opacity = k.rayos * r.f * (.34 + .12 * Math.sin(t * .5 + r.fase));
    matPolvo.opacity = k.polvo * .55;
    matSol.opacity = k.disco * (.92 + .05 * Math.sin(t * .6));
    polvo.position.y = -((t * 1.2) % 30);
    polvo.position.z = camara.position.z - 40;
    const pul = k.pulsos * suave(.97, 1, obra);
    matPulso.opacity = pul; matHalo.opacity = pul * .9;
    for (const p of pulsos) { p.m.visible = pul > .01; if (p.m.visible) { p.m.position.copy(enRuta(p.ruta, (t * .03 + p.fase) % 1)); p.m.visible = p.m.position.distanceTo(camara.position) < 260; } }
    // Reflectores: parpadeo leve, como lámparas de descarga
    const lz = k.luces;
    matFaro.opacity = lz * (.95 + .04 * Math.sin(t * 13));
    matCono.opacity = lz * .07;
    for (const l of luces) l.intensity = lz * 200;

    if (directo && window.__sin) { for (const [nombre, obj] of Object.entries({ bruma: brumas.map(b => b.s), nubes: nubes.map(n => n.s), sol: [discoSol], polvo: [polvo], rayos: rayos.map(r => r.m), pinos: [escena.getObjectByName('pinos')], suelo: [suelo] })) for (const o of obj) if (o) o.visible = !window.__sin.includes(nombre); }
    if (directo) window.__estado = { actual, obra, cortes: torres.map(x => x.corte.constant), tend: corteTendido.constant };
    renderer.render(escena, camara);
    for (const et of etiquetas) {
      const o = Math.max(0, 1 - Math.abs(actual - et.toma) * 2.4) * e;
      if (o < .01) { if (et.vis) { et.el.style.opacity = 0; et.vis = false; } continue; }
      vEt.copy(et.p); if (et.cuelga) vEt.y -= bajaActual;
      vEt.project(camara);
      const x = (vEt.x + 1) / 2 * anchoL, y = (1 - vEt.y) / 2 * altoL;
      const libre = ancha ? anchoL * .42 : 8, ocupa = et.ancho;   // la ficha tapa la izquierda
      const cabeIzq = x - ocupa > libre && x < anchoL - 10, cabeDer = x > libre && x + ocupa < anchoL;
      const izq = et.izq ? cabeIzq || !cabeDer : !cabeDer && cabeIzq;   // si no cabe de su lado, se pasa al otro
      if (izq !== et.puesta) { et.puesta = izq; et.el.classList.toggle('izq', izq); }
      const dentro = vEt.z < 1 && y > 120 && y < (ancha ? altoL - 30 : altoL * .5)
        && (cabeIzq || cabeDer)
        && (!et.forma || et.forma.includes(filtro))
        && !(et.desde > alto0 * ALTO_TORRE + .1);
      et.el.style.opacity = dentro ? o : 0; et.vis = dentro;
      if (dentro) et.el.style.transform = `translate3d(${x.toFixed(1)}px, ${y.toFixed(1)}px, 0)`;
    }
  }

  medir();
  addEventListener('resize', medir);
  document.addEventListener('visibilitychange', () => { visible = !document.hidden; });
  requestAnimationFrame(cuadro);
  return {
    fijar(f) { objetivo = f; },
    montar(v) { montaje = v; },          // 0 a 1: avance de la primera torre
    ver(e) { equipo = e; },              // equipo de la subestación al que se acerca la cámara
    rodar,                               // (x, radio, con bayonetas) → 'equipo', 'bayoneta' o 'suelo'
    acomodar(f) { fases = f; },          // 'vertical', 'horizontal' o 'delta'
    aislar,                              // (piezas, aire en m) → true si la distancia cabe en la torre
    colgarMas(m) { extra = m; },         // metros de flecha de más en la parada de la flecha
    pausar(p) { enPausa = p; }
  };
}
