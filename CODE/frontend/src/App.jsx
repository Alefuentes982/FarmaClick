import { Suspense, lazy, useEffect, useRef, useState } from 'react';
import { NavLink, Navigate, Route, Routes, useLocation } from 'react-router-dom';
import { useAuth } from './AuthContext.jsx';
import { Spinner } from './components/ui.jsx';
import { useTablasApiladas } from './components/tablasApiladas.js';
import modulos from './modules/index.js';
import Login from './modules/auth/Login.jsx';
import logo from './assets/farmaclick-logo.svg';
// La tienda se carga en un archivo aparte: el personal no descarga su código.
const TiendaApp = lazy(() => import('./tienda/TiendaApp.jsx'));
const esTienda = (ruta) => ruta === '/tienda' || ruta.startsWith('/tienda/');

const entradas = modulos
  .flatMap((m) => m.nav.map((n) => ({ ...n, modulo: m.modulo })))
  .sort((a, b) => a.orden - b.orden);

function Layout() {
  const { user, logout, can } = useAuth();
  const { pathname } = useLocation();
  const principal = useRef(null);
  // Celular y tablet (bajo 992 px): los módulos van en un menú desplegable que se abre con el botón de tres líneas
  // (HU-97). Se cierra al elegir un módulo, al tocar fuera o con Escape.
  const [menu, setMenu] = useState(false);
  useEffect(() => { setMenu(false); }, [pathname]);
  useEffect(() => {
    if (!menu) return undefined;
    const alTeclado = (e) => { if (e.key === 'Escape') setMenu(false); };
    document.addEventListener('keydown', alTeclado);
    return () => document.removeEventListener('keydown', alTeclado);
  }, [menu]);
  useTablasApiladas(principal);
  const modulosVisibles = entradas.filter((e) => can(e.modulo));
  const actual = modulosVisibles.find((e) => pathname === e.to || pathname.startsWith(`${e.to}/`));
  return (
    <>
      <header className="fc-topbar">
        <div className="container d-flex align-items-center gap-2 py-2">
          <button type="button" className="btn fc-hamburguesa d-lg-none" aria-label={menu ? 'Cerrar menú' : 'Abrir menú'}
            aria-expanded={menu} aria-controls="fc-menu-modulos" onClick={() => setMenu((m) => !m)}>
            <i className={`bi ${menu ? 'bi-x-lg' : 'bi-list'}`} aria-hidden="true" />
          </button>
          <img src={logo} alt="FarmaClick" className="fc-logo" />
          {actual && <span className="fc-modulo-actual d-none d-sm-inline d-lg-none text-truncate">{actual.label}</span>}
          <div className="d-flex align-items-center gap-2 gap-sm-3 fc-topbar-usuario ms-auto">
            <i className="bi bi-person-circle fs-5 d-none d-sm-inline text-muted" aria-hidden="true" />
            <span className="fc-usuario" title={`${user.nombre} · ${user.rol}`}>
              <span className="fc-usuario-nombre">{user.nombre}</span>
              <span className="fc-usuario-rol">{user.rol}</span>
            </span>
            <button className="btn btn-sm btn-outline-secondary flex-shrink-0" onClick={logout} title="Cerrar sesión">
              Salir
            </button>
          </div>
        </div>
      </header>
      {menu && <div className="fc-menu-fondo d-lg-none" onClick={() => setMenu(false)} aria-hidden="true" />}
      <nav id="fc-menu-modulos" className={`fc-nav${menu ? ' abierto' : ''}`} aria-label="Módulos">
        <div className="container">
          <div className="fc-nav-lista">
            {modulosVisibles.map((e) => (
              <NavLink key={e.to} to={e.to} className="nav-link" onClick={() => setMenu(false)}><i className={`bi ${e.icon} me-1`} />{e.label}</NavLink>
            ))}
          </div>
          <div className="fc-menu-usuario d-sm-none">
            <span><i className="bi bi-person-circle me-2" aria-hidden="true" /><strong>{user.nombre}</strong> · {user.rol}</span>
            <button className="btn btn-sm btn-outline-secondary" onClick={logout}>Salir</button>
          </div>
        </div>
      </nav>
      <main className="container pb-5" ref={principal}>
        <Routes>
          <Route path="/" element={<Inicio />} />
          {modulos.flatMap((m) => m.rutas.map((r) => (
            <Route key={r.path} path={r.path} element={<Guard modulo={m.modulo}>{r.element}</Guard>} />
          )))}
          <Route path="*" element={<Navigate to="/" replace />} />
        </Routes>
      </main>
    </>
  );
}

// Redirige al primer módulo al que el usuario tiene acceso.
function Inicio() {
  const { can } = useAuth();
  const primera = entradas.find((e) => can(e.modulo));
  return primera ? <Navigate to={primera.to} replace /> : <div className="alert alert-warning">Su rol no tiene módulos habilitados.</div>;
}

// El permiso real lo exige el backend; esto solo evita mostrar pantallas que fallarían.
function Guard({ modulo, children }) {
  const { can } = useAuth();
  return can(modulo) ? children : <div className="alert alert-warning">No tiene permiso para acceder a este módulo.</div>;
}

export default function App() {
  const { user, cargando } = useAuth();
  const location = useLocation();
  // La tienda es pública: no espera la sesión ni redirige al login.
  if (esTienda(location.pathname)) {
    return (
      <Suspense fallback={<Spinner />}>
        <Routes><Route path="/tienda/*" element={<TiendaApp />} /></Routes>
      </Suspense>
    );
  }
  if (cargando) return <Spinner />;
  if (!user) {
    return (
      <Routes>
        <Route path="/login" element={<Login />} />
        <Route path="*" element={<Navigate to="/login" replace state={{ from: location.pathname }} />} />
      </Routes>
    );
  }
  return (
    <Routes>
      <Route path="/login" element={<Navigate to="/" replace />} />
      <Route path="*" element={<Layout />} />
    </Routes>
  );
}
