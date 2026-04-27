############################################################
# Project: Provenance Monitor for Genomic Data
# Filename: app.R
# Description: Interactive Shiny dashboard for MongoDB genomic provenance monitoring
# Author: Jordi Margalef
# Date: 27-04-2026
############################################################

library(shiny)
library(DT)
library(jsonlite)
library(visNetwork)

source("data_processing.R")

# -------------------------
# UI
# -------------------------
ui <- fluidPage(

  titlePanel("Genomic Provenance Monitoring Dashboard"),

  sidebarLayout(

    sidebarPanel(

      # Dynamic filtering based on execution nodes present in dataset
      checkboxGroupInput(
        inputId = "node",
        label = "Execution node",
        choices = unique(data_final$executionNode),
        selected = unique(data_final$executionNode)
      ),

      # Filter based on integrity check outcomes (SHA256)
      checkboxGroupInput(
        inputId = "sha",
        label = "SHA256 status",
        choices = unique(data_final$sha_status),
        selected = unique(data_final$sha_status)
      ),

      # Filter based on Seqfu quality control status
      checkboxGroupInput(
        inputId = "seqfu",
        label = "Seqfu status",
        choices = unique(data_final$seqfu_status),
        selected = unique(data_final$seqfu_status)
      ),

      # Continuous filter for execution time variability
      sliderInput(
        inputId = "duration",
        label = "Execution time (minutes)",
        min = min(data_final$duration_min, na.rm = TRUE),
        max = max(data_final$duration_min, na.rm = TRUE),
        value = c(
          min(data_final$duration_min, na.rm = TRUE),
          max(data_final$duration_min, na.rm = TRUE)
        )
      )

    ),

    mainPanel(

      tabsetPanel(

        tabPanel(
          "Data table",
          DT::dataTableOutput("table"),
          br(),
          h4("Full Provenance JSON"),
          visNetworkOutput("json_view")
        ),

        tabPanel(
          "Node performance",
          plotOutput("plot_nodes")
        ),

        tabPanel(
          "Throughput",
          plotOutput("plot_size")
        )
      )
    )
  )
)

# -------------------------
# SERVER
# -------------------------
server <- function(input, output) {

  # Central reactive filter applied to all visualizations
  filtered_data <- reactive({

    df <- data_final

    # Filter by selected execution nodes
    if (!is.null(input$node)) {
      df <- df[df$executionNode %in% input$node, ]
    }

    # Filter by SHA256 integrity status
    if (!is.null(input$sha)) {
      df <- df[df$sha_status %in% input$sha, ]
    }

    # Filter by Seqfu QC status
    if (!is.null(input$seqfu)) {
      df <- df[df$seqfu_status %in% input$seqfu, ]
    }

    # Range filter for execution duration variability
    df <- df[
      df$duration_min >= input$duration[1] &
      df$duration_min <= input$duration[2],
    ]

    df
  })

  # -------------------------
  # TABLE VIEW (core dataset exploration)
  # -------------------------
  output$table <- DT::renderDataTable({

    df <- filtered_data()

    df <- df[, c(
      "id",
      "executionNode",
      "startTime",
      "endTime",
      "duration_min",
      "sha_status",
      "seqfu_status",
      "size_GB"
    )]

    datatable(
      df,
      selection = "single",
      options = list(pageLength = 10)
    )
  })

  # -------------------------
  # NODE PERFORMANCE (mean execution time per node)
  # -------------------------
  output$plot_nodes <- renderPlot({

    df <- filtered_data()

    agg <- aggregate(duration_min ~ executionNode, data = df, mean)

    barplot(
      agg$duration_min,
      names.arg = agg$executionNode,
      main = "Average execution time per node",
      ylab = "Minutes"
    )
  })

  # -------------------------
  # THROUGHPUT ANALYSIS (data volume per node)
  # -------------------------
  output$plot_size <- renderPlot({

    df <- filtered_data()

    agg <- aggregate(size_GB ~ executionNode, data = df, sum)

    barplot(
      agg$size_GB,
      names.arg = agg$executionNode,
      main = "Total data processed per node (GB)",
      ylab = "GB"
    )
  })

  # -------------------------
  # INTERACTIVE PROVENANCE GRAPH (row selection → JSON structure)
  # -------------------------
  output$json_view <- renderVisNetwork({

    # Requires row selection from table to build graph
    if (is.null(input$table_rows_selected)) return(NULL)

    df <- filtered_data()

    row <- input$table_rows_selected
    if (row > nrow(df)) return(NULL)

    record <- df[row, , drop = FALSE]

    # Ensure scalar values for network construction
    id <- as.character(record$id[1])
    node <- as.character(record$executionNode[1])
    label <- as.character(record$label[1])

    # Nodes define PROV-O structure (activity, agents, entities)
    nodes <- data.frame(
      id = c(
        id, node,
        "seqfu", "sha256", "nextflow", "user",
        "sha_entity", "seqfu_entity", "fastq_entity"
      ),
      label = c(
        label, node,
        "seqfu", "sha256sum", "Nextflow", "User",
        "SHA Result", "Seqfu Result", "FASTQ Files"
      ),
      group = c(
        "activity",
        "agent", "agent", "agent", "agent", "agent",
        "entity", "entity", "entity"
      ),
      level = c(
        2,
        1, 1, 1, 1, 1,
        3, 3, 3
      ),
      stringsAsFactors = FALSE
    )

    # Edges define provenance relationships (association + generation)
    edges <- data.frame(
      from = c(
        node,
        "seqfu", "sha256", "nextflow", "user",
        id, id, id
      ),
      to = c(
        id,
        id, id, id, id,
        "sha_entity", "seqfu_entity", "fastq_entity"
      ),
      label = c(
        "assoc", "assoc", "assoc", "assoc", "assoc",
        "generated", "generated", "generated"
      ),
      stringsAsFactors = FALSE
    )

    visNetwork(nodes, edges) %>%
      visGroups(groupname = "agent", color = "lightblue") %>%
      visGroups(groupname = "activity", color = "orange") %>%
      visGroups(groupname = "entity", color = "lightgreen") %>%
      visHierarchicalLayout(
        enabled = TRUE,
        direction = "UD",
        levelSeparation = 120,
        nodeSpacing = 140
      ) %>%
      visOptions(highlightNearest = TRUE)

  })

}

shinyApp(ui, server)