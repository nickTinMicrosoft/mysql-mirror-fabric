-- =============================================================
-- E-Commerce Demo Database Schema
-- Schema designed for Microsoft Fabric mirroring compatibility
--
-- Engine:    InnoDB (all tables)
-- Charset:   utf8mb4
-- Collation: utf8mb4_unicode_ci
-- =============================================================

CREATE DATABASE IF NOT EXISTS ecommerce_demo
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE ecommerce_demo;

-- -------------------------------------------------------------
-- customers — registered customer accounts
-- -------------------------------------------------------------
CREATE TABLE customers (
    id         INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100)  NOT NULL,
    last_name  VARCHAR(100)  NOT NULL,
    email      VARCHAR(255)  NOT NULL UNIQUE,
    phone      VARCHAR(20),
    address    VARCHAR(255),
    city       VARCHAR(100),
    state      VARCHAR(50),
    zip_code   VARCHAR(20),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -------------------------------------------------------------
-- products — catalog of items available for sale
-- -------------------------------------------------------------
CREATE TABLE products (
    id             INT AUTO_INCREMENT PRIMARY KEY,
    name           VARCHAR(255)   NOT NULL,
    description    TEXT,
    sku            VARCHAR(50)    NOT NULL UNIQUE,
    price          DECIMAL(10,2)  NOT NULL,
    stock_quantity INT            NOT NULL DEFAULT 0,
    category       VARCHAR(100),
    is_active      BOOLEAN        DEFAULT TRUE,
    created_at     DATETIME       DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME       DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -------------------------------------------------------------
-- orders — customer purchase orders
-- -------------------------------------------------------------
CREATE TABLE orders (
    id               INT AUTO_INCREMENT PRIMARY KEY,
    customer_id      INT            NOT NULL,
    order_date       DATETIME       DEFAULT CURRENT_TIMESTAMP,
    status           ENUM('pending','processing','shipped','delivered','cancelled') DEFAULT 'pending',
    total_amount     DECIMAL(10,2)  NOT NULL DEFAULT 0.00,
    shipping_address VARCHAR(500),
    created_at       DATETIME       DEFAULT CURRENT_TIMESTAMP,
    updated_at       DATETIME       DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    -- Foreign keys
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES customers(id),

    -- Indexes for common query patterns
    INDEX idx_customer_id (customer_id),
    INDEX idx_status      (status),
    INDEX idx_order_date  (order_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -------------------------------------------------------------
-- order_items — individual line items within an order
-- -------------------------------------------------------------
CREATE TABLE order_items (
    id         INT AUTO_INCREMENT PRIMARY KEY,
    order_id   INT           NOT NULL,
    product_id INT           NOT NULL,
    quantity   INT           NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    line_total DECIMAL(10,2) NOT NULL,
    created_at DATETIME      DEFAULT CURRENT_TIMESTAMP,

    -- Foreign keys
    CONSTRAINT fk_order_items_order   FOREIGN KEY (order_id)   REFERENCES orders(id) ON DELETE CASCADE,
    CONSTRAINT fk_order_items_product FOREIGN KEY (product_id) REFERENCES products(id),

    -- Indexes for common query patterns
    INDEX idx_order_id   (order_id),
    INDEX idx_product_id (product_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
