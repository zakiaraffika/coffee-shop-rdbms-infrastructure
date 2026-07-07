-- PART 1: DATABASE INITIALIZATION (DDL)
-- Create Customer Table
CREATE TABLE customer (
    customer_id INT PRIMARY KEY,
    home_store INT,
    "customer_first-name" VARCHAR(100),
    customer_email VARCHAR(100),
    customer_since DATE,
    loyalty_card_number VARCHAR(50),
    birthdate DATE,
    gender CHAR(1),
    birth_year INT
);

-- Create Staff Table 
CREATE TABLE staff (
    staff_id INT PRIMARY KEY,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    position VARCHAR(50),
    start_date DATE,
    location VARCHAR(50)
);

-- Create Sales Outlet Table 
CREATE TABLE sales_outlet (
    sales_outlet_id INT PRIMARY KEY,
    sales_outlet_type VARCHAR(50),
    store_square_feet INT,
    store_address VARCHAR(150),
    store_city VARCHAR(50),
    store_state_province VARCHAR(50),
    store_telephone VARCHAR(50),
    store_postal_code VARCHAR(20),
    store_longitude DECIMAL(10,6),
    store_latitude DECIMAL(10,6),
    manager INT,
    Neighorhood VARCHAR(100), -- Note: Column names follow the raw dataset typography
    active_yn CHAR(1)
);

-- Create Prodcut Table 
CREATE TABLE product (
    product_id INT PRIMARY KEY,
    product_group VARCHAR(50),
    product_category VARCHAR(50),
    product_type VARCHAR(50),
    product VARCHAR(100),
    product_description TEXT,
    unit_of_measure VARCHAR(20),
    current_wholesale_price DECIMAL(10,2),
    current_retail_price DECIMAL(10,2),
    tax_exempt_yn CHAR(1),
    promo_yn CHAR(1),
    new_product_yn CHAR(1)
);


-- Dates Table 
CREATE TABLE dates (
    transaction_date DATE PRIMARY KEY,
    date_id INT,
    week_id INT,
    week_desc VARCHAR(20),
    month_id INT,
    month_name VARCHAR(20),
    quarter_id INT,
    quarter_name VARCHAR(10), 
    year_id INT,
    "Day_of_Month" INT,       
    "Day_of_Week" VARCHAR(20) 
);
-- Pastry Inventory Table 
CREATE TABLE pastry_inventory (
    sales_outlet_id INT,
    transaction_date DATE,
    product_id INT,
    start_of_day INT,
    quantity_sold INT,
    waste INT,
    "% waste" INT  
);

-- Sales Receipts Table 
CREATE TABLE sales_receipts (
    transaction_id INT,
    transaction_date DATE,
    transaction_time TIME,
    sales_outlet_id INT,
    staff_id INT,
    customer_id INT,
    instore_yn CHAR(1),
    "order" INT,
    line_item_id INT,
    product_id INT,
    quantity INT,
    line_item_amount DECIMAL(10,2),
    unit_price DECIMAL(10,2),
    promo_item_yn CHAR(1) 
);


-- Sales Targets Table 
CREATE TABLE sales_targets (
    sales_outlet_id INT,
    year_month VARCHAR(20), 
    beans_goal INT,
    beverage_goal INT,
    food_goal INT,
    "merchandise _goal" INT,  -- Note: Column names follow the raw dataset typography
    total_goal INT
);

-- Generation Table 
CREATE TABLE generations (
    birth_year INT PRIMARY KEY,
    generation VARCHAR(50)
);


SELECT current_database(), current_schema();


-- PART 2: DATA AUDITING & CLEANING (DML)
-- Find ALL customer_ids in sales_receipts that DO NOT exist in customer table
SELECT DISTINCT sales.customer_id
FROM sales_receipts sales
LEFT JOIN customer cust ON sales.customer_id = cust.customer_id
WHERE cust.customer_id IS NULL;

-- Delete the 4 anomaly transaction rows from sales_receipts
DELETE FROM sales_receipts 
WHERE customer_id = 5000;

-- Delete the 5 anomaly rows
DELETE FROM sales_receipts 
WHERE customer_id = 8000;

-- Update all NULL customer_ids to 0
UPDATE sales_receipts 
SET customer_id = 0 
WHERE customer_id IS NULL;

-- Adjusted Insert for Customer 0 using your exact column names
INSERT INTO customer (customer_id, home_store, "customer_first-name", customer_email, customer_since, loyalty_card_number, birthdate, gender, birth_year)
VALUES (0, 3, 'Non-Member / Cashier Customer', 'anonymous@coffee.com', '2017-01-01', '000-000-0000', '1990-01-01', 'N', 1990);


-- PART 3: ESTABLISHING RELATIONSHIPS (FOREIGN KEYS)
-- Connect Sales Receipts to Staff
ALTER TABLE sales_receipts 
ADD CONSTRAINT fk_sales_staff FOREIGN KEY (staff_id) REFERENCES staff(staff_id);

-- Connect Sales Receipts to Sales Outlet
ALTER TABLE sales_receipts 
ADD CONSTRAINT fk_sales_outlet FOREIGN KEY (sales_outlet_id) REFERENCES sales_outlet(sales_outlet_id);

-- Connect Sales Receipts to Product
ALTER TABLE sales_receipts 
ADD CONSTRAINT fk_sales_product FOREIGN KEY (product_id) REFERENCES product(product_id);

-- Connect Pastry Inventory to Product
ALTER TABLE pastry_inventory 
ADD CONSTRAINT fk_pastry_product FOREIGN KEY (product_id) REFERENCES product(product_id);

-- Connect Pastry Inventory to Sales Outlet
ALTER TABLE pastry_inventory 
ADD CONSTRAINT fk_pastry_outlet FOREIGN KEY (sales_outlet_id) REFERENCES sales_outlet(sales_outlet_id);

-- Connect Sales Targets to Sales Outlet
ALTER TABLE sales_targets 
ADD CONSTRAINT fk_target_outlet FOREIGN KEY (sales_outlet_id) REFERENCES sales_outlet(sales_outlet_id);

-- Connect Sales Receipts to Dates table
ALTER TABLE sales_receipts 
ADD CONSTRAINT fk_sales_dates FOREIGN KEY (transaction_date) REFERENCES dates(transaction_date);

-- Connect Pastry Inventory to Dates table
ALTER TABLE pastry_inventory 
ADD CONSTRAINT fk_pastry_dates FOREIGN KEY (transaction_date) REFERENCES dates(transaction_date);

-- Connect Customer to Generation table
ALTER TABLE customer 
ADD CONSTRAINT fk_customer_generation FOREIGN KEY (birth_year) REFERENCES generations(birth_year);


-- PART 4: ANALYTICAL VIEWS CREATION
-- Create a view for daily product sales performance
CREATE OR REPLACE VIEW view_product_sales_performance AS
SELECT 
    sr.transaction_date,
    so.sales_outlet_id,
    so.sales_outlet_type,
    p.product_id,
    p.product,
    p.product_category,
    SUM(sr.quantity) as total_quantity_sold,
    SUM(sr.line_item_amount) as total_revenue
FROM sales_receipts sr 
JOIN product p ON sr.product_id = p.product_id
JOIN sales_outlet so ON sr.sales_outlet_id = so.sales_outlet_id
GROUP BY 
    sr.transaction_date, 
    so.sales_outlet_id, 
    so.sales_outlet_type, 
    p.product_id, 
    p.product, 
    p.product_category;  
  
SELECT * FROM view_product_sales_performance;


-- Create a materialized view for customer generation buying behavior
CREATE MATERIALIZED VIEW mv_customer_generation_behavior AS
SELECT 
    g.generation,
    p.product_category,
    p.product,
    COUNT(sr.transaction_id) as total_transactions,
    SUM(sr.quantity) as total_items_bought,
    SUM(sr.line_item_amount) as total_spending
FROM sales_receipts sr
JOIN customer c ON sr.customer_id = c.customer_id
JOIN generations g ON c.birth_year = g.birth_year
JOIN product p ON sr.product_id = p.product_id
GROUP BY 
    g.generation, 
    p.product_category, 
    p.product;

-- Refresh the physical data inside the materialized view
REFRESH MATERIALIZED VIEW mv_customer_generation_behavior;

SELECT * FROM mv_customer_generation_behavior;
