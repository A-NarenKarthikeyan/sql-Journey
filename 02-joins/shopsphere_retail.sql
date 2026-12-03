-- ============================================================
-- Dataset : ShopSphere India - Retail (multi-table, PostgreSQL)
-- Used for: Module 02 (Joins) and Module 03 (Subqueries, CASE,
--           COALESCE/NULL handling, String & Date functions)
-- Tables  : categories, products, customers, employees, orders,
--           order_items, payments, returns
-- Notes   : * Reference date for "as of" questions = 2026-09-30
--           * payments comes from an external gateway, so it has NO
--             foreign key to orders (orphan payments exist on purpose)
--           * Intentional NULLs, messy emails/phones, uncategorised
--             product, never-sold products, customers with no orders
-- ============================================================
DROP TABLE IF EXISTS returns;
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS employees;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS categories;

CREATE TABLE categories (
    category_id    INT PRIMARY KEY,
    category_name  VARCHAR(30) NOT NULL
);

CREATE TABLE products (
    product_id    INT PRIMARY KEY,
    product_name  VARCHAR(60)   NOT NULL,
    category_id   INT REFERENCES categories(category_id),   -- NULL = uncategorised
    unit_price    NUMERIC(10,2) NOT NULL,
    launch_date   DATE          NOT NULL
);

CREATE TABLE customers (
    customer_id  INT PRIMARY KEY,
    full_name    VARCHAR(50) NOT NULL,
    email        VARCHAR(80),                                -- messy case/spaces, some NULL
    phone        VARCHAR(25),                                -- mixed formats, some NULL/invalid
    city         VARCHAR(30) NOT NULL,
    signup_date  DATE        NOT NULL,
    referred_by  INT REFERENCES customers(customer_id)       -- self reference, NULL = organic
);

CREATE TABLE employees (
    emp_id      INT PRIMARY KEY,
    emp_name    VARCHAR(50) NOT NULL,
    manager_id  INT REFERENCES employees(emp_id),            -- NULL = top of hierarchy
    department  VARCHAR(20) NOT NULL,
    job_title   VARCHAR(30) NOT NULL,
    hire_date   DATE        NOT NULL
);

CREATE TABLE orders (
    order_id        INT PRIMARY KEY,
    customer_id     INT NOT NULL REFERENCES customers(customer_id),
    sales_rep_id    INT REFERENCES employees(emp_id),        -- NULL = online self-serve order
    order_date      DATE NOT NULL,
    ship_date       DATE,                                    -- NULL = not shipped (Cancelled / Placed)
    order_status    VARCHAR(15) NOT NULL,                    -- Placed / Shipped / Delivered / Cancelled / Returned
    payment_method  VARCHAR(20)                              -- NULL = not captured
);

CREATE TABLE order_items (
    order_item_id  INT PRIMARY KEY,
    order_id       INT NOT NULL REFERENCES orders(order_id),
    product_id     INT NOT NULL REFERENCES products(product_id),
    quantity       INT NOT NULL,
    unit_price     NUMERIC(10,2) NOT NULL,                   -- price at time of sale
    discount_pct   INT                                       -- NULL = not recorded
);

CREATE TABLE payments (                                       -- external gateway feed, no FK on purpose
    payment_id      INT PRIMARY KEY,
    order_id        INT NOT NULL,
    amount          NUMERIC(12,2) NOT NULL,
    paid_on         DATE NOT NULL,
    gateway_status  VARCHAR(15) NOT NULL                     -- Success / Refunded
);

CREATE TABLE returns (
    return_id      INT PRIMARY KEY,
    order_item_id  INT NOT NULL REFERENCES order_items(order_item_id),
    return_date    DATE NOT NULL,
    reason         VARCHAR(30)                               -- NULL = not recorded
);

INSERT INTO categories (category_id, category_name) VALUES
(1, 'Electronics'),
(2, 'Furniture'),
(3, 'Stationery'),
(4, 'Apparel'),
(5, 'Home Appliances'),
(6, 'Toys');

INSERT INTO products (product_id, product_name, category_id, unit_price, launch_date) VALUES
(1, 'Laptop Pro 14', 1, 72000, '2025-01-10'),
(2, 'Wireless Mouse', 1, 900, '2025-01-10'),
(3, 'Noise Cancelling Headphones', 1, 8500, '2025-02-01'),
(4, 'Smartphone X', 1, 35000, '2025-03-15'),
(5, 'Smart Watch Z', 1, 14000, '2026-05-01'),
(6, 'Office Chair Ergo', 2, 12500, '2025-01-20'),
(7, 'Standing Desk', 2, 24000, '2025-01-20'),
(8, 'Bookshelf Oak', 2, 9800, '2025-04-05'),
(9, 'Sofa 3-Seater', 2, 38000, '2026-06-01'),
(10, 'A4 Paper Ream', 3, 350, '2025-01-05'),
(11, 'Gel Pen Box', 3, 180, '2025-01-05'),
(12, 'Desk Organizer', 3, 650, '2025-02-10'),
(13, 'Running Shoes', 4, 4200, '2025-03-01'),
(14, 'Cotton Hoodie', 4, 1800, '2025-03-01'),
(15, 'Denim Jacket', 4, 3200, '2026-07-01'),
(16, 'Gift Card', NULL, 1000, '2025-01-01');

INSERT INTO customers (customer_id, full_name, email, phone, city, signup_date, referred_by) VALUES
(101, 'Aarav Mehta', ' Aarav.Mehta@Gmail.com ', '+91-98400-12301', 'Mumbai', '2025-03-04', NULL),
(102, 'Priya Nair', 'priya.nair@outlook.com', '9840012302', 'Chennai', '2025-03-18', NULL),
(103, 'Rohan Gupta', 'ROHAN.GUPTA@YAHOO.COM', '98400 12303', 'Delhi', '2025-04-02', 101),
(104, 'Sneha Iyer', 'sneha.iyer@tcs.com', '(+91) 98400-12304', 'Bengaluru', '2025-04-20', 102),
(105, 'Karthik Raja', ' karthik.raja@gmail.com', '+91-98400-12305', 'Chennai', '2025-05-09', 102),
(106, 'Ananya Das', 'ananya.das@infosys.com', '9840012306', 'Kolkata', '2025-05-25', NULL),
(107, 'Vikram Singh', 'Vikram.Singh@Gmail.com', '98400 12307', 'Delhi', '2025-06-11', 103),
(108, 'Meera Pillai', NULL, NULL, 'Kochi', '2025-07-01', NULL),
(109, 'Arjun Reddy', 'arjun.reddy@outlook.com ', '(+91) 98400-12309', 'Hyderabad', '2025-07-19', 104),
(110, 'Divya Sharma', 'divya.sharma@gmail.com', '+91-98400-12310', 'Pune', '2025-08-08', 101),
(111, 'Imran Khan', 'IMRAN.KHAN@TCS.COM', '9840012311', 'Mumbai', '2025-09-02', 101),
(112, 'Lakshmi Menon', 'lakshmi.menon@yahoo.com', '98400 12312', 'Bengaluru', '2025-09-30', 104),
(113, 'Rahul Verma', 'rahul.verma@gmail.com', '(+91) 98400-12313', 'Delhi', '2025-10-15', 107),
(114, 'Pooja Joshi', NULL, '98765', 'Pune', '2025-11-03', 110),
(115, 'Siddharth Rao', 'siddharth.rao@infosys.com', '+91-98400-12315', 'Hyderabad', '2026-01-12', 109),
(116, 'Neha Kapoor', 'neha.kapoor@outlook.com', '9840012316', 'Mumbai', '2026-02-06', NULL),
(117, 'Farhan Ali', ' farhan.ali@gmail.com ', '98400 12317', 'Chennai', '2026-03-21', 105),
(118, 'Tanvi Desai', 'tanvi.desai@yahoo.com', NULL, 'Ahmedabad', '2026-04-09', NULL),
(119, 'Gokul Krishnan', 'gokul.krishnan@gmail.com', '(+91) 98400-12319', 'Coimbatore', '2026-05-14', 105),
(120, 'Isha Malhotra', 'isha.malhotra@tcs.com', '+91-98400-12320', 'Delhi', '2026-06-02', 113);

INSERT INTO employees (emp_id, emp_name, manager_id, department, job_title, hire_date) VALUES
(1, 'Ramesh Iyer', NULL, 'Management', 'CEO', '2018-04-01'),
(2, 'Sunita Rao', 1, 'Sales', 'VP Sales', '2019-06-15'),
(3, 'Anil Kumar', 1, 'Operations', 'VP Operations', '2019-08-01'),
(4, 'Nisha Patel', 2, 'Sales', 'Sales Executive', '2021-02-10'),
(5, 'Rahul Sen', 2, 'Sales', 'Sales Executive', '2021-09-20'),
(6, 'Tarun Bose', 2, 'Sales', 'Sales Executive', '2022-07-04'),
(7, 'Pooja Nambiar', 2, 'Sales', 'Sales Executive', '2026-08-17'),
(8, 'Deepa Menon', 3, 'Operations', 'Logistics Lead', '2020-11-09'),
(9, 'Suresh Babu', 8, 'Operations', 'Warehouse Associate', '2023-01-16'),
(10, 'Kavya Reddy', 8, 'Operations', 'Warehouse Associate', '2024-03-25');

INSERT INTO orders (order_id, customer_id, sales_rep_id, order_date, ship_date, order_status, payment_method) VALUES
(1001, 108, 5, '2026-01-16', NULL, 'Cancelled', 'Debit Card'),
(1002, 103, 5, '2026-01-24', '2026-01-31', 'Returned', NULL),
(1003, 101, 5, '2026-01-29', '2026-02-06', 'Delivered', 'Net Banking'),
(1004, 107, 5, '2026-01-30', '2026-01-31', 'Delivered', 'Debit Card'),
(1005, 111, NULL, '2026-01-31', '2026-02-05', 'Delivered', 'Credit Card'),
(1006, 102, 6, '2026-02-03', '2026-02-10', 'Delivered', 'Net Banking'),
(1007, 105, 4, '2026-02-04', '2026-02-07', 'Delivered', 'UPI'),
(1008, 112, NULL, '2026-02-04', '2026-02-11', 'Returned', 'Net Banking'),
(1009, 107, 5, '2026-02-05', '2026-02-09', 'Delivered', 'UPI'),
(1010, 112, 6, '2026-02-06', '2026-02-08', 'Delivered', 'COD'),
(1011, 104, NULL, '2026-02-09', '2026-02-14', 'Delivered', 'UPI'),
(1012, 101, 4, '2026-02-11', '2026-02-12', 'Delivered', 'Debit Card'),
(1013, 103, 5, '2026-02-18', '2026-02-22', 'Delivered', 'COD'),
(1014, 105, 5, '2026-02-20', '2026-02-26', 'Delivered', 'UPI'),
(1015, 102, 6, '2026-02-22', '2026-02-24', 'Delivered', 'Credit Card'),
(1016, 112, 6, '2026-02-23', '2026-03-02', 'Delivered', 'Credit Card'),
(1017, 108, 5, '2026-03-02', '2026-03-05', 'Delivered', NULL),
(1018, 110, 6, '2026-03-06', '2026-03-08', 'Returned', 'Credit Card'),
(1019, 105, 4, '2026-03-09', '2026-03-12', 'Delivered', NULL),
(1020, 109, 4, '2026-03-14', '2026-03-22', 'Delivered', 'COD'),
(1021, 109, 5, '2026-03-19', '2026-03-21', 'Delivered', 'Debit Card'),
(1022, 101, 4, '2026-03-23', '2026-03-24', 'Delivered', 'UPI'),
(1023, 110, 5, '2026-04-07', '2026-04-12', 'Delivered', 'Credit Card'),
(1024, 112, 4, '2026-04-11', '2026-04-16', 'Delivered', 'Credit Card'),
(1025, 112, NULL, '2026-04-20', '2026-04-23', 'Returned', 'Credit Card'),
(1026, 103, 6, '2026-04-24', '2026-04-30', 'Delivered', NULL),
(1027, 105, 4, '2026-04-29', '2026-05-04', 'Delivered', NULL),
(1028, 114, 4, '2026-05-04', '2026-05-12', 'Returned', 'UPI'),
(1029, 104, 4, '2026-05-08', '2026-05-13', 'Delivered', 'Credit Card'),
(1030, 109, 4, '2026-06-02', '2026-06-09', 'Delivered', 'Debit Card'),
(1031, 111, 4, '2026-06-02', '2026-06-07', 'Delivered', 'COD'),
(1032, 110, 6, '2026-06-11', '2026-06-12', 'Delivered', 'COD'),
(1033, 106, 5, '2026-06-14', '2026-06-21', 'Delivered', 'Debit Card'),
(1034, 113, 4, '2026-06-14', NULL, 'Cancelled', NULL),
(1035, 106, 4, '2026-06-15', '2026-06-20', 'Delivered', NULL),
(1036, 101, 6, '2026-06-19', '2026-06-25', 'Returned', 'Debit Card'),
(1037, 117, NULL, '2026-07-05', '2026-07-09', 'Delivered', 'UPI'),
(1038, 102, NULL, '2026-07-11', '2026-07-18', 'Delivered', NULL),
(1039, 112, 5, '2026-07-14', '2026-07-17', 'Returned', 'COD'),
(1040, 117, 4, '2026-07-22', '2026-07-25', 'Delivered', 'UPI'),
(1041, 101, 6, '2026-07-26', '2026-07-28', 'Delivered', 'UPI'),
(1042, 107, 4, '2026-07-27', '2026-08-01', 'Delivered', 'COD'),
(1043, 117, 4, '2026-08-04', '2026-08-05', 'Delivered', 'Net Banking'),
(1044, 104, NULL, '2026-08-07', '2026-08-09', 'Delivered', 'COD'),
(1045, 109, 4, '2026-08-07', NULL, 'Cancelled', 'Net Banking'),
(1046, 105, 5, '2026-08-10', '2026-08-16', 'Delivered', 'COD'),
(1047, 113, NULL, '2026-09-10', '2026-09-11', 'Shipped', 'Net Banking'),
(1048, 104, 4, '2026-09-14', '2026-09-20', 'Shipped', 'Net Banking'),
(1049, 115, 6, '2026-09-17', '2026-09-23', 'Shipped', NULL),
(1050, 115, 6, '2026-09-23', NULL, 'Placed', 'Credit Card'),
(1051, 112, 4, '2026-09-25', NULL, 'Placed', 'Net Banking'),
(1052, 102, 5, '2026-09-27', NULL, 'Placed', 'Net Banking');

INSERT INTO order_items (order_item_id, order_id, product_id, quantity, unit_price, discount_pct) VALUES
(1, 1001, 7, 1, 24000, 0),
(2, 1001, 14, 1, 1800, NULL),
(3, 1001, 10, 1, 350, 20),
(4, 1002, 16, 1, 1000, 20),
(5, 1003, 2, 1, 900, NULL),
(6, 1004, 6, 1, 12500, 0),
(7, 1004, 14, 2, 1800, 20),
(8, 1004, 8, 1, 9800, 0),
(9, 1005, 8, 1, 9800, NULL),
(10, 1005, 10, 3, 350, 15),
(11, 1005, 2, 1, 900, NULL),
(12, 1006, 3, 1, 8500, 5),
(13, 1006, 2, 1, 900, 10),
(14, 1007, 8, 1, 9800, 20),
(15, 1007, 11, 1, 180, 0),
(16, 1008, 10, 3, 350, 0),
(17, 1009, 12, 1, 650, 0),
(18, 1009, 1, 1, 72000, 0),
(19, 1010, 3, 1, 8500, 20),
(20, 1010, 13, 2, 4200, 0),
(21, 1010, 6, 1, 12500, NULL),
(22, 1011, 14, 2, 1800, 5),
(23, 1011, 6, 1, 12500, 10),
(24, 1012, 14, 1, 1800, 20),
(25, 1013, 13, 1, 4200, 10),
(26, 1013, 4, 2, 35000, 10),
(27, 1014, 10, 1, 350, 20),
(28, 1014, 6, 2, 12500, 20),
(29, 1015, 4, 1, 35000, NULL),
(30, 1015, 10, 2, 350, 0),
(31, 1016, 3, 1, 8500, 0),
(32, 1016, 8, 2, 9800, NULL),
(33, 1016, 13, 2, 4200, 0),
(34, 1017, 16, 2, 1000, 20),
(35, 1017, 13, 1, 4200, 5),
(36, 1017, 3, 1, 8500, 0),
(37, 1018, 4, 1, 35000, 10),
(38, 1018, 16, 1, 1000, 10),
(39, 1018, 1, 1, 72000, 15),
(40, 1019, 10, 5, 350, NULL),
(41, 1019, 13, 1, 4200, 5),
(42, 1020, 16, 1, 1000, 5),
(43, 1021, 16, 1, 1000, 10),
(44, 1021, 2, 1, 900, 15),
(45, 1021, 11, 1, 180, 0),
(46, 1022, 7, 1, 24000, 15),
(47, 1022, 12, 3, 650, NULL),
(48, 1022, 11, 5, 180, 10),
(49, 1023, 3, 2, 8500, NULL),
(50, 1023, 8, 1, 9800, 0),
(51, 1023, 2, 1, 900, NULL),
(52, 1024, 3, 1, 8500, NULL),
(53, 1024, 6, 1, 12500, 0),
(54, 1025, 14, 2, 1800, 20),
(55, 1025, 8, 2, 9800, 10),
(56, 1026, 10, 3, 350, 20),
(57, 1026, 14, 1, 1800, 0),
(58, 1026, 1, 1, 72000, 10),
(59, 1027, 6, 2, 12500, 15),
(60, 1027, 3, 2, 8500, 5),
(61, 1028, 1, 1, 72000, NULL),
(62, 1028, 14, 1, 1800, 15),
(63, 1029, 6, 1, 12500, NULL),
(64, 1030, 1, 1, 72000, 0),
(65, 1030, 11, 1, 180, 15),
(66, 1031, 6, 1, 12500, 15),
(67, 1031, 10, 2, 350, 0),
(68, 1032, 11, 1, 180, NULL),
(69, 1032, 10, 1, 350, NULL),
(70, 1033, 4, 1, 35000, 5),
(71, 1033, 7, 2, 24000, 20),
(72, 1034, 8, 1, 9800, 0),
(73, 1034, 3, 2, 8500, 15),
(74, 1035, 3, 2, 8500, 0),
(75, 1035, 6, 1, 12500, 20),
(76, 1036, 7, 1, 24000, 20),
(77, 1036, 3, 2, 8500, 0),
(78, 1037, 6, 1, 12500, 5),
(79, 1038, 13, 1, 4200, 5),
(80, 1038, 4, 2, 35000, 20),
(81, 1039, 1, 2, 72000, 5),
(82, 1039, 14, 1, 1800, 10),
(83, 1040, 10, 1, 350, 10),
(84, 1040, 11, 3, 180, 15),
(85, 1040, 1, 1, 72000, NULL),
(86, 1041, 6, 1, 12500, 10),
(87, 1041, 2, 1, 900, NULL),
(88, 1041, 16, 2, 1000, NULL),
(89, 1042, 2, 1, 900, 20),
(90, 1042, 12, 2, 650, 15),
(91, 1043, 13, 1, 4200, NULL),
(92, 1043, 2, 1, 900, 15),
(93, 1044, 6, 2, 12500, 0),
(94, 1044, 2, 1, 900, NULL),
(95, 1045, 8, 1, 9800, 0),
(96, 1045, 4, 1, 35000, 5),
(97, 1046, 2, 1, 900, 10),
(98, 1046, 14, 2, 1800, NULL),
(99, 1047, 8, 2, 9800, 20),
(100, 1047, 6, 2, 12500, 20),
(101, 1047, 3, 1, 8500, 20),
(102, 1048, 4, 1, 35000, 15),
(103, 1049, 12, 3, 650, 15),
(104, 1049, 2, 1, 900, 15),
(105, 1049, 7, 1, 24000, 0),
(106, 1050, 6, 1, 12500, 10),
(107, 1050, 8, 1, 9800, NULL),
(108, 1051, 14, 1, 1800, NULL),
(109, 1051, 2, 2, 900, 5),
(110, 1052, 11, 1, 180, 5);

INSERT INTO payments (payment_id, order_id, amount, paid_on, gateway_status) VALUES
(5001, 1002, 800.0, '2026-01-24', 'Refunded'),
(5002, 1003, 900.0, '2026-01-29', 'Success'),
(5003, 1004, 25180.0, '2026-01-30', 'Success'),
(5004, 1005, 11592.5, '2026-01-31', 'Success'),
(5005, 1006, 8885.0, '2026-02-03', 'Success'),
(5006, 1007, 8020.0, '2026-02-04', 'Success'),
(5007, 1008, 1050.0, '2026-02-04', 'Refunded'),
(5008, 1009, 72650.0, '2026-02-05', 'Success'),
(5009, 1010, 27700.0, '2026-02-06', 'Success'),
(5010, 1011, 14670.0, '2026-02-09', 'Success'),
(5011, 1012, 1440.0, '2026-02-11', 'Success'),
(5012, 1013, 66780.0, '2026-02-18', 'Success'),
(5013, 1014, 20280.0, '2026-02-20', 'Success'),
(5014, 1015, 35700.0, '2026-02-22', 'Success'),
(5015, 1016, 36500.0, '2026-02-23', 'Success'),
(5016, 1017, 14090.0, '2026-03-02', 'Success'),
(5017, 2001, 1499.0, '2026-03-03', 'Success'),
(5018, 1018, 93600.0, '2026-03-06', 'Refunded'),
(5019, 1019, 5740.0, '2026-03-09', 'Success'),
(5020, 1020, 475.0, '2026-03-14', 'Success'),
(5021, 1021, 922.5, '2026-03-19', 'Success'),
(5022, 1020, 475.0, '2026-03-20', 'Success'),
(5023, 1022, 23160.0, '2026-03-23', 'Success'),
(5024, 1021, 922.5, '2026-03-25', 'Success'),
(5025, 1024, 21000.0, '2026-04-11', 'Success'),
(5026, 1025, 20520.0, '2026-04-20', 'Refunded'),
(5027, 1026, 33720.0, '2026-04-24', 'Success'),
(5028, 1026, 33720.0, '2026-04-30', 'Success'),
(5029, 1028, 73530.0, '2026-05-04', 'Refunded'),
(5030, 1029, 12500.0, '2026-05-08', 'Success'),
(5031, 2002, 25000.0, '2026-05-12', 'Success'),
(5032, 1030, 72153.0, '2026-06-02', 'Success'),
(5033, 1031, 11325.0, '2026-06-02', 'Success'),
(5034, 1032, 530.0, '2026-06-11', 'Success'),
(5035, 1035, 27000.0, '2026-06-15', 'Success'),
(5036, 1036, 36200.0, '2026-06-19', 'Refunded'),
(5037, 1037, 5937.5, '2026-07-05', 'Success'),
(5038, 1037, 5937.5, '2026-07-11', 'Success'),
(5039, 1038, 59990.0, '2026-07-11', 'Success'),
(5040, 1039, 138420.0, '2026-07-14', 'Refunded'),
(5041, 1041, 14150.0, '2026-07-26', 'Success'),
(5042, 1042, 1825.0, '2026-07-27', 'Success'),
(5043, 1043, 4965.0, '2026-08-04', 'Success'),
(5044, 1044, 12950.0, '2026-08-07', 'Success'),
(5045, 1046, 4410.0, '2026-08-10', 'Success'),
(5046, 1044, 12950.0, '2026-08-13', 'Success'),
(5047, 2003, 799.0, '2026-08-21', 'Success'),
(5048, 1047, 42480.0, '2026-09-10', 'Success'),
(5049, 1048, 29750.0, '2026-09-14', 'Success'),
(5050, 1049, 26422.5, '2026-09-17', 'Success');

INSERT INTO returns (return_id, order_item_id, return_date, reason) VALUES
(1, 4, '2026-02-04', 'Wrong size'),
(2, 16, '2026-02-15', 'Wrong size'),
(3, 17, '2026-02-17', 'Not as described'),
(4, 39, '2026-03-18', NULL),
(5, 54, '2026-05-03', 'Not as described'),
(6, 58, '2026-05-06', 'Damaged'),
(7, 62, '2026-05-21', 'Wrong size'),
(8, 76, '2026-07-01', 'Damaged'),
(9, 81, '2026-07-25', NULL);

