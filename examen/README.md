# Examen #1 — Kinetika Store

Módulo de tienda para Kinetika: administra catálogo, inventario por sede, pedidos, detalle de compra y kárdex. Permite consultar ventas y disponibilidad, validar renglones y entregar pedidos con control transaccional.

## Orden de ejecución

1. `01_ddl_store.sql`: crea el esquema `store`, sus tipos y tablas.
2. `02_dml_examen.sql`: archivo entregado por el docente, conservado sin cambios.
3. `03_examen_store.sql`: contiene DML del día, consultas DQL y objetos PL/pgSQL.

Ejecutar los tres archivos sobre la base `kinetika`, después de haber ejecutado el DDL de clase.

## Diagrama E-R

```mermaid
erDiagram
    BRANCHES ||--o{ BRANCH_STOCK : contiene
    PRODUCTS ||--o{ BRANCH_STOCK : inventaria
    MEMBERS ||--o{ ORDERS : realiza
    BRANCHES ||--o{ ORDERS : recibe
    ORDERS ||--o{ ORDER_ITEMS : incluye
    PRODUCTS ||--o{ ORDER_ITEMS : vendido
    BRANCH_STOCK ||--o{ STOCK_MOVEMENTS : registra
    ORDERS o|--o{ STOCK_MOVEMENTS : origina

    PRODUCTS {
      bigint id PK
      varchar sku UK
      varchar name
      product_category category
      numeric price
      boolean is_active
    }
    BRANCH_STOCK {
      bigint id PK
      int quantity
      bigint branch_id FK
      bigint product_id FK
    }
    ORDERS {
      bigint id PK
      varchar order_number UK
      timestamp ordered_at
      order_status status
      timestamp delivered_at
      payment_method payment_method
      bigint member_id FK
      bigint branch_id FK
    }
    ORDER_ITEMS {
      bigint id PK
      int quantity
      numeric unit_price
      bigint order_id FK
      bigint product_id FK
    }
    STOCK_MOVEMENTS {
      bigint id PK
      timestamp moved_at
      movement_type movement_type
      int quantity
      bigint branch_stock_id FK
      bigint order_id FK
    }
```

Las FK externas del esquema `store` apuntan a `org.branches` y `commerce.members`. El método de pago reutiliza `commerce.payment_method`.

## Precio cobrado

El precio cobrado se guarda en `store.order_items.unit_price` porque puede ser distinto al precio vigente del catálogo por descuentos o cupones. Así se conserva el importe histórico real de cada pedido.

## Reglas protegidas

- DDL: SKU único, categoría ENUM, precio positivo, inventario único por sede/producto y no negativo, estados, método de pago/referencia, fechas de entrega, detalle único por producto y pedido, cantidades/precios positivos, kárdex con cantidad positiva y pedido solo para ventas; identidad autogenerada.
- Función `store.fn_stock_disponible`: calcula inventario menos unidades comprometidas en pedidos pendientes.
- Procedimiento `store.sp_entregar_pedido`: valida el pedido y el stock de todos sus productos antes de descontar; registra movimientos de venta y cambia el estado dentro de la misma transacción.
- Trigger `trg_order_items_before_insert`: valida estado del pedido, vigencia del producto, precio por defecto y disponibilidad antes de insertar.

## Volatilidad de la función

`fn_stock_disponible` es `STABLE`: consulta tablas y devuelve el mismo resultado dentro de una misma sentencia, pero el resultado puede cambiar entre sentencias cuando cambia el inventario o los pedidos.

## Por qué el trigger es BEFORE

Es `BEFORE INSERT` porque debe validar y completar `NEW.unit_price` antes de guardar el renglón. Un trigger `AFTER` se ejecutaría cuando la fila ya fue insertada y no podría corregir `NEW` para esa inserción.

## Observaciones de ejecución

Los casos que deben fallar se dejan comentados en el SQL para que la ejecución general no se interrumpa. Para documentar los mensajes reales, ejecútalos individualmente y copia el error exacto de PostgreSQL en los comentarios correspondientes.
