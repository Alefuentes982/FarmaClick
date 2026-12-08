-- Verificación antes de la demostración (HU-86). SOLO LEE: se corre en farmaclick-prod el día de la demo.
-- Dónde: Supabase > farmaclick-prod > SQL Editor > New query > pegar todo > Run.
-- Cambia el SKU de la primera línea si la demo usa otro producto.
WITH param AS (SELECT 'MED-005'::text AS sku, 'Casa Matriz'::text AS sucursal),
p AS (SELECT pr.id, pr.sku, pr.nombre, pr.activo, pr.imagen_url
        FROM producto pr JOIN param ON pr.sku = param.sku),
s AS (SELECT su.id FROM sucursal su JOIN param ON su.nombre = param.sucursal)
SELECT 'DEMO-01 Producto de la demo activo' AS control,
       COALESCE((SELECT nombre || ' · ' || CASE WHEN activo THEN 'activo' ELSE 'INACTIVO' END FROM p), 'NO EXISTE ESE SKU') AS resultado
UNION ALL
SELECT 'DEMO-02 Tiene foto en la tienda',
       COALESCE((SELECT CASE WHEN imagen_url IS NULL THEN 'SIN FOTO' ELSE 'con foto' END FROM p), '-')
UNION ALL
SELECT 'DEMO-03 Stock en el mesón (Casa Matriz)',
       COALESCE((SELECT disponible::text FROM vw_stock_disponible v WHERE v.producto_id = (SELECT id FROM p) AND v.sucursal_id = (SELECT id FROM s)), '0')
UNION ALL
SELECT 'DEMO-04 Stock que ve la tienda (con vida útil mínima)',
       COALESCE((SELECT disponible::text FROM vw_stock_disponible_web v WHERE v.producto_id = (SELECT id FROM p) AND v.sucursal_id = (SELECT id FROM s)), '0')
UNION ALL
SELECT 'DEMO-05 Comunas con costo de despacho activo', (SELECT count(*)::text FROM costo_despacho WHERE activo)
UNION ALL
SELECT 'DEMO-06 Pedidos web esperando en la cola', (SELECT count(*)::text FROM pedido pe JOIN estado_pedido e ON e.id = pe.estado_pedido_id
                                                    WHERE pe.tipo_entrega IS NOT NULL AND e.nombre IN ('Pagado', 'En preparación', 'Listo para retiro', 'En despacho'))
UNION ALL
SELECT 'DEMO-07 Correos al cliente pendientes o con error', (SELECT count(*)::text FROM correo_pedido WHERE enviado_en IS NULL);
