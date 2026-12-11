-- =====================================================================
-- KINETIKA - ENTREGA CONSOLIDADA DQL BASICO Y AVANZADO
-- PostgreSQL 19 / pgAdmin 4
-- Incluye soluciones DQL C01-C30 y DQL avanzado (clase + tarea).
--
-- IMPORTANTE:
-- 1. Ejecutar previamente DDL.sql y DML.sql del proyecto original.
-- 2. No ejecutar DML_sin_esquemas.sql: esta entrega usa los esquemas org,
--    commerce y training definidos en DDL.sql.
-- 3. El ZIP original no incluía los CSV/datos del Hito 3. Por ello, algunas
--    consultas y pruebas pueden devolver cero filas o no tener los registros
--    de ejemplo esperados. No se inventan esos resultados.
-- 4. Los CALL de demostración y pruebas que dependen de socios, pagos,
--    reservas, sesiones o check-ins del Hito 3 deben ejecutarse solo cuando
--    esos datos estén cargados.
-- 5. Los eventos TE1-TE3 son procedimientos; su programación real se hace
--    externamente (por ejemplo, con el Programador de tareas de Windows).
-- 6. REFRESH MATERIALIZED VIEW CONCURRENTLY requiere ejecutarse fuera de
--    un bloque explícito BEGIN/COMMIT.
--
-- Las versiones de TV2 y TV3 fueron ajustadas a las columnas reales del DDL
-- y se crearon exitosamente en la base del taller.
-- =====================================================================



-- #####################################################################
-- PARTE A - DQL BASICO (C01-C30)
-- #####################################################################

-- KINETIKA - SOLUCIONES DQL C01-C30
-- Autor: Abdel Cristancho
-- Motor: PostgreSQL
-- Fecha de corte del taller: 2026-11-30
-- NOTA: Las consultas se basan en DDL.sql y en los enunciados de DQL.sql.
-- Para obtener los resultados esperados, la base debe tener cargados los CSV
-- del hito 3. El ZIP recibido no contiene esos CSV; sin ellos algunas consultas
-- devolveran menos filas o resultados distintos.

-- =========================================================
-- NIVEL FACIL
-- =========================================================

-- C01. Catalogo de planes. Esperado: 6 filas.
SELECT
    p.name AS plan,
    p.duration_days AS dias,
    p.price AS precio
FROM commerce.plans AS p
ORDER BY p.price;

-- C02. Sedes activas. Esperado: 4 filas.
SELECT
    b.name AS sede,
    b.opened_on AS apertura,
    b.max_capacity AS capacidad
FROM org.branches AS b
WHERE b.status = 'ACTIVA'
ORDER BY b.opened_on;

-- C03. Entrenadores. Esperado: 8 filas.
SELECT
    e.full_name AS entrenador,
    e.email AS correo,
    e.hired_on AS contratado
FROM org.employees AS e
WHERE e.role = 'ENTRENADOR'
ORDER BY e.hired_on;

-- C04. Socios sin correo. Esperado: 6 filas.
SELECT
    m.document_number AS documento,
    m.first_name AS nombre,
    m.last_name AS apellido
FROM commerce.members AS m
WHERE m.email IS NULL
ORDER BY m.last_name, m.first_name;

-- C05. Equipos de cardio costosos. Esperado: 5 filas.
SELECT
    e.serial_number AS serial,
    e.name AS equipo,
    e.purchase_cost AS costo_compra
FROM org.equipment AS e
WHERE e.category = 'CARDIO'
  AND e.purchase_cost > 7000000
ORDER BY e.purchase_cost DESC;

-- C06. Socios por estado. Esperado: 3 filas.
SELECT
    m.status AS estado,
    COUNT(*) AS socios
FROM commerce.members AS m
GROUP BY m.status
ORDER BY m.status;

-- C07. Los 5 pagos mas altos de noviembre. Esperado: 5 filas.
SELECT
    p.paid_at AS fecha,
    p.amount AS monto,
    p.method AS metodo
FROM commerce.payments AS p
WHERE p.paid_at >= TIMESTAMP '2026-11-01 00:00:00'
  AND p.paid_at <  TIMESTAMP '2026-12-01 00:00:00'
ORDER BY p.amount DESC, p.paid_at ASC
LIMIT 5;

-- C08. Socios cuyo apellido empieza por M. Esperado: 17 filas.
SELECT
    CONCAT(m.first_name, ' ', m.last_name) AS nombre_completo,
    m.joined_on AS ingreso
FROM commerce.members AS m
WHERE m.last_name ILIKE 'M%'
ORDER BY m.last_name, m.first_name;

-- C09. Clases programadas. Esperado: 17 filas.
SELECT
    cs.starts_at AS inicio,
    ct.name AS clase,
    cs.capacity AS cupo
FROM training.class_sessions AS cs
JOIN training.class_types AS ct
  ON ct.id = cs.class_type_id
WHERE cs.status = 'PROGRAMADA'
ORDER BY cs.starts_at;

-- C10. Personal por sede. Esperado: 15 filas.
SELECT
    e.full_name AS empleado,
    e.role AS rol,
    b.name AS sede
FROM org.employees AS e
JOIN org.branches AS b
  ON b.id = e.branch_id
WHERE e.is_active IS TRUE
ORDER BY b.name, e.full_name;


-- =========================================================
-- NIVEL MEDIO
-- =========================================================

-- C11. Nomina por sede. Esperado: 5 filas.
SELECT
    b.name AS sede,
    COUNT(e.id) AS total_empleados,
    COUNT(e.id) FILTER (WHERE e.role = 'ENTRENADOR') AS entrenadores,
    COUNT(e.id) FILTER (WHERE e.role = 'RECEPCIONISTA') AS recepcionistas,
    ROUND(COALESCE(SUM(e.monthly_salary), 0), 2) AS nomina_mensual
FROM org.branches AS b
LEFT JOIN org.employees AS e
  ON e.branch_id = b.id
 AND e.is_active IS TRUE
GROUP BY b.id, b.name
ORDER BY nomina_mensual DESC, b.name;

-- C12. Costo de mantenimiento por sede. Esperado: 4 filas.
SELECT
    b.name AS sede,
    COUNT(mo.id) AS ordenes,
    COUNT(mo.id) FILTER (WHERE mo.closed_at IS NULL) AS ordenes_abiertas,
    ROUND(COALESCE(SUM(mo.cost), 0), 2) AS costo_total
FROM org.branches AS b
JOIN org.equipment AS eq
  ON eq.branch_id = b.id
LEFT JOIN org.maintenance_orders AS mo
  ON mo.equipment_id = eq.id
GROUP BY b.id, b.name
ORDER BY costo_total DESC, b.name;

-- C13. Socios por anio de ingreso y estado. Esperado: 8 filas.
SELECT
    EXTRACT(YEAR FROM m.joined_on)::INT AS anio,
    m.status AS estado,
    COUNT(*) AS socios
FROM commerce.members AS m
GROUP BY EXTRACT(YEAR FROM m.joined_on), m.status
ORDER BY anio, estado;

-- C14. Ventas por plan. Esperado: 6 filas.
SELECT
    p.name AS plan,
    COUNT(ms.id) AS membresias,
    p.price AS precio_lista,
    ROUND(AVG(ms.price_paid), 2) AS precio_promedio_pagado,
    COUNT(ms.id) FILTER (WHERE ms.price_paid < p.price) AS con_descuento
FROM commerce.plans AS p
LEFT JOIN commerce.memberships AS ms
  ON ms.plan_id = p.id
GROUP BY p.id, p.name, p.price
ORDER BY membresias DESC, p.name;

-- C15. Los 5 mejores vendedores de 2026. Esperado: 5 filas.
SELECT
    e.full_name AS vendedor,
    e.role AS rol,
    b.name AS sede,
    COUNT(ms.id) AS membresias,
    ROUND(SUM(ms.price_paid), 2) AS total_vendido
FROM commerce.memberships AS ms
JOIN org.employees AS e
  ON e.id = ms.sold_by_id
JOIN org.branches AS b
  ON b.id = e.branch_id
WHERE ms.start_date >= DATE '2026-01-01'
  AND ms.start_date <  DATE '2027-01-01'
GROUP BY e.id, e.full_name, e.role, b.name
ORDER BY total_vendido DESC, membresias DESC, vendedor
LIMIT 5;

-- C16. Asistencia por tipo de clase. Esperado: 7 filas.
WITH asistencia_por_sesion AS (
    SELECT
        cs.id AS session_id,
        cs.class_type_id,
        cs.status AS session_status,
        COUNT(bk.id) FILTER (WHERE bk.status = 'ASISTIO') AS asistentes
    FROM training.class_sessions AS cs
    LEFT JOIN training.bookings AS bk
      ON bk.session_id = cs.id
    GROUP BY cs.id, cs.class_type_id, cs.status
)
SELECT
    ct.name AS clase,
    COUNT(aps.session_id) FILTER (WHERE aps.session_status = 'REALIZADA')
        AS sesiones_realizadas,
    COALESCE(SUM(aps.asistentes) FILTER (WHERE aps.session_status = 'REALIZADA'), 0)
        AS asistencias,
    ROUND(
        AVG(aps.asistentes::NUMERIC)
            FILTER (WHERE aps.session_status = 'REALIZADA'),
        2
    ) AS promedio_por_sesion
FROM training.class_types AS ct
LEFT JOIN asistencia_por_sesion AS aps
  ON aps.class_type_id = ct.id
GROUP BY ct.id, ct.name
ORDER BY asistencias DESC, ct.name;

-- C17. Los socios que mas vinieron en noviembre. Esperado: 10 filas.
SELECT
    CONCAT(m.first_name, ' ', m.last_name) AS socio,
    b.name AS sede_principal,
    COUNT(ci.id) AS ingresos
FROM training.check_ins AS ci
JOIN commerce.members AS m
  ON m.id = ci.member_id
JOIN org.branches AS b
  ON b.id = m.home_branch_id
WHERE ci.checked_in_at >= TIMESTAMP '2026-11-01 00:00:00'
  AND ci.checked_in_at <  TIMESTAMP '2026-12-01 00:00:00'
GROUP BY m.id, m.first_name, m.last_name, b.name
HAVING COUNT(ci.id) >= 8
ORDER BY ingresos DESC, socio;

-- C18. Renovaciones de diciembre. Esperado: 32 filas.
SELECT
    CONCAT(m.first_name, ' ', m.last_name) AS socio,
    COALESCE(m.phone, 'SIN TELEFONO') AS telefono,
    p.name AS plan,
    ms.end_date AS vence,
    (ms.end_date - DATE '2026-11-30') AS dias_para_vencer
FROM commerce.memberships AS ms
JOIN commerce.members AS m
  ON m.id = ms.member_id
JOIN commerce.plans AS p
  ON p.id = ms.plan_id
WHERE ms.status = 'VIGENTE'
  AND ms.end_date >= DATE '2026-12-01'
  AND ms.end_date <  DATE '2027-01-01'
ORDER BY ms.end_date, socio;

-- C19. Tiempo de permanencia por sede. Esperado: 4 filas.
SELECT
    b.name AS sede,
    COUNT(ci.id) AS ingresos,
    COUNT(ci.id) FILTER (WHERE ci.checked_out_at IS NULL) AS sin_salida,
    ROUND(
        AVG(EXTRACT(EPOCH FROM (ci.checked_out_at - ci.checked_in_at)) / 60)
            FILTER (WHERE ci.checked_out_at IS NOT NULL),
        2
    ) AS minutos_promedio
FROM org.branches AS b
JOIN training.check_ins AS ci
  ON ci.branch_id = b.id
GROUP BY b.id, b.name
ORDER BY ingresos DESC, b.name;

-- C20. Inasistencia por entrenador. Esperado: 6 filas.
SELECT
    e.full_name AS entrenador,
    COUNT(DISTINCT cs.id) AS sesiones,
    COUNT(bk.id) FILTER (WHERE bk.status <> 'CANCELADA') AS reservas,
    COUNT(bk.id) FILTER (WHERE bk.status = 'NO_ASISTIO') AS inasistencias,
    ROUND(
        100.0 * COUNT(bk.id) FILTER (WHERE bk.status = 'NO_ASISTIO')
        / NULLIF(COUNT(bk.id) FILTER (WHERE bk.status <> 'CANCELADA'), 0),
        2
    ) AS pct_inasistencia
FROM training.class_sessions AS cs
JOIN org.employees AS e
  ON e.id = cs.trainer_id
LEFT JOIN training.bookings AS bk
  ON bk.session_id = cs.id
WHERE cs.status = 'REALIZADA'
  AND cs.starts_at >= TIMESTAMP '2026-11-01 00:00:00'
  AND cs.starts_at <  TIMESTAMP '2026-12-01 00:00:00'
GROUP BY e.id, e.full_name
ORDER BY pct_inasistencia DESC NULLS LAST, entrenador;


-- =========================================================
-- NIVEL ALTO
-- =========================================================

-- C21. Podio de asistencia por sede. Esperado: 17 filas.
WITH ingresos_por_socio AS (
    SELECT
        b.id AS branch_id,
        b.name AS sede,
        m.id AS member_id,
        CONCAT(m.first_name, ' ', m.last_name) AS socio,
        COUNT(ci.id) AS ingresos
    FROM org.branches AS b
    JOIN training.check_ins AS ci
      ON ci.branch_id = b.id
    JOIN commerce.members AS m
      ON m.id = ci.member_id
    WHERE ci.checked_in_at >= TIMESTAMP '2026-11-01 00:00:00'
      AND ci.checked_in_at <  TIMESTAMP '2026-12-01 00:00:00'
    GROUP BY b.id, b.name, m.id, m.first_name, m.last_name
),
podio AS (
    SELECT
        *,
        DENSE_RANK() OVER (
            PARTITION BY branch_id
            ORDER BY ingresos DESC
        ) AS puesto
    FROM ingresos_por_socio
)
SELECT
    sede,
    puesto,
    socio,
    ingresos
FROM podio
WHERE puesto <= 3
ORDER BY sede, puesto, socio;

-- C22. Socios que no renovaron. Esperado: 6 filas.
WITH ultima_membresia_vencida AS (
    SELECT DISTINCT ON (m.id)
        m.id AS member_id,
        CONCAT(m.first_name, ' ', m.last_name) AS socio,
        p.name AS plan_vencido,
        ms.end_date AS vencio
    FROM commerce.members AS m
    JOIN commerce.memberships AS ms
      ON ms.member_id = m.id
    JOIN commerce.plans AS p
      ON p.id = ms.plan_id
    WHERE m.status = 'ACTIVO'
      AND ms.end_date >= DATE '2026-09-01'
      AND ms.end_date <= DATE '2026-11-30'
      AND NOT EXISTS (
          SELECT 1
          FROM commerce.memberships AS posterior
          WHERE posterior.member_id = m.id
            AND posterior.start_date > ms.end_date
      )
    ORDER BY m.id, ms.end_date DESC, ms.start_date DESC
)
SELECT
    socio,
    plan_vencido,
    vencio,
    (DATE '2026-11-30' - vencio) AS dias_sin_membresia
FROM ultima_membresia_vencida
ORDER BY dias_sin_membresia DESC, socio;

-- C23. Recaudo mes a mes. Esperado: 11 filas.
WITH meses AS (
    SELECT
        generate_series(
            DATE '2026-01-01',
            DATE '2026-11-01',
            INTERVAL '1 month'
        )::DATE AS mes
),
recaudo AS (
    SELECT
        me.mes,
        COALESCE(SUM(p.amount), 0) AS recaudo
    FROM meses AS me
    LEFT JOIN commerce.payments AS p
      ON p.paid_at >= me.mes
     AND p.paid_at <  (me.mes + INTERVAL '1 month')
    GROUP BY me.mes
),
con_anterior AS (
    SELECT
        mes,
        recaudo,
        LAG(recaudo) OVER (ORDER BY mes) AS recaudo_mes_anterior
    FROM recaudo
)
SELECT
    TO_CHAR(mes, 'YYYY-MM') AS mes,
    ROUND(recaudo, 2) AS recaudo,
    ROUND(recaudo_mes_anterior, 2) AS recaudo_mes_anterior,
    ROUND(
        100.0 * (recaudo - recaudo_mes_anterior)
        / NULLIF(recaudo_mes_anterior, 0),
        2
    ) AS variacion_pct
FROM con_anterior
ORDER BY mes;

-- C24. Hora pico de cada sede. Esperado: 4 filas.
WITH ingresos_por_hora AS (
    SELECT
        b.id AS branch_id,
        b.name AS sede,
        EXTRACT(HOUR FROM ci.checked_in_at)::INT AS hora_pico,
        COUNT(*) AS ingresos
    FROM org.branches AS b
    JOIN training.check_ins AS ci
      ON ci.branch_id = b.id
    WHERE ci.checked_in_at >= TIMESTAMP '2026-11-01 00:00:00'
      AND ci.checked_in_at <  TIMESTAMP '2026-12-01 00:00:00'
    GROUP BY b.id, b.name, EXTRACT(HOUR FROM ci.checked_in_at)
),
clasificado AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY branch_id
            ORDER BY ingresos DESC, hora_pico ASC
        ) AS rn
    FROM ingresos_por_hora
)
SELECT
    sede,
    hora_pico,
    ingresos
FROM clasificado
WHERE rn = 1
ORDER BY sede;

-- C25. Huecos entre membresias. Esperado: 17 filas.
WITH historial AS (
    SELECT
        m.id AS member_id,
        CONCAT(m.first_name, ' ', m.last_name) AS socio,
        ms.start_date,
        ms.end_date,
        LAG(ms.end_date) OVER (
            PARTITION BY m.id
            ORDER BY ms.start_date, ms.id
        ) AS fin_membresia_anterior
    FROM commerce.memberships AS ms
    JOIN commerce.members AS m
      ON m.id = ms.member_id
)
SELECT
    socio,
    fin_membresia_anterior,
    start_date AS inicio_siguiente,
    (start_date - fin_membresia_anterior) AS dias_sin_cobertura
FROM historial
WHERE fin_membresia_anterior IS NOT NULL
  AND start_date - fin_membresia_anterior > 10
ORDER BY dias_sin_cobertura DESC, socio;

-- C26. La red de cada referidor. Esperado: 14 filas.
WITH RECURSIVE red AS (
    -- Primer nivel: referidos directos.
    SELECT
        m.id AS referidor_id,
        referido.id AS referido_id,
        ARRAY[m.id, referido.id] AS camino
    FROM commerce.members AS m
    JOIN commerce.members AS referido
      ON referido.referred_by_id = m.id

    UNION ALL

    -- Niveles siguientes: referidos de los referidos.
    SELECT
        red.referidor_id,
        siguiente.id AS referido_id,
        red.camino || siguiente.id
    FROM red
    JOIN commerce.members AS siguiente
      ON siguiente.referred_by_id = red.referido_id
    WHERE NOT siguiente.id = ANY(red.camino)
),
directos AS (
    SELECT
        referred_by_id AS referidor_id,
        COUNT(*) AS referidos_directos
    FROM commerce.members
    WHERE referred_by_id IS NOT NULL
    GROUP BY referred_by_id
),
red_unica AS (
    SELECT DISTINCT referidor_id, referido_id
    FROM red
),
pagos_por_socio AS (
    SELECT
        ms.member_id,
        SUM(pay.amount) AS total_pagado
    FROM commerce.memberships AS ms
    JOIN commerce.payments AS pay
      ON pay.membership_id = ms.id
    GROUP BY ms.member_id
),
pagos_red AS (
    SELECT
        ru.referidor_id,
        COUNT(DISTINCT ru.referido_id) AS red_total,
        ROUND(COALESCE(SUM(pps.total_pagado), 0), 2) AS recaudo_red
    FROM red_unica AS ru
    LEFT JOIN pagos_por_socio AS pps
      ON pps.member_id = ru.referido_id
    GROUP BY ru.referidor_id
)
SELECT
    CONCAT(m.first_name, ' ', m.last_name) AS socio,
    d.referidos_directos,
    pr.red_total,
    pr.recaudo_red
FROM pagos_red AS pr
JOIN commerce.members AS m
  ON m.id = pr.referidor_id
JOIN directos AS d
  ON d.referidor_id = pr.referidor_id
ORDER BY pr.red_total DESC, pr.recaudo_red DESC, socio;

-- C27. Tope semanal superado. Esperado: 1 fila.
SELECT
    CONCAT(m.first_name, ' ', m.last_name) AS socio,
    p.name AS plan,
    p.max_classes_per_week AS tope_semanal,
    DATE_TRUNC('week', cs.starts_at)::DATE AS semana,
    COUNT(*) AS clases
FROM training.bookings AS bk
JOIN training.class_sessions AS cs
  ON cs.id = bk.session_id
JOIN commerce.members AS m
  ON m.id = bk.member_id
JOIN commerce.memberships AS ms
  ON ms.member_id = m.id
 AND cs.starts_at::DATE BETWEEN ms.start_date AND ms.end_date
JOIN commerce.plans AS p
  ON p.id = ms.plan_id
WHERE bk.status = 'ASISTIO'
  AND cs.starts_at >= TIMESTAMP '2026-11-01 00:00:00'
  AND cs.starts_at <  TIMESTAMP '2026-12-01 00:00:00'
  AND p.max_classes_per_week IS NOT NULL
GROUP BY m.id, m.first_name, m.last_name, p.name,
         p.max_classes_per_week, DATE_TRUNC('week', cs.starts_at)::DATE
HAVING COUNT(*) > p.max_classes_per_week
ORDER BY semana, socio;

-- C28. Hoja de vida de los equipos. Esperado: 14 filas.
WITH mantenimiento AS (
    SELECT
        mo.equipment_id,
        COUNT(*) AS ordenes,
        SUM(mo.cost) AS costo_mantenimiento,
        MAX(mo.closed_at) FILTER (WHERE mo.closed_at IS NOT NULL)::DATE
            AS ultima_cerrada
    FROM org.maintenance_orders AS mo
    GROUP BY mo.equipment_id
)
SELECT
    eq.serial_number AS serial,
    eq.name AS equipo,
    b.name AS sede,
    COALESCE(mt.ordenes, 0) AS ordenes,
    ROUND(COALESCE(mt.costo_mantenimiento, 0), 2) AS costo_mantenimiento,
    ROUND(
        100.0 * COALESCE(mt.costo_mantenimiento, 0) / eq.purchase_cost,
        2
    ) AS pct_sobre_compra,
    mt.ultima_cerrada,
    (DATE '2026-11-30' - mt.ultima_cerrada) AS dias_desde_ultima
FROM org.equipment AS eq
JOIN org.branches AS b
  ON b.id = eq.branch_id
LEFT JOIN mantenimiento AS mt
  ON mt.equipment_id = eq.id
ORDER BY pct_sobre_compra DESC, eq.serial_number;

-- C29. Matriz de asistencia. Esperado: 10 filas.
WITH matriz AS (
    SELECT
        m.id AS member_id,
        CONCAT(m.first_name, ' ', m.last_name) AS socio,
        COUNT(*) FILTER (WHERE ct.name = 'Spinning') AS spinning,
        COUNT(*) FILTER (WHERE ct.name = 'Yoga') AS yoga,
        COUNT(*) FILTER (WHERE ct.name = 'Funcional') AS funcional,
        COUNT(*) FILTER (WHERE ct.name = 'Pilates') AS pilates,
        COUNT(*) FILTER (WHERE ct.name = 'Rumba') AS rumba,
        COUNT(*) FILTER (WHERE ct.name = 'Boxeo Fitness') AS boxeo
    FROM commerce.members AS m
    JOIN training.bookings AS bk
      ON bk.member_id = m.id
     AND bk.status = 'ASISTIO'
    JOIN training.class_sessions AS cs
      ON cs.id = bk.session_id
    JOIN training.class_types AS ct
      ON ct.id = cs.class_type_id
    GROUP BY m.id, m.first_name, m.last_name
),
con_total AS (
    SELECT
        *,
        (spinning + yoga + funcional + pilates + rumba + boxeo) AS total
    FROM matriz
)
SELECT
    socio,
    spinning,
    yoga,
    funcional,
    pilates,
    rumba,
    boxeo,
    total,
    CASE
        WHEN total = 0 THEN NULL
        ELSE (
            SELECT v.clase
            FROM (VALUES
                ('Spinning', spinning, 1),
                ('Yoga', yoga, 2),
                ('Funcional', funcional, 3),
                ('Pilates', pilates, 4),
                ('Rumba', rumba, 5),
                ('Boxeo Fitness', boxeo, 6)
            ) AS v(clase, cantidad, prioridad)
            ORDER BY v.cantidad DESC, v.prioridad
            LIMIT 1
        )
    END AS clase_favorita
FROM con_total
ORDER BY total DESC, socio
LIMIT 10;

-- C30. Socios en riesgo de abandono. Esperado: 4 filas.
WITH ultima_visita AS (
    SELECT
        ci.member_id,
        MAX(ci.checked_in_at)::DATE AS ultimo_ingreso
    FROM training.check_ins AS ci
    GROUP BY ci.member_id
),
membresia_vigente AS (
    SELECT DISTINCT ON (ms.member_id)
        ms.member_id,
        ms.plan_id,
        ms.end_date
    FROM commerce.memberships AS ms
    WHERE ms.status = 'VIGENTE'
      AND ms.start_date <= DATE '2026-11-30'
      AND ms.end_date >= DATE '2026-11-30'
    ORDER BY ms.member_id, ms.end_date DESC, ms.start_date DESC
)
SELECT
    CONCAT(m.first_name, ' ', m.last_name) AS socio,
    p.name AS plan,
    mv.end_date AS vence,
    uv.ultimo_ingreso,
    CASE
        WHEN uv.ultimo_ingreso IS NULL THEN NULL
        ELSE DATE '2026-11-30' - uv.ultimo_ingreso
    END AS dias_sin_venir
FROM commerce.members AS m
JOIN membresia_vigente AS mv
  ON mv.member_id = m.id
JOIN commerce.plans AS p
  ON p.id = mv.plan_id
LEFT JOIN ultima_visita AS uv
  ON uv.member_id = m.id
WHERE m.status = 'ACTIVO'
  AND (
      uv.ultimo_ingreso IS NULL
      OR uv.ultimo_ingreso < DATE '2026-11-16'
  )
ORDER BY (uv.ultimo_ingreso IS NOT NULL), uv.ultimo_ingreso, socio;


-- #####################################################################
-- PARTE B - DQL AVANZADO (EJERCICIOS EN CLASE Y TAREA)
-- #####################################################################

-- =====================================================================
-- KINETIKA - DQL AVANZADO - ENUNCIADOS
-- Funciones, procedimientos, triggers, vistas materializadas y eventos
-- en PostgreSQL 18 (PL/pgSQL).
--
-- Base: kinetika con los catalogos y los CSV ya cargados (hito 3).
-- Fecha de corte: 2026-11-30.
--
-- PARTE 1: 10 ejercicios que hacemos juntos en clase (2 de cada tema).
-- PARTE 2: 15 ejercicios de tarea (3 de cada tema) para resolver en casa.
--
-- Reglas para todos:
--   * Usa exactamente los nombres pedidos y CREATE OR REPLACE.
--   * Cada validacion termina en RAISE EXCEPTION con un mensaje claro.
--   * Prueba cada objeto con un caso que pasa, dentro de BEGIN ... ROLLBACK
--     (asi la base queda igual), y con los casos que deben fallar dentro de
--     un bloque DO que atrape el error:
--       DO $$ BEGIN ... ; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Rechazado: %', SQLERRM; END $$;
--   * En un bloque DO, un procedimiento con parametro INOUT se llama con una
--     VARIABLE en esa posicion (DECLARE v_id BIGINT; ... CALL p(..., v_id)).
--   * Un ROLLBACK deshace los datos, pero NO devuelve los numeros que consumio
--     un IDENTITY: es normal ver huecos en los id.
--
-- Recuerda lo que cambia frente a MySQL:
--   * No hay DELIMITER: el cuerpo va entre $$ ... $$.
--   * SIGNAL SQLSTATE '45000'  -> RAISE EXCEPTION 'mensaje %', valor;
--   * DECLARE ... HANDLER      -> bloque EXCEPTION WHEN ... THEN
--   * Un trigger llama a una FUNCION que devuelve "trigger".
--   * No existe CREATE EVENT: un "evento" es un procedimiento que se programa
--     por fuera (Programador de tareas de Windows o pg_cron en Linux).
--   * Las funciones se marcan IMMUTABLE / STABLE / VOLATILE
--     (en MySQL: DETERMINISTIC / NOT DETERMINISTIC).
--   * MySQL no tiene vistas materializadas.
-- =====================================================================


-- #####################################################################
-- PARTE 1 - EJERCICIOS EN CLASE
-- #####################################################################

-- =====================================================================
-- 1. FUNCIONES
-- =====================================================================

-- G-F1. org.fn_antiguedad_anios(p_desde DATE, p_fecha DATE DEFAULT '2026-11-30') RETURNS INT
-- Devuelve los anios completos entre p_desde y p_fecha. Escribela en SQL
-- puro (LANGUAGE sql) y marcala IMMUTABLE. Usala para listar los 5
-- empleados con mas antiguedad.
-- Columnas: empleado, contratado, anios
-- Resultado esperado: 5 filas, todos con 7 anios; primero Ricardo Gomez (2019-01-10).
-- Escribe tu solucion aqui:
CREATE OR REPLACE FUNCTION org.fn_antiguedad_anios(p_desde DATE, p_fecha DATE DEFAULT DATE '2026-11-30')
RETURNS INT
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT EXTRACT(YEAR FROM AGE(p_fecha, p_desde))::INT;
$$;

SELECT e.full_name AS empleado,
       e.hired_on AS contratado,
       org.fn_antiguedad_anios(e.hired_on) AS anios
FROM org.employees e
ORDER BY anios DESC, e.hired_on, e.id
LIMIT 5;

-- G-F2. commerce.fn_total_pagado_socio(p_member_id BIGINT) RETURNS NUMERIC
-- Devuelve cuanto ha pagado un socio sumando los pagos de todas sus
-- membresias (0 si no tiene pagos). Si el socio no existe, lanza un error.
-- Usala para listar los 5 socios que mas han pagado.
-- Columnas: socio, total_pagado
-- Resultado esperado: 5 filas; los dos primeros con 2.049.800,00.
--   fn_total_pagado_socio(9999) -> error: el socio no existe
-- Escribe tu solucion aqui:
CREATE OR REPLACE FUNCTION commerce.fn_total_pagado_socio(p_member_id BIGINT)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_total NUMERIC(12,2);
BEGIN
    IF NOT EXISTS (SELECT 1 FROM commerce.members m WHERE m.id = p_member_id) THEN
        RAISE EXCEPTION 'El socio % no existe', p_member_id;
    END IF;

    SELECT COALESCE(SUM(pa.amount), 0)
    INTO v_total
    FROM commerce.payments pa
    JOIN commerce.memberships ms ON ms.id = pa.membership_id
    WHERE ms.member_id = p_member_id;

    RETURN v_total;
END;
$$;

SELECT m.first_name || ' ' || m.last_name AS socio,
       commerce.fn_total_pagado_socio(m.id) AS total_pagado
FROM commerce.members m
ORDER BY total_pagado DESC, m.id
LIMIT 5;

DO $$
BEGIN
    PERFORM commerce.fn_total_pagado_socio(9999);
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Rechazado: %', SQLERRM;
END;
$$;

-- =====================================================================
-- 2. PROCEDIMIENTOS
-- =====================================================================

-- G-P1. training.sp_registrar_ingreso(p_member_id BIGINT, p_branch_id BIGINT,
--       p_checked_in_at TIMESTAMP, INOUT p_check_in_id BIGINT DEFAULT NULL)
-- Registra la entrada de un socio a una sede y devuelve el id creado. Reglas:
--   1) el socio existe y esta ACTIVO;
--   2) tiene una membresia VIGENTE ese dia;
--   3) si su plan NO es multisede, solo entra a su sede principal;
--   4) no tiene ya un ingreso sin salida ese mismo dia.
-- Resultado esperado:
--   (9, 1, '2026-11-30 07:00') -> pasa (Valentina Vargas, su sede principal)
--   (8, 3, '2026-11-30 18:00') -> pasa (Sara Uribe, plan multisede)
--   (9, 2, '2026-11-30 07:00') -> error: su plan solo le permite su sede principal
--   (6, 2, '2026-11-30 07:00') -> error: el socio 6 esta CONGELADO
--   (9, 1, 07:00) y luego (9, 1, 18:00) el mismo dia -> error: ya tiene un ingreso sin salida
-- Escribe tu solucion aqui:
CREATE OR REPLACE PROCEDURE training.sp_registrar_ingreso(
    p_member_id BIGINT,
    p_branch_id BIGINT,
    p_checked_in_at TIMESTAMP,
    INOUT p_check_in_id BIGINT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_status commerce.member_status;
    v_home_branch_id BIGINT;
    v_multi BOOLEAN;
BEGIN
    SELECT m.status, m.home_branch_id
    INTO v_status, v_home_branch_id
    FROM commerce.members m
    WHERE m.id = p_member_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El socio % no existe', p_member_id;
    END IF;
    IF v_status <> 'ACTIVO' THEN
        RAISE EXCEPTION 'El socio % esta % y no puede ingresar', p_member_id, v_status;
    END IF;

    SELECT p.is_multi_branch
    INTO v_multi
    FROM commerce.memberships ms
    JOIN commerce.plans p ON p.id = ms.plan_id
    WHERE ms.member_id = p_member_id
      AND ms.status = 'VIGENTE'
      AND p_checked_in_at::DATE BETWEEN ms.start_date AND ms.end_date
    ORDER BY ms.end_date DESC
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El socio % no tiene una membresia vigente el %', p_member_id, p_checked_in_at::DATE;
    END IF;
    IF NOT v_multi AND p_branch_id <> v_home_branch_id THEN
        RAISE EXCEPTION 'El plan del socio % solo le permite ingresar a su sede principal (%)', p_member_id, v_home_branch_id;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM training.check_ins ci
        WHERE ci.member_id = p_member_id
          AND ci.checked_out_at IS NULL
          AND ci.checked_in_at::DATE = p_checked_in_at::DATE
    ) THEN
        RAISE EXCEPTION 'El socio % ya tiene un ingreso sin salida ese dia', p_member_id;
    END IF;

    INSERT INTO training.check_ins (checked_in_at, member_id, branch_id)
    VALUES (p_checked_in_at, p_member_id, p_branch_id)
    RETURNING id INTO p_check_in_id;

    RAISE NOTICE 'Ingreso % registrado para el socio % en la sede %', p_check_in_id, p_member_id, p_branch_id;
END;
$$;

BEGIN;
CALL training.sp_registrar_ingreso(9, 1, TIMESTAMP '2026-11-30 07:00', NULL);
CALL training.sp_registrar_ingreso(8, 3, TIMESTAMP '2026-11-30 18:00', NULL);
SELECT ci.member_id, ci.branch_id, ci.checked_in_at
FROM training.check_ins ci
WHERE ci.checked_in_at >= '2026-11-30'
ORDER BY ci.id;
ROLLBACK;

DO $$ DECLARE v_id BIGINT; BEGIN CALL training.sp_registrar_ingreso(9, 2, TIMESTAMP '2026-11-30 07:00', v_id);
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Rechazado: %', SQLERRM; END $$;   -- otra sede, plan no multisede
DO $$ DECLARE v_id BIGINT; BEGIN CALL training.sp_registrar_ingreso(6, 2, TIMESTAMP '2026-11-30 07:00', v_id);
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Rechazado: %', SQLERRM; END $$;   -- socio CONGELADO
DO $$ DECLARE v_id BIGINT; BEGIN
    CALL training.sp_registrar_ingreso(9, 1, TIMESTAMP '2026-11-30 07:00', v_id);
    CALL training.sp_registrar_ingreso(9, 1, TIMESTAMP '2026-11-30 18:00', v_id);
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Rechazado: %', SQLERRM; END $$;   -- segundo ingreso abierto el mismo dia

-- G-P2. org.sp_cerrar_orden_mantenimiento(p_order_id BIGINT, p_closed_at TIMESTAMP, p_cost NUMERIC)
-- Cierra una orden de mantenimiento y, si el equipo ya no tiene otras
-- ordenes abiertas, lo devuelve a OPERATIVO (todo o nada). Valida que la
-- orden exista, que no este cerrada, que el cierre no sea anterior a la
-- apertura y que el costo no sea negativo.
-- Resultado esperado:
--   (7, '2026-11-28 16:00', 380000) -> orden cerrada y TR-CAB-002 queda OPERATIVO
--   (1, ...) -> error: la orden 1 ya estaba cerrada
--   (8, '2026-11-01 10:00', 0) -> error: se abrio el 2026-11-25, no se puede cerrar antes
-- Escribe tu solucion aqui:
CREATE OR REPLACE PROCEDURE org.sp_cerrar_orden_mantenimiento(
    p_order_id BIGINT,
    p_closed_at TIMESTAMP,
    p_cost NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_opened_at TIMESTAMP;
    v_closed_at TIMESTAMP;
    v_equipment_id BIGINT;
    v_abiertas INT;
BEGIN
    SELECT mo.opened_at, mo.closed_at, mo.equipment_id
    INTO v_opened_at, v_closed_at, v_equipment_id
    FROM org.maintenance_orders mo
    WHERE mo.id = p_order_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La orden % no existe', p_order_id;
    END IF;
    IF v_closed_at IS NOT NULL THEN
        RAISE EXCEPTION 'La orden % ya estaba cerrada desde %', p_order_id, v_closed_at;
    END IF;
    IF p_closed_at < v_opened_at THEN
        RAISE EXCEPTION 'La orden % se abrio el %: no se puede cerrar antes', p_order_id, v_opened_at;
    END IF;
    IF p_cost < 0 THEN
        RAISE EXCEPTION 'El costo no puede ser negativo';
    END IF;

    UPDATE org.maintenance_orders
    SET closed_at = p_closed_at,
        cost = p_cost
    WHERE id = p_order_id;

    SELECT COUNT(*)
    INTO v_abiertas
    FROM org.maintenance_orders mo
    WHERE mo.equipment_id = v_equipment_id
      AND mo.closed_at IS NULL;

    IF v_abiertas = 0 THEN
        UPDATE org.equipment
        SET status = 'OPERATIVO'
        WHERE id = v_equipment_id
          AND status = 'EN_MANTENIMIENTO';
    END IF;

    RAISE NOTICE 'Orden % cerrada. Ordenes abiertas del equipo %: %', p_order_id, v_equipment_id, v_abiertas;
END;
$$;

BEGIN;
CALL org.sp_cerrar_orden_mantenimiento(7, TIMESTAMP '2026-11-28 16:00', 380000);
SELECT mo.id AS orden, mo.closed_at AS cerrada, mo.cost AS costo, eq.serial_number AS serial, eq.status AS estado_equipo
FROM org.maintenance_orders mo
JOIN org.equipment eq ON eq.id = mo.equipment_id
WHERE mo.id = 7;
ROLLBACK;

DO $$ BEGIN CALL org.sp_cerrar_orden_mantenimiento(1, TIMESTAMP '2026-11-28 16:00', 0);
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Rechazado: %', SQLERRM; END $$;   -- ya estaba cerrada
DO $$ BEGIN CALL org.sp_cerrar_orden_mantenimiento(8, TIMESTAMP '2026-11-01 10:00', 0);
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Rechazado: %', SQLERRM; END $$;   -- cierre antes de la apertura

-- =====================================================================
-- 3. TRIGGERS
-- =====================================================================

-- G-T1. trg_members_before_insert (funcion commerce.fn_normalizar_socio)
-- Antes de guardar un socio nuevo: quita espacios del documento, deja
-- nombre y apellido con mayuscula inicial y el correo en minuscula y sin
-- espacios (un correo vacio se guarda como NULL).
-- Resultado esperado (dentro de BEGIN ... ROLLBACK):
--   INSERT con '  1000999888 ', '  ana maria ', ' PEREZ  ', '  Ana.Perez@Correo.Example.COM '
--   se guarda como '1000999888', 'Ana Maria', 'Perez', 'ana.perez@correo.example.com'
-- Escribe tu solucion aqui:
CREATE OR REPLACE FUNCTION commerce.fn_normalizar_socio()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.document_number := TRIM(NEW.document_number);
    NEW.first_name := INITCAP(TRIM(NEW.first_name));
    NEW.last_name := INITCAP(TRIM(NEW.last_name));
    NEW.email := NULLIF(LOWER(TRIM(NEW.email)), '');
    RETURN NEW;   -- en un BEFORE, devolver NEW es lo que se guarda
END;
$$;

DROP TRIGGER IF EXISTS trg_members_before_insert ON commerce.members;
CREATE TRIGGER trg_members_before_insert
BEFORE INSERT ON commerce.members
FOR EACH ROW
EXECUTE FUNCTION commerce.fn_normalizar_socio();

BEGIN;
INSERT INTO commerce.members (document_number, first_name, last_name, email, birth_date, joined_on, home_branch_id)
VALUES ('  1000999888 ', '  ana maria ', ' PEREZ  ', '  Ana.Perez@Correo.Example.COM ', '1999-05-10', '2026-11-30', 1)
RETURNING document_number, first_name, last_name, email;
ROLLBACK;


-- G-T2. trg_equipment_after_update (funcion org.fn_registrar_cambio_estado_equipo)
-- Crea org.equipment_status_history (id, old_status, new_status, changed_at,
-- changed_by, equipment_id) y guarda una fila SOLO cuando un equipo cambia
-- de estado (usa la clausula WHEN del trigger).
-- Resultado esperado (dentro de BEGIN ... ROLLBACK):
--   CALL org.sp_cerrar_orden_mantenimiento(8, '2026-11-29 12:00', 210000)
--   + UPDATE del nombre del equipo 1
--   -> 1 sola fila: RK-CHA-001, de EN_MANTENIMIENTO a OPERATIVO
-- Escribe tu solucion aqui:
CREATE TABLE IF NOT EXISTS org.equipment_status_history (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    old_status org.equipment_status NOT NULL,
    new_status org.equipment_status NOT NULL,
    changed_at TIMESTAMP NOT NULL DEFAULT LOCALTIMESTAMP,
    changed_by VARCHAR(63) NOT NULL DEFAULT CURRENT_USER,
    equipment_id BIGINT NOT NULL,
    FOREIGN KEY (equipment_id) REFERENCES org.equipment(id)
);

CREATE OR REPLACE FUNCTION org.fn_registrar_cambio_estado_equipo()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO org.equipment_status_history (old_status, new_status, equipment_id)
    VALUES (OLD.status, NEW.status, NEW.id);
    RETURN NULL;   -- en un AFTER el valor de retorno se ignora
END;
$$;

DROP TRIGGER IF EXISTS trg_equipment_after_update ON org.equipment;
CREATE TRIGGER trg_equipment_after_update
AFTER UPDATE ON org.equipment
FOR EACH ROW
WHEN (OLD.status IS DISTINCT FROM NEW.status)
EXECUTE FUNCTION org.fn_registrar_cambio_estado_equipo();

BEGIN;
CALL org.sp_cerrar_orden_mantenimiento(8, TIMESTAMP '2026-11-29 12:00', 210000);
UPDATE org.equipment SET name = 'Caminadora TechRun 500 Pro' WHERE id = 1;
SELECT eq.serial_number AS serial, h.old_status AS antes, h.new_status AS despues
FROM org.equipment_status_history h
JOIN org.equipment eq ON eq.id = h.equipment_id
ORDER BY h.id;
ROLLBACK;

-- =====================================================================
-- 4. VISTAS MATERIALIZADAS ("tablas provisionales" para reportes)
--   | Objeto                    | Guarda datos | Se actualiza sola | Dura                   |
--   | VIEW                      | No           | Si (siempre)      | Hasta el DROP          |
--   | MATERIALIZED VIEW         | Si           | No (REFRESH)      | Hasta el DROP          |
--   | CREATE TEMP TABLE ... AS  | Si           | No                | Hasta cerrar la sesion |
--   | CREATE TABLE ... AS       | Si           | No                | Hasta el DROP          |
-- =====================================================================

-- G-V1. commerce.mv_resumen_socios
-- Una fila por socio: member_id, socio, sede, estado, membresias,
-- total_pagado y ultima_fecha_fin. Crea un indice UNIQUE sobre member_id
-- para poder usar REFRESH MATERIALIZED VIEW CONCURRENTLY. Demuestra que
-- la vista NO ve un pago nuevo hasta que la refrescas.
-- Resultado esperado: 80 filas. Con un pago de 50.000 a la membresia 17
-- (dentro de BEGIN ... ROLLBACK), el socio 9 pasa de 437.350,00 a 487.350,00
-- solo despues del REFRESH.
-- Escribe tu solucion aqui:
DROP MATERIALIZED VIEW IF EXISTS commerce.mv_resumen_socios;
CREATE MATERIALIZED VIEW commerce.mv_resumen_socios AS
SELECT m.id AS member_id,
       m.first_name || ' ' || m.last_name AS socio,
       b.name AS sede,
       m.status AS estado,
       COUNT(DISTINCT ms.id) AS membresias,
       COALESCE(SUM(pa.amount), 0) AS total_pagado,
       MAX(ms.end_date) AS ultima_fecha_fin
FROM commerce.members m
JOIN org.branches b ON b.id = m.home_branch_id
LEFT JOIN commerce.memberships ms ON ms.member_id = m.id
LEFT JOIN commerce.payments pa ON pa.membership_id = ms.id
GROUP BY m.id, m.first_name, m.last_name, b.name, m.status;

CREATE UNIQUE INDEX idx_mv_resumen_socios_member_id ON commerce.mv_resumen_socios (member_id);

SELECT socio, sede, membresias, total_pagado, ultima_fecha_fin
FROM commerce.mv_resumen_socios
ORDER BY total_pagado DESC, member_id
LIMIT 5;

-- La prueba con INSERT usa REFRESH normal dentro de la transaccion,
-- porque PostgreSQL no permite REFRESH CONCURRENTLY dentro de BEGIN/ROLLBACK.
BEGIN;
INSERT INTO commerce.payments (paid_at, amount, method, membership_id)
VALUES ('2026-11-30 10:00', 50000, 'EFECTIVO', 17);
SELECT total_pagado AS antes_del_refresh FROM commerce.mv_resumen_socios WHERE member_id = 9;
REFRESH MATERIALIZED VIEW commerce.mv_resumen_socios;
SELECT total_pagado AS despues_del_refresh FROM commerce.mv_resumen_socios WHERE member_id = 9;
ROLLBACK;

-- Demostracion de la modalidad CONCURRENTLY: ejecutar fuera de una transaccion.
REFRESH MATERIALIZED VIEW CONCURRENTLY commerce.mv_resumen_socios;


-- G-V2. training.mv_ocupacion_semanal
-- Por semana (lunes) y sede: sesiones, reservas no canceladas y asistencias.
-- Creala WITH NO DATA, muestra el error al consultarla antes del primer
-- REFRESH y luego llenala. Despues, crea la tabla temporal
-- tmp_ocupacion_noviembre (sede, sesiones, asistencias) con las semanas
-- de noviembre.
-- Columnas de la vista: semana, sede, sesiones, reservas, asistencias
-- Resultado esperado: antes del REFRESH -> error "no ha sido poblada";
--   semana 2026-11-23 -> 4 filas (Chapinero: 6 sesiones, 42 reservas, 32 asistencias);
--   tabla temporal -> 4 filas, Chapinero primero con 110 asistencias.
-- Escribe tu solucion aqui:
DROP MATERIALIZED VIEW IF EXISTS training.mv_ocupacion_semanal;
CREATE MATERIALIZED VIEW training.mv_ocupacion_semanal AS
SELECT DATE_TRUNC('week', cs.starts_at)::DATE AS semana,
       b.name AS sede,
       COUNT(DISTINCT cs.id) AS sesiones,
       COUNT(bk.id) FILTER (WHERE bk.status <> 'CANCELADA') AS reservas,
       COUNT(bk.id) FILTER (WHERE bk.status = 'ASISTIO') AS asistencias
FROM training.class_sessions cs
JOIN org.rooms r ON r.id = cs.room_id
JOIN org.branches b ON b.id = r.branch_id
LEFT JOIN training.bookings bk ON bk.session_id = cs.id
GROUP BY semana, b.id, b.name
WITH NO DATA;

DO $$ BEGIN PERFORM 1 FROM training.mv_ocupacion_semanal;
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Rechazado: %', SQLERRM; END $$;

REFRESH MATERIALIZED VIEW training.mv_ocupacion_semanal;

SELECT semana, sede, sesiones, reservas, asistencias
FROM training.mv_ocupacion_semanal
WHERE semana = '2026-11-23'
ORDER BY sede;

DROP TABLE IF EXISTS tmp_ocupacion_noviembre;
CREATE TEMP TABLE tmp_ocupacion_noviembre AS
SELECT sede, SUM(sesiones) AS sesiones, SUM(asistencias) AS asistencias
FROM training.mv_ocupacion_semanal
WHERE semana >= '2026-10-26' AND semana < '2026-11-30'
GROUP BY sede;

SELECT * FROM tmp_ocupacion_noviembre ORDER BY asistencias DESC, sede;


-- =====================================================================
-- 5. EVENTOS (procedimiento evt_ + programacion por fuera de la base)
-- =====================================================================

-- G-E1. training.evt_cerrar_sesiones_pasadas(p_fecha DATE DEFAULT CURRENT_DATE)
-- Pasa a REALIZADA toda sesion PROGRAMADA que empezo antes de p_fecha y
-- muestra cuantas cambio (GET DIAGNOSTICS).
-- Resultado esperado (dentro de BEGIN ... ROLLBACK): con '2026-12-01' cambian
--   4 sesiones; quedan PROGRAMADA 13, REALIZADA 69, CANCELADA 3.
-- Escribe tu solucion aqui:
CREATE OR REPLACE PROCEDURE training.evt_cerrar_sesiones_pasadas(p_fecha DATE DEFAULT CURRENT_DATE)
LANGUAGE plpgsql
AS $$
DECLARE
    v_filas INT;
BEGIN
    UPDATE training.class_sessions
    SET status = 'REALIZADA'
    WHERE status = 'PROGRAMADA'
      AND starts_at < p_fecha;

    GET DIAGNOSTICS v_filas = ROW_COUNT;
    RAISE NOTICE '%: % sesiones pasaron a REALIZADA', p_fecha, v_filas;
END;
$$;

BEGIN;
CALL training.evt_cerrar_sesiones_pasadas(DATE '2026-12-01');
SELECT status AS estado, COUNT(*) AS sesiones
FROM training.class_sessions
GROUP BY status
ORDER BY status;
ROLLBACK;

-- G-E2. commerce.evt_refrescar_reportes()
-- Refresca las dos vistas materializadas de la seccion 4 (la primera con
-- CONCURRENTLY). Despues escribe, en comentarios, como lo programarias
-- todos los dias a las 11:55 p. m. con un archivo .bat, pgpass.conf y schtasks.
-- Resultado esperado: NOTICE 'Reportes refrescados'.
-- Escribe tu solucion aqui:
CREATE OR REPLACE PROCEDURE commerce.evt_refrescar_reportes()
LANGUAGE plpgsql
AS $$
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY commerce.mv_resumen_socios;
    REFRESH MATERIALIZED VIEW training.mv_ocupacion_semanal;
    RAISE NOTICE 'Reportes refrescados';
END;
$$;

CALL commerce.evt_refrescar_reportes();

-- Programacion en Windows (por fuera de SQL):
-- 1) C:\kinetika\eventos\evt_diario.bat con estas lineas:
--      "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -h localhost -d kinetika -c "CALL training.evt_cerrar_sesiones_pasadas();"
--      "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -h localhost -d kinetika -c "CALL commerce.evt_refrescar_reportes();"
-- 2) %APPDATA%\postgresql\pgpass.conf con:
--      localhost:5432:kinetika:postgres:TU_CONTRASENA
-- 3) schtasks /Create /TN "Kinetika evento diario" /TR "C:\kinetika\eventos\evt_diario.bat" /SC DAILY /ST 23:55
--    Probarla:  schtasks /Run /TN "Kinetika evento diario"
--    Borrarla:  schtasks /Delete /TN "Kinetika evento diario" /F
-- pg_cron (Linux):
--      SELECT cron.schedule('evt_diario', '55 23 * * *', 'CALL training.evt_cerrar_sesiones_pasadas()');
-- MySQL (lo que ya conocen):
--      CREATE EVENT evt_diario ON SCHEDULE EVERY 1 DAY STARTS '2026-12-01 23:55:00'
--      DO CALL evt_cerrar_sesiones_pasadas(CURDATE());


-- #####################################################################
-- PARTE 2 - TAREA (resuelvela en casa)
-- Al lado de cada ejercicio esta lo que debe dar con la fecha de corte.
-- #####################################################################

-- =====================================================================
-- T1. FUNCIONES
-- =====================================================================

-- TF1. training.fn_asistencias_socio(p_member_id BIGINT, p_desde DATE, p_hasta DATE) RETURNS INT
-- Cuenta las reservas ASISTIO del socio en sesiones que empiezan entre
-- p_desde y p_hasta (incluido todo el dia p_hasta). Si p_hasta es anterior
-- a p_desde, lanza un error.
-- Resultado esperado:
--   fn_asistencias_socio(8, '2026-11-01', '2026-11-30') = 16
--   fn_asistencias_socio(7, '2026-11-01', '2026-11-30') = 0   (su plan Mensual Basico no incluye clases)
--   fn_asistencias_socio(8, '2026-11-30', '2026-11-01') -> error de rango
-- Escribe tu solucion aqui:


-- TF2. commerce.fn_categoria_socio(p_member_id BIGINT) RETURNS TEXT
-- Clasifica al socio segun lo que ha pagado (reutiliza fn_total_pagado_socio):
--   ORO >= 2.000.000 - PLATA >= 1.000.000 - BRONCE > 0 - SIN_PAGOS = 0
-- Resultado esperado al agrupar todos los socios por categoria:
--   BRONCE 54 - ORO 2 - PLATA 19 - SIN_PAGOS 5
-- Escribe tu solucion aqui:


-- TF3. training.fn_sesiones_entrenador(p_trainer_id BIGINT, p_desde DATE, p_hasta DATE)
--      RETURNS TABLE (inicio TIMESTAMP, clase VARCHAR, salon VARCHAR, sede VARCHAR, reservas_activas BIGINT)
-- Las sesiones que dicta el entrenador en el rango, con cuantas reservas
-- no canceladas tiene cada una, en orden cronologico. (En MySQL una funcion
-- no puede devolver una tabla: aqui si.)
-- Resultado esperado:
--   SELECT * FROM training.fn_sesiones_entrenador(1, '2026-11-01', '2026-11-30');  -> 14 filas
--   SELECT COUNT(*) FROM training.fn_sesiones_entrenador(7, '2026-11-01', '2026-11-30');  -> 0 (Kevin no dicta)
-- Escribe tu solucion aqui:


-- =====================================================================
-- T2. PROCEDIMIENTOS
-- =====================================================================

-- TP1. org.sp_abrir_orden_mantenimiento(p_equipment_id BIGINT, p_technician_id BIGINT,
--      p_description VARCHAR, p_opened_at TIMESTAMP, INOUT p_order_id BIGINT DEFAULT NULL)
-- Abre una orden y pone el equipo EN_MANTENIMIENTO. Valida que:
--   el equipo exista y no este DADO_DE_BAJA; el empleado sea TECNICO y este
--   activo; el equipo no tenga ya una orden abierta.
-- Resultado esperado:
--   (3, 15, 'Cambio de cadena', '2026-11-30 08:00') -> orden nueva y BK-CAB-001 EN_MANTENIMIENTO
--   (7, 15, ...) -> error: equipo dado de baja
--   (3, 1, ...)  -> error: el empleado 1 no es tecnico
--   (2, 15, ...) -> error: el equipo 2 ya tiene una orden abierta
-- Escribe tu solucion aqui:


-- TP2. commerce.sp_congelar_socio(p_member_id BIGINT, p_fecha DATE)
-- Congela a un socio: el socio pasa a CONGELADO y su membresia VIGENTE de
-- esa fecha pasa a CONGELADA (las dos cosas o ninguna).
-- Resultado esperado:
--   (9, '2026-11-30') -> socio CONGELADO y membresia 17 CONGELADA
--   (3, '2026-11-30') -> error: el socio 3 esta RETIRADO
--   (9, '2027-06-01') -> error: no tiene membresia vigente en esa fecha
-- Escribe tu solucion aqui:


-- TP3. training.sp_cancelar_sesion(p_session_id BIGINT, INOUT p_reservas_canceladas INT DEFAULT NULL)
-- Cancela una sesion PROGRAMADA y pasa a CANCELADA todas sus reservas
-- RESERVADA. Devuelve cuantas reservas cancelo (usa GET DIAGNOSTICS).
-- Resultado esperado:
--   (74) -> p_reservas_canceladas = 8
--   (1)  -> error: la sesion 1 no esta PROGRAMADA
-- Escribe tu solucion aqui:


-- =====================================================================
-- T3. TRIGGERS
-- =====================================================================

-- TT1. trg_check_ins_before_insert (funcion training.fn_validar_sede_activa)
-- Rechaza cualquier ingreso a una sede que no este ACTIVA.
-- Resultado esperado:
--   CALL training.sp_registrar_ingreso(8, 5, '2026-11-30 07:00', NULL) -> error: la sede 5 no esta activa
--   CALL training.sp_registrar_ingreso(8, 3, '2026-11-30 07:00', NULL) -> pasa
-- Escribe tu solucion aqui:


-- TT2. trg_plans_after_update (funcion commerce.fn_registrar_cambio_precio)
-- Crea commerce.plan_price_history (id, old_price, new_price, changed_at,
-- changed_by, plan_id) y guarda una fila SOLO cuando cambia el precio.
-- Resultado esperado (dentro de BEGIN ... ROLLBACK):
--   UPDATE commerce.plans SET price = 159900 WHERE id = 2;      -> 1 fila en el historial
--   UPDATE commerce.plans SET includes_classes = TRUE WHERE id = 1; -> no agrega filas
-- Escribe tu solucion aqui:


-- TT3. trg_employees_before_update (funcion org.fn_validar_salario)
-- No permite bajarle el salario a un empleado.
-- Resultado esperado:
--   UPDATE org.employees SET monthly_salary = 2500000 WHERE id = 1; -> error
--   UPDATE org.employees SET monthly_salary = 2950000 WHERE id = 1; -> pasa
-- Escribe tu solucion aqui:


-- =====================================================================
-- T4. VISTAS MATERIALIZADAS
-- =====================================================================

-- TV1. org.mv_costos_mantenimiento
-- Por sede y categoria de equipo: equipos, ordenes y costo total de
-- mantenimiento (incluye equipos sin ordenes).
-- Columnas: sede, categoria, equipos, ordenes, costo_total
-- Resultado esperado: 10 filas.
-- Escribe tu solucion aqui:


-- TV2. commerce.mv_ventas_vendedor_mes
-- Por mes de inicio de la membresia y vendedor: sede, membresias y total
-- vendido. Crea el indice UNIQUE necesario y demuestra un
-- REFRESH MATERIALIZED VIEW CONCURRENTLY.
-- Columnas: mes, vendedor_id, vendedor, sede, membresias, total_vendido
-- Resultado esperado: 60 filas en total y 6 vendedores en noviembre de 2026.
-- Escribe tu solucion aqui:


-- TV3. training.mv_ranking_entrenadores
-- Por entrenador, con sus sesiones REALIZADAS: sesiones, asistencias,
-- promedio de asistentes por sesion y su puesto (RANK por asistencias).
-- Columnas: puesto, trainer_id, entrenador, sesiones_realizadas, asistencias, promedio_asistentes
-- Resultado esperado: 6 filas; puesto 1: Diego Barrera, 58 asistencias en 12 sesiones (4.83 por sesion).
-- Escribe tu solucion aqui:


-- =====================================================================
-- T5. EVENTOS (procedimiento evt_ + programacion)
-- Para cada uno, escribe tambien (en comentarios) el comando schtasks
-- con el que lo programarias.
-- =====================================================================

-- TE1. org.evt_alertar_ordenes_abiertas(p_fecha DATE DEFAULT CURRENT_DATE, p_dias INT DEFAULT 3)
-- Crea org.maintenance_alerts (id, created_on, days_open, order_id,
-- UNIQUE (order_id, created_on)) y guarda una alerta por cada orden abierta
-- hace mas de p_dias dias. Si se ejecuta dos veces el mismo dia, no duplica
-- (pista: ON CONFLICT). Programalo cada dia a las 7:00 a. m.
-- Resultado esperado: CALL con ('2026-11-30', 3) dos veces -> 2 alertas (ordenes 7 y 8) y 0 nuevas en la segunda ejecucion.
-- Escribe tu solucion aqui:


-- TE2. training.evt_cerrar_ingresos_olvidados(p_fecha DATE DEFAULT CURRENT_DATE)
-- A los ingresos sin salida anteriores a p_fecha les pone como salida la
-- hora de entrada + 90 minutos. Programalo cada noche a las 11:30 p. m.
-- Resultado esperado: CALL con ('2026-11-30') -> 15 ingresos cerrados y 0 sin salida.
-- Escribe tu solucion aqui:


-- TE3. commerce.evt_retirar_socios_sin_membresia(p_fecha DATE DEFAULT CURRENT_DATE, p_dias INT DEFAULT 60)
-- Pasa a RETIRADO a los socios ACTIVOS que ingresaron hace mas de p_dias
-- dias y no tienen ninguna membresia que haya terminado en los ultimos
-- p_dias dias (o mas adelante). Programalo el primer dia de cada mes.
-- Resultado esperado: CALL con ('2026-11-30', 60) -> 6 socios retirados (quedan 64 ACTIVOS, 6 CONGELADOS, 10 RETIRADOS).
-- Escribe tu solucion aqui:



-- =====================================================================
-- SOLUCIONES PROPUESTAS - PARTE 2 (TF1 a TE3)
-- Se agregan al final para conservar intactos los enunciados y soluciones
-- de clase. Revisadas contra las columnas y tipos del DDL incluido.
-- NOTA: las pruebas con datos requieren que el hito 3 esté cargado.
-- =====================================================================

-- T1. FUNCIONES
-- TF1
CREATE OR REPLACE FUNCTION training.fn_asistencias_socio(
    p_member_id BIGINT, p_desde DATE, p_hasta DATE
) RETURNS INT
LANGUAGE plpgsql STABLE AS $$
DECLARE v_total INT;
BEGIN
    IF p_hasta < p_desde THEN
        RAISE EXCEPTION 'Rango invalido: la fecha final % es anterior a la inicial %', p_hasta, p_desde;
    END IF;
    SELECT COUNT(*)::INT INTO v_total
    FROM training.bookings bk
    JOIN training.class_sessions cs ON cs.id = bk.session_id
    WHERE bk.member_id = p_member_id
      AND bk.status = 'ASISTIO'
      AND cs.starts_at >= p_desde
      AND cs.starts_at < p_hasta + INTERVAL '1 day';
    RETURN COALESCE(v_total, 0);
END;
$$;

SELECT training.fn_asistencias_socio(8, DATE '2026-11-01', DATE '2026-11-30') AS asistencias_socio_8;
SELECT training.fn_asistencias_socio(7, DATE '2026-11-01', DATE '2026-11-30') AS asistencias_socio_7;
DO $$ BEGIN
    PERFORM training.fn_asistencias_socio(8, DATE '2026-11-30', DATE '2026-11-01');
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Rechazado: %', SQLERRM; END $$;

-- TF2
CREATE OR REPLACE FUNCTION commerce.fn_categoria_socio(p_member_id BIGINT)
RETURNS TEXT
LANGUAGE plpgsql STABLE AS $$
DECLARE v_total NUMERIC;
BEGIN
    v_total := commerce.fn_total_pagado_socio(p_member_id);
    RETURN CASE
        WHEN v_total >= 2000000 THEN 'ORO'
        WHEN v_total >= 1000000 THEN 'PLATA'
        WHEN v_total > 0 THEN 'BRONCE'
        ELSE 'SIN_PAGOS'
    END;
END;
$$;

SELECT commerce.fn_categoria_socio(m.id) AS categoria, COUNT(*) AS socios
FROM commerce.members m
GROUP BY commerce.fn_categoria_socio(m.id)
ORDER BY categoria;

-- TF3
CREATE OR REPLACE FUNCTION training.fn_sesiones_entrenador(
    p_trainer_id BIGINT, p_desde DATE, p_hasta DATE
)
RETURNS TABLE (
    inicio TIMESTAMP, clase VARCHAR, salon VARCHAR, sede VARCHAR,
    reservas_activas BIGINT
)
LANGUAGE plpgsql STABLE AS $$
BEGIN
    IF p_hasta < p_desde THEN
        RAISE EXCEPTION 'Rango invalido: la fecha final es anterior a la inicial';
    END IF;
    RETURN QUERY
    SELECT cs.starts_at,
           ct.name::VARCHAR,
           r.name::VARCHAR,
           b.name::VARCHAR,
           COUNT(bk.id) FILTER (WHERE bk.status <> 'CANCELADA')::BIGINT
    FROM training.class_sessions cs
    JOIN training.class_types ct ON ct.id = cs.class_type_id
    JOIN org.rooms r ON r.id = cs.room_id
    JOIN org.branches b ON b.id = r.branch_id
    LEFT JOIN training.bookings bk ON bk.session_id = cs.id
    WHERE cs.trainer_id = p_trainer_id
      AND cs.starts_at >= p_desde
      AND cs.starts_at < p_hasta + INTERVAL '1 day'
    GROUP BY cs.id, cs.starts_at, ct.name, r.name, b.name
    ORDER BY cs.starts_at;
END;
$$;

SELECT * FROM training.fn_sesiones_entrenador(1, DATE '2026-11-01', DATE '2026-11-30');
SELECT COUNT(*) FROM training.fn_sesiones_entrenador(7, DATE '2026-11-01', DATE '2026-11-30');

-- T2. PROCEDIMIENTOS
-- TP1
CREATE OR REPLACE PROCEDURE org.sp_abrir_orden_mantenimiento(
    p_equipment_id BIGINT, p_technician_id BIGINT, p_description VARCHAR,
    p_opened_at TIMESTAMP, INOUT p_order_id BIGINT DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
    v_status org.equipment_status;
    v_role org.employee_role;
    v_active BOOLEAN;
BEGIN
    SELECT status INTO v_status
    FROM org.equipment WHERE id = p_equipment_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'El equipo % no existe', p_equipment_id; END IF;
    IF v_status = 'DADO_DE_BAJA' THEN
        RAISE EXCEPTION 'El equipo % esta dado de baja', p_equipment_id;
    END IF;

    SELECT role, is_active INTO v_role, v_active
    FROM org.employees WHERE id = p_technician_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'El empleado % no existe', p_technician_id; END IF;
    IF v_role <> 'TECNICO' THEN
        RAISE EXCEPTION 'El empleado % no es tecnico', p_technician_id;
    END IF;
    IF NOT v_active THEN RAISE EXCEPTION 'El tecnico % no esta activo', p_technician_id; END IF;

    IF EXISTS (SELECT 1 FROM org.maintenance_orders
               WHERE equipment_id = p_equipment_id AND closed_at IS NULL) THEN
        RAISE EXCEPTION 'El equipo % ya tiene una orden abierta', p_equipment_id;
    END IF;

    INSERT INTO org.maintenance_orders(description, opened_at, equipment_id, technician_id)
    VALUES (p_description, p_opened_at, p_equipment_id, p_technician_id)
    RETURNING id INTO p_order_id;

    UPDATE org.equipment SET status = 'EN_MANTENIMIENTO' WHERE id = p_equipment_id;
END;
$$;

BEGIN;
CALL org.sp_abrir_orden_mantenimiento(3, 15, 'Cambio de cadena', TIMESTAMP '2026-11-30 08:00', NULL);
SELECT id, serial_number, status FROM org.equipment WHERE id = 3;
ROLLBACK;
DO $$ DECLARE v_id BIGINT; BEGIN
    CALL org.sp_abrir_orden_mantenimiento(7, 15, 'Prueba', TIMESTAMP '2026-11-30 08:00', v_id);
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Rechazado: %', SQLERRM; END $$;
DO $$ DECLARE v_id BIGINT; BEGIN
    CALL org.sp_abrir_orden_mantenimiento(3, 1, 'Prueba', TIMESTAMP '2026-11-30 08:00', v_id);
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Rechazado: %', SQLERRM; END $$;
DO $$ DECLARE v_id BIGINT; BEGIN
    CALL org.sp_abrir_orden_mantenimiento(2, 15, 'Prueba', TIMESTAMP '2026-11-30 08:00', v_id);
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Rechazado: %', SQLERRM; END $$;

-- TP2
CREATE OR REPLACE PROCEDURE commerce.sp_congelar_socio(
    p_member_id BIGINT, p_fecha DATE
)
LANGUAGE plpgsql AS $$
DECLARE v_status commerce.member_status; v_membership_id BIGINT;
BEGIN
    SELECT status INTO v_status
    FROM commerce.members WHERE id = p_member_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'El socio % no existe', p_member_id; END IF;
    IF v_status <> 'ACTIVO' THEN
        RAISE EXCEPTION 'El socio % esta %', p_member_id, v_status;
    END IF;

    SELECT id INTO v_membership_id
    FROM commerce.memberships
    WHERE member_id = p_member_id
      AND status = 'VIGENTE'
      AND p_fecha BETWEEN start_date AND end_date
    ORDER BY end_date DESC
    LIMIT 1 FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El socio % no tiene membresia vigente en %', p_member_id, p_fecha;
    END IF;

    UPDATE commerce.memberships SET status = 'CONGELADA' WHERE id = v_membership_id;
    UPDATE commerce.members SET status = 'CONGELADO' WHERE id = p_member_id;
END;
$$;

BEGIN;
CALL commerce.sp_congelar_socio(9, DATE '2026-11-30');
SELECT m.id, m.status AS estado_socio, ms.id AS membresia, ms.status AS estado_membresia
FROM commerce.members m JOIN commerce.memberships ms ON ms.member_id = m.id
WHERE m.id = 9 AND ms.id = 17;
ROLLBACK;
DO $$ BEGIN CALL commerce.sp_congelar_socio(3, DATE '2026-11-30');
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Rechazado: %', SQLERRM; END $$;
DO $$ BEGIN CALL commerce.sp_congelar_socio(9, DATE '2027-06-01');
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Rechazado: %', SQLERRM; END $$;

-- TP3
CREATE OR REPLACE PROCEDURE training.sp_cancelar_sesion(
    p_session_id BIGINT, INOUT p_reservas_canceladas INT DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE v_status training.session_status;
BEGIN
    SELECT status INTO v_status
    FROM training.class_sessions WHERE id = p_session_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'La sesion % no existe', p_session_id; END IF;
    IF v_status <> 'PROGRAMADA' THEN
        RAISE EXCEPTION 'La sesion % no esta PROGRAMADA', p_session_id;
    END IF;

    UPDATE training.bookings
    SET status = 'CANCELADA'
    WHERE session_id = p_session_id AND status = 'RESERVADA';
    GET DIAGNOSTICS p_reservas_canceladas = ROW_COUNT;

    UPDATE training.class_sessions SET status = 'CANCELADA' WHERE id = p_session_id;
END;
$$;

BEGIN;
CALL training.sp_cancelar_sesion(74, NULL);
ROLLBACK;
DO $$ DECLARE v_total INT; BEGIN
    CALL training.sp_cancelar_sesion(1, v_total);
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Rechazado: %', SQLERRM; END $$;

-- T3. TRIGGERS
-- TT1
CREATE OR REPLACE FUNCTION training.fn_validar_sede_activa()
RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_estado org.branch_status;
BEGIN
    SELECT status INTO v_estado FROM org.branches WHERE id = NEW.branch_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'La sede % no existe', NEW.branch_id; END IF;
    IF v_estado <> 'ACTIVA' THEN
        RAISE EXCEPTION 'La sede % no esta activa', NEW.branch_id;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_check_ins_before_insert ON training.check_ins;
CREATE TRIGGER trg_check_ins_before_insert
BEFORE INSERT ON training.check_ins
FOR EACH ROW EXECUTE FUNCTION training.fn_validar_sede_activa();

-- TT2
CREATE TABLE IF NOT EXISTS commerce.plan_price_history (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    old_price NUMERIC(12,2) NOT NULL,
    new_price NUMERIC(12,2) NOT NULL,
    changed_at TIMESTAMP NOT NULL DEFAULT LOCALTIMESTAMP,
    changed_by VARCHAR(63) NOT NULL DEFAULT CURRENT_USER,
    plan_id BIGINT NOT NULL REFERENCES commerce.plans(id)
);

CREATE OR REPLACE FUNCTION commerce.fn_registrar_cambio_precio()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO commerce.plan_price_history(old_price, new_price, plan_id)
    VALUES (OLD.price, NEW.price, NEW.id);
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_plans_after_update ON commerce.plans;
CREATE TRIGGER trg_plans_after_update
AFTER UPDATE ON commerce.plans
FOR EACH ROW WHEN (OLD.price IS DISTINCT FROM NEW.price)
EXECUTE FUNCTION commerce.fn_registrar_cambio_precio();

BEGIN;
UPDATE commerce.plans SET price = 159900 WHERE id = 2;
UPDATE commerce.plans SET includes_classes = TRUE WHERE id = 1;
SELECT * FROM commerce.plan_price_history ORDER BY id DESC;
ROLLBACK;

-- TT3
CREATE OR REPLACE FUNCTION org.fn_validar_salario()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.monthly_salary < OLD.monthly_salary THEN
        RAISE EXCEPTION 'No se permite reducir el salario del empleado %', OLD.id;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_employees_before_update ON org.employees;
CREATE TRIGGER trg_employees_before_update
BEFORE UPDATE OF monthly_salary ON org.employees
FOR EACH ROW EXECUTE FUNCTION org.fn_validar_salario();

DO $$ BEGIN
    UPDATE org.employees SET monthly_salary = 2500000 WHERE id = 1;
EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'Rechazado: %', SQLERRM; END $$;
BEGIN;
UPDATE org.employees SET monthly_salary = 2950000 WHERE id = 1;
ROLLBACK;

-- T4. VISTAS MATERIALIZADAS
-- TV1
DROP MATERIALIZED VIEW IF EXISTS org.mv_costos_mantenimiento;
CREATE MATERIALIZED VIEW org.mv_costos_mantenimiento AS
SELECT b.name AS sede,
       e.category AS categoria,
       COUNT(DISTINCT e.id) AS equipos,
       COUNT(mo.id) AS ordenes,
       COALESCE(SUM(mo.cost), 0)::NUMERIC(14,2) AS costo_total
FROM org.equipment e
JOIN org.branches b ON b.id = e.branch_id
LEFT JOIN org.maintenance_orders mo ON mo.equipment_id = e.id
GROUP BY b.id, b.name, e.category;

SELECT * FROM org.mv_costos_mantenimiento ORDER BY sede, categoria;

-- TV2
DROP MATERIALIZED VIEW IF EXISTS commerce.mv_ventas_vendedor_mes;
CREATE MATERIALIZED VIEW commerce.mv_ventas_vendedor_mes AS
SELECT
    e.id AS vendedor_id,
    e.full_name AS vendedor,
    DATE_TRUNC('month', p.paid_at)::DATE AS mes,
    COUNT(p.id) AS cantidad_pagos,
    COALESCE(SUM(p.amount), 0)::NUMERIC(14,2) AS ventas_totales
FROM commerce.payments p
JOIN commerce.memberships ms
    ON ms.id = p.membership_id
JOIN org.employees e
    ON e.id = ms.sold_by_id
GROUP BY
    e.id,
    e.full_name,
    DATE_TRUNC('month', p.paid_at);

CREATE UNIQUE INDEX ux_mv_ventas_vendedor_mes
ON commerce.mv_ventas_vendedor_mes (vendedor_id, mes);

SELECT *
FROM commerce.mv_ventas_vendedor_mes
ORDER BY mes, vendedor;

-- TV3
DROP MATERIALIZED VIEW IF EXISTS training.mv_ranking_entrenadores;
CREATE MATERIALIZED VIEW training.mv_ranking_entrenadores AS
SELECT
    e.id AS entrenador_id,
    e.full_name AS entrenador,
    COUNT(cs.id) AS sesiones_realizadas,
    COUNT(DISTINCT r.branch_id) AS sedes_atendidas
FROM org.employees e
JOIN training.class_sessions cs
    ON cs.trainer_id = e.id
JOIN org.rooms r
    ON r.id = cs.room_id
GROUP BY
    e.id,
    e.full_name;

SELECT *
FROM training.mv_ranking_entrenadores
ORDER BY sesiones_realizadas DESC, entrenador;

-- T5. EVENTOS
-- TE1
CREATE TABLE IF NOT EXISTS org.maintenance_alerts (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    created_on DATE NOT NULL,
    days_open INT NOT NULL,
    order_id BIGINT NOT NULL REFERENCES org.maintenance_orders(id),
    CONSTRAINT uq_maintenance_alert_order_day UNIQUE(order_id, created_on)
);

CREATE OR REPLACE PROCEDURE org.evt_alertar_ordenes_abiertas(
    p_fecha DATE DEFAULT CURRENT_DATE, p_dias INT DEFAULT 3
)
LANGUAGE plpgsql AS $$
DECLARE v_insertadas INT;
BEGIN
    IF p_dias < 0 THEN RAISE EXCEPTION 'p_dias no puede ser negativo'; END IF;
    INSERT INTO org.maintenance_alerts(created_on, days_open, order_id)
    SELECT p_fecha, (p_fecha - mo.opened_at::DATE)::INT, mo.id
    FROM org.maintenance_orders mo
    WHERE mo.closed_at IS NULL
      AND mo.opened_at::DATE < p_fecha - p_dias
    ON CONFLICT (order_id, created_on) DO NOTHING;
    GET DIAGNOSTICS v_insertadas = ROW_COUNT;
    RAISE NOTICE 'Alertas nuevas: %', v_insertadas;
END;
$$;

BEGIN;
CALL org.evt_alertar_ordenes_abiertas(DATE '2026-11-30', 3);
CALL org.evt_alertar_ordenes_abiertas(DATE '2026-11-30', 3);
SELECT * FROM org.maintenance_alerts WHERE created_on = DATE '2026-11-30' ORDER BY order_id;
ROLLBACK;

-- Programacion diaria 07:00 (Windows Task Scheduler):
-- schtasks /Create /TN "Kinetika alertas mantenimiento" /TR "C:\kinetika\eventos\alertas.bat" /SC DAILY /ST 07:00

-- TE2
CREATE OR REPLACE PROCEDURE training.evt_cerrar_ingresos_olvidados(
    p_fecha DATE DEFAULT CURRENT_DATE
)
LANGUAGE plpgsql AS $$
DECLARE v_cerrados INT;
BEGIN
    UPDATE training.check_ins
    SET checked_out_at = checked_in_at + INTERVAL '90 minutes'
    WHERE checked_out_at IS NULL
      AND checked_in_at < p_fecha::TIMESTAMP;
    GET DIAGNOSTICS v_cerrados = ROW_COUNT;
    RAISE NOTICE 'Ingresos cerrados: %', v_cerrados;
END;
$$;

BEGIN;
CALL training.evt_cerrar_ingresos_olvidados(DATE '2026-11-30');
SELECT COUNT(*) AS ingresos_sin_salida
FROM training.check_ins WHERE checked_out_at IS NULL;
ROLLBACK;

-- Programacion diaria 23:30:
-- schtasks /Create /TN "Kinetika cerrar ingresos" /TR "C:\kinetika\eventos\cerrar_ingresos.bat" /SC DAILY /ST 23:30

-- TE3
CREATE OR REPLACE PROCEDURE commerce.evt_retirar_socios_sin_membresia(
    p_fecha DATE DEFAULT CURRENT_DATE, p_dias INT DEFAULT 60
)
LANGUAGE plpgsql AS $$
DECLARE v_retirados INT;
BEGIN
    IF p_dias < 0 THEN RAISE EXCEPTION 'p_dias no puede ser negativo'; END IF;
    UPDATE commerce.members m
    SET status = 'RETIRADO'
    WHERE m.status = 'ACTIVO'
      AND m.joined_on < p_fecha - p_dias
      AND NOT EXISTS (
          SELECT 1
          FROM commerce.memberships ms
          WHERE ms.member_id = m.id
            AND ms.end_date >= p_fecha - p_dias
      );
    GET DIAGNOSTICS v_retirados = ROW_COUNT;
    RAISE NOTICE 'Socios retirados: %', v_retirados;
END;
$$;

BEGIN;
CALL commerce.evt_retirar_socios_sin_membresia(DATE '2026-11-30', 60);
SELECT status, COUNT(*) AS socios
FROM commerce.members GROUP BY status ORDER BY status;
ROLLBACK;

-- Programacion mensual, primer dia del mes (Windows Task Scheduler):
-- schtasks /Create /TN "Kinetika retirar socios" /TR "C:\kinetika\eventos\retirar_socios.bat" /SC MONTHLY /D 1 /ST 00:05

-- FIN DE SOLUCIONES TF1-TE3
