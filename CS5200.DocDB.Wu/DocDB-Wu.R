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
  # Try performing storeAllDocs without setting up directories first
  tryCatch({
    storeAllDocs(intakeDir, rootDir)
  }, error = function(e) {
    print("Missing directory error caught (as expected):")
    print(e)
    
    # Setup the document store and intake folders to proceed testing
    print("Setting up missing directories...")
    setupDB()
  })
  
  # Add test files to the intake folder
  
  # Invalid & edge cases:
  # Files that are named correctly but empty
  validFile1 <- "ValidClient.010123.020123.xml"
  validFile2 <- "AnotherClient.030123.040123.csv"
  # Files that are named incorrectly
  invalidFile1 <- "InvalidFile.xml"  # Invalid: Missing required parts
  invalidFile2 <- "Invalid..010123.020123.csv"  # Invalid: Extra dot before firstDay
  invalidFile3 <- "InvalidFile.010123.csv"  # Invalid: Missing end date
  invalidFile4 <- "InvalidFile.010123.020123.txt"  # Invalid: Unsupported extension
  invalidFile5 <- "TestClient.020123.010123.xml"  # Invalid: End date before start date
  invalidFile6 <- ".010123.020123.xml"  # Invalid: Missing client name
  invalidFile7 <- "ExtraDots.ClientName.010123.020123.csv"  # Invalid: Too many dots
  
  # Valid Cases:
  nonEmptyFile1 <- "ValidClient.050123.060123.json"  # Non-empty valid file
  nonEmptyFile2 <- "AnotherClient.070123.080123.xml"  # Another non-empty valid file
  
  # Simulate adding files to the intake folder
  
  # Create valid named empty files
  file.create(file.path(intakeDir, validFile1))
  file.create(file.path(intakeDir, validFile2))
  
  # Create invalid named files
  file.create(file.path(intakeDir, invalidFile1))
  file.create(file.path(intakeDir, invalidFile2))
  file.create(file.path(intakeDir, invalidFile3))
  file.create(file.path(intakeDir, invalidFile4))
  file.create(file.path(intakeDir, invalidFile5))
  file.create(file.path(intakeDir, invalidFile6))
  file.create(file.path(intakeDir, invalidFile7))
  
  # Create non-empty valid files
  writeLines("Test Content", file.path(intakeDir, nonEmptyFile1))
  writeLines("Test Content", file.path(intakeDir, nonEmptyFile2))
  
  print("Initial files in the intake folder:")
  print(list.files(intakeDir))
  
  # Process all files from the intake folder to the document store
  storeAllDocs(intakeDir, rootDir)
  
  # Print the results in both folders after processing
  print("Files remaining in the intake folder (invalid named or empty files):")
  print(list.files(intakeDir))
  
  print("Files in the document store after processing (valid files):")
  print(list.files(rootDir, recursive = TRUE))
  
  # Reset the document store and check if it's empty
  resetDB(rootDir)
  
  if (length(list.files(rootDir, recursive = TRUE)) == 0) {
    print("Document store is successfully emptied.")
  } else {
    print("Document store reset fails.")
  }
}

# Call the main function
main()


