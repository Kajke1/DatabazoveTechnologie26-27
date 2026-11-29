\set ON_ERROR_STOP on
\encoding UTF8

SELECT 'CREATE DATABASE northwind_elt'
WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = 'northwind_elt')\gexec

\c northwind_elt

CREATE SCHEMA IF NOT EXISTS bronze;

CREATE TABLE IF NOT EXISTS bronze.categories (
    categoryid    INT,
    categoryname  VARCHAR(50),
    description   TEXT,
    _source_file  TEXT DEFAULT 'categories.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS bronze.customers (
    customerid    INT,
    customername  VARCHAR(100),
    contactname   VARCHAR(100),
    address       VARCHAR(200),
    city          VARCHAR(50),
    postalcode    VARCHAR(20),
    country       VARCHAR(50),
    _source_file  TEXT DEFAULT 'customers.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS bronze.employees (
    employeeid    INT,
    lastname      VARCHAR(50),
    firstname     VARCHAR(50),
    birthdate     DATE,
    photo         VARCHAR(50),
    notes         TEXT,
    _source_file  TEXT DEFAULT 'employees.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS bronze.shippers (
    shipperid     INT,
    shippername   VARCHAR(50),
    phone         VARCHAR(30),
    _source_file  TEXT DEFAULT 'shippers.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS bronze.suppliers (
    supplierid    INT,
    suppliername  VARCHAR(100),
    contactname   VARCHAR(100),
    address       VARCHAR(200),
    city          VARCHAR(50),
    postalcode    VARCHAR(20),
    country       VARCHAR(50),
    phone         VARCHAR(30),
    _source_file  TEXT DEFAULT 'suppliers.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS bronze.products (
    productid     INT,
    productname   VARCHAR(100),
    supplierid    INT,
    categoryid    INT,
    unit          VARCHAR(50),
    price         NUMERIC(10, 2),
    _source_file  TEXT DEFAULT 'products.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS bronze.orders (
    orderid       INT,
    customerid    INT,
    employeeid    INT,
    orderdate     DATE,
    shipperid     INT,
    _source_file  TEXT DEFAULT 'orders.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS bronze.orderdetails (
    orderdetailid INT,
    orderid       INT,
    productid     INT,
    quantity      INT,
    _source_file  TEXT DEFAULT 'orderdetails.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

BEGIN;

TRUNCATE bronze.categories,
bronze.customers,
bronze.employees,
bronze.shippers,
bronze.suppliers,
bronze.products,
bronze.orders,
bronze.orderdetails;

\COPY bronze.categories(categoryid, categoryname, description) FROM 'data/categories.csv' WITH (FORMAT csv, HEADER, DELIMITER ';', ENCODING 'UTF8')
\COPY bronze.customers(customerid, customername, contactname, address, city, postalcode, country) FROM 'data/customers.csv' WITH (FORMAT csv, HEADER, DELIMITER ';', ENCODING 'UTF8')
\COPY bronze.employees(employeeid, lastname, firstname, birthdate, photo, notes) FROM 'data/employees.csv' WITH (FORMAT csv, HEADER, DELIMITER ';', ENCODING 'UTF8')
\COPY bronze.shippers(shipperid, shippername, phone) FROM 'data/shippers.csv' WITH (FORMAT csv, HEADER, DELIMITER ';', ENCODING 'UTF8')
\COPY bronze.suppliers(supplierid, suppliername, contactname, address, city, postalcode, country, phone) FROM 'data/suppliers.csv' WITH (FORMAT csv, HEADER, DELIMITER ';', ENCODING 'UTF8')
\COPY bronze.products(productid, productname, supplierid, categoryid, unit, price) FROM 'data/products.csv' WITH (FORMAT csv, HEADER, DELIMITER ';', ENCODING 'UTF8')
\COPY bronze.orders(orderid, customerid, employeeid, orderdate, shipperid) FROM 'data/orders.csv' WITH (FORMAT csv, HEADER, DELIMITER ';', ENCODING 'UTF8')
\COPY bronze.orderdetails(orderdetailid, orderid, productid, quantity) FROM 'data/orderdetails.csv' WITH (FORMAT csv, HEADER, DELIMITER ';', ENCODING 'UTF8')

COMMIT;
