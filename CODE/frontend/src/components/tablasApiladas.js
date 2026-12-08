import { useEffect } from 'react';

// Tablas apiladas en el celular (HU-97). Bajo 576 px, cada fila de una tabla de listado (las que van dentro de
// .table-responsive) se muestra como una tarjeta con pares "columna: valor", en vez de una tabla angosta con
// desplazamiento lateral y palabras cortadas. El CSS (estilos.css, .fc-apilada) toma el nombre de la columna del
// atributo data-label de cada celda; este hook lo copia desde el encabezado, también cuando la tabla cambia
// (filtros, paginación, datos que llegan después). Una tabla que no deba apilarse lleva la clase fc-no-apilar.
export const SELECTOR = '.table-responsive > table.table:not(.fc-no-apilar)';

export function etiquetarTabla(tabla) {
  const filaEncabezado = tabla.tHead?.rows[tabla.tHead.rows.length - 1];
  if (!filaEncabezado) return;
  const nombres = [];
  for (const th of filaEncabezado.cells) {
    const texto = th.textContent.trim();
    for (let i = 0; i < th.colSpan; i += 1) nombres.push(texto);
  }
  tabla.classList.add('fc-apilada');
  for (const cuerpo of [...tabla.tBodies, tabla.tFoot].filter(Boolean)) {
    for (const fila of cuerpo.rows) {
      let col = 0;
      for (const celda of fila.cells) {
        // Una celda que abarca casi toda la fila (aviso "sin resultados", detalle desplegado) va a todo el ancho.
        const ancha = celda.colSpan > 1 && celda.colSpan >= nombres.length - 1;
        const etiqueta = ancha ? '' : (nombres[col] ?? '');
        if (celda.dataset.label !== etiqueta) celda.dataset.label = etiqueta;
        celda.classList.toggle('fc-celda-ancha', ancha);
        col += celda.colSpan;
      }
    }
  }
}

export function useTablasApiladas(ref) {
  useEffect(() => {
    const raiz = ref.current;
    if (!raiz) return undefined;
    let pendiente = 0;
    const etiquetar = () => {
      pendiente = 0;
      raiz.querySelectorAll(SELECTOR).forEach(etiquetarTabla);
    };
    const programar = () => { if (!pendiente) pendiente = requestAnimationFrame(etiquetar); };
    etiquetar();
    const observador = new MutationObserver(programar);
    observador.observe(raiz, { childList: true, subtree: true, characterData: true });
    return () => { observador.disconnect(); if (pendiente) cancelAnimationFrame(pendiente); };
  }, [ref]);
}
