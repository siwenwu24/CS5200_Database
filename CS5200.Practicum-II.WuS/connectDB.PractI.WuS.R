# File Name: connectDB.PractII.WuS.R
# Author: Siwen Wu
# Date: 2025-04
# Course: CS5200 Practicum II
# Description: This script connects to the cloud MySQL database and insert data.


# Load the library
library(DBI)
library(RMySQL)

# Connect to the MySQL server
mydb <- dbConnect(
  MySQL(),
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


# Drop the previous table if exists
dbExecute(mydb, "DROP TABLE IF EXISTS test_table;")


# Test create table
dbExecute(mydb, "
  CREATE TABLE IF NOT EXISTS test_table (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(50)
  );
")


# test insert data
dbExecute(mydb, "INSERT INTO test_table (name) VALUES ('Siwen'), ('Wu');")
dbExecute(mydb, "INSERT INTO test_table (name) VALUES ('Jimmy'), ('Li');")


# Query the data
res <- dbGetQuery(mydb, "SELECT * FROM test_table")
print(res)


# delete test table
dbExecute(mydb, "DROP TABLE test_table")


# Disconnect from the database
dbDisconnect(mydb)
