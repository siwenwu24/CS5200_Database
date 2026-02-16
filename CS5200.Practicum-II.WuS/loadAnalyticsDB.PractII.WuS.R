# File: loadAnalyticsDB.PractII.WuS.R
# Author: Siwen Wu
# Date: 2025-04
# Description: Load data into created tables from film and music SQLite DBs


# ========== 1.Load Libraries ==========
library(DBI)
library(RMySQL)
library(RSQLite)

# ========== 2.Connect to MySQL ==========
mysql_conn <- dbConnect(
  RMySQL::MySQL(),
  dbname = "cs5200",
  host = "cs5200-mysql.c9ek446e4076.us-east-2.rds.amazonaws.com",
  port = 3306,
  user = "admin",
  password = "IC2Mz8ciBEpgdOyo810M"
)
print("Connect succesfully!")


# ========== 3.Connect to both SQLite databases ==========
film_conn <- dbConnect(SQLite(), "film-sales.db")
music_conn <- dbConnect(SQLite(), "music-sales.db")


# ========== 4.Clear table ==========
dbExecute(mysql_conn, "SET FOREIGN_KEY_CHECKS = 0;") 
dbExecute(mysql_conn, "TRUNCATE TABLE fact_sales;")
dbExecute(mysql_conn, "TRUNCATE TABLE dim_customer;")
dbExecute(mysql_conn, "TRUNCATE TABLE dim_product;")
dbExecute(mysql_conn, "SET FOREIGN_KEY_CHECKS = 1;") 



# ==========5.Load and insert dim_product ==========
# Step 1: Extract product data from film
film_query <- "
  SELECT
    f.film_id AS product_id,
    f.title AS product_name,
    'film' AS product_medium,
    c.name AS product_category,
    f.length AS duration
  FROM film f
  JOIN film_category fc ON f.film_id = fc.film_id
  JOIN category c ON fc.category_id = c.category_id
"
film_data <- dbGetQuery(film_conn, film_query)
cat(sprintf("film_data rows: %d\n", nrow(film_data)))

# Step 2: Extract product data from music
music_query <- "
  SELECT
    t.TrackId + 10000 AS product_id,         -- avoid conflict
    t.Name AS product_name,
    'music' AS product_medium,
    g.Name AS product_category,
    ROUND(t.Milliseconds / 60000.0) AS duration
  FROM tracks t
  JOIN genres g ON t.GenreId = g.GenreId
"
music_data <- dbGetQuery(music_conn, music_query)
cat(sprintf("music_data rows: %d\n", nrow(music_data)))
 
# Step 3: Merge the datasets 
product_data <- rbind(film_data, music_data)

# Step 3: Insert into MySQL
success_count <- 0
batch_size <- 500
n <- nrow(product_data)

for (i in seq(1, n, by = batch_size)) {
  batch <- product_data[i:min(i+batch_size-1, n), ]
  values <- apply(batch, 1, function(row) {
    sprintf("(%d, '%s', '%s', '%s', %d)",
            as.integer(row["product_id"]),
            gsub("'", "''", row["product_name"]),
            row["product_medium"],
            gsub("'", "''", row["product_category"]),
            as.integer(row["duration"]))
  })
  sql <- paste0("INSERT INTO dim_product (product_id, product_name, product_medium, product_category, duration) VALUES ",
                paste(values, collapse = ", "), ";")
  
  tryCatch({
    dbExecute(mysql_conn, sql)
    success_count <- success_count + nrow(batch)
    cat(sprintf("Inserted rows %d to %d\n", i, min(i + batch_size - 1, n)))
  }, error = function(e) {
    cat(sprintf("Error at batch %d to %d: %s\n", i, min(i + batch_size - 1, n), e$message))
  })
}

cat(sprintf("🔚 Inserted total of %d rows into dim_product\n", success_count))


# Step 5: Optional test
cat("\n Check data of dim_product:\n")
sample <- dbGetQuery(mysql_conn, "SELECT count(*) as count ,product_medium, product_category 
                                  FROM dim_product 
                                  GROUP by product_medium, product_category;")
print(sample)


# ==========5.Load and insert dim_customer ==========
# Step 1: Extract customer data from film
film_sql <- "
  SELECT 
    cu.customer_id,
    cu.first_name,
    cu.last_name,
    cu.email,
    a.phone,
    co.country,
    ci.city,
    a.postal_code,
    a.address,
    'film' AS type
  FROM customer cu
  JOIN address a ON cu.address_id = a.address_id
  JOIN city ci ON a.city_id = ci.city_id
  JOIN country co ON ci.country_id = co.country_id;
"
film_customers <- dbGetQuery(film_conn, film_sql)
cat(sprintf("film_customers: %d rows\n", nrow(film_customers)))

# Step 2: Extract customer data from music
music_sql <- "
  SELECT 
    CustomerId + 10000 AS customer_id,  --avoid conflict
    FirstName AS first_name,
    LastName AS last_name,
    Email AS email,
    Phone AS phone,
    Country AS country,
    City AS city,
    PostalCode AS postal_code,
    Address AS address,
    'music' AS type
  FROM customers;
"
music_customers <- dbGetQuery(music_conn, music_sql)
cat(sprintf("music_customers: %d rows\n", nrow(music_customers)))

# Step 3: Merge the datasets
customer_data <- rbind(film_customers, music_customers)

# Step 4: Insert into dim_customer
batch_size <- 500
n <- nrow(customer_data)
success <- 0

for (i in seq(1, n, by = batch_size)) {
  batch <- customer_data[i:min(i + batch_size - 1, n), ]
  
  values <- apply(batch, 1, function(row) {
    sprintf("(%d, '%s', '%s', '%s', '%s', '%s', '%s', '%s', '%s', '%s')",
            as.integer(row["customer_id"]),
            gsub("'", "''", row["first_name"]),
            gsub("'", "''", row["last_name"]),
            gsub("'", "''", row["email"]),
            gsub("'", "''", row["phone"]),
            gsub("'", "''", row["country"]),
            gsub("'", "''", row["city"]),
            gsub("'", "''", row["postal_code"]),
            gsub("'", "''", row["address"]),
            row["type"])
  })
  
  sql <- paste0(
    "INSERT INTO dim_customer (customer_id, first_name, last_name, email, phone, country, city, postal_code, address, type) VALUES ",
    paste(values, collapse = ", "), ";"
  )
  
  tryCatch({
    dbExecute(mysql_conn, sql)
    success <- success + nrow(batch)
    cat(sprintf("Inserted %d rows so far...\n", success))
  }, error = function(e) {
    cat(sprintf("Error at batch starting row %d: %s\n", i, e$message))
  })
}

cat(sprintf("Inserted %d lines of row data into dim_customer\n", success))

# Step 5: Optional test
cat("\n First 5 lines of dim_customer:\n")
sample <- dbGetQuery(mysql_conn, "SELECT country,count(customer_id) as num
                                  FROM dim_customer
                                  GROUP BY country
                                  ORDER BY num desc;")
print(sample)


sample <- dbGetQuery(mysql_conn, "SELECT count(distinct customer_id) as total_num
                                  FROM dim_customer;")
print(sample)



# ==========6. Load and Insert fact_sales ==========
# Step 1: Extract sales data from film
film_query <- "
  SELECT
    p.payment_id AS source_sale_id,
    COALESCE(f.film_id, -1) AS product_id,
    c.customer_id,
    DATE(p.payment_date) AS sale_date,
    1 AS units,
    p.amount AS revenue,
    'film' AS sale_type
  FROM payment p
  JOIN customer c ON p.customer_id = c.customer_id
  LEFT JOIN rental r ON p.rental_id = r.rental_id
  LEFT JOIN inventory i ON r.inventory_id = i.inventory_id
  LEFT JOIN film f ON i.film_id = f.film_id;
"
film_data <- dbGetQuery(film_conn, film_query)
cat(sprintf("film_sales: %d rows\n", nrow(film_data)))

# Step 2: Extract sales data from music
music_query <- "
  SELECT
    ii.InvoiceLineId AS source_sale_id,
    t.TrackId + 10000 AS product_id,
    i.CustomerId + 10000 AS customer_id,
    DATE(i.InvoiceDate) AS sale_date,
    ii.Quantity AS units,
    ii.UnitPrice * ii.Quantity AS revenue,
    'music' AS sale_type
  FROM invoice_items ii
  JOIN invoices i ON ii.InvoiceId = i.InvoiceId
  JOIN tracks t ON ii.TrackId = t.TrackId;
"
music_data <- dbGetQuery(music_conn, music_query)
cat(sprintf("music_sales: %d rows\n", nrow(music_data)))

# Step 3: Merge and enrich with year/month/quarter
sales_data <- rbind(film_data, music_data)
sales_data$year <- as.integer(format(as.Date(sales_data$sale_date), "%Y"))
sales_data$month <- as.integer(format(as.Date(sales_data$sale_date), "%m"))
sales_data$quarter <- ceiling(sales_data$month / 3)

# Step 4: Insert into fact_sales with full schema
batch_size <- 500
n <- nrow(sales_data)
success <- 0

for (i in seq(1, n, by = batch_size)) {
  batch <- sales_data[i:min(i + batch_size - 1, n), ]
  
  values <- apply(batch, 1, function(row) {
    row <- as.list(row)
    sprintf("(%d, '%s', %d, %d, '%s', %d, %d, %d, %d, %.5f)",
            as.integer(row$source_sale_id),
            row$sale_type,
            as.integer(row$product_id),
            as.integer(row$customer_id),
            row$sale_date,
            as.integer(row$year),
            as.integer(row$month),
            as.integer(row$quarter),
            as.integer(row$units),
            as.numeric(row$revenue)
    )
  })
  
  sql <- paste0(
    "INSERT INTO fact_sales (source_sale_id, sale_type, product_id, customer_id, sale_date, year, month, quarter, units, revenue) VALUES ",
    paste(values, collapse = ", "), ";"
  )
  
  tryCatch({
    dbExecute(mysql_conn, sql)
    success <- success + nrow(batch)
    cat(sprintf("Inserted %d rows so far...\n", success))
  }, error = function(e) {
    cat(sprintf("Error at batch starting row %d: %s\n", i, e$message))
  })
}

cat(sprintf("Finished: Inserted %d rows into fact_sales\n", success))

# Step 5: Data Check
sample <- dbGetQuery(mysql_conn, "
  SELECT year, c.country, SUM(f.revenue) AS total_revenue
  FROM fact_sales f
  JOIN dim_customer c ON f.customer_id = c.customer_id
  WHERE c.country = 'India'
  GROUP BY year, c.country
  ORDER BY year DESC;")
print(sample)



# ========== Disconnect ==========
dbDisconnect(film_conn)
dbDisconnect(music_conn)
dbDisconnect(mysql_conn)