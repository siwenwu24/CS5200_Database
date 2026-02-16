# File Name: createDB.PractI.WuS.R
# Author: Siwen Wu
# Date: 2025-03
# Course: CS5200 Practicum I


# Load necessary libraries
library(RMySQL)
library(DBI)
library(readr)
library(dplyr)


# Clear all objects from the environment
rm(list = ls())

# ---- 1. Database Connection ----
# Connect to the MySQL server
mydb <- dbConnect(
  RMySQL::MySQL(),
  dbname = "cs5200",  
  host = "cs5200-mysql.c9ek446e4076.us-east-2.rds.amazonaws.com",
  port = 3306,
  user = "admin",
  password = "IC2Mz8ciBEpgdOyo810M"
)

# Check connection
if (!is.null(mydb)) {
  print("Connected successfully.")
} else {
  stop("Connection failed.")
}

# ---- 2. Load Original CSV ----
csv_url <- "https://s3.us-east-2.amazonaws.com/artificium.us/datasets/restaurant-visits-139874.csv"
df.orig <- read_csv(csv_url, col_types = cols())


# ---- 3. Tests ----

# Unique Count Checks
# Restaurants
csv_restaurant_count <- df.orig %>%
  filter(!is.na(Restaurant) & Restaurant != "") %>%
  select(Restaurant) %>%
  distinct() %>%
  nrow()
db_restaurant_count <- dbGetQuery(mydb, "SELECT COUNT(DISTINCT restaurant_name) AS RestaurantCount FROM restaurant")$RestaurantCount
print(paste("Restaurants - CSV:", csv_restaurant_count, ", Database:", db_restaurant_count))

# Customers
csv_customer_count <- df.orig %>%
  filter(!is.na(CustomerName) & CustomerName != "") %>%
  select(CustomerName) %>%
  distinct() %>%
  nrow()
db_customer_count <- dbGetQuery(mydb, "SELECT COUNT(DISTINCT customer_id) AS CustomerCount FROM customer")$CustomerCount
print(paste("Customers - CSV:", csv_customer_count, ", Database:", db_customer_count))

# Servers
csv_server_count <- df.orig %>%
  filter(!is.na(ServerEmpID)) %>% 
  select(ServerEmpID) %>%
  distinct() %>%
  nrow()
db_server_count <- dbGetQuery(mydb, "SELECT COUNT(DISTINCT server_emp_id) AS ServerCount FROM servertable")$ServerCount
print(paste("Servers - CSV:", csv_server_count, ", Database:", db_server_count))

# Visits
csv_visit_count <- df.orig %>%
  filter(!is.na(VisitID)) %>%
  select(VisitID) %>%
  distinct() %>%
  nrow()
db_visit_count <- dbGetQuery(mydb, "SELECT COUNT(DISTINCT visit_id) AS VisitCount FROM visit")$VisitCount
print(paste("Visits - CSV:", csv_visit_count, ", Database:", db_visit_count))


# Total Amount Checks
# Total FoodBill
csv_total_food <- round(sum(df.orig$FoodBill, na.rm = TRUE),2)
db_total_food <- dbGetQuery(mydb, "SELECT ROUND(SUM(food_bill),2) AS TotalFoodBill FROM transaction")$TotalFoodBill
print(paste("Total FoodBill - CSV:", csv_total_food, ", Database:", db_total_food))

# Total AlcoholBill
csv_total_alcohol <- round(sum(df.orig$AlcoholBill, na.rm = TRUE),2)
db_total_alcohol <- dbGetQuery(mydb, "SELECT ROUND(SUM(alcohol_bill),2) AS TotalAlcoholBill FROM transaction")$TotalAlcoholBill
print(paste("Total AlcoholBill - CSV:", csv_total_alcohol, ", Database:", db_total_alcohol))

# Total TipAmount
csv_total_tip <- round(sum(df.orig$TipAmount, na.rm = TRUE),2)
db_total_tip <- dbGetQuery(mydb, "SELECT ROUND(SUM(tip_amount),2) AS TotalTips FROM transaction")$TotalTips
print(paste("Total TipAmount - CSV:", csv_total_tip, ", Database:", db_total_tip))



# ---- 5. Disconnect ----
dbDisconnect(mydb)
print("Database connection closed.")
