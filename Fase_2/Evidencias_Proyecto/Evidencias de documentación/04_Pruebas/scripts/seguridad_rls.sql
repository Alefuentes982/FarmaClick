-- Verificación de seguridad de la base de datos (HU-58). SOLO LEE: se puede correr en dev y en producción.
-- Dónde: Supabase > proyecto (farmaclick-dev o farmaclick-prod) > SQL Editor > New query > pegar todo > Run.
-- Resultado: una fila por control, con lo que se esperaba, lo que se obtuvo y si cumple.
WITH t AS (
    SELECT c.relname, c.relrowsecurity
      FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
     WHERE n.nspname = 'public' AND c.relkind = 'r'
), controles AS (
    SELECT 'SEG-BD-01 Tablas del esquema public' AS control,
           '44' AS esperado, (SELECT count(*) FROM t)::text AS obtenido
    UNION ALL
    SELECT 'SEG-BD-02 Tablas SIN seguridad a nivel de fila (RLS)', '0',
           (SELECT count(*) FROM t WHERE NOT relrowsecurity)::text
    UNION ALL
    SELECT 'SEG-BD-03 Tablas con la política del backend (p_backend_all)', '44',
           (SELECT count(DISTINCT tablename) FROM pg_policies WHERE schemaname = 'public' AND policyname = 'p_backend_all')::text
    UNION ALL
    SELECT 'SEG-BD-04 Políticas que abren datos a anon o authenticated', '0',
           (SELECT count(*) FROM pg_policies WHERE schemaname = 'public'
               AND (roles && ARRAY['anon', 'authenticated', 'public']::name[]))::text
    UNION ALL
    SELECT 'SEG-BD-05 Permisos de anon/authenticated sobre tablas y vistas', '0',
           (SELECT count(*) FROM information_schema.role_table_grants
             WHERE table_schema = 'public' AND grantee IN ('anon', 'authenticated'))::text
    UNION ALL
    SELECT 'SEG-BD-06 Funciones de public que anon/authenticated pueden ejecutar', '0',
           (SELECT count(*) FROM information_schema.role_routine_grants
             WHERE routine_schema = 'public' AND grantee IN ('anon', 'authenticated'))::text
    UNION ALL
    SELECT 'SEG-BD-07 El backend NO puede modificar el kardex (UPDATE/DELETE en movimiento_inventario)', '0',
           (SELECT count(*) FROM information_schema.role_table_grants
             WHERE table_schema = 'public' AND grantee = 'app_backend' AND table_name = 'movimiento_inventario'
               AND privilege_type IN ('UPDATE', 'DELETE'))::text
    UNION ALL
    SELECT 'SEG-BD-08 Tablas sin RLS (nombres)', '(ninguna)',
           COALESCE((SELECT string_agg(relname, ', ' ORDER BY relname) FROM t WHERE NOT relrowsecurity), '(ninguna)')
)
SELECT control, esperado, obtenido, CASE WHEN esperado = obtenido THEN 'CUMPLE' ELSE 'REVISAR' END AS resultado
  FROM controles;
