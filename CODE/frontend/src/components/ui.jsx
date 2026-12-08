import { useCallback, useEffect, useState } from 'react';
import useEsMovil from './useEsMovil.js';

// Carga datos y expone estado de carga/error. `deps` controla cuándo se vuelve a pedir.
export function useAsync(fn, deps) {
  const [state, setState] = useState({ data: null, error: null, loading: true });
  const run = useCallback(() => {
    let cancelled = false;
    setState((s) => ({ ...s, loading: true, error: null }));
    fn()
      .then((data) => !cancelled && setState({ data, error: null, loading: false }))
      .catch((error) => !cancelled && setState({ data: null, error, loading: false }));
    return () => { cancelled = true; };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, deps);
  useEffect(() => run(), [run]);
  return { ...state, reload: run };
}

// Error de la API para un campo (details[].path, HU-88). Ej.: errorCampo(error, 'items.2.fecha_vencimiento').
export const errorCampo = (error, path) => error?.details?.find((d) => d.path === path)?.message ?? null;

export function ErrorAlert({ error, onClose }) {
  if (!error) return null;
  // Los mensajes por línea (items.N.campo) ya nombran el producto y se marcan en su fila: no se repite la ruta técnica.
  const detalles = (error.details ?? []).filter((d) => d.message !== error.message);
  return (
    <div className="alert alert-danger d-flex justify-content-between" role="alert">
      <div>
        {error.message}
        {detalles.length > 0 && (
          <ul className="mb-0 mt-1">
            {detalles.map((d, i) => <li key={i}>{d.path && !/^items\.\d+\./.test(d.path) ? `${d.path}: ` : ''}{d.message}</li>)}
          </ul>
        )}
      </div>
      {onClose && <button type="button" className="btn-close" onClick={onClose} aria-label="Cerrar" />}
    </div>
  );
}

export const Spinner = () => (
  <div className="text-center py-5"><div className="spinner-border text-primary" role="status" /></div>
);

export function PageHeader({ title, children }) {
  return (
    <div className="fc-pagina-cabecera">
      <h1 className="fc-pagina-titulo">{title}</h1>
      <div className="fc-pagina-acciones">{children}</div>
    </div>
  );
}

// Bloque de información con cabecera propia: delimita dónde empieza y termina cada sección de una pantalla.
//   titulo, icono ('bi-…'), acciones (botones a la derecha de la cabecera), plano (sin margen interior: para tablas),
//   pie (texto bajo el contenido).
export function Seccion({ titulo, icono, acciones, plano, pie, className = '', children }) {
  return (
    <section className={`fc-seccion ${className}`}>
      {(titulo || acciones) && (
        <div className="fc-seccion-cabecera">
          <h2 className="fc-seccion-titulo">{icono && <i className={`bi ${icono}`} />}{titulo}</h2>
          {acciones && <div className="d-flex flex-wrap gap-2">{acciones}</div>}
        </div>
      )}
      <div className={`fc-seccion-cuerpo ${plano ? 'fc-plano' : ''}`}>{children}</div>
      {pie && <div className="fc-seccion-pie">{pie}</div>}
    </section>
  );
}

// Barra de filtros de un listado: una tarjeta que agrupa los controles de búsqueda.
// En el celular (HU-97) queda plegada tras un botón "Filtros" para que el listado se vea de inmediato; los controles
// siguen montados (solo ocultos), así que los valores elegidos se mantienen. siempreVisible: no se pliega (cuando el
// filtro es la operación misma de la pantalla, p. ej. buscar el pedido a devolver o el período del dashboard).
export function Filtros({ titulo = 'Filtros', siempreVisible = false, children }) {
  const movil = useEsMovil();
  const [abierto, setAbierto] = useState(false);
  if (movil && !siempreVisible) {
    return (
      <div className={`fc-filtros fc-filtros-plegable${abierto ? ' abierto' : ''}`}>
        <button type="button" className="fc-filtros-boton" aria-expanded={abierto} onClick={() => setAbierto((a) => !a)}>
          <span><i className="bi bi-funnel me-1" />{titulo}</span>
          <i className={`bi ${abierto ? 'bi-chevron-up' : 'bi-chevron-down'}`} aria-hidden="true" />
        </button>
        <div hidden={!abierto}>{children}</div>
      </div>
    );
  }
  return (
    <div className="fc-filtros">
      {titulo && <div className="fc-filtros-titulo"><i className="bi bi-funnel me-1" />{titulo}</div>}
      {children}
    </div>
  );
}

// Pares etiqueta / valor (datos de un pedido, un turno, una orden…). filas: [[etiqueta, valor]]; las vacías se omiten.
export function Ficha({ filas }) {
  return (
    <dl className="fc-ficha">
      {filas.filter(([, v]) => v !== false && v != null).map(([k, v]) => (
        <div key={k}><dt>{k}</dt><dd>{v}</dd></div>
      ))}
    </dl>
  );
}

export function Pager({ page, limit, total, onPage }) {
  const pages = Math.max(1, Math.ceil(total / limit));
  if (pages <= 1) return <div className="text-muted small">{total} registro(s)</div>;
  return (
    <div className="d-flex justify-content-between align-items-center">
      <span className="text-muted small">{total} registro(s)</span>
      <div className="btn-group">
        <button className="btn btn-outline-secondary btn-sm" disabled={page <= 1} onClick={() => onPage(page - 1)}>
          <i className="bi bi-chevron-left" />
        </button>
        <span className="btn btn-outline-secondary btn-sm disabled">{page} / {pages}</span>
        <button className="btn btn-outline-secondary btn-sm" disabled={page >= pages} onClick={() => onPage(page + 1)}>
          <i className="bi bi-chevron-right" />
        </button>
      </div>
    </div>
  );
}

export function Field({ label, children, hint }) {
  return (
    <div className="mb-3">
      <label className="form-label">{label}</label>
      {children}
      {hint && <div className="form-text">{hint}</div>}
    </div>
  );
}
