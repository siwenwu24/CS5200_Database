# File Name: deleteDB.PractI.WuS.R
# Author: Siwen Wu
# Date: 2025-03
# Course: CS5200 Practicum I
# Description:This script drops all tables from the database to reinitialize it.


# Clear all objects from the environment
rm(list = ls())

# Load the MySQL connection library
library(RMySQL)

# ---- Connect to the MySQL server ----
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


# ---- Drop all tables in SQL query ----
drop_tables_query <- "
DROP TABLE IF EXISTS transaction, visit, customer, servertable, restaurant;
"
res <- dbSendQuery(mydb, drop_tables_query)
dbClearResult(res)


# ---- Disconnect from the database ----
dbDisconnect(mydb)
print("All tables have been dropped successfully!")
