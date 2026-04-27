############################################################
# Project: Provenance Monitor for Genomic Data
# Filename: create_mongoDB.R
# Description: Imports JSON provenance files into MongoDB
# Author: Jordi Margalef
# Date: 27-04-2026
############################################################

# Retrieve all JSON provenance files from directory
files <- list.files("json_data", full.names = TRUE)

for (f in files) {

  # Safe ingestion to avoid stopping pipeline on malformed JSON
  tryCatch({

    data <- jsonlite::fromJSON(f, simplifyVector = FALSE)

    # Insert parsed provenance document into MongoDB collection
    con$insert(data)

  }, error = function(e) {

    # Log file-level ingestion errors without stopping execution
    print(paste("Error in file:", f))

  })

}