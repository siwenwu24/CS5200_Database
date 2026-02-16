# Load necessary libraries
library(RMySQL)
library(DBI)


all_cons <- dbListConnections(MySQL())
for (con in all_cons) {
  dbDisconnect(con)
}

# ---- 1. Database Connection ----
mydb <- dbConnect(
  RMySQL::MySQL(),
  dbname = "cs5200",  
  host = "cs5200-mysql.c9ek446e4076.us-east-2.rds.amazonaws.com",
  port = 3306,
  user = "admin",
  password = "IC2Mz8ciBEpgdOyo810M"
)

if (!is.null(mydb)) {
  print("Connected successfully.")
} else {
  stop("Connection failed.")
}





# ---- 2. List all tables in the database ----
tables <- dbListTables(mydb)
print("Tables in the database:")
print(tables)

# ---- 3. For each table, query first 10 rows ----
for (tbl in tables) {
  cat("\n--- Data from table:", tbl, "---\n")
  query <- paste("SELECT * FROM", tbl, "LIMIT 10")
  data <- dbGetQuery(mydb, query)
  print(data)
  
  query <- paste("SELECT count(*) FROM", tbl)
  data <- dbGetQuery(mydb, query)
  print(data)
}



query_r <- "
SELECT alcohol_bill,count(*) 
FROM transaction
group by alcohol_bill
"
c_data <- dbGetQuery(mydb, query_r)
print(c_data)




# ---- 4. Disconnect ----
dbDisconnect(mydb)
print("Database connection closed.")





