# File Name: createDB.PractI.WuS.R
# Author: Siwen Wu
# Date: 2025-03
# Course: CS5200 Practicum I
# Description: This script loads data from CSV file
# # Acknowledgments: I used GPT to assist with syntax in data formatting and cleaning, mapping logic processing, and debugging.


# Clear all objects from the environment
rm(list = ls())


# install necessary libraries
if(!require("RMySQL")) install.packages("RMySQL")
if(!require("vroom")) install.packages("vroom")

# Load necessary libraries
library(RMySQL)
library(dplyr)
library(readr)
library(vroom)
library(hms)
library(DBI)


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
  print("Connection failed.")
}


# ---- 2. Load Data ----
csv_url <- "https://s3.us-east-2.amazonaws.com/artificium.us/datasets/restaurant-visits-139874.csv"
df.orig <- read_csv(csv_url, col_types = cols())


# ---- 3. Data Cleaning ----
df.orig <- df.orig %>%
  mutate(
    VisitID = as.integer(VisitID),
    Restaurant = ifelse(Restaurant == "N/A" | Restaurant == "", NA, Restaurant),
    ServerEmpID = as.integer(ifelse(trimws(ServerEmpID) == "N/A" | trimws(ServerEmpID) == "", NA, ServerEmpID)),
    ServerName = ifelse(ServerName == "N/A" | ServerName == "", NA, ServerName),
    StartDateHired = as.Date(StartDateHired, format = "%m/%d/%Y"),
    EndDateHired = as.Date(EndDateHired, format = "%m/%d/%Y"),
    HourlyRate = ifelse(is.na(HourlyRate), NA, as.numeric(HourlyRate)),
    ServerBirthDate = as.Date(ServerBirthDate, format = "%m/%d/%Y"),
    ServerTIN = ifelse(ServerTIN == "" | ServerTIN == "N/A", NA, as.character(ServerTIN)),
    VisitDate = as.Date(VisitDate, format = "%m/%d/%Y"),
    VisitTime = ifelse(is.na(VisitTime) | VisitTime == "", NA, as.character(as_hms(VisitTime))),
    MealType = ifelse(!MealType %in% c("Breakfast", "Take-Out", "Dinner", "Lunch"), NA, MealType),
    PartySize = as.integer(ifelse(PartySize == 99 | is.na(PartySize), NA, PartySize)),
    WaitTime = ifelse(is.na(WaitTime) | as.integer(WaitTime) < 0, NA, as.integer(WaitTime)),
    CustomerName = ifelse(CustomerName == "" | is.na(CustomerName), NA, CustomerName),
    CustomerPhone = ifelse(CustomerPhone == "" | is.na(CustomerPhone), NA, CustomerPhone),
    CustomerEmail = ifelse(CustomerEmail == "" | is.na(CustomerEmail), NA, CustomerEmail),
    LoyaltyMember = as.integer(ifelse(LoyaltyMember == "TRUE", 1, 0)),
    TipAmount = as.numeric(ifelse(is.na(TipAmount), 0.00, TipAmount)),
    DiscountApplied = as.numeric(ifelse(is.na(DiscountApplied), 0.00, DiscountApplied)),
    PaymentMethod = ifelse(PaymentMethod == "" | is.na(PaymentMethod), "Cash", PaymentMethod),
    orderedAlcohol = as.integer(ifelse(orderedAlcohol == "yes", 1, 0)),
    AlcoholBill = as.numeric(ifelse(is.na(AlcoholBill), 0.00, AlcoholBill))
  )

# Clear all the tables if they exist
dbExecute(mydb, "SET FOREIGN_KEY_CHECKS = 0;")  
dbExecute(mydb, "TRUNCATE TABLE transaction;")
dbExecute(mydb, "TRUNCATE TABLE visit;")
dbExecute(mydb, "TRUNCATE TABLE restaurant;")
dbExecute(mydb, "TRUNCATE TABLE customer;")
dbExecute(mydb, "TRUNCATE TABLE servertable;")
dbExecute(mydb, "SET FOREIGN_KEY_CHECKS = 1;")



# ---- 4. Insert Data into Tables ----

# 4.1 Insert Restaurants (Auto Increment ID)
restaurants <- df.orig %>%
  select(Restaurant) %>%
  distinct() %>%
  filter(!is.na(Restaurant)) %>%
  rename(restaurant_name = Restaurant)
dbWriteTable(mydb, "restaurant", restaurants, append = TRUE, row.names = FALSE)
print("Restaurants data loaded successfully!")


# 4.2 Insert Customers (Auto Increment ID)
customers <- df.orig %>%
  select(CustomerName, CustomerPhone, CustomerEmail, LoyaltyMember) %>%
  distinct() %>%
  filter(!is.na(CustomerName)) %>%
  rename(
    customer_name = CustomerName,
    customer_phone = CustomerPhone,
    customer_email = CustomerEmail,
    loyalty_member = LoyaltyMember
  )
dbWriteTable(mydb, "customer", customers, append = TRUE, row.names = FALSE)
print("Customers data loaded successfully!")


# 4.3 Insert Servers (ServerEmpID provided)
servers <- df.orig %>%
  select(ServerEmpID, ServerName, StartDateHired, EndDateHired, HourlyRate, ServerBirthDate, ServerTIN) %>%
  distinct() %>%
  filter(!is.na(ServerEmpID)) %>%
  rename(
    server_emp_id = ServerEmpID,
    server_name = ServerName,
    start_date_hired = StartDateHired,
    end_date_hired = EndDateHired,
    hourly_rate = HourlyRate,
    server_birth_date = ServerBirthDate,
    server_tin = ServerTIN
  )

dbWriteTable(mydb, "servertable", servers, append = TRUE, row.names = FALSE)
print("Servers data loaded successfully!")



# 4.4 Insert Visits (Foreign Keys Mapped)
## Map Foreign Keys (Retrieve IDs from Database)
restaurant_ids <- dbGetQuery(mydb, "SELECT restaurant_id, restaurant_name FROM restaurant")
customer_ids <- dbGetQuery(mydb, "SELECT customer_id, customer_name FROM customer")

df.orig <- df.orig %>%
  left_join(restaurant_ids, by = c("Restaurant" = "restaurant_name"))

df.orig <- df.orig %>%
  left_join(customer_ids, by = c("CustomerName" = "customer_name"))

## Insert data
visits <- df.orig %>%
  select(VisitID, VisitDate, VisitTime, MealType, PartySize, Genders, WaitTime, restaurant_id, ServerEmpID, customer_id) %>%
  rename(
    visit_id = VisitID,
    visit_date = VisitDate,
    visit_time = VisitTime,
    meal_type = MealType,
    party_size = PartySize,
    genders = Genders,
    wait_time = WaitTime,
    server_emp_id = ServerEmpID
  )

Sys.sleep(5)
dbWriteTable(mydb, "visit", visits, append = TRUE, row.names = FALSE)
print("Visits data loaded successfully!")


# 4.5 Insert Transactions (Auto Increment TransactionID, Visit ID already exists)
transactions <- df.orig %>%
  select(VisitID,FoodBill,TipAmount,DiscountApplied,PaymentMethod,orderedAlcohol,AlcoholBill) %>%
  rename(
  visit_id = VisitID,
  food_bill = FoodBill,
  tip_amount = TipAmount,
  discount_applied = DiscountApplied,
  payment_method = PaymentMethod,
  ordered_alcohol = orderedAlcohol,
  alcohol_bill = AlcoholBill
  )

Sys.sleep(5)
dbWriteTable(mydb, "transaction", transactions, append = TRUE, row.names = FALSE)
print("Transactions data loaded successfully!")


# ---- 5. Disconnect ----
dbDisconnect(mydb)
print("Data loaded successfully!")