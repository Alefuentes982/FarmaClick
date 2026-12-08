// Prueba de rendimiento de FarmaClick con k6 (HU-57): sistema del personal y tienda en línea al mismo tiempo.
//
// Dónde: en TU computador, con Docker Desktop abierto, desde la carpeta raíz del repositorio (Git Bash).
// No hace falta instalar k6: corre en un contenedor.
//   Producción:
//     docker run --rm -i -e URL=https://farmaclick-medifarm.duckdns.org -e CORREO="$ADMIN_CORREO" -e CLAVE="$ADMIN_CLAVE" \
//       grafana/k6 run - < pruebas/rendimiento/carga_k6.js | tee k6_prod_$(date +%Y%m%d).txt
//   Local (con docker compose up):
//     docker run --rm -i -e URL=http://host.docker.internal:3000 grafana/k6 run - < pruebas/rendimiento/carga_k6.js
//
// Escenarios (corren en paralelo durante 2 minutos):
//   personal: 20 usuarios del personal consultan stock, productos y dashboard (igual que la línea base del 20-10).
//   tienda:   clientes navegando la tienda a 1,5 solicitudes por segundo (90 por minuto). La tienda limita a 120 por
//             minuto por IP (protección contra abuso); como k6 sale de una sola IP, se mide por debajo de ese límite.
//             Un cliente real tiene su propia IP, así que el límite no lo afecta.
// Metas: menos de 1% de errores y el 95% de las respuestas en menos de 800 ms (personal) y 1000 ms (tienda).
import http from 'k6/http';
import { check, sleep } from 'k6';

const URL = (__ENV.URL || 'http://localhost:3000').replace(/\/+$/, '');

export const options = {
  scenarios: {
    personal: {
      executor: 'ramping-vus',
      exec: 'personal',
      stages: [
        { duration: '30s', target: 10 },
        { duration: '1m', target: 20 },
        { duration: '30s', target: 0 },
      ],
    },
    tienda: {
      executor: 'constant-arrival-rate',
      exec: 'tienda',
      rate: 3,
      timeUnit: '2s', // 1,5 solicitudes por segundo
      duration: '2m',
      preAllocatedVUs: 5,
      maxVUs: 10,
    },
  },
  thresholds: {
    http_req_failed: ['rate<0.01'],
    'http_req_duration{escenario:personal}': ['p(95)<800'],
    'http_req_duration{escenario:tienda}': ['p(95)<1000'],
    'checks{escenario:tienda}': ['rate>0.99'],
  },
};

export function setup() {
  const r = http.post(`${URL}/api/auth/login`, JSON.stringify({
    correo: __ENV.CORREO || 'admin@farmaclick.local', password: __ENV.CLAVE || 'Admin12345',
  }), { headers: { 'Content-Type': 'application/json' } });
  check(r, { 'login del personal 200': (x) => x.status === 200 });
  // Productos reales del catálogo para abrir sus fichas.
  const cat = http.get(`${URL}/api/tienda/productos?limit=24`);
  const ids = cat.status === 200 ? (cat.json('data') || []).map((p) => p.id) : [];
  check(cat, { 'catálogo con productos': () => ids.length > 0 });
  return { token: r.json('access_token'), ids };
}

export function personal(data) {
  const h = { headers: { Authorization: `Bearer ${data.token}` }, tags: { escenario: 'personal' } };
  const rs = http.batch([
    ['GET', `${URL}/api/health/db`, null, { tags: { escenario: 'personal' } }],
    ['GET', `${URL}/api/inventario/stock`, null, h],
    ['GET', `${URL}/api/productos?q=para`, null, h],
    ['GET', `${URL}/api/dashboard/resumen`, null, h],
  ]);
  rs.forEach((r) => check(r, { 'personal 200': (x) => x.status === 200 }, { escenario: 'personal' }));
  sleep(1);
}

const BUSQUEDAS = ['para', 'crema', 'vitamina', 'jarabe', 'protector', ''];
const tag = { tags: { escenario: 'tienda' } };

// Cada iteración es una solicitud distinta de un cliente que navega: portada, búsqueda, ficha, comunas o carro.
export function tienda(data) {
  const paso = __ITER % 5;
  let r;
  if (paso === 0) r = http.get(`${URL}/api/tienda/productos?orden=relevancia&limit=12`, tag);
  else if (paso === 1) r = http.get(`${URL}/api/tienda/productos?q=${BUSQUEDAS[__ITER % BUSQUEDAS.length]}`, tag);
  else if (paso === 2 && data.ids.length) r = http.get(`${URL}/api/tienda/productos/${data.ids[__ITER % data.ids.length]}`, tag);
  else if (paso === 3) r = http.get(`${URL}/api/tienda/comunas`, tag);
  else {
    const items = data.ids.slice(0, 2).map((id) => ({ producto_id: id, cantidad: 1 }));
    r = http.post(`${URL}/api/tienda/carrito/cotizar`, JSON.stringify({ items }),
      { headers: { 'Content-Type': 'application/json' }, tags: { escenario: 'tienda' } });
  }
  check(r, { 'tienda 200': (x) => x.status === 200 }, { escenario: 'tienda' });
}
