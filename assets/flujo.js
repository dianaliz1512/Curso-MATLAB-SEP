/* Flujo de carga de 3 buses: el mismo cálculo que flujos_de_carga_gs_nr.m,
   escrito en JavaScript para que la página responda al mover los controles. */
(function (raiz) {
  // Números complejos mínimos
  const C = (re, im = 0) => ({ re, im });
  const sum = (a, b) => C(a.re + b.re, a.im + b.im);
  const res = (a, b) => C(a.re - b.re, a.im - b.im);
  const mul = (a, b) => C(a.re * b.re - a.im * b.im, a.re * b.im + a.im * b.re);
  const div = (a, b) => { const d = b.re * b.re + b.im * b.im; return C((a.re * b.re + a.im * b.im) / d, (a.im * b.re - a.re * b.im) / d); };
  const conj = a => C(a.re, -a.im);
  const abs = a => Math.hypot(a.re, a.im);
  const ang = a => Math.atan2(a.im, a.re);
  const polar = (m, t) => C(m * Math.cos(t), m * Math.sin(t));

  const LINEAS = [[0, 1, 0.02, 0.04], [0, 2, 0.01, 0.03], [1, 2, 0.0125, 0.025]];
  const SB = 100;

  function ybus() {
    const Y = [0, 1, 2].map(() => [C(0), C(0), C(0)]);
    for (const [i, j, r, x] of LINEAS) {
      const y = div(C(1), C(r, x));
      Y[i][i] = sum(Y[i][i], y); Y[j][j] = sum(Y[j][j], y);
      Y[i][j] = res(Y[i][j], y); Y[j][i] = res(Y[j][i], y);
    }
    return Y;
  }
  const fila = (Y, i, V) => Y[i].reduce((acc, y, k) => sum(acc, mul(y, V[k])), C(0));

  // Gauss-Seidel. Bus 1 slack, bus 2 PQ, bus 3 PV.
  function gaussSeidel(d, alfa = 1, tol = 1e-6, maxIt = 100) {
    const Y = ybus();
    const P = [0, -d.Pd / SB, d.Pg / SB], Q = [0, -d.Qd / SB, 0];
    let V = [C(d.V1), C(1), C(d.V3)];
    const err = [];
    for (let it = 1; it <= maxIt; it++) {
      const ant = V.slice();
      for (let i = 1; i < 3; i++) {
        if (i === 2) Q[2] = -mul(conj(V[2]), fila(Y, 2, V)).im;
        const otros = res(fila(Y, i, V), mul(Y[i][i], V[i]));
        const Vi = div(res(div(C(P[i], -Q[i]), conj(V[i])), otros), Y[i][i]);
        V[i] = sum(V[i], mul(C(alfa), res(Vi, V[i])));
        if (i === 2) V[2] = polar(d.V3, ang(V[2]));
      }
      err.push(Math.max(...V.map((v, k) => abs(res(v, ant[k])))));
      if (err[err.length - 1] < tol) return { V, it, err };
    }
    return { V, it: maxIt, err, noConverge: true };
  }

  // Newton-Raphson en forma polar. Incógnitas: θ2, θ3, |V2|.
  function newtonRaphson(d, tol = 1e-6, maxIt = 30) {
    const Y = ybus();
    const P2 = -d.Pd / SB, Q2 = -d.Qd / SB, P3 = d.Pg / SB;
    let th = [0, 0, 0], Vm = [d.V1, 1, d.V3];
    const err = [];
    const S = () => { const V = Vm.map((m, k) => polar(m, th[k])); return V.map((v, i) => mul(v, conj(fila(Y, i, V)))); };
    for (let it = 0; it < maxIt; it++) {
      const s = S();
      const F = [P2 - s[1].re, P3 - s[2].re, Q2 - s[1].im];
      err.push(Math.max(...F.map(Math.abs)));
      if (err[err.length - 1] < tol) return { V: Vm.map((m, k) => polar(m, th[k])), it, err };
      // Jacobiano numérico (diferencias centrales): mismo resultado que el analítico para fines de la página
      const x = [th[1], th[2], Vm[1]], J = [[], [], []], h = 1e-7;
      for (let c = 0; c < 3; c++) {
        const f = sgn => { const xx = x.slice(); xx[c] += sgn * h; th = [0, xx[0], xx[1]]; Vm = [d.V1, xx[2], d.V3]; const ss = S(); return [ss[1].re, ss[2].re, ss[1].im]; };
        const a = f(1), b = f(-1);
        for (let r = 0; r < 3; r++) J[r][c] = (a[r] - b[r]) / (2 * h);
      }
      th = [0, x[0], x[1]]; Vm = [d.V1, x[2], d.V3];
      const dx = resolver(J, F);
      th[1] += dx[0]; th[2] += dx[1]; Vm[1] += dx[2];
    }
    return { V: Vm.map((m, k) => polar(m, th[k])), it: maxIt, err, noConverge: true };
  }

  function resolver(A, b) { // eliminación gaussiana 3x3 con pivoteo
    const n = b.length, M = A.map((r, i) => [...r, b[i]]);
    for (let c = 0; c < n; c++) {
      let p = c; for (let r = c + 1; r < n; r++) if (Math.abs(M[r][c]) > Math.abs(M[p][c])) p = r;
      [M[c], M[p]] = [M[p], M[c]];
      for (let r = c + 1; r < n; r++) { const f = M[r][c] / M[c][c]; for (let k = c; k <= n; k++) M[r][k] -= f * M[c][k]; }
    }
    const x = Array(n).fill(0);
    for (let r = n - 1; r >= 0; r--) { let s = M[r][n]; for (let k = r + 1; k < n; k++) s -= M[r][k] * x[k]; x[r] = s / M[r][r]; }
    return x;
  }

  function resultados(V) {
    const Y = ybus();
    const S = V.map((v, i) => { const s = mul(v, conj(fila(Y, i, V))); return C(s.re * SB, s.im * SB); });
    const lineas = LINEAS.map(([i, j, r, x]) => {
      const y = div(C(1), C(r, x));
      const Sij = mul(V[i], conj(mul(res(V[i], V[j]), y)));
      const Sji = mul(V[j], conj(mul(res(V[j], V[i]), y)));
      return { de: i + 1, a: j + 1, Sij: C(Sij.re * SB, Sij.im * SB), Sji: C(Sji.re * SB, Sji.im * SB), perd: C((Sij.re + Sji.re) * SB, (Sij.im + Sji.im) * SB) };
    });
    const perd = lineas.reduce((a, l) => sum(a, l.perd), C(0));
    return { S, lineas, perd, Vm: V.map(abs), Vg: V.map(v => ang(v) * 180 / Math.PI) };
  }

  const api = { gaussSeidel, newtonRaphson, resultados, BASE: { Pd: 400, Qd: 250, Pg: 200, V1: 1.05, V3: 1.04 } };
  if (typeof module !== 'undefined') module.exports = api; else raiz.Flujo = api;
})(this);
