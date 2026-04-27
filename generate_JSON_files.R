############################################################
# Project: Provenance Monitor for Genomic Data
# Filename: generate_JSON_files.R
# Description: Simulates genomic provenance JSON files for testing
# Author: Jordi Margalef
# Date: 27-04-2026
############################################################

library(jsonlite)

dir.create("json_data", showWarnings = FALSE)

nodes <- c("cresselia", "rayquaza", "dialga", "garchomp")

set.seed(123)

for (i in 1:100) {

  # Randomized execution time window (start + variable offset)
  start <- as.POSIXct("2026-03-31 11:00:00") + sample(1:50000, 1)

  # Variable pipeline duration (3–15 minutes)
  duration_min <- sample(3:15, 1)
  end <- start + duration_min * 60

  # Random execution node (cluster variability)
  node <- sample(nodes, 1)

  # Integrity check simulation (probabilistic outcomes)
  sha_ok <- runif(1) > 0.1
  seqfu_ok <- runif(1) > 0.15

  # Simulated sequencing data size (2–4 GB range)
  file_size <- sample(seq(2e9, 4e9), 1)

  provenance <- list(
    "@context" = "http://www.w3.org/ns/prov#",
    "@id" = paste0("urn:uuid:", sprintf("%06d", i)),
    "@type" = "Activity",
    label = paste("Processament complet de mostra", i),

    startTime = format(start, "%Y-%m-%dT%H:%M:%SZ"),
    endTime = format(end, "%Y-%m-%dT%H:%M:%SZ"),

    executionNode = node,
    sourceDirectory = "/data/input/",
    destinationDirectory = paste0("/data/output/sample_", i),

    wasAssociatedWith = list(

      list(
        "@type" = "SoftwareAgent",
        label = "seqfu",
        version = sample(c("1.22.3", "1.21.0"), 1)
      ),

      list(
        "@type" = "SoftwareAgent",
        label = "sha256sum",
        version = "GNU coreutils 8.32"
      ),

      list(
        "@type" = "SoftwareAgent",
        label = "Nextflow pipeline fastq_prov",
        repository = "local",
        commitId = paste0("commit_", sample(1000:9999, 1)),
        revision = "dev"
      ),

      list(
        "@id" = "urn:person:salle_alumni",
        "@type" = "Person",
        label = "Usuari executor: salle_alumni",
        actedOnBehalfOf = list(
          "@id" = "https://ror.org/01y990p52",
          "@type" = "Organization",
          label = "La Salle"
        )
      )
    ),

    generated = list(

      list(
        "@type" = "Entity",
        label = "Verificació SHA256",
        description = "Checksum validation",
        value = ifelse(sha_ok,
                       paste0("sample_", i, ": OK"),
                       paste0("sample_", i, ": FAIL"))
      ),

      list(
        "@type" = "Entity",
        label = "Verificació Seqfu",
        description = "FASTQ integrity check",
        value = ifelse(seqfu_ok,
                       paste0("sample_", i, ": OK"),
                       paste0("sample_", i, ": WARNING"))
      ),

      list(
        "@type" = "Entity",
        label = "FASTQ Files",
        totalSizeBytes = as.character(file_size),
        category = sample(c("Genomics", "Metagenomics"), 1),
        fileCount = "2"
      )
    )
  )

  file_name <- paste0("json_data/provenance_", i, ".json")

  write_json(provenance, file_name, pretty = TRUE, auto_unbox = TRUE)
}