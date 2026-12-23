/* Ilustraciones de línea para las tarjetas de temas y el recorrido de la energía.
   Cada trazo se dibuja solo (stroke-dashoffset) y luego entran los rellenos. */
(function () {
  const r1 = v => (typeof v === 'number' ? Math.round(v * 10) / 10 : v);
  const p = (s, ...v) => s.reduce((a, x, i) => a + x + (i < v.length ? r1(v[i]) : ''), '');
  const sty = (d, extra = '') => `style="--d:${r1(d)}s;--k:${(d / 2.6).toFixed(2)};${extra}"`;
  const T = (d, del, cls = 't', extra = '') => `<path class="${cls}" pathLength="1" d="${d}" ${sty(del, extra)}/>`;
  const F = (d, del, cls = 'f', extra = '') => `<path class="${cls}" d="${d}" ${sty(del, extra)}/>`;
  const circ = (cx, cy, r) => p`M${cx - r} ${cy}a${r} ${r} 0 1 0 ${2 * r} 0a${r} ${r} 0 1 0 ${-2 * r} 0z`;
  const elip = (cx, cy, rx, ry) => p`M${cx - rx} ${cy}a${rx} ${ry} 0 1 0 ${2 * rx} 0a${rx} ${ry} 0 1 0 ${-2 * rx} 0z`;
  const rect = (x, y, w, h, rr = 0) => rr
    ? p`M${x + rr} ${y}H${x + w - rr}Q${x + w} ${y} ${x + w} ${y + rr}V${y + h - rr}Q${x + w} ${y + h} ${x + w - rr} ${y + h}H${x + rr}Q${x} ${y + h} ${x} ${y + h - rr}V${y + rr}Q${x} ${y} ${x + rr} ${y}z`
    : p`M${x} ${y}H${x + w}V${y + h}H${x}z`;
  const svg = (W, H, cuerpo) => `<svg viewBox="0 0 ${W} ${H}" preserveAspectRatio="xMidYMax slice" aria-hidden="true" focusable="false">${cuerpo}</svg>`;

  function suelo(W, gy, d = 0) {
    return F(p`M0 ${gy}C${W * .18} ${gy - 26} ${W * .32} ${gy - 6} ${W * .5} ${gy - 17}S${W * .84} ${gy - 30} ${W} ${gy - 11}V${gy}H0z`, d, 'f s') +
      T(p`M0 ${gy}H${W}`, d);
  }
  function sol(cx, cy, r, d = 0) { return `<circle class="f b sol" cx="${cx}" cy="${cy}" r="${r}" ${sty(d)}/>`; }
  function discos(x, y, n, paso, rx, ry, d) {
    let s = '';
    for (let i = 0; i < n; i++) s += F(elip(x, y + paso * (i + 1), rx, ry), d, 'f v');
    return s;
  }
  // Torre de celosía de doble circuito. Devuelve el dibujo y los puntos donde cuelgan los cables.
  function torre(x, y, h, s, d) {
    const wb = 30 * s, wt = 7 * s, top = y - h * .82, n = 5;
    const w = t => wb + (wt - wb) * t, yy = t => y - (y - top) * t;
    let a = p`M${x - wb / 2} ${y}L${x - wt / 2} ${top}M${x + wb / 2} ${y}L${x + wt / 2} ${top}`;
    for (let i = 0; i < n; i++) {
      const t0 = i / n, t1 = (i + 1) / n;
      a += p`M${x - w(t0) / 2} ${yy(t0)}L${x + w(t1) / 2} ${yy(t1)}M${x + w(t0) / 2} ${yy(t0)}L${x - w(t1) / 2} ${yy(t1)}`;
    }
    a += p`M${x - wt / 2} ${top}L${x} ${y - h}L${x + wt / 2} ${top}`;
    const a1 = y - h * .62, w1 = 46 * s, w2 = 34 * s, L = 11 * s;
    let b = p`M${x - w1 / 2} ${a1}H${x + w1 / 2}M${x - w1 / 2} ${a1}L${x - w(.66) / 2} ${yy(.66)}M${x + w1 / 2} ${a1}L${x + w(.66) / 2} ${yy(.66)}`;
    b += p`M${x - w2 / 2} ${top}H${x + w2 / 2}M${x - w2 / 2} ${top}L${x - w(.9) / 2} ${yy(.9)}M${x + w2 / 2} ${top}L${x + w(.9) / 2} ${yy(.9)}`;
    const puntas = [[x - w1 / 2, a1], [x + w1 / 2, a1], [x - w2 / 2, top], [x + w2 / 2, top]];
    let c = '', ds = '';
    puntas.forEach(([px, py]) => { c += p`M${px} ${py}V${py + L}`; ds += discos(px, py, 3, L / 4, 2.8 * s, 1.05 * s, d + .5); });
    return { svg: T(a, d) + T(b, d + .25) + T(c, d + .45) + ds, att: puntas.map(([px, py]) => [px, py + L]) };
  }
  function cable(a, b, comba, d, pulso = false, v = 3.2, extra = '') {
    const dd = p`M${a[0]} ${a[1]}Q${(a[0] + b[0]) / 2} ${(a[1] + b[1]) / 2 + comba} ${b[0]} ${b[1]}`;
    return T(dd, d, 't fino') + (pulso ? T(dd, d, 'p' + extra, `--v:${v}s`) : '');
  }
  function cables(A, B, comba, d, pulsos = [1, 2], v = 3.2) {
    return A.att.map((a, i) => cable(a, B.att[i], comba, d + i * .05, pulsos.includes(i), v + i * .3)).join('');
  }
  function eolica(x, y, h, s, d, v = 7) {
    const hy = y - h, L = h * .6;
    let o = T(p`M${x - 3 * s} ${y}L${x - 1.2 * s} ${hy}M${x + 3 * s} ${y}L${x + 1.2 * s} ${hy}`, d);
    o += T(p`M${x - 2 * s} ${hy - 2.6 * s}h${9 * s}a${2.6 * s} ${2.6 * s} 0 0 1 0 ${5.2 * s}h${-9 * s}z`, d + .3);
    const aspa = p`M${x} ${hy}C${x + 3.2 * s} ${hy - L * .3} ${x + 2.4 * s} ${hy - L * .74} ${x + .6 * s} ${hy - L}C${x - .5 * s} ${hy - L * .7} ${x - 1.6 * s} ${hy - L * .35} ${x} ${hy}z`;
    const aspas = [0, 120, 240].map(r => `<path class="t" pathLength="1" d="${aspa}" transform="rotate(${r} ${x} ${hy})" ${sty(d + .5)}/>`).join('');
    return o + `<g class="g" style="transform-origin:${r1(x)}px ${r1(hy)}px;--v:${v}s">${aspas}${F(circ(x, hy, 2.2 * s), d + .6)}</g>`;
  }
  function generador(x, y, s, d) {
    const w = 70 * s, h = 40 * s, x0 = x - w / 2, y0 = y - h, cx = x0 + 52 * s, cy = y0 + h / 2, R = 12 * s;
    const cuerpo = p`M${x0} ${y}V${y0 + 8 * s}Q${x0} ${y0} ${x0 + 8 * s} ${y0}H${x0 + w - 8 * s}Q${x0 + w} ${y0} ${x0 + w} ${y0 + 8 * s}V${y}`;
    let o = F(cuerpo + 'z', d, 'f s') + T(cuerpo, d);
    o += T(p`M${x0 + 12 * s} ${y0}V${y}M${x0 + 22 * s} ${y0}V${y}M${x0 + 32 * s} ${y0}V${y}`, d + .3);
    o += T(p`M${x0 - 46 * s} ${y}H${x0 + w + 8 * s}`, d);
    o += T(p`M${x0} ${cy}H${x0 - 12 * s}M${x0 - 12 * s} ${y0 + h * .18}L${x0 - 40 * s} ${y0 - 2 * s}V${y}L${x0 - 12 * s} ${y0 + h * .82}z`, d + .35);
    o += F(circ(cx, cy, R), d + .4, 'f b') + T(circ(cx, cy, R), d + .4);
    o += `<g class="g" style="transform-origin:${r1(cx)}px ${r1(cy)}px;--v:2.4s">` +
      T(p`M${cx - R * .72} ${cy}H${cx + R * .72}M${cx} ${cy - R * .72}V${cy + R * .72}`, d + .55) + F(circ(cx, cy, 2.4 * s), d + .6) + '</g>';
    return { svg: o, salida: [x0 + 26 * s, y0] };
  }
  function trafo(x, y, s, d) {
    const w = 50 * s, h = 38 * s, x0 = x - w / 2, y0 = y - h;
    let o = F(rect(x0, y0, w, h, 3 * s), d, 'f s') + T(rect(x0, y0, w, h, 3 * s), d);
    o += T(p`M${x0} ${y0 + 6 * s}H${x0 - 10 * s}V${y - 4 * s}H${x0}M${x0 + w} ${y0 + 6 * s}H${x0 + w + 10 * s}V${y - 4 * s}H${x0 + w}`, d + .2);
    o += T(p`M${x0 - 3.5 * s} ${y0 + 6 * s}V${y - 4 * s}M${x0 - 6.5 * s} ${y0 + 6 * s}V${y - 4 * s}M${x0 + w + 3.5 * s} ${y0 + 6 * s}V${y - 4 * s}M${x0 + w + 6.5 * s} ${y0 + 6 * s}V${y - 4 * s}`, d + .3);
    const att = [];
    [-15, 0, 15].forEach(k => {
      const bx = x + k * s;
      o += T(p`M${bx} ${y0}V${y0 - 20 * s}`, d + .4) + discos(bx, y0 - 22 * s, 4, 4 * s, 3.8 * s, 1.3 * s, d + .5);
      att.push([bx, y0 - 20 * s]);
    });
    return { svg: o, att };
  }
  function apartarrayos(x, y, h, s, d) {
    let o = T(p`M${x - 7 * s} ${y}H${x + 7 * s}M${x} ${y}V${y - h}`, d) + discos(x, y - h, Math.floor(h / (6 * s)) - 1, 6 * s, 4.6 * s, 1.5 * s, d + .4);
    o += `<circle class="f n brilla" cx="${r1(x)}" cy="${r1(y - h)}" r="${r1(3.4 * s)}" ${sty(d + .6)}/>`;
    return { svg: o, top: [x, y - h] };
  }
  function poste(x, y, h, s, d) {
    const ya = y - h + 8 * s;
    let o = T(p`M${x - 2.4 * s} ${y}L${x - 1.5 * s} ${y - h}M${x + 2.4 * s} ${y}L${x + 1.5 * s} ${y - h}M${x - 26 * s} ${ya}H${x + 26 * s}M${x - 12 * s} ${ya}L${x} ${ya + 12 * s}L${x + 12 * s} ${ya}`, d);
    const att = [];
    [-22, 0, 22].forEach(k => {
      const px = x + k * s, base = k === 0 ? y - h : ya;
      o += T(p`M${px} ${base}V${base - 7 * s}`, d + .3) + F(elip(px, base - 3 * s, 3.2 * s, 1.2 * s), d + .4, 'f v') + F(elip(px, base - 6 * s, 2.6 * s, 1 * s), d + .4, 'f v');
      att.push([px, base - 7 * s]);
    });
    return { svg: o, att };
  }
  function nube(x, y, s, d) {
    const dd = p`M${x - 34 * s} ${y}H${x + 32 * s}A${10 * s} ${10 * s} 0 0 0 ${x + 30 * s} ${y - 19 * s}A${14 * s} ${14 * s} 0 0 0 ${x + 4 * s} ${y - 27 * s}A${13 * s} ${13 * s} 0 0 0 ${x - 20 * s} ${y - 20 * s}A${9 * s} ${9 * s} 0 0 0 ${x - 34 * s} ${y}z`;
    return F(dd, d, 'f b') + T(dd, d);
  }
  function rayo(x, y, s) {
    return `<path class="r" d="${p`M${x} ${y}l${-9 * s} ${17 * s}h${7 * s}l${-11 * s} ${21 * s}l${22 * s} ${-27 * s}h${-8 * s}l${8 * s} ${-11 * s}z`}"/>`;
  }
  function onda(x0, x1, yc, amp, ciclos, armonico = 0) {
    let d = '';
    for (let i = 0; i <= 120; i++) {
      const t = i / 120, x = x0 + (x1 - x0) * t, a = 2 * Math.PI * ciclos * t;
      const y = yc - amp * (Math.sin(a) + armonico * Math.sin(3 * a));
      d += (i ? 'L' : 'M') + r1(x) + ' ' + r1(y);
    }
    return d;
  }
  function estrella(cx, cy, r, d) {
    return F(p`M${cx} ${cy - r}Q${cx + r * .18} ${cy - r * .18} ${cx + r} ${cy}Q${cx + r * .18} ${cy + r * .18} ${cx} ${cy + r}Q${cx - r * .18} ${cy + r * .18} ${cx - r} ${cy}Q${cx - r * .18} ${cy - r * .18} ${cx} ${cy - r}z`, d, 'f n brilla');
  }
  function lineasCodigo(x, y, anchos, paso, d) {
    return anchos.map((w, i) => `<rect class="y" x="${r1(x)}" y="${r1(y + i * paso)}" width="${r1(w)}" height="${r1(paso * .42)}" rx="${r1(paso * .2)}" ${sty(d + i * .25)}/>`).join('');
  }
  function monitor(x, yb, w, h, s, d) {
    const x0 = x - w / 2, y0 = yb - h;
    let o = F(rect(x0, y0, w, h, 8 * s), d, 'f b') + T(rect(x0, y0, w, h, 8 * s), d);
    o += T(p`M${x - 10 * s} ${yb}L${x - 14 * s} ${yb + 12 * s}M${x + 10 * s} ${yb}L${x + 14 * s} ${yb + 12 * s}M${x - 26 * s} ${yb + 12 * s}H${x + 26 * s}`, d + .2);
    return { svg: o, x0, y0 };
  }

  // ---------- Tarjetas ----------
  function lMatlab() {
    const W = 720, H = 180, gy = 156;
    let o = sol(642, 42, 17) + suelo(W, gy);
    const g = generador(96, gy, 1, .1);
    const tr = trafo(214, gy, .9, .3);
    const T1 = torre(332, gy, 122, 1, .5), T2 = torre(452, gy, 122, 1, .65), T3 = torre(572, gy, 122, 1, .8), T4 = torre(692, gy, 122, 1, .95);
    o += g.svg + tr.svg + T1.svg + T2.svg + T3.svg + T4.svg;
    o += cable(g.salida, tr.att[0], 8, .5, true, 2.6);
    o += cable(tr.att[1], T1.att[0], 10, .6, true, 2.8);
    o += cables(T1, T2, 9, .8) + cables(T2, T3, 9, 1) + cables(T3, T4, 9, 1.2);
    o += T(onda(300, 700, 30, 10, 3), 1.4) + T(onda(300, 700, 30, 10, 3), 1.4, 'p', '--v:3.6s');
    return svg(W, H, o);
  }
  function lMatpower() {
    const W = 360, H = 180, gy = 158;
    let o = suelo(W, gy);
    const N = { A: [62, 70], B: [168, 46], C: [282, 74], D: [116, 124], E: [234, 122] };
    const L = [['A', 'B'], ['B', 'C'], ['A', 'D'], ['B', 'E'], ['C', 'E'], ['D', 'E']];
    L.forEach(([a, b], i) => {
      const d = p`M${N[a][0]} ${N[a][1]}L${N[b][0]} ${N[b][1]}`;
      o += T(d, .2 + i * .1) + T(d, .2 + i * .1, 'p', `--v:${2.4 + i * .35}s`);
    });
    Object.entries(N).forEach(([k, [x, y]], i) => {
      o += F(circ(x, y, 10), .4 + i * .1, 'f b') + T(circ(x, y, 10), .4 + i * .1) + T(p`M${x - 5} ${y}H${x + 5}`, .5 + i * .1);
    });
    [['A', -1], ['C', 1]].forEach(([k, lado], i) => {
      const [x, y] = N[k], gx = x + lado * 22, gy2 = y - 22;
      o += T(p`M${x + lado * 7} ${y - 7}L${gx - lado * 6} ${gy2 + 6}`, .9) + F(circ(gx, gy2, 8), 1, 'f b') + T(circ(gx, gy2, 8), 1) +
        T(p`M${gx - 5} ${gy2}q2.5 -5 5 0t5 0`, 1.1);
    });
    ['D', 'E'].forEach(k => { const [x, y] = N[k]; o += T(p`M${x} ${y + 10}V${y + 24}M${x - 4} ${y + 19}L${x} ${y + 24}L${x + 4} ${y + 19}`, 1); });
    return svg(W, H, o);
  }
  function lPowerworld() {
    const W = 360, H = 180, gy = 156;
    let o = sol(318, 34, 13) + suelo(W, gy);
    o += eolica(48, gy, 100, .95, .1, 6) + eolica(104, gy, 72, .72, .25, 5);
    const T1 = torre(196, gy, 112, .85, .4), T2 = torre(300, gy, 112, .85, .55);
    o += T1.svg + T2.svg + cables(T1, T2, 8, .8);
    o += T2.att.map((a, i) => cable(a, [380, a[1] + 6], 6, 1 + i * .05, i === 1, 3)).join('');
    return svg(W, H, o);
  }
  function lIa() {
    const W = 360, H = 180, gy = 156;
    let o = suelo(W, gy);
    const m = monitor(150, gy - 16, 180, 104, 1, .1);
    o += m.svg;
    o += lineasCodigo(m.x0 + 14, m.y0 + 16, [52, 70, 40, 62, 34], 15, .9);
    const px0 = m.x0 + 96, py0 = m.y0 + 14;
    o += T(p`M${px0} ${py0}V${py0 + 74}H${px0 + 72}`, .6) + T(onda(px0 + 2, px0 + 70, py0 + 40, 16, 2), 1) + T(onda(px0 + 2, px0 + 70, py0 + 40, 16, 2), 1, 'p', '--v:2.6s');
    o += estrella(m.x0 + 172, m.y0 - 6, 9, 1.4);
    const T1 = torre(312, gy, 100, .72, .5);
    o += T1.svg + T1.att.map((a, i) => cable(a, [380, a[1] + 4], 5, .9, i === 2, 3)).join('');
    return svg(W, H, o);
  }
  function lFalla() {
    const W = 360, H = 180, gy = 156;
    let o = suelo(W, gy);
    const P1 = poste(92, gy, 104, 1, .1), P2 = poste(290, gy, 104, 1, .3);
    o += P1.svg + P2.svg;
    o += cable(P1.att[0], P2.att[0], 10, .6, true, 3) + cable(P1.att[1], P2.att[1], 10, .65, true, 3.4);
    o += P1.att.map((a, i) => cable([-20, a[1] + 6], a, 6, .5 + i * .05)).join('');
    const [bx, by] = P1.att[2];
    o += T(p`M${bx} ${by}Q${bx + 40} ${by + 8} ${bx + 62} ${gy - 52}T${bx + 96} ${gy}`, .8);
    const [ex, ey] = P2.att[2];
    o += T(p`M${ex} ${ey}Q${ex - 10} ${ey + 16} ${ex - 18} ${ey + 34}`, .9);
    const sx = bx + 96, sy = gy;
    o += `<circle class="f n chispa" cx="${sx}" cy="${sy - 2}" r="6" ${sty(1.4)}/>`;
    o += `<path class="k" d="${p`M${sx} ${sy - 4}l-7 -12M${sx} ${sy - 4}l3 -15M${sx} ${sy - 4}l10 -9M${sx} ${sy - 4}l-13 -3M${sx} ${sy - 4}l14 1`}"/>`;
    o += T(onda(196, 340, 36, 8, 2.5, .35), 1.2) + T(onda(196, 340, 36, 8, 2.5, .35), 1.2, 'p n', '--v:2.8s');
    return svg(W, H, o);
  }
  function lAislamiento() {
    // Composición casi cuadrada: lo principal son las tres cadenas de aisladores de suspensión
    const W = 640, H = 480, gy = 452, by = 104, xs = [236, 356, 476];
    let o = nube(540, 74, 1.35, .1) + suelo(W, gy, .2);
    // Torre a la izquierda y cruceta de celosía
    o += T(p`M96 ${gy}L122 ${by - 34}M152 ${gy}L128 ${by - 34}M122 ${by - 34}H128`, .3);
    let zz = '';
    for (let k = 0; k < 8; k++) { const y0 = gy - k * 44, y1 = y0 - 44; zz += p`M${96 + k * 3.2} ${y0}L${149 - (k + 1) * 3} ${y1}M${152 - k * 3} ${y0}L${99 + (k + 1) * 3.2} ${y1}`; }
    o += T(zz, .45, 't fino');
    o += T(p`M110 ${by}H560M110 ${by + 18}H540M560 ${by}L540 ${by + 18}`, .5);
    let cel = '';
    for (let x = 130; x < 540; x += 26) cel += p`M${x} ${by + 18}L${x + 13} ${by}L${x + 26} ${by + 18}`;
    o += T(cel, .65, 't fino');
    // Cadenas: herraje, 9 discos de vidrio y grapa con el conductor
    const pie = [];
    xs.forEach((x, i) => {
      const d = .8 + i * .15, y0 = by + 18, paso = 15, n = 9, yf = y0 + 10 + paso * (n + 1);
      o += T(p`M${x} ${y0}V${y0 + 10}M${x} ${yf - 6}V${yf + 6}`, d);
      o += T(p`M${x} ${y0 + 10}V${yf - 6}`, d, 't fino');
      o += discos(x, y0 + 10, n, paso, 21, 5.6, d + .2);
      o += T(p`M${x - 10} ${yf + 6}Q${x} ${yf + 16} ${x + 10} ${yf + 6}`, d + .3);
      pie.push([x, yf + 10]);
    });
    pie.forEach((a, i) => {
      o += cable([0, a[1] - 26], a, 10, 1.3 + i * .05) + cable(a, [W, a[1] - 30], 12, 1.35 + i * .05);
    });
    // Rayo que cae en la fase de en medio y la onda que corre por el conductor
    const m = pie[1];
    o += rayo(520, 92, 2.4);
    o += T(p`M${m[0]} ${m[1]}Q${(m[0] + W) / 2} ${m[1] - 15 + 12} ${W} ${m[1] - 30}`, 1.6, 'p n onda', '--v:3.6s');
    o += T(p`M${m[0]} ${m[1]}Q${m[0] / 2} ${m[1] - 13 + 10} 0 ${m[1] - 26}`, 1.6, 'p n onda', '--v:3.6s');
    o += `<circle class="r destello" cx="${r1(m[0])}" cy="${r1(m[1])}" r="12"/>`;
    // Abajo: apartarrayos protegiendo el transformador
    const ap = apartarrayos(300, gy, 104, 1.5, 1.6);
    const tr = trafo(470, gy, 1.9, 1.7);
    o += ap.svg + tr.svg + cable(ap.top, tr.att[0], 10, 1.9, true, 2.6);
    return svg(W, H, o).replace('xMidYMax slice', 'xMidYMid slice');
  }

  // ---------- Recorrido de la energía (escenas grandes) ----------
  function eGeneracion() {
    const W = 800, H = 500, gy = 440;
    let o = sol(640, 118, 46) + suelo(W, gy);
    o += generador(300, gy, 2.6, .1).svg;
    o += eolica(560, gy, 270, 2.1, .6, 7) + eolica(690, gy, 205, 1.6, .9, 6) + eolica(772, gy, 150, 1.2, 1.1, 5);
    return svg(W, H, o).replace('xMidYMax slice', 'xMidYMax meet');
  }
  function eTransmision() {
    const W = 800, H = 500, gy = 440;
    let o = suelo(W, gy);
    const T1 = torre(170, gy, 370, 2.6, .1), T2 = torre(460, gy, 255, 1.8, .4), T3 = torre(640, gy, 178, 1.25, .7), T4 = torre(758, gy, 126, .9, .9);
    o += T1.svg + T2.svg + T3.svg + T4.svg;
    o += cables(T1, T2, 26, .8, [0, 1, 2, 3], 2.8) + cables(T2, T3, 18, 1.1, [0, 1, 2, 3], 2.4) + cables(T3, T4, 12, 1.3, [1, 2], 2.2);
    return svg(W, H, o).replace('xMidYMax slice', 'xMidYMax meet');
  }
  function eSubestacion() {
    const W = 800, H = 500, gy = 440;
    let o = suelo(W, gy) + nube(150, 92, 1.6, .1);
    const by = gy - 282;
    o += T(p`M108 ${gy}V${by}M340 ${gy}V${by}M90 ${by}H358M108 ${by + 30}L140 ${by}M340 ${by + 30}L308 ${by}`, .2);
    const cad = [160, 224, 288].map(x => [x, by + 72]);
    cad.forEach(([x], i) => { o += T(p`M${x} ${by}V${by + 72}`, .5 + i * .1) + discos(x, by, 7, 9.6, 9, 3.2, .7); });
    o += T(p`M${cad[0][0]} ${cad[0][1]}H${cad[2][0]}`, .8, 't fino');
    const ap = apartarrayos(430, gy, 196, 2.2, .7);
    const tr = trafo(610, gy, 3.1, .9);
    o += ap.svg + tr.svg + cable(cad[2], ap.top, 22, 1) + cable(ap.top, tr.att[0], 18, 1.2, true, 2.6, ' n');
    o += cable([cad[0][0], cad[0][1]], [-40, cad[0][1] + 20], 14, .9, true, 2.8);
    return svg(W, H, o).replace('xMidYMax slice', 'xMidYMax meet');
  }
  function eCalculo() {
    const W = 800, H = 500, gy = 440;
    let o = suelo(W, gy);
    const m = monitor(400, gy - 40, 560, 330, 2, .1);
    o += m.svg;
    const x0 = m.x0 + 40, y0 = m.y0 + 40;
    // unifilar: generador, barra, línea, barra, carga
    o += F(circ(x0 + 30, y0 + 70, 22), .5, 'f b') + T(circ(x0 + 30, y0 + 70, 22), .5) + T(p`M${x0 + 16} ${y0 + 70}q7 -14 14 0t14 0`, .6);
    o += T(p`M${x0 + 52} ${y0 + 70}H${x0 + 96}M${x0 + 96} ${y0 + 36}V${y0 + 104}`, .7);
    o += T(p`M${x0 + 96} ${y0 + 70}H${x0 + 250}`, .9) + T(p`M${x0 + 96} ${y0 + 70}H${x0 + 250}`, .9, 'p', '--v:2.4s');
    o += T(p`M${x0 + 250} ${y0 + 36}V${y0 + 104}M${x0 + 250} ${y0 + 70}H${x0 + 290}V${y0 + 112}M${x0 + 280} ${y0 + 100}L${x0 + 290} ${y0 + 112}L${x0 + 300} ${y0 + 100}`, 1.1);
    o += lineasCodigo(x0, y0 + 150, [200, 260, 150, 230, 120], 24, 1.2);
    const px = m.x0 + 340, py = m.y0 + 40;
    o += T(p`M${px} ${py}V${py + 230}H${px + 190}`, .8);
    o += T(onda(px + 4, px + 186, py + 90, 46, 2.5), 1.2) + T(onda(px + 4, px + 186, py + 170, 22, 2.5, .25), 1.4, 't fino');
    o += T(onda(px + 4, px + 186, py + 90, 46, 2.5), 1.2, 'p', '--v:3s');
    o += estrella(m.x0 + 540, m.y0 - 10, 18, 1.6);
    return svg(W, H, o).replace('xMidYMax slice', 'xMidYMax meet');
  }

  window.LAMINAS = { matlab: lMatlab(), matpower: lMatpower(), powerworld: lPowerworld(), ia: lIa(), 'alta-impedancia': lFalla(), coordinacion: lAislamiento() };
  window.ESCENAS = [eGeneracion(), eTransmision(), eSubestacion(), eCalculo()];
})();
