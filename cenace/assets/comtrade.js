/* Generador COMTRADE: el mismo cálculo de exportar_comtrade_falla.m, en el navegador.
   Comprobado contra falla_1F_demo_TC2000.dat: los 2304 × 7 enteros salen idénticos. */
(function (g) {
  const C = (re, im = 0) => ({ re, im });
  const add = (a, b) => C(a.re + b.re, a.im + b.im), sub = (a, b) => C(a.re - b.re, a.im - b.im);
  const mul = (a, b) => C(a.re * b.re - a.im * b.im, a.re * b.im + a.im * b.re);
  const div = (a, b) => { const d = b.re * b.re + b.im * b.im; return C((a.re * b.re + a.im * b.im) / d, (a.im * b.re - a.re * b.im) / d); };
  const sc = (a, k) => C(a.re * k, a.im * k), abs = a => Math.hypot(a.re, a.im), arg = a => Math.atan2(a.im, a.re);
  const pol = (m, th) => C(m * Math.cos(th), m * Math.sin(th));

  function inv(M) {                       // Gauss-Jordan con pivoteo parcial
    const n = M.length, A = M.map((r, i) => [...r, ...Array.from({ length: n }, (_, j) => C(i === j ? 1 : 0))]);
    for (let c = 0; c < n; c++) {
      let p = c; for (let r = c + 1; r < n; r++) if (abs(A[r][c]) > abs(A[p][c])) p = r;
      [A[c], A[p]] = [A[p], A[c]];
      const piv = A[c][c]; A[c] = A[c].map(x => div(x, piv));
      for (let r = 0; r < n; r++) if (r !== c) { const k = A[r][c]; A[r] = A[r].map((x, j) => sub(x, mul(k, A[c][j]))); }
    }
    return A.map(r => r.slice(n));
  }
  function zbus(ramas, n) {
    const Y = Array.from({ length: n }, (_, i) => Array.from({ length: n }, (_, j) => C(i === j ? 1e-9 : 0)));
    for (const [i, j, z] of ramas) {
      const y = div(C(1), z); Y[i - 1][i - 1] = add(Y[i - 1][i - 1], y);
      if (j > 0) { Y[j - 1][j - 1] = add(Y[j - 1][j - 1], y); Y[i - 1][j - 1] = sub(Y[i - 1][j - 1], y); Y[j - 1][i - 1] = sub(Y[j - 1][i - 1], y); }
    }
    return inv(Y);
  }
  const zComplejo = (m, xr) => xr === Infinity ? C(0, m) : pol(m, Math.atan(xr));

  const BASE = { tipo: 2, bus: 2, con: 1, Rf: 0, XR: 15, ang: 0, RTC: [2000, 5], RTP: [480, 120], tPre: 0.2, tFalla: 0.3, tPost: 0.1, fs: 3840, limite: 32 };

  function generar(op) {
    const cfg = { ...BASE, ...op }, f = 60, w = 2 * Math.PI * f;
    const kV = [23, 0.48, 0.48, 0.48], Zb = kV.map(v => v * v / 100), Ib = kV.map(v => 100 / (Math.sqrt(3) * v));
    const zred = zComplejo(0.1, cfg.XR), zT = zComplejo(10, cfg.XR), zmot = C(0, 250), zcab = C(7.6823, 7.4219);
    const Iload = pol(0.8 * 0.5 / 100, -Math.acos(0.9));
    const r1 = [[1, 0, zred], [1, 2, zT], [2, 3, zcab], [2, 4, zcab], [3, 0, zmot], [4, 0, zmot]];
    const r0 = [[1, 0, zred], [2, 3, sc(zcab, 3)], [2, 4, sc(zcab, 3)]];
    if (cfg.con === 1) r0.push([2, 0, zT]); else if (cfg.con === 3) r0.push([1, 2, zT]);
    const Z1 = zbus(r1, 4), Z2 = Z1, Z0 = zbus(r0, 4);
    const k = cfg.bus - 1, zf = C(cfg.Rf / Zb[k]), z1 = Z1[k][k], z2 = Z2[k][k], z0 = Z0[k][k];
    let I012, zl;
    if (cfg.tipo === 1) { zl = add(z1, zf); const I1 = div(C(1), zl); I012 = [C(0), I1, C(0)]; }
    else if (cfg.tipo === 2) { zl = add(add(add(z1, z2), z0), sc(zf, 3)); const I0 = div(C(1), zl); I012 = [I0, I0, I0]; }
    else if (cfg.tipo === 3) { zl = add(add(z1, z2), zf); const I1 = div(C(1), zl); I012 = [C(0), I1, sc(I1, -1)]; }
    else {
      const zz = add(z0, sc(zf, 3)), par = div(mul(z2, zz), add(z2, zz)); zl = add(z1, par);
      const I1 = div(C(1), zl); I012 = [sc(div(mul(I1, z2), add(z2, zz)), -1), I1, sc(div(mul(I1, zz), add(z2, zz)), -1)];
    }
    const a = pol(1, 2 * Math.PI / 3), a2 = mul(a, a);
    const A = v => [add(add(v[0], v[1]), v[2]), add(add(v[0], mul(a2, v[1])), mul(a, v[2])), add(add(v[0], mul(a, v[1])), mul(a2, v[2]))];
    const V1 = Z1.map(r => sub(C(1), mul(r[k], I012[1]))), V2 = Z2.map(r => sc(mul(r[k], I012[2]), -1)), V0 = Z0.map(r => sc(mul(r[k], I012[0]), -1));
    let It = [C(0), div(sub(V1[0], V1[1]), zT), div(sub(V2[0], V2[1]), zT)];
    if (cfg.con === 1) It[0] = sc(div(V0[1], zT), -1); else if (cfg.con === 3) It[0] = div(sub(V0[0], V0[1]), zT);
    It = [It[0], add(It[1], Iload), It[2]];
    let Vs = [V0[1], V1[1], V2[1]];
    if (k === 0 && cfg.con <= 2) { const rot = [C(1), pol(1, -Math.PI / 6), pol(1, Math.PI / 6)]; It = It.map((x, i) => mul(x, rot[i])); Vs = Vs.map((x, i) => mul(x, rot[i])); }
    const kI = Ib[1] * 1000 / (cfg.RTC[0] / cfg.RTC[1]), kVs = (480 / Math.sqrt(3)) * cfg.RTP[1] / cfg.RTP[0];
    const IpreF = A([C(0), Iload, C(0)]).map(x => sc(x, kI)), VpreF = A([C(0), C(1), C(0)]).map(x => sc(x, kVs));
    const IfalF = A(It).map(x => sc(x, kI)), VfalF = A(Vs).map(x => sc(x, kVs));
    const tau = (zl.im / Math.max(zl.re, 1e-9)) / w;

    const N = Math.round((cfg.tPre + cfg.tFalla + cfg.tPost) * cfg.fs);
    const t0 = (Math.ceil(cfg.tPre * f) + cfg.ang / 360) / f, t1 = t0 + cfg.tFalla;
    const onda = (F, tt) => Math.SQRT2 * abs(F) * Math.cos(w * tt + arg(F));
    const t = new Float64Array(N), X = Array.from({ length: 7 }, () => new Float64Array(N));
    for (let n = 0; n < N; n++) {
      const tt = n / cfg.fs; t[n] = tt;
      const enFalla = tt >= t0 && tt < t1;
      // Igual que el .m corregido: el decaimiento solo cuenta desde t0 (antes vale 1 y la máscara lo anula)
      const dec = Math.exp(-Math.max(tt - t0, 0) / tau);
      let suma3 = 0;
      for (let x = 0; x < 3; x++) {
        let i = 0;
        if (tt < t0) i = onda(IpreF[x], tt);
        else if (enFalla) i = onda(IfalF[x], tt) - (onda(IfalF[x], t0) - onda(IpreF[x], t0)) * dec;
        X[x][n] = i; suma3 += i;
        X[x + 4][n] = enFalla ? onda(VfalF[x], tt) : onda(VpreF[x], tt);
      }
      X[3][n] = suma3;
    }
    const escala = X.map(c => { let m = 0; for (const v of c) m = Math.max(m, Math.abs(v)); return m / 32767 || 1; });
    const D = X.map((c, j) => Int32Array.from(c, v => Math.round(v / escala[j])));
    const tiempo = Int32Array.from(t, v => Math.round(v * 1e6));
    const sumF = F => F.reduce(add, C(0));
    const maxSec = Math.max(...IfalF.map(abs), abs(sumF(IfalF)));
    return { cfg, N, t, X, D, tiempo, escala, t0, t1, tau, zl, IpreF, VpreF, IfalF, VfalF, InPre: sumF(IpreF), InFal: sumF(IfalF), maxSec, I012, Ib: Ib[k] };
  }

  const NOM = ['IA', 'IB', 'IC', 'IN', 'VA', 'VB', 'VC'], FAS = ['A', 'B', 'C', 'N', 'A', 'B', 'C'], UNI = ['A', 'A', 'A', 'A', 'V', 'V', 'V'];
  const g9 = v => {                       // igual que %.9g de fprintf
    if (v === 0) return '0';
    const e = Math.floor(Math.log10(Math.abs(v)));
    if (e < -4 || e >= 9) { let [m, x] = v.toExponential(8).split('e'); m = m.replace(/\.?0+$/, ''); const n = Math.abs(+x); return `${m}e${+x < 0 ? '-' : '+'}${String(n).padStart(2, '0')}`; }
    return Number(v.toPrecision(9)).toString();
  };
  const g6 = v => Number(v.toPrecision(6)).toString();
  function sello(d) { const p = (n, k = 2) => String(n).padStart(k, '0'); return `${p(d.getDate())}/${p(d.getMonth() + 1)}/${d.getFullYear()},${p(d.getHours())}:${p(d.getMinutes())}:${p(d.getSeconds())}.${p(d.getMilliseconds(), 3)}000`; }
  function textoCfg(r, inicio = new Date(), estacion = 'CENACE_CURSO_MATLAB') {
    const L = [`${estacion},SIMULADOR_FALLAS,1999`, '7,7A,0D'];
    for (let c = 0; c < 7; c++) {
      const [pr, se] = c < 4 ? r.cfg.RTC : r.cfg.RTP.map(v => v / Math.sqrt(3));
      L.push(`${c + 1},${NOM[c]},${FAS[c]},RELEVADOR_T1,${UNI[c]},${g9(r.escala[c])},0,0,-32767,32767,${g6(pr)},${g6(se)},S`);
    }
    L.push('60', '1', `${r.cfg.fs},${r.N}`, sello(inicio), sello(new Date(inicio.getTime() + r.t0 * 1000)), 'ASCII', '1');
    return L.join('\r\n') + '\r\n';
  }
  function textoDat(r) {
    const L = new Array(r.N);
    for (let n = 0; n < r.N; n++) L[n] = `${n + 1},${r.tiempo[n]},${r.D.map(c => c[n]).join(',')}`;
    return L.join('\r\n') + '\r\n';
  }
  function leerCfg(txt) {
    const L = txt.trim().split(/\r?\n/), [nA] = L[1].split(',');
    const canales = []; for (let c = 0; c < +nA; c++) { const p = L[2 + c].split(','); canales.push({ nom: p[1], fase: p[2], uni: p[4], a: +p[5], b: +p[6], pr: +p[10], se: +p[11], ps: p[12] }); }
    const i = 2 + +nA, [fs, N] = L[i + 2].split(',').map(Number);
    return { lineas: L, canales, f: +L[i], fs, N, inicio: L[i + 3], disparo: L[i + 4], tipo: L[i + 5] };
  }
  function leerDat(txt, cab) {
    const L = txt.trim().split(/\r?\n/), n = L.length, k = cab.canales.length;
    const D = Array.from({ length: k }, () => new Int32Array(n)), t = new Float64Array(n);
    L.forEach((ln, i) => { const p = ln.split(','); t[i] = +p[1] / 1e6; for (let c = 0; c < k; c++) D[c][i] = +p[2 + c]; });
    const X = D.map((c, j) => Float64Array.from(c, v => v * cab.canales[j].a + cab.canales[j].b));
    return { t, D, X, N: n };
  }
  // Fasor de un ciclo (DFT de la componente de 60 Hz), en valor eficaz
  function fasor(x, t, i0, nCiclo) {
    let re = 0, im = 0; const w = 2 * Math.PI * 60;
    for (let n = i0; n < i0 + nCiclo; n++) { re += x[n] * Math.cos(w * t[n]); im -= x[n] * Math.sin(w * t[n]); }
    return C(re * 2 / nCiclo / Math.SQRT2, im * 2 / nCiclo / Math.SQRT2);
  }
  function rms(x, i0, nCiclo) { let s = 0; for (let n = i0; n < i0 + nCiclo; n++) s += x[n] * x[n]; return Math.sqrt(s / nCiclo); }
  g.Comtrade = { generar, textoCfg, textoDat, leerCfg, leerDat, fasor, rms, abs, arg, NOM, UNI, BASE };
})(typeof window !== 'undefined' ? window : globalThis);
