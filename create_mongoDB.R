files <- list.files("json_data", full.names = TRUE)

for (f in files) {

  tryCatch({

    data <- jsonlite::fromJSON(f, simplifyVector = FALSE)
    con$insert(data)

  }, error = function(e) {

    print(paste("Error in file:", f))

  })

}