# Author: Siwen Wu
# Program: DocDB-Wu.R
# Purpose: Implements a document store using folders to organize files
# Date: Jan 21, 2025

# Global variables for folder paths
# docDB is where processed files go, and docTemp is for unprocessed files
rootDir <- "docDB"
intakeDir <- "docTemp"

# Function to set up and check folders
setupDB <- function() {
  # Check if docTemp exists; if not, print error and stop
  if (!dir.exists(intakeDir)) {
    stop(paste("Error: Intake folder", intakeDir, "does not exist. Program aborted."))
  }
  # Check if docDB exists; if not, print error and stop
  if (!dir.exists(rootDir)) {
    stop(paste("Error: Document store folder", rootDir, "does not exist. Program aborted."))
  }
}

# This checks if a file name is valid
# File name needs to have 3 dots, valid dates, and the right extension
checkFile <- function(fileName) {
  parts <- strsplit(fileName, "\\.")[[1]]  # Split by dots
  if (length(parts) != 4) {  # Needs exactly 3 dots
    return(FALSE)
  }
  # Get the dates and make sure they're valid
  firstDay <- as.numeric(parts[2])
  lastDay <- as.numeric(parts[3])
  if (is.na(firstDay) || is.na(lastDay) || lastDay < firstDay) {
    return(FALSE)
  }
  # Check if the file extension is one of the allowed ones
  validExt <- c("xml", "csv", "json")
  if (!(parts[4] %in% validExt)) {
    return(FALSE)
  }
  return(TRUE)  # If all checks passed, the file is valid
}

# This grabs the customer name from the file name (the part before the first dot)
getCustomerName <- function(fileName) {
  strsplit(fileName, "\\.")[[1]][1]
}

# This gets the first day (the part after the first dot)
getFirstDay <- function(fileName) {
  strsplit(fileName, "\\.")[[1]][2]
}

# This grabs the file extension (the last part of the name after the dot)
getExtension <- function(fileName) {
  strsplit(fileName, "\\.")[[1]][4]
}

# This builds the folder path where the file should go
# Example: "docDB/010122/xml"
genDocPath <- function(root, firstDay, ext) {
  file.path(root, firstDay, ext)
}

# Function to move a single file from docTemp to the right place in docDB
storeDoc <- function(intakeFolder, file, docFolder = "docDB") {
  if (!checkFile(file)) {  # Skip if the file is invalid
    return(FALSE)
  }
  
  # Check if the file is empty
  srcFile <- file.path(intakeFolder, file)
  fileSize <- file.info(srcFile)$size
  if (is.na(fileSize) || fileSize == 0) {  # Check if the file is empty
    return(FALSE)
  }
  
  # Extract file details
  firstDay <- getFirstDay(file)
  ext <- getExtension(file)
  customer <- getCustomerName(file)
  
  # Figure out where the file should go
  destPath <- genDocPath(docFolder, firstDay, ext)
  # Make the destination folder if it doesn't exist
  if (!dir.exists(destPath)) {
    dir.create(destPath, recursive = TRUE)
  }
  
  # Copy the file
  srcFile <- file.path(intakeFolder, file)
  destFile <- file.path(destPath, customer)
  if (file.copy(srcFile, destFile) && file.exists(destFile)) {
    # Check if the file sizes are the same
    srcSize <- file.info(srcFile)$size
    destSize <- file.info(destFile)$size
    if (!is.na(srcSize) && srcSize == destSize) {
      file.remove(srcFile)  # Remove the original file
      return(TRUE)
    } else {
      # If sizes don't match, print a warning and do not delete the source file
      print(paste("File size mismatch for:", file))
      return(FALSE)
    }
  }
  return(FALSE)
}

# Loop through all files in docTemp and move them to the right place
storeAllDocs <- function(intakeFolder, rootFolder) {
  files <- list.files(intakeFolder)  # Get all files in docTemp
  successCount <- 0
  failedFiles <- c()
  
  # Go through each file
  for (file in files) {
    if (!storeDoc(intakeFolder, file, rootFolder)) {
      failedFiles <- c(failedFiles, file)  # Add to the list of failed files
    } else {
      successCount <- successCount + 1
    }
  }
  
  # Print results
  print(paste("Successfully processed", successCount, "files"))
  if (length(failedFiles) > 0) {
    print("These files were not processed:")
    print(failedFiles)
  }
}


# Function to reset the document database folder by removing all files and subfolders
resetDB <- function(root) {
  # Check if the root folder exists; if not, do nothing
  if (!dir.exists(root)) {
    return()  # Exit the function silently
  }
  
  # List all items (files and folders) in the root directory
  items <- list.files(root, full.names = TRUE)
  
  # Loop through each item and remove it
  for (item in items) {
    if (dir.exists(item)) {
      unlink(item, recursive = TRUE, force = TRUE)  # Remove directories recursively
    } else {
      file.remove(item)  # Remove files
    }
  }
}


# Main function that runs and tests the program.
main <- function() {
  
  # Step 1: Setup environment
  print("Setting up the document database...")
  setupDB()
  
  # Step 2: Test checkFile function
  print("Testing checkFile function...")
  validFile <- "TestCustomer.010123.020123.xml"
  invalidFile1 <- "TestCustomer.010123.xml"
  invalidFile2 <- "TestCustomer.020123.010123.xml"
  invalidFile3 <- "TestCustomer.010123.020123.txt"
  
  print(checkFile(validFile)) # Expected: TRUE
  print(checkFile(invalidFile1)) # Expected: FALSE
  print(checkFile(invalidFile2)) # Expected: FALSE
  print(checkFile(invalidFile3)) # Expected: FALSE
  
  # Step 3: Test file parsing functions
  print("Testing file parsing functions...")
  print(getCustomerName(validFile)) # Expected: "TestCustomer"
  print(getFirstDay(validFile))    # Expected: "010123"
  print(getExtension(validFile))   # Expected: "xml"
  
  # Step 4: Test path generation function
  print("Testing path generation...")
  print(genDocPath(rootDir, "010123", "xml")) # Expected: "docDB/010123/xml"
  
  # Step 5: Prepare test files
  print("Preparing test files in intake directory...")
  dir.create(intakeDir, showWarnings = FALSE)
  testFiles <- c(validFile, invalidFile1, invalidFile2, invalidFile3)
  for (file in testFiles) {
    writeLines("Test content", file.path(intakeDir, file))
  }
  
  # Step 6: Test storeDoc function
  print("Testing storeDoc function...")
  print(storeDoc(intakeDir, validFile)) # Expected: TRUE
  print(storeDoc(intakeDir, invalidFile1)) # Expected: FALSE
  
  # Step 7: Test storeAllDocs function
  print("Testing storeAllDocs function...")
  storeAllDocs(intakeDir, rootDir)
  
  # Check if the valid file is in the correct location
  expectedPath <- file.path(rootDir, "010123", "xml", "TestCustomer")
  if (file.exists(expectedPath)) {
    print("Valid file successfully stored.")
  } else {
    print("Valid file not stored correctly.")
  }
  
  # Step 8: Test resetDB function
  print("Testing resetDB function...")
  resetDB(rootDir)
  
  # Check if root directory is empty
  if (length(list.files(rootDir)) == 0) {
    print("Document database successfully reset.")
  } else {
    print("Document database reset failed.")
  }
}


# Call the main function
main()


