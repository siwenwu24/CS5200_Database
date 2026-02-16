library(DBI)
library(RSQLite)

film_conn <- dbConnect(SQLite(), "film-sales.db")
music_conn <- dbConnect(SQLite(), "music-sales.db")

# ① film 部分：按年份和国家聚合 revenue
film_query <- "
SELECT 
  strftime('%Y', p.payment_date) AS year,
  co.country AS country,
  SUM(p.amount) AS revenue,
  'film' AS source
FROM payment p
JOIN customer c ON p.customer_id = c.customer_id
JOIN address a ON c.address_id = a.address_id
JOIN city ci ON a.city_id = ci.city_id
JOIN country co ON ci.country_id = co.country_id
WHERE country = 'India'
GROUP BY year, co.country
"
film_data <- dbGetQuery(film_conn, film_query)

# ② music 部分：按年份和国家聚合 revenue
music_query <- "
SELECT 
  strftime('%Y', i.InvoiceDate) AS year,
  i.BillingCountry AS country,
  SUM(ii.UnitPrice * ii.Quantity) AS revenue,
  'music' AS source
FROM invoice_items ii
JOIN invoices i ON ii.InvoiceId = i.InvoiceId
WHERE country = 'India'
GROUP BY year, i.BillingCountry
"
music_data <- dbGetQuery(music_conn, music_query)

# 合并两个来源
combined_data <- rbind(film_data, music_data)

# 按国家和年份聚合总收入
total_combined <- aggregate(revenue ~ year + country, data = combined_data, sum)
total_combined <- total_combined[order(total_combined$year, -total_combined$revenue), ]

# 打印结果
cat("📊 Film + Music 每年每国销售总收入:\n")
print(head(total_combined, 100))  # 可根据需要调整行数




film_sql <- "
SELECT 
  strftime('%Y', p.payment_date) AS year,
  co.country,
  ROUND(SUM(p.amount), 2) AS revenue
FROM payment p
JOIN customer c ON p.customer_id = c.customer_id
JOIN rental r ON p.rental_id = r.rental_id
JOIN inventory i ON r.inventory_id = i.inventory_id
JOIN film f ON i.film_id = f.film_id
JOIN address a ON c.address_id = a.address_id
JOIN city ci ON a.city_id = ci.city_id
JOIN country co ON ci.country_id = co.country_id
WHERE co.country = 'India'
GROUP BY year, co.country
ORDER BY year, co.country;
"
film_sales <- dbGetQuery(film_conn, film_sql)
print(film_sales) 


music_sql <- "
SELECT 
strftime('%Y', InvoiceDate) AS year,
BillingCountry AS country,
ROUND(SUM(Total), 2) AS revenue,
'music' AS sale_type
FROM invoices
WHERE BillingCountry = 'India' 
GROUP BY year, country
ORDER BY year, country;
"
music_sales <- dbGetQuery(music_conn, music_sql)
print(music_sales)




film_cos <- "
SELECT 
count(distinct  customer_id) as num
FROM customer 
"
film_cosnum <- dbGetQuery(film_conn, film_cos)
print(film_cosnum)


music_cos <- "
SELECT 
count(distinct  CustomerId) as num
FROM customers
"
music_cosnum <- dbGetQuery(music_conn, music_cos)
print(music_cosnum)



film_sql <- "
SELECT 
sum(amount) as amount
,STRFTIME('%Y', payment_date) AS year
FROM payment
GROUP BY STRFTIME('%Y', payment_date)
"
film_reven <- dbGetQuery(film_conn, film_sql)
print(film_reven)


film_sql <- "
SELECT 
count(payment_id)
FROM payment
"
film_reven <- dbGetQuery(film_conn, film_sql)
print(film_reven)



dbDisconnect(film_conn)
dbDisconnect(music_conn)
