# Author: Siwen Wu
# Date: 2025-02-10
# CS5200 - ASSIGNMENT 05.1: Implement a Relational Database

# Load necessary libraries
library(DBI)
library(RSQLite)

# Set database name
db_filename <- "lessonDB-WuS.sqlitedb"

# Connect to SQLite
dbcon <- dbConnect(SQLite(), dbname = db_filename)

# Turn off foreign key constraints
dbExecute(dbcon, "PRAGMA foreign_keys = OFF")

# Drop tables if they already exist
dbExecute(dbcon, "DROP TABLE IF EXISTS Author;")
dbExecute(dbcon, "DROP TABLE IF EXISTS Module;")
dbExecute(dbcon, "DROP TABLE IF EXISTS Module_Author;")
dbExecute(dbcon, "DROP TABLE IF EXISTS Prerequisite;")



# ====== Create Tables ======

# Create Author table
dbExecute(dbcon, "
  CREATE TABLE Author (
    aid TEXT PRIMARY KEY,                -- Unique author ID
    name TEXT NOT NULL,                   -- Author name
    perDiemRate NUMBER NOT NULL,          -- Daily rate
    experience TEXT CHECK (experience IN ('beginner', 'intermediate', 'advanced')) DEFAULT 'beginner'
    -- Experience level, defaults to 'beginner'
  );
")

# Create Module table
dbExecute(dbcon, "
  CREATE TABLE Module (
    subject TEXT NOT NULL,                -- Module subject (e.g., 'PROG', 'DB')
    number INTEGER NOT NULL,              -- Module number (e.g., 101, 201)
    title TEXT NOT NULL,                  -- Module title
    PRIMARY KEY (subject, number)         -- Composite key (subject + number)
  );
")

# Create Module_Author table
dbExecute(dbcon, "
  CREATE TABLE Module_Author (
    aid TEXT NOT NULL,                    -- Author ID
    subject TEXT NOT NULL,                -- Module subject
    number INTEGER NOT NULL,              -- Module number
    PRIMARY KEY (aid, subject, number),
    FOREIGN KEY (aid) REFERENCES Author(aid) ON DELETE CASCADE,
    FOREIGN KEY (subject, number) REFERENCES Module(subject, number) ON DELETE CASCADE
  );
")

# Create Prerequisite table
dbExecute(dbcon, "
  CREATE TABLE Prerequisite (
    subject TEXT NOT NULL,                -- Main module subject
    number INTEGER NOT NULL,              -- Main module number
    prereq_subject TEXT NOT NULL,         -- Prerequisite subject
    prereq_number INTEGER NOT NULL,       -- Prerequisite number
    PRIMARY KEY (subject, number, prereq_subject, prereq_number),
    FOREIGN KEY (subject, number) REFERENCES Module(subject, number) ON DELETE CASCADE,
    FOREIGN KEY (prereq_subject, prereq_number) REFERENCES Module(subject, number) ON DELETE CASCADE
  );
")


# Turn foreign key constraints back on
dbExecute(dbcon, "PRAGMA foreign_keys = ON")


# ====== Insert test data ======

# Insert data into Author table
dbExecute(dbcon, "
  INSERT INTO Author (aid, name, perDiemRate, experience) VALUES
  ('A001', 'Stella Wang', 550, 'beginner'),
  ('A002', 'Leon Li', 750, 'intermediate'),
  ('A003', 'Soso Li', 850, 'advanced'),
  ('A004', 'Cindy Yang', 620, 'intermediate');
")

# Insert data into Module table
dbExecute(dbcon, "
  INSERT INTO Module (subject, number, title) VALUES
  ('CS', 101, 'Intro to Computer Science'),
  ('CS', 201, 'Data Structures and Algorithm'),
  ('DB', 301, 'Database Management'),
  ('AI', 401, 'Machine Learning');
")

# Insert data into Prerequisite table
dbExecute(dbcon, "
  INSERT INTO Prerequisite (subject, number, prereq_subject, prereq_number) VALUES
  ('CS', 201, 'CS', 101), 
  ('DB', 301, 'CS', 101),  
  ('DB', 301, 'CS', 201),  
  ('AI', 401, 'CS', 201), 
  ('AI', 401, 'DB', 301);
")

# Insert data into Module_Author table (Many-to-Many Relationship)
dbExecute(dbcon, "
  INSERT INTO Module_Author (aid, subject, number) VALUES
  ('A001', 'CS', 101),  
  ('A002', 'CS', 201),  
  ('A003', 'DB', 301),  
  ('A002', 'DB', 301),
  ('A003', 'AI', 401),
  ('A004', 'AI', 401), 
  ('A004', 'CS', 101), 
  ('A001', 'DB', 301); 
")



# ====== Print to verify inserted data ======

print("====== Authors Table ======")
print(dbGetQuery(dbcon, "SELECT * FROM Author;"))

print("====== Modules Table ======")
print(dbGetQuery(dbcon, "SELECT * FROM Module;"))

print("====== Prerequisites Table ======")
print(dbGetQuery(dbcon, "SELECT * FROM Prerequisite;"))

print("====== Module_Author Table ======")
print(dbGetQuery(dbcon, "SELECT * FROM Module_Author;"))

# Disconnect from the database
dbDisconnect(dbcon)

print("All tables are successfully created.")
