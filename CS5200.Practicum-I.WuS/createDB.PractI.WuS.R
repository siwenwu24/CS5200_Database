# File Name: createDB.PractI.WuS.R
# Author: Siwen Wu
# Date: 2025-03
# Course: CS5200 Practicum I
# Description: This script realizes the designed database
# I used GPT to help with the connection to the cloud, and some R syntax, datatype format and warning debugging


# Clear all objects from the environment
rm(list = ls())

# Load the library
library(RMySQL)
library(DBI)


# ---- Connect to the MySQL server----
mydb <- dbConnect(
  RMySQL::MySQL(),
  dbname = "cs5200",  
  host = "cs5200-mysql.c9ek446e4076.us-east-2.rds.amazonaws.com",
  port = 3306,
  user = "admin",
  password = "IC2Mz8ciBEpgdOyo810M"
)

# Test the connection
if (!is.null(mydb)) {
  print("Connected successfully !")
} else {
  print("Connection failed.")
}


# ---- Realizing the 3NF normalized database ----
# 1. Restaurant Table
query_restaurant <- "
CREATE TABLE IF NOT EXISTS restaurant (
    restaurant_id INT AUTO_INCREMENT PRIMARY KEY,
    restaurant_name VARCHAR(255) NOT NULL
);
"
res <- dbSendQuery(mydb, query_restaurant)
dbClearResult(res)
print("restaurant created successfully!")

# 2. Customer Table
query_customer <- "
CREATE TABLE IF NOT EXISTS customer (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_name VARCHAR(255) NOT NULL,
    customer_phone VARCHAR(20),
    customer_email VARCHAR(255),
    loyalty_member TINYINT(1) DEFAULT 0
);
"
res <- dbSendQuery(mydb, query_customer)
dbClearResult(res)
print("customer created successfully!")

# 3. Server Table
query_server <- "
CREATE TABLE IF NOT EXISTS servertable (
    server_emp_id INT AUTO_INCREMENT PRIMARY KEY,
    server_name VARCHAR(255) NOT NULL,
    start_date_hired DATE,
    end_date_hired DATE,
    hourly_rate DECIMAL(10,2),
    server_birth_date DATE,
    server_tin VARCHAR(20)
);
"
res <- dbSendQuery(mydb, query_server)
dbClearResult(res)
print("servertable created successfully!")

# 4. Visit Table
query_visit <- "
CREATE TABLE IF NOT EXISTS visit (
    visit_id INT AUTO_INCREMENT PRIMARY KEY,
    visit_date DATE,
    visit_time TIME,
    meal_type ENUM('Breakfast', 'Take-Out', 'Dinner', 'Lunch'),
    party_size INT,
    genders VARCHAR(50),
    wait_time INT,
    restaurant_id INT NOT NULL,
    server_emp_id INT NULL,
    customer_id INT NULL,
    CONSTRAINT fk_restaurant FOREIGN KEY (restaurant_id) REFERENCES restaurant(restaurant_id),
    CONSTRAINT fk_server FOREIGN KEY (server_emp_id) REFERENCES servertable(server_emp_id),
    CONSTRAINT fk_customer FOREIGN KEY (customer_id) REFERENCES customer(customer_id)
);
"
dbSendQuery(mydb, query_visit)
res <- dbSendQuery(mydb, query_visit)
dbClearResult(res)
print("visittable created successfully!")

# 5. Transaction Table
query_transaction <- "
CREATE TABLE IF NOT EXISTS transaction (
    transaction_id INT AUTO_INCREMENT PRIMARY KEY,
    visit_id INT NOT NULL,
    food_bill DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    tip_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    discount_applied DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    payment_method ENUM('Mobile Payment', 'Credit Card', 'Cash') NOT NULL,
    ordered_alcohol TINYINT(1) DEFAULT 0,
    alcohol_bill DECIMAL(10,4) NOT NULL DEFAULT 0.00,
    CONSTRAINT fk_visit FOREIGN KEY (visit_id) REFERENCES visit(visit_id)
);
"
res <- dbSendQuery(mydb, query_transaction)
dbClearResult(res)
print("transaction created successfully!")


# ---- Disconnect from the database ----
dbDisconnect(mydb)
print("Database created successfully and closed!")
