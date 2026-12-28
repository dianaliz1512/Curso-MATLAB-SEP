// Fondo con fotografías reales (Unsplash, licencia libre) que se funden al bajar.
const FOTOS = [
  { id: 'photo-1473341304170-971dccb5ac1e', pos: '50% 70%' },  // Inicio: torres al atardecer
  { id: 'photo-1611322629374-4faeb1926664', pos: '50% 55%' },  // El sistema: línea entre colinas
  { id: 'photo-1468787737698-f5c03f0570dd', pos: '55% 60%' },  // Generación: central al anochecer
  { id: 'photo-1588360973339-d7eb0581d30e', pos: '60% 50%' },  // Transmisión: torres en la ladera
  { id: 'photo-1509390673020-a5b2450e33f1', pos: '50% 45%' },  // Subestación
  { id: 'photo-1762003065877-7d3175c51f59', pos: '50% 55%' },  // Cálculo: hora azul
  { id: 'photo-1556341984-69c93f636618', pos: '50% 60%' },     // Temas
  { id: 'photo-1631830729777-b89d676ef54f', pos: '50% 65%' },  // Cierre: amanecer
];
const url = (id, w) => `https://images.unsplash.com/${id}?auto=format&fit=crop&w=${w}&q=78`;

export function montarFotos(fondo) {
  const capa = document.createElement('div');
  capa.className = 'fotos';
  const imgs = FOTOS.map((f, i) => {
    const im = new Image();
    im.alt = '';
    im.decoding = 'async';
    im.loading = i < 2 ? 'eager' : 'lazy';
    im.sizes = '100vw';
    im.srcset = [1280, 1920, 2560].map(w => `${url(f.id, w)} ${w}w`).join(', ');
    im.src = url(f.id, 1920);
    im.style.objectPosition = f.pos;
    im.style.opacity = i === 0 ? 1 : 0;
    capa.appendChild(im);
    return im;
  });
  fondo.prepend(capa);
  // Precarga el resto cuando la portada ya está lista
  addEventListener('load', () => imgs.forEach(im => { im.loading = 'eager'; }), { once: true });

  const quieto = matchMedia('(prefers-reduced-motion: reduce)').matches;
  let objetivo = 0, actual = 0, pedido = false;
  const pintar = () => {
    pedido = false;
    actual += (objetivo - actual) * (quieto ? 1 : .14);
    if (Math.abs(objetivo - actual) < .001) actual = objetivo;
    imgs.forEach((im, i) => {
      const d = actual - i;
      const o = Math.max(0, 1 - Math.abs(d));
      im.style.opacity = o.toFixed(3);
      im.style.visibility = o > 0 ? 'visible' : 'hidden';
      if (!quieto) im.style.transform = `scale(${(1.08 - .05 * Math.max(-1, Math.min(1, d))).toFixed(4)}) translate3d(0, ${(d * -2.5).toFixed(2)}%, 0)`;
    });
    if (actual !== objetivo) pedir();
  };
  const pedir = () => { if (!pedido) { pedido = true; requestAnimationFrame(pintar); } };
  return { fijar(f) { objetivo = Math.max(0, Math.min(FOTOS.length - 1, f)); pedir(); } };
}
