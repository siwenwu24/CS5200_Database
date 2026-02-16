import sqlite3

# Connect to the SQLite database
db_path = "OrdersDB.sqlitedb.db"
try:
    conn = sqlite3.connect(db_path)
    cursor = conn.cursor()
    print("Connected to the database.")
except sqlite3.Error as e:
    print(f"Database connection failed: {e}")
    exit()



# Query 1: Get the name, contact name, and country of all suppliers, sorted by supplier name
query1 = """
SELECT SupplierName
      ,ContactName
      ,Country
FROM Suppliers
ORDER BY SupplierName;
"""
cursor.execute(query1)
suppliers = cursor.fetchall()

print("\nQ1: Supplier Information:")
for supplier in suppliers:
    print(supplier)



# Query 2: Count the total number of different products offered by each supplier
query2 = """
SELECT a.SupplierName 
      ,COALESCE(COUNT(DISTINCT b.ProductID), 0) AS ProductCount
FROM Suppliers a
LEFT JOIN Products b ON a.SupplierID = b.SupplierID
GROUP BY a.SupplierName;
"""
cursor.execute(query2)
products_per_supplier = cursor.fetchall()

print("\nQ2: Products per Supplier:")
for row in products_per_supplier:
    print(row)



# Query 3: Find countries with more than 10 suppliers
query3 = """
SELECT Country
      ,COUNT(DISTINCT SupplierID) AS SupplierCount
FROM Suppliers
GROUP BY Country
HAVING COUNT(DISTINCT SupplierID) > 10;
"""
cursor.execute(query3)
countries_with_suppliers = cursor.fetchall()

print("\nQ3: Countries with More than 10 Suppliers:")
for row in countries_with_suppliers:
    print(row)



# Close the database connection
cursor.close()
conn.close()
print("\nDatabase connection closed.")
