-- KINETIKA STORE - EXAMEN #1
-- Parte 1: DDL. Ejecutar después del DDL original de Kinetika.
DROP SCHEMA IF EXISTS store CASCADE;
CREATE SCHEMA store;

CREATE TYPE store.product_category AS ENUM
    ('SUPLEMENTO', 'BEBIDA', 'ACCESORIO', 'ROPA');

CREATE TYPE store.order_status AS ENUM
    ('PENDIENTE', 'ENTREGADO', 'CANCELADO');

CREATE TYPE store.movement_type AS ENUM
    ('INVENTARIO_INICIAL', 'REABASTECIMIENTO', 'VENTA');

CREATE TABLE store.products (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sku VARCHAR(30) NOT NULL UNIQUE,
    name VARCHAR(120) NOT NULL,
    category store.product_category NOT NULL,
    price NUMERIC(12,2) NOT NULL CHECK (price > 0),
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE store.branch_stock (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    quantity INT NOT NULL CHECK (quantity >= 0),
    branch_id BIGINT NOT NULL,
    product_id BIGINT NOT NULL,
    UNIQUE (branch_id, product_id),
    FOREIGN KEY (branch_id) REFERENCES org.branches(id),
    FOREIGN KEY (product_id) REFERENCES store.products(id)
);

CREATE TABLE store.orders (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_number VARCHAR(30) NOT NULL UNIQUE,
    ordered_at TIMESTAMP NOT NULL,
    status store.order_status NOT NULL DEFAULT 'PENDIENTE',
    delivered_at TIMESTAMP,
    payment_method commerce.payment_method NOT NULL,
    payment_reference VARCHAR(100),
    app_os VARCHAR(10),
    app_version VARCHAR(30),
    coupon_code VARCHAR(40),
    member_id BIGINT NOT NULL,
    branch_id BIGINT NOT NULL,
    FOREIGN KEY (member_id) REFERENCES commerce.members(id),
    FOREIGN KEY (branch_id) REFERENCES org.branches(id),
    CHECK ((status = 'ENTREGADO') = (delivered_at IS NOT NULL)),
    CHECK (delivered_at IS NULL OR delivered_at >= ordered_at),
    CHECK ((payment_method = 'EFECTIVO') = (payment_reference IS NULL)),
    UNIQUE (payment_reference),
    CHECK (app_os IS NULL OR app_os IN ('android', 'ios', 'web')),
    CHECK ((app_os = 'web') = (app_version IS NULL) OR app_os IS NULL),
    CHECK (app_os IS NOT NULL OR app_version IS NULL)
);

CREATE TABLE store.order_items (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(12,2) NOT NULL CHECK (unit_price > 0),
    order_id BIGINT NOT NULL,
    product_id BIGINT NOT NULL,
    UNIQUE (order_id, product_id),
    FOREIGN KEY (order_id) REFERENCES store.orders(id),
    FOREIGN KEY (product_id) REFERENCES store.products(id)
);

CREATE TABLE store.stock_movements (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    moved_at TIMESTAMP NOT NULL,
    movement_type store.movement_type NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    reason VARCHAR(200) NOT NULL,
    branch_stock_id BIGINT NOT NULL,
    order_id BIGINT,
    FOREIGN KEY (branch_stock_id) REFERENCES store.branch_stock(id),
    FOREIGN KEY (order_id) REFERENCES store.orders(id),
    CHECK ((movement_type = 'VENTA') = (order_id IS NOT NULL))
);
