/* Falla trifásica en el tiempo: el mismo cálculo de falla_3f_en_el_tiempo.m (módulo 08).
   Cada rama (red + T1 y los dos motores) es una fuente detrás de un R-L, integrada
   con la regla trapezoidal, como el powergui en modo discreto. */
(function () {
  const F = 60, W = 2 * Math.PI * F;
  const VBUS = 0.48, ZB = VBUS * VBUS / 100;
  const E = VBUS * 1e3 / Math.sqrt(3);                 // tensión de fase [V rms]
  const ZCAB = [0.177 * 0.1, 0.171 * 0.1];             // cable de 100 m [ohm]
  const XMOT = 0.25 * VBUS * VBUS / 0.1;               // motor [ohm]

  function conZ(mag, xr) { const th = Math.atan(xr); return [mag * Math.cos(th), mag * Math.sin(th)]; }

  function ramas(o) {
    const xr = o.xr == null ? Infinity : o.xr;
    const red = conZ(ZB * 100 / 1000, xr), tr = conZ(ZB * 0.05 * 100 / 0.5, xr);
    const zr = [red[0] + tr[0], red[1] + tr[1]];
    const zm = [ZCAB[0], ZCAB[1] + XMOT];
    const nm = o.motores == null ? 2 : o.motores;
    const lista = [{ nombre: 'Red + T1', z: zr }];
    for (let k = 0; k < nm; k++) lista.push({ nombre: 'Motor ' + (k + 1), z: zm });
    return lista.map(r => ({ nombre: r.nombre, R: Math.max(r.z[0], 0), L: r.z[1] / W, z: r.z }));
  }

  function thevenin(rs) {
    let g = [0, 0];
    rs.forEach(r => { const d = r.z[0] * r.z[0] + r.z[1] * r.z[1]; g[0] += r.z[0] / d; g[1] -= r.z[1] / d; });
    const d = g[0] * g[0] + g[1] * g[1];
    return [g[0] / d, -g[1] / d];
  }

  function calcular(o) {
    o = o || {};
    const Ts = o.Ts || 50e-6, alfa = o.alfa || 0;
    const rs = ramas(o), z0 = thevenin(rs), zth = [z0[0] + (o.ron == null ? 1e-5 : o.ron), z0[1]];
    const zabs = Math.hypot(zth[0], zth[1]);
    const Icc = E / zabs / 1e3;
    const XR = zth[1] / Math.max(zth[0], 2.220446049250313e-16);
    const kappa = 1.02 + 0.98 * Math.exp(-3 / XR);
    const nf = Math.round((2 / F + alfa / 360 / F) / Ts), tf = nf * Ts;
    const n = Math.floor((tf + 8 / F) / Ts + 1e-9) + 1;
    const t = new Float64Array(n), ia = new Float64Array(n), ib = new Float64Array(n), ic = new Float64Array(n);
    const fase = [0, -2 * Math.PI / 3, 2 * Math.PI / 3], A = Math.SQRT2 * E;
    for (let k = 0; k < n; k++) t[k] = k * Ts;
    const sal = [ia, ib, ic], Ron = o.ron == null ? 1e-5 : o.ron;
    const a = rs.map(r => 2 * r.L / Ts), den = rs.map((r, j) => a[j] + r.R);
    const sd = den.reduce((s, d) => s + 1 / d, 0);
    for (let p = 0; p < 3; p++) {
      const x = rs.map(() => 0); let v0 = 0;
      for (let k = nf + 1; k < n; k++) {
        const ee = A * (Math.sin(W * t[k] + fase[p]) + Math.sin(W * t[k - 1] + fase[p]));
        let sc = 0;
        const c = rs.map((r, j) => { const cj = ((a[j] - r.R) * x[j] + ee - v0) / den[j]; sc += cj; return cj; });
        const v1 = Ron * sc / (1 + Ron * sd);
        let tot = 0;
        c.forEach((cj, j) => { x[j] = cj - v1 / den[j]; tot += x[j]; });
        sal[p][k] = tot; v0 = v1;
      }
    }
    sal.forEach(s => { for (let k = 0; k < n; k++) s[k] /= 1e3; });
    const N = Math.round(1 / F / Ts), ini = n - N;
    const irms = sal.map(s => {
      let re = 0, im = 0;
      for (let k = ini; k < n; k++) { re += s[k] * Math.cos(W * t[k]); im -= s[k] * Math.sin(W * t[k]); }
      return Math.hypot(re, im) * 2 / N / Math.SQRT2;
    });
    let pico = 0, fp = 0;
    sal.forEach((s, p) => { for (let k = 0; k < n; k++) if (Math.abs(s[k]) > pico) { pico = Math.abs(s[k]); fp = p; } });
    return { ramas: rs, zth, Icc, XR, kappa, ip: kappa * Math.SQRT2 * Icc, Ts, N, tf, t, i: sal, irms, pico, fasePico: 'ABC'[fp] };
  }

  /* Referencia: la misma falla con un paso muy fino (2 µs), para medir el error del paso fijo */
  function picoFino(o) { return calcular(Object.assign({}, o, { Ts: 2e-6 })).pico; }

  window.Falla3F = { calcular, picoFino, ramas, F, E };
})();
