// Autoevaluación: opción múltiple con respuesta al dar clic
document.querySelectorAll('.autoeval').forEach(box => {
  const items = [...box.querySelectorAll('.ae')];
  const total = box.querySelector('.ae-total');
  const otra = box.querySelector('.ae-otra');
  const contar = () => {
    const hechas = items.filter(i => i.classList.contains('hecha'));
    const bien = hechas.filter(i => i.classList.contains('bien')).length;
    if (total) total.textContent = hechas.length ? `${bien} de ${items.length} correctas` + (hechas.length < items.length ? ` · faltan ${items.length - hechas.length}` : '') : `${items.length} preguntas`;
    if (otra) otra.hidden = hechas.length === 0;
  };
  items.forEach(it => {
    const ops = [...it.querySelectorAll('.ae-op')];
    const ok = Number(it.dataset.correcta);
    ops.forEach((b, k) => b.addEventListener('click', () => {
      if (it.classList.contains('hecha')) return;
      it.classList.add('hecha', k === ok ? 'bien' : 'mal');
      b.classList.add('elegida');
      ops[ok].classList.add('correcta');
      ops.forEach(o => o.setAttribute('aria-disabled', 'true'));
      const exp = it.querySelector('.ae-exp');
      exp.querySelector('.ae-veredicto').textContent = k === ok ? 'Correcto.' : 'No es esa.';
      exp.hidden = false;
      contar();
    }));
  });
  otra?.addEventListener('click', () => {
    items.forEach(it => {
      it.classList.remove('hecha', 'bien', 'mal');
      it.querySelectorAll('.ae-op').forEach(o => { o.classList.remove('elegida', 'correcta'); o.removeAttribute('aria-disabled'); });
      it.querySelector('.ae-exp').hidden = true;
    });
    contar();
    box.scrollIntoView({ behavior: 'smooth', block: 'start' });
  });
  contar();
});
