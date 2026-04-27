# Genomic Provenance Monitor

Interactive Shiny Dashboard for monitoring genomic provenance records stored in MongoDB.

## Project Overview

This project was developed for the course **Data Science Applied to Biomedicine**.

The application parses 100 JSON-LD provenance records generated in a sequencing facility and transforms them into actionable insights regarding:

* System health (failed integrity checks)
* Execution efficiency
* Throughput and transferred data volume
* Provenance schema inspection

## Technologies Used

* R
* Shiny
* MongoDB
* jsonlite
* dplyr
* DT
* ggplot2

## Project Structure

* `app.R` → Main Shiny application
* `generate_JSON_files.R` → Creates simulated provenance JSON files
* `create_mongoDB.R` → Imports JSON files into MongoDB
* `data_processing.R` → Cleans and transforms provenance data
* `json_data/` → 100 provenance JSON files

## How to Run

1. Start MongoDB
2. Run `create_mongoDB.R`
3. Open RStudio
4. Run:

```r
shiny::runApp()
```

## Features

* Sidebar navigation
* Reactive filters
* Dynamic tables
* Row click shows full provenance schema
* Charts for node performance and throughput

## Author
Jordi-Elm Margalef Vendrell

[Your Name]
