# File: createStarSchema.PractII.WuS.R
# Author: Siwen Wu
# Date: 2025-04
# Description: Create star schema with fact_sales, dim_product, and dim_customer

# Load required libraries
library(DBI)
library(RMySQL)

# Connect to cloud MySQL database
mydb <- dbConnect(
  RMySQL::MySQL(),
  dbname = "cs5200",
  host = "cs5200-mysql.c9ek446e4076.us-east-2.rds.amazonaws.com",
  port = 3306,
  user = "admin",
  password = "IC2Mz8ciBEpgdOyo810M"
)


# ========== Drop tables in order ==========
dbExecute(mydb, "DROP TABLE IF EXISTS fact_sales;")
dbExecute(mydb, "DROP TABLE IF EXISTS dim_customer;")
dbExecute(mydb, "DROP TABLE IF EXISTS dim_product;")


# ========== Create tables ==========

# Create dim_customer
dbExecute(mydb, "
  CREATE TABLE dim_customer (
  customer_id INT PRIMARY KEY,
  first_name VARCHAR(50),
  last_name VARCHAR(50),
  email VARCHAR(100),
  phone VARCHAR(50),         
  country VARCHAR(50),
  city VARCHAR(50),
  postal_code VARCHAR(10),
  address VARCHAR(100),   
  type ENUM('film', 'music')
  );
")
print("Table dim_customer is created successfully.")


# Create dim_product
dbExecute(mydb, "
  CREATE TABLE dim_product (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(255),
    product_medium ENUM('film', 'music'),
    product_category VARCHAR(100),
    duration INT
  );
")
print("Table dim_product is created successfully.")


# Create fact_sales
dbExecute(mydb, "
  CREATE TABLE fact_sales (
    sale_id INT AUTO_INCREMENT PRIMARY KEY,
    source_sale_id INT, 
    sale_type ENUM('film', 'music'),
    product_id INT,
    customer_id INT,
    sale_date DATE,
    year INT,
    month INT,
    quarter INT,
    units INT,
    revenue DECIMAL(10,5),
    FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id)
  );
")
print("Table fact_sales is created successfully.")



# ===Create Indexes ===
dbExecute(mydb, "CREATE INDEX idx_fact_customer ON fact_sales(customer_id);")
print("Indexes created successfully.")

# Disconnect
dbDisconnect(mydb)