-- =====================================================================
-- 022 — Seguridad a nivel de fila en las tablas nuevas del Sprint 7 (HU-58)
--   * La prueba de seguridad del Sprint 8 (pruebas/seguridad/seguridad_rls.sql) encontró 5 tablas sin RLS:
--     parametro (015), costo_despacho (016), pedido_estado_historial (017), transaccion_reembolso (018) y
--     correo_pedido (019). La regla del proyecto es que TODAS las tablas de public tengan RLS activado, con la
--     política p_backend_all para el backend y sin políticas para anon/authenticated (red de seguridad: aunque
--     alguien les conceda permisos por error, no verán filas).
--   * Además se quitan los permisos que anon y authenticated pudieran tener sobre esas tablas (Supabase).
--   * El backend (app_backend) sigue igual: la política le permite todo y sus GRANT no cambian.
-- Idempotente. Ejecutar en el editor SQL de Supabase (primero dev, después prod).
-- =====================================================================
BEGIN;

DO $$
DECLARE
    t TEXT;
    r TEXT;
BEGIN
    FOREACH t IN ARRAY ARRAY['parametro', 'costo_despacho', 'pedido_estado_historial', 'transaccion_reembolso', 'correo_pedido'] LOOP
        IF to_regclass('public.' || t) IS NULL THEN
            RAISE EXCEPTION 'Falta la tabla %: aplique antes las migraciones 015 a 019.', t;
        END IF;
        EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
        IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = t AND policyname = 'p_backend_all') THEN
            EXECUTE format('CREATE POLICY p_backend_all ON public.%I FOR ALL TO app_backend USING (true) WITH CHECK (true)', t);
        END IF;
        FOREACH r IN ARRAY ARRAY['anon', 'authenticated'] LOOP
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN
                EXECUTE format('REVOKE ALL ON public.%I FROM %I', t, r);
            END IF;
        END LOOP;
    END LOOP;
END $$;

COMMIT;
