# Load necessary libraries
library(DBI)
library(RSQLite)

# Connect to the SQLite database
con <- dbConnect(RSQLite::SQLite(), dbname = "OrdersDB.sqlitedb.db")

# Task1: Alter the Employees table to add a new column "TotalSold"

# Check if the "TotalSold" column already exists in the Employees table
check_column <- dbGetQuery(con, "PRAGMA table_info(Employees);")

# If "TotalSold" does not exist, add the column
if (!"TotalSold" %in% check_column$name) {
  alter_query <- "ALTER TABLE Employees ADD COLUMN TotalSold NUMERIC DEFAULT 0.0;"
  dbExecute(con, alter_query)
  cat("TotalSold column has been added.\n")
} else {
  cat("TotalSold column already exists. Skipping the addition.\n")
}

# Task2: Create an update statement to calculate total revenue per employee
update_totalsold_query <- "
UPDATE Employees
SET TotalSold = (
  SELECT COALESCE(SUM(od.Quantity * p.Price), 0)
  FROM Orders o
  JOIN OrderDetails od ON o.OrderID = od.OrderID
  JOIN Products p ON od.ProductID = p.ProductID
  WHERE o.EmployeeID = Employees.EmployeeID
);"
dbExecute(con, update_totalsold_query)

# Task3: Create an "AFTER INSERT" trigger to recalculate TotalSold whenever a new order detail is added
after_insert_trigger <- "
CREATE TRIGGER AfterInsertOrderDetail
AFTER INSERT ON OrderDetails
FOR EACH ROW
BEGIN
  UPDATE Employees
  SET TotalSold = (
    SELECT COALESCE(SUM(od.Quantity * p.Price), 0)
    FROM Orders o
    JOIN OrderDetails od ON o.OrderID = od.OrderID
    JOIN Products p ON od.ProductID = p.ProductID
    WHERE o.EmployeeID = Employees.EmployeeID
  )
  WHERE EmployeeID = (
    SELECT EmployeeID FROM Orders WHERE OrderID = NEW.OrderID
  );
END;
"
dbExecute(con, after_insert_trigger)

# Task4: Create an "AFTER UPDATE" trigger to recalculate TotalSold when an order detail is updated
after_update_trigger <- "
CREATE TRIGGER AfterUpdateOrderDetail
AFTER UPDATE ON OrderDetails
FOR EACH ROW
BEGIN
  UPDATE Employees
  SET TotalSold = (
    SELECT COALESCE(SUM(od.Quantity * p.Price), 0)
    FROM Orders o
    JOIN OrderDetails od ON o.OrderID = od.OrderID
    JOIN Products p ON od.ProductID = p.ProductID
    WHERE o.EmployeeID = Employees.EmployeeID
  )
  WHERE EmployeeID = (
    SELECT EmployeeID FROM Orders WHERE OrderID = NEW.OrderID
  );
END;
"
dbExecute(con, after_update_trigger)

# Task5: Create an "AFTER DELETE" trigger to recalculate TotalSold when an order detail is deleted
after_delete_trigger <- "
CREATE TRIGGER AfterDeleteOrderDetail
AFTER DELETE ON OrderDetails
FOR EACH ROW
BEGIN
  UPDATE Employees
  SET TotalSold = (
    SELECT COALESCE(SUM(od.Quantity * p.Price), 0)
    FROM Orders o
    JOIN OrderDetails od ON o.OrderID = od.OrderID
    JOIN Products p ON od.ProductID = p.ProductID
    WHERE o.EmployeeID = Employees.EmployeeID
  )
  WHERE EmployeeID = (
    SELECT EmployeeID FROM Orders WHERE OrderID = OLD.OrderID
  );
END;
"
dbExecute(con, after_delete_trigger)

# Task6: Demonstration of the triggers

# Ensure a test order exists in the Orders table
insert_test_order_in_orders <- "
INSERT OR IGNORE INTO Orders (OrderID, CustomerID, EmployeeID, ShipperID, OrderDate)
VALUES (1, 1, 1, 1, '2024-01-01');
"
dbExecute(con, insert_test_order_in_orders)

# Ensure a test product exists in the Products table
insert_test_product <- "
INSERT OR IGNORE INTO Products (ProductID, ProductName, SupplierID, CategoryID, Unit, Price)
VALUES (1, 'Test Product', 1, 1, 'Box', 10.50);
"
dbExecute(con, insert_test_product)

# Insert a test order detail
insert_test_order_detail <- "
INSERT INTO OrderDetails (OrderID, ProductID, Quantity)
VALUES (1, 1, 5);
"
dbExecute(con, insert_test_order_detail)

# Query the Employees, Orders, and OrderDetails tables after insert
cat("\nAfter inserting test order detail:\n")
print(dbGetQuery(con, "SELECT * FROM Employees"))
print(dbGetQuery(con, "SELECT * FROM Orders WHERE OrderID = 1"))
print(dbGetQuery(con, "SELECT * FROM OrderDetails WHERE OrderID = 1"))

# Update the same test order
update_test_order <- "
UPDATE OrderDetails
SET Quantity = 10
WHERE OrderID = 1 AND ProductID = 1;
"
dbExecute(con, update_test_order)

# Query the Employees, Orders, and OrderDetails tables after update
cat("\nAfter updating test order detail:\n")
print(dbGetQuery(con, "SELECT * FROM Employees"))
print(dbGetQuery(con, "SELECT * FROM OrderDetails WHERE OrderID = 1"))

# Delete the test order
delete_test_order <- "
DELETE FROM OrderDetails
WHERE OrderID = 1 AND ProductID = 1;
"
dbExecute(con, delete_test_order)

# Query the Employees, Orders, and OrderDetails tables after delete
cat("\nAfter deleting test order detail:\n")
print(dbGetQuery(con, "SELECT * FROM Employees"))
print(dbGetQuery(con, "SELECT * FROM OrderDetails WHERE OrderID = 1"))

# Check if triggers exist
cat("\nChecking triggers:\n")
print(dbGetQuery(con, "SELECT name FROM sqlite_master WHERE type='trigger'"))

# Close the connection
dbDisconnect(con)