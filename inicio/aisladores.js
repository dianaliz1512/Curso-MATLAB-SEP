/* Cadena de aisladores de suspensión de vidrio templado (tipo caperuza y vástago).
   Medidas reales a escala 1 = 100 mm: disco de 255 mm de diámetro y paso de 146 mm.
   Al bajar por la portada, la cadena se separa disco por disco, como un despiece. */
import * as THREE from './vendor/three.module.min.js';
import { RoomEnvironment } from './vendor/RoomEnvironment.js';

export function montarCadena(lienzo, { alAvance, fondo = '#EEE8DF', distancia = 1, alejar = 13 } = {}) {
  let renderer;
  try {
    renderer = new THREE.WebGLRenderer({ canvas: lienzo, antialias: true, alpha: false, powerPreference: 'high-performance' });
  } catch (e) {
    return null; // sin WebGL la portada se queda solo con texto
  }
  const FONDO = new THREE.Color(fondo);
  renderer.setClearColor(FONDO, 1);
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.05;
  renderer.outputColorSpace = THREE.SRGBColorSpace;

  const escena = new THREE.Scene();
  const pmrem = new THREE.PMREMGenerator(renderer);
  escena.environment = pmrem.fromScene(new RoomEnvironment(), 0.02).texture;

  const camara = new THREE.PerspectiveCamera(28, 1, 0.1, 200);
  camara.position.set(0, 0, 30);

  // Luz principal cálida desde arriba a la izquierda y un contraluz frío
  const clave = new THREE.DirectionalLight('#fff3e2', 2.2);
  clave.position.set(-8, 12, 10);
  escena.add(clave);
  const contra = new THREE.DirectionalLight('#cfe8ff', 1.4);
  contra.position.set(6, 4, -10);
  escena.add(contra);
  escena.add(new THREE.HemisphereLight('#ffffff', '#b9a892', 0.35));

  // ---------- Materiales ----------
  const vidrio = new THREE.MeshPhysicalMaterial({
    color: '#a9e2d4', transmission: 1, thickness: 0.9, roughness: 0.04, ior: 1.52,
    attenuationColor: '#1f7d6c', attenuationDistance: 1.3, clearcoat: 1, clearcoatRoughness: 0.03,
    specularIntensity: 1, envMapIntensity: 1.4,
  });
  const galvanizado = new THREE.MeshStandardMaterial({ color: '#b7bcc1', metalness: 1, roughness: 0.38, envMapIntensity: 1.1 });
  const cemento = new THREE.MeshStandardMaterial({ color: '#8d8a84', metalness: 0, roughness: 0.95 });
  const aluminio = new THREE.MeshStandardMaterial({ color: '#c9ccd0', metalness: 1, roughness: 0.32, map: texturaHilos() });

  // ---------- Geometrías ----------
  const suave = (pts, n = 120) => new THREE.CatmullRomCurve3(pts.map(([r, y]) => new THREE.Vector3(r, y, 0)), false, 'centripetal', 0.5)
    .getPoints(n).map(p => new THREE.Vector2(Math.max(p.x, 0.0001), p.y));

  // Perfil del disco: cara superior lisa, borde redondeado y costillas abajo para alargar la distancia de fuga
  const perfilDisco = suave([
    [0.40, 0.36], [0.60, 0.28], [0.84, 0.15], [1.04, 0.02], [1.18, -0.08], [1.26, -0.14], [1.28, -0.19],
    [1.25, -0.23], [1.16, -0.21], [1.06, -0.19], [1.00, -0.27], [0.97, -0.42], [0.92, -0.43], [0.88, -0.28],
    [0.80, -0.21], [0.74, -0.32], [0.70, -0.50], [0.64, -0.51], [0.60, -0.34], [0.50, -0.26], [0.44, -0.34],
    [0.41, -0.46], [0.31, -0.50], [0.23, -0.44], [0.22, 0.10], [0.30, 0.34], [0.40, 0.36],
  ], 180);
  const geoDisco = new THREE.LatheGeometry(perfilDisco, 96);
  geoDisco.computeVertexNormals();

  // Caperuza de hierro galvanizado con su cuenca arriba
  const geoCaperuza = new THREE.LatheGeometry(suave([
    [0.001, 0.24], [0.30, 0.22], [0.45, 0.22], [0.48, 0.32], [0.485, 0.52], [0.45, 0.64], [0.36, 0.74],
    [0.26, 0.81], [0.22, 0.87], [0.20, 0.90], [0.001, 0.90],
  ], 80), 64);
  const geoCemento = new THREE.TorusGeometry(0.45, 0.035, 12, 64);
  const geoVastago = new THREE.CylinderGeometry(0.075, 0.085, 0.30, 24);
  const geoBola = new THREE.SphereGeometry(0.14, 32, 20);
  const geoAnillo = new THREE.TorusGeometry(0.34, 0.075, 20, 48);
  const geoCuenca = new THREE.LatheGeometry(suave([[0.001, -0.15], [0.22, -0.12], [0.26, 0.05], [0.22, 0.22], [0.15, 0.27], [0.001, 0.27]], 40), 40);

  const PASO = 1.46, N = 8;
  const pivote = new THREE.Group();
  const cadena = new THREE.Group();
  pivote.add(cadena);
  escena.add(pivote);

  // Herraje de arriba: anillo y eslabón
  const arriba = new THREE.Group();
  const anillo = new THREE.Mesh(geoAnillo, galvanizado);
  anillo.position.y = 1.55;
  const eslabon = new THREE.Mesh(new THREE.CylinderGeometry(0.09, 0.09, 0.55, 20), galvanizado);
  eslabon.position.y = 1.08;
  const bolaArriba = new THREE.Mesh(geoBola, galvanizado);
  bolaArriba.position.y = 0.86;
  arriba.add(anillo, eslabon, bolaArriba);
  cadena.add(arriba);

  const unidades = [];
  for (let i = 0; i < N; i++) {
    const u = new THREE.Group();
    u.add(new THREE.Mesh(geoDisco, vidrio));
    u.add(new THREE.Mesh(geoCaperuza, galvanizado));
    const c = new THREE.Mesh(geoCemento, cemento); c.rotation.x = Math.PI / 2; c.position.y = 0.23; u.add(c);
    const v = new THREE.Mesh(geoVastago, galvanizado); v.position.y = -0.56; u.add(v);
    const b = new THREE.Mesh(geoBola, galvanizado); b.position.y = -0.66; u.add(b);
    u.userData.base = -i * PASO;
    unidades.push(u);
    cadena.add(u);
  }

  // Herraje de abajo: cuenca, grapa de suspensión y el conductor
  const abajo = new THREE.Group();
  const cuenca = new THREE.Mesh(geoCuenca, galvanizado);
  cuenca.position.y = 0;
  const placa = new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.7, 0.5), galvanizado);
  placa.position.y = -0.55;
  const grapa = new THREE.Mesh(new THREE.CylinderGeometry(0.32, 0.32, 1.5, 40, 1, false, Math.PI * 0.1, Math.PI * 0.8), galvanizado);
  grapa.rotation.z = Math.PI / 2;
  grapa.position.y = -1.05;
  // Tramo corto de conductor, para que no cruce los textos de la portada
  const conductor = new THREE.Mesh(new THREE.CylinderGeometry(0.16, 0.16, 11, 48, 1, true), aluminio);
  conductor.rotation.z = Math.PI / 2;
  conductor.position.y = -1.05;
  const geoPunta = new THREE.SphereGeometry(0.16, 32, 16);
  const puntaIzq = new THREE.Mesh(geoPunta, galvanizado);
  const puntaDer = new THREE.Mesh(geoPunta, galvanizado);
  puntaIzq.position.set(-5.5, -1.05, 0); puntaDer.position.set(5.5, -1.05, 0);
  puntaIzq.scale.set(0.35, 1, 1); puntaDer.scale.set(0.35, 1, 1);
  abajo.add(cuenca, placa, grapa, conductor, puntaIzq, puntaDer);
  abajo.userData.base = -(N - 1) * PASO - 0.70;
  cadena.add(abajo);

  // Centro de la cadena en el origen
  const centro = (1.89 + abajo.userData.base - 1.37) / 2;
  cadena.position.y = -centro;

  // ---------- Animación ----------
  let t = 0, avance = 0, objetivo = 0, ancho = 1, alto = 1, visible = true, girar = !matchMedia('(prefers-reduced-motion: reduce)').matches;
  const reloj = new THREE.Clock();
  const suavizar = t => t * t * (3 - 2 * t);

  function medir() {
    const r = lienzo.getBoundingClientRect();
    ancho = Math.max(1, r.width); alto = Math.max(1, r.height);
    renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 2));
    renderer.setSize(ancho, alto, false);
    camara.aspect = ancho / alto;
    camara.updateProjectionMatrix();
  }

  function cuadro() {
    const dt = Math.min(reloj.getDelta(), 0.05);
    avance += (objetivo - avance) * Math.min(1, dt * 6);
    const p = suavizar(Math.min(1, Math.max(0, avance)));
    const extra = 0.95 * p; // separación adicional entre discos

    unidades.forEach((u, i) => {
      const k = i - (N - 1) / 2;
      u.position.y = u.userData.base - i * extra;
      u.position.x = Math.sin(i * 1.7) * 0.55 * p;
      u.position.z = Math.cos(i * 1.3) * 0.5 * p;
      u.rotation.y = i * 0.35 * p;
      u.rotation.z = k * 0.035 * p;
    });
    arriba.position.y = 0.9 * p;
    abajo.position.y = abajo.userData.base - (N - 1) * extra - 1.1 * p;
    cadena.position.y = -centro + ((N - 1) * extra + 1.1 * p - 0.9 * p) / 2;

    if (girar) t += dt;
    pivote.rotation.y = 0.35 + Math.sin(t * 0.22) * 0.3 + p * 0.5;
    abajo.rotation.y = -pivote.rotation.y; // el conductor se queda de frente, como en la línea
    pivote.rotation.x = 0.12 - 0.05 * p;
    pivote.rotation.z = -0.04 + 0.02 * p;

    // La cámara se aleja conforme se abre la cadena; en pantallas angostas, un poco más
    const ajuste = camara.aspect < 0.8 ? 1.25 : 1;
    camara.position.z = (38 * distancia + alejar * p) * ajuste;
    renderer.render(escena, camara);
  }

  function ciclo() {
    if (visible) cuadro();
    requestAnimationFrame(ciclo);
  }

  medir();
  addEventListener('resize', medir);
  if ('IntersectionObserver' in window) new IntersectionObserver(es => { visible = es[0].isIntersecting; }).observe(lienzo);
  requestAnimationFrame(ciclo);

  return {
    fijarAvance(v) { objetivo = v; if (alAvance) alAvance(v); },
  };
}

// Textura de los hilos de aluminio del conductor (ACSR), dibujada en un canvas
function texturaHilos() {
  const c = document.createElement('canvas');
  c.width = 256; c.height = 64;
  const g = c.getContext('2d');
  g.fillStyle = '#cfd2d6'; g.fillRect(0, 0, 256, 64);
  for (let x = -64; x < 320; x += 16) {
    const grad = g.createLinearGradient(x, 0, x + 16, 0);
    grad.addColorStop(0, '#9da2a8'); grad.addColorStop(0.5, '#eef0f2'); grad.addColorStop(1, '#9da2a8');
    g.fillStyle = grad;
    g.beginPath(); g.moveTo(x, 64); g.lineTo(x + 16, 64); g.lineTo(x + 32, 0); g.lineTo(x + 16, 0); g.closePath(); g.fill();
  }
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.repeat.set(1, 28);
  t.rotation = Math.PI / 2;
  return t;
}
