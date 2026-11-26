SPRINT 2.1  DATABASE DESIGN (from the ER diagram)
-- Creation order follows dependencies: parents first, children last.
-- ---------------------------------------------------------------------
DROP DATABASE IF EXISTS food_delivery;
CREATE DATABASE food_delivery;
USE food_delivery;

-- 1. customers (parent class)
CREATE TABLE customers (
    customer_id              VARCHAR(20)  NOT NULL,
    first_name               VARCHAR(50)  NOT NULL,
    last_name                VARCHAR(50)  NOT NULL,
    email                    VARCHAR(100) NOT NULL,
    phone                    VARCHAR(20)  NOT NULL,
    gender                   VARCHAR(20)  NOT NULL,
    date_of_birth            DATE         NOT NULL,
    registration_date        DATE         NOT NULL,
    city                     VARCHAR(50)  NOT NULL,
    state                    VARCHAR(50)  NOT NULL,
    pincode                  VARCHAR(10)  NOT NULL,
    customer_status          VARCHAR(20)  NOT NULL DEFAULT 'Active',
    preferred_payment_method VARCHAR(50)  NULL,
    PRIMARY KEY (customer_id),
    UNIQUE KEY uq_customers_email (email),
    UNIQUE KEY uq_customers_phone (phone),
    CONSTRAINT chk_customers_status CHECK (customer_status IN ('Active','Inactive'))
) ENGINE=InnoDB;

-- 2. restaurants (parent)
CREATE TABLE restaurants (
    restaurant_id     VARCHAR(20)  NOT NULL,
    restaurant_name   VARCHAR(100) NOT NULL,
    cuisine_type      VARCHAR(50)  NOT NULL,
    city              VARCHAR(50)  NOT NULL,
    state             VARCHAR(50)  NOT NULL,
    rating            DECIMAL(2,1) NULL,
    price_range       VARCHAR(30)  NOT NULL,
    opening_time      TIME         NOT NULL,
    closing_time      TIME         NOT NULL,
    restaurant_status VARCHAR(20)  NOT NULL DEFAULT 'Active',
    PRIMARY KEY (restaurant_id),
    CONSTRAINT chk_restaurants_rating CHECK (rating IS NULL OR rating BETWEEN 0 AND 5),
    CONSTRAINT chk_restaurants_status CHECK (restaurant_status IN ('Active','Inactive'))
) ENGINE=InnoDB;

-- 3. menu_items (child of restaurants)
CREATE TABLE menu_items (
    menu_item_id     VARCHAR(20)   NOT NULL,
    restaurant_id    VARCHAR(20)   NOT NULL,
    item_name        VARCHAR(100)  NOT NULL,
    cuisine_type     VARCHAR(50)   NULL,
    item_category    VARCHAR(50)   NOT NULL,
    price            DECIMAL(10,2) NOT NULL,
    preparation_time INT           NULL,
    vegetarian       VARCHAR(10)   NOT NULL,
    availability     VARCHAR(20)   NOT NULL DEFAULT 'Yes',
    item_status      VARCHAR(20)   NOT NULL DEFAULT 'Active',
    PRIMARY KEY (menu_item_id),
    KEY idx_menu_restaurant (restaurant_id),
    CONSTRAINT fk_menu_restaurant FOREIGN KEY (restaurant_id)
        REFERENCES restaurants (restaurant_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_menu_price CHECK (price >= 0),
    CONSTRAINT chk_menu_prep CHECK (preparation_time IS NULL OR preparation_time >= 0)
) ENGINE=InnoDB;

-- 4. orders (child of customers and restaurants)
CREATE TABLE orders (
    order_id              VARCHAR(20)   NOT NULL,
    customer_id           VARCHAR(20)   NOT NULL,
    restaurant_id         VARCHAR(20)   NOT NULL,
    order_date            DATE          NOT NULL,
    order_time            TIME          NOT NULL,
    delivery_address      VARCHAR(255)  NOT NULL,
    payment_method        VARCHAR(50)   NOT NULL,
    payment_status        VARCHAR(30)   NOT NULL DEFAULT 'Pending',
    order_status          VARCHAR(30)   NOT NULL DEFAULT 'Pending',
    delivery_status       VARCHAR(30)   NOT NULL DEFAULT 'Pending',
    delivery_partner_name VARCHAR(100)  NULL,
    discount_amount       DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    total_amount          DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (order_id),
    KEY idx_orders_customer (customer_id),
    KEY idx_orders_restaurant (restaurant_id),
    KEY idx_orders_date (order_date),
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id)
        REFERENCES customers (customer_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_orders_restaurant FOREIGN KEY (restaurant_id)
        REFERENCES restaurants (restaurant_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_orders_amounts CHECK (discount_amount >= 0 AND total_amount >= 0)
) ENGINE=InnoDB;

-- 5. order_items (child of orders and menu_items)
CREATE TABLE order_items (
    order_item_id VARCHAR(20)   NOT NULL,
    order_id      VARCHAR(20)   NOT NULL,
    menu_item_id  VARCHAR(20)   NOT NULL,
    quantity      INT           NOT NULL,
    unit_price    DECIMAL(10,2) NOT NULL,
    subtotal      DECIMAL(10,2) NOT NULL,
    item_status   VARCHAR(30)   NOT NULL DEFAULT 'Confirmed',
    PRIMARY KEY (order_item_id),
    KEY idx_oi_order (order_id),
    KEY idx_oi_menu (menu_item_id),
    CONSTRAINT fk_oi_order FOREIGN KEY (order_id)
        REFERENCES orders (order_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_oi_menu FOREIGN KEY (menu_item_id)
        REFERENCES menu_items (menu_item_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_oi_qty CHECK (quantity > 0),
    CONSTRAINT chk_oi_amounts CHECK (unit_price >= 0 AND subtotal >= 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- SPRINT 2.2  DATA IMPORT
-- Option A: Table Data Import Wizard (right-click table > Table Data Import Wizard).
-- Option B: LOAD DATA (edit the folder path; run in the order below so parents load first).
-- The CSV files are dates as YYYY-MM-DD and times as HH:MM:SS.
-- ---------------------------------------------------------------------
-- SET GLOBAL local_infile = 1;   -- run once as admin if LOCAL INFILE is disabled
-- LOAD DATA LOCAL INFILE 'C:/food_delivery/customers.csv'   INTO TABLE customers
--   FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
-- LOAD DATA LOCAL INFILE 'C:/food_delivery/restaurants.csv' INTO TABLE restaurants
--   FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
-- LOAD DATA LOCAL INFILE 'C:/food_delivery/menu_items.csv'  INTO TABLE menu_items
--   FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
-- LOAD DATA LOCAL INFILE 'C:/food_delivery/orders.csv'      INTO TABLE orders
--   FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
-- LOAD DATA LOCAL INFILE 'C:/food_delivery/order_items.csv' INTO TABLE order_items
--   FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;


-- ---------------------------------------------------------------------
-- SPRINT 2.2  VERIFY THE IMPORT
-- ---------------------------------------------------------------------

-- V1: Row counts after import
-- Question: Do row counts match the dataset overview (500 / 40 / 300 / 2000 / 5000)?
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'restaurants', COUNT(*) FROM restaurants
UNION ALL SELECT 'menu_items', COUNT(*) FROM menu_items
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items;

-- V2: Orphan-record check (foreign keys)
-- Question: Are there any child rows whose parent row is missing?
SELECT 'orders -> customers' AS relationship, COUNT(*) AS orphan_rows
FROM orders o LEFT JOIN customers c ON c.customer_id = o.customer_id WHERE c.customer_id IS NULL
UNION ALL
SELECT 'orders -> restaurants', COUNT(*)
FROM orders o LEFT JOIN restaurants r ON r.restaurant_id = o.restaurant_id WHERE r.restaurant_id IS NULL
UNION ALL
SELECT 'menu_items -> restaurants', COUNT(*)
FROM menu_items m LEFT JOIN restaurants r ON r.restaurant_id = m.restaurant_id WHERE r.restaurant_id IS NULL
UNION ALL
SELECT 'order_items -> orders', COUNT(*)
FROM order_items oi LEFT JOIN orders o ON o.order_id = oi.order_id WHERE o.order_id IS NULL
UNION ALL
SELECT 'order_items -> menu_items', COUNT(*)
FROM order_items oi LEFT JOIN menu_items m ON m.menu_item_id = oi.menu_item_id WHERE m.menu_item_id IS NULL;

-- V3: Date range and key sanity checks
-- Question: What is the data's date range ('today') and are key amounts consistent?
SELECT MIN(order_date) AS first_order_date,
       MAX(order_date) AS latest_order_date,
       (SELECT COUNT(*) FROM order_items WHERE ABS(quantity * unit_price - subtotal) > 0.02) AS subtotal_mismatches,
       (SELECT COUNT(*) FROM orders WHERE total_amount IS NULL OR total_amount <= 0) AS bad_totals
FROM orders;

-- Convention for all time-based queries: 'today' = (SELECT MAX(order_date) FROM orders) = 2026-08-01.
-- Revenue = SUM(total_amount) of Delivered orders (total_amount is already net of discount).


-- ---------------------------------------------------------------------
-- SPRINT 3  BASIC ANALYSIS / DATA EXPLORATION
-- ---------------------------------------------------------------------

-- Q11: Total number of customers
-- Question: What is the total number of customers?
SELECT COUNT(*) AS total_customers FROM customers;

-- Q12: Total number of restaurants
-- Question: What is the total number of restaurants?
SELECT COUNT(*) AS total_restaurants FROM restaurants;

-- Q13: Cuisine types
-- Question: What are the different cuisine types available?
SELECT DISTINCT cuisine_type FROM restaurants ORDER BY cuisine_type;

-- Q14: Active customers
-- Question: How many customers are currently active?
SELECT COUNT(*) AS active_customers FROM customers WHERE customer_status = 'Active';

-- Q15: Payment methods
-- Question: What are the different payment methods available?
SELECT DISTINCT payment_method FROM orders ORDER BY payment_method;

-- Q16: Delivered order amount
-- Question: What is the total amount of delivered orders?
SELECT ROUND(SUM(total_amount), 2) AS delivered_order_amount
FROM orders
WHERE order_status = 'Delivered';

-- Q17: Menu item categories
-- Question: What are the different menu item categories available?
SELECT DISTINCT item_category FROM menu_items ORDER BY item_category;

-- Q18: Total orders
-- Question: What is the total number of orders?
SELECT COUNT(*) AS total_orders FROM orders;

-- Q19: Order statuses
-- Question: What are the different order statuses available?
SELECT order_status, COUNT(*) AS orders FROM orders GROUP BY order_status ORDER BY orders DESC;

-- Q20: Total discount
-- Question: What is the total discount amount?
SELECT ROUND(SUM(discount_amount), 2) AS total_discount FROM orders;


-- ---------------------------------------------------------------------
-- SPRINT 4.1  CUSTOMER PROFILE AND SEGMENTATION
-- ---------------------------------------------------------------------

-- C1: Customer status comparison
-- Question: How do Active and Inactive customers differ in size, order volume and order value?
SELECT c.customer_status,
       COUNT(DISTINCT c.customer_id) AS customers,
       ROUND(100.0 * COUNT(DISTINCT c.customer_id) / (SELECT COUNT(*) FROM customers), 1) AS pct_customers,
       COUNT(o.order_id) AS orders,
       ROUND(COUNT(o.order_id) * 1.0 / COUNT(DISTINCT c.customer_id), 2) AS orders_per_customer,
       ROUND(SUM(CASE WHEN o.order_status = 'Delivered' THEN o.total_amount ELSE 0 END), 2) AS delivered_revenue,
       ROUND(AVG(o.total_amount), 2) AS avg_order_value
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
GROUP BY c.customer_status;

-- C2: Gender profile
-- Question: What is the gender split of customers and does ordering behaviour differ by gender?
SELECT c.gender,
       COUNT(DISTINCT c.customer_id) AS customers,
       COUNT(o.order_id) AS orders,
       ROUND(COUNT(o.order_id) * 1.0 / COUNT(DISTINCT c.customer_id), 2) AS orders_per_customer,
       ROUND(AVG(o.total_amount), 2) AS avg_order_value
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
GROUP BY c.gender
ORDER BY customers DESC;

-- C3: Age-group profile
-- Question: Which age groups (as of the latest order date) contribute the most customers, orders and value?
SELECT CASE WHEN age < 25 THEN '1. Under 25'
            WHEN age < 35 THEN '2. 25-34'
            WHEN age < 45 THEN '3. 35-44'
            WHEN age < 55 THEN '4. 45-54'
            ELSE '5. 55 and above' END AS age_group,
       COUNT(DISTINCT customer_id) AS customers,
       COUNT(order_id) AS orders,
       ROUND(COUNT(order_id) * 1.0 / COUNT(DISTINCT customer_id), 2) AS orders_per_customer,
       ROUND(AVG(total_amount), 2) AS avg_order_value
FROM (SELECT c.customer_id, o.order_id, o.total_amount,
             FLOOR(DATEDIFF((SELECT MAX(order_date) FROM orders), c.date_of_birth) / 365.25) AS age
      FROM customers c
      LEFT JOIN orders o ON o.customer_id = c.customer_id) t
GROUP BY age_group
ORDER BY age_group;

-- C4: Top states by customers
-- Question: Which states hold the most customers and generate the most delivered revenue?
SELECT c.state,
       COUNT(DISTINCT c.customer_id) AS customers,
       COUNT(o.order_id) AS orders,
       ROUND(SUM(CASE WHEN o.order_status = 'Delivered' THEN o.total_amount ELSE 0 END), 2) AS delivered_revenue,
       ROUND(AVG(o.total_amount), 2) AS avg_order_value
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
GROUP BY c.state
ORDER BY customers DESC
LIMIT 10;

-- C5: Top cities by customers
-- Question: Which cities have the most customers and how do their orders compare?
SELECT c.city, c.state,
       COUNT(DISTINCT c.customer_id) AS customers,
       COUNT(o.order_id) AS orders,
       ROUND(COUNT(o.order_id) * 1.0 / COUNT(DISTINCT c.customer_id), 2) AS orders_per_customer,
       ROUND(SUM(CASE WHEN o.order_status = 'Delivered' THEN o.total_amount ELSE 0 END), 2) AS delivered_revenue
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
GROUP BY c.city, c.state
ORDER BY customers DESC
LIMIT 10;

-- C6: Ordering-frequency distribution
-- Question: How many customers order once, a few times, or often? (includes customers with no orders)
SELECT CASE WHEN n = 0 THEN '0 orders'
            WHEN n = 1 THEN '1 order'
            WHEN n = 2 THEN '2 orders'
            WHEN n = 3 THEN '3 orders'
            WHEN n = 4 THEN '4 orders'
            ELSE '5 or more orders' END AS order_frequency,
       COUNT(*) AS customers,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM customers), 1) AS pct_customers
FROM (SELECT c.customer_id, COUNT(o.order_id) AS n
      FROM customers c
      LEFT JOIN orders o ON o.customer_id = c.customer_id
      GROUP BY c.customer_id) t
GROUP BY order_frequency
ORDER BY MIN(n);

-- C7: Preferred vs actual payment method
-- Question: Do customers actually pay with the method they say they prefer?
SELECT c.preferred_payment_method,
       COUNT(DISTINCT c.customer_id) AS customers,
       COUNT(o.order_id) AS orders,
       SUM(CASE WHEN o.payment_method = c.preferred_payment_method THEN 1 ELSE 0 END) AS orders_using_preferred,
       ROUND(100.0 * SUM(CASE WHEN o.payment_method = c.preferred_payment_method THEN 1 ELSE 0 END) / COUNT(o.order_id), 1) AS pct_using_preferred
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id
GROUP BY c.preferred_payment_method
ORDER BY customers DESC;

-- C8: Customer tenure
-- Question: Does ordering behaviour change with how long a customer has been on the platform?
SELECT CASE WHEN tenure_days < 180 THEN '1. Under 6 months'
            WHEN tenure_days < 365 THEN '2. 6-12 months'
            WHEN tenure_days < 730 THEN '3. 1-2 years'
            ELSE '4. Over 2 years' END AS tenure_band,
       COUNT(DISTINCT customer_id) AS customers,
       COUNT(order_id) AS orders,
       ROUND(COUNT(order_id) * 1.0 / COUNT(DISTINCT customer_id), 2) AS orders_per_customer,
       ROUND(AVG(total_amount), 2) AS avg_order_value
FROM (SELECT c.customer_id, o.order_id, o.total_amount,
             DATEDIFF((SELECT MAX(order_date) FROM orders), c.registration_date) AS tenure_days
      FROM customers c
      LEFT JOIN orders o ON o.customer_id = c.customer_id) t
GROUP BY tenure_band
ORDER BY tenure_band;

-- C9: Top 10 customers by delivered spend
-- Question: Who are the highest-value customers?
SELECT c.customer_id, c.first_name, c.last_name, c.city, c.customer_status,
       COUNT(o.order_id) AS delivered_orders,
       ROUND(SUM(o.total_amount), 2) AS total_spent
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id
WHERE o.order_status = 'Delivered'
GROUP BY c.customer_id, c.first_name, c.last_name, c.city, c.customer_status
ORDER BY total_spent DESC
LIMIT 10;

-- C10: Repeat customers (more than one order)
-- Question: How many customers have placed more than one order, and how much revenue do repeat customers bring?
SELECT CASE WHEN n = 0 THEN '3. No orders'
            WHEN n = 1 THEN '2. One order'
            ELSE '1. Repeat (2+ orders)' END AS customer_type,
       COUNT(*) AS customers,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM customers), 1) AS pct_customers,
       SUM(n) AS orders,
       ROUND(SUM(spend), 2) AS delivered_revenue
FROM (SELECT c.customer_id, COUNT(o.order_id) AS n,
             SUM(CASE WHEN o.order_status = 'Delivered' THEN o.total_amount ELSE 0 END) AS spend
      FROM customers c
      LEFT JOIN orders o ON o.customer_id = c.customer_id
      GROUP BY c.customer_id) t
GROUP BY customer_type
ORDER BY customer_type;

-- C11: Customer status vs recent activity
-- Question: Does the Active/Inactive flag match what customers actually did recently (last order within 90 days of the latest order date)?
SELECT c.customer_status,
       COUNT(*) AS customers,
       SUM(CASE WHEN l.last_order_date IS NULL THEN 1 ELSE 0 END) AS never_ordered,
       SUM(CASE WHEN DATEDIFF((SELECT MAX(order_date) FROM orders), l.last_order_date) <= 90 THEN 1 ELSE 0 END) AS ordered_last_90_days,
       SUM(CASE WHEN DATEDIFF((SELECT MAX(order_date) FROM orders), l.last_order_date) > 90 THEN 1 ELSE 0 END) AS lapsed_over_90_days
FROM customers c
LEFT JOIN (SELECT customer_id, MAX(order_date) AS last_order_date
           FROM orders GROUP BY customer_id) l ON l.customer_id = c.customer_id
GROUP BY c.customer_status;


-- ---------------------------------------------------------------------
-- SPRINT 4.2  RESTAURANT AND MENU ACTIVITY
-- ---------------------------------------------------------------------

-- R1: Cuisine comparison
-- Question: Which cuisines have the most restaurants, the best ratings, and the most orders and revenue?
SELECT r.cuisine_type,
       COUNT(DISTINCT r.restaurant_id) AS restaurants,
       ROUND(AVG(r.rating), 2) AS avg_rating,
       COUNT(o.order_id) AS orders,
       ROUND(COUNT(o.order_id) * 1.0 / COUNT(DISTINCT r.restaurant_id), 1) AS orders_per_restaurant,
       ROUND(SUM(CASE WHEN o.order_status = 'Delivered' THEN o.total_amount ELSE 0 END), 2) AS delivered_revenue,
       ROUND(AVG(o.total_amount), 2) AS avg_order_value
FROM restaurants r
LEFT JOIN orders o ON o.restaurant_id = r.restaurant_id
GROUP BY r.cuisine_type
ORDER BY orders DESC;

-- R2: State comparison of restaurants
-- Question: How is restaurant activity spread across states?
SELECT r.state,
       COUNT(DISTINCT r.restaurant_id) AS restaurants,
       ROUND(AVG(r.rating), 2) AS avg_rating,
       COUNT(o.order_id) AS orders,
       ROUND(SUM(CASE WHEN o.order_status = 'Delivered' THEN o.total_amount ELSE 0 END), 2) AS delivered_revenue
FROM restaurants r
LEFT JOIN orders o ON o.restaurant_id = r.restaurant_id
GROUP BY r.state
ORDER BY orders DESC;

-- R3: City comparison of restaurants
-- Question: Which restaurant cities generate the most orders and revenue?
SELECT r.city,
       COUNT(DISTINCT r.restaurant_id) AS restaurants,
       COUNT(o.order_id) AS orders,
       ROUND(SUM(CASE WHEN o.order_status = 'Delivered' THEN o.total_amount ELSE 0 END), 2) AS delivered_revenue
FROM restaurants r
LEFT JOIN orders o ON o.restaurant_id = r.restaurant_id
GROUP BY r.city
ORDER BY orders DESC
LIMIT 10;

-- R4: Price range
-- Question: Do Budget, Mid-Range and Premium restaurants differ in rating, orders and order value?
SELECT r.price_range,
       COUNT(DISTINCT r.restaurant_id) AS restaurants,
       ROUND(AVG(r.rating), 2) AS avg_rating,
       COUNT(o.order_id) AS orders,
       ROUND(AVG(o.total_amount), 2) AS avg_order_value,
       ROUND(SUM(CASE WHEN o.order_status = 'Delivered' THEN o.total_amount ELSE 0 END), 2) AS delivered_revenue
FROM restaurants r
LEFT JOIN orders o ON o.restaurant_id = r.restaurant_id
GROUP BY r.price_range
ORDER BY avg_order_value DESC;

-- R5: Rating bands vs demand
-- Question: Do higher-rated restaurants receive more orders?
SELECT CASE WHEN r.rating < 3.0 THEN '1. Below 3.0'
            WHEN r.rating < 3.5 THEN '2. 3.0-3.4'
            WHEN r.rating < 4.0 THEN '3. 3.5-3.9'
            WHEN r.rating < 4.5 THEN '4. 4.0-4.4'
            ELSE '5. 4.5 and above' END AS rating_band,
       COUNT(DISTINCT r.restaurant_id) AS restaurants,
       COUNT(o.order_id) AS orders,
       ROUND(COUNT(o.order_id) * 1.0 / COUNT(DISTINCT r.restaurant_id), 1) AS orders_per_restaurant,
       ROUND(100.0 * SUM(CASE WHEN o.order_status = 'Cancelled' THEN 1 ELSE 0 END) / COUNT(o.order_id), 1) AS cancel_rate_pct
FROM restaurants r
LEFT JOIN orders o ON o.restaurant_id = r.restaurant_id
GROUP BY rating_band
ORDER BY rating_band;

-- R6: Active vs inactive restaurants
-- Question: How do active and inactive restaurants compare, and are inactive ones still receiving orders?
SELECT r.restaurant_status,
       COUNT(DISTINCT r.restaurant_id) AS restaurants,
       COUNT(o.order_id) AS orders,
       SUM(CASE WHEN DATEDIFF((SELECT MAX(order_date) FROM orders), o.order_date) <= 90 THEN 1 ELSE 0 END) AS orders_last_90_days,
       ROUND(SUM(CASE WHEN o.order_status = 'Delivered' THEN o.total_amount ELSE 0 END), 2) AS delivered_revenue
FROM restaurants r
LEFT JOIN orders o ON o.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_status;

-- R7: Menu category profile
-- Question: How do menu categories differ in number of items, price and preparation time?
SELECT item_category,
       COUNT(*) AS items,
       ROUND(AVG(price), 2) AS avg_price,
       ROUND(AVG(preparation_time), 1) AS avg_prep_minutes,
       ROUND(100.0 * SUM(CASE WHEN vegetarian = 'Yes' THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_vegetarian
FROM menu_items
GROUP BY item_category
ORDER BY items DESC;

-- R8: Vegetarian vs non-vegetarian menu
-- Question: How large is the vegetarian offering and how is it priced?
SELECT vegetarian,
       COUNT(*) AS items,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM menu_items), 1) AS pct_items,
       ROUND(AVG(price), 2) AS avg_price,
       ROUND(AVG(preparation_time), 1) AS avg_prep_minutes
FROM menu_items
GROUP BY vegetarian;

-- R9: Availability and item status
-- Question: How many menu items are active/inactive and available/unavailable?
SELECT item_status, availability, COUNT(*) AS items,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM menu_items), 1) AS pct_items
FROM menu_items
GROUP BY item_status, availability
ORDER BY items DESC;

-- R10: Menu size per restaurant
-- Question: How many menu items does each restaurant offer? (distribution across restaurants)
SELECT menu_size, COUNT(*) AS restaurants
FROM (SELECT r.restaurant_id, COUNT(m.menu_item_id) AS menu_size
      FROM restaurants r
      LEFT JOIN menu_items m ON m.restaurant_id = r.restaurant_id
      GROUP BY r.restaurant_id) t
GROUP BY menu_size
ORDER BY menu_size;

-- R11: Menu cuisine vs restaurant cuisine (data check)
-- Question: Does each menu item's cuisine_type match its restaurant's cuisine_type?
SELECT SUM(CASE WHEN m.cuisine_type = r.cuisine_type THEN 1 ELSE 0 END) AS matching_items,
       SUM(CASE WHEN m.cuisine_type <> r.cuisine_type THEN 1 ELSE 0 END) AS mismatching_items,
       ROUND(100.0 * SUM(CASE WHEN m.cuisine_type <> r.cuisine_type THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_mismatch
FROM menu_items m
JOIN restaurants r ON r.restaurant_id = m.restaurant_id;


-- ---------------------------------------------------------------------
-- SPRINT 4.3  ORDER PATTERNS
-- ---------------------------------------------------------------------

-- O1: Order status overview
-- Question: What share of orders end in each status and what value sits in each?
SELECT order_status,
       COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM orders), 1) AS pct_orders,
       ROUND(SUM(total_amount), 2) AS total_value,
       ROUND(AVG(total_amount), 2) AS avg_order_value
FROM orders
GROUP BY order_status
ORDER BY orders DESC;

-- O2: Monthly order trend
-- Question: How do orders and delivered revenue change month by month? (Aug-2026 holds only 1 day of data)
SELECT DATE_FORMAT(order_date, '%Y-%m') AS order_month,
       COUNT(*) AS orders,
       SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END) AS delivered_orders,
       ROUND(SUM(CASE WHEN order_status = 'Delivered' THEN total_amount ELSE 0 END), 2) AS delivered_revenue,
       ROUND(AVG(total_amount), 2) AS avg_order_value
FROM orders
GROUP BY order_month
ORDER BY order_month;

-- O3: Day-of-week pattern
-- Question: Which days of the week are busiest?
SELECT DAYNAME(order_date) AS day_name,
       COUNT(*) AS orders,
       ROUND(AVG(total_amount), 2) AS avg_order_value
FROM orders
GROUP BY day_name, DAYOFWEEK(order_date)
ORDER BY DAYOFWEEK(order_date);

-- O4: Time-of-day pattern
-- Question: At what time of day do customers order?
SELECT CASE WHEN HOUR(order_time) BETWEEN 6 AND 10 THEN '1. Breakfast (06-10)'
            WHEN HOUR(order_time) BETWEEN 11 AND 14 THEN '2. Lunch (11-14)'
            WHEN HOUR(order_time) BETWEEN 15 AND 18 THEN '3. Evening (15-18)'
            WHEN HOUR(order_time) BETWEEN 19 AND 22 THEN '4. Dinner (19-22)'
            ELSE '5. Late night / early morning' END AS time_slot,
       COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM orders), 1) AS pct_orders,
       ROUND(AVG(total_amount), 2) AS avg_order_value
FROM orders
GROUP BY time_slot
ORDER BY time_slot;

-- O5: Discount analysis
-- Question: How often are discounts given and do discounted orders differ in value?
SELECT CASE WHEN discount_amount > 0 THEN 'Discounted' ELSE 'No discount' END AS discount_flag,
       COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM orders), 1) AS pct_orders,
       ROUND(SUM(discount_amount), 2) AS total_discount,
       ROUND(AVG(discount_amount), 2) AS avg_discount,
       ROUND(AVG(total_amount), 2) AS avg_order_value
FROM orders
GROUP BY discount_flag;

-- O6: Discount as % of gross order value
-- Question: What share of gross order value is given away as discount, by order status?
SELECT order_status,
       ROUND(SUM(discount_amount), 2) AS discount,
       ROUND(SUM(total_amount + discount_amount), 2) AS gross_value,
       ROUND(100.0 * SUM(discount_amount) / SUM(total_amount + discount_amount), 2) AS discount_pct_of_gross
FROM orders
GROUP BY order_status
ORDER BY gross_value DESC;

-- O7: Order size vs order value
-- Question: How do the number of line items and total quantity relate to the order value?
SELECT line_items,
       COUNT(*) AS orders,
       ROUND(AVG(total_qty), 2) AS avg_total_quantity,
       ROUND(AVG(gross_subtotal), 2) AS avg_subtotal,
       ROUND(AVG(total_amount), 2) AS avg_order_value
FROM (SELECT o.order_id, o.total_amount,
             COUNT(oi.order_item_id) AS line_items,
             SUM(oi.quantity) AS total_qty,
             SUM(oi.subtotal) AS gross_subtotal
      FROM orders o
      JOIN order_items oi ON oi.order_id = o.order_id
      GROUP BY o.order_id, o.total_amount) t
GROUP BY line_items
ORDER BY line_items;

-- O8: Reconciliation: subtotal - discount = total
-- Question: Does the sum of item subtotals minus the discount always equal the order total?
SELECT COUNT(*) AS orders_checked,
       SUM(CASE WHEN ABS(t.items_subtotal - o.discount_amount - o.total_amount) < 0.05 THEN 1 ELSE 0 END) AS orders_reconciled,
       SUM(CASE WHEN ABS(t.items_subtotal - o.discount_amount - o.total_amount) >= 0.05 THEN 1 ELSE 0 END) AS orders_not_reconciled
FROM orders o
JOIN (SELECT order_id, SUM(subtotal) AS items_subtotal
      FROM order_items GROUP BY order_id) t ON t.order_id = o.order_id;

-- O9: Top 10 restaurants by orders
-- Question: Which restaurants receive the most orders?
SELECT r.restaurant_id, r.restaurant_name, r.cuisine_type, r.city, r.rating,
       COUNT(o.order_id) AS orders,
       ROUND(SUM(CASE WHEN o.order_status = 'Delivered' THEN o.total_amount ELSE 0 END), 2) AS delivered_revenue
FROM restaurants r
JOIN orders o ON o.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_id, r.restaurant_name, r.cuisine_type, r.city, r.rating
ORDER BY orders DESC
LIMIT 10;

-- O10: Order status by cuisine
-- Question: Which cuisines have the highest cancellation and delivery rates?
SELECT r.cuisine_type,
       COUNT(*) AS orders,
       ROUND(100.0 * SUM(CASE WHEN o.order_status = 'Delivered' THEN 1 ELSE 0 END) / COUNT(*), 1) AS delivered_pct,
       ROUND(100.0 * SUM(CASE WHEN o.order_status = 'Cancelled' THEN 1 ELSE 0 END) / COUNT(*), 1) AS cancelled_pct
FROM orders o
JOIN restaurants r ON r.restaurant_id = o.restaurant_id
GROUP BY r.cuisine_type
ORDER BY cancelled_pct DESC;

-- O11: Orders by customer group (state and gender)
-- Question: Which customer groups (gender x status) place the most orders and highest-value orders?
SELECT c.gender, c.customer_status,
       COUNT(o.order_id) AS orders,
       ROUND(AVG(o.total_amount), 2) AS avg_order_value,
       ROUND(100.0 * SUM(CASE WHEN o.order_status = 'Cancelled' THEN 1 ELSE 0 END) / COUNT(o.order_id), 1) AS cancel_rate_pct
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
GROUP BY c.gender, c.customer_status
ORDER BY orders DESC;

-- O12: Recent momentum (last 90 days vs previous 90 days)
-- Question: Relative to the latest order date, is order activity growing or shrinking?
SELECT CASE WHEN DATEDIFF((SELECT MAX(order_date) FROM orders), order_date) <= 90 THEN 'Last 90 days'
            WHEN DATEDIFF((SELECT MAX(order_date) FROM orders), order_date) <= 180 THEN 'Previous 90 days'
            ELSE 'Older' END AS period,
       COUNT(*) AS orders,
       ROUND(SUM(CASE WHEN order_status = 'Delivered' THEN total_amount ELSE 0 END), 2) AS delivered_revenue
FROM orders
GROUP BY period
ORDER BY period;

-- O13: Year-on-year growth (same months: Feb-Jul)
-- Question: Comparing the same six months (Feb-Jul) of 2025 and 2026, how much has the business grown?
SELECT YEAR(order_date) AS order_year,
       COUNT(*) AS orders,
       SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END) AS delivered_orders,
       ROUND(SUM(CASE WHEN order_status = 'Delivered' THEN total_amount ELSE 0 END), 2) AS delivered_revenue,
       ROUND(AVG(total_amount), 2) AS avg_order_value
FROM orders
WHERE MONTH(order_date) BETWEEN 2 AND 7
GROUP BY YEAR(order_date)
ORDER BY order_year;


-- ---------------------------------------------------------------------
-- SPRINT 4.4  PAYMENT AND DELIVERY PERFORMANCE
-- ---------------------------------------------------------------------

-- P1: Payment method x payment status
-- Question: Which payment methods are used most and which fail most often?
SELECT payment_method,
       COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM orders), 1) AS pct_orders,
       SUM(CASE WHEN payment_status = 'Success' THEN 1 ELSE 0 END) AS success,
       SUM(CASE WHEN payment_status = 'Failed' THEN 1 ELSE 0 END) AS failed,
       SUM(CASE WHEN payment_status = 'Pending' THEN 1 ELSE 0 END) AS pending,
       ROUND(100.0 * SUM(CASE WHEN payment_status = 'Failed' THEN 1 ELSE 0 END) / COUNT(*), 1) AS failure_rate_pct
FROM orders
GROUP BY payment_method
ORDER BY orders DESC;

-- P2: Payment outcome overview
-- Question: What is the overall split of successful, failed and pending payments and the value tied to each?
SELECT payment_status,
       COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM orders), 1) AS pct_orders,
       ROUND(SUM(total_amount), 2) AS order_value
FROM orders
GROUP BY payment_status
ORDER BY orders DESC;

-- P3: Payment status x order status
-- Question: How do payment outcomes line up with order outcomes? (spot inconsistent combinations)
SELECT payment_status, order_status, delivery_status,
       COUNT(*) AS orders,
       ROUND(SUM(total_amount), 2) AS order_value
FROM orders
GROUP BY payment_status, order_status, delivery_status
ORDER BY orders DESC;

-- P4: Cancelled orders with successful payment
-- Question: How much money was collected on orders that were later cancelled (potential refunds)?
SELECT payment_method,
       COUNT(*) AS cancelled_but_paid_orders,
       ROUND(SUM(total_amount), 2) AS amount_to_refund
FROM orders
WHERE order_status = 'Cancelled' AND payment_status = 'Success'
GROUP BY payment_method
ORDER BY amount_to_refund DESC;

-- P5: Delivery status overview
-- Question: How many orders are delivered, out for delivery, pending or cancelled?
SELECT delivery_status,
       COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM orders), 1) AS pct_orders,
       ROUND(SUM(total_amount), 2) AS order_value
FROM orders
GROUP BY delivery_status
ORDER BY orders DESC;

-- P6: Cancellation by payment method
-- Question: Does the cancellation rate differ by payment method?
SELECT payment_method,
       COUNT(*) AS orders,
       SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled,
       ROUND(100.0 * SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) / COUNT(*), 1) AS cancel_rate_pct
FROM orders
GROUP BY payment_method
ORDER BY cancel_rate_pct DESC;

-- P7: Delivery partner workload
-- Question: How is work distributed across delivery partners and who has the highest cancellation share?
SELECT delivery_partner_name,
       COUNT(*) AS orders,
       SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END) AS delivered,
       SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled,
       SUM(CASE WHEN order_status IN ('Processing','Pending') THEN 1 ELSE 0 END) AS open_orders,
       ROUND(100.0 * SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) / COUNT(*), 1) AS cancel_rate_pct,
       ROUND(SUM(CASE WHEN order_status = 'Delivered' THEN total_amount ELSE 0 END), 2) AS delivered_value
FROM orders
GROUP BY delivery_partner_name
ORDER BY orders DESC;

-- P8: Delivery partner groups
-- Question: Do partners fall into distinct workload groups, and what kinds of orders does each group handle?
SELECT CASE WHEN total_orders >= 90 THEN 'High-volume (90+ orders)' ELSE 'Low-volume (<90 orders)' END AS partner_group,
       COUNT(*) AS partners,
       SUM(total_orders) AS orders,
       ROUND(AVG(total_orders), 1) AS avg_orders_per_partner,
       SUM(delivered) AS delivered_orders,
       SUM(cancelled) AS cancelled_orders,
       SUM(pending) AS pending_orders
FROM (SELECT delivery_partner_name,
             COUNT(*) AS total_orders,
             SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END) AS delivered,
             SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled,
             SUM(CASE WHEN order_status = 'Pending' THEN 1 ELSE 0 END) AS pending
      FROM orders
      GROUP BY delivery_partner_name) t
GROUP BY partner_group;

-- P9: Ageing of open orders
-- Question: How old are orders still Pending / Processing relative to the latest order date?
SELECT order_status,
       COUNT(*) AS open_orders,
       ROUND(AVG(DATEDIFF((SELECT MAX(order_date) FROM orders), order_date)), 0) AS avg_age_days,
       MAX(DATEDIFF((SELECT MAX(order_date) FROM orders), order_date)) AS oldest_days,
       SUM(CASE WHEN DATEDIFF((SELECT MAX(order_date) FROM orders), order_date) > 30 THEN 1 ELSE 0 END) AS older_than_30_days,
       ROUND(SUM(total_amount), 2) AS value_at_stake
FROM orders
WHERE order_status IN ('Pending','Processing')
GROUP BY order_status;

-- P10: Cancellations by time of day
-- Question: Are cancellations concentrated at particular times of day?
SELECT CASE WHEN HOUR(order_time) BETWEEN 6 AND 10 THEN '1. Breakfast (06-10)'
            WHEN HOUR(order_time) BETWEEN 11 AND 14 THEN '2. Lunch (11-14)'
            WHEN HOUR(order_time) BETWEEN 15 AND 18 THEN '3. Evening (15-18)'
            WHEN HOUR(order_time) BETWEEN 19 AND 22 THEN '4. Dinner (19-22)'
            ELSE '5. Late night / early morning' END AS time_slot,
       COUNT(*) AS orders,
       SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled,
       ROUND(100.0 * SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) / COUNT(*), 1) AS cancel_rate_pct,
       ROUND(100.0 * SUM(CASE WHEN payment_status = 'Failed' THEN 1 ELSE 0 END) / COUNT(*), 1) AS payment_failure_pct
FROM orders
GROUP BY time_slot
ORDER BY time_slot;

-- P11: Monthly cancellation and payment-failure rates
-- Question: Are cancellations or payment failures getting better or worse over time?
SELECT DATE_FORMAT(order_date, '%Y-%m') AS order_month,
       COUNT(*) AS orders,
       ROUND(100.0 * SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) / COUNT(*), 1) AS cancel_rate_pct,
       ROUND(100.0 * SUM(CASE WHEN payment_status = 'Failed' THEN 1 ELSE 0 END) / COUNT(*), 1) AS payment_failure_pct,
       ROUND(100.0 * SUM(CASE WHEN order_status IN ('Pending','Processing') THEN 1 ELSE 0 END) / COUNT(*), 1) AS open_pct
FROM orders
GROUP BY order_month
ORDER BY order_month;

-- P12: Restaurants with the highest cancellation rate
-- Question: Which restaurants (with at least 40 orders) cancel the most?
SELECT r.restaurant_id, r.restaurant_name, r.cuisine_type, r.rating,
       COUNT(*) AS orders,
       SUM(CASE WHEN o.order_status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled,
       ROUND(100.0 * SUM(CASE WHEN o.order_status = 'Cancelled' THEN 1 ELSE 0 END) / COUNT(*), 1) AS cancel_rate_pct
FROM orders o
JOIN restaurants r ON r.restaurant_id = o.restaurant_id
GROUP BY r.restaurant_id, r.restaurant_name, r.cuisine_type, r.rating
HAVING COUNT(*) >= 40
ORDER BY cancel_rate_pct DESC
LIMIT 10;

-- P13: Orders placed outside restaurant operating hours
-- Question: Are orders being accepted outside a restaurant's opening and closing time, and does that affect outcomes?
SELECT CASE WHEN o.order_time BETWEEN r.opening_time AND r.closing_time
            THEN 'Within operating hours' ELSE 'Outside operating hours' END AS order_timing,
       COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM orders), 1) AS pct_orders,
       ROUND(100.0 * SUM(CASE WHEN o.order_status = 'Delivered' THEN 1 ELSE 0 END) / COUNT(*), 1) AS delivered_pct,
       ROUND(100.0 * SUM(CASE WHEN o.order_status = 'Cancelled' THEN 1 ELSE 0 END) / COUNT(*), 1) AS cancel_rate_pct
FROM orders o
JOIN restaurants r ON r.restaurant_id = o.restaurant_id
GROUP BY order_timing
ORDER BY order_timing;


-- ---------------------------------------------------------------------
-- SPRINT 4.5  MENU ITEM USAGE AND PRODUCT ENGAGEMENT
-- ---------------------------------------------------------------------

-- M1: Category demand and sales
-- Question: Which menu categories sell the most units and the most value (delivered orders)?
SELECT m.item_category,
       SUM(oi.quantity) AS units_sold,
       ROUND(SUM(oi.subtotal), 2) AS sales_value,
       ROUND(SUM(oi.subtotal) * 1.0 / SUM(oi.quantity), 2) AS avg_price_per_unit,
       ROUND(100.0 * SUM(oi.subtotal) / (SELECT SUM(oi2.subtotal) FROM order_items oi2
                                         JOIN orders o2 ON o2.order_id = oi2.order_id
                                         WHERE o2.order_status = 'Delivered'), 1) AS pct_of_sales
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN menu_items m ON m.menu_item_id = oi.menu_item_id
WHERE o.order_status = 'Delivered'
GROUP BY m.item_category
ORDER BY sales_value DESC;

-- M2: Top 10 items by units sold
-- Question: Which menu items are in highest demand, and at which restaurants?
SELECT m.menu_item_id, m.item_name, m.item_category, r.restaurant_name,
       SUM(oi.quantity) AS units_sold,
       ROUND(SUM(oi.subtotal), 2) AS sales_value
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN menu_items m ON m.menu_item_id = oi.menu_item_id
JOIN restaurants r ON r.restaurant_id = m.restaurant_id
WHERE o.order_status = 'Delivered'
GROUP BY m.menu_item_id, m.item_name, m.item_category, r.restaurant_name
ORDER BY units_sold DESC, sales_value DESC
LIMIT 10;

-- M3: Top 10 items by sales value
-- Question: Which items bring in the most sales value?
SELECT m.menu_item_id, m.item_name, m.item_category, m.price, r.restaurant_name,
       SUM(oi.quantity) AS units_sold,
       ROUND(SUM(oi.subtotal), 2) AS sales_value
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN menu_items m ON m.menu_item_id = oi.menu_item_id
JOIN restaurants r ON r.restaurant_id = m.restaurant_id
WHERE o.order_status = 'Delivered'
GROUP BY m.menu_item_id, m.item_name, m.item_category, m.price, r.restaurant_name
ORDER BY sales_value DESC
LIMIT 10;

-- M4: Vegetarian vs non-vegetarian demand
-- Question: Do vegetarian items sell more than their share of the menu suggests?
SELECT m.vegetarian,
       COUNT(DISTINCT m.menu_item_id) AS items_ordered,
       SUM(oi.quantity) AS units_sold,
       ROUND(SUM(oi.subtotal), 2) AS sales_value,
       ROUND(100.0 * SUM(oi.quantity) / (SELECT SUM(oi2.quantity) FROM order_items oi2
                                         JOIN orders o2 ON o2.order_id = oi2.order_id
                                         WHERE o2.order_status = 'Delivered'), 1) AS pct_units,
       ROUND(SUM(oi.subtotal) * 1.0 / SUM(oi.quantity), 2) AS avg_price_per_unit
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN menu_items m ON m.menu_item_id = oi.menu_item_id
WHERE o.order_status = 'Delivered'
GROUP BY m.vegetarian;

-- M5: Active vs inactive items
-- Question: Are inactive or unavailable menu items still being ordered?
SELECT m.item_status, m.availability,
       COUNT(DISTINCT m.menu_item_id) AS items,
       COUNT(oi.order_item_id) AS order_lines,
       COALESCE(SUM(oi.quantity), 0) AS units_ordered,
       ROUND(COALESCE(SUM(oi.subtotal), 0), 2) AS value_ordered
FROM menu_items m
LEFT JOIN order_items oi ON oi.menu_item_id = m.menu_item_id
GROUP BY m.item_status, m.availability
ORDER BY items DESC;

-- M6: Preparation time vs demand
-- Question: Do quicker-to-prepare items sell more, and do slower items get cancelled more?
SELECT CASE WHEN m.preparation_time < 15 THEN '1. Under 15 min'
            WHEN m.preparation_time < 30 THEN '2. 15-29 min'
            WHEN m.preparation_time < 45 THEN '3. 30-44 min'
            ELSE '4. 45 min and above' END AS prep_band,
       COUNT(DISTINCT m.menu_item_id) AS items,
       SUM(oi.quantity) AS units_ordered,
       ROUND(SUM(oi.quantity) * 1.0 / COUNT(DISTINCT m.menu_item_id), 1) AS units_per_item,
       ROUND(100.0 * SUM(CASE WHEN oi.item_status = 'Cancelled' THEN 1 ELSE 0 END) / COUNT(*), 1) AS line_cancel_pct
FROM menu_items m
JOIN order_items oi ON oi.menu_item_id = m.menu_item_id
GROUP BY prep_band
ORDER BY prep_band;

-- M7: Items never ordered
-- Question: How many menu items have never been ordered, by category?
SELECT m.item_category,
       COUNT(*) AS items_never_ordered
FROM menu_items m
LEFT JOIN order_items oi ON oi.menu_item_id = m.menu_item_id
WHERE oi.order_item_id IS NULL
GROUP BY m.item_category
ORDER BY items_never_ordered DESC;

-- M8: Price band vs demand
-- Question: Which price bands of menu items are ordered most?
SELECT CASE WHEN m.price < 100 THEN '1. Under 100'
            WHEN m.price < 250 THEN '2. 100-249'
            WHEN m.price < 400 THEN '3. 250-399'
            ELSE '4. 400 and above' END AS price_band,
       COUNT(DISTINCT m.menu_item_id) AS items,
       SUM(oi.quantity) AS units_ordered,
       ROUND(SUM(oi.subtotal), 2) AS value_ordered
FROM menu_items m
JOIN order_items oi ON oi.menu_item_id = m.menu_item_id
JOIN orders o ON o.order_id = oi.order_id
WHERE o.order_status = 'Delivered'
GROUP BY price_band
ORDER BY price_band;

-- M9: Item-level cancellation by category
-- Question: Which categories have the highest share of cancelled order lines?
SELECT m.item_category,
       COUNT(*) AS order_lines,
       SUM(CASE WHEN oi.item_status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled_lines,
       ROUND(100.0 * SUM(CASE WHEN oi.item_status = 'Cancelled' THEN 1 ELSE 0 END) / COUNT(*), 1) AS cancelled_pct
FROM order_items oi
JOIN menu_items m ON m.menu_item_id = oi.menu_item_id
GROUP BY m.item_category
ORDER BY cancelled_pct DESC;

-- M10: Customers and the items they order (Sprint 1.4 Q6 in practice)
-- Question: Which customers order which menu items most? (top 10 customer-item pairs)
SELECT c.customer_id, c.first_name, c.last_name, m.item_name, m.item_category,
       SUM(oi.quantity) AS units_ordered
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
JOIN menu_items m ON m.menu_item_id = oi.menu_item_id
WHERE o.order_status = 'Delivered'
GROUP BY c.customer_id, c.first_name, c.last_name, m.item_name, m.item_category
ORDER BY units_ordered DESC
LIMIT 10;
