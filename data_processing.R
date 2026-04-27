library(mongolite)


# 1. connect DB
con <- mongo(
  collection = "provenance",
  db = "bioinfo_db",
  url = "mongodb://localhost:27017"
)

add_duration <- function(df) {

  start <- as.POSIXct(sapply(df$startTime, `[[`, 1),
                    format="%Y-%m-%dT%H:%M:%SZ", tz="UTC")

  end   <- as.POSIXct(sapply(df$endTime, `[[`, 1),
                    format="%Y-%m-%dT%H:%M:%SZ", tz="UTC")

  df$duration_min <- as.numeric(difftime(end, start, units="mins"))

  return(df)
}

get_sha_status <- function(gen_list) {

  if (is.data.frame(gen_list)) {

    idx <- which(gen_list$label == "Verificació SHA256")

    if (length(idx) == 0) return(NA)

    value <- gen_list$value[idx][[1]]

    # extreure només OK / FAIL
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
    
    if (grepl("OK", value)) return("OK")
    if (grepl("WARNING", value)) return("WARNING")
  }

  return(NA)
}

get_fastq_size <- function(gen_list) {

  if (is.data.frame(gen_list)) {

    idx <- which(gen_list$label == "FASTQ Files")

    if (length(idx) == 0) return(NA)

    return(gen_list$totalSizeBytes[idx][[1]])
  }

  return(NA)
}

# 2. load data
data_raw <- con$find()

# 3. clean + duration
data_raw <- add_duration(data_raw)
data_raw$executionNode <- sapply(data_raw$executionNode, `[[`, 1)

# 4. extract features
data_raw$sha_status <- sapply(data_raw$generated, get_sha_status)
data_raw$seqfu_status <- sapply(data_raw$generated, get_seqfu_status)
data_raw$size_GB <- sapply(data_raw$generated, get_fastq_size)
data_raw$size_GB <- as.numeric(data_raw$size_GB) / 1e9

# 5. final dataset
data_final <- data_raw
names(data_final)[names(data_final) == "@id"] <- "id"