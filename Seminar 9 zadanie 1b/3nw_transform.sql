\set ON_ERROR_STOP on

CREATE SCHEMA IF NOT EXISTS gold;

CREATE TABLE IF NOT EXISTS gold.dim_category (
    category_sk INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_id INT NOT NULL UNIQUE,
    category_name VARCHAR(50) NOT NULL,
    description TEXT
);

CREATE TABLE IF NOT EXISTS gold.dim_supplier (
    supplier_sk INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    supplier_id INT NOT NULL UNIQUE,
    supplier_name VARCHAR(100) NOT NULL,
    contact_name VARCHAR(100),
    address VARCHAR(200),
    city VARCHAR(50),
    postal_code VARCHAR(20),
    country VARCHAR(50),
    phone VARCHAR(30)
);

CREATE TABLE IF NOT EXISTS gold.dim_product (
    product_sk INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id INT NOT NULL UNIQUE,
    product_name VARCHAR(100) NOT NULL,
    unit VARCHAR(50),
    unit_price NUMERIC(10, 2) NOT NULL CHECK (unit_price >= 0),
    category_sk INT NOT NULL REFERENCES gold.dim_category (category_sk),
    supplier_sk INT NOT NULL REFERENCES gold.dim_supplier (supplier_sk)
);

CREATE TABLE IF NOT EXISTS gold.dim_customer (
    customer_sk INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id INT NOT NULL UNIQUE,
    customer_name VARCHAR(100) NOT NULL,
    contact_name VARCHAR(100),
    address VARCHAR(200),
    city VARCHAR(50),
    postal_code VARCHAR(20),
    country VARCHAR(50)
);

CREATE TABLE IF NOT EXISTS gold.dim_employee (
    employee_sk INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_id INT NOT NULL UNIQUE,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    full_name VARCHAR(101) NOT NULL,
    birth_date DATE,
    notes TEXT
);

CREATE TABLE IF NOT EXISTS gold.dim_shipper (
    shipper_sk INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    shipper_id INT NOT NULL UNIQUE,
    shipper_name VARCHAR(50) NOT NULL,
    phone VARCHAR(30)
);

CREATE TABLE IF NOT EXISTS gold.dim_date (
    date_id INT PRIMARY KEY,
    full_date DATE NOT NULL UNIQUE,
    day INT NOT NULL,
    month INT NOT NULL,
    year INT NOT NULL,
    day_of_week INT NOT NULL,
    day_name VARCHAR(10) NOT NULL,
    week INT NOT NULL,
    month_name VARCHAR(10) NOT NULL,
    quarter INT NOT NULL
);

CREATE TABLE IF NOT EXISTS gold.fact_order_detail (
    order_detail_id INT PRIMARY KEY,
    order_id INT NOT NULL,
    date_id INT NOT NULL REFERENCES gold.dim_date (date_id),
    customer_sk INT NOT NULL REFERENCES gold.dim_customer (customer_sk),
    employee_sk INT NOT NULL REFERENCES gold.dim_employee (employee_sk),
    product_sk INT NOT NULL REFERENCES gold.dim_product (product_sk),
    shipper_sk INT NOT NULL REFERENCES gold.dim_shipper (shipper_sk),
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(10, 2) NOT NULL,
    total_price NUMERIC(12, 2) NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_fact_od_date ON gold.fact_order_detail (date_id);

CREATE INDEX IF NOT EXISTS idx_fact_od_customer ON gold.fact_order_detail (customer_sk);

CREATE INDEX IF NOT EXISTS idx_fact_od_employee ON gold.fact_order_detail (employee_sk);

CREATE INDEX IF NOT EXISTS idx_fact_od_product ON gold.fact_order_detail (product_sk);

CREATE INDEX IF NOT EXISTS idx_fact_od_shipper ON gold.fact_order_detail (shipper_sk);

CREATE INDEX IF NOT EXISTS idx_fact_od_order ON gold.fact_order_detail (order_id);

BEGIN;

TRUNCATE gold.fact_order_detail,
gold.dim_product,
gold.dim_category,
gold.dim_supplier,
gold.dim_customer,
gold.dim_employee,
gold.dim_shipper,
gold.dim_date
RESTART IDENTITY;

INSERT INTO gold.dim_category (category_id, category_name, description)
SELECT category_id, category_name, description
FROM silver.stg_categories
ORDER BY category_id;

INSERT INTO gold.dim_supplier (supplier_id, supplier_name, contact_name, address, city, postal_code, country, phone)
SELECT supplier_id, supplier_name, contact_name, address, city, postal_code, country, phone
FROM silver.stg_suppliers
ORDER BY supplier_id;

INSERT INTO gold.dim_product (product_id, product_name, unit, unit_price, category_sk, supplier_sk)
SELECT p.product_id, p.product_name, p.unit, p.unit_price, dc.category_sk, ds.supplier_sk
FROM silver.stg_products p
    JOIN gold.dim_category dc ON dc.category_id = p.category_id
    JOIN gold.dim_supplier ds ON ds.supplier_id = p.supplier_id
ORDER BY p.product_id;

INSERT INTO gold.dim_customer (customer_id, customer_name, contact_name, address, city, postal_code, country)
SELECT customer_id, customer_name, contact_name, address, city, postal_code, country
FROM silver.stg_customers
ORDER BY customer_id;

INSERT INTO gold.dim_employee (employee_id, first_name, last_name, full_name, birth_date, notes)
SELECT employee_id, first_name, last_name, first_name || ' ' || last_name, birth_date, notes
FROM silver.stg_employees
ORDER BY employee_id;

INSERT INTO gold.dim_shipper (shipper_id, shipper_name, phone)
SELECT shipper_id, shipper_name, phone
FROM silver.stg_shippers
ORDER BY shipper_id;

INSERT INTO gold.dim_date
SELECT TO_CHAR(d, 'YYYYMMDD')::INT AS date_id, d::DATE AS full_date, EXTRACT(day FROM d)::INT AS day,
    EXTRACT(month FROM d)::INT AS month, EXTRACT(year FROM d)::INT AS year,
    EXTRACT(isodow FROM d)::INT AS day_of_week, TRIM(TO_CHAR(d, 'Day')) AS day_name,
    EXTRACT(week FROM d)::INT AS week, TRIM(TO_CHAR(d, 'Month')) AS month_name,
    EXTRACT(quarter FROM d)::INT AS quarter
FROM GENERATE_SERIES(
    (SELECT MIN(order_date) FROM silver.stg_orders),
    (SELECT MAX(order_date) FROM silver.stg_orders),
    INTERVAL '1 day'
) AS gs(d);

INSERT INTO gold.fact_order_detail (order_detail_id, order_id, date_id, customer_sk, employee_sk, product_sk, shipper_sk, quantity, unit_price, total_price)
SELECT od.order_detail_id, o.order_id, TO_CHAR(o.order_date, 'YYYYMMDD')::INT,
    dcu.customer_sk, de.employee_sk, dp.product_sk, dsh.shipper_sk,
    od.quantity, dp.unit_price, od.quantity * dp.unit_price
FROM silver.stg_order_details od
    JOIN silver.stg_orders o ON o.order_id = od.order_id
    JOIN gold.dim_customer dcu ON dcu.customer_id = o.customer_id
    JOIN gold.dim_employee de ON de.employee_id = o.employee_id
    JOIN gold.dim_product dp ON dp.product_id = od.product_id
    JOIN gold.dim_shipper dsh ON dsh.shipper_id = o.shipper_id
ORDER BY od.order_detail_id;

COMMIT;
