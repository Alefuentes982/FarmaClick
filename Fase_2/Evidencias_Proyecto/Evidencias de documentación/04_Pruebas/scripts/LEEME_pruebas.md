# Pruebas de seguridad y rendimiento (HU-58 y HU-57)

Scripts que se corren desde **tu computador**, no dentro de las VM. Los resultados se guardan como evidencia en la
tarjeta de Trello de cada historia y en el Plan de Pruebas (DOC-08); no se suben al repositorio.

| Archivo | Qué prueba | Dónde se corre | Qué necesita |
|---|---|---|---|
| `seguridad/humo_y_seguridad.sh` | Humo, permisos por rol, tienda (sesión de cliente, costos ocultos, Webpay), entradas maliciosas y cabeceras | Git Bash, carpeta raíz del repo | curl (viene con Git Bash) |
| `seguridad/seguridad_rls.sql` | RLS en las 44 tablas, permisos de anon/authenticated, kardex inmutable | Supabase > SQL Editor (dev y prod) | Solo lee |
| `seguridad/plan_zap.yaml` | Escaneo pasivo con OWASP ZAP de la tienda y el sistema | Git Bash o PowerShell, carpeta `pruebas/seguridad` | Docker Desktop |
| `rendimiento/carga_k6.js` | 20 usuarios del personal + clientes de la tienda durante 2 minutos | Git Bash, carpeta raíz del repo | Docker Desktop |

Las claves nunca se escriben en estos archivos: se definen con `export` en la misma ventana de Git Bash.
El paso a paso está en la Guía del Sprint 8.
