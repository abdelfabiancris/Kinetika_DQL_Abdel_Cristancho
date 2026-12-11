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

BEGIN;
INSERT INTO commerce.payments (paid_at, amount, method, membership_id)
VALUES ('2026-11-30 10:00', 50000, 'EFECTIVO', 17);
SELECT total_pagado AS antes_del_refresh FROM commerce.mv_resumen_socios WHERE member_id = 9;
REFRESH MATERIALIZED VIEW CONCURRENTLY commerce.mv_resumen_socios;
SELECT total_pagado AS despues_del_refresh FROM commerce.mv_resumen_socios WHERE member_id = 9;
ROLLBACK;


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