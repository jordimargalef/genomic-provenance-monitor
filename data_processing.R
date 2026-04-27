############################################################
# Project: Provenance Monitor for Genomic Data
# Filename: data_processing.R
# Description: Processes MongoDB provenance data for analysis
# Author: Jordi Margalef
# Date: 27-04-2026
############################################################

library(mongolite)

# MongoDB connection to provenance collection
con <- mongo(
  collection = "provenance",
  db = "bioinfo_db",
  url = "mongodb://localhost:27017"
)

add_duration <- function(df) {

  # Convert ISO timestamps to POSIXct for time calculations
  start <- as.POSIXct(sapply(df$startTime, `[[`, 1),
                    format="%Y-%m-%dT%H:%M:%SZ", tz="UTC")

  end   <- as.POSIXct(sapply(df$endTime, `[[`, 1),
                    format="%Y-%m-%dT%H:%M:%SZ", tz="UTC")

  # Compute execution duration in minutes (key performance metric)
  df$duration_min <- as.numeric(difftime(end, start, units="mins"))

  return(df)
}

get_sha_status <- function(gen_list) {

  if (is.data.frame(gen_list)) {

    idx <- which(gen_list$label == "Verificació SHA256")

    if (length(idx) == 0) return(NA)

    value <- gen_list$value[idx][[1]]

    # Normalize integrity result into categorical status
    if (grepl("OK", value)) return("OK")
    if (grepl("FAIL", value)) return("FAIL")

  }

  return(NA)
}

get_seqfu_status <- function(gen_list) {

  if (is.data.frame(gen_list)) {

    idx <- which(gen_list$label == "Verificació Seqfu")

    if (length(idx) == 0) return(NA)

    value <- gen_list$value[idx][[1]]

    # Extract validation outcome from Seqfu QC check
    if (grepl("OK", value)) return("OK")
    if (grepl("WARNING", value)) return("WARNING")
  }

  return(NA)
}

get_fastq_size <- function(gen_list) {

  if (is.data.frame(gen_list)) {

    idx <- which(gen_list$label == "FASTQ Files")

    if (length(idx) == 0) return(NA)

    # Extract raw size in bytes from nested JSON structure
    return(gen_list$totalSizeBytes[idx][[1]])
  }

  return(NA)
}

# Retrieve full provenance dataset from MongoDB
data_raw <- con$find()

# Compute execution time per activity
data_raw <- add_duration(data_raw)

# Flatten execution node structure (nested JSON field)
data_raw$executionNode <- sapply(data_raw$executionNode, `[[`, 1)

# Extract quality control and metadata features
data_raw$sha_status <- sapply(data_raw$generated, get_sha_status)
data_raw$seqfu_status <- sapply(data_raw$generated, get_seqfu_status)

# Extract sequencing file size and convert to GB
data_raw$size_GB <- sapply(data_raw$generated, get_fastq_size)
data_raw$size_GB <- as.numeric(data_raw$size_GB) / 1e9

# Final cleaned dataset for downstream visualization
data_final <- data_raw

# Rename MongoDB internal field for usability in Shiny
names(data_final)[names(data_final) == "@id"] <- "id"