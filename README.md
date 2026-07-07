# Coffee Shop Relational Database Infrastructure & Data Migration Project

## Project Overview
This project is a hands-on implementation completed as part of the **IBM Introduction to Relational Databases (RDBMS)** course within the **IBM Business Intelligence Analyst Professional Certificate**.
This project simulates a real-world data engineering scenario for a New York-based coffee shop chain looking to expand nationally. Currently, the company's operational data resides in isolated silos, including spreadsheets (Staff and Sales Outlet info), POS systems CSVs (Sales data), and CRM system exports (Customer data). 

As a Data Engineer, my objective was to design, implement, and clean a centralized relational database system using **PostgreSQL** to streamline operations and enhance executive decision-making. Furthermore, to adapt to industry-standard staging practices, the processed analytical datasets were successfully migrated into a secondary **MySQL** ecosystem.

---

## Project Objectives
* Identify entities, attributes, and define relationships to create an Entity Relationship Diagram (ERD).
* Normalize tables, define primary keys, and enforce data integrity via foreign keys.
* Perform data auditing and cleaning to handle transactional anomalies.
* Create optimized database objects (Regular Views and Materialized Views) for business partners.
* Execute cross-platform data migration into a MySQL database using the phpMyAdmin GUI tool.

---

## Database Architecture & Entities
The centralized database integrates data from 9 distinct entities:
1. `customer` (CRM data)
2. `dates` (Time dimension table)
3. `generations` (Demographic breakdown)
4. `pastry_inventory` (Inventory logs)
5. `product` (Supplier database export)
6. `sales_outlet` (HQ Spreadsheet)
7. `sales_receipts` (POS transactional logs)
8. `sales_targets` (Financial goals)
9. `staff` (HQ Spreadsheet)

---

## Key Achievements & SQL Implementations

### 1. Data Auditing & Cleaning (Handling Anomalies)
Before enforcing relational constraints, I performed a data audit to find orphaned transactional records in the POS logs that did not exist in the CRM system. Anomalous rows were removed, and missing customer records were updated to a standard anonymous identifier to maintain data integrity.

```sql
-- Auditing orphaned records
SELECT DISTINCT sales.customer_id
FROM sales_receipts sales
LEFT JOIN customer cust ON sales.customer_id = cust.customer_id
WHERE cust.customer_id IS NULL;

-- Cleaning anomalies and updating missing member data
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
```
### 2. Operational Performance Optimization (Regular View)
To help executives track sales performance daily without running expensive, repetitive query joins on raw transactional tables, I created a standard View that aggregates real-time metrics per product category and outlet.
``` sql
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
```
### 3. Macro Demographic Analysis Optimization (Materialized View)
For heavy marketing and long-term business strategy analysis (such as analyzing buying behavior across generations like Gen Z vs Millennials), I implemented a Materialized View. Since demographic data changes infrequently, caching this data physically reduces the computing load on the main server.
``` sql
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
```
4. Cross-Platform RDBMS Migration
To demonstrate tool flexibility and adaptability to multi-RDBMS environments, the analytical datasets were exported into standard CSV formats and successfully loaded into a local MySQL database via XAMPP & phpMyAdmin, serving as a staging area ready for BI Dashboard integration (e.g., Tableau or Power BI).

Repository Structure
BI Analyst - C4 Project RDBMS (Cofee Shop).sql: Complete PostgreSQL script containing table generation, data cleaning queries, foreign key constraints, and view definitions.

db_cofee_shop.sql: The exported MySQL database structure and data dump generated via phpMyAdmin.
