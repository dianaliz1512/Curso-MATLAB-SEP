/* El sistema de ejemplo del curso (red de 23 kV, T1 de 500 kVA 23/0.48 kV y motores de 100 HP)
   y el cálculo de fallas con Zbus1, Zbus2 y Zbus0. Mismo modelo que los .m de los módulos 03 y 04. */
(function (raiz) {
  const Cx = typeof module !== 'undefined' ? require('./matriz.js') : raiz.Cx;
  const { C, suma, mul, div, esc, abs, ybus, inv, aFases } = Cx;
  const Sb = 100;                                   // MVA base
  const Vb = [23, 0.48];                            // kV base de cada zona
  const Ib = Vb.map(v => Sb / (Math.sqrt(3) * v));  // kA base
  const Zb = Vb.map(v => v * v / Sb);               // Ω base

  const BASE = { Scc: 1000, L: 100, motores: 2, con: 'dyg', Rn: 55.4 };

  function modelo(o = {}) {
    const d = { ...BASE, ...o };
    const zred = C(0, Sb / d.Scc);
    const zT = C(0, 0.05 * Sb / 0.5);
    const zm = C(0, 0.25 * Sb / 0.1);                                  // 100 HP ≈ 100 kVA, X" = 25 %
    const zcab = esc(C(0.177, 0.171), d.L / 1000 / Zb[1]);            // NOM-001 Tabla 9, 250 kcmil Cu
    const n = 2 + d.motores;
    const r1 = [[1, 0, zred], [1, 2, zT]];
    const r0 = [[1, 0, zred]];
    if (d.con === 'dyg') r0.push([2, 0, zT]);
    if (d.con === 'rn') r0.push([2, 0, suma(zT, C(3 * d.Rn / Zb[1]))]);
    for (let m = 0; m < d.motores; m++) {
      r1.push([2, 3 + m, zcab], [3 + m, 0, zm]);
      r0.push([2, 3 + m, esc(zcab, 3)]);                               // motores sin aterrizar
    }
    const conTierra = M => M.map((f, i) => f.map((z, k) => i === k ? suma(z, C(1e-9)) : z));
    const Z1 = inv(ybus(r1, n));
    const Z0 = inv(conTierra(ybus(r0, n)));
    return { d, n, zred, zT, zm, zcab, Z1, Z2: Z1, Z0 };
  }

  // tipo: '3F' | '1F' | '2F' | '2FT'; bus: 1 (23 kV), 2 (0.48 kV), 3 (terminales M1); Rf en Ω
  function falla(m, tipo, bus, Rf = 0) {
    const k = bus - 1, zona = bus === 1 ? 0 : 1;
    const zf = C(Rf / Zb[zona]);
    const Z1 = m.Z1[k][k], Z2 = m.Z2[k][k], Z0 = m.Z0[k][k];
    const uno = C(1);
    let I0 = C(0), I1, I2;
    if (tipo === '3F') { I1 = div(uno, suma(Z1, zf)); I2 = C(0); }
    else if (tipo === '1F') { I1 = div(uno, suma(suma(Z1, Z2), suma(Z0, esc(zf, 3)))); I2 = I1; I0 = I1; }
    else if (tipo === '2F') { I1 = div(uno, suma(suma(Z1, Z2), zf)); I2 = esc(I1, -1); }
    else {
      const z0f = suma(Z0, esc(zf, 3)), s = suma(Z2, z0f);
      I1 = div(uno, suma(Z1, div(mul(Z2, z0f), s)));
      I2 = esc(mul(I1, div(z0f, s)), -1);
      I0 = esc(mul(I1, div(Z2, s)), -1);
    }
    const I012 = [I0, I1, I2];
    const Iabc = aFases(I012);
    const kA = Ib[zona];
    // Tensiones de secuencia en todos los nodos: solo la positiva tiene fuente
    const V = i => [esc(mul(m.Z0[i][k], I0), -1), suma(uno, esc(mul(m.Z1[i][k], I1), -1)), esc(mul(m.Z2[i][k], I2), -1)];
    const Vabc = aFases(V(k));
    const mag = Iabc.map(x => abs(x) * kA);
    return {
      Z1, Z2, Z0, I012, Iabc, kA, zona,
      If: tipo === '1F' || tipo === '3F' ? mag[0] : Math.max(mag[1], mag[2]),   // fase fallada [kA]
      I3I0: abs(esc(I0, 3)) * kA,               // corriente a tierra [kA]
      Vabc, V,
      Vpos: Array.from({ length: m.n }, (_, i) => abs(V(i)[1]))
    };
  }

  // Aportaciones a una falla trifásica: corriente de cada fuente [kA de su zona]
  function aportaciones(m, bus) {
    const k = bus - 1, If = div(C(1), m.Z1[k][k]);
    const Vn = i => suma(C(1), esc(mul(m.Z1[i][k], If), -1));
    // Cada fuente es 1 pu detrás de su impedancia: I = (1 − Vnodo) / z
    const red = abs(div(suma(C(1), esc(Vn(0), -1)), m.zred));
    const mot = Array.from({ length: m.d.motores }, (_, j) => abs(div(suma(C(1), esc(Vn(2 + j), -1)), m.zm)));
    return { If: abs(If), red, mot };
  }

  // X/R, κ (IEC 60909) e ip en un bus para la falla trifásica
  function pico(m, bus) {
    const z = m.Z1[bus - 1][bus - 1];
    const XR = z.im / z.re;
    const kappa = 1.02 + 0.98 * Math.exp(-3 / XR);
    const Ik = abs(div(C(1), z)) * Ib[bus === 1 ? 0 : 1];
    return { XR, kappa, ip: kappa * Math.SQRT2 * Ik, Ik };
  }

  const api = { Sb, Vb, Ib, Zb, BASE, modelo, falla, aportaciones, pico };
  if (typeof module !== 'undefined') module.exports = api; else raiz.Sistema = api;
})(this);
