# File Name: configBusinessLogic.PractI.WuS.R
# Author: Siwen Wu
# Date: 2025-03
# Course: CS5200 Practicum I
# Description: This script defines and tests two stored procedures.
# Acknowledgments: I used GPT to help me handle the new inserted id, test logic, some syntax, and debugging.

# Clear all objects from the environment
rm(list = ls())

# Load library
library(RMySQL)


# ---- 1. Database Connection ----
mydb <- dbConnect(
  RMySQL::MySQL(),
  dbname = "cs5200",  
  host = "cs5200-mysql.c9ek446e4076.us-east-2.rds.amazonaws.com",
  port = 3306,
  user = "admin",
  password = "IC2Mz8ciBEpgdOyo810M",
  client.flag = CLIENT_MULTI_STATEMENTS
)


# ---- 2. Stored Procedure: storeVisit ----

# Drop the stored procedure if it already exists to avoid duplication errors
dbExecute(mydb, "DROP PROCEDURE IF EXISTS storeVisit;")

# Create the stored procedure "storeVisit"
dbExecute(mydb, "
CREATE PROCEDURE storeVisit(
  IN p_restaurant_id INT,
  IN p_customer_id INT,
  IN p_server_emp_id INT,
  IN p_visit_date DATE,
  IN p_visit_time TIME,
  IN p_meal_type VARCHAR(20),
  IN p_party_size INT,
  IN p_genders VARCHAR(50),
  IN p_wait_time INT,
  IN p_food_bill DECIMAL(10,2),
  IN p_tip_amount DECIMAL(10,2),
  IN p_discount_applied DECIMAL(10,2),
  IN p_payment_method VARCHAR(50),
  IN p_ordered_alcohol TINYINT,
  IN p_alcohol_bill DECIMAL(10,2)
)
BEGIN
  -- Insert a new Visit record.
  INSERT INTO visit (visit_date, visit_time, meal_type, party_size, genders, wait_time, restaurant_id, customer_id, server_emp_id)
  VALUES (p_visit_date, p_visit_time, p_meal_type, p_party_size, p_genders, p_wait_time, p_restaurant_id, p_customer_id, p_server_emp_id);
  
  -- Retrieve the new VisitID
  SET @new_visit_id = LAST_INSERT_ID();

  -- Insert the corresponding Transaction record.
  INSERT INTO transaction (visit_id, food_bill, tip_amount, discount_applied, payment_method, ordered_alcohol, alcohol_bill)
  VALUES (@new_visit_id, p_food_bill, p_tip_amount, p_discount_applied, p_payment_method, p_ordered_alcohol, p_alcohol_bill);

  -- Return the full inserted data.
  SELECT 
    v.visit_id, v.visit_date, v.visit_time, v.meal_type, v.party_size, v.genders, v.wait_time,
    v.restaurant_id, v.customer_id, v.server_emp_id,
    t.food_bill, t.tip_amount, t.discount_applied, t.payment_method, t.ordered_alcohol, t.alcohol_bill
  FROM visit v
  JOIN transaction t ON v.visit_id = t.visit_id
  WHERE v.visit_id = @new_visit_id;
END;
")


# Test an insert
result_storeVisit <- dbGetQuery(mydb, "
    CALL storeVisit(1, 1, 1843, '2025-03-15', '12:30:00', 'Lunch', 4, 'Mixed', 10, 120.00, 15.00, 0.00, 'Cash', 0, 50.00);
  ")
print("Insert sucessfully")
print(result_storeVisit) 

# Clear all results
while (dbMoreResults(mydb)) {
  dbNextResult(mydb)
}

# Delete the inserted record to maintain the original data
if (nrow(result_storeVisit) > 0 && "visit_id" %in% colnames(result_storeVisit)) {
  visit_id_delete <- result_storeVisit$visit_id
  
  dbExecute(mydb, paste("DELETE FROM transaction WHERE visit_id =", visit_id_delete))
  dbExecute(mydb, paste("DELETE FROM visit WHERE visit_id =", visit_id_delete))
  
  cat("Test record with visit_id", visit_id_delete, "deleted successfully.\n")
} else {
  cat("No record found to delete.\n")
}



# ---- 3. Stored Procedure: storeNewVisit ----

# Drop the stored procedure if it already exists to avoid duplication errors
dbExecute(mydb, "DROP PROCEDURE IF EXISTS storeNewVisit;")

# Create the stored procedure "storeVisit"
dbExecute(mydb, "
  CREATE PROCEDURE storenewvisit(
    IN p_restaurant_name VARCHAR(255),
    IN p_customer_name VARCHAR(255),
    IN p_customer_phone VARCHAR(20),
    IN p_customer_email VARCHAR(255),
    IN p_loyalty_member TINYINT,
    IN p_server_name VARCHAR(255),
    IN p_server_start_date_hired DATE,
    IN p_server_end_date DATE,
    IN p_server_hourly_rate DECIMAL(10,2),
    IN p_server_birth_date DATE,
    IN p_server_tin VARCHAR(20),
    IN p_visit_date DATE,
    IN p_visit_time TIME,
    IN p_meal_type VARCHAR(20),
    IN p_party_size INT,
    IN p_genders VARCHAR(50),
    IN p_wait_time INT,
    IN p_food_bill DECIMAL(10,2),
    IN p_tip_amount DECIMAL(10,2),
    IN p_discount_applied DECIMAL(10,2),
    IN p_payment_method VARCHAR(50),
    IN p_ordered_alcohol TINYINT,
    IN p_alcohol_bill DECIMAL(10,2)
  )
  BEGIN
    DECLARE v_restaurant_id INT;
    DECLARE v_customer_id INT;
    DECLARE v_server_emp_id INT;

    -- Restaurant check
    SELECT restaurant_id INTO v_restaurant_id
      FROM restaurant
      WHERE restaurant_name = p_restaurant_name LIMIT 1;
    IF v_restaurant_id IS NULL THEN
      INSERT INTO restaurant (restaurant_name) VALUES (p_restaurant_name);
      SET v_restaurant_id = LAST_INSERT_ID();
    END IF;

    -- Customer check
    SELECT customer_id INTO v_customer_id
      FROM customer
      WHERE customer_name = p_customer_name LIMIT 1;
    IF v_customer_id IS NULL THEN
      INSERT INTO customer (customer_name, customer_phone, customer_email, loyalty_member)
      VALUES (p_customer_name, p_customer_phone, p_customer_email, p_loyalty_member);
      SET v_customer_id = LAST_INSERT_ID();
    END IF;

    -- Server check (ServerEmpID is auto-increment now)
    SELECT server_emp_id INTO v_server_emp_id
      FROM servertable
      WHERE server_name = p_server_name LIMIT 1;
    IF v_server_emp_id IS NULL THEN
      INSERT INTO servertable (server_name, start_date_hired, end_date_hired, hourly_rate, server_birth_date, server_tin)
      VALUES (p_server_name, p_server_start_date_hired, p_server_end_date, p_server_hourly_rate, p_server_birth_date, p_server_tin);
      SET v_server_emp_id = LAST_INSERT_ID();
    END IF;

    -- Insert Visit record
    INSERT INTO visit (visit_date, visit_time, meal_type, party_size, genders, wait_time, restaurant_id, customer_id, server_emp_id)
    VALUES (p_visit_date, p_visit_time, p_meal_type, p_party_size, p_genders, p_wait_time, v_restaurant_id, v_customer_id, v_server_emp_id);
    SET @new_visit_id = LAST_INSERT_ID();

    -- Insert Transaction record
    INSERT INTO transaction (visit_id, food_bill, tip_amount, discount_applied, payment_method, ordered_alcohol, alcohol_bill)
    VALUES (@new_visit_id, p_food_bill, p_tip_amount, p_discount_applied, p_payment_method, p_ordered_alcohol, p_alcohol_bill);

    -- Return the full inserted data
    SELECT
      v.visit_id, v.visit_date, v.visit_time, v.meal_type, v.party_size, v.genders, v.wait_time,
      r.restaurant_id, r.restaurant_name,
      c.customer_id, c.customer_name, c.customer_phone, c.customer_email, c.loyalty_member,
      s.server_emp_id, s.server_name, s.start_date_hired, s.end_date_hired, s.hourly_rate, s.server_birth_date, s.server_tin,
      t.food_bill, t.tip_amount, t.discount_applied, t.payment_method, t.ordered_alcohol, t.alcohol_bill
    FROM visit v
    JOIN restaurant r ON v.restaurant_id = r.restaurant_id
    JOIN customer c ON v.customer_id = c.customer_id
    JOIN servertable s ON v.server_emp_id = s.server_emp_id
    JOIN transaction t ON v.visit_id = t.visit_id
    WHERE v.visit_id = @new_visit_id;
  END
")

# Test an insert to storeNewVisit
result_storeNewVisit <- dbGetQuery(mydb, "
  CALL storeNewVisit(
    'New Restaurant', 'New Customer', '555-1234567', 'newcustomer@example.com', 1,
    'New Server', '2025-01-01', '2025-12-31', 20.00, '1990-05-15', 'TIN123456',
    '2025-03-16', '18:45:00', 'Dinner', 3, 'Female', 5,
    80.00, 10.00, 5.00, 'Credit Card', 1, 30.00
  );
")
print("Insert sucessfully")
print(result_storeNewVisit) 

# Clear all results
while (dbMoreResults(mydb)) {
  dbNextResult(mydb)
}


# Delete the test record and related data
# Disable foreign key checks
dbExecute(mydb, "SET FOREIGN_KEY_CHECKS = 0;")

if (nrow(result_storeNewVisit) > 0)  {
  visit_id_delete <- result_storeNewVisit$visit_id

  # Get restaurant_id, customer_id, server_emp_id from the visit table
  visitData <- dbGetQuery(mydb, paste("SELECT restaurant_id, customer_id, server_emp_id FROM visit WHERE visit_id =", visit_id_delete))

  # Delete from tables
  dbExecute(mydb, paste("DELETE FROM transaction WHERE visit_id =", visit_id_delete))
  dbExecute(mydb, paste("DELETE FROM visit WHERE visit_id =", visit_id_delete))
  dbExecute(mydb, paste("DELETE FROM servertable WHERE server_emp_id =", visitData$server_emp_id, "AND server_name = 'New Server'"))
  dbExecute(mydb, paste("DELETE FROM customer WHERE customer_id =", visitData$customer_id, "AND customer_name = 'New Customer'"))
  dbExecute(mydb, paste("DELETE FROM restaurant WHERE restaurant_id =", visitData$restaurant_id, "AND restaurant_name = 'New Restaurant'"))

  print(paste("Test record with VisitID", visit_id_delete, "and related data deleted successfully."))
}

# Re-enable foreign key checks
dbExecute(mydb, "SET FOREIGN_KEY_CHECKS = 1;")


# Disconnect from the database
dbDisconnect(mydb)
print('Business logic procedures created and tested successfully!')