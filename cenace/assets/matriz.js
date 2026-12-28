/* Números complejos y matrices pequeñas para los simuladores del curso.
   Un complejo es {re, im}. Las matrices son arreglos de filas. */
(function (raiz) {
  const C = (re, im = 0) => ({ re, im });
  const suma = (a, b) => C(a.re + b.re, a.im + b.im);
  const resta = (a, b) => C(a.re - b.re, a.im - b.im);
  const mul = (a, b) => C(a.re * b.re - a.im * b.im, a.re * b.im + a.im * b.re);
  const div = (a, b) => { const d = b.re * b.re + b.im * b.im; return C((a.re * b.re + a.im * b.im) / d, (a.im * b.re - a.re * b.im) / d); };
  const esc = (a, k) => C(a.re * k, a.im * k);
  const abs = a => Math.hypot(a.re, a.im);
  const ang = a => Math.atan2(a.im, a.re) * 180 / Math.PI;
  const conj = a => C(a.re, -a.im);
  const polar = (m, gr) => C(m * Math.cos(gr * Math.PI / 180), m * Math.sin(gr * Math.PI / 180));
  const ceros = n => Array.from({ length: n }, () => Array.from({ length: n }, () => C(0)));

  // Ybus a partir de ramas [i, j, z]; j = 0 es una rama a tierra (como armarYbus del curso)
  function ybus(ramas, n) {
    const Y = ceros(n);
    for (const [i, j, z] of ramas) {
      const y = div(C(1), z);
      Y[i - 1][i - 1] = suma(Y[i - 1][i - 1], y);
      if (j > 0) {
        Y[j - 1][j - 1] = suma(Y[j - 1][j - 1], y);
        Y[i - 1][j - 1] = resta(Y[i - 1][j - 1], y);
        Y[j - 1][i - 1] = resta(Y[j - 1][i - 1], y);
      }
    }
    return Y;
  }

  // Inversa por Gauss-Jordan con pivoteo parcial
  function inv(M) {
    const n = M.length;
    const A = M.map((f, i) => [...f.map(z => C(z.re, z.im)), ...Array.from({ length: n }, (_, k) => C(k === i ? 1 : 0))]);
    for (let c = 0; c < n; c++) {
      let p = c;
      for (let f = c + 1; f < n; f++) if (abs(A[f][c]) > abs(A[p][c])) p = f;
      [A[c], A[p]] = [A[p], A[c]];
      const piv = A[c][c];
      for (let k = 0; k < 2 * n; k++) A[c][k] = div(A[c][k], piv);
      for (let f = 0; f < n; f++) if (f !== c) {
        const m = A[f][c];
        for (let k = 0; k < 2 * n; k++) A[f][k] = resta(A[f][k], mul(m, A[c][k]));
      }
    }
    return A.map(f => f.slice(n));
  }

  const a = polar(1, 120);
  const a2 = polar(1, 240);
  // De secuencias [0,1,2] a fases [a,b,c] y al revés
  const aFases = ([x0, x1, x2]) => [suma(suma(x0, x1), x2), suma(suma(x0, mul(a2, x1)), mul(a, x2)), suma(suma(x0, mul(a, x1)), mul(a2, x2))];
  const aSecuencias = ([xa, xb, xc]) => [esc(suma(suma(xa, xb), xc), 1 / 3), esc(suma(suma(xa, mul(a, xb)), mul(a2, xc)), 1 / 3), esc(suma(suma(xa, mul(a2, xb)), mul(a, xc)), 1 / 3)];

  const fmt = (z, d = 3) => {
    const r = z.re.toFixed(d), i = Math.abs(z.im).toFixed(d);
    return `${r} ${z.im < 0 ? '−' : '+'} ${i}i`;
  };

  const api = { C, suma, resta, mul, div, esc, abs, ang, conj, polar, ceros, ybus, inv, a, a2, aFases, aSecuencias, fmt };
  if (typeof module !== 'undefined') module.exports = api; else raiz.Cx = api;
})(this);
