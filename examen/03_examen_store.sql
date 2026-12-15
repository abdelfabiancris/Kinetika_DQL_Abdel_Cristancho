-- KINETIKA STORE - EXAMEN #1
-- Partes 2, 3 y 4. Ejecutar después de 01_ddl_store.sql y 02_dml_examen.sql.

-- =====================================================================
-- 1. DML: CAMBIOS DEL 30 DE NOVIEMBRE
-- =====================================================================

-- Reabastecimiento: estado anterior.
SELECT b.name AS sede, p.sku, bs.quantity AS stock_antes
FROM store.branch_stock bs
JOIN org.branches b ON b.id = bs.branch_id
JOIN store.products p ON p.id = bs.product_id
WHERE (b.name, p.sku) IN (
    ('Kinetika Cabecera','SUP-WHEY-1K'),
    ('Kinetika El Poblado','BEB-PROT-330'),
    ('Kinetika El Poblado','ROP-CAMI-DRY'),
    ('Kinetika Cañaveral','SUP-PRE-300')
)
ORDER BY b.name, p.sku;

-- Reabastecer: crear o sumar inventario en una sola operación.
INSERT INTO store.branch_stock (quantity, branch_id, product_id)
SELECT v.quantity, b.id, p.id
FROM (VALUES
    ('Kinetika Cabecera','SUP-WHEY-1K',10),
    ('Kinetika El Poblado','BEB-PROT-330',12),
    ('Kinetika El Poblado','ROP-CAMI-DRY',6),
    ('Kinetika Cañaveral','SUP-PRE-300',4)
) AS v(branch, sku, quantity)
JOIN org.branches b ON b.name = v.branch
JOIN store.products p ON p.sku = v.sku
ON CONFLICT (branch_id, product_id)
DO UPDATE SET quantity = store.branch_stock.quantity + EXCLUDED.quantity;

-- Registrar exactamente las cuatro entradas del proveedor.
INSERT INTO store.stock_movements
    (moved_at, movement_type, quantity, reason, branch_stock_id)
SELECT TIMESTAMP '2026-11-30 07:00',
       'REABASTECIMIENTO',
       v.quantity,
       'Reabastecimiento proveedor 30-11-2026',
       bs.id
FROM (VALUES
    ('Kinetika Cabecera','SUP-WHEY-1K',10),
    ('Kinetika El Poblado','BEB-PROT-330',12),
    ('Kinetika El Poblado','ROP-CAMI-DRY',6),
    ('Kinetika Cañaveral','SUP-PRE-300',4)
) AS v(branch, sku, quantity)
JOIN org.branches b ON b.name = v.branch
JOIN store.products p ON p.sku = v.sku
JOIN store.branch_stock bs
  ON bs.branch_id = b.id AND bs.product_id = p.id
WHERE NOT EXISTS (
    SELECT 1 FROM store.stock_movements sm
    WHERE sm.branch_stock_id = bs.id
      AND sm.movement_type = 'REABASTECIMIENTO'
      AND sm.moved_at = TIMESTAMP '2026-11-30 07:00'
);

SELECT b.name AS sede, p.sku, bs.quantity AS stock_despues
FROM store.branch_stock bs
JOIN org.branches b ON b.id = bs.branch_id
JOIN store.products p ON p.id = bs.product_id
WHERE (b.name, p.sku) IN (
    ('Kinetika Cabecera','SUP-WHEY-1K'),
    ('Kinetika El Poblado','BEB-PROT-330'),
    ('Kinetika El Poblado','ROP-CAMI-DRY'),
    ('Kinetika Cañaveral','SUP-PRE-300')
)
ORDER BY b.name, p.sku;

-- Cancelación solicitada para KS-1058.
SELECT order_number, status FROM store.orders WHERE order_number = 'KS-1058';
UPDATE store.orders
SET status = 'CANCELADO', delivered_at = NULL
WHERE order_number = 'KS-1058' AND status = 'PENDIENTE';
SELECT order_number, status FROM store.orders WHERE order_number = 'KS-1058';

-- Casos de error exigidos por el enunciado (comentados).
-- CHECK "si y solo si":
-- INSERT INTO store.orders(order_number, ordered_at, status, delivered_at,
-- payment_method, payment_reference, member_id, branch_id)
-- VALUES ('ERROR-CHECK', TIMESTAMP '2026-11-30 08:00', 'PENDIENTE',
-- TIMESTAMP '2026-11-30 09:00', 'EFECTIVO', NULL, 1, 1);
-- Mensaje real: ejecutar una vez en pgAdmin y pegar aquí el mensaje exacto.

-- UNIQUE:
-- INSERT INTO store.products(sku,name,category,price)
-- VALUES ('SUP-WHEY-1K','Duplicado','SUPLEMENTO',1000);
-- Mensaje real: ejecutar una vez en pgAdmin y pegar aquí el mensaje exacto.

-- Conteo final por tabla.
SELECT 'store.products' AS tabla, COUNT(*) AS filas FROM store.products
UNION ALL SELECT 'store.branch_stock', COUNT(*) FROM store.branch_stock
UNION ALL SELECT 'store.orders', COUNT(*) FROM store.orders
UNION ALL SELECT 'store.order_items', COUNT(*) FROM store.order_items
UNION ALL SELECT 'store.stock_movements', COUNT(*) FROM store.stock_movements;

-- =====================================================================
-- 2. DQL: CINCO CONSULTAS OBLIGATORIAS Y BONIFICACIÓN
-- =====================================================================

-- 1. Ventas por sede en noviembre. Técnica: LEFT JOIN y agregación.
SELECT
    b.name AS sede,
    COUNT(DISTINCT o.id) FILTER (WHERE o.status = 'ENTREGADO') AS pedidos_entregados,
    COALESCE(SUM(oi.quantity) FILTER (WHERE o.status = 'ENTREGADO'),0) AS unidades_vendidas,
    ROUND(COALESCE(SUM(oi.quantity * oi.unit_price)
        FILTER (WHERE o.status = 'ENTREGADO'),0),2) AS total_vendido
FROM org.branches b
LEFT JOIN store.orders o
  ON o.branch_id = b.id
 AND o.status = 'ENTREGADO'
 AND o.delivered_at >= TIMESTAMP '2026-11-01'
 AND o.delivered_at <  TIMESTAMP '2026-12-01'
LEFT JOIN store.order_items oi ON oi.order_id = o.id
GROUP BY b.id, b.name
ORDER BY total_vendido DESC, sede;

-- 2. Líderes por categoría. Técnica: CTE + DENSE_RANK + función ventana.
WITH ventas_producto AS (
    SELECT p.id, p.category, p.sku, p.name,
           SUM(oi.quantity) AS unidades,
           SUM(oi.quantity * oi.unit_price) AS total_vendido
    FROM store.products p
    JOIN store.order_items oi ON oi.product_id = p.id
    JOIN store.orders o ON o.id = oi.order_id
    WHERE o.status = 'ENTREGADO'
      AND o.delivered_at >= TIMESTAMP '2026-11-01'
      AND o.delivered_at <  TIMESTAMP '2026-12-01'
    GROUP BY p.id, p.category, p.sku, p.name
),
ranking AS (
    SELECT vp.*,
           DENSE_RANK() OVER (
             PARTITION BY category ORDER BY unidades DESC
           ) AS puesto,
           SUM(total_vendido) OVER (PARTITION BY category) AS total_categoria
    FROM ventas_producto vp
)
SELECT category AS categoria, puesto, sku, name AS producto, unidades,
       ROUND(total_vendido,2) AS total_vendido,
       ROUND(100.0 * total_vendido / NULLIF(total_categoria,0),2) AS participacion_pct
FROM ranking
ORDER BY
    CASE ranking.category
      WHEN 'SUPLEMENTO' THEN 1 WHEN 'BEBIDA' THEN 2
      WHEN 'ACCESORIO' THEN 3 WHEN 'ROPA' THEN 4 END,
    puesto, sku;

-- 3. Productos próximos a agotarse. Técnica: subconsulta correlacionada.
SELECT b.name AS sede, p.sku, p.name AS producto,
       bs.quantity AS stock_actual,
       COALESCE((
           SELECT SUM(oi.quantity)
           FROM store.order_items oi
           JOIN store.orders o ON o.id = oi.order_id
           WHERE oi.product_id = p.id
             AND o.branch_id = b.id
             AND o.status = 'PENDIENTE'
       ),0) AS comprometido,
       bs.quantity - COALESCE((
           SELECT SUM(oi.quantity)
           FROM store.order_items oi
           JOIN store.orders o ON o.id = oi.order_id
           WHERE oi.product_id = p.id
             AND o.branch_id = b.id
             AND o.status = 'PENDIENTE'
       ),0) AS disponible
FROM store.branch_stock bs
JOIN org.branches b ON b.id = bs.branch_id
JOIN store.products p ON p.id = bs.product_id
WHERE p.is_active
  AND bs.quantity - COALESCE((
      SELECT SUM(oi.quantity)
      FROM store.order_items oi
      JOIN store.orders o ON o.id = oi.order_id
      WHERE oi.product_id = p.id
        AND o.branch_id = b.id
        AND o.status = 'PENDIENTE'
  ),0) < 3
ORDER BY disponible, sede, sku;

-- 4. Compras por sistema y versión.
SELECT
    COALESCE(o.app_os, 'MOSTRADOR') AS sistema,
    COALESCE(o.app_version, '') AS version_app,
    COUNT(DISTINCT o.id) AS pedidos,
    COUNT(DISTINCT o.id) FILTER (
        WHERE o.coupon_code IS NOT NULL
    ) AS con_cupon,
    ROUND(COALESCE(SUM(oi.quantity * oi.unit_price),0),2) AS valor_pedidos
FROM store.orders o
LEFT JOIN store.order_items oi ON oi.order_id = o.id
WHERE o.ordered_at >= TIMESTAMP '2026-11-01'
  AND o.ordered_at <  TIMESTAMP '2026-12-01'
  AND o.status <> 'CANCELADO'
GROUP BY o.app_os, o.app_version
ORDER BY sistema, version_app;

-- 5. Productos activos que nadie pidió en noviembre.
-- Técnica: NOT EXISTS.
SELECT p.sku, p.name AS producto, p.category AS categoria,
       COALESCE(SUM(bs.quantity),0) AS unidades_inventario
FROM store.products p
LEFT JOIN store.branch_stock bs ON bs.product_id = p.id
WHERE p.is_active
  AND NOT EXISTS (
      SELECT 1
      FROM store.order_items oi
      JOIN store.orders o ON o.id = oi.order_id
      WHERE oi.product_id = p.id
        AND o.ordered_at >= TIMESTAMP '2026-11-01'
        AND o.ordered_at <  TIMESTAMP '2026-12-01'
        AND o.status <> 'CANCELADO'
  )
GROUP BY p.id, p.sku, p.name, p.category
ORDER BY p.sku;

-- 6. BONIFICACIÓN: socios con rutina y compras de suplementos entregadas.
WITH rutina_reciente AS (
    SELECT DISTINCT ON (r.member_id)
           r.member_id, r.goal
    FROM training.routines r
    ORDER BY r.member_id, r.assigned_on DESC, r.id DESC
),
suplementos AS (
    SELECT o.member_id, p.name AS suplemento, p.sku,
           o.delivered_at, oi.quantity * oi.unit_price AS valor_renglon,
           ROW_NUMBER() OVER (
             PARTITION BY o.member_id
             ORDER BY o.delivered_at DESC,
                      oi.quantity * oi.unit_price DESC,
                      p.sku ASC
           ) AS rn,
           SUM(oi.quantity * oi.unit_price) OVER (
             PARTITION BY o.member_id
           ) AS total_suplementos
    FROM store.orders o
    JOIN store.order_items oi ON oi.order_id = o.id
    JOIN store.products p ON p.id = oi.product_id
    WHERE o.status = 'ENTREGADO'
      AND p.category = 'SUPLEMENTO'
)
SELECT m.document_number AS documento,
       CONCAT(m.first_name,' ',m.last_name) AS socio,
       rr.goal AS objetivo,
       s.suplemento AS ultimo_suplemento,
       s.delivered_at AS fecha_ultima_compra,
       ROUND(s.total_suplementos,2) AS total_suplementos
FROM suplementos s
JOIN commerce.members m ON m.id = s.member_id
JOIN rutina_reciente rr ON rr.member_id = m.id
WHERE s.rn = 1
ORDER BY s.total_suplementos DESC, m.document_number;

-- =====================================================================
-- 3. PL/pgSQL: FUNCIÓN, PROCEDIMIENTO Y TRIGGER
-- =====================================================================

-- 3.1 Función estable: consulta inventario y pedidos pendientes.
CREATE OR REPLACE FUNCTION store.fn_stock_disponible(
    p_branch_id BIGINT,
    p_product_id BIGINT
)
RETURNS INT
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_stock INT;
    v_comprometido INT;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM org.branches WHERE id = p_branch_id)
       OR NOT EXISTS (SELECT 1 FROM store.products WHERE id = p_product_id) THEN
        RETURN NULL;
    END IF;

    SELECT COALESCE(bs.quantity,0)
    INTO v_stock
    FROM (SELECT 1) x
    LEFT JOIN store.branch_stock bs
      ON bs.branch_id = p_branch_id
     AND bs.product_id = p_product_id;

    SELECT COALESCE(SUM(oi.quantity),0)::INT
    INTO v_comprometido
    FROM store.order_items oi
    JOIN store.orders o ON o.id = oi.order_id
    WHERE o.branch_id = p_branch_id
      AND o.status = 'PENDIENTE'
      AND oi.product_id = p_product_id;

    RETURN v_stock - v_comprometido;
END;
$$;

-- Pruebas de stock por SKU y sede.
SELECT store.fn_stock_disponible(b.id,p.id) AS disponible
FROM org.branches b CROSS JOIN store.products p
WHERE b.name = 'Kinetika Cabecera' AND p.sku = 'SUP-WHEY-1K';

SELECT store.fn_stock_disponible(b.id,p.id) AS disponible
FROM org.branches b CROSS JOIN store.products p
WHERE b.name = 'Kinetika Chapinero' AND p.sku = 'SUP-PRE-300';

SELECT store.fn_stock_disponible(b.id,p.id) AS disponible
FROM org.branches b CROSS JOIN store.products p
WHERE b.name = 'Kinetika Chapinero' AND p.sku = 'ACC-SHAKER';

SELECT store.fn_stock_disponible(b.id,p.id) AS disponible
FROM org.branches b CROSS JOIN store.products p
WHERE b.name = 'Kinetika Provenza' AND p.sku = 'ACC-SHAKER';

SELECT store.fn_stock_disponible(999999, p.id) AS sede_inexistente
FROM store.products p WHERE p.sku = 'ACC-SHAKER';

-- 3.2 Procedimiento transaccional: entrega todo o nada.
CREATE OR REPLACE PROCEDURE store.sp_entregar_pedido(
    p_order_number VARCHAR,
    p_delivered_at TIMESTAMP
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_order store.orders%ROWTYPE;
    v_item RECORD;
    v_disponible INT;
BEGIN
    SELECT * INTO v_order
    FROM store.orders
    WHERE order_number = p_order_number
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El pedido % no existe', p_order_number;
    END IF;
    IF v_order.status <> 'PENDIENTE' THEN
        RAISE EXCEPTION 'El pedido % no está PENDIENTE', p_order_number;
    END IF;
    IF p_delivered_at IS NULL OR p_delivered_at < v_order.ordered_at THEN
        RAISE EXCEPTION 'La fecha de entrega es nula o anterior al pedido %', p_order_number;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM store.order_items WHERE order_id = v_order.id) THEN
        RAISE EXCEPTION 'El pedido % no tiene productos', p_order_number;
    END IF;

    FOR v_item IN
        SELECT p.sku, oi.quantity, oi.product_id
        FROM store.order_items oi
        JOIN store.products p ON p.id = oi.product_id
        WHERE oi.order_id = v_order.id
        ORDER BY p.sku
    LOOP
        v_disponible := store.fn_stock_disponible(v_order.branch_id, v_item.product_id);
        IF v_disponible < v_item.quantity THEN
            RAISE EXCEPTION 'Stock insuficiente para SKU %: disponible %, solicitado %',
                v_item.sku, v_disponible, v_item.quantity;
        END IF;
    END LOOP;

    UPDATE store.branch_stock bs
    SET quantity = bs.quantity - oi.quantity
    FROM store.order_items oi
    WHERE oi.order_id = v_order.id
      AND bs.branch_id = v_order.branch_id
      AND bs.product_id = oi.product_id;

    INSERT INTO store.stock_movements
        (moved_at, movement_type, quantity, reason, branch_stock_id, order_id)
    SELECT p_delivered_at, 'VENTA', oi.quantity,
           'Entrega del pedido ' || p_order_number,
           bs.id, v_order.id
    FROM store.order_items oi
    JOIN store.branch_stock bs
      ON bs.branch_id = v_order.branch_id
     AND bs.product_id = oi.product_id
    WHERE oi.order_id = v_order.id;

    UPDATE store.orders
    SET status = 'ENTREGADO', delivered_at = p_delivered_at
    WHERE id = v_order.id;
END;
$$;

-- Pruebas solicitadas. Las llamadas que fallan se dejan comentadas
-- para que el archivo completo se ejecute sin interrupciones.
-- CALL store.sp_entregar_pedido('KS-9999', TIMESTAMP '2026-11-30 10:00');
-- CALL store.sp_entregar_pedido('KS-1001', TIMESTAMP '2026-11-30 10:00');
-- CALL store.sp_entregar_pedido('KS-1059', TIMESTAMP '2026-11-01 12:00');

-- Antes de entregar KS-1055:
SELECT o.order_number, o.status, b.name AS sede, p.sku, bs.quantity AS inventario
FROM store.orders o
JOIN org.branches b ON b.id = o.branch_id
JOIN store.order_items oi ON oi.order_id = o.id
JOIN store.products p ON p.id = oi.product_id
JOIN store.branch_stock bs ON bs.branch_id = o.branch_id AND bs.product_id = p.id
WHERE o.order_number = 'KS-1055';

CALL store.sp_entregar_pedido('KS-1055', TIMESTAMP '2026-11-30 10:00');

-- Después de entregar KS-1055:
SELECT o.order_number, o.status, o.delivered_at,
       p.sku, bs.quantity AS inventario, sm.moved_at, sm.movement_type, sm.quantity AS salida
FROM store.orders o
JOIN store.order_items oi ON oi.order_id = o.id
JOIN store.products p ON p.id = oi.product_id
JOIN store.branch_stock bs ON bs.branch_id = o.branch_id AND bs.product_id = p.id
LEFT JOIN store.stock_movements sm
  ON sm.order_id = o.id AND sm.branch_stock_id = bs.id
WHERE o.order_number = 'KS-1055';

-- KS-1056 debe fallar sin descontar parcialmente. Ejecutar manualmente
-- en una transacción de prueba y hacer ROLLBACK después de observar el error:
-- BEGIN;
-- CALL store.sp_entregar_pedido('KS-1056', TIMESTAMP '2026-11-30 10:00');
-- ROLLBACK;

-- 3.3 Trigger BEFORE: valida el renglón antes de insertarlo.
CREATE OR REPLACE FUNCTION store.fn_validar_order_item()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_status store.order_status;
    v_branch_id BIGINT;
    v_active BOOLEAN;
    v_sku VARCHAR(30);
    v_catalog_price NUMERIC(12,2);
    v_disponible INT;
BEGIN
    SELECT o.status, o.branch_id
    INTO v_status, v_branch_id
    FROM store.orders o
    WHERE o.id = NEW.order_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El pedido indicado no existe';
    END IF;
    IF v_status <> 'PENDIENTE' THEN
        RAISE EXCEPTION 'Solo se pueden agregar productos a pedidos PENDIENTE';
    END IF;

    SELECT p.is_active, p.sku, p.price
    INTO v_active, v_sku, v_catalog_price
    FROM store.products p
    WHERE p.id = NEW.product_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El producto indicado no existe';
    END IF;
    IF NOT v_active THEN
        RAISE EXCEPTION 'El producto % está descontinuado', v_sku;
    END IF;

    IF NEW.unit_price IS NULL THEN
        NEW.unit_price := v_catalog_price;
    END IF;

    v_disponible := store.fn_stock_disponible(v_branch_id, NEW.product_id);
    IF NEW.quantity > v_disponible THEN
        RAISE EXCEPTION 'SKU %: disponibles %, solicitadas %',
            v_sku, v_disponible, NEW.quantity;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_order_items_before_insert ON store.order_items;
CREATE TRIGGER trg_order_items_before_insert
BEFORE INSERT ON store.order_items
FOR EACH ROW
EXECUTE FUNCTION store.fn_validar_order_item();

-- Prueba de pedido de mostrador solicitada.
INSERT INTO store.orders
    (order_number, ordered_at, status, payment_method, payment_reference,
     member_id, branch_id)
SELECT 'KS-CAJA-0001', TIMESTAMP '2026-11-30 09:00', 'PENDIENTE',
       'EFECTIVO', NULL, m.id, b.id
FROM commerce.members m
JOIN org.branches b ON b.name = 'Kinetika Cabecera'
WHERE m.document_number = '72928699';

INSERT INTO store.order_items (quantity, unit_price, order_id, product_id)
SELECT 1, NULL, o.id, p.id
FROM store.orders o CROSS JOIN store.products p
WHERE o.order_number = 'KS-CAJA-0001' AND p.sku = 'SUP-CREA-300';

INSERT INTO store.order_items (quantity, unit_price, order_id, product_id)
SELECT 2, 6900, o.id, p.id
FROM store.orders o CROSS JOIN store.products p
WHERE o.order_number = 'KS-CAJA-0001' AND p.sku = 'BEB-ISO-600';

SELECT o.order_number, p.sku, oi.quantity, oi.unit_price, p.price AS precio_catalogo
FROM store.orders o
JOIN store.order_items oi ON oi.order_id = o.id
JOIN store.products p ON p.id = oi.product_id
WHERE o.order_number = 'KS-CAJA-0001'
ORDER BY p.sku;

-- Rechazos solicitados (comentados para no detener la ejecución completa).
-- INSERT INTO store.order_items(quantity, unit_price, order_id, product_id)
-- SELECT 1, 34900, o.id, p.id FROM store.orders o CROSS JOIN store.products p
-- WHERE o.order_number='KS-1001' AND p.sku='ACC-TOALLA';
-- INSERT INTO store.order_items(quantity, unit_price, order_id, product_id)
-- SELECT 1, 129900, o.id, p.id FROM store.orders o CROSS JOIN store.products p
-- WHERE o.order_number='KS-1059' AND p.sku='ACC-CINTURON';
-- INSERT INTO store.order_items(quantity, unit_price, order_id, product_id)
-- SELECT 5, 189900, o.id, p.id FROM store.orders o CROSS JOIN store.products p
-- WHERE o.order_number='KS-1059' AND p.sku='SUP-WHEY-2K';
