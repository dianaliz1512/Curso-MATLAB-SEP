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
  // Pestañas: cada grupo role=tablist maneja sus propios paneles
  document.querySelectorAll('[role=tablist]').forEach(lista => {
    const tabs = [...lista.querySelectorAll('[role=tab]')];
    const elegir = t => tabs.forEach(o => {
      const sel = o === t;
      o.setAttribute('aria-selected', sel); o.tabIndex = sel ? 0 : -1;
      const p = document.getElementById(o.getAttribute('aria-controls')); if (p) p.hidden = !sel;
    });
    tabs.forEach((t, k) => {
      t.addEventListener('click', () => elegir(t));
      t.addEventListener('keydown', e => {
        const d = e.key === 'ArrowRight' ? 1 : e.key === 'ArrowLeft' ? -1 : 0;
        if (d) { const n = tabs[(k + d + tabs.length) % tabs.length]; n.focus(); elegir(n); }
      });
    });
  });

  // Controles deslizables: relleno hasta el valor
  const llenar = r => r.style.setProperty('--lleno', ((r.value - r.min) / (r.max - r.min) * 100) + '%');
  document.querySelectorAll('input[type=range]').forEach(r => { llenar(r); r.addEventListener('input', () => llenar(r)); });
  window.llenarRango = llenar;

  // Grupos de botones de opción (.segmento): uno presionado a la vez
  document.querySelectorAll('.segmento').forEach(g => g.addEventListener('click', e => {
    const b = e.target.closest('button'); if (!b || !g.contains(b)) return;
    g.querySelectorAll('button').forEach(o => o.setAttribute('aria-pressed', o === b));
    g.dispatchEvent(new CustomEvent('cambio', { detail: b.dataset.v }));
  }));

  // Glosario con buscador
  document.querySelectorAll('.glosario').forEach(g => {
    const caja = g.querySelector('.buscar'), items = [...g.querySelectorAll('.g')], vacio = g.querySelector('.vacio');
    const norm = t => t.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '');
    caja?.addEventListener('input', () => {
      const q = norm(caja.value.trim()); let n = 0;
      items.forEach(i => { const ok = !q || norm(i.textContent).includes(q); i.hidden = !ok; n += ok; });
      if (vacio) vacio.hidden = n > 0;
    });
  });

  // Preguntas de repaso: filtros por tema y avance guardado en el navegador
  document.querySelectorAll('.repaso').forEach(r => {
    const preg = [...r.querySelectorAll('.pregunta')];
    const clave = 'repaso:' + location.pathname + ':' + (r.id || '');
    let vistas = new Set();
    try { vistas = new Set(JSON.parse(localStorage.getItem(clave) || '[]')); } catch {}
    const marca = r.querySelector('.avance');
    const pintar = () => {
      preg.forEach((p, k) => p.classList.toggle('vista', vistas.has(k)));
      if (marca) {
        marca.querySelector('b').textContent = `${vistas.size} de ${preg.length}`;
        marca.querySelector('.pista').style.setProperty('--p', (vistas.size / preg.length * 100) + '%');
      }
    };
    preg.forEach((p, k) => p.addEventListener('toggle', () => {
      if (p.open) { vistas.add(k); try { localStorage.setItem(clave, JSON.stringify([...vistas])); } catch {} pintar(); }
    }));
    r.querySelector('.reiniciar-avance')?.addEventListener('click', () => {
      vistas.clear(); try { localStorage.removeItem(clave); } catch {} preg.forEach(p => p.open = false); pintar();
    });
    const filtros = r.querySelector('.filtros');
    filtros?.addEventListener('click', e => {
      const b = e.target.closest('button'); if (!b) return;
      filtros.querySelectorAll('button').forEach(o => o.setAttribute('aria-pressed', o === b));
      const t = b.dataset.tema;
      preg.forEach(p => p.hidden = t !== 'todas' && p.dataset.tema !== t);
    });
    pintar();
  });
})();
