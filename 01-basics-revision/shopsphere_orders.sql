-- ============================================================
-- Dataset: ShopSphere India - Retail Orders (PostgreSQL)
-- Topics : SELECT/DISTINCT, WHERE, ORDER BY/LIMIT, BETWEEN/IN/LIKE,
--          Aggregates, GROUP BY / HAVING
-- Notes  : discount_pct, payment_method, ship_days, sales_rep contain
--          intentional NULLs (cancelled orders have no ship_days).
-- ============================================================
DROP TABLE IF EXISTS orders;

CREATE TABLE orders (
    order_id        INT PRIMARY KEY,
    order_date      DATE          NOT NULL,
    customer_id     INT           NOT NULL,
    customer_name   VARCHAR(50)   NOT NULL,
    city            VARCHAR(30)   NOT NULL,
    segment         VARCHAR(20)   NOT NULL,   -- Consumer / Corporate / Home Office
    product_name    VARCHAR(60)   NOT NULL,
    category        VARCHAR(20)   NOT NULL,
    quantity        INT           NOT NULL,
    unit_price      NUMERIC(10,2) NOT NULL,
    discount_pct    INT,                      -- NULL = not recorded
    payment_method  VARCHAR(20),              -- NULL = not recorded
    order_status    VARCHAR(15)   NOT NULL,   -- Delivered / Shipped / Cancelled / Returned
    ship_days       INT,                      -- NULL for cancelled orders
    sales_rep       VARCHAR(20)               -- NULL = unassigned
);

INSERT INTO orders VALUES
(1001, '2026-01-03', 112, 'Lakshmi Menon', 'Bengaluru', 'Consumer', 'Bookshelf Oak', 'Furniture', 2, 9800, 10, 'Debit Card', 'Delivered', 2, 'Nisha'),
(1002, '2026-01-04', 105, 'Karthik Raja', 'Chennai', 'Consumer', 'Laptop Pro 14', 'Electronics', 1, 72000, 5, 'Net Banking', 'Delivered', 5, 'Pooja'),
(1003, '2026-01-06', 110, 'Divya Sharma', 'Pune', 'Consumer', 'Office Chair Ergo', 'Furniture', 1, 12500, NULL, 'Debit Card', 'Delivered', 3, 'Pooja'),
(1004, '2026-01-13', 110, 'Divya Sharma', 'Pune', 'Consumer', 'Cotton Hoodie', 'Apparel', 2, 1800, NULL, 'Net Banking', 'Delivered', 6, 'Pooja'),
(1005, '2026-01-15', 111, 'Imran Khan', 'Mumbai', 'Corporate', 'Wireless Mouse', 'Electronics', 3, 900, 15, 'COD', 'Delivered', 3, 'Pooja'),
(1006, '2026-01-16', 105, 'Karthik Raja', 'Chennai', 'Consumer', 'Wireless Mouse', 'Electronics', 1, 900, NULL, 'Credit Card', 'Delivered', 4, 'Tarun'),
(1007, '2026-01-19', 101, 'Aarav Mehta', 'Mumbai', 'Consumer', 'Smartphone X', 'Electronics', 1, 35000, NULL, 'COD', 'Delivered', 4, 'Tarun'),
(1008, '2026-01-23', 105, 'Karthik Raja', 'Chennai', 'Consumer', 'Standing Desk', 'Furniture', 1, 24000, 10, 'COD', 'Delivered', 2, 'Pooja'),
(1009, '2026-01-23', 111, 'Imran Khan', 'Mumbai', 'Corporate', 'Wireless Mouse', 'Electronics', 1, 900, 10, 'Credit Card', 'Delivered', 1, 'Nisha'),
(1010, '2026-02-01', 112, 'Lakshmi Menon', 'Bengaluru', 'Consumer', 'Standing Desk', 'Furniture', 1, 24000, NULL, 'COD', 'Delivered', 9, 'Rahul'),
(1011, '2026-02-04', 111, 'Imran Khan', 'Mumbai', 'Corporate', 'Bookshelf Oak', 'Furniture', 2, 9800, NULL, 'COD', 'Delivered', 8, 'Nisha'),
(1012, '2026-02-04', 112, 'Lakshmi Menon', 'Bengaluru', 'Consumer', 'Smartphone X', 'Electronics', 2, 35000, NULL, 'Credit Card', 'Delivered', 8, 'Pooja'),
(1013, '2026-02-06', 102, 'Priya Nair', 'Chennai', 'Corporate', 'Desk Organizer', 'Stationery', 2, 650, NULL, 'UPI', 'Delivered', 4, 'Pooja'),
(1014, '2026-02-09', 108, 'Meera Pillai', 'Kochi', 'Consumer', 'Standing Desk', 'Furniture', 1, 24000, NULL, 'Credit Card', 'Delivered', 2, 'Rahul'),
(1015, '2026-02-19', 101, 'Aarav Mehta', 'Mumbai', 'Consumer', 'Laptop Pro 14', 'Electronics', 1, 72000, 10, 'COD', 'Delivered', 1, 'Pooja'),
(1016, '2026-02-22', 111, 'Imran Khan', 'Mumbai', 'Corporate', 'Running Shoes', 'Apparel', 1, 4200, NULL, 'Credit Card', 'Shipped', 2, 'Rahul'),
(1017, '2026-02-26', 107, 'Vikram Singh', 'Delhi', 'Corporate', 'A4 Paper Ream', 'Stationery', 4, 350, 20, 'Net Banking', 'Delivered', 8, 'Tarun'),
(1018, '2026-03-01', 109, 'Arjun Reddy', 'Hyderabad', 'Home Office', 'Laptop Pro 14', 'Electronics', 1, 72000, 5, 'Credit Card', 'Delivered', 6, 'Nisha'),
(1019, '2026-03-02', 111, 'Imran Khan', 'Mumbai', 'Corporate', 'Cotton Hoodie', 'Apparel', 3, 1800, 15, 'Net Banking', 'Shipped', 6, 'Nisha'),
(1020, '2026-03-05', 111, 'Imran Khan', 'Mumbai', 'Corporate', 'Desk Organizer', 'Stationery', 1, 650, 20, NULL, 'Delivered', 6, 'Nisha'),
(1021, '2026-03-23', 110, 'Divya Sharma', 'Pune', 'Consumer', 'Cotton Hoodie', 'Apparel', 1, 1800, 5, 'UPI', 'Returned', 3, 'Tarun'),
(1022, '2026-03-26', 103, 'Rohan Gupta', 'Delhi', 'Consumer', 'Standing Desk', 'Furniture', 2, 24000, 0, NULL, 'Delivered', 8, 'Tarun'),
(1023, '2026-03-28', 111, 'Imran Khan', 'Mumbai', 'Corporate', 'A4 Paper Ream', 'Stationery', 2, 350, NULL, 'Credit Card', 'Returned', 9, 'Pooja'),
(1024, '2026-03-29', 102, 'Priya Nair', 'Chennai', 'Corporate', 'Smartphone X', 'Electronics', 2, 35000, NULL, 'Credit Card', 'Delivered', 7, 'Pooja'),
(1025, '2026-03-31', 110, 'Divya Sharma', 'Pune', 'Consumer', 'Running Shoes', 'Apparel', 2, 4200, 10, 'COD', 'Delivered', 7, 'Tarun'),
(1026, '2026-04-02', 111, 'Imran Khan', 'Mumbai', 'Corporate', 'Cotton Hoodie', 'Apparel', 2, 1800, 15, 'Credit Card', 'Delivered', 1, 'Tarun'),
(1027, '2026-04-03', 107, 'Vikram Singh', 'Delhi', 'Corporate', 'Smartphone X', 'Electronics', 3, 35000, NULL, 'UPI', 'Delivered', 4, 'Pooja'),
(1028, '2026-04-06', 103, 'Rohan Gupta', 'Delhi', 'Consumer', 'A4 Paper Ream', 'Stationery', 1, 350, 15, 'Debit Card', 'Delivered', 4, 'Pooja'),
(1029, '2026-04-10', 108, 'Meera Pillai', 'Kochi', 'Consumer', 'Bookshelf Oak', 'Furniture', 1, 9800, 0, 'Net Banking', 'Delivered', 6, 'Nisha'),
(1030, '2026-04-12', 108, 'Meera Pillai', 'Kochi', 'Consumer', 'Bookshelf Oak', 'Furniture', 3, 9800, NULL, 'UPI', 'Delivered', 4, 'Nisha'),
(1031, '2026-04-17', 112, 'Lakshmi Menon', 'Bengaluru', 'Consumer', 'Standing Desk', 'Furniture', 3, 24000, 15, 'UPI', 'Delivered', 5, 'Pooja'),
(1032, '2026-04-25', 109, 'Arjun Reddy', 'Hyderabad', 'Home Office', 'Smartphone X', 'Electronics', 1, 35000, 0, 'UPI', 'Shipped', 1, 'Nisha'),
(1033, '2026-04-25', 109, 'Arjun Reddy', 'Hyderabad', 'Home Office', 'Cotton Hoodie', 'Apparel', 2, 1800, 10, NULL, 'Delivered', 8, 'Pooja'),
(1034, '2026-05-03', 112, 'Lakshmi Menon', 'Bengaluru', 'Consumer', 'Office Chair Ergo', 'Furniture', 1, 12500, 20, 'Credit Card', 'Delivered', 9, 'Rahul'),
(1035, '2026-05-06', 104, 'Sneha Iyer', 'Bengaluru', 'Home Office', 'Laptop Pro 14', 'Electronics', 2, 72000, 0, 'COD', 'Delivered', 8, 'Rahul'),
(1036, '2026-05-08', 106, 'Ananya Das', 'Kolkata', 'Corporate', 'Wireless Mouse', 'Electronics', 1, 900, 15, 'COD', 'Delivered', 9, 'Nisha'),
(1037, '2026-05-09', 108, 'Meera Pillai', 'Kochi', 'Consumer', 'Office Chair Ergo', 'Furniture', 3, 12500, 15, 'Credit Card', 'Shipped', 9, 'Nisha'),
(1038, '2026-05-10', 107, 'Vikram Singh', 'Delhi', 'Corporate', 'Running Shoes', 'Apparel', 1, 4200, 5, 'UPI', 'Shipped', 2, 'Rahul'),
(1039, '2026-05-12', 105, 'Karthik Raja', 'Chennai', 'Consumer', 'Bookshelf Oak', 'Furniture', 1, 9800, NULL, NULL, 'Delivered', 9, 'Rahul'),
(1040, '2026-05-17', 112, 'Lakshmi Menon', 'Bengaluru', 'Consumer', 'Cotton Hoodie', 'Apparel', 2, 1800, 5, 'Debit Card', 'Delivered', 2, 'Rahul'),
(1041, '2026-05-25', 102, 'Priya Nair', 'Chennai', 'Corporate', 'Bookshelf Oak', 'Furniture', 2, 9800, 20, 'Debit Card', 'Delivered', 6, 'Nisha'),
(1042, '2026-05-25', 109, 'Arjun Reddy', 'Hyderabad', 'Home Office', 'Smartphone X', 'Electronics', 3, 35000, NULL, 'COD', 'Delivered', 3, 'Rahul'),
(1043, '2026-05-25', 107, 'Vikram Singh', 'Delhi', 'Corporate', 'Noise Cancelling Headphones', 'Electronics', 2, 8500, 10, 'COD', 'Cancelled', NULL, 'Nisha'),
(1044, '2026-05-29', 105, 'Karthik Raja', 'Chennai', 'Consumer', 'A4 Paper Ream', 'Stationery', 4, 350, NULL, 'UPI', 'Delivered', 5, 'Nisha'),
(1045, '2026-06-02', 102, 'Priya Nair', 'Chennai', 'Corporate', 'Gel Pen Box', 'Stationery', 3, 180, 10, 'Debit Card', 'Shipped', 1, 'Rahul'),
(1046, '2026-06-05', 111, 'Imran Khan', 'Mumbai', 'Corporate', 'Gel Pen Box', 'Stationery', 1, 180, 5, 'Credit Card', 'Delivered', 2, 'Rahul'),
(1047, '2026-06-10', 102, 'Priya Nair', 'Chennai', 'Corporate', 'Smartphone X', 'Electronics', 1, 35000, 10, 'Net Banking', 'Delivered', 1, 'Nisha'),
(1048, '2026-06-14', 111, 'Imran Khan', 'Mumbai', 'Corporate', 'Gel Pen Box', 'Stationery', 5, 180, NULL, 'Credit Card', 'Cancelled', NULL, 'Pooja'),
(1049, '2026-06-28', 102, 'Priya Nair', 'Chennai', 'Corporate', 'Standing Desk', 'Furniture', 2, 24000, 15, 'COD', 'Cancelled', NULL, 'Pooja'),
(1050, '2026-07-01', 104, 'Sneha Iyer', 'Bengaluru', 'Home Office', 'A4 Paper Ream', 'Stationery', 2, 350, 10, 'Debit Card', 'Delivered', 4, 'Tarun'),
(1051, '2026-07-07', 110, 'Divya Sharma', 'Pune', 'Consumer', 'Bookshelf Oak', 'Furniture', 1, 9800, 5, 'UPI', 'Delivered', 2, 'Rahul'),
(1052, '2026-07-13', 111, 'Imran Khan', 'Mumbai', 'Corporate', 'Running Shoes', 'Apparel', 2, 4200, NULL, NULL, 'Delivered', 4, NULL),
(1053, '2026-08-13', 101, 'Aarav Mehta', 'Mumbai', 'Consumer', 'Wireless Mouse', 'Electronics', 1, 900, 20, 'COD', 'Delivered', 9, 'Nisha'),
(1054, '2026-08-17', 108, 'Meera Pillai', 'Kochi', 'Consumer', 'A4 Paper Ream', 'Stationery', 2, 350, NULL, 'Debit Card', 'Shipped', 3, 'Tarun'),
(1055, '2026-08-29', 110, 'Divya Sharma', 'Pune', 'Consumer', 'Smartphone X', 'Electronics', 3, 35000, 15, 'UPI', 'Shipped', 3, 'Rahul'),
(1056, '2026-08-30', 112, 'Lakshmi Menon', 'Bengaluru', 'Consumer', 'Noise Cancelling Headphones', 'Electronics', 1, 8500, 0, 'UPI', 'Cancelled', NULL, 'Pooja'),
(1057, '2026-09-15', 104, 'Sneha Iyer', 'Bengaluru', 'Home Office', 'Running Shoes', 'Apparel', 2, 4200, NULL, 'COD', 'Delivered', 3, 'Pooja'),
(1058, '2026-09-19', 112, 'Lakshmi Menon', 'Bengaluru', 'Consumer', 'Office Chair Ergo', 'Furniture', 1, 12500, NULL, 'Credit Card', 'Delivered', 5, 'Pooja'),
(1059, '2026-09-20', 106, 'Ananya Das', 'Kolkata', 'Corporate', 'Running Shoes', 'Apparel', 2, 4200, 20, 'Debit Card', 'Returned', 2, 'Tarun'),
(1060, '2026-09-27', 111, 'Imran Khan', 'Mumbai', 'Corporate', 'Desk Organizer', 'Stationery', 3, 650, 15, 'Net Banking', 'Delivered', 6, 'Tarun');
