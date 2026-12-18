/* Curso MATLAB para SEP · comportamiento común de todas las páginas */
(() => {
  const quieto = matchMedia('(prefers-reduced-motion: reduce)').matches;

  // Barra de progreso de lectura y borde de la barra superior
  const prog = document.querySelector('.progreso');
  const barra = document.querySelector('.barra');
  let pend = false;
  const alMover = () => {
    pend = false;
    const h = document.documentElement;
    const max = h.scrollHeight - h.clientHeight;
    if (prog) prog.style.transform = `scaleX(${max > 0 ? h.scrollTop / max : 0})`;
    if (barra) barra.classList.toggle('con-borde', h.scrollTop > 8);
  };
  addEventListener('scroll', () => { if (!pend) { pend = true; requestAnimationFrame(alMover); } }, { passive: true });
  alMover();

  // Aparecer al hacer scroll
  const aparecen = document.querySelectorAll('.aparece');
  if (quieto || !('IntersectionObserver' in window)) aparecen.forEach(e => e.classList.add('visible'));
  else {
    const io = new IntersectionObserver(es => es.forEach(e => { if (e.isIntersecting) { e.target.classList.add('visible'); io.unobserve(e.target); } }), { rootMargin: '0px 0px -8% 0px' });
    aparecen.forEach(e => io.observe(e));
  }

  // Botón de copiar en cada bloque de código
  document.querySelectorAll('.codigo[data-copiar] pre').forEach(pre => {
    const b = document.createElement('button');
    b.className = 'copiar'; b.type = 'button'; b.textContent = 'Copiar';
    b.addEventListener('click', async () => {
      try { await navigator.clipboard.writeText(pre.innerText.replace(/\n$/, '')); b.textContent = 'Copiado'; b.classList.add('listo'); }
      catch { b.textContent = 'Selecciona y copia'; }
      setTimeout(() => { b.textContent = 'Copiar'; b.classList.remove('listo'); }, 1600);
    });
    pre.parentElement.appendChild(b);
  });

  // Índice lateral: marca la sección en pantalla
  const enlaces = [...document.querySelectorAll('.indice a[href^="#"]')];
  if (enlaces.length && 'IntersectionObserver' in window) {
    const mapa = new Map(enlaces.map(a => [document.querySelector(a.getAttribute('href')), a]));
    const io = new IntersectionObserver(es => es.forEach(e => {
      if (e.isIntersecting) { enlaces.forEach(a => a.classList.remove('activo')); mapa.get(e.target)?.classList.add('activo'); }
    }), { rootMargin: '-40% 0px -55% 0px' });
    mapa.forEach((_, sec) => sec && io.observe(sec));
  }
})();
