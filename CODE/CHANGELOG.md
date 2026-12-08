# Cambios de FarmaClick

Formato: una entrada por versión publicada en producción, con las historias que incluye.

## [1.0.0] - 2026-11-25

Primera versión de producción entregada a MediFarm: módulo administrativo completo y tienda en línea.

### Módulo administrativo (Sprints 1 a 4)
- Acceso con correo y contraseña, menú según el rol, administración de usuarios, roles, sucursales y matriz de permisos (HU-03 a HU-08).
- Catálogo: proveedores con RUT validado, productos con precio por margen, activación (HU-09 a HU-12).
- Abastecimiento: órdenes de compra en borrador, emisión, recepción total o parcial con lote y vencimiento, PDF (HU-13 a HU-16, HU-54).
- Inventario por lotes y sucursal, alertas de mínimo, baja de vencidos, kardex inmutable, ajustes y mermas (HU-17 a HU-20).
- Pedidos con número correlativo y reserva de stock por FEFO; cobro con varios medios de pago y comprobante PDF (HU-21 a HU-25).
- Caja: turnos, venta en mostrador con lector, redondeo del efectivo (Ley 20.956), cierre ciego, devoluciones, historial y revisión de turnos, cierre Z y reporte X, cierre automático 23:59, farmacia de turno y fuerza mayor (HU-26 a HU-44).
- Dashboard y reportes exportables (HU-45, HU-46).
- Plataforma: Docker, CI/CD con GitHub Actions, Oracle Cloud, Supabase dev y producción, HTTPS, correo, respaldos cifrados, renovación del certificado (HU-01, HU-02, HU-47 a HU-53, HU-59 a HU-64).

### Tienda en línea (Sprints 5 a 7)
- Estructura pública, catálogo con búsqueda y categorías, ficha con disponibilidad, carro y guía de compra (HU-65 a HU-67, HU-70, HU-84, HU-95).
- Cuenta de cliente, datos de despacho, checkout con retiro o despacho y costo por comuna (HU-68, HU-69, HU-71, HU-78).
- Pago con Webpay Plus, pagos rechazados o anulados, anulación y reembolso (HU-72, HU-73, HU-80).
- Cola de pedidos web, entrega de retiro con número y RUT, Mis pedidos, correos al cliente (HU-74 a HU-77, HU-79).
- Fotos reales de los productos, vida útil mínima al recibir y para vender en línea, desglose de caja y pago mixto (HU-87, HU-88, HU-90, HU-91, HU-93, HU-96).
- Acceso público por un Worker de Cloudflare (HU-92).

### Estabilización (Sprint 8)
- Seguridad: RLS en las 5 tablas nuevas del Sprint 7 (migración 022) y cabeceras HSTS, CSP, Permissions-Policy, COOP y CORP en Nginx (HU-58).
- Pruebas de seguridad y rendimiento con la tienda publicada (HU-57, HU-58).
- Las listas de pedidos muestran el total pagado, con el despacho (BUG-01).
- `/api/health` informa la versión desplegada (HU-85).
- Guion de demostración, pruebas de aceptación con MediFarm y manual de usuario (HU-86, HU-83, HU-61).

### Fuera de esta versión (mejoras futuras)
Facturación electrónica (SII), control sanitario de recetas (ISP), precios dinámicos, pruebas de integración con base real (HU-56), logo en Excel y correos (HU-63), ventas web por canal (HU-81), guía de despacho y factura (HU-89) y suscripción a ofertas (HU-94).
