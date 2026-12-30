/* Curvas de sobrecorriente IEC 60255-151 / IEEE C37.112 y coordinación de T1.
   Mismas fórmulas que la función curva de proteccion_51_coordinacion.m */
(function (raiz) {
  const CURVAS = {
    'IEC-NI': M => 0.14 / (M ** 0.02 - 1),
    'IEC-VI': M => 13.5 / (M - 1),
    'IEC-EI': M => 80 / (M ** 2 - 1),
    'IEEE-MI': M => 0.0515 / (M ** 0.02 - 1) + 0.114,
    'IEEE-VI': M => 19.61 / (M ** 2 - 1) + 0.491,
    'IEEE-EI': M => 28.2 / (M ** 2 - 1) + 0.1217
  };
  // Tiempo de operación para una corriente secundaria; Infinity si no arranca
  function tiempo(Isec, R) {
    if (R.I50 > 0 && Isec >= R.I50) return 0.05;
    const M = Isec / R.Is;
    if (!(M > 1)) return Infinity;
    return R.TMS * CURVAS[R.curva](M);
  }
  // Corrientes por T1 que da el script (A primarios): R1 y R1N en 0.48 kV, R2 en 23 kV
  const FALLAS = [
    { nombre: '3F', If: 12843, R1: 11909, R1N: 0, R2: 248.5 },
    { nombre: '2F', If: 11122, R1: 10314, R1N: 0, R2: 248.5 },
    { nombre: '1F', If: 12559, R1: 11950, R1N: 12559, R2: 140.3 }
  ];
  const AJUSTES = {
    R1: { RTC: 160, Is: 4.5, curva: 'IEC-VI', TMS: 0.10, I50: 0 },
    R1N: { RTC: 160, Is: 1.0, curva: 'IEC-NI', TMS: 0.05, I50: 0 },
    R2: { RTC: 10, Is: 1.6, curva: 'IEC-VI', TMS: 0.45, I50: 33 },
    CTI: 0.30
  };
  const rel = 23 / 0.48;
  function coordinar(aj) {
    return FALLAS.map(f => {
      const t1 = tiempo(f.R1 / aj.R1.RTC, aj.R1);
      const t1n = f.R1N ? tiempo(f.R1N / aj.R1N.RTC, aj.R1N) : Infinity;
      const tR1 = Math.min(t1, t1n);
      const t2 = tiempo(f.R2 / aj.R2.RTC, aj.R2);
      const margen = t2 - tR1;
      return { ...f, t1, t1n, tR1, t2, margen, ok: margen >= aj.CTI };
    });
  }
  // Dial mínimo de R2 para cumplir el margen en la 3F
  function dialMinimo(aj) {
    const f = FALLAS[0], t1 = tiempo(f.R1 / aj.R1.RTC, aj.R1);
    const R2u = { ...aj.R2, TMS: 1, I50: 0 };
    return (t1 + aj.CTI) / tiempo(f.R2 / aj.R2.RTC, R2u);
  }
  const api = { CURVAS, tiempo, FALLAS, AJUSTES, rel, coordinar, dialMinimo };
  if (typeof module !== 'undefined') module.exports = api; else raiz.Proteccion = api;
})(this);
